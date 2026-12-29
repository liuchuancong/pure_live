import 'dart:async' show Timer, unawaited;
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_sites/live_sites.dart' show SiteIds;
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/room/cards/room_card_settings.dart' show kRoomCardCoverRatio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show ModuleRouteChrome;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/vod/browse/vod_controller.dart';
import 'package:pure_live/modules/vod/browse/vod_space_extras.dart';
import 'package:pure_live/modules/vod/social/vod_social.dart'
    show vodSignInDoorProvider, vodUploaderCollectionsProvider, vodWriteReadyProvider;
import 'package:pure_live/modules/vod/widgets/vod_app_login_dialog.dart' show showVodSignInPrompt;
import 'package:pure_live/modules/vod/widgets/vod_collection_panel.dart' show showVodCollectionPanel;
import 'package:pure_live/modules/vod/widgets/vod_dynamic_panel.dart' show VodDynamicDoors, VodDynamicRow;
import 'package:pure_live/modules/vod/widgets/vod_feed_wall.dart';
import 'package:pure_live/modules/vod/widgets/vod_follow_button.dart' show VodFollowButton;
import 'package:pure_live/modules/vod/widgets/vod_toolbar.dart';
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show
        VodSeasonCard,
        VodStatePane,
        VodVideoCard,
        kVodCardInfoExtent,
        kVodCardListDesignHeight,
        kVodSeasonCardInfoExtent,
        kVodSeasonListDesignHeight,
        vodDateText;
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode, launchUrl;

/// The space's orders, the station's own keys: newest first, most played,
/// most saved.
const List<String> kVodSpaceOrders = ['pubdate', 'click', 'stow'];

/// One space order's words.
String vodSpaceOrderLabel(Translations t, String order) => switch (order) {
  'click' => t.vod.spaceOrderClick,
  'stow' => t.vod.spaceOrderStow,
  _ => t.vod.spaceOrderPubdate,
};

/// The in-space search's leash past the keystrokes.
const Duration _kSpaceSearchDelay = Duration(milliseconds: 300);

/// The space's shelves, the station's own six, in the tab row's order: the
/// maker's face (主页), what they said (动态), what they posted (投稿), what
/// they gathered (合集和系列), what they keep (收藏) and what they follow
/// (追番追剧). The page opens on the face, the way the site's own does.
enum _SpaceTab { home, dynamics, uploads, collections, favourites, bangumi }

/// One UP主's space page: who they are over the videos they have published —
/// the same identity head the Huya uploader's page wears, over the same dual
/// feed the station's own lists speak — row cards in the viewer's list
/// layout, cover cards otherwise, paged by scroll.
final class VodUploaderPage extends ConsumerStatefulWidget {
  /// The page for [mid].
  const VodUploaderPage({required this.mid, super.key});

  /// The uploader's numeric mid.
  final String mid;

  @override
  ConsumerState<VodUploaderPage> createState() => _VodUploaderPageState();
}

