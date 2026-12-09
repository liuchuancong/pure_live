import 'dart:async' show StreamSubscription, Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_device/live_device.dart'
    show PlatformScreenAwakeService, PlatformScreenOrientationService, ScreenAwakeService, ScreenOrientationService;
import 'package:live_vod/live_vod.dart';
import 'package:material_ui/material_ui.dart' show Scaffold;
import 'package:media_core/media_core.dart'
    show
        GeometryState,
        MediaPlayerView,
        PlayerConfig,
        PlayerHandle,
        PlayerHandleLifecycle,
        PlayerHandlePlayback,
        PlayerId,
        PlayerKernel,
        PlayerTransportState,
        PresentationMode;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/huya/controller/huya_downloads.dart';
import 'package:pure_live/modules/huya/controller/huya_video.dart';
import 'package:pure_live/modules/huya/controller/huya_video_playback.dart';
import 'package:pure_live/modules/huya/pages/huya_downloads_pane.dart' show huyaDownloadError;
import 'package:pure_live/modules/live/archive/archive_progress.dart';
import 'package:pure_live/modules/live/room/page/chat_splitter.dart' show ChatSplitter;
import 'package:pure_live/modules/live/room/player/sleep_timer.dart' show SleepTimerController, sleepTimerProvider;
import 'package:pure_live/modules/vod/widgets/vod_picture_gestures.dart' show VodPictureGestures, VodTapSide;
import 'package:pure_live/modules/vod/widgets/vod_player_chrome.dart' show VodGestureKind, VodGestureTip, VodSeekBar;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show VodFoldedText, VodVideoRow, vodDateText, vodDurationText;
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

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
  String? _openPanel;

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

  /// The page's own mute; the app's global mute overrides it.
  bool _muted = false;
  bool _globalMute = false;

  bool get _effectivelyMuted => _muted || _globalMute;

  /// What the last gesture did, in the chip over the picture.
  VodGestureKind? _tipKind;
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
  Timer? _hideTimer;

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
    Timer.run(() => _sleepTimerNotifier.start(null));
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
        setState(() => _transport = state);
        if (state.isPlaying && wasPlaying != state.isPlaying) _scheduleHide();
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
    _hideTimer?.cancel();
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
    Timer.run(() => _sleepTimerNotifier.start(null));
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
  void _tip(VodGestureKind kind, String value, {String? note}) {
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
  void _holdTip(VodGestureKind kind, String value, {String? note}) {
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
      seconds < 0 ? VodGestureKind.seekBack : VodGestureKind.seekForward,
      vodDurationText(target.isNegative ? Duration.zero : target),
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

  void _onDoubleTap(VodTapSide side) {
    switch (side) {
      case VodTapSide.left:
        unawaited(_step(-10));
      case VodTapSide.right:
        unawaited(_step(10));
      case VodTapSide.middle:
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
      VodGestureKind.seek,
      vodDurationText(target.isNegative ? Duration.zero : target),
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
    _holdTip(VodGestureKind.volume, '${(next * 100).round()}%');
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
    _tip(VodGestureKind.volume, '${(next * 100).round()}%');
    unawaited(_setVolume(next));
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
      _holdTip(VodGestureKind.speed, playerRateLabel(3));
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
    _tip(VodGestureKind.speed, playerRateLabel(rate));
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
    _hideTimer?.cancel();
    if (!_controlsVisible) setState(() => _controlsVisible = true);
    _scheduleHide();
  }

  void _toggleControls() {
    if (_controlsVisible) {
      _hideTimer?.cancel();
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
      _hideTimer?.cancel();
      return;
    }
    _wake();
  }

  /// Whether this display is the TV form factor: its chrome never hides on
  /// idle, the room's keepControls rule — the remote's focus walk is the
  /// only way through the bar, and a bar that folds under a focused button
  /// strands the walk.
  bool get _isTv => ref.read(adaptiveDeviceProvider).isTv;

  void _scheduleHide() {
    // The tracker still walks the regions a leaving page owned: its exit
    // lands here after dispose, and a dead state reads no store.
    if (!mounted) return;
    _hideTimer?.cancel();
    // The TV's chrome never hides on idle (see _isTv).
    if (_isTv) return;
    if (!(_transport?.isPlaying ?? false)) return;
    final seconds = ref.read(modulePlaybackSettingsProvider(PlayerModule.huya)).controlsAutoHideSeconds;
    // The setting's zero is 常显: the bar never hides on idle while the
    // video plays.
    if (seconds <= 0) return;
    _hideTimer = Timer(Duration(seconds: seconds), () {
      if (mounted && (_transport?.isPlaying ?? false)) {
        // The open picker folds with the bar: left standing it revives at
        // the next wake, and its close-layer eats the tap that meant the
        // pause button.
        setState(() {
          _controlsVisible = false;
          _openPanel = null;
        });
      }
    });
  }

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
        module: AppModule.huya,
        resume: handle.position,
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
        module: AppModule.huya,
        resume: handle.position,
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
      _scheduleHide();
      return;
    }
    _leave();
  }

  void _leave() {
    final handle = _handle;
    // A phone's picture-in-picture window floats over the page; leaving the
    // page is the way out of it (the system owns its own close).
    if (handle != null &&
        ref.read(roomPresentationProvider.notifier).modeOwnsWindow(ref.read(roomPresentationProvider))) {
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

  Widget _withTrayPlayback(Widget child) => TrayPlaybackBinding(
    sessionId: huyaVideoProgressKey(widget.id),
    module: AppModule.huya,
    snapshot: _traySnapshot,
    execute: _trayExecutor,
    child: child,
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
    // The fullscreen's orientation policy: the first time the room goes
    // system-fullscreen, the device turns with the picture's own shape.
    ref.listen<PresentationMode>(roomPresentationProvider, (previous, next) {
      if (next != PresentationMode.fullscreen || previous == PresentationMode.fullscreen) return;
      applyFullscreenOrientation(_screenOrientation, aspectRatio: _aspectRatio);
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
    if (immersive) {
      // The owned window keeps the keyboard its page had: Escape backs out of
      // the mode it sits in (the small window back to the page, fullscreen
      // back to the layout), I raises the stream's figures.
      return _withTrayPlayback(
        Scaffold(
          backgroundColor: colors.canvas,
          body: CallbackShortcuts(
            bindings: {
              // The picture's pickers hang over this window's stage too, so
              // the chord answers the nearest layer first: an open picker
              // folds, the page itself only backs out of the mode when none
              // stands (the shared panels' own escape rule).
              const SingleActivator(LogicalKeyboardKey.escape): _escape,
            },
            child: Focus(autofocus: true, child: _surface(context, detail.value, immersive: true)),
          ),
        ),
      );
    }
    final volumeStep = ref.watch(playbackSettingsProvider.select((settings) => settings.volumeWheelStepPercent)) / 100;
    void nudgeVolume(double delta) {
      final handle = _handle;
      if (handle == null) return;
      _wake();
      final next = (handle.volume + delta).clamp(0.0, 1.0);
      _tip(VodGestureKind.volume, '${(next * 100).round()}%');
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
    };

    if (landscapeImmersive) {
      // The sideways window takes the stage alone: the picture fills it, the
      // strip's verbs stay over it, and the back pill leads out of the page —
      // the header and the information column stepped out with the chrome.
      // The top inset still holds off: the notch would otherwise sit on the
      // pills the strip hangs at the picture's top edge, the video page's
      // own body SafeArea being the shape this one answers to.
      return _withTrayPlayback(
        PlayerBarTier(
          tv: tv,
          child: CallbackShortcuts(
            bindings: bindings,
            child: Scaffold(
              backgroundColor: colors.canvas,
              body: SafeArea(
                bottom: false,
                child: Focus(autofocus: true, child: _surface(context, detail.value, immersive: false)),
              ),
            ),
          ),
        ),
      );
    }
    return _withTrayPlayback(
      PlayerBarTier(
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
    final related = ref.watch(huyaRelatedProvider(widget.id));
    // The shell's fact, not the window's: a side-by-side layout's page
    // area is narrower than the window, and the inset answers to the area
    // (the vod player page's own resolution).
    final inset = PageLayoutScope.insetOf(context);
    final wide = layout.containerClass == PlaybackWindowClass.wide;
    final video = detail?.video;
    final info = _Info(
      video: video,
      detail: detail,
      onUploader: _openUploader,
      onDownload: video == null ? null : () => unawaited(_startDownload(video)),
    );
    final rail = _Related(
      videos: related.value ?? const <HuyaVideo>[],
      onOpen: _openRelated,
      loading: related.isLoading,
      compact: wide,
      failed: related.hasError,
      onRetry: () => ref.invalidate(huyaRelatedProvider(widget.id)),
    );
    if (!wide) {
      return SingleChildScrollView(
        // The body's reading position outlives the subtree: a provider
        // refresh or a class flip rebuilds it, and a fresh State would
        // reopen at the head (the vod player body's own slot).
        key: const PageStorageKey('huya-video-body'),
        padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s16,
          children: [
            AspectRatio(aspectRatio: 16 / 9, child: _surface(context, detail, immersive: false)),
            info,
            rail,
          ],
        ),
      );
    }
    // The wide page is the video page's shape, the B站 page's own: the
    // picture at its 16:9 over its information, and the rail beside them for
    // what the station puts next — on the seam the room's chat drags on,
    // remembering its width and closing into a door the edge reopens. A
    // station with nothing to put there leaves the stage the whole width.
    final hasRail = related.isLoading || related.hasError || (related.value ?? const <HuyaVideo>[]).isNotEmpty;
    final columnWidth = ref.watch(huyaVideoColumnWidthProvider);
    final columnMax = (width - kHuyaStageFloor).clamp(kHuyaVideoColumnMin, kHuyaVideoColumnMax);
    final railWidth = columnWidth.clamp(kHuyaVideoColumnMin, columnMax);
    final tv = PlayerBarTier.tvOf(context);
    final column = SizedBox(
      width: railWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s8, DsSpace.s8, 0),
            child: Row(
              children: [
                const Spacer(),
                DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  onPressed: () => setState(() => _columnOpen = false),
                  icon: const DsIcon(DsIcons.panelRightClose),
                  semanticLabel: t.common.previewCollapseList,
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsetsDirectional.fromSTEB(
                DsSpace.s16,
                DsSpace.s12,
                DsSpace.s16,
                DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
              ),
              child: rail,
            ),
          ),
        ],
      ),
    );
    final stage = Expanded(
      child: Stack(
        fit: StackFit.expand,
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              DsSpace.s24,
              DsSpace.s4,
              DsSpace.s24,
              DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s16,
              children: [
                AspectRatio(aspectRatio: 16 / 9, child: _surface(context, detail, immersive: false)),
                info,
              ],
            ),
          ),
          if (hasRail && !_columnOpen) _ColumnDoor(onOpen: () => setState(() => _columnOpen = true)),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(inset, DsSpace.s8, inset, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          stage,
          if (hasRail && _columnOpen) ...[
            ChatSplitter(
              width: railWidth,
              minWidth: kHuyaVideoColumnMin,
              maxWidth: columnMax,
              onResize: ref.read(huyaVideoColumnWidthProvider.notifier).preview,
              onResizeEnd: (value) => unawaited(ref.read(huyaVideoColumnWidthProvider.notifier).set(value)),
              onReset: () => unawaited(ref.read(huyaVideoColumnWidthProvider.notifier).set(kHuyaVideoColumnDefault)),
              label: t.huya.related,
              keyboard: !tv,
            ),
            column,
          ],
        ],
      ),
    );
  }

  /// The picture and its chrome: the video the handle carries, the gestures
  /// it answers, the stream's figures, and the strip and bar that ride it on
  /// the auto-hide clock. In the owned modes the chrome answers the mode: a
  /// fullscreen's leading pill is the way out, and the desktop's small window
  /// wears the shared chrome alone in place of the strip and the bar.
  Widget _surface(BuildContext context, HuyaVideoDetail? detail, {required bool immersive}) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final controller = _controller;
    final handle = _handle;
    final playing = _transport?.isPlaying ?? false;
    _syncScreenWake(playing && ref.watch(keepScreenOnProvider));
    // Locked, nothing rides the picture: the unlock pill on the right edge
    // is the whole chrome, the room's own rule.
    final showBar = !_locked && (_controlsVisible || !playing);
    // The desktop's small window wears the shared chrome alone: no strip, no
    // edge column and no bar of catalogues — the way back, the title, the
    // close, the transport, the sound and the pin — the picture keeping its
    // gestures, its figures and its errors.
    final smallWindow =
        immersive && ref.watch(roomPresentationProvider) == PresentationMode.pip && _presentationNotifier.pipOwnsWindow();
    // The page's own chrome — the strip, the edge column, the bar and the
    // panels that hang off it — rides the clock wherever the small window's
    // shared chrome does not stand in for it.
    final ownChrome = showBar && !smallWindow;
    return ClipRRect(
      borderRadius: BorderRadius.circular(immersive ? 0 : theme.radii.overlay),
      child: ColoredBox(
        color: OnVideoColors.ground,
        child: MouseRegion(
          onHover: (_) => _wake(),
          onExit: (_) => _scheduleHide(),
          child: ListenableBuilder(
            listenable: controller ?? _idle,
            builder: (context, _) {
              final failed = _startFailed || controller?.error != null;
              final ready = _playerReady;
              return Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: OnVideoColors.ground),
                  if (handle != null)
                    // The picture fills the box the settings' 画面比例 names —
                    // the same stored choice every other player of the app
                    // reads; a default here would silently answer it.
                    MediaPlayerView(
                      key: _playerKey,
                      handle: handle,
                      fit: ref.watch(playbackSettingsProvider).fit.boxFit,
                    ),
                  Positioned.fill(
                    child: VodPictureGestures(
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
                  if (_tipKind case final kind?) VodGestureTip(kind: kind, value: _tipValue, note: _tipNote),
                  if (failed)
                    Center(
                      child: DsAlert(
                        status: DsStatus.danger,
                        title: Text(t.room.replayFailed),
                        // The start's own exception speaks when the detail
                        // never failed: a bare "replay failed" with no
                        // description reads as the page not knowing.
                        description: controller?.error == null && _startFailure == null
                            ? null
                            : Text(vodFailureText(controller?.error ?? _startFailure)),
                        action: DsButton(
                          variant: DsButtonVariant.secondary,
                          size: DsSize.sm,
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
                          child: Text(t.common.retry),
                        ),
                      ),
                    )
                  else if (!ready)
                    const Center(child: DsSpinner(style: DsSpinnerStyle(size: 24))),
                  if (ownChrome)
                    PositionedDirectional(
                      top: 0,
                      start: 0,
                      end: 0,
                      child: _strip(context, detail, immersive: immersive),
                    ),
                  // The picture's right edge is the room column's shape: the
                  // frame's copy floats at the middle of the edge, the lock
                  // under it — the live room's own capture-and-lock cluster.
                  // Locked, the unlock pill is the only thing drawn, whatever
                  // the page does next; the download lives in the more
                  // container now. The small window has no column, but keeps
                  // the lock's way out.
                  if (_locked || ownChrome)
                    PositionedDirectional(
                      end: DsSpace.s8,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: DsSpace.s4,
                          children: [
                            if (!_locked && (_handle?.canCaptureScreenshot ?? false))
                              PlayerGlassPill(
                                child: PlayerBarButton(
                                  icon: DsIcons.camera,
                                  label: context.t.player.screenshot,
                                  onPressed: () {
                                    _wake();
                                    unawaited(_screenshot());
                                  },
                                ),
                              ),
                            PlayerGlassPill(
                              child: PlayerBarButton(
                                icon: _locked ? DsIcons.unlock : DsIcons.lock,
                                label: _locked ? context.t.room.unlockControls : context.t.room.lockControls,
                                onPressed: _toggleLock,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // The small window's chrome: the band that moves the window —
                  // the top 44 px, under the chrome, a double press on it handing
                  // the page back — and the shared chrome over the picture, riding
                  // the same clock as the page's own bar.
                  if (smallWindow) ...[
                    PositionedDirectional(
                      start: 0,
                      end: 0,
                      top: 0,
                      height: 44,
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onPanStart: (_) {
                          final window = ref.read(windowsPipWindowProvider);
                          if (window != null) unawaited(window.startDragging());
                        },
                        onDoubleTap: () {
                          _wake();
                          unawaited(_togglePip());
                        },
                      ),
                    ),
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, constraints) =>
                            _smallWindowChrome(context, constraints.maxWidth, visible: showBar),
                      ),
                    ),
                  ],
                  if (ownChrome)
                    PositionedDirectional(
                      bottom: 0,
                      start: 0,
                      end: 0,
                      // Resting on the bar keeps it; leaving it settles the
                      // bar the way an idle pointer does.
                      child: MouseRegion(
                        onEnter: (_) => _hideTimer?.cancel(),
                        onExit: (_) => _scheduleHide(),
                        child: _bar(context),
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
                      bottom: 0,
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
                        width: 220,
                        child: MouseRegion(
                          onEnter: (_) => _hideTimer?.cancel(),
                          onExit: (_) => _scheduleHide(),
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
                        width: 220,
                        // Hung on the button rather than the bar's top: the
                        // seek row sits above the transport row, and the
                        // card reads as the speed button's own menu.
                        hugTrigger: true,
                        child: MouseRegion(
                          onEnter: (_) => _hideTimer?.cancel(),
                          onExit: (_) => _scheduleHide(),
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
                          onEnter: (_) => _hideTimer?.cancel(),
                          onExit: (_) => _scheduleHide(),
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
                                        detail: video.duration > Duration.zero ? vodDurationText(video.duration) : null,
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

  /// The strip over the picture: the way back and the name always, the frame
  /// verbs and the small window once a player exists to act on. [immersive]
  /// swaps the back pill for the fullscreen's way out. The desktop's small
  /// window draws none of this strip: the shared chrome is its own.
  Widget _strip(BuildContext context, HuyaVideoDetail? detail, {required bool immersive}) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final presentation = ref.watch(roomPresentationProvider);
    final pipAvailable = _handle != null && ref.read(roomPresentationProvider.notifier).pipAvailable();
    // The cluster holds every verb that acts on the picture, in one order on
    // every video page: where the picture goes — the cast, the small window,
    // the app's own corner — and the more door last, all in one glass pill.
    // The frame's copy keeps the picture's right edge with the lock, the
    // room's own place.
    final actions = <Widget>[
      // The rendition playing now, sent to a TV on the local network.
      if (_controller?.castTarget != null)
        PlayerBarButton(
          icon: DsIcons.cast,
          label: t.player.cast,
          onPressed: () {
            _wake();
            unawaited(_cast());
          },
        ),
      // A phone's system window floats over this page instead of replacing
      // it, so there the cluster carries no second way into it.
      if (pipAvailable && presentation != PresentationMode.pip)
        PlayerBarButton(
          icon: DsIcons.pictureInPicture,
          label: t.player.pipOn,
          onPressed: () {
            _wake();
            unawaited(_togglePip());
          },
        ),
      // The compact window is a settings-governed verb: off, the cluster
      // carries no 小窗 chip at all.
      if (_miniWindowReady && ref.watch(playbackSettingsProvider.select((settings) => settings.floatWindow)))
        PlayerBarButton(
          icon: DsIcons.appWindow,
          label: t.common.miniWindow,
          onPressed: () {
            _wake();
            unawaited(_enterMiniWindow());
          },
        ),
    ];
    final clusterPill = PlayerGlassPill(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: PlayerBarTier.tvOf(context) ? DsSpace.s8 : DsSpace.s4,
        children: [
          ...actions,
          PlayerBarButton(
            icon: DsIcons.ellipsis,
            label: t.common.more,
            onPressed: () {
              _wake();
              unawaited(
                showPlayerMoreContainer(
                  context,
                  content: (context, {required labeled}) => _HuyaMoreContent(
                    // The download's home since the lock took the edge:
                    // the rendition being watched is the one the task asks
                    // for.
                    onDownload: switch (detail?.video) {
                      final video? => () => unawaited(_startDownload(video)),
                      _ => null,
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
    if (!immersive) {
      return Container(
        padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s8, DsSpace.s12, DsSpace.s20),
        decoration: BoxDecoration(gradient: OnVideoColors.shade(edge: VerticalDirection.up)),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final facts = AdaptiveLayoutScope.of(context);
            final layout = PlaybackLayout.fromFacts(
              facts: facts,
              device: ref.watch(adaptiveDeviceProvider),
              containerSize: constraints.biggest,
              barWidth: constraints.maxWidth,
            );
            final compact = layout.containerSize.width < LiveWindow.pair || facts.window.textScaler.scale(14) > 21;
            if (!compact) {
              return Row(
                spacing: DsSpace.s8,
                children: [
                  // The capsule folds before the row overflows: between the
                  // compact cutoff and the capsule's own 420 cap plus the
                  // cluster's width, a long title can outrun the strip — the
                  // season page's head keeps the same guard.
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: PlayerCapsuleHead(
                        title: detail?.video.title ?? t.common.moduleHuya,
                        // A cold start at this route has nothing to pop (the
                        // room page's own rule): the back still has to leave.
                        onBack: () {
                          _wake();
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          } else {
                            context.go(RouteNames.popular);
                          }
                        },
                      ),
                    ),
                  ),
                  clusterPill,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s4,
              children: [
                PlayerCapsuleHead(
                  title: detail?.video.title ?? t.common.moduleHuya,
                  // The capsule head's same cold-start leave.
                  onBack: () {
                    _wake();
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    } else {
                      context.go(RouteNames.popular);
                    }
                  },
                ),
                Align(alignment: AlignmentDirectional.centerEnd, child: clusterPill),
              ],
            );
          },
        ),
      );
    }
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s8, DsSpace.s12, DsSpace.s20),
      decoration: BoxDecoration(gradient: OnVideoColors.shade(edge: VerticalDirection.up)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final facts = AdaptiveLayoutScope.of(context);
          final layout = PlaybackLayout.fromFacts(
            facts: facts,
            device: ref.watch(adaptiveDeviceProvider),
            containerSize: constraints.biggest,
            barWidth: constraints.maxWidth,
          );
          final compact = layout.containerSize.width < LiveWindow.pair || facts.window.textScaler.scale(14) > 21;
          // The leading pill is the shape's own way out: it names the shape
          // it sits in and leaves that one — the window fullscreen hands the
          // window back, the system fullscreen the screen — and never falls
          // into the other on the way, the way the bar's pair never does.
          final exit = PlayerGlassPill(
            child: PlayerBarButton(
              icon: switch (presentation) {
                PresentationMode.windowFullscreen => DsIcons.squareShrinkUpLeftDownRight,
                _ => DsIcons.minimize,
              },
              label: switch (presentation) {
                PresentationMode.windowFullscreen => t.player.windowFullscreenOff,
                _ => t.room.fullscreenOff,
              },
              autofocus: true,
              onPressed: () {
                _wake();
                _leave();
              },
            ),
          );
          // The name is inert: a fullscreen strip has no window of its own
          // to move.
          final title = Expanded(
            child: Text(
              detail?.video.title ?? t.common.moduleHuya,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.bodyStrong.copyWith(color: OnVideoColors.foreground),
            ),
          );
          if (!compact) {
            return Row(spacing: DsSpace.s8, children: [exit, title, clusterPill]);
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              Row(spacing: DsSpace.s8, children: [exit, title]),
              Align(alignment: AlignmentDirectional.centerEnd, child: clusterPill),
            ],
          );
        },
      ),
    );
  }

  /// The bar under the picture: the seek line over one control line — play
  /// and the sound leading it, the catalogues beside them while the width
  /// carries them and on the line above once it does not, and the fullscreen
  /// pair at the line's end, the picture's bottom-right corner.
  Widget _bar(BuildContext context) {
    final t = context.t;
    final controller = _controller;
    final handle = _handle;
    // The empty 56 px seat is the first-open shape — no transport has ever
    // spoken. A recovery re-open (a seek the engine would not take) runs
    // with a transport alive: folding the whole bar away mid-play, then
    // snapping it back up to ten seconds later, reads as the page dying.
    // The bar keeps its seat and stops taking taps until the walk lands.
    if (controller == null || handle == null || (!_playerReady && _transport == null)) {
      return const SizedBox(height: 56);
    }
    final tv = PlayerBarTier.tvOf(context);
    final presentation = ref.watch(roomPresentationProvider);
    final playing = _transport?.isPlaying ?? false;
    final position = _transport?.position ?? Duration.zero;
    final total = controller.duration > Duration.zero ? controller.duration : Duration.zero;
    final bar = LayoutBuilder(
      builder: (context, barConstraints) {
        final barWidth = barConstraints.maxWidth;
        final gap = tv ? DsSpace.s8 : DsSpace.s4;
        final control = PlayerBarTier.controlFootprint(context);
        final pip = presentation == PresentationMode.pip;
        // The bar's own width is the ladder's ruler, the one every surface
        // reads: the volume slider 96 px when the bar is roomy, 72 when it
        // bends, and gone under 480, where the mute and the wheel still carry
        // the sound.
        final volumeWidth = barWidth >= 720 ? 96.0 : (barWidth >= 480 ? 72.0 : null);
        // The catalogues: the rendition in force where the station offers
        // more than one, the pace, and the related list. The line is read
        // off the bar's own width — the words go first, then the line gives
        // way to the one above — so play stays the first control of the
        // bottom line and the fullscreen pair its last, whatever the width.
        final hasQuality = controller.qualities.length > 1;
        final qualityValue =
            controller.qualities.where((item) => item.id == controller.qualityId).firstOrNull?.label ??
            t.player.quality;
        final speedValue = playerRateLabel(controller.rate);
        // The list names itself, as every catalogue does: it is a list to
        // choose from, not a choice in force, and the video's own title is
        // no word to hang on a bar.
        final listValue = t.huya.related;
        final line = playerBarLine(
          barWidth: barWidth,
          gap: gap,
          // A video is one part: play has no step either side of it.
          fixed: [control, control, ?volumeWidth, if (_desktop && !pip) control, if (!pip) control],
          worded: [
            if (hasQuality) PlayerBarChoice.extentOf(context, qualityValue, compact: false),
            PlayerBarChoice.extentOf(context, speedValue, compact: false),
            PlayerBarChoice.extentOf(context, listValue, compact: false),
          ],
          glyphs: [
            if (hasQuality) PlayerBarChoice.extentOf(context, qualityValue, compact: true),
            PlayerBarChoice.extentOf(context, speedValue, compact: true),
            PlayerBarChoice.extentOf(context, listValue, compact: true),
          ],
        );
        final compact = !line.words;
        return PlayerBarRows(
          foldWidth: line.inline ? 0 : double.infinity,
          foldAbove: true,
          gap: gap,
          start: Row(
            spacing: gap,
            children: [
              PlayerBarButton(
                icon: playing ? DsIcons.pause : DsIcons.play,
                label: playing ? t.player.pause : t.player.play,
                onPressed: () {
                  _wake();
                  unawaited(_toggle());
                },
              ),
              // The bar owns the sound the way the live room's does: the mute
              // button and the slider beside it, the slider speaking past a mute.
              PlayerBarButton(
                label: _effectivelyMuted ? t.player.unmute : t.player.mute,
                icon: _effectivelyMuted ? DsIcons.volumeX : DsIcons.volume2,
                onPressed: () {
                  _wake();
                  unawaited(_toggleMute());
                },
              ),
              if (volumeWidth != null)
                SizedBox(
                  width: volumeWidth,
                  child: DsSlider(
                    value: _effectivelyMuted ? 0 : handle.volume,
                    style: const DsSliderStyle(
                      height: 24,
                      trackHeight: 4,
                      trackColor: OnVideoColors.track,
                      fillColor: OnVideoColors.foreground,
                      thumbColor: OnVideoColors.foreground,
                      thumbSize: 12,
                    ),
                    onChanged: (value) {
                      _wake();
                      unawaited(_setVolume(value));
                    },
                    semanticLabel: t.player.volume,
                  ),
                ),
            ],
          ),
          // The catalogues on the line the rule read for them; the scroll is
          // the net under a word that draws wider than it measured.
          middle: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: gap,
              children: [
                if (hasQuality)
                  PlayerBarChoice(
                    anchorKey: _qualityAnchor,
                    label: t.player.quality,
                    value: qualityValue,
                    icon: DsIcons.gauge,
                    selected: _openPanel == 'quality',
                    compact: compact,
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
                  compact: compact,
                  onPressed: () {
                    _wake();
                    setState(() => _openPanel = _openPanel == 'speed' ? null : 'speed');
                  },
                ),
                // The related list's chip: the same catalogue the page's rail
                // reads, hung off the bar so a change of video never leaves the
                // picture.
                PlayerBarChoice(
                  anchorKey: _listAnchor,
                  label: t.huya.related,
                  value: listValue,
                  icon: DsIcons.listVideo,
                  selected: _openPanel == 'list',
                  compact: compact,
                  onPressed: () {
                    _wake();
                    setState(() => _openPanel = _openPanel == 'list' ? null : 'list');
                  },
                ),
              ],
            ),
          ),
          end: Row(
            spacing: gap,
            children: [
              // The window verbs, the picture's bottom-right corner: the
              // desktop's window-fullscreen first, then the system fullscreen
              // the phone turns for. Neither stands in a small window, whose
              // way back rides its own chrome.
              if (_desktop && !pip)
                PlayerBarButton(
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
              // system's, never as the way out of the window's.
              if (!pip)
                PlayerBarButton(
                  icon: presentation == PresentationMode.fullscreen ? DsIcons.minimize : DsIcons.maximize,
                  label: presentation == PresentationMode.fullscreen ? t.room.fullscreenOff : t.room.fullscreenOn,
                  selected: presentation == PresentationMode.fullscreen,
                  onPressed: () {
                    _wake();
                    unawaited(_toggleFullscreen());
                  },
                ),
            ],
          ),
        );
      },
    );
    return PlayerControlBar(
      key: _barAnchor,
      child: AbsorbPointer(
        absorbing: !_playerReady,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s4,
          mainAxisSize: MainAxisSize.min,
          children: [
            ?_downloadPill(),
            _seekLine(controller, position: position, total: total),
            bar,
          ],
        ),
      ),
    );
  }

  /// The bar's first layer: the clocks at the line's ends and the station's
  /// own seek riding between them, a drag and a press seeking alike. The
  /// page's bar and the small window's chrome draw the same line.
  Widget _seekLine(HuyaVideoPlaybackController controller, {required Duration position, required Duration total}) {
    return PlayerSeekLayer.replay(
      position: position,
      duration: total,
      seekBar: VodSeekBar(
        position: position,
        duration: total,
        buffered: _transport?.buffer.ranges ?? const [],
        coverUrl: controller.video.cover.isEmpty ? null : controller.video.cover,
        onSeek: (seconds) => unawaited(controller.seek(Duration(milliseconds: (seconds * 1000).round()))),
      ),
    );
  }

  /// The desktop's small window: the shared chrome over the video's picture.
  /// The title beside the way back, the transport leading the bar and the
  /// sound after it, the video's own seek line running along the bottom edge
  /// above them — the queue's word on a download riding over that line, the
  /// way it does over the page's bar — and the pin at the bar's end. The
  /// picture underneath keeps every gesture it has on the page.
  Widget _smallWindowChrome(BuildContext context, double width, {required bool visible}) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final controller = _controller;
    final handle = _handle;
    final ready = _playerReady;
    final playing = _transport?.isPlaying ?? false;
    final position = _transport?.position ?? Duration.zero;
    final length = controller?.duration ?? Duration.zero;
    final total = length > Duration.zero ? length : Duration.zero;
    final pinTop = ref.watch(playbackSettingsProvider.select((settings) => settings.windowsPipAlwaysOnTop));
    final control = PlayerBarTier.controlFootprint(context);
    // The name's room: what the two corner pills and the window's insets
    // leave of the window.
    final nameMax = (width - 2 * control - 56).clamp(0, double.infinity).toDouble();
    // Play and pause: the bar's first control on a desktop's window, the
    // middle of the picture on a phone's.
    Widget transportButton({double? size, double? glyph}) => PlayerBarButton(
      icon: playing ? DsIcons.pause : DsIcons.play,
      label: playing ? t.player.pause : t.player.play,
      size: size,
      iconSize: glyph,
      onPressed: controller == null || !ready
          ? null
          : () {
              _wake();
              unawaited(_toggle());
            },
    );
    return PlayerPipChrome(
      visible: visible,
      width: width,
      control: control,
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
        // The page's own window cannot close itself: the video stops and the
        // small window hands the page back.
        _leave();
      },
      onWake: _wake,
      // The top bar is opaque: hand its drags to the window move the picture
      // already starts, so grabbing the title moves the window too.
      onDragStart: () {
        final window = ref.read(windowsPipWindowProvider);
        if (window != null) unawaited(window.startDragging());
      },
      identity: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: nameMax),
        child: Text(
          controller?.video.title ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.labelStrong.copyWith(color: OnVideoColors.foreground),
        ),
      ),
      leading: transportButton(),
      playPause: PlayerGlassPill(
        child: Padding(
          padding: const EdgeInsets.all(DsSpace.s8),
          child: transportButton(size: theme.sizes.lg, glyph: DsSpace.s24),
        ),
      ),
      verbs: [
        PlayerPipVerb(
          child: PlayerBarButton(
            label: _effectivelyMuted ? t.player.unmute : t.player.mute,
            icon: _effectivelyMuted ? DsIcons.volumeX : DsIcons.volume2,
            onPressed: handle == null
                ? null
                : () {
                    _wake();
                    unawaited(_toggleMute());
                  },
          ),
        ),
        // The level where the window is wide enough to trim it.
        if (handle != null && width >= 480)
          PlayerPipVerb(
            extent: 88,
            child: SizedBox(
              width: 88,
              child: DsSlider(
                value: _effectivelyMuted ? 0 : handle.volume,
                style: const DsSliderStyle(
                  height: 24,
                  trackHeight: 4,
                  trackColor: OnVideoColors.track,
                  fillColor: OnVideoColors.foreground,
                  thumbColor: OnVideoColors.foreground,
                  thumbSize: 12,
                ),
                onChanged: (value) {
                  _wake();
                  unawaited(_setVolume(value));
                },
                semanticLabel: t.player.volume,
              ),
            ),
          ),
      ],
      // The video's own line, how far it has run with the drag seeking, under
      // the queue's word on a download.
      progress: !ready || controller == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s4,
              children: [
                ?_downloadPill(),
                _seekLine(controller, position: position, total: total),
              ],
            ),
      onTogglePin: () {
        final next = !ref.read(playbackSettingsProvider).windowsPipAlwaysOnTop;
        unawaited(ref.read(playbackSettingsProvider.notifier).setWindowsPipAlwaysOnTop(value: next));
        // A refused pin is the window backend's event to report, not the
        // toggle's (the pause verb's net above is the rule) — the setting is
        // already committed either way (the vod player's own toggle keeps
        // the same net).
        unawaited(ref.read(desktopWindowHostProvider).setAlwaysOnTop(value: next).catchError((Object _) {}));
      },
      pinned: pinTop,
    );
  }
}

/// The video's own block: who posted it — their card, the way into their
/// page and the follow — then what it is, the station's figures for it, the
/// page's one verb (the download, kept here so it survives the strip settling
/// away), and what it is about.
final class _Info extends ConsumerStatefulWidget {
  const _Info({required this.video, required this.detail, required this.onUploader, this.onDownload});

  final HuyaVideo? video;
  final HuyaVideoDetail? detail;
  final ValueChanged<String> onUploader;
  final VoidCallback? onDownload;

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
    if (video == null) return const _InfoSkeleton();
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
        stat(DsIcon(DsIcons.clock, size: 14, color: colors.textSubtle), vodDurationText(video.duration)),
      if (video.channelName.isNotEmpty)
        stat(DsIcon(DsIcons.tag, size: 14, color: colors.textSubtle), video.channelName),
      if (video.publishedAt case final at?)
        stat(DsIcon(DsIcons.history, size: 14, color: colors.textSubtle), vodDateText(at)),
    ];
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
            if (hasUploader)
              DsButton(
                variant: followed ? DsButtonVariant.secondary : DsButtonVariant.primary,
                size: DsSize.sm,
                onPressed: () => unawaited(
                  ref.read(huyaFollowedUploadersProvider.notifier).toggle(video.uploaderId).catchError((Object _) {
                    if (context.mounted) {
                      showDsToast(context: context, title: t.favorites.followFailed, status: DsStatus.danger);
                    }
                  }),
                ),
                child: Text(followed ? t.huya.followedUp : t.huya.followUp),
              ),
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
        // The page's own verbs: the download the strip carries, kept here so
        // it survives the strip settling away, and the share beside it.
        if (widget.onDownload != null || video.id.isNotEmpty)
          Wrap(
            spacing: DsSpace.s8,
            runSpacing: DsSpace.s8,
            children: [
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
                  child: Text(t.vod.share),
                ),
            ],
          ),
        if (brief.isNotEmpty) VodFoldedText(text: brief),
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
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        SectionHeader(title: t.huya.related),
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
              child: VodVideoRow(video: video.asVideo(), compact: compact, onOpen: () => onOpen(video.id)),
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

