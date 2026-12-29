import 'dart:async' show StreamSubscription, scheduleMicrotask, unawaited;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_shell/live_shell.dart' show DesktopShell, WindowRole;
import 'package:live_shell_desktop/live_shell_desktop.dart'
    show
        DesktopFocus,
        DesktopInvalidated,
        DesktopMessage,
        DesktopMessageBus,
        DesktopNavigate,
        DesktopTrayPlayback,
        DesktopWindowRecord,
        MultiViewWindowHost;
import 'package:pure_live/app/bootstrap/pure_live_app.dart' show PureLiveApp;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/app/providers/providers.dart';
import 'package:pure_live/app/routing/navigation/root_navigator.dart' show rootNavigatorKey;
import 'package:pure_live/app/routing/navigation/route_observer.dart'
    show AppRouteObserver, plFlightCoordinatorProvider, plFlightObserverProvider, routeObserverProvider;
import 'package:pure_live/app/routing/router/app_router.dart' show PopularRoute, appRouterProvider, buildAppRouter;
import 'package:pure_live/app/windows/chrome/window_chrome.dart' show WindowTopResizeBand;
import 'package:pure_live/app/windows/context/app_window_context.dart' show AppWindowContext, appWindowContextProvider;
import 'package:pure_live/app/windows/shell/desktop_shell_wiring.dart' show startDesktopShell;
import 'package:pure_live/modules/live/multiview/multiview.dart'
    show MultiviewPlaybackController, multiviewPlaybackProvider;
import 'package:pure_live/modules/live/room/room.dart';
import 'package:pure_live/modules/music/music.dart' show MusicPlayerController, musicPlayerProvider;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart';
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart'
    show MusicQueueOpenRequestController, musicQueueOpenRequestProvider;
import 'package:pure_live/shared/motion/pl_shared_element.dart' show PlFlightCoordinator, PlFlightObserver;
import 'package:pure_live/shared/player/cast/cast_dialog.dart';

/// One OS window's root.
///
/// The outer container is shared by every view; this widget adds a child scope
/// that overrides everything which must not be shared: the view identity, its
/// host, its router, and the room/playback stack. App-level services stay in
/// the parent container, so settings and follows still have one source.
///
/// Anything that holds a player has to be listed here: a provider only lives
/// in this scope when the scope overrides it, and one mounted in the shared
/// container reads the shared kernel — which has no window to act on.
final class AppWindowRoot extends StatefulWidget {
  /// A root for [viewId].
  const AppWindowRoot({
    required this.viewId,
    required this.role,
    required this.initialRoute,
    this.businessKey,
    super.key,
  });

  /// Builds from a registry record.
  factory AppWindowRoot.fromRecord(DesktopWindowRecord record) => AppWindowRoot(
    viewId: record.viewId,
    role: record.role,
    businessKey: record.businessKey,
    initialRoute: record.route ?? const PopularRoute().location,
  );

  /// The plugin's public view id.
  final int viewId;

  /// What this window is for.
  final WindowRole role;

  /// The business identity when the window shows one.
  final String? businessKey;

  /// The router's first location.
  final String initialRoute;

  @override
  State<AppWindowRoot> createState() => _AppWindowRootState();
}

final class _AppWindowRootState extends State<AppWindowRoot> {
  late final MultiViewWindowHost _host = MultiViewWindowHost(viewId: widget.viewId, role: widget.role);
  late final AppWindowContext _context = AppWindowContext(
    viewId: widget.viewId,
    role: widget.role,
    host: _host,
    businessKey: widget.businessKey,
    initialRoute: widget.initialRoute,
  );
  // The primary keeps the process-wide key dialogs and the shell reach; every
  // other view gets its own. Cached so a rebuild cannot swap the key under a
  // live router.
  late final GlobalKey<NavigatorState> _routerKey = _context.isMain ? rootNavigatorKey : GlobalKey<NavigatorState>();

