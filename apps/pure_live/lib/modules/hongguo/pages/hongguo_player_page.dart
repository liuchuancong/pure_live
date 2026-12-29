import 'dart:async' show StreamSubscription, Timer, scheduleMicrotask, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/services.dart' show KeyDownEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_device/live_device.dart'
    show PlatformScreenAwakeService, PlatformScreenOrientationService, ScreenAwakeService, ScreenOrientationService;
import 'package:media_core/media_core.dart';

import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show StageTopBar;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/hongguo/account/hongguo_account_state.dart'
    show hongguoAccountClientProvider, hongguoAccountHistoryProvider, hongguoAccountProvider;
import 'package:pure_live/modules/hongguo/client/hongguo_client.dart'
    show
        hongguoClientProvider,
        hongguoFailureText,
        hongguoLowerRendition,
        hongguoPickRendition,
        hongguoStreamProxyProvider;
import 'package:pure_live/modules/hongguo/comfort/hongguo_comfort.dart' show HongguoRecoveryBudget, HongguoSleepTimer;
import 'package:pure_live/modules/hongguo/danmaku/hongguo_danmaku.dart'
    show HongguoDanmakuDensity, hongguoDanmakuSettingsProvider;
import 'package:pure_live/modules/hongguo/decoder/hongguo_decoder.dart' show hongguoDecoderLessonsProvider;
import 'package:pure_live/modules/hongguo/downloads/hongguo_downloads.dart'
    show
        HongguoDownloadEnqueue,
        HongguoDownloadItem,
        HongguoDownloadPhase,
        hongguoDownloadOf,
        hongguoDownloadQualityProvider,
        hongguoDownloadsProvider;
import 'package:pure_live/modules/hongguo/feeds/hongguo_series_detail.dart'
    show
        hongguoSeriesRailWidthProvider,
        kHongguoSeriesRailDefault,
        kHongguoSeriesRailMax,
        kHongguoSeriesRailMin,
        kHongguoSeriesRailStageFloor;
import 'package:pure_live/modules/hongguo/library/hongguo_library.dart';
import 'package:pure_live/modules/hongguo/library/hongguo_resume.dart'
    show hongguoCloudProgressOf, resolveHongguoResume;
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart';
import 'package:pure_live/modules/hongguo/official/hongguo_account.dart'
    show HongguoAccountClient, HongguoCloudProgress, HongguoCredentials;
import 'package:pure_live/modules/hongguo/official/hongguo_official.dart' show HongguoRendition, kHongguoVidPattern;
import 'package:pure_live/modules/hongguo/official/hongguo_proxy.dart' show HongguoStreamProxy;
import 'package:pure_live/modules/hongguo/settings/hongguo_session_prefs.dart'
    show hongguoAutoPlayNextProvider, hongguoSessionSpeedProvider;
import 'package:pure_live/modules/hongguo/settings/hongguo_settings.dart' show hongguoSettingsProvider;
import 'package:pure_live/modules/hongguo/social/hongguo_social.dart'
    show HongguoDanmakuController, hongguoDanmakuProvider;
import 'package:pure_live/modules/hongguo/widgets/hongguo_action_rail.dart';
import 'package:pure_live/modules/hongguo/widgets/hongguo_comment_panel.dart' show HongguoCommentPanel;
import 'package:pure_live/modules/hongguo/widgets/hongguo_danmaku_layer.dart' show HongguoDanmakuLayer;
import 'package:pure_live/modules/hongguo/widgets/hongguo_episode_shelf.dart' show HongguoEpisodeShelf;
import 'package:pure_live/modules/hongguo/widgets/hongguo_next_episode_notice.dart' show HongguoNextEpisodeNotice;
import 'package:pure_live/modules/hongguo/widgets/hongguo_related_section.dart' show HongguoRelatedSection;
import 'package:pure_live/modules/hongguo/widgets/hongguo_stage_status.dart';
import 'package:pure_live/modules/hongguo/widgets/hongguo_widgets.dart' show shareHongguoSeries;
import 'package:pure_live/modules/live/room/page/layout/chat_splitter.dart' show ChatSplitter;
import 'package:pure_live/modules/live/room/page/shortcuts/room_shortcuts.dart' show NotWhileEditingActivator;
import 'package:pure_live/modules/vod/playback/vod_shortcuts.dart' show showVodShortcuts, vodShortcutsHelpActivators;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show VodRailDoor;
import 'package:pure_live/shared/network/failure_text.dart' show downloadFailureText;
import 'package:pure_live/shared/player/danmaku/player_danmaku_list_panel.dart';
import 'package:pure_live/shared/shared.dart';

/// In-stage picker catalogues (`PlayerPanelHost`). Sleep timer and More menu
/// use one `AppPanel` each via `_openSleepPanel` / `_openMorePanel`.
enum _HongguoPanel { speed, quality, episodes, danmaku, danmakuList }

typedef _HongguoOpenRequest = ({
  HongguoEpisode episode,
  double? resume,
  bool recovering,
  bool downgrade,
  bool autoplay,
  HongguoRendition? preferredRendition,
});

/// Maximum in-page stage height.
const double kHongguoStageMostHeight = 640;

/// Wide threshold where the episode rail may stand beside the stage.
const double kHongguoRailOpenFrom = kPlaybackWideBreakpoint;

/// Ownership of one loopback proxy URL handed to the floating mini window.
/// `release` runs once (after the window closes), never in page `dispose`
/// while the mini window still streams from the token (A9).
final class _HongguoProxyLease {
  _HongguoProxyLease(this.url, this.proxy);

  final String url;
  final HongguoStreamProxy proxy;
  bool released = false;
  bool closedHandled = false;

  void release() {
    if (released) return;
    released = true;
    proxy.forget(url);
  }
}

/// Hongguo online episode player. Pure dark stage on `OnVideoColors.ground`
/// with one `StageTopBar` (carrying window drag band, macOS 78px inset and
/// Windows `RouteCaptionTail` flush at `y=0..44`, hidden in fullscreen or when
/// chrome hides) and one measured bottom Dock — never nested inside another
/// `WindowChromeFrame` and never two overlapping back capsules.
final class HongguoPlayerPage extends ConsumerStatefulWidget {
  const HongguoPlayerPage({required this.seriesId, this.episodeVid, this.resumeSeconds, this.episodeIndex, super.key});

  final String seriesId;
  final String? episodeVid;
  final double? resumeSeconds;

  /// Optional 1-based episode number passed by the route's `?index=`.
  final int? episodeIndex;

  @override
  ConsumerState<HongguoPlayerPage> createState() => _HongguoPlayerPageState();
}

final class _HongguoPlayerPageState extends ConsumerState<HongguoPlayerPage> with RouteAware, WidgetsBindingObserver {
  HongguoSeriesDetail? _detail;
  HongguoEpisode? _episode;
  PlayerHandle? _handle;
  PlayerId? _boundPlayer;

  final FocusNode _pageFocus = FocusNode(debugLabel: 'hongguo-player-page');
  final FocusNode _playFocus = FocusNode(debugLabel: 'hongguo-play');

  StreamSubscription<PlayerTransportState>? _transportSub;
  StreamSubscription<PlayerAdapterEvent>? _eventSub;
  StreamSubscription<GeometryState>? _geometrySub;
  PlayerTransportState? _transport;
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastCloudSave = DateTime.fromMillisecondsSinceEpoch(0);

  bool _controlsVisible = true;
  bool _focusInChrome = false;

  final ScreenAwakeService _screenAwake = const PlatformScreenAwakeService();
  bool _screenHeld = false;
  BackgroundPlaybackGate? _backgroundGate;
  PlayerId? _backgroundPausedHandle;

  late final ChromeAutoHide _autoHide = ChromeAutoHide(
    holds: () =>
        _openPanel != null || _appPanelCount > 0 || _focusInChrome || _holding || !(_transport?.isPlaying ?? false),
    delay: () {
      final secs = ref.read(modulePlaybackSettingsProvider(PlayerModule.hongguo)).controlsAutoHideSeconds;
      final tv = _isTv;
      if (tv) return Duration(seconds: secs <= 0 ? 8 : math.min(secs, 8));
      return Duration(seconds: secs);
    },
    onHide: () {
      if (mounted) setState(() => _controlsVisible = false);
    },
  );

  Timer? _leaveTimer;
  _HongguoPanel? _openPanel;
  int _appPanelCount = 0;
  int _panelSwitchDepth = 0;
  bool _locked = false;

  final GlobalKey _dockAnchor = GlobalKey(debugLabel: 'hongguo-dock');
  final GlobalKey _playerKey = GlobalKey(debugLabel: 'hongguo-player');
  final GlobalKey _bottomSpeedKey = GlobalKey(debugLabel: 'hongguo-bottom-speed');
  final GlobalKey _bottomQualityKey = GlobalKey(debugLabel: 'hongguo-bottom-quality');
  final GlobalKey _bottomEpisodesKey = GlobalKey(debugLabel: 'hongguo-bottom-episodes');
  GoRouter? _goRouter;

  double _dockHeight = 116;
  bool _measureScheduled = false;
  double _lastStageWidth = 1280;
  bool _lastImmersive = false;

  bool _loading = true;
  bool _loadInFlight = false;
  bool _opening = false;
  bool _disposed = false;
  bool _finished = false;

  HongguoEpisode? _nextOfferEpisode;
  int _nextSeconds = 0;
  Timer? _nextTimer;

  String? _error;
  double? _dragSeconds;
  double? _resumeSeconds;
  bool _muted = false;
  bool _floatWindowOn = false;
  bool _primaryWindow = true;
  bool _miniWindowHanded = false;
  String _kernelBackendId = '';
  bool _globalMute = false;
  double _volume = 1;
  double _speed = 1;
  List<EngineOption> _lastEngineOptions = const [];

  int _keySeekSteps = 0;
  Timer? _keySeekTimer;
  double? _volumeHud;
  Timer? _volumeHudTimer;
  late final ModulePlaybackSettingsController _volumeSettings;
  Timer? _volumeSaveTimer;
  bool _volumeTouched = false;
  bool _audioOnly = false;

  static const double _holdSpeed = 2;
  double _speedBeforeHold = 1;
  double _lockedFromSpeed = 1;
  bool _holding = false;
  bool _speedLocked = false;
  double _swipeDy = 0;
  double? _seekDragDelta;
  double? _seekHudDelta;
  Timer? _seekHudTimer;

  final HongguoSleepTimer _sleep = HongguoSleepTimer();
  Timer? _sleepTicker;
  int _sleepShownMinutes = 0;
  int? _sleepPickedMinutes;
  bool _sleepStopped = false;

  final HongguoRecoveryBudget _recovery = HongguoRecoveryBudget();
  Timer? _recoveryTimer;
  Timer? _recoveryTicker;
  DateTime? _recoveryDeadline;

  int get _recoverySecondsLeft {
    final deadline = _recoveryDeadline;
    if (deadline == null) return (_recovery.delay?.inMilliseconds ?? 0) ~/ 1000;
    final ms = deadline.difference(DateTime.now()).inMilliseconds;
    return math.max(0, (ms + 999) ~/ 1000);
  }

  bool _autoRecovery = false;
  bool _waitingForNetwork = false;
  ProviderSubscription<bool>? _networkWait;
  Duration _retryPosition = Duration.zero;
  bool _retryAutoplay = true;
  _HongguoOpenRequest? _pendingEpisode;
  String? _lastFailure;
  HongguoRendition? _attempted;
  String? _proxyUrl;
  List<HongguoRendition>? _lastLadder;
  int _autoDowngrades = 0;
  double _aspectRatio = 0;

  final ScreenOrientationService _screenOrientation = const PlatformScreenOrientationService();

  AppRouteObserver? _routeObserver;
  ModalRoute<void>? _route;
  bool _routeCovered = false;
  int _routeCoverDepth = 0;
  final List<bool> _routeCoverCounted = [];
  bool _routeResumeWhenReady = false;
  bool _routeAutoplayRequested = false;
  PlayerId? _routePausedHandleId;
  Future<void>? _routePause;
  int _routePauseGeneration = 0;

  bool? _railOpenChoice;
  final FocusNode _railDoorFocus = FocusNode(debugLabel: 'hongguo-play-rail-door');
  final FocusNode _railCloseFocus = FocusNode(debugLabel: 'hongguo-play-rail-close');
  int _watchTab = 0;

  late final RoomPresentationController _presentationNotifier;
  late final AudioArbiterController _audioArbiter;
  late final PlayerKernel _kernel;
  late final HongguoAccountClient _accountClient;
  late final HongguoLibraryController _library;
  late final HongguoStreamProxy _streamProxy;
  late final HongguoDanmakuController _danmakuNotifier;
  late final TrayPlaybackExecutor _trayExecutor = _executeTrayAction;

  HongguoCredentials? _accountCredentials;
  PresentationMode _presentationMode = PresentationMode.normal;

  bool get _effectivelyMuted => _muted || _globalMute;

  bool get _playerReady {
    final handle = _handle;
    return handle != null &&
        !_opening &&
        handle.source != null &&
        handle.state.canControl &&
        ((_transport?.initialized ?? false) || _sleepStopped);
  }

