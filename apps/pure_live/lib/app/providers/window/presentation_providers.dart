import 'dart:async' show StreamSubscription, unawaited;

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/widgets.dart' show Size, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_shell_desktop/live_shell_desktop.dart' show ScreenRetrieverDisplays, frameToRect;
import 'package:media_core/media_core.dart';
import 'package:media_core_fullscreen/media_core_fullscreen.dart';
import 'package:media_core_pip/media_core_pip.dart';
import 'package:pure_live/app/providers/player/player_providers.dart' show playerKernelProvider;
import 'package:pure_live/app/providers/window/multi_view_window_adapters.dart'
    show MultiViewFullscreenWindow, MultiViewPipWindow;
import 'package:pure_live/app/providers/window/pip_geometry.dart' show readPipSavedBounds, writePipSavedBounds;
import 'package:pure_live/app/providers/window/system_pip.dart' show exitSystemPip, isSystemPipHost;
import 'package:pure_live/app/windows/context/app_window_context.dart' show appWindowContextProvider;
import 'package:pure_live/features/settings/settings.dart';

/// The app's fullscreen driver: media_core's own, over the current view's
/// multiview window. The per-window scope supplies a fresh driver to every
/// window, so making one window fullscreen never touches another.
final Provider<FullscreenDriver> fullscreenDriverProvider = Provider<FullscreenDriver>(createFullscreenDriver);

/// Builds one window's fullscreen driver.
FullscreenDriver createFullscreenDriver(Ref ref) {
  final desktop =
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.linux;
  final driver = FullscreenDriver(
    desktopWindow: desktop ? MultiViewFullscreenWindow(ref.watch(appWindowContextProvider).viewId) : null,
  );
  unawaited(driver.initialize());
  ref.onDispose(() => unawaited(driver.dispose()));
  return driver;
}

/// The compact window: the placement policy around the multiview backend, with
/// the z-order setting applied on every entry and live while compact.
final Provider<DisplayAwarePipWindow?> windowsPipWindowProvider = Provider<DisplayAwarePipWindow?>(
  createWindowsPipWindow,
);

/// Builds one window's compact-window policy.
DisplayAwarePipWindow? createWindowsPipWindow(Ref ref) {
  final desktop =
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.linux;
  if (!desktop) return null;
  final viewId = ref.watch(appWindowContextProvider).viewId;
  return DisplayAwarePipWindow(
    windowBuilder: () => MultiViewPipWindow(viewId),
    // The placement policy works against real monitor work areas. Without
    // them it treats the app window's own bounds as the whole desktop, so the
    // compact window is confined to that rectangle — and every placement is
    // recorded against an empty display id, which the store refuses, so the
    // remembered position is never written at all.
    workAreasReader: () async {
      try {
        final displays = await const ScreenRetrieverDisplays().read();
        return [for (final display in displays) PipWorkArea(id: display.id, area: frameToRect(display.workArea))];
      } on Object {
        // No display server answer: the policy falls back to the window's own
        // bounds, which is still better than refusing to open the window.
        return const <PipWorkArea>[];
      }
    },
    alwaysOnTop: () => ref.read(playbackSettingsProvider).windowsPipAlwaysOnTop,
    smallWindowSize: (aspectRatio) => windowsPipWindowSizeFor(ref.read(playbackSettingsProvider), aspectRatio),
    minWidth: () => ref.read(playbackSettingsProvider).windowsPipMinWidth,
    minHeight: () => ref.read(playbackSettingsProvider).windowsPipMinHeight,
    readSavedBounds: () {
      if (!ref.read(playbackSettingsProvider).rememberPipPosition) return null;
      return readPipSavedBounds(portrait: _pipShowsPortrait(ref));
    },
    writeSavedBounds: (size, position, displayId) {
      // The policy writes on entry as well; with remembering off it must not
      // keep a placement the viewer never asked to keep.
      if (!ref.read(playbackSettingsProvider).rememberPipPosition) return;
      writePipSavedBounds(portrait: _pipShowsPortrait(ref), size: size, position: position, displayId: displayId);
    },
    // Re-apply the app's normal window floor when leaving the compact window.
    normalMinSize: const Size(400, 300),
  );
}

