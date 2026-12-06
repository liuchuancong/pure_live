import 'dart:async' show Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/app/app.dart' show browseLayoutProvider, browseSettingsProvider;
import 'package:pure_live/features/account/account.dart' show showBilibiliWebLoginPage;
import 'package:pure_live/features/account/bilibili_web_cookies.dart' show bilibiliWebLoginAvailable;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/vod/controller/vod_library.dart';
import 'package:pure_live/modules/vod/controller/vod_social.dart';
import 'package:pure_live/modules/vod/widgets/vod_toolbar.dart' show VodFeedAction, VodFeedToolbar, kVodFeedTabsStyle;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show
        VodSeasonCard,
        VodStatePane,
        VodVideoCard,
        VodVideoRow,
        kVodCardInfoExtent,
        kVodSeasonCardInfoExtent,
        kVodSeasonTileAspect,
        vodDurationText,
        vodVideoRowExtent,
        vodWatchStamp;
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

/// The video station's 个人 page: the four lists the reference offers.
enum VodPersonalTab {
  /// The signed-in viewer's 稍后再看 list, as the platform holds it.
  toView,

  /// Archives the player has a position for, newest first.
  history,

  /// Archives the viewer collected in this module.
  favourites,

  /// The seasons the signed-in viewer follows, the reference's 追番.
  following;

  /// The tab's words.
  String label(Translations t) => switch (this) {
    VodPersonalTab.toView => t.vod.personalToView,
    VodPersonalTab.history => t.vod.personalHistory,
    VodPersonalTab.favourites => t.vod.personalFavourites,
    VodPersonalTab.following => t.vod.personalFollowing,
  };

  /// The tab's icon.
  DsIconData get icon => switch (this) {
    VodPersonalTab.toView => DsIcons.clock3,
    VodPersonalTab.history => DsIcons.history,
    VodPersonalTab.favourites => DsIcons.heart,
    VodPersonalTab.following => DsIcons.users,
  };

  /// Whether the list lives on the platform and needs a sign-in.
  bool get needsLogin => this == VodPersonalTab.toView || this == VodPersonalTab.following;
}

/// The station's personal page: 稍后再看 / 历史 / 收藏 / 追番.
///
/// Two of the lists are the platform's (a sign-in is asked for them), two are
/// the module's own — a collected archive and a playback position this app
/// writes. Nothing here borrows the live rooms' favourites or history.
final class VodPersonalPage extends ConsumerStatefulWidget {
  /// The personal page, opening on [tab].
  const VodPersonalPage({this.tab = VodPersonalTab.toView, super.key});

  /// The tab the page opens on.
  final VodPersonalTab tab;

  @override
  ConsumerState<VodPersonalPage> createState() => _VodPersonalPageState();
}

final class _VodPersonalPageState extends ConsumerState<VodPersonalPage> {
  late VodPersonalTab _tab = widget.tab;

  /// The history's batch mode: the ticked bvids go with one confirmed press.
  bool _managing = false;
  final Set<String> _selected = {};

  /// The season type the 追番 tab lists: 1 番剧, 2 影视.
  int _seasonType = 1;

  /// The 稍后再看 list's scroll: the head's reload replaces the whole wall,
  /// and a replaced reading is read from its top (the pgc page's
  /// reload-to-top rule) — the controller is how the page gets there.
  final ScrollController _toViewScroll = ScrollController();

  /// The 追番 wall's scrolls, one per season type like the pgc page keeps.
  final Map<int, ScrollController> _followingScrolls = {};

  /// The 追番 wall's scroll for [type], created on first use.
  ScrollController _followingScrollOf(int type) => _followingScrolls.putIfAbsent(type, ScrollController.new);

