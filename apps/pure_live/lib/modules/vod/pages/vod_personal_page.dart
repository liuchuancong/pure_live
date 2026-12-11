import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/app/app.dart' show BrowseSettings, browseSettingsProvider;
import 'package:pure_live/features/account/account.dart' show showBilibiliWebLoginPage;
import 'package:pure_live/features/account/bilibili/bilibili_web_cookies.dart' show bilibiliWebLoginAvailable;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart';
import 'package:pure_live/modules/vod/widgets/vod_toolbar.dart' show VodFeedAction, VodFeedToolbar, kVodFeedTabsStyle;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show
        VodSeasonCard,
        VodStatePane,
        VodVideoCard,
        kVodCardInfoExtent,
        kVodSeasonCardInfoExtent,
        kVodSeasonTileAspect,
        vodPosterExtentForWidth;
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

/// The video station's 个人 page: the four lists the reference offers.
enum VodPersonalTab {
  /// The signed-in viewer's 稍后再看 list, as the platform holds it.
  toView,

  /// The platform's watch history, newest watched moment first.
  history,

  /// The viewer's favourite folders and their contents, as the platform
  /// holds them.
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

  /// Whether the list lives on the platform and needs a sign-in. All four
  /// do now — 历史 and 收藏 read the station's own records, not a shelf
  /// this device writes.
  bool get needsLogin => true;
}