/// Whether the PiP driver currently holds a portrait video. The driver owns
/// the stream's real dimensions; an unknown size (before the first report)
/// keeps the landscape slot.
bool _pipShowsPortrait(Ref ref) {
  try {
    final driver = ref.read(pipDriverProvider);
    final width = driver.videoWidth;
    final height = driver.videoHeight;
    if (width <= 0 || height <= 0) return false;
    return height > width;
  } on Object {
    return false;
  }
}

/// The compact-window policy the current settings ask for. The base size is
/// the long side: the driver derives a portrait stream's height from it too.
PipConfig windowsPipConfigFor(PlaybackSettings settings) => PipConfig(
  width: settings.windowsPipBaseSize,
  height: settings.windowsPipBaseSize * 9 / 16,
  minWidth: settings.windowsPipMinWidth,
  minHeight: settings.windowsPipMinHeight,
  lockAspectRatio: !settings.windowsPipFreeAspect,
  title: 'PureLive',
);

/// The compact window's initial shape for [aspectRatio], from the viewer's
/// base long side and resize floors. The floors win when they exceed the
/// base: an aspect-exact floor is still the floor the viewer asked for.
Size windowsPipWindowSizeFor(PlaybackSettings settings, double aspectRatio) {
  final ratio = aspectRatio.isFinite && aspectRatio > 0 ? aspectRatio : 16 / 9;
  var width = ratio >= 1 ? settings.windowsPipBaseSize : settings.windowsPipBaseSize * ratio;
  var height = ratio >= 1 ? settings.windowsPipBaseSize / ratio : settings.windowsPipBaseSize;
  if (width < settings.windowsPipMinWidth) {
    width = settings.windowsPipMinWidth;
    height = width / ratio;
  }
  if (height < settings.windowsPipMinHeight) {
    height = settings.windowsPipMinHeight;
    width = height * ratio;
  }
  return Size(width, height);
}

/// The app's picture-in-picture driver: media_core's own, on a desktop and on
/// iOS.
///
/// The watched window becomes a compact, always-shaped window on a desktop.
/// On iOS the system's window lifts the AVPlayerLayer already on screen
/// (`pip_kit`), so the app's engine and player keep running untouched.
///
/// Android's 小窗 is not one of media_core's presentation modes: in the app it
/// is the room's floating player, and over the other apps it is
/// `FloatingOverlay` — both keep this engine and its player. media_core_pip's
/// Android backend (`flutter_overlay_window`) boots a second engine that
/// registers no plugins, so none of the video backends this app ships could
/// render there; it is not offered rather than entered and failed.
final Provider<PipDriver> pipDriverProvider = Provider<PipDriver>(createPipDriver);

/// Builds one window's picture-in-picture driver.
PipDriver createPipDriver(Ref ref) {
  final driver = PipDriver(
    config: windowsPipConfigFor(ref.read(playbackSettingsProvider)),
    desktopWindow: ref.watch(windowsPipWindowProvider),
    // The compact window is about to be restored: store where the viewer
    // actually left it. The placement policy records where it put the window
    // on entry, but a drag or resize after that is only known right here —
    // without this, "记住小窗位置" reopens at the auto-placed spot.
    lifecycleHooks: PresentationLifecycleHooks(
      beforeExit: (event) async {
        if (event.mode != PresentationMode.pip) return;
        await ref.read(windowsPipWindowProvider)?.captureGeometry();
      },
    ),
    // Android hands the stream to a second engine; only a plain HTTP(S)
    // address can be opened by it. A signed, loopback-proxied source
    // resolves to null and the driver refuses the entry instead of showing
    // an empty window.
    pipMediaResolver: (playerId) async {
      final handle = ref.read(playerKernelProvider).get(playerId);
      final uri = handle?.source?.uri;
      if (handle == null || uri == null) {
        return null;
      }
      if (uri.scheme != 'http' && uri.scheme != 'https') {
        return null;
      }
      // A live source has no resume point: the second engine must start at
      // the live edge, not seek to the elapsed time the first engine read.
      return SystemPipMedia(url: uri.toString());
    },
  );
  // The compact window's shape follows the viewer's settings live: a
  // changed base size, floor or aspect lock rewrites the driver's config in
  // place, so the next entry uses it without a restart. The placement
  // callbacks already read the settings at call time.
  ref.listen(
    playbackSettingsProvider.select(
      (settings) => (
        settings.windowsPipBaseSize,
        settings.windowsPipMinWidth,
        settings.windowsPipMinHeight,
        settings.windowsPipFreeAspect,
      ),
    ),
    (previous, next) {
      if (previous != next) driver.config = windowsPipConfigFor(ref.read(playbackSettingsProvider));
    },
  );
  unawaited(driver.initialize());
  ref.onDispose(() => unawaited(driver.dispose()));
  return driver;
}

