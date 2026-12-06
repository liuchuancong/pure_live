import 'dart:async' show Future, StreamSubscription, Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flame_barrage/flame_barrage.dart' show BarrageController, BarrageItem, EmojiAtlas, FlameBarrageWidget;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:live_device/live_device.dart'
    show PlatformScreenAwakeService, PlatformScreenOrientationService, ScreenAwakeService, ScreenOrientationService;
import 'package:live_net/live_net.dart' show ClientProfile;
import 'package:live_sites/live_sites.dart' show LiveMessage, LiveMessageQuery, LiveRetraction, SiteIds;
import 'package:live_vod/live_vod.dart' show DouyuVodVideo, SoopArchivePart;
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
import 'package:media_core_danmaku/media_core_danmaku.dart' show DanmakuPlayerBinding;

import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart';
import 'package:pure_live/features/account/account.dart' show accountsProvider;
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/archive/archive_navigation.dart';
import 'package:pure_live/modules/live/archive/archive_playback.dart';
import 'package:pure_live/modules/live/archive/archive_progress.dart';
import 'package:pure_live/modules/live/archive/archive_replay_download.dart' show ArchiveReplayDownloadFailure;
import 'package:pure_live/modules/live/archive/archive_replay_download_controller.dart'
    show ArchiveReplayDownloadPhase, archiveReplayDownloadProvider;
import 'package:pure_live/modules/live/archive/douyu_archive_controller.dart';
import 'package:pure_live/modules/live/archive/huya_archive_controller.dart';
import 'package:pure_live/modules/live/archive/soop_archive_controller.dart';
import 'package:pure_live/modules/live/room/player/sleep_timer.dart' show SleepTimerController, sleepTimerProvider;
import 'package:pure_live/modules/vod/widgets/vod_picture_gestures.dart' show VodPictureGestures, VodTapSide;
import 'package:pure_live/modules/vod/widgets/vod_player_chrome.dart' show VodGestureKind, VodGestureTip, VodSeekBar;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show vodDurationText;
import 'package:pure_live/shared/player/player_danmaku_list_panel.dart';
import 'package:pure_live/shared/shared.dart';

/// A recording's player: the kernel's own handle over the archive
/// controller, the picture with its busy and failure overlays, and the
/// chrome the other players wear — the strip and the overlay bar on the
/// station's auto-hide clock, the presentation modes, the stream's figures,
/// and the parts when the broadcast spans more than one.
final class ArchivePlayerPage extends ConsumerStatefulWidget {
  /// Builds the page for [request]; null renders the failure the walk
  /// without a seed deserves.
  const ArchivePlayerPage({this.request, super.key});

  /// The recording and the invoking room's callbacks.
  final ArchivePlayerRequest? request;

  @override
  ConsumerState<ArchivePlayerPage> createState() => _ArchivePlayerPageState();
}

final class _ArchivePlayerPageState extends ConsumerState<ArchivePlayerPage> with WidgetsBindingObserver, RouteAware {
  PlayerHandle? _handle;

  ArchivePlaybackController? _controller;
  String? _trayArchiveSignature;
  bool _disposed = false;
  bool _starting = false;
  bool _startFailed = false;

  /// The flying layer's engine, carried pause and seek by the binding: a
  /// recording's comments follow its own timeline, unlike a live room's.
  final BarrageController _barrage = BarrageController();
  DanmakuPlayerBinding? _danmakuBinding;
  StreamSubscription<LiveMessage>? _messagesSub;
  StreamSubscription<LiveRetraction>? _retractionsSub;

  static final ChangeTracker _idle = ChangeTracker();

  /// The kernel, read once the state exists: the dispose path needs it and
  /// a provider read there throws.
  PlayerKernel? _kernel;

  /// The transport snapshot the bar and the hide clock read; the handle's
  /// stream feeds it, the way the other players' pages keep theirs.
  PlayerTransportState? _transport;
  StreamSubscription<PlayerTransportState>? _transportSub;
  StreamSubscription<GeometryState>? _geometrySub;

  /// The picture's own shape, from the engine's geometry: the fullscreen and
  /// compact-window drivers shape their surfaces from it.
  double _aspectRatio = 16 / 9;

  /// The overlay chrome's idle clock: it reads the station's own
  /// controlsAutoHideSeconds, whose zero is 常显.
  bool _controlsVisible = false;
  Timer? _hideTimer;

  /// The watching lock, the room's own rule: locked, the strip, the bar and
  /// the picture's gestures all stand down, and the unlock pill on the
  /// picture's right edge is the only thing left to press.
  bool _locked = false;

  /// The immersive parts catalogue: the chip it hangs from, the bar it
  /// floats above, and whether it stands open.
  final GlobalKey _partsAnchor = GlobalKey();
  final GlobalKey _barAnchor = GlobalKey();
  final GlobalKey _qualityAnchor = GlobalKey();
  final GlobalKey _speedAnchor = GlobalKey();
  final GlobalKey _danmakuListAnchor = GlobalKey();
  final GlobalKey _danmakuSettingsAnchor = GlobalKey();
  bool _partsOpen = false;

  /// The explicit resume point survives a failed open that reset the engine.
  Duration? _openResume;

  /// The bar panel standing now (quality, speed); a tap anywhere else puts
  /// it away.
  String? _openPanel;

  /// The page's own mute, the bar button's state; the slider speaks past it.
  bool _muted = false;

  /// The small-window switch, followed through a manual listener: the
  /// leaving page reads its own field, not `ref`.
  bool _floatWindowOn = false;

  /// Whether this window is the app's primary — the mini window belongs to
  /// it alone. Read once; a window's primality never changes.
  bool _primaryWindow = true;

  /// The engine backend the viewer chose; dispose reads its own field.
  String _kernelBackendId = '';

  /// The module write a volume drag is waiting to settle into: a drag
  /// speaks many ticks and the store needs the last word, not every word.
  Timer? _volumeSave;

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

  /// Holds the display awake exactly while the recording plays and the
  /// preference allows it.
  bool _screenHeld = false;
  final ScreenAwakeService _screenAwake = const PlatformScreenAwakeService();
  final ScreenOrientationService _screenOrientation = const PlatformScreenOrientationService();

  /// The background's gate: a paused app pauses the recording, unless the
  /// small window is what carries it.
  BackgroundPlaybackGate? _backgroundGate;
  PlayerId? _backgroundPausedHandleId;

  // Captured while the page is alive; `ref` is refused by the time dispose
  // runs, and the leaving page must still exit its presentation mode.
  late final RoomPresentationController _presentationNotifier;

  /// Cached in [initState]: Riverpod 3 refuses `ref` reads once the element
  /// is unmounting, and a dispose that throws there leaks the playing
  /// engine and every stream subscription it never got to cancel.
  late final AudioArbiterController _audioArbiter;

  /// The sleep timer this page owns while it stands: its fire stops this
  /// recording, and leaving disarms it.
  late final SleepTimerController _sleepTimerNotifier;

  /// The route this page watches, so a covering player page popping off
  /// hands the sleep timer's fire back ([_onSleepFire]).
  RouteObserver<ModalRoute<void>>? _routeObserver;
  ModalRoute<void>? _observedRoute;

  /// The presentation mode, followed through a manual listener for the same
  /// reason: the leaving page reads its own field, not `ref`.
  PresentationMode _presentationMode = PresentationMode.normal;