  /// Fires when the local day turns: the history sections and their stamps
  /// cut against a fresh `now`, so a window parked on the page over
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
  void initState() {
    super.initState();
    _clearInlineFilter();
    _armMidnightTick();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openFollowingIfNeeded());
  }

  @override
  void dispose() {
    _midnightTick?.cancel();
    _toViewScroll.dispose();
    for (final scroller in _followingScrolls.values) {
      scroller.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(VodPersonalPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tab != widget.tab) _selectTab(widget.tab);
  }

  void _clearInlineFilter() {
    ref.read(inlineFilterProvider(NavigationItem.vodPersonal).notifier).clear();
  }

  /// The bar for the word the caller has already watched and guarded: taking
  /// it as a parameter keeps this helper honest about the null contract — the
  /// word arrives non-null or the bar is not built at all.
  Widget _inlineFilterBar(String word) => InlineFilterBar(word: word, onClear: _clearInlineFilter);

  void _open(String bvid) {
    if (bvid.isEmpty) return;
    unawaited(context.push('/vod/$bvid'));
  }

  void _openSeason(int seasonId) => unawaited(context.push('/vod/season/$seasonId'));

  void _openFollowingIfNeeded() {
    if (!mounted || _tab != VodPersonalTab.following) return;
    if (!(ref.read(vodAccountProvider).value?.isLogin ?? false)) return;
    final state = ref.read(vodFollowingProvider(_seasonType));
    if (state.loaded || state.loading) return;
    unawaited(ref.read(vodFollowingProvider(_seasonType).notifier).open());
  }

  void _selectTab(VodPersonalTab tab) {
    if (_tab == tab) return;
    _clearInlineFilter();
    setState(() {
      _tab = tab;
      _managing = false;
      _selected.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _openFollowingIfNeeded());
  }

  /// The watched fraction a history row draws along its cover: nothing at all
  /// when the archive is finished (the line under the title says so), when it
  /// has no length to be a fraction of, or when it has not really started — an
  /// empty stripe under a cover is not a piece of information.
  double? _watched(VodHistoryEntry entry) {
    if (entry.completed) return null;
    final total = entry.video.durationSeconds;
    if (total == null || total <= 0) return null;
    final fraction = (entry.positionSeconds / total).clamp(0.0, 1.0);
    return fraction > 0 ? fraction : null;
  }

  /// The row-end action that drops one archive from the list it was read out
  /// of, named by [label].
  Widget _drop(String label, Future<void> Function() onRemove) => DsTooltip(
    message: label,
    excludeFromSemantics: true,
    child: DsButton.icon(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      semanticLabel: label,
      onPressed: () => unawaited(_remove(onRemove)),
      icon: const DsIcon(DsIcons.trash2, size: 16),
    ),
  );

  /// Drops one archive after its confirmation — the same gate the batch
  /// delete and the live history's row-end removal ask, the action being
  /// one row does not make the loss gentler.
  Future<void> _remove(Future<void> Function() onRemove) async {
    final t = context.t;
    final favourites = _tab == VodPersonalTab.favourites;
    final confirmed = await showAppConfirm(
      context: context,
      title: favourites ? t.vod.favouriteRemove : t.vod.historyRemove,
      description: favourites ? t.vod.favouriteRemoveConfirmDesc : t.vod.historyRemoveConfirmDesc,
      confirmLabel: favourites ? t.vod.favouriteRemove : t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await onRemove();
    } on Object {
      if (!mounted) return;
      // The failure names what was asked: a refused history drop is not a
      // lost favourite edit (the confirm above already speaks both).
      showDsToast(
        context: context,
        title: favourites ? context.t.vod.saveFailed : context.t.vod.deleteFailed,
        status: DsStatus.danger,
      );
    }
  }

  /// Leaves the batch mode, the ticked set with it.
  void _leaveManaging() => setState(() {
    _managing = false;
    _selected.clear();
  });

  void _pruneSelected(List<VodHistoryEntry> history, List<VodSavedVideo> favourites, String? filter) {
    final visible = _tab == VodPersonalTab.history
        ? {for (final entry in history) entry.bvid}
        : {for (final saved in favourites) saved.bvid};
    final kept = {
      for (final entry in history)
        if (inlineFilterKeeps(filter, [entry.video.video.title, ?entry.video.video.uploader])) entry.bvid,
      for (final saved in favourites)
        if (inlineFilterKeeps(filter, [saved.video.title, ?saved.video.uploader])) saved.bvid,
    }.intersection(visible);
    _selected.removeWhere((id) => !kept.contains(id));
  }

  /// The head's 管理 toggle: entering hands the rows their checkboxes,
  /// leaving clears what was ticked.
  void _toggleManaging() {
    if (_managing) {
      _leaveManaging();
      return;
    }
    setState(() => _managing = true);
  }

  /// Deletes the ticked rows after their confirmation, then leaves the mode.
  Future<void> _removeSelected() async {
    final t = context.t;
    if (_selected.isEmpty) return;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.common.deleteSelected(count: _selected.length),
      description: _tab == VodPersonalTab.favourites ? t.vod.favouritesRemoveDesc : t.vod.clearHistoryDesc,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final selected = Set<String>.from(_selected);
    try {
      if (_tab == VodPersonalTab.favourites) {
        await ref.read(vodFavouritesProvider.notifier).removeMany(selected);
      } else {
        await ref.read(vodHistoryProvider.notifier).removeMany(selected);
      }
    } on Object {
      if (!mounted) return;
      // Same word the confirming dialog used: the favourites tab saves,
      // the history tab deletes — one refused ask, one honest sentence.
      showDsToast(
        context: context,
        title: _tab == VodPersonalTab.favourites ? context.t.vod.saveFailed : context.t.vod.deleteFailed,
        status: DsStatus.danger,
      );
      return;
    }
    // The batch walk can outlast the page (history drops its rows one by
    // one); the mode's leave is a setState on a living State or nothing.
    if (!mounted) return;
    _leaveManaging();
  }

  /// The batch bar under the history list: the ticked count, the delete, the
  /// way out — the hongguo history page's own foot.
  Widget _manageBar(double inset) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final count = Text(
      t.vod.personalCount(count: _selected.length),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.caption.copyWith(color: colors.textMuted),
    );
    final actions = Wrap(
      alignment: WrapAlignment.end,
      spacing: DsSpace.s8,
      runSpacing: DsSpace.s8,
      children: [
        DsButton(
          variant: DsButtonVariant.dangerSoft,
          size: DsSize.sm,
          leading: const DsIcon(DsIcons.trash2, size: 14),
          onPressed: _selected.isEmpty ? null : () => unawaited(_removeSelected()),
          child: Text(t.common.deleteSelected(count: _selected.length)),
        ),
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          onPressed: _leaveManaging,
          child: Text(t.common.manageDone),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final roomy =
            constraints.maxWidth >= LiveWindow.compact && AdaptiveLayoutScope.textScalerOf(context).scale(14) <= 21;
        return Container(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8 + MediaQuery.paddingOf(context).bottom),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(top: BorderSide(color: colors.border)),
          ),
          child: !roomy
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s8,
                  children: [
                    count,
                    Align(alignment: AlignmentDirectional.centerEnd, child: actions),
                  ],
                )
              : Row(
                  spacing: DsSpace.s8,
                  children: [
                    Expanded(child: count),
                    Flexible(child: actions),
                  ],
                ),
        );
      },
    );
  }

  Future<void> _clearHistory() async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.vod.clearHistoryTitle,
      description: t.vod.clearHistoryDesc,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(vodHistoryProvider.notifier).clear();
    } on Object {
      if (!mounted) return;
      // The ask was a clear, not a favourite edit — the failure says so.
      showDsToast(context: context, title: t.vod.deleteFailed, status: DsStatus.danger);
    }
  }

  /// Whether the head's reload has something to re-ask: the platform's two
  /// lists answer to it, while the module's own two are written by the player,
  /// and re-reading what this device already holds draws the same rows.
  bool get _reloadable => _tab == VodPersonalTab.toView || _tab == VodPersonalTab.following;

  /// Asks the list the head is showing again.
  Future<void> _refreshCurrent() async {
    switch (_tab) {
      case VodPersonalTab.toView:
        ref.invalidate(vodWatchLaterProvider);
        try {
          // Read after the invalidate: this future is the re-read's own, so
          // a failed one draws its error face and the old reading's place
          // stays (the degraded face's rule, not this jump's to break).
          await ref.read(vodWatchLaterProvider.future);
        } on Object {
          return;
        }
        await _toTop(_toViewScroll);
      case VodPersonalTab.following:
        final landed = await ref.read(vodFollowingProvider(_seasonType).notifier).refresh();
        if (!landed || !mounted) return;
        await _toTop(_followingScrollOf(_seasonType));
      case VodPersonalTab.history:
      case VodPersonalTab.favourites:
        return;
    }
  }

  /// Returns the reading to its first row once the replaced wall is on the
  /// frame: a replaced first page is a new reading, so the scroll goes with
  /// it (the popular head verb's own wait-and-jump).
  Future<void> _toTop(ScrollController scroller) async {
    if (!mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !scroller.hasClients) return;
    scroller.jumpTo(0);
  }

  /// The scope the 追番 list reads under, in that list's own words.
  String _scopeLabel(Translations t) => _seasonType == 2 ? t.vod.followingCinema : t.vod.followingBangumi;

  /// 番剧 or 影视 — the one condition the 追番 list reads under, behind the
  /// head's entry rather than as a second standing tab row.
  Future<void> _openSeasonFilter() => showAppPanel<void>(
    context: context,
    builder: (context) => _SeasonTypePanel(
      seasonType: _seasonType,
      onPick: (type) {
        if (type != _seasonType) {
          setState(() => _seasonType = type);
          WidgetsBinding.instance.addPostFrameCallback((_) => _openFollowingIfNeeded());
        }
      },
    ),
  );

  /// The player's own history, read by the day it happened: 今天, 昨天, then
  /// everything before — the three tiers this repo's two other archive pages
  /// (live 历史, IPTV 最近观看) already cut at, and the three a viewer counts in
  /// when asking which video they left half-watched. Each tier answers with its
  /// own head, so a long record is scanned by day rather than as one flat run;
  /// a tier with nothing in it is not announced, since a head over no rows
  /// explains a list that is not there.
  Widget _historyList(List<VodHistoryEntry> history, double inset) {
    // The toolbar's word narrows the loaded records in place.
    final filter = ref.watch(inlineFilterProvider(NavigationItem.vodPersonal));
    final shown = [
      for (final entry in history)
        if (inlineFilterKeeps(filter, [entry.video.video.title, ?entry.video.video.uploader])) entry,
    ];
    final sections = _daySections(context.t, shown, DateTime.now());
    // Tabs swap whole subtrees, so the offset only survives through a
    // PageStorageKey (the module pages' rule): the record is the longest
    // list here and re-reading it from the top loses the day being scanned.
    return CustomScrollView(
      // The toolbar's word rides along: it re-slices the loaded records in
      // place, so a deep offset under one word is not a position under the
      // next (the module walls' slot rule).
      key: PageStorageKey('vod-personal-history-$filter'),
      slivers: [
        if (filter != null)
          SliverPadding(
            padding: const EdgeInsets.only(top: DsSpace.s12),
            sliver: SliverToBoxAdapter(child: _inlineFilterBar(filter)),
          ),
        if (filter != null && sections.isEmpty)
          SliverFillRemaining(
            child: VodStatePane(
              child: DsEmptyState(
                icon: const DsIcon(DsIcons.searchX),
                title: Text(context.t.common.empty),
                description: Text(context.t.vod.noResultsDescription),
              ),
            ),
          ),
        for (final section in sections) ...[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s4),
            sliver: SliverToBoxAdapter(
              child: _DayHeader(label: section.label, count: section.entries.length),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s4),
            sliver: SliverList.separated(
              itemCount: section.entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: DsSpace.s4),
              itemBuilder: (context, index) => _historyRow(section.entries[index], namedDay: section.namedDay),
            ),
          ),
        ],
        SliverToBoxAdapter(child: SizedBox(height: DsSpace.s20 + MediaQuery.paddingOf(context).bottom)),
      ],
    );
  }

  /// One record: the station's row, its position under the title, the break
  /// along the cover's foot, and the minute it happened on at the end of its
  /// title — the date travels with the clock once the head above no longer
  /// names the day, so one day is not written in two places.
  Widget _historyRow(VodHistoryEntry entry, {required bool namedDay}) {
    final t = context.t;
    final position = vodDurationText(Duration(milliseconds: (entry.positionSeconds * 1000).round()));
    final total = entry.video.durationSeconds == null
        ? ''
        : vodDurationText(Duration(milliseconds: (entry.video.durationSeconds! * 1000).round()));
    return VodVideoRow(
      video: entry.video.video,
      subtitle: entry.completed
          ? t.vod.historyCompleted
          : total.isEmpty
          ? position
          : t.vod.historyProgress(position: position, total: total),
      progress: _watched(entry),
      stamp: vodWatchStamp(entry.video.updatedAt, namedDay: namedDay),
      onOpen: _managing ? null : () => _open(entry.bvid),
      trailing: _managing
          ? DsCheckbox(
              value: _selected.contains(entry.bvid),
              semanticLabel: entry.video.title,
              onChanged: (value) => setState(() {
                if (value ?? false) {
                  _selected.add(entry.bvid);
                } else {
                  _selected.remove(entry.bvid);
                }
              }),
            )
          : _drop(t.vod.historyRemove, () => ref.read(vodHistoryProvider.notifier).remove(entry.bvid)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final inset = PageLayoutScope.insetOf(context);
    final account = ref.watch(vodAccountProvider);
    final login = account.value;
    final loggedIn = login?.isLogin ?? false;
    final accountLoading = account.isLoading && login == null;
    final accountFailed = account.hasError && login == null;
    final name = login?.name;
    final history = ref.watch(vodHistoryProvider);
    final favourites = ref.watch(vodFavouritesProvider);
    ref.listen(inlineFilterProvider(NavigationItem.vodPersonal), (previous, next) {
      if (_managing && previous != next) _pruneSelected(history, favourites, next);
    });
    // The platform's two lists are asked on their first watch: read
    // them only while their own tab is the one on the screen, so a
    // guest opening the page fetches one list, not four.
    final watchLater = _tab == VodPersonalTab.toView ? ref.watch(vodWatchLaterProvider) : null;
    final followingState = _tab == VodPersonalTab.following && loggedIn
        ? ref.watch(vodFollowingProvider(_seasonType))
        : null;
    if (followingState != null && !followingState.loaded && !followingState.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openFollowingIfNeeded());
    }
    final followingSeasons = followingState?.seasons ?? const <VodSeason>[];
    final followingError = followingState?.error == null ? null : vodFailureText(followingState?.error);
    final followingLoading = followingState != null && !followingState.loaded && followingError == null;
    final toView = watchLater?.value ?? const <VodVideo>[];
    // The toolbar's word narrows the loaded lists in place.
    final personalFilter = ref.watch(inlineFilterProvider(NavigationItem.vodPersonal));
    final shownToView = [
      for (final video in toView)
        if (inlineFilterKeeps(personalFilter, [video.title, ?video.uploader])) video,
    ];
    final browse = ref.watch(browseSettingsProvider);
    final layout = ref.watch(browseLayoutProvider);
    final count = switch (_tab) {
      VodPersonalTab.toView => toView.length,
      VodPersonalTab.history => history.length,
      VodPersonalTab.favourites => favourites.length,
      VodPersonalTab.following => followingSeasons.length,
    };
    // The 追番 sub-list is only a choice once the platform's answer is on the
    // screen; a guest gets the sign-in invitation, and an entry that opens an
    // empty panel is not a choice.
    final seasonFilter = _tab == VodPersonalTab.following && loggedIn;
    final actions = <VodFeedAction>[
      if (seasonFilter)
        VodFeedAction(
          icon: DsIcons.listFilter,
          label: t.vod.searchFilterTitle,
          onPressed: () => unawaited(_openSeasonFilter()),
        ),
      if ((_tab == VodPersonalTab.history && history.isNotEmpty) ||
          (_tab == VodPersonalTab.favourites && favourites.isNotEmpty))
        VodFeedAction(
          icon: DsIcons.listChecks,
          label: _managing ? t.common.manageDone : t.common.manage,
          onPressed: _toggleManaging,
        ),
      if (_tab == VodPersonalTab.history && history.isNotEmpty && !_managing)
        VodFeedAction(icon: DsIcons.trash2, label: t.vod.clearHistory, onPressed: () => unawaited(_clearHistory())),
    ];
    // The count is an answer, not a placeholder: a tab whose first read is
    // still out — or came back refused with nothing to show — says nothing
    // rather than "共 0 部" jumping to its number (the uploader page's own
    // first-frame rule); a zero sitting over the failure panel would read
    // as an answer the panel denies.
    final firstLoad = switch (_tab) {
      VodPersonalTab.toView => ((watchLater?.isLoading ?? false) || (watchLater?.hasError ?? false)) && toView.isEmpty,
      VodPersonalTab.following => (followingLoading || followingError != null) && followingSeasons.isEmpty,
      _ => false,
    };
    final summary = <String>[
      if (seasonFilter) _scopeLabel(t),
      ?name,
      if ((loggedIn || !_tab.needsLogin) && !firstLoad) t.vod.personalCount(count: count),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, summary.isEmpty ? DsSpace.s8 : DsSpace.s4),
          // The station's feed head, the same 44 the three browse pages and
          // the search results use: the four lists at its start, their scope
          // entry, cleanup and reload at its end — and on a narrow window one
          // more icon carrying the same. The rail already names this page, so
          // the head writes no title of its own over the lists, and the 追番
          // scope reads from this head instead of adding a second tab row that
          // pushes the list down.
          child: VodFeedToolbar(
            owner: NavigationItem.vodPersonal,
            tabs: DsTabs<VodPersonalTab>(
              value: _tab,
              onChanged: _selectTab,
              semanticLabel: t.vod.personalTitle,
              style: kVodFeedTabsStyle,
              tabs: [for (final tab in VodPersonalTab.values) DsTab(value: tab, label: Text(tab.label(t)))],
            ),
            showLayout: false,
            actions: actions,
            onRefresh: loggedIn && _reloadable ? _refreshCurrent : null,
          ),
        ),
        if (summary.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: Text(
              summary.join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            ),
          ),
        Expanded(
          child: accountLoading && _tab.needsLogin
              ? const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonRows(rows: 5))
              : accountFailed && _tab.needsLogin
              ? VodStatePane(
                  child: DsEmptyState(
                    icon: const DsIcon(DsIcons.cloudOff),
                    title: Text(t.common.loadFailed),
                    description: Text(vodFailureText(account.error)),
                    actions: [
                      DsButton(onPressed: () => ref.invalidate(vodAccountProvider), child: Text(t.common.retry)),
                    ],
                  ),
                )
              : !loggedIn && _tab.needsLogin
              ? _SignInState(tab: _tab)
              : switch (_tab) {
                  VodPersonalTab.toView => Column(
                    children: [
                      if (personalFilter != null) _inlineFilterBar(personalFilter),
                      Expanded(
                        child: _RemoteVideoList(
                          storageKey: PageStorageKey('vod-personal-toview-$personalFilter'),
                          scrollController: _toViewScroll,
                          videos: shownToView,
                          loading: watchLater?.isLoading ?? false,
                          error: watchLater?.error,
                          onOpen: _open,
                          onRetry: () => ref.invalidate(vodWatchLaterProvider),
                          emptyIcon: DsIcons.clock3,
                          emptyTitle: personalFilter != null && toView.isNotEmpty
                              ? t.common.empty
                              : t.vod.toViewEmptyTitle,
                          emptyDescription: personalFilter != null && toView.isNotEmpty
                              ? t.vod.noResultsDescription
                              : t.vod.toViewEmptyDescription,
                        ),
                      ),
                    ],
                  ),
                  VodPersonalTab.history =>
                    history.isEmpty
                        ? VodStatePane(
                            child: DsEmptyState(
                              icon: const DsIcon(DsIcons.history),
                              title: Text(t.vod.historyEmptyTitle),
                              description: Text(t.vod.historyEmptyDescription),
                            ),
                          )
                        : Column(
                            children: [
                              Expanded(child: _historyList(history, inset)),
                              if (_managing) _manageBar(inset),
                            ],
                          ),
                  VodPersonalTab.favourites => Column(
                    children: [
                      if (personalFilter != null) _inlineFilterBar(personalFilter),
                      Expanded(
                        child: PagedCardGrid<VodSavedVideo>(
                          // Tabs swap whole subtrees, so the pager's page
                          // rides its own PageStorageKey (the module
                          // pages' rule) — the history and to-view grids
                          // hold theirs, this one and the season ladder
                          // below were the leaks.
                          key: PageStorageKey('vod-personal-favourites-$personalFilter'),
                          items: favourites,
                          itemFilter: (saved) =>
                              inlineFilterKeeps(personalFilter, [saved.video.title, ?saved.video.uploader]),
                          // The tick boxes live on rows: managing reads
                          // the collection as rows, the history's own
                          // 管理 shape.
                          layout: _managing ? CardLayout.list : layout,
                          // The archive row is a cover beside two text lines: a hair
                          // taller than the room row so a two-line title never
                          // presses on its edge.
                          listMainAxisExtent: vodVideoRowExtent(context),
                          listItemBuilder: (context, video) => VodVideoRow(
                            video: video.video,
                            onOpen: _managing ? null : () => _open(video.bvid),
                            trailing: _managing
                                ? DsCheckbox(
                                    value: _selected.contains(video.bvid),
                                    semanticLabel: video.video.title,
                                    onChanged: (value) => setState(() {
                                      if (value ?? false) {
                                        _selected.add(video.bvid);
                                      } else {
                                        _selected.remove(video.bvid);
                                      }
                                    }),
                                  )
                                : _drop(
                                    t.vod.favouriteRemove,
                                    () => ref.read(vodFavouritesProvider.notifier).remove(video.bvid),
                                  ),
                          ),
                          infoExtent: kVodCardInfoExtent,
                          crossSpacing: browse.crossSpacing,
                          mainSpacing: browse.mainSpacing,
                          // The collection is this device's own and whole in hand:
                          // nothing loads behind the grid, the pager counts its
                          // local pages and the narrow end reveals the next block
                          // of them.
                          isLoading: false,
                          hasMore: false,
                          onLoadMore: () async {},
                          emptyIcon: DsIcons.heart,
                          emptyTitle: personalFilter != null && favourites.isNotEmpty
                              ? t.common.empty
                              : t.vod.favouritesEmptyTitle,
                          emptyDescription: personalFilter != null && favourites.isNotEmpty
                              ? t.vod.noResultsDescription
                              : t.vod.favouritesEmptyDescription,
                          itemBuilder: (context, video) =>
                              VodVideoCard(video: video.video, onOpen: () => _open(video.bvid), preview: true),
                        ),
                      ),
                      if (_managing) _manageBar(inset),
                    ],
                  ),
                  VodPersonalTab.following => Column(
                    children: [
                      if (personalFilter != null) _inlineFilterBar(personalFilter),
                      Expanded(
                        child: PagedCardGrid<VodSeason>(
                          // Per season type its own storage slot: the key
                          // switch both resets the pager on a type change
                          // (what the ValueKey did) and files the page per
                          // type so a tab round trip keeps it (the pgc
                          // page's 'vod-pgc-$type' shape). The toolbar's
                          // word rides along: it re-slices the wall in
                          // place, so a deep offset under one word is not a
                          // position under the next (the pgc wall's slot
                          // rule).
                          key: PageStorageKey('vod-personal-following-$_seasonType-$personalFilter'),
                          scrollController: _followingScrollOf(_seasonType),
                          items: followingSeasons,
                          itemFilter: (season) => inlineFilterKeeps(personalFilter, [season.title, season.subtitle]),
                          layout: layout,
                          aspectRatio: kVodSeasonTileAspect,
                          infoExtent: kVodSeasonCardInfoExtent,
                          crossSpacing: browse.crossSpacing,
                          mainSpacing: browse.mainSpacing,
                          isLoading: (followingState?.loading ?? false) || followingLoading,
                          hasMore: followingState?.hasMore ?? false,
                          onLoadMore: () => ref.read(vodFollowingProvider(_seasonType).notifier).loadMore(),
                          error: followingError,
                          refreshError: followingError,
                          onRetry: () {
                            final controller = ref.read(vodFollowingProvider(_seasonType).notifier);
                            if (!(followingState?.loaded ?? false)) {
                              unawaited(controller.open());
                            } else {
                              unawaited(controller.retry());
                            }
                          },
                          emptyIcon: DsIcons.tvMinimal,
                          emptyTitle: personalFilter != null && followingSeasons.isNotEmpty
                              ? t.common.empty
                              : t.vod.followingEmptyTitle,
                          emptyDescription: personalFilter != null && followingSeasons.isNotEmpty
                              ? t.vod.noResultsDescription
                              : t.vod.followingEmptyDescription,
                          itemBuilder: (context, season) =>
                              VodSeasonCard(season: season, onOpen: () => _openSeason(season.seasonId), preview: true),
                        ),
                      ),
                    ],
                  ),
                },
        ),
      ],
    );
  }
}