/// The kernel's one presentation driver: the chain that routes each mode to
/// the feature driver that owns it. Disposing the chain disposes both.
final Provider<PresentationDriverChain> presentationDriverProvider = Provider<PresentationDriverChain>(
  createPresentationDriver,
);

/// Builds one window's presentation chain.
PresentationDriverChain createPresentationDriver(Ref ref) {
  final chain = PresentationDriverChain(
    bindings: [
      PresentationDriverBinding(
        modes: const {PresentationMode.fullscreen, PresentationMode.windowFullscreen},
        driver: ref.watch(fullscreenDriverProvider),
      ),
      PresentationDriverBinding(modes: const {PresentationMode.pip}, driver: ref.watch(pipDriverProvider)),
    ],
  );
  ref.onDispose(() => unawaited(chain.dispose()));
  return chain;
}

/// The room's presentation right now, mirrored from the drivers' own state
/// streams so a system-ended PiP or an ESC press is reflected without the
/// page's hand.
final class RoomPresentationController extends Notifier<PresentationMode> {
  StreamSubscription<bool>? _fullscreen;
  StreamSubscription<bool>? _pip;

  /// The drivers this window's modes route through, captured while the provider
  /// was alive.
  ///
  /// A leaving room page still has to give the window strip back, and it asks
  /// for that from a post-frame callback — by which time the page was the last
  /// listener and this notifier is already disposed. Reading a provider from a
  /// dead `Ref` throws, so the objects the exit needs are held here instead,
  /// and every state write below checks `ref.mounted` first.
  PresentationDriverChain? _chain;

  /// Where leaving the current nested mode goes. Fullscreen remembers the
  /// window-fullscreen it came from; PiP remembers the fullscreen it came
  /// from, so either exit lands on the mode the viewer was already in.
  PresentationMode _returnMode = PresentationMode.normal;
  FullscreenDriver? _fullscreenDriver;
  PipDriver? _pipDriver;

  @override
  PresentationMode build() {
    final fullscreen = ref.watch(fullscreenDriverProvider);
    final pip = ref.watch(pipDriverProvider);
    _fullscreenDriver = fullscreen;
    _pipDriver = pip;
    _chain = ref.watch(presentationDriverProvider);
    _fullscreen ??= fullscreen.onFullscreenChanged.listen((_) => _sync());
    _pip ??= pip.onPipChanged.listen((_) => _sync());
    ref.onDispose(() {
      unawaited(_fullscreen?.cancel() ?? Future<void>.value());
      unawaited(_pip?.cancel() ?? Future<void>.value());
      _fullscreen = null;
      _pip = null;
    });
    return _currentMode();
  }

  /// The drivers' current answer.
  ///
  /// Reads the cached drivers rather than the providers, so it still answers
  /// after this notifier has been disposed.
  PresentationMode _currentMode() {
    final pip = _pipDriver;
    final fullscreen = _fullscreenDriver;
    if (pip == null || fullscreen == null) return PresentationMode.normal;
    if (pip.isPip) return PresentationMode.pip;
    if (fullscreen.isWindowFullscreen) return PresentationMode.windowFullscreen;
    if (fullscreen.isSystemFullscreen) return PresentationMode.fullscreen;
    return PresentationMode.normal;
  }

