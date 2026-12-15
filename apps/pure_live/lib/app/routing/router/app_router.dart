import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_iptv/live_iptv.dart' show IptvChannel;
import 'package:live_sites/live_sites.dart' show LiveArea, LiveRoom;
import 'package:material_ui/material_ui.dart';
import 'package:media_core/media_core.dart' show PresentationMode;
import 'package:pure_live/app/navigation/navigation.dart' show navigationOf;
import 'package:pure_live/app/providers/providers.dart';
import 'package:pure_live/app/routing/navigation/root_navigator.dart' show rootNavigatorKey;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/app/routing/navigation/route_observer.dart' show routeObserverProvider;
import 'package:pure_live/app/windows/chrome/window_chrome.dart' show WindowChromeState;
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/layouts.dart';
import 'package:pure_live/modules/bilimusic/bilimusic.dart' show BiliMusicPlayerPage, BiliMusicPlaylistPage;
import 'package:pure_live/modules/hongguo/hongguo.dart'
    show HongguoPage, HongguoPlayerPage, HongguoSeriesPage, HongguoView;
import 'package:pure_live/modules/huya/huya.dart' show HuyaSearchPage, HuyaUploaderPage, HuyaVideoPlayerPage;
import 'package:pure_live/modules/iptv/iptv.dart';
import 'package:pure_live/modules/live/archive/catalog/archive_catalog_page.dart';
import 'package:pure_live/modules/live/archive/catalog/archive_navigation.dart';
import 'package:pure_live/modules/live/archive/playback/archive_player_page.dart';
import 'package:pure_live/modules/live/areas/areas.dart';
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/history/history.dart';
import 'package:pure_live/modules/live/multiview/multiview.dart';
import 'package:pure_live/modules/live/popular/popular.dart';
import 'package:pure_live/modules/live/recorder/recorder.dart';
import 'package:pure_live/modules/live/room/room.dart';
import 'package:pure_live/modules/live/search/search.dart';
import 'package:pure_live/modules/live/toolbox/toolbox.dart';
import 'package:pure_live/modules/music/music.dart'
    show MusicAlbumPage, MusicArtistPage, MusicEffectsPage, MusicPage, MusicPlayerPage;
import 'package:pure_live/modules/vod/vod.dart';
import 'package:pure_live/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

/// The shell route: one indexed stack, a branch per navigation destination,
/// laid out by [AppLayout] (which picks the desktop, mobile or TV chrome per
/// device).
@TypedStatefulShellRoute<AppShellRoute>(
  branches: <TypedStatefulShellBranch<StatefulShellBranchData>>[
    TypedStatefulShellBranch<PopularBranch>(
      routes: <TypedRoute<RouteData>>[TypedGoRoute<PopularRoute>(path: RouteNames.popular)],
    ),
    TypedStatefulShellBranch<ZonesBranch>(
      routes: <TypedRoute<RouteData>>[TypedGoRoute<ZonesRoute>(path: RouteNames.zones)],
    ),
    TypedStatefulShellBranch<LiveBranch>(
      routes: <TypedRoute<RouteData>>[TypedGoRoute<LiveRoute>(path: RouteNames.live)],
    ),
    TypedStatefulShellBranch<FavoritesBranch>(
      routes: <TypedRoute<RouteData>>[TypedGoRoute<FavoritesRoute>(path: RouteNames.favorites)],
    ),
    TypedStatefulShellBranch<HistoryBranch>(
      routes: <TypedRoute<RouteData>>[TypedGoRoute<HistoryRoute>(path: RouteNames.history)],
    ),
    TypedStatefulShellBranch<SearchBranch>(
      routes: <TypedRoute<RouteData>>[TypedGoRoute<SearchRoute>(path: RouteNames.search)],
    ),
    TypedStatefulShellBranch<MultiviewBranch>(
      routes: <TypedRoute<RouteData>>[TypedGoRoute<MultiviewRoute>(path: RouteNames.multiview)],
    ),
    TypedStatefulShellBranch<RecorderBranch>(
      routes: <TypedRoute<RouteData>>[TypedGoRoute<RecorderRoute>(path: RouteNames.recorder)],
    ),
    TypedStatefulShellBranch<ToolboxBranch>(
      routes: <TypedRoute<RouteData>>[TypedGoRoute<ToolboxRoute>(path: RouteNames.toolbox)],
    ),
    TypedStatefulShellBranch<LogsBranch>(
      routes: <TypedRoute<RouteData>>[TypedGoRoute<LogsRoute>(path: RouteNames.logs)],
    ),
    TypedStatefulShellBranch<SettingsBranch>(
      routes: <TypedRoute<RouteData>>[TypedGoRoute<SettingsRoute>(path: RouteNames.settings)],
    ),
  ],
)
final class AppShellRoute extends StatefulShellRouteData {
  /// The shell route.
  const AppShellRoute();

