import 'dart:async' show Timer, unawaited;
import 'dart:math' as math;

import 'package:custom_refresh_indicator/custom_refresh_indicator.dart' show CustomRefreshIndicator;
import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/room/cards/room_card_settings.dart'
    show kRoomCardCoverRatio, kRoomCardInfoExtent, kRoomCardListDesignHeight;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/live/history/dialog/history_limit_dialog.dart';
import 'package:pure_live/modules/live/history/repository/history_repository.dart';
import 'package:pure_live/modules/live/popular/popular.dart' show RoomCard, RoomCardMenu;
import 'package:pure_live/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'history_page.g.dart';

/// The live module's history (the reference's `HistoryPage`): the watched
/// rooms grouped by day — Today / Yesterday / Earlier, like the reference's history
/// sections — each as the shared room card carrying its watch time; one
/// card's ✕ drops its record, the header's button drops them all.
///
/// The header counts the records against the cap and opens the filter and
/// the cap's dialog; the filter itself lives in a panel — a keyword over the
/// room's wording and a watched-between range of days — so the records keep
/// the page and the conditions stay in one place. Every destructive action
/// asks first and reports its outcome.
final class HistoryPage extends ConsumerStatefulWidget {
  /// The history page.
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

/// The history page's filter: a word over the room's wording and the days
/// (midnight boundaries) the record must fall in; a null day leaves that
/// side unbounded.
typedef _HistoryFilter = ({String query, DateTime? from, DateTime? to});

final class _HistoryPageState extends ConsumerState<HistoryPage> {
  /// The filter in force; all-empty keeps every record.
  _HistoryFilter _filter = (query: '', from: null, to: null);

  /// A destructive change is running; its buttons wait.
  bool _busy = false;

  /// The refresh's progress (0..1); null when none runs.
  double? _progress;

  /// When the bar last painted a step: the pass reports once per room, and
  /// a capped history refresh would rebuild the whole page once per record
  /// for a 4px line — the bar coalesces to a few steps a second, with the
  /// last one always painted (the favorites page's own throttle).
  DateTime? _progressPaintedAt;

  /// How many records one display page (a wide window's page, a narrow
  /// one's block) holds; the day sections are cut from that slice.
  static const int _pageSize = 60;

  /// The page the wide pager was asked for; the filter resets it.
  int _asked = 1;

  /// How many blocks the narrow list has revealed; the filter resets it.
  int _revealed = 1;

  /// The records' position, so a new page starts at its top.
  final ScrollController _scroll = ScrollController();

  /// Whether the filter keeps anything out.
  bool get _filterActive => _filterCount > 0;

  /// How many conditions the filter holds: the word and each open end.
  int get _filterCount =>
      (_filter.query.trim().isNotEmpty ? 1 : 0) + (_filter.from != null ? 1 : 0) + (_filter.to != null ? 1 : 0);

  @override
  void initState() {
    super.initState();
    // The toolbar's word lands in the filter in place — the page stays put.
    // The listener catches a word handed while the page is showing; the
    // post-frame take catches one handed as the page arrives.
    ref.listenManual(historySearchHandoffProvider, (_, _) => _takeHandoff());
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeHandoff());
    _armMidnightTick();
  }

  /// Moves the handed word into the filter (the days stay as they are).
  void _takeHandoff() {
    if (!mounted) return;
    final word = ref.read(historySearchHandoffProvider.notifier).take();
    if (word == null || word.isEmpty) return;
    _setFilter((query: word, from: _filter.from, to: _filter.to));
  }

