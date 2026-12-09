import 'dart:async' show Timer, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:live_sites/live_sites.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/modules/live/popular/popular_controller.dart';
import 'package:pure_live/modules/live/popular/room_card.dart' show RoomCard;
import 'package:pure_live/modules/live/popular/room_card_menu.dart';
import 'package:pure_live/modules/live/search/search.dart';
import 'package:pure_live/shared/shared.dart';

/// The popular page (the reference's `PopularPage`): one tab per platform
/// of the discovery-capable sites, each tab holding its own paged feed of
/// recommendations — the feeds stay while the app runs, so switching tabs
/// never refetches; the ⌄ at the tabs' end opens every platform in a menu.
///
/// A platform without recommendations says so in the feed's place instead
/// of failing silently.
final class PopularPage extends ConsumerStatefulWidget {
  /// The popular page.
  const PopularPage({super.key});

  @override
  ConsumerState<PopularPage> createState() => _PopularPageState();
}

final class _PopularPageState extends ConsumerState<PopularPage> with WidgetsBindingObserver {
  /// One scroll controller per platform, kept while the page lives: a
  /// platform left and returned to lands where the viewer left it (the
  /// reference's TabBarView behaviour).
  final Map<String, ScrollController> _scrolls = {};

  /// Platform display names from the registry, rebuilt per call: the tab
  /// row's `nameOf` asks a handful of ids per build, so the map costs less
  /// than keeping a field in step with the registry's changes. A read, not
  /// a watch: the picker panel's builds call `nameOf` outside this widget's
  /// build, and a static registry has nothing to subscribe to anyway.
  Map<String, String> get _names => {
    for (final site in ref.read(sitesProvider).all) site.manifest.id: localizedSiteName(site),
  };

  /// A return from the background after this long refreshes the shown
  /// platform (the reference's resume rule).
  static const Duration _resumeRefreshAfter = Duration(seconds: 15);

  DateTime? _backgroundedAt;