/// The door a closed information column leaves at the stage's end edge: a
/// narrow upright tab, the room's immersive drawer door read on the video
/// page. The chevron points the way the column will come back from.
final class _ColumnDoor extends StatelessWidget {
  const _ColumnDoor({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return PositionedDirectional(
      top: 0,
      bottom: 0,
      end: 0,
      child: DsTooltip(
        message: t.huya.infoColumnShow,
        excludeFromSemantics: true,
        // Pressable, not a bare tap detector: after the viewer closes the
        // column with the focusable bar button, the remote and the Tab key
        // have to reach this door again — a door a keyboard cannot open
        // loses the column for good (the vod rail's door rule).
        child: DsPressable(
          onPressed: onOpen,
          semanticLabel: t.huya.infoColumnShow,
          expanded: false,
          builder: (context, states, child) {
            final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
            return DsFocusRing(
              focused: states.contains(WidgetState.focused),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: (lit ? colors.hover : colors.surface).withValues(alpha: 0.92),
                  border: BorderDirectional(
                    start: BorderSide(color: lit ? colors.accent.withValues(alpha: 0.45) : colors.border),
                  ),
                ),
                child: child,
              ),
            );
          },
          child: SizedBox(
            width: 28,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: DsSpace.s8,
              children: [
                DsIcon(DsIcons.chevronLeft, size: theme.sizes.iconSm, color: colors.textMuted),
                RotatedBox(
                  quarterTurns: 1,
                  child: Text(
                    t.huya.infoColumn,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.small.copyWith(color: colors.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The video's more container's content, the room's own shape: what the
/// panel does as a round tile over one list of settings. The bar keeps the
/// verbs that live on it — cast, the small window, the pace — and the
/// container carries what has no bar: the download, the timer that ends a
/// long video by itself, and the auto-hide pace, the setting the bar already
/// obeys. The screenshot rides the picture's right-edge cluster, not here.
final class _HuyaMoreContent extends ConsumerWidget {
  const _HuyaMoreContent({this.onDownload});

  /// Hands the video to the download queue; null hides the tile.
  final VoidCallback? onDownload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    // The module's own settings: the timer and the pace this page reads and
    // writes are huya's, not the room's.
    final settings = ref.watch(modulePlaybackSettingsProvider(PlayerModule.huya));
    final sleepMinutes = ref.watch(sleepTimerProvider).minutes;
    // The picks run on a panel of their own, once this container is gone, so
    // they hold the notifiers.
    final playback = ref.read(modulePlaybackSettingsProvider(PlayerModule.huya).notifier);
    final sleep = ref.read(sleepTimerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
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
        DsListSection(
          children: [
            // A long video ends itself; the choices stand on a panel of their
            // own — the room's ASMR panel stays with the room.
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