  /// Puts [filter] in force; a new filter is a new list, on its first page.
  void _setFilter(_HistoryFilter filter) {
    setState(() {
      _filter = filter;
      _asked = 1;
      _revealed = 1;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final history = ref.watch(historyProvider);
    if (!history.ready) {
      // A failed database open or a broken store says so, with the retry
      // that re-opens the repository once the other instance is gone (the
      // favorites page's own nesting: the mirror answers every failure as
      // `ready: false` + error, so a check past this gate is unreachable
      // and the page would spin forever on a store it cannot open).
      if (history.error != null) {
        return Center(
          child: DsEmptyState(
            icon: const DsIcon(DsIcons.cloudOff),
            title: Text(t.history.openFailedTitle),
            description: Text(history.error!),
            actions: [
              DsButton(
                onPressed: () {
                  ref
                    ..invalidate(historyRepositoryProvider)
                    ..invalidate(historyProvider);
                },
                child: Text(t.common.retry),
              ),
            ],
          ),
        );
      }
      // The same grid the records will fill, so the page never reflows when
      // the store opens.
      final settings = ref.watch(browseSettingsProvider);
      return CardGrid<(LiveRoom, DateTime)>(
        items: const [],
        layout: ref.watch(browseLayoutProvider),
        listMatchesGridWidth: true,
        listMainAxisExtent: kRoomCardListDesignHeight,
        crossSpacing: settings.crossSpacing,
        mainSpacing: settings.mainSpacing,
        isLoading: true,
        padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
        itemBuilder: (_, _) => const SizedBox.shrink(),
      );
    }
    final limit = ref.watch(historyLimitProvider);
    final shown = _filtered(history.records);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          total: history.records.length,
          limit: limit,
          matches: shown.length,
          filterCount: _filterCount,
          filtering: _filterActive,
          busy: _busy,
          canClear: shown.isNotEmpty,
          onOpenFilter: () => unawaited(_openFilter(history.records)),
          onEditLimit: () => unawaited(_editLimit()),
          onRefresh: () => unawaited(_refreshAll(history.records)),
          onClear: () => unawaited(_clear()),
        ),
        if (_progress case final progress?)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s6),
            child: DsProgressBar(value: progress, semanticLabel: t.history.refresh),
          ),
        // The filter's conditions in force, worded over the page like the
        // areas and popular pages word their search: what is being narrowed,
        // and the one control that widens it again.
        if (_filterActive)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: DsAlert(
              title: Text(t.history.filterMatches(count: shown.length)),
              action: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.x, size: 14),
                onPressed: _resetFilter,
                child: Text(t.history.filterReset),
              ),
            ),
          ),
        Expanded(child: _body(t, history.records, shown)),
      ],
    );
  }

  Widget _body(Translations t, List<(LiveRoom, DateTime)> all, List<(LiveRoom, DateTime)> shown) {
    if (all.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.history),
          title: Text(t.history.emptyTitle),
          description: Text(t.history.emptyDescription),
          // The way out: the popular wall is where the live rooms are.
          actions: [
            DsButton(
              variant: DsButtonVariant.primary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.flame, size: 16),
              onPressed: () => const PopularRoute().go(context),
              child: Text(t.history.findLive),
            ),
          ],
        ),
      );
    }
    if (shown.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.searchX),
          title: Text(t.history.filterEmptyTitle),
          description: Text(t.history.filterEmptyDescription),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: _resetFilter,
              child: Text(t.history.filterReset),
            ),
          ],
        ),
      );
    }
    // The records page the popular page's way: a wide window shows one
    // page of them under the kit's pagination, a narrow one appends the next
    // block as the viewer reaches the end and pulls to refresh them all.
    // The day sections are cut from the shown slice, so a day that spans
    // two pages is headed on both.
    final wide = PageLayoutScope.isPaging(context);
    final lastPage = (shown.length + _pageSize - 1) ~/ _pageSize;
    final page = _asked.clamp(1, lastPage);
    if (page != _asked) {
      // The removals shrank the page count under a parked _asked: the pager
      // showed the clamped number while the field kept the old one, and the
      // next record would have jumped the page back past the shrink. The
      // writeback lands after the frame, out of this build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _asked = page);
      });
    }
    final start = wide ? (page - 1) * _pageSize : 0;
    final end = math.min(shown.length, wide ? start + _pageSize : _revealed * _pageSize);
    final slice = shown.sublist(start, end);
    final moreInHand = !wide && shown.length > end;
    final sections = _daySections(t, slice, DateTime.now());
    final layout = ref.watch(browseLayoutProvider);
    final settings = ref.watch(browseSettingsProvider);
    final inset = PageLayoutScope.insetOf(context);
    final records = LayoutBuilder(
      builder: (context, constraints) {
        final crossSpacing = settings.crossSpacing;
        // The feed's own measure — the viewer's settings: phone columns on a
        // phone, their column cap, else the window's own count — so a history
        // tile is the feed's tile and a list row is a card's width. The width
        // is the one the grid really gets: the page's inset is the grid's
        // padding, and counting it twice used to ask for one column more than
        // the delegate drew, which squeezed the rows.
        final content = math.max(0, constraints.maxWidth - 2 * inset).toDouble();
        final listRow = layout == CardLayout.list;
        // A compact window's list row holds one full-width column — the
        // shared _listDelegate's rule, and the one the skeleton above (and
        // every other feed's rows) already reads: splitting this page's own
        // delegate from it would reflow the page when the records land.
        final extent = listRow && content > 0 && content < LiveWindow.compact
            ? columnExtentForWidth(content, 1, crossSpacing)
            : browseSettingsExtentForWidth(content, settings, crossSpacing: crossSpacing);
        final columns = math.max(1, (content / (extent + crossSpacing)).ceil());
        final tileWidth = content > 0 ? (content - crossSpacing * (columns - 1)) / columns : 0.0;
        final tileExtent = listRow
            ? math.max(
                kRoomCardListDesignHeight,
                AdaptiveLayoutScope.textScalerOf(context).scale(kRoomCardListDesignHeight),
              )
            : // The cover's own 16:9 plus the information block below it: the
              // room-card measure the grid itself uses, so the avatar, title
              // and anchor under the cover keep their place.
              coverCardTileHeight(
                context,
                tileWidth,
                coverAspect: kRoomCardCoverRatio,
                infoExtent: kRoomCardInfoExtent,
              );
        // One scroll for every day: the sections are slivers, so a long
        // record list builds its cards lazily instead of all at once.
        return CustomScrollView(
          controller: _scroll,
          // With the pull on, a short list still scrolls far enough to pull.
          physics: wide ? null : const AlwaysScrollableScrollPhysics(),
          slivers: [
            for (final (header, records) in sections) ...[
              SliverPadding(
                padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
                sliver: SliverToBoxAdapter(
                  child: _DayHeader(label: header, count: records.length),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: inset),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: extent,
                    crossAxisSpacing: crossSpacing,
                    mainAxisSpacing: settings.mainSpacing,
                    mainAxisExtent: tileExtent,
                  ),
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final (room, watchedAt) = records[index];
                    return _historyCard(context, room, watchedAt: watchedAt, listRow: listRow);
                  },
                ),
              ),
            ],
            // The next block's placeholder: a row of the tiles the block
            // will show — the grid's own measure, so the shapes line up
            // with the rows above and the end never reads as the list's
            // end (a full-width slab would not).
            if (moreInHand)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, 0),
                sliver: SliverToBoxAdapter(
                  child: DsShimmer(
                    child: listRow || columns <= 1
                        ? DsSkeleton(width: double.infinity, height: tileExtent)
                        : SizedBox(
                            height: tileExtent,
                            child: Row(
                              spacing: crossSpacing,
                              children: [
                                for (var i = 0; i < columns; i++)
                                  const Expanded(
                                    child: DsSkeleton(width: double.infinity, height: double.infinity),
                                  ),
                              ],
                            ),
                          ),
                  ),
                ),
              ),
            // The list's tail clears the gesture bar and the glass capsule —
            // the skeleton's and the pager's seats in this file already do.
            SliverToBoxAdapter(child: SizedBox(height: DsSpace.s24 + MediaQuery.paddingOf(context).bottom)),
          ],
        );
      },
    );
    if (!wide) {
      return NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          // One block per scroll tick, while ticks keep coming: parked near
          // the end (or mid-fling) the events arrive every frame and unwind
          // the owed blocks in quick succession — each tick re-filters the
          // whole list, so the gate bumps only while a block is still owed,
          // judged against the live counter, not the build's snapshot of it.
          final owed = shown.length > _revealed * _pageSize;
          // The feed's own lead, not a private number: the shared constant
          // keeps this page's tail from asking later than the grids do.
          if (owed &&
              notification.metrics.pixels >= notification.metrics.maxScrollExtent - kCardFeedLoadMoreThreshold) {
            setState(() => _revealed++);
          }
          return false;
        },
        child: CustomRefreshIndicator(
          onRefresh: () => _refreshAll(all),
          builder: buildDsRefreshIndicator,
          child: records,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: records),
        // One page of records has no page to turn.
        if (lastPage > 1)
          Padding(
            padding: EdgeInsets.fromLTRB(
              inset,
              DsSpace.s12,
              inset,
              math.max(DsSpace.s12, MediaQuery.paddingOf(context).bottom),
            ),
            child: Center(
              child: DsPagination(
                page: page,
                pageCount: lastPage,
                onChanged: (next) {
                  setState(() => _asked = next);
                  // A new page starts at its head, as desktop pagers do.
                  if (_scroll.hasClients) _scroll.jumpTo(0);
                },
              ),
            ),
          ),
      ],
    );
  }

  /// One watched room as the shared card: the watch time in the cover's
  /// corner, the record's removal in the heart's, and the card's menu around
  /// it — open, copy the link, then this page's own remove.
  Widget _historyCard(BuildContext context, LiveRoom room, {required DateTime watchedAt, bool listRow = false}) {
    final t = context.t;
    void open() => unawaited(openRoom(context, platform: room.ref.platform, roomId: room.ref.roomId, room: room));
    final remove = _busy ? null : () => unawaited(_remove(room, watchedAt));
    return RoomCardMenu(
      room: room,
      onOpen: open,
      items: [
        DsMenuItem(
          leading: const DsIcon(DsIcons.trash2),
          label: Text(t.history.remove),
          destructive: true,
          onPressed: remove,
        ),
      ],
      child: RoomCard(
        room: room,
        listRow: listRow,
        cornerNote: _watchClock(watchedAt),
        onOpen: open,
        onRemove: remove,
        removeLabel: t.history.remove,
        livePreview: true,
      ),
    );
  }

  /// The records the filter keeps: the word over the room and the day range
  /// over when it was watched; every empty piece keeps its side open.
  List<(LiveRoom, DateTime)> _filtered(List<(LiveRoom, DateTime)> records) {
    if (!_filterActive) return records;
    final needle = _filter.query.trim().toLowerCase();
    return [
      for (final record in records)
        if (_matches(record.$1, needle) && _watchedWithin(record.$2)) record,
    ];
  }

  /// Whether [room]'s title, streamer, room id, platform id or platform
  /// name contains [needle] (any case); a blank word matches every room.
  bool _matches(LiveRoom room, String needle) {
    if (needle.isEmpty) return true;
    final site = ref.read(sitesProvider).getById(room.ref.platform);
    final platformName = site == null ? '' : localizedSiteName(site);
    return [
      room.content.title,
      room.anchor?.name ?? '',
      room.ref.roomId,
      room.ref.platform,
      platformName,
    ].any((text) => text.toLowerCase().contains(needle));
  }

  /// Whether [watchedAt]'s day falls in the filter's range; either end may
  /// be open, and both ends are inclusive days.
  bool _watchedWithin(DateTime watchedAt) {
    final day = DateTime(watchedAt.year, watchedAt.month, watchedAt.day);
    final from = _filter.from;
    final to = _filter.to;
    if (from != null && day.isBefore(from)) return false;
    if (to != null && day.isAfter(to)) return false;
    return true;
  }

  /// Opens the filter's panel over the records: the panel edits the word and
  /// the two days and reports each change, so the page thins out behind it
  /// as conditions arrive.
  Future<void> _openFilter(List<(LiveRoom, DateTime)> records) {
    DateTime dayOf(DateTime time) => DateTime(time.year, time.month, time.day);
    DateTime? earliest;
    for (final (_, watchedAt) in records) {
      final day = dayOf(watchedAt);
      if (earliest == null || day.isBefore(earliest)) earliest = day;
    }
    return showAppPanel<void>(
      context: context,
      builder: (context) => _FilterPanel(
        filter: _filter,
        firstDay: earliest ?? dayOf(DateTime.now()),
        onChanged: (filter) {
          if (mounted) _setFilter(filter);
        },
      ),
    );
  }

  /// Clears every condition; every record shows again.
  void _resetFilter() => _setFilter((query: '', from: null, to: null));

  /// Fires when the local day turns: the day sections and the corner
  /// clock cut against a fresh `now`, so a window parked on the page over
  /// midnight stops calling last night's records "today" (a page whose
  /// organizing idea is the day cannot read a day behind).
  Timer? _midnightTick;

  /// Arms the next day-turn tick.
  void _armMidnightTick() {
    _midnightTick?.cancel();
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _midnightTick = Timer(next.difference(now), () {
      if (!mounted) return;
      setState(() {});
      _armMidnightTick();
    });
  }

  @override
  void dispose() {
    _midnightTick?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  /// Re-reads every record's room state, keeping each watch moment; the
  /// failures are counted rather than hidden.
  Future<void> _refreshAll(List<(LiveRoom, DateTime)> records) async {
    if (_busy || records.isEmpty) return;
    setState(() {
      _busy = true;
      _progress = 0;
    });
    try {
      final failed = await ref.read(historyProvider.notifier).refreshRooms([
        for (final (room, _) in records) room,
      ], onProgress: _onRefreshProgress);
      if (failed > 0 && mounted) {
        showDsToast(
          context: context,
          title: context.t.history.refreshFailed(count: failed),
          status: DsStatus.danger,
        );
      }
    } on Object {
      // The asks above count their own failures; a write that throws (the
      // store's bulk update) says so here, like _runChange does.
      if (!mounted) return;
      showDsToast(context: context, title: context.t.history.changeFailed, status: DsStatus.danger);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
          _progressPaintedAt = null;
        });
      }
    }
  }

  /// Paints the refresh's bar coalesced (the favorites page's own throttle:
  /// once per room is once per full-page rebuild for a 4px line); the last
  /// step always paints so the bar never freezes short of full.
  void _onRefreshProgress(int done, int total) {
    if (!mounted) return;
    final at = DateTime.now();
    final last = _progressPaintedAt;
    if (last != null && done < total && at.difference(last) < const Duration(milliseconds: 200)) return;
    _progressPaintedAt = at;
    setState(() => _progress = total == 0 ? 1 : done / total);
  }

  /// Removes [room]'s record after asking; [watchedAt] is the moment the
  /// confirmed card carried, so a record watched again since stays — the
  /// same guard the clear-all runs, and the toast says kept, not deleted.
  Future<void> _remove(LiveRoom room, DateTime watchedAt) async {
    if (_busy) return;
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.history.deleteConfirmTitle,
      description: t.history.deleteConfirmDesc(title: _roomLabel(room)),
      confirmLabel: t.history.deleteAction,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _runChange(() async {
      final removed = await ref.read(historyProvider.notifier).remove(room.ref.identityKey, watchedShown: watchedAt);
      return removed ? (t.history.deleteDone, DsStatus.success) : (t.history.staleKept, DsStatus.warning);
    });
  }

  /// Removes the records the page shows — all of them, or the filter's
  /// matches — after asking; the wording says which when a filter is
  /// active, and counts what actually left: a record watched again since
  /// the page rendered stays (the moment guard), so the ask's count can
  /// overshoot the truth.
  Future<void> _clear() async {
    if (_busy) return;
    final t = context.t;
    final all = ref.read(historyProvider).records;
    final shown = _filtered(all);
    if (shown.isEmpty) return;
    final filtered = shown.length != all.length;
    final count = shown.length;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.history.clearConfirmTitle,
      description: filtered
          ? t.history.clearFilteredConfirmDesc(count: count)
          : t.history.clearConfirmDesc(count: count),
      confirmLabel: t.history.clear,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _runChange(() async {
      final removed = await ref.read(historyProvider.notifier).clear(shown);
      if (removed == 0) return (t.history.staleKept, DsStatus.warning);
      if (removed == count) return (t.history.clearDone(count: count), DsStatus.success);
      return (t.history.clearDone(count: removed), DsStatus.warning);
    });
  }

  /// The settings button opens the cap's dialog — how many records the
  /// history keeps, or none at all — right here, no detour through the
  /// settings surface.
  Future<void> _editLimit() async {
    if (_busy) return;
    final saved = await showHistoryLimitDialog(
      context,
      limit: ref.read(historyLimitProvider),
      // The dialog names the count a lowered cap deletes, so it needs what
      // the history holds now (the save below trims right away).
      current: ref.read(historyProvider).records.length,
      // The cap applies on save: the records past it leave now, not on the
      // next watch — a lowered limit that keeps showing 1000 entries reads
      // as if the save failed.
      save: (limit) async {
        // The notifiers are taken before the first await: a page torn down
        // mid-save must not leave the cap written and the trim skipped.
        final limits = ref.read(historyLimitProvider.notifier);
        final history = ref.read(historyProvider.notifier);
        await limits.setLimit(limit);
        // A skipped trim is a failed save's visible half: a repository that
        // never opened writes nothing, and a success toast over that reads
        // as the save landing — so the skip throws into the dialog's own
        // failure path (the cap preference still rides; the next watch
        // record re-trims).
        if (!await history.trimTo(limit)) {
          throw StateError('history repository never opened');
        }
      },
    );
    if (!mounted || saved == null) return;
    showDsToast(
      context: context,
      title: saved == HistoryLimitController.unlimited
          ? context.t.history.limitSavedUnlimited
          : context.t.history.limitSaved(limit: saved),
      status: DsStatus.success,
    );
  }

  /// Runs [change] once at a time, then says how it landed: [change]
  /// answers the toast's own words and status, so a guard that skipped the
  /// write (the record moved on in another window) does not read as a
  /// success over a record still standing.
  Future<void> _runChange(Future<(String, DsStatus)> Function() change) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final (title, status) = await change();
      if (!mounted) return;
      showDsToast(context: context, title: title, status: status);
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: context.t.history.changeFailed, status: DsStatus.danger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _roomLabel(LiveRoom room) {
    final title = room.content.title.trim();
    return title.isEmpty ? room.ref.roomId : title;
  }

  /// Splits the records into Today / Yesterday / Earlier, keeping each section's
  /// order; an empty day never shows.
  List<(String, List<(LiveRoom, DateTime)>)> _daySections(
    Translations t,
    List<(LiveRoom, DateTime)> records,
    DateTime now,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    // Day-overflow construction, not a 24h subtraction: subtracting a
    // Duration walks absolute time, so a DST shift lands the "yesterday"
    // mark off the wall-clock midnight the records are bucketed by and the
    // whole day slips into Earlier.
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final sections = <(String, List<(LiveRoom, DateTime)>)>[
      (t.history.today, []),
      (t.history.yesterday, []),
      (t.history.earlier, []),
    ];
    for (final record in records) {
      final (_, watchedAt) = record;
      final day = DateTime(watchedAt.year, watchedAt.month, watchedAt.day);
      if (day == today) {
        sections[0].$2.add(record);
      } else if (day == yesterday) {
        sections[1].$2.add(record);
      } else {
        sections[2].$2.add(record);
      }
    }
    return [
      for (final section in sections)
        if (section.$2.isNotEmpty) section,
    ];
  }
}