  @override
  Widget builder(BuildContext context, GoRouterState state, StatefulNavigationShell navigationShell) {
    return AppLayout(shell: navigationShell);
  }
}

/// The popular branch's token.
final class PopularBranch extends StatefulShellBranchData {
  /// The branch token.
  const PopularBranch();
}

/// The zones branch's token.
final class ZonesBranch extends StatefulShellBranchData {
  /// The branch token.
  const ZonesBranch();
}

/// The live branch's token.
final class LiveBranch extends StatefulShellBranchData {
  /// The branch token.
  const LiveBranch();
}

/// The favorites branch's token.
final class FavoritesBranch extends StatefulShellBranchData {
  /// The branch token.
  const FavoritesBranch();
}

/// The history branch's token.
final class HistoryBranch extends StatefulShellBranchData {
  /// The branch token.
  const HistoryBranch();
}

/// The search branch's token.
final class SearchBranch extends StatefulShellBranchData {
  /// The branch token.
  const SearchBranch();
}

/// The multi-view branch's token.
final class MultiviewBranch extends StatefulShellBranchData {
  /// The branch token.
  const MultiviewBranch();
}

/// The recording branch's token.
final class RecorderBranch extends StatefulShellBranchData {
  /// The branch token.
  const RecorderBranch();
}

/// The toolbox branch's token.
final class ToolboxBranch extends StatefulShellBranchData {
  /// The branch token.
  const ToolboxBranch();
}

/// The log console branch's token.
final class LogsBranch extends StatefulShellBranchData {
  /// The branch token.
  const LogsBranch();
}

/// The settings branch's token.
final class SettingsBranch extends StatefulShellBranchData {
  /// The branch token.
  const SettingsBranch();
}

/// The popular branch's screen.
final class PopularRoute extends GoRouteData with $PopularRoute {
  /// The popular route.
  const PopularRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const PageSurface(child: PopularPage());
}

/// The zones branch's screen.
final class ZonesRoute extends GoRouteData with $ZonesRoute {
  /// The zones route.
  const ZonesRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const PageSurface(child: AreasPage());
}

/// The live branch's screen.
final class LiveRoute extends GoRouteData with $LiveRoute {
  /// The live route.
  const LiveRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const PageSurface(child: _DestinationPlaceholder(item: NavigationItem.live));
}

/// The favorites branch's screen.
final class FavoritesRoute extends GoRouteData with $FavoritesRoute {
  /// The favorites route.
  const FavoritesRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const PageSurface(child: FavoritesPage());
}

/// The history branch's screen.
final class HistoryRoute extends GoRouteData with $HistoryRoute {
  /// The history route.
  const HistoryRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const PageSurface(child: HistoryPage());
}

/// The search branch's screen.
final class SearchRoute extends GoRouteData with $SearchRoute {
  /// The search route.
  const SearchRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const PageSurface(child: SearchPage());
}

/// The multi-view branch's screen.
final class MultiviewRoute extends GoRouteData with $MultiviewRoute {
  /// The multiview route.
  const MultiviewRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const PageSurface(child: MultiviewPage());
}

/// The recording branch's screen.
final class RecorderRoute extends GoRouteData with $RecorderRoute {
  /// The recorder route.
  const RecorderRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const PageSurface(child: RecorderPage());
}

/// The toolbox branch's screen.
final class ToolboxRoute extends GoRouteData with $ToolboxRoute {
  /// The toolbox route.
  const ToolboxRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const PageSurface(child: ToolboxPage());
}