  bool get _desktop =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux);

  static const List<double> _speedChoices = [0.75, 1, 1.25, 1.5, 2, 2.5, 3];

  @override
  void initState() {
    super.initState();
    _presentationNotifier = ref.read(roomPresentationProvider.notifier);
    _audioArbiter = ref.read(audioArbiterProvider.notifier);
    _floatWindowOn = ref.read(playbackSettingsProvider).floatWindow;
    _primaryWindow = ref.read(isPrimaryWindowProvider);
    _kernelBackendId = ref.read(playerKernelBackendProvider).id;
    _kernel = ref.read(playerKernelProvider);
    _streamProxy = ref.read(hongguoStreamProxyProvider);
    _accountClient = ref.read(hongguoAccountClientProvider);
    _library = ref.read(hongguoLibraryProvider.notifier);
    _danmakuNotifier = ref.read(hongguoDanmakuProvider.notifier);
    _resumeSeconds = widget.resumeSeconds;
    _speed = ref.read(hongguoSessionSpeedProvider);
    _globalMute = ref.read(playbackSettingsProvider).globalMute;
    _volume = ref.read(modulePlaybackSettingsProvider(PlayerModule.hongguo)).volume;
    _volumeSettings = ref.read(modulePlaybackSettingsProvider(PlayerModule.hongguo).notifier);
    _lastEngineOptions = _storedEngineOptions();
    _accountCredentials = ref.read(hongguoAccountProvider).credentials;

    ref.listenManual(playbackSettingsProvider, (_, next) {
      _floatWindowOn = next.floatWindow;
      _globalMute = next.globalMute;
    });
    ref.listenManual(playerKernelBackendProvider.select((b) => b.id), (_, next) {
      _kernelBackendId = next;
    });
    ref.listenManual(roomPresentationProvider, (_, next) => _presentationMode = next, fireImmediately: true);

    _backgroundGate = BackgroundPlaybackGate(
      backgroundEnabled: () => ref.read(playbackSettingsProvider).backgroundPlay,
      shouldPause: () =>
          (_transport?.isPlaying ?? false) &&
          _presentationMode != PresentationMode.pip &&
          _presentationMode != PresentationMode.floating,
      pause: () async {
        _backgroundPausedHandle = _handle?.id;
        try {
          await _handle?.pause();
        } on Object {
          // A player that will not answer still counts as paused here.
        }
      },
      canResume: () =>
          _backgroundPausedHandle != null &&
          _handle != null &&
          _handle?.id == _backgroundPausedHandle &&
          !_sleepStopped &&
          !(_transport?.isPlaying ?? false),
      resume: () async {
        _backgroundPausedHandle = null;
        try {
          await _handle?.play();
        } on Object {
          // The transport's own state decides what the bar shows next.
        }
      },
    );
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _goRouter = GoRouter.maybeOf(context);
    final route = ModalRoute.of(context);
    if (route is! ModalRoute<void> || identical(route, _route)) return;
    if (_route != null) _routeObserver?.unsubscribe(this);
    _route = route;
    final observer = ref.read(routeObserverProvider);
    _routeObserver = observer;
    observer.subscribe(this, route);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _backgroundGate?.handleLifecycle(state);
  }

  /// Only an opaque `PageRoute` covering the player pauses it — non-opaque
  /// panels/dialogs (`AppPanel` More, sleep, comments, confirms) play on, and
  /// More -> child panel transitions are guarded by `_panelSwitchDepth` so
  /// they never produce a `pause -> play -> pause` stutter (A3).
  @override
  void didPushNext() {
    final route = _route;
    final covering = route == null ? null : _routeObserver?.coveringOf(route);
    final overlay = _panelSwitchDepth > 0 || (covering != null && !covering.opaque);
    _routeCoverCounted.add(!overlay);
    if (overlay) return;
    _routeCoverDepth++;
    if (_routeCoverDepth != 1) return;
    _routeCovered = true;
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
    final counted = _routeCoverCounted.isEmpty || _routeCoverCounted.removeLast();
    if (!counted) return;
    if (_routeCoverDepth > 0) _routeCoverDepth--;
    if (_routeCoverDepth > 0) return;
    final covered = _routeCovered;
    final generation = ++_routePauseGeneration;
    final pausedHandleId = _routePausedHandleId;
    final pause = _routePause;
    final handle = _handle;
    final opening = pausedHandleId == null && (_opening || handle == null);
    _routeCovered = false;
    _routeResumeWhenReady = opening && covered && _routeAutoplayRequested && !_sleepStopped;
    _routePausedHandleId = null;
    _routePause = null;
    if (_routeResumeWhenReady) return;
    if (pausedHandleId == null || handle == null || handle.id != pausedHandleId) return;
    unawaited(_resumeAfterRoute(handle, pause, generation));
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
      // Returning to the page does not turn a refused play into a page failure.
    }
  }

  void _syncScreenWake(bool hold) {
    if (hold == _screenHeld) return;
    _screenHeld = hold;
    unawaited((hold ? _screenAwake.enable() : _screenAwake.disable()).catchError((Object _) {}));
  }

  void _holdSound() {
    unawaited(
      _audioArbiter.claim(
        AudioOwner(AudioOwnerKind.audiobook, 'hongguo:${widget.seriesId}'),
        () => _handle?.pause() ?? Future<void>.value(),
      ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    // Capture values before tearing the engine down so the float-on-exit
    // handoff and final checkpoint never touch a disposed `ref` or handle.
    final lastPosition = _transport?.position;
    final lastDuration = _transport?.duration;
    if (_floatOnExitReady()) {
      unawaited(_floatOnExit());
    }
    _routePauseGeneration++;
    _routeCovered = false;
    _routeCoverDepth = 0;
    _routeResumeWhenReady = false;
    _routeAutoplayRequested = false;
    _routePausedHandleId = null;
    _routePause = null;
    if (_route != null) _routeObserver?.unsubscribe(this);
    _route = null;
    _audioArbiter.release(AudioOwner(AudioOwnerKind.audiobook, 'hongguo:${widget.seriesId}'));
    _backgroundGate?.dispose();
    _backgroundGate = null;
    unawaited(_screenAwake.disable().catchError((Object _) {}));
    final handle = _handle;
    if (handle != null) {
      if (_presentationMode != PresentationMode.normal) {
        unawaited(_presentationNotifier.exit(handle.id));
      }
      unawaited(silencePlayer(handle));
      unawaited(_kernel.release(handle.id));
    }
    WidgetsBinding.instance.removeObserver(this);
    if (!_miniWindowHanded) {
      unawaited(
        Future.microtask(
          () => _saveProgress(force: true, positionOverride: lastPosition, durationOverride: lastDuration),
        ),
      );
    }
    // `_proxyUrl` only holds URLs this page still owns: URLs handed to the
    // mini window were moved out of `_proxyUrl` into leases, so they are NOT
    // forgotten here while the mini window reads them (A9 root fix).
    final proxyUrl = _proxyUrl;
    _proxyUrl = null;
    if (proxyUrl != null) _streamProxy.forget(proxyUrl);
    _autoHide.dispose();
    _volumeHudTimer?.cancel();
    _volumeSaveTimer?.cancel();
    _leaveTimer?.cancel();
    _sleepTicker?.cancel();
    _recoveryTimer?.cancel();
    _recoveryTicker?.cancel();
    _keySeekTimer?.cancel();
    _nextTimer?.cancel();
    _seekHudTimer?.cancel();
    _networkWait?.close();
    _networkWait = null;
    unawaited(_transportSub?.cancel() ?? Future<void>.value());
    unawaited(_eventSub?.cancel() ?? Future<void>.value());
    unawaited(_geometrySub?.cancel() ?? Future<void>.value());
    scheduleMicrotask(_danmakuNotifier.stop);
    _pageFocus.dispose();
    _playFocus.dispose();
    _railDoorFocus.dispose();
    _railCloseFocus.dispose();
    if (_volumeTouched) {
      unawaited(_volumeSettings.setVolume(_volume));
    }
    super.dispose();
  }

  /// Initial load: all resume resolution (explicit `episodeVid` / `episodeIndex`
  /// from route, otherwise newer of local/cloud checkpoint by `updatedAt`)
  /// runs through the shared `resolveHongguoResume` (A6).
  Future<void> _load() async {
    if (_loadInFlight || _disposed) return;
    _loadInFlight = true;
    _stopWaiting();
    setState(() {
      _loading = true;
      _error = null;
      _transport = null;
    });
    try {
      final detail = await ref.read(hongguoClientProvider).detail(widget.seriesId);
      if (!mounted || _disposed) return;
      setState(() {
        _detail = detail;
        _loading = false;
        _loadInFlight = false;
      });
      final episodes = detail.episodes;
      if (episodes.isEmpty) return;
      final local = ref.read(hongguoLibraryProvider).progressOf(widget.seriesId);
      final signedIn = ref.read(hongguoAccountProvider.select<bool>((s) => s.signedIn));
      final cloud = signedIn ? _readCloudCheckpoint(widget.seriesId) : null;
      final target = resolveHongguoResume(
        episodes: episodes,
        local: local,
        cloud: cloud,
        episodeVid: widget.episodeVid,
        episodeIndex: widget.episodeIndex,
        resumeSeconds: _resumeSeconds ?? widget.resumeSeconds,
      );
      final chosen = target?.episode ?? episodes.first;
      await _openEpisode(chosen, resume: target?.positionSeconds ?? 0);
    } on Object catch (error) {
      appLog.forCategory('hongguo.play').warning('playback step failed', fields: {'error': '$error'});
      if (!mounted || _disposed) return;
      setState(() {
        _loading = false;
        _loadInFlight = false;
        _error = hongguoFailureText(error);
      });
    }
  }

  /// Reads the loaded cloud checkpoint (present once cloud history was
  /// fetched by account/history/detail surfaces while signed in).
  HongguoCloudProgress? _readCloudCheckpoint(String seriesId) {
    if (!mounted) return null;
    return hongguoCloudProgressOf(ref.read(hongguoAccountHistoryProvider).items, seriesId);
  }

  Future<void> _openEpisode(
    HongguoEpisode episode, {
    double? resume,
    bool recovering = false,
    bool downgrade = false,
    bool autoplay = true,
    HongguoRendition? preferredRendition,
  }) async {
    if (_disposed || !mounted) return;
    if (_opening) {
      _pendingEpisode = (
        episode: episode,
        resume: resume,
        recovering: recovering,
        downgrade: downgrade,
        autoplay: autoplay,
        preferredRendition: preferredRendition,
      );
      return;
    }
    _stopWaiting();
    final sameEpisode = _episode?.vid == episode.vid;
    // Checkpoint the OLD episode's REAL position before switching (never its
    // end / next-episode completed — G10/A6).
    if (!recovering) _saveProgress(force: true);
    if (!sameEpisode) {
      _recovery.reset();
      _autoDowngrades = 0;
      _attempted = null;
      _lastFailure = null;
      _retryPosition = Duration.zero;
    }
    _retireNextNotice();
    setState(() {
      _opening = true;
      _error = null;
      _episode = episode;
      _transport = null;
      _dragSeconds = null;
      _finished = false;
      if (!recovering) _sleepStopped = false;
    });
    _routeAutoplayRequested = autoplay && !_sleepStopped;
    _routePauseGeneration++;
    _routePausedHandleId = null;
    _routePause = null;
    _routeResumeWhenReady = false;
    final client = ref.read(hongguoClientProvider);
    final previous = _handle;
    if (previous != null) {
      try {
        await previous.pause();
      } on Object {
        // The switch itself reports a player that will not answer.
      }
    }
    if (!mounted || _disposed) return;
    String? attemptUrl;
    try {
      final ladder = await client.playbackLadder(episode.vid, ahead: _aheadVids(episode));
      if (!mounted || _disposed) return;
      _lastLadder = ladder;
      final lessons = ref.read(hongguoDecoderLessonsProvider);
      final maxHeight = ref.read(hongguoSettingsProvider).quality.maxHeight;
      final attempted = _attempted;
      final rendition =
          preferredRendition ??
          (downgrade && attempted != null
              ? hongguoLowerRendition(ladder, attempted, maxHeight, learnedFailures: lessons) ??
                    hongguoPickRendition(ladder, maxHeight, learnedFailures: lessons)
              : hongguoPickRendition(ladder, maxHeight, learnedFailures: lessons));
      _attempted = rendition;
      final retired = _proxyUrl;
      final url = await ref.read(hongguoStreamProxyProvider).register(rendition);
      attemptUrl = url;
      if (!mounted || _disposed) {
        _streamProxy.forget(url);
        return;
      }
      final existing = _handle;
      final handle =
          existing ??
          await _kernel.create(
            config: PlayerConfig(name: 'hongguo', volume: _volume, muted: _effectivelyMuted),
            preferredBackend: ref.read(playerKernelBackendProvider).id,
          );
      if (!mounted || _disposed) {
        if (existing == null) {
          unawaited(silencePlayer(handle));
          unawaited(_kernel.release(handle.id));
        }
        _streamProxy.forget(url);
        return;
      }
      _handle = handle;
      _bind(handle);
      _holdSound();
      FloatingVideoWindow.dismiss();
      await _applyEngineOptions(handle);
      final uri = Uri.parse(url);
      await handle.open(
        PlayerSource.of(
          id: SourceId('hongguo:${widget.seriesId}:${episode.vid}:${DateTime.now().microsecondsSinceEpoch}'),
          uri: uri,
          type: SourceType.remote,
          protocol: SourceProtocol.fromScheme(uri.scheme),
          format: SourceFormat.fromUri(uri),
          title: _detail?.meta.title ?? episode.title,
        ),
        autoPlay: autoplay && !_sleepStopped && !_routeCovered,
      );
      _proxyUrl = url;
      if (retired != null && retired != url) _streamProxy.forget(retired);
      Future<void> step(Future<void> Function() action) async {
        try {
          await action();
        } on Object catch (error) {
          appLog.forCategory('hongguo.play').warning('playback step failed', fields: {'error': '$error'});
        }
      }

      await step(() => handle.setVolume(_volume));
      await step(() => handle.setMute(muted: _effectivelyMuted));
      await step(() => handle.setRate(_speed));
      if (_audioOnly) await step(() => _applyAudioOnly(handle));
      final seekTo = resume ?? _resumeSeconds;
      _resumeSeconds = null;
      if (seekTo != null && seekTo > 0.5) {
        await step(() => handle.seek(Duration(milliseconds: (seekTo * 1000).round())));
      }
      if (!mounted || _disposed) return;
      await _settleRouteAutoplay(handle);
      if (!mounted || _disposed) return;
      setState(() {
        _opening = false;
        _error = null;
      });
      _drainPending(episode);
    } on Object catch (error) {
      appLog.forCategory('hongguo.play').warning('playback step failed', fields: {'error': '$error'});
      if (!mounted || _disposed) return;
      final stale = _handle;
      if (stale != null) {
        _handle = null;
        unawaited(silencePlayer(stale));
        unawaited(_kernel.release(stale.id));
      }
      setState(() => _opening = false);
      if (_drainPending(episode)) return;
      if (!sameEpisode) setState(() => _transport = null);
      final attempt = attemptUrl;
      if (attempt != null && attempt != _proxyUrl) _streamProxy.forget(attempt);
      final retired = _proxyUrl;
      if (retired != null) {
        _proxyUrl = null;
        _streamProxy.forget(retired);
      }
      _onPlaybackFailure(error);
    }
  }

  bool _drainPending(HongguoEpisode settled) {
    final pending = _pendingEpisode;
    _pendingEpisode = null;
    if (pending == null || (pending.episode.vid == settled.vid && pending.preferredRendition == null)) return false;
    unawaited(
      _openEpisode(
        pending.episode,
        resume: pending.resume,
        recovering: pending.recovering,
        downgrade: pending.downgrade,
        autoplay: pending.autoplay,
        preferredRendition: pending.preferredRendition,
      ),
    );
    return true;
  }

  List<String> _aheadVids(HongguoEpisode episode) {
    final episodes = _detail?.episodes ?? const <HongguoEpisode>[];
    final index = episodes.indexWhere((row) => row.vid == episode.vid);
    if (index < 0) return const [];
    return [for (final row in episodes.skip(index + 1).take(2)) row.vid];
  }

  void _onPlaybackFailure(Object error) {
    if (!mounted || _disposed) return;
    final failure = hongguoFailureText(error);
    final position = _transport?.position ?? Duration.zero;
    if (position > Duration.zero) {
      _retryPosition = position;
    } else {
      final episode = _episode;
      final row = ref.read(hongguoLibraryProvider).progressOf(widget.seriesId);
      _retryPosition = row != null && episode != null && row.episodeVid == episode.vid
          ? Duration(milliseconds: row.positionMs)
          : Duration.zero;
    }
    _retryAutoplay = !_sleepStopped;
    _saveProgress(force: true);
    _cancelRecovery();
    final attempted = _attempted;
    final episode = _episode;
    if (attempted != null && episode != null && _transport != null) {
      final learned = ref.read(hongguoDecoderLessonsProvider.notifier).learn(attempted);
      final ladder = _lastLadder;
      if (learned && _autoDowngrades < 2 && ladder != null) {
        final lessons = ref.read(hongguoDecoderLessonsProvider);
        final lower = hongguoLowerRendition(
          ladder,
          attempted,
          ref.read(hongguoSettingsProvider).quality.maxHeight,
          learnedFailures: lessons,
        );
        if (lower != null) {
          _autoDowngrades++;
          setState(() {
            _lastFailure = failure;
            _error = null;
          });
          unawaited(
            _openEpisode(
              episode,
              resume: _retryPosition.inMilliseconds / 1000,
              recovering: true,
              downgrade: true,
              autoplay: _retryAutoplay,
            ),
          );
          return;
        }
      }
    }
    final handle = _handle;
    if (handle != null) unawaited(handle.pause().catchError((Object _) {}));
    setState(() {
      _lastFailure = failure;
      _error = failure;
      _autoRecovery = _recovery.remaining && !_sleepStopped;
    });
    if (!ref.read(isOnlineProvider)) {
      _waitForNetwork();
      return;
    }
    _scheduleRecovery();
  }

  void _waitForNetwork() {
    _cancelRecovery();
    _networkWait?.close();
    setState(() {
      _waitingForNetwork = true;
      _autoRecovery = false;
    });
    _networkWait = ref.listenManual<bool>(isOnlineProvider, (previous, next) {
      if (!next) return;
      _networkWait?.close();
      _networkWait = null;
      if (!mounted || _disposed || _error == null) return;
      final episode = _episode;
      if (episode == null) return;
      setState(() => _waitingForNetwork = false);
      unawaited(
        _openEpisode(episode, resume: _retryPosition.inMilliseconds / 1000, recovering: true, autoplay: _retryAutoplay),
      );
    });
  }

  void _stopWaiting() {
    _networkWait?.close();
    _networkWait = null;
    if (!_waitingForNetwork) return;
    _waitingForNetwork = false;
    if (mounted && !_disposed) setState(() {});
  }

  void _scheduleRecovery() {
    if (!mounted || _disposed || _error == null || !_autoRecovery || _sleepStopped) return;
    final delay = _recovery.delay;
    if (delay == null) {
      setState(() => _autoRecovery = false);
      return;
    }
    _recoveryDeadline = DateTime.now().add(delay);
    _recoveryTimer?.cancel();
    _recoveryTimer = Timer(delay, () {
      if (!mounted || _disposed || _error == null) return;
      _recoveryTicker?.cancel();
      _recoveryTicker = null;
      final episode = _episode;
      if (episode == null || !_recovery.consume()) return;
      unawaited(
        _openEpisode(episode, resume: _retryPosition.inMilliseconds / 1000, recovering: true, autoplay: _retryAutoplay),
      );
    });
    _recoveryTicker?.cancel();
    _recoveryTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _disposed || _error == null) {
        _recoveryTicker?.cancel();
        _recoveryTicker = null;
        return;
      }
      setState(() {});
    });
  }

  void _cancelRecovery() {
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
    _recoveryTicker?.cancel();
    _recoveryTicker = null;
    _recoveryDeadline = null;
  }

  Future<void> _retryNow() async {
    final episode = _episode;
    if (episode == null) {
      await _load();
      return;
    }
    _cancelRecovery();
    _recovery.reset();
    setState(() => _error = null);
    await _openEpisode(episode, resume: _retryPosition.inMilliseconds / 1000, autoplay: _retryAutoplay);
  }

  void _setSleep({int? minutes, int? episodes}) {
    _cancelRecovery();
    _autoRecovery = false;
    if (minutes == null && episodes == null) {
      _sleep.cancel();
      _sleepPickedMinutes = null;
    } else if (minutes != null) {
      _sleep.afterMinutes(minutes);
      _sleepPickedMinutes = minutes;
    } else {
      _sleep.afterEpisodes(episodes!);
      _sleepPickedMinutes = null;
    }
    if (_sleep.active) {
      _sleepShownMinutes = _sleepMinutesCeil();
      _sleepTicker ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _disposed) return;
        if (_sleep.poll()) {
          unawaited(_stopForSleep());
          return;
        }
        final minutes = _sleepMinutesCeil();
        if (minutes == _sleepShownMinutes) return;
        _sleepShownMinutes = minutes;
        setState(() {});
      });
    } else {
      _sleepTicker?.cancel();
      _sleepTicker = null;
    }
    setState(() {});
  }

  /// Whole minutes left computed by ceiling seconds (never `inMinutes` floor
  /// which made the check state vanish after one minute).
  int _sleepMinutesCeil() {
    final left = _sleep.remaining;
    if (left == null) return 0;
    return math.max(1, (left.inMilliseconds + 59999) ~/ 60000);
  }

  Future<void> _stopForSleep() async {
    _sleepStopped = true;
    _backgroundPausedHandle = null;
    _routePauseGeneration++;
    _routePausedHandleId = null;
    _routePause = null;
    _routeResumeWhenReady = false;
    _routeAutoplayRequested = false;
    _sleep.cancel();
    _sleepPickedMinutes = null;
    _sleepTicker?.cancel();
    _sleepTicker = null;
    _cancelRecovery();
    final handle = _handle;
    if (handle != null) {
      try {
        await handle.pause();
      } on Object {
        // The stop itself is what matters.
      }
    }
    _saveProgress(force: true);
    if (!mounted || _disposed) return;
    setState(() => _autoRecovery = false);
    showDsToast(context: context, title: context.t.hongguo.sleepStopped);
  }

  void _bind(PlayerHandle handle) {
    if (_boundPlayer == handle.id) return;
    _boundPlayer = handle.id;
    _aspectRatio = 0;
    unawaited(_transportSub?.cancel() ?? Future<void>.value());
    unawaited(_eventSub?.cancel() ?? Future<void>.value());
    unawaited(_geometrySub?.cancel() ?? Future<void>.value());
    _geometrySub = handle.geometryController.state.listen((state) {
      if (!mounted || _boundPlayer != handle.id) return;
      final size = state.geometry.videoSize;
      if (size.width <= 0 || size.height <= 0) return;
      final ratio = size.width / size.height;
      if (!ratio.isFinite || (_aspectRatio - ratio).abs() < 0.01) return;
      setState(() => _aspectRatio = ratio);
      ref.read(fullscreenDriverProvider).onVideoSize(size.width, size.height);
      ref.read(pipDriverProvider).onVideoSize(size.width, size.height);
    }, onError: (Object _) {});
    _transportSub = handle.playbackStream.listen((state) {
      if (!mounted || _boundPlayer != handle.id) return;
      final previous = _transport;
      final wasPlaying = previous?.isPlaying ?? false;
      _transport = state;
      final healed = state.isPlaying && _error != null;
      if (state.isPlaying) _error = null;
      final chromeUp =
          (!_locked && (_controlsVisible || !state.isPlaying || _error != null)) ||
          (_presentationNotifier.pipOwnsWindow() && ref.read(roomPresentationProvider) == PresentationMode.pip);
      if (healed || chromeUp || playerTransportEdgeBetween(previous, state)) setState(() {});
      _saveProgress();
      if (state.isPlaying) {
        if (wasPlaying != state.isPlaying) _autoHide.schedule();
        if (_routeCovered) unawaited(_pauseForRoute(handle));
        if (_nextSeconds > 0) _retireNextNotice();
      }
      final detail = _detail;
      final episode = _episode;
      if (state.initialized && detail != null && episode != null && kHongguoVidPattern.hasMatch(episode.vid)) {
        ref
            .read(hongguoDanmakuProvider.notifier)
            .start(
              widget.seriesId,
              episode.vid,
              state.duration.inMilliseconds,
              () => _transport?.position.inMilliseconds ?? 0,
            );
      }
    }, onError: (Object _) {});
    _eventSub = handle.adapterEvents.listen((event) {
      if (!mounted || _boundPlayer != handle.id) return;
      switch (event) {
        case final PlayerAdapterErrorEvent error:
          if (_opening) return;
          _onPlaybackFailure(error.message);
        case PlayerAdapterCompleted():
          unawaited(_handleFinished());
        default:
          break;
      }
    }, onError: (Object _) {});
  }

  /// Episode end semantics (A6): `completed: true` is ONLY written when the
  /// LAST episode of the series finishes (or sits at >=95%). Finishing a
  /// mid-series episode writes the bookmark of the NEXT episode at 0ms.
  Future<void> _handleFinished() async {
    if (_finished || _opening || _pendingEpisode != null || !mounted) return;
    _finished = true;
    final episodes = _detail?.episodes ?? const <HongguoEpisode>[];
    final current = _episode;
    if (current == null) return;
    final index = episodes.indexWhere((e) => e.vid == current.vid);
    final hasNext = index >= 0 && index + 1 < episodes.length;
    if (!hasNext) {
      _saveProgress(force: true, episodeEnded: true);
      if (_sleep.episodeEnded()) await _stopForSleep();
      return;
    }
    final next = episodes[index + 1];
    _writeNextBookmark(next);
    if (_sleep.episodeEnded()) {
      await _stopForSleep();
      return;
    }
    final autoPlay = ref.read(hongguoAutoPlayNextProvider);
    if (mounted) setState(() => _nextOfferEpisode = next);
    if (autoPlay) {
      _armNextCountdown(next);
    }
  }

  void _writeNextBookmark(HongguoEpisode next) {
    final detail = _detail;
    final count = detail != null && detail.meta.episodeCount > 0
        ? detail.meta.episodeCount
        : (detail?.episodes.length ?? 0);
    _library.saveProgress(
      HongguoWatchProgress(
        seriesId: widget.seriesId,
        title: detail?.meta.title ?? '',
        cover: detail?.meta.cover ?? '',
        episodeIndex: next.index,
        episodeVid: next.vid,
        positionMs: 0,
        durationMs: 0,
        completed: false,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
        episodeCount: count,
      ),
    );
    final credentials = _accountCredentials;
    if (credentials != null && credentials.cookie.isNotEmpty) {
      unawaited(
        _accountClient
            .upload(
              credentials,
              seriesId: widget.seriesId,
              episodeVid: next.vid,
              episodeIndex0: math.max(0, next.index - 1),
              positionMs: 0,
              durationMs: 0,
              episodeCount: count,
            )
            .catchError((Object _) {}),
      );
    }
  }

  void _armNextCountdown(HongguoEpisode next) {
    _nextTimer?.cancel();
    if (mounted) setState(() => _nextSeconds = 5);
    _nextTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _disposed) {
        timer.cancel();
        return;
      }
      final left = _nextSeconds - 1;
      if (left <= 0) {
        timer.cancel();
        _nextTimer = null;
        final target = _nextOfferEpisode ?? next;
        setState(() {
          _nextSeconds = 0;
          _nextOfferEpisode = null;
        });
        unawaited(_openEpisode(target));
        return;
      }
      setState(() => _nextSeconds = left);
    });
  }

  void _playNextNow() {
    final next = _nextOfferEpisode;
    _retireNextNotice();
    if (next != null) unawaited(_openEpisode(next));
  }

  void _retireNextNotice() {
    _nextTimer?.cancel();
    _nextTimer = null;
    if ((_nextSeconds != 0 || _nextOfferEpisode != null) && mounted) {
      setState(() {
        _nextSeconds = 0;
        _nextOfferEpisode = null;
      });
    }
  }

  Future<void> _togglePlay() async {
    final handle = _handle;
    if (handle == null || !_playerReady) return;
    final playing = _transport?.isPlaying ?? false;
    if (!playing && _sleepStopped) {
      _sleepStopped = false;
      if (mounted) setState(() {});
    }
    try {
      playing ? await handle.pause() : await handle.play();
    } on Object catch (error) {
      appLog.forCategory('hongguo.play').warning('playback step failed', fields: {'error': '$error'});
      if (mounted) showDsToast(context: context, title: hongguoFailureText(error));
    }
  }

  void _toggleLock() {
    if (!_locked && _openPanel != null) setState(() => _openPanel = null);
    setState(() => _locked = !_locked);
    _wake();
  }

  Future<void> _seekTo(double seconds) async {
    final handle = _handle;
    if (handle == null || !_playerReady) return;
    try {
      await handle.seek(Duration(milliseconds: (seconds * 1000).round()));
    } on Object catch (error) {
      appLog.forCategory('hongguo.play').warning('playback step failed', fields: {'error': '$error'});
      if (mounted) showDsToast(context: context, title: hongguoFailureText(error));
    }
  }

  void _nudgeSeek(double delta) {
    final transport = _transport;
    if (transport == null) return;
    final target = transport.position.inMilliseconds / 1000 + delta;
    final end = transport.duration;
    final endSec = end.inMilliseconds / 1000;
    final clamped = target < 0 ? 0.0 : (end > Duration.zero && target > endSec ? endSec : target);
    unawaited(_seekTo(clamped));
    _seekHudTimer?.cancel();
    setState(() => _seekHudDelta = (_seekHudDelta ?? 0) + delta);
    _seekHudTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _seekHudDelta = null);
    });
  }

  Future<void> _setMuted({required bool muted}) async {
    final handle = _handle;
    if (!muted && _globalMute) {
      _globalMute = false;
      unawaited(ref.read(playbackSettingsProvider.notifier).setGlobalMute(value: false));
    }
    if (mounted) setState(() => _muted = muted);
    if (handle == null) return;
    try {
      await handle.setMute(muted: _effectivelyMuted);
    } on Object {
      // A refused mute is not a playback failure.
    }
  }

  Future<void> _setVolume(double volume) async {
    final handle = _handle;
    if (handle == null) return;
    setState(() {
      _volume = volume;
      _volumeTouched = true;
    });
    _volumeSaveTimer?.cancel();
    _volumeSaveTimer = Timer(const Duration(milliseconds: 500), () {
      unawaited(_volumeSettings.setVolume(volume));
    });
    try {
      await handle.setVolume(volume);
    } on Object {
      // Refused volume write is not a playback failure.
    }
  }

  void _showVolumeHud(double value) {
    _volumeHudTimer?.cancel();
    setState(() => _volumeHud = value.clamp(0.0, 1.0));
    _volumeHudTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _volumeHud = null);
    });
  }

  void _wheelVolume(double delta) {
    if (_handle == null) return;
    final step = ref.read(playbackSettingsProvider).volumeWheelStepPercent / 100;
    final next = (_volume + (delta > 0 ? -step : step)).clamp(0.0, 1.0);
    _showVolumeHud(next);
    unawaited(_setVolume(next));
  }

  Future<void> _toggleAudioOnly() async {
    setState(() => _audioOnly = !_audioOnly);
    final handle = _handle;
    if (handle == null) return;
    await _applyAudioOnly(handle);
  }

  Future<void> _applyAudioOnly(PlayerHandle handle) async {
    try {
      await handle.setAudioOnly(audioOnly: _audioOnly);
    } on Object {
      // A kernel without audio-only keeps the picture.
    }
  }

  Future<void> _screenshot() async {
    final handle = _handle;
    if (handle == null) return;
    final file = await capturePlayerFrame(handle, ref.read(appPathsProvider).screenshots, prefix: 'pure_live_hongguo');
    if (!mounted) return;
    final t = context.t;
    showDsToast(
      context: context,
      title: file == null ? t.player.screenshotFailed : t.player.screenshotSaved(name: file.uri.pathSegments.last),
      status: file == null ? DsStatus.danger : DsStatus.success,
    );
  }

  Future<void> _togglePip() async {
    final handle = _handle;
    if (handle == null) return;
    final accepted = await _presentationNotifier.togglePip(handle.id);
    if (accepted || !mounted) return;
    showDsToast(context: context, title: context.t.common.pipUnavailable);
  }

  bool get _miniWindowReady {
    if (!_primaryWindow) return false;
    final handle = _handle;
    return handle != null &&
        handle.source != null &&
        _proxyUrl != null &&
        _presentationMode == PresentationMode.normal &&
        !FloatingVideoWindow.isShowing;
  }

  bool _floatOnExitReady() {
    return _floatWindowOn &&
        _primaryWindow &&
        !FloatingVideoWindow.isShowing &&
        _handle != null &&
        _handle!.source != null &&
        _episode != null &&
        _presentationMode == PresentationMode.normal &&
        (_transport?.isPlaying ?? false) &&
        _proxyUrl != null;
  }

  /// Builds a floating window handoff with REAL proxy lease ownership (A9):
  /// - page gives up `_proxyUrl` to a lease at handoff creation, so page
  ///   `dispose` never forgets the URL the mini window still reads;
  /// - mini window's new handle applies `_storedEngineOptions` on open;
  /// - `onClose` saves the mini window's own last position (whole-series
  ///   completion only on last episode), pushes the REAL player route via
  ///   `RouteNames.hongguoPlayerFor` on reopen, and releases the proxy token
  ///   after a grace delay once the mini window has torn its handle down.
  Future<bool> _showMiniWindow({required bool popPageOnSuccess}) async {
    final handle = _handle;
    final source = handle?.source;
    final episode = _episode;
    final proxyUrl = _proxyUrl;
    if (handle == null || source == null || episode == null || proxyUrl == null) return false;

    // Move ownership of this URL out of page-owned `_proxyUrl` synchronously
    // BEFORE any await so dispose/switch never forgets it.
    final lease = _HongguoProxyLease(proxyUrl, _streamProxy);
    _proxyUrl = null;

    final router = _goRouter;
    final seriesId = widget.seriesId;
    final title = _detail?.meta.title ?? episode.title;
    final cover = _detail?.meta.cover ?? '';
    final episodeVid = episode.vid;
    final episodeIndex = episode.index;
    final durationHint = _transport?.duration ?? Duration.zero;
    final rate = handle.rate;
    final muted = handle.muted;
    final volume = handle.volume;
    final credentials = _accountCredentials;
    final accountClient = _accountClient;
    final library = _library;
    final detail = _detail;
    final isLast = _isLastEpisode(episode, detail);
    final episodeCount = detail != null && detail.meta.episodeCount > 0
        ? detail.meta.episodeCount
        : (detail?.episodes.length ?? 0);
    final options = List<EngineOption>.of(_lastEngineOptions);
    final backend = _kernelBackendId;
    final resumeAt = handle.position;

    void persistWindowPosition(Duration position, Duration duration, bool completed) {
      final totalMs = duration.inMilliseconds > 0 ? duration.inMilliseconds : durationHint.inMilliseconds;
      final posMs = position.inMilliseconds.clamp(0, 1 << 30);
      final done = isLast && (completed || (totalMs > 0 && posMs >= totalMs * 0.95));
      library.saveProgress(
        HongguoWatchProgress(
          seriesId: seriesId,
          title: title,
          cover: cover,
          episodeIndex: episodeIndex,
          episodeVid: episodeVid,
          positionMs: done ? totalMs : posMs,
          durationMs: totalMs,
          completed: done,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
          episodeCount: episodeCount,
        ),
      );
      if (credentials != null && credentials.cookie.isNotEmpty) {
        unawaited(
          accountClient
              .upload(
                credentials,
                seriesId: seriesId,
                episodeVid: episodeVid,
                episodeIndex0: math.max(0, episodeIndex - 1),
                positionMs: posMs,
                durationMs: totalMs,
                episodeCount: episodeCount,
              )
              .catchError((Object _) {}),
        );
      }
    }

    void finishHandoff(Duration position, Duration duration, bool completed, {required bool reopen}) {
      if (lease.closedHandled) return;
      lease.closedHandled = true;
      // Release the proxy token after the mini window's handle teardown has
      // had a frame+drain window to stop issuing Range requests.
      Timer(const Duration(milliseconds: 800), lease.release);
      if (!reopen) {
        persistWindowPosition(position, duration, completed);
        return;
      }
      persistWindowPosition(position, duration, false);
      final resumeSec = position.inMilliseconds / 1000;
      final r = router;
      if (r != null) {
        unawaited(
          r.push(
            RouteNames.hongguoPlayerFor(
              seriesId,
              vid: episodeVid,
              resumeSeconds: resumeSec > 0 ? resumeSec : null,
              index: episodeIndex,
            ),
          ),
        );
      }
    }

    final shown = await FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: title,
        cover: cover,
        module: AppModule.hongguo,
        live: true, // Mini window spec: no seek bar, mute/volume, back arrow.
        resume: resumeAt,
        duration: durationHint,
        rate: rate,
        muted: muted,
        volume: volume,
        open: (kernel) async {
          final created = await kernel.create(
            source: source,
            config: PlayerConfig(name: 'hongguo-mini', playbackRate: rate, muted: muted, volume: volume),
            preferredBackend: backend,
          );
          try {
            await created.applyEngineOptions(options);
          } on Object {
            // Engine options best effort on the mini window handle.
          }
          return created;
        },
        onClose: (position, {required reopen, duration = Duration.zero, completed = false}) {
          finishHandoff(position, duration, completed, reopen: reopen);
        },
      ),
    );
    if (!shown) {
      lease.closedHandled = true;
      // If the page is still alive (manual button), re-attach the URL to the
      // page handle so its own playback continues and token is NOT released.
      if (mounted && !_disposed && popPageOnSuccess && _proxyUrl == null) {
        _proxyUrl = proxyUrl;
      } else {
        lease.release();
      }
      return false;
    }

    if (popPageOnSuccess && mounted && !_disposed) {
      _miniWindowHanded = true;
      unawaited(silencePlayer(handle));
      if (context.canPop()) {
        context.pop();
      } else {
        popPageOrOpenModule(context, ref, fallbackModule: AppModule.hongguo, fallbackItem: NavigationItem.hongguoHome);
      }
    }
    return true;
  }

  Future<void> _floatOnExit() async {
    await _showMiniWindow(popPageOnSuccess: false);
  }

  Future<void> _enterMiniWindow() async {
    _wake();
    await _showMiniWindow(popPageOnSuccess: true);
  }

  bool _isLastEpisode(HongguoEpisode episode, HongguoSeriesDetail? detail) {
    final episodes = detail?.episodes ?? const <HongguoEpisode>[];
    if (episodes.isEmpty) {
      final count = detail?.meta.episodeCount ?? 0;
      return count > 0 && episode.index >= count;
    }
    final idx = episodes.indexWhere((e) => e.vid == episode.vid);
    return idx >= 0 && idx == episodes.length - 1;
  }

  Future<void> _setSpeed(double speed, {bool announce = false, bool persist = true}) async {
    final handle = _handle;
    if (handle == null) return;
    if (_speedLocked && speed != _holdSpeed) _speedLocked = false;
    setState(() => _speed = speed);
    if (persist) ref.read(hongguoSessionSpeedProvider.notifier).set(speed);
    if (announce && mounted) {
      showDsToast(
        context: context,
        title: context.t.hongguo.speedSwitched(rate: playerRateLabel(speed)),
      );
    }
    try {
      await handle.setRate(speed);
    } on Object {
      // Refused rate change is not a playback failure.
    }
  }

  void _beginHold() {
    final handle = _handle;
    if (handle == null || !_playerReady || _error != null) return;
    _autoHide.cancel();
    _speedBeforeHold = _speed;
    setState(() => _holding = true);
    if (!_speedLocked) unawaited(handle.setRate(_holdSpeed).catchError((Object _) {}));
  }

  void _holdMoved(double dy) {
    if (!_holding) return;
    if (!_speedLocked && dy <= -40) {
      setState(() {
        _speedLocked = true;
        _lockedFromSpeed = _speedBeforeHold == _holdSpeed ? 1 : _speedBeforeHold;
        _speed = _holdSpeed;
      });
      showDsToast(context: context, title: context.t.hongguo.speedLockedToast);
    } else if (_speedLocked && dy >= 40) {
      setState(() {
        _speedLocked = false;
        _speedBeforeHold = _lockedFromSpeed;
      });
      unawaited(_setSpeed(_lockedFromSpeed, persist: false));
      showDsToast(context: context, title: context.t.hongguo.speedUnlockedToast);
    }
  }

  void _endHold() {
    if (!_holding) return;
    setState(() => _holding = false);
    _autoHide.schedule();
    if (_speedLocked) return;
    unawaited(_setSpeed(_speedBeforeHold, persist: false));
  }

  void _endSwipe(double velocity) {
    final travelled = _swipeDy;
    _swipeDy = 0;
    if (travelled.abs() < 48 && velocity.abs() < 320) return;
    final next = travelled != 0 ? travelled < 0 : velocity < 0;
    _switchEpisode(next: next);
  }

  void _switchEpisode({required bool next}) {
    final episodes = _detail?.episodes ?? const <HongguoEpisode>[];
    final current = _episode;
    if (current == null || episodes.isEmpty) return;
    final index = episodes.indexWhere((episode) => episode.vid == current.vid);
    if (index < 0) return;
    final target = next
        ? (index + 1 < episodes.length ? episodes[index + 1] : null)
        : (index > 0 ? episodes[index - 1] : null);
    if (target == null) {
      final t = context.t;
      showDsToast(context: context, title: next ? t.hongguo.lastEpisode : t.hongguo.firstEpisode);
      return;
    }
    // Saves old episode's real position inside `_openEpisode`.
    _wake();
    unawaited(_openEpisode(target));
  }

  /// Episode cell tap inside a panel or in-page shelf: picking the current
  /// episode never silently restarts (offers replay confirm) and never dies
  /// inert; other episodes switch cleanly (A7).
  void _onEpisodePicked(HongguoEpisode episode, {bool closeInStagePanel = false}) {
    if (closeInStagePanel) _closePanel();
    if (episode.vid == _episode?.vid && _episode != null) {
      unawaited(() async {
        final confirmed = await showAppConfirm(
          context: context,
          title: context.t.hongguo.replayCurrentEpisodeTitle,
          description: context.t.hongguo.replayCurrentEpisodeBody,
          confirmLabel: context.t.hongguo.replayFromStartVerb,
          cancelLabel: context.t.common.cancel,
        );
        if (!confirmed || !mounted) return;
        unawaited(_openEpisode(episode, resume: 0));
      }());
      return;
    }
    unawaited(_openEpisode(episode));
  }

  List<EngineOption> _storedEngineOptions() => playerStoredEngineOptions(
    hardwareDecoding: ref.read(playbackSettingsProvider).hardwareDecoding,
    tuning: ref.read(playerTuningProvider),
    proxy: null,
    preset: ref.read(modulePlayerPresetsProvider)[PlayerModuleScope.hongguo],
  );

  Future<void> _applyEngineOptions(PlayerHandle handle, {List<EngineOption> extra = const []}) async {
    final options = <EngineOption>[..._storedEngineOptions(), ...extra];
    _lastEngineOptions = options;
    try {
      await handle.applyEngineOptions(options);
    } on Object {
      // A refused engine option is not a playback failure.
    }
  }

  Future<void> _toggleWindowFullscreen() async {
    final handle = _handle;
    if (handle == null) return;
    await _presentationNotifier.toggleWindowFullscreen(handle.id);
  }

  Future<void> _toggleFullscreen() async {
    final handle = _handle;
    if (handle == null) return;
    await _presentationNotifier.toggleFullscreen(handle.id);
  }

  /// The single back ladder used by EVERY visible back entry (StageTopBar
  /// back, error state back), Esc / Alt+Left, system back (`PopScope`) and TV
  /// BACK: close app panel -> close in-stage panel -> unlock -> exit window /
  /// PiP mode -> fold TV HUD -> leave via `popPageOrOpenModule` (never bare
  /// `go('/popular')` and never `maybePop` into a dead end).
  void handleBack() {
    if (!mounted) return;
    if (_appPanelCount > 0) {
      Navigator.of(context, rootNavigator: true).maybePop();
      return;
    }
    if (_openPanel != null) {
      _closePanel();
      return;
    }
    if (_locked) {
      setState(() => _locked = false);
      _wake();
      return;
    }
    final handle = _handle;
    if (handle != null && _presentationMode != PresentationMode.normal) {
      if (_presentationNotifier.pipOwnsWindow()) {
        unawaited(_togglePip());
      } else {
        unawaited(_presentationNotifier.exit(handle.id));
      }
      return;
    }
    if (_isTv && _controlsVisible && (_transport?.isPlaying ?? false)) {
      _autoHide.cancel();
      setState(() => _controlsVisible = false);
      return;
    }
    popPageOrOpenModule(context, ref, fallbackModule: AppModule.hongguo, fallbackItem: NavigationItem.hongguoHome);
  }

  void _onSystemBack(bool didPop, Object? result) {
    if (didPop) return;
    handleBack();
  }

  TrayPlaybackSnapshot? _traySnapshot(WidgetRef ref) {
    final handle = _handle;
    if (!_playerReady || _error != null || handle == null) return null;
    final detail = _detail;
    final episode = _episode;
    final seriesTitle = detail?.meta.title ?? '';
    final title = episode == null
        ? seriesTitle
        : seriesTitle.isEmpty
        ? episode.title
        : '$seriesTitle · ${context.t.hongguo.episodeLabel(index: episode.index)}';
    if (title.isEmpty) return null;
    final previous = _previousEpisode();
    final next = _nextEpisode();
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
        TrayPlaybackAction.previousEpisode,
        TrayPlaybackAction.nextEpisode,
        TrayPlaybackAction.close,
      },
      disabled: {
        if (previous == null) TrayPlaybackAction.previousEpisode,
        if (next == null) TrayPlaybackAction.nextEpisode,
      },
    );
  }

  Future<void> _executeTrayAction(TrayPlaybackAction action) async {
    if (!mounted) return;
    switch (action) {
      case TrayPlaybackAction.show:
        await ref.read(appWindowContextProvider).host.show();
      case TrayPlaybackAction.togglePlay:
        await _togglePlay();
      case TrayPlaybackAction.rewind:
        _nudgeSeek(-10);
      case TrayPlaybackAction.forward:
        _nudgeSeek(10);
      case TrayPlaybackAction.mute:
        await _setMuted(muted: !_effectivelyMuted);
      case TrayPlaybackAction.screenshot:
        await _screenshot();
      case TrayPlaybackAction.previousEpisode:
        final previous = _previousEpisode();
        if (previous != null) await _openEpisode(previous);
      case TrayPlaybackAction.nextEpisode:
        final next = _nextEpisode();
        if (next != null) await _openEpisode(next);
      case TrayPlaybackAction.close:
        handleBack();
      case TrayPlaybackAction.previous:
      case TrayPlaybackAction.next:
      case TrayPlaybackAction.previousPart:
      case TrayPlaybackAction.nextPart:
      case TrayPlaybackAction.openQueue:
      case TrayPlaybackAction.openGuide:
      case TrayPlaybackAction.openChat:
      case TrayPlaybackAction.startRecording:
      case TrayPlaybackAction.stopRecording:
        break;
    }
  }

  /// Saves position with `completed: true` ONLY on the last episode at >=95%
  /// or `episodeEnded: true`. Uses ONLY cached fields (`_library`,
  /// `_accountClient`) so it is safe to call from dispose microtasks.
  void _saveProgress({
    bool force = false,
    bool episodeEnded = false,
    Duration? positionOverride,
    Duration? durationOverride,
  }) {
    final episode = _episode;
    if (episode == null) return;
    final total = durationOverride?.inMilliseconds ?? _transport?.duration.inMilliseconds ?? 0;
    final position = positionOverride?.inMilliseconds ?? _transport?.position.inMilliseconds ?? 0;
    if (total <= 0 || position <= 0) return;
    final now = DateTime.now();
    if (!force && now.difference(_lastSave) < const Duration(seconds: 5)) return;
    _lastSave = now;
    final detail = _detail;
    final isLast = _isLastEpisode(episode, detail);
    final wholeSeriesDone = isLast && (episodeEnded || position >= total * 0.95);
    final episodeCount = detail != null && detail.meta.episodeCount > 0
        ? detail.meta.episodeCount
        : (detail?.episodes.length ?? 0);
    _library.saveProgress(
      HongguoWatchProgress(
        seriesId: widget.seriesId,
        title: detail?.meta.title ?? episode.title,
        cover: detail?.meta.cover ?? '',
        episodeIndex: episode.index,
        episodeVid: episode.vid,
        positionMs: wholeSeriesDone ? total : position,
        durationMs: total,
        completed: wholeSeriesDone,
        updatedAt: now.millisecondsSinceEpoch,
        episodeCount: episodeCount,
      ),
    );
    final credentials = _accountCredentials;
    if (credentials == null || credentials.cookie.isEmpty) return;
    if (!force && now.difference(_lastCloudSave) < const Duration(seconds: 30)) return;
    _lastCloudSave = now;
    unawaited(
      _accountClient
          .upload(
            credentials,
            seriesId: widget.seriesId,
            episodeVid: episode.vid,
            episodeIndex0: math.max(0, episode.index - 1),
            positionMs: position,
            durationMs: total,
            episodeCount: episodeCount,
          )
          .catchError((Object _) {}),
    );
  }

  bool get _isTv {
    try {
      return ref.read(adaptiveDeviceProvider).isTv;
    } on Object {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    _accountCredentials = ref.read(hongguoAccountProvider).credentials;
    ref.listen(playbackSettingsProvider.select((settings) => settings.globalMute), (previous, next) {
      if (previous == next) return;
      if (mounted) setState(() => _globalMute = next);
      final handle = _handle;
      if (handle != null) {
        unawaited(handle.setMute(muted: _muted || next).catchError((Object _) {}));
      }
    });
    ref.listen(playerProxyProvider, (previous, next) {
      if (previous == next) return;
      final handle = _handle;
      if (handle != null) unawaited(_applyEngineOptions(handle));
    });
    ref.listen(playbackSettingsProvider.select((settings) => settings.hardwareDecoding), (previous, next) {
      if (previous == next) return;
      final handle = _handle;
      if (handle != null) unawaited(_applyEngineOptions(handle));
    });
    ref.listen(playerTuningProvider, (previous, next) {
      if (previous == next) return;
      unawaited(_applyTuning(previous, next));
    });
    ref.listen(roomPresentationProvider, (previous, next) {
      if (previous == null || previous == PresentationMode.normal || next != PresentationMode.normal) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
          _pageFocus.requestFocus();
        }
      });
    });
    ref.listen(roomPresentationProvider, (previous, next) {
      if (next != PresentationMode.fullscreen || previous == PresentationMode.fullscreen) return;
      applyFullscreenOrientation(_screenOrientation, aspectRatio: _aspectRatio);
    });
    ref.listen(hongguoDownloadsProvider, (previous, next) {
      final episode = _episode;
      if (episode == null) return;
      final before = {for (final item in previous ?? const <HongguoDownloadItem>[]) item.id: item.phase};
      for (final item in next) {
        if (item.id != episode.vid || before[item.id] == item.phase) continue;
        if (!mounted) return;
        final t = context.t;
        if (item.phase == HongguoDownloadPhase.done) {
          showDsToast(
            context: context,
            title: t.hongguo.downloadDone(name: item.fileName),
            status: DsStatus.success,
          );
        } else if (item.phase == HongguoDownloadPhase.failed) {
          showDsToast(
            context: context,
            title: t.settings.downloadStatusFailed,
            description: downloadFailureText(item.error),
            status: DsStatus.danger,
          );
        }
      }
    });

    final device = ref.watch(adaptiveDeviceProvider);
    final tv = device.isTv;
    final presentation = ref.watch(roomPresentationProvider);

    final bindings = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.escape): handleBack,
      const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): handleBack,
    };
    if (!_isTv) {
      bindings.addAll(<ShortcutActivator, VoidCallback>{
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.space)): () => gatedKey(() {
          _wake();
          unawaited(_togglePlay());
        }),
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.keyF)): () => gatedKey(() {
          _wake();
          unawaited(_toggleFullscreen());
        }),
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.f11)): () => gatedKey(() {
          _wake();
          unawaited(_toggleWindowFullscreen());
        }),
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowLeft)): () =>
            gatedKey(() => _nudgeKeySeek(-1)),
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowRight)): () =>
            gatedKey(() => _nudgeKeySeek(1)),
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowUp)): () => gatedKey(() {
          _wake();
          final step = ref.read(playbackSettingsProvider).volumeWheelStepPercent / 100;
          _showVolumeHud((_volume + step).clamp(0.0, 1.0));
          unawaited(_setVolume((_volume + step).clamp(0.0, 1.0)));
        }),
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowDown)): () => gatedKey(() {
          _wake();
          final step = ref.read(playbackSettingsProvider).volumeWheelStepPercent / 100;
          _showVolumeHud((_volume - step).clamp(0.0, 1.0));
          unawaited(_setVolume((_volume - step).clamp(0.0, 1.0)));
        }),
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.keyM)): () =>
            gatedKey(() => unawaited(_setMuted(muted: !_effectivelyMuted))),
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.comma)): () => gatedKey(() {
          final idx = _nearestSpeedIndex();
          if (idx > 0) unawaited(_setSpeed(_speedChoices[idx - 1], announce: true));
        }),
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.period)): () => gatedKey(() {
          final idx = _nearestSpeedIndex();
          if (idx < _speedChoices.length - 1) unawaited(_setSpeed(_speedChoices[idx + 1], announce: true));
        }),
      });
      for (final activator in vodShortcutsHelpActivators()) {
        bindings[NotWhileEditingActivator(activator)] = () => gatedKey(() {
          _wake();
          unawaited(showVodShortcuts(context, tv: tv, windowFullscreen: _desktop));
        });
      }
    }

    final scaffold = LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? constraints.maxWidth : MediaQuery.sizeOf(context).width;
        final h = constraints.maxHeight.isFinite ? constraints.maxHeight : MediaQuery.sizeOf(context).height;
        final presentationController = ref.read(roomPresentationProvider.notifier);
        final immersive = presentationController.modeOwnsWindow(presentation);
        final playbackLayout = PlaybackLayout.fromFacts(
          facts: AdaptiveLayoutScope.of(context),
          device: device,
          containerSize: Size(w, h),
          mediaAspectRatio: _aspectRatio,
        );
        final landscapeImmersive = playbackLayout.landscapeImmersive;
        final fullStageOverlay = immersive || landscapeImmersive;
        _lastStageWidth = w;
        _lastImmersive = fullStageOverlay;

        return ColoredBox(
          color: OnVideoColors.ground,
          child: Focus(
            focusNode: _pageFocus,
            autofocus: true,
            onKeyEvent: _onRootKey,
            child: CallbackShortcuts(
              bindings: bindings,
              child: fullStageOverlay
                  ? _immersiveStage(context, tv: tv, w: w, h: h, landscapeImmersive: landscapeImmersive)
                  : _windowedBody(context, tv: tv, w: w, h: h),
            ),
          ),
        );
      },
    );

    return PlayerBarTier(
      tv: tv,
      child: TrayPlaybackBinding(
        sessionId: 'hongguo:${widget.seriesId}',
        module: AppModule.hongguo,
        snapshot: _traySnapshot,
        execute: _trayExecutor,
        child: PopScope(canPop: false, onPopInvokedWithResult: _onSystemBack, child: scaffold),
      ),
    );
  }

  void gatedKey(VoidCallback verb) {
    if (_locked || _openPanel != null) return;
    verb();
  }

  int _nearestSpeedIndex() {
    var nearest = 0;
    for (var i = 1; i < _speedChoices.length; i++) {
      if ((_speedChoices[i] - _speed).abs() < (_speedChoices[nearest] - _speed).abs()) nearest = i;
    }
    return nearest;
  }

  void _nudgeKeySeek(int direction) {
    _wake();
    _keySeekSteps++;
    _keySeekTimer?.cancel();
    _keySeekTimer = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _keySeekSteps = 0;
    });
    _nudgeSeek(direction * 5 * _keySeekSteps.toDouble());
  }

  /// Root key handler for TV remote keys (and Escape fallthrough) — never
  /// hijacks button focus for `←`/`→` or OK (`select`).
  KeyEventResult _onRootKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (hongguoFocusIsEditingLocal()) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      handleBack();
      return KeyEventResult.handled;
    }
    if (!_isTv) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.contextMenu) {
      if (_locked) return KeyEventResult.handled;
      unawaited(_openMorePanel());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.select || key == LogicalKeyboardKey.gameButtonA) {
      final primary = FocusManager.instance.primaryFocus;
      if (primary == null || primary == _pageFocus) {
        if (!_locked) {
          _wake();
          unawaited(_togglePlay());
        } else {
          _wake();
        }
        return KeyEventResult.handled;
      }
      // Buttons/panels handle `select` via outer HongguoTvKeyScope.
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.arrowRight) {
      final primary = FocusManager.instance.primaryFocus;
      if (primary == _pageFocus || primary == null) {
        if (_locked) return KeyEventResult.handled;
        _wake();
        _nudgeSeek(key == LogicalKeyboardKey.arrowLeft ? -10 : 10);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      final primary = FocusManager.instance.primaryFocus;
      if (!_controlsVisible || primary == _pageFocus || primary == null) {
        _wake();
        if (!_locked && (_openPanel == null)) {
          _showPanel(_HongguoPanel.episodes);
        }
        return KeyEventResult.handled;
      }
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      if (!_controlsVisible) {
        _wake();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  bool hongguoFocusIsEditingLocal() {
    var editing = false;
    FocusManager.instance.primaryFocus?.context?.visitAncestorElements((element) {
      if (element.widget is EditableText) {
        editing = true;
        return false;
      }
      return true;
    });
    return editing;
  }

  // -------------------------------------------------------------------------
  // Stage layers (unified for immersive, landscapeImmersive and windowed)
  // -------------------------------------------------------------------------

  double get _pictureAspect => _aspectRatio > 0 && _aspectRatio.isFinite ? _aspectRatio : 9 / 16;

  Widget _pictureAndDanmaku(PlayerHandle? handle, double aspect) {
    final danmaku = ref.watch(hongguoDanmakuSettingsProvider);
    final danmakuItems = ref.watch(hongguoDanmakuProvider).items;
    return ColoredBox(
      color: OnVideoColors.ground,
      child: Center(
        child: AspectRatio(
          aspectRatio: aspect,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (handle != null)
                MediaPlayerView(key: _playerKey, handle: handle, fit: ref.watch(playbackSettingsProvider).fit.boxFit)
              else
                const ColoredBox(color: OnVideoColors.ground),
              if (handle != null && danmaku.enabled && danmakuItems.isNotEmpty)
                Positioned.fill(
                  child: HongguoDanmakuLayer(
                    items: danmakuItems,
                    positionMs: () => _transport?.position.inMilliseconds ?? 0,
                    playing: () => _transport?.isPlaying ?? false,
                    settings: danmaku,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _immersiveStage(
    BuildContext context, {
    required bool tv,
    required double w,
    required double h,
    required bool landscapeImmersive,
  }) {
    final handle = _handle;
    final transport = _transport;
    final detail = _detail;
    final playing = transport?.isPlaying ?? false;
    final ready = _playerReady;
    _syncScreenWake(playing && ref.watch(keepScreenOnProvider));
    final presentation = ref.watch(roomPresentationProvider);
    final smallWindow = presentation == PresentationMode.pip && _presentationNotifier.pipOwnsWindow();
    final showBar = !_locked && (_controlsVisible || !playing || _error != null);
    final topBarH = showBar ? 44.0 + MediaQuery.paddingOf(context).top : 0.0;
    final dockH = showBar ? _dockHeight : 0.0;

    // Fitted picture rect inside the stage for gesture placement.
    final aspect = _pictureAspect;
    var frameW = w;
    var frameH = w / aspect;
    if (frameH > h && h > 0) {
      frameH = h;
      frameW = h * aspect;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: _pictureAndDanmaku(handle, aspect)),
        if (_audioOnly && handle != null) _audioOnlyOverlay(context, detail),
        // Gesture layer only on the picture area, never wrapping bars/buttons.
        if (!smallWindow)
          Positioned(
            left: math.max<double>(0, (w - frameW) / 2),
            top: math.max<double>(0, (h - frameH) / 2),
            width: math.min(w, frameW),
            height: math.min(h, frameH),
            child: _pictureGestureLayer(ready: ready, immersiveGestures: true),
          ),
        if (_volumeHud case final value?)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(child: PlayerVolumeHud(value: value)),
            ),
          ),
        if (_seekHudDelta != null)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: _DarkNoticeText(text: '${_seekHudDelta! >= 0 ? '+' : ''}${_seekHudDelta!.round()}s'),
              ),
            ),
          ),
        // Status layer sits strictly BETWEEN top bar and Dock and paints
        // BEFORE them in Stack order, so it can never cover either.
        if (_stageNeedsStatus)
          PositionedDirectional(
            top: topBarH,
            bottom: dockH,
            start: 0,
            end: 0,
            child: _buildStageStatus(context, immersive: true, tv: tv),
          ),
        // Idle progress hairline while chrome hidden (never while locked).
        if (!showBar && !smallWindow && playing && handle != null && !_locked)
          PositionedDirectional(
            bottom: 0,
            start: 0,
            end: 0,
            child: PlayerIdleProgress(position: transport?.position, duration: transport?.duration, onWake: _wake),
          ),
        // Bottom Dock (measured via GlobalKey, SafeArea bottom protected).
        if (showBar && !smallWindow)
          PositionedDirectional(
            bottom: 0,
            start: 0,
            end: 0,
            child: _buildDock(context, immersive: true, tv: tv, onTopTrigger: false),
          ),
        // Notice zone above Dock top (`bottom = dockHeight + 12`), painted
        // AFTER Dock so countdown / cancel buttons are always reachable.
        if (showBar && !smallWindow)
          PositionedDirectional(
            start: DsSpace.s12,
            end: DsSpace.s12,
            bottom: dockH + DsSpace.s12,
            child: _buildNoticeZone(context),
          ),
        if (_holding && !smallWindow)
          PositionedDirectional(
            top: topBarH + DsSpace.s8,
            end: DsSpace.s12,
            child: PlayerGlassPill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s4),
                child: Text(
                  _speedLocked ? context.t.hongguo.speedLocked : context.t.hongguo.speedHolding,
                  style: DsTheme.of(context).typography.caption.copyWith(color: OnVideoColors.foreground),
                ),
              ),
            ),
          ),
        // Compact action rail on immersive picture end — core 3 verbs only
        // (no like disc, no duplicate next/share cluster).
        if (showBar && !smallWindow && !_holding && _openPanel == null && handle != null && detail != null && w >= 560)
          PositionedDirectional(
            top: topBarH + DsSpace.s8,
            bottom: dockH + 92,
            end: DsSpace.s8,
            child: Align(
              alignment: AlignmentDirectional.bottomCenter,
              child: _actionRail(context.t, detail, onVideo: true),
            ),
          ),
        if (smallWindow)
          _buildSmallWindowSurface(context, handle: handle, playing: playing, ready: ready, transport: transport),
        // In-stage picker layer (scrim separated from card).
        if (showBar && _openPanel != null)
          Positioned.fill(child: _buildOpenPanelLayer(context, tv: tv, immersive: true)),
        // Unified top bar (one only; no second landscapeImmersive capsule).
        if (showBar && !smallWindow)
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            child: MouseRegion(
              onEnter: (_) => _autoHide.cancel(),
              onExit: (_) => _autoHide.schedule(),
              child: _buildTopBar(context, tv: tv, immersive: true, w: w),
            ),
          ),
        // Lock state: exactly one unlock button, follows chrome hide.
        if (_locked && (_controlsVisible || !playing) && !smallWindow)
          Positioned.fill(
            child: Center(
              child: PlayerGlassPill(
                child: PlayerBarButton(
                  icon: DsIcons.unlock,
                  label: context.t.room.unlockControls,
                  onPressed: _toggleLock,
                ),
              ),
            ),
          ),
      ],
    );
  }

  bool get _stageNeedsStatus {
    if (_error != null) return true;
    return _loading || !_playerReady || (_transport?.isBuffering ?? false);
  }

  Widget _windowedBody(BuildContext context, {required bool tv, required double w, required double h}) {
    final inset = PageLayoutScope.insetOf(context);
    final detail = _detail;
    // Windowed page has ONE fixed top StageTopBar at y=0..44 (always present so
    // window drag and caption buttons never vanish).
    final topBar = ColoredBox(
      color: OnVideoColors.solidBar,
      child: SafeArea(
        bottom: false,
        child: _buildTopBar(context, tv: tv, immersive: false, w: w),
      ),
    );

    Widget body;
    if (_loading && detail == null) {
      body = const Center(child: DsSpinner(style: DsSpinnerStyle(size: 28)));
    } else if (_error != null && detail == null) {
      body = _WindowedInitialError(error: _error!, onRetry: () => unawaited(_load()), onBack: handleBack);
    } else if (detail != null && detail.episodes.isEmpty) {
      body = _WindowedInitialError(
        error: context.t.hongguo.playbackEmpty,
        onRetry: () => unawaited(_load()),
        onBack: handleBack,
      );
    } else if (detail != null) {
      body = LayoutBuilder(
        builder: (context, bodyConstraints) {
          final bw = bodyConstraints.maxWidth;
          final bh = bodyConstraints.maxHeight;
          final layout = PlaybackLayout.fromFacts(
            facts: AdaptiveLayoutScope.of(context),
            device: ref.watch(adaptiveDeviceProvider),
            containerSize: Size(bw, bh),
            mediaAspectRatio: _aspectRatio,
          );
          final compact = layout.containerClass == PlaybackWindowClass.compact || bw < 600;
          return _windowedContent(context, detail, inset: inset, bw: bw, bh: bh, compact: compact);
        },
      );
    } else {
      body = const Center(child: DsSpinner(style: DsSpinnerStyle(size: 28)));
    }

    // In non-immersive mode picker overlays float over the whole body area
    // BELOW the top bar so panels never squeeze inside a short stage box.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        topBar,
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              body,
              if (_openPanel != null) Positioned.fill(child: _buildOpenPanelLayer(context, tv: tv, immersive: false)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _windowedContent(
    BuildContext context,
    HongguoSeriesDetail detail, {
    required double inset,
    required double bw,
    required double bh,
    required bool compact,
  }) {
    final playing = _transport?.isPlaying ?? false;
    final handle = _handle;
    final showBar = !_locked && (_controlsVisible || !playing || _error != null);
    _syncScreenWake(playing && ref.watch(keepScreenOnProvider));

    Widget stageBox(double maxH) {
      final aspect = _pictureAspect;
      // Height of stage box bounded by BOTH width and body height budget so
      // below-stage tabs stay reachable on phones and short windows.
      final rawStageH = math.min(
        maxH,
        math.min(kHongguoStageMostHeight, math.min(bw / aspect, bh * (compact ? 0.52 : 0.72))),
      );
      final stageH = math.max<double>(180, rawStageH);
      return Center(
        child: SizedBox(
          width: math.min(bw, stageH * aspect),
          height: stageH,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(DsTheme.of(context).radii.overlay),
            child: ColoredBox(
              color: OnVideoColors.ground,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _pictureAndDanmaku(handle, aspect),
                  if (_audioOnly && handle != null) _audioOnlyOverlay(context, detail),
                  _pictureGestureLayer(ready: _playerReady, immersiveGestures: false),
                  if (_volumeHud case final value?)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Center(child: PlayerVolumeHud(value: value)),
                      ),
                    ),
                  if (_stageNeedsStatus)
                    PositionedDirectional(
                      top: 0,
                      bottom: showBar ? _dockHeight : 0,
                      start: 0,
                      end: 0,
                      child: _buildStageStatus(context, immersive: false, tv: PlayerBarTier.tvOf(context)),
                    ),
                  if (showBar)
                    PositionedDirectional(
                      bottom: 0,
                      start: 0,
                      end: 0,
                      child: _buildDock(
                        context,
                        immersive: false,
                        tv: PlayerBarTier.tvOf(context),
                        onTopTrigger: false,
                        wideRailToggle: !compact,
                      ),
                    )
                  else if (playing && handle != null && !_locked)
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
                  if (_locked && (_controlsVisible || !playing))
                    Positioned.fill(
                      child: Center(
                        child: PlayerGlassPill(
                          child: PlayerBarButton(
                            icon: DsIcons.unlock,
                            label: context.t.room.unlockControls,
                            onPressed: _toggleLock,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final head = _compactInfoRow(context, detail);
    final panelSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        DsTabs<int>(
          value: _watchTab,
          onChanged: (v) => setState(() => _watchTab = v),
          // The station's own tab row — the series page's 44, not a rail of
          // its own measure.
          style: kModuleTabsStyle,
          tabs: [
            DsTab(value: 0, label: Text(context.t.hongguo.episodes)),
            DsTab(value: 1, label: Text(context.t.hongguo.comments)),
            DsTab(value: 2, label: Text(context.t.hongguo.introLabel)),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            key: PageStorageKey('hongguo-player-tab-$_watchTab'),
            padding: EdgeInsetsDirectional.fromSTEB(
              inset,
              DsSpace.s8,
              inset,
              DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
            ),
            child: switch (_watchTab) {
              0 => DsTheme(
                data: DsTheme.of(context).copyWith(brightness: Brightness.dark),
                child: HongguoEpisodeShelf(
                  detail: detail,
                  current: _episode,
                  currentIsPlaying: true,
                  showAutoPlaySwitch: true,
                  onOpen: _onEpisodePicked,
                ),
              ),
              1 => DsTheme(
                data: DsTheme.of(context).copyWith(brightness: Brightness.dark),
                child: HongguoCommentPanel(
                  seriesId: widget.seriesId,
                  episodeVid: _episode?.vid ?? '',
                  episodes: detail.episodes,
                  showTitle: false,
                ),
              ),
              _ => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s12,
                children: [
                  if (detail.meta.intro.isNotEmpty)
                    Text(
                      detail.meta.intro,
                      style: DsTheme.of(context).typography.body.copyWith(color: OnVideoColors.inkMuted),
                    ),
                  HongguoRelatedSection(seriesId: widget.seriesId),
                ],
              ),
            },
          ),
        ),
      ],
    );

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: EdgeInsetsDirectional.fromSTEB(inset, DsSpace.s8, inset, 0), child: stageBox(bh * 0.62)),
          Padding(padding: EdgeInsetsDirectional.fromSTEB(inset, DsSpace.s4, inset, DsSpace.s4), child: head),
          Expanded(child: panelSection),
        ],
      );
    }

    // Regular / wide window: stage + below panel on the left, optional
    // independent door column and episode rail on the right (manual choice
    // overrides width rule, focus handover preserved).
    final storedRailW = ref.watch(hongguoSeriesRailWidthProvider);
    final railMax = math.max(
      kHongguoSeriesRailMin,
      math.min(kHongguoSeriesRailMax, bw - kHongguoSeriesRailStageFloor - inset * 2),
    );
    final railW = storedRailW.clamp(kHongguoSeriesRailMin, railMax);
    final wantRail = _railOpenChoice ?? bw >= kHongguoRailOpenFrom;
    final railFits = bw - railW - inset * 2 >= kHongguoSeriesRailStageFloor + 120;
    final railOpen = wantRail && railFits;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(inset, DsSpace.s8, DsSpace.s8, 0),
                child: stageBox(bh * 0.8),
              ),
              Padding(padding: EdgeInsetsDirectional.fromSTEB(inset, DsSpace.s4, DsSpace.s8, DsSpace.s4), child: head),
              Expanded(child: panelSection),
            ],
          ),
        ),
        if (!railOpen)
          SizedBox(
            width: VodRailDoor.widthOf(context),
            child: Stack(
              children: [
                VodRailDoor(
                  label: context.t.hongguo.episodes,
                  focusNode: _railDoorFocus,
                  onOpen: () => _setRailOpen(true),
                ),
              ],
            ),
          ),
        if (railOpen) ...[
          ChatSplitter(
            width: railW,
            minWidth: kHongguoSeriesRailMin,
            maxWidth: railMax,
            onResize: ref.read(hongguoSeriesRailWidthProvider.notifier).preview,
            onResizeEnd: (value) => unawaited(ref.read(hongguoSeriesRailWidthProvider.notifier).set(value)),
            onReset: () => unawaited(ref.read(hongguoSeriesRailWidthProvider.notifier).set(kHongguoSeriesRailDefault)),
            label: context.t.hongguo.episodes,
          ),
          SizedBox(
            width: railW,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${context.t.hongguo.episodes} · ${context.t.hongguo.allEpisodesCount(count: detail.episodes.length)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DsTheme.of(context).typography.caption.copyWith(color: OnVideoColors.inkMuted),
                        ),
                      ),
                      DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        focusNode: _railCloseFocus,
                        onPressed: () => _setRailOpen(false),
                        icon: const DsIcon(DsIcons.panelRightClose, color: OnVideoColors.foreground),
                        semanticLabel: context.t.common.previewCollapseList,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: DsTheme(
                    data: DsTheme.of(context).copyWith(brightness: Brightness.dark),
                    child: HongguoEpisodeShelf(
                      detail: detail,
                      current: _episode,
                      currentIsPlaying: true,
                      onOpen: _onEpisodePicked,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  void _setRailOpen(bool open) {
    if (_railOpenChoice == open && open) return;
    setState(() => _railOpenChoice = open);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) (open ? _railCloseFocus : _railDoorFocus).requestFocus();
    });
  }

  Widget _pictureGestureLayer({required bool ready, required bool immersiveGestures}) {
    return Listener(
      onPointerSignal: (signal) {
        if (!_locked && signal is PointerScrollEvent) _wheelVolume(signal.scrollDelta.dy);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _locked ? _wake : _toggleControls,
        onDoubleTap: !ready || _locked
            ? null
            : () {
                _wake();
                unawaited(_togglePlay());
              },
        onLongPressStart: !ready || _locked ? null : (_) => _beginHold(),
        onLongPressMoveUpdate: !ready || _locked ? null : (details) => _holdMoved(details.offsetFromOrigin.dy),
        onLongPressEnd: !ready || _locked ? null : (_) => _endHold(),
        onLongPressCancel: !ready || _locked ? null : _endHold,
        // G10: vertical episode-switch swipe ONLY in immersive gesture mode;
        // windowed non-immersive stage never steals page vertical scroll.
        onVerticalDragStart: !ready || _locked || !immersiveGestures ? null : (_) => _swipeDy = 0,
        onVerticalDragUpdate: !ready || _locked || !immersiveGestures ? null : (d) => _swipeDy += d.delta.dy,
        onVerticalDragEnd: !ready || _locked || !immersiveGestures ? null : (d) => _endSwipe(d.primaryVelocity ?? 0),
        onHorizontalDragStart: !ready || _locked || !immersiveGestures
            ? null
            : (_) => setState(() => _seekDragDelta = 0),
        onHorizontalDragUpdate: !ready || _locked || !immersiveGestures
            ? null
            : (d) => setState(() => _seekDragDelta = (_seekDragDelta ?? 0) + d.delta.dx),
        onHorizontalDragEnd: !ready || _locked || !immersiveGestures
            ? null
            : (_) {
                final deltaSec = ((_seekDragDelta ?? 0) / 6).roundToDouble();
                setState(() => _seekDragDelta = null);
                if (deltaSec.abs() >= 1) _nudgeSeek(deltaSec);
              },
      ),
    );
  }

  Widget _audioOnlyOverlay(BuildContext context, HongguoSeriesDetail? detail) {
    return Positioned.fill(
      child: IgnorePointer(
        child: ColoredBox(
          color: OnVideoColors.ground,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s8,
              children: [
                const DsIcon(DsIcons.headphones, size: 32, color: OnVideoColors.inkSubtle),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16),
                  child: Text(
                    _episode?.title.isNotEmpty == true ? _episode!.title : (detail?.meta.title ?? ''),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: DsTheme.of(context).typography.title.copyWith(color: OnVideoColors.foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSmallWindowSurface(
    BuildContext context, {
    required PlayerHandle? handle,
    required bool playing,
    required bool ready,
    required PlayerTransportState? transport,
  }) {
    final danmaku = ref.watch(hongguoDanmakuSettingsProvider);
    return PlayerSmallWindowSurface(
      visible: !_locked && (_controlsVisible || !playing || _error != null),
      playing: playing,
      title: _stageTitle(context.t, _detail),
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
        popPageOrOpenModule(context, ref, fallbackModule: AppModule.hongguo, fallbackItem: NavigationItem.hongguoHome);
      },
      onWake: _wake,
      onDragStart: () {
        final window = ref.read(windowsPipWindowProvider);
        if (window != null) unawaited(window.startDragging());
      },
      onTogglePlay: handle == null || !ready
          ? null
          : () {
              _wake();
              unawaited(_togglePlay());
            },
      muted: _effectivelyMuted,
      onToggleMute: handle == null
          ? null
          : () {
              _wake();
              unawaited(_setMuted(muted: !_effectivelyMuted));
            },
      volume: _volume,
      onVolume: handle == null
          ? null
          : (value) {
              _wake();
              unawaited(_setVolume(value));
            },
      onUnmute: () {
        _wake();
        unawaited(_setMuted(muted: false));
      },
      danmakuOn: danmaku.enabled,
      onToggleDanmaku: handle == null
          ? null
          : () {
              _wake();
              unawaited(ref.read(hongguoDanmakuSettingsProvider.notifier).setEnabled(value: !danmaku.enabled));
            },
      progress: ready
          ? PlayerSeekLayer.replay(
              position: _dragSeconds != null
                  ? Duration(milliseconds: (_dragSeconds! * 1000).round())
                  : (transport?.position ?? Duration.zero),
              duration: transport?.duration ?? Duration.zero,
              buffered: transport?.buffer.ranges ?? const [],
              onSeek: (seconds) => unawaited(_seekTo(seconds)),
              onScrub: (seconds) => setState(() => _dragSeconds = seconds),
            )
          : null,
      pinned: ref.watch(playbackSettingsProvider.select((settings) => settings.windowsPipAlwaysOnTop)),
      onTogglePin: () {
        final next = !ref.read(playbackSettingsProvider).windowsPipAlwaysOnTop;
        unawaited(ref.read(playbackSettingsProvider.notifier).setWindowsPipAlwaysOnTop(value: next));
        unawaited(ref.read(desktopWindowHostProvider).setAlwaysOnTop(value: next).catchError((Object _) {}));
      },
    );
  }

  Widget _buildStageStatus(BuildContext context, {required bool immersive, required bool tv}) {
    final t = context.t;
    final detail = _detail;
    final lower = _lowerRendition();
    final cover = detail?.meta.cover ?? '';
    if (_error != null) {
      final reason = _waitingForNetwork
          ? t.hongguo.waitingForNetwork
          : _autoRecovery
          ? t.hongguo.autoRetry(attempt: _recovery.attempts + 1, seconds: _recoverySecondsLeft)
          : _recovery.remaining
          ? t.hongguo.autoRetryStopped
          : t.hongguo.retryExhausted;
      return HongguoStageStatus(
        title: _lastFailure ?? _error!,
        cover: cover,
        reason: reason,
        actions: [
          // Exactly one primary recovery verb; the rest quiet secondary/ghost.
          HongguoStageAction(
            label: t.hongguo.reloadCurrentEpisode,
            onPressed: () => unawaited(_retryNow()),
            variant: DsButtonVariant.primary,
          ),
          if (lower != null)
            HongguoStageAction(
              label: t.hongguo.retryLower(height: lower.quality),
              onPressed: () {
                _cancelRecovery();
                _recovery.reset();
                setState(() => _error = null);
                unawaited(_openEpisode(_episode!, resume: _retryPosition.inMilliseconds / 1000, downgrade: true));
              },
            ),
          // Truthful labels: 「选择剧集」 opens the in-page episode panel,
          // 「返回详情」 goes to the detail route `hongguoSeriesFor`.
          HongguoStageAction(label: t.hongguo.selectEpisodesPanel, onPressed: () => _showPanel(_HongguoPanel.episodes)),
          HongguoStageAction(
            label: t.hongguo.backToDetailVerb,
            onPressed: () {
              unawaited(context.push(RouteNames.hongguoSeriesFor(widget.seriesId)));
            },
            variant: DsButtonVariant.ghost,
          ),
          if (_autoRecovery)
            HongguoStageAction(
              label: t.hongguo.stopAutoRetry,
              onPressed: () {
                _cancelRecovery();
                setState(() => _autoRecovery = false);
              },
              variant: DsButtonVariant.ghost,
            ),
        ],
      );
    }
    return HongguoStageStatus(
      title: _error == null && _loading ? t.hongguo.opening : t.room.buffering,
      cover: cover,
      busy: true,
      actions: _loading ? [HongguoStageAction(label: t.common.back, onPressed: handleBack)] : const [],
    );
  }

  HongguoRendition? _lowerRendition() {
    final ladder = _lastLadder;
    final attempted = _attempted;
    if (ladder == null || attempted == null) return null;
    return hongguoLowerRendition(
      ladder,
      attempted,
      ref.read(hongguoSettingsProvider).quality.maxHeight,
      learnedFailures: ref.read(hongguoDecoderLessonsProvider),
    );
  }

  /// Notice zone above Dock: next-episode offer with「立即播放」and
  ///「取消连播」always visible and clickable (never under Dock).
  Widget _buildNoticeZone(BuildContext context) {
    final next = _nextOfferEpisode;
    if (next == null) return const SizedBox.shrink();
    return HongguoNextEpisodeNotice(
      episode: next,
      seconds: _nextSeconds,
      onPlayNow: _playNextNow,
      onCancel: _retireNextNotice,
    );
  }

  /// One top bar for all window shapes: `StageTopBar` with back ladder, single
  /// title, drag band, compact verbs and window caption tail flush at y=0..44
  /// (hidden in fullscreen / hidden chrome).
  Widget _buildTopBar(BuildContext context, {required bool tv, required bool immersive, required double w}) {
    final t = context.t;
    final detail = _detail;
    final favored = ref.watch(hongguoLibraryProvider.select<bool>((l) => l.isFavorite(widget.seriesId)));
    final compact = w < 680;
    final presentation = ref.watch(roomPresentationProvider);
    final side = tv ? 40.0 : 34.0;
    const ink = OnVideoColors.foreground;

    final actions = <Widget>[
      WindowCaptionButton(
        semanticLabel: favored ? t.hongguo.favorited : t.hongguo.favorite,
        icon: DsIcons.heart,
        size: side,
        ink: favored ? OnVideoColors.signal : ink,
        onPressed: () {
          final detail = _detail;
          if (detail == null) return;
          _toggleSeriesFavorite(detail);
        },
      ),
      if (!compact) ...[
        if (_handle?.canCaptureScreenshot ?? false)
          WindowCaptionButton(
            semanticLabel: t.player.screenshot,
            icon: DsIcons.camera,
            size: side,
            ink: ink,
            onPressed: () {
              _wake();
              unawaited(_screenshot());
            },
          ),
        if (_presentationNotifier.pipAvailable() && presentation != PresentationMode.pip)
          WindowCaptionButton(
            semanticLabel: t.player.pipOn,
            icon: DsIcons.pictureInPicture,
            size: side,
            ink: ink,
            onPressed: () {
              _wake();
              unawaited(_togglePip());
            },
          ),
        if (_miniWindowReady)
          WindowCaptionButton(
            semanticLabel: t.common.miniWindow,
            icon: DsIcons.appWindow,
            size: side,
            ink: ink,
            onPressed: () => unawaited(_enterMiniWindow()),
          ),
        // The pace has one door, the dock's own pill — the station's rule:
        // a bar's catalogues never ride the top strip a second time.
        WindowCaptionButton(
          semanticLabel: _locked ? t.room.unlockControls : t.room.lockControls,
          icon: _locked ? DsIcons.unlock : DsIcons.lock,
          size: side,
          ink: ink,
          onPressed: _toggleLock,
        ),
      ],
      WindowCaptionButton(
        semanticLabel: t.common.more,
        // The bars' own more glyph — the station's every player's ⋯.
        icon: DsIcons.ellipsis,
        size: side,
        ink: ink,
        onPressed: () => unawaited(_openMorePanel()),
      ),
    ];

    return StageTopBar(
      onBack: handleBack,
      title: Text(_stageTitle(t, detail), maxLines: 1, overflow: TextOverflow.ellipsis),
      fullscreen: immersive,
      height: 44,
      actions: actions,
    );
  }

  String _stageTitle(Translations t, HongguoSeriesDetail? detail) {
    final episode = _episode;
    if (detail == null) return t.hongguo.opening;
    return episode == null
        ? detail.meta.title
        : '${detail.meta.title} · ${t.hongguo.episodeLabel(index: episode.index)}';
  }

  /// Bottom Dock: measured via `GlobalKey` (including seek row, rows and
  /// bottom `SafeArea`), `W >= 560` single row and `W < 560` two compact rows.
  /// Danmaku on/off switch appears ONCE here in chrome (never in More and no
  /// second bottom-left capsule). White system seek/volume preserved.
  Widget _buildDock(
    BuildContext context, {
    required bool immersive,
    required bool tv,
    required bool onTopTrigger,
    bool wideRailToggle = false,
  }) {
    _scheduleDockMeasure();
    final t = context.t;
    final handle = _handle;
    final ready = _playerReady;
    final transport = _transport;
    final playing = transport?.isPlaying ?? false;
    final duration = transport?.duration ?? Duration.zero;
    final position = _dragSeconds != null
        ? Duration(milliseconds: (_dragSeconds! * 1000).round())
        : transport?.position ?? Duration.zero;
    final next = _nextEpisode();
    final previous = _previousEpisode();
    final presentation = ref.watch(roomPresentationProvider);
    final danmaku = ref.watch(hongguoDanmakuSettingsProvider);
    final control = tv ? 48.0 : 38.0;
    final qualityLabel = (_attempted?.quality ?? 0) > 0 ? '${_attempted!.quality}P' : t.hongguo.webSourceTier;
    final qualityButton = _DockPill(
      key: _bottomQualityKey,
      label: qualityLabel,
      semanticLabel: t.player.quality,
      height: control,
      selected: _openPanel == _HongguoPanel.quality,
      onPressed: () => _togglePanel(_HongguoPanel.quality),
    );
    final speedButton = _DockPill(
      key: _bottomSpeedKey,
      label: playerRateLabel(_speed),
      semanticLabel: '${t.player.speed} ${playerRateLabel(_speed)}',
      height: control,
      selected: _openPanel == _HongguoPanel.speed,
      onPressed: () => _togglePanel(_HongguoPanel.speed),
    );
    final episodesButton = PlayerBarButton(
      key: _bottomEpisodesKey,
      icon: DsIcons.listVideo,
      label: t.hongguo.episodes,
      selected: _openPanel == _HongguoPanel.episodes || (wideRailToggle && (_railOpenChoice ?? true)),
      size: control,
      onPressed: () {
        _wake();
        if (wideRailToggle) {
          final current = _railOpenChoice ?? true;
          setState(() => _railOpenChoice = !current);
        } else {
          _togglePanel(_HongguoPanel.episodes);
        }
      },
    );
    final prevBtn = previous == null
        ? const SizedBox.shrink()
        : PlayerBarButton(
            icon: DsIcons.skipBack,
            label: t.hongguo.previousEpisode,
            size: control,
            onPressed: handle == null ? null : () => unawaited(_openEpisode(previous)),
          );
    final playBtn = PlayerBarButton(
      // The station's own play and pause drawings — the one face every
      // player's biggest button wears.
      iconAsset: playing ? 'assets/icons/pause.svg' : 'assets/icons/play.svg',
      label: playing ? t.player.pause : t.player.play,
      size: control,
      focusNode: _playFocus,
      onPressed: handle == null || !ready
          ? null
          : () {
              _wake();
              unawaited(_togglePlay());
            },
    );
    final nextBtn = next == null
        ? const SizedBox.shrink()
        : PlayerBarButton(
            icon: DsIcons.skipForward,
            label: t.hongguo.nextEpisode,
            size: control,
            onPressed: handle == null ? null : () => unawaited(_openEpisode(next)),
          );
    final muteBtn = PlayerBarButton(
      icon: _effectivelyMuted ? DsIcons.volumeX : DsIcons.volume2,
      label: _effectivelyMuted ? t.player.unmute : t.player.mute,
      size: control,
      onPressed: handle == null ? null : () => unawaited(_setMuted(muted: !_effectivelyMuted)),
    );
    final danmakuToggle = PlayerBarButton(
      iconAsset: danmaku.enabled ? 'assets/icons/danmaku-on.svg' : 'assets/icons/danmaku-off.svg',
      label: danmaku.enabled ? t.common.danmakuOff : t.common.danmakuOn,
      selected: danmaku.enabled,
      size: control,
      onPressed: () => unawaited(ref.read(hongguoDanmakuSettingsProvider.notifier).setEnabled(value: !danmaku.enabled)),
    );
    final sleepActive = _sleep.active;
    final sleepBtn = sleepActive
        ? _DockPill(
            label: _sleepMinutesLabel(t),
            semanticLabel: t.hongguo.sleep,
            height: control,
            selected: true,
            onPressed: () => unawaited(_openSleepPanel()),
          )
        : PlayerBarButton(
            icon: DsIcons.timer,
            label: t.hongguo.sleep,
            size: control,
            onPressed: () => unawaited(_openSleepPanel()),
          );
    final moreBtn = PlayerBarButton(
      icon: DsIcons.ellipsis,
      label: t.common.more,
      size: control,
      onPressed: () => unawaited(_openMorePanel()),
    );
    final isPip = presentation == PresentationMode.pip;
    final fullscreenBtn = isPip
        ? const SizedBox.shrink()
        : PlayerBarButton(
            icon: presentation == PresentationMode.fullscreen ? DsIcons.minimize : DsIcons.maximize,
            label: presentation == PresentationMode.fullscreen ? t.player.fullscreenOff : t.player.fullscreen,
            selected: presentation == PresentationMode.fullscreen,
            size: control,
            onPressed: handle == null ? null : () => unawaited(_toggleFullscreen()),
          );

    Widget contentForWidth(double innerW) {
      final narrow = innerW < 560;
      if (narrow) {
        // Two compact rows that hold every control without overflow.
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s4,
          children: [
            Row(
              spacing: DsSpace.s4,
              children: [
                if (previous != null) prevBtn,
                playBtn,
                if (next != null) nextBtn,
                muteBtn,
                const Spacer(),
                episodesButton,
                danmakuToggle,
                moreBtn,
              ],
            ),
            Row(
              spacing: DsSpace.s4,
              children: [
                SizedBox(width: 68, child: qualityButton),
                SizedBox(width: 52, child: speedButton),
                const Spacer(),
                sleepBtn,
                fullscreenBtn,
              ],
            ),
          ],
        );
      }
      final volumeW = innerW >= 680 ? playerBarVolumeWidth(innerW) : null;
      return Row(
        spacing: DsSpace.s4,
        children: [
          if (previous != null) prevBtn,
          playBtn,
          if (next != null) nextBtn,
          muteBtn,
          if (volumeW case final w?)
            SizedBox(
              width: w,
              child: DsSlider(
                value: _effectivelyMuted ? 0.0 : _volume,
                style: const DsSliderStyle(
                  height: 24,
                  trackHeight: 4,
                  trackColor: OnVideoColors.track,
                  fillColor: OnVideoColors.foreground,
                  thumbColor: OnVideoColors.foreground,
                  thumbSize: 12,
                ),
                onChanged: !ready
                    ? null
                    : (value) async {
                        await _setVolume(value);
                        if (_effectivelyMuted && value > 0) await _setMuted(muted: false);
                      },
                semanticFormatter: (value) => '${(value * 100).round()}%',
                semanticLabel: t.player.volume,
              ),
            ),
          const Spacer(),
          danmakuToggle,
          SizedBox(width: 72, child: qualityButton),
          SizedBox(width: 52, child: speedButton),
          episodesButton,
          sleepBtn,
          moreBtn,
          fullscreenBtn,
        ],
      );
    }

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (focused) {
        _focusInChrome = focused;
        _autoHide.schedule();
      },
      child: MouseRegion(
        onEnter: (_) => _autoHide.cancel(),
        onExit: (_) => _autoHide.schedule(),
        child: ColoredBox(
          key: _dockAnchor,
          color: OnVideoColors.solidBar,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s4,
                children: [
                  PlayerSeekLayer.replay(
                    position: position,
                    duration: duration,
                    buffered: transport?.buffer.ranges ?? const [],
                    onSeek: (seconds) => unawaited(_seekTo(seconds)),
                    onScrub: (seconds) => setState(() => _dragSeconds = seconds),
                  ),
                  LayoutBuilder(
                    builder: (context, constraints) =>
                        contentForWidth(constraints.maxWidth.isFinite ? constraints.maxWidth : 600.0),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _scheduleDockMeasure() {
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (!mounted || _disposed) return;
      final size = _dockAnchor.currentContext?.size;
      if (size != null && size.height > 0 && (size.height - _dockHeight).abs() > 0.5) {
        setState(() => _dockHeight = size.height);
      }
    });
  }

  String _sleepMinutesLabel(Translations t) => t.hongguo.sleepMinutes(count: _sleepMinutesCeil());

  Widget _compactInfoRow(BuildContext context, HongguoSeriesDetail detail) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final meta = detail.meta;
    final favored = ref.watch(hongguoLibraryProvider.select<bool>((l) => l.isFavorite(meta.seriesId)));
    final ep = _episode;
    final figures = [
      if (ep != null) t.hongguo.episodeLabel(index: ep.index),
      if (detail.episodes.isNotEmpty) t.hongguo.allEpisodesCount(count: detail.episodes.length),
      if (meta.statusText.isNotEmpty) meta.statusText,
      if (meta.rating > 0) t.hongguo.rating(score: meta.rating.toStringAsFixed(1)),
      if (meta.hot.isNotEmpty) meta.hot,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s4,
      children: [
        Row(
          spacing: DsSpace.s8,
          children: [
            Expanded(
              child: Text(
                meta.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.bodyStrong.copyWith(color: OnVideoColors.foreground),
              ),
            ),
            DsButton.icon(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              icon: DsIcon(DsIcons.heart, size: 16, fill: favored, color: favored ? OnVideoColors.signal : null),
              semanticLabel: favored ? t.hongguo.favorited : t.hongguo.favorite,
              onPressed: () => _toggleSeriesFavorite(detail),
            ),
            DsButton.icon(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              icon: const DsIcon(DsIcons.share, size: 16),
              semanticLabel: t.hongguo.share,
              onPressed: () => unawaited(shareHongguoSeries(context, title: meta.title, seriesId: widget.seriesId)),
            ),
          ],
        ),
        if (figures.isNotEmpty)
          Text(
            figures.join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted),
          ),
      ],
    );
  }

  void _toggleSeriesFavorite(HongguoSeriesDetail detail) {
    final t = context.t;
    final meta = detail.meta;
    final added = ref
        .read(hongguoLibraryProvider.notifier)
        .toggleFavorite(
          HongguoSeries(
            seriesId: meta.seriesId,
            title: meta.title,
            cover: meta.cover,
            intro: meta.intro,
            episodeCount: meta.episodeCount > 0 ? meta.episodeCount : detail.episodes.length,
          ),
        );
    showDsToast(context: context, title: added ? t.hongguo.favoriteToggleOn : t.hongguo.favoriteToggleOff);
  }

  Widget _actionRail(Translations t, HongguoSeriesDetail detail, {bool onVideo = false}) {
    final meta = detail.meta;
    final favored = ref.watch(hongguoLibraryProvider.select<bool>((library) => library.isFavorite(meta.seriesId)));
    return HongguoActionRail(
      onVideo: onVideo,
      actions: [
        HongguoRailAction(
          icon: DsIcons.heart,
          fill: favored,
          label: favored ? t.hongguo.favorited : t.hongguo.favorite,
          selected: favored,
          onPressed: () => _toggleSeriesFavorite(detail),
        ),
        HongguoRailAction(icon: DsIcons.messageCircle, label: t.hongguo.comments, onPressed: _openCommentsSheet),
        HongguoRailAction(
          icon: DsIcons.ellipsisVertical,
          label: t.common.more,
          onPressed: () => unawaited(_openMorePanel()),
        ),
      ],
    );
  }

  void _openCommentsSheet() {
    final detail = _detail;
    final episode = _episode;
    if (detail == null || episode == null) return;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (context) => AppPanel(
          title: Text('${detail.meta.title} · ${context.t.hongguo.episodeLabel(index: episode.index)}'),
          minChildHeight: 0,
          child: HongguoCommentPanel(
            seriesId: widget.seriesId,
            episodeVid: episode.vid,
            episodes: detail.episodes,
            showTitle: false,
          ),
        ),
      ),
    );
  }

  Future<void> _startDownload() async {
    final t = context.t;
    final episode = _episode;
    final detail = _detail;
    if (episode == null || detail == null) return;
    final episodes = detail.episodes;
    final position = episodes.indexWhere((entry) => entry.vid == episode.vid);
    final result = await ref
        .read(hongguoDownloadsProvider.notifier)
        .download(
          vid: episode.vid,
          seriesId: widget.seriesId,
          title: detail.meta.title,
          part: episode.title.isEmpty ? t.hongguo.episodeLabel(index: episode.index) : episode.title,
          index: episode.index > 0 ? episode.index : position + 1,
          parts: episodes.isEmpty ? 1 : episodes.length,
          maxHeight: ref.read(hongguoDownloadQualityProvider).maxHeight,
          cover: detail.meta.cover,
        );
    if (!mounted) return;
    switch (result.outcome) {
      case HongguoDownloadEnqueue.queued:
        showDsToast(context: context, title: t.settings.downloadQueuedNotice, status: DsStatus.success);
      case HongguoDownloadEnqueue.duplicate:
        showDsToast(context: context, title: t.hongguo.downloadDuplicate);
      case HongguoDownloadEnqueue.failed:
        showDsToast(
          context: context,
          title: t.settings.downloadStatusFailed,
          description: downloadFailureText(result.error),
          status: DsStatus.danger,
        );
    }
  }

  // -------------------------------------------------------------------------
  // AppPanels (sleep, More) — one AppPanel each, never outer onTap close
  // -------------------------------------------------------------------------

  Future<void> _trackAppPanel(Future<void> Function() open) async {
    _appPanelCount++;
    _autoHide.cancel();
    try {
      await open();
    } finally {
      _appPanelCount = math.max(0, _appPanelCount - 1);
      if (mounted) _autoHide.schedule();
    }
  }

  /// Sleep timer opens ONE `AppPanel` from every entry (Dock, More, etc.) —
  /// never a bottom sheet jumping into a 220px top-right popover.
  Future<void> _openSleepPanel() async {
    _leaveTimer?.cancel();
    await _trackAppPanel(() async {
      final immersive = _lastImmersive;
      await showAppPanel<void>(
        context: context,
        builder: (panelContext) {
          final t = panelContext.t;
          return StatefulBuilder(
            builder: (panelContext, setLocal) {
              final active = _sleep.active;
              Widget row({required String label, required bool selected, required VoidCallback onTap}) {
                return DsListRow(
                  title: Text(label),
                  trailing: selected
                      ? DsIcon(DsIcons.check, size: 16, color: DsTheme.colorsOf(panelContext).accentText)
                      : null,
                  selected: selected,
                  onPressed: onTap,
                );
              }

              void pick(VoidCallback apply) {
                apply();
                setLocal(() {});
                Navigator.of(panelContext, rootNavigator: true).pop();
              }

              return AppPanel(
                title: Text(t.hongguo.sleep),
                minChildHeight: 0,
                avoidCaption: !immersive,
                bottomClearance: immersive ? _dockHeight : 0,
                child: DsListSection(
                  children: [
                    row(label: t.hongguo.sleepOff, selected: !active, onTap: () => pick(_setSleep)),
                    for (final minutes in const [15, 30, 60, 90])
                      row(
                        label: t.hongguo.sleepAfter(minutes: minutes),
                        selected: active && _sleepPickedMinutes == minutes,
                        onTap: () => pick(() => _setSleep(minutes: minutes)),
                      ),
                    row(
                      label: t.hongguo.sleepThisEpisode,
                      selected: active && _sleep.episodesLeft == 1,
                      onTap: () => pick(() => _setSleep(episodes: 1)),
                    ),
                    for (final count in const [3, 5])
                      row(
                        label: t.hongguo.sleepAfterEpisodes(count: count),
                        selected: active && _sleep.episodesLeft == count,
                        onTap: () => pick(() => _setSleep(episodes: count)),
                      ),
                  ],
                ),
              );
            },
          );
        },
      );
    });
  }

  /// More menu `AppPanel`: carries every verb not inline at current stage
  /// width (screenshot, PiP, mini window, lock, speed, timer) plus download,
  /// share, auto-play-next switch, fit and danmaku settings entry — never a
  /// duplicate danmaku on/off Switch row, and content taps never self-close.
  Future<void> _openMorePanel() async {
    _leaveTimer?.cancel();
    if (_openPanel != null) setState(() => _openPanel = null);
    final stageW = _lastStageWidth;
    final topWide = stageW >= 680;
    final task = _episodeDownload(_episode);
    final downloadLabel = _downloadLabel(context.t, task);
    final fit = ref.watch(playbackSettingsProvider).fit;
    final handle = _handle;

    await _trackAppPanel(() async {
      final immersive = _lastImmersive;
      await showAppPanel<void>(
        context: context,
        builder: (rootContext) {
          final t = rootContext.t;
          return AppPanel(
            title: Text(t.common.more),
            minChildHeight: 0,
            avoidCaption: !immersive,
            bottomClearance: immersive ? _dockHeight : 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s12,
              children: [
                DsListSection(
                  children: [
                    if (!topWide)
                      DsListRow(
                        leading: const DsIcon(DsIcons.timer),
                        title: Text(t.player.speed),
                        trailing: Text(playerRateLabel(_speed)),
                        showChevron: true,
                        onPressed: () => _switchFromMore(rootContext, () => _showPanel(_HongguoPanel.speed)),
                      ),
                    if (handle != null && (!topWide || handle.canCaptureScreenshot))
                      DsListRow(
                        leading: const DsIcon(DsIcons.camera),
                        title: Text(t.player.screenshot),
                        onPressed: (handle.canCaptureScreenshot)
                            ? () => _switchFromMore(rootContext, () => unawaited(_screenshot()))
                            : null,
                      ),
                    if (!topWide &&
                        handle != null &&
                        _presentationNotifier.pipAvailable() &&
                        ref.read(roomPresentationProvider) != PresentationMode.pip)
                      DsListRow(
                        leading: const DsIcon(DsIcons.pictureInPicture),
                        title: Text(t.player.pipOn),
                        onPressed: () => _switchFromMore(rootContext, () => unawaited(_togglePip())),
                      ),
                    if (!topWide && _miniWindowReady)
                      DsListRow(
                        leading: const DsIcon(DsIcons.appWindow),
                        title: Text(t.common.miniWindow),
                        onPressed: () => _switchFromMore(rootContext, () => unawaited(_enterMiniWindow())),
                      ),
                    if (!topWide)
                      DsListRow(
                        leading: DsIcon(_locked ? DsIcons.unlock : DsIcons.lock),
                        title: Text(_locked ? t.room.unlockControls : t.room.lockControls),
                        onPressed: () {
                          _closeMoreImmediately(rootContext);
                          _toggleLock();
                        },
                      ),
                    DsListRow(
                      leading: const DsIcon(DsIcons.timer),
                      title: Text(t.hongguo.sleep),
                      trailing: Text(_sleep.active ? _sleep.label(t) : t.hongguo.sleepOff),
                      onPressed: () => _switchFromMore(rootContext, () => unawaited(_openSleepPanel())),
                    ),
                    DsListRow(
                      leading: const DsIcon(DsIcons.download),
                      title: Text(downloadLabel),
                      onPressed: _episode == null || _downloadBusy(task) || task?.phase == HongguoDownloadPhase.done
                          ? null
                          : () {
                              _closeMoreImmediately(rootContext);
                              if (task?.phase == HongguoDownloadPhase.paused) {
                                unawaited(ref.read(hongguoDownloadsProvider.notifier).resume(task!.id));
                              } else {
                                unawaited(_startDownload());
                              }
                            },
                    ),
                    DsListRow(
                      leading: const DsIcon(DsIcons.share),
                      title: Text(t.hongguo.share),
                      onPressed: () {
                        _closeMoreImmediately(rootContext);
                        unawaited(
                          shareHongguoSeries(context, title: _detail?.meta.title ?? '', seriesId: widget.seriesId),
                        );
                      },
                    ),
                    DsListRow(
                      leading: const DsIcon(DsIcons.repeat),
                      title: Text(t.hongguo.autoPlayNextLabel),
                      trailing: Consumer(
                        builder: (context, ref, _) {
                          final v = ref.watch(hongguoAutoPlayNextProvider);
                          return DsSwitch(
                            value: v,
                            semanticLabel: t.hongguo.autoPlayNextLabel,
                            onChanged: (value) =>
                                unawaited(ref.read(hongguoAutoPlayNextProvider.notifier).set(value: value)),
                          );
                        },
                      ),
                      onPressed: () {
                        final cur = ref.read(hongguoAutoPlayNextProvider);
                        unawaited(ref.read(hongguoAutoPlayNextProvider.notifier).set(value: !cur));
                      },
                    ),
                    DsListRow(
                      leading: const DsIcon(DsIcons.headphones),
                      title: Text(_audioOnly ? t.player.restoreVideo : t.player.audioOnlyMode),
                      onPressed: handle == null
                          ? null
                          : () {
                              unawaited(_toggleAudioOnly());
                            },
                    ),
                    DsListRow(
                      leading: const DsIcon(DsIcons.scaling),
                      title: Text(t.settings.fit),
                      trailing: Text(fitLabels(t)[fit.index]),
                      onPressed: () => unawaited(
                        showPlayerChoicePanel(
                          rootContext,
                          title: t.settings.fit,
                          options: [
                            for (final option in PlaybackFit.values)
                              PlayerChoiceOption(
                                label: fitLabels(t)[option.index],
                                selected: option == fit,
                                onPick: () => unawaited(ref.read(playbackSettingsProvider.notifier).setFit(option)),
                              ),
                          ],
                        ),
                      ),
                    ),
                    // Danmaku settings entry (tuning only) — NO danmaku switch
                    // row here, keeping one danmaku switch in chrome (Dock).
                    DsListRow(
                      leading: const DsIcon(DsIcons.slidersHorizontal),
                      title: Text(t.settings.navDanmaku),
                      showChevron: true,
                      onPressed: () => _switchFromMore(rootContext, () => _showPanel(_HongguoPanel.danmaku)),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    });
  }

  bool _downloadBusy(({HongguoDownloadPhase phase, int total, int received, String id})? task) =>
      task != null && (task.phase == HongguoDownloadPhase.running || task.phase == HongguoDownloadPhase.queued);

  String _downloadLabel(Translations t, ({HongguoDownloadPhase phase, int total, int received, String id})? task) {
    return switch (task?.phase) {
      HongguoDownloadPhase.queued => t.settings.downloadStatusQueued,
      HongguoDownloadPhase.running => '${task!.total > 0 ? task.received * 100 ~/ task.total : 0}%',
      HongguoDownloadPhase.paused => t.settings.downloadResume,
      HongguoDownloadPhase.done => t.hongguo.downloaded,
      HongguoDownloadPhase.failed || null => t.hongguo.download,
    };
  }

  void _closeMoreImmediately(BuildContext panelContext) {
    _panelSwitchDepth++;
    Navigator.of(panelContext, rootNavigator: true).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _panelSwitchDepth = math.max(0, _panelSwitchDepth - 1);
    });
  }

  /// More -> sub-panel / action switch: close More once, wait for its route's
  /// `popped` future before running the next action (never mixes modal stacks
  /// and never fires pause/play in between thanks to `_panelSwitchDepth`).
  void _switchFromMore(BuildContext panelContext, VoidCallback action) {
    _panelSwitchDepth++;
    final route = ModalRoute.of(panelContext);
    Navigator.of(panelContext, rootNavigator: true).pop();
    void run() {
      _panelSwitchDepth = math.max(0, _panelSwitchDepth - 1);
      if (mounted && !_disposed) action();
    }

    final popped = route?.popped;
    if (popped != null) {
      unawaited(popped.then((_) => run()));
    } else {
      unawaited(Future.microtask(run));
    }
  }

  // -------------------------------------------------------------------------
  // In-stage `PlayerPanelHost` pickers
  // -------------------------------------------------------------------------

  GlobalKey _anchorForPanel(_HongguoPanel panel) {
    switch (panel) {
      case _HongguoPanel.speed:
        return _bottomSpeedKey;
      case _HongguoPanel.quality:
        return _bottomQualityKey;
      case _HongguoPanel.episodes:
        return _bottomEpisodesKey;
      case _HongguoPanel.danmaku:
      case _HongguoPanel.danmakuList:
        return _dockAnchor;
    }
  }

  void _togglePanel(_HongguoPanel panel) {
    _wake();
    if (_openPanel == panel) {
      _closePanel();
      return;
    }
    _showPanel(panel);
  }

  void _showPanel(_HongguoPanel panel) {
    _leaveTimer?.cancel();
    // Always wake chrome so Dock anchors (`barKey` / anchor buttons) are laid
    // out and mounted when `PlayerPanelHost` measures post-frame.
    if (!_controlsVisible) _controlsVisible = true;
    if (_openPanel == panel) {
      setState(() {});
      return;
    }
    setState(() => _openPanel = panel);
    _autoHide.cancel();
  }

  void _closePanel() {
    _leaveTimer?.cancel();
    if (_openPanel == null) return;
    setState(() => _openPanel = null);
    _autoHide.schedule();
    if (mounted) _pageFocus.requestFocus();
  }

  void _leavePanelSoon() {
    if (_isTv) return;
    _leaveTimer?.cancel();
    _leaveTimer = Timer(const Duration(milliseconds: 260), () {
      if (mounted) _closePanel();
    });
  }

  double _panelWidth(_HongguoPanel panel, {required bool tv}) => switch (panel) {
    _HongguoPanel.speed => tv ? 260 : 240,
    _HongguoPanel.quality => tv ? 280 : 240,
    _HongguoPanel.episodes => tv ? 380 : 320,
    _HongguoPanel.danmaku => 280,
    _HongguoPanel.danmakuList => 320,
  };

  Widget _buildOpenPanelLayer(BuildContext context, {required bool tv, required bool immersive}) {
    final panel = _openPanel!;
    final anchorKey = _anchorForPanel(panel);
    final width = _panelWidth(panel, tv: tv);
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
          _closePanel();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Stack(
        children: [
          // Only the scrim closes on tap — panel content sits above this
          // scrim with its own opaque GestureDetector absorbing taps.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closePanel,
              child: const ColoredBox(color: Color(0x26000000)),
            ),
          ),
          Positioned.fill(
            child: KeyedSubtree(
              key: ValueKey('hg-panel-${panel.name}'),
              child: PlayerPanelHost(
                anchorKey: anchorKey,
                barKey: _dockAnchor,
                width: width,
                inset: 48,
                hugTrigger: panel == _HongguoPanel.speed,
                child: MouseRegion(
                  onEnter: (_) => _leaveTimer?.cancel(),
                  onExit: (_) => _leavePanelSoon(),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {},
                    child: _panelContent(t: context.t, panel: panel, width: width, tv: tv),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _panelContent({
    required Translations t,
    required _HongguoPanel panel,
    required double width,
    required bool tv,
  }) {
    switch (panel) {
      case _HongguoPanel.speed:
        return PlayerOverlayPanel(
          title: t.player.speed,
          width: width,
          children: [
            for (var i = 0; i < _speedChoices.length; i++)
              _StageOption(
                label: playerRateLabel(_speedChoices[i]),
                selected: (_speedChoices[i] - _speed).abs() < 0.001,
                autofocus: i == 0,
                tv: tv,
                onPressed: () {
                  _closePanel();
                  unawaited(_setSpeed(_speedChoices[i], announce: true));
                },
              ),
          ],
        );
      case _HongguoPanel.quality:
        final ladder = _lastLadder ?? const <HongguoRendition>[];
        final tiers = <int>{
          for (final r in ladder)
            if (r.quality > 0) r.quality,
        }.toList()..sort((a, b) => b.compareTo(a));
        final currentQuality = _attempted?.quality ?? 0;
        return PlayerOverlayPanel(
          title: t.player.quality,
          width: width,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(DsSpace.s12, 0, DsSpace.s12, DsSpace.s8),
              child: Text(
                t.hongguo.qualityLadderOnlyReal,
                style: DsTheme.of(context).typography.caption
                    .copyWith(color: OnVideoColors.inkSubtle, fontSize: tv ? 13 : null),
              ),
            ),
            if (tiers.isEmpty)
              _StageOption(
                label: t.hongguo.webSourceSingleTier,
                selected: true,
                autofocus: true,
                tv: tv,
                onPressed: _closePanel,
              )
            else
              for (var i = 0; i < tiers.length; i++)
                _StageOption(
                  label: '${tiers[i]}P',
                  selected: currentQuality == tiers[i],
                  autofocus: i == 0,
                  tv: tv,
                  onPressed: () {
                    final chosenTier = tiers[i];
                    _closePanel();
                    _pickRealTier(chosenTier);
                  },
                ),
          ],
        );
      case _HongguoPanel.episodes:
        final detail = _detail;
        final episodes = detail?.episodes ?? const <HongguoEpisode>[];
        return PlayerOverlayPanel(
          title: _episodesLabel(t),
          width: width,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, 0, DsSpace.s8, DsSpace.s8),
              child: DsTheme(
                data: DsTheme.of(context).copyWith(brightness: Brightness.dark),
                child: HongguoEpisodeShelf(
                  detail: detail ?? HongguoSeriesDetail(meta: _fallbackMeta, episodes: episodes),
                  current: _episode,
                  currentIsPlaying: true,
                  showAutoPlaySwitch: true,
                  autofocusCurrent: true,
                  onOpen: (ep) => _onEpisodePicked(ep, closeInStagePanel: true),
                ),
              ),
            ),
          ],
        );
      case _HongguoPanel.danmaku:
        final danmaku = ref.watch(hongguoDanmakuSettingsProvider);
        final controller = ref.read(hongguoDanmakuSettingsProvider.notifier);
        return PlayerOverlayPanel(
          title: t.hongguo.danmaku,
          width: width,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, 0, DsSpace.s12, DsSpace.s12),
              child: Wrap(
                spacing: DsSpace.s6,
                runSpacing: DsSpace.s6,
                children: [
                  for (final density in HongguoDanmakuDensity.values)
                    _StageChip(
                      label: density.label(t),
                      selected: density == danmaku.density,
                      tv: tv,
                      onPressed: () => unawaited(controller.setDensity(density)),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s12,
                children: [
                  PlayerPanelSlider(
                    label: t.hongguo.danmakuFontSize,
                    value: '${danmaku.fontSize.round()}',
                    current: danmaku.fontSize,
                    min: 14,
                    max: 40,
                    formatter: (value) => '${value.round()}',
                    onChanged: (value) => unawaited(controller.setFontSize(value)),
                  ),
                  PlayerPanelSlider(
                    label: t.hongguo.danmakuOpacity,
                    value: '${(danmaku.opacity * 100).round()}%',
                    current: danmaku.opacity,
                    min: 0.2,
                    max: 1,
                    formatter: (value) => '${(value * 100).round()}%',
                    onChanged: (value) => unawaited(controller.setOpacity(value)),
                  ),
                  PlayerPanelSlider(
                    label: t.hongguo.danmakuSpeed,
                    value: playerRateLabel(danmaku.speed),
                    current: danmaku.speed,
                    min: 0.5,
                    max: 2,
                    divisions: 3,
                    formatter: playerRateLabel,
                    onChanged: (value) => unawaited(controller.setSpeed(value)),
                  ),
                ],
              ),
            ),
            if (ref.watch(hongguoDanmakuProvider).items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(DsSpace.s8, DsSpace.s8, DsSpace.s8, 0),
                child: _StageOption(
                  label: t.room.danmakuListTitle,
                  selected: false,
                  tv: tv,
                  onPressed: () => _showPanel(_HongguoPanel.danmakuList),
                ),
              ),
            const SizedBox(height: DsSpace.s12),
          ],
        );
      case _HongguoPanel.danmakuList:
        return PlayerDanmakuListPanel(
          lines: [
            for (final (ms, text) in ref.watch(hongguoDanmakuProvider).items)
              (at: Duration(milliseconds: ms), text: text, color: OnVideoColors.foreground.toARGB32()),
          ],
          onSeek: (at) {
            _closePanel();
            unawaited(_seekTo(at.inMilliseconds / 1000));
          },
          title: t.room.danmakuListTitle,
          empty: t.room.danmakuListEmpty,
        );
    }
  }

  HongguoSeriesMeta get _fallbackMeta => HongguoSeriesMeta(seriesId: widget.seriesId, title: _detail?.meta.title ?? '');

  String _episodesLabel(Translations t) {
    final detail = _detail;
    final declared = detail?.meta.episodeCount ?? 0;
    final count = declared > 0 ? declared : (detail?.episodes.length ?? 0);
    return count > 0 ? '${t.hongguo.episodes} · ${t.hongguo.allEpisodesCount(count: count)}' : t.hongguo.episodes;
  }

  /// Switches to a real tier from `_lastLadder` at current position, keeping
  /// rate and local checkpoint intact (never 6 fake preference buttons all
  /// playing the same web fallback stream).
  void _pickRealTier(int quality) {
    final ladder = _lastLadder ?? const <HongguoRendition>[];
    final episode = _episode;
    if (episode == null) return;
    final candidates = [
      for (final r in ladder)
        if (r.quality == quality) r,
    ];
    if (candidates.isEmpty) return;
    var pick = candidates.first;
    final curCodec = _attempted?.codec;
    for (final c in candidates) {
      if (curCodec != null && c.codec == curCodec) {
        pick = c;
        break;
      }
    }
    if (pick.quality == (_attempted?.quality ?? 0) && pick.codec == curCodec) return;
    final posMs = _transport?.position.inMilliseconds;
    unawaited(_openEpisode(episode, resume: posMs == null ? null : posMs / 1000, preferredRendition: pick));
  }

  ({HongguoDownloadPhase phase, int total, int received, String id})? _episodeDownload(HongguoEpisode? episode) {
    final vid = episode?.vid;
    return ref.watch(
      hongguoDownloadsProvider.select((items) {
        final item = vid == null ? null : hongguoDownloadOf(items, vid);
        if (item == null) return null;
        return (phase: item.phase, total: item.total, received: item.received, id: item.id);
      }),
    );
  }

  HongguoEpisode? _nextEpisode() {
    final episodes = _detail?.episodes ?? const <HongguoEpisode>[];
    final current = _episode;
    if (current == null) return null;
    final index = episodes.indexWhere((episode) => episode.vid == current.vid);
    if (index < 0 || index + 1 >= episodes.length) return null;
    return episodes[index + 1];
  }

  HongguoEpisode? _previousEpisode() {
    final episodes = _detail?.episodes ?? const <HongguoEpisode>[];
    final current = _episode;
    if (current == null) return null;
    final index = episodes.indexWhere((episode) => episode.vid == current.vid);
    if (index <= 0) return null;
    return episodes[index - 1];
  }

  Future<void> _applyTuning(PlayerTuning? previous, PlayerTuning next) async {
    final handle = _handle;
    if (handle == null) return;
    await _applyEngineOptions(
      handle,
      extra: previous == null ? const <EngineOption>[] : playerPresetTransitionOptions(previous, next),
    );
    if (previous == null || !playerOutputChanged(previous, next)) return;
    try {
      await handle.rebuildEngine(reason: 'video output settings changed');
    } on Object {
      // A rebuild the engine refused must not fail the page.
    }
  }

  void _wake() {
    if (mounted && !_controlsVisible) setState(() => _controlsVisible = true);
    _autoHide.schedule();
  }

  void _toggleControls() {
    if (_controlsVisible) {
      _autoHide.cancel();
      _leaveTimer?.cancel();
      setState(() {
        _controlsVisible = false;
        _openPanel = null;
      });
    } else {
      _wake();
    }
  }
}

final class _WindowedInitialError extends StatelessWidget {
  const _WindowedInitialError({required this.error, required this.onRetry, required this.onBack});

  final String error;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DsSpace.s24),
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.cloudOff),
          title: Text(t.hongguo.loadFailed),
          description: Text(error),
          actions: [
            DsButton(variant: DsButtonVariant.primary, onPressed: onRetry, child: Text(t.common.retry)),
            DsButton(variant: DsButtonVariant.secondary, onPressed: onBack, child: Text(t.common.back)),
          ],
        ),
      ),
    );
  }
}