/// The station's personal page: 稍后再看 / 历史 / 收藏 / 追番.
///
/// All four are the platform's lists (a sign-in is asked for each), read
/// through the client the way the reference client reads them. Nothing here
/// borrows the live rooms' favourites or history, and the player's own
/// checkpoints stay the resume source of truth without being a browsing
/// shelf.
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

  /// The season type the 追番 tab lists: 1 番剧, 2 影视.
  int _seasonType = 1;

  /// The 收藏 tab's chosen folder; null reads as the platform's first
  /// folder — the shelf the station's own page opens on.
  int? _favFolderId;

  /// The 稍后再看 list's scroll: the head's reload replaces the whole wall,
  /// and a replaced reading is read from its top (the pgc page's
  /// reload-to-top rule) — the controller is how the page gets there.
  final ScrollController _toViewScroll = ScrollController();

  /// The 历史 wall's scroll: the head's reload replaces the whole wall,
  /// and a replaced reading is read from its top (the pgc page's
  /// reload-to-top rule) — the controller is how the page gets there.
  final ScrollController _historyScroll = ScrollController();

  /// The 追番 wall's scrolls, one per season type like the pgc page keeps.
  final Map<int, ScrollController> _followingScrolls = {};

  /// The 收藏 grid's scrolls, one per folder like the 追番 wall's per type.
  final Map<int, ScrollController> _favScrolls = {};

  /// The 追番 wall's scroll for [type], created on first use.
  ScrollController _followingScrollOf(int type) => _followingScrolls.putIfAbsent(type, ScrollController.new);

  /// The 收藏 grid's scroll for [folderId], created on first use.
  ScrollController _favScrollOf(int folderId) => _favScrolls.putIfAbsent(folderId, ScrollController.new);

  @override
  void initState() {
    super.initState();
    _clearInlineFilter();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openRemoteIfNeeded());
  }

  @override
  void dispose() {
    _toViewScroll.dispose();
    _historyScroll.dispose();
    for (final scroller in _followingScrolls.values) {
      scroller.dispose();
    }
    for (final scroller in _favScrolls.values) {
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
    // initState and didUpdateWidget reach here too, and a provider must not
    // move while the tree builds — the drop waits for the frame, the shell's
    // own rule when a menu change drops a page's word.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(inlineFilterProvider(NavigationItem.vodPersonal).notifier).clear();
    });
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

  /// A season history row names its episode, not the season page it belongs
  /// to; the episode's own answer supplies the door.
  Future<void> _openSeasonOfEpisode(VodHistoryItem item) async {
    if (item.epid <= 0) return;
    try {
      final detail = await ref.read(vodClientProvider).seasonByEpisode(epid: item.epid);
      if (!mounted) return;
      _openSeason(detail.seasonId);
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: context.t.common.loadFailed, status: DsStatus.danger);
    }
  }

  /// Asks the platform list the screen is on for its first page when it has
  /// not been read: each of the three shelves loads on its own watch, so a
  /// guest opening the page fetches nothing and a signed-in viewer fetches
  /// one list, not four.
  void _openRemoteIfNeeded() {
    if (!mounted) return;
    if (!(ref.read(vodAccountProvider).value?.isLogin ?? false)) return;
    switch (_tab) {
      case VodPersonalTab.toView:
        break;
      case VodPersonalTab.history:
        final state = ref.read(vodWatchHistoryProvider);
        if (!state.loaded && !state.loading) unawaited(ref.read(vodWatchHistoryProvider.notifier).open());
      case VodPersonalTab.favourites:
        final folderId = _favFolderId ?? ref.read(vodFavFoldersProvider).value?.firstOrNull?.id;
        if (folderId == null) return;
        final state = ref.read(vodFavResourcesProvider(folderId));
        if (!state.loaded && !state.loading) {
          unawaited(ref.read(vodFavResourcesProvider(folderId).notifier).open());
        }
      case VodPersonalTab.following:
        final state = ref.read(vodFollowingProvider(_seasonType));
        if (!state.loaded && !state.loading) unawaited(ref.read(vodFollowingProvider(_seasonType).notifier).open());
    }
  }

  void _selectTab(VodPersonalTab tab) {
    if (_tab == tab) return;
    _clearInlineFilter();
    setState(() => _tab = tab);
    WidgetsBinding.instance.addPostFrameCallback((_) => _openRemoteIfNeeded());
  }

  /// Asks the list the head is showing again — every tab reads the platform
  /// now, so every tab answers to the head's reload.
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
      case VodPersonalTab.history:
        final landed = await ref.read(vodWatchHistoryProvider.notifier).refresh();
        if (!landed || !mounted) return;
        await _toTop(_historyScroll);
      case VodPersonalTab.favourites:
        final folderId = _favFolderId;
        if (folderId == null) return;
        final landed = await ref.read(vodFavResourcesProvider(folderId).notifier).refresh();
        if (!landed || !mounted) return;
        await _toTop(_favScrollOf(folderId));
      case VodPersonalTab.following:
        final landed = await ref.read(vodFollowingProvider(_seasonType).notifier).refresh();
        if (!landed || !mounted) return;
        await _toTop(_followingScrollOf(_seasonType));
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
          WidgetsBinding.instance.addPostFrameCallback((_) => _openRemoteIfNeeded());
        }
      },
    ),
  );

  /// The station's watch history as the walls' card grid: one video card per
  /// record, the same face the 稍后再看 shelf and the search results wear,
  /// and the cursor paging behind the pager — a wide window turns display
  /// pages and asks the source for the next block past the hand, a narrow
  /// one scrolls the appending feed.
  Widget _historyTab(VodWatchHistoryState? state, String? filter, {required BrowseSettings browse}) {
    final t = context.t;
    final items = state?.items ?? const <VodHistoryItem>[];
    final failure = state?.error == null ? null : vodFailureText(state?.error);
    // No early skeleton: the grid draws its own card-wall skeleton under an
    // empty hand, the same tiles the loaded records will take — the loading
    // face is the content's shape, not a stranger's.
    return PagedCardGrid<VodHistoryItem>(
      // The toolbar's word rides along: it re-slices the loaded records in
      // place, so a deep offset under one word is not a position under the
      // next (the module walls' slot rule).
      key: PageStorageKey('vod-personal-history-$filter'),
      scrollController: _historyScroll,
      items: items,
      itemFilter: (item) =>
          inlineFilterKeeps(filter, [item.title, ?item.uploaderName.isEmpty ? null : item.uploaderName]),
      // The source's block is the display page's size: a turned page past
      // the hand asks the cursor for the next block of the same shape.
      pageSize: 20,
      crossSpacing: browse.crossSpacing,
      mainSpacing: browse.mainSpacing,
      isLoading: state?.loading ?? true,
      hasMore: state?.hasMore ?? false,
      onLoadMore: () => ref.read(vodWatchHistoryProvider.notifier).loadMore(),
      error: failure,
      refreshError: failure,
      onRetry: () => unawaited(
        (state?.loaded ?? false)
            ? ref.read(vodWatchHistoryProvider.notifier).retry()
            : ref.read(vodWatchHistoryProvider.notifier).open(),
      ),
      emptyIcon: DsIcons.history,
      emptyTitle: filter != null && items.isNotEmpty ? t.common.empty : t.vod.historyEmptyTitle,
      emptyDescription: filter != null && items.isNotEmpty ? t.vod.noResultsDescription : t.vod.historyEmptyDescription,
      itemBuilder: (context, item) => VodVideoCard(
        video: _historyVideo(item),
        onOpen: () => item.isArchive ? _open(item.bvid) : unawaited(_openSeasonOfEpisode(item)),
        preview: true,
      ),
    );
  }

  /// The record as the card face draws it: the archive's own names, or the
  /// episode's when the row is a season's.
  VodVideo _historyVideo(VodHistoryItem item) => VodVideo(
    id: item.bvid.isEmpty ? 'pgc-${item.epid}' : item.bvid,
    bvid: item.bvid.isEmpty ? null : item.bvid,
    aid: item.aid > 0 ? item.aid : null,
    title: item.title,
    coverUrl: item.cover.isEmpty ? null : item.cover,
    uploader: item.uploaderName.isEmpty ? null : item.uploaderName,
    uploaderAvatar: item.uploaderFace.isEmpty ? null : item.uploaderFace,
  );

  /// The 收藏 tab: the folders as chips over the chosen folder's videos, the
  /// reference client's own shelf shape — the chips pick, the grid reads,
  /// and the first folder is the one the station's page opens on.
  Widget _favouritesTab({
    required AsyncValue<List<VodFavFolder>>? folders,
    required VodFavResourcesState? resources,
    required int? folderId,
    required double inset,
    required String? filter,
    required BrowseSettings browse,
  }) {
    final t = context.t;
    final list = folders?.value ?? const <VodFavFolder>[];
    final videos = resources?.videos ?? const <VodVideo>[];
    final failure = resources?.error == null ? null : vodFailureText(resources?.error);
    final emptyTitle = filter != null && videos.isNotEmpty ? t.common.empty : t.vod.favouritesEmptyTitle;
    final emptyDescription = filter != null && videos.isNotEmpty
        ? t.vod.noResultsDescription
        : t.vod.favouritesEmptyDescription;
    // The station answered with no folder at all: the shelf has nothing to
    // pick and the grid nothing to read — say so instead of spinning a
    // skeleton no answer will ever fill.
    if ((folders?.hasValue ?? false) && list.isEmpty) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.heart),
          title: Text(t.vod.favouritesNoFoldersTitle),
          description: Text(t.vod.favouritesNoFoldersDescription),
        ),
      );
    }
    // A folder list that failed leaves no folder to pick either: the same
    // lesson as the empty answer, with the way back.
    if (folders?.hasError ?? false) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.cloudOff),
          title: Text(t.common.loadFailed),
          description: Text(vodFailureText(folders?.error)),
          actions: [DsButton(onPressed: () => ref.invalidate(vodFavFoldersProvider), child: Text(t.common.retry))],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (filter != null) _inlineFilterBar(filter),
        if (list.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            // The folders read across: a shelf of names wants one line, and
            // a narrow window scrolls it instead of stacking rows on a
            // list that is already tall. The row fills the gutter, so the
            // shelf starts where the toolbar and the wall start.
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: DsSpace.s8,
                children: [
                  for (final folder in list)
                    DsChip(
                      label: Text(folder.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      selected: folder.id == folderId,
                      semanticLabel: folder.title,
                      onChanged: (_) => setState(() => _favFolderId = folder.id),
                    ),
                ],
              ),
            ),
          ),
        Expanded(
          child: PagedCardGrid<VodVideo>(
            // Tabs swap whole subtrees, so the pager's page rides its
            // own PageStorageKey (the module pages' rule); the key
            // switches reset it on a folder change the way the 追番
            // wall's does on a type change. The grid's own card-wall
            // skeleton stands in while the first ask is in the air.
            key: PageStorageKey('vod-personal-favourites-$folderId-$filter'),
            scrollController: folderId == null ? null : _favScrollOf(folderId),
            items: videos,
            itemFilter: (video) => inlineFilterKeeps(filter, [video.title, ?video.uploader]),
            pageSize: 20,
            infoExtent: kVodCardInfoExtent,
            crossSpacing: browse.crossSpacing,
            mainSpacing: browse.mainSpacing,
            isLoading: resources?.loading ?? true,
            hasMore: resources?.hasMore ?? false,
            onLoadMore: () =>
                folderId == null ? Future.value() : ref.read(vodFavResourcesProvider(folderId).notifier).loadMore(),
            error: failure,
            refreshError: failure,
            onRetry: () {
              if (folderId == null) return;
              final controller = ref.read(vodFavResourcesProvider(folderId).notifier);
              unawaited((resources?.loaded ?? false) ? controller.retry() : controller.open());
            },
            emptyIcon: DsIcons.heart,
            emptyTitle: emptyTitle,
            emptyDescription: emptyDescription,
            itemBuilder: (context, video) =>
                VodVideoCard(video: video, onOpen: () => _open(video.bvid ?? video.id), preview: true),
          ),
        ),
      ],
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
    // The platform lists are asked on their first watch: read them only
    // while their own tab is the one on the screen, so a guest opening the
    // page fetches one list, not four.
    final watchLater = _tab == VodPersonalTab.toView ? ref.watch(vodWatchLaterProvider) : null;
    final followingState = _tab == VodPersonalTab.following && loggedIn
        ? ref.watch(vodFollowingProvider(_seasonType))
        : null;
    if (followingState != null && !followingState.loaded && !followingState.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openRemoteIfNeeded());
    }
    final followingSeasons = followingState?.seasons ?? const <VodSeason>[];
    final followingError = followingState?.error == null ? null : vodFailureText(followingState?.error);
    final followingLoading = followingState != null && !followingState.loaded && followingError == null;
    final historyState = _tab == VodPersonalTab.history && loggedIn ? ref.watch(vodWatchHistoryProvider) : null;
    if (historyState != null && !historyState.loaded && !historyState.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openRemoteIfNeeded());
    }
    final historyItems = historyState?.items ?? const <VodHistoryItem>[];
    final historyError = historyState?.error == null ? null : vodFailureText(historyState?.error);
    final favFolders = _tab == VodPersonalTab.favourites && loggedIn ? ref.watch(vodFavFoldersProvider) : null;
    final favFolderId = _favFolderId ?? favFolders?.value?.firstOrNull?.id;
    final favResources = _tab == VodPersonalTab.favourites && loggedIn && favFolderId != null
        ? ref.watch(vodFavResourcesProvider(favFolderId))
        : null;
    if (favResources != null && !favResources.loaded && !favResources.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openRemoteIfNeeded());
    }
    final favVideos = favResources?.videos ?? const <VodVideo>[];
    final favError = favResources?.error == null ? null : vodFailureText(favResources?.error);
    final toView = watchLater?.value ?? const <VodVideo>[];
    // The toolbar's word narrows the loaded lists in place.
    final personalFilter = ref.watch(inlineFilterProvider(NavigationItem.vodPersonal));
    final shownToView = [
      for (final video in toView)
        if (inlineFilterKeeps(personalFilter, [video.title, ?video.uploader])) video,
    ];
    final browse = ref.watch(browseSettingsProvider);
    // The page's usable width after the shared insets: the 追番 wall's tiles
    // measure from it (the pgc feed's own rule).
    final content = PageLayoutScope.contentWidthOf(context);
    final count = switch (_tab) {
      VodPersonalTab.toView => toView.length,
      VodPersonalTab.history => historyItems.length,
      VodPersonalTab.favourites => favVideos.length,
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
    ];
    // The count is an answer, not a placeholder: a tab whose first read is
    // still out — or came back refused with nothing to show — says nothing
    // rather than "共 0 部" jumping to its number (the uploader page's own
    // first-frame rule); a zero sitting over the failure panel would read
    // as an answer the panel denies.
    final firstLoad = switch (_tab) {
      VodPersonalTab.toView => ((watchLater?.isLoading ?? false) || (watchLater?.hasError ?? false)) && toView.isEmpty,
      VodPersonalTab.history =>
        (historyState == null || historyState.loading || historyError != null) && historyItems.isEmpty,
      VodPersonalTab.favourites =>
        (favResources == null || favResources.loading || favError != null) && favVideos.isEmpty,
      VodPersonalTab.following => (followingLoading || followingError != null) && followingSeasons.isEmpty,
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
          // entry and reload at its end — and on a narrow window one more
          // icon carrying the same. The rail already names this page, so
          // the head writes no title of its own over the lists, and the 追番
          // scope reads from this head instead of adding a second tab row
          // that pushes the list down.
          child: VodFeedToolbar(
            owner: NavigationItem.vodPersonal,
            tabs: DsTabs<VodPersonalTab>(
              value: _tab,
              onChanged: _selectTab,
              semanticLabel: t.vod.personalTitle,
              style: kVodFeedTabsStyle,
              tabs: [for (final tab in VodPersonalTab.values) DsTab(value: tab, label: Text(tab.label(t)))],
            ),
            // The walls here are card-only — the platform's lists read like
            // the 影视 wall, and no layout switch offers a second shape; the
            // head's reload re-asks whichever list is showing.
            showLayout: false,
            actions: actions,
            onRefresh: loggedIn ? _refreshCurrent : null,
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
              : !loggedIn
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
                          browse: browse,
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
                  VodPersonalTab.history => _historyTab(historyState, personalFilter, browse: browse),
                  VodPersonalTab.favourites => _favouritesTab(
                    folders: favFolders,
                    resources: favResources,
                    folderId: favFolderId,
                    inset: inset,
                    filter: personalFilter,
                    browse: browse,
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
                          // The poster shelf's own measure, the pgc wall's
                          // narrow tiles the settings' column pin raises.
                          cardExtent: vodPosterExtentForWidth(
                            content,
                            spacing: browse.crossSpacing,
                            pinned: browse.gridColumns,
                          ),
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

/// The platform's 稍后再看 wall: the archives the account carries, the
/// card walls' one form. The list is whole in hand, so the pager counts
/// its local pages; a failed refresh degrades to the banner over the kept
/// wall (the paged walls' own face), and the slot key rides the toolbar's
/// word.
final class _RemoteVideoList extends StatelessWidget {
  const _RemoteVideoList({
    required this.videos,
    required this.loading,
    required this.error,
    required this.browse,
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

  /// The spacing the viewer's browse settings ride with: the page watches
  /// them once and hands them in (the favourites wall's shape).
  final BrowseSettings browse;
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
    final failure = error == null ? null : vodFailureText(error);
    return PagedCardGrid<VodVideo>(
      key: storageKey,
      scrollController: scrollController,
      items: videos,
      infoExtent: kVodCardInfoExtent,
      crossSpacing: browse.crossSpacing,
      mainSpacing: browse.mainSpacing,
      isLoading: loading,
      hasMore: false,
      onLoadMore: () async {},
      error: failure,
      onRetry: onRetry,
      refreshError: failure,
      emptyIcon: emptyIcon,
      emptyTitle: emptyTitle,
      emptyDescription: emptyDescription,
      itemBuilder: (context, video) =>
          VodVideoCard(video: video, onOpen: () => onOpen(video.bvid ?? video.id), preview: true),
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