/// One day of the player's record: the words over it, whether those words
/// already name the calendar day the rows fell on, and the rows themselves.
typedef _DaySection = ({bool namedDay, String label, List<VodHistoryEntry> entries});

/// Midnight the record fell on.
DateTime _startOfDay(DateTime time) => DateTime(time.year, time.month, time.day);

/// The record cut at the days it happened. The list arrives newest first, so
/// each tier keeps that order and the tiers keep it between themselves.
List<_DaySection> _daySections(Translations t, List<VodHistoryEntry> history, DateTime now) {
  final today = _startOfDay(now);
  final yesterday = today.subtract(const Duration(days: 1));
  final buckets = <_DaySection>[
    (namedDay: true, label: t.vod.today, entries: []),
    (namedDay: true, label: t.vod.yesterday, entries: []),
    (namedDay: false, label: t.vod.earlier, entries: []),
  ];
  for (final entry in history) {
    final day = _startOfDay(entry.video.updatedAt);
    final index = day == today
        ? 0
        : day == yesterday
        ? 1
        : 2;
    buckets[index].entries.add(entry);
  }
  return [
    for (final section in buckets)
      if (section.entries.isNotEmpty) section,
  ];
}

/// One tier's head: the day it covers and how many records it holds — the pair
/// every archive page of this app puts over its days.
final class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return SectionHeader(title: label, count: count);
  }
}

