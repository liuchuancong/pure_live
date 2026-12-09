import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart' show DsThemeMode;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_platform/live_platform.dart' show FormFactor, PlatformKind;
import 'package:live_shell/live_shell.dart' show SecondaryWindows, WindowRole;
import 'package:live_shell_desktop/live_shell_desktop.dart'
    show DesktopWindowRegistry, MultiViewWindowLauncher, primaryChromePlan;
import 'package:multiview_desktop/multiview_desktop.dart'
    show
        CloseMode,
        LogParams,
        MacosPlatformParams,
        MultiAppConfig,
        MultiPlatformParams,
        TitleBarStyle,
        ViewAnimationConfig,
        WindowObserver,
        WindowOptions,
        runMultiApp;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/logging/provider_log_observer.dart' show LogProviderObserver;
import 'package:pure_live/l10n/translations.dart' show TranslationProvider;
import 'package:pure_live/modules/live/favorites/alerts/live_alert_background.dart' show initializeLiveAlertBackground;

/// The process entry point.
///
/// Every desktop window is a view in this one engine and this one isolate:
/// `runMultiApp` owns the window collection, the boot happens once, and the
/// shared `ProviderContainer` carries settings, storage and follows to every
/// view. Each view adds its own child scope for identity, router, player and
/// room state (see `AppWindowRoot`).
///
/// Phones and TVs keep the single-window `runApp` path: there is no OS window
/// collection to orchestrate there, and the multiview plugin's runners exist
/// only on the desktop.
Future<void> main(List<String> arguments) async {
  // The background check's dispatcher, where the platform has one; the
  // periodic task itself is scheduled and cancelled with the live-alert
  // switch, and its shared state rides the registration.
  await initializeLiveAlertBackground();
  final boot = await bootstrap();
  if (boot.failed) {
    // The rescue screen: retry runs the boot from the top, and a success
    // hands control over here again — attaching the real app in place of
    // the error page.
    runApp(
      // A bare scope so the rescue screen can never crash for want of one if
      // a later edit reads a provider from it; the page itself reads none.
      ProviderScope(
        child: StartupErrorPage(
          error: boot.error!,
          onRetry: () async {
            final next = await bootstrap();
            if (!next.failed) _launch(next);
          },
        ),
      ),
    );
    return;
  }
  _launch(boot);
}

/// Takes a good boot to its shell: the single-window path on phones and
/// TVs, the window collection on the desktop.
void _launch(Boot boot) {
  final runtime = boot.runtime;
  if (runtime.environment.runtime.formFactor != FormFactor.desktop) {
    runApp(
      // The scope at the very root, per Riverpod's contract — the slang
      // provider above it only hands translations down, so the order is
      // free; the scope being `runApp`'s direct child is what the lint and
      // every reader expect.
      ProviderScope(
        observers: [LogProviderObserver()],
        overrides: [
          platformRuntimeProvider.overrideWithValue(runtime),
          storagePathsProvider.overrideWithValue(boot.storagePaths!),
        ],
        child: TranslationProvider(child: const PureLiveApp()),
      ),
    );
    return;
  }
  _runDesktop(boot);
}

