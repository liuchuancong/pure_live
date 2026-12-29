import 'dart:async';

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart';
import 'package:live_device/live_device.dart';
import 'package:live_vod/live_vod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_core/media_core.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/desktop/title_bar.dart' show WindowChromeFrame;
import 'package:pure_live/modules/huya/downloads/huya_downloads.dart';
import 'package:pure_live/modules/huya/pages/huya_downloads_pane.dart';
import 'package:pure_live/modules/huya/video/huya_video.dart';
import 'package:pure_live/modules/huya/video/huya_video_playback.dart';
import 'package:pure_live/modules/huya/widgets/huya_video_card.dart' show HuyaVideoRow;
import 'package:pure_live/modules/live/archive/playback/archive_progress.dart';
import 'package:pure_live/modules/live/room/page/layout/chat_splitter.dart';
import 'package:pure_live/modules/live/room/player/sleep_timer/sleep_timer.dart';
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

/// The stage width above which the head band's follow pill keeps its word
/// (关注 / 已关注) beside the heart — below it the glyph alone. The room
/// portrait band's own floor.
const double _bandFollowWordFloor = 340;

/// The window-fullscreen caption's own height — the room caption's measure:
/// the surface under it is the window without it.
const double _kWindowFullscreenCaptionHeight = 40;

/// One Huya video: the picture the station's own player would show, the
/// gestures a video is watched with, and beside it what the video is and what
/// the station puts next to it.
///
/// The player wears the room's presentation: the desktop's window fullscreen,
/// the system fullscreen and the picture-in-picture window all own the
/// surface, an overlay bar rides the picture on the station's own auto-hide
/// clock, and the stream's figures answer to I.
final class HuyaVideoPlayerPage extends ConsumerStatefulWidget {
  /// The page for [id].
  const HuyaVideoPlayerPage({required this.id, super.key});

  /// The station's video id.
  final String id;

  @override
  ConsumerState<HuyaVideoPlayerPage> createState() => _HuyaVideoPlayerPageState();
}