final class _DarkNoticeText extends StatelessWidget {
  const _DarkNoticeText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
      decoration: BoxDecoration(
        color: OnVideoColors.solidBar.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: DsTheme.of(context).typography.body.copyWith(color: OnVideoColors.foreground)),
    );
  }
}

/// Fixed-size dark pill button for Dock quality/speed labels: known width and
/// height so row budgets are exact and `1080P` / `1.0x` always fit whole.
final class _DockPill extends StatelessWidget {
  const _DockPill({
    required this.label,
    required this.semanticLabel,
    required this.height,
    required this.onPressed,
    this.selected = false,
    super.key,
  });

  final String label;
  final String semanticLabel;
  final double height;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return DsPressable(
      semanticLabel: semanticLabel,
      selected: selected,
      onPressed: onPressed,
      builder: (context, states, _) {
        final focused = states.contains(WidgetState.focused);
        final lit = states.contains(WidgetState.hovered) || focused;
        return Container(
          height: height,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s4),
          decoration: BoxDecoration(
            color: selected
                ? OnVideoColors.foreground.withValues(alpha: 0.24)
                : lit
                ? OnVideoColors.inkHover
                : null,
            borderRadius: BorderRadius.circular(8),
            border: focused ? Border.all(color: OnVideoColors.foreground, width: 2) : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: enabled ? OnVideoColors.foreground : OnVideoColors.inkMuted,
                fontSize: height >= 46 ? 14 : 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One picker option inside `PlayerPanelHost`: real focusable option button
/// (`autofocus` on first real option — never an invisible Focus wrapper),
/// TV options >=48px visual height with >=14px font.
final class _StageOption extends StatelessWidget {
  const _StageOption({
    required this.label,
    required this.selected,
    required this.onPressed,
    required this.tv,
    this.autofocus = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;
  final bool tv;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final height = tv ? 48.0 : 40.0;
    return DsPressable(
      semanticLabel: label,
      selected: selected,
      onPressed: onPressed,
      autofocus: autofocus,
      builder: (context, states, _) {
        final focused = states.contains(WidgetState.focused);
        final lit = states.contains(WidgetState.hovered) || focused;
        return Container(
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
          decoration: BoxDecoration(
            color: selected
                ? OnVideoColors.foreground.withValues(alpha: 0.16)
                : lit
                ? OnVideoColors.inkHover
                : null,
            borderRadius: BorderRadius.circular(6),
            border: focused ? Border.all(color: OnVideoColors.foreground, width: 2) : null,
          ),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsTheme.of(context).typography.body.copyWith(
                    fontSize: tv ? 14 : 13,
                    color: OnVideoColors.foreground,
                    fontWeight: selected ? FontWeight.w600 : null,
                  ),
                ),
              ),
              if (selected) DsIcon(DsIcons.check, size: tv ? 18 : 14, color: OnVideoColors.foreground),
            ],
          ),
        );
      },
    );
  }
}

final class _StageChip extends StatelessWidget {
  const _StageChip({required this.label, required this.selected, required this.onPressed, required this.tv});

  final String label;
  final bool selected;
  final VoidCallback onPressed;
  final bool tv;

  @override
  Widget build(BuildContext context) {
    return DsPressable(
      semanticLabel: label,
      selected: selected,
      onPressed: onPressed,
      builder: (context, states, _) {
        final focused = states.contains(WidgetState.focused);
        return Container(
          constraints: BoxConstraints(minHeight: tv ? 48 : 34, minWidth: tv ? 64 : 56),
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s4),
          decoration: BoxDecoration(
            color: selected ? OnVideoColors.foreground.withValues(alpha: 0.2) : OnVideoColors.chipFill,
            borderRadius: BorderRadius.circular(8),
            border: focused ? Border.all(color: OnVideoColors.foreground, width: 2) : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            style: DsTheme.of(context).typography.caption
                .copyWith(color: OnVideoColors.foreground, fontSize: tv ? 14 : 12),
          ),
        );
      },
    );
  }
}
