import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/app/app.dart' show BrowseSettings, RouteNames, browseSettingsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/modules/vod/library/vod_library.dart'
    show VodHistoryEntry, VodSavedVideo, vodFavouritesProvider, vodHistoryProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart';
import 'package:pure_live/modules/vod/widgets/vod_app_login_dialog.dart' show showVodSignInPrompt;
import 'package:pure_live/modules/vod/widgets/vod_feed_wall.dart';
import 'package:pure_live/modules/vod/widgets/vod_toolbar.dart' show VodFeedAction, VodFeedToolbar, kVodFeedTabsStyle;
import 'package:pure_live/modules/vod/widgets/vod_uploader_row.dart' show VodUploaderRow, kVodUploaderRowExtent;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show
        VodSeasonCard,
        VodStatePane,
        VodVideoCard,
        kVodCardInfoExtent,
        kVodCardListDesignHeight,
        kVodSeasonCardInfoExtent,
        kVodSeasonListDesignHeight,
        kVodSeasonTileAspect,
        vodPosterExtentForWidth;
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

/// The video station's 个人 page: the lists the reference offers.
enum VodPersonalTab {
  /// The signed-in viewer's 稍后再看 list, as the platform holds it.
  toView,

  /// The platform's watch history, newest watched moment first.
  history,

  /// The viewer's favourite folders and their contents, as the platform
  /// holds them.
  favourites,

  /// The uploaders the signed-in viewer follows — their own followings list.
  uploaders,

  /// The seasons the signed-in viewer follows, the reference's 追番.
  following;

  /// The tab's words.
  String label(Translations t) => switch (this) {
    VodPersonalTab.toView => t.vod.personalToView,
    VodPersonalTab.history => t.vod.personalHistory,
    VodPersonalTab.favourites => t.vod.personalFavourites,
    VodPersonalTab.uploaders => t.vod.personalUploaders,
    VodPersonalTab.following => t.vod.personalFollowing,
  };

  /// The tab's icon.
  DsIconData get icon => switch (this) {
    VodPersonalTab.toView => DsIcons.clock3,
    VodPersonalTab.history => DsIcons.history,
    VodPersonalTab.favourites => DsIcons.heart,
    VodPersonalTab.uploaders => DsIcons.userCheck,
    VodPersonalTab.following => DsIcons.users,
  };

  /// Whether the whole tab lives behind a sign-in. The 收藏 tab answers
  /// false: its landing reading is the device's own shelf — the records the
  /// archive page's heart writes — and that shelf is readable with no
  /// account at all; the platform's folders behind its chips still need one,
  /// and the tab shows their invitation there.
  bool get needsLogin => this != VodPersonalTab.favourites && this != VodPersonalTab.history;
}

/// The station's personal page: 稍后再看 / 历史 / 收藏 / 关注的UP主 / 追番.
///
/// All are the platform's lists (a sign-in is asked for each), read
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

final class _VodPersonalPageState extends ConsumerState<VodPersonalPage> with VodFeedPage {
  late VodPersonalTab _tab = widget.tab;

  /// The season type the 追番 tab lists: 1 番剧, 2 影视.
  int _seasonType = 1;

  /// Which shelf the 历史 tab's segment shows; null follows the account
  /// (guests land on 本机历史, signed-in viewers on 平台历史).
  bool? _localHistoryChoice;

  /// The 收藏 tab's chosen folder; null reads as the platform's first
  /// folder — the shelf the station's own page opens on. Only consulted
  /// while [_favDevice] is false: the folder chips pick among themselves.
  int? _favFolderId;

  /// Whether the 收藏 tab reads the device's own shelf — the records the
  /// archive page's heart writes — rather than a platform folder. It is the
  /// tab's landing answer: the empty copy under the folder wall promises
  /// exactly this shelf, it answers with no account at all, and a viewer
  /// who tapped the heart on a video page must find the video here.
  bool _favDevice = true;