final class _HuyaVideoPlayerPageState extends ConsumerState<HuyaVideoPlayerPage>
    with RouteAware, WidgetsBindingObserver {
  PlayerHandle? _handle;
  PlayerKernel? _kernel;
  HuyaVideoPlaybackController? _controller;
  final GlobalKey _qualityAnchor = GlobalKey();
  final GlobalKey _speedAnchor = GlobalKey();
  final GlobalKey _listAnchor = GlobalKey();
  final GlobalKey _barAnchor = GlobalKey();
  final GlobalKey _playerKey = GlobalKey();

  /// The bar panel standing now (quality, speed, list); a tap anywhere else
  /// puts it away.
  /// Where a drag on the bar's own seek line stands, in seconds; null
  /// reads the engine (the season line's drag rule).
  double? _barScrub;

  /// The volume the picture's gestures are setting, shown as the shared
  /// HUD chip while it moves — the room's own feedback, one gesture
  /// learned once (the hongguo page's chip).
  double? _volumeHud;
  Timer? _volumeHudTimer;

  String? _openPanel;

  /// Whether the dock's ladder folded the catalogues off the bar: a phone,
  /// or a dock too narrow to carry the level slider and the pickers. The
  /// ⋮ menu reads this to carry the rows the bar dropped — the reads it
  /// makes must be the same build's, so the bar writes it as it lays out.
  bool _barCataloguesFolded = false;

  /// The dock slab's own key — the seek line and the control row, the part a
  /// windowed picture keeps under itself.
  final GlobalKey _dockSlabKey = GlobalKey(debugLabel: 'huya-dock-slab');

  /// The dock slab's rendered height, read once it has laid out: the room a
  /// windowed picture keeps under itself for the dock in the flow (the live
  /// room's own `dockReserve`, there a fixed measure — here the seek line
  /// rides the dock, so the slab is read rather than guessed). Zero until
  /// the first reading; the surface seeds its estimate from the ladder.
  double _dockSlabHeight = 0;

  /// Whether the surface last built its dock in the flow — written as the
  /// surface builds, so the reading after the frame is taken only off a slab
  /// that stands under a windowed picture. A floating dock is taller or
  /// shorter by its own ladder (a shape that owns the window 64 against the
  /// desktop's 60), and a reading off it would hold the picture wrong for a
  /// frame on the way back to the window.
  bool _dockInFlow = false;

  /// The slab before its control row: the top hairline and the seek line's
  /// own row (the shared layer's 8 + 24 + 4) — the estimate the first frame
  /// reserves until the slab has been measured.
  static const double _dockSlabOverhead = 37;

  /// The dock's reserve under a windowed picture: nothing where the dock
  /// floats over the picture, the measured slab in the flow — or, before the
  /// first reading, the ladder's row under the overhead.
  double _dockReserve({required bool inFlow, required BuildContext context}) {
    if (!inFlow || _locked) return 0;
    return _dockSlabHeight > 0
        ? _dockSlabHeight
        : _dockSlabOverhead + _huyaDockLadder(context, fullscreenShape: false).$1;
  }

  void _measureDockSlab() {
    if (!_dockInFlow) return;
    final slab = _dockSlabKey.currentContext?.findRenderObject();
    if (slab is! RenderBox || !mounted) return;
    final height = slab.size.height;
    if (height > 0 && (height - _dockSlabHeight).abs() >= 1) setState(() => _dockSlabHeight = height);
  }

  /// The room dock's own ladder (the roomDockSpec's readings, taken from the
  /// same facts): the dock's height, the button and glyph squares and the
  /// dock's side padding — TV 68/44/24, a shape that owns the window
  /// 64/42/22/24, a phone 52/36/20/6, a tablet 56/40/20/12, a narrow desktop
  /// 56/36/20/10 and the wide desktop 60/40/20/14. The bar above the picture
  /// reads the height too: the room's windowed layouts match the dock's, so
  /// the chrome above and below the picture reads as one pair.
  (double, double, double, double, bool) _huyaDockLadder(BuildContext context, {required bool fullscreenShape}) {
    final device = ref.watch(adaptiveDeviceProvider);
    final tv = PlayerBarTier.tvOf(context);
    final phone = device.isPhone;
    return tv
        ? (68.0, 44.0, 24.0, 16.0, false)
        : fullscreenShape
        ? (64.0, 42.0, 22.0, 24.0, false)
        : phone
        ? (52.0, 36.0, 20.0, 6.0, true)
        : device.isTablet
        ? (56.0, 40.0, 20.0, 12.0, false)
        : MediaQuery.sizeOf(context).width < 1280
        ? (56.0, 36.0, 20.0, 10.0, true)
        : (60.0, 40.0, 20.0, 14.0, false);
  }

  /// The watching lock, the room's own rule: locked, the strip, the bar and
  /// the picture's gestures all stand down, and the unlock pill on the
  /// picture's right edge is the only thing left to press.
  bool _locked = false;
  bool _disposed = false;
  bool _startFailed = false;

  /// The start's own exception — an engine create or first open that failed
  /// past the detail's answer, which carries its own words in
  /// controller.error. Cleared where the flag is.
  Object? _startFailure;
  bool _starting = false;

  /// Whether the wide layout's information column stands; closing it hands
  /// the window to the picture, the room's cinema half, and the door at the
  /// edge brings it back.
  bool _columnOpen = true;

  /// The information column's open tab — the room chat panel's own tabs,
  /// carried to the video: what the station puts beside it, what it is
  /// about, and the video's own download.
  _HuyaRailTab _railTab = _HuyaRailTab.related;

  /// Whether the information column stands over a fullscreen picture as its
  /// drawer — the live room's fullscreen chat drawer: the strip's door and
  /// the drawer's own fold both write it. The fullscreen shapes are its only
  /// home; the windowed layouts have the column beside the picture.
  bool _railOverlayOpen = false;

  /// The page's own mute; the app's global mute overrides it.
  bool _muted = false;
  bool _globalMute = false;

  bool get _effectivelyMuted => _muted || _globalMute;

  /// What the last gesture did, in the chip over the picture.
  PlayerGestureKind? _tipKind;
  String _tipValue = '';
  String? _tipNote;
  Timer? _tipTimer;

  /// The volume and position a gesture started from, so it moves from where
  /// the viewer was.
  double _volumeFrom = 1;
  Duration _scrubFrom = Duration.zero;
  double _scrubShare = 0;
  bool _scrubbing = false;

  /// The transport snapshot the bar and the hide clock read; the handle's
  /// stream feeds it, the way the other players' pages keep theirs.
  PlayerTransportState? _transport;
  StreamSubscription<PlayerTransportState>? _transportSub;
  StreamSubscription<GeometryState>? _geometrySub;

  /// The picture's own shape, from the engine's geometry: the fullscreen and
  /// compact-window drivers shape their surfaces from it.
  double _aspectRatio = 16 / 9;

  /// The overlay bar's idle clock: it reads the station's own
  /// controlsAutoHideSeconds, whose zero is 常显.
  bool _controlsVisible = false;

  /// The bar's idle timer, the shared shape every playback surface keeps
  /// (`ChromeAutoHide`): armed on wake, held by the states that must keep
  /// the bar up, fired only if those states still hold at the end.
  late final ChromeAutoHide _autoHide = ChromeAutoHide(
    holds: () => _isTv || !(_transport?.isPlaying ?? false),
    delay: () => Duration(seconds: ref.read(modulePlaybackSettingsProvider(PlayerModule.huya)).controlsAutoHideSeconds),
    onHide: () {
      // The open picker folds with the bar: left standing it revives at
      // the next wake, and its close-layer eats the tap that meant the
      // pause button.
      setState(() {
        _controlsVisible = false;
        _openPanel = null;
      });
    },
  );

  /// The volume write lands after the drag rests, not on every frame.
  Timer? _volumeSaveTimer;

  /// Whether this session moved the volume at all: dispose's resting-value
  /// write only makes sense then.
  bool _volumeTouched = false;

  /// Holds the display awake exactly while the video plays and the
  /// preference allows it.
  bool _screenHeld = false;
  final ScreenAwakeService _screenAwake = const PlatformScreenAwakeService();
  final ScreenOrientationService _screenOrientation = const PlatformScreenOrientationService();

  /// The background's gate: a paused app pauses the video, unless the small
  /// window is what carries it.
  BackgroundPlaybackGate? _backgroundGate;
  PlayerId? _backgroundPausedHandleId;
  bool _sleepStopped = false;

  /// The route that covered a playing replay, and the pause it asked for.
  /// Fullscreen and PiP are presentation modes, not routes, so they never
  /// enter this gate.
  RouteObserver<ModalRoute<void>>? _routeObserver;
  ModalRoute<void>? _route;
  bool _routeCovered = false;
  int _routeCoverDepth = 0;
  bool _routeResumeWhenReady = false;
  bool _routeAutoplayRequested = false;
  PlayerId? _routePausedHandleId;
  Future<void>? _routePause;
  int _routePauseGeneration = 0;

  // Captured while the page is alive; `ref` is refused by the time dispose
  // runs, and the leaving page must still exit its presentation mode.
  late final RoomPresentationController _presentationNotifier;

  /// Cached in [initState]: Riverpod 3 refuses `ref` reads once the element
  /// is unmounting, and a dispose that throws there leaks the playing
  /// engine and every stream subscription it never got to cancel.
  late final AudioArbiterController _audioArbiter;

  /// The sleep timer this page owns while it stands: its fire stops this
  /// video, and leaving disarms it.
  late final SleepTimerController _sleepTimerNotifier;

  /// Cached in [initState] for the same reason as the notifiers above:
  /// dispose writes the resting volume through it, and Riverpod 3 refuses
  /// `ref` reads once the element is unmounting.
  late final ModulePlaybackSettingsController _moduleSettings;
  late final TrayPlaybackExecutor _trayExecutor = _executeTrayAction;

  /// The presentation mode, followed through a manual listener for the same
  /// reason: the leaving page reads its own field, not `ref`.
  PresentationMode _presentationMode = PresentationMode.normal;

  /// The small-window switch, followed through a manual listener for the
  /// same reason: dispose reads its own field, and the viewer may flip the
  /// switch mid-video.
  bool _floatWindowOn = false;

  /// Whether this window is the app's primary — the mini window belongs to
  /// it alone. Read once; a window's primality never changes.
  bool _primaryWindow = true;

  /// The engine backend the viewer chose; dispose reads its own field.
  String _kernelBackendId = '';

  bool get _desktop =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux);

  bool get _playerReady =>
      _handle != null && _controller != null && (_transport?.initialized ?? false) && !(_controller?.busy ?? false);

  static final _Idle _idle = _Idle();

  /// The rate ladder the bar lists; the keyboard walks it step by step.
  static const _speedChoices = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  @override
  void initState() {
    super.initState();
    _presentationNotifier = ref.read(roomPresentationProvider.notifier);
    _audioArbiter = ref.read(audioArbiterProvider.notifier);
    ref.listenManual(roomPresentationProvider, (_, next) => _presentationMode = next, fireImmediately: true);
    // The sleep timer must stop this video, not some global notion of one.
    _sleepTimerNotifier = ref.read(sleepTimerProvider.notifier);
    _moduleSettings = ref.read(modulePlaybackSettingsProvider(PlayerModule.huya).notifier);
    // A timer armed with no player alive (the settings' ASMR dialog) dies
    // here: this page owns the fire now and inherits no leftover.
    scheduleMicrotask(() => _sleepTimerNotifier.start(null));
    _sleepTimerNotifier.setOnFire(_onSleepFire);
    _kernel = ref.read(playerKernelProvider);
    _globalMute = ref.read(playbackSettingsProvider).globalMute;
    _floatWindowOn = ref.read(playbackSettingsProvider).floatWindow;
    ref.listenManual(playbackSettingsProvider, (_, next) => _floatWindowOn = next.floatWindow);
    _primaryWindow = ref.read(isPrimaryWindowProvider);
    _kernelBackendId = ref.read(playerKernelBackendProvider).id;
    WidgetsBinding.instance.addObserver(this);
    _backgroundGate = BackgroundPlaybackGate(
      backgroundEnabled: () => ref.read(playbackSettingsProvider).backgroundPlay,
      shouldPause: () {
        final presentation = ref.read(roomPresentationProvider);
        return (_transport?.isPlaying ?? false) &&
            presentation != PresentationMode.pip &&
            presentation != PresentationMode.floating;
      },
      pause: () async {
        _backgroundPausedHandleId = _handle?.id;
        await _handle?.pause();
      },
      canResume: () =>
          _backgroundPausedHandleId != null &&
          _handle != null &&
          _handle?.id == _backgroundPausedHandleId &&
          !_sleepStopped &&
          !(_transport?.isPlaying ?? false),
      resume: () async {
        _backgroundPausedHandleId = null;
        await _handle?.play();
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_start());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is! ModalRoute<void> || identical(route, _route)) return;
    if (_route != null) _routeObserver?.unsubscribe(this);
    _route = route;
    final observer = ref.read(routeObserverProvider);
    _routeObserver = observer;
    observer.subscribe(this, route);
  }

  @override
  void didPushNext() {
    _routeCoverDepth++;
    _routeCovered = true;
    if (_routeCoverDepth != 1) return;
    final generation = ++_routePauseGeneration;
    final handle = _handle;
    if (handle == null || _routePausedHandleId != null || !(_transport?.isPlaying ?? false)) return;
    _routePausedHandleId = handle.id;
    _routePause = handle.pause().catchError((Object _) {
      if (_routePauseGeneration == generation) _routePausedHandleId = null;
    });
  }

  @override
  void didPopNext() {
    if (_routeCoverDepth > 0) _routeCoverDepth--;
    if (_routeCoverDepth > 0) return;
    // Fully uncovered again: the player page that covered this one took the
    // fire slot down with it, and this page owns the timer's fire from here
    // (a callback registration only — no countdown rides on it).
    _sleepTimerNotifier.setOnFire(_onSleepFire);
    final covered = _routeCovered;
    final generation = ++_routePauseGeneration;
    final pausedHandleId = _routePausedHandleId;
    final pause = _routePause;
    final handle = _handle;
    final opening = pausedHandleId == null && (handle == null || (_controller?.busy ?? false));
    _routeCovered = false;
    _routeResumeWhenReady = opening && covered && _routeAutoplayRequested && !_sleepStopped;
    _routePausedHandleId = null;
    _routePause = null;
    if (_routeResumeWhenReady) return;
    if (pausedHandleId == null || handle == null || handle.id != pausedHandleId) return;
    unawaited(_resumeAfterRoute(handle, pause, generation));
  }

  void _beginRouteOpen() {
    _routeAutoplayRequested = !_sleepStopped;
    _routePauseGeneration++;
    _routePausedHandleId = null;
    _routePause = null;
    _routeResumeWhenReady = false;
  }

  Future<void> _pauseForRoute(PlayerHandle handle) async {
    if (!_routeCovered) return;
    final pending = _routePause;
    if (pending != null) {
      await pending;
      return;
    }
    final generation = _routePauseGeneration;
    _routePausedHandleId = handle.id;
    _routePause = handle.pause().catchError((Object _) {
      if (_routePauseGeneration == generation) _routePausedHandleId = null;
    });
    await _routePause;
  }

  Future<void> _settleRouteAutoplay(PlayerHandle handle) async {
    if (_sleepStopped || !_routeAutoplayRequested) {
      _routeResumeWhenReady = false;
      return;
    }
    if (_routeCovered) {
      _routeResumeWhenReady = true;
      await _pauseForRoute(handle);
      if (_routeCovered) {
        if (_routePausedHandleId == null) {
          _routePausedHandleId = handle.id;
          _routePause = Future<void>.value();
        }
        return;
      }
      _routePausedHandleId = null;
      _routePause = null;
    }
    if (!_routeResumeWhenReady) return;
    _routeResumeWhenReady = false;
    try {
      if (!handle.state.hasError && handle.state.canPlay && !(handle.playIntent ?? false)) await handle.play();
    } on Object {
      // Returning to the page does not turn a refused play into a page failure.
    }
  }

  Future<void> _resumeAfterRoute(PlayerHandle handle, Future<void>? pause, int generation) async {
    try {
      await pause;
    } on Object {
      return;
    }
    if (!mounted || _disposed || generation != _routePauseGeneration || _handle?.id != handle.id || _sleepStopped) {
      return;
    }
    if (handle.state.hasError || !handle.state.canPlay || (_transport?.isPlaying ?? false)) return;
    try {
      final coverDepth = _routeCoverDepth;
      await handle.play();
      if (generation != _routePauseGeneration && _routeCoverDepth > coverDepth) await handle.pause();
    } on Object {
      // The route's return does not turn a refused play into a page failure.
    }
  }

  /// Attaches the kernel's handle, builds the video's controller over it and
  /// opens where the viewer last stopped.
  Future<void> _start() async {
    final kernel = _kernel;
    if (kernel == null || _disposed || _starting) return;
    // A second click while the first open is still in flight would retire
    // the first handle unbound: the guard keeps the retry to one open.
    _starting = true;
    try {
      setState(() {
        _startFailed = false;
        _startFailure = null;
      });
      final detail = await ref.read(huyaVideoDetailProvider(widget.id).future);
      if (_disposed) return;
      final volume = ref.read(modulePlaybackSettingsProvider(PlayerModule.huya)).volume;
      final handle = await kernel.create(
        config: PlayerConfig(name: 'huya', volume: volume, muted: _effectivelyMuted),
        preferredBackend: ref.read(playerKernelBackendProvider).id,
      );
      if (_disposed) {
        // The viewer left while the open was in flight: the handle never
        // belonged to a living page, so it is retired right here — the log
        // line names it, because "exited and still playing" traces either
        // through this branch or through dispose's own silence.
        appLog
            .forCategory('player')
            .info(
              'huya replay left while its open was loading; the unclaimed handle is retired',
              fields: {'video': widget.id},
            );
        unawaited(silencePlayer(handle));
        unawaited(kernel.release(handle.id));
        return;
      }
      _handle = handle;
      _holdSound();
      await handle.setMute(muted: _effectivelyMuted).catchError((Object _) {});
      // The mute's await is a second leave window: dispose would have seen
      // the handle but no controller, so nobody below would own the session
      // about to be built here. The same retirement as the open's own gate.
      if (_disposed) {
        unawaited(silencePlayer(handle));
        unawaited(kernel.release(handle.id));
        return;
      }
      _controller = HuyaVideoPlaybackController(
        api: ref.read(huyaVideoApiProvider),
        session: handle,
        detail: detail,
        progress: ArchiveProgress(),
        // The module's own volume: what huya's player starts on, not what
        // the room or the channel left behind.
        initialVolume: volume,
      );
      _bind(handle);
      // A playing mini window belongs to the video the viewer just left; a
      // new one here supersedes it (its close path checkpoints the old).
      FloatingVideoWindow.dismiss();
      setState(() {});
      _beginRouteOpen();
      await _controller!.open(widget.id, autoPlay: !_routeCovered && !_sleepStopped);
      if (!_disposed && _handle != null) await _settleRouteAutoplay(_handle!);
    } on Object catch (error) {
      // The detail's own failure has its words (controller.error); a start
      // that fails past it — the engine create, the first open — used to
      // leave only the generic word on the picture. Keep the exception's
      // own verdict.
      if (!_disposed) {
        setState(() {
          _startFailed = true;
          _startFailure = error;
        });
      }
    } finally {
      _starting = false;
    }
  }

  /// Subscribes the handle's streams the other players' pages keep: the
  /// transport the bar and the hide clock read, and the geometry the
  /// fullscreen and small-window drivers shape their surfaces from.
  void _bind(PlayerHandle handle) {
    unawaited(_transportSub?.cancel() ?? Future<void>.value());
    unawaited(_geometrySub?.cancel() ?? Future<void>.value());
    _transportSub = null;
    _geometrySub = null;
    _aspectRatio = 16 / 9;
    _transportSub = handle.playbackStream.listen(
      (state) {
        if (!mounted) return;
        // The position ticks keep coming while the video plays; only the
        // playing edge may restart the auto-hide clock — a tick-fed timer
        // would be reset every beat and the bar would never fold.
        final wasPlaying = _transport?.isPlaying ?? false;
        // The tick lands in the field either way. A rebuild is only wanted
        // where the beat can be seen — the bar's clock and slider while the
        // chrome is up, or the small window's own chrome — or where it is an
        // edge (the archive page's own rule). With the chrome down, a
        // playing page builds nothing a beat.
        final edge = playerTransportEdgeBetween(_transport, state);
        _transport = state;
        final chromeUp =
            (!_locked && (_controlsVisible || !state.isPlaying)) ||
            (_presentationNotifier.pipOwnsWindow() && ref.read(roomPresentationProvider) == PresentationMode.pip);
        if (edge || chromeUp) setState(() {});
        if (state.isPlaying && wasPlaying != state.isPlaying) _autoHide.schedule();
        if (state.isPlaying && _routeCovered) unawaited(_pauseForRoute(handle));
      },
      onError: (Object _) {
        // A dead transport stream would strand the chrome on its last state —
        // the bar and the clock stop moving with no word of why (the hongguo
        // player's wiring is this page's shape; the engine's errors that
        // matter arrive as adapter events, handled elsewhere).
      },
    );
    _geometrySub = handle.geometryController.state.listen(
      (state) {
        if (!mounted || !identical(_handle, handle)) return;
        final size = state.geometry.videoSize;
        if (size.width <= 0 || size.height <= 0) return;
        final ratio = size.width / size.height;
        if (!ratio.isFinite || (_aspectRatio - ratio).abs() < 0.01) return;
        setState(() => _aspectRatio = ratio);
        ref.read(fullscreenDriverProvider).onVideoSize(size.width, size.height);
        ref.read(pipDriverProvider).onVideoSize(size.width, size.height);
      },
      onError: (Object _) {
        // A geometry stream that dies would freeze the aspect ratio and the
        // fullscreen/PiP drivers at the last size they saw — the same silent
        // freeze the room page's own geometry subscription guards against.
      },
    );
  }

  void _retry() {
    ref.invalidate(huyaVideoDetailProvider(widget.id));
    unawaited(_start());
  }

  /// The end card's verb: plays the video from its start.
  Future<void> _restart() async {
    final controller = _controller;
    if (controller != null) await controller.seek(Duration.zero);
    await _handle?.play();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _backgroundGate?.handleLifecycle(state);
  }

  /// The page's hold on the app's sound: playing a replay hushes a live
  /// window or the music the viewer left running.
  void _holdSound() {
    unawaited(
      ref
          .read(audioArbiterProvider.notifier)
          .claim(
            AudioOwner(AudioOwnerKind.vod, huyaVideoProgressKey(widget.id)),
            () => Future<void>.value(_handle?.pause()),
          ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    // The keep-awake the surface build armed outlives the page otherwise:
    // no later path disables it, so a phone left on the video never dims.
    unawaited(_screenAwake.disable().catchError((Object _) {}));
    _autoHide.dispose();
    _routePauseGeneration++;
    _routeCovered = false;
    _routeCoverDepth = 0;
    _routeResumeWhenReady = false;
    _routeAutoplayRequested = false;
    _routePausedHandleId = null;
    _routePause = null;
    if (_route != null) _routeObserver?.unsubscribe(this);
    _route = null;
    _tipTimer?.cancel();

    _volumeHudTimer?.cancel();
    _keySeekTimer?.cancel();
    // A drag still resting when the page leaves: the resting value is what
    // the module should remember. Untouched sessions write nothing.
    _volumeSaveTimer?.cancel();
    final restingStream = _volumeTouched ? _handle?.playbackStream : null;
    if (restingStream != null) {
      unawaited(_moduleSettings.setVolume(restingStream.value.volume));
    }
    // The fire slot is one callback on the app-scope timer, and a page this
    // one replaced arms its own before this late dispose runs: only take
    // the slot down when it still holds this page's word.
    if (_sleepTimerNotifier.isOnFire(_onSleepFire)) {
      _sleepTimerNotifier.setOnFire(null);
    }
    scheduleMicrotask(() => _sleepTimerNotifier.start(null));
    // A page leaving while a mode owns the window takes the mode with it;
    // the release's silence keeps the video from speaking over the page the
    // viewer returned to.
    //
    // The video goes quiet before anything else runs, and every stop below
    // stands on its own: one step refusing must not take the steps that
    // actually kill the picture with it — a skipped silence is the leak the
    // viewer hears after the page is gone. The log line is the trace's first
    // word: an exit that still plays names here whether this page even held
    // a handle and whether its open was still in flight.
    final handle = _handle;
    final controller = _controller;
    final kernel = _kernel;
    appLog
        .forCategory('player')
        .info(
          'huya replay leaves',
          fields: {'video': widget.id, 'heldHandle': handle != null, 'opening': controller?.busy ?? false},
        );
    // 返回时悬浮播放，the video pages' share of the live room's rule: a
    // playing replay leaves into the in-app mini window instead of dying,
    // and this page's engine is torn down right behind the handoff. A
    // related pick's replacement is not this leave.
    if (!_suppressFloatOnExit && _floatOnExitReady()) unawaited(_floatOnExit());
    if (handle != null) {
      if (_presentationMode != PresentationMode.normal) {
        unawaited(_presentationNotifier.exit(handle.id));
      }
      unawaited(silencePlayer(handle));
    }
    var retirement = Future<void>.value();
    if (controller != null) {
      try {
        controller.dispose();
        retirement = controller.retirement;
      } on Object {
        // A save or a detach that cannot finish loses a resume point, not
        // the silence; the release below still runs.
      }
    }
    if (handle != null && kernel != null) {
      final release = kernel.release(handle.id).catchError((Object _) {});
      retirement = Future.wait<void>([retirement, release]).then((_) {});
    }
    unawaited(retirement);
    // The arbiter's table is bookkeeping, and its entry goes last: the
    // engine's silence above is the step a leaving page must never lose to
    // whatever a provider decides to refuse mid-dispose.
    _audioArbiter.release(AudioOwner(AudioOwnerKind.vod, huyaVideoProgressKey(widget.id)));
    unawaited(_transportSub?.cancel() ?? Future<void>.value());
    unawaited(_geometrySub?.cancel() ?? Future<void>.value());
    _routeObserver?.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    _backgroundGate?.dispose();
    _backgroundGate = null;
    super.dispose();
  }

  /// Shows [kind]'s answer over the picture for a moment.
  void _tip(PlayerGestureKind kind, String value, {String? note}) {
    // A caller's await can outlive the page (a seek's worst path is its
    // recovery, seconds long): the answer belongs to a living picture.
    if (!mounted) return;
    _tipTimer?.cancel();
    setState(() {
      _tipKind = kind;
      _tipValue = value;
      _tipNote = note;
    });
    _tipTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _tipKind = null);
    });
  }

  /// Shows an answer that lasts until the gesture lets go.
  void _holdTip(PlayerGestureKind kind, String value, {String? note}) {
    _tipTimer?.cancel();
    setState(() {
      _tipKind = kind;
      _tipValue = value;
      _tipNote = note;
    });
  }

  void _clearTip() {
    _tipTimer?.cancel();
    if (_tipKind != null) setState(() => _tipKind = null);
  }

  /// A related pick replaces the picture rather than stacking a second
  /// decoder over it. The replacement is not a leaving: the dispose-side
  /// float handoff stands down for it, or the old video would surface in
  /// a window for a beat until the next page's answer lands and dismisses
  /// it.
  bool _suppressFloatOnExit = false;

  void _openRelated(String id) {
    if (id.isEmpty || id == widget.id) return;
    _suppressFloatOnExit = true;
    context.pushReplacement('/huya/$id');
  }

  Future<void> _toggle() async {
    final controller = _controller;
    if (controller == null || !_playerReady) return;
    if (!(_transport?.isPlaying ?? false) && _sleepStopped) {
      _sleepStopped = false;
      if (mounted) setState(() {});
    }
    try {
      await controller.togglePlayPause();
    } on Object {
      // The most-pressed verb on the page rides `unawaited` from the
      // keyboard, the double-tap and the bar: an engine refusal (a handle
      // being released under the press) must answer through the transport's
      // own state, not as an unhandled zone error (the iptv play page's
      // `_retry` keeps the same net).
    }
  }

  Future<void> _step(int seconds) async {
    final controller = _controller;
    // The toggle's own gate: while a rendition switch or a seek recovery
    // holds the engine, a refused seek would still tip the target time and
    // read as landed — the keyboard's held arrow would repeat the lie.
    if (controller == null || !_playerReady) return;
    final target = controller.position + Duration(seconds: seconds);
    await controller.seek(target);
    _tip(
      seconds < 0 ? PlayerGestureKind.seekBack : PlayerGestureKind.seekForward,
      mediaDurationText(target.isNegative ? Duration.zero : target),
      note: seconds > 0 ? '+$seconds' : '$seconds',
    );
  }

  /// The keyboard's way through the seek: a held arrow keeps stepping.
  void _keySeek(int direction) {
    // The escalator serves discrete taps in a row; the OS repeats a held
    // key about thirty times a second, and letting every repeat climb the
    // step again compounds to 5*(1+2+…) — one hold would land at the
    // tail. Past the cap the held arrow scans at a steady minute a step.
    const cap = 12;
    final count = _keySeekSteps < cap ? _keySeekSteps + 1 : cap;
    _keySeekSteps = count;
    _keySeekTimer?.cancel();
    _keySeekTimer = Timer(const Duration(milliseconds: 400), () {
      _keySeekSteps = 0;
    });
    unawaited(_step(direction * 5 * count));
  }

  int _keySeekSteps = 0;
  Timer? _keySeekTimer;

  void _onDoubleTap(PlayerTapSide side) {
    switch (side) {
      case PlayerTapSide.left:
        unawaited(_step(-10));
      case PlayerTapSide.right:
        unawaited(_step(10));
      case PlayerTapSide.middle:
        unawaited(_toggle());
    }
  }

  /// A horizontal drag walks the part: a full sweep is the whole length.
  void _onScrub(double delta, double width) {
    final controller = _controller;
    if (controller == null || width <= 0) return;
    if (!_scrubbing) {
      _scrubbing = true;
      _scrubFrom = controller.position;
      _scrubShare = 0;
    }
    _scrubShare += delta / width;
    final target = _scrubFrom + controller.duration * _scrubShare;
    _holdTip(
      PlayerGestureKind.seek,
      mediaDurationText(target.isNegative ? Duration.zero : target),
      note: '${(_scrubShare * 100).round()}%',
    );
  }

  void _onScrubEnd(bool committed) {
    final controller = _controller;
    if (_scrubbing && committed && controller != null) {
      final target = _scrubFrom + controller.duration * _scrubShare;
      unawaited(controller.seek(target.isNegative ? Duration.zero : target));
    }
    _scrubbing = false;
    _clearTip();
  }

  /// A vertical drag on the picture owns the sound: a desktop has no display
  /// brightness to write on this half.
  void _onAdjustStart(double share) {
    _volumeFrom = _handle?.playbackStream.value.volume ?? 1;
  }

  void _onAdjust(double delta) {
    final handle = _handle;
    if (handle == null) return;
    final next = (_volumeFrom - delta / 240).clamp(0.0, 1.0);
    _volumeFrom = next;
    // The shared verb, not the raw handle: a drag on a muted picture also
    // unmutes it, and the resting value reaches the module's memory.
    _showVolumeHud(next);
    unawaited(_setVolume(next));
  }

  void _onWheel(double delta) {
    final handle = _handle;
    if (handle == null) return;
    // The wheel speaks the settings' step, not a private one — the same
    // dial the keyboard's nudge reads — and through the shared verb, so
    // mute lifts and the module remembers.
    final step = ref.read(playbackSettingsProvider).volumeWheelStepPercent / 100;
    final next = (handle.playbackStream.value.volume - delta.sign * step).clamp(0.0, 1.0);
    _showVolumeHud(next);
    unawaited(_setVolume(next));
  }

  /// Shows the shared volume chip at [value] until the gesture rests —
  /// the moment after the last step, the same chip and timing the room,
  /// the season and the hongguo players use.
  void _showVolumeHud(double value) {
    _volumeHudTimer?.cancel();
    setState(() => _volumeHud = value.clamp(0.0, 1.0));
    _volumeHudTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _volumeHud = null);
    });
  }

  /// A hold runs the picture faster until the finger lifts.
  void _onHold(bool down) {
    final handle = _handle;
    final controller = _controller;
    if (handle == null || controller == null) return;
    if (down) {
      // A rate the engine refuses (a rendition switch or a seek recovery in
      // flight) is no reason to fail the hold — the vod page's hold guards
      // the same writes, and this is the file's last bare one.
      unawaited(handle.setRate(3).catchError((Object _) {}));
      _holdTip(PlayerGestureKind.speed, playerRateLabel(3));
    } else {
      unawaited(handle.setRate(controller.rate).catchError((Object _) {}));
      _clearTip();
    }
  }

  /// One step along the bar's rate ladder, the keyboard's way through it.
  Future<void> _stepSpeed(int direction) async {
    final controller = _controller;
    if (controller == null) return;
    const choices = _speedChoices;
    var nearest = 0;
    for (var i = 1; i < choices.length; i++) {
      if ((choices[i] - controller.rate).abs() < (choices[nearest] - controller.rate).abs()) nearest = i;
    }
    final next = (nearest + (direction > 0 ? 1 : -1)).clamp(0, choices.length - 1);
    if (choices[next] == controller.rate) return;
    final rate = choices[next];
    _tip(PlayerGestureKind.speed, playerRateLabel(rate));
    await controller.setRate(rate);
  }

  void _openUploader(String uid) {
    if (uid.isEmpty) return;
    unawaited(context.push('/huya/u/$uid'));
  }

  /// The overlay bar's clock: a pointer awake or a paused video holds it, an
  /// idle one settles it after the station's own seconds, whose zero is 常显.
  void _wake() {
    // A hover landing after dispose says nothing to a dead state.
    if (!mounted) return;
    _autoHide.cancel();
    if (!_controlsVisible) setState(() => _controlsVisible = true);
    _autoHide.schedule();
  }

  void _toggleControls() {
    if (_controlsVisible) {
      _autoHide.cancel();
      setState(() => _controlsVisible = false);
    } else {
      _wake();
    }
  }

  /// The watching lock: taking it puts the panels away first, and locked the
  /// strip, the bar and the gestures stand down until the unlock pill says
  /// otherwise — the room's and the channel's own rule.
  void _toggleLock() {
    if (!_locked && _openPanel != null) setState(() => _openPanel = null);
    setState(() => _locked = !_locked);
    if (_locked) {
      _autoHide.cancel();
      return;
    }
    _wake();
  }

  /// Whether this display is the TV form factor: its chrome never hides on
  /// idle, the room's keepControls rule — the remote's focus walk is the
  /// only way through the bar, and a bar that folds under a focused button
  /// strands the walk.
  bool get _isTv => ref.read(adaptiveDeviceProvider).isTv;

  /// Holds the display awake exactly while the video plays and the
  /// preference allows it.
  void _syncScreenWake(bool hold) {
    if (hold == _screenHeld) return;
    _screenHeld = hold;
    unawaited((hold ? _screenAwake.enable() : _screenAwake.disable()).catchError((Object _) {}));
  }

  /// The sleep timer's end: the video pauses where it stands, said with the
  /// room's own toast.
  void _onSleepFire() {
    _sleepStopped = true;
    _backgroundPausedHandleId = null;
    _routePauseGeneration++;
    _routePausedHandleId = null;
    _routePause = null;
    _routeResumeWhenReady = false;
    _routeAutoplayRequested = false;
    unawaited(_handle?.pause().catchError((Object _) {}) ?? Future<void>.value());
    if (mounted) showDsToast(context: context, title: context.t.player.sleepDone);
  }

  /// Keeps the frame the video is showing in the viewer's screenshot folder,
  /// and says how it went — a capture that fails silently reads as a dead
  /// button.
  Future<void> _screenshot() async {
    final handle = _handle;
    if (handle == null) return;
    final file = await capturePlayerFrame(handle, ref.read(appPathsProvider).screenshots, prefix: 'pure_live_huya');
    if (!mounted) return;
    final t = context.t;
    showDsToast(
      context: context,
      title: file == null ? t.player.screenshotFailed : t.player.screenshotSaved(name: file.uri.pathSegments.last),
      status: file == null ? DsStatus.danger : DsStatus.success,
    );
  }

  /// The rendition playing now, sent to a TV on the local network — the same
  /// dialog the other video pages open, over the address and the station's
  /// page headers.
  Future<void> _cast() async {
    final target = _controller?.castTarget;
    if (target == null) return;
    await showCastUriDialog(context, url: target.url, title: _controller?.video.title, headers: target.headers);
  }

  Future<void> _toggleFullscreen() async {
    final handle = _handle;
    if (handle == null) return;
    await ref.read(roomPresentationProvider.notifier).toggleFullscreen(handle.id);
  }

  Future<void> _toggleWindowFullscreen() async {
    final handle = _handle;
    if (handle == null) return;
    await ref.read(roomPresentationProvider.notifier).toggleWindowFullscreen(handle.id);
  }

  Future<void> _togglePip() async {
    final handle = _handle;
    if (handle == null) return;
    final accepted = await ref.read(roomPresentationProvider.notifier).togglePip(handle.id);
    if (accepted || !mounted) return;
    showDsToast(context: context, title: context.t.common.pipUnavailable);
  }

  /// Whether the 小窗 verb may show: the handle carries a source to hand
  /// over, no window-owning mode stands, and no mini window is up yet.
  bool get _miniWindowReady {
    // The 小窗 overlay belongs to the primary window: its root navigator
    // is the only one registered as the app's, so a secondary's handoff
    // would land its picture on the primary's overlay. Secondary windows
    // keep their own picture instead.
    if (!ref.read(isPrimaryWindowProvider)) return false;
    final handle = _handle;
    return handle != null &&
        handle.source != null &&
        _presentationMode == PresentationMode.normal &&
        !FloatingVideoWindow.isShowing;
  }

  /// Hands the video to the floating mini window and leaves: the window
  /// opens its own handle from this one's source, resuming where it stopped,
  /// while the page pops back; the expand button re-opens this route, and
  /// the walk's own progress store resumes there.
  Future<void> _enterMiniWindow() async {
    final handle = _handle;
    final source = handle?.source;
    final detail = ref.read(huyaVideoDetailProvider(widget.id)).value;
    if (handle == null || source == null || detail == null) return;
    _wake();
    final backend = ref.read(playerKernelBackendProvider).id;
    final videoId = detail.video.id;
    final ok = await FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: detail.video.title,
        cover: detail.video.cover,
        module: AppModule.huya,
        resume: handle.position,
        // The length the page resolved, so the window's progress line reads
        // against the video's own end (the vod handoff's field).
        duration: _controller?.duration ?? Duration.zero,
        rate: handle.rate,
        muted: handle.muted,
        volume: handle.volume,
        open: (kernel) => kernel.create(
          source: source,
          config: PlayerConfig(name: 'floating-video', playbackRate: handle.rate, muted: handle.muted),
          preferredBackend: backend,
        ),
        onClose: (position, {required reopen, duration = Duration.zero, completed = false}) {
          // The page is gone by then, so the walk's own store takes the
          // position the same way the controller would have.
          unawaited(ArchiveProgress().save(huyaVideoProgressKey(videoId), position));
          if (reopen) {
            final root = rootNavigatorKey.currentContext;
            if (root != null && root.mounted) {
              unawaited(root.push('/huya/${Uri.encodeComponent(widget.id)}'));
            }
          }
        },
      ),
    );
    if (!ok || !mounted || _disposed) return;
    // The window now carries the sound: this page goes quiet before it pops.
    unawaited(silencePlayer(handle));
    if (mounted && context.mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  /// Whether leaving right now hands the picture to the mini window: the
  /// switch on, this the primary window, a playing replay at normal
  /// presentation, and no window showing yet. Every field here is cached —
  /// dispose cannot read `ref`.
  bool _floatOnExitReady() {
    return _floatWindowOn &&
        _primaryWindow &&
        !FloatingVideoWindow.isShowing &&
        _handle != null &&
        _handle!.source != null &&
        _presentationMode == PresentationMode.normal &&
        (_transport?.isPlaying ?? false);
  }

  /// The dispose-side handoff: the same trade [_enterMiniWindow] makes — the
  /// window opens its own handle from this one's source, resuming where the
  /// viewer stopped — without the pop, because the leave is the thing
  /// already happening. The scalars are read before the teardown below
  /// moves them; the window's own handle comes from this one's source.
  Future<void> _floatOnExit() async {
    final handle = _handle;
    final source = handle?.source;
    final detail = _controller?.detail;
    if (handle == null || source == null || detail == null) return;
    final videoId = detail.video.id;
    final route = '/huya/${Uri.encodeComponent(widget.id)}';
    final ok = await FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: detail.video.title,
        cover: detail.video.cover,
        module: AppModule.huya,
        resume: handle.position,
        // The length the page resolved, so the window's progress line reads
        // against the video's own end (the vod handoff's field).
        duration: _controller?.duration ?? Duration.zero,
        rate: handle.rate,
        muted: handle.muted,
        volume: handle.volume,
        open: (kernel) => kernel.create(
          source: source,
          config: PlayerConfig(name: 'floating-video', playbackRate: handle.rate, muted: handle.muted),
          preferredBackend: _kernelBackendId,
        ),
        onClose: (position, {required reopen, duration = Duration.zero, completed = false}) {
          unawaited(ArchiveProgress().save(huyaVideoProgressKey(videoId), position));
          if (reopen) {
            final root = rootNavigatorKey.currentContext;
            if (root != null && root.mounted) unawaited(root.push(route));
          }
        },
      ),
    );
    if (!ok) return;
    unawaited(silencePlayer(handle));
  }

  /// Escape's way through the page: an open picker over the picture folds
  /// first, and only with none standing does the chord leave the page — the
  /// shared panels' own rule that the nearest layer answers first.
  void _escape() {
    if (_openPanel != null) {
      setState(() => _openPanel = null);
      _autoHide.schedule();
      return;
    }
    _leave();
  }

  /// The system's back key takes [_escape]: the nearest layer answers
  /// first, held the way the channel page holds its stage. The route never
  /// pops behind the ladder's back, or a pop of its own would take the
  /// picker and the window mode down with the page.
  void _onSystemBack(bool didPop, Object? result) {
    if (didPop) return;
    _escape();
  }

  void _leave() {
    // The fullscreen drawer is a layer over the picture: back folds it
    // before it folds the mode it stands in.
    if (_railOverlayOpen) {
      setState(() => _railOverlayOpen = false);
      return;
    }
    final handle = _handle;
    // Any window mode folds back into the page first — the dispose gate's
    // own `!= normal`, not `modeOwnsWindow`: on a phone that last answers
    // false for the system's PiP, so back would pop the page and the
    // dispose right behind it would kill the window and the engine under
    // it. First back folds the picture in, second leaves (the hongguo
    // page's rule, one ladder on every replay page).
    if (handle != null && ref.read(roomPresentationProvider) != PresentationMode.normal) {
      unawaited(ref.read(roomPresentationProvider.notifier).exit(handle.id));
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      // A cold start at this route has nothing to pop: the leave still has
      // to land somewhere (the room page's own fallback).
      context.go(RouteNames.popular);
    }
  }

  TrayPlaybackSnapshot? _traySnapshot(WidgetRef ref) {
    final handle = _handle;
    final controller = _controller;
    if (!_playerReady || _startFailed || controller?.error != null || handle == null || controller == null) return null;
    final title = controller.video.title;
    if (title.isEmpty) return null;
    return TrayPlaybackSnapshot(
      title: title,
      playing: _transport?.isPlaying ?? false,
      muted: _effectivelyMuted,
      actions: {
        TrayPlaybackAction.togglePlay,
        TrayPlaybackAction.rewind,
        TrayPlaybackAction.forward,
        TrayPlaybackAction.mute,
        if (handle.canCaptureScreenshot) TrayPlaybackAction.screenshot,
        TrayPlaybackAction.close,
      },
    );
  }

  Future<void> _executeTrayAction(TrayPlaybackAction action) async {
    if (!mounted) return;
    switch (action) {
      case TrayPlaybackAction.show:
        // The one window verb on this chain without an inner net of its
        // own: a refusal must die here, not reach the tray registry as an
        // unhandled zone error (the page's other engine verbs carry the
        // same shape).
        await ref.read(appWindowContextProvider).host.show().catchError((Object _) {});
      case TrayPlaybackAction.togglePlay:
        await _toggle();
      case TrayPlaybackAction.rewind:
        await _step(-10);
      case TrayPlaybackAction.forward:
        await _step(10);
      case TrayPlaybackAction.mute:
        await _toggleMute();
      case TrayPlaybackAction.screenshot:
        await _screenshot();
      case TrayPlaybackAction.close:
        _leave();
      case TrayPlaybackAction.previous:
      case TrayPlaybackAction.next:
      case TrayPlaybackAction.previousPart:
      case TrayPlaybackAction.nextPart:
      case TrayPlaybackAction.previousEpisode:
      case TrayPlaybackAction.nextEpisode:
      case TrayPlaybackAction.openQueue:
      case TrayPlaybackAction.openGuide:
      case TrayPlaybackAction.openChat:
      case TrayPlaybackAction.startRecording:
      case TrayPlaybackAction.stopRecording:
        break;
    }
  }

  /// Every tree this page stands in — the page, the sideways window and
  /// the owned fullscreen — answers the system's back from its root.
  Widget _withTrayPlayback(Widget child) => TrayPlaybackBinding(
    sessionId: huyaVideoProgressKey(widget.id),
    module: AppModule.huya,
    snapshot: _traySnapshot,
    execute: _trayExecutor,
    child: PopScope(canPop: false, onPopInvokedWithResult: _onSystemBack, child: child),
  );

  /// The page's own mute, merged with the app's global mute. Unmuting here
  /// clears a global mute rather than silently doing nothing.
  Future<void> _toggleMute() async {
    final handle = _handle;
    if (handle == null) return;
    final next = !_effectivelyMuted;
    if (!next && _globalMute) {
      _globalMute = false;
      unawaited(ref.read(playbackSettingsProvider.notifier).setGlobalMute(value: false));
    }
    setState(() => _muted = next);
    await handle.setMute(muted: _effectivelyMuted).catchError((Object _) {});
  }

  Future<void> _applyGlobalMute() async {
    final handle = _handle;
    if (handle == null) return;
    await handle.setMute(muted: _effectivelyMuted).catchError((Object _) {});
  }

  Future<void> _setVolume(double value) async {
    final handle = _handle;
    if (handle == null) return;
    if (_muted) setState(() => _muted = false);
    _volumeTouched = true;
    // Every caller runs this unawaited; a refused write must not reach the
    // zone, the way the mute write beside it already stands guarded.
    await handle.setVolume(value).catchError((Object _) {});
    await handle.setMute(muted: _effectivelyMuted).catchError((Object _) {});
    // The module remembers it — but a drag repaints every frame, so the
    // store gets the resting value, not each beat of the gesture.
    _volumeSaveTimer?.cancel();
    _volumeSaveTimer = Timer(const Duration(milliseconds: 500), () {
      unawaited(ref.read(modulePlaybackSettingsProvider(PlayerModule.huya).notifier).setVolume(value));
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(playbackSettingsProvider.select((settings) => settings.globalMute), (previous, next) {
      if (previous == next) return;
      if (mounted) setState(() => _globalMute = next);
      unawaited(_applyGlobalMute());
    });
    final detail = ref.watch(huyaVideoDetailProvider(widget.id));
    final failed = _startFailed || (detail.hasError && _controller == null);
    final video = detail.value?.video;
    // The dock's slab is read after every frame it stands in the flow: the
    // reserve a windowed picture keeps under itself follows the slab's real
    // height, not the estimate.
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureDockSlab());
    // The fullscreen's orientation policy: the first time the room goes
    // system-fullscreen, the device turns with the picture's own shape.
    ref.listen<PresentationMode>(roomPresentationProvider, (previous, next) {
      if (next != PresentationMode.fullscreen || previous == PresentationMode.fullscreen) return;
      applyFullscreenOrientation(_screenOrientation, aspectRatio: _aspectRatio);
    });
    // The column's drawer is the fullscreen shapes' alone: leaving them by
    // any hand — the dock's button, a key, the system's own back — folds it,
    // so the next fullscreen opens on the bare picture.
    ref.listen(roomPresentationProvider, (previous, next) {
      if (!_railOverlayOpen || !mounted) return;
      if (next == PresentationMode.fullscreen || next == PresentationMode.windowFullscreen) return;
      setState(() => _railOverlayOpen = false);
    });
    // A download that finishes while the viewer watches: the queue lives on
    // without a page, so the arrival is said here.
    ref.listen(huyaDownloadsProvider, (previous, next) {
      final before = huyaDownloadOf(previous ?? const [], widget.id);
      final after = huyaDownloadOf(next, widget.id);
      final wasActive = before?.phase == HuyaDownloadPhase.running || before?.phase == HuyaDownloadPhase.queued;
      if (wasActive && after?.phase == HuyaDownloadPhase.done) {
        showDsToast(
          context: context,
          title: context.t.player.downloadDone(name: after!.fileName),
          status: DsStatus.success,
        );
      }
    });
    final presentation = ref.watch(roomPresentationProvider);
    final presentationController = ref.read(roomPresentationProvider.notifier);
    final colors = DsTheme.colorsOf(context);
    // Only a mode that owns the app's window replaces this page's layout; a
    // phone's picture-in-picture window floats over it.
    final immersive = presentationController.modeOwnsWindow(presentation);
    // 矮窗（高 <480）横屏沉浸：满铺画面加覆盖条，页面内容退场——判定
    // 是窗口的形状，与平台无关（与直播间同一台排版机）。
    final device = ref.watch(adaptiveDeviceProvider);
    final playbackLayout = PlaybackLayout.fromFacts(
      facts: AdaptiveLayoutScope.of(context),
      device: device,
      mediaAspectRatio: _aspectRatio,
    );
    final landscapeImmersive = playbackLayout.landscapeImmersive;
    final tv = device.isTv;
    final volumeStep = ref.watch(playbackSettingsProvider.select((settings) => settings.volumeWheelStepPercent)) / 100;
    void nudgeVolume(double delta) {
      final handle = _handle;
      if (handle == null) return;
      _wake();
      final next = (handle.volume + delta).clamp(0.0, 1.0);
      _showVolumeHud(next);
      unawaited(_setVolume(next));
    }

    // The keyboard map sits above the layout branches, so the sideways small
    // window keeps it too — the vod page's rule. The watch lock stands it
    // down with the gestures, only the way out of the page staying: a lock
    // a keyboard could still drive would not be one (the room's rule).
    final locked = _locked;
    final bindings = <ShortcutActivator, VoidCallback>{
      // A remote cannot tap the picture to raise the bar, so its transport
      // keys wake the chrome they drive.
      if (!locked)
        const SingleActivator(LogicalKeyboardKey.space): () {
          _wake();
          unawaited(_toggle());
        },
      if (!locked)
        const SingleActivator(LogicalKeyboardKey.keyF): () {
          _wake();
          unawaited(_toggleFullscreen());
        },
      // The window variant of the same verb, on the desktop's own chord.
      if (!locked)
        const SingleActivator(LogicalKeyboardKey.f11): () {
          _wake();
          unawaited(_toggleWindowFullscreen());
        },
      // The open picker is the nearest layer: the chord folds it, and only
      // with none standing does it leave the page (the shared panels' own
      // escape rule).
      const SingleActivator(LogicalKeyboardKey.escape): _escape,
      // While the bar is down a TV's arrows and OK have nothing to move
      // through, so they raise it; while it is up they stay with focus.
      if (tv && !locked && !_controlsVisible) ...{
        const SingleActivator(LogicalKeyboardKey.arrowUp): _wake,
        const SingleActivator(LogicalKeyboardKey.arrowDown): _wake,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): _wake,
        const SingleActivator(LogicalKeyboardKey.arrowRight): _wake,
        const SingleActivator(LogicalKeyboardKey.select): _wake,
      },
      if (!tv && !locked) const SingleActivator(LogicalKeyboardKey.arrowUp): () => nudgeVolume(volumeStep),
      if (!tv && !locked) const SingleActivator(LogicalKeyboardKey.arrowDown): () => nudgeVolume(-volumeStep),
      // A held arrow keeps stepping, and each step in a row is bigger.
      if (!tv && !locked)
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
          _wake();
          _keySeek(-1);
        },
      if (!tv && !locked)
        const SingleActivator(LogicalKeyboardKey.arrowRight): () {
          _wake();
          _keySeek(1);
        },
      if (!tv && !locked)
        const SingleActivator(LogicalKeyboardKey.comma): () {
          _wake();
          unawaited(_stepSpeed(-1));
        },
      if (!tv && !locked)
        const SingleActivator(LogicalKeyboardKey.period): () {
          _wake();
          unawaited(_stepSpeed(1));
        },
      if (!tv && !locked)
        const SingleActivator(LogicalKeyboardKey.keyM): () {
          _wake();
          unawaited(_toggleMute());
        },
      // The cheat sheet's own key: the sheet and this table read the same
      // vod table, so every row the sheet shows is a key above — and the
      // key that opened it closes it again.
      if (!tv)
        for (final activator in playerShortcutsHelpActivators())
          activator: () => unawaited(showPlayerShortcutsHelp(context, tv: tv, windowFullscreen: _desktop)),
    };

    // The door's sheet shows this page's own build of the column: on every
    // shape that reaches it only through the door — the narrow and middle
    // windows, handheld or desktop — every rebuild makes a fresh panel (its
    // reads are the page's), and, while the sheet stands, hands it to the
    // sheet's host after the frame.
    final railSheetStage =
        detail.value != null &&
        !immersive &&
        PlaybackLayout.fromFacts(
              facts: AdaptiveLayoutScope.of(context),
              device: ref.watch(adaptiveDeviceProvider),
              containerSize: MediaQuery.sizeOf(context),
              mediaAspectRatio: _aspectRatio,
            ).containerClass !=
            PlaybackWindowClass.wide;
    if (railSheetStage) {
      final panel = _huyaRailPanel(context, detail.value, t);
      _railPanel = panel;
      if (_railSheetOpen) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _railSheetHostKey.currentState?.show(panel));
      }
    }
    if (immersive) {
      // The owned window keeps the keyboard its page had — one table for
      // both layouts, the way the vod and hongguo pages carry theirs: a
      // fullscreen that answered only Escape would read as broken. Escape
      // backs out of the mode it sits in (the small window back to the
      // page, fullscreen back to the layout); the tier and the body
      // SafeArea wrap it the way every other layout here is wrapped.
      //
      // The window fullscreen keeps the window's own strip: a dark caption
      // band above the picture — the drag band, the way back and the
      // window's buttons — the room's and the video page's band carried
      // over; a shape that owns the window must still offer the window's
      // buttons.
      final presentationNow = ref.watch(roomPresentationProvider);
      final caption =
          presentationNow == PresentationMode.windowFullscreen &&
              !(presentationNow == PresentationMode.pip && _presentationNotifier.pipOwnsWindow())
          ? _windowFullscreenCaption(context, title: video?.title.trim() ?? '')
          : null;
      // The system fullscreen fills the display edge to edge — the picture
      // under the notch and the gesture bar, the live room's own fullscreen
      // — and the chrome keeps the safe area by itself: the strip's band,
      // the edge column, the dock. Every other owned shape sits inside a
      // window the system already framed (the window fullscreen under its
      // caption, the small window), where there is nothing to keep.
      final safe = presentationNow == PresentationMode.fullscreen ? MediaQuery.paddingOf(context) : EdgeInsets.zero;
      // The column's seat, by the window's own shape: the surface is the
      // window without its caption and its safe area, the picture as tall as
      // its frame at that width, the dock as tall as its ladder.
      final viewport = MediaQuery.sizeOf(context);
      final surfaceWidth = viewport.width - safe.horizontal;
      final surfaceHeight = viewport.height - safe.vertical - (caption == null ? 0 : _kWindowFullscreenCaptionHeight);
      final seat = playerRailDrawerSeat(
        width: surfaceWidth,
        height: surfaceHeight,
        pictureHeight: viewport.width / _aspectRatio,
        dock: _huyaDockLadder(context, fullscreenShape: true).$1,
      );
      final overlay = _huyaRailOverlay(context, detail.value, safe, seat);
      final surface = _surface(
        context,
        detail.value,
        immersive: true,
        insets: EdgeInsetsDirectional.only(top: safe.top, start: safe.left, end: safe.right, bottom: safe.bottom),
        overlay: overlay,
        // Only the side card takes width from the chrome beside it; a card
        // spanning the window sits under the bars instead.
        overlayInset: overlay == null || seat.form != PlayerRailDrawerForm.side
            ? 0
            : playerRailDrawerWidth(surfaceWidth),
        railSeat: overlay == null ? null : seat,
      );
      return _withTrayPlayback(
        PlayerBarTier(
          tv: tv,
          child: CallbackShortcuts(
            bindings: bindings,
            child: Scaffold(
              backgroundColor: colors.canvas,
              body: Focus(
                autofocus: true,
                child: caption == null
                    ? surface
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          caption,
                          Expanded(child: surface),
                        ],
                      ),
              ),
            ),
          ),
        ),
      );
    }

    if (landscapeImmersive) {
      // The sideways window takes the stage alone: the picture fills it, the
      // strip's verbs stay over it, and the back square leads out of the
      // page — the header and the information column stepped out with the
      // chrome. It fills its window edge to edge, the live room's cinema
      // landscape: the picture under the notch's side, the chrome keeping
      // the safe area by itself.
      final media = MediaQuery.paddingOf(context);
      return _withTrayPlayback(
        PlayerBarTier(
          tv: tv,
          child: CallbackShortcuts(
            bindings: bindings,
            child: Scaffold(
              backgroundColor: colors.canvas,
              // The stage fills the sideways window edge to edge — the room's
              // own landscape-immersive reading, not a rounded card floating
              // in it (the video page's same fills).
              body: Focus(
                autofocus: true,
                child: _surface(
                  context,
                  detail.value,
                  immersive: false,
                  fills: true,
                  insets: EdgeInsetsDirectional.only(
                    top: media.top,
                    start: media.left,
                    end: media.right,
                    bottom: media.bottom,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return _withTrayPlayback(
      // The window strip above everything — the room window's own frame:
      // drag band, caption, theme switch and the window's buttons in one
      // full-width line (the video page's own arrangement). The owned
      // fullscreen branches above keep their own bands instead.
      WindowChromeFrame(
        title: detail.value?.video.title,
        child: PlayerBarTier(
          tv: tv,
          child: CallbackShortcuts(
            bindings: bindings,
            child: Scaffold(
              body: SafeArea(
                bottom: false,
                child: failed && _controller == null && video == null
                    ? // The start's own verdict stands in when the detail
                      // itself never failed (the alert over the picture keeps
                      // the same rule).
                      _Failure(error: detail.error ?? _startFailure, onRetry: _retry)
                    : _page(context, detail.value),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(BuildContext context, HuyaVideoDetail? detail) {
    final size = MediaQuery.sizeOf(context);
    final layout = PlaybackLayout.fromFacts(
      facts: AdaptiveLayoutScope.of(context),
      device: ref.watch(adaptiveDeviceProvider),
      containerSize: size,
      mediaAspectRatio: _aspectRatio,
    );
    return _pageAtWidth(context, detail, size.width, layout);
  }

  Widget _pageAtWidth(BuildContext context, HuyaVideoDetail? detail, double width, PlaybackLayout layout) {
    final t = context.t;
    final wide = layout.containerClass == PlaybackWindowClass.wide;
    // A phone or a tablet held upright floats its dock above the gesture
    // bar; a desktop window keeps the dock in its flow at the foot.
    final portraitStage =
        layout.windowClass == PlaybackWindowClass.compact && ref.watch(adaptiveDeviceProvider).isHandheld;
    if (!wide) {
      // The head is the room top bar, pinned above the picture at every
      // windowed width; locked, it stands down with the dock (the room's
      // rule) and stays mounted — the unlock square is the way back to it.
      final headKept = Visibility(
        visible: !_locked,
        maintainState: true,
        child: _huyaTopBar(context, detail, wide: false, panelUp: false),
      );
      // The room narrow window's one reading, at every windowed width below
      // the column's: the stage bar, the picture filling every pixel below
      // it, the dock in its flow at the foot (a handheld held upright floats
      // it above the gesture bar), and the information — the related shelf,
      // the video's own words, the download — one sheet behind the door at
      // the picture's edge. No strip of floor doors and no document under
      // the picture: the sheet carries them all under its own tabs, the way
      // the room's chat panel does.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          headKept,
          Expanded(
            child: _surface(
              context,
              detail,
              immersive: false,
              fillsHeight: true,
              ambient: true,
              portrait: portraitStage,
              railDoor: true,
              insets: portraitStage
                  ? EdgeInsetsDirectional.only(bottom: MediaQuery.paddingOf(context).bottom)
                  : EdgeInsetsDirectional.zero,
            ),
          ),
        ],
      );
    }
    // The wide page is the room's theater, the vod page's own shape: the bar
    // and the picture in the left column, the information column beside them
    // on the seam the room's chat drags on, remembering its width and closing
    // into a door the bar reopens.
    final columnWidth = ref.watch(huyaVideoColumnWidthProvider);
    final columnMax = (width - kHuyaStageFloor).clamp(kHuyaVideoColumnMin, kHuyaVideoColumnMax);
    final railWidth = columnWidth.clamp(kHuyaVideoColumnMin, columnMax);
    final tv = PlayerBarTier.tvOf(context);
    final colors = DsTheme.colorsOf(context);
    // The column is the page's own panel: the wide window, the fullscreen
    // drawer and the portrait sheet all draw the same one.
    final column = _huyaRailPanel(context, detail, t);
    // The panel standing or folded, the skeleton is the room's one theater:
    // the bar and the pinned picture keep their slots — the view's GlobalKey
    // is never re-adopted across a viewport — and the toggle only grows and
    // folds the row's tail.
    final panelUp = _columnOpen;
    final stage = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Locked, the bar stands down with the dock (the room's rule),
          // mounted: the unlock square is the way back to it.
          Visibility(
            visible: !_locked,
            maintainState: true,
            child: _huyaTopBar(context, detail, wide: true, panelUp: panelUp),
          ),
          Expanded(child: _surface(context, detail, immersive: false, fillsHeight: true)),
        ],
      ),
    );
    final body = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        stage,
        if (panelUp) ...[
          ChatSplitter(
            width: railWidth,
            minWidth: kHuyaVideoColumnMin,
            maxWidth: columnMax,
            onResize: ref.read(huyaVideoColumnWidthProvider.notifier).preview,
            onResizeEnd: (value) => unawaited(ref.read(huyaVideoColumnWidthProvider.notifier).set(value)),
            onReset: () => unawaited(ref.read(huyaVideoColumnWidthProvider.notifier).set(kHuyaVideoColumnDefault)),
            // The seam drags the whole information column — the tabs and
            // their floors with it — so it carries the column's own name.
            label: t.huya.infoColumn,
            keyboard: !tv,
          ),
          SizedBox(
            width: railWidth,
            // The room chat column's dressing: the panel wears the page's
            // own surface behind a start hairline, its edge the one seam
            // against the stage's ground.
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                border: BorderDirectional(start: BorderSide(color: colors.border)),
              ),
              child: column,
            ),
          ),
        ],
      ],
    );
    // The stage's ground carries the pinned picture and — standing — the
    // panel edge to edge: no outer inset, the panel's hairline the one seam.
    return ColoredBox(color: OnVideoColors.ground, child: body);
  }

  /// The bar above the picture — the room topbar carried to the station's
  /// video: the way back, the video's name over its plays, and the page's
  /// verbs in one row at every windowed width (the room keeps one bar for
  /// the page; the window's caption lives in the frame above). The verbs
  /// follow the room's own order — the download where the broadcast keeps
  /// its recording, then the picture's destinations and the more door — and
  /// the column's switch stands only where a column is (the wide layout).
  Widget _huyaTopBar(BuildContext context, HuyaVideoDetail? detail, {required bool wide, required bool panelUp}) {
    final t = context.t;
    final video = detail?.video;
    final kept = video != null && ref.watch(huyaFavouritesProvider).any((entry) => entry.id == video.id);
    final pipAvailable = _handle != null && ref.read(roomPresentationProvider.notifier).pipAvailable();
    // The room info band's identity carried to the replay: the maker's face
    // beside the name over its maker-and-day line, the follow verb at the
    // words' end — the seats the room band keeps for its anchor. The
    // information column's head keeps its own follow, the way the room's
    // column does.
    final uploader = (video?.uploaderName ?? '').trim();
    final published = video?.publishedAt;
    final identityLine = switch ((uploader, published)) {
      (final name, final day?) when name.isNotEmpty => '$name · ${mediaDateText(day)}',
      (final name, _) when name.isNotEmpty => name,
      _ => null,
    };
    return PlayerStageTopBar(
      title: video?.title ?? t.common.moduleHuya,
      onBack: () {
        _wake();
        // A cold start at this route has nothing to pop (the room page's
        // own rule): the back still has to leave.
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          context.go(RouteNames.popular);
        }
      },
      // The room topbar's own height: the dock's measure, so the chrome
      // above the picture and the dock below it read as one pair.
      height: _huyaDockLadder(context, fullscreenShape: false).$1,
      avatarName: uploader.isEmpty ? null : uploader,
      avatarUrl: video?.uploaderAvatar ?? '',
      subtitle: identityLine,
      // The block's door: the station keeps no details panel, so the words
      // and the face both open the maker's page.
      onIdentity: video == null ? null : () => _openUploader(video.uploaderId),
      onAvatar: video == null ? null : () => _openUploader(video.uploaderId),
      follow: _bandFollowPill(context, detail, t),
      actions: [
        // The shelf's verb rides the band on every shape — windowed and
        // fullscreen alike — so where a viewer may keep a video never
        // depends on how the picture stands.
        if (video != null)
          PlayerStageTopBarAction(
            icon: DsIcons.heart,
            label: kept ? t.huya.savedVideo : t.huya.saveVideo,
            selected: kept,
            onPressed: () => unawaited(_toggleFavourite(video)),
          ),
        if (video != null)
          PlayerStageTopBarAction(
            icon: DsIcons.download,
            label: t.player.download,
            onPressed: () => unawaited(_startDownload(video)),
          ),
        if (_controller?.castTarget != null)
          PlayerStageTopBarAction(
            icon: DsIcons.cast,
            label: t.player.cast,
            onPressed: () {
              _wake();
              unawaited(_cast());
            },
          ),
        if (pipAvailable)
          PlayerStageTopBarAction(
            icon: DsIcons.pictureInPicture,
            label: t.player.pipOn,
            onPressed: () {
              _wake();
              unawaited(_togglePip());
            },
          ),
        if (_miniWindowReady && ref.watch(playbackSettingsProvider.select((settings) => settings.floatWindow)))
          PlayerStageTopBarAction(
            icon: DsIcons.appWindow,
            label: t.common.miniWindow,
            onPressed: () {
              _wake();
              unawaited(_enterMiniWindow());
            },
          ),
        if (wide)
          PlayerStageTopBarAction(
            icon: panelUp ? DsIcons.panelRightClose : DsIcons.panelRightOpen,
            label: panelUp ? t.common.previewCollapseList : t.common.previewExpandList,
            selected: panelUp,
            onPressed: () => setState(() => _columnOpen = !_columnOpen),
          ),
        PlayerStageTopBarAction(
          icon: DsIcons.ellipsis,
          label: t.common.more,
          onPressed: () {
            _wake();
            unawaited(
              showPlayerMoreContainer(
                context,
                content: (context, {required labeled}) => _HuyaMoreContent(
                  video: video,
                  onDownload: switch (detail?.video) {
                    final video? => () => unawaited(_startDownload(video)),
                    _ => null,
                  },
                  locked: _locked,
                  onToggleLock: _toggleLock,
                  onScreenshot: (_handle?.canCaptureScreenshot ?? false)
                      ? () {
                          _wake();
                          unawaited(_screenshot());
                        }
                      : null,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  /// The rail head's follow verb — the room chat header's own button: the
  /// accent-filled ask with the heart-plus, the outlined state with the
  /// filled heart once kept. It writes the station's local follow list, the
  /// list the uploader page and the band's pill write to.
  Widget _railFollowButton(HuyaVideo video, Translations t) {
    // The state's own context under a local name: the failure toast reads
    // its mounted check off a local, the lint's own rule.
    final context = this.context;
    final theme = DsTheme.of(context);
    final uid = video.uploaderId;
    final followed = ref.watch(huyaFollowedUploadersProvider).contains(uid);
    return DsButton(
      variant: followed ? DsButtonVariant.secondary : DsButtonVariant.primary,
      size: DsSize.sm,
      leading: DsIcon(followed ? DsIcons.heart : DsIcons.heartPlus, size: theme.sizes.iconSm),
      onPressed: () => unawaited(
        ref.read(huyaFollowedUploadersProvider.notifier).toggle(uid).catchError((Object _) {
          if (context.mounted) {
            showDsToast(context: context, title: t.favorites.followFailed, status: DsStatus.danger);
          }
        }),
      ),
      child: Text(followed ? t.room.unfollow : t.room.follow),
    );
  }

  /// The information column — the room chat column's own shape, carried to
  /// the station's video: the identity header over a hairline with the
  /// follow at its end, then the tabs and their floors — what the station
  /// puts beside the video, what it is about, and its own download. One
  /// panel with three homes: beside the picture on a wide window, over a
  /// fullscreen picture as its drawer, and over a portrait stage as its
  /// sheet. [onClose] is the fullscreen drawer's own fold, riding the tab
  /// bar's end.
  Widget _huyaRailPanel(BuildContext context, HuyaVideoDetail? detail, Translations t, {VoidCallback? onClose}) {
    final related = ref.watch(huyaRelatedProvider(widget.id));
    final video = detail?.video;
    final bottom = MediaQuery.paddingOf(context).bottom;
    // The page's own verb the information block carries.
    final onDownload = video == null ? null : () => unawaited(_startDownload(video));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The head — the room chat header's own shape, the replay pages'
        // shared one: the maker's face beside the video's name over its
        // where-line, the follow at the row's end; the block and the face
        // both open the maker's page (the station keeps no details panel).
        // The drawer under the fullscreen band leaves the verb to the band,
        // the room's fullscreen chat drawer's own rule.
        if (video != null)
          PlayerRailHead(
            title: video.title,
            avatarName: video.uploaderName.isEmpty ? null : video.uploaderName,
            avatarUrl: video.uploaderAvatar,
            subtitle: [
              if (video.uploaderName.isNotEmpty) video.uploaderName,
              if (video.playCount > 0) '${AudienceFormat.format(video.playCount)} ${t.huya.views}',
              if (video.publishedAt case final at?) mediaDateText(at),
            ].join(' · '),
            onOpen: video.uploaderId.isEmpty ? null : () => _openUploader(video.uploaderId),
            onAvatar: video.uploaderId.isEmpty ? null : () => _openUploader(video.uploaderId),
            follow: onClose != null || video.uploaderId.isEmpty ? null : _railFollowButton(video, t),
          ),
        // The tab row stands bare under the head, the room chat panel's own
        // seat: no margin of its own — the bar's padding is the first label's
        // inset — so the labels, the floors' rows and the head's words share
        // one left edge. Where the column stands as an overlay of its own —
        // the fullscreen drawer — its fold rides the row's end.
        Row(
          spacing: DsSpace.s4,
          children: [
            Expanded(
              child: DsTabs<_HuyaRailTab>(
                value: _railTab,
                style: kPlayerRailTabsStyle,
                onChanged: (tab) => setState(() => _railTab = tab),
                tabs: [
                  DsTab(value: _HuyaRailTab.related, label: Text(t.huya.related)),
                  DsTab(value: _HuyaRailTab.brief, label: Text(t.room.introduction)),
                  DsTab(value: _HuyaRailTab.downloads, label: Text(t.player.download)),
                ],
              ),
            ),
            if (onClose != null)
              DsTooltip(
                message: t.common.close,
                excludeFromSemantics: true,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  icon: const DsIcon(DsIcons.panelRightClose, size: 16),
                  semanticLabel: t.common.close,
                  onPressed: onClose,
                ),
              ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(top: DsSpace.s8),
            child: switch (_railTab) {
              // The tab bar says 相关 already; the list keeps its rows
              // without naming itself twice.
              _HuyaRailTab.related => SingleChildScrollView(
                padding: EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s24 + bottom),
                child: _Related(
                  videos: related.value ?? const <HuyaVideo>[],
                  onOpen: _openRelated,
                  loading: related.isLoading,
                  compact: true,
                  failed: related.hasError,
                  onRetry: () => ref.invalidate(huyaRelatedProvider(widget.id)),
                  showHeader: false,
                ),
              ),
              _HuyaRailTab.brief => SingleChildScrollView(
                padding: EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s12, DsSpace.s12, DsSpace.s24 + bottom),
                child: _Info(
                  part: _InfoPart.body,
                  video: video,
                  detail: detail,
                  onUploader: _openUploader,
                  onDownload: onDownload,
                ),
              ),
              _HuyaRailTab.downloads => _downloadsFloor(context),
            },
          ),
        ),
      ],
    );
  }

  /// The column as the portrait stage's sheet — the live room's portrait
  /// chat sheet: the same panel the wide window shows, resting at the
  /// compact detent and flicking up to the whole.
  /// The panel is this page's own build's — its verbs and its provider reads
  /// belong to the page — so the page builds it on every rebuild the
  /// portrait stage is on (see [build]) and hands each fresh one to the
  /// sheet's host: the sheet stays live the way the column beside the picture
  /// does.
  final GlobalKey<PlayerRailSheetHostState> _railSheetHostKey = GlobalKey(debugLabel: 'huya-rail-sheet');

  /// Whether the portrait sheet stands.
  bool _railSheetOpen = false;

  /// The panel the last build made, for the sheet's first frame.
  Widget? _railPanel;

  Future<void> _openRailSheet(BuildContext context, HuyaVideoDetail detail) async {
    _wake();
    final panel = _railPanel;
    if (panel == null) return;
    setState(() => _railSheetOpen = true);
    try {
      await showPlayerRailSheet(
        context,
        title: context.t.huya.infoColumn,
        routeSettings: const RouteSettings(name: '/huya/rail-sheet'),
        child: PlayerRailSheetHost(key: _railSheetHostKey, child: panel),
      );
    } finally {
      if (mounted) setState(() => _railSheetOpen = false);
    }
  }

  /// The column over a fullscreen picture — the live room's fullscreen chat
  /// drawer carried to the station's video: the panel the wide window shows,
  /// seated by the window's shape ([PlayerRailDrawer.at]): at the picture's
  /// end edge on a wide window, under the picture on a tall small one, over
  /// it on a short one; between the strip's band and the dock's where it
  /// stands at the edge, its fold on its own tab bar. The card is the app's
  /// themed surface over the picture's own black, the way the room's drawer is.
  Widget? _huyaRailOverlay(
    BuildContext context,
    HuyaVideoDetail? detail,
    EdgeInsets insets,
    PlayerRailDrawerSeat seat,
  ) {
    if (detail == null || !_railOverlayOpen) return null;
    return PlayerRailDrawer.at(
      seat: seat,
      insets: insets,
      dock: _huyaDockLadder(context, fullscreenShape: true).$1,
      child: _huyaRailPanel(context, detail, context.t, onClose: () => setState(() => _railOverlayOpen = false)),
    );
  }

  /// The floor doors under the top bar at the narrow width — the vod page's
  /// own strip carried over: the names of the video's panel, one quiet row
  /// on the canvas, each opening its floor over the picture as a panel.
  /// The column's download floor — the vod rail's recording tab carried
  /// over: the video's own task in the queue, its state said beside the
  /// name, and the hand offering the next move — a download to start, a
  /// pause under way, a resume where the bytes stopped, a retry where they
  /// failed. Opening files stays with the download manager; this floor only
  /// moves the task.
  Widget _downloadsFloor(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final item = huyaDownloadOf(ref.watch(huyaDownloadsProvider), widget.id);
    final video = ref.read(huyaVideoDetailProvider(widget.id)).value?.video;
    final muted = theme.typography.caption.copyWith(color: colors.textMuted);
    final state = switch (item?.phase) {
      HuyaDownloadPhase.running =>
        item?.progress == null
            ? t.settings.downloadPercentUnknown
            : t.settings.downloadPercent(percent: '${((item!.progress ?? 0) * 100).round()}'),
      HuyaDownloadPhase.queued => t.settings.downloadPercentUnknown,
      HuyaDownloadPhase.paused => t.settings.downloadStatusPaused,
      HuyaDownloadPhase.done => t.settings.downloadStatusDone,
      HuyaDownloadPhase.failed => t.settings.downloadStatusFailed,
      null => null,
    };
    final busy = item?.phase == HuyaDownloadPhase.running || item?.phase == HuyaDownloadPhase.queued;
    final queue = ref.read(huyaDownloadsProvider.notifier);
    if (item == null && video == null) {
      // Nothing to act on yet — the video itself not read: the queue's own
      // empty word, rather than a row with no name and no hand.
      return Center(
        child: DsEmptyState(icon: const DsIcon(DsIcons.download), title: Text(t.settings.downloadQueueEmpty)),
      );
    }
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s24),
      children: [
        SizedBox(
          height: 44,
          child: Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: Text(
                  video?.title ?? item?.title ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.copyWith(color: colors.text),
                ),
              ),
              if (state != null)
                Text(
                  state,
                  style: theme.typography.numeric(
                    muted.copyWith(color: busy ? colors.accentText : null, fontWeight: busy ? FontWeight.w600 : null),
                  ),
                ),
              if (item?.phase == HuyaDownloadPhase.running || item?.phase == HuyaDownloadPhase.queued)
                DsButton.icon(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  semanticLabel: t.player.downloadPause,
                  icon: const DsIcon(DsIcons.pause, size: 16),
                  onPressed: () => unawaited(queue.pause(widget.id)),
                )
              else if (item?.phase == HuyaDownloadPhase.paused)
                DsButton.icon(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  semanticLabel: t.settings.downloadResume,
                  icon: const DsIcon(DsIcons.play, size: 16),
                  onPressed: () => unawaited(queue.resume(widget.id)),
                )
              else if (video != null && item?.phase != HuyaDownloadPhase.done)
                DsButton.icon(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  semanticLabel: item?.phase == HuyaDownloadPhase.failed ? t.common.retry : t.player.download,
                  icon: DsIcon(
                    item?.phase == HuyaDownloadPhase.failed ? DsIcons.refreshCw : DsIcons.download,
                    size: 16,
                  ),
                  onPressed: () => unawaited(_startDownload(video)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// The picture and its chrome: the video the handle carries, the gestures
  /// it answers, the stream's figures, and the strip and bar that ride it on
  /// the auto-hide clock. In the owned modes the chrome answers the mode: a
  /// fullscreen's leading pill is the way out, and the desktop's small window
  /// wears the shared chrome alone in place of the strip and the bar.
  Widget _surface(
    BuildContext context,
    HuyaVideoDetail? detail, {
    required bool immersive,
    bool fills = false,
    bool fillsHeight = false,
    EdgeInsetsDirectional insets = EdgeInsetsDirectional.zero,
    Widget? overlay,
    double overlayInset = 0,
    PlayerRailDrawerSeat? railSeat,
    bool portrait = false,
    bool railDoor = false,
    bool ambient = false,
  }) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final controller = _controller;
    final handle = _handle;
    final playing = _transport?.isPlaying ?? false;
    _syncScreenWake(playing && ref.watch(keepScreenOnProvider));
    // The dock's two placements, the room's own: a windowed page keeps it in
    // the flow under the picture — always on, the picture never under it —
    // and the shapes that fill their window float it over the picture with
    // the shade, settling away on an idle. Locked, nothing rides the
    // picture: the unlock square on the right edge is the whole chrome, the
    // room's own rule — and the room the dock held goes back to the picture.
    // A phone held upright ([portrait]) is the room's portrait stage: its
    // dock floats and settles the way a fullscreen one's does, though the
    // page around it is still its window's.
    final inFlow = !immersive && !fills && !portrait;
    _dockInFlow = inFlow;
    final reserve = _dockReserve(inFlow: inFlow, context: context);
    // The room under the picture layer where the column stacks under the
    // picture on a tall small window: the picture, and everything drawn on
    // it, keep to the band above the card, where elsewhere the picture takes
    // the whole surface and the dock floats over its foot.
    final seated = railSeat;
    final underRail = seated != null && seated.form == PlayerRailDrawerForm.stacked ? seated.height - seated.band : 0.0;
    final stage = reserve + underRail;
    final showBar = inFlow ? !_locked : (!_locked && (_controlsVisible || !playing));
    // The edge cluster's own rule, the room's: a phone's picture carries no
    // capture and lock at its edge (they live in the more container), and a
    // locked phone keeps the unlock — nothing else is left to press.
    // The portrait stage is the exception the room makes too: its edge
    // carries the door into the column, the capture and the lock.
    final edgeOnSurface = portrait || !ref.watch(adaptiveDeviceProvider).isPhone || _locked;
    // The desktop's small window wears the shared chrome alone: no strip, no
    // edge column and no bar of catalogues — the way back, the title, the
    // close, the transport, the sound and the pin — the picture keeping its
    // gestures, its figures and its errors.
    final smallWindow =
        immersive &&
        ref.watch(roomPresentationProvider) == PresentationMode.pip &&
        _presentationNotifier.pipOwnsWindow();
    // The page's own chrome — the strip, the edge column, the bar and the
    // panels that hang off it — rides the clock wherever the small window's
    // shared chrome does not stand in for it.
    final ownChrome = showBar && !smallWindow;
    // The room's pointer rule: over a playing picture whose chrome has
    // settled away, the pointer hides itself with the chrome, and a move
    // brings both back. The lock keeps its pointer — the square is the only
    // way out — and so does the small window, whose chrome is the pointer's.
    final chromeSettled = !_locked && !_controlsVisible && playing && !smallWindow;
    // The picture's own fit, read once: the portrait stage's art stands
    // behind a frame fitted whole, and steps aside for any other fit.
    final fit = ref.watch(playbackSettingsProvider).fit;
    return ClipRRect(
      // An owned mode or a stage that fills its box takes the whole of it:
      // corners belong to the page's card arrangement, not to a picture the
      // window already frames.
      borderRadius: BorderRadius.circular(immersive || fills || fillsHeight ? 0 : theme.radii.overlay),
      child: ColoredBox(
        color: OnVideoColors.ground,
        child: MouseRegion(
          onHover: (_) => _wake(),
          onExit: (_) => _autoHide.schedule(),
          // The pointer goes with the chrome it hid (the room's rule); the
          // lock and the small window keep theirs.
          cursor: chromeSettled ? SystemMouseCursors.none : MouseCursor.defer,
          child: ListenableBuilder(
            listenable: controller ?? _idle,
            builder: (context, _) {
              final failed = _startFailed || controller?.error != null;
              final ready = _playerReady;
              return Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: OnVideoColors.ground),
                  // The picture keeps the dock's room under itself where the
                  // dock sits in the flow (the room's own dockReserve); the
                  // layer is positioned the same way at every reserve, so the
                  // global-keyed view is never re-parented when it changes.
                  Positioned.fill(
                    bottom: stage,
                    // The picture fills the box the settings' 画面比例 names —
                    // the same stored choice every other player of the app
                    // reads; a default here would silently answer it.
                    child: handle == null
                        ? const SizedBox.expand()
                        : (ambient
                              // A stage taller than its frame's own shape: a frame fitted whole
                              // leaves the stage bare, and it sits over the cover's colours
                              // instead of bare black — the room's rule — the view sized to the
                              // frame's own shape so the engine paints no bars over the art. One
                              // tree whichever way it draws, so the view is never re-parented.
                              ? PlayerAmbientPicture(
                                  player: handle,
                                  art: detail == null || fit != PlaybackFit.contain ? '' : detail.video.cover,
                                  child: MediaPlayerView(key: _playerKey, handle: handle, fit: fit.boxFit),
                                )
                              : MediaPlayerView(key: _playerKey, handle: handle, fit: fit.boxFit)),
                  ),
                  Positioned.fill(
                    child: PlayerPictureGestures(
                      enabled: ready && !_locked,
                      onTap: _toggleControls,
                      onDoubleTap: _onDoubleTap,
                      onScrub: _onScrub,
                      onScrubEnd: _onScrubEnd,
                      onAdjustStart: _onAdjustStart,
                      onAdjust: _onAdjust,
                      onWheel: _onWheel,
                      onHold: _onHold,
                      child: const SizedBox.expand(),
                    ),
                  ),
                  // The figure rides the picture's middle, the room's own
                  // place for it: the side edges belong to the bars' buttons.
                  if (_volumeHud case final value?)
                    Positioned.fill(
                      bottom: stage + insets.bottom,
                      child: Center(child: PlayerVolumeHud(value: value)),
                    ),
                  if (_tipKind case final kind?)
                    Positioned.fill(
                      bottom: stage + insets.bottom,
                      child: PlayerGestureTip(kind: kind, value: _tipValue, note: _tipNote),
                    ),
                  if (!ready && !failed)
                    Positioned.fill(
                      bottom: stage + insets.bottom,
                      child: PlayerStageScene(
                        title: t.huya.opening,
                        busy: true,
                        dim: PlayerStageDim.cover,
                        coverArt: detail?.video.cover ?? '',
                      ),
                    )
                  else if (failed)
                    Positioned.fill(
                      bottom: stage + insets.bottom,
                      child: PlayerStageScene(
                        title: t.room.replayFailed,
                        // The start's own exception speaks when the detail
                        // never failed: a bare "replay failed" with no
                        // reason reads as the page not knowing.
                        reason: controller?.error == null && _startFailure == null
                            ? null
                            : vodFailureText(controller?.error ?? _startFailure),
                        dim: PlayerStageDim.heavy,
                        autofocusFirstAction: true,
                        actions: [
                          PlayerStageAction(
                            label: t.common.retry,
                            onPressed: () {
                              final current = controller;
                              if (current != null) {
                                _beginRouteOpen();
                                unawaited(
                                  current.open(widget.id, autoPlay: !_routeCovered && !_sleepStopped).then((_) async {
                                    if (!_disposed && _handle != null) await _settleRouteAutoplay(_handle!);
                                  }),
                                );
                              } else {
                                _retry();
                              }
                            },
                          ),
                          PlayerStageAction(label: t.common.back, onPressed: _leave),
                        ],
                      ),
                    )
                  else if (_transport?.isBuffering == true)
                    Positioned.fill(
                      bottom: stage + insets.bottom,
                      child: PlayerStageScene(title: t.room.buffering, busy: true),
                    )
                  else if (_transport?.isCompleted == true)
                    Positioned.fill(
                      bottom: stage + insets.bottom,
                      child: PlayerStageScene(
                        title: t.room.replayEnded,
                        dim: PlayerStageDim.heavy,
                        autofocusFirstAction: true,
                        actions: [
                          PlayerStageAction(label: t.player.play, onPressed: () => unawaited(_restart())),
                          PlayerStageAction(label: t.common.back, onPressed: _leave),
                        ],
                      ),
                    ),
                  // The page's own layer — the information column drawn
                  // over the picture, the room's fullscreen chat drawer's own
                  // seat — sits under the bars and their panels, so a
                  // catalogue opened from the dock stays above it and keeps
                  // its pointer.
                  ?overlay,
                  // The strip stands only on the shapes that fill their box —
                  // the fullscreen shapes and the short landscape stage: the
                  // room's windowed layouts draw nothing at the picture's top
                  // (the bar above the picture carries the way back, the name
                  // and the verbs), so a windowed page here does the same.
                  // A column taking the window over owns the surface's top:
                  // the strip's verbs are behind the card, and the card's
                  // own fold is the way back to them.
                  if (ownChrome && !inFlow && railSeat?.form != PlayerRailDrawerForm.takeover)
                    PositionedDirectional(
                      top: 0,
                      start: 0,
                      end: 0,
                      child: PlayerChromeReveal(
                        shift: -12,
                        child: _strip(
                          context,
                          detail,
                          immersive: immersive,
                          insets: insets,
                          overlayInset: overlayInset,
                        ),
                      ),
                    ),
                  // The picture's right edge is the room column's shape: the
                  // frame's copy floats at the middle of the edge, the lock
                  // under it — the live room's own capture-and-lock cluster,
                  // in its own squares, centred on the picture alone above a
                  // dock in the flow. Locked, the unlock square is the only
                  // thing drawn, whatever the page does next; the download
                  // lives in the more container now. The small window has no
                  // column, and a phone keeps its pair in the more container
                  // — but a locked picture is never left without its unlock:
                  // locked, the square stands whatever the bar does, on the
                  // phone too.
                  if ((ownChrome || _locked) &&
                      edgeOnSurface &&
                      (_locked || railSeat?.form != PlayerRailDrawerForm.takeover))
                    PlayerEdgeActions(
                      locked: _locked,
                      onToggleLock: _toggleLock,
                      bottomInset: stage,
                      // The edge keeps the safe area's own side and the width
                      // of a drawer standing at it, the room's reading.
                      endInset: insets.end + overlayInset + DsSpace.s8,
                      // The windowed shapes' door into the column — the room's
                      // chat door's own seat at the top of the cluster: every
                      // shape that holds no column of its own.
                      door: railDoor && detail != null
                          ? PlayerOverlaySquareButton(
                              icon: DsIcons.panelBottomOpen,
                              label: t.huya.infoColumnShow,
                              onPressed: () => unawaited(_openRailSheet(context, detail)),
                            )
                          : null,
                      onScreenshot: (_handle?.canCaptureScreenshot ?? false)
                          ? () {
                              _wake();
                              unawaited(_screenshot());
                            }
                          : null,
                    ),
                  // The small window's chrome: the band that moves the window —
                  // the top 44 px, under the chrome, a double press on it handing
                  // the page back — and the shared chrome over the picture, riding
                  // the same clock as the page's own bar.
                  if (smallWindow)
                    PlayerSmallWindowSurface(
                      visible: showBar,
                      playing: playing,
                      title: detail?.video.title ?? '',
                      // The video's own face beside the name, and its frame's
                      // copy at the picture's edge — the live room's small
                      // window's own two.
                      cover: detail?.video.cover ?? '',
                      onScreenshot: (_handle?.canCaptureScreenshot ?? false)
                          ? () {
                              _wake();
                              unawaited(_screenshot());
                            }
                          : null,
                      onRestore: () {
                        _wake();
                        unawaited(_togglePip());
                      },
                      onClose: () {
                        _wake();
                        unawaited(_handle?.pause().catchError((Object _) {}));
                        final close = ref.read(roomLeaveProvider);
                        if (close != null) {
                          unawaited(close());
                          return;
                        }
                        // The page's own window cannot close itself: the
                        // video stops and the small window hands the page
                        // back.
                        _leave();
                      },
                      onWake: _wake,
                      // The top bar is opaque: hand its drags to the window
                      // move the picture already starts, so grabbing the
                      // title moves the window too.
                      onDragStart: () {
                        final window = ref.read(windowsPipWindowProvider);
                        if (window != null) unawaited(window.startDragging());
                      },
                      onTogglePlay: _controller == null || !ready
                          ? null
                          : () {
                              _wake();
                              unawaited(_toggle());
                            },
                      muted: _effectivelyMuted,
                      onToggleMute: _handle == null
                          ? null
                          : () {
                              _wake();
                              unawaited(_toggleMute());
                            },
                      volume: _handle?.volume,
                      onVolume: (value) {
                        _wake();
                        unawaited(_setVolume(value));
                      },
                      // The drag-out-of-a-mute unmute lands while muted,
                      // so the toggle is the unmute (the shell only calls it
                      // then).
                      onUnmute: () {
                        _wake();
                        unawaited(_toggleMute());
                      },
                      progress: !ready || controller == null
                          ? null
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              spacing: DsSpace.s4,
                              children: [
                                ?_downloadPill(),
                                _seekLine(
                                  controller,
                                  position: _transport?.position ?? Duration.zero,
                                  total: controller.duration > Duration.zero ? controller.duration : Duration.zero,
                                ),
                              ],
                            ),
                      pinned: ref.watch(playbackSettingsProvider.select((settings) => settings.windowsPipAlwaysOnTop)),
                      onTogglePin: () {
                        final next = !ref.read(playbackSettingsProvider).windowsPipAlwaysOnTop;
                        unawaited(ref.read(playbackSettingsProvider.notifier).setWindowsPipAlwaysOnTop(value: next));
                        // A refused pin is the window backend's event to
                        // report, not the toggle's (the pause verb's net above
                        // is the rule) — the setting is already committed
                        // either way (the vod player's own toggle keeps the
                        // same net).
                        unawaited(
                          ref.read(desktopWindowHostProvider).setAlwaysOnTop(value: next).catchError((Object _) {}),
                        );
                      },
                    ),
                  if (ownChrome)
                    PositionedDirectional(
                      bottom: insets.bottom,
                      start: 0,
                      end: 0,
                      // Resting on the bar keeps it; leaving it settles the
                      // bar the way an idle pointer does.
                      child: PlayerChromeReveal(
                        shift: 12,
                        child: MouseRegion(
                          onEnter: (_) => _autoHide.cancel(),
                          onExit: (_) => _autoHide.schedule(),
                          child: _bar(context, overlay: !inFlow, slabKey: _dockSlabKey),
                        ),
                      ),
                    )
                  // The bar away, the picture keeps one line at its bottom
                  // edge: how far the video played, and the strip that brings
                  // the bar back under the pointer — the video page's own
                  // idle line, the replay being a video, not a live stream.
                  // Locked, the line stands down too, the unlock pill being
                  // the whole chrome; the small window draws none.
                  else if (!smallWindow && playing && handle != null && !_locked)
                    PositionedDirectional(
                      bottom: insets.bottom,
                      start: 0,
                      end: 0,
                      child: PlayerIdleProgress(
                        position: _transport?.position,
                        duration: _transport?.duration,
                        onWake: _wake,
                      ),
                    ),
                  // The bar's pickers hang their cards over the picture: a
                  // tap anywhere else closes whichever one stands.
                  if (ownChrome && _openPanel != null)
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _openPanel = null),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  if (ownChrome && _openPanel == 'quality' && controller != null)
                    Positioned.fill(
                      child: PlayerPanelHost(
                        anchorKey: _qualityAnchor,
                        barKey: _barAnchor,
                        width: kPlayerPanelChoiceWidth,
                        child: MouseRegion(
                          onEnter: (_) => _autoHide.cancel(),
                          onExit: (_) => _autoHide.schedule(),
                          child: PlayerOverlayPanel(
                            title: t.player.quality,
                            children: [
                              for (final quality in controller.qualities)
                                PlayerPanelOption(
                                  label: quality.label,
                                  selected: quality.id == controller.qualityId,
                                  onPressed: () {
                                    setState(() => _openPanel = null);
                                    unawaited(controller.selectQuality(quality.id));
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (ownChrome && _openPanel == 'speed' && controller != null)
                    Positioned.fill(
                      child: PlayerPanelHost(
                        anchorKey: _speedAnchor,
                        barKey: _barAnchor,
                        width: kPlayerPanelSpeedWidth,
                        // Hung on the button rather than the bar's top: the
                        // seek row sits above the transport row, and the
                        // card reads as the speed button's own menu.
                        hugTrigger: true,
                        child: MouseRegion(
                          onEnter: (_) => _autoHide.cancel(),
                          onExit: (_) => _autoHide.schedule(),
                          child: PlayerOverlayPanel(
                            title: t.player.speed,
                            children: [
                              for (final rate in _speedChoices)
                                PlayerPanelOption(
                                  label: playerRateLabel(rate),
                                  selected: rate == controller.rate,
                                  onPressed: () {
                                    setState(() => _openPanel = null);
                                    unawaited(controller.setRate(rate));
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  // The related list's own panel: the bar's list chip hangs
                  // it over the picture, and a pick replaces the picture —
                  // the page's rail and this panel read one provider.
                  if (ownChrome && _openPanel == 'list')
                    Positioned.fill(
                      child: PlayerPanelHost(
                        anchorKey: _listAnchor,
                        barKey: _barAnchor,
                        width: 260,
                        child: MouseRegion(
                          onEnter: (_) => _autoHide.cancel(),
                          onExit: (_) => _autoHide.schedule(),
                          child: Builder(
                            builder: (context) {
                              final related = ref.watch(huyaRelatedProvider(widget.id));
                              final videos = related.value ?? const <HuyaVideo>[];
                              return PlayerOverlayPanel(
                                title: t.huya.related,
                                children: [
                                  if (related.isLoading && videos.isEmpty)
                                    const Padding(
                                      padding: EdgeInsetsDirectional.symmetric(
                                        horizontal: DsSpace.s12,
                                        vertical: DsSpace.s20,
                                      ),
                                      child: Center(child: DsSpinner()),
                                    )
                                  else if (related.hasError)
                                    Padding(
                                      padding: const EdgeInsetsDirectional.symmetric(
                                        horizontal: DsSpace.s8,
                                        vertical: DsSpace.s12,
                                      ),
                                      child: DsEmptyState(
                                        icon: const DsIcon(DsIcons.cloudOff),
                                        title: Text(t.common.loadFailed),
                                        actions: [
                                          DsButton(
                                            variant: DsButtonVariant.ghost,
                                            size: DsSize.sm,
                                            onPressed: () => ref.invalidate(huyaRelatedProvider(widget.id)),
                                            child: Text(t.common.retry),
                                          ),
                                        ],
                                      ),
                                    )
                                  else if (videos.isEmpty)
                                    Padding(
                                      padding: const EdgeInsetsDirectional.symmetric(
                                        horizontal: DsSpace.s12,
                                        vertical: DsSpace.s6,
                                      ),
                                      child: Text(
                                        t.huya.relatedEmpty,
                                        style: DsTheme.of(context).typography.caption
                                            .copyWith(color: OnVideoColors.inkSubtle),
                                      ),
                                    )
                                  else
                                    for (final video in videos)
                                      PlayerPanelOption(
                                        label: video.title,
                                        detail: video.duration > Duration.zero
                                            ? mediaDurationText(video.duration)
                                            : null,
                                        selected: video.id == widget.id,
                                        onPressed: () {
                                          setState(() => _openPanel = null);
                                          _openRelated(video.id);
                                        },
                                      ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Keeps the video on the device's shelf, or drops it — the B 站 page's
  /// own heart on this station — and says which happened. A shelf that
  /// refused the write says that instead.
  Future<void> _toggleFavourite(HuyaVideo video) async {
    final t = context.t;
    try {
      final added = await ref.read(huyaFavouritesProvider.notifier).toggle(video);
      if (!mounted) return;
      showDsToast(context: context, title: added ? t.huya.saveAdded : t.huya.saveRemoved, status: DsStatus.success);
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: t.huya.saveFailed, status: DsStatus.danger);
    }
  }

  /// Hands the video to the app's download queue — the rendition being
  /// watched is the one the task asks for, and the queue resolves its own
  /// fresh address when the task's turn comes, so a stale one never sticks.
  Future<void> _startDownload(HuyaVideo video) async {
    final t = context.t;
    final result = await ref
        .read(huyaDownloadsProvider.notifier)
        .download(videoId: widget.id, title: video.title, qualityId: _controller?.qualityId ?? '', cover: video.cover);
    if (!mounted) return;
    switch (result.outcome) {
      case HuyaDownloadEnqueue.queued:
        showDsToast(context: context, title: t.settings.downloadQueuedNotice, status: DsStatus.success);
      case HuyaDownloadEnqueue.duplicate:
        // The word says which kind of duplicate: a file already on the
        // disk is not "in the queue", and the husk question (a done task
        // whose file left) reads through the same look.
        final phase = huyaDownloadOf(ref.read(huyaDownloadsProvider), widget.id)?.phase;
        showDsToast(
          context: context,
          title: switch (phase) {
            HuyaDownloadPhase.done => t.settings.downloadDuplicateDone,
            HuyaDownloadPhase.running ||
            HuyaDownloadPhase.queued ||
            HuyaDownloadPhase.paused => t.settings.downloadDuplicateRunning,
            _ => t.player.downloadDuplicate,
          },
        );
      case HuyaDownloadEnqueue.failed:
        // The sentence, not the raw diagnostic line — the queue's stable
        // codes read as themselves (the pane's mapper knows them; the shared
        // fallback alone would print `NO_DOWNLOAD_QUALITY` verbatim).
        showDsToast(
          context: context,
          title: t.settings.downloadStatusFailed,
          description: huyaDownloadError(t, result.error),
          status: DsStatus.danger,
        );
      case HuyaDownloadEnqueue.unsupported:
        showDsToast(context: context, title: t.room.replayDownloadUnsupported, status: DsStatus.danger);
    }
  }

  /// The queue's own word on this video, riding the picture above the bar:
  /// the moving bytes and their pause, the paused task and its resume, the
  /// failed one and its retry. A finished file says nothing — the arrival
  /// toast already did.
  Widget? _downloadPill() {
    final task = huyaDownloadOf(ref.watch(huyaDownloadsProvider), widget.id);
    if (task == null || task.phase == HuyaDownloadPhase.done) return null;
    final t = context.t;
    Widget caption;
    PlayerBarButton trailing;
    switch (task.phase) {
      case HuyaDownloadPhase.queued || HuyaDownloadPhase.running:
        caption = Text(
          switch (task.progress) {
            final progress? => t.settings.downloadPercent(percent: '${(progress * 100).round()}'),
            null => t.settings.downloadPercentUnknown,
          },
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DsTheme.of(context).typography.small.copyWith(color: OnVideoColors.foreground),
        );
        trailing = PlayerBarButton(
          icon: DsIcons.pause,
          label: t.player.downloadPause,
          onPressed: () => unawaited(ref.read(huyaDownloadsProvider.notifier).pause(widget.id)),
        );
      case HuyaDownloadPhase.paused:
        caption = Text(
          t.settings.downloadStatusPaused,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DsTheme.of(context).typography.small.copyWith(color: OnVideoColors.foreground),
        );
        trailing = PlayerBarButton(
          icon: DsIcons.play,
          label: t.settings.downloadResume,
          onPressed: () => unawaited(ref.read(huyaDownloadsProvider.notifier).resume(widget.id)),
        );
      case HuyaDownloadPhase.failed:
        caption = Text(
          t.settings.downloadStatusFailed,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DsTheme.of(context).typography.small.copyWith(color: OnVideoColors.foreground),
        );
        trailing = PlayerBarButton(
          // The verb the pressed pill does — the queue's own failed row
          // names it the same way; the past tense is the stats sheet's word.
          icon: DsIcons.rotateCcw,
          label: t.common.retry,
          onPressed: () => unawaited(ref.read(huyaDownloadsProvider.notifier).resume(widget.id)),
        );
      case HuyaDownloadPhase.done:
        return null;
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: DsSpace.s12, end: DsSpace.s12, bottom: DsSpace.s4),
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: PlayerGlassPill(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s4, DsSpace.s4, DsSpace.s4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s8,
              children: [
                if (task.phase == HuyaDownloadPhase.running || task.phase == HuyaDownloadPhase.queued)
                  const DsSpinner(style: DsSpinnerStyle(size: 14)),
                Flexible(child: caption),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The window fullscreen's own caption, the room's band carried over: a
  /// dark drag strip above the picture — the way back, the video's own name
  /// and the window's minimize / maximize / close — so a shape that owns
  /// the window still offers the window's buttons where the app's own
  /// chrome stands down, and still says what is playing.
  Widget _windowFullscreenCaption(BuildContext context, {required String title}) {
    final t = context.t;
    const ink = OnVideoColors.foreground;
    return ColoredBox(
      color: OnVideoColors.ground,
      child: SizedBox(
        height: _kWindowFullscreenCaptionHeight,
        child: WindowDragArea(
          child: Row(
            children: [
              WindowCaptionButton(
                semanticLabel: t.common.back,
                icon: DsIcons.arrowLeft,
                size: 40,
                ink: ink,
                onPressed: () {
                  _wake();
                  _leave();
                },
              ),
              if (title.isNotEmpty)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: DsSpace.s4, end: DsSpace.s12),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: ink,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
                )
              else
                const Expanded(child: SizedBox.expand()),
              const WindowCaptionControls(height: 40, ink: ink),
              const SizedBox(width: DsSpace.s4),
            ],
          ),
        ),
      ),
    );
  }

  /// The strip over the picture on the fullscreen shapes — the page's own
  /// header bar carried over the picture: the same solid band the windowed
  /// stage pins above it, so the fullscreen shapes read the page's chrome as
  /// the windowed one does instead of floating chips on the picture. The
  /// window fullscreen's caption band above owns the way back there. The
  /// identity and its follow verb keep the band's own seats, and the verbs
  /// are the page's one order — the column's door first (it opens the drawer
  /// at the picture's end edge), then where the picture goes, and the more
  /// door last.
  Widget _strip(
    BuildContext context,
    HuyaVideoDetail? detail, {
    required bool immersive,
    EdgeInsetsDirectional insets = EdgeInsetsDirectional.zero,
    double overlayInset = 0,
  }) {
    final t = context.t;
    final presentation = ref.watch(roomPresentationProvider);
    final pipAvailable = _handle != null && ref.read(roomPresentationProvider.notifier).pipAvailable();
    // The fullscreen shapes are the ones the column cannot stand beside:
    // there its door rides the band's own row, the live room's chat door's
    // seat, and opens the column as a drawer at the picture's end edge.
    final railDoor = immersive && detail != null && presentation != PresentationMode.pip;
    final railOpen = railDoor && _railOverlayOpen;
    // The identity, the windowed band's own reading: the maker's face beside
    // the name over its maker-and-day line, the follow verb at its end.
    final video = detail?.video;
    final kept = video != null && ref.watch(huyaFavouritesProvider).any((entry) => entry.id == video.id);
    final uploader = (video?.uploaderName ?? '').trim();
    final identityLine = switch ((uploader, video?.publishedAt)) {
      (final name, final day?) when name.isNotEmpty => '$name · ${mediaDateText(day)}',
      (final name, _) when name.isNotEmpty => name,
      _ => null,
    };
    return Padding(
      padding: EdgeInsetsDirectional.only(top: insets.top, end: railOpen ? overlayInset + DsSpace.s12 : 0),
      child: PlayerStageTopBar(
        title: video?.title ?? t.common.moduleHuya,
        onBack: () {
          _wake();
          // A cold start at this route has nothing to pop (the room page's
          // own rule): the back still has to leave.
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            context.go(RouteNames.popular);
          }
        },
        // The window fullscreen's caption band above owns the way back
        // there; the system fullscreen keeps it.
        showBack: !immersive || presentation != PresentationMode.windowFullscreen,
        avatarName: uploader.isEmpty ? null : uploader,
        avatarUrl: video?.uploaderAvatar ?? '',
        subtitle: identityLine,
        // The block's door, the windowed band's own: the words and the face
        // both open the maker's page.
        onIdentity: video == null ? null : () => _openUploader(video.uploaderId),
        onAvatar: video == null ? null : () => _openUploader(video.uploaderId),
        follow: _bandFollowPill(context, detail, t),
        actions: [
          if (railDoor)
            PlayerStageTopBarAction(
              icon: railOpen ? DsIcons.panelRightClose : DsIcons.panelRightOpen,
              label: railOpen ? t.common.previewCollapseList : t.huya.infoColumnShow,
              selected: railOpen,
              onPressed: () {
                _wake();
                setState(() => _railOverlayOpen = !railOpen);
              },
            ),
          if (video != null)
            PlayerStageTopBarAction(
              icon: DsIcons.heart,
              label: kept ? t.huya.savedVideo : t.huya.saveVideo,
              selected: kept,
              onPressed: () {
                _wake();
                unawaited(_toggleFavourite(video));
              },
            ),
          if (video != null)
            PlayerStageTopBarAction(
              icon: DsIcons.download,
              label: t.player.download,
              onPressed: () => unawaited(_startDownload(video)),
            ),
          if (_controller?.castTarget != null)
            PlayerStageTopBarAction(
              icon: DsIcons.cast,
              label: t.player.cast,
              onPressed: () {
                _wake();
                unawaited(_cast());
              },
            ),
          if (pipAvailable && presentation != PresentationMode.pip)
            PlayerStageTopBarAction(
              icon: DsIcons.pictureInPicture,
              label: t.player.pipOn,
              onPressed: () {
                _wake();
                unawaited(_togglePip());
              },
            ),
          if (_miniWindowReady && ref.watch(playbackSettingsProvider.select((settings) => settings.floatWindow)))
            PlayerStageTopBarAction(
              icon: DsIcons.appWindow,
              label: t.common.miniWindow,
              onPressed: () {
                _wake();
                unawaited(_enterMiniWindow());
              },
            ),
          PlayerStageTopBarAction(
            icon: DsIcons.ellipsis,
            label: t.common.more,
            onPressed: () {
              _wake();
              unawaited(
                showPlayerMoreContainer(
                  context,
                  content: (context, {required labeled}) => _HuyaMoreContent(
                    video: video,
                    onDownload: video == null ? null : () => unawaited(_startDownload(video)),
                    // A dock too narrow for its pickers sent them here: the
                    // menu leads with the rows the bar dropped.
                    catalogueRows: _barCataloguesFolded ? (menuContext) => _foldedCatalogueRows(menuContext, t) : null,
                    locked: _locked,
                    onToggleLock: _toggleLock,
                    onScreenshot: (_handle?.canCaptureScreenshot ?? false)
                        ? () {
                            _wake();
                            unawaited(_screenshot());
                          }
                        : null,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// The head band's follow verb, the room info band's own pill and the vod
  /// page's twin: a 30-tall capsule on the band's dark ground — accent-filled
  /// with the heart-plus while asking, the band's hover ink with the filled
  /// heart once kept, a lit ring under the pointer — and the word beside the
  /// heart where the stage gives it room (the room band's own floor). The
  /// station's own follow list answers it, the list the information column's
  /// head writes to too. Null where the video names no uploader.
  Widget? _bandFollowPill(BuildContext context, HuyaVideoDetail? detail, Translations t) {
    final uid = detail?.video.uploaderId ?? '';
    if (uid.isEmpty) return null;
    final followed = ref.watch(huyaFollowedUploadersProvider).contains(uid);
    final worded = AdaptiveLayoutScope.of(context).area.size.width >= _bandFollowWordFloor;
    return DsPressable(
      semanticLabel: followed ? t.room.unfollow : t.room.follow,
      onPressed: () {
        // The strip's own rule: a press on the fullscreen picture is a
        // watchful one, and the chrome stays up for it.
        _wake();
        unawaited(
          ref.read(huyaFollowedUploadersProvider.notifier).toggle(uid).catchError((Object _) {
            if (context.mounted) {
              showDsToast(context: context, title: t.favorites.followFailed, status: DsStatus.danger);
            }
          }),
        );
      },
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        final theme = DsTheme.of(context);
        return Container(
          height: 30,
          alignment: AlignmentDirectional.center,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8),
          decoration: BoxDecoration(
            color: followed ? OnVideoColors.inkHover : DsTheme.colorsOf(context).accent,
            borderRadius: BorderRadius.circular(DsRadii.pill),
            border: Border.all(
              color: lit
                  ? OnVideoColors.foreground.withValues(alpha: 0.6)
                  : followed
                  ? OnVideoColors.edge
                  : OnVideoColors.clear,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              DsIcon(
                followed ? DsIcons.heart : DsIcons.heartPlus,
                size: theme.sizes.iconXs,
                color: OnVideoColors.foreground,
              ),
              if (worded)
                Text(
                  followed ? t.room.unfollow : t.room.follow,
                  style: theme.typography.caption.copyWith(
                    color: OnVideoColors.foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// The dock's dropped catalogues as more rows, the room's fold answer: on
  /// a bar too narrow for its pickers the reads wait in the menu, each
  /// opening the choice panel of its own once the container is gone — the
  /// same options the wide bar's cards carry.
  List<PlayerMoreRow> _foldedCatalogueRows(BuildContext menuContext, Translations t) {
    final controller = _controller;
    final related = ref.watch(huyaRelatedProvider(widget.id));
    final videos = related.value ?? const <HuyaVideo>[];
    return [
      if (controller != null && controller.qualities.length > 1)
        PlayerMoreRow(
          label: t.player.quality,
          leading: DsIcons.gauge,
          value: controller.qualities.where((item) => item.id == controller.qualityId).firstOrNull?.label,
          onTap: () => unawaited(
            showPlayerChoicePanel(
              menuContext,
              title: t.player.quality,
              options: [
                for (final quality in controller.qualities)
                  PlayerChoiceOption(
                    label: quality.label,
                    selected: quality.id == controller.qualityId,
                    onPick: () => unawaited(controller.selectQuality(quality.id)),
                  ),
              ],
            ),
          ),
        ),
      if (controller != null)
        PlayerMoreRow(
          label: t.player.speed,
          leading: DsIcons.timer,
          value: playerRateLabel(controller.rate),
          onTap: () => unawaited(
            showPlayerChoicePanel(
              menuContext,
              title: t.player.speed,
              options: [
                for (final rate in _speedChoices)
                  PlayerChoiceOption(
                    label: playerRateLabel(rate),
                    selected: rate == controller.rate,
                    onPick: () => unawaited(controller.setRate(rate)),
                  ),
              ],
            ),
          ),
        ),
      if (videos.isNotEmpty)
        PlayerMoreRow(
          label: t.huya.related,
          leading: DsIcons.listVideo,
          value: null,
          onTap: () => unawaited(
            showPlayerChoicePanel(
              menuContext,
              title: t.huya.related,
              options: [
                for (final video in videos)
                  PlayerChoiceOption(
                    label: video.title,
                    detail: video.duration > Duration.zero ? mediaDurationText(video.duration) : null,
                    selected: video.id == widget.id,
                    onPick: () => _openRelated(video.id),
                  ),
              ],
            ),
          ),
        ),
    ];
  }

  /// The mute glyph's level ladder, the room dock's own: silence (muted or
  /// at zero) is the crossed speaker, then the sound grows — low, mid, high.
  /// The glyph says where the level stands, not one speaker for every state.
  DsIconData _huyaVolumeGlyph({required bool muted, required double volume}) {
    if (muted || volume <= 0) return DsIcons.volumeX;
    if (volume <= 1 / 3) return DsIcons.volume1;
    if (volume <= 2 / 3) return DsIcons.volume;
    return DsIcons.volume2;
  }

  /// The bar under the picture — the room dock's own face, the one the vod
  /// replay wears: one solid slab under a top hairline, the seek line its
  /// first row, and one fixed-height control line under it — play and the
  /// sound leading at the room's two-pixel spacing, the catalogues and the
  /// fullscreen pair pinned to the line's end. A phone — or a dock too
  /// narrow to carry the level slider and the pickers — drops the
  /// catalogues whole to the ⋮ menu, the room dock's own answer: buttons
  /// that cannot fit say less, not smaller. [overlay] is the floating
  /// placement — the shapes that fill their box — where the slab lifts off
  /// the picture with the overlay dock's soft shadow; in the flow under a
  /// windowed picture it is the room dock's own flat surface. [slabKey]
  /// names the slab, whose height the picture keeps under itself in the flow.
  Widget _bar(BuildContext context, {required bool overlay, required GlobalKey slabKey}) {
    final t = context.t;
    final controller = _controller;
    final handle = _handle;
    // The empty seat is the first-open shape — no transport has ever
    // spoken. A recovery re-open (a seek the engine would not take) runs
    // with a transport alive: folding the whole bar away mid-play, then
    // snapping it back up to ten seconds later, reads as the page dying.
    // The bar keeps its seat — a slab's own height, so the picture above it
    // does not move when the bar lands — and stops taking taps until the
    // walk lands.
    if (controller == null || handle == null || (!_playerReady && _transport == null)) {
      return SizedBox(key: slabKey, height: _dockSlabOverhead + _huyaDockLadder(context, fullscreenShape: false).$1);
    }
    final presentation = ref.watch(roomPresentationProvider);
    final playing = _transport?.isPlaying ?? false;
    final position = _transport?.position ?? Duration.zero;
    final total = controller.duration > Duration.zero ? controller.duration : Duration.zero;
    return PlayerControlBar(
      key: _barAnchor,
      // The dock paints its own solid face — no chrome shade of its own, no
      // inset: the room dock's slab runs flush to the picture's foot.
      shaded: false,
      padding: EdgeInsets.zero,
      child: AbsorbPointer(
        absorbing: !_playerReady,
        child: LayoutBuilder(
          builder: (context, barConstraints) {
            final barWidth = barConstraints.maxWidth;
            final pip = presentation == PresentationMode.pip;
            final fullscreenShape =
                presentation == PresentationMode.fullscreen || presentation == PresentationMode.windowFullscreen;
            final phone = ref.watch(adaptiveDeviceProvider).isPhone;
            final (dockHeight, dockButton, dockIcon, dockPad, dockCompact) = _huyaDockLadder(
              context,
              fullscreenShape: fullscreenShape,
            );
            // The dock's hairline, the room's own readings: a phone pad 3
            // with height 16, a compact dock 4 and 18, the rest 6 and 20.
            final divider = Padding(
              padding: EdgeInsets.symmetric(horizontal: phone ? 3 : (dockCompact ? 4 : 6)),
              child: Container(width: 1, height: phone ? 16 : (dockCompact ? 18 : 20), color: OnVideoColors.edge),
            );
            // The room's own fold: a phone's dock drops the catalogues whole
            // — to the ⋮ menu's rows, where they wait — and keeps only the
            // transport and the way out of the picture's box.
            _barCataloguesFolded = phone || barWidth < 640;
            // The dock's left group — the room dock's own assembly: one row
            // of square buttons at the room's own two-pixel spacing.
            final left = <Widget>[
              PlayerBarButton(
                size: dockButton,
                iconSize: dockIcon,
                // The room dock's own glyphs: the station's play and pause
                // drawings, not the outline pair — the one face every
                // player's biggest button wears.
                iconAsset: playing ? 'assets/icons/pause.svg' : 'assets/icons/play.svg',
                label: playing ? t.player.pause : t.player.play,
                onPressed: () {
                  _wake();
                  unawaited(_toggle());
                },
              ),
              // Mute stays one thumb away at every width; the glyph says
              // the level, the room dock's own ladder — silence crossed,
              // then low, mid, high as it climbs.
              PlayerBarButton(
                size: dockButton,
                iconSize: dockIcon,
                icon: _huyaVolumeGlyph(muted: _effectivelyMuted, volume: handle.volume),
                label: _effectivelyMuted ? t.player.unmute : t.player.mute,
                onPressed: () {
                  _wake();
                  unawaited(_toggleMute());
                },
              ),
              // The room slider's own body: 88 long, a 20 px lane, the
              // white ink over the room's track, wherever a pointer
              // drives it AND the dock can pay for it — a dock that
              // narrow folds it away with the catalogues.
              if (!phone && !pip && barWidth >= 640)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 2, end: 4),
                  child: SizedBox(
                    width: 88,
                    child: DsSlider(
                      value: (_effectivelyMuted ? 0.0 : handle.volume * 100).clamp(0.0, 100.0),
                      max: 100,
                      style: const DsSliderStyle(
                        height: 20,
                        trackHeight: 4,
                        trackColor: Color(0x3DFFFFFF),
                        fillColor: Color(0xFFFFFFFF),
                        thumbColor: Color(0xFFFFFFFF),
                        thumbSize: 10,
                      ),
                      onChanged: (value) {
                        _wake();
                        unawaited(_setVolume(value / 100));
                      },
                      semanticLabel: t.player.volume,
                    ),
                  ),
                ),
            ];
            // The dock's right group: the catalogues and the way out of the
            // picture's box, pinned to the line's end. A phone — or a dock
            // too narrow to carry them — drops the catalogues whole, the ⋮
            // menu carrying them there (the room dock's own answer),
            // leaving only the way out.
            final hasQuality = controller.qualities.length > 1;
            final qualityValue =
                controller.qualities.where((item) => item.id == controller.qualityId).firstOrNull?.label ??
                t.player.quality;
            final speedValue = playerRateLabel(controller.rate);
            // The list names itself, as every catalogue does: it is a list
            // to choose from, not a choice in force.
            final listValue = t.huya.related;
            final right = <Widget>[
              if (!phone && barWidth >= 640) ...[
                if (hasQuality)
                  PlayerBarChoice(
                    anchorKey: _qualityAnchor,
                    label: t.player.quality,
                    value: qualityValue,
                    icon: DsIcons.gauge,
                    selected: _openPanel == 'quality',
                    compact: barWidth < 720,
                    onPressed: () {
                      _wake();
                      setState(() => _openPanel = _openPanel == 'quality' ? null : 'quality');
                    },
                  ),
                PlayerBarChoice(
                  anchorKey: _speedAnchor,
                  label: t.player.speed,
                  value: speedValue,
                  icon: DsIcons.timer,
                  selected: _openPanel == 'speed',
                  compact: barWidth < 720,
                  onPressed: () {
                    _wake();
                    setState(() => _openPanel = _openPanel == 'speed' ? null : 'speed');
                  },
                ),
                // The related list's chip: the same catalogue the page's
                // rail reads, hung off the bar so a change of video never
                // leaves the picture.
                PlayerBarChoice(
                  anchorKey: _listAnchor,
                  label: t.huya.related,
                  value: listValue,
                  icon: DsIcons.listVideo,
                  selected: _openPanel == 'list',
                  compact: barWidth < 720,
                  onPressed: () {
                    _wake();
                    setState(() => _openPanel = _openPanel == 'list' ? null : 'list');
                  },
                ),
                divider,
              ],
              // The window verbs, then the way out of the picture's box —
              // the room bar's pair: the desktop's window-fullscreen first,
              // then the system fullscreen the phone turns for. Neither
              // stands in a small window, whose way back rides its own
              // chrome.
              if (_desktop && !pip)
                PlayerBarButton(
                  size: dockButton,
                  iconSize: dockIcon,
                  icon: presentation == PresentationMode.windowFullscreen
                      ? DsIcons.squareShrinkUpLeftDownRight
                      : DsIcons.squareExpandUpRightDownLeft,
                  label: presentation == PresentationMode.windowFullscreen
                      ? t.player.windowFullscreenOff
                      : t.player.windowFullscreenOn,
                  selected: presentation == PresentationMode.windowFullscreen,
                  onPressed: () {
                    _wake();
                    unawaited(_toggleWindowFullscreen());
                  },
                ),
              // From the window variant this reads as the way into the
              // system's, never as the way out of the window's. The player
              // namespace, the one every replay bar's tail speaks.
              if (!pip)
                PlayerBarButton(
                  size: dockButton,
                  iconSize: dockIcon,
                  icon: presentation == PresentationMode.fullscreen ? DsIcons.minimize : DsIcons.maximize,
                  label: presentation == PresentationMode.fullscreen ? t.player.fullscreenOff : t.player.fullscreen,
                  selected: presentation == PresentationMode.fullscreen,
                  onPressed: () {
                    _wake();
                    unawaited(_toggleFullscreen());
                  },
                ),
            ];
            // The dock itself — the room's own face: one solid sidebar slab
            // under a top hairline, the seek line riding it as the dock's
            // first row and the controls in one fixed-height line under it.
            // Floating, it lifts off the picture's foot with the overlay
            // dock's soft shadow; in the flow it is the room dock's flat
            // surface under the stage. The key names the slab alone — the
            // room the picture keeps under itself — while the download pill
            // above it stays afloat over the picture's foot, the vod dock's
            // own rule for what is not a watching verb.
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The queue's own word rides over the picture, above the
                // dock — the vod dock's own placement: it comes and goes with
                // the task, and the slab under it keeps its height.
                ?_downloadPill(),
                Container(
                  key: slabKey,
                  decoration: BoxDecoration(
                    color: const Color(0xFF181B1E),
                    border: const Border(top: BorderSide(color: OnVideoColors.edge)),
                    boxShadow: overlay
                        ? const [BoxShadow(color: Color(0x47000000), blurRadius: 24, offset: Offset(0, -8))]
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _seekLine(controller, position: position, total: total),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: dockPad),
                        child: SizedBox(
                          height: dockHeight,
                          child: Row(
                            children: [
                              Row(mainAxisSize: MainAxisSize.min, spacing: 2, children: left),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    reverse: true,
                                    child: Row(mainAxisSize: MainAxisSize.min, spacing: 2, children: right),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// The bar's first layer: the clocks at the line's ends and the station's
  /// own seek riding between them, a drag and a press seeking alike. The
  /// page's bar and the small window's chrome draw the same line.
  Widget _seekLine(HuyaVideoPlaybackController controller, {required Duration position, required Duration total}) {
    // The second a drag on the line is holding: the clocks follow the
    // finger, not the decoder that has not caught up yet — the season
    // line's rule. `onScrub` hands null back when the drag lets go, and
    // the line reads the engine again.
    final drag = _barScrub;
    final shown = drag != null ? Duration(milliseconds: (drag * 1000).round()) : position;
    return PlayerSeekLayer.replay(
      position: shown,
      duration: total,
      seekBar: PlayerSeekBar(
        position: shown,
        duration: total,
        buffered: _transport?.buffer.ranges ?? const [],
        coverUrl: controller.video.cover.isEmpty ? null : controller.video.cover,
        onScrub: (seconds) => setState(() => _barScrub = seconds),
        onSeek: (seconds) => unawaited(controller.seek(Duration(milliseconds: (seconds * 1000).round()))),
      ),
    );
  }
}

/// Which part of the video's block a surface draws: the whole of it, or the
/// body alone (the 简介 tab's floor) — the column's identity head is the
/// shared [PlayerRailHead], which the column draws itself.
enum _InfoPart { all, body }

/// The video's own block: who posted it — their card, the way into their
/// page and the follow — then what it is, the station's figures for it, the
/// page's one verb (the download, kept here so it survives the strip settling
/// away), and what it is about. The column draws only the body, under the
/// 简介 tab.
final class _Info extends ConsumerStatefulWidget {
  const _Info({
    required this.video,
    required this.detail,
    required this.onUploader,
    this.onDownload,
    this.part = _InfoPart.all,
  });

  final HuyaVideo? video;
  final HuyaVideoDetail? detail;
  final ValueChanged<String> onUploader;
  final VoidCallback? onDownload;

  /// Which part of the block this surface draws.
  final _InfoPart part;

  @override
  ConsumerState<_Info> createState() => _InfoState();
}

final class _InfoState extends ConsumerState<_Info> {
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final video = widget.video;
    if (video == null) return widget.part == _InfoPart.all ? const _InfoSkeleton() : const SizedBox.shrink();
    final brief = widget.detail?.video.brief ?? video.brief;
    final tags = widget.detail?.tags ?? const <String>[];
    final uploaderName = video.uploaderName.isEmpty ? t.common.moduleHuya : video.uploaderName;
    final hasUploader = video.uploaderId.isNotEmpty;
    // The uploader's card — the followers, the video count, the plays, the
    // signature, whether they are on air — read once per uploader; null
    // until it answers, and for a station that answers nothing.
    final card = hasUploader ? ref.watch(huyaUploaderCardProvider(video.uploaderId)).value : null;
    final followed = hasUploader && ref.watch(huyaFollowedUploadersProvider).contains(video.uploaderId);
    final figures = [
      if (card?.subscriberCount case final count? when count > 0) '${AudienceFormat.format(count)} ${t.huya.fans}',
      if (card?.videoCount case final count? when count > 0) t.huya.videos(count: count),
      if (card?.playCount case final count? when count > 0) '${AudienceFormat.format(count)} ${t.huya.views}',
    ].join(' · ');
    final intro = card?.intro ?? '';
    // A figure and its name under one mark, the number in the row's own ink.
    Widget stat(Widget icon, String value) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s4,
      children: [
        icon,
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.numeric(
              theme.typography.caption.copyWith(color: colors.text, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
    final stats = <Widget>[
      if (video.playCount > 0)
        stat(
          DsIcon(DsIcons.eye, size: 14, color: colors.textSubtle),
          '${AudienceFormat.format(video.playCount)} ${t.huya.views}',
        ),
      if (video.danmakuCount > 0)
        stat(
          DsIcon(DsIcons.messageCircle, size: 14, color: colors.textSubtle),
          '${AudienceFormat.format(video.danmakuCount)} ${t.huya.danmaku}',
        ),
      if (video.duration > Duration.zero)
        stat(DsIcon(DsIcons.clock, size: 14, color: colors.textSubtle), mediaDurationText(video.duration)),
      if (video.channelName.isNotEmpty)
        stat(DsIcon(DsIcons.tag, size: 14, color: colors.textSubtle), video.channelName),
      if (video.publishedAt case final at?)
        stat(DsIcon(DsIcons.history, size: 14, color: colors.textSubtle), mediaDateText(at)),
    ];
    // The follow — the room chat header's own button word for word: the
    // heart rides the state, the word follows it.
    final follow = hasUploader
        ? DsButton(
            variant: followed ? DsButtonVariant.secondary : DsButtonVariant.primary,
            size: DsSize.sm,
            leading: DsIcon(followed ? DsIcons.heart : DsIcons.heartPlus, size: theme.sizes.iconSm),
            onPressed: () => unawaited(
              ref.read(huyaFollowedUploadersProvider.notifier).toggle(video.uploaderId).catchError((Object _) {
                if (context.mounted) {
                  showDsToast(context: context, title: t.favorites.followFailed, status: DsStatus.danger);
                }
              }),
            ),
            child: Text(followed ? t.room.unfollow : t.room.follow),
          )
        : null;
    // The page's own verbs: the download the bar carries, kept here so it
    // survives the chrome settling away, and the share beside it.
    final actions = <Widget>[
      if (widget.onDownload != null)
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          leading: const DsIcon(DsIcons.download, size: 14),
          onPressed: widget.onDownload,
          child: Text(t.player.download),
        ),
      if (video.id.isNotEmpty)
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          leading: const DsIcon(DsIcons.share, size: 14),
          onPressed: () => unawaited(
            shareVideoLink(
              context,
              video.title.trim(),
              'https://www.huya.com/video/play/${Uri.encodeComponent(video.id)}.html',
            ),
          ),
          child: Text(t.huya.share),
        ),
    ];
    if (widget.part == _InfoPart.body) {
      // The 简介 floor: the station's figures, the page's verbs and what the
      // video is about — the head above already says its name and its maker.
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s12, DsSpace.s12, DsSpace.s24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s12,
          children: [
            if (stats.isNotEmpty)
              Wrap(
                spacing: DsSpace.s16,
                runSpacing: DsSpace.s4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: stats,
              ),
            if (actions.isNotEmpty) Wrap(spacing: DsSpace.s8, runSpacing: DsSpace.s8, children: actions),
            if (brief.isNotEmpty) AppFoldedText(text: brief),
            if (tags.isNotEmpty)
              Wrap(
                spacing: DsSpace.s8,
                runSpacing: DsSpace.s4,
                children: [for (final tag in tags) DsBadge(label: Text('#$tag'), dot: false)],
              ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        // The uploader's row leads the block: who posted the video comes
        // before what it is called. The whole side opens the uploader, the
        // way a card does — not just the name's few points of text — and the
        // follow rides at the row's end.
        Row(
          spacing: DsSpace.s8,
          children: [
            Expanded(
              child: DsPressable(
                semanticLabel: uploaderName,
                onPressed: hasUploader ? () => widget.onUploader(video.uploaderId) : null,
                builder: (context, states, _) => Row(
                  spacing: DsSpace.s8,
                  children: [
                    DsAvatar(
                      initials: avatarInitials(video.uploaderName.isEmpty ? video.title : video.uploaderName),
                      image: video.uploaderAvatar.isEmpty
                          ? null
                          : cachedImage(video.uploaderAvatar, policy: ImageCachePolicies.avatar),
                      size: DsSize.md,
                      semanticLabel: video.uploaderName,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: DsSpace.s3,
                        children: [
                          Text(
                            uploaderName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.bodyStrong.copyWith(
                              color: !hasUploader
                                  ? colors.text
                                  : states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                                  ? colors.accentText
                                  : colors.indicator,
                            ),
                          ),
                          if (figures.isNotEmpty)
                            Text(
                              figures,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.textMuted),
                            ),
                          if (intro.isNotEmpty)
                            Text(
                              intro,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.textSubtle),
                            ),
                        ],
                      ),
                    ),
                    if (card?.isLiving == true) DsBadge(label: Text(t.huya.live), status: DsStatus.danger, dot: false),
                  ],
                ),
              ),
            ),
            ?follow,
          ],
        ),
        Text(video.title, style: theme.typography.title.copyWith(color: colors.text)),
        if (stats.isNotEmpty)
          Wrap(
            spacing: DsSpace.s16,
            runSpacing: DsSpace.s4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: stats,
          ),
        if (actions.isNotEmpty) Wrap(spacing: DsSpace.s8, runSpacing: DsSpace.s8, children: actions),
        if (brief.isNotEmpty) AppFoldedText(text: brief),
        if (tags.isNotEmpty)
          Wrap(
            spacing: DsSpace.s8,
            runSpacing: DsSpace.s4,
            children: [for (final tag in tags) DsBadge(label: Text('#$tag'), dot: false)],
          ),
      ],
    );
  }
}

/// What the station puts beside the video: one row each, the same shape the
/// station's own rail wears.
final class _Related extends StatelessWidget {
  const _Related({
    required this.videos,
    required this.onOpen,
    required this.loading,
    this.compact = false,
    this.failed = false,
    this.showHeader = true,
    this.onRetry,
  });

  final List<HuyaVideo> videos;
  final ValueChanged<String> onOpen;
  final bool loading;

  /// The side column's cut of the rows: a narrower cover and one line of
  /// title, the shape a 320–520px column reads without squeezing.
  final bool compact;

  /// Whether the related read itself failed: a failed rail says so with its
  /// own retry instead of posing as an empty one.
  final bool failed;

  /// Whether the rows name their section: under a picture that has no column
  /// the header says what they are; under the column's own 相关 tab the tab
  /// already has, and a second title would read as two.
  final bool showHeader;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        if (showHeader) SectionHeader(title: t.huya.related),
        if (videos.isEmpty && loading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
            child: _RelatedSkeleton(compact: compact),
          )
        else if (videos.isEmpty && failed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: DsSpace.s12),
            child: DsEmptyState(
              icon: const DsIcon(DsIcons.cloudOff),
              title: Text(t.common.loadFailed),
              actions: [
                DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  onPressed: onRetry,
                  child: Text(t.common.retry),
                ),
              ],
            ),
          )
        else if (videos.isEmpty)
          // A quiet nothing beats an orphaned header: the section says there
          // is nothing beside it rather than trailing off.
          Padding(
            padding: const EdgeInsets.symmetric(vertical: DsSpace.s12),
            child: DsEmptyState(icon: const DsIcon(DsIcons.compass), title: Text(t.huya.relatedEmpty)),
          )
        else
          for (final video in videos)
            Padding(
              padding: const EdgeInsets.only(bottom: DsSpace.s8),
              child: HuyaVideoRow(video: video.asVideo(), compact: compact, onOpen: () => onOpen(video.id)),
            ),
      ],
    );
  }
}

/// The start's failure: the read that never answered, with its own retry.
final class _Failure extends StatelessWidget {
  const _Failure({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Center(
      child: DsEmptyState(
        icon: const DsIcon(DsIcons.film),
        title: Text(t.huya.errorTitle),
        description: Text(error == null ? t.room.replayFailed : vodFailureText(error)),
        actions: [DsButton(variant: DsButtonVariant.secondary, onPressed: onRetry, child: Text(t.common.retry))],
      ),
    );
  }
}

/// The stand-in listenable the stage builds with before the controller
/// exists: never notifies, so the first frame is a dark stage and nothing
/// more.
final class _Idle extends ChangeNotifier {
  new();
}

/// The menu's shelf verb: keeps [video] on the device's shelf or drops it,
/// and says so when the shelf refused the write — the row's own label reads
/// the shelf's watch, so the flip needs no nudge of its own.
Future<void> _toggleHuyaShelf(BuildContext context, WidgetRef ref, HuyaVideo video, Translations t) async {
  try {
    await ref.read(huyaFavouritesProvider.notifier).toggle(video);
  } on Object {
    if (!context.mounted) return;
    showDsToast(context: context, title: t.huya.saveFailed, status: DsStatus.danger);
  }
}

/// The video's more container's content, the room's own shape: what the
/// panel does as a round tile over one list of settings. The bar keeps the
/// verbs that live on it — cast, the small window, the pace — and the
/// container carries what has no bar: the download, the timer that ends a
/// long video by itself, and the auto-hide pace, the setting the bar already
/// obeys. The screenshot and the lock ride the picture's right-edge cluster,
/// not here — except on a phone, which draws no cluster (the room's own
/// rule): there the two stand in this container, and the lock row flips in
/// place the moment it is pressed, without waiting for the page.
final class _HuyaMoreContent extends ConsumerWidget {
  const _HuyaMoreContent({
    this.video,
    this.onDownload,
    this.catalogueRows,
    this.locked = false,
    this.onToggleLock,
    this.onScreenshot,
  });

  /// The video being watched — the shelf's row keeps or drops this one.
  /// Null hides the row.
  final HuyaVideo? video;

  /// Hands the video to the download queue; null hides the tile.
  final VoidCallback? onDownload;

  /// The dock's folded catalogue rows — quality, speed and the related
  /// list as the menu's own voice. Built against the container's own
  /// context, so the choice panels they push and the pops a swap pick
  /// needs land on this container's navigator.
  final List<PlayerMoreRow> Function(BuildContext)? catalogueRows;

  /// Whether the picture's controls are locked now — the phone's lock row
  /// reads its word off it. A picture that carries the edge cluster never
  /// draws that row.
  final bool locked;

  /// Flips the lock.
  final VoidCallback? onToggleLock;

  /// Hands the picture to a screenshot; null hides the phone's row.
  final VoidCallback? onScreenshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The row's own copy of the lock: the page's field is read once, when
    // the container opens, so the flip after a press is this widget's to
    // remember until the container closes.
    var isLocked = locked;
    return StatefulBuilder(
      builder: (context, setPanel) {
        final t = context.t;
        // The module's own settings: the timer and the pace this page reads and
        // writes are huya's, not the room's.
        final settings = ref.watch(modulePlaybackSettingsProvider(PlayerModule.huya));
        final sleepMinutes = ref.watch(sleepTimerProvider).minutes;
        // The picks run on a panel of their own, once this container is gone, so
        // they hold the notifiers.
        final playback = ref.read(modulePlaybackSettingsProvider(PlayerModule.huya).notifier);
        final sleep = ref.read(sleepTimerProvider.notifier);
        final catalogues = catalogueRows?.call(context) ?? const <PlayerMoreRow>[];
        // A phone draws no edge cluster — the room's own rule: its capture
        // and lock live in the more container. The two rows stand only there;
        // a picture that carries the cluster at its edge never repeats them.
        final edgeOnSurface = !ref.watch(adaptiveDeviceProvider).isPhone;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s12,
          children: [
            // The dock's dropped reads lead: the menu exists for them on a
            // folded bar, so they stand before everything else.
            if (catalogues.isNotEmpty) DsListSection(children: catalogues),
            // The shelf's verb stands here on every shape, under the band's
            // chip — the B 站 menu's own row: a menu without it read as a
            // page where saving depended on how the picture stood.
            if (video case final kept?)
              DsListSection(
                children: [
                  PlayerMoreRow(
                    label: ref.watch(huyaFavouritesProvider).any((entry) => entry.id == kept.id)
                        ? t.huya.savedVideo
                        : t.huya.saveVideo,
                    leading: DsIcons.heart,
                    value: null,
                    onTap: () => unawaited(_toggleHuyaShelf(context, ref, kept, t)),
                  ),
                ],
              ),
            if (onDownload case final onDownload?)
              PlayerMoreTiles(
                tiles: [
                  PlayerMoreTile(
                    color: PlayerMoreHues.download,
                    icon: DsIcons.download,
                    label: t.player.download,
                    onTap: onDownload,
                  ),
                ],
              ),
            if (!edgeOnSurface && (onToggleLock != null || onScreenshot != null))
              DsListSection(
                children: [
                  if (onScreenshot case final shot?)
                    PlayerMoreRow(
                      label: t.player.screenshot,
                      leading: DsIcons.camera,
                      value: null,
                      onTap: () {
                        Navigator.of(context).pop();
                        shot();
                      },
                    ),
                  if (onToggleLock case final toggle?)
                    PlayerMoreRow(
                      label: isLocked ? t.room.unlockControls : t.room.lockControls,
                      leading: isLocked ? DsIcons.unlock : DsIcons.lock,
                      value: null,
                      onTap: () {
                        toggle();
                        isLocked = !isLocked;
                        setPanel(() {});
                      },
                    ),
                ],
              ),
            DsListSection(
              children: [
                // A long video ends itself; the choices stand on a panel of
                // their own — the room's ASMR panel stays with the room.
                PlayerMoreRow(
                  label: t.player.sleep,
                  leading: DsIcons.timer,
                  value: sleepMinutes == null ? t.player.sleepOff : asmrSleepDurationLabel(t, sleepMinutes),
                  onTap: () => unawaited(
                    showPlayerChoicePanel(
                      context,
                      title: t.player.sleep,
                      options: [
                        for (final minutes in const [0, 15, 30, 60, 90])
                          PlayerChoiceOption(
                            label: minutes == 0 ? t.player.sleepOff : asmrSleepDurationLabel(t, minutes),
                            selected: (sleepMinutes ?? 0) == minutes,
                            onPick: () => sleep.start(minutes == 0 ? null : minutes),
                          ),
                      ],
                    ),
                  ),
                ),
                // The auto-hide pace, written to huya's own store: 常显, then the
                // delays, each the room's own panel lists.
                PlayerMoreRow(
                  label: t.settings.controlsAutoHide,
                  leading: DsIcons.clock,
                  value: settings.controlsAutoHideSeconds == 0
                      ? t.settings.controlsAutoHideAlways
                      : t.settings.controlsAutoHideValue(count: settings.controlsAutoHideSeconds),
                  onTap: () => unawaited(
                    showPlayerChoicePanel(
                      context,
                      title: t.settings.controlsAutoHide,
                      options: [
                        for (final seconds in const [0, 2, 4, 6, 10])
                          PlayerChoiceOption(
                            label: seconds == 0
                                ? t.settings.controlsAutoHideAlways
                                : t.settings.controlsAutoHideValue(count: seconds),
                            selected: settings.controlsAutoHideSeconds == seconds,
                            onPick: () => unawaited(playback.setControlsAutoHideSeconds(seconds)),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: DsSpace.s12),
          ],
        );
      },
    );
  }
}

/// The video block's loading shape: the title, the uploader row and the
/// brief as bars where their words will stand.
final class _InfoSkeleton extends StatelessWidget {
  const _InfoSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s12,
      children: [
        DsSkeleton(width: double.infinity, height: 20, strong: true),
        Row(
          spacing: DsSpace.s8,
          children: [
            DsSkeleton.circle(size: 40),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s6,
                children: [DsSkeleton(width: 140, height: 14), DsSkeleton(width: 96, height: 12)],
              ),
            ),
          ],
        ),
        Row(spacing: DsSpace.s8, children: [DsSkeleton(width: 88, height: 30)]),
        DsSkeleton.block(width: double.infinity, height: 64),
        Row(
          spacing: DsSpace.s8,
          children: [
            DsSkeleton(width: 64, height: 22),
            DsSkeleton(width: 72, height: 22),
            DsSkeleton(width: 56, height: 22),
          ],
        ),
      ],
    );
  }
}

/// The related rail's loading shape: three rows of cover block and words —
/// the rail cut's narrower cover when the rows land in the side column.
final class _RelatedSkeleton extends StatelessWidget {
  const _RelatedSkeleton({required this.compact});

  /// Whether the rows draw the side column's cut.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final coverWidth = compact ? 104.0 : 148.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s8,
      children: [
        for (final _ in const [1, 2, 3])
          Row(
            spacing: DsSpace.s8,
            children: [
              DsSkeleton.block(width: coverWidth, height: coverWidth * 9 / 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s6,
                  children: [
                    DsSkeleton(width: double.infinity, height: 14),
                    DsSkeleton(width: 120, height: 12),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// The information column's tabs — the room chat panel's own tabs carried to
/// the video: what the station puts beside it (相关), what the video is
/// about (简介), and the video's own download (下载).
enum _HuyaRailTab { related, brief, downloads }