  @override
  void dispose() {
    _host.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        appWindowContextProvider.overrideWithValue(_context),
        windowHostProvider.overrideWithValue(_host),
        desktopWindowHostProvider.overrideWith((ref) => _host),
        isPrimaryWindowProvider.overrideWithValue(_context.isMain),
        windowIdProvider.overrideWithValue('${_context.viewId}'),
        // One observer per window: a navigator observer can belong to a single
        // navigator, and every window has its own. The shared-element flight
        // bookkeeper and its observer ride the same rule.
        routeObserverProvider.overrideWith((ref) => AppRouteObserver()),
        plFlightCoordinatorProvider.overrideWith((ref) {
          final coordinator = PlFlightCoordinator();
          ref.onDispose(coordinator.dispose);
          return coordinator;
        }),
        plFlightObserverProvider.overrideWith((ref) => PlFlightObserver(ref.watch(plFlightCoordinatorProvider))),
        selectedModuleProvider.overrideWith(SelectedModuleController.new),
        selectedNavItemProvider.overrideWith(SelectedNavItemController.new),
        appRouterProvider.overrideWith((ref) {
          final router = buildAppRouter(
            initialLocation: _context.initialRoute,
            navigatorKey: _routerKey,
            observer: ref.watch(routeObserverProvider),
            flightObserver: ref.watch(plFlightObserverProvider),
          );
          ref.onDispose(router.dispose);
          return router;
        }),
        maximizedProvider.overrideWith(MaximizedController.new),
        windowSizeProvider.overrideWith(WindowSizeController.new),
        playerKernelProvider.overrideWith(createPlayerKernel),
        // The hover previews' kernel holds players too: one window's previews
        // must not die because another window left the module, and a closed
        // window must not leave them in the shared container's kernel.
        previewKernelProvider.overrideWith(createPreviewKernel),
        presentationDriverProvider.overrideWith(createPresentationDriver),
        fullscreenDriverProvider.overrideWith(createFullscreenDriver),
        windowsPipWindowProvider.overrideWith(createWindowsPipWindow),
        pipDriverProvider.overrideWith(createPipDriver),
        roomPlaybackStandbyProvider.overrideWith(createRoomPlaybackStandby),
        roomProvider.overrideWith(RoomController.new),
        // The music player and the multi-view wall hold kernels too, so they
        // belong to this scope like the room does: left in the shared
        // container they would ask the shared kernel — and that one has no
        // window context to build a fullscreen driver from.
        musicPlayerProvider.overrideWith(MusicPlayerController.new),
        musicQueueOpenRequestProvider.overrideWith(MusicQueueOpenRequestController.new),
        multiviewPlaybackProvider.overrideWith(MultiviewPlaybackController.new),
        roomChatProvider.overrideWith(RoomChatController.new),
        roomPlaylistProvider.overrideWith(RoomPlaylistController.new),
        roomRefreshRateProvider.overrideWith(RoomRefreshRateController.new),
        roomSlowProvider.overrideWith(RoomSlowController.new),
        roomSuperChatsProvider.overrideWith(RoomSuperChatController.new),
        sleepTimerProvider.overrideWith(SleepTimerController.new),
        roomPresentationProvider.overrideWith(RoomPresentationController.new),
        roomImmersiveProvider.overrideWith(RoomImmersiveController.new),
        castControllerProvider.overrideWith(createCastController),
        // A room window's leave verb is closing its own window (the provider's
        // documented host override): the back button and the menu's close stop
        // this room instead of pushing the primary's popular page, and the
        // floatPlay handoff never crosses into the primary's scope — the
        // overlay there cannot see this window's container.
        roomLeaveProvider.overrideWith((ref) {
          if (ref.watch(appWindowContextProvider).isMain) return null;
          final host = ref.watch(windowHostProvider);
          if (host == null) return null;
          return host.close;
        }),
        barrageProvider.overrideWith((ref) {
          ref.watch(roomProvider);
          return ref.read(roomProvider.notifier).barrage();
        }),
      ],
      child: _WindowPlaybackGuardBinding(
        viewId: widget.viewId,
        host: _host,
        child: _WindowMessages(
          viewId: widget.viewId,
          child: _MainWindowShell(
            role: widget.role,
            // Above PureLiveApp, so there is no Directionality to resolve a
            // directional alignment; the children are all positioned anyway.
            child: Stack(
              alignment: Alignment.topLeft,
              children: [
                Positioned.fill(
                  // The main window binds the receiver's app-level seams once:
                  // a phone lands on back/home and share links when no
                  // playback page answers. Other windows read nothing.
                  child: _context.isMain ? const _BoundMainApp() : const PureLiveApp(showStartupSplash: false),
                ),
                Positioned(left: 0, right: 0, top: 0, child: WindowTopResizeBand(viewId: widget.viewId)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The main window's app.
final class _BoundMainApp extends ConsumerWidget {
  const _BoundMainApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const PureLiveApp();
  }
}

/// Routes the typed commands other windows address to this one.
///
/// The subscription is per view, registered after the first frame so the
/// plugin's per-view stream exists. A closed window's stream is disposed by
/// the plugin, and `dispose` cancels the subscription either way.
final class _WindowMessages extends ConsumerStatefulWidget {
  const _WindowMessages({required this.viewId, required this.child});

  final int viewId;
  final Widget child;

  @override
  ConsumerState<_WindowMessages> createState() => _WindowMessagesState();
}

final class _WindowMessagesState extends ConsumerState<_WindowMessages> {
  StreamSubscription<DesktopMessage>? _subscription;
  late final TrayPlaybackRegistry _trayRegistry;

  @override
  void initState() {
    super.initState();
    _trayRegistry = ref.read(trayPlaybackRegistryProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _subscription = DesktopMessageBus.instance.onDirect(context).listen(_handle);
    });
  }

  void _handle(DesktopMessage message) {
    if (!mounted) return;
    switch (message) {
      case DesktopNavigate(:final location):
        ref.read(appRouterProvider).go(location);
      case DesktopFocus():
        unawaited(ref.read(windowHostProvider)?.show() ?? Future<void>.value());
      case DesktopTrayPlayback(:final sessionId, :final action):
        final session = ref.read(trayPlaybackRegistryProvider).where((item) => item.id == sessionId).firstOrNull;
        final parsed = TrayPlaybackAction.values.where((value) => value.name == action).firstOrNull;
        if (session?.viewId != widget.viewId || parsed == null) return;
        if (parsed != TrayPlaybackAction.show &&
            (!session!.snapshot.actions.contains(parsed) || session.snapshot.disabled.contains(parsed))) {
          return;
        }
        unawaited(_executeTrayPlayback(sessionId, parsed));
      case DesktopInvalidated():
        // Another window changed the shared settings (a theme, a language, a
        // restore): the store already holds the new values, so this window's
        // own root re-reads them and its cached settings controllers rebuild.
        refreshSettingsFromWidget(ref);
    }
  }

  Future<void> _executeTrayPlayback(String sessionId, TrayPlaybackAction action) async {
    try {
      await _trayRegistry.execute(sessionId, action);
    } on Object catch (error, stackTrace) {
      appLog
          .forCategory('shell')
          .warning(
            'a cross-window tray command failed',
            fields: {
              'view': widget.viewId,
              'session': sessionId,
              'action': action.name,
              'error': '$error',
              'stack': '$stackTrace',
            },
          );
    }
  }

  @override
  void dispose() {
    // The registry is shared, keepAlive state: a write during unmount trips
    // Riverpod's build-phase guard, so the window's rows leave just after
    // the tree finalizes (the same deferral the playback binding uses).
    final registry = _trayRegistry;
    final viewId = widget.viewId;
    scheduleMicrotask(() => registry.unregisterWindow(viewId));
    unawaited(_subscription?.cancel() ?? Future<void>.value());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Starts the primary window's shell once, after the first frame.
///
/// Secondary windows have no shell: their close path releases only their own
/// page and player, and the primary's quit path dismisses them explicitly.
final class _MainWindowShell extends ConsumerStatefulWidget {
  const _MainWindowShell({required this.role, required this.child});

  final WindowRole role;
  final Widget child;

  @override
  ConsumerState<_MainWindowShell> createState() => _MainWindowShellState();
}

final class _MainWindowShellState extends ConsumerState<_MainWindowShell> {
  ({DesktopShell shell, Future<void> Function() dispose})? _desktop;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    if (widget.role == WindowRole.main) {
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_start()));
    }
  }

  Future<void> _start() async {
    try {
      final desktop = await startDesktopShell(ref);
      if (_disposed) {
        await desktop.dispose();
      } else {
        _desktop = desktop;
      }
    } on Object catch (error, stackTrace) {
      appLog.forCategory('shell').error('the desktop shell could not start', error: error, stackTrace: stackTrace);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_desktop?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Puts this window's players under the process's playback guard, and makes
/// the window's own host answer a destructive close with it.
///
/// A secondary window's ✕ destroys the view with or without its widget tree
/// unmounting — which is why a page's dispose is not a guarantee — so the
/// host's close cascade parks on [MultiViewWindowHost.beforeDestructiveClose]
/// and the guard runs there: engines are the process's, not the view's, so
/// the silencing lands even when the tree is already gone. A scope that
/// disposes cleanly unregisters on the way out, and the close-time fallback
/// in `main.dart` covers the path where it never got the chance.
final class _WindowPlaybackGuardBinding extends ConsumerStatefulWidget {
  const _WindowPlaybackGuardBinding({required this.viewId, required this.host, required this.child});

  final int viewId;
  final MultiViewWindowHost host;
  final Widget child;

  @override
  ConsumerState<_WindowPlaybackGuardBinding> createState() => _WindowPlaybackGuardBindingState();
}

final class _WindowPlaybackGuardBindingState extends ConsumerState<_WindowPlaybackGuardBinding> {
  // Captured while mounted: the unregister in dispose must not read `ref`
  // — a disposed scope refuses it, and that refusal is one of the ways a
  // teardown used to lose its own release.
  late final WindowPlaybackGuard _guard = ref.read(windowPlaybackGuardProvider);

  @override
  void initState() {
    super.initState();
    _guard.register(widget.viewId, _stop);
    widget.host.beforeDestructiveClose = () => _guard.stopView(widget.viewId);
  }

  Future<void> _stop() async {
    // Every handle this window's kernels hold, quiet first; the releases
    // ride behind the silences without waiting on them. The engines are the
    // process's, so this works even with the view already gone.
    final silences = <Future<void>>[];
    for (final kernel in [ref.read(playerKernelProvider), ref.read(previewKernelProvider)]) {
      for (final handle in kernel.handles) {
        silences.add(handle.silenceNow());
        unawaited(kernel.release(handle.id).catchError((Object _) {}));
      }
    }
    try {
      await Future.wait(silences).timeout(const Duration(milliseconds: 600));
    } on Object {
      // A hung engine keeps its own silence budget; the releases proceed
      // regardless.
    }
    // The music engine is its own kernel, and a window going away takes its
    // sound with it. A window that never mounted the bar has nothing to
    // pause — the miss is the point.
    try {
      await ref.read(musicPlayerProvider.notifier).pause().timeout(const Duration(milliseconds: 400));
    } on Object {
      // Nothing playing here; the scope's own disposal settles the rest.
    }
  }

  @override
  void dispose() {
    widget.host.beforeDestructiveClose = null;
    _guard.unregister(widget.viewId);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