  /// Whether a platform-display fallback is already waiting for the frame:
  /// one move per hidden selection, not one per build.
  bool _platformFallbackScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The feed never loads from inside its own build; the page asks, and
    // only for the platform the viewer is looking at. An empty registry
    // (every platform lacks discovery) answers '' — opening that would
    // file a garbage error entry under an id no tab ever shows.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final platform = ref.read(popularSiteProvider);
      if (platform.isEmpty) return;
      unawaited(ref.read(popularCatalogProvider.notifier).open(platform));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final controller in _scrolls.values) {
      controller.dispose();
    }
    _scrolls.clear();
    super.dispose();
  }

  ScrollController _scrollOf(String platform) => _scrolls[platform] ??= ScrollController();

  /// The shown platform's reload: the refreshed catalogue restarts at its
  /// first page, so the scroll goes with it — the same reset a pager move
  /// makes. The resume path and the head button share this one shape, so a
  /// viewer parked deep in the old catalogue never stays there over page 1.
  Future<void> _refreshPlatform(String platform) async {
    // A walk already running refuses the refresh and moves nothing: no
    // catalogue restart, no yanking a viewer parked deep in the endless
    // list back to page 1 for nothing (the head button disables itself on
    // loading; only the resume path can hit this) — the guard is the
    // controller's refreshIfIdle, shared with the feed's retry.
    final refreshed = await ref.read(popularCatalogProvider.notifier).refreshIfIdle(platform);
    if (!refreshed || !mounted) return;
    // The jump waits out the frame the refreshed catalogue rebuilds in: a
    // pane that held no grid (an error, an empty note) kept the scroller
    // detached, and the re-attached grid would otherwise restore the old
    // catalogue's stored offset over page 1 (the inline search's rule).
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final scroller = _scrolls[platform];
    if (scroller == null || !scroller.hasClients) return;
    scroller.jumpTo(0);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A desktop window that minimizes or is fully covered never reaches
    // `paused` — that is `hidden` there (and `hidden` precedes `paused` on
    // mobile, so the double stamp is harmless).
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _backgroundedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final away = _backgroundedAt == null ? Duration.zero : DateTime.now().difference(_backgroundedAt!);
      _backgroundedAt = null;
      if (away >= _resumeRefreshAfter) {
        // The lifecycle lands mid-frame at times: the refresh waits for the
        // frame's end, and a torn-down page does not reach the providers.
        unawaited(
          Future.microtask(() {
            // The state's own mounted: the microtask lands after the frame, and a
            // page already gone has nothing left to sync.
            if (!mounted) return;
            // An inline search owns the surface while it is up: the browse
            // feed is unmounted, so the refresh's head jump below would
            // never land and the exit would restore the stored deep offset
            // over a restarted page-1 catalogue (the jump's own comment).
            // Skipping costs nothing — the next resume taken on the browse
            // face, or the viewer's own refresh, covers the gap.
            if (ref.read(popularInlineSearchProvider) != null) return;
            unawaited(_refreshPlatform(ref.read(popularSiteProvider)));
          }),
        );
      }
    }
  }

  /// The shown platform was hidden in the settings while another one is
  /// still visible: move to the first visible one and load its feed, rather
  /// than leaving the hidden platform's rooms behind an absent tab.
  void _schedulePlatformFallback() {
    if (_platformFallbackScheduled) return;
    _platformFallbackScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _platformFallbackScheduled = false;
      if (!mounted) return;
      final current = ref.read(popularSiteProvider);
      final visible = ref.read(popularCatalogProvider.notifier).platformIds();
      if (visible.isEmpty || visible.contains(current)) return;
      final next = visible.first;
      ref.read(popularSiteProvider.notifier).select(next);
      unawaited(ref.read(popularCatalogProvider.notifier).open(next));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final platform = ref.watch(popularSiteProvider);
    // The platform list and its order are settings this page follows live:
    // watching the notifier alone would leave the tabs stale until another
    // rebuild.
    ref
      ..watch(sitesDisplayProvider)
      ..watch(sitesOrderProvider);
    final ids = ref.watch(popularCatalogProvider.notifier).platformIds();
    // The platform list can change under an open page (the settings hide
    // the shown platform, or a backup restores another display set): move
    // to a visible one instead of showing rooms behind an absent tab.
    if (ids.isNotEmpty && !ids.contains(platform)) _schedulePlatformFallback();
    final inline = ref.watch(popularInlineSearchProvider);
    // An inline search (the toolbar's word) takes the page: the platform's
    // own results grid under a search bar, browsing one keypress away.
    // The platform is watched, not frozen, so a tab switch during the
    // search re-runs it there.
    if (inline != null) {
      return _InlineSearchFeed(platform: platform, query: inline);
    }
    if (ids.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.flame),
          title: Text(t.common.empty),
          description: Text(t.popular.emptyDescription),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.antenna, size: 16),
              onPressed: () => openSettingsSectionStandalone(context, ref, SettingsSection.sitesDisplay),
              child: Text(t.settings.sitesDisplay),
            ),
          ],
        ),
      );
    }

    void choosePlatform(String id) {
      ref.read(popularSiteProvider.notifier).select(id);
      unawaited(ref.read(popularCatalogProvider.notifier).open(id));
    }

    void managePlatforms() => openSettingsSectionStandalone(context, ref, SettingsSection.sitesDisplay);
    // The feed's own reload: the shown platform's first page, asked again.
    // The refreshed catalogue restarts at its first page, so the scroll goes
    // with it — the same reset a pager move makes.
    final loadingFeed = ref.watch(popularCatalogProvider.select((catalog) => catalog[platform]?.loading ?? false));
    Future<void> refreshFeed() => _refreshPlatform(platform);

    final narrow = PageLayoutScope.isNarrow(context) || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
    final refresh = DsTooltip(
      excludeFromSemantics: true,
      message: t.common.refresh,
      child: DsButton.icon(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.common.refresh,
        loading: loadingFeed,
        onPressed: loadingFeed ? null : () => unawaited(refreshFeed()),
        icon: const DsIcon(DsIcons.refreshCw, size: 16),
      ),
    );
    // The page hands no platform or layout verb to the shell: the platform
    // row carries its own wall, and the funnel carries the layout switch.
    // The narrow head keeps the refresh alone: the platform row keeps its
    // chips and wall chevron below, and the layout switch moved into the
    // filter panel the tab row's funnel opens — one entry per verb.
    final narrowActions = narrow ? <Widget>[refresh] : const <Widget>[];
    final tabs = PlatformTabRow(
      platforms: ids,
      current: platform,
      nameOf: _platformName,
      semanticLabel: t.navigation.hot,
      // The wall stays on the row at every width: the wide toolbar carries
      // no separate picker, and the narrow head no longer repeats it.
      showLayoutToggle: !narrow,
      onManagePlatforms: managePlatforms,
      onChanged: choosePlatform,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (narrow)
          PageHeadActionsScope(owner: NavigationItem.hot, actions: narrowActions, child: const SizedBox.shrink()),
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          // The tabs stay alone when the page's width stacks its toolbar;
          // its verbs then ride the shell's head line, the usual phone rule.
          // The funnel is the one verb the row keeps: the panel behind it is
          // where the layout switch and every future small filter live.
          child: narrow
              ? ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    spacing: DsSpace.s8,
                    children: [
                      Expanded(child: tabs),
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
                    ],
                  ),
                )
              : ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    spacing: DsSpace.s8,
                    children: [
                      Expanded(child: tabs),
                      refresh,
                    ],
                  ),
                ),
        ),
        Expanded(
          child: _PlatformFeed(key: ValueKey(platform), platform: platform, scrollController: _scrollOf(platform)),
        ),
      ],
    );
  }

  /// The narrow feed's filter panel: the layout switch, the one filter that
  /// is a small closed set. The platform row keeps its own chips above.
  Future<void> _openFilterPanel(BuildContext context) {
    final t = context.t;
    return showAppPanel<void>(
      context: context,
      builder: (_) => AppPanel(
        title: Text(t.common.filter),
        minChildHeight: 0,
        child: const DsListSection(children: [LayoutFilterRow()]),
      ),
    );
  }

  String _platformName(String id) => _names[id] ?? id;
}