final class _VodUploaderPageState extends ConsumerState<VodUploaderPage> with RouteAware, VodFeedPage {
  /// The in-space search's field and its debounced ask — one ask per word
  /// the field settles on, the search page's own walk.
  final TextEditingController _spaceSearch = TextEditingController();
  Timer? _spaceSearchTimer;
  _SpaceTab _tab = _SpaceTab.home;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(ref.read(vodUploaderProvider.notifier).open(widget.mid));
        _preloadSpace();
      }
    });
  }

  RouteObserver<ModalRoute<void>>? _routeObserver;
  ModalRoute<void>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is! ModalRoute<void> || identical(route, _route)) return;
    if (_route != null) _routeObserver?.unsubscribe(this);
    _route = route;
    _routeObserver = ref.read(routeObserverProvider);
    _routeObserver!.subscribe(this, route);
  }

  @override
  void didPopNext() {
    // A deeper uploader page reset the shared provider to its own mid;
    // uncovered again, this page asks its own back, so it never wears
    // another uploader's space.
    unawaited(ref.read(vodUploaderProvider.notifier).open(widget.mid));
  }

  @override
  void didUpdateWidget(VodUploaderPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mid != oldWidget.mid) {
      unawaited(ref.read(vodUploaderProvider.notifier).open(widget.mid));
      _preloadSpace();
      if (_tab != _SpaceTab.home) setState(() => _tab = _SpaceTab.home);
    }
  }

  @override
  void dispose() {
    _spaceSearchTimer?.cancel();
    _spaceSearch.dispose();
    if (_route != null) _routeObserver?.unsubscribe(this);
    super.dispose();
  }

  /// The in-space field's typing: an emptied field reads the whole space at
  /// once, a settled word is asked for once the typing rests.
  void _onSpaceSearch(String value) {
    _spaceSearchTimer?.cancel();
    final word = value.trim();
    if (word.isEmpty) {
      unawaited(ref.read(vodUploaderProvider.notifier).search(''));
      return;
    }
    _spaceSearchTimer = Timer(_kSpaceSearchDelay, () {
      if (mounted) unawaited(ref.read(vodUploaderProvider.notifier).search(word));
    });
  }

  void _openVideo(VodVideo video) {
    final bvid = video.bvid ?? video.id;
    if (bvid.isEmpty) return;
    unawaited(context.push('/vod/$bvid'));
  }

  /// The walls' scroll slots, one scroll per shelf and reading of it — the
  /// feed pages' own rule, so an order or folder switch starts its own
  /// reading and the way back finds the last one where it stood.
  Object get _dynamicsSlot => const ('dynamics',);
  Object get _uploadsSlot {
    final state = ref.read(vodUploaderProvider);
    return ('uploads', state.order, state.keyword);
  }

  /// The head's reload: the shelf on screen asks again, and a replaced page
  /// starts at its head (the feed pages' own rule). The face and the
  /// collections are fixed readings — they ask again and stay where they are.
  Future<void> _refreshCurrent() async {
    switch (_tab) {
      case _SpaceTab.dynamics:
        await refreshFeedToTop(_dynamicsSlot, () async {
          await ref.read(vodSpaceDynamicsProvider.notifier).refresh();
          return true;
        });
      case _SpaceTab.uploads:
        await refreshFeedToTop(_uploadsSlot, () async {
          await ref.read(vodUploaderProvider.notifier).refresh();
          return true;
        });
      case _SpaceTab.favourites:
        await refreshFeedToTop(('favourites', ref.read(vodSpaceFavouritesProvider).folderId ?? 0), () async {
          await ref.read(vodSpaceFavouritesProvider.notifier).retry();
          return true;
        });
      case _SpaceTab.bangumi:
        await refreshFeedToTop(('bangumi', ref.read(vodSpaceBangumiProvider).type), () async {
          await ref.read(vodSpaceBangumiProvider.notifier).refresh();
          return true;
        });
      case _SpaceTab.home:
      case _SpaceTab.collections:
        await ref.read(vodUploaderProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final settings = ref.watch(browseSettingsProvider);
    final layout = ref.watch(browseLayoutProvider);
    final state = ref.watch(vodUploaderProvider);
    final controller = ref.read(vodUploaderProvider.notifier);
    final mid = int.tryParse(widget.mid) ?? 0;
    final card = mid > 0 ? ref.watch(vodUploaderCardProvider(mid)).value : null;
    final writable = ref.watch(vodWriteReadyProvider);
    final canSignIn = !writable && ref.watch(vodSignInDoorProvider) && mid > 0;
    final name = card?.name ?? (state.videos.isEmpty ? null : state.videos.first.uploader);
    final avatar = card?.avatar ?? (state.videos.isEmpty ? null : state.videos.first.uploaderAvatar);
    final uploadCount = card?.videoCount ?? state.total;
    // The maker's three figures in the station's own order — following,
    // followers, likes received — as the value-over-label line their face
    // hangs under the name.
    final spaceFigures = [
      if (card?.following case final count?) (AudienceFormat.format(count), t.vod.followingFigure),
      if (card?.fans case final count?) (AudienceFormat.format(count), t.vod.fans),
      if (card?.likes case final count?) (AudienceFormat.format(count), t.vod.likesFigure),
    ];
    // The space's collections ride their own ask: absent until it answers,
    // and simply not drawn when it answers empty — an empty rail would
    // read as a promise the space never made.
    // The station files a space's collections two ways — the 合集 a viewer
    // collects under one name, and the 系列 that follow one another — and
    // answers both in one list; the page gives each its own shelf.
    final collections = mid > 0 ? ref.watch(vodUploaderCollectionsProvider(mid)).value : null;
    final seasons = [
      for (final collection in collections ?? const <ReplayCollection>[])
        if (collection.season) collection,
    ];
    final series = [
      for (final collection in collections ?? const <ReplayCollection>[])
        if (!collection.season) collection,
    ];
    final error = state.error == null ? null : vodFailureText(state.error);
    final dynamics = ref.watch(vodSpaceDynamicsProvider);
    final favourites = ref.watch(vodSpaceFavouritesProvider);
    final bangumi = ref.watch(vodSpaceBangumiProvider);
    // The space provider is one shared record: until this page's open lands
    // (its first step runs after the frame), the state is either untouched or
    // still another uploader's — both read as loading here, so the first
    // frame never flashes an empty wall or someone else's space (the pgc and
    // region pages' own first-frame rule). An order or word switch is not
    // this loading: the controller keeps the old wall on screen while the
    // new first page is in flight, so the head and the tab row never flash.
    final loading =
        state.mid != widget.mid ||
        (state.videos.isEmpty && state.loading && state.total == null && state.error == null);
    // The tab row is the space's own inventory: a tab stands only where its
    // shelf answered with something, and the face is always there — each
    // maker wears the tabs what they have, the way the station's page does.
    final collectionsVisible = collections != null && collections.isNotEmpty;
    final bangumiVisible = bangumi.anime.seasons.isNotEmpty || bangumi.cinema.seasons.isNotEmpty;
    final visibleTabs = {
      _SpaceTab.home,
      if (dynamics.loaded && dynamics.items.isNotEmpty) _SpaceTab.dynamics,
      if ((uploadCount ?? 0) > 0) _SpaceTab.uploads,
      if (collectionsVisible) _SpaceTab.collections,
      if (favourites.folders.isNotEmpty) _SpaceTab.favourites,
      if (bangumiVisible) _SpaceTab.bangumi,
    };
    // A tab the viewer stood on that vanished folds back to the face.
    final tab = visibleTabs.contains(_tab) ? _tab : _SpaceTab.home;
    return ModuleRouteChrome(
      module: AppModule.vod,
      navItem: NavigationItem.vodSearch,
      title: t.vod.upSpaceTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (loading)
            Expanded(
              child: _SpaceSkeleton(
                layout: layout,
                crossSpacing: settings.crossSpacing,
                mainSpacing: settings.mainSpacing,
              ),
            )
          else if (error != null && state.videos.isEmpty)
            Expanded(
              child: VodStatePane(
                child: DsEmptyState(
                  icon: const DsIcon(DsIcons.circleUser),
                  title: Text(t.common.loadFailed),
                  description: Text(error),
                  actions: [
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      onPressed: () => unawaited(controller.retry()),
                      child: Text(t.common.retry),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            _SpaceBanner(
              mid: mid,
              name: name ?? t.common.moduleVod,
              avatar: avatar,
              banner: card?.banner,
              backdrop: state.videos.isEmpty ? null : state.videos.first.coverUrl,
              sign: card?.sign,
              figures: spaceFigures,
              canFollow: writable && mid > 0,
              canSignIn: canSignIn,
            ),
            // The feed toolbar every video page wears: the space's shelves as
            // its tabs in the feed tabs' own style, the in-space search and
            // the reload at the row's end on a wide window — and on a narrow
            // one the tabs alone, the reload under them, the search field on
            // a row of its own. The maker's three figures live on the face
            // above, the way the station hangs them under the name.
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                PageLayoutScope.insetOf(context),
                DsSpace.s8,
                PageLayoutScope.insetOf(context),
                0,
              ),
              child: VodFeedToolbar(
                owner: NavigationItem.vodSearch,
                localActions: true,
                // Only the tab walls have a second face: the face, the
                // posts and the collections read one way.
                showLayout: switch (tab) {
                  _SpaceTab.uploads || _SpaceTab.favourites || _SpaceTab.bangumi => true,
                  _ => false,
                },
                onRefresh: _refreshCurrent,
                trailing: [
                  SizedBox(
                    width: 240,
                    child: DsSearchField(
                      controller: _spaceSearch,
                      placeholder: t.vod.spaceSearchHint,
                      semanticLabel: t.vod.spaceSearchHint,
                      onChanged: _onSpaceSearch,
                    ),
                  ),
                ],
                tabs: DsTabs<_SpaceTab>(
                  value: tab,
                  onChanged: (picked) => setState(() => _tab = picked),
                  semanticLabel: t.vod.upSpaceTitle,
                  style: kVodFeedTabsStyle,
                  tabs: [
                    DsTab(value: _SpaceTab.home, label: Text(t.vod.spaceHome)),
                    if (dynamics.loaded && dynamics.items.isNotEmpty)
                      DsTab(value: _SpaceTab.dynamics, label: Text(t.vod.tabDynamics)),
                    if ((uploadCount ?? 0) > 0)
                      DsTab(value: _SpaceTab.uploads, label: Text(t.vod.spaceUploads), count: uploadCount),
                    if (collectionsVisible)
                      DsTab(
                        value: _SpaceTab.collections,
                        label: Text(t.vod.spaceCollectionsSeries),
                        count: collections.length,
                      ),
                    if (favourites.folders.isNotEmpty)
                      DsTab(
                        value: _SpaceTab.favourites,
                        label: Text(t.vod.favorites),
                        count: favourites.folders.length,
                      ),
                    if (bangumiVisible) DsTab(value: _SpaceTab.bangumi, label: Text(t.vod.spaceBangumi)),
                  ],
                ),
              ),
            ),
            // The in-space search on a narrow window: the toolbar keeps its
            // tabs alone there, so the field takes a row of its own.
            if (PageLayoutScope.isNarrow(context))
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  PageLayoutScope.insetOf(context),
                  DsSpace.s8,
                  PageLayoutScope.insetOf(context),
                  0,
                ),
                child: DsSearchField(
                  controller: _spaceSearch,
                  placeholder: t.vod.spaceSearchHint,
                  semanticLabel: t.vod.spaceSearchHint,
                  onChanged: _onSpaceSearch,
                ),
              ),
            ...switch (tab) {
              _SpaceTab.home => [
                Expanded(
                  child: _homeBody(context, state, seasons, series, mid: mid, uploadCount: uploadCount, avatar: avatar),
                ),
              ],
              _SpaceTab.dynamics => [Expanded(child: _dynamicsBody(context, dynamics))],
              _SpaceTab.uploads => [
                // The uploads' orders as the pill group on the tab's first
                // line, at its end — the tab already names the shelf and
                // wears its count, so no second head repeats them.
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    PageLayoutScope.insetOf(context),
                    DsSpace.s8,
                    PageLayoutScope.insetOf(context),
                    DsSpace.s4,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: DsSegmentedControl<String>(
                      value: state.order,
                      onChanged: (order) => unawaited(controller.setOrder(order)),
                      segments: [
                        for (final order in kVodSpaceOrders)
                          DsSegment(value: order, label: Text(vodSpaceOrderLabel(t, order))),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: VodFeedWall<VodVideo>(
                    storageKey: 'vod-uploader-uploads-${widget.mid}-${state.order}-${state.keyword}',
                    scrollController: feedScrollOf(_uploadsSlot),
                    items: state.videos,
                    listMainAxisExtent: kVodCardListDesignHeight,
                    listItemBuilder: (context, video) =>
                        VodVideoCard(video: video, onOpen: () => _openVideo(video), listRow: true),
                    infoExtent: kVodCardInfoExtent,
                    isLoading: state.loading,
                    hasMore: state.hasMore,
                    onLoadMore: controller.loadMore,
                    error: state.error,
                    onRetry: () => unawaited(controller.retry()),
                    onRefresh: controller.refresh,
                    emptyIcon: state.keyword.isEmpty ? DsIcons.circleUser : DsIcons.searchX,
                    emptyTitle: t.vod.uploaderEmptyTitle,
                    emptyHint: state.keyword.isEmpty
                        ? t.vod.uploaderEmptyDescription
                        : t.vod.spaceSearchEmpty(keyword: state.keyword),
                    itemBuilder: (context, video) =>
                        VodVideoCard(video: video, onOpen: () => _openVideo(video), preview: true),
                  ),
                ),
              ],
              _SpaceTab.collections => [Expanded(child: _collectionsBody(context, seasons, series, mid: mid))],
              _SpaceTab.favourites => [Expanded(child: _favouritesBody(context, favourites, mid: widget.mid))],
              _SpaceTab.bangumi => [Expanded(child: _bangumiBody(context, bangumi, mid: widget.mid))],
            },
          ],
        ],
      ),
    );
  }

  /// Reads the space's extra shelves at once — the dynamics feed, the
  /// public folders, the followed seasons — because the tab row is drawn
  /// from what this maker actually has: a maker with no posts, no folders
  /// or no follows simply wears no such tab, the way the station's own
  /// page does. A shelf once in hand for this mid does not ask again.
  void _preloadSpace() {
    final mid = int.tryParse(widget.mid) ?? 0;
    if (mid <= 0) return;
    unawaited(ref.read(vodSpaceDynamicsProvider.notifier).open(mid));
    unawaited(ref.read(vodSpaceFavouritesProvider.notifier).open(mid));
    unawaited(ref.read(vodSpaceBangumiProvider.notifier).open(mid));
  }

  /// Where a post's doors lead — this page's own navigation: the archive,
  /// the season, the live room, and the system browser for an article.
  VodDynamicDoors _doorsOf(BuildContext context) => (
    video: (bvid) => unawaited(context.push(RouteNames.vodVideoFor(bvid))),
    season: (seasonId, episodeId) => unawaited(context.push(RouteNames.vodSeasonFor(seasonId, episodeId: episodeId))),
    article: (url) => unawaited(_openExternal(url)),
    live: (roomId) => unawaited(context.push('/room/${SiteIds.bilibili}/$roomId')),
  );

  Future<void> _openExternal(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// A section head with an optional trailing verb — the shelves' own
  /// measure, shared by the home rail and the followed seasons' row.
  Widget _shelfHead(BuildContext context, String title, {int? count, String? action, VoidCallback? onAction}) {
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        PageLayoutScope.insetOf(context),
        DsSpace.s16,
        PageLayoutScope.insetOf(context),
        DsSpace.s4,
      ),
      child: Row(
        children: [
          Expanded(
            child: SectionHeader(title: title, count: count),
          ),
          if (action != null && onAction != null) ...[
            const SizedBox(width: DsSpace.s12),
            DsButton(variant: DsButtonVariant.ghost, size: DsSize.sm, onPressed: onAction, child: Text(action)),
          ],
        ],
      ),
    );
  }

  Widget _retryButton(BuildContext context, VoidCallback onPressed) =>
      DsButton(variant: DsButtonVariant.secondary, onPressed: onPressed, child: Text(context.t.common.retry));

  /// The home tab: the maker's face as the site's own reads — their latest
  /// uploads on one wall, the shelves they gathered beneath it, and the
  /// whole uploads wall one verb away. The sections are the outside lists'
  /// own walls (the browse grid's columns and rows), never a side rail.
  Widget _homeBody(
    BuildContext context,
    VodUploaderState state,
    List<ReplayCollection> seasons,
    List<ReplayCollection> series, {
    required int mid,
    required int? uploadCount,
    required String? avatar,
  }) {
    final t = context.t;
    final preview = state.videos.take(12).toList(growable: false);
    if (preview.isEmpty && seasons.isEmpty && series.isEmpty) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.circleUser),
          title: Text(t.vod.uploaderEmptyTitle),
          description: Text(t.vod.uploaderEmptyDescription),
        ),
      );
    }
    return ListView(
      children: [
        if (preview.isNotEmpty) ...[
          _shelfHead(
            context,
            t.vod.spaceRecentUploads,
            count: uploadCount,
            action: t.vod.spaceViewAll,
            onAction: () => setState(() => _tab = _SpaceTab.uploads),
          ),
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              PageLayoutScope.insetOf(context),
              0,
              PageLayoutScope.insetOf(context),
              DsSpace.s4,
            ),
            child: _SpaceSectionGrid(
              itemCount: preview.length,
              itemBuilder: (context, index) => VodVideoCard(
                video: preview[index],
                onOpen: () => _openVideo(preview[index]),
                preview: true,
                // The space's rows arrive with no face of their own; the
                // maker's own stands in, the banner's picture beside their
                // name.
                uploaderAvatar: avatar,
              ),
            ),
          ),
        ],
        if (seasons.isNotEmpty) _collectionWall(context, t.vod.collections, seasons, mid: mid),
        if (series.isNotEmpty) _collectionWall(context, t.vod.seriesTitle, series, mid: mid),
        const SizedBox(height: DsSpace.s16),
      ],
    );
  }

  /// The dynamics tab: the maker's posts as one card list, paged by the
  /// scroll — the viewer's own feed walls' rows over this mid's feed.
  Widget _dynamicsBody(BuildContext context, VodSpaceDynamicsState dynamics) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    if (dynamics.error != null && dynamics.items.isEmpty) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.activity),
          title: Text(t.vod.dynamicsFailed),
          description: Text(vodFailureText(dynamics.error)),
          actions: [_retryButton(context, () => unawaited(ref.read(vodSpaceDynamicsProvider.notifier).retry()))],
        ),
      );
    }
    if (dynamics.loaded && !dynamics.loading && dynamics.items.isEmpty) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.activity),
          title: Text(t.vod.spaceDynamicsEmptyTitle),
          description: Text(t.vod.spaceDynamicsEmptyDescription),
        ),
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        // The walls' own lead before the tail, so every list in the station
        // asks for its next page alike.
        if (notification.metrics.extentAfter < kCardFeedLoadMoreThreshold) {
          unawaited(ref.read(vodSpaceDynamicsProvider.notifier).loadMore());
        }
        return false;
      },
      child: ListView.separated(
        controller: feedScrollOf(_dynamicsSlot),
        padding: EdgeInsetsDirectional.fromSTEB(inset, DsSpace.s12, inset, DsSpace.s16),
        itemCount: dynamics.items.length + (dynamics.hasMore || dynamics.loading || dynamics.error != null ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(height: DsSpace.s8),
        itemBuilder: (context, index) {
          if (index >= dynamics.items.length) return _dynamicsTail(context, dynamics);
          final post = dynamics.items[index];
          return VodDynamicRow(post: post, doors: _doorsOf(context));
        },
      ),
    );
  }

  /// The dynamics list's tail: the next page's spinner, or the failed
  /// page's retry — a refusal never eats the posts above it.
  Widget _dynamicsTail(BuildContext context, VodSpaceDynamicsState dynamics) {
    if (dynamics.loading) {
      // The walls' own tail: rows still arriving read as rows, not a spinner.
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: DsSpace.s12),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: const SkeletonRows(rows: 2, trailing: false),
          ),
        ),
      );
    }
    if (dynamics.error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: DsSpace.s8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [_retryButton(context, () => unawaited(ref.read(vodSpaceDynamicsProvider.notifier).retry()))],
        ),
      );
    }
    return const SizedBox.shrink();
  }

  /// The collections tab — the space's shelves over one page, with the
  /// empty state an answer that carries no shelf shows honestly.
  Widget _collectionsBody(
    BuildContext context,
    List<ReplayCollection> seasons,
    List<ReplayCollection> series, {
    required int mid,
  }) {
    final t = context.t;
    if (seasons.isEmpty && series.isEmpty) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.listMusic),
          title: Text(t.vod.collectionEmptyTitle),
          description: Text(t.vod.collectionEmptyDescription),
        ),
      );
    }
    return ListView(
      children: [
        if (seasons.isNotEmpty) _collectionWall(context, t.vod.collections, seasons, mid: mid),
        if (series.isNotEmpty) _collectionWall(context, t.vod.seriesTitle, series, mid: mid),
        const SizedBox(height: DsSpace.s16),
      ],
    );
  }

  /// The favourites tab: the maker's public folders as the chips over the
  /// folder being read, its contents paged beneath — the personal page's
  /// shelf split, over another member's folders.
  Widget _favouritesBody(BuildContext context, VodSpaceFavouritesState favourites, {required String mid}) {
    final t = context.t;
    if (favourites.foldersError != null && favourites.folders.isEmpty) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.heart),
          title: Text(t.vod.spaceFavouritesFailed),
          description: Text(vodFailureText(favourites.foldersError)),
          actions: [_retryButton(context, () => unawaited(ref.read(vodSpaceFavouritesProvider.notifier).retry()))],
        ),
      );
    }
    if (favourites.foldersLoaded && favourites.folders.isEmpty) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.heart),
          title: Text(t.vod.spaceFavouritesEmptyTitle),
          description: Text(t.vod.spaceFavouritesEmptyDescription),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (favourites.folders.length > 1)
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              PageLayoutScope.insetOf(context),
              DsSpace.s12,
              PageLayoutScope.insetOf(context),
              DsSpace.s4,
            ),
            // The folders as the station's choice strip — the personal
            // page's own folder row.
            child: DsChoiceChips<int>(
              value: favourites.folderId ?? favourites.folders.first.id,
              semanticLabel: t.vod.biliFavFolder,
              onChanged: (id) => unawaited(ref.read(vodSpaceFavouritesProvider.notifier).selectFolder(id)),
              options: [
                for (final folder in favourites.folders)
                  DsChipOption(
                    value: folder.id,
                    label: Text(folder.mediaCount > 0 ? '${folder.title} · ${folder.mediaCount}' : folder.title),
                    semanticLabel: folder.title,
                  ),
              ],
            ),
          ),
        Expanded(
          child: favourites.videosError != null && favourites.videos.isEmpty
              ? VodStatePane(
                  child: DsEmptyState(
                    icon: const DsIcon(DsIcons.heart),
                    title: Text(t.common.loadFailed),
                    description: Text(vodFailureText(favourites.videosError)),
                    actions: [
                      _retryButton(context, () => unawaited(ref.read(vodSpaceFavouritesProvider.notifier).retry())),
                    ],
                  ),
                )
              : VodFeedWall<VodVideo>(
                  storageKey: 'vod-uploader-favs-$mid-${favourites.folderId ?? 0}',
                  scrollController: feedScrollOf(('favourites', favourites.folderId ?? 0)),
                  items: favourites.videos,
                  listMainAxisExtent: kVodCardListDesignHeight,
                  listItemBuilder: (context, video) =>
                      VodVideoCard(video: video, onOpen: () => _openVideo(video), listRow: true),
                  infoExtent: kVodCardInfoExtent,
                  isLoading: favourites.loading,
                  hasMore: favourites.hasMore,
                  onLoadMore: ref.read(vodSpaceFavouritesProvider.notifier).loadMore,
                  error: favourites.videosError,
                  onRetry: () => unawaited(ref.read(vodSpaceFavouritesProvider.notifier).retry()),
                  onRefresh: () => ref.read(vodSpaceFavouritesProvider.notifier).retry(),
                  emptyIcon: DsIcons.heart,
                  emptyTitle: t.vod.spaceFavouritesEmptyTitle,
                  emptyHint: t.vod.spaceFavouritesEmptyDescription,
                  itemBuilder: (context, video) =>
                      VodVideoCard(video: video, onOpen: () => _openVideo(video), preview: true),
                ),
        ),
      ],
    );
  }

  /// The 追番追剧 tab: the shelf being read — both kinds' first pages were
  /// in hand from the open, so the capsule stands only where both walls
  /// answered with something and one kind shows alone. Each season card
  /// opens its own season page.
  Widget _bangumiBody(BuildContext context, VodSpaceBangumiState bangumi, {required String mid}) {
    final t = context.t;
    final shelf = bangumi.type == 1 ? bangumi.anime : bangumi.cinema;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (bangumi.anime.seasons.isNotEmpty && bangumi.cinema.seasons.isNotEmpty)
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              PageLayoutScope.insetOf(context),
              DsSpace.s12,
              PageLayoutScope.insetOf(context),
              DsSpace.s4,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: DsSegmentedControl<int>(
                value: bangumi.type,
                onChanged: (type) => unawaited(ref.read(vodSpaceBangumiProvider.notifier).setType(type)),
                segments: [
                  DsSegment(value: 1, label: Text(t.vod.followingBangumi)),
                  DsSegment(value: 2, label: Text(t.vod.spaceBangumiCinema)),
                ],
              ),
            ),
          ),
        Expanded(
          child: shelf.error != null && shelf.seasons.isEmpty
              ? VodStatePane(
                  child: DsEmptyState(
                    icon: const DsIcon(DsIcons.heart),
                    title: Text(t.vod.spaceBangumiFailed),
                    description: Text(vodFailureText(shelf.error)),
                    actions: [
                      _retryButton(context, () => unawaited(ref.read(vodSpaceBangumiProvider.notifier).retry())),
                    ],
                  ),
                )
              : VodFeedWall<VodSeason>(
                  storageKey: 'vod-uploader-bangumi-$mid-${bangumi.type}',
                  scrollController: feedScrollOf(('bangumi', bangumi.type)),
                  items: shelf.seasons,
                  listMainAxisExtent: kVodSeasonListDesignHeight,
                  listItemBuilder: (context, season) => VodSeasonCard(
                    season: season,
                    onOpen: () => unawaited(context.push(RouteNames.vodSeasonFor(season.seasonId))),
                    listRow: true,
                  ),
                  infoExtent: kVodSeasonCardInfoExtent,
                  isLoading: shelf.loading,
                  hasMore: shelf.hasMore,
                  onLoadMore: ref.read(vodSpaceBangumiProvider.notifier).loadMore,
                  error: shelf.error,
                  onRetry: () => unawaited(ref.read(vodSpaceBangumiProvider.notifier).retry()),
                  onRefresh: () => ref.read(vodSpaceBangumiProvider.notifier).refresh(),
                  emptyIcon: DsIcons.heart,
                  emptyTitle: t.vod.spaceBangumiEmptyTitle,
                  emptyHint: t.vod.spaceBangumiEmptyDescription,
                  itemBuilder: (context, season) => VodSeasonCard(
                    season: season,
                    onOpen: () => unawaited(context.push(RouteNames.vodSeasonFor(season.seasonId))),
                    preview: true,
                  ),
                ),
        ),
      ],
    );
  }

  /// One collection wall — the browse wall's own face: the section's cards
  /// in the grid's columns, never a side rail. Opening a card asks the
  /// panel, not a route: the collection is a reading of the space, not a
  /// destination of its own. The cards keep the grid face under a list
  /// layout too — a season card has no row of its own (the bangumi wall's
  /// rule).
  Widget _collectionWall(BuildContext context, String title, List<ReplayCollection> shelves, {required int mid}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            PageLayoutScope.insetOf(context),
            DsSpace.s16,
            PageLayoutScope.insetOf(context),
            DsSpace.s4,
          ),
          child: SectionHeader(title: title, count: shelves.length),
        ),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            PageLayoutScope.insetOf(context),
            0,
            PageLayoutScope.insetOf(context),
            DsSpace.s4,
          ),
          child: _SpaceSectionGrid(
            infoExtent: 56,
            itemCount: shelves.length,
            itemBuilder: (context, index) => _CollectionCard(
              collection: shelves[index],
              onOpen: () => unawaited(showVodCollectionPanel(context, mid: mid, collection: shelves[index])),
            ),
          ),
        ),
      ],
    );
  }
}

