import 'dart:async' show Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/modules/live/favorites/repository/follow_repository.dart';
import 'package:pure_live/modules/live/favorites/rules/favorite_rules.dart';
import 'package:pure_live/modules/live/favorites/search/favorites_inline_search.dart';
import 'package:pure_live/modules/live/favorites/tags/follow_tags.dart' show followTagsProvider;
import 'package:pure_live/modules/live/favorites/view/favorites_view.dart';
import 'package:pure_live/modules/live/popular/popular.dart' show RoomCard, RoomCardMenu;
import 'package:pure_live/shared/shared.dart';

/// The follows page (the reference's `FavoritePage`): the group tabs (live,
/// replay, offline, all — each with its count on the shown platform) above
/// the platform tabs (each with its count in the shown group), a refresh
/// button over the visible slice with its progress bar, and the followed
/// rooms as the shared room card — its own tags on the list rows.
final class FavoritesPage extends ConsumerStatefulWidget {
  /// The favorites page.
  const FavoritesPage({super.key});

  @override
  ConsumerState<FavoritesPage> createState() => _FavoritesPageState();
}

final class _FavoritesPageState extends ConsumerState<FavoritesPage> with WidgetsBindingObserver {
  /// Whether a refresh is running: the header's button spins.
  bool _refreshing = false;

  /// Progress of the visible refresh (0..1); null when none is shown.
  double? _progress;

  /// When the bar last painted a step: the pass reports once per room, and
  /// a few-hundred-follow refresh would rebuild the whole page once per
  /// room for a 4px line — the bar coalesces to a few steps a second, with
  /// the last one always painted.
  DateTime? _progressPaintedAt;

  /// The grid's position, so a new slice starts at its top.
  final ScrollController _gridScroll = ScrollController();

  Timer? _autoRefresh;

  /// The reference waits for the foreground transition to settle, then skips
  /// the pass when a refresh just completed.
  static const Duration _resumeRefreshDelay = Duration(milliseconds: 450);
  static const Duration _resumeRefreshStaleAfter = Duration(seconds: 15);

  Timer? _resumeRefresh;

