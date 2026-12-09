import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/modules/live/areas/controllers/area_rooms_controller.dart';
import 'package:pure_live/modules/live/areas/data/area_follow_repository.dart';
import 'package:pure_live/modules/live/popular/popular.dart';
import 'package:pure_live/shared/shared.dart';

/// One area's rooms (the reference's `kAreaRooms`): its own page under the
/// areas grid, on the root navigator on both desktop and mobile — back
/// returns to the grid wherever it was opened from.
///
/// The area rides in as the push's extra; the site is the area's own
/// platform looked up in the registry, not the viewer's preferred one — a
/// 抖音 area opened while 京东 is preferred still asks 抖音.
final class AreaRoomsPage extends ConsumerStatefulWidget {
  /// The rooms of [areaId], opened with the [area] itself when the route
  /// carried it.
  const AreaRoomsPage({required this.platform, required this.areaId, this.area, super.key});

  /// The area's platform id, for the title when the object is missing.
  final String platform;

  /// The area's id.
  final String areaId;

  /// The area object, when the route was opened in-app.
  final LiveArea? area;

  @override
  ConsumerState<AreaRoomsPage> createState() => _AreaRoomsPageState();
}

final class _AreaRoomsPageState extends ConsumerState<AreaRoomsPage> with RouteAware {
  /// The grid's scroll position across page changes and layout switches.
  final ScrollController _scroll = ScrollController();

  /// Cached while the state is alive: the observer is gone from `ref` by the
  /// time dispose runs (the tv shell's rule).
  RouteObserver<ModalRoute<void>>? _observer;

  /// The page the viewer asked the pager for. The stored page still names
  /// what the grid holds until the rooms arrive, so the pager would
  /// otherwise sit on the old number for the whole load (the popular feed's
  /// own pill).
  int? _askedPage;

  /// Whether the opening ask went out (or cannot go out at all): a deep
  /// link without the area object has nothing to load, and the skeleton
  /// must not stand in for that forever.
  bool _opened = false;

  /// Whether the open cannot go out because the platform has retired: the
  /// followed area is real but its site is gone from the registry, so the
  /// pane says so instead of a failure whose "open it again" advice could
  /// never succeed (the favorites' own rule — a retired platform's follows
  /// can no longer be refreshed or opened).
  bool _retired = false;

  @override
  void dispose() {
    _observer?.unsubscribe(this);
    _scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _observer = ref.read(routeObserverProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) _observer?.subscribe(this, route);
  }

  @override
  void didPopNext() {
    // The room over this page can push another area's page (the identity
    // bar's `平台 · 分区`), and that page hands the one shared rooms feed
    // its own area — leaving this page, still underneath and watching the
    // same provider, dressed in the other area's rooms. The comeback takes
    // the feed back; for an area nobody touched, `init` is its own no-op.
    _open();
  }

  /// Asks the shared feed for this page's area. A repeat for the area
  /// already open is the controller's no-op — a hot reload, or the return
  /// above, must not restart the feed.
  void _open() {
    if (!mounted) return;
    final area = widget.area;
    final sites = ref.read(sitesProvider);
    final site = area == null ? null : sites.getById(area.platform) ?? sites.getById(widget.platform);
    if (area == null || site == null) {
      // A deep link without the object cannot load; say so instead of
      // spinning. An area whose platform has since retired gets its own
      // verdict: the "go back and open it again" advice would never land.
      final retired = area != null && SiteFacts.isRetired(widget.platform);
      setState(() {
        _opened = true;
        _retired = retired;
      });
      return;
    }
    _opened = true;
    // The area names its own platform; the preferred site is the viewer's
    // home platform and may be another one entirely.
    unawaited(ref.read(areaRoomsProvider.notifier).init(site: site, area: area));
  }