/// The space's face, the station's own: a full-bleed banner the maker
/// hangs their identity on — their face ringed with the page's ground sits
/// on it beside the name and the signature, and the follow verb rides the
/// same line. Most accounts answer no head picture, so the latest upload's
/// cover blurred into an atmosphere takes the band; nothing at all, the
/// theme's own quiet wash — the strip is never an empty block.
final class _SpaceBanner extends StatelessWidget {
  const _SpaceBanner({
    required this.mid,
    required this.name,
    required this.avatar,
    required this.banner,
    required this.backdrop,
    required this.sign,
    required this.figures,
    required this.canFollow,
    required this.canSignIn,
  });

  final int mid;
  final String name;
  final String? avatar;

  /// The space's own banner address; most answers carry none, and then the
  /// [backdrop] takes the band.
  final String? banner;

  /// The latest upload's cover, blurred into an atmosphere the identity
  /// can sit on — the band is never a bare block. Both absent, a theme
  /// wash.
  final String? backdrop;
  final String? sign;

  /// The maker's three figures (关注 · 粉丝 · 获赞), read beside their name.
  final List<(String, String)> figures;
  final bool canFollow;
  final bool canSignIn;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final cover = banner?.trim() ?? '';
    final atmosphere = backdrop?.trim() ?? '';
    final signature = sign?.trim() ?? '';
    final onArt = cover.isNotEmpty || atmosphere.isNotEmpty;
    final ink = onArt ? OnVideoColors.foreground : colors.text;
    final avatarWidget = DsAvatar(
      initials: avatarInitials(name),
      image: (avatar?.isEmpty ?? true) ? null : cachedImage(avatar!, policy: ImageCachePolicies.avatar),
      size: DsSize.lg,
      semanticLabel: name,
    );
    final accountAction = canFollow
        ? VodFollowButton(mid: mid, name: name)
        : canSignIn
        ? DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: () => unawaited(showVodSignInPrompt(context)),
            child: Text(t.vod.signIn, maxLines: 1, overflow: TextOverflow.ellipsis),
          )
        : null;
    return SizedBox(
      height: 152,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (cover.isNotEmpty)
            // The maker's own head picture, sharp.
            Positioned.fill(
              child: DsImage(
                image: cachedImage(cover, policy: ImageCachePolicies.topicCover),
                aspectRatio: 16 / 9,
                semanticLabel: name,
              ),
            )
          else if (atmosphere.isNotEmpty)
            // No head picture on the account — most carry none. The latest
            // upload's cover blurred past recognition into a colour field
            // the identity can sit on; the band never reads as an empty
            // block.
            Positioned.fill(
              child: ClipRect(
                child: Transform.scale(
                  scale: 1.2,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 36, sigmaY: 36),
                    child: Image(
                      image: cachedImage(atmosphere, policy: ImageCachePolicies.videoCover),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            )
          else
            // Nothing to hang the wash on: the theme's own accent, quiet.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: [colors.accent.withValues(alpha: 0.24), colors.field, colors.surface],
                ),
              ),
            ),
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(decoration: BoxDecoration(gradient: kRoomCoverScrim)),
            ),
          ),
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              PageLayoutScope.insetOf(context),
              DsSpace.s16,
              PageLayoutScope.insetOf(context),
              DsSpace.s16,
            ),
            child: Row(
              spacing: DsSpace.s16,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.surface, width: 3),
                  ),
                  child: avatarWidget,
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s4,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.title.copyWith(color: ink, fontSize: 22),
                      ),
                      if (signature.isNotEmpty)
                        Text(
                          signature,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(
                            color: onArt ? OnVideoColors.foreground.withValues(alpha: 0.78) : colors.textMuted,
                          ),
                        ),
                      // The maker's three figures under their name, where the
                      // station hangs them — label beside value, one quiet
                      // line; the content area keeps only the shelves.
                      if (figures.isNotEmpty)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(top: 2),
                          child: Wrap(
                            spacing: DsSpace.s16,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              for (final (value, label) in figures)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: DsSpace.s6,
                                  children: [
                                    Text(
                                      label,
                                      style: theme.typography.caption.copyWith(
                                        color: onArt
                                            ? OnVideoColors.foreground.withValues(alpha: 0.72)
                                            : colors.textMuted,
                                      ),
                                    ),
                                    Text(
                                      value,
                                      style: theme.typography.small.copyWith(color: ink, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (accountAction != null)
                  ConstrainedBox(constraints: const BoxConstraints(maxWidth: 200), child: accountAction),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One collection's rail card: its cover over its name and last update —
/// the poster card's shape at the shelf's own width. Opening it asks the
/// panel, not a route: the collection is a reading of the space, not a
/// destination of its own.
final class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.collection, required this.onOpen});

  final ReplayCollection collection;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final cover = collection.cover.trim();
    final updated = collection.updated > 0
        ? t.vod.collectionUpdated(date: vodDateText(DateTime.fromMillisecondsSinceEpoch(collection.updated * 1000)))
        : null;
    return DsCard(
      onPressed: onOpen,
      semanticLabel: collection.name,
      style: const DsCardStyle(padding: EdgeInsets.zero),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (cover.isEmpty)
                  ColoredBox(
                    color: colors.field,
                    child: Center(
                      child: DsIcon(DsIcons.listMusic, size: theme.sizes.iconLg, color: colors.textSubtle),
                    ),
                  )
                else
                  // The picture's own box reservation (the component's
                  // contract): the shelf's card width is the only measure a
                  // cover arrives with, and without the declared ratio the
                  // component refuses to build.
                  DsImage(
                    image: cachedImage(cover, policy: ImageCachePolicies.topicCover),
                    aspectRatio: 16 / 9,
                    semanticLabel: collection.name,
                  ),
                const Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(decoration: BoxDecoration(gradient: kRoomCoverScrim)),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s6, DsSpace.s8, DsSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s3,
              children: [
                Text(
                  collection.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.small.copyWith(color: colors.text),
                ),
                if (updated != null)
                  Text(
                    updated,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The space's loading shape: the identity head and the same paged card
/// geometry, spacing and list mode the uploads settle into.
final class _SpaceSkeleton extends StatelessWidget {
  const _SpaceSkeleton({required this.layout, required this.crossSpacing, required this.mainSpacing});

  final CardLayout layout;
  final double crossSpacing;
  final double mainSpacing;

  @override
  Widget build(BuildContext context) {
    final inset = PageLayoutScope.insetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DsSkeleton(width: double.infinity, height: 152),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(inset, DsSpace.s12, inset, 0),
          child: const Row(
            spacing: DsSpace.s16,
            children: [
              DsSkeleton(width: 96, height: 30),
              DsSkeleton(width: 96, height: 30),
              Spacer(),
              DsSkeleton(width: 200, height: 30),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(inset, DsSpace.s16, inset, DsSpace.s4),
          child: SectionHeader(title: context.t.vod.uploads),
        ),
        Expanded(
          // The uploads wall's own loading face: an empty hand under
          // `isLoading` draws the grid's native card-wall skeleton, the
          // same tiles the uploads settle into — no stand-in grid of its
          // own, and no dead load-more to promise a page that cannot come.
          child: PagedCardGrid<VodVideo>(
            items: const <VodVideo>[],
            itemBuilder: (context, video) => const SizedBox.shrink(),
            layout: layout,
            listMatchesGridWidth: true,
            listMainAxisExtent: kVodCardListDesignHeight,
            infoExtent: kVodCardInfoExtent,
            crossSpacing: crossSpacing,
            mainSpacing: mainSpacing,
            isLoading: true,
            hasMore: false,
          ),
        ),
      ],
    );
  }
}

/// One section's wall: the browse wall's own delegate and measures laid
/// inside the page's scroll — the outside lists' face, row for row. The
/// section never scrolls on its own (the page owns the scroll), and its
/// tiles take the wall's fixed height, so a wide window reads the same
/// cards here a feed would. The list face borrows the uploads wall's row
/// width; a section without rows keeps the grid face under a list layout
/// (a season card has no row of its own).
/// One shelf of the space's pages: the section's tiles as the browse grid's
/// own card face, at the settings' card width. A fixed reading — the layout
/// switch belongs to the tab walls' own pair of faces (the uploads wall's),
/// and a preview squeezed into row cards reads as neither shape.
final class _SpaceSectionGrid extends ConsumerWidget {
  const _SpaceSectionGrid({required this.itemCount, required this.itemBuilder, this.infoExtent = kVodCardInfoExtent});

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// The information block the tiles reserve under their cover.
  final double infoExtent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final browse = ref.watch(browseSettingsProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = PageLayoutScope.insetOf(context);
        final raw = constraints.maxWidth - inset * 2;
        final content = raw > 0 ? raw : 0.0;
        final cardExtent = browseSettingsExtentForWidth(content, browse, crossSpacing: browse.crossSpacing);
        final columns = content <= 0 ? 1 : math.max(1, (content / (cardExtent + browse.crossSpacing)).ceil());
        final tileWidth = (content - browse.crossSpacing * (columns - 1)) / columns;
        // The wall's own tile: the cover's ratio with the information block
        // under it, the block growing alone with the viewer's text.
        final tileHeight = coverCardTileHeight(
          context,
          tileWidth,
          coverAspect: kRoomCardCoverRatio,
          infoExtent: infoExtent,
        );
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: cardExtent,
            mainAxisSpacing: browse.mainSpacing,
            crossAxisSpacing: browse.crossSpacing,
            mainAxisExtent: tileHeight,
            childAspectRatio: 1,
          ),
          itemCount: itemCount,
          itemBuilder: itemBuilder,
        );
      },
    );
  }
}