/// The page's header, the popular and areas pages' toolbar: the count
/// against the cap (and how many the filter leaves) on the left; the
/// card/row switch, refresh, the filter with its condition count, the cap
/// and clear on the right. A small screen keeps the count, the filter and
/// one more icon — the rest of the verbs, the layout switch included, move
/// into its menu.
final class _Header extends ConsumerWidget {
  const _Header({
    required this.total,
    required this.limit,
    required this.matches,
    required this.filterCount,
    required this.filtering,
    required this.busy,
    required this.canClear,
    required this.onOpenFilter,
    required this.onEditLimit,
    required this.onRefresh,
    required this.onClear,
  });

  final int total;
  final int limit;
  final int matches;

  /// How many filter conditions are set.
  final int filterCount;

  final bool filtering;
  final bool busy;
  final bool canClear;
  final VoidCallback onOpenFilter;
  final VoidCallback onEditLimit;
  final VoidCallback onRefresh;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    // The shell's one width decision, never a local measure: the narrow
    // fold and the inset both come from the scope, which rebuilds this
    // header when the width class changes — a LayoutBuilder here would
    // carry a constraint nothing reads.
    final narrow = PageLayoutScope.isNarrow(context) || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
    final inset = PageLayoutScope.insetOf(context);
    final count = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: limit == HistoryLimitController.unlimited
                ? t.history.recordCountUnlimited(count: total)
                : t.history.recordCount(count: total, limit: limit),
            style: theme.typography.small.copyWith(color: colors.textMuted),
          ),
          if (filtering) ...[
            TextSpan(
              text: ' · ',
              style: theme.typography.small.copyWith(color: colors.textSubtle),
            ),
            TextSpan(
              text: t.history.filterMatches(count: matches),
              style: theme.typography.small.copyWith(color: colors.accentText, fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final filter = DsButton(
      variant: filtering ? DsButtonVariant.tinted : DsButtonVariant.secondary,
      size: DsSize.sm,
      leading: const DsIcon(DsIcons.filter, size: 16),
      trailing: filterCount == 0 ? null : DsCount(filterCount),
      semanticLabel: filterCount == 0 ? t.history.filter : t.history.filterWithCount(count: filterCount),
      onPressed: total == 0 && !filtering ? null : onOpenFilter,
      child: Text(t.history.filter),
    );
    // The layout switch is a row of the filter panel (the feed pages' rule:
    // the one small closed set drawn as a segmented choice), so the head no
    // longer carries a second verb for it.
    final narrowActions = <Widget>[
      HeadVerb(icon: DsIcons.refreshCw, label: t.history.refresh, onPressed: busy || total == 0 ? null : onRefresh),
      HeadVerb(
        icon: DsIcons.filter,
        label: t.history.filter,
        onPressed: total == 0 && !filtering ? null : onOpenFilter,
      ),
      HeadVerb(icon: DsIcons.slidersHorizontal, label: t.navigation.settings, onPressed: busy ? null : onEditLimit),
      HeadVerb(icon: DsIcons.trash2, label: t.history.clear, onPressed: busy || !canClear ? null : onClear),
    ];
    // A stacked toolbar hands the filter and the rest to the shell's head
    // line; this row keeps the count alone.
    final toolbar = Padding(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          spacing: DsSpace.s8,
          children: [
            Expanded(child: count),
            if (!narrow) ...[
              DsTooltip(
                excludeFromSemantics: true,
                message: t.history.refresh,
                child: DsButton.icon(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  semanticLabel: t.history.refresh,
                  onPressed: busy || total == 0 ? null : onRefresh,
                  icon: const DsIcon(DsIcons.refreshCw, size: 16),
                ),
              ),
              filter,
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.slidersHorizontal, size: 16),
                onPressed: busy ? null : onEditLimit,
                child: Text(t.navigation.settings),
              ),
              DsButton(
                variant: DsButtonVariant.dangerSoft,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.trash2, size: 16),
                onPressed: busy || !canClear ? null : onClear,
                child: Text(t.history.clear),
              ),
            ],
          ],
        ),
      ),
    );
    if (!narrow) return toolbar;
    return PageHeadActionsScope(owner: NavigationItem.history, actions: narrowActions, child: toolbar);
  }
}