/// The log console branch's screen.
final class LogsRoute extends GoRouteData with $LogsRoute {
  /// The logs route.
  const LogsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const PageSurface(child: LogsPage());
}

/// The settings branch's screen.
final class SettingsRoute extends GoRouteData with $SettingsRoute {
  /// The settings route.
  const SettingsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const PageSurface(child: SettingsPage());
}

/// One settings section as its own pushed route: the phone's settings menu
/// navigates into submenus; on the desktop the pane switches in place and
/// never opens this route.
@TypedGoRoute<SettingsSectionRoute>(path: RouteNames.settingsSection)
final class SettingsSectionRoute extends GoRouteData with $SettingsSectionRoute {
  /// The route into [section].
  const SettingsSectionRoute({required this.section});

  /// The section's enum name.
  final String section;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final parsed = SettingsSection.of(section) ?? SettingsSection.theme;
    return PageSurface(child: _SettingsSectionScreen(section: parsed));
  }
}

/// Whether the next section screen is the destination itself — pushed from
/// outside the settings surface (a room's shield gear, a recorder's settings
/// door, a module page's settings row). Where the surface keeps its sections
/// on the pane, a pushed section retires itself into that pane; a caller
/// outside the surface is not looking at the pane, so its page must stand.
/// The screen consumes the flag as it arrives, so it never leaks onto an
/// ordinary in-surface push.
bool settingsSectionStandsAlone = false;

/// The pushed section's screen: the pane alone under a page header whose
/// back leads to its category. Popping it clears the pane state, so the
/// shell's breadcrumb and back arrow sit at the surface again.
final class _SettingsSectionScreen extends ConsumerWidget {
  const _SettingsSectionScreen({required this.section});

  final SettingsSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop &&
            settingsStacksRoutes(
              context,
              formFactor: ref.read(platformRuntimeProvider).environment.runtime.formFactor,
              desktopProfile: ref.read(deviceProfileProvider).isDesktop,
            )) {
          ref.read(settingsSectionOpenProvider.notifier).setOpen(false);
        }
      },
      child: _SettingsSubpage(
        title: section.label(context.t),
        pageIdentity: 'settings/${section.name}',
        child: SettingsSectionPane(section: section),
      ),
    );
  }
}

/// One category's screen: its sections as rows, each opening its own page.
/// The phone's second level — the settings list opens a category, the
/// category opens a section.
final class _SettingsCategoryScreen extends ConsumerWidget {
  const _SettingsCategoryScreen({required this.category});

  /// The group key from the route.
  final String category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final groups = navigationOf(ref.watch(selectedModuleProvider)).settingsGroups;
    final group = groups.where((group) => group.labelKey == category).firstOrNull ?? groups.first;
    return _SettingsSubpage(
      title: settingsGroupLabel(t, group.labelKey),
      pageIdentity: 'settings/category/${group.labelKey}',
      child: SettingsCategoryPane(
        group: group,
        onOpen: (section) {
          openSettingsSection(ref, section);
          unawaited(context.push(SettingsSectionRoute(section: section.name).location));
        },
      ),
    );
  }
}

/// The shared shell of a pushed settings page: the window's caption strip,
/// a desen page header with its back button, then the page's own scroll.
///
/// The header's end is the page's top-right corner: a body that owns a page
/// action puts it in [SettingsPageActionScope]'s slot and it lands there.
final class _SettingsSubpage extends ConsumerStatefulWidget {
  const _SettingsSubpage({required this.title, required this.pageIdentity, required this.child});

  /// The page's name in the header.
  final String title;

  /// What the scroll pair watches.
  final String pageIdentity;

  /// The page under the header.
  final Widget child;

  @override
  ConsumerState<_SettingsSubpage> createState() => _SettingsSubpageState();
}

final class _SettingsSubpageState extends ConsumerState<_SettingsSubpage> {
  /// The header's end slot: the body fills it while it owns an action.
  final ValueNotifier<Widget?> _action = ValueNotifier(null);

  bool _leavingForPane = false;