/// One platform's feed: the home feed's own card grid over the catalogue's
/// entry for [platform].
final class _PlatformFeed extends ConsumerStatefulWidget {
  const _PlatformFeed({required this.platform, this.scrollController, super.key});

  /// The platform whose recommendations show.
  final String platform;

  /// The kept controller of this platform's tab (see the page's state).
  final ScrollController? scrollController;

  @override
  ConsumerState<_PlatformFeed> createState() => _PlatformFeedState();
}

final class _PlatformFeedState extends ConsumerState<_PlatformFeed> {
  /// The page the viewer asked the pager for. The stored page still names
  /// what the grid holds until the rooms arrive, so the pager would
  /// otherwise sit on the old number for the whole load.
  int? _askedPage;

  /// The error bar's retry over kept rooms, routed by the failure's origin
  /// (the controller's marker): a refresh failure re-runs the refresh and
  /// its scroll reset — a walk always answers, however the feed ended —
  /// while a continuation failure keeps the in-place ask (the narrow walk
  /// appends, the wide page re-presents), the shape the load-failure retry
  /// was built for.
  Future<void> _retryError({required bool wide}) async {
    final reloaded = await ref.read(popularCatalogProvider.notifier).retryError(widget.platform, wide: wide);
    if (!reloaded || !mounted) return;
    // The same wait the refresh keeps: a pane that held no grid kept the
    // scroller detached, and the re-attached grid would restore the
    // pre-failure offset over the re-presented first page.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final scroller = widget.scrollController;
    if (scroller == null || !scroller.hasClients) return;
    scroller.jumpTo(0);
  }