/// Starts the desktop shell's window collection. Never returns.
void _runDesktop(Boot boot) {
  final runtime = boot.runtime;
  final kind = runtime.environment.runtime.kind;
  final mac = kind == PlatformKind.macos;
  // Every desktop window draws its own strip; macOS keeps the system's
  // traffic lights inset in that strip, Windows and Linux draw the buttons.
  WindowChromeState.mode = primaryChromePlan(kind).mode;

  final registry = DesktopWindowRegistry();
  final windows = SecondaryWindows(
    launcher: MultiViewWindowLauncher(
      registry: registry,
      pageBuilder: (context, record) => AppWindowRoot.fromRecord(record),
    ),
  );
  final container = ProviderContainer(
    observers: [LogProviderObserver()],
    overrides: [
      platformRuntimeProvider.overrideWithValue(runtime),
      storagePathsProvider.overrideWithValue(boot.storagePaths!),
      desktopWindowRegistryProvider.overrideWithValue(registry),
      secondaryWindowsProvider.overrideWithValue(windows),
    ],
  );

  const mainSize = Size(1280, 800);
  const minimumSize = Size(300, 600);
  // The native window's first frame follows the stored theme mode, so a
  // light-theme viewer does not meet a dark flash on the way in. The
  // system setting and an unanswered store keep the brand's dark — the
  // splash the app has always shown; the light value approximates that
  // theme's canvas, close enough for the frame Flutter replaces at once.
  const darkBackground = Color(0xFF101418);
  final background = switch (ThemePersistence.readMode()) {
    DsThemeMode.light => const Color(0xFFF4F4F5),
    _ => darkBackground,
  };
  runMultiApp(
    home: (context, id) =>
        AppWindowRoot(viewId: id, role: WindowRole.main, initialRoute: const PopularRoute().location),
    // One provider for the whole engine: slang keys `TranslationProvider`
    // with a process-wide GlobalKey, so each window building its own copy
    // would put the same key in two places. Above `ViewCollection` it is the
    // single ancestor every view reads.
    globalScope: (child) => UncontrolledProviderScope(
      container: container,
      child: TranslationProvider(child: child),
    ),
    config: MultiAppConfig(
      generalParams: const MultiPlatformParams(
        // The primary's close goes through `DesktopShell`: it decides hide,
        // minimise or quit from the stored choice and the remaining windows.
        // Secondaries only ever close themselves.
        // ignore: experimental_member_use
        closeMode: CloseMode.none,
        // The process lifetime belongs to the shell and its tray: the quit
        // path is what ends it, on every platform.
        closeAppAfterLastWindowClosed: false,
        // Windows draws the plugin's fade by making the window layered for
        // the duration; a layered window cannot composite Flutter's child
        // surface, so the window reads as black while it animates. The app
        // owns its own chrome and transitions, so the native fade is off.
        animation: ViewAnimationConfig.disabled,
      ),
      macosParams: const MacosPlatformParams(saveLastWindowToReopen: false),
      mainWindowOptions: WindowOptions(
        size: mainSize,
        minimumSize: minimumSize,
        titleBarStyle: TitleBarStyle.hidden,
        // macOS's traffic lights stay; the other platforms draw the caption.
        windowButtonVisibility: mac,
        title: 'Pure Live',
        backgroundColor: background,
      ),
      globalWindowOptions: WindowOptions(
        size: const Size(900, 620),
        minimumSize: const Size(520, 380),
        titleBarStyle: TitleBarStyle.hidden,
        windowButtonVisibility: mac,
        title: 'Pure Live',
        backgroundColor: background,
      ),
      // A debug run keeps the plugin's own log (`%LOCALAPPDATA%/multiview_desktop/
      // logs/mvd.log`): it is the only place the native view ids and the
      // shell/animation decisions are written down when a window misbehaves.
      fileLogParams: kDebugMode ? const LogParams(enable: true) : const LogParams(),
      observers: [_WindowRegistryObserver(registry: registry, windows: windows, container: container)],
    ),
  );
}

/// Keeps the process's window table honest when a view goes away.
final class _WindowRegistryObserver extends WindowObserver {
  _WindowRegistryObserver({required this.registry, required this.windows, required this.container});

  final DesktopWindowRegistry registry;
  final SecondaryWindows windows;
  final ProviderContainer container;

  @override
  void onWindowClosed(int viewId) {
    registry.remove(viewId);
    windows.noteGone('$viewId');
    // The close-time hook normally stopped this window's players inside the
    // parked cascade; the fallback covers the path where the view went
    // without either the hook or its widget tree ever running. A cleanly
    // disposed scope unregistered on its way out, so this is silent there;
    // where an entry remains, the closure silences engines that belong to
    // this process no matter what happened to the view.
    unawaited(container.read(windowPlaybackGuardProvider).stopView(viewId));
  }
}