  /// Whether the arrival mark was read, and what it said. The mark lives
  /// with the page after that: the transition's dependency churn must not
  /// turn a stand-alone arrival into a later retirement.
  bool _standAloneConsumed = false;
  bool _standsAlone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stacked = settingsStacksRoutes(
      context,
      formFactor: ref.read(platformRuntimeProvider).environment.runtime.formFactor,
      desktopProfile: ref.read(deviceProfileProvider).isDesktop,
    );
    // An outside caller's section page is the destination, not a submenu
    // step: read the stand-alone mark once, at arrival, before the pane's
    // own rule can retire a page nobody is looking at the pane behind.
    if (!_standAloneConsumed) {
      _standAloneConsumed = true;
      _standsAlone = settingsSectionStandsAlone;
      settingsSectionStandsAlone = false;
    }
    if (stacked || _standsAlone || _leavingForPane || ModalRoute.of(context)?.isCurrent != true) return;
    _leavingForPane = true;
    // Widening the window changes navigation from a pushed stack to the
    // desktop pane; leave the route without closing the pane's selection.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _action.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    return WindowChromeFrame(
      child: Scaffold(
        backgroundColor: colors.surface,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ValueListenableBuilder<Widget?>(
                valueListenable: _action,
                builder: (context, action, _) => DsPaneHeader(
                  title: Row(
                    children: [
                      DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const DsIcon(DsIcons.chevronLeft),
                        semanticLabel: t.common.back,
                      ),
                      const SizedBox(width: DsSpace.s4),
                      Flexible(
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.title.copyWith(color: colors.text),
                        ),
                      ),
                    ],
                  ),
                  actions: [?action],
                ),
              ),
              // A pushed page is outside the shell's content area, so it
              // carries the scroll pair itself.
              Expanded(
                child: SettingsPageActionScope(
                  slot: _action,
                  child: ScrollEdgeControls(pageIdentity: widget.pageIdentity, child: widget.child),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The live room detail, pushed on the root navigator above the shell: one
/// room at a time, back returns to where it was opened from.
@TypedGoRoute<RoomRoute>(path: RouteNames.room)
final class RoomRoute extends GoRouteData with $RoomRoute {
  /// The room detail over [platform] and [roomId].
  const RoomRoute({required this.platform, required this.roomId});

  /// The room's platform id.
  final String platform;

  /// The room's platform room id.
  final String roomId;

  @override
  Widget build(BuildContext context, GoRouterState state) => _PlayerWindowChrome(
    drawsOwnChrome: true,
    // The card the room was opened from rides as the route's extra; a room
    // window (whose route is a string) leaves it null and the page takes
    // its seed from the shared shelf instead.
    child: RoomPage(
      platform: platform,
      roomId: roomId,
      room: switch (state.extra) {
        final LiveRoom room => room,
        _ => null,
      },
    ),
  );
}

/// One area's rooms (the reference's `kAreaRooms`), pushed on the root
/// navigator above the shell. The [LiveArea] object rides in as the push's
/// `extra` when the route was opened in-app; a deep link without it shows
/// the area's id.
@TypedGoRoute<AreaRoomsRoute>(path: RouteNames.areaRooms)
final class AreaRoomsRoute extends GoRouteData with $AreaRoomsRoute {
  /// The rooms of [areaId] on [platform].
  const AreaRoomsRoute({required this.platform, required this.areaId});

  /// The area's platform id.
  final String platform;

  /// The area's id.
  final String areaId;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    // Outside the shell's content area, so this page carries the scroll
    // pair itself — and the layout scope too: the page reads its paging
    // mode from [PageLayoutScope], and above the shell nobody else
    // publishes it, so a missing one reads as endless at every window size
    // (the area detail's pager died exactly that way).
    final width = MediaQuery.sizeOf(context).width;
    final layout = PageLayoutFacts.resolve(areaWidth: width, windowWidth: width);
    return WindowChromeFrame(
      child: ScrollEdgeControls(
        pageIdentity: 'areaRooms/$platform/$areaId',
        child: PageLayoutScope(
          layout: layout,
          child: AreaRoomsPage(
            platform: platform,
            areaId: areaId,
            area: switch (state.extra) {
              final LiveArea area => area,
              _ => null,
            },
          ),
        ),
      ),
    );
  }
}

/// Where a window opens when no route is named.
@Riverpod(keepAlive: true)
String windowInitialRoute(Ref ref) => const PopularRoute().location;

/// Builds one window's router.
///
/// Every OS window gets its own [GoRouter] and its own navigator key: sharing
/// either would make a push in one window move another. The primary uses the
/// app-wide [rootNavigatorKey] because the close dialog and the shell read it;
/// secondary windows pass a fresh key.
/// Builds one window's router.
///
/// Every OS window gets its own [GoRouter], navigator key and route observer:
/// sharing any of them would make a push in one window move another, and
/// Flutter rejects one observer attached to two navigators. The primary uses
/// the app-wide [rootNavigatorKey] because the close dialog and the shell read
/// it; secondary windows pass a fresh key.
GoRouter buildAppRouter({
  required String initialLocation,
  required GlobalKey<NavigatorState> navigatorKey,
  required RouteObserver<ModalRoute<void>> observer,
}) {
  return GoRouter(
    navigatorKey: navigatorKey,
    observers: [observer],
    initialLocation: initialLocation,
    // There is no route at the bare root: the shell's branches start at
    // /popular and every other page is pushed above them. A '/' can still
    // arrive from a stale launch argument or a restored location, and it
    // must land on the home branch rather than on GoRouter's error page.
    redirect: (context, state) => state.uri.path == '/' ? const PopularRoute().location : null,
    routes: [
      ...$appRoutes,
      // A category's page, written by hand beside the generated section
      // route: the phone's settings list pushes it, and its rows push the
      // section pages above it.
      GoRoute(
        path: RouteNames.settingsCategory,
        builder: (context, state) =>
            PageSurface(child: _SettingsCategoryScreen(category: state.pathParameters['category']!)),
      ),
      GoRoute(
        path: RouteNames.iptvPlay,
        // One page for the whole play route. A zap replaces the address in
        // place — the page re-aims its one engine at the next channel — and
        // a path-derived key would make every channel a new Page: the swap
        // would remount the whole player, dialing the channel twice (once
        // from the dying page, once from the fresh one) and throwing the
        // zap throttle away with the old state. The stable key keeps the
        // route and lets the props flow through didUpdateWidget.
        pageBuilder: (context, state) => NoTransitionPage(
          key: const ValueKey('iptv-play'),
          child: _PlayerWindowChrome(
            child: IptvPlayPage(
              channelId: state.pathParameters['channelId']!,
              // A channel row hands over the channel; the programme guide hands
              // over the channel with the programme to replay.
              channel: switch (state.extra) {
                final IptvPlayLaunch launch => launch.channel,
                final IptvChannel channel => channel,
                _ => null,
              },
              catchupProgramme: switch (state.extra) {
                final IptvPlayLaunch launch => launch.catchupProgramme,
                _ => null,
              },
              startAt: switch (state.extra) {
                final IptvPlayLaunch launch => launch.startAt,
                _ => null,
              },
            ),
          ),
        ),
      ),
      GoRoute(
        path: RouteNames.iptvImport,
        builder: (context, state) => WindowChromeFrame(
          child: IptvImportPage(
            launch: switch (state.extra) {
              final IptvImportLaunch launch => launch,
              _ => const IptvImportLaunch(),
            },
          ),
        ),
      ),
      GoRoute(
        path: RouteNames.webSearch,
        builder: (context, state) => WindowChromeFrame(
          child: WebSearchPage(
            request: switch (state.extra) {
              final WebSearchRequest request => request,
              _ => null,
            },
          ),
        ),
      ),
      // The four stations' search pages: a deep link lands on one already
      // answering its `?q=`, the live branch's /search without the branch —
      // the menu entries still swap the content area in place.
      GoRoute(
        path: RouteNames.vodSearch,
        builder: (context, state) {
          final width = MediaQuery.sizeOf(context).width;
          final layout = PageLayoutFacts.resolve(areaWidth: width, windowWidth: width);
          return WindowChromeFrame(
            child: PageLayoutScope(
              layout: layout,
              child: VodSearchPage(initialWord: state.uri.queryParameters['q']),
            ),
          );
        },
      ),
      GoRoute(
        path: RouteNames.huyaSearch,
        builder: (context, state) =>
            WindowChromeFrame(child: HuyaSearchPage(initialWord: state.uri.queryParameters['q'])),
      ),
      GoRoute(
        path: RouteNames.musicSearch,
        builder: (context, state) => WindowChromeFrame(child: MusicPage(initialSearch: state.uri.queryParameters['q'])),
      ),
      GoRoute(
        path: RouteNames.hongguoSearch,
        builder: (context, state) => WindowChromeFrame(
          child: HongguoPage(view: HongguoView.search, initialSearch: state.uri.queryParameters['q']),
        ),
      ),
      // The video station's cards push one archive's page; the route is
      // written by hand rather than generated, so a cards-only change never
      // needs a build_runner pass (which would rewrite the l10n output).
      GoRoute(
        path: RouteNames.vodSeason,
        builder: (context, state) => _PlayerWindowChrome(
          child: VodSeasonPage(seasonId: int.tryParse(state.pathParameters['seasonId'] ?? '') ?? 0),
        ),
      ),
      GoRoute(
        path: RouteNames.vodVideo,
        builder: (context, state) => _PlayerWindowChrome(
          // The video page draws its own header bar (the room theater bar's
          // arrangement: identity, follow, tools and the window's buttons in
          // one strip), so the generic caption strip would be a second bar.
          drawsOwnChrome: true,
          child: VodVideoPage(bvid: state.pathParameters['bvid']!),
        ),
      ),
      // The Huya site's own pages: one video (the picture, its gestures and
      // the station's rail beside it) and one uploader's list.
      GoRoute(
        path: RouteNames.huyaVideo,
        builder: (context, state) => _PlayerWindowChrome(child: HuyaVideoPlayerPage(id: state.pathParameters['vid']!)),
      ),
      GoRoute(
        path: RouteNames.huyaUploader,
        builder: (context, state) => WindowChromeFrame(child: HuyaUploaderPage(uid: state.pathParameters['uid']!)),
      ),
      // One Bilibili uploader's space: a live room's anchor door opens it,
      // the same hand-written shape the Huya uploader's route keeps.
      GoRoute(
        path: RouteNames.vodUploader,
        builder: (context, state) => WindowChromeFrame(child: VodUploaderPage(mid: state.pathParameters['mid']!)),
      ),
      GoRoute(
        path: RouteNames.musicPlayer,
        builder: (context, state) => const _PlayerWindowChrome(drawsOwnChrome: true, child: MusicPlayerPage()),
      ),
      GoRoute(
        path: RouteNames.biliMusicPlayer,
        builder: (context, state) => const _PlayerWindowChrome(drawsOwnChrome: true, child: BiliMusicPlayerPage()),
      ),
      GoRoute(
        path: RouteNames.biliMusicPlaylist,
        builder: (context, state) => WindowChromeFrame(
          child: ScrollEdgeControls(
            pageIdentity: 'biliMusicPlaylist/${state.pathParameters['id']}',
            child: BiliMusicPlaylistPage(id: state.pathParameters['id']!),
          ),
        ),
      ),
      // A creator's replay catalog, opened by an offline room: the room's
      // ownership callbacks ride in as the extra and never serialize.
      GoRoute(
        path: RouteNames.archive,
        builder: (context, state) => WindowChromeFrame(
          child: ScrollEdgeControls(
            pageIdentity: 'archive',
            child: ArchiveCatalogPage(
              arguments: switch (state.extra) {
                final ArchiveArguments arguments => arguments,
                _ => const ArchiveArguments(),
              },
            ),
          ),
        ),
      ),
      // One recording's archive player: the parts and renditions are the
      // station's own, so the page drives the kernel handle through the
      // archive controller. A deep link without the extra has nothing to
      // open and says so.
      GoRoute(
        path: RouteNames.archivePlayer,
        builder: (context, state) => _PlayerWindowChrome(
          drawsOwnChrome: true,
          child: ArchivePlayerPage(
            request: switch (state.extra) {
              final ArchivePlayerRequest request => request,
              _ => null,
            },
          ),
        ),
      ),
      // The effect centre the mini bar opens: the same page the module's rail
      // shows, under its own header so a pushed visit keeps its back.
      GoRoute(
        path: RouteNames.musicEffects,
        builder: (context, state) => const WindowChromeFrame(child: MusicEffectsPage()),
      ),
      // The music module's album and artist pages: a song's own lines and an
      // artist's album cards open them, and each keeps its own back.
      GoRoute(
        path: RouteNames.musicAlbum,
        builder: (context, state) => WindowChromeFrame(
          child: ScrollEdgeControls(
            pageIdentity: 'musicAlbum/${state.pathParameters['sourceId']}/${state.pathParameters['albumId']}',
            child: MusicAlbumPage(
              sourceId: state.pathParameters['sourceId']!,
              albumId: state.pathParameters['albumId']!,
            ),
          ),
        ),
      ),
      GoRoute(
        path: RouteNames.musicArtist,
        builder: (context, state) => WindowChromeFrame(
          child: ScrollEdgeControls(
            pageIdentity: 'musicArtist/${state.pathParameters['sourceId']}/${state.pathParameters['artist']}',
            child: MusicArtistPage(
              sourceId: state.pathParameters['sourceId']!,
              name: state.pathParameters['artist']!,
              artistId: state.uri.queryParameters['id'],
            ),
          ),
        ),
      ),
      GoRoute(
        path: RouteNames.hongguoSeries,
        builder: (context, state) =>
            _PlayerWindowChrome(child: HongguoSeriesPage(seriesId: state.pathParameters['seriesId']!)),
      ),
      GoRoute(
        path: RouteNames.hongguoPlayer,
        builder: (context, state) => _PlayerWindowChrome(
          child: HongguoPlayerPage(
            seriesId: state.pathParameters['seriesId']!,
            episodeVid: state.uri.queryParameters['vid'],
            resumeSeconds: double.tryParse(state.uri.queryParameters['resume'] ?? ''),
          ),
        ),
      ),
    ],
  );
}

/// The primary window's default router, used by the mobile/TV roots and by
/// tests that build the app without an OS window.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final router = buildAppRouter(
    initialLocation: ref.watch(windowInitialRouteProvider),
    navigatorKey: rootNavigatorKey,
    observer: ref.watch(routeObserverProvider),
  );
  ref.onDispose(router.dispose);
  return router;
}