/// The sign-in invitation the platform-only lists show to a guest.
final class _SignInState extends StatelessWidget {
  const _SignInState({required this.tab});

  final VodPersonalTab tab;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return VodStatePane(
      child: DsEmptyState(
        icon: DsIcon(tab.icon),
        title: Text(t.vod.signInNeededTitle),
        description: Text(t.vod.signInNeededDescription),
        actions: [
          if (bilibiliWebLoginAvailable)
            DsButton(
              variant: DsButtonVariant.primary,
              onPressed: () => unawaited(showBilibiliWebLoginPage(context)),
              child: Text(t.vod.signIn),
            ),
        ],
      ),
    );
  }
}

/// A platform list of archives (稍后再看), read as rows.
final class _RemoteVideoList extends StatelessWidget {
  const _RemoteVideoList({
    required this.videos,
    required this.loading,
    required this.error,
    required this.onOpen,
    required this.onRetry,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyDescription,
    this.storageKey,
    this.scrollController,
  });

  final List<VodVideo> videos;
  final bool loading;
  final Object? error;
  final ValueChanged<String> onOpen;
  final VoidCallback onRetry;
  final DsIconData emptyIcon;
  final String emptyTitle;
  final String emptyDescription;

  /// Restores the list's offset across tab swaps (the module pages' rule).
  final Key? storageKey;