/// One day's heading over its cards: the day in the toolbar's label weight
/// and how many records it holds, so a long history reads as sections.
final class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Row(
      spacing: DsSpace.s8,
      children: [
        // Flexed so a long localized day name (or very large text) cannot
        // push the count badge off the row's edge.
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.labelStrong.copyWith(color: colors.text),
          ),
        ),
        DsBadge(label: Text('$count'), dot: false),
      ],
    );
  }
}

/// The filter's panel: the word over the room and the watched-between days,
/// each field labelled the kit's way. Every edit reports at once — the page
/// behind a desktop panel thins out as the conditions arrive — and the
/// footer keeps the way back to every record.
final class _FilterPanel extends StatefulWidget {
  const _FilterPanel({required this.filter, required this.firstDay, required this.onChanged});

  /// The conditions when the panel opened.
  final _HistoryFilter filter;

  /// The earliest record's day: the first day either picker offers.
  final DateTime firstDay;

  /// Reports every edit, whole.
  final ValueChanged<_HistoryFilter> onChanged;

  @override
  State<_FilterPanel> createState() => _FilterPanelState();
}

final class _FilterPanelState extends State<_FilterPanel> {
  late final TextEditingController _query = TextEditingController(text: widget.filter.query);
  late DateTime? _from = widget.filter.from;
  late DateTime? _to = widget.filter.to;