  /// The head refresh, the error bar's retry and the pull all end at the
  /// same place: a rebuilt catalogue restarts at its first page, so the
  /// scroll goes with it. The jump waits out the frame the rebuilt grid
  /// returns in — a pane that held no grid kept the scroller detached, and
  /// the re-attached grid would restore the old offset over page 1 (the
  /// popular page's own shape). A refused or failed reload answers false
  /// and moves nothing: a viewer parked deep in a catalogue the refresh
  /// could not replace stays put, and a pull is already at the top.
  Future<void> _reloadToTop() async {
    final rebuilt = await ref.read(areaRoomsProvider.notifier).reload();
    if (!rebuilt || !mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !_scroll.hasClients) return;
    _scroll.jumpTo(0);
  }

  /// The retired pane's cleanup: the followed shelf's own removal, from the
  /// one pane that can never load its way out. A write that refuses says
  /// so (the shelf's heart rule); a landed removal just says done.
  Future<void> _unfollowRetired() async {
    final area = widget.area;
    if (area == null || !mounted) return;
    try {
      await ref.read(followedAreasProvider.notifier).remove(area.identityKey);
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: context.t.areas.followFailed, status: DsStatus.danger);
      return;
    }
    if (!mounted) return;
    showDsToast(context: context, title: context.t.areas.unfollowedDone);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(areaRoomsProvider);
    final colors = DsTheme.colorsOf(context);
    final wallpaper = BackgroundActiveScope.isActiveOf(context);
    final settings = ref.watch(browseSettingsProvider);
    // The parent's name rides along when the area knows it: a partition
    // jumped to from a room reads "网游 · 英雄联盟", not a bare leaf. The
    // platform rides after it as the caption: several platforms carry an
    // area of the same name, and the followed cards name theirs.
    final area = state?.area;
    final parent = (area?.parentAreaName ?? '').trim();
    final leaf = (area?.areaName ?? '').trim();
    final title = leaf.isEmpty
        ? widget.areaId
        : parent.isEmpty || parent == leaf
        ? leaf
        : '$parent · $leaf';
    final site = ref.watch(sitesProvider).getById(state?.site.manifest.id ?? widget.platform);
    final caption = site == null ? null : localizedSiteName(site);
    final controller = ref.read(areaRoomsProvider.notifier);
    // The display page size is the platform's own area window (the
    // controller seeds and slices it); nothing re-measures a page here.
    final wide = PageLayoutScope.isPaging(context);
    final inset = PageLayoutScope.insetOf(context);
    final showUnplayable = ref.watch(showUnplayableProvider);