  bool get _desktop =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux);

  /// The rate ladder the bar lists; the keyboard walks it step by step.
  static const _speedChoices = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  /// The page's hold on the app's sound: opening a replay hushes a live
  /// window or the music engine the viewer left running. The pause verb
  /// reads the field, so a hush lands on whatever engine the page holds.
  void _holdSound() {
    unawaited(
      ref
          .read(audioArbiterProvider.notifier)
          .claim(AudioOwner(AudioOwnerKind.archive, _soundId()), () => Future<void>.value(_handle?.pause())),
    );
  }

  /// The replay's identity in the sound table.
  String _soundId() {
    final request = widget.request;
    return request == null ? 'archive' : (request.douyu?.id ?? request.huya?.id ?? request.soop?.id ?? request.title);
  }

  @override
  void initState() {
    super.initState();
    _presentationNotifier = ref.read(roomPresentationProvider.notifier);
    _audioArbiter = ref.read(audioArbiterProvider.notifier);
    _floatWindowOn = ref.read(playbackSettingsProvider).floatWindow;
    ref.listenManual(playbackSettingsProvider, (_, next) => _floatWindowOn = next.floatWindow);
    _primaryWindow = ref.read(isPrimaryWindowProvider);
    _kernelBackendId = ref.read(playerKernelBackendProvider).id;
    ref.listenManual(roomPresentationProvider, (_, next) => _presentationMode = next, fireImmediately: true);
    // The sleep timer must stop this recording, not some global notion of one.
    _sleepTimerNotifier = ref.read(sleepTimerProvider.notifier);
    // A timer armed with no player alive (the settings' ASMR dialog) dies
    // here: this page owns the fire now and inherits no leftover.
    Timer.run(() => _sleepTimerNotifier.start(null));
    _sleepTimerNotifier.onFire_ = _onSleepFire;
    _kernel = ref.read(playerKernelProvider);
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
    if (route is ModalRoute<void> && route != _observedRoute) {
      // The field is not promoted by flow analysis, so name the type.
      // ignore: omit_local_variable_types
      final RouteObserver<ModalRoute<void>> observer = _routeObserver ?? ref.read(routeObserverProvider);
      _routeObserver = observer;
      observer.unsubscribe(this);
      _observedRoute = route;
      observer.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    // Fully uncovered again: the player page that covered this one took the
    // fire slot down with it, and this page owns the timer's fire from here
    // (a callback registration only — no countdown rides on it).
    if (mounted && !_disposed) _sleepTimerNotifier.onFire_ = _onSleepFire;
  }

  /// Attaches the kernel's handle, builds the recording's own controller
  /// over it, and opens where the viewer last walked. A retry that lost its
  /// controller passes the partial handle's position so the fresh controller
  /// does not fall back to an older checkpoint.
  Future<void> _start({Duration? resume}) async {
    final request = widget.request;
    final kernel = _kernel;
    if (request == null || kernel == null || _disposed || _starting) return;
    _openResume = resume != null && resume > Duration.zero ? resume : null;
    _starting = true;
    if (mounted) setState(() {});
    try {
      // A failed first attempt may have created a handle before its controller
      // existed. Release that half-session before creating another decoder.
      if (_controller == null) _discardPartialHandle();
      final handle = await kernel.create(
        config: const PlayerConfig(name: 'archive'),
        preferredBackend: ref.read(playerKernelBackendProvider).id,
      );
      if (_disposed) {
        unawaited(silencePlayer(handle));
        unawaited(kernel.release(handle.id));
        return;
      }
      _handle = handle;
      _holdSound();
      final http = ref.read(networkFactoryProvider).create(profile: ClientProfile.api);
      final soop = request.soop;
      final huya = request.huya;
      final douyu = request.douyu;
      if (soop != null) {
        _controller = SoopArchiveController(
          http: http,
          session: handle,
          recording: soop,
          progress: ArchiveProgress(),
          cookie: _soopCookie(),
          ownsSession: false,
          initialVolume: ref.read(modulePlaybackSettingsProvider(PlayerModule.archive)).volume,
        );
      } else if (huya != null) {
        _controller = HuyaArchiveController(
          http: http,
          session: handle,
          video: huya,
          progress: ArchiveProgress(),
          initialVolume: ref.read(modulePlaybackSettingsProvider(PlayerModule.archive)).volume,
        );
      } else if (douyu != null) {
        _controller = DouyuArchiveController(
          http: http,
          session: handle,
          video: douyu,
          progress: ArchiveProgress(),
          cookie: _douyuCookie(),
          initialVolume: ref.read(modulePlaybackSettingsProvider(PlayerModule.archive)).volume,
        );
      }
      final controller = _controller;
      if (controller == null) throw StateError('Archive request has no playable source');
      controller.addListener(_onArchiveControllerChanged);
      _trayArchiveSignature = _archiveTraySignature();
      _wireDanmaku(controller, handle);
      _bind(handle);
      // A playing mini window belongs to the recording the viewer just
      // left; a new one here supersedes it (its close path checkpoints the
      // old).
      FloatingVideoWindow.dismiss();
      setState(() {});
      final recordingId = request.soop?.id ?? request.huya?.id ?? request.douyu?.id;
      if (recordingId == null) throw StateError('Archive request has no recording id');
      await controller.open(recordingId, start: resume);
      if (_disposed || !mounted) return;
      // Controllers report open failures through [error] instead of throwing.
      if (controller.error == null) _openResume = null;
      setState(() => _startFailed = controller.error != null);
    } on Object {
      if (!_disposed && mounted) setState(() => _startFailed = true);
    } finally {
      if (!_disposed && mounted) {
        setState(() => _starting = false);
      } else {
        _starting = false;
      }
    }
  }

  String _archiveTraySignature() {
    final controller = _controller;
    if (controller == null) return 'idle';
    final parts = controller.segments.map((part) => part.id).join(',');
    return '${controller.video?.id ?? ''}|$parts|${controller.busy}|${controller.error}';
  }

  void _onArchiveControllerChanged() {
    if (!mounted) return;
    final signature = _archiveTraySignature();
    if (signature == _trayArchiveSignature) return;
    _trayArchiveSignature = signature;
    setState(() {});
  }

  /// Releases a handle left behind by an attempt that never built a
  /// controller, including its streams and danmaku binding.
  void _discardPartialHandle() {
    final handle = _handle;
    if (handle == null) return;
    _handle = null;
    _transport = null;
    _backgroundPausedHandleId = null;
    unawaited(_messagesSub?.cancel() ?? Future<void>.value());
    unawaited(_retractionsSub?.cancel() ?? Future<void>.value());
    unawaited(_danmakuBinding?.dispose() ?? Future<void>.value());
    unawaited(_transportSub?.cancel() ?? Future<void>.value());
    unawaited(_geometrySub?.cancel() ?? Future<void>.value());
    _messagesSub = null;
    _retractionsSub = null;
    _danmakuBinding = null;
    _transportSub = null;
    _geometrySub = null;
    _barrage.clear();
    if (_presentationMode != PresentationMode.normal) {
      unawaited(_presentationNotifier.exit(handle.id));
    }
    unawaited(silencePlayer(handle));
    final kernel = _kernel;
    if (kernel != null) unawaited(kernel.release(handle.id));
  }

  /// The failure overlay's one retry path: reopen a living controller, or
  /// rebuild the whole session when the first attempt never produced one.
  Future<void> _retry() async {
    if (_starting || _disposed) return;
    final request = widget.request;
    final id = request?.soop?.id ?? request?.huya?.id ?? request?.douyu?.id;
    if (id == null) return;
    final controller = _controller;
    if (controller == null) {
      var position = _transport?.position ?? _handle?.position ?? Duration.zero;
      if (position <= Duration.zero) position = _openResume ?? position;
      await _start(resume: position > Duration.zero ? position : null);
      return;
    }
    if (controller.busy) return;
    var position = controller.position;
    if (position <= Duration.zero) position = _openResume ?? position;
    try {
      await controller.open(id, start: position > Duration.zero ? position : null);
      if (!_disposed && mounted && controller.error == null) {
        _openResume = null;
        setState(() => _startFailed = false);
      }
    } on Object {
      if (!_disposed && mounted) setState(() => _startFailed = true);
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
        // The tick lands in the field either way — the stream speaks on every
        // position change. A rebuild is only wanted where the tick is visible:
        // the bar's clock and slider while the chrome is up, and the moment
        // playing flips (the paused badge, the hide clock's own stop).
        final wasPlaying = _transport?.isPlaying ?? false;
        _transport = state;
        if (_controlsVisible || wasPlaying != state.isPlaying) {
          setState(() {});
        }
        if (state.isPlaying && wasPlaying != state.isPlaying) _scheduleHide();
      },
      onError: (Object _) {
        // A dead transport stream would strand the chrome on its last
        // state — the bar and the clock stop moving with no word of why
        // (the huya vod page's own wiring is this page's shape; the
        // engine's errors that matter arrive as adapter events, handled
        // elsewhere).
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
        // freeze the huya vod page's own geometry subscription guards against.
      },
    );
  }

  /// Feeds the flying layer from the recording's own comment timeline: the
  /// controller's messages arrive already gated by the clock, the binding
  /// carries the transport's pause, seek and speed into the engine, and a
  /// retraction empties the frame a seek just left.
  void _wireDanmaku(ArchivePlaybackController controller, PlayerHandle handle) {
    unawaited(_messagesSub?.cancel() ?? Future<void>.value());
    unawaited(_retractionsSub?.cancel() ?? Future<void>.value());
    unawaited(_danmakuBinding?.dispose() ?? Future<void>.value());
    _barrage.clear();
    _danmakuBinding = DanmakuPlayerBinding.forHandle(controller: _barrage, handle: handle)..attach();
    _messagesSub = controller.messages.listen(
      (message) {
        if (_disposed || message.text.isEmpty) return;
        final color = message.effectiveColor;
        // Items carry no type: the engine's classic form on the record —
        // enter at the right edge, scroll left — the recording's comments are
        // the playback's own motion, never a pinned lane.
        _barrage.send(
          BarrageItem(
            content: message.text,
            id: message.messageId.isEmpty ? null : message.messageId,
            textColor: Color.fromARGB(255, color.r, color.g, color.b),
          ),
        );
      },
      onError: (Object _) {
        // A dead message stream would strand the flying layer on its last
        // comment with no word of why — the same silent freeze the page's
        // own transport subscription guards against.
      },
    );
    _retractionsSub = controller.retractions.listen(
      (_) {
        if (!_disposed) _barrage.retractWhere((_) => true);
      },
      onError: (Object _) {
        // A retraction stream that dies would leave the seek's stale frames
        // on the flying layer with no word of why — the same silent freeze
        // the page's own transport subscription guards against.
      },
    );
  }

  /// The viewer's SOOP login, the same credential the live site uses.
  String _soopCookie() {
    try {
      final credential = ref.read(accountsProvider).credentials[SiteIds.soop];
      if (credential == null) return '';
      return credential.cookies.entries.map((entry) => '${entry.key}=${entry.value}').join('; ');
    } on Object {
      return '';
    }
  }

  /// The viewer's Douyu login, the credential the replay's permission
  /// tiers read.
  String _douyuCookie() {
    try {
      final credential = ref.read(accountsProvider).credentials[SiteIds.douyu];
      if (credential == null) return '';
      return credential.cookies.entries.map((entry) => '${entry.key}=${entry.value}').join('; ');
    } on Object {
      return '';
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _backgroundGate?.handleLifecycle(state);
  }

  @override
  void dispose() {
    _disposed = true;
    // 返回时悬浮播放，the video pages' share of the live room's rule: a
    // playing replay leaves into the in-app mini window instead of dying,
    // and this page's engine is torn down right behind the handoff.
    if (_floatOnExitReady()) unawaited(_floatOnExit());
    _audioArbiter.release(AudioOwner(AudioOwnerKind.archive, _soundId()));
    _tipTimer?.cancel();
    _hideTimer?.cancel();
    _keySeekTimer?.cancel();
    // A pending save reads `ref`, which is dead by now.
    _volumeSave?.cancel();
    // The awake lock is the app's global: the sibling players release it on
    // the way out, and a page that leaves it held keeps the screen on until
    // some other player happens to drop it.
    unawaited(_screenAwake.disable().catchError((Object _) {}));
    _screenHeld = false;
    // The fire slot is one callback on the app-scope timer, and a page this
    // one replaced arms its own before this late dispose runs: only take
    // the slot down when it still holds this page's word.
    if (identical(_sleepTimerNotifier.onFire_, _onSleepFire)) {
      _sleepTimerNotifier.onFire_ = null;
    }
    Timer.run(() => _sleepTimerNotifier.start(null));
    // A page leaving while a mode owns the window takes the mode with it.
    final handle = _handle;
    if (handle != null && _presentationMode != PresentationMode.normal) {
      unawaited(_presentationNotifier.exit(handle.id));
    }
    unawaited(_messagesSub?.cancel() ?? Future<void>.value());
    unawaited(_retractionsSub?.cancel() ?? Future<void>.value());
    unawaited(_danmakuBinding?.dispose() ?? Future<void>.value());
    unawaited(_transportSub?.cancel() ?? Future<void>.value());
    unawaited(_geometrySub?.cancel() ?? Future<void>.value());
    _barrage.dispose();
    final controller = _controller;
    final kernel = _kernel;
    // The walk reports its own retirement: the progress save and the
    // native release together, because the invoking room may only resume
    // once the decoder is really gone.
    var retirement = Future<void>.value();
    if (controller != null) {
      controller
        ..removeListener(_onArchiveControllerChanged)
        ..dispose();
      retirement = controller.retirement;
    }
    if (handle != null && kernel != null) {
      unawaited(silencePlayer(handle));
      retirement = Future.wait<void>([retirement, kernel.release(handle.id)]).then((_) {});
    }
    widget.request?.arguments.onRetire?.call(retirement);
    _routeObserver?.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    _backgroundGate?.dispose();
    _backgroundGate = null;
    super.dispose();
  }

  /// Shows [kind]'s answer over the picture for a moment.
  void _tip(VodGestureKind kind, String value, {String? note}) {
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

  Future<void> _toggle() async {
    await _controller?.togglePlayPause();
  }

  Future<void> _step(int seconds) async {
    final controller = _controller;
    if (controller == null) return;
    final target = controller.position + Duration(seconds: seconds);
    await controller.seek(target);
    _openResume = null;
    _tip(
      seconds < 0 ? VodGestureKind.seekBack : VodGestureKind.seekForward,
      vodDurationText(target.isNegative ? Duration.zero : target),
      note: seconds > 0 ? '+$seconds' : '$seconds',
    );
  }

  /// The keyboard's way through the seek: a held arrow keeps stepping, and
  /// each step in a row is bigger.
  void _keySeek(int direction) {
    final count = _keySeekSteps + 1;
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

  /// A horizontal drag walks the recording: a full sweep is the whole length.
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
      _openResume = null;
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
    unawaited(handle.setVolume(next));
    _holdTip(VodGestureKind.volume, '${(next * 100).round()}%');
  }

  void _onWheel(double delta) {
    final handle = _handle;
    if (handle == null) return;
    final next = (handle.playbackStream.value.volume - delta.sign * 0.05).clamp(0.0, 1.0);
    unawaited(handle.setVolume(next));
    _tip(VodGestureKind.volume, '${(next * 100).round()}%');
  }

  /// A hold runs the picture faster until the finger lifts.
  void _onHold(bool down) {
    final handle = _handle;
    final controller = _controller;
    if (handle == null || controller == null) return;
    if (down) {
      unawaited(handle.setRate(3));
      _holdTip(VodGestureKind.speed, playerRateLabel(3));
    } else {
      unawaited(handle.setRate(controller.rate));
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

  /// The overlay chrome's clock: a pointer awake or a paused recording holds
  /// it, an idle one settles it after the station's own seconds, whose zero
  /// is 常显.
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
    if (!_locked && _partsOpen) setState(() => _partsOpen = false);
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
    if (_partsOpen || _openPanel != null || !(_transport?.isPlaying ?? false)) return;
    final seconds = ref.read(modulePlaybackSettingsProvider(PlayerModule.archive)).controlsAutoHideSeconds;
    // The setting's zero is 常显: the chrome never hides on idle while the
    // recording plays.
    if (seconds <= 0) return;
    _hideTimer = Timer(Duration(seconds: seconds), () {
      if (mounted && !_partsOpen && _openPanel == null && (_transport?.isPlaying ?? false)) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  /// Holds the display awake exactly while the recording plays and the
  /// preference allows it.
  void _syncScreenWake(bool hold) {
    if (hold == _screenHeld) return;
    _screenHeld = hold;
    unawaited((hold ? _screenAwake.enable() : _screenAwake.disable()).catchError((Object _) {}));
  }

  /// The sleep timer's end: the recording pauses where it stands, said with
  /// the room's own toast.
  void _onSleepFire() {
    unawaited(_handle?.pause() ?? Future<void>.value());
    if (mounted) showDsToast(context: context, title: context.t.player.sleepDone);
  }

  /// Keeps the frame the recording is showing in the viewer's screenshot
  /// folder, and says how it went — a capture that fails silently reads as a
  /// dead button.
  Future<void> _screenshot() async {
    final handle = _handle;
    if (handle == null) return;
    final file = await capturePlayerFrame(handle, ref.read(appPathsProvider).screenshots, prefix: 'pure_live_archive');
    if (!mounted) return;
    final t = context.t;
    showDsToast(
      context: context,
      title: file == null ? t.player.screenshotFailed : t.player.screenshotSaved(name: file.uri.pathSegments.last),
      status: file == null ? DsStatus.danger : DsStatus.success,
    );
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

  /// Fetches the walking rendition to the finished-videos folder: an m3u8
  /// playlist is walked segment by segment into one file, a plain stream is
  /// taken as it comes. A refusal (an encrypted replay, a broken read)
  /// lands in the same toasts every other download reports through.
  Future<void> _startDownload() async {
    final handle = _handle;
    final source = handle?.source;
    if (handle == null || source == null) return;
    final t = context.t;
    await ref
        .read(archiveReplayDownloadProvider.notifier)
        .start(source: source, title: widget.request?.title ?? 'replay');
    if (!mounted) return;
    final download = ref.read(archiveReplayDownloadProvider);
    if (download.phase == ArchiveReplayDownloadPhase.done) {
      showDsToast(
        context: context,
        title: t.player.downloadDone(name: download.fileName),
        status: DsStatus.success,
      );
    } else if (download.phase == ArchiveReplayDownloadPhase.failed) {
      showDsToast(
        context: context,
        title: switch (download.error) {
          ArchiveReplayDownloadFailure.encrypted ||
          ArchiveReplayDownloadFailure.playlist => t.room.replayDownloadUnsupported,
          ArchiveReplayDownloadFailure.network || null => t.settings.downloadStatusFailed,
        },
        status: DsStatus.danger,
      );
    }
  }

  /// Confirms the loss of a running take before the panel closes and stops it.
  Future<void> _confirmCancelDownload(BuildContext context) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.player.download,
      description: t.settings.downloadCancelled,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    Navigator.of(context).pop();
    await _cancelDownload();
  }

  /// Takes the running download's press as the way to stop it.
  Future<void> _cancelDownload() => ref.read(archiveReplayDownloadProvider.notifier).cancel();

  /// Hands the recording to the floating mini window and leaves: the window
  /// opens its own handle from this one's source at the position it stood
  /// at, while the page pops back. The expand button re-opens this route
  /// with the same request — the walk's own progress store resumes from the
  /// handoff, and the minutes the window played past it are the one thing a
  /// handoff cannot carry back (the site's part key is the controller's).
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
        widget.request != null &&
        _presentationMode == PresentationMode.normal &&
        (_transport?.isPlaying ?? false);
  }

  /// The dispose-side share of [_enterMiniWindow]: the same handoff, built
  /// from the page's own request, without the pop — the leave is the thing
  /// already happening.
  Future<void> _floatOnExit() async {
    final handle = _handle;
    final source = handle?.source;
    final request = widget.request;
    if (handle == null || source == null || request == null) return;
    final ok = await FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: request.title,
        module: AppModule.live,
        resume: handle.position,
        rate: handle.rate,
        muted: handle.muted,
        open: (kernel) => kernel.create(
          source: source,
          config: PlayerConfig(name: 'floating-video', playbackRate: handle.rate, muted: handle.muted),
          preferredBackend: _kernelBackendId,
        ),
        onClose: (position, {required reopen, duration = Duration.zero, completed = false}) {
          if (reopen) {
            final root = rootNavigatorKey.currentContext;
            if (root != null && root.mounted) {
              unawaited(root.push(RouteNames.archivePlayer, extra: request));
            }
          }
        },
      ),
    );
    if (!ok) return;
    unawaited(silencePlayer(handle));
  }

  Future<void> _enterMiniWindow() async {
    final handle = _handle;
    final source = handle?.source;
    final request = widget.request;
    if (handle == null || source == null || request == null) return;
    _wake();
    final backend = ref.read(playerKernelBackendProvider).id;
    final ok = await FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: request.title,
        module: AppModule.live,
        resume: handle.position,
        rate: handle.rate,
        muted: handle.muted,
        open: (kernel) => kernel.create(
          source: source,
          config: PlayerConfig(name: 'floating-video', playbackRate: handle.rate, muted: handle.muted),
          preferredBackend: backend,
        ),
        onClose: (position, {required reopen, duration = Duration.zero, completed = false}) {
          if (reopen) {
            final root = rootNavigatorKey.currentContext;
            if (root != null && root.mounted) {
              unawaited(root.push(RouteNames.archivePlayer, extra: request));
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

  void _leave() {
    // Escape unwinds the player's own layers before the route or presentation
    // mode: parts first, then whichever ordinary panel is standing.
    if (_partsOpen || _openPanel != null) {
      setState(() {
        if (_partsOpen) {
          _partsOpen = false;
        } else {
          _openPanel = null;
        }
      });
      _scheduleHide();
      return;
    }
    final handle = _handle;
    // A phone's picture-in-picture window floats over the page; leaving the
    // page is the way out of it (the system owns its own close).
    if (handle != null &&
        ref.read(roomPresentationProvider.notifier).modeOwnsWindow(ref.read(roomPresentationProvider))) {
      unawaited(ref.read(roomPresentationProvider.notifier).exit(handle.id));
      return;
    }
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  /// One keyboard action map for every archive layout. Pointer gestures and
  /// bar controls call these same verbs, so a shortcut never grows a second
  /// implementation of play, seek, speed, sound or leaving.
  Map<SingleActivator, VoidCallback> _keyboardBindings({required bool full, required double volumeStep}) {
    void nudgeVolume(double delta) {
      final handle = _handle;
      if (handle == null) return;
      _wake();
      final next = (handle.volume + delta).clamp(0.0, 1.0);
      _tip(VodGestureKind.volume, '${(next * 100).round()}%');
      unawaited(_setVolume(next));
    }

    return {
      const SingleActivator(LogicalKeyboardKey.escape): _leave,
      if (!_isTv)
        const SingleActivator(LogicalKeyboardKey.keyI): () => ref.read(playerStatsVisibleProvider.notifier).toggle(),
      if (full) ...{
        // A remote cannot tap the picture to raise the chrome, so its
        // transport keys wake the chrome they drive.
        const SingleActivator(LogicalKeyboardKey.space): () {
          _wake();
          unawaited(_toggle());
        },
        const SingleActivator(LogicalKeyboardKey.keyF): () {
          _wake();
          unawaited(_toggleFullscreen());
        },
        const SingleActivator(LogicalKeyboardKey.f11): () {
          _wake();
          unawaited(_toggleFullscreen());
        },
        // While the bar is down a TV's arrows and OK have nothing to move
        // through, so they raise it; while it is up they stay with focus.
        if (_isTv && !_controlsVisible) ...{
          const SingleActivator(LogicalKeyboardKey.arrowUp): _wake,
          const SingleActivator(LogicalKeyboardKey.arrowDown): _wake,
          const SingleActivator(LogicalKeyboardKey.arrowLeft): _wake,
          const SingleActivator(LogicalKeyboardKey.arrowRight): _wake,
          const SingleActivator(LogicalKeyboardKey.select): _wake,
        },
        if (!_isTv) const SingleActivator(LogicalKeyboardKey.arrowUp): () => nudgeVolume(volumeStep),
        if (!_isTv) const SingleActivator(LogicalKeyboardKey.arrowDown): () => nudgeVolume(-volumeStep),
        // A held arrow keeps stepping, and each step in a row is bigger.
        if (!_isTv)
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
            _wake();
            _keySeek(-1);
          },
        if (!_isTv)
          const SingleActivator(LogicalKeyboardKey.arrowRight): () {
            _wake();
            _keySeek(1);
          },
        if (!_isTv)
          const SingleActivator(LogicalKeyboardKey.comma): () {
            _wake();
            unawaited(_stepSpeed(-1));
          },
        if (!_isTv)
          const SingleActivator(LogicalKeyboardKey.period): () {
            _wake();
            unawaited(_stepSpeed(1));
          },
        if (!_isTv)
          const SingleActivator(LogicalKeyboardKey.keyM): () {
            _wake();
            unawaited(_toggleMute());
          },
      },
    };
  }

  /// The page's own mute; the slider un-mutes by speaking.
  Future<void> _toggleMute() async {
    final handle = _handle;
    if (handle == null) return;
    final next = !_muted;
    setState(() => _muted = next);
    await handle.setMute(muted: next);
  }

  Future<void> _setVolume(double value) async {
    final handle = _handle;
    if (handle == null) return;
    if (_muted) setState(() => _muted = false);
    await handle.setVolume(value);
    // The module remembers it: the next recording opens here. A drag lands
    // its first word at once — leaving mid-drag still remembers roughly
    // here — then waits out the ticks and writes where the drag settled.
    final save = _volumeSave;
    if (save == null) {
      unawaited(ref.read(modulePlaybackSettingsProvider(PlayerModule.archive).notifier).setVolume(value));
    }
    _volumeSave?.cancel();
    _volumeSave = Timer(const Duration(milliseconds: 800), () {
      _volumeSave = null;
      unawaited(ref.read(modulePlaybackSettingsProvider(PlayerModule.archive).notifier).setVolume(value));
    });
  }

  Widget _withTrayPlayback(Widget child) {
    return TrayPlaybackBinding(
      sessionId: 'archive:${_soundId()}',
      module: AppModule.live,
      snapshot: (_) {
        final controller = _controller;
        final handle = _handle;
        final request = widget.request;
        if (!mounted ||
            _disposed ||
            _starting ||
            _startFailed ||
            request == null ||
            controller == null ||
            controller.error != null ||
            handle?.source == null) {
          return null;
        }
        final title = request.title.trim().isEmpty ? (controller.video?.title ?? '') : request.title;
        if (title.isEmpty) return null;
        final parts = controller.segments;
        final hasParts = parts.length > 1;
        final current = controller.video?.id;
        final index = parts.indexWhere((part) => part.id == current);
        return TrayPlaybackSnapshot(
          title: title,
          playing: _transport?.isPlaying ?? false,
          muted: _muted,
          actions: {
            TrayPlaybackAction.show,
            TrayPlaybackAction.togglePlay,
            TrayPlaybackAction.mute,
            TrayPlaybackAction.screenshot,
            if (hasParts) TrayPlaybackAction.previousPart,
            if (hasParts) TrayPlaybackAction.nextPart,
            TrayPlaybackAction.close,
          },
          disabled: {
            if (!(handle?.canCaptureScreenshot ?? false)) TrayPlaybackAction.screenshot,
            if (controller.busy) TrayPlaybackAction.togglePlay,
            if (hasParts && (controller.busy || index <= 0)) TrayPlaybackAction.previousPart,
            if (hasParts && (controller.busy || index < 0 || index >= parts.length - 1)) TrayPlaybackAction.nextPart,
          },
        );
      },
      execute: (action) async {
        if (!mounted || _disposed) return;
        switch (action) {
          case TrayPlaybackAction.show:
            await ref.read(appWindowContextProvider).host.show();
          case TrayPlaybackAction.togglePlay:
            await _toggle();
          case TrayPlaybackAction.mute:
            await _toggleMute();
          case TrayPlaybackAction.screenshot:
            final handle = _handle;
            if (handle != null && handle.canCaptureScreenshot) await _screenshot();
          case TrayPlaybackAction.previousPart || TrayPlaybackAction.nextPart:
            final controller = _controller;
            if (controller == null || controller.busy) return;
            final parts = controller.segments;
            final index = parts.indexWhere((part) => part.id == controller.video?.id);
            if (index < 0) return;
            final next = index + (action == TrayPlaybackAction.previousPart ? -1 : 1);
            if (next >= 0 && next < parts.length) _pickPart(parts[next].id);
          case TrayPlaybackAction.close:
            _leave();
          case TrayPlaybackAction.previous:
          case TrayPlaybackAction.next:
          case TrayPlaybackAction.previousEpisode:
          case TrayPlaybackAction.nextEpisode:
          case TrayPlaybackAction.rewind:
          case TrayPlaybackAction.forward:
          case TrayPlaybackAction.openQueue:
          case TrayPlaybackAction.openGuide:
          case TrayPlaybackAction.openChat:
          case TrayPlaybackAction.startRecording:
          case TrayPlaybackAction.stopRecording:
            break;
        }
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final t = context.t;
    if (request == null) {
      final failure = PageSurface(
        child: Scaffold(
          body: Center(
            child: DsAlert(status: DsStatus.danger, title: Text(t.room.replayFailed)),
          ),
        ),
      );
      return _withTrayPlayback(failure);
    }
    final name = request.title;
    // The fullscreen's orientation policy: the first time the room goes
    // system-fullscreen, the device turns with the picture's own shape.
    ref.listen<PresentationMode>(roomPresentationProvider, (previous, next) {
      if (next != PresentationMode.fullscreen || previous == PresentationMode.fullscreen) return;
      applyFullscreenOrientation(_screenOrientation, aspectRatio: _aspectRatio);
    });
    // The desktop's small window wears the shared chrome alone: it has no bar
    // for a catalogue to hang from and draws none. One left open on the way
    // in is put away there, rather than kept open where nothing shows it and
    // nothing closes it — and where the parts card, being open, would hold
    // the chrome up for good.
    ref.listen<PresentationMode>(roomPresentationProvider, (previous, next) {
      if (next != PresentationMode.pip || !_presentationNotifier.pipOwnsWindow) return;
      if (!_partsOpen && _openPanel == null) return;
      setState(() {
        _partsOpen = false;
        _openPanel = null;
      });
      // An open card was holding the chrome up; put away, the clock it
      // stopped runs again.
      _scheduleHide();
    });
    final presentation = ref.watch(roomPresentationProvider);
    final presentationController = ref.read(roomPresentationProvider.notifier);
    final colors = DsTheme.colorsOf(context);
    // Only a mode that owns the app's window replaces this page's layout; a
    // phone's picture-in-picture window floats over it.
    final immersive = presentationController.modeOwnsWindow(presentation);
    // 舞台档按窗口的形状判定（与直播间同一台排版机，与平台无关）：宽
    // <600 或高 <480 的窗只留画面——页框与分P行退场，分P从条上的目录
    // 走，返回从条上的胶囊走。
    final device = ref.watch(adaptiveDeviceProvider);
    final playbackLayout = PlaybackLayout.fromFacts(
      facts: AdaptiveLayoutScope.of(context),
      device: device,
      mediaAspectRatio: _aspectRatio,
    );
    final sizeStage = playbackLayout.windowClass == PlaybackWindowClass.compact || playbackLayout.landscapeImmersive;
    // A TV sits far from the screen: the bar's controls grow, its buttons
    // draw the focus ring a remote needs, and the space key reaches the
    // transport without the pointer the page otherwise assumes.
    final tv = device.isTv;
    if (immersive) {
      // The owned window keeps the keyboard its page had: Escape backs out of
      // the mode it sits in (the small window back to the page, fullscreen
      // back to the layout), I raises the stream's figures.
      final stage = PlayerBarTier(
        tv: tv,
        child: Scaffold(
          backgroundColor: colors.canvas,
          body: CallbackShortcuts(
            bindings: _keyboardBindings(full: false, volumeStep: 0),
            child: Focus(autofocus: true, child: _surface(context, name, immersive: true)),
          ),
        ),
      );
      return _withTrayPlayback(stage);
    }
    if (sizeStage) {
      final stage = PlayerBarTier(
        tv: tv,
        child: Scaffold(
          backgroundColor: colors.canvas,
          body: CallbackShortcuts(
            bindings: _keyboardBindings(full: false, volumeStep: 0),
            child: Focus(autofocus: true, child: _surface(context, name, immersive: false, partsOnBar: true)),
          ),
        ),
      );
      return _withTrayPlayback(stage);
    }
    final volumeStep = ref.watch(playbackSettingsProvider.select((settings) => settings.volumeWheelStepPercent)) / 100;

    final page = PageSurface(
      child: PlayerBarTier(
        tv: tv,
        child: CallbackShortcuts(
          bindings: _keyboardBindings(full: true, volumeStep: volumeStep),
          child: Scaffold(
            backgroundColor: colors.canvas,
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _surface(context, name, immersive: false)),
                if (_controller case final controller?) ...[
                  if (controller.segments.length > 1) _parts(context, controller),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return _withTrayPlayback(page);
  }

  /// The picture and its chrome: the recording the handle carries, its own
  /// comments flying on the binding's clock, the stream's figures, and the
  /// strip and bar that ride it on the auto-hide clock. In the owned modes
  /// the chrome answers the mode — the leading pill is the way out. The
  /// desktop's small window is the one owned mode that wears no strip and no
  /// bar: the shared small window's chrome stands over the same picture.
  Widget _surface(BuildContext context, String name, {required bool immersive, bool partsOnBar = false}) {
    final controller = _controller;
    final handle = _handle;
    final danmakuStyle = ref.watch(danmakuStyleProvider);
    final danmakuFps = ref.watch(danmakuEffectiveFpsProvider);
    final playing = _transport?.isPlaying ?? false;
    _syncScreenWake(playing && ref.watch(keepScreenOnProvider));
    // Locked, nothing rides the picture: the unlock pill on the right edge
    // is the whole chrome, the room's own rule.
    final showBar = !_locked && (_controlsVisible || !playing);
    // The desktop's small window wears the shared chrome alone — no strip, no
    // bar, no action column, no catalogue: the way back, the close, the
    // transport, the danmaku, the sound and the pin — the picture keeping its
    // gestures, its figures and its failure. A phone's picture-in-picture
    // window is the system's and floats over the page, which keeps every bit
    // of its own chrome.
    final smallWindow =
        immersive && ref.watch(roomPresentationProvider) == PresentationMode.pip && _presentationNotifier.pipOwnsWindow;
    // The page's own chrome over the picture: the strip, the bar, the
    // picture's action column and the catalogues that hang from the bar.
    final barUp = showBar && !smallWindow;
    // The pin's state is the app's setting, read here in the page's own
    // build: the chrome is sized by the window and so is built in a layout
    // pass, where no provider is read.
    final pinTop =
        smallWindow && ref.watch(playbackSettingsProvider.select((settings) => settings.windowsPipAlwaysOnTop));
    return MouseRegion(
      onHover: (_) => _wake(),
      onExit: (_) => _scheduleHide(),
      child: ListenableBuilder(
        listenable: controller ?? _idle,
        builder: (context, _) {
          final failed = controller == null || _startFailed || controller.error != null;
          return Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xFF000000)),
              if (handle != null) MediaPlayerView(handle: handle),
              // The recording's own comments, on a clock the binding keeps
              // equal to the picture's; hidden while the layer is switched
              // off or the recording carries none.
              if (handle != null && controller?.supportsDanmaku == true && controller!.danmakuVisible)
                Positioned.fill(
                  child: IgnorePointer(
                    child: FlameBarrageWidget(
                      config: playerBarrageConfig(
                        danmakuStyle,
                        danmakuFps,
                        family: resolvedFontFamily(danmakuStyle.fontFamily),
                      ),
                      emojiAtlas: EmojiAtlas.instance,
                      controller: _barrage,
                    ),
                  ),
                ),
              // The stream's own numbers, on the same session switch the
              // room and the other players use.
              if (handle case final player? when ref.watch(playerStatsVisibleProvider))
                Positioned.fill(
                  child: IgnorePointer(child: PlayerStatsOverlay(handle: player)),
                ),
              if (_tipKind case final kind?) VodGestureTip(kind: kind, value: _tipValue, note: _tipNote),
              // The picture's own vocabulary, measured against this surface
              // and answered by the methods below.
              if (controller != null)
                Positioned.fill(
                  child: VodPictureGestures(
                    enabled: handle != null && !_locked,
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
              if (_starting || (controller != null && controller.busy))
                const Center(child: DsSpinner())
              else if (failed)
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(DsSpace.s24),
                    child: DsAlert(
                      status: DsStatus.danger,
                      title: Text(context.t.room.replayFailed),
                      description: controller?.error == null ? null : Text('${controller?.error}'),
                      action: DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () => unawaited(_retry()),
                        child: Text(context.t.common.retry),
                      ),
                    ),
                  ),
                ),
              PositionedDirectional(
                top: 0,
                start: 0,
                end: 0,
                child: PlayerOverlayVisibility(
                  visible: barUp,
                  child: _strip(context, name, immersive: immersive),
                ),
              ),
              // The picture's right edge, the room column's shape: the
              // frame's copy above the lock — take the shot, then hand the
              // picture over to the lock. Locked, the unlock pill is the
              // only thing drawn, whatever the page does next; the download
              // lives in the more container now. The small window draws none
              // of the column, the room's own rule for its compact window:
              // the frame's copy and the lock live with the page the way back
              // leads to — but a locked picture is never left without its
              // unlock.
              if (barUp || _locked)
                PositionedDirectional(
                  end: DsSpace.s12,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: DsSpace.s8,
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
              PositionedDirectional(
                bottom: 0,
                start: 0,
                end: 0,
                // Resting on the bar keeps it; leaving it settles the bar
                // the way an idle pointer does. Hidden bars stay mounted for
                // state, but leave the pointer, semantics and focus trees.
                child: PlayerOverlayVisibility(
                  visible: barUp,
                  child: MouseRegion(
                    onEnter: (_) => _hideTimer?.cancel(),
                    onExit: (_) => _scheduleHide(),
                    child: _bar(context, partsOnBar: immersive || partsOnBar),
                  ),
                ),
              ),
              // The small window's chrome, in two layers: the band that
              // moves the window along its top edge, and — over it, and the
              // whole picture — the shared chrome itself.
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
                        _smallWindowChrome(context, constraints.maxWidth, name: name, pinned: pinTop),
                  ),
                ),
              ],
              // The immersive parts catalogue floats over the bar, centred
              // on its chip — the players' one popup language — at the width
              // a numbered grid is drawn: five tiles to a row.
              if (barUp && _partsOpen && controller != null)
                Positioned.fill(
                  child: PlayerPanelHost(
                    anchorKey: _partsAnchor,
                    barKey: _barAnchor,
                    width: 300,
                    child: MouseRegion(
                      onEnter: (_) => _hideTimer?.cancel(),
                      onExit: (_) => _scheduleHide(),
                      child: PlayerOverlayPanel(title: context.t.room.replayParts, children: [_partGrid(controller)]),
                    ),
                  ),
                ),
              // The bar's pickers hang their cards over the picture: a tap
              // anywhere else closes whichever one stands.
              if (barUp && _openPanel != null)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _openPanel = null),
                    child: const SizedBox.expand(),
                  ),
                ),
              if (barUp && _openPanel == 'quality' && controller != null)
                Positioned.fill(
                  child: PlayerPanelHost(
                    anchorKey: _qualityAnchor,
                    barKey: _barAnchor,
                    width: 220,
                    child: MouseRegion(
                      onEnter: (_) => _hideTimer?.cancel(),
                      onExit: (_) => _scheduleHide(),
                      child: PlayerOverlayPanel(
                        title: context.t.room.replayQuality,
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
              if (barUp && _openPanel == 'speed' && controller != null)
                Positioned.fill(
                  child: PlayerPanelHost(
                    anchorKey: _speedAnchor,
                    barKey: _barAnchor,
                    width: 220,
                    child: MouseRegion(
                      onEnter: (_) => _hideTimer?.cancel(),
                      onExit: (_) => _scheduleHide(),
                      child: PlayerOverlayPanel(
                        title: context.t.player.speed,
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
              // The danmaku list, the comments against the clock: a row's
              // tap seeks the picture there, the panel closing with it.
              if (barUp && _openPanel == 'danmakuList' && controller != null)
                Positioned.fill(
                  child: PlayerPanelHost(
                    anchorKey: _danmakuListAnchor,
                    barKey: _barAnchor,
                    width: 300,
                    child: MouseRegion(
                      onEnter: (_) => _hideTimer?.cancel(),
                      onExit: (_) => _scheduleHide(),
                      // The list breathes with the controller's own
                      // revision: a comment landing re-reads the history
                      // without the page rebuilding.
                      child: ValueListenableBuilder<int>(
                        valueListenable: controller.danmakuHistoryRevision,
                        builder: (context, _, _) => PlayerDanmakuListPanel(
                          lines: [
                            for (final line in controller.danmakuHistory)
                              (at: line.at, text: line.text, color: line.color),
                          ],
                          onSeek: (at) {
                            setState(() => _openPanel = null);
                            _openResume = null;
                            unawaited(controller.seek(at));
                          },
                          title: context.t.room.danmakuListTitle,
                          empty: context.t.room.danmakuListEmpty,
                        ),
                      ),
                    ),
                  ),
                ),
              // The danmaku quick panel, the room bar's gear card: the four
              // sliders and the way to the advanced settings.
              if (barUp && _openPanel == 'danmaku')
                Positioned.fill(
                  child: PlayerPanelHost(
                    anchorKey: _danmakuSettingsAnchor,
                    barKey: _barAnchor,
                    width: 280,
                    child: MouseRegion(
                      onEnter: (_) => _hideTimer?.cancel(),
                      onExit: (_) => _scheduleHide(),
                      child: PlayerOverlayPanel(
                        title: context.t.settings.navDanmaku,
                        width: 280,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(DsSpace.s12, 0, DsSpace.s12, DsSpace.s6),
                            child: PlayerDanmakuQuickControls(
                              onWake: _wake,
                              onAdvanced: () {
                                setState(() => _openPanel = null);
                                openSettingsSectionStandalone(context, ref, SettingsSection.danmaku);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// The desktop's small window: the shared chrome over the recording's
  /// picture. The video's name beside the way back, the transport leading the
  /// bar, the comments' switch after it where the recording carries them and
  /// the sound — the seek line running along the bottom edge above them —
  /// and the pin at the bar's end. The picture underneath keeps every
  /// gesture, its figures and its failure; the strip, the bar and their
  /// catalogues stay with the page the way back leads to.
  ///
  /// The chrome is sized by the window, so it is built in a layout pass and
  /// reads no provider there: the pin's state — [pinned] — is read by the
  /// surface's own build and handed in.
  Widget _smallWindowChrome(BuildContext context, double width, {required String name, required bool pinned}) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final controller = _controller;
    final handle = _handle;
    final playing = _transport?.isPlaying ?? false;
    final control = PlayerBarTier.controlFootprint(context);
    // The name's room: what the two corner pills and the window's insets
    // leave of the window.
    final nameMax = (width - 2 * control - 56).clamp(0, double.infinity).toDouble();
    // Play and pause: the bar's first control on a desktop's window, the
    // middle of the picture on a phone's. No controller yet, no transport —
    // the bar keeps an empty room for one; here only the verb stands down.
    Widget? transportButton({double? size, double? glyph}) => controller == null
        ? null
        : PlayerBarButton(
            icon: playing ? DsIcons.pause : DsIcons.play,
            label: playing ? t.player.pause : t.player.play,
            size: size,
            iconSize: glyph,
            onPressed: () {
              _wake();
              unawaited(controller.togglePlayPause());
            },
          );
    final transport = transportButton();
    return PlayerPipChrome(
      visible: !_locked && (_controlsVisible || !playing),
      width: width,
      control: control,
      onRestore: () {
        _wake();
        unawaited(_togglePip());
      },
      onClose: () {
        _wake();
        unawaited(_handle?.pause());
        final close = ref.read(roomLeaveProvider);
        if (close != null) {
          unawaited(close());
          return;
        }
        // The page's own window cannot close itself: the recording stops and
        // the small window hands the page back.
        _leave();
      },
      onWake: _wake,
      identity: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: nameMax),
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.labelStrong.copyWith(color: OnVideoColors.foreground),
        ),
      ),
      leading: transport,
      playPause: transport == null
          ? null
          : PlayerGlassPill(
              child: Padding(
                padding: const EdgeInsets.all(DsSpace.s8),
                child: transportButton(size: theme.sizes.lg, glyph: DsSpace.s24),
              ),
            ),
      verbs: [
        if (controller != null && controller.supportsDanmaku)
          PlayerPipVerb(
            child: PlayerBarButton(
              iconAsset: controller.danmakuVisible ? 'assets/icons/danmaku-on.svg' : 'assets/icons/danmaku-off.svg',
              label: controller.danmakuVisible ? t.common.danmakuOff : t.common.danmakuOn,
              onPressed: () {
                _wake();
                controller.toggleDanmaku();
              },
            ),
          ),
        PlayerPipVerb(
          child: PlayerBarButton(
            icon: _muted ? DsIcons.volumeX : DsIcons.volume2,
            label: _muted ? t.player.unmute : t.player.mute,
            onPressed: handle == null
                ? null
                : () {
                    _wake();
                    unawaited(_toggleMute());
                  },
          ),
        ),
        // The level where the window is wide enough to trim it; the mute
        // pill alone names the sound where it is not.
        if (handle != null && width >= 480)
          PlayerPipVerb(
            extent: 88,
            child: SizedBox(
              width: 88,
              child: DsSlider(
                value: handle.volume,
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
      // The recording's own line: how far it has run, with the drag seeking
      // by the bar's one callback.
      progress: controller == null ? null : _seekLine(controller),
      // The window's pin: live on the host, remembered for the next entry.
      onTogglePin: () {
        final next = !ref.read(playbackSettingsProvider).windowsPipAlwaysOnTop;
        unawaited(ref.read(playbackSettingsProvider.notifier).setWindowsPipAlwaysOnTop(value: next));
        // The window may be on its way down when the toggle lands: a rejected
        // platform verb must not fall into the zone unheard (the huya player's
        // own net).
        unawaited(ref.read(desktopWindowHostProvider).setAlwaysOnTop(value: next).catchError((Object _) {}));
      },
      pinned: pinned,
    );
  }

  /// The strip over the picture: the way back and the name always, the frame
  /// verbs and the small window once a player exists to act on — the small
  /// window leading the cluster, the room's own order. [immersive] swaps the
  /// back pill for the mode's way out. The desktop's small window wears none
  /// of this strip: the shared chrome is its way back, its name and its close.
  Widget _strip(BuildContext context, String name, {required bool immersive}) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final presentation = ref.watch(roomPresentationProvider);
    final pipAvailable = _handle != null && ref.read(roomPresentationProvider.notifier).pipAvailable;
    // The cluster keeps the where-to verbs: the small window and, behind the
    // ⋯, the quieter ones. The frame's copy and the download live on the
    // picture's right edge now — the picture's actions in one column — so
    // the pill carries no second copy.
    final actions = <Widget>[
      // The small window leads the cluster, the room's own order: where the
      // picture goes comes before what is done to it. A picture already in
      // its small window carries no second way into it.
      if (pipAvailable && presentation != PresentationMode.pip)
        PlayerBarButton(
          icon: DsIcons.pictureInPicture,
          label: t.player.pipOn,
          onPressed: () {
            _wake();
            unawaited(_togglePip());
          },
        ),
      // The mini window is the cluster's other destination: keep the frame,
      // copy it, shrink it to a corner of the app. Settings-governed: off,
      // the cluster carries no chip at all.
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
    // The session verbs and the more door share one pill, the room cluster's
    // shape: the floating windows, then the ⋯ that opens the shared more
    // container — the panel that is a side sheet on a wide window and a
    // bottom sheet on a narrow one — carrying the verbs whose home is no bar:
    // the recording's download, the stream's own numbers and the sleep timer.
    final clusterPill = PlayerGlassPill(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: PlayerBarTier.tvOf(context) ? DsSpace.s8 : DsSpace.s4,
        children: [
          ...actions,
          PlayerBarButton(
            icon: DsIcons.ellipsisVertical,
            label: t.common.more,
            onPressed: () {
              _wake();
              unawaited(showPlayerMoreContainer(context, content: (context, {required labeled}) => _moreContent(t)));
            },
          ),
        ],
      ),
    );
    if (!immersive) {
      return Container(
        padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s8, DsSpace.s12, DsSpace.s20),
        decoration: BoxDecoration(gradient: OnVideoColors.shade(edge: VerticalDirection.up)),
        child: Row(
          spacing: DsSpace.s8,
          children: [
            // The capsule folds before the row overflows: between the
            // capsule's own 420 cap plus the cluster's width and the strip
            // being narrower, a long title can outrun the row — the huya
            // player's head keeps the same guard.
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: PlayerCapsuleHead(
                  title: name,
                  onBack: () {
                    _wake();
                    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
                  },
                ),
              ),
            ),
            clusterPill,
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s8, DsSpace.s12, DsSpace.s20),
      decoration: BoxDecoration(gradient: OnVideoColors.shade(edge: VerticalDirection.up)),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          // The leading pill is the shape's own way out: it names the shape
          // it sits in and leaves that one — the window fullscreen hands the
          // window back, the system fullscreen the screen — and never falls
          // into the other on the way, the way the bar's pair never does. The
          // small window has no strip: its way back, the drag on its name and
          // its close are the shared chrome's.
          PlayerGlassPill(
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
          ),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.bodyStrong.copyWith(color: OnVideoColors.foreground),
            ),
          ),
          clusterPill,
        ],
      ),
    );
  }

  /// The more container's content, the room's own shape: what the panel
  /// does as a round tile over one list of settings. The bar keeps the verbs
  /// that live on it — the comments' trio, the renditions, the pace, the
  /// parts — so the container carries what has no bar: the recording's
  /// download, the stream's own numbers and the timer that ends a long one.
  /// The StatefulBuilder is the panel's own redraw, so the switch never waits
  /// for the page's rebuild to look flipped.
  Widget _moreContent(Translations t) {
    return StatefulBuilder(
      builder: (context, setPanel) {
        final download = ref.watch(archiveReplayDownloadProvider);
        final progress = download.progress;
        final stats = ref.read(playerStatsVisibleProvider);
        final sleepMinutes = ref.read(sleepTimerProvider).minutes;
        // The picks run on a panel of their own, once this container is gone,
        // so they hold the notifier.
        final sleep = ref.read(sleepTimerProvider.notifier);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s12,
          children: [
            if (_handle?.source != null)
              PlayerMoreTiles(
                tiles: [
                  PlayerMoreTile(
                    color: PlayerMoreHues.download,
                    icon: DsIcons.download,
                    // A download under way says its own percent under the
                    // circle, and takes the press as the way to stop it.
                    label: !download.isRunning
                        ? t.player.download
                        : progress == null
                        ? t.settings.downloadPercentUnknown
                        : t.settings.downloadPercent(percent: '${(progress * 100).round()}'),
                    onTap: () {
                      if (download.isRunning) {
                        unawaited(_confirmCancelDownload(context));
                      } else {
                        Navigator.of(context).pop();
                        unawaited(_startDownload());
                      }
                    },
                  ),
                ],
              ),
            DsListSection(
              children: [
                // Read fresh on the panel's own redraw: the pick flips the
                // provider under the row, and this switch is the first thing
                // the redraw reads.
                PlayerMoreRow(
                  label: t.player.statsToggle,
                  leading: DsIcons.activity,
                  value: null,
                  onTap: _handle == null
                      ? null
                      : () {
                          ref.read(playerStatsVisibleProvider.notifier).toggle();
                          setPanel(() {});
                        },
                  trailing: DsSwitch(
                    value: stats,
                    onChanged: (_) {
                      ref.read(playerStatsVisibleProvider.notifier).toggle();
                      setPanel(() {});
                    },
                  ),
                ),
                // A long recording ends itself; the choices stand on a panel
                // of their own — the room's ASMR panel stays with the room.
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
              ],
            ),
            const SizedBox(height: DsSpace.s12),
          ],
        );
      },
    );
  }

  /// The recording's bar over the picture, in the two layers every player's
  /// bar wears: the seek line, then the control line. The line reads left to
  /// right — play, the sound, the catalogues, and at the end the two ways out
  /// of the box, the picture's bottom-right corner at every width. The
  /// catalogues are the comments' trio first, the room bar's order, then the
  /// renditions, the speed and the parts; a line that cannot carry them gives
  /// them the line above, so play stays the first control of the bottom line.
  ///
  /// The parts are a catalogue here and never a step either side of play: a
  /// recording is walked one file at a time, and the card is the way to
  /// another one. [partsOnBar] says whether this surface carries it — the
  /// immersive ones, which have no parts row under the picture.
  Widget _bar(BuildContext context, {required bool partsOnBar}) {
    final t = context.t;
    final controller = _controller;
    final handle = _handle;
    if (controller == null || handle == null) return const SizedBox(height: 56);
    final tv = PlayerBarTier.tvOf(context);
    final presentation = ref.watch(roomPresentationProvider);
    final playing = _transport?.isPlaying ?? false;
    return PlayerControlBar(
      child: Column(
        key: _barAnchor,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s4,
        mainAxisSize: MainAxisSize.min,
        children: [
          _seekLine(controller),
          LayoutBuilder(
            builder: (context, constraints) {
              // The bar's own width is the ladder's ruler, the one every
              // surface reads: the volume slider 96 px when the bar is roomy,
              // 72 when it bends, and gone under 480, where the mute and the
              // picture's vertical drag still carry the sound.
              final barWidth = constraints.maxWidth;
              final gap = tv ? DsSpace.s8 : DsSpace.s4;
              final control = PlayerBarTier.controlFootprint(context);
              final pip = presentation == PresentationMode.pip;
              final volumeWidth = barWidth >= 720 ? 96.0 : (barWidth >= 480 ? 72.0 : null);
              // The catalogues this recording has. The line is read off the
              // bar's own width: the words go first, then the line gives way
              // to the one above.
              final hasDanmaku = controller.supportsDanmaku;
              final hasQuality = controller.qualities.length > 1;
              final hasParts = partsOnBar && controller.segments.length > 1;
              final qualityLabel =
                  controller.qualities.where((item) => item.id == controller.qualityId).firstOrNull?.label ??
                  t.room.replayQuality;
              final speedLabel = playerRateLabel(controller.rate);
              final line = playerBarLine(
                barWidth: barWidth,
                gap: gap,
                fixed: [control, control, ?volumeWidth, if (_desktop && !pip) control, if (!pip) control],
                worded: [
                  // The danmaku trio and the parts door are bare controls: the
                  // same extent with or without a word.
                  if (hasDanmaku) ...[control, control, control],
                  if (hasQuality) PlayerBarChoice.extentOf(context, qualityLabel, compact: false),
                  PlayerBarChoice.extentOf(context, speedLabel, compact: false),
                  if (hasParts) control,
                ],
                glyphs: [
                  if (hasDanmaku) ...[control, control, control],
                  if (hasQuality) PlayerBarChoice.extentOf(context, qualityLabel, compact: true),
                  PlayerBarChoice.extentOf(context, speedLabel, compact: true),
                  if (hasParts) control,
                ],
              );
              return PlayerBarRows(
                foldWidth: line.inline ? 0 : double.infinity,
                foldAbove: true,
                gap: gap,
                start: Row(
                  spacing: gap,
                  children: [
                    // The bar's first control and a TV's landing focus: the
                    // remote reaches play before anything else.
                    PlayerBarButton(
                      icon: playing ? DsIcons.pause : DsIcons.play,
                      label: playing ? t.player.pause : t.player.play,
                      autofocus: tv,
                      onPressed: () {
                        _wake();
                        unawaited(controller.togglePlayPause());
                      },
                    ),
                    // The bar owns the sound the way the live room's does: the
                    // mute button and the slider beside it, the slider
                    // speaking past a mute.
                    PlayerBarButton(
                      label: _muted ? t.player.unmute : t.player.mute,
                      icon: _muted ? DsIcons.volumeX : DsIcons.volume2,
                      onPressed: () {
                        _wake();
                        unawaited(_toggleMute());
                      },
                    ),
                    if (volumeWidth case final width?)
                      SizedBox(
                        width: width,
                        child: DsSlider(
                          value: handle.volume,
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
                // The catalogues on the line the width can give them: beside
                // the transport, or the line above it; a line narrower than
                // the row itself scrolls rather than clips.
                middle: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: gap,
                    children: [
                      if (hasDanmaku) ...[
                        PlayerBarButton(
                          iconAsset: controller.danmakuVisible
                              ? 'assets/icons/danmaku-on.svg'
                              : 'assets/icons/danmaku-off.svg',
                          label: controller.danmakuVisible ? t.common.danmakuOff : t.common.danmakuOn,
                          onPressed: () {
                            _wake();
                            controller.toggleDanmaku();
                          },
                        ),
                        // The recording's comments as a catalogue: the list
                        // reads against the clock, a line's tap seeking to
                        // its moment.
                        PlayerBarButton(
                          key: _danmakuListAnchor,
                          iconAsset: 'assets/icons/danmaku.svg',
                          label: t.room.danmakuListTitle,
                          selected: _openPanel == 'danmakuList',
                          onPressed: () {
                            _wake();
                            setState(() => _openPanel = _openPanel == 'danmakuList' ? null : 'danmakuList');
                          },
                        ),
                        // The gear the room bar wears: the quick sliders beside
                        // the picture, the full settings behind the advanced
                        // row.
                        PlayerBarButton(
                          key: _danmakuSettingsAnchor,
                          iconAsset: 'assets/icons/danmaku-settings.svg',
                          label: t.settings.navDanmaku,
                          selected: _openPanel == 'danmaku',
                          onPressed: () {
                            _wake();
                            setState(() => _openPanel = _openPanel == 'danmaku' ? null : 'danmaku');
                          },
                        ),
                      ],
                      if (hasQuality)
                        PlayerBarChoice(
                          anchorKey: _qualityAnchor,
                          label: t.room.replayQuality,
                          value: qualityLabel,
                          icon: DsIcons.gauge,
                          selected: _openPanel == 'quality',
                          onPressed: () {
                            _wake();
                            setState(() => _openPanel = _openPanel == 'quality' ? null : 'quality');
                          },
                          compact: !line.words,
                        ),
                      PlayerBarChoice(
                        anchorKey: _speedAnchor,
                        label: t.player.speed,
                        value: speedLabel,
                        icon: DsIcons.timer,
                        selected: _openPanel == 'speed',
                        onPressed: () {
                          _wake();
                          setState(() => _openPanel = _openPanel == 'speed' ? null : 'speed');
                        },
                        compact: !line.words,
                      ),
                      // The immersive surface has no parts row under the
                      // picture — the catalogue on the bar is the only way to
                      // another part there.
                      if (hasParts)
                        KeyedSubtree(
                          key: _partsAnchor,
                          child: PlayerBarButton(
                            icon: DsIcons.listVideo,
                            label: _currentPartLabel(controller),
                            selected: _partsOpen,
                            onPressed: () {
                              _wake();
                              setState(() => _partsOpen = !_partsOpen);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                end: Row(
                  spacing: gap,
                  children: [
                    // The window verbs, then the way out of the picture's box —
                    // the room bar's pair: the desktop's window-fullscreen first,
                    // then the system fullscreen the phone turns for. The
                    // window's own shape with the arrows that say which way it
                    // goes — the same pair the room bar wears.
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
          ),
        ],
      ),
    );
  }

  /// The seek line: the bar's first layer, and the small window's. The shared
  /// layer's clocks stand at the line's two ends, and between them rides the
  /// recording's own line; one builder for both, so a drag seeks by the same
  /// callback wherever it starts.
  Widget _seekLine(ArchivePlaybackController controller) {
    final position = _transport?.position ?? Duration.zero;
    final total = controller.duration > Duration.zero ? controller.duration : Duration.zero;
    void seek(double seconds) {
      _openResume = null;
      unawaited(controller.seek(Duration(milliseconds: (seconds * 1000).round())));
    }

    return PlayerSeekLayer.replay(
      position: position,
      duration: total,
      onSeek: seek,
      seekBar: VodSeekBar(
        position: position,
        duration: total,
        buffered: _transport?.buffer.ranges ?? const [],
        onSeek: seek,
      ),
    );
  }

  /// The on-screen part's name, as the parts row names it; a recording
  /// whose part the controller has not named yet reads as the catalogue's
  /// own word.
  String _currentPartLabel(ArchivePlaybackController controller) {
    final current = controller.video?.id;
    for (final part in controller.segments.whereType<SoopArchivePart>()) {
      if (part.id == current) return 'P${part.order}';
    }
    for (final (index, part) in controller.segments.whereType<DouyuVodVideo>().indexed) {
      if (part.id == current) return 'P${index + 1}';
    }
    return context.t.room.replayParts;
  }

  /// The parts catalogue as the numbered grid every nameless catalogue is
  /// read by — the short drama's episodes' own shape: one tile per file of
  /// the broadcast, lit while it plays. A row per part made a long recording
  /// a column to scroll where a glance would do.
  Widget _partGrid(ArchivePlaybackController controller) {
    final current = controller.video?.id;
    return PlayerPanelGrid(
      tiles: [
        for (final part in controller.segments.whereType<SoopArchivePart>())
          PlayerPanelTile(
            label: '${part.order}',
            selected: part.id == current,
            semanticLabel: 'P${part.order}',
            onPressed: () => _pickPart(part.id),
          ),
        for (final (index, part) in controller.segments.whereType<DouyuVodVideo>().indexed)
          PlayerPanelTile(
            label: '${index + 1}',
            selected: part.id == current,
            semanticLabel: 'P${index + 1}',
            onPressed: () => _pickPart(part.id),
          ),
      ],
    );
  }

  /// Another part of the broadcast: the catalogue folds first, the walk
  /// follows — the panel never hangs over a picture it no longer names.
  void _pickPart(String id) {
    final controller = _controller;
    if (controller == null || controller.busy) return;
    setState(() => _partsOpen = false);
    unawaited(controller.open(id));
  }

  /// The recording's parts, when the broadcast spans more than one file:
  /// one chip each, the on-screen part filled. SOOP names its parts by
  /// order; Douyu's session segments sit in the platform's own order.
  Widget _parts(BuildContext context, ArchivePlaybackController controller) {
    final t = context.t;
    final current = controller.video?.id;
    final soopParts = controller.segments.whereType<SoopArchivePart>().toList();
    final douyuParts = controller.segments.whereType<DouyuVodVideo>().toList();
    final size = PlayerBarTier.tvOf(context) ? DsSize.lg : DsSize.sm;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: PlayerBarTier.tvOf(context) ? 64 : 48),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
        children: [
          for (final part in soopParts)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: DsSpace.s8),
              child: DsButton(
                variant: part.id == current ? DsButtonVariant.primary : DsButtonVariant.secondary,
                size: size,
                semanticLabel: '${t.room.replayParts} ${part.order}',
                onPressed: controller.busy || part.id == current ? null : () => unawaited(controller.open(part.id)),
                child: Text('P${part.order}'),
              ),
            ),
          for (final (index, part) in douyuParts.indexed)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: DsSpace.s8),
              child: DsButton(
                variant: part.id == current ? DsButtonVariant.primary : DsButtonVariant.secondary,
                size: size,
                semanticLabel: '${t.room.replayParts} ${index + 1}',
                onPressed: controller.busy || part.id == current ? null : () => unawaited(controller.open(part.id)),
                child: Text('P${index + 1}'),
              ),
            ),
        ],
      ),
    );
  }
}

/// The stand-in listenable the stage builds with before the controller
/// exists: never notifies, so the first frame is a dark stage with a way
/// back and nothing more.
final class ChangeTracker extends ChangeNotifier {
  new();
}