  /// A new key per reset: a date field empties from outside only when its
  /// own state is rebuilt.
  int _clears = 0;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _emit() => widget.onChanged((query: _query.text, from: _from, to: _to));

  bool get _empty => _query.text.trim().isEmpty && _from == null && _to == null;

  void _reset() {
    _query.clear();
    setState(() {
      _from = null;
      _to = null;
      _clears++;
    });
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final now = DateTime.now();
    final lastDay = DateTime(now.year, now.month, now.day);
    final firstDay = widget.firstDay.isAfter(lastDay) ? lastDay : widget.firstDay;
    // Each picker keeps the other side's choice as its far bound, so the
    // range can never be picked backwards.
    final dates = [
      DsField(
        label: Text(t.history.filterStart),
        child: DsDatePicker(
          key: ValueKey('history-filter-from-$_clears'),
          value: _from,
          firstDate: firstDay,
          lastDate: _to ?? lastDay,
          placeholder: t.history.filterAnyDay,
          semanticLabel: t.history.filterStart,
          onChanged: (day) {
            setState(() => _from = day);
            _emit();
          },
        ),
      ),
      DsField(
        label: Text(t.history.filterEnd),
        child: DsDatePicker(
          key: ValueKey('history-filter-to-$_clears'),
          value: _to,
          firstDate: _from ?? firstDay,
          lastDate: lastDay,
          placeholder: t.history.filterAnyDay,
          semanticLabel: t.history.filterEnd,
          onChanged: (day) {
            setState(() => _to = day);
            _emit();
          },
        ),
      ),
    ];
    return AppPanel(
      title: Text(t.history.filterPanelTitle),
      footer: Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: _empty ? null : _reset,
              child: Text(t.history.filterReset),
            ),
          ),
          Expanded(
            child: DsButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.history.filterDone)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s16,
        children: [
          DsField(
            label: Text(t.history.filterKeyword),
            child: TvInputField(
              controller: _query,
              autofocus: true,
              placeholder: t.history.filterHint,
              semanticLabel: t.history.filterKeyword,
              onChanged: (_) {
                setState(() {});
                _emit();
              },
            ),
          ),
          ...dates,
          // The view preference closes the form: the keyword and the dates
          // cut records, the layout shapes the list they land in.
          const LayoutFilterRow(),
        ],
      ),
    );
  }
}

/// The moment a record was watched, as a clock on today's records, a short
/// date on this year's, and the year on an older one — last December's
/// row must not read as if it were last week's.
String _watchClock(DateTime time) {
  final local = time.toLocal();
  final now = DateTime.now();
  String two(int value) => value.toString().padLeft(2, '0');
  final clock = '${two(local.hour)}:${two(local.minute)}';
  final sameDay = local.year == now.year && local.month == now.month && local.day == now.day;
  if (sameDay) return clock;
  if (local.year != now.year) return '${local.year}-${two(local.month)}-${two(local.day)}';
  return '${two(local.month)}-${two(local.day)}';
}

/// A word handed to the history page's filter from outside (the toolbar's
/// field): the page takes it once — into the filter in force — and clears
/// it, so a back-and-forth never replays it.
@Riverpod(keepAlive: true, name: 'historySearchHandoffProvider')

final class HistorySearchHandoffController extends _$HistorySearchHandoffController {
  @override
  String? build() => null;

  /// Hands [word] to the history page (taken once on arrival).
  // ignore: use_setters_to_change_properties
  void hand(String word) => state = word;

  /// Takes the word (null when none was handed).
  String? take() {
    final word = state;
    state = null;
    return word;
  }
}