  /// The shelves' scroll slots in the page's kept controllers: one per list
  /// (the 追番 wall and the folders' grid file one per type and folder, the
  /// way the pgc wall keeps one per catalogue). The head's reload reaches
  /// each through the same map (the pgc page's reload-to-top rule).
  ScrollController get _savedScroll => feedScrollOf('saved');
  ScrollController get _toViewScroll => feedScrollOf('toview');
  ScrollController get _historyScroll => feedScrollOf('history');
  ScrollController _followingScrollOf(int type) => feedScrollOf(('following', type));
  ScrollController get _uploadersScroll => feedScrollOf('uploaders');
  ScrollController _favScrollOf(int folderId) => feedScrollOf(('fav', folderId));

  @override
  void initState() {
    super.initState();
    _clearInlineFilter();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openRemoteIfNeeded());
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

  /// Takes one row off the 稍后再看 shelf. The row vanishing is the
  /// answer's own word — a removed row that stayed would only ask for a
  /// toast explaining it did not move — so only a refusal speaks.
  Future<void> _removeToView(VodVideo video) async {
    final removed = await ref.read(vodWatchLaterProvider.notifier).remove(video);
    if (removed || !mounted) return;
    showDsToast(context: context, title: context.t.vod.toViewRemoveFailed, status: DsStatus.danger);
  }