  /// The feed's reload (the error bar's retry, the web fallback's): the
  /// refreshed catalogue restarts at its first page, so the scroll goes
  /// with it — the same reset the head button's refresh makes.
  Future<void> _refresh() async {
    // A walk already running refuses the refresh and moves nothing: the
    // same stand-down the page-level refresh keeps (one shared
    // refreshIfIdle guard), so a rejected ask never yanks a viewer parked
    // deep in the list back to page 1 for nothing.
    final refreshed = await ref.read(popularCatalogProvider.notifier).refreshIfIdle(widget.platform);
    if (!refreshed || !mounted) return;
    // The head jump waits out the rebuild frame (the page-level refresh's
    // rule): a pane that held no grid kept the scroller detached, and the
    // re-attached grid would restore the old catalogue's stored offset.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final scroller = widget.scrollController;
    if (scroller == null || !scroller.hasClients) return;
    scroller.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final platform = widget.platform;
    final controller = ref.read(popularCatalogProvider.notifier);
    final feed = ref.watch(popularCatalogProvider.select((catalog) => catalog[platform]));

    final settings = ref.watch(browseSettingsProvider);
    final state =
        feed ??
        (
          rooms: const <LiveRoom>[],
          page: 1,
          pageSize: roomFeedRequestSize(platform),
          hidden: 0,
          hasMore: true,
          // Skeleton, not a settled empty: the first open waits for a
          // post-frame callback, so the very first build has no feed yet —
          // a `false` here would paint the empty state one frame before
          // the real loading state arrives.
          loading: true,
          error: null,
        );
    final wide = PageLayoutScope.isPaging(context);
    final inset = PageLayoutScope.insetOf(context);
    // A platform whose native feed ended empty or failed still has its own
    // web directory: the native channel is not the only way in.
    final webUrl = webLiveUrl(platform);
    if (webUrl != null && state.rooms.isEmpty && !state.loading && (state.error != null || !state.hasMore)) {
      final site = ref.read(sitesProvider).getById(platform);
      final title = site == null ? platform : localizedSiteName(site);
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.globe),
          title: Text(t.search.webVersionTitle),
          description: Text(
            state.error == null && state.hidden > 0
                ? t.popular.hiddenUnplayable(count: state.hidden)
                : (_feedFailureText(t, state.error) ?? t.search.webVersionDescription),
          ),
          actions: [
            if (state.error != null)
              DsButton(
                variant: DsButtonVariant.secondary,
                onPressed: () => unawaited(_refresh()),
                leading: const DsIcon(DsIcons.refreshCw, size: 16),
                child: Text(t.common.retry),
              ),
            // The filter hid every fetched room: the grid's hidden note is
            // the way out, and it never builds in this branch — the same
            // one-tap turn stands in here, or a fully gated platform
            // dead-ends behind the web detour.
            if (state.hidden > 0 && !ref.watch(showUnplayableProvider))
              DsButton(
                variant: DsButtonVariant.secondary,
                onPressed: () => ref.read(showUnplayableProvider.notifier).setShow(value: true),
                child: Text(t.common.show),
              ),
            DsButton(
              onPressed: () => unawaited(
                context.push(
                  RouteNames.webSearch,
                  extra: WebSearchRequest(uri: webUrl, platform: platform, title: title),
                ),
              ),
              leading: const DsIcon(DsIcons.globe, size: 16),
              child: Text(t.search.webVersion),
            ),
          ],
        ),
      );
    }
    // The platform's own recommendation order, shown as-is.
    final ordered = state.rooms;
    // Desktop pages slice the platform catalogue locally, so fixed-window
    // platforms (Douyu 40, Huya ~120) and asked-size ones page the same
    // way, and the viewer's page size never moves a server boundary.
    final rooms = wide ? roomPageOf(ordered, state.page, state.pageSize) : ordered;
    Widget cardFor(BuildContext context, LiveRoom room, {bool listRow = false}) {
      void open() =>
          openRoom(context, platform: room.ref.platform, roomId: room.ref.roomId, room: room, playlist: rooms);
      return RoomCardMenu(
        room: room,
        onOpen: open,
        child: RoomCard(room: room, listRow: listRow, onOpen: open, livePreview: true),
      );
    }

    final grid = CardGrid<LiveRoom>(
      scrollController: widget.scrollController,
      items: rooms,
      layout: ref.watch(browseLayoutProvider),
      listMatchesGridWidth: true,
      listMainAxisExtent: kRoomCardListDesignHeight,
      listItemBuilder: (context, room) => cardFor(context, room, listRow: true),
      crossSpacing: settings.crossSpacing,
      mainSpacing: settings.mainSpacing,
      isLoading: state.loading,
      // The end of the list pages it in both layouts: the phone appends the
      // platform's next block, the desktop asks the pager for its next page —
      // the same ask its arrows and numbers make — so the wheel and
      // DsPagination never disagree about which page is shown.
      hasMore: state.hasMore,
      // Only the endless list asks from a scroll; a paged grid never does
      // (its scroll paths all stand down), the desktop page belongs to the
      // pager and its own handler below.
      paged: wide,
      onLoadMore: wide
          ? null
          : () async {
              await controller.loadMore(platform);
            },
      error: _feedFailureText(t, state.error),
      // The bar's retry matches where the failure sat: an empty catalogue
      // restarts whole; a failure under rooms routes by its origin — a
      // refresh failure re-runs the refresh (loadMore would refuse an
      // exhausted walk; the wide pager's early exit would only clear the
      // banner), a continuation failure continues where the walk stopped —
      // the same in-place ask the scroll's own retry makes.
      onRetry: state.rooms.isEmpty ? _refresh : () => unawaited(_retryError(wide: wide)),
      // A pull reloads the first page; a failure keeps the rooms and is
      // explained in the bar over them.
      onRefresh: () => controller.refresh(platform),
      refreshError: _feedFailureText(t, state.error),
      itemBuilder: cardFor,
    );
    // The reference's hidden-count line: rooms the discovery filter keeps
    // out of the page are counted, not dropped silently, and one action
    // turns the setting over so they show.
    final hiddenNote = state.hidden > 0 && !ref.watch(showUnplayableProvider)
        ? Padding(
            padding: EdgeInsets.fromLTRB(
              inset,
              DsSpace.s8,
              inset,
              math.max(wide ? DsSpace.s4 : DsSpace.s20, MediaQuery.paddingOf(context).bottom),
            ),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                DsIcon(DsIcons.circleAlert, size: 16, color: colors.textMuted),
                Expanded(
                  child: Text(
                    t.popular.hiddenUnplayable(count: state.hidden),
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
                ),
                DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  onPressed: () => ref.read(showUnplayableProvider.notifier).setShow(value: true),
                  child: Text(t.common.show),
                ),
              ],
            ),
          )
        : null;
    // The grid keeps one ancestry: the note is a row of the same Column as
    // the grid, never a wrapper that swaps the Column in over the bare grid
    // — a swap would tear the grid's element down and reset its scroll. No
    // head above the wall: the page is 热门, the wall needs no second name.
    // The keyed subtree gives the kept per-platform controller its storage
    // slot: keepScrollOffset restores only through a PageStorageKey on the
    // attach path, and without one every platform switch lands back at the
    // top despite the promise in the page's state (the areas page keeps the
    // same bucket shape).
    final feedView = KeyedSubtree(
      key: PageStorageKey('popular-$platform'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: grid),
          ?hiddenNote,
        ],
      ),
    );
    // A wide window pages by number (the reference's desktop feed) — the
    // kit's pagination: numbers with gaps, arrows at the ends; a narrow
    // one keeps the infinite scroll, thumbs do not page. The count is the
    // local slices plus one while the platform may still have rooms.
    if (!wide) return feedView;
    // The pill moves to the page just asked for while it loads; the stored
    // page still names what the grid holds, so the pager would otherwise sit
    // on the old number for the whole request.
    final shownPage = _askedPage ?? state.page;
    // Count from the shown page, not the stored one (the search flow's rule
    // below): a long jump's first request has not landed yet, so a stored-page
    // count is smaller than the asked page and the kit's clamp would snap the
    // pill back to a page nobody asked for.
    final pages = roomPageCount(
      page: shownPage,
      roomCount: state.rooms.length,
      pageSize: state.pageSize,
      hasMore: state.hasMore,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: feedView),
        // Rooms own the pager: a failure or first-load skeleton pane
        // replaces the grid and its retry is the one exit — a pager beneath
        // it would offer empty pages to turn.
        if (pages > 1 && state.rooms.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(
              inset,
              DsSpace.s12,
              inset,
              math.max(DsSpace.s12, MediaQuery.paddingOf(context).bottom),
            ),
            child: Center(
              child: DsPagination(
                page: shownPage,
                pageCount: pages,
                onChanged: (next) {
                  // A page already in flight drops the press: the pager keeps
                  // its normal ink instead of greying out under the viewer.
                  // The build's snapshot can be a frame stale (a resume fill
                  // starting in between), so the live state answers here — a
                  // refused ask must not pin the old page's grid to its head.
                  if (ref.read(popularCatalogProvider)[platform]?.loading ?? true) return;
                  setState(() => _askedPage = next);
                  // A new page starts at its head, as desktop pagers do.
                  if (widget.scrollController?.hasClients ?? false) widget.scrollController!.jumpTo(0);
                  unawaited(
                    controller.loadPage(platform, next).whenComplete(() {
                      if (mounted) setState(() => _askedPage = null);
                    }),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// The feed's failure words. This app's own verdicts — the open path's
/// capability refusal — read as sentences; the platform's answers stay as
/// they came, like the multiview pane's rule.
String? _feedFailureText(Translations t, LiveSiteError? error) {
  if (error == null) return null;
  if (error is LiveSiteUnsupported && error.message == kNoDiscoveryCapability) return t.popular.feedNoCapability;
  return error.message;
}

/// The popular page's inline search results: the search controller runs
/// over the browsed platform (rooms), the results as the feed's own card
/// grid, the search bar above naming the word and the platform with the
/// way back.
final class _InlineSearchFeed extends ConsumerStatefulWidget {
  const _InlineSearchFeed({required this.platform, required this.query});

  /// The platform whose rooms are searched (the browsed one).
  final String platform;

  /// The word handed by the toolbar.
  final String query;

  @override
  ConsumerState<_InlineSearchFeed> createState() => _InlineSearchFeedState();
}

final class _InlineSearchFeedState extends ConsumerState<_InlineSearchFeed> {
  /// The desktop page shown, a local slice of the accumulated results.
  int _page = 1;

  /// The page just asked for while its fill runs (the browse feed's
  /// `_askedPage`): the pill would otherwise sit on the old number for the
  /// whole request. Nulled when the turn lands or the search re-runs.
  int? _askedPage;

  /// The size the page number is measured in: search stays on the server's
  /// own window, so a display page is one request's worth of rooms.
  final int _pageSize = searchRequestSize;

  /// The results grid's scroll position across page jumps.
  final ScrollController _scroll = ScrollController();

  /// One more than the newest search this feed started. A page turn still
  /// in flight when the word or the platform changed checks it when its ask
  /// lands: the stale turn must not move the new search's page number.
  int _epoch = 0;

  /// The scope controller this feed pinned (captured while alive: the
  /// dispose restore cannot read a notifier through a torn-down ref).
  SearchSiteController? _scopeNotifier;

  @override
  void initState() {
    super.initState();
    // The search runs on arrival (and on a re-word, when the widget is
    // rebuilt by the provider) — pinned to the browsed platform.
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_run()));
  }

  @override
  void dispose() {
    // The pinned scope goes back to the viewer's stored choice, the room
    // picker's own restore: moving provider state is refused during
    // teardown, so the restore waits for the next frame. It puts back the
    // *persisted* choice — a transient another passing surface left
    // showing must not be what the search page opens on.
    final scope = _scopeNotifier;
    if (scope != null) {
      Timer.run(scope.restorePersistedScope);
    }
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_InlineSearchFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query || oldWidget.platform != widget.platform) {
      _page = 1;
      _askedPage = null;
      _epoch++;
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_run()));
    }
  }

  /// Runs the search from page 1 and fills the first display page.
  Future<void> _run() async {
    if (!mounted) return;
    final epoch = ++_epoch;
    // A fresh search restarts at page 1: an in-flight turn's optimism must
    // not pin the pill on a page the new results never reach.
    if (_askedPage != null) setState(() => _askedPage = null);
    // The browsed platform names the scope for this word only: a passing
    // feed must not rewrite the viewer's own stored search scope. Rooms are
    // pinned the same way — the grid below shows room cards, so the search
    // page's remembered tab (streamers, areas) must not decide what an
    // embedded feed runs.
    final scope = ref.read(searchSiteIdProvider.notifier);
    _scopeNotifier = scope;
    scope.showTransient(widget.platform);
    await ref.read(searchProvider.notifier).search(widget.query, target: LiveSearchTarget.rooms);
    if (!mounted || epoch != _epoch) return;
    await _ensurePage(epoch);
  }

  /// Fetches whatever the shown page of [_pageSize] hits still needs, then
  /// clamps the local page when the walk ended short.
  Future<void> _ensurePage(int epoch) async {
    if (!mounted) return;
    await ref.read(searchProvider.notifier).ensureResultsFor(page: _page, pageSize: _pageSize);
    if (!mounted || epoch != _epoch) return;
    final search = ref.read(searchProvider);
    if (!search.hasMore) {
      final last = roomLastPage(search.rooms.length, _pageSize);
      if (_page > last) setState(() => _page = last);
    }
    // The head jump waits out the frame the results rebuild in: the state
    // write lands in this microtask cascade while the grid re-attaches its
    // scrollable next frame — jumping now would skip (no clients), and the
    // re-attached grid would restore the stored offset of the previous
    // word over brand-new results. One frame later the jump both lands
    // and overwrites that stored offset: fresh results read from their
    // head, as the retry path's rule already says.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || epoch != _epoch) return;
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final search = ref.watch(searchProvider);
    final settings = ref.watch(browseSettingsProvider);
    final narrow = PageLayoutScope.isNarrow(context) || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
    return KeyedSubtree(
      // The one feed's storage slot: the controller is kept across the
      // browse/search round-trip, so its offset restores through a
      // PageStorageKey like the browse feed's per-platform slots do.
      key: const PageStorageKey('popular-inline'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (narrow)
            PageHeadActionsScope(
              owner: NavigationItem.hot,
              actions: [layoutHeadVerb(context, ref)],
              child: const SizedBox.shrink(),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
            // The toolbar's word as the kit's callout, the areas page's own
            // line: what is being searched and the way back to the feed.
            // Wide screens have no head actions row, so the grid/list
            // switch rides beside the callout — the narrow fold provides
            // the same verb, and the grid below reads the same setting.
            child: Row(
              spacing: DsSpace.s8,
              children: [
                Expanded(
                  child: DsAlert(
                    title: Text(t.popular.inlineAt(platform: _platformName(), query: widget.query)),
                    // The grid below carries the loading state itself
                    // (skeletons and the footer tile), so the callout stays
                    // one plain action.
                    action: DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      onPressed: () => ref.read(popularInlineSearchProvider.notifier).clear(),
                      leading: const DsIcon(DsIcons.x, size: 14),
                      child: Text(t.popular.backToBrowse),
                    ),
                  ),
                ),
                if (!narrow) layoutHeadVerb(context, ref),
              ],
            ),
          ),
          Expanded(child: _pagedResults(context, search, settings)),
        ],
      ),
    );
  }

  /// The results grid; a wide window pages it by number exactly like the
  /// browse feed, a narrow one scrolls forever. The pages are local slices
  /// of the accumulated results, so the viewer's page size never moves a
  /// server page boundary.
  Widget _pagedResults(BuildContext context, SearchState search, BrowseSettings settings) {
    final t = context.t;
    final wide = PageLayoutScope.isPaging(context);
    final inset = PageLayoutScope.insetOf(context);
    final page = wide ? _page : 1;
    final pageSize = _pageSize;
    final rooms = wide ? roomPageOf(search.rooms, page, pageSize) : search.rooms;
    Widget cardFor(BuildContext context, LiveRoom room, {bool listRow = false}) {
      void open() =>
          openRoom(context, platform: room.ref.platform, roomId: room.ref.roomId, room: room, playlist: rooms);
      return RoomCardMenu(
        room: room,
        onOpen: open,
        child: RoomCard(room: room, listRow: listRow, onOpen: open, livePreview: true),
      );
    }

    final grid = CardGrid<LiveRoom>(
      scrollController: _scroll,
      items: rooms,
      layout: ref.watch(browseLayoutProvider),
      listMatchesGridWidth: true,
      listMainAxisExtent: kRoomCardListDesignHeight,
      listItemBuilder: (context, room) => cardFor(context, room, listRow: true),
      crossSpacing: settings.crossSpacing,
      mainSpacing: settings.mainSpacing,
      isLoading: search.loading,
      // Only the endless list asks from a scroll; a paged grid never does,
      // the desktop page belongs to the pager below.
      hasMore: search.hasMore,
      paged: wide,
      onLoadMore: wide
          ? null
          : () async {
              await ref.read(searchProvider.notifier).loadMore();
            },
      error: searchFailureText(t, search.error),
      // The retry restarts the search at page 1, so the feed's cursor must
      // follow: left on a page the fresh results never reach, the grid
      // would slice page 1's rooms into an empty "no results" page. The
      // jump also overwrites the stored offset, or the skeleton's detach
      // would hand the re-attached grid the pre-retry position back — the
      // fresh results must read from their head (the browse feed's
      // _ensurePage lands the same way).
      onRetry: () {
        // The retry restarts the walk from page 1, so an in-flight page
        // turn is stale for the fresh results — the same invalidation a
        // re-word makes above, or its landing would pin the new walk's
        // page number to the old walk's answer.
        if (_page != 1) setState(() => _page = 1);
        if (_askedPage != null) setState(() => _askedPage = null);
        _epoch++;
        if (_scroll.hasClients) _scroll.jumpTo(0);
        unawaited(ref.read(searchProvider.notifier).retry());
      },
      // The pull runs the same ask as the retry (the browse feed above
      // pulls to refresh; without it the results had no re-ask at all).
      onRefresh: () async {
        if (_page != 1) setState(() => _page = 1);
        if (_askedPage != null) setState(() => _askedPage = null);
        _epoch++;
        if (_scroll.hasClients) _scroll.jumpTo(0);
        await ref.read(searchProvider.notifier).retry();
      },
      // The endless list says when the next page failed over rooms still
      // standing, like the browse feed above does — silence there reads as
      // the list's end.
      refreshError: searchFailureText(t, search.error),
      emptyIcon: DsIcons.searchX,
      emptyTitle: t.search.noResultsTitle,
      itemBuilder: cardFor,
    );
    if (!wide) return grid;
    final last = roomLastPage(search.rooms.length, pageSize);
    // The pill moves to the page just asked for while it loads (the browse
    // feed's rule above): the stored page still names what the grid holds,
    // and a fill can take several requests.
    final shown = _askedPage ?? (search.hasMore ? page : math.min(page, last));
    final pages = roomPageCount(
      page: shown,
      roomCount: search.rooms.length,
      pageSize: pageSize,
      hasMore: search.hasMore,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: grid),
        // Rooms own the pager, as the browse feed's pager does: a failure
        // or skeleton pane's retry is the one exit under the grid.
        if (pages > 1 && search.rooms.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(
              inset,
              DsSpace.s12,
              inset,
              math.max(DsSpace.s12, MediaQuery.paddingOf(context).bottom),
            ),
            child: Center(
              child: DsPagination(
                page: shown,
                pageCount: pages,
                onChanged: (next) {
                  // A page already in flight drops the press; the pager keeps
                  // its normal ink instead of greying out under the viewer.
                  // The build's snapshot can be a frame stale (a fill starting
                  // in between): the live state answers here, so a refused ask
                  // does not pin the old page's grid to its head.
                  if (ref.read(searchProvider).loading) return;
                  setState(() => _askedPage = next);
                  if (_scroll.hasClients) _scroll.jumpTo(0);
                  unawaited(
                    _showPage(next, pageSize).whenComplete(() {
                      if (mounted) setState(() => _askedPage = null);
                    }),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  /// Moves to [page], fetching more results first when the local catalogue
  /// does not reach it.
  Future<void> _showPage(int page, int pageSize) async {
    final epoch = _epoch;
    await ref.read(searchProvider.notifier).ensureResultsFor(page: page, pageSize: pageSize);
    // A word or platform that arrived while the ask ran owns the page
    // number now; the stale turn has nothing to say about it.
    if (!mounted || epoch != _epoch) return;
    final search = ref.read(searchProvider);
    // A page that failed leaves the cursor where it was: the error card
    // owns the grid, and the retry above restarts the walk at page 1.
    if (search.error != null) return;
    final last = roomLastPage(search.rooms.length, pageSize);
    final shown = search.hasMore ? page : math.min(page, last);
    if (shown != _page) setState(() => _page = shown);
  }

  String _platformName() {
    final site = ref.read(sitesProvider).getById(widget.platform);
    return site == null ? widget.platform : localizedSiteName(site);
  }
}