  /// The scroll the page keeps for its reload-to-top jump, when it holds
  /// one (the pgc feed's own shape).
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    if (error != null && videos.isEmpty) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.cloudOff),
          title: Text(t.common.loadFailed),
          description: Text(vodFailureText(error)),
          actions: [DsButton(onPressed: onRetry, child: Text(t.common.retry))],
        ),
      );
    }
    if (loading && videos.isEmpty) {
      return const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonRows(rows: 5));
    }
    if (videos.isEmpty) {
      return VodStatePane(
        child: DsEmptyState(icon: DsIcon(emptyIcon), title: Text(emptyTitle), description: Text(emptyDescription)),
      );
    }
    final list = ListView.builder(
      key: storageKey,
      controller: scrollController,
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      itemCount: videos.length,
      itemBuilder: (context, index) {
        final video = videos[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: DsSpace.s4),
          child: VodVideoRow(video: video, onOpen: () => onOpen(video.bvid ?? video.id)),
        );
      },
    );
    return Stack(
      children: [
        if (error == null)
          list
        else
          // The failed refresh's degraded face keeps the wall's slot: a tab
          // away and back restores the reading's place like the healthy
          // list does (the history wall keeps its key under filters the
          // same way).
          CustomScrollView(
            key: storageKey,
            controller: scrollController,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, 0),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final retry = DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: onRetry,
                        child: Text(t.common.retry),
                      );
                      final alert = DsAlert(
                        status: DsStatus.danger,
                        announce: true,
                        title: Text(t.common.refreshFailed),
                        description: Text(vodFailureText(error), maxLines: 2, overflow: TextOverflow.ellipsis),
                        action: constraints.maxWidth < LiveWindow.table ? null : retry,
                      );
                      if (constraints.maxWidth >= LiveWindow.table) return alert;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: DsSpace.s8,
                        children: [
                          alert,
                          Align(alignment: AlignmentDirectional.centerEnd, child: retry),
                        ],
                      );
                    },
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  inset,
                  DsSpace.s4,
                  inset,
                  DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverList.builder(
                  itemCount: videos.length,
                  itemBuilder: (context, index) {
                    final video = videos[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: DsSpace.s4),
                      child: VodVideoRow(video: video, onOpen: () => onOpen(video.bvid ?? video.id)),
                    );
                  },
                ),
              ),
            ],
          ),
        if (loading) const Positioned(top: 0, left: 0, right: 0, child: RefreshProgressBar()),
      ],
    );
  }
}

/// The 追番 list's scope in one panel behind the head's entry: 番剧 and 影视 as
/// two chips, each applying where it is touched — a chooser rather than a set
/// of conditions to submit, which is why it has no footer.
final class _SeasonTypePanel extends StatelessWidget {
  const _SeasonTypePanel({required this.seasonType, required this.onPick});

  /// The type the list reads under now.
  final int seasonType;

  /// Moves the list to the chosen type.
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AppPanel(
      title: Text(t.vod.personalFollowing),
      child: Wrap(
        spacing: DsSpace.s8,
        runSpacing: DsSpace.s8,
        children: [
          for (final (type, label) in [(1, t.vod.followingBangumi), (2, t.vod.followingCinema)])
            DsChip(
              label: Text(label),
              selected: type == seasonType,
              onChanged: (on) {
                if (!on) return;
                onPick(type);
                Navigator.of(context).pop();
              },
            ),
        ],
      ),
    );
  }
}