    // The reference's hidden-count line under the rooms: what the discovery
    // filter keeps out is counted, not dropped silently, and one action
    // turns the setting over so they show. The grid keeps one ancestry —
    // the note is an optional row of the same Column, so it appearing or
    // vanishing never rebuilds the grid and resets its scroll.
    Widget withHiddenNote(AreaRoomsState open, Widget content) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: content),
        if (open.hidden > 0 && !showUnplayable)
          Padding(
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
                    context.t.areas.hiddenUnplayable(count: open.hidden),
                    style: DsTheme.of(context).typography.caption.copyWith(color: colors.textMuted),
                  ),
                ),
                DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  onPressed: () => ref.read(showUnplayableProvider.notifier).setShow(value: true),
                  child: Text(context.t.common.show),
                ),
              ],
            ),
          ),
      ],
    );

    Widget grid(AreaRoomsState open, List<LiveRoom> rooms, {required bool endless}) {
      Widget cardFor(BuildContext context, LiveRoom room, {bool listRow = false}) {
        void open() =>
            openRoom(context, platform: room.ref.platform, roomId: room.ref.roomId, room: room, playlist: rooms);
        return RoomCardMenu(
          room: room,
          onOpen: open,
          child: RoomCard(room: room, listRow: listRow, onOpen: open, livePreview: true),
        );
      }

      return CardGrid<LiveRoom>(
        scrollController: _scroll,
        items: rooms,
        layout: ref.watch(browseLayoutProvider),
        listMatchesGridWidth: true,
        listMainAxisExtent: kRoomCardListDesignHeight,
        listItemBuilder: (context, room) => cardFor(context, room, listRow: true),
        crossSpacing: settings.crossSpacing,
        mainSpacing: settings.mainSpacing,
        isLoading: open.loading,
        // The end of the list pages it in both shapes: only the endless list
        // asks from a scroll; the paged grid never does (a paged CardGrid's
        // scroll paths all stand down), its moves belong to the pager and
        // its own handler below.
        hasMore: open.hasMore,
        paged: !endless,
        onLoadMore: endless
            ? () async {
                await controller.loadMore();
              }
            : null,
        error: _areaFailureText(context.t, open.error),
        onRetry: _reloadToTop,
        // A pull reloads the first page; a failure keeps the rooms and is
        // explained in the bar over them.
        onRefresh: _reloadToTop,
        refreshError: _areaFailureText(context.t, open.error),
        itemBuilder: cardFor,
        emptyTitle: context.t.areas.roomsEmptyTitle,
        emptyDescription: context.t.areas.roomsEmptyDescription,
      );
    }

    final Widget body;
    if (state == null) {
      // `init` has not answered yet: this is loading, not emptiness — the
      // empty state would flash "no rooms" over every area open. The wall's
      // own silhouette stands in until the rooms arrive — unless the open
      // never could go out (a deep link without its area object), which is
      // a failure to say, not a wait.
      body = _opened
          ? Center(
              child: DsEmptyState(
                icon: const DsIcon(DsIcons.cloudOff),
                title: Text(_retired ? context.t.areas.retiredAreaTitle : context.t.common.loadFailed),
                description: Text(_retired ? context.t.areas.retiredAreaDesc : context.t.areas.openFailedDesc),
                // The row cannot ever open again, so the pane hands the
                // followed shelf's own removal verb (no undo — a re-follow
                // would re-add an area that cannot open).
                actions: _retired
                    ? [DsButton(onPressed: () => unawaited(_unfollowRetired()), child: Text(context.t.areas.unfollow))]
                    : const [],
              ),
            )
          // The first paint wears the loaded wall's own measure — same
          // layout, list grammar and spacing — so the rooms' arrival only
          // fills the tiles, it does not reflow them. The builders never
          // run: an empty loading grid draws skeletons in their place.
          : CardGrid<LiveRoom>(
              items: const [],
              isLoading: true,
              itemBuilder: (_, _) => const SizedBox.shrink(),
              listItemBuilder: (_, _) => const SizedBox.shrink(),
              layout: ref.watch(browseLayoutProvider),
              listMatchesGridWidth: true,
              listMainAxisExtent: kRoomCardListDesignHeight,
              crossSpacing: settings.crossSpacing,
              mainSpacing: settings.mainSpacing,
            );
    } else if (!wide) {
      body = withHiddenNote(state, grid(state, state.rooms, endless: true));
    } else {
      final pages = roomPageCount(
        page: state.page,
        roomCount: state.rooms.length,
        pageSize: state.pageSize,
        hasMore: state.hasMore,
      );
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: withHiddenNote(
              state,
              grid(state, roomPageOf(state.rooms, state.page, state.pageSize), endless: false),
            ),
          ),
          // A single page with nothing behind it has nothing to turn.
          if (pages > 1)
            Padding(
              // The pager clears the gesture bar like the hidden note above
              // does — the taller inset wins, so a landscape phone keeps the
              // pills reachable.
              padding: EdgeInsets.fromLTRB(
                inset,
                DsSpace.s12,
                inset,
                math.max(DsSpace.s12, MediaQuery.paddingOf(context).bottom),
              ),
              child: Center(
                child: DsPagination(
                  // The pill moves to the page just asked for while it loads;
                  // the stored page still names what the grid holds, so the
                  // pager would otherwise sit on the old number for the whole
                  // request.
                  page: _askedPage ?? state.page,
                  pageCount: pages,
                  onChanged: (next) {
                    // A page already in flight drops the press; the pager keeps
                    // its normal ink instead of greying out under the viewer.
                    // The build's snapshot can be a frame stale (a head
                    // refresh starting in between), so the live state answers
                    // here — a refused ask must not pin the old page's grid
                    // to its head (the popular page's pager rule).
                    if (ref.read(areaRoomsProvider)?.loading ?? true) return;
                    setState(() => _askedPage = next);
                    // A new page starts at its head, as desktop pagers do.
                    if (_scroll.hasClients) _scroll.jumpTo(0);
                    unawaited(
                      controller.loadPage(next).whenComplete(() {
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

    return Scaffold(
      backgroundColor: wallpaper ? const Color(0x00000000) : colors.canvas,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The page's head in the pane header's shape: the area follow sits
          // beside the title, like the reference's FollowAreaButton — the
          // followed-areas view and this page share it. The pull refresh has
          // a button here too — this page has no head line to carry one, and
          // a mouse is not a pulling thumb.
          PageHeader(
            title: title,
            caption: caption,
            actions: [
              if (state != null) _AreaFollowButton(area: state.area),
              const LayoutToggle(),
              DsTooltip(
                // The button already speaks its own label; the tip is for
                // the pointer, not a second thing to hear.
                excludeFromSemantics: true,
                message: context.t.common.refresh,
                child: DsButton.icon(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  semanticLabel: context.t.common.refresh,
                  loading: state?.loading ?? false,
                  onPressed: state == null || state.loading ? null : () => unawaited(_reloadToTop()),
                  icon: const DsIcon(DsIcons.refreshCw, size: 16),
                ),
              ),
            ],
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// The rooms feed's failure words. This app's own verdicts — the open
/// path's capability refusal — read as sentences; the platform's answers
/// stay as they came, like the multiview pane's rule.
String? _areaFailureText(Translations t, LiveSiteError? error) {
  if (error == null) return null;
  if (error is LiveSiteUnsupported && error.message == kNoAreaCapability) return t.areas.areaNoCapability;
  return error.message;
}

/// The heart beside the rooms page's title: filled when the area is
/// followed, hollow when not; pressing toggles it.
final class _AreaFollowButton extends ConsumerWidget {
  const _AreaFollowButton({required this.area});

  final LiveArea area;

  /// Follows or unfollows. A store write that refuses says so instead of
  /// leaving the heart to pretend the press did nothing — a store that
  /// never opened (the mirror still says ready) refuses the same way.
  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final repository = ref.read(areaFollowRepositoryProvider).value;
    if (repository == null) {
      if (context.mounted) showDsToast(context: context, title: t.areas.followFailed, status: DsStatus.danger);
      return;
    }
    try {
      await repository.toggle(area);
    } on Object {
      if (context.mounted) showDsToast(context: context, title: t.areas.followFailed, status: DsStatus.danger);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followed = ref.watch(followedAreasProvider);
    final isFollowed = followed.ready && followed.areas.any((item) => item.identityKey == area.identityKey);
    return DsTooltip(
      // The tooltip names the press, as the card menu and the heart's own
      // label do — "followed areas" is the view's name, not this action.
      // The heart already speaks its own label; the tip is for the
      // pointer, not a second thing to hear.
      excludeFromSemantics: true,
      message: isFollowed ? context.t.areas.unfollow : context.t.areas.follow,
      // The heart shows and acts on the mirror's answer. Before the mirror
      // has one (the store still opening, or open failed) a press would ask
      // the store behind it and could unfollow for real while the heart
      // says unfollowed: it waits until the mirror can tell.
      child: IgnorePointer(
        ignoring: !followed.ready,
        child: AreaFollowButton(followed: isFollowed, onPressed: () => unawaited(_toggle(context, ref))),
      ),
    );
  }
}