  /// When a refresh last completed; a resume inside
  /// [_resumeRefreshStaleAfter] does not repeat it.
  DateTime? _lastRefreshAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // A change from the settings surface re-arms the clock in place.
    ref.listenManual(followsAutoRefreshProvider, (_, _) {
      _syncTimer();
      if (!ref.read(followsAutoRefreshProvider).onResume) _cancelResumeRefresh();
    });
    // The toolbar's word narrows the shown follows in place; a new word
    // restarts the slice at its top.
    ref.listenManual(favoritesInlineSearchProvider, (_, _) {
      if (mounted) _jumpToTop();
    });
    // The group and the platform can now change from the phone's top bar as
    // well as from this page; either way a new slice starts at its top.
    ref.listenManual(favoritesViewProvider, (_, _) {
      if (mounted) _jumpToTop();
    });
    _syncTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoRefresh?.cancel();
    _cancelResumeRefresh();
    _gridScroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A backgrounded page does not need its clock or a pending resume pass.
    // The platform delivers the callback wherever the frame happens to be,
    // and a page being torn down is still registered for that moment: the
    // work waits for the frame's end, and a dead page keeps its hands off
    // the providers.
    unawaited(
      Future.microtask(() {
        // The state's own mounted: the microtask lands after the frame, and a
        // page already gone has nothing left to sync.
        if (!mounted) return;
        if (state == AppLifecycleState.resumed) {
          _syncTimer();
          _scheduleResumeRefresh();
        } else {
          _cancelResumeRefresh();
        }
      }),
    );
  }

  /// Arms the reference's one-shot foreground refresh. It is independent of
  /// the periodic clock: the switch defaults on even with auto refresh off.
  void _scheduleResumeRefresh() {
    _cancelResumeRefresh();
    if (!ref.read(followsAutoRefreshProvider).onResume) return;
    final last = _lastRefreshAt;
    if (last != null && DateTime.now().difference(last) < _resumeRefreshStaleAfter) return;
    _resumeRefresh = Timer(_resumeRefreshDelay, () {
      _resumeRefresh = null;
      if (!mounted || _refreshing) return;
      unawaited(_refresh(ref.read(followsProvider).rooms, showProgress: false));
    });
  }

  void _cancelResumeRefresh() {
    _resumeRefresh?.cancel();
    _resumeRefresh = null;
  }

  /// Re-arms the auto refresh after the choice or the page changed: a new
  /// interval replaces the running clock, an off choice stops it.
  void _syncTimer() {
    final choice = ref.read(followsAutoRefreshProvider);
    _autoRefresh?.cancel();
    if (!choice.enabled) return;
    _autoRefresh = Timer.periodic(Duration(minutes: choice.minutes), (_) {
      if (!mounted || _refreshing) return;
      // The clock keeps every follow current, whatever tab is shown (the
      // reference's `autoRefreshFavorite`). The pass is not quiet: a room
      // newly on air announces through the alert observer, once per
      // broadcast — the shared tracker keeps the next check from saying it
      // again.
      unawaited(_refresh(ref.read(followsProvider).rooms, showProgress: false));
    });
  }

  /// The platform shown, falling back to "all" when its last follow left.
  String _visiblePlatform(List<LiveRoom> rooms) {
    final platform = ref.read(favoritesViewProvider).platform;
    if (platform == kAllPlatforms) return kAllPlatforms;
    final platforms = followPlatformTabs(rooms, ref.read(sitesDisplayProvider.notifier).visibleIds());
    return platforms.contains(platform) ? platform : kAllPlatforms;
  }

  /// Refreshes the visible platform and group (the reference's
  /// `refreshVisible`). An empty group refreshes its platform instead: the
  /// refresh is what moves a room into the group, so refreshing nothing
  /// would leave the empty state's button dead.
  Future<void> _runRefresh() async {
    // A press routed here after the page left reads nothing.
    if (!mounted) return;
    final rooms = ref.read(followsProvider).rooms;
    final group = ref.read(favoritesViewProvider).group;
    final platform = _visiblePlatform(rooms);
    final scope = platform == kAllPlatforms ? null : platform;
    final slice = [
      for (final room in rooms)
        if (onFollowPlatform(room, scope) && (group == null || followGroupOf(room) == group)) room,
    ];
    final targets = slice.isEmpty
        ? [
            for (final room in rooms)
              if (onFollowPlatform(room, scope)) room,
          ]
        : slice;
    await _refresh(targets, showProgress: true);
  }

  Future<void> _refresh(List<LiveRoom> targets, {required bool showProgress}) async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      if (showProgress) {
        _progress = 0;
        _progressPaintedAt = null;
      }
    });
    try {
      final failed = await ref
          .read(followsProvider.notifier)
          .refreshRooms(
            targets,
            onProgress: showProgress ? _onRefreshProgress : null,
            // A manual pass is one the viewer is watching: no alerts, and
            // the failure cooldown does not keep a room they asked about
            // from being asked again.
            quiet: showProgress,
            bypassCooldown: showProgress,
          );
      if (showProgress && failed > 0 && mounted) {
        showDsToast(
          context: context,
          title: context.t.favorites.refreshFailed(count: failed),
          status: DsStatus.danger,
        );
      }
    } on Object catch (error) {
      // A pass that died whole (the store write refused) says so once:
      // every caller rides in unawaited, and a silent stop would leave the
      // viewer reading hours-old states as current.
      appLog.forCategory('follows.refresh').warning('follow refresh pass failed', fields: {'error': '$error'});
      if (mounted && showProgress) {
        showDsToast(context: context, title: context.t.favorites.refreshPassFailed, status: DsStatus.danger);
      }
    } finally {
      _lastRefreshAt = DateTime.now();
      if (mounted) {
        setState(() {
          _refreshing = false;
          _progress = null;
          _progressPaintedAt = null;
        });
      }
    }
  }

  void _onRefreshProgress(int done, int total) {
    if (!mounted) return;
    final at = DateTime.now();
    final last = _progressPaintedAt;
    if (last != null && done < total && at.difference(last) < const Duration(milliseconds: 200)) return;
    _progressPaintedAt = at;
    setState(() => _progress = total == 0 ? 1 : done / total);
  }

  /// Switches the group; the slice starts on its first page.
  void _selectGroup(LiveFollowGroup? group) => ref.read(favoritesViewProvider.notifier).selectGroup(group);

  /// Switches the platform; the slice starts on its first page.
  void _selectPlatform(String platform) => ref.read(favoritesViewProvider.notifier).selectPlatform(platform);

  void _jumpToTop() {
    if (_gridScroll.hasClients) _gridScroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final follows = ref.watch(followsProvider);
    final layout = ref.watch(browseLayoutProvider);
    final browse = ref.watch(browseSettingsProvider);
    // The page size follows the platform tab, which resets the page itself;
    // nothing re-slices from the settings surface any more.
    // A platform switched off, or the order dragged, in the settings
    // surface reorders the tabs.
    ref
      ..watch(sitesDisplayProvider)
      ..watch(sitesOrderProvider);
    if (!follows.ready) {
      // A failed database open or a broken store says so,
      // with the retry that re-opens the repository once the other
      // instance is gone.
      if (follows.error != null) {
        return Center(
          child: DsEmptyState(
            icon: const DsIcon(DsIcons.cloudOff),
            title: Text(t.favorites.openFailedTitle),
            description: Text(follows.error!),
            actions: [
              DsButton(
                onPressed: () {
                  ref
                    ..invalidate(followRepositoryProvider)
                    ..invalidate(followsProvider);
                },
                child: Text(t.common.retry),
              ),
            ],
          ),
        );
      }
      // The feed's own skeleton: the same measure the real wall takes, so
      // the rooms' arrival only fills the tiles (the grid measures itself).
      // The wall's browse spacing included — a skeleton at the grid's own
      // defaults would lay different gaps and reflow every tile on arrival
      // (the history page's skeleton keeps the same parity).
      return CardGrid<LiveRoom>(
        items: const [],
        layout: layout,
        listMatchesGridWidth: true,
        // The follows rows carry their tags, so the list is a line taller
        // than a plain room row.
        listMainAxisExtent: kRoomCardListTagsHeight,
        crossSpacing: browse.crossSpacing,
        mainSpacing: browse.mainSpacing,
        isLoading: true,
        itemBuilder: (_, _) => const SizedBox.shrink(),
      );
    }
    if (follows.rooms.isEmpty) {
      // Nothing followed at all: the one useful next step is finding a
      // room, so the empty page opens the search.
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.heart),
          title: Text(t.favorites.emptyTitle),
          description: Text(t.favorites.emptyDescription),
          actions: [
            DsButton(
              variant: DsButtonVariant.primary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.search, size: 16),
              onPressed: () => const SearchRoute().go(context),
              child: Text(t.favorites.searchLive),
            ),
          ],
        ),
      );
    }

    final platformTabs = followPlatformTabs(follows.rooms, ref.read(sitesDisplayProvider.notifier).visibleIds());
    final view = ref.watch(favoritesViewProvider);
    final group = view.group;
    final platform = platformTabs.contains(view.platform) ? view.platform : kAllPlatforms;
    final tags = ref.watch(followTagsProvider);
    // A tag removed while selected falls back to every tag rather than
    // showing an empty page nobody can explain.
    final selectedTag = tags.any((tag) => tag.id == view.tag) ? view.tag : null;
    final tagNames = {for (final tag in tags) tag.id: tag.name};
    final counts = ref.watch(favoritesGroupCountsProvider);
    final total = ref.watch(favoritesTotalProvider);
    // The view's three cuts and the toolbar's word are applied upstream —
    // the page reads a finished list.
    final rooms = ref.watch(favoritesListedRoomsProvider);
    // The toolbar's word reads as typed; the matching itself is case-blind.
    final inlineWord = ref.watch(favoritesInlineSearchProvider);
    final query = (inlineWord ?? '').toLowerCase();
    // The feed pages the loaded follows locally — the popular page's rule:
    // a wide window pages by number, a narrow one appends and pulls to
    // refresh. The page is measured in the shown platform's own feed window
    // (see [roomFeedRequestSize]), so a page is one refresh's worth of rooms
    // rather than a number the viewer sets. A new slice (group, platform,
    // tag or word) is a new feed, starting on its first page. The key rides
    // in storage (the popular page's rule): a PageStorageKey is the only
    // thing keepScrollOffset restores through, and a ValueKey would drop
    // the wall back to its head on every page remount.
    final pageSize = roomFeedRequestSize(platform);
    final sliceKey = PageStorageKey('follows-$platform-${group?.name}-$selectedTag-$query');

    Widget cardFor(LiveRoom room, {bool listRow = false}) {
      final names = [for (final id in room.local.tagIds) ?tagNames[id]];
      void open() =>
          openRoom(context, platform: room.ref.platform, roomId: room.ref.roomId, room: room, playlist: rooms);
      // The card's own menu already carries open, share, links, unfollow
      // and the tags; the page adds nothing of its own.
      return RoomCardMenu(
        room: room,
        onOpen: open,
        child: RoomCard(
          room: room,
          listRow: listRow,
          tags: names,
          onOpen: open,
          livePreview: true,
          // Every room here is followed by definition, so the per-card
          // heart would repeat the page's premise on every tile; the
          // card's menu keeps unfollow.
          showFollowState: false,
        ),
      );
    }

    // The shell decides how the page's width reads (see PageLayoutScope).
    // The text-scale clause is the other pages' rule: a line scaled past
    // 21 reads narrow too, so the head's verbs fold the same way and the
    // toolbar row keeps its one-line shape.
    final narrow = PageLayoutScope.isNarrow(context) || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
    // The narrow head keeps the refresh alone: the platform switch stays on
    // the chips row (whose wall chevron opens the picker), and the layout
    // switch moved into the filter panel the tab row's funnel opens — one
    // entry per verb, no ⋯ menu repeating what the page already shows.
    final narrowActions = narrow
        ? <Widget>[_RefreshButton(refreshing: _refreshing, onRefresh: _runRefresh)]
        : const <Widget>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (narrow)
          PageHeadActionsScope(owner: NavigationItem.favorites, actions: narrowActions, child: const SizedBox.shrink()),
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              // One toolbar line level with the categories: the group
              // tabs, then the platform row's controls — the wall chevron
              // and the grid switch (a small screen folds those two into
              // its 更多) — and the refresh at the end.
              Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(
                    child: DsTabs<LiveFollowGroup?>(
                      value: group,
                      onChanged: _selectGroup,
                      tabs: [
                        // The reference's order: live, replay, offline, all.
                        // Each count rides as a badge on the label — a
                        // deliberate deviation from the kit's DsCount slot
                        // so the tabs wear what every other count in the
                        // app wears (see _TabCountBadge).
                        DsTab<LiveFollowGroup?>(
                          value: LiveFollowGroup.live,
                          label: _TabCountBadge(t.favorites.statusLiveNow, counts[LiveFollowGroup.live]),
                        ),
                        DsTab<LiveFollowGroup?>(
                          value: LiveFollowGroup.replay,
                          label: _TabCountBadge(t.favorites.statusReplay, counts[LiveFollowGroup.replay]),
                        ),
                        DsTab<LiveFollowGroup?>(
                          value: LiveFollowGroup.offline,
                          label: _TabCountBadge(t.favorites.statusOfflineNow, counts[LiveFollowGroup.offline]),
                        ),
                        DsTab<LiveFollowGroup?>(value: null, label: _TabCountBadge(t.favorites.statusAll, total)),
                      ],
                    ),
                  ),
                  // The narrow toolbar's two filters — the tag picker and the
                  // layout switch — live in one panel behind this funnel; the
                  // platform row keeps its own chips below.
                  if (narrow)
                    DsTooltip(
                      excludeFromSemantics: true,
                      message: t.common.filter,
                      child: DsButton.icon(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        semanticLabel: t.common.filter,
                        onPressed: () => unawaited(_openFilterPanel(context)),
                        icon: const DsIcon(DsIcons.listFilter, size: 16),
                      ),
                    ),
                  if (!narrow)
                    PlatformWallButton(
                      platforms: [kAllPlatforms, ...platformTabs],
                      current: platform,
                      nameOf: _platformName,
                      iconOf: (id) => id == kAllPlatforms
                          ? null
                          // A read, not a watch: the callback runs inside the
                          // wall button's own build, where a registration
                          // would land outside this page's build bookkeeping
                          // (the narrow actions' twin below reads too). The
                          // page rebuilds re-run it regardless.
                          : localizedSiteIcon(ref.read(sitesProvider).getById(id), size: 32),
                      onChanged: _selectPlatform,
                      onManagePlatforms: () =>
                          openSettingsSectionStandalone(context, ref, SettingsSection.sitesDisplay),
                      countOf: (id) =>
                          followCount(follows.rooms, platform: id == kAllPlatforms ? null : id, group: group),
                    ),
                  if (!narrow) const LayoutToggle(),
                  if (!narrow) _RefreshButton(refreshing: _refreshing, onRefresh: _runRefresh),
                ],
              ),
              // The platform tabs, the row under them: names and counts
              // alone, the controls living on the line above. A narrow row
              // keeps the wall chevron — the head no longer carries a
              // switch-platform verb, and the wall is where platforms are
              // managed.
              PlatformTabRow(
                platforms: [kAllPlatforms, ...platformTabs],
                current: platform,
                nameOf: _platformName,
                semanticLabel: t.navigation.favorites,
                countOf: (id) => followCount(follows.rooms, platform: id == kAllPlatforms ? null : id, group: group),
                showPlatformWall: narrow,
                showLayoutToggle: false,
                onManagePlatforms: () => openSettingsSectionStandalone(context, ref, SettingsSection.sitesDisplay),
                onChanged: _selectPlatform,
              ),
              // A narrow feed keeps the tag row off the page: its picker is
              // the filter panel's row, where a long tag list scrolls instead
              // of wrapping the toolbar. A wide feed still shows the chips.
              if (tags.isNotEmpty && !narrow)
                DsChoiceChips<String?>(
                  value: selectedTag,
                  onChanged: (value) => ref.read(favoritesViewProvider.notifier).selectTag(value),
                  semanticLabel: t.favorites.tagsFilter,
                  options: [
                    DsChipOption(value: null, label: Text(t.favorites.allTags)),
                    for (final tag in tags) DsChipOption(value: tag.id, label: Text(tag.name)),
                  ],
                ),
              // The toolbar's word in force, worded over the page like the
              // history page words its filter: what is being narrowed, and
              // the one control that widens it again.
              if (inlineWord != null && inlineWord.isNotEmpty)
                DsAlert(
                  title: Text(t.favorites.inlineMatches(query: inlineWord, count: rooms.length)),
                  action: DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.x, size: 14),
                    onPressed: () => ref.read(favoritesInlineSearchProvider.notifier).clear(),
                    child: Text(t.favorites.inlineReset),
                  ),
                ),
              // The tag filter's word, worded like the inline search's: what
              // is being narrowed, and the one control that widens it again
              // (a tag filtered to zero reads as a broken page otherwise).
              if (selectedTag case final tag?)
                DsAlert(
                  title: Text(t.favorites.tagMatches(name: tagNames[tag] ?? tag, count: rooms.length)),
                  action: DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.x, size: 14),
                    onPressed: () => ref.read(favoritesViewProvider.notifier).selectTag(null),
                    child: Text(t.favorites.tagReset),
                  ),
                ),
              if (_progress case final progress?)
                DsProgressBar(
                  value: progress,
                  semanticLabel: t.favorites.refresh,
                  style: const DsProgressBarStyle(height: 4),
                ),
            ],
          ),
        ),
        Expanded(
          child: rooms.isEmpty
              ? query.isNotEmpty
                    ? Center(
                        child: DsEmptyState(
                          icon: const DsIcon(DsIcons.searchX),
                          title: Text(t.favorites.inlineEmptyTitle),
                          description: Text(t.favorites.inlineEmptyHint),
                          actions: [
                            DsButton(
                              variant: DsButtonVariant.primary,
                              size: DsSize.sm,
                              onPressed: () => ref.read(favoritesInlineSearchProvider.notifier).clear(),
                              child: Text(t.favorites.inlineReset),
                            ),
                          ],
                        ),
                      )
                    : selectedTag != null
                    ? Center(
                        // A tag that no room on this slice carries: the
                        // refresh cannot change that, so the way out is the
                        // same reset the word above carries.
                        child: DsEmptyState(
                          icon: const DsIcon(DsIcons.tag),
                          title: Text(t.favorites.tagEmptyTitle),
                          description: Text(t.favorites.tagEmptyHint),
                          actions: [
                            DsButton(
                              variant: DsButtonVariant.primary,
                              size: DsSize.sm,
                              onPressed: () => ref.read(favoritesViewProvider.notifier).selectTag(null),
                              child: Text(t.favorites.tagReset),
                            ),
                          ],
                        ),
                      )
                    : Center(
                        child: _EmptySlice(
                          group: group,
                          offlineCount: counts[LiveFollowGroup.offline] ?? 0,
                          refreshing: _refreshing,
                          onShowOffline: () => _selectGroup(LiveFollowGroup.offline),
                          onRefresh: _runRefresh,
                        ),
                      )
              : PagedCardGrid<LiveRoom>(
                  key: sliceKey,
                  items: rooms,
                  pageSize: pageSize,
                  hasMore: false,
                  isLoading: false,
                  onLoadMore: () async {},
                  // The pull is the header's refresh: the shown follows
                  // asked again, the progress bar over the tabs.
                  onRefresh: _runRefresh,
                  layout: layout,
                  crossSpacing: browse.crossSpacing,
                  mainSpacing: browse.mainSpacing,
                  listMatchesGridWidth: true,
                  listMainAxisExtent: kRoomCardListTagsHeight,
                  listItemBuilder: (context, room) => cardFor(room, listRow: true),
                  scrollController: _gridScroll,
                  itemBuilder: (context, room) => cardFor(room),
                ),
        ),
      ],
    );
  }

  String _platformName(String id) {
    if (id == kAllPlatforms) return context.t.favorites.statusAll;
    final site = ref.read(sitesProvider).getById(id);
    return site == null ? id : localizedSiteName(site);
  }

  /// The narrow feed's filter panel: the tag picker's door and the layout
  /// switch — what the tool row cannot show without a second band of chips.
  /// The status tabs and the platform chips keep their own homes.
  Future<void> _openFilterPanel(BuildContext context) {
    final t = context.t;
    return showAppPanel<void>(
      context: context,
      builder: (_) => AppPanel(
        title: Text(t.common.filter),
        minChildHeight: 0,
        child: Consumer(
          builder: (context, ref, _) {
            final tags = ref.watch(followTagsProvider);
            final selected = ref.watch(favoritesViewProvider.select((view) => view.tag));
            final names = {for (final tag in tags) tag.id: tag.name};
            final tag = selected != null && names.containsKey(selected) ? selected : null;
            return DsListSection(
              children: [
                if (tags.isNotEmpty)
                  DsListRow(
                    leading: const DsIcon(DsIcons.tag),
                    title: Text(t.favorites.tagsFilter),
                    detail: Text(tag == null ? t.favorites.allTags : names[tag]!),
                    showChevron: true,
                    onPressed: () => unawaited(_openTagPicker(context)),
                  ),
                const LayoutFilterRow(),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Every tag of the viewer's own, the one in force ticked. A long list
  /// scrolls inside the panel; a pick lands back on the filter panel with
  /// its row's value moved (the panel below watches the same view).
  Future<void> _openTagPicker(BuildContext context) {
    final t = context.t;
    return showAppPanel<void>(
      context: context,
      builder: (_) => AppPanel(
        title: Text(t.favorites.tagsFilter),
        minChildHeight: 0,
        child: Consumer(
          builder: (context, ref, _) {
            final tags = ref.watch(followTagsProvider);
            final selected = ref.watch(favoritesViewProvider.select((view) => view.tag));
            void pick(String? id) {
              ref.read(favoritesViewProvider.notifier).selectTag(id);
              Navigator.of(context).pop();
            }

            return DsListSection(
              children: [
                DsListRow(
                  title: Text(t.favorites.allTags),
                  selected: selected == null,
                  trailing: selected == null ? const DsIcon(DsIcons.check, size: 16) : null,
                  onPressed: () => pick(null),
                ),
                for (final tag in tags)
                  DsListRow(
                    title: Text(tag.name),
                    selected: selected == tag.id,
                    trailing: selected == tag.id ? const DsIcon(DsIcons.check, size: 16) : null,
                    onPressed: () => pick(tag.id),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The empty state of one group on the shown platform: the group's title,
/// a refresh, and — when offline follows exist elsewhere — the hint and
/// button that switch to them (the reference's "view offline").
final class _EmptySlice extends StatelessWidget {
  const _EmptySlice({
    required this.group,
    required this.offlineCount,
    required this.refreshing,
    required this.onShowOffline,
    required this.onRefresh,
  });

  final LiveFollowGroup? group;
  final int offlineCount;
  final bool refreshing;
  final VoidCallback onShowOffline;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final canShowOffline = group != LiveFollowGroup.offline && offlineCount > 0;
    final title = switch (group) {
      LiveFollowGroup.live => t.favorites.emptyLiveTitle,
      LiveFollowGroup.replay => t.favorites.emptyReplayTitle,
      LiveFollowGroup.offline => t.favorites.emptyOfflineTitle,
      null => t.favorites.emptyTitle,
    };
    return Center(
      child: DsEmptyState(
        icon: DsIcon(group == LiveFollowGroup.offline ? DsIcons.eyeOff : DsIcons.heart),
        title: Text(title),
        description: Text(canShowOffline ? t.favorites.emptyOfflineHint : t.favorites.emptyGroupHint),
        actions: [
          if (canShowOffline)
            DsButton(
              variant: DsButtonVariant.primary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.eyeOff, size: 16),
              onPressed: onShowOffline,
              child: Text(t.favorites.showOffline),
            ),
          DsButton(
            variant: canShowOffline ? DsButtonVariant.secondary : DsButtonVariant.primary,
            size: DsSize.sm,
            onPressed: refreshing ? null : onRefresh,
            child: Text(t.favorites.refresh),
          ),
        ],
      ),
    );
  }
}

/// The header's refresh button: a spinner while the refresh runs.
final class _RefreshButton extends StatelessWidget {
  const _RefreshButton({required this.refreshing, required this.onRefresh});

  final bool refreshing;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return DsTooltip(
      // Hover-reveal: the semantic label alone never reaches a pointer.
      // The button already speaks its own label; the tip is for the
      // pointer, not a second thing to hear.
      excludeFromSemantics: true,
      message: context.t.favorites.refresh,
      child: DsButton.icon(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: context.t.favorites.refresh,
        loading: refreshing,
        onPressed: refreshing ? null : () => unawaited(onRefresh()),
        icon: const DsIcon(DsIcons.refreshCw, size: 16),
      ),
    );
  }
}

/// A tab's words with the page's count as a badge. The kit's own tab slot
/// ([DsTab.count]) renders a neutral [DsCount] and reads differently from
/// the badge every other count in the app wears — the tabs deliberately
/// deviate to match those, and the words sit in the same label row, so the
/// number still reads in the tab's context.
final class _TabCountBadge extends StatelessWidget {
  const _TabCountBadge(this.name, this.count);

  final String name;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s6,
      children: [
        Text(name),
        if (count != null && count! > 0)
          DsBadge(label: Text('$count'), dot: false, style: const DsBadgeStyle(height: 18)),
      ],
    );
  }
}