  /// Takes one row off the device's own favourites shelf. Same answer
  /// language as the 稍后再看 shelf: the row vanishing speaks, a refusal
  /// gets the toast.
  Future<void> _removeSaved(VodVideo video) async {
    final bvid = video.bvid ?? video.id;
    if (bvid.isEmpty) return;
    try {
      await ref.read(vodFavouritesProvider.notifier).remove(bvid);
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: context.t.vod.savedRemoveFailed, status: DsStatus.danger);
    }
  }

  /// The device shelf's wall: one video card per record the archive page's
  /// heart wrote, every tile's corner ⋮ carrying the shelf's way out. The
  /// list is whole in hand (the store's own read), so the pager counts its
  /// local pages — the 稍后再看 wall's shape, reading a local shelf.
  Widget _savedGrid(List<VodSavedVideo> saved, String? filter) {
    final t = context.t;
    final shown = [
      for (final entry in saved)
        if (inlineFilterKeeps(filter, [entry.title, ?entry.uploader])) entry,
    ];
    return VodFeedWall<VodVideo>(
      storageKey: 'vod-personal-saved',
      scrollController: _savedScroll,
      listMainAxisExtent: kVodCardListDesignHeight,
      infoExtent: kVodCardInfoExtent,
      items: [for (final entry in shown) entry.video],
      isLoading: false,
      hasMore: false,
      onRetry: () {},
      emptyIcon: DsIcons.bookmark,
      emptyTitle: t.vod.localBookmark,
      emptyHint: t.vod.favouritesEmptyDescription,
      itemBuilder: (context, video) => _savedCard(video, listRow: false),
      listItemBuilder: (context, video) => _savedCard(video, listRow: true),
    );
  }

  /// The bookmark shelf's card face, tile or row, the remove verb on both.
  Widget _savedCard(VodVideo video, {required bool listRow}) => VodVideoCard(
    video: video,
    onOpen: () => _open(video.bvid ?? video.id),
    listRow: listRow,
    preview: true,
    menuBuilder: (menuContext) => MusicCoverCardMenu(
      semanticLabel: menuContext.t.vod.savedRemove,
      items: [
        DsMenuItem(
          leading: const DsIcon(DsIcons.x),
          label: Text(menuContext.t.vod.savedRemove),
          onPressed: () => _removeSaved(video),
        ),
      ],
    ),
  );

  void _openSeason(int seasonId, {int? episodeId}) =>
      unawaited(context.push(RouteNames.vodSeasonFor(seasonId, episodeId: episodeId)));

  /// A season history row names its episode, not the season page it belongs
  /// to; the episode's own answer supplies the door and lands on the episode.
  Future<void> _openSeasonOfEpisode(VodHistoryItem item) async {
    if (item.epid <= 0) return;
    try {
      final detail = await ref.read(vodClientProvider).seasonByEpisode(epid: item.epid);
      if (!mounted) return;
      _openSeason(detail.seasonId, episodeId: item.epid);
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
        // The device shelf answers from the store: nothing to ask for. Only
        // a chosen platform folder opens a read, and only with an account.
        if (_favDevice) return;
        final folderId = _favFolderId ?? ref.read(vodFavFoldersProvider).value?.firstOrNull?.id;
        if (folderId == null) return;
        final state = ref.read(vodFavResourcesProvider(folderId));
        if (!state.loaded && !state.loading) {
          unawaited(ref.read(vodFavResourcesProvider(folderId).notifier).open());
        }
      case VodPersonalTab.following:
        final state = ref.read(vodFollowingProvider(_seasonType));
        if (!state.loaded && !state.loading) unawaited(ref.read(vodFollowingProvider(_seasonType).notifier).open());
      case VodPersonalTab.uploaders:
        final state = ref.read(vodFollowingUploadersProvider);
        if (!state.loaded && !state.loading) unawaited(ref.read(vodFollowingUploadersProvider.notifier).open());
    }
  }

  void _selectTab(VodPersonalTab tab) {
    if (_tab == tab) return;
    _clearInlineFilter();
    setState(() => _tab = tab);
    WidgetsBinding.instance.addPostFrameCallback((_) => _openRemoteIfNeeded());
  }

  /// Asks the list the head is showing again — every tab reads the platform
  /// now, so every tab answers to the head's reload; a replaced reading is
  /// read from its top (the pgc page's reload-to-top rule).
  Future<void> _refreshCurrent() {
    switch (_tab) {
      case VodPersonalTab.toView:
        return refreshFeedToTop('toview', () async {
          ref.invalidate(vodWatchLaterProvider);
          try {
            // Read after the invalidate: this future is the re-read's own, so
            // a failed one draws its error face and the old reading's place
            // stays (the degraded face's rule, not this jump's to break).
            await ref.read(vodWatchLaterProvider.future);
          } on Object {
            return false;
          }
          return true;
        });
      case VodPersonalTab.history:
        ref.invalidate(vodHistoryProvider);
        final isLoggedIn = ref.read(vodAccountProvider).value?.isLogin ?? false;
        if (_localHistoryChoice ?? !isLoggedIn) {
          return refreshFeedToTop('history-local', () async => true);
        }
        return refreshFeedToTop('history', () => ref.read(vodWatchHistoryProvider.notifier).refresh());
      case VodPersonalTab.favourites:
        // The device shelf is store-read: the head's reload re-reads it and
        // starts from its top like every wall here (the pgc page's rule).
        if (_favDevice) {
          return refreshFeedToTop('saved', () async {
            ref.invalidate(vodFavouritesProvider);
            return true;
          });
        }
        final folderId = _favFolderId;
        if (folderId == null) return Future.value();
        return refreshFeedToTop((
          'fav',
          folderId,
        ), () => ref.read(vodFavResourcesProvider(folderId).notifier).refresh());
      case VodPersonalTab.following:
        return refreshFeedToTop((
          'following',
          _seasonType,
        ), () => ref.read(vodFollowingProvider(_seasonType).notifier).refresh());
      case VodPersonalTab.uploaders:
        return refreshFeedToTop('uploaders', () => ref.read(vodFollowingUploadersProvider.notifier).refresh());
    }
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
  Widget _historyTab(VodWatchHistoryState? state, String? filter, {required bool loggedIn}) {
    final t = context.t;
    final local = _localHistoryChoice ?? !loggedIn;
    final localEntries = ref.watch(vodHistoryProvider);
    final inset = PageLayoutScope.insetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              // The two shelves as the station's choice strip — the regions'
              // sub-partition row and the live areas' category row, the one
              // chip the filter rows share.
              Expanded(
                child: DsChoiceChips<bool>(
                  value: local,
                  semanticLabel: VodPersonalTab.history.label(t),
                  onChanged: (value) => setState(() => _localHistoryChoice = value),
                  options: [
                    DsChipOption(value: true, label: Text(t.vod.localHistory)),
                    DsChipOption(value: false, label: Text(t.vod.platformHistory)),
                  ],
                ),
              ),
              if (local && localEntries.isNotEmpty)
                DsButton(
                  variant: DsButtonVariant.dangerSoft,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.trash2, size: 14),
                  onPressed: () => unawaited(_clearLocalHistory()),
                  child: Text(t.vod.clearHistory),
                ),
            ],
          ),
        ),
        if (filter != null) _inlineFilterBar(filter),
        Expanded(
          child: local
              ? _localHistoryWall(localEntries, filter)
              : !loggedIn
              ? const _SignInState(tab: VodPersonalTab.history)
              : _platformHistoryWall(state, filter),
        ),
      ],
    );
  }

  Widget _platformHistoryWall(VodWatchHistoryState? state, String? filter) {
    final t = context.t;
    final items = [
      for (final item in state?.items ?? const <VodHistoryItem>[])
        if (inlineFilterKeeps(filter, [item.title, item.uploaderName, item.part, item.showTitle])) item,
    ];
    // The wall reads the same card face every outer shelf reads — the
    // archive's cover, its maker's face beside the name, the watched line
    // along the cover's foot — so the history answers 观看到哪里 in the
    // feed's own voice.
    return VodFeedWall<VodHistoryItem>(
      storageKey: 'vod-personal-history',
      scrollController: _historyScroll,
      listMainAxisExtent: kVodCardListDesignHeight,
      infoExtent: kVodCardInfoExtent,
      items: items,
      pageSize: 20,
      isLoading: state?.loading ?? true,
      hasMore: state?.hasMore ?? false,
      onLoadMore: () => ref.read(vodWatchHistoryProvider.notifier).loadMore(),
      error: state?.error,
      onRetry: () => unawaited(
        (state?.loaded ?? false)
            ? ref.read(vodWatchHistoryProvider.notifier).retry()
            : ref.read(vodWatchHistoryProvider.notifier).open(),
      ),
      emptyIcon: DsIcons.history,
      emptyTitle: t.vod.historyEmptyTitle,
      emptyHint: t.vod.historyEmptyDescription,
      itemBuilder: (context, item) =>
          VodVideoCard(video: _historyVideoOf(item), onOpen: () => _openHistoryItem(item), preview: true),
      listItemBuilder: (context, item) =>
          VodVideoCard(video: _historyVideoOf(item), onOpen: () => _openHistoryItem(item), listRow: true),
    );
  }

  /// The card face a history row reads as: the row's cover, its maker and
  /// their face, its length and the watched line it carries.
  VodVideo _historyVideoOf(VodHistoryItem item) {
    return VodVideo(
      id: item.bvid.isNotEmpty ? item.bvid : '${item.aid}',
      title: item.title,
      coverUrl: item.cover.isEmpty ? null : item.cover,
      uploader: item.uploaderName.isEmpty ? null : item.uploaderName,
      uploaderAvatar: item.uploaderFace.isEmpty ? null : item.uploaderFace,
      duration: item.duration > 0 ? Duration(seconds: item.duration) : null,
      playProgress: item.progress != 0 ? item.progress : null,
    );
  }

  /// A row's way in: the archive's own page at the part it stopped on, and
  /// a season's episode through the episode's own answer (the row verb the
  /// card's press carries now).
  void _openHistoryItem(VodHistoryItem item) {
    if (item.isArchive) {
      if (item.bvid.isEmpty) return;
      unawaited(context.push(RouteNames.vodVideoFor(item.bvid, part: item.page > 0 ? item.page : null)));
    } else {
      unawaited(_openSeasonOfEpisode(item));
    }
  }

  Widget _localHistoryWall(List<VodHistoryEntry> entries, String? filter) {
    final t = context.t;
    final shown = [
      for (final entry in entries)
        if (inlineFilterKeeps(filter, [entry.video.title, ?entry.video.uploader])) entry,
    ];
    // The device history reads the same card face, the record's own cover
    // and maker carrying it.
    return VodFeedWall<VodHistoryEntry>(
      storageKey: 'vod-personal-history-local',
      scrollController: feedScrollOf('history-local'),
      listMainAxisExtent: kVodCardListDesignHeight,
      infoExtent: kVodCardInfoExtent,
      items: shown,
      isLoading: false,
      hasMore: false,
      onRetry: () {},
      emptyIcon: DsIcons.history,
      emptyTitle: t.vod.historyEmptyTitle,
      emptyHint: t.vod.historyEmptyDescription,
      itemBuilder: (context, entry) => _localHistoryCard(entry, listRow: false),
      listItemBuilder: (context, entry) => _localHistoryCard(entry, listRow: true),
    );
  }

  /// The device history's card face, tile or row, the remove verb on both.
  Widget _localHistoryCard(VodHistoryEntry entry, {required bool listRow}) => VodVideoCard(
    video: _localHistoryVideoOf(entry),
    onOpen: entry.bvid.isEmpty ? null : () => unawaited(context.push(RouteNames.vodVideoFor(entry.bvid))),
    listRow: listRow,
    preview: true,
    menuBuilder: (menuContext) => MusicCoverCardMenu(
      semanticLabel: menuContext.t.vod.historyRemove,
      items: [
        DsMenuItem(
          leading: const DsIcon(DsIcons.x),
          label: Text(menuContext.t.vod.historyRemove),
          onPressed: () => _removeLocalHistory(entry),
        ),
      ],
    ),
  );

  /// The device record's face: the cover and maker it kept, the watched
  /// line where it stopped.
  VodVideo _localHistoryVideoOf(VodHistoryEntry entry) {
    final seconds = entry.video.durationSeconds;
    return VodVideo(
      id: entry.bvid,
      title: entry.video.title,
      coverUrl: entry.video.coverUrl,
      uploader: entry.video.uploader,
      duration: seconds == null || seconds <= 0 ? null : Duration(milliseconds: (seconds * 1000).round()),
      playProgress: entry.positionSeconds.round(),
    );
  }

  /// The 稍后再看 shelf's card face, tile or row. The shelf's own verb is
  /// armed only where the carried cookie can write at all: a menu whose one
  /// ask always fails is a dead control the viewer has to discover (the
  /// queue's own leave-it-out rule).
  Widget _toViewCard(VodVideo video, {required bool listRow}) => VodVideoCard(
    video: video,
    onOpen: () => _open(video.bvid ?? video.id),
    listRow: listRow,
    preview: true,
    menuBuilder: ref.watch(vodClientProvider).canWrite
        ? (menuContext) => MusicCoverCardMenu(
            semanticLabel: menuContext.t.vod.toViewRemove,
            items: [
              DsMenuItem(
                leading: const DsIcon(DsIcons.x),
                label: Text(menuContext.t.vod.toViewRemove),
                onPressed: () => unawaited(_removeToView(video)),
              ),
            ],
          )
        : null,
  );

  Future<void> _removeLocalHistory(VodHistoryEntry entry) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.vod.historyRemove,
      description: t.vod.historyRemoveConfirmDesc,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(vodHistoryProvider.notifier).remove(entry.bvid);
  }

  Future<void> _clearLocalHistory() async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.vod.clearHistoryConfirmTitle,
      description: t.vod.clearHistoryConfirmDesc,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(vodHistoryProvider.notifier).clear();
  }

  /// The 收藏 tab: a device chip leading the platform's folders as chips,
  /// over the chosen shelf's videos. The device shelf is the landing answer
  /// — it is what the archive page's heart writes, and what the empty copy
  /// under the folder wall promises — and the folders stay one chip away
  /// for the viewer who keeps them on the station. The chips pick, the grid
  /// reads.
  Widget _favouritesTab({
    required List<VodSavedVideo> saved,
    required bool device,
    required bool loggedIn,
    required AsyncValue<List<VodFavFolder>>? folders,
    required VodFavResourcesState? resources,
    required int? folderId,
    required double inset,
    required String? filter,
    required BrowseSettings browse,
  }) {
    final t = context.t;
    final list = folders?.value ?? const <VodFavFolder>[];
    final videos = device ? const <VodVideo>[] : (resources?.videos ?? const <VodVideo>[]);
    final segments = Padding(
      padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
      child: DsChoiceChips<bool>(
        value: device,
        semanticLabel: VodPersonalTab.favourites.label(t),
        onChanged: (value) => setState(() {
          _favDevice = value;
          if (value) return;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _openRemoteIfNeeded();
          });
        }),
        options: [
          DsChipOption(
            value: true,
            leading: const DsIcon(DsIcons.bookmark, size: 14),
            label: Text(t.vod.localBookmark),
          ),
          DsChipOption(value: false, label: Text(t.vod.biliFavFolder)),
        ],
      ),
    );
    // A lone folder is the station's own 默认收藏夹 — a chip naming it over
    // the shelf that already shows it reads as chrome, so the row waits for
    // a second folder to tell apart.
    final folderChips = device || !loggedIn || list.length <= 1
        ? null
        : Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: DsChoiceChips<int>(
              value: folderId ?? list.first.id,
              semanticLabel: t.vod.biliFavFolder,
              onChanged: (id) => setState(() {
                _favFolderId = id;
                _openRemoteIfNeeded();
              }),
              options: [
                for (final folder in list)
                  DsChipOption(
                    value: folder.id,
                    label: Text(folder.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    semanticLabel: folder.title,
                  ),
              ],
            ),
          );
    final Widget shelf;
    if (device) {
      shelf = _savedGrid(saved, filter);
    } else if (!loggedIn) {
      shelf = const _SignInState(tab: VodPersonalTab.favourites);
    } else if ((folders?.hasValue ?? false) && list.isEmpty) {
      shelf = VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.heart),
          title: Text(t.vod.favouritesNoFoldersTitle),
          description: Text(t.vod.favouritesNoFoldersDescription),
        ),
      );
    } else if (folders?.hasError ?? false) {
      shelf = VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.cloudOff),
          title: Text(t.common.loadFailed),
          description: Text(vodFailureText(folders?.error)),
          actions: [DsButton(onPressed: () => ref.invalidate(vodFavFoldersProvider), child: Text(t.common.retry))],
        ),
      );
    } else {
      shelf = VodFeedWall<VodVideo>(
        storageKey: 'vod-personal-favourites-$folderId',
        scrollController: folderId == null ? null : _favScrollOf(folderId),
        listMainAxisExtent: kVodCardListDesignHeight,
        items: videos,
        pageSize: 20,
        infoExtent: kVodCardInfoExtent,
        isLoading: resources?.loading ?? true,
        hasMore: resources?.hasMore ?? false,
        onLoadMore: folderId == null ? null : () => ref.read(vodFavResourcesProvider(folderId).notifier).loadMore(),
        error: resources?.error,
        onRetry: () {
          if (folderId == null) return;
          final controller = ref.read(vodFavResourcesProvider(folderId).notifier);
          unawaited((resources?.loaded ?? false) ? controller.retry() : controller.open());
        },
        emptyIcon: DsIcons.heart,
        emptyTitle: t.vod.favouritesEmptyTitle,
        emptyHint: t.vod.favouritesEmptyDescription,
        itemBuilder: (context, video) =>
            VodVideoCard(video: video, onOpen: () => _open(video.bvid ?? video.id), preview: true),
        listItemBuilder: (context, video) =>
            VodVideoCard(video: video, onOpen: () => _open(video.bvid ?? video.id), listRow: true),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        segments,
        ?folderChips,
        if (filter != null) _inlineFilterBar(filter),
        Expanded(child: shelf),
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
    final uploadersState = _tab == VodPersonalTab.uploaders && loggedIn
        ? ref.watch(vodFollowingUploadersProvider)
        : null;
    if (uploadersState != null && !uploadersState.loaded && !uploadersState.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openRemoteIfNeeded());
    }
    final followedUploaders = uploadersState?.users ?? const <VodUser>[];
    final historyState = _tab == VodPersonalTab.history && loggedIn ? ref.watch(vodWatchHistoryProvider) : null;
    if (historyState != null && !historyState.loaded && !historyState.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openRemoteIfNeeded());
    }
    final historyItems = historyState?.items ?? const <VodHistoryItem>[];
    // The device shelf is the 收藏 tab's landing reading: watched whenever
    // the tab shows, account or not (the heart's own records live in the
    // store, not on the station).
    final saved = _tab == VodPersonalTab.favourites ? ref.watch(vodFavouritesProvider) : const <VodSavedVideo>[];
    final favFolders = _tab == VodPersonalTab.favourites && loggedIn ? ref.watch(vodFavFoldersProvider) : null;
    final favFolderId = _favDevice ? null : (_favFolderId ?? favFolders?.value?.firstOrNull?.id);
    final favResources = _tab == VodPersonalTab.favourites && loggedIn && favFolderId != null
        ? ref.watch(vodFavResourcesProvider(favFolderId))
        : null;
    if (favResources != null && !favResources.loaded && !favResources.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openRemoteIfNeeded());
    }
    final favVideos = favResources?.videos ?? const <VodVideo>[];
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
    final localHistoryCount = _tab == VodPersonalTab.history ? ref.watch(vodHistoryProvider).length : 0;
    final localHistoryShelf = _localHistoryChoice ?? !loggedIn;
    final count = switch (_tab) {
      VodPersonalTab.toView => toView.length,
      VodPersonalTab.history => localHistoryShelf ? localHistoryCount : historyItems.length,
      VodPersonalTab.favourites => _favDevice ? saved.length : favVideos.length,
      VodPersonalTab.uploaders => followedUploaders.length,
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
          label: t.vod.followingScope(scope: _scopeLabel(t)),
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
        !localHistoryShelf &&
            (historyState == null || historyState.loading || historyState.error != null) &&
            historyItems.isEmpty,
      // The device shelf answers from the store in the same frame: it never
      // waits for a first read, so it never borrows the loading placeholder.
      VodPersonalTab.favourites =>
        !_favDevice &&
            (favResources == null || favResources.loading || favResources.error != null) &&
            favVideos.isEmpty,
      VodPersonalTab.uploaders =>
        ((uploadersState?.loading ?? false) || uploadersState?.error != null) && followedUploaders.isEmpty,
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
            // The walls follow the viewer's layout choice like every feed's;
            // the head's reload re-asks whichever list is showing. The 收藏
            // tab answers with no account too (its landing shelf is the
            // store's), so its reload arms for a guest as well.
            actions: actions,
            onRefresh: loggedIn || _tab == VodPersonalTab.favourites || _tab == VodPersonalTab.history
                ? _refreshCurrent
                : null,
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
              // The waiting face keeps the page's own gutter (the iptv page's
              // rule): a fixed 16 sat inside the loaded rows' inset.
              ? Padding(
                  padding: EdgeInsets.symmetric(horizontal: PageLayoutScope.insetOf(context), vertical: DsSpace.s16),
                  child: const FeedWallSkeleton(layout: CardLayout.grid),
                )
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
                        child: VodFeedWall<VodVideo>(
                          storageKey: 'vod-personal-toview',
                          scrollController: _toViewScroll,
                          listMainAxisExtent: kVodCardListDesignHeight,
                          items: shownToView,
                          infoExtent: kVodCardInfoExtent,
                          isLoading: watchLater?.isLoading ?? false,
                          hasMore: false,
                          error: watchLater?.error,
                          onRetry: () => ref.invalidate(vodWatchLaterProvider),
                          emptyIcon: DsIcons.clock3,
                          emptyTitle: t.vod.toViewEmptyTitle,
                          emptyHint: t.vod.toViewEmptyDescription,
                          itemBuilder: (context, video) => _toViewCard(video, listRow: false),
                          listItemBuilder: (context, video) => _toViewCard(video, listRow: true),
                        ),
                      ),
                    ],
                  ),
                  VodPersonalTab.history => _historyTab(historyState, personalFilter, loggedIn: loggedIn),
                  VodPersonalTab.favourites => _favouritesTab(
                    saved: saved,
                    device: _favDevice,
                    loggedIn: loggedIn,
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
                        // Per season type its own storage slot: the key
                        // switch both resets the pager on a type change
                        // (what the ValueKey did) and files the page per
                        // type so a tab round trip keeps it (the pgc
                        // page's 'vod-pgc-$type' shape). The toolbar's
                        // word rides along: it re-slices the wall in
                        // place, so a deep offset under one word is not a
                        // position under the next (the pgc wall's slot
                        // rule).
                        child: VodFeedWall<VodSeason>(
                          storageKey: 'vod-personal-following-$_seasonType',
                          scrollController: _followingScrollOf(_seasonType),
                          items: followingSeasons,
                          // The poster shelf's own measure, the pgc wall's
                          // narrow tiles the settings' column pin raises.
                          cardExtent: vodPosterExtentForWidth(
                            content,
                            spacing: browse.crossSpacing,
                            pinned: browse.gridColumns,
                          ),
                          aspectRatio: kVodSeasonTileAspect,
                          infoExtent: kVodSeasonCardInfoExtent,
                          listMainAxisExtent: kVodSeasonListDesignHeight,
                          isLoading: (followingState?.loading ?? false) || followingLoading,
                          hasMore: followingState?.hasMore ?? false,
                          onLoadMore: () => ref.read(vodFollowingProvider(_seasonType).notifier).loadMore(),
                          error: followingState?.error,
                          onRetry: () {
                            final controller = ref.read(vodFollowingProvider(_seasonType).notifier);
                            if (!(followingState?.loaded ?? false)) {
                              unawaited(controller.open());
                            } else {
                              unawaited(controller.retry());
                            }
                          },
                          emptyIcon: DsIcons.tvMinimal,
                          emptyTitle: t.vod.followingEmptyTitle,
                          emptyHint: t.vod.followingEmptyDescription,
                          itemBuilder: (context, season) => VodSeasonCard(
                            season: season,
                            onOpen: () => _openSeason(season.seasonId, episodeId: season.episodeId),
                            preview: true,
                          ),
                          listItemBuilder: (context, season) => VodSeasonCard(
                            season: season,
                            onOpen: () => _openSeason(season.seasonId, episodeId: season.episodeId),
                            listRow: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  // The followed uploaders, one full-width row each: the
                  // wall's list layout pinned to one column by its own
                  // extent, the rows at the uploader row's design height —
                  // the wall keeps its paging, skeleton and empty face.
                  VodPersonalTab.uploaders => Column(
                    children: [
                      if (personalFilter != null) _inlineFilterBar(personalFilter),
                      Expanded(
                        child: VodFeedWall<VodUser>(
                          storageKey: 'vod-personal-uploaders',
                          scrollController: _uploadersScroll,
                          layout: CardLayout.list,
                          listExtent: content,
                          listMainAxisExtent: kVodUploaderRowExtent,
                          items: [
                            for (final user in followedUploaders)
                              if (inlineFilterKeeps(personalFilter, [user.name, user.sign])) user,
                          ],
                          isLoading: uploadersState?.loading ?? false,
                          hasMore: uploadersState?.hasMore ?? false,
                          onLoadMore: () => ref.read(vodFollowingUploadersProvider.notifier).loadMore(),
                          error: uploadersState?.error,
                          onRetry: () {
                            final controller = ref.read(vodFollowingUploadersProvider.notifier);
                            if (!(uploadersState?.loaded ?? false)) {
                              unawaited(controller.open());
                            } else {
                              unawaited(controller.retry());
                            }
                          },
                          emptyIcon: DsIcons.userCheck,
                          emptyTitle: t.vod.uploadersEmptyTitle,
                          emptyHint: t.vod.uploadersEmptyDescription,
                          itemBuilder: (context, user) => VodUploaderRow(user: user),
                          listItemBuilder: (context, user) => VodUploaderRow(user: user),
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
          DsButton(
            variant: DsButtonVariant.primary,
            onPressed: () => unawaited(showVodSignInPrompt(context)),
            child: Text(t.vod.signIn),
          ),
        ],
      ),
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