/// A player route keeps the window's caption strip while it is a windowed
/// page; a presentation that fills the window hides it, exactly as the system
/// caption would — fullscreen and the in-window fullscreen both do, and so
/// does the compact window, which has no room for a second bar.
///
/// The room page is an exception in the other direction: on a desktop where
/// the app draws its own caption it puts the three window buttons and the drag
/// band in its own header, so the strip would be a second title bar.
/// [drawsOwnChrome] names that arrangement; the video page rides it too (its
/// header bar carries the window's buttons the same way), and a page that
/// does not offer the buttons (IPTV) keeps the strip everywhere.
final class _PlayerWindowChrome extends ConsumerWidget {
  const _PlayerWindowChrome({required this.child, this.drawsOwnChrome = false});

  final Widget child;

  /// Whether the page itself carries the window's drag band and buttons.
  final bool drawsOwnChrome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(roomPresentationProvider);
    final pageImmersive = ref.watch(roomImmersiveProvider);
    final immersive =
        mode == PresentationMode.fullscreen ||
        mode == PresentationMode.windowFullscreen ||
        // A compact window has no room for a second bar: the picture fills it
        // and the PiP surface carries its own strip of controls.
        mode == PresentationMode.pip ||
        pageImmersive;
    final selfChrome = drawsOwnChrome && WindowChromeState.drawsCaptionControls;
    return WindowChromeFrame(enabled: !immersive && !selfChrome, child: child);
  }
}

/// The branch content until the pages arrive: an honest empty state naming
/// the destination.
final class _DestinationPlaceholder extends StatelessWidget {
  const _DestinationPlaceholder({required this.item});

  final NavigationItem item;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Center(
      child: DsEmptyState(title: Text(item.label(t)), icon: DsIcon(item.icon)),
    );
  }
}