  /// Re-reads the drivers; the last transition wins.
  ///
  /// The write waits for the frame's end. The drivers answer on the native
  /// window-resize event, and Windows delivers that in the middle of the
  /// frame's layout on a fullscreen toggle - writing here marks an already
  /// laid-out LayoutBuilder dirty from inside the layout pass, the frame
  /// asserts and dies half-laid-out. User-initiated switches keep their own
  /// optimistic write, so the delay only touches driver-originated news.
  void _sync() {
    if (!ref.mounted) return;
    if (state != _currentMode()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!ref.mounted) return;
        final next = _currentMode();
        if (state != next) state = next;
      });
    }
  }

  /// Whether this window offers the picture-in-picture button.
  ///
  /// Desktop lays out its own compact window; a phone enters the system's
  /// window over the app (iOS). Android's 小窗 is not a presentation mode: in
  /// the app it is the room's floating player (`floatPlay`), and over the
  /// other apps it is `FloatingOverlay` with the setting "离开应用时自动小窗" —
  /// both keep this engine, so neither goes through the drivers this
  /// controller toggles.
  bool pipAvailable() {
    final platform = _pipDriver?.platform ?? ref.read(pipDriverProvider).platform;
    return platform == PipPlatform.desktop || (platform == PipPlatform.mobile && isSystemPipHost);
  }

  /// Whether the picture-in-picture picture lives in a window this app lays
  /// out — the desktop compact window. A phone's window is the system's, so
  /// the page behind it keeps the layout it had.
  bool pipOwnsWindow() => (_pipDriver?.platform ?? ref.read(pipDriverProvider).platform) == PipPlatform.desktop;

  /// Whether [mode] takes the app's window instead of leaving the page its
  /// own layout. Every mode does, except the phone's system window.
  bool modeOwnsWindow(PresentationMode mode) =>
      mode != PresentationMode.normal && (mode != PresentationMode.pip || pipOwnsWindow());

  /// Leaves whatever mode is active, back to the page's own layout.
  Future<void> exit(PlayerId player) => _exitMode(player);

  /// Toggles the system fullscreen for callers whose verb means the system's
  /// own fullscreen. Surfaces that route by picture shape use
  /// [toggleFullscreenResult] for the same transition plus the driver's answer.
  Future<void> toggleFullscreen(PlayerId player) async {
    await toggleFullscreenResult(player);
  }

  /// The same toggle with the driver's answer, for surfaces that must report
  /// a refused full-screen request instead of leaving a dead control.
  Future<bool> toggleFullscreenResult(PlayerId player) {
    if (state == PresentationMode.fullscreen) {
      return _exitTo(
        _returnMode == PresentationMode.windowFullscreen ? PresentationMode.windowFullscreen : PresentationMode.normal,
        player,
      );
    }
    _returnMode = state == PresentationMode.windowFullscreen
        ? PresentationMode.windowFullscreen
        : PresentationMode.normal;
    return _apply(player, PresentationMode.fullscreen);
  }

  /// The desktop variant: the picture fills the app window while the window
  /// stays a window. Symmetric with [toggleFullscreen]: a press switches
  /// straight over from the system variant, a press on the active one
  /// leaves it.
  Future<void> toggleWindowFullscreen(PlayerId player) async {
    if (state == PresentationMode.windowFullscreen) {
      await _exitTo(PresentationMode.normal, player);
    } else {
      _returnMode = PresentationMode.normal;
      await _apply(player, PresentationMode.windowFullscreen);
    }
  }

  /// Enters or leaves picture-in-picture.
  ///
  /// Answers whether the mode is now what the caller asked for: iOS can
  /// refuse the system window (no on-screen player layer to lift, a device
  /// that cannot present it), and a page that offered the button has to say
  /// so instead of leaving a control that does nothing.
  Future<bool> togglePip(PlayerId player) {
    if (!pipAvailable()) return Future<bool>.syncValue(false);
    if (state == PresentationMode.pip) {
      return _exitTo(_returnMode, player);
    }
    _returnMode = state;
    return _apply(player, PresentationMode.pip);
  }

  /// Enters or leaves the system fullscreen for a surface with no player of
  /// its own — the music page's full-screen lyrics. The driver's own toggle
  /// answers it, and the mode mirrors the driver the way every page's does.
  Future<void> toggleBareFullscreen() async {
    // The cached driver first: it is the same object the provider hands out,
    // and it is the only one left once this notifier is gone.
    final cached = _fullscreenDriver;
    if (cached != null) {
      await cached.toggleFullscreen();
      return;
    }
    await ref.read(fullscreenDriverProvider).toggleFullscreen();
  }

  /// Leaves that fullscreen when its page goes away. Reads the cached driver:
  /// a leaving page asks from its dispose, by which time this notifier may
  /// have been the last listener's and read its `ref` no more.
  Future<void> exitBareFullscreen() async {
    final driver = _fullscreenDriver;
    if (driver == null || !driver.isAnyFullscreen) return;
    await driver.exitFullscreen();
  }

  /// Leaves the active mode back to the mode it was opened from, or to the
  /// normal page when that mode cannot be restored.
  Future<bool> _exitTo(PresentationMode target, PlayerId player) async {
    if (target == PresentationMode.normal) return await _exitMode(player);
    if (await _apply(player, target)) return true;
    return await _exitMode(player);
  }

  /// Leaves the active mode. A phone's picture-in-picture window is the
  /// system's own: the app closes it through the system and the driver's
  /// state catches up from the status the system reports a moment later, so
  /// the answer here is "the request was accepted", not "the state already
  /// changed".
  Future<bool> _exitMode(PlayerId player) async {
    if (isSystemPipHost && _mode == PresentationMode.pip) {
      await exitSystemPip();
      return true;
    }
    return await _apply(player, PresentationMode.normal);
  }

  /// This notifier's mode, or the drivers' answer once the notifier is gone.
  PresentationMode get _mode => ref.mounted ? state : _currentMode();

  Future<bool> _apply(PlayerId player, PresentationMode mode) async {
    // Optimistic first: the page lays its immersive bare-player surface out
    // before the native window changes size, so the transition never paints
    // the inline layout squeezed into the new bounds. `_sync` corrects the
    // state when a host refuses the mode.
    if (ref.mounted && state != mode) state = mode;
    try {
      // The cached chain, not `ref.read`: a leaving page asks for this from a
      // post-frame callback, after its own provider has been disposed.
      await _chain?.apply(player, PresentationRequest(mode: mode));
    } on Object {
      // A host without the capability (web, a desktop without a window
      // backend, a phone whose system window refused) refuses; the layout
      // then simply stays inline.
    }
    _sync();

    // The drivers' own answer rather than the mirror's: after a teardown the
    // mirror no longer exists, and before one this is what `_sync` just wrote.
    return _currentMode() == mode;
  }
}

/// The room's presentation mode.
final roomPresentationProvider = NotifierProvider<RoomPresentationController, PresentationMode>(
  RoomPresentationController.new,
);

/// Whether the room page is filling its window without a presentation mode.
///
/// The portrait full-screen surface is the page's own layout, not one of
/// media_core's drivers: nothing outside the page can see it, yet the window
/// strip has to give way to it exactly as it does for fullscreen. The page
/// publishes that fact here so the route's chrome can follow.
final class RoomImmersiveController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Publishes whether the page fills the window.
  ///
  /// Silent once the provider is gone: the room page clears the flag from a
  /// post-frame callback, by which time it was the last listener and this
  /// notifier has been disposed — and a disposed one has nothing left to tell,
  /// because the next page that reads it gets a fresh `false` from [build].
  void set({required bool value}) {
    if (!ref.mounted) return;
    if (state != value) state = value;
  }
}

/// Whether the room page owns the whole window right now.
final roomImmersiveProvider = NotifierProvider<RoomImmersiveController, bool>(RoomImmersiveController.new);
