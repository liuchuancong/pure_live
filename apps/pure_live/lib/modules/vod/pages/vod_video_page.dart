import 'dart:async' show StreamSubscription, Timer, scheduleMicrotask, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flame_barrage/flame_barrage.dart'
    show BarrageConfig, BarrageController, BarrageItem, EmojiAtlas, FlameBarrageWidget;
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart'
    show HardwareKeyboard, KeyDownEvent, KeyEvent, LogicalKeyboardKey, TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_device/live_device.dart'
    show
        PlatformScreenAwakeService,
        PlatformScreenBrightnessService,
        PlatformScreenOrientationService,
        ScreenAwakeService,
        ScreenBrightnessScope,
        ScreenBrightnessService,
        ScreenOrientationService;
import 'package:live_log/live_log.dart' show LiveLog;
import 'package:live_vod/live_vod.dart';
import 'package:material_ui/material_ui.dart' show AppBar, Scaffold;
import 'package:media_core/media_core.dart';
import 'package:media_core_danmaku/media_core_danmaku.dart' show BarrageItemMapper, DanmakuPlayerBinding;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart' show TrayPlaybackBinding;
import 'package:pure_live/features/account/account.dart' show showBilibiliWebLoginPage;
import 'package:pure_live/features/account/bilibili/bilibili_web_cookies.dart' show bilibiliWebLoginAvailable;
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/modules/live/room/page/layout/chat_splitter.dart' show ChatSplitter;
import 'package:pure_live/modules/live/room/page/shortcuts/room_shortcuts.dart' show NotWhileEditingActivator;
import 'package:pure_live/modules/live/room/player/sleep_timer/sleep_timer.dart'
    show SleepTimerController, sleepTimerProvider;
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider, vodUploaderCardProvider;
import 'package:pure_live/modules/vod/downloads/vod_downloads.dart';
import 'package:pure_live/modules/vod/library/vod_library.dart';
import 'package:pure_live/modules/vod/login/vod_app_login.dart' show vodAppClientProvider;
import 'package:pure_live/modules/vod/playback/vod_playback_settings.dart';
import 'package:pure_live/modules/vod/playback/vod_shortcuts.dart'
    show showVodShortcuts, vodShortcutsHelpActivators;
import 'package:pure_live/modules/vod/settings/vod_settings.dart' show vodQualityProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart'
    show VodCommentsController, vodCommentsProvider, vodFollowUpProvider, vodLikeProvider, vodWriteReadyProvider;
import 'package:pure_live/modules/vod/widgets/vod_details_panel.dart' show showVodDetails, toggleUploaderFollow;
import 'package:pure_live/modules/vod/widgets/vod_jump_dialog.dart' show showVodJumpDialog;
import 'package:pure_live/modules/vod/widgets/vod_media_source.dart'
    show
        isVodExternalAudioFailure,
        vodCastUrlOf,
        vodDashAudioUrls,
        vodDashSourceOf,
        vodDashVideoOf,
        vodDashVideoUrls,
        vodQualityLabel;
import 'package:pure_live/modules/vod/widgets/vod_picture_gestures.dart' show VodPictureGestures, VodTapSide;
import 'package:pure_live/modules/vod/widgets/vod_player_chrome.dart'
    show VodGestureKind, VodGestureTip, VodPictureNotice, VodSeekBar, VodSubtitleLayer;
import 'package:pure_live/modules/vod/widgets/vod_watch_shell.dart';
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show
        VodFoldedText,
        VodPreviewAlert,
        VodStatPill,
        VodStatePane,
        VodVideoRow,
        vodDateText,
        vodDurationText,
        vodSubtitleTrackLabel;
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/player/danmaku/player_danmaku_list_panel.dart';
import 'package:pure_live/shared/shared.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode, launchUrl;

/// One Bilibili archive's page: the player over media_core, the archive's
/// metadata, its parts, and related archives — Bilibili's own video page,
/// reduced to what the station's sources provide.
///
/// Playback is one shared media_core handle: progressive mp4 when the source
/// serves it (picture and sound together), or the source's first DASH video
/// rendition with an honest "picture only" notice when it does not. Progress
/// is saved per bvid (part + seconds) so a return resumes where it stopped.

/// The exact archive part that has successfully opened.
typedef _VideoMediaIdentity = ({String bvid, int aid, int cid, int page});

/// The newest part request; a newer pick replaces an older pending one.
typedef _VideoOpenIntent = ({VodPart part, int? qn, double? resume, bool resumeExplicit});

final class VodVideoPage extends ConsumerStatefulWidget {
  /// The archive behind [bvid].
  const VodVideoPage({required this.bvid, super.key});

  /// The archive's bvid.
  final String bvid;

  @override
  ConsumerState<VodVideoPage> createState() => _VodVideoPageState();
}

final LiveLog vodLog = appLog.forCategory('vod.play');

/// The bound every web read carries: the transport sets no default timeout
/// of its own, and a read that never answers would hold this page's
/// opening queue — every later part switch only queues behind it — or a
/// spinner with no failure to show (the app client's own reads carry the
/// same bound inside it).
const Duration _kFetchTimeout = Duration(seconds: 20);

final class _VodVideoPageState extends ConsumerState<VodVideoPage> with RouteAware, WidgetsBindingObserver {
  /// The tier a part opens with before the station's own preference is read
  /// in `initState`. This is a choice about what plays; the number the source
  /// is asked with is the whole ladder, and lives with it.
  static const int _defaultQn = 64;

  VodDetail? _detail;

  /// The related archives read so far and the window of twenty the rail
  /// shows; 换一换 walks the rest and folds in what a fresh read adds.
  List<VodVideo> _relatedPool = const [];

  /// The first ask never landed: the rail says so and offers the way
  /// back instead of standing silent for the whole session.
  bool _relatedFailed = false;
  int _relatedStart = 0;
  bool _relatedBusy = false;
  VodPlayInfo? _play;
  VodPart? _part;
  _VideoMediaIdentity? _openedIdentity;
  _VideoOpenIntent? _pendingPart;
  PlayerHandle? _attemptHandle;
  int _openGeneration = 0;
  int _openedGeneration = 0;

  /// The flying danmaku engine this page owns, and the bridge that keeps
  /// its clock on the part's own.
  final BarrageController _barrage = BarrageController();
  DanmakuPlayerBinding? _danmakuBinding;

  /// The part's danmaku track, kept whole: the list panel reads the
  /// recording's full timeline, not just what has flown past the clock.
  List<DanmakuEntry> _danmakuEntries = const [];

  /// The list panel's rows, projected once per loaded track. The page
  /// rebuilds on every position tick; re-projecting thousands of comments
  /// each tick is jank the panel never asked for.
  List<PlayerDanmakuLine> _danmakuLines = const [];

  /// The track's timeline, projected beside [_danmakuLines] — the flying
  /// layer ([_VodDanmakuSky]) feeds itself from it on every mount and every
  /// new list, the page never feeding the engine directly.
  List<BarrageItem> _danmakuTimeline = const [];

  /// The composer under the picture: its field, its focus and the post in
  /// flight — the bar [_danmakuBar] draws and [_sendDanmaku] answers.
  final TextEditingController _danmakuInput = TextEditingController();
  final FocusNode _danmakuFieldFocus = FocusNode();
  bool _danmakuSending = false;
  int _qn = _defaultQn;

  /// The definition actually opened, which the source may answer below what
  /// was asked: the ladder the account is entitled to is the ceiling, and a
  /// bar that named the request rather than the answer would be selling a
  /// picture nobody is watching.
  int _openedQn = _defaultQn;
  String? _openedLabel;
  PlayerHandle? _handle;
  final FocusNode _playFocus = FocusNode(debugLabel: 'vod-play');
  StreamSubscription<PlayerTransportState>? _transportSub;
  StreamSubscription<PlayerAdapterEvent>? _eventSub;
  StreamSubscription<GeometryState>? _geometrySub;
  PlayerTransportState? _transport;
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);

  /// The last heartbeat the station's history was told of: one report at
  /// most every fifteen seconds, the cadence the reference client keeps.
  DateTime _lastHeartbeat = DateTime.fromMillisecondsSinceEpoch(0);
  bool _gaveInitialFocus = false;
  bool _loading = true;
  bool _opening = false;
  bool _dashAudioFallbackTried = false;
  int _dashVideoUrlIndex = 0;
  int _dashAudioUrlIndex = 0;

  /// How many composite-audio failures this episode has already answered
  /// with a fallback open. The first two swap to the next mirror URL; after
  /// that the playinfo's mirrors share one fate, and every extra round is
  /// the same silent wait again, so the walk goes straight to muxed.
  int _dashAudioFallbackAttempts = 0;
  bool _dashAudioFallbackPending = false;
  int _adapterAttempt = 0;
  bool _dashAudioActive = false;
  bool _silent = false;
  bool _disposed = false;
  String? _error;
  double? _dragSeconds;
  double? _retryResume;
  bool _muted = false;
  bool _globalMute = false;

  /// The small-window switch, followed through a manual listener: the
  /// leaving page reads its own field, not `ref`.
  bool _floatWindowOn = false;

  /// Whether this window is the app's primary — the mini window belongs to
  /// it alone. Read once; a window's primality never changes.
  bool _primaryWindow = true;

  /// The engine backend the viewer chose; dispose reads its own field.
  String _kernelBackendId = '';
  bool _sleepStopped = false;
  double _volume = 1;
  double _speed = 1;

  /// The volume a drag on the picture started from, so the gesture moves from
  /// where the sound stands rather than from the frame before it.
  double _dragVolume = 1;

  /// The line the subtitle track is on right now; null leaves the picture
  /// alone. It is read with the transport rather than in the build, so the
  /// words never arrive a frame late.
  String? _subtitleText;

  /// The figure the picture's gesture is answering with, and where it stands;
  /// a seek says a time, a drag says a percentage, a hold says a rate.
  VodGestureKind? _gestureKind;
  String? _gestureValue;
  String? _gestureNote;
  Timer? _gestureTimer;

  /// The screen's brightness, which the left half of the picture adjusts where
  /// the display will take the write and the right half alone is the volume
  /// where it will not — the room's rule, so one gesture reads the same on
  /// both players.
  final ScreenBrightnessService _screenBrightness = const PlatformScreenBrightnessService();
  bool? _brightnessWritable;
  ScreenBrightnessScope _brightnessScope = ScreenBrightnessScope.application;
  double _brightness = 100;
  double _dragBrightness = 100;
  bool _dragIsBrightness = false;

  /// Whether a hold has the picture running faster right now, and the rate it
  /// goes back to when the finger lifts.
  bool _speedHeld = false;
  double _speedBeforeHold = 1;

  /// The keyboard's seek step, which grows while the key keeps being held:
  /// five seconds once, then ten, then twenty, so a long skip is one key.
  double _seekStep = 5;
  DateTime? _lastSeekKey;

  /// The horizontal drag on the picture: where it started from, how far it
  /// has walked, and where that stands, so the release seeks once rather than
  /// on every frame of the drag.
  Duration? _scrubFrom;
  double _scrubWalked = 0;
  double? _scrubSeconds;

  /// How far the subtitle line stands off the picture's bottom edge while the
  /// bar is up. It follows the whole bottom column, notices included.
  double _subtitleInset = 72;

  final GlobalKey _bottomChromeKey = GlobalKey();
  final GlobalKey _playerKey = GlobalKey(debugLabel: 'vod-player');

  void _measureBottomChrome() {
    final box = _bottomChromeKey.currentContext?.findRenderObject();
    // A hidden bar has no box: the seed guess below would trade the last
    // measured inset for it, and the subtitle would jump twice around the
    // bar's return. The last reading stands until a real box lands.
    if (box is! RenderBox) return;
    final height = box.size.height;
    if (!mounted || (height - _subtitleInset).abs() < 1) return;
    setState(() => _subtitleInset = height);
  }

  /// What a double tap on either side of the picture steps over.
  static const double _doubleTapStep = 10;

  /// The archive's own opening and ending, in seconds: where the opening stops
  /// and where the ending starts. They belong to the archive and to this
  /// device, and the station does not supply them for a posted video.
  double? _headSeconds;
  double? _tailSeconds;

  /// The player's extras for the part: its marked moments, its subtitle tracks
  /// and, where the station sends one, its scrub filmstrip.
  VodPlayerExtra _extra = const VodPlayerExtra();

  /// The subtitle track the viewer chose and the lines it came with; the index
  /// walks forward while the picture plays rather than searching every frame.
  VodSubtitleTrack? _subtitleTrack;
  List<VodSubtitleLine> _subtitleLines = const [];
  int _subtitleCursor = 0;

  /// The countdown a finished part runs before the next one opens, so the step
  /// forward can be stopped; zero means nothing is counting.
  int _countdown = 0;
  Timer? _countdownTimer;

  /// The position the page jumped back to on opening, offered a way to undo it
  /// for as long as the notice stands.
  double? _resumedAt;
  Timer? _resumedTimer;

  /// Sound only: the part keeps playing and the picture is put away — the way
  /// to keep listening to a 广播剧-style episode at a desk.
  bool _audioOnly = false;

  /// Whether the overlay bars are up; a playing stream lets them settle away.
  bool _controlsVisible = true;

  /// Keyboard focus inside the controls keeps the auto-hide timer disarmed.
  bool _controlsFocused = false;

  /// Whether keys drove the page last: a key press says so, a pointer press
  /// takes it back. The focus the page hands its play button on arrival is no
  /// walk, and neither is the focus a click parks on the control it hit — a
  /// bar held by either would never fold for a viewer at the mouse.
  bool _keysDriving = false;

  /// Keys reach the page through the focus chain only until a shortcut
  /// handles one; the global handler sees every press, handled or not.
  bool _keyTap(KeyEvent event) {
    if (event is KeyDownEvent) _keysDrive(true);
    return false;
  }

  /// The watching lock, the room's own rule: locked, the strip, the bar and
  /// the picture's gestures all stand down, and the unlock pill on the
  /// picture's right edge is the only thing left to press.
  bool _locked = false;

  /// Whether the bar's width made it send its catalogues to the ⋮ menu —
  /// the verdict the bar's own ladder reads, kept so the menu the strip
  /// opens carries what the bar dropped. Derived layout state, written by
  /// the bar's build and read by a menu opened over it.
  bool _barCataloguesFolded = false;

  /// The narrow column's section in front — the tab bar's selection. Null
  /// rides the default: the playlist when the archive carries one, the
  /// comments otherwise.
  _VodLowerTab? _lowerTab;

  /// The wide window's rail (the parts shelf, the track's list and the
  /// related videos): open or folded to the header bar's switch, and the
  /// width the seam's drag left it at.
  bool _railOpen = true;
  double _railWidth = kVodRailDefault;

  void _setRailOpen(bool open) {
    if (_railOpen == open) return;
    setState(() => _railOpen = open);
  }

  /// Whether the wide window's rail would carry anything — the strip's
  /// toggle reads it, a column with nothing to show offering no pill. The
  /// conditions mirror [_body]'s own rail-null verdict: the parts shelf, the
  /// related window, the maker's card and the track's list are the rail's
  /// whole cargo.
  bool get _railHasContent {
    final detail = _detail;
    if (detail == null) return false;
    if (detail.parts.length > 1) return true;
    if (_relatedWindow.isNotEmpty) return true;
    if (_danmakuLines.isNotEmpty) return true;
    return ref.read(vodPlaybackSettingsProvider).showDetails && (detail.uploader ?? '').isNotEmpty;
  }

  /// The display's wake lock: held while a part plays and the app's own
  /// 屏幕常亮 allows it, the same rule the live room and the IPTV page keep.
  final ScreenAwakeService _screenAwake = const PlatformScreenAwakeService();
  bool _screenHeld = false;

  /// The bar's idle clock: armed on every wake, held by the states that
  /// must keep the bar up, fired only if those states still hold at the
  /// delay's end. The delay is the module's own auto-hide setting; its
  /// zero is 常显 — the clock never arms while the video plays.
  late final ChromeAutoHide _autoHide = ChromeAutoHide(
    holds: () =>
        _isTv ||
        (_controlsFocused && _keysDriving) ||
        _error != null ||
        _openPanel != null ||
        !(_transport?.isPlaying ?? false),
    delay: () => Duration(seconds: ref.read(modulePlaybackSettingsProvider(PlayerModule.vod)).controlsAutoHideSeconds),
    onHide: () => setState(() => _controlsVisible = false),
  );

  /// The volume write lands after the drag rests, not on every frame.
  Timer? _volumeSaveTimer;

  /// Whether this session moved the volume at all: dispose's resting-value
  /// write only makes sense then.
  bool _volumeTouched = false;

  /// The save toggle's turn in flight: a second press inside it would
  /// toggle twice and unsave what the first press saved (the like pill's
  /// own loading gate).
  bool _savingFavourite = false;

  /// The picker whose catalogue hangs over the picture, if any.
  _VodPanel? _openPanel;

  /// The bar and each picker's box: the open catalogue hangs over the button
  /// that raised it rather than at the picture's end edge.
  final GlobalKey _barAnchor = GlobalKey(debugLabel: 'vod-bar');
  final Map<_VodPanel, GlobalKey> _panelAnchors = {
    for (final panel in _VodPanel.values) panel: GlobalKey(debugLabel: 'vod-picker-${panel.name}'),
  };

  /// The volume the picture's gestures are setting, shown as the shared
  /// HUD chip while it moves — the room's own feedback, one gesture
  /// learned once (the hongguo page's chip).
  double? _volumeHud;
  Timer? _volumeHudTimer;

  final Map<_VodPanel, FocusNode> _panelFocus = {
    for (final panel in _VodPanel.values) panel: FocusNode(debugLabel: 'vod-picker-focus-${panel.name}'),
  };

  /// The playing part's row in the parts catalogue, so opening the catalogue
  /// brings it into view instead of starting at the first.
  final GlobalKey _currentPartKey = GlobalKey();

  /// Whether the end of the current part has already been acted on, so the
  /// station's finish action runs once per part.
  bool _finished = false;
  bool _archiveCompleted = false;
  bool _nextPartCheckpointPending = false;

  /// The pick the drain last consumed. The failure path resets [_part] to
  /// the part that was playing (its checkpoint is the honest state), but the
  /// retry button must answer the pick the viewer made, not the one that
  /// was already on the screen (the season page's own `_requestedEpisode`).
  VodPart? _requestedPart;

  /// The Android background-playback gate and the handle it paused.
  BackgroundPlaybackGate? _backgroundGate;
  PlayerId? _backgroundPausedHandle;

  /// The picture's aspect as the engine last reported it: the fullscreen
  /// orientation policy reads it to decide which way a phone turns.
  double _aspectRatio = 0;

  /// The phone's orientation lock (inert on a desktop).
  final ScreenOrientationService _screenOrientation = const PlatformScreenOrientationService();

  /// The window's observer, kept for `dispose` where the provider scope may
  /// already be gone.
  RouteObserver<ModalRoute<void>>? _routeObserver;
  ModalRoute<void>? _route;
  bool _routeCovered = false;
  int _routeCoverDepth = 0;
  bool _routeResumeWhenReady = false;
  bool _routeAutoplayRequested = false;

  /// The replay a covered route paused, kept apart from the background gate.
  PlayerId? _routePausedHandleId;
  Future<void>? _routePause;
  int _routePauseGeneration = 0;

  // Captured while the page is alive; `ref` is refused by the time dispose
  // runs, and the leaving page must still exit its presentation mode and
  // release its handle.
  late final RoomPresentationController _presentationNotifier;

  /// Cached in [initState]: Riverpod 3 refuses `ref` reads once the element
  /// is unmounting, and a dispose that throws there leaks the playing
  /// engine and every stream subscription it never got to cancel.
  late final AudioArbiterController _audioArbiter;

  /// The sleep timer this page owns while it stands: its fire stops this
  /// video, and leaving disarms it.
  late final SleepTimerController _sleepTimerNotifier;
  late final PlayerKernel _kernel;

  /// The continue checkpoint's writer, captured for the same reason: the
  /// leaving page's last position and the mini window's close both land
  /// after `ref` has stopped answering.
  late final VodHistoryController _historyNotifier;

  /// The client the station's heartbeat reports through, captured for the
  /// same dispose-side reason: the leaving page's last report lands after
  /// `ref` has stopped answering.
  late final BilibiliVodClient _vodClient;

  /// The module's own playback settings, captured in [initState]: dispose
  /// writes the resting volume through it after `ref` has stopped answering.
  late final ModulePlaybackSettingsController _moduleSettings;

  /// The presentation mode, followed through a manual listener for the same
  /// reason: the leaving page reads its own field, not `ref`.
  PresentationMode _presentationMode = PresentationMode.normal;

  ({int aid, bool liked})? _likeBaseline;

  bool get _effectivelyMuted => _muted || _globalMute;

  _VideoMediaIdentity _identityOf(VodPart part) =>
      (bvid: widget.bvid, aid: _detail?.aid ?? 0, cid: part.cid, page: part.page);

  VodPart? _partOf(_VideoMediaIdentity? identity) {
    if (identity == null) return null;
    for (final part in _detail?.parts ?? const <VodPart>[]) {
      if (_identityOf(part) == identity) return part;
    }
    return null;
  }

  /// Only a successfully opened source may answer transport controls.
  PlayerHandle? get _playableHandle {
    final handle = _handle;
    if (!mounted || _disposed || _opening || _openedIdentity == null || _openedGeneration != _openGeneration) {
      return null;
    }
    return handle;
  }

  bool _isCurrentGeneration(int generation) => mounted && !_disposed && generation == _openGeneration;

  void _clearTransportSubscriptions() {
    unawaited(_transportSub?.cancel() ?? Future<void>.value());
    unawaited(_eventSub?.cancel() ?? Future<void>.value());
    unawaited(_geometrySub?.cancel() ?? Future<void>.value());
    unawaited(_danmakuBinding?.detach() ?? Future<void>.value());
    _transportSub = null;
    _eventSub = null;
    _geometrySub = null;
    _danmakuBinding = null;
  }

  void _releaseHandle(PlayerHandle handle) {
    unawaited(silencePlayer(handle));
    unawaited(_kernel.release(handle.id));
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_keyTap);
    _presentationNotifier = ref.read(roomPresentationProvider.notifier);
    _audioArbiter = ref.read(audioArbiterProvider.notifier);
    // The sleep timer must stop this video, not some global notion of one.
    _sleepTimerNotifier = ref.read(sleepTimerProvider.notifier);
    // A timer armed with no player alive (the settings' ASMR dialog) dies
    // here: this page owns the fire now and inherits no leftover.
    scheduleMicrotask(() => _sleepTimerNotifier.start(null));
    _sleepTimerNotifier.setOnFire(_onSleepFire);
    _kernel = ref.read(playerKernelProvider);
    _historyNotifier = ref.read(vodHistoryProvider.notifier);
    _vodClient = ref.read(vodClientProvider);
    _moduleSettings = ref.read(modulePlaybackSettingsProvider(PlayerModule.vod).notifier);
    ref.listenManual(roomPresentationProvider, (_, next) => _presentationMode = next, fireImmediately: true);
    WidgetsBinding.instance.addObserver(this);
    _globalMute = ref.read(playbackSettingsProvider).globalMute;
    _floatWindowOn = ref.read(playbackSettingsProvider).floatWindow;
    ref.listenManual(playbackSettingsProvider, (_, next) => _floatWindowOn = next.floatWindow);
    _primaryWindow = ref.read(isPrimaryWindowProvider);
    _kernelBackendId = ref.read(playerKernelBackendProvider).id;
    _volume = ref.read(modulePlaybackSettingsProvider(PlayerModule.vod)).volume;
    _backgroundGate = BackgroundPlaybackGate(
      backgroundEnabled: () => ref.read(playbackSettingsProvider).backgroundPlay,
      shouldPause: () {
        final presentation = ref.read(roomPresentationProvider);
        return (_transport?.isPlaying ?? false) &&
            presentation != PresentationMode.pip &&
            presentation != PresentationMode.floating;
      },
      pause: () async {
        _backgroundPausedHandle = _playableHandle?.id;
        await _playableHandle?.pause();
      },
      canResume: () =>
          _backgroundPausedHandle != null &&
          _playableHandle?.id == _backgroundPausedHandle &&
          !_sleepStopped &&
          !(_transport?.isPlaying ?? false),
      resume: () async {
        _backgroundPausedHandle = null;
        await _playableHandle?.play();
      },
    );
    // The station's setting names the rendition the first part asks for;
    // the source may still answer lower, and the menu follows what it
    // actually served.
    _qn = ref.read(vodQualityProvider).qn;
    // The station's playback choices: the rate a video opens with and what
    // a finished part leads to.
    _speed = ref.read(vodPlaybackSettingsProvider).speed.value;
    unawaited(_syncBrightness());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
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
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _backgroundGate?.handleLifecycle(state);
  }

  /// Another page covers this one (a related archive, a menu route): the
  /// picture pauses rather than playing under it.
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
    final generation = ++_routePauseGeneration;
    final pausedHandleId = _routePausedHandleId;
    final pause = _routePause;
    final handle = _playableHandle;
    final opening = (_opening || handle == null) && pausedHandleId == null;
    _routeCovered = false;
    _routePausedHandleId = null;
    _routePause = null;
    if (opening) {
      _routeResumeWhenReady = _routeAutoplayRequested && !_sleepStopped;
      return;
    }
    _routeResumeWhenReady = false;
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
    if (!mounted ||
        _disposed ||
        generation != _routePauseGeneration ||
        _playableHandle?.id != handle.id ||
        _sleepStopped) {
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

  /// Holds the display awake exactly while the part plays and the preference
  /// allows it.
  void _syncScreenWake(bool hold) {
    if (hold == _screenHeld) return;
    _screenHeld = hold;
    unawaited((hold ? _screenAwake.enable() : _screenAwake.disable()).catchError((Object _) {}));
  }

  /// The page's hold on the app's sound: playing a video hushes a live
  /// window or the music the viewer left running.
  void _holdSound() {
    unawaited(
      ref
          .read(audioArbiterProvider.notifier)
          .claim(
            AudioOwner(AudioOwnerKind.vod, 'vod-video:${widget.bvid}'),
            () => Future<void>.value(_playableHandle?.pause()),
          ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _routePauseGeneration++;
    _routeCovered = false;
    _routeCoverDepth = 0;
    _routeResumeWhenReady = false;
    _routeAutoplayRequested = false;
    if (_route != null) _routeObserver?.unsubscribe(this);
    _route = null;
    // 返回时悬浮播放，the video pages' share of the live room's rule: a
    // playing replay leaves into the in-app mini window instead of dying,
    // and this page's engine is torn down right behind the handoff.
    if (_floatOnExitReady()) unawaited(_floatOnExit());
    final handle = _handle ?? _attemptHandle;
    _handle = null;
    _attemptHandle = null;
    // Everything this method once ran ahead of the release could throw — the
    // arbiter read, the progress write, the presentation exit — and a dispose
    // that throws skips its tail: the video kept sounding with no page left
    // to stop it, and the wake lock kept the screen from ever dimming. So
    // the release is the one step nothing above it gets a vote on: each
    // earlier step stands in its own guard (one refusing must not take the
    // steps after it), and the release itself rides the finally.
    void guarded(String step, void Function() body) {
      try {
        body();
      } on Object catch (error, stackTrace) {
        vodLog.error(
          'teardown step threw',
          fields: {'bvid': widget.bvid, 'step': step},
          error: error,
          stackTrace: stackTrace,
        );
      }
    }

    try {
      guarded('arbiter', () => _audioArbiter.release(AudioOwner(AudioOwnerKind.vod, 'vod-video:${widget.bvid}')));
      unawaited(_screenAwake.disable().catchError((Object _) {}));
      guarded('progress', () => _saveProgress(force: true));
      if (handle != null && _presentationMode != PresentationMode.normal) {
        unawaited(_presentationNotifier.exit(handle.id));
      }
    } on Object catch (error, stackTrace) {
      vodLog.error(
        'teardown steps ahead of the release threw',
        fields: {'bvid': widget.bvid},
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      // The player goes quiet before anything else: the route's leave
      // animation runs while the release's queue drains, and the video must
      // not be heard over the page the viewer returned to.
      if (handle != null) _releaseHandle(handle);
    }
    try {
      _volumeHudTimer?.cancel();
      _autoHide.dispose();
      _gestureTimer?.cancel();
      _countdownTimer?.cancel();
      _resumedTimer?.cancel();
      // A drag still resting when the page leaves: the resting value is
      // what the module should remember. Untouched sessions write nothing.
      _volumeSaveTimer?.cancel();
      if (_volumeTouched) {
        unawaited(_moduleSettings.setVolume(_volume));
      }
      WidgetsBinding.instance.removeObserver(this);
      HardwareKeyboard.instance.removeHandler(_keyTap);
      _backgroundGate?.dispose();
      _backgroundGate = null;
      // The fire slot is one callback on the app-scope timer, and a page
      // this one replaced arms its own before this late dispose runs: only
      // take the slot down when it still holds this page's word.
      if (_sleepTimerNotifier.isOnFire(_onSleepFire)) {
        _sleepTimerNotifier.setOnFire(null);
      }
      scheduleMicrotask(() => _sleepTimerNotifier.start(null));
      _clearTransportSubscriptions();
      // Detach already retired the binding and nulled the field
      // ([_clearTransportSubscriptions]); a dispose after it would always
      // see null, so the binding's own teardown is the detach.
      _barrage.dispose();
      _danmakuInput.dispose();
      _danmakuFieldFocus.dispose();
      _playFocus.dispose();
      for (final node in _panelFocus.values) {
        node.dispose();
      }
    } finally {
      super.dispose();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _play = null;
      _silent = false;
      _transport = null;
      _retryResume = null;
    });
    final client = ref.read(vodClientProvider);
    final appClient = ref.read(vodAppClientProvider);
    try {
      // The chosen interface's detail: the app's view service when it is in
      // force, the web record otherwise; an app refusal falls back.
      VodDetail detail;
      if (ref.read(vodPlaybackSettingsProvider).apiType == VodApiType.app && appClient != null) {
        try {
          detail = await appClient.detail(bvid: widget.bvid);
        } on Object catch (error) {
          // The app service refusing a detail is routine (an unlogged session,
          // a gRPC tier the web still serves): say which door answered.
          vodLog.info('detail fell back to the web api', fields: {'bvid': widget.bvid, 'error': '$error'});
          detail = await client.detail(widget.bvid).timeout(_kFetchTimeout);
        }
      } else {
        detail = await client.detail(widget.bvid).timeout(_kFetchTimeout);
      }
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
      unawaited(_loadRelated(client));
      if (detail.parts.isEmpty) {
        vodLog.warning('the archive carries no part', fields: {'bvid': widget.bvid});
        // Its own sentence: the generic open failure reads as a retry-able
        // answer, and an archive with no part is one no retry can fill.
        setState(() => _error = context.t.vod.archiveNoParts);
        return;
      }
      final saved = _readProgress();
      final part = saved == null
          ? detail.parts.first
          : detail.parts.where((candidate) => candidate.cid == saved.cid).firstOrNull ?? detail.parts.first;
      final resumeSeconds = saved != null && saved.cid == part.cid ? saved.seconds : null;
      await _openPart(part, resume: resumeSeconds);
    } on Object catch (error) {
      vodLog.warning(
        'detail load failed',
        fields: {'bvid': widget.bvid, 'error': error is VodFailure ? error.message : '$error'},
      );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = vodFailureText(error);
      });
    }
  }

  Future<void> _loadRelated(BilibiliVodClient client) async {
    try {
      final related = await client.related(widget.bvid).timeout(_kFetchTimeout);
      if (!mounted) return;
      // Bilibili offers up to forty; the rail shows twenty at a time and
      // 换一换 walks the rest.
      setState(() {
        _relatedPool = related;
        _relatedStart = 0;
        _relatedFailed = false;
      });
    } on Object catch (error) {
      // Related videos are a bonus; the page stands without them. The log
      // keeps the refusal visible, and the rail's place says the section
      // exists with a way back — a silent empty slot would read as the page
      // having no related rail at all.
      vodLog.warning(
        'related load failed',
        fields: {'bvid': widget.bvid, 'error': error is VodFailure ? error.message : '$error'},
      );
      if (!mounted) return;
      setState(() => _relatedFailed = true);
    }
  }

  /// The rail's current twenty: the window walks forward through the pool it
  /// holds and stands at the end instead of wrapping.
  List<VodVideo> get _relatedWindow {
    final pool = _relatedPool;
    if (pool.isEmpty) return const [];
    final count = pool.length < 20 ? pool.length : 20;
    // The window walks forward without wrapping: a pool barely longer than
    // the window would hand back most of the rows it just showed.
    final start = _relatedStart.clamp(0, pool.length - 1);
    return [for (var index = 0; index < count && start + index < pool.length; index++) pool[start + index]];
  }

  /// Swaps the rail's twenty for the next ones: a fresh read folds in what
  /// the source newly offers, then the window moves on. A refused read still
  /// turns the page it already has.
  Future<void> _changeRelated() async {
    if (_relatedBusy || _relatedPool.length <= 20) return;
    setState(() => _relatedBusy = true);
    var pool = _relatedPool;
    try {
      final fresh = await ref.read(vodClientProvider).related(widget.bvid).timeout(_kFetchTimeout);
      final seen = {for (final video in pool) video.bvid ?? video.id};
      pool = [...pool, ...fresh.where((video) => seen.add(video.bvid ?? video.id))];
    } on Object catch (error) {
      // Keep the pool as it was; the log keeps the refusal visible.
      vodLog.warning(
        'related refresh failed',
        fields: {'bvid': widget.bvid, 'error': error is VodFailure ? error.message : '$error'},
      );
    }
    if (!mounted) return;
    setState(() {
      _relatedPool = pool;
      // The window steps a whole window forward and returns to the top
      // only once the tail is too short to fill one — the rows the viewer
      // just saw never come straight back.
      final next = _relatedStart + 20;
      _relatedStart = next < pool.length ? next : 0;
      _relatedBusy = false;
    });
  }

  /// Opens [part] on the shared kernel, keeping only the newest request made
  /// while a source is still opening.
  Future<void> _openPart(VodPart part, {int? qn, double? resume, bool resumeExplicit = false}) async {
    if (!mounted || _disposed) return;
    _pendingPart = (part: part, qn: qn, resume: resume, resumeExplicit: resumeExplicit);
    _requestedPart = part;
    if (_opening) return;
    await _drainPartOpens();
  }

  Future<void> _drainPartOpens() async {
    while (mounted && !_disposed && _pendingPart != null) {
      final intent = _pendingPart!;
      _pendingPart = null;
      final part = intent.part;
      // Read before the open's awaits: the page can be gone by the time the
      // source answers, and a read then throws on the defunct container.
      final skipHeadTail = ref.read(vodPlaybackSettingsProvider).skipHeadTail;
      // The source that actually reported this transport owns the checkpoint.
      // It must read before the open generation steps: the save's own guard
      // (_openedGeneration != _openGeneration) would refuse a write issued
      // after the bump, and the last seconds of the part being left would
      // never reach the history.
      _saveProgress(force: true);
      final generation = ++_openGeneration;
      final fallback = _partOf(_openedIdentity) ?? _part;
      _nextPartCheckpointPending = false;
      _archiveCompleted = false;
      _readSkipPoints(part.cid);
      final previous = _handle;
      _handle = null;
      _attemptHandle = null;
      _openedIdentity = null;
      _openedGeneration = 0;
      _dashAudioFallbackTried = false;
      _dashVideoUrlIndex = 0;
      _dashAudioUrlIndex = 0;
      _dashAudioFallbackAttempts = 0;
      _dashAudioFallbackPending = false;
      _adapterAttempt = 0;
      _dashAudioActive = false;
      _backgroundPausedHandle = null;
      _routeAutoplayRequested = !_sleepStopped;
      _routePauseGeneration++;
      _routePausedHandleId = null;
      _routePause = null;
      _routeResumeWhenReady = false;
      _clearTransportSubscriptions();
      // A failed part switch must not leave the previous source playing.
      if (previous != null) _releaseHandle(previous);
      // The part being left loses its timeline and all part-scoped extras.
      _barrage.clear();
      _danmakuEntries = const [];
      _danmakuLines = const [];
      _danmakuTimeline = const [];
      _subtitleTrack = null;
      _subtitleLines = const [];
      _subtitleText = null;
      _subtitleCursor = 0;
      _extra = const VodPlayerExtra();
      _resetScrub();
      _cancelCountdown();
      _resumedTimer?.cancel();
      _resumedAt = null;
      _gestureTimer?.cancel();
      _syncScreenWake(false);
      setState(() {
        _opening = true;
        _error = null;
        _part = part;
        _play = null;
        _silent = false;
        _transport = null;
        _dragSeconds = null;
        _finished = false;
        _aspectRatio = 0;
        _openPanel = null;
        _gestureKind = null;
        _gestureValue = null;
        _gestureNote = null;
        // A hold still down while the part drains must not poison the next
        // part: _endSpeedHold bails once the flag is gone, so the baseline
        // rate comes back here or it would play the whole part at boost.
        if (_speedHeld) _speed = _speedBeforeHold;
        _speedHeld = false;
        _speedBeforeHold = _speed;
      });
      if (!_isCurrentGeneration(generation)) return;
      final client = ref.read(vodClientProvider);
      final kernel = _kernel;
      try {
        // The interface the station asks: the app's gRPC channel when the
        // viewer chose it and signed in, the web REST answer otherwise. An app
        // refusal falls back to the web request rather than failing the part.
        final appClient = ref.read(vodAppClientProvider);
        final aid = _detail?.aid ?? 0;
        VodPlayInfo info;
        // The tier the viewer asked for this part: the ladder ask is the
        // source's business, and this number chooses its opened rendition.
        final want = intent.qn ?? _qn;
        _qn = want;
        if (ref.read(vodPlaybackSettingsProvider).apiType == VodApiType.app && appClient != null && aid > 0) {
          try {
            info = await appClient.playUgc(aid: aid, cid: part.cid);
          } on Object {
            if (!_isCurrentGeneration(generation)) return;
            info = await client.playPart(bvid: widget.bvid, cid: part.cid).timeout(_kFetchTimeout);
          }
        } else {
          info = await client.playPart(bvid: widget.bvid, cid: part.cid).timeout(_kFetchTimeout);
        }
        if (!_isCurrentGeneration(generation)) return;
        final handle = await kernel.create(
          config: PlayerConfig(name: 'vod', volume: _volume, muted: _effectivelyMuted),
          preferredBackend: ref.read(playerKernelBackendProvider).id,
        );
        if (!_isCurrentGeneration(generation)) {
          _releaseHandle(handle);
          return;
        }
        _attemptHandle = handle;
        _handle = handle;
        _bind(handle, generation);
        _holdSound();
        // A playing mini window belongs to the video the viewer just left; a
        // new one here supersedes it (its close path checkpoints the old one).
        FloatingVideoWindow.dismiss();
        // Apply the effective global/local mute before autoPlay can sound.
        await handle.setMute(muted: _effectivelyMuted);
        if (!_isCurrentGeneration(generation)) return;
        await _applyEngineOptions(handle);
        if (!_isCurrentGeneration(generation)) return;
        // What plays, and what the bar therefore says plays: the rendition at or
        // below the viewer's tier that this engine can be handed, named by the
        // answer's own list rather than by a table of ours.
        final picture = vodDashVideoOf(info, maxQuality: want);
        _openedQn = picture?.quality ?? info.servedQuality ?? want;
        _openedLabel = vodQualityLabel(info, _openedQn) ?? info.quality;
        final dash = vodDashSourceOf(info, maxQuality: want);
        _holdSound();
        await handle.setVolume(_volume);
        await handle.setMute(muted: _effectivelyMuted);
        if (!_isCurrentGeneration(generation)) return;
        if (dash != null) {
          _dashAudioActive = true;
          _beginAdapterAttempt(handle, generation);
          try {
            await handle.openMedia(dash, autoPlay: !_sleepStopped && !_routeCovered);
          } on Object catch (error) {
            final videoUrls = vodDashVideoUrls(info, maxQuality: want);
            final audioUrls = vodDashAudioUrls(info);
            var openedBackup = false;
            if (error is! UnsupportedError) {
              while (_dashVideoUrlIndex + 1 < videoUrls.length && _isCurrentGeneration(generation)) {
                final backup = vodDashSourceOf(
                  info,
                  maxQuality: want,
                  videoUrl: videoUrls[++_dashVideoUrlIndex],
                  audioUrl: audioUrls.elementAtOrNull(_dashAudioUrlIndex),
                );
                if (backup == null) break;
                _beginAdapterAttempt(handle, generation);
                try {
                  await handle.openMedia(backup, autoPlay: !_sleepStopped && !_routeCovered);
                  openedBackup = true;
                  break;
                } on Object {
                  // Try the next CDN mirror before downgrading to muxed MP4.
                }
              }
            }
            if (!openedBackup) {
              final muxed = await _openMuxedPart(handle, part, generation, autoPlay: !_sleepStopped && !_routeCovered);
              if (muxed == null || !_isCurrentGeneration(generation)) return;
              info = muxed;
            }
          }
        } else {
          await handle.open(_partSource(info, part), autoPlay: !_sleepStopped && !_routeCovered);
        }
        if (!_isCurrentGeneration(generation)) return;
        await handle.setVolume(_volume);
        await handle.setMute(muted: _effectivelyMuted);
        await handle.setRate(_speed);
        if (_audioOnly) await _applyAudioOnly(handle);
        final saved = intent.resume;
        // A saved position outranks the opening; a part watched for the first
        // time starts after it, when the viewer asked the player to step over.
        final opening = skipHeadTail ? _headSeconds : null;
        // An explicit hand-over (the quality switch's captured clock) lands
        // where the viewer was; a derived one under five seconds reads as a
        // fresh watch and follows the opening instead — the season page's
        // own rule.
        final seekTo = saved != null && (saved > 5 || intent.resumeExplicit) ? saved : opening;
        // The apply gate keeps a derived resume from nudging a fresh watch;
        // an explicit hand-over lands however short the watch was — that is
        // the promise its own call site states.
        if (seekTo != null && (seekTo > 5 || (intent.resumeExplicit && seekTo > 0))) {
          await handle.seek(Duration(milliseconds: (seekTo * 1000).round()));
          if (saved != null && saved > 5) _noteResumed(saved);
        }
        if (!_isCurrentGeneration(generation)) return;
        await _settleRouteAutoplay(handle);
        if (!_isCurrentGeneration(generation)) return;
        // Publish the exact opened identity only after every opening option
        // succeeded; controls and history both read this identity.
        _openedIdentity = _identityOf(part);
        _openedGeneration = generation;
        _attemptHandle = null;
        _retryResume = null;
        setState(() {
          _play = info;
          _silent = info.silent;
          _opening = false;
        });
        if (_dashAudioFallbackPending) unawaited(_fallbackDashAudio(handle, generation));
        unawaited(_loadDanmaku(part.cid));
        unawaited(_loadExtra(part.cid));
        _giveInitialFocus();
      } on Object catch (error) {
        // The page's central failure path — the alert's retry answers it,
        // but the log is what says which door refused (the detail load's
        // own catch keeps the same line).
        vodLog.warning(
          'part open failed',
          fields: {'bvid': widget.bvid, 'cid': part.cid, 'error': error is VodFailure ? error.message : '$error'},
        );
        final stale = _attemptHandle ?? _handle;
        _handle = null;
        _attemptHandle = null;
        _openedIdentity = null;
        _openedGeneration = 0;
        _clearTransportSubscriptions();
        if (stale != null) _releaseHandle(stale);
        if (!mounted || _disposed) return;
        final retryPart = fallback ?? part;
        _retryResume = retryPart.cid == part.cid ? intent.resume : null;
        setState(() {
          _part = retryPart;
          _opening = false;
          _play = null;
          _silent = false;
          _transport = null;
          _dragSeconds = null;
          _openedLabel = null;
          _error = vodFailureText(error);
        });
      }
    }
  }

  /// Opens the muxed answer on the same handle after a DASH compatibility
  /// failure. The caller keeps ownership of the generation and publishes the
  /// returned answer only after every restored option has succeeded.
  Future<VodPlayInfo?> _openMuxedPart(
    PlayerHandle handle,
    VodPart part,
    int generation, {
    required bool autoPlay,
    Duration? resume,
  }) async {
    if (!_isCurrentGeneration(generation) || !identical(_handle, handle)) return null;
    _beginAdapterAttempt(handle, generation);
    _dashAudioActive = false;
    _dashAudioFallbackTried = true;
    _dashAudioFallbackPending = false;
    final info = await ref
        .read(vodClientProvider)
        .playPart(bvid: widget.bvid, cid: part.cid, dash: false)
        .timeout(_kFetchTimeout);
    if (!_isCurrentGeneration(generation) || !identical(_handle, handle)) return null;
    _openedQn = info.servedQuality ?? _openedQn;
    _openedLabel = info.quality;
    _holdSound();
    await handle.setVolume(_volume);
    await handle.setMute(muted: _effectivelyMuted);
    await handle.setRate(_speed);
    if (!_isCurrentGeneration(generation) || !identical(_handle, handle)) return null;
    await handle.open(_partSource(info, part), autoPlay: autoPlay);
    if (!_isCurrentGeneration(generation) || !identical(_handle, handle)) return null;
    await handle.setVolume(_volume);
    await handle.setMute(muted: _effectivelyMuted);
    await handle.setRate(_speed);
    if (_audioOnly) await _applyAudioOnly(handle);
    if (resume != null && resume > Duration.zero) {
      await handle.seek(resume);
    }
    return _isCurrentGeneration(generation) && identical(_handle, handle) ? info : null;
  }

  /// Tries alternate audio addresses without lowering the DASH picture, then
  /// falls back to a muxed source. Errors during the first open wait for its
  /// identity; stale sessions never touch the new handle.
  Future<void> _fallbackDashAudio(PlayerHandle handle, int generation) async {
    final part = _partOf(_openedIdentity) ?? _part;
    if (!_isCurrentGeneration(generation) ||
        !identical(_handle, handle) ||
        !_dashAudioActive ||
        _dashAudioFallbackTried ||
        part == null) {
      return;
    }
    final position = _transport?.position ?? Duration.zero;
    final autoPlay = !_sleepStopped && !_routeCovered && (handle.playIntent ?? _transport?.isPlaying ?? true);
    _dashAudioFallbackPending = false;
    setState(() {
      _error = null;
      _opening = true;
    });
    try {
      final dash = _play;
      _dashAudioFallbackAttempts++;
      if (dash != null && _dashAudioFallbackAttempts <= 2) {
        final videoUrls = vodDashVideoUrls(dash, maxQuality: _openedQn);
        final audioUrls = vodDashAudioUrls(dash);
        while ((_dashVideoUrlIndex + 1 < videoUrls.length || _dashAudioUrlIndex + 1 < audioUrls.length) &&
            _isCurrentGeneration(generation)) {
          if (_dashAudioUrlIndex + 1 < audioUrls.length) {
            _dashAudioUrlIndex++;
          } else if (_dashVideoUrlIndex + 1 < videoUrls.length) {
            _dashVideoUrlIndex++;
          } else {
            break;
          }
          final source = vodDashSourceOf(
            dash,
            maxQuality: _openedQn,
            videoUrl: videoUrls.elementAtOrNull(_dashVideoUrlIndex),
            audioUrl: audioUrls.elementAtOrNull(_dashAudioUrlIndex),
          );
          if (source == null) break;
          _holdSound();
          await handle.setVolume(_volume);
          await handle.setMute(muted: _effectivelyMuted);
          await handle.setRate(_speed);
          if (!_isCurrentGeneration(generation) || !identical(_handle, handle)) return;
          _beginAdapterAttempt(handle, generation);
          try {
            await handle.openMedia(source, autoPlay: autoPlay);
          } on Object catch (error) {
            if (error is UnsupportedError) break;
            if (isVodExternalAudioFailure('$error') || _dashVideoUrlIndex + 1 < videoUrls.length) continue;
            break;
          }
          if (!_isCurrentGeneration(generation) || !identical(_handle, handle)) return;
          await handle.setVolume(_volume);
          await handle.setMute(muted: _effectivelyMuted);
          await handle.setRate(_speed);
          if (_audioOnly) await _applyAudioOnly(handle);
          if (position > Duration.zero) await handle.seek(position);
          await _settleRouteAutoplay(handle);
          if (!_dashAudioFallbackPending) {
            if (!mounted || !_isCurrentGeneration(generation)) return;
            setState(() => _opening = false);
            if (_pendingPart != null) unawaited(_drainPartOpens());
            return;
          }
          _dashAudioFallbackPending = false;
        }
      }
      final info = await _openMuxedPart(handle, part, generation, autoPlay: autoPlay, resume: position);
      if (info == null || !_isCurrentGeneration(generation)) return;
      await _settleRouteAutoplay(handle);
      if (!mounted) return;
      setState(() {
        _play = info;
        _silent = info.silent;
        _opening = false;
      });
      if (_pendingPart != null) unawaited(_drainPartOpens());
    } on Object catch (error) {
      if (!_isCurrentGeneration(generation) || !identical(_handle, handle) || !mounted) return;
      vodLog.warning('part open failed', fields: {'bvid': widget.bvid, 'error': '$error'});
      setState(() {
        _opening = false;
        _error = vodFailureText(error);
      });
      if (_pendingPart != null) unawaited(_drainPartOpens());
    }
  }

  /// The flat source of a muxed answer: the shape a single-URL engine opens,
  /// and the fallback when the DASH pair is unsupported.
  PlayerSource _partSource(VodPlayInfo info, VodPart part) {
    final uri = Uri.parse(info.url);
    return PlayerSource.of(
      id: SourceId('vod:${widget.bvid}:${part.cid}:${DateTime.now().microsecondsSinceEpoch}'),
      uri: uri,
      type: SourceType.remote,
      protocol: SourceProtocol.fromScheme(uri.scheme),
      format: SourceFormat.fromUri(uri),
      headers: info.headers.isEmpty ? null : SourceHeaders(info.headers),
      title: _detail?.title ?? part.title,
    );
  }

  void _bind(PlayerHandle handle, int generation) {
    _clearTransportSubscriptions();
    _geometrySub = handle.geometryController.state.listen(
      (state) {
        if (!_isCurrentGeneration(generation)) return;
        final size = state.geometry.videoSize;
        if (size.width <= 0 || size.height <= 0) return;
        final ratio = size.width / size.height;
        if (!ratio.isFinite || (_aspectRatio - ratio).abs() < 0.01) return;
        setState(() => _aspectRatio = ratio);
        // The fullscreen and compact-window drivers shape their surfaces from
        // the picture's size. VOD used to feed them nothing, so the compact
        // window kept the config's 16:9 and never locked to the video.
        ref.read(fullscreenDriverProvider).onVideoSize(size.width, size.height);
        ref.read(pipDriverProvider).onVideoSize(size.width, size.height);
      },
      onError: (Object _) {
        // A geometry stream that dies would freeze the aspect ratio and the
        // fullscreen/PiP drivers at the last size they saw — the same silent
        // freeze the room page's own geometry subscription guards against
        // (the hongguo player's wiring is this page's shape).
      },
    );
    _transportSub = handle.playbackStream.listen(
      (state) {
        if (!_isCurrentGeneration(generation)) return;
        // The position ticks keep coming while the video plays; only the
        // playing edge may restart the auto-hide clock — a tick-fed timer
        // would be reset every beat and the bar would never fold.
        final wasPlaying = _transport?.isPlaying ?? false;
        final edge = playerTransportEdgeBetween(_transport, state);
        _transport = state;
        // A recovered engine keeps playing; the notice belongs to the
        // failure that stopped it, not to a session that healed. The
        // playing edge is what says "healed": clearing on every playing
        // tick would also wipe an action failure (a refused seek, a play
        // conflict) before the retry alert survives one beat.
        final healed = state.isPlaying && wasPlaying != state.isPlaying && _error != null;
        if (state.isPlaying && wasPlaying != state.isPlaying) _error = null;
        var rewatched = false;
        // A finished part the viewer drags back into plays again: the end
        // state must unlock, or the rewatch saves nothing (the pending
        // next-part checkpoint refuses every write, dispose included) and
        // its own tail moment never comes. The metadata length stands in
        // for the mirror's swallowed duration — a zero reading must not
        // leave the finish latched forever.
        if (_finished) {
          final total = _durationOf(state).inMilliseconds / 1000;
          if (total > 0) {
            final tail = _tailSeconds ?? total;
            final rewindLine = tail > 30 ? tail - 30 : total / 2;
            if (state.position.inMilliseconds / 1000 < rewindLine) {
              _finished = false;
              _archiveCompleted = false;
              _nextPartCheckpointPending = false;
              // The finished state had armed the auto-advance countdown; the
              // rewatch cancels it, or it fires mid-rewatch and yanks the
              // player to the next part against the drag.
              _cancelCountdown();
              rewatched = true;
            }
          }
        }
        // The tick lands in the field either way. A rebuild is only wanted
        // where the beat can be seen — the bar's clock and slider while the
        // chrome is up, or the small window's own chrome — or where it is an
        // edge (the archive page's own rule), a healed failure or a rewatch
        // unlocking the finish. With the chrome down, a playing page builds
        // nothing a beat.
        final chromeUp =
            (!_locked && (_controlsVisible || !state.isPlaying)) ||
            (ref.read(roomPresentationProvider) == PresentationMode.pip && _presentationNotifier.pipOwnsWindow());
        if (edge || healed || rewatched || chromeUp) setState(() {});
        _syncSubtitle(state.position);
        _watchTail();
        if (state.isPlaying && wasPlaying != state.isPlaying) _autoHide.schedule();
        if (state.isPlaying && _routeCovered) unawaited(_pauseForRoute(handle));
        if (_openedGeneration == generation && _openedIdentity != null) _saveProgress();
      },
      onError: (Object _) {
        // A dead transport stream would strand the chrome on its last state —
        // the bar and the clock stop moving with no word of why (the room
        // page's own transport subscription guards the same way; the engine's
        // errors that matter arrive as adapter events, handled below).
      },
    );
    _listenAdapterEvents(handle, generation, 0);
    // The engine's clock follows the new handle: play, pause, seek and rate
    // all reach the timeline through this one binding.
    _danmakuBinding = DanmakuPlayerBinding.forHandle(controller: _barrage, handle: handle)..attach();
  }

  void _beginAdapterAttempt(PlayerHandle handle, int generation) {
    unawaited(_eventSub?.cancel() ?? Future<void>.value());
    _dashAudioFallbackPending = false;
    _listenAdapterEvents(handle, generation, ++_adapterAttempt);
  }

  void _listenAdapterEvents(PlayerHandle handle, int generation, int attempt) {
    _eventSub = handle.adapterEvents.listen(
      (event) {
        if (!_isCurrentGeneration(generation) || attempt != _adapterAttempt) return;
        switch (event) {
          case final PlayerAdapterErrorEvent error:
            // Recover from BOTH external audio failures and dead primary video
            // CDN nodes (403/5xx/mcdn timeout) by stepping through backup CDN
            // mirrors before downgrading to muxed MP4.
            if (_dashAudioActive && !_dashAudioFallbackTried) {
              _dashAudioFallbackPending = true;
              if (!_opening) unawaited(_fallbackDashAudio(handle, generation));
            } else {
              _autoHide.cancel();
              vodLog.warning('playback engine failed', fields: {'bvid': widget.bvid, 'error': error.message});
              setState(() => _error = t.vod.playerActionFailed);
            }
          case PlayerAdapterCompleted():
            if (_openedGeneration == generation && _openedIdentity != null) unawaited(_handleFinished());
          default:
            break;
        }
      },
      onError: (Object _) {
        // Same rule: an error on the event stream itself must not fall into
        // the zone unheard and silently stop the page's reactions (the
        // hongguo player's wiring is this page's shape).
      },
    );
  }

  /// Reads [cid]'s danmaku track and hands it to the page state; a part
  /// with no readable track plays without one. The flying layer feeds
  /// itself — see [_VodDanmakuSky] for why the feed never fires from here.
  Future<void> _loadDanmaku(int cid) async {
    if (cid <= 0) return;
    try {
      // Danmaku reads the web protobuf/XML track in both interfaces — the
      // reference's own App path does the same; only the detail and the
      // playback ladder switch.
      final xml = await ref.read(vodClientProvider).danmakuXml(cid).timeout(_kFetchTimeout);
      if (!mounted || _disposed || _partOf(_openedIdentity)?.cid != cid) return;
      final entries = BilibiliDanmakuXml.decode(xml);
      // The answers feed the chrome, not only the sky: the list button
      // gates on [_danmakuEntries], and a track that lands while the
      // picture is paused gets no tick to rebuild from — the write goes
      // through [setState] like [_loadExtra]'s. The timeline rides along
      // as its own list instance, so the sky reads the change and re-feeds.
      setState(() {
        _danmakuEntries = entries;
        _danmakuLines = [
          for (final entry in entries)
            (
              at: entry.time,
              text: entry.text,
              color: 0xFF000000 | (entry.color.r << 16) | (entry.color.g << 8) | entry.color.b,
            ),
        ];
        _danmakuTimeline = [for (final entry in entries) BarrageItemMapper.toItem(entry.toMessage(), at: entry.time)];
      });
    } on Object catch (error) {
      // The picture never depends on a comment track — the failure stays
      // off the surface, but it still leaves a trace.
      vodLog.warning('danmaku load failed', fields: {'cid': cid, 'error': '$error'});
    }
  }

  /// What a part's end leads to — the reference's 播放结束动作. The engine
  /// already sits on the last frame, so leaving it alone is the "pause"
  /// choice; the others move the page.
  Future<void> _handleFinished() async {
    if (_finished || _playableHandle == null) return;
    _finished = true;
    final parts = _detail?.parts ?? const <VodPart>[];
    final index = parts.indexWhere((part) => _identityOf(part) == _openedIdentity);
    final next = index >= 0 && index + 1 < parts.length ? parts[index + 1] : null;
    // A preview's end is the members' wall, not the archive's end: the
    // archive never reads as watched through a cut the station lent out.
    _archiveCompleted = next == null && !_inPreview;
    _saveProgress(force: true, markDone: _archiveCompleted);
    if (next != null) {
      final detail = _detail;
      // The checkpoint is next part's: its own duration answers first — the
      // transport still holds the part that just finished, and multi-part
      // archives rarely share one length across parts.
      final duration = next.duration ?? _durationOf(_transport);
      // A zero-second stamp must not wash away a place the viewer already
      // holds in the next part: rewatching an earlier part would otherwise
      // hand the archive back to the very start of the part they stopped in.
      final anchor = _historyNotifier.resumePoint(widget.bvid);
      if (anchor == null || anchor.cid != next.cid || anchor.seconds <= 15) {
        unawaited(
          _historyNotifier.save(
            bvid: widget.bvid,
            cid: next.cid,
            seconds: 0,
            title: detail?.title ?? next.title,
            cover: detail?.coverUrl,
            uploader: detail?.uploader,
            durationSeconds: duration.inMilliseconds / 1000,
          ),
        );
      }
      _nextPartCheckpointPending = true;
    }
    switch (ref.read(vodPlaybackSettingsProvider).finish) {
      case VodFinishAction.pause:
        break;
      case VodFinishAction.nextPart:
        final parts = _detail?.parts ?? const <VodPart>[];
        final index = parts.indexWhere((part) => _identityOf(part) == _openedIdentity);
        // The step forward is announced and counted, so a viewer who wants
        // this part again — or is not done with the last frame — can stop it.
        if (index >= 0 && index + 1 < parts.length) _startCountdown(parts[index + 1]);
      case VodFinishAction.exit:
        // The more container rides a dialog route over this page: popping
        // whatever is topmost would close the panel and leave the page —
        // the configured "leave on finish" quietly doing nothing. Exit
        // only when this page's own route is the one on top, and a cold
        // deep link with nothing to pop walks to the feed (the _leave
        // rule; pop without it throws on an empty stack).
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(RouteNames.popular);
          }
        }
      case VodFinishAction.playRelated:
        // The pool sometimes quotes the video now playing; playing it
        // again would open this same page over itself.
        final next = _relatedPool.where((video) => (video.bvid ?? video.id) != widget.bvid).firstOrNull;
        // An empty pool (first read failed, or nothing related) stays put
        // and says so: a configured action that silently does nothing
        // reads as a broken button.
        if (next == null) {
          if (mounted) showDsToast(context: context, title: context.t.vod.relatedEmpty);
          return;
        }
        final bvid = next.bvid ?? next.id;
        if (bvid.isEmpty) return;
        unawaited(context.push('/vod/$bvid'));
    }
  }

  /// The part [direction] steps from the one playing, or null at either end of
  /// the list. A serial is watched in both directions — back to the part whose
  /// point was quoted, forward to the next — so the bar's two step buttons
  /// are one question asked twice.
  VodPart? _partStepped(int direction) {
    if (_playableHandle == null) return null;
    final parts = _detail?.parts ?? const <VodPart>[];
    final index = parts.indexWhere((part) => _identityOf(part) == _openedIdentity) + direction;
    if (index < 0 || index >= parts.length) return null;
    return parts[index];
  }

  /// Whether the step exists: the bar draws a step button only where there is
  /// a part to step to.
  bool get _hasNextPart => _partStepped(1) != null;

  bool get _hasPreviousPart => _partStepped(-1) != null;

  /// Opens the part one step away — the bar's step, the sequential twin of
  /// the shelf's jump and of the finish action's own next part.
  void _openSteppedPart(int direction) {
    final target = _partStepped(direction);
    if (target == null) return;
    unawaited(_openPart(target, resume: _resumeFor(target)));
  }

  void _retryOpen() {
    // After a failed switch the failure alert's retry answers the pick the
    // viewer made — the fallback reset [_part] to what was playing, but
    // that part is not what the tap asked for.
    final part = (_error != null ? _requestedPart : null) ?? _part ?? _detail?.parts.firstOrNull;
    if (part == null) return;
    final resume = _retryResume ?? _resumeFor(part);
    unawaited(_openPart(part, resume: resume));
  }

  Future<void> _togglePlay() async {
    final handle = _playableHandle;
    if (handle == null) return;
    final playing = _transport?.isPlaying ?? false;
    if (!playing && _sleepStopped) {
      _sleepStopped = false;
      if (mounted) setState(() {});
    }
    try {
      if (playing) {
        await handle.pause();
      } else {
        _holdSound();
        await handle.play();
      }
    } on Object catch (error) {
      vodLog.warning('play toggle failed', fields: {'error': '$error'});
      if (mounted) setState(() => _error = t.vod.playerActionFailed);
    }
  }

  Future<void> _seekTo(double seconds) async {
    final handle = _playableHandle;
    if (handle == null) return;
    try {
      await handle.seek(Duration(milliseconds: (seconds * 1000).round()));
    } on Object catch (error) {
      vodLog.warning('seek failed', fields: {'error': '$error'});
      if (mounted) setState(() => _error = t.vod.playerActionFailed);
    }
  }

  Future<void> _setMuted({required bool muted}) async {
    final handle = _playableHandle;
    if (!muted && _globalMute) {
      // The global mute overrides this page's own choice; using the unmute
      // button clears it rather than silently doing nothing.
      _globalMute = false;
      unawaited(ref.read(playbackSettingsProvider.notifier).setGlobalMute(value: false));
    }
    if (mounted) setState(() => _muted = muted);
    if (handle == null) return;
    try {
      await handle.setMute(muted: _effectivelyMuted);
    } on Object catch (_) {
      // A refused mute is not a playback failure.
    }
  }

  Future<void> _applyGlobalMute() async {
    if (!mounted || _disposed) return;
    final handle = _handle ?? _attemptHandle;
    if (handle == null) return;
    try {
      await handle.setMute(muted: _effectivelyMuted);
    } on Object {
      // A refused mute is not a playback failure.
    }
  }

  /// The engine options this page keeps for every part and handle:
  /// hardware decoding and the player proxy.
  List<EngineOption> _storedEngineOptions() => playerStoredEngineOptions(
    hardwareDecoding: ref.read(playbackSettingsProvider).hardwareDecoding,
    tuning: ref.read(playerTuningProvider),
    proxy: ref.read(playerProxyProvider),
    preset: ref.read(modulePlayerPresetsProvider)[PlayerModuleScope.vod],
  );

  Future<void> _applyEngineOptions(PlayerHandle handle, {List<EngineOption> extra = const []}) async {
    try {
      await handle.applyEngineOptions(<EngineOption>[..._storedEngineOptions(), ...extra]);
    } on Object {
      // A refused engine option is not a playback failure.
    }
  }

  /// A custom-output or driver change reaches the running part: the stored
  /// options feed the next part, the handle gets them now, and a changed
  /// video/audio output rebuilds the render context in place (the open part
  /// and position are preserved by the handle). [playerPresetTransitionOptions]
  /// clears the previous recipe's keys when only the preset changed.
  Future<void> _applyTuning(PlayerTuning? previous, PlayerTuning next) async {
    final handle = _playableHandle;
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

  Future<void> _setVolume(double volume) async {
    final handle = _playableHandle;
    if (handle == null) return;
    setState(() {
      _volume = volume;
      _volumeTouched = true;
    });
    // The module remembers it — but a drag repaints every frame, so the
    // store gets the resting value, not each beat of the gesture.
    _volumeSaveTimer?.cancel();
    _volumeSaveTimer = Timer(const Duration(milliseconds: 500), () {
      unawaited(ref.read(modulePlaybackSettingsProvider(PlayerModule.vod).notifier).setVolume(volume));
    });
    try {
      await handle.setVolume(volume);
    } on Object catch (_) {
      // Same as mute.
    }
  }

  /// Answers a gesture on the picture with the figure it moved, and lets the
  /// answer settle away a moment after the last move — the room's rule, so a
  /// viewer learns one gesture and finds the same feedback on both players.
  void _showGesture(VodGestureKind kind, String value, {String? note}) {
    if (!mounted) return;
    _gestureTimer?.cancel();
    setState(() {
      _gestureKind = kind;
      _gestureValue = value;
      _gestureNote = note;
    });
    _gestureTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _gestureKind = null);
    });
  }

  /// Asks the display what it will take. A display that will not write has no
  /// brightness half, so that half stays the volume rather than a gesture that
  /// answers nothing.
  Future<void> _syncBrightness() async {
    try {
      final capabilities = await _screenBrightness.getCapabilities();
      final scope = capabilities.supportsScope(ScreenBrightnessScope.application)
          ? ScreenBrightnessScope.application
          : ScreenBrightnessScope.system;
      final value = capabilities.canRead ? await _screenBrightness.getBrightness(scope: scope) : null;
      if (!mounted) return;
      setState(() {
        _brightnessWritable = capabilities.canOfferBrightnessControl;
        _brightnessScope = scope;
        if (value != null) _brightness = value.toDouble().clamp(0.0, 100.0);
      });
    } on Object {
      // A display that will not answer simply has no brightness half.
      if (mounted) setState(() => _brightnessWritable = false);
    }
  }

  /// A vertical drag on the picture: the right half is the volume, the left
  /// half the screen's brightness — where the display takes the write.
  void _beginPictureDrag(double xFraction) {
    if (_brightnessWritable == true && xFraction < 0.5) {
      _dragIsBrightness = true;
      _dragBrightness = _brightness;
      _showGesture(VodGestureKind.brightness, '${_brightness.round()}%');
      return;
    }
    _dragIsBrightness = false;
    _dragVolume = _volume;
    _showVolumeHud(_volume);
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

  void _dragPictureBy(double delta) {
    if (_dragIsBrightness) {
      // The same travel as the volume: a full-height drag crosses the range.
      final next = (_dragBrightness - delta / 2.2).clamp(0.0, 100.0);
      _dragBrightness = next;
      _showGesture(VodGestureKind.brightness, '${next.round()}%');
      // A native write only when the whole percent moved: a drag reports a
      // delta per frame, and the display takes one value per percent.
      if (next.round() != _brightness.round()) {
        _brightness = next.round().toDouble();
        unawaited(
          _screenBrightness
              .setBrightness(_brightness.round(), scope: _brightnessScope)
              .catchError((Object _) => _brightness.round()),
        );
      }
      return;
    }
    final next = (_dragVolume - delta / 220).clamp(0.0, 1.0);
    _dragVolume = next;
    _showVolumeHud(next);
    unawaited(_setVolume(next));
  }

  /// A wheel step takes the viewer's own share of the range (the 画质与音频
  /// setting) and answers with the same chip a drag uses. The seek line
  /// answers the wheel too, so the step only moves over the picture.
  void _wheelVolume(double delta) {
    if (_playableHandle == null) return;
    final step = ref.read(playbackSettingsProvider).volumeWheelStepPercent / 100;
    final next = (_volume + (delta > 0 ? -step : step)).clamp(0.0, 1.0);
    _showVolumeHud(next);
    unawaited(_setVolume(next));
  }

  /// Steps the picture by [seconds] and says where it landed.
  Future<void> _stepSeek(double seconds) async {
    final transport = _transport;
    if (transport == null || _playableHandle == null) return;
    final total = _durationOf(transport).inMilliseconds / 1000;
    var target = transport.position.inMilliseconds / 1000 + seconds;
    if (target < 0) target = 0;
    if (total > 0 && target > total) target = total;
    _showGesture(
      seconds < 0 ? VodGestureKind.seekBack : VodGestureKind.seekForward,
      vodDurationText(Duration(seconds: target.round())),
      note: '${seconds < 0 ? '-' : '+'}${seconds.abs().round()}',
    );
    await _seekTo(target);
  }

  /// The keyboard's step, which grows while the key keeps coming: five
  /// seconds once, then ten, then twenty, so a long skip is one key press.
  void _keySeek(double sign) {
    final now = DateTime.now();
    final chained = _lastSeekKey != null && now.difference(_lastSeekKey!) < const Duration(milliseconds: 900);
    final step = chained ? (_seekStep * 2).clamp(5.0, 30.0) : 5.0;
    _seekStep = step;
    _lastSeekKey = now;
    unawaited(_stepSeek(step * sign));
  }

  /// A double tap on the picture: either side steps ten seconds, the middle
  /// plays or pauses. The sides answer rather than the whole picture because a
  /// viewer who wants the part back taps where the line already went.
  void _doubleTapAt(VodTapSide side) {
    _wake();
    switch (side) {
      case VodTapSide.left:
        unawaited(_stepSeek(-_doubleTapStep));
      case VodTapSide.right:
        unawaited(_stepSeek(_doubleTapStep));
      case VodTapSide.middle:
        unawaited(_togglePlay());
    }
  }

  /// A horizontal drag on the picture walks the part: a full sweep of its
  /// width is the whole length, so the drag says the same thing on a phone's
  /// picture and on a desktop's. The seek itself waits for the finger, and the
  /// chip carries the time it would land on.
  void _scrubBy(double delta, double width) {
    if (_playableHandle == null) return;
    final transport = _transport;
    if (transport == null || width <= 0) return;
    final total = _durationOf(transport).inMilliseconds / 1000;
    if (total <= 0) return;
    _scrubFrom ??= transport.position;
    _scrubWalked += delta / width * total;
    var target = _scrubFrom!.inMilliseconds / 1000 + _scrubWalked;
    if (target < 0) target = 0;
    if (target > total) target = total;
    _scrubSeconds = target;
    _showGesture(
      VodGestureKind.seek,
      vodDurationText(Duration(seconds: target.round())),
      note: '${_scrubWalked < 0 ? '-' : '+'}${_scrubWalked.abs().round()}',
    );
  }

  /// Seeks once, where the drag left the picture — or nowhere, when the drag
  /// was taken away by something else rather than let go.
  Future<void> _endScrub(bool committed) async {
    final target = committed ? _scrubSeconds : null;
    _resetScrub();
    if (target == null) return;
    await _seekTo(target);
  }

  /// Lets go of the drag's bookkeeping, so a cancelled gesture cannot leave a
  /// start point for the next one to read.
  void _resetScrub() {
    _scrubFrom = null;
    _scrubWalked = 0;
    _scrubSeconds = null;
  }

  /// A held picture runs faster until the finger lifts, at the rate the
  /// station's setting names; the part's own rate comes back with the hold.
  Future<void> _beginSpeedHold() async {
    final handle = _playableHandle;
    if (handle == null || _speedHeld) return;
    _speedHeld = true;
    _speedBeforeHold = _speed;
    final boosted = ref.read(vodPlaybackSettingsProvider).longPressSpeed;
    // The words are read before the engine is asked: the chip answers on the
    // frame the hold started on, not on whatever is under the pointer after.
    final note = context.t.vod.gestureSpeedHold;
    setState(() => _speed = boosted.value);
    try {
      await handle.setRate(boosted.value);
    } on Object {
      // A rate the engine refused is not a reason to fail the hold.
    }
    // The ask can outlive the page (pop during the hold); every other
    // _showGesture call stands before an await, this one is the exception.
    if (!mounted) return;
    _showGesture(VodGestureKind.speed, boosted.label, note: note);
  }

  /// The hold's two halves, in the shape the gesture surface reports them.
  void _speedHold(bool held) => unawaited(held ? _beginSpeedHold() : _endSpeedHold());

  Future<void> _endSpeedHold() async {
    if (!_speedHeld) return;
    _speedHeld = false;
    _gestureTimer?.cancel();
    setState(() {
      _speed = _speedBeforeHold;
      _gestureKind = null;
    });
    final handle = _playableHandle;
    if (handle == null) return;
    try {
      await handle.setRate(_speedBeforeHold);
    } on Object {
      // Same as the hold itself.
    }
  }

  /// The current part's live download row, projected to the fields the
  /// over-the-bar pill reads: a record compares structurally, so a tick
  /// from some other task in the queue does not rebuild this page.
  ({VodDownloadPhase phase, double? progress, String id})? _partDownload() {
    final bvid = widget.bvid;
    final cid = _part?.cid ?? 0;
    return ref.watch(
      vodDownloadsProvider.select((items) {
        final item = vodDownloadOf(items, bvid, cid);
        if (item == null) return null;
        return (phase: item.phase, progress: item.progress, id: item.id);
      }),
    );
  }

  /// The same row read once, for a transient surface (the more panel) whose
  /// builder the queue's ticks cannot rebuild — a live subscription there
  /// only marked this page dirty while the panel's percent stood still.
  ({VodDownloadPhase phase, double? progress, String id})? _partDownloadOnce() {
    final bvid = widget.bvid;
    final cid = _part?.cid ?? 0;
    final item = vodDownloadOf(ref.read(vodDownloadsProvider), bvid, cid);
    if (item == null) return null;
    return (phase: item.phase, progress: item.progress, id: item.id);
  }

  /// Reads the part's own extras: its marked moments, its subtitle tracks and
  /// its scrub filmstrip. The station keeps the last two for a signed-in
  /// viewer, so an empty answer is the ordinary one and the surface simply
  /// shows less rather than failing.
  Future<void> _loadExtra(int cid) async {
    if (cid <= 0) return;
    try {
      final extra = await ref.read(vodClientProvider).playerExtra(bvid: widget.bvid, cid: cid).timeout(_kFetchTimeout);
      if (!mounted || _disposed || _partOf(_openedIdentity)?.cid != cid) return;
      setState(() => _extra = extra);
    } on Object catch (error) {
      // The extras are garnish: a failed answer leaves the surface without
      // them, the way an empty one would — but the failure itself stays
      // traceable.
      vodLog.warning('player extras failed', fields: {'cid': cid, 'error': '$error'});
    }
  }

  /// The archive's opening and ending, kept on this device: Bilibili marks
  /// them for its own cinema titles and nothing at all for a posted archive,
  /// so the points a viewer sets here are the only ones there are. The store
  /// seam lives on the history controller; the page keeps only the marks.
  void _readSkipPoints(int cid) {
    final points = ref.read(vodHistoryProvider.notifier).skipPoints(widget.bvid, cid: cid);
    _headSeconds = points?.headSeconds;
    _tailSeconds = points?.tailSeconds;
  }

  Future<void> _writeSkipPoints() {
    final cid = _partOf(_openedIdentity)?.cid ?? _part?.cid;
    if (cid == null) return Future<void>.value();
    return ref
        .read(vodHistoryProvider.notifier)
        .saveSkipPoints(widget.bvid, cid: cid, headSeconds: _headSeconds, tailSeconds: _tailSeconds);
  }

  /// Marks the moment the picture stands on as the end of its opening, or the
  /// start of its ending.
  Future<void> _setHeadHere() async {
    final position = _transport?.position;
    if (position == null) return;
    setState(() => _headSeconds = position.inMilliseconds / 1000);
    await _writeSkipPoints();
  }

  Future<void> _setTailHere() async {
    final transport = _transport;
    if (transport == null || _durationOf(transport).inMilliseconds <= 0) return;
    setState(() => _tailSeconds = transport.position.inMilliseconds / 1000);
    await _writeSkipPoints();
  }

  Future<void> _clearSkipPoints() async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.vod.clearSkipPoints,
      description: t.vod.clearSkipPointsConfirmDesc,
      confirmLabel: t.vod.clearSkipPoints,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _headSeconds = null;
      _tailSeconds = null;
    });
    await _writeSkipPoints();
  }

  /// The ending is where the part stops for the viewer: the finish action runs
  /// there rather than at the last frame, so a long outro is not watched twice.
  void _watchTail() {
    if (!ref.read(vodPlaybackSettingsProvider).skipHeadTail || _finished || _opening) return;
    final tail = _tailSeconds;
    final transport = _transport;
    if (tail == null || tail <= 0 || transport == null) return;
    if (transport.position.inMilliseconds / 1000 >= tail) {
      // The tail point is where the viewer asked this part to end: land the
      // engine on its last frame before the finish action answers, so the
      // "pause" choice really rests there instead of the outro playing on
      // with the ending already counted (the completed engine's own call
      // has the frame under it; this early trigger does not). A finish
      // action that moves the page loses nothing — its save already ran.
      final handle = _playableHandle;
      final duration = _durationOf(transport);
      if (handle != null && duration > Duration.zero) unawaited(handle.seek(duration));
      unawaited(_handleFinished());
    }
  }

  /// Says where a saved position put the picture, and offers the way back to
  /// its start while the words stand.
  void _noteResumed(double seconds) {
    if (!mounted) return;
    _resumedTimer?.cancel();
    setState(() => _resumedAt = seconds);
    _resumedTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) setState(() => _resumedAt = null);
    });
  }

  /// Puts the part back at its first frame, and stops stepping over the
  /// opening for the rest of this one.
  Future<void> _playFromStart() async {
    _resumedTimer?.cancel();
    setState(() => _resumedAt = null);
    await _seekTo(0);
  }

  /// Runs the station's own countdown before the next part opens, so the step
  /// forward can be stopped while it is still a plan.
  void _startCountdown(VodPart next) {
    _countdownTimer?.cancel();
    setState(() => _countdown = 5);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final left = _countdown - 1;
      if (left <= 0) {
        timer.cancel();
        setState(() => _countdown = 0);
        unawaited(_openPart(next, resume: _resumeFor(next)));
        return;
      }
      setState(() => _countdown = left);
    });
  }

  void _cancelCountdown() {
    _countdownTimer?.cancel();
    if (!mounted) return;
    setState(() => _countdown = 0);
  }

  /// Chooses the subtitle track, or none. A track's words are asked when it is
  /// picked rather than with the list, because a part may offer several.
  Future<void> _selectSubtitle(VodSubtitleTrack? track) async {
    if (track == null) {
      setState(() {
        _subtitleTrack = null;
        _subtitleLines = const [];
        _subtitleText = null;
      });
      return;
    }
    setState(() {
      _subtitleTrack = track;
      _subtitleLines = const [];
      _subtitleText = null;
    });
    try {
      final lines = await ref.read(vodClientProvider).subtitleLines(track.url).timeout(_kFetchTimeout);
      if (!mounted || _subtitleTrack?.id != track.id) return;
      setState(() => _subtitleLines = lines);
    } on Object {
      // A track that will not answer leaves the picture without words rather
      // than failing the part — but the tap that picked it still gets an echo.
      vodLog.warning('subtitle track failed', fields: {'track': track.id, 'url': track.url});
      if (mounted && _subtitleTrack?.id == track.id) {
        setState(() {
          _subtitleTrack = null;
          _subtitleLines = const [];
        });
        showDsToast(context: context, title: t.vod.subtitleFailed, status: DsStatus.danger);
      }
    }
  }

  /// The line the picture is on. The cursor walks forward with the position, so
  /// only a seek backwards reads the list from its top.
  void _syncSubtitle(Duration position) {
    final lines = _subtitleLines;
    if (lines.isEmpty) {
      if (_subtitleText != null) setState(() => _subtitleText = null);
      return;
    }
    var index = _subtitleCursor.clamp(0, lines.length - 1);
    if (lines[index].start > position) index = 0;
    while (index < lines.length && lines[index].end < position) {
      index++;
    }
    _subtitleCursor = index;
    final line = index < lines.length ? lines[index] : null;
    final shown = line != null && line.start <= position ? line.text : null;
    if (shown != _subtitleText && mounted) setState(() => _subtitleText = shown);
  }

  /// 音频模式: keep the sound, put the picture away.
  Future<void> _toggleAudioOnly() async {
    setState(() => _audioOnly = !_audioOnly);
    final handle = _playableHandle;
    if (handle == null) return;
    await _applyAudioOnly(handle);
  }

  /// Writes the mode to [handle]; a kernel that has none leaves the picture up
  /// rather than failing the part switch it is applied on.
  Future<void> _applyAudioOnly(PlayerHandle handle) async {
    try {
      await handle.setAudioOnly(audioOnly: _audioOnly);
    } on Object {
      // The switch says what was asked; the next handle gets the same try.
    }
  }

  /// The sleep timer's end: the part pauses where it stands, said with the
  /// room's own toast.
  void _onSleepFire() {
    _sleepStopped = true;
    _backgroundPausedHandle = null;
    _routePauseGeneration++;
    _routePausedHandleId = null;
    _routePause = null;
    _routeResumeWhenReady = false;
    _routeAutoplayRequested = false;
    unawaited(_playableHandle?.pause().catchError((Object _) {}) ?? Future<void>.value());
    if (mounted) showDsToast(context: context, title: context.t.player.sleepDone);
  }

  /// Keeps the frame the part is showing in the viewer's screenshot folder, and
  /// says how it went — a capture that fails silently reads as a dead button.
  Future<void> _screenshot() async {
    final handle = _playableHandle;
    if (handle == null) return;
    final file = await capturePlayerFrame(handle, ref.read(appPathsProvider).screenshots, prefix: 'pure_live_vod');
    if (!mounted) return;
    final t = context.t;
    showDsToast(
      context: context,
      title: file == null ? t.player.screenshotFailed : t.player.screenshotSaved(name: file.uri.pathSegments.last),
      status: file == null ? DsStatus.danger : DsStatus.success,
    );
  }

  /// Sends the part's own address to a DLNA receiver. Bilibili's CDN answers
  /// only a request that carries the referer, so the headers travel with it —
  /// a TV that cannot send them surfaces a cast failure, which is the truth.
  Future<void> _cast() async {
    final info = _play;
    if (info == null) return;
    final url = vodCastUrlOf(info);
    if (url == null) return;
    await showCastUriDialog(
      context,
      url: url,
      title: _detail?.title ?? _partOf(_openedIdentity)?.title,
      headers: info.headers,
    );
  }

  Future<void> _setSpeed(double speed) async {
    final handle = _playableHandle;
    if (handle == null) return;
    setState(() => _speed = speed);
    try {
      await handle.setRate(speed);
    } on Object catch (_) {
      // Same as mute.
    }
  }

  /// One step along the station's own rate ladder, the keyboard's way through
  /// it: the choices the panel lists, walked in [direction] from where the
  /// picture stands now.
  Future<void> _stepSpeed(int direction) async {
    if (_playableHandle == null) return;
    const choices = VodSpeedChoice.values;
    final current = choices.indexOf(VodSpeedChoice.nearest(_speed));
    final next = (current + (direction > 0 ? 1 : -1)).clamp(0, choices.length - 1);
    if (choices[next] == choices[current]) return;
    final rate = choices[next].value;
    _showGesture(VodGestureKind.speed, choices[next].label);
    await _setSpeed(rate);
  }

  Future<void> _toggleFullscreen() async {
    final handle = _playableHandle;
    if (handle == null) return;
    await ref.read(roomPresentationProvider.notifier).toggleFullscreen(handle.id);
  }

  /// The window variant of the same verb, the desktop's own: the picture
  /// fills the app window and the window stays a window. It answers to its
  /// own button only — neither fullscreen exits the other as a side effect.
  Future<void> _toggleWindowFullscreen() async {
    final handle = _playableHandle;
    if (handle == null) return;
    await ref.read(roomPresentationProvider.notifier).toggleWindowFullscreen(handle.id);
  }

  Future<void> _togglePip() async {
    final handle = _playableHandle;
    if (handle == null) return;
    final accepted = await ref.read(roomPresentationProvider.notifier).togglePip(handle.id);
    if (accepted || !mounted) return;
    showDsToast(context: context, title: context.t.common.pipUnavailable);
  }

  /// Whether the 小窗 verb may show: the handle has a source to hand over
  /// (a still-opening picture has nothing to float) and no window-owning
  /// mode stands — the picture-in-picture small window already is a small
  /// window.
  bool get _miniWindowReady {
    // The 小窗 overlay belongs to the primary window: its root navigator
    // is the only one registered as the app's, so a secondary's handoff
    // would land its picture on the primary's overlay. Secondary windows
    // keep their own picture instead.
    if (!ref.read(isPrimaryWindowProvider)) return false;
    final handle = _playableHandle;
    return handle != null &&
        handle.source != null &&
        _presentationMode == PresentationMode.normal &&
        !FloatingVideoWindow.isShowing;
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

  /// The dispose-side share of [_enterMiniWindow]: the same handoff, built
  /// from cached fields only, without the pop — the leave is the thing
  /// already happening. The scalars are read before the teardown moves
  /// them; the window's own handle comes from this one's source.
  Future<void> _floatOnExit() async {
    final handle = _handle;
    final source = handle?.source;
    if (handle == null || source == null) return;
    final detail = _detail;
    final identity = _openedIdentity;
    final part = _partOf(identity);
    final route = '/vod/${Uri.encodeComponent(widget.bvid)}';
    final ok = await FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: detail?.title ?? part?.title ?? '',
        resume: handle.position,
        duration: _durationOf(_transport),
        rate: handle.rate,
        muted: handle.muted,
        volume: handle.volume,
        open: (kernel) => kernel.create(
          source: source,
          config: PlayerConfig(name: 'floating-video', playbackRate: handle.rate, muted: handle.muted),
          preferredBackend: _kernelBackendId,
        ),
        onClose: (position, {required reopen, duration = Duration.zero, completed = false}) {
          if (identity != null && part != null && duration.inMilliseconds > 0 && position.inMilliseconds > 0) {
            unawaited(
              _historyNotifier.save(
                bvid: identity.bvid,
                cid: identity.cid,
                seconds: position.inMilliseconds / 1000,
                title: detail?.title ?? part.title,
                cover: detail?.coverUrl,
                uploader: detail?.uploader,
                durationSeconds: duration.inMilliseconds / 1000,
                completed: completed,
              ),
            );
          }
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

  /// Hands the picture to the floating mini window and leaves: the window
  /// opens its own handle on the app-level kernel from this one's source,
  /// seeking where this one stopped, while the page pops back to whatever
  /// the viewer came from.
  Future<void> _enterMiniWindow() async {
    final handle = _playableHandle;
    final source = handle?.source;
    if (handle == null || source == null) return;
    _wake();
    final t = context.t;
    final backend = ref.read(playerKernelBackendProvider).id;
    final detail = _detail;
    final identity = _openedIdentity;
    final part = _partOf(identity);
    final ok = await FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: detail?.title ?? part?.title ?? t.vod.opening,
        resume: handle.position,
        duration: _durationOf(_transport),
        rate: handle.rate,
        muted: handle.muted,
        volume: handle.volume,
        open: (kernel) => kernel.create(
          source: source,
          config: PlayerConfig(name: 'floating-video', playbackRate: handle.rate, muted: handle.muted),
          preferredBackend: backend,
        ),
        onClose: (position, {required reopen, duration = Duration.zero, completed = false}) {
          // The page is gone by then; write the exact part handed over, not
          // whatever selection a later page state might name.
          if (identity != null && part != null && duration.inMilliseconds > 0 && position.inMilliseconds > 0) {
            unawaited(
              _historyNotifier.save(
                bvid: identity.bvid,
                cid: identity.cid,
                seconds: position.inMilliseconds / 1000,
                title: detail?.title ?? part.title,
                cover: detail?.coverUrl,
                uploader: detail?.uploader,
                durationSeconds: duration.inMilliseconds / 1000,
                completed: completed,
              ),
            );
          }
          if (reopen) {
            final root = rootNavigatorKey.currentContext;
            if (root != null && root.mounted) {
              unawaited(root.push('/vod/${Uri.encodeComponent(widget.bvid)}'));
            }
          }
        },
      ),
    );
    if (!ok) {
      // The window took nothing: the shell refused or the handoff was
      // replaced. The pip verb says its own word; this one says the mini
      // window's, instead of a button press that reads as a dead end.
      if (mounted && context.mounted) showDsToast(context: context, title: t.common.miniWindowUnavailable);
      return;
    }
    if (!mounted || _disposed) return;
    // The window now carries the sound: this page goes quiet before it
    // pops, so the two never speak over each other.
    unawaited(silencePlayer(handle));
    if (mounted && context.mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  TrayPlaybackSnapshot? _traySnapshot() {
    // A page sitting under another route is a suspended session: publishing
    // it would let the tray resume sound beneath the page the viewer is on.
    // Uncovered again, the binding republishes on its own.
    if (_routeCovered) return null;
    final handle = _playableHandle;
    if (handle == null) return null;
    final archiveTitle = _detail?.title.trim() ?? '';
    final partTitle = _partOf(_openedIdentity)?.title.trim() ?? '';
    final title = [
      if (archiveTitle.isNotEmpty) archiveTitle,
      if (partTitle.isNotEmpty && partTitle != archiveTitle) partTitle,
    ].join(' · ');
    return TrayPlaybackSnapshot(
      title: title.isEmpty ? widget.bvid : title,
      playing: _transport?.isPlaying ?? false,
      muted: _effectivelyMuted,
      actions: const {
        TrayPlaybackAction.show,
        TrayPlaybackAction.togglePlay,
        TrayPlaybackAction.rewind,
        TrayPlaybackAction.forward,
        TrayPlaybackAction.mute,
        TrayPlaybackAction.screenshot,
        TrayPlaybackAction.previousPart,
        TrayPlaybackAction.nextPart,
        TrayPlaybackAction.close,
      },
      disabled: {
        if (!handle.canCaptureScreenshot) TrayPlaybackAction.screenshot,
        if (!_hasPreviousPart) TrayPlaybackAction.previousPart,
        if (!_hasNextPart) TrayPlaybackAction.nextPart,
      },
    );
  }

  Future<void> _executeTray(TrayPlaybackAction action) async {
    switch (action) {
      case TrayPlaybackAction.show:
        await ref.read(appWindowContextProvider).host.show();
      case TrayPlaybackAction.togglePlay:
        await _togglePlay();
      case TrayPlaybackAction.rewind:
        await _stepSeek(-10);
      case TrayPlaybackAction.forward:
        await _stepSeek(10);
      case TrayPlaybackAction.mute:
        await _setMuted(muted: !_effectivelyMuted);
      case TrayPlaybackAction.screenshot:
        await _screenshot();
      case TrayPlaybackAction.previousPart:
        _openSteppedPart(-1);
      case TrayPlaybackAction.nextPart:
        _openSteppedPart(1);
      case TrayPlaybackAction.close:
        _leave();
      case TrayPlaybackAction.previous:
      case TrayPlaybackAction.next:
      case TrayPlaybackAction.previousEpisode:
      case TrayPlaybackAction.nextEpisode:
      case TrayPlaybackAction.openQueue:
      case TrayPlaybackAction.openGuide:
      case TrayPlaybackAction.openChat:
      case TrayPlaybackAction.startRecording:
      case TrayPlaybackAction.stopRecording:
        return;
    }
  }

  void _leave() {
    if (_openPanel != null) {
      _closePanel();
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
    // A cold deep link can land this page on an empty stack: nothing to
    // pop there, and the room page's own fallback walks to the feed.
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.popular);
    }
  }

  /// The system's back key takes [_leave] — Escape's own way out, held the
  /// way the channel page holds its stage: the open catalogue folds first,
  /// a standing window mode folds into the page next, and only a bare page
  /// is left. The route never pops behind the ladder's back, or a pop of
  /// its own would take the panel and the window mode down with the page.
  void _onSystemBack(bool didPop, Object? result) {
    if (didPop) return;
    _leave();
  }

  /// Passes the archive on: the season page's same shape — the system
  /// sheet where the platform has one, the clipboard where it doesn't. One
  /// action wearing one form across the two pages.
  Future<void> _share() async {
    final detail = _detail;
    if (detail == null) return;
    final part = _partOf(_openedIdentity);
    final suffix = part != null && part.page > 1 ? '?p=${part.page}' : '';
    final link = 'https://www.bilibili.com/video/${detail.bvid}$suffix';
    if (!mounted) return;
    await shareVideoLink(context, detail.title.trim(), link);
  }

  /// Collects the archive, or drops it; the station's 个人 page lists what
  /// this writes.
  Future<void> _toggleFavourite() async {
    final detail = _detail;
    if (detail == null || _savingFavourite) return;
    setState(() => _savingFavourite = true);
    try {
      final added = await ref.read(vodFavouritesProvider.notifier).toggle(VodSavedVideo.ofDetail(detail));
      if (!mounted) return;
      showDsToast(
        context: context,
        title: added ? context.t.vod.saveAdded : context.t.vod.saveRemoved,
        status: DsStatus.success,
      );
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: context.t.vod.saveFailed, status: DsStatus.danger);
    } finally {
      if (mounted) setState(() => _savingFavourite = false);
    }
  }

  /// Flips the viewer's like on the archive on the picture; a refusal puts
  /// the pill back and says so.
  Future<void> _toggleLike() async {
    final detail = _detail;
    final aid = detail?.aid ?? 0;
    if (aid <= 0) return;
    try {
      await ref.read(vodLikeProvider(aid).notifier).toggle();
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: context.t.vod.likeFailed, status: DsStatus.danger);
    }
  }

  /// Flips the viewer's follow of the uploader — the panel file's shared
  /// verb, so the rail card, the strip's chip and the details panel's hero
  /// all guard an un-follow the same way.
  Future<void> _toggleFollowUp() async {
    final detail = _detail;
    if (detail == null) return;
    await toggleUploaderFollow(context, ref, detail: detail);
  }

  ({int cid, double seconds})? _readProgress() => _historyNotifier.resumePoint(widget.bvid);

  /// The length every timeline here reads: the engine's own answer while it
  /// has one, else the archive's metadata. The composite DASH open can
  /// swallow the engine's one-shot duration event (it lands during the audio
  /// attach, before the open flag flips), and a zero reading is the engine
  /// saying nothing — not the archive being endless — so the detail's own
  /// figures stand in wherever the mirror falls short.
  Duration _durationOf(PlayerTransportState? transport) {
    for (final candidate in <Duration?>[transport?.duration, _detail?.duration, _partOf(_openedIdentity)?.duration]) {
      if (candidate != null && candidate.inMilliseconds > 0) return candidate;
    }
    return Duration.zero;
  }

  /// Whether the opened answer is a preview cut: the source said so itself,
  /// or the media it served runs meaningfully shorter than the length the
  /// archive's record names — the station's members-only (or paid) answer,
  /// which stops at the preview's end with no word unless the page gives
  /// it one.
  bool get _inPreview {
    final play = _play;
    if (play == null) return false;
    if (play.isPreview == true) return true;
    final served = play.length;
    if (served == null) return false;
    final whole = _partOf(_openedIdentity)?.duration ?? _detail?.duration;
    if (whole == null) return false;
    return whole - served > const Duration(minutes: 2);
  }

  /// How long the served preview actually runs: the opened file's own
  /// reading — the preview cut the source handed out — else the answer's
  /// declared length. The answer's `timelength` claims the whole archive
  /// even for a preview, so the engine's figure leads whenever it has one.
  Duration? get _previewLength {
    if (!_inPreview) return null;
    final transport = _transport?.duration;
    if (transport != null && transport.inMilliseconds > 0) return transport;
    return _play?.length;
  }

  /// Whether the picture has walked to the preview's end — the moment the
  /// early stop needs its explanation over the bar.
  bool get _previewEnded {
    final length = _previewLength;
    if (length == null) return false;
    final position = _transport?.position ?? Duration.zero;
    return position >= length - const Duration(seconds: 12);
  }

  /// Opens the station's membership page in the system browser: the way out
  /// the preview notice offers, since the full piece is the members' cut
  /// and the app itself has no purchase to run.
  Future<void> _openMembership() async {
    final uri = Uri.parse('https://account.bilibili.com/big');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Saves the part and position at most once every few seconds. The entry is
  /// also the history record the station's 个人 page reads, so it carries the
  /// archive's metadata; the end of an archive marks it finished instead of
  /// clearing it.
  void _saveProgress({bool force = false, bool markDone = false}) {
    // The next part's zero-second checkpoint owns the archive until it opens.
    if (_nextPartCheckpointPending) return;
    final part = _partOf(_openedIdentity);
    final transport = _transport;
    if (part == null || transport == null || _openedGeneration != _openGeneration) return;
    final detail = _detail;
    final total = _durationOf(transport).inMilliseconds;
    final position = transport.position.inMilliseconds;
    if (total <= 0 || position <= 0) return;
    final now = DateTime.now();
    if (!force && now.difference(_lastSave) < const Duration(seconds: 5)) return;
    _lastSave = now;
    unawaited(
      _historyNotifier.save(
        bvid: widget.bvid,
        cid: part.cid,
        seconds: position / 1000,
        title: detail?.title ?? part.title,
        cover: detail?.coverUrl,
        uploader: detail?.uploader,
        durationSeconds: total / 1000,
        completed: markDone || _archiveCompleted,
      ),
    );
    // The station's own history learns of this playback only through the
    // heartbeat, at most one every fifteen seconds (the reference client's
    // cadence), one more on the forced exits. A guest or a refused report
    // stays quiet: the checkpoint above remains the resume source of truth.
    if (force || now.difference(_lastHeartbeat) >= const Duration(seconds: 15)) {
      _lastHeartbeat = now;
      unawaited(
        _vodClient.reportHeartbeat(cid: part.cid, playedTime: position ~/ 1000, aid: detail?.aid, bvid: widget.bvid),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureBottomChrome());
    ref.listen(playbackSettingsProvider.select((settings) => settings.globalMute), (previous, next) {
      if (previous == next) return;
      if (mounted) setState(() => _globalMute = next);
      unawaited(_applyGlobalMute());
    });
    ref.listen(playerProxyProvider, (previous, next) {
      if (previous == next) return;
      final handle = _playableHandle;
      if (handle != null) unawaited(_applyEngineOptions(handle));
    });
    ref.listen(playbackSettingsProvider.select((settings) => settings.hardwareDecoding), (previous, next) {
      if (previous == next) return;
      final handle = _playableHandle;
      if (handle != null) unawaited(_applyEngineOptions(handle));
    });
    ref.listen(playerTuningProvider, (previous, next) {
      if (previous == next) return;
      unawaited(_applyTuning(previous, next));
    });
    // This archive's queue rows announce themselves: a finished part says
    // where it landed, a failed one says so — however the page was left.
    ref.listen(vodDownloadsProvider, (previous, next) {
      final before = {for (final item in previous ?? const <VodDownloadItem>[]) item.id: item.phase};
      for (final item in next) {
        if (item.bvid != widget.bvid || before[item.id] == item.phase) continue;
        if (!mounted) return;
        final t = context.t;
        if (item.phase == VodDownloadPhase.done) {
          showDsToast(
            context: context,
            title: t.player.downloadDone(name: item.fileName),
            status: DsStatus.success,
          );
        } else if (item.phase == VodDownloadPhase.failed) {
          // The reason belongs on the toast: "下载失败" with no cause reads as
          // the app's own confusion, and the row keeps it too. The mapped
          // word is the toast's sentence; the raw line stays on the row's
          // details (the queue stores `'$error'` for a failure the mapping
          // does not know — a whole exception must not read as a sentence).
          showDsToast(
            context: context,
            title: t.settings.downloadStatusFailed,
            description: downloadFailureText(item.error),
            status: DsStatus.danger,
          );
        }
      }
    });
    // Leaving fullscreen or PiP — by any hand, including the system's —
    // puts the keyboard back on the play button, whose node outlives both
    // surfaces.
    ref.listen(roomPresentationProvider, (previous, next) {
      if (previous == null || previous == PresentationMode.normal || next != PresentationMode.normal) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
          _playFocus.requestFocus();
        }
      });
    });
    // The room page's own rule, here too: a phone entering system fullscreen
    // asks the viewer's portrait policy which way it turns. The driver's exit
    // path puts the lock back.
    ref.listen(roomPresentationProvider, (previous, next) {
      if (next != PresentationMode.fullscreen || previous == PresentationMode.fullscreen) return;
      applyFullscreenOrientation(_screenOrientation, aspectRatio: _aspectRatio);
    });
    // The desktop's small window wears the shared chrome alone: it has no bar
    // for a catalogue to hang from and draws none. One left open on the way
    // in is put away there, rather than kept open where nothing shows it and
    // nothing closes it — and where, being open, it would hold the chrome up
    // for good.
    ref.listen(roomPresentationProvider, (previous, next) {
      if (next == PresentationMode.pip && _presentationNotifier.pipOwnsWindow()) _closePanel(restoreFocus: false);
    });
    final presentation = ref.watch(roomPresentationProvider);
    final presentationController = ref.read(roomPresentationProvider.notifier);
    final t = context.t;
    final detail = _detail;
    final colors = DsTheme.colorsOf(context);
    // Only a mode that owns the app's window replaces this page's layout; a
    // phone's picture-in-picture window floats over it.
    final immersive = presentationController.modeOwnsWindow(presentation);
    // The arrows mirror the room page: up and down take the wheel's step (the
    // 画质与音频 setting) toward the volume, left and right skip five seconds.
    // A TV keeps its arrows for focus; the remote drives the volume itself.
    final device = ref.watch(adaptiveDeviceProvider);
    final tv = device.isTv;
    final volumeStep = ref.watch(playbackSettingsProvider.select((settings) => settings.volumeWheelStepPercent)) / 100;
    void nudgeVolume(double delta) {
      _wake();
      _showVolumeHud((_volume + delta).clamp(0.0, 1.0));
      unawaited(_setVolume((_volume + delta).clamp(0.0, 1.0)));
    }

    // An owned fullscreen or PiP window keeps the page's whole keyboard, not
    // just its exit key; transport, volume, rate and figures remain available.
    // The watch lock stands the keyboard down with the gestures — a lock a
    // keyboard could still drive would not be one (the room's rule): only
    // the way out of the page stays.
    final locked = _locked;
    // Every activator wears the room's editing guard: the composer under the
    // picture sits inside this table's subtree, and a bare letter the bindings
    // match would otherwise never reach the field — a matched shortcut marks
    // the key handled. The activator refuses while a text field owns the
    // focus, so the words fall through to the field and the picture's verbs
    // wait their turn.
    final shortcuts = <ShortcutActivator, VoidCallback>{
      // A remote cannot tap the picture to raise the bar, so its transport
      // keys wake the chrome they drive.
      if (!locked)
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.space)): () {
          _wake();
          unawaited(_togglePlay());
        },
      if (!locked)
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.keyF)): () {
          _wake();
          unawaited(_toggleFullscreen());
        },
      // The window variant of the same verb, on the desktop's own chord.
      if (!locked)
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.f11)): () {
          _wake();
          unawaited(_toggleWindowFullscreen());
        },
      const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.escape)): () {
        // Escape's first work is the open catalogue: the fullscreen leaves
        // on the next press, the reading the station's own player keeps.
        if (_openPanel != null) {
          _closePanel();
          return;
        }
        _leave();
      },
      // While the bar is down a TV's arrows and OK have nothing to move
      // through, so they raise it; while it is up they stay with focus.
      if (tv && !locked && !_controlsVisible) ...{
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowUp)): _wake,
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowDown)): _wake,
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowLeft)): _wake,
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowRight)): _wake,
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.select)): _wake,
      },
      if (!tv && !locked)
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowUp)): () => nudgeVolume(volumeStep),
      if (!tv && !locked)
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowDown)): () => nudgeVolume(-volumeStep),
      // A held arrow keeps stepping, and each step in a row is bigger:
      // five seconds, then ten, then twenty, so reaching the middle of an
      // hour is one key rather than a hundred taps.
      if (!tv && !locked)
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowLeft)): () {
          _wake();
          _keySeek(-1);
        },
      if (!tv && !locked)
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowRight)): () {
          _wake();
          _keySeek(1);
        },
      if (!tv && !locked)
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.comma)): () {
          _wake();
          unawaited(_stepSpeed(-1));
        },
      if (!tv && !locked)
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.period)): () {
          _wake();
          unawaited(_stepSpeed(1));
        },
      if (!tv && !locked)
        const NotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.keyM)): () {
          _wake();
          unawaited(_setMuted(muted: !_effectivelyMuted));
        },
      // The cheat sheet's own key: the sheet and this table read the same
      // vod table, so every row the sheet shows is a key above — and the
      // key that opened it closes it again.
      if (!tv)
        for (final activator in vodShortcutsHelpActivators())
          NotWhileEditingActivator(activator): () => unawaited(
            showVodShortcuts(context, tv: tv, windowFullscreen: _desktop),
          ),
    };
    Widget page;
    if (immersive) {
      // The window fullscreen keeps the window's own strip: a dark caption
      // band above the picture — the drag band, the way back and the
      // minimize / maximize / close, the room's window-fullscreen caption
      // carried over. A shape that owns the window must still offer the
      // window's buttons, and the small window wears the shared chrome's
      // own instead.
      final presentationNow = ref.watch(roomPresentationProvider);
      final caption =
          presentationNow == PresentationMode.windowFullscreen &&
              !(presentationNow == PresentationMode.pip && _presentationNotifier.pipOwnsWindow())
          ? _windowFullscreenCaption(context, t)
          : null;
      page = PlayerBarTier(
        tv: tv,
        child: Scaffold(
          backgroundColor: colors.canvas,
          // The season page's immersive body wears the same guard: the
          // notch and the gesture strip keep the return pill and the lock
          // column clear of the display's edges.
          body: SafeArea(
            bottom: false,
            child: CallbackShortcuts(
              bindings: shortcuts,
              child: Focus(
                autofocus: true,
                child: caption == null
                    ? _playerSurface(context, immersive: true)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          caption,
                          Expanded(child: _playerSurface(context, immersive: true)),
                        ],
                      ),
              ),
            ),
          ),
        ),
      );
    } else {
      page = PlayerBarTier(
        tv: tv,
        child: CallbackShortcuts(
          bindings: shortcuts,
          child: Scaffold(
            backgroundColor: colors.canvas,
            // The page's own header bar, the room theater bar carried over:
            // the identity, the follow pill, the rail's switch and — where
            // the app draws its own caption — the window's buttons ride in
            // it, so no second strip sits above the page.
            appBar: _vodAppBar(context, detail, t),
            body: SafeArea(
              bottom: false,
              child: _loading && detail == null
                  ? const _VideoSkeleton()
                  : _error != null && detail == null
                  ? VodStatePane(
                      child: DsEmptyState(
                        icon: const DsIcon(DsIcons.cloudOff),
                        title: Text(t.common.loadFailed),
                        description: Text(_error!),
                        actions: [DsButton(onPressed: () => unawaited(_load()), child: Text(t.vod.retry))],
                      ),
                    )
                  : _body(context, detail, t),
            ),
          ),
        ),
      );
    }
    // A pointer press anywhere on the page puts the pointer at the wheel.
    return TrayPlaybackBinding(
      sessionId: 'vod-video:${widget.bvid}',
      module: AppModule.vod,
      snapshot: (_) => _traySnapshot(),
      execute: _executeTray,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: _onSystemBack,
        child: Listener(onPointerDown: (_) => _keysDrive(false), child: page),
      ),
    );
  }

  Widget _body(BuildContext context, VodDetail? detail, Translations t) {
    if (detail == null) return const SizedBox.shrink();
    // 排版与直播间同一台机器，按窗口的形状判定（与平台无关）：矮窗（高
    // <480）横屏沉浸——满铺画面加覆盖条，页面内容退场，分P与画质都在
    // 条上的；窄窗（宽 <600）竖屏沉浸——画面满宽贴顶；宽窗（≥840）舞台
    // 加可拖拽、可收起的侧栏。
    final playbackLayout = PlaybackLayout.fromFacts(
      facts: AdaptiveLayoutScope.of(context),
      device: ref.watch(adaptiveDeviceProvider),
      mediaAspectRatio: _aspectRatio,
    );
    if (playbackLayout.landscapeImmersive) {
      return _playerSurface(context, immersive: false, fills: true);
    }
    final compact = playbackLayout.windowClass == PlaybackWindowClass.compact;
    final player = _playerSurface(context, immersive: false, flush: compact);
    final window = _relatedWindow;
    final silent = _play?.silent ?? _silent;
    // What the answer landed with but the picture cannot say alone: the
    // refused open, the silent rendition, the members' cut. Each stands
    // between the composer and the verbs, said once.
    final alerts = <Widget>[
      if (_error != null)
        VodRetryAlert(
          title: t.vod.openFailed,
          description: _error!,
          // An archive that answered with no part has nothing a retry
          // asks again for: the button stands down rather than reading
          // as a broken page.
          onRetry: _part == null ? null : _retryOpen,
        ),
      if (silent) DsAlert(status: DsStatus.warning, title: Text(t.vod.silentNotice)),
      // The members' (or paid) cut says its own name where the answer
      // landed: the picture will stop at the preview's end, and the page
      // says why before it does.
      if (_inPreview) VodPreviewAlert(length: _previewLength),
    ];
    // The rail's cut of the same list reads in a 280–520px column, where
    // the page-width cover of 148 would leave the words sixty points of
    // room. Flat rows ride the page's ground: a bordered card per line
    // would stutter the rail into a stack of plaques.
    Widget relatedList({required bool compact}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s6,
      children: [
        for (final video in window)
          Padding(
            // The rail rows keep the rail's own margin: hover and card read
            // as inset islands, not bands touching the window's sides — and
            // the rows' edge is the section's one left edge.
            padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12),
            child: VodVideoRow(
              video: video,
              compact: compact,
              flat: compact,
              onOpen: () => unawaited(context.push('/vod/${video.bvid ?? video.id}')),
            ),
          ),
      ],
    );

    // Related reads as one section: its header, then the rows. The 换一换
    // action rides the header where the width allows — the pair width the
    // page's own columns keep, not the toolbar's — and drops under it on a
    // genuinely narrow one; in the rail it always rides the header, the
    // column's width being its own.
    Widget related({required bool compact, List<Widget> headerTrailing = const []}) {
      if (window.isEmpty) {
        // The ask never landed: a word and a way back instead of a section
        // that quietly does not exist (the comments' own failure row says
        // the same).
        return _relatedFailed
            ? Padding(
                padding: const EdgeInsets.only(top: DsSpace.s8),
                child: VodRetryAlert(
                  title: t.vod.relatedFailed,
                  description: t.common.networkFailed,
                  onRetry: () => unawaited(_loadRelated(ref.read(vodClientProvider))),
                ),
              )
            : const SizedBox.shrink();
      }
      final change = _relatedPool.length > 20
          ? DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.refreshCw, size: 14),
              onPressed: _relatedBusy ? null : () => unawaited(_changeRelated()),
              child: Text(t.vod.changeRelated),
            )
          : null;
      return LayoutBuilder(
        builder: (context, constraints) {
          final inline = compact || constraints.maxWidth >= kPlaybackCompactBreakpoint;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              // One left edge for the whole rail: the header, the rows and
              // the maker's section above all start at the same inset, not
              // at three different ones.
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12),
                child: SectionHeader(
                  title: t.vod.related,
                  trailing: inline ? [?change, ...headerTrailing] : headerTrailing,
                ),
              ),
              if (!inline && change != null) Align(alignment: AlignmentDirectional.centerEnd, child: change),
              relatedList(compact: compact),
            ],
          );
        },
      );
    }

    // The parts shelf sits in the rail beside the picture on a wide window —
    // the episode strip the reference's own video page draws — and back under
    // the picture on a narrow one, where no rail exists. Related reads under
    // it there, one column: choose the next part first, then wander off.
    final parts = detail.parts.length > 1
        ? _PartsSection(
            parts: detail.parts,
            current: _part,
            onOpen: (part) => unawaited(_openPart(part, resume: _resumeFor(part))),
            dense: true,
          )
        : null;
    final danmakuRail = _danmakuRailSection(context, t);
    // The rail reads as the official site's own: the page's ground carries
    // the sections, each catalogue a quiet gray card of its own, the maker's
    // identity bare between them. No outer sheet and no inset lines — the
    // cards' own fills do the separating, and the rail's way out of the page
    // lives in the header bar's switch, the room's chat-toggle seat.
    final hasDanmaku = danmakuRail != null;
    final hasParts = parts != null;
    final hasRelated = window.isNotEmpty || _relatedFailed;
    final railSections = <Widget>[
      // The maker opens the rail: the identity and the follow pill, where
      // the viewer deciding what to watch next reads the name first.
      ?_railUploaderSection(context, detail, t),
      if (hasDanmaku) _danmakuRailSection(context, t)!,
      if (hasParts)
        _PartsSection(
          parts: detail.parts,
          current: _part,
          onOpen: (part) => unawaited(_openPart(part, resume: _resumeFor(part))),
          dense: true,
        ),
      if (hasRelated) related(compact: true),
    ];
    final rail = railSections.isEmpty
        ? null
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: DsSpace.s12, children: railSections);
    final railTitle = hasParts ? t.vod.parts : t.vod.related;
    final pageSize = MediaQuery.sizeOf(context);
    final localLayout = PlaybackLayout.fromFacts(
      facts: AdaptiveLayoutScope.of(context),
      device: ref.watch(adaptiveDeviceProvider),
      containerSize: pageSize,
      mediaAspectRatio: _aspectRatio,
    );
    final wide = localLayout.containerClass == PlaybackWindowClass.wide;
    // The name and its figures live in the header bar (the room identity
    // bar's seat); the column opens on the picture, its composer riding the
    // picture's bottom edge, and the maker, the verbs and the details close
    // it.
    final danmakuBar = _danmakuBar(context, t);
    final description = _descriptionSheet(context, detail, t);
    final comments = detail.aid > 0 ? _CommentsSection(aid: detail.aid) : null;
    // The picture and its composer read as one group — the composer rides
    // the picture's edge, not the column's block rhythm.
    Widget playerGroup({required EdgeInsetsGeometry composerPadding}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        player,
        Padding(padding: composerPadding, child: danmakuBar),
      ],
    );
    // Everything the picture's group leaves below it, in the column's own
    // block rhythm. The maker's row rides here only where no rail carries
    // it — on a wide window with the rail out, the rail's opening section
    // is the maker's place. A narrow window shows one section at a time
    // under its tab bar, not the stacked everything.
    Widget lowerColumn({required bool narrowParts, required bool showIdentity}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s20,
      children: [
        ...alerts,
        _playMeta(context, detail, t, showIdentity: showIdentity),
        ?description,
        if (narrowParts)
          _narrowSections(
            context,
            detail,
            t,
            // The tab bar names this floor: the section keeps its sort and
            // its floors, and does not say 评论 a second time.
            commentsSection: detail.aid > 0 ? _CommentsSection(aid: detail.aid, showHeader: false) : null,
            partsSection: parts != null
                ? _PartsSection(
                    parts: detail.parts,
                    current: _part,
                    onOpen: (part) => unawaited(_openPart(part, resume: _resumeFor(part))),
                  )
                : null,
            relatedSection: related(compact: true),
          )
        else ...[
          ?comments,
          // Related closes the wide column only where no rail is already
          // carrying it — the same list in two places is the page
          // answering itself twice. Folded, the column takes the shelf
          // back.
          if (rail == null || !_railOpen) related(compact: false),
        ],
      ],
    );
    if (!wide) {
      if (compact) {
        // The gutter is the shell's own inset, the season page's measure —
        // the window's raw width would count a sidebar this page not own.
        final gutter = EdgeInsets.symmetric(horizontal: PageLayoutScope.insetOf(context));
        return SingleChildScrollView(
          // One reading position across the window-class crossings: each
          // breakpoint branch is its own scrollable, and a class flip is
          // an unmount — the key carries the offset over.
          key: const PageStorageKey('vod-video-body'),
          padding: EdgeInsets.only(bottom: DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s20,
            children: [
              playerGroup(composerPadding: gutter),
              Padding(padding: gutter, child: lowerColumn(narrowParts: true, showIdentity: true)),
            ],
          ),
        );
      }
      final inset = PageLayoutScope.insetOf(context);
      return SingleChildScrollView(
        key: const PageStorageKey('vod-video-body'),
        padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s20,
          children: [
            playerGroup(composerPadding: EdgeInsets.zero),
            lowerColumn(narrowParts: true, showIdentity: true),
          ],
        ),
      );
    }
    final railMax = (pageSize.width - kVodRailStageFloor).clamp(kVodRailMin, kVodRailMax);
    final railWidth = _railWidth.clamp(kVodRailMin, railMax);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            children: [
              SingleChildScrollView(
                key: const PageStorageKey('vod-video-body'),
                padding: EdgeInsets.fromLTRB(
                  DsSpace.s24,
                  DsSpace.s12,
                  DsSpace.s24,
                  DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Center(
                  // The season page's own cap: a stage wider than this
                  // pushes a 16:9 picture past the window's height, and an
                  // ultrawide column reads as a banner, not a page.
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: kPlaybackColumnMaxWidth),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: DsSpace.s20,
                      children: [
                        playerGroup(composerPadding: EdgeInsets.zero),
                        lowerColumn(
                          // The rail carries the maker's section while it
                          // stands; folded, the column takes the row back.
                          narrowParts: false,
                          showIdentity: rail == null || !_railOpen,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (rail != null && _railOpen) ...[
          ChatSplitter(
            width: railWidth,
            minWidth: kVodRailMin,
            maxWidth: railMax,
            onResize: (value) => setState(() => _railWidth = value),
            onResizeEnd: (value) => setState(() => _railWidth = value),
            onReset: () => setState(() => _railWidth = kVodRailDefault),
            label: railTitle,
          ),
          SizedBox(
            width: railWidth,
            child: SingleChildScrollView(
              // The storage key is the channel the offset rides across
              // the rail's unmount — the collapse key tears the whole
              // rail down, and a bare scrollable starts back at zero
              // on re-attach (the season rail's own measure).
              key: const PageStorageKey('vod-video-rail'),
              padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s12, DsSpace.s12, 0),
              child: Padding(
                padding: EdgeInsets.only(bottom: DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
                child: rail,
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// The picture and its controls — read as a video, not as a stream.
  ///
  /// The bars follow the pointer: moving it over the picture brings them back,
  /// and a tap on a touch screen toggles them, while a playing part lets them
  /// settle away again. The gestures are the ones a video is watched with, the
  /// room's arrangement carried over where it already agrees with them: a
  /// horizontal drag anywhere on the picture scrubs, a vertical drag takes the
  /// volume on the right half and the screen's brightness on the left (where
  /// the display will take it), a double tap on either side steps ten seconds
  /// and on the middle plays or pauses, and a hold runs the part faster until
  /// the finger lifts. Each one answers with a chip naming the figure it moved.
  /// Under the picture the seek line says what has been watched, what the
  /// engine already holds and where the station marked a moment, and the
  /// pointer's bubble says where the picture would go. The rendition, the part
  /// list, the speed and the subtitles hang their catalogues from the bar as
  /// glass panels, the way the live room's strip does. [immersive] adds the way
  /// out and the title over the picture, since the page's own headline is gone
  /// there. The desktop's small window is the one owned mode that wears none
  /// of the strip and the bar: the shared small window's chrome stands over
  /// the same picture, under the same gestures.
  Widget _playerSurface(BuildContext context, {required bool immersive, bool fills = false, bool flush = false}) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final handle = _handle;
    final transport = _transport;
    final playing = transport?.isPlaying ?? false;
    _syncScreenWake(playing && ref.watch(keepScreenOnProvider));
    final detail = _detail;
    final playback = ref.watch(playbackSettingsProvider);
    final danmakuStyle = ref.watch(danmakuStyleProvider);
    final danmakuFps = ref.watch(danmakuEffectiveFpsProvider);
    // Locked, nothing rides the picture: the unlock pill on the right edge
    // is the whole chrome, the room's own rule.
    final showBar = !_locked && (_controlsVisible || !playing);
    // The desktop's small window wears the shared chrome alone: no strip, no
    // bar, no action column and no catalogue — the way back, the close, the
    // transport, the danmaku, the sound and the pin — the picture keeping its
    // gestures. A phone's picture-in-picture window is the system's and
    // floats over the page, which keeps every bit of its own chrome.
    final smallWindow =
        immersive &&
        ref.watch(roomPresentationProvider) == PresentationMode.pip &&
        _presentationNotifier.pipOwnsWindow();
    // The page's own chrome over the picture: the strip, the bar, the
    // picture's action column and the catalogues that hang from the bar.
    final barUp = showBar && !smallWindow;
    // The small window's foot is built here, in the page's own build, and
    // handed to the chrome below: the chrome is sized by the window and so is
    // built in the layout pass, where no provider is read. It is what the
    // page's bar says around its seek line — the download under way, the
    // part's one-time offers — over that line, the season page's own rule.
    final smallWindowFoot = smallWindow
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s4,
            children: [
              ?_downloadPill(t, theme),
              _vodSeekLayer(),
              for (final notice in _vodNotices(t)) Align(alignment: AlignmentDirectional.centerEnd, child: notice),
            ],
          )
        : null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(immersive || fills || flush ? 0 : theme.radii.overlay),
      child: ColoredBox(
        color: colors.overlay,
        child: _PictureBox(
          immersive: immersive || fills,
          child: MouseRegion(
            onHover: (_) => _wake(),
            onExit: (_) => _autoHide.schedule(),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (handle != null)
                  MediaPlayerView(
                    key: _playerKey,
                    handle: handle,
                    fit: playback.fit.boxFit,
                    backgroundColor: colors.overlay,
                  )
                else
                  const ColoredBox(color: OnVideoColors.ground),
                // The part's danmaku, on a clock the player's binding keeps
                // equal to the picture's; hidden while the layer is switched
                // off. The sky feeds itself — mount, re-mount and every new
                // track each land on a live engine (see [_VodDanmakuSky]) —
                // and the source stream rides along, a recovery swap's clear
                // answered by the feed that follows it.
                if (handle != null && playback.danmakuVisible)
                  Positioned.fill(
                    child: _VodDanmakuSky(
                      config: playerBarrageConfig(
                        danmakuStyle,
                        danmakuFps,
                        family: resolvedFontFamily(danmakuStyle.fontFamily),
                      ),
                      controller: _barrage,
                      items: _danmakuTimeline,
                      resync: handle.sourceChanges,
                      positionOf: () => _transport?.position ?? Duration.zero,
                    ),
                  ),
                // 音频模式 covers the frame rather than replacing the surface:
                // the part keeps playing, and the episode's name says what is
                // still running behind the card.
                if (_audioOnly && handle != null)
                  Positioned.fill(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: DsSpace.s8,
                        children: [
                          const DsIcon(DsIcons.headphones, size: 32, color: OnVideoColors.inkSubtle),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: Text(
                              _partOf(_openedIdentity)?.title ?? _detail?.title ?? '',
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.title.copyWith(color: OnVideoColors.foreground),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // What the last gesture on the picture did, in the corner it
                // happened in.
                // The figure rides the picture's middle, the room's own
                // place for it: the side edges belong to the bars' buttons.
                if (_volumeHud case final value?)
                  Positioned.fill(
                    child: Center(child: PlayerVolumeHud(value: value)),
                  ),
                if (_gestureKind case final kind?)
                  Positioned.fill(
                    child: VodGestureTip(kind: kind, value: _gestureValue ?? '', note: _gestureNote),
                  ),
                // The subtitle the part is on, above the bar and under the
                // flying danmaku: the words the station sent, not the ones the
                // viewers typed. It is content rather than chrome, so it keeps
                // standing while the bar settles away and on a TV too.
                if (_subtitleText case final words?)
                  Positioned.fill(
                    child: VodSubtitleLayer(text: words, bottomInset: showBar ? _subtitleInset : 0),
                  ),
                // The picture's own vocabulary, measured against this surface
                // and answered by the methods below.
                VodPictureGestures(
                  enabled: _playableHandle != null && !_locked,
                  onTap: _toggleControls,
                  onDoubleTap: _doubleTapAt,
                  onScrub: _scrubBy,
                  onScrubEnd: _endScrub,
                  onAdjustStart: _beginPictureDrag,
                  onAdjust: _dragPictureBy,
                  onHold: _speedHold,
                  onWheel: _wheelVolume,
                  child: const SizedBox.expand(),
                ),
                if (_opening)
                  Positioned.fill(
                    child: PlayerStageScene(
                      title: t.vod.opening,
                      busy: true,
                      dim: PlayerStageDim.cover,
                      coverArt: detail?.coverUrl?.toString() ?? '',
                    ),
                  )
                else if (transport?.isBuffering ?? false)
                  Positioned.fill(child: PlayerStageScene(title: t.room.buffering, busy: true)),
                if ((fills || immersive) && !smallWindow && _error != null)
                  Positioned.fill(
                    child: PlayerStageScene(
                      title: t.vod.openFailed,
                      reason: _error,
                      dim: PlayerStageDim.heavy,
                      autofocusFirstAction: true,
                      actions: [
                        if (_part != null) PlayerStageAction(label: t.common.retry, onPressed: _retryOpen),
                        PlayerStageAction(label: t.common.back, onPressed: _leave),
                      ],
                    ),
                  )
                else if ((fills || immersive) && !smallWindow && (_play?.silent ?? _silent))
                  Positioned.fill(
                    child: Align(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(horizontal: DsSpace.s16, vertical: showBar ? 88 : DsSpace.s16),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: DsAlert(status: DsStatus.warning, title: Text(t.vod.silentNotice)),
                        ),
                      ),
                    ),
                  ),
                // A catalogue standing, one tap anywhere else puts it away:
                // the scrim rides UNDER the bar's own layer, so the picker
                // beside the open one answers on the first click — a scrim
                // above the bar once swallowed every bar click, and
                // switching the speed for the quality cost two.
                if (barUp && _openPanel != null)
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _closePanel,
                      child: const SizedBox.expand(),
                    ),
                  ),
                // The strip stays mounted through its hide: the layer sinks
                // and fades in place (the visibility layer), so chrome
                // leaving the picture reads as chrome, not as a frame
                // dropped — the vanish-and-replay cycle was the flicker's
                // other half. Immersive rides the same layer: the strip —
                // the way back included — hides with the chrome and the wake
                // brings it all back, the live room's top band's own rule.
                if (!smallWindow)
                  PositionedDirectional(
                    top: 0,
                    start: 0,
                    end: 0,
                    child: PlayerOverlayVisibility(
                      visible: barUp,
                      slideFrom: const Offset(0, -0.08),
                      child: _vodTopStrip(t, detail, immersive: immersive, fills: fills),
                    ),
                  ),
                // The picture's right edge is the room column's shape: the
                // frame's copy floats at the middle of the edge, the lock
                // under it — the live room's own capture-and-lock cluster.
                // Locked, the unlock pill is the only thing drawn, whatever
                // the page does next; the download lives in the more
                // container now. The small window draws none of the column,
                // the room's own rule for its compact window — but a locked
                // picture is never left without its unlock.
                if (barUp || _locked)
                  PlayerEdgeActions(
                    locked: _locked,
                    onToggleLock: _toggleLock,
                    onScreenshot: (_playableHandle?.canCaptureScreenshot ?? false)
                        ? () {
                            _wake();
                            unawaited(_screenshot());
                          }
                        : null,
                  ),
                if (!smallWindow)
                  PositionedDirectional(
                    bottom: 0,
                    start: 0,
                    end: 0,
                    // The bar stays mounted through its hide, sinking and
                    // fading in place — and the pointer resting on it holds
                    // the hide timer cancelled, hover after hover: the outer
                    // hover kept re-arming what this region's edge event had
                    // cancelled once, and the bar folded under a hand that
                    // had stopped moving (the flicker's engine). The small
                    // window draws none of this column: its chrome carries
                    // the download's pill and the part's offers over its own
                    // seek line.
                    child: PlayerOverlayVisibility(
                      visible: showBar,
                      slideFrom: const Offset(0, 0.08),
                      child: MouseRegion(
                        onEnter: (_) => _autoHide.cancel(),
                        onHover: (_) => _autoHide.cancel(),
                        onExit: (_) => _autoHide.schedule(),
                        child: Column(
                          key: _bottomChromeKey,
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // The part's download under way, over the bar's
                            // foot: it says its own percent, and the press
                            // pauses it.
                            if (_downloadPill(t, theme) case final pill?)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(end: DsSpace.s12, bottom: DsSpace.s4),
                                child: pill,
                              ),
                            // The part's own one-time offers, over its foot:
                            // the position the player jumped back to, the
                            // countdown before the next part, the opening and
                            // the ending the viewer can step over. They are not
                            // watching verbs, so they stand outside the bar.
                            for (final notice in _vodNotices(t))
                              Padding(
                                padding: const EdgeInsetsDirectional.only(end: DsSpace.s12, bottom: DsSpace.s4),
                                child: Align(alignment: AlignmentDirectional.centerEnd, child: notice),
                              ),
                            _vodControlBar(context, partsOnBar: immersive || fills),
                          ],
                        ),
                      ),
                    ),
                  ),
                // The bar away, the picture keeps one line at its bottom
                // edge: how far it played, and the strip that brings the bar
                // back under the pointer. Locked, the line stands down too —
                // nothing reads as chrome but the unlock pill — and the small
                // window draws none: the pointer over its picture, or a tap
                // on it, is what brings its chrome back.
                if (!smallWindow && !showBar && playing && handle != null && !_locked)
                  PositionedDirectional(
                    bottom: 0,
                    start: 0,
                    end: 0,
                    child: PlayerIdleProgress(
                      position: transport?.position,
                      duration: _durationOf(transport),
                      onWake: _wake,
                    ),
                  ),
                // The small window's chrome, one surface now: the drag band
                // along its top edge and the shared chrome over the whole
                // picture, assembled by the shared kit — verbs, transport,
                // name and pin included. A failure that outlives recovery
                // keeps the chrome up, so the picture still says why.
                if (smallWindow)
                  PlayerSmallWindowSurface(
                    visible: !_locked && (_controlsVisible || !playing || _error != null),
                    playing: playing,
                    title: _partOf(_openedIdentity)?.title ?? _detail?.title ?? '',
                    onRestore: () {
                      _wake();
                      unawaited(_togglePip());
                    },
                    onClose: () {
                      _wake();
                      unawaited(_playableHandle?.pause().catchError((Object _) {}));
                      final close = ref.read(roomLeaveProvider);
                      if (close != null) {
                        unawaited(close());
                        return;
                      }
                      // The page's own window cannot close itself: the part
                      // stops and the small window hands the page back.
                      _leave();
                    },
                    onWake: _wake,
                    // The top bar is opaque: hand its drags to the window
                    // move the picture already starts, so grabbing the title
                    // moves the window too.
                    onDragStart: () {
                      final window = ref.read(windowsPipWindowProvider);
                      if (window != null) unawaited(window.startDragging());
                    },
                    onTogglePlay: _playableHandle == null
                        ? null
                        : () {
                            _wake();
                            unawaited(_togglePlay());
                          },
                    muted: _effectivelyMuted,
                    onToggleMute: _playableHandle == null
                        ? null
                        : () {
                            _wake();
                            unawaited(_setMuted(muted: !_effectivelyMuted));
                          },
                    volume: _volume,
                    onVolume: _playableHandle == null
                        ? null
                        : (value) {
                            _wake();
                            unawaited(_setVolume(value));
                          },
                    onUnmute: () {
                      _wake();
                      unawaited(_setMuted(muted: false));
                    },
                    danmakuOn: playback.danmakuVisible,
                    onToggleDanmaku: _playableHandle == null
                        ? null
                        : () {
                            _wake();
                            unawaited(
                              ref
                                  .read(playbackSettingsProvider.notifier)
                                  .setDanmakuVisible(value: !playback.danmakuVisible),
                            );
                          },
                    progress: smallWindowFoot,
                    pinned: playback.windowsPipAlwaysOnTop,
                    onTogglePin: () {
                      final next = !ref.read(playbackSettingsProvider).windowsPipAlwaysOnTop;
                      unawaited(ref.read(playbackSettingsProvider.notifier).setWindowsPipAlwaysOnTop(value: next));
                      unawaited(
                        ref.read(desktopWindowHostProvider).setAlwaysOnTop(value: next).catchError((Object _) {}),
                      );
                    },
                  ),
                // The catalogue floats over the bar and its pill, so a menu
                // never hides behind the download status — each one hung on
                // the picker that raised it, the card reading as that
                // button's own menu. Click-only now: the hover pipeline
                // opened a card under a resting cursor, and the click that
                // meant to press the picker closed it again.
                if (barUp)
                  if (_openPanel case final panel?)
                    Positioned.fill(
                      child: PlayerPanelHost(
                        anchorKey: _panelAnchors[panel]!,
                        barKey: _barAnchor,
                        width: _panelWidth(panel),
                        hugTrigger: true,
                        child: _vodPanel(t, panel),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The part's download under way, as a pill standing at the end of the line
  /// it rides: over the page bar's foot, and over the seek line in the small
  /// window. A task running or queued says its own percent, and the press
  /// pauses it; nothing else draws a pill.
  Widget? _downloadPill(Translations t, DsThemeData theme) {
    if (_partDownload() case final download?
        when download.phase == VodDownloadPhase.running || download.phase == VodDownloadPhase.queued) {
      return Align(
        alignment: AlignmentDirectional.centerEnd,
        child: PlayerGlassPill(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s4, DsSpace.s4, DsSpace.s4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s8,
              children: [
                const DsSpinner(style: DsSpinnerStyle(size: 14)),
                Flexible(
                  child: Text(
                    switch (download.progress) {
                      final progress? => t.settings.downloadPercent(percent: '${(progress * 100).round()}'),
                      null => t.settings.downloadPercentUnknown,
                    },
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: OnVideoColors.foreground),
                  ),
                ),
                PlayerBarButton(
                  iconAsset: 'assets/icons/pause.svg',
                  label: t.player.downloadPause,
                  size: 28,
                  iconSize: 16,
                  onPressed: () => unawaited(ref.read(vodDownloadsProvider.notifier).pause(download.id)),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return null;
  }

  /// Whether this archive is on the viewer's shelf. The action row under the
  /// player and the immersive strip's button both read it here, so the two can
  /// never disagree about what is bookmarked.
  bool savedOf(String bvid) => ref.watch(vodFavouritesProvider).any((video) => video.bvid == bvid);

  /// The strip's follow verb, the room's own glyph language: a muted
  /// heart-plus invites the first follow, a solid red heart names a followed
  /// uploader. Null where there is nothing to act on — a guest, an archive
  /// that names no uploader, a verdict the first read never answered (the
  /// info block's own chip carries that retry; the strip repeats nothing).
  Widget? get _stripFollow {
    final detail = _detail;
    final mid = detail?.uploaderMid ?? 0;
    if (!ref.watch(vodWriteReadyProvider) || mid <= 0) return null;
    final state = ref.watch(vodFollowUpProvider(mid));
    final followed = state.followed;
    if (followed == null) return null;
    final t = context.t;
    return PlayerBarButton(
      icon: followed ? DsIcons.heart : DsIcons.heartPlus,
      label: followed ? t.vod.followedUp : t.vod.followUp,
      selected: followed,
      selectedColor: OnVideoColors.signal,
      selectedFill: followed,
      onPressed: state.loading
          ? null
          : () {
              _wake();
              unawaited(_toggleFollowUp());
            },
    );
  }

  /// The part's own one-time offers, in the order the viewer meets them: the
  /// position the page jumped back to, the opening it is still inside, the
  /// ending it has reached, and the countdown to the next part. Each names the
  /// verb it takes; none of them stays once taken.
  List<Widget> _vodNotices(Translations t) {
    final transport = _transport;
    final position = transport == null ? 0.0 : transport.position.inMilliseconds / 1000;
    final total = _durationOf(transport).inMilliseconds / 1000;
    final head = _headSeconds;
    final tail = _tailSeconds;
    return [
      // The preview's own last word: the stop is the members' wall, not
      // the archive's end.
      if (_previewEnded)
        VodPictureNotice(
          icon: DsIcons.crown,
          text: t.vod.previewEnded,
          actionLabel: t.vod.previewOpenMember,
          onAction: _openMembership,
        ),
      if (_resumedAt case final seconds?)
        VodPictureNotice(
          icon: DsIcons.history,
          text: t.vod.resumedAt(time: vodDurationText(Duration(seconds: seconds.round()))),
          actionLabel: t.player.playFromStart,
          onAction: () => unawaited(_playFromStart()),
        ),
      if (head != null && head > 0 && position < head)
        VodPictureNotice(
          icon: DsIcons.skipForward,
          text: t.vod.headRemaining(time: vodDurationText(Duration(seconds: (head - position).round()))),
          actionLabel: t.vod.skipHead,
          onAction: () => unawaited(_seekTo(head)),
        ),
      if (tail != null && tail > 0 && total > 0 && position >= tail && !_finished)
        VodPictureNotice(
          icon: DsIcons.skipForward,
          text: t.vod.inTail,
          actionLabel: t.vod.skipTail,
          onAction: () => unawaited(_handleFinished()),
        ),
      if (_countdown > 0)
        VodPictureNotice(
          icon: DsIcons.listVideo,
          text: t.vod.nextPartIn(seconds: _countdown),
          actionLabel: t.common.cancel,
          onAction: _cancelCountdown,
        ),
    ];
  }

  /// The window fullscreen's own caption, the room's band carried over: a
  /// dark drag strip above the picture — the way back and the window's
  /// minimize / maximize / close — so a shape that owns the window still
  /// offers the window's buttons where the app's own chrome stands down.
  Widget _windowFullscreenCaption(BuildContext context, Translations t) {
    const ink = OnVideoColors.foreground;
    return ColoredBox(
      color: OnVideoColors.ground,
      child: SizedBox(
        height: 40,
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
              const Expanded(child: SizedBox.expand()),
              const WindowCaptionControls(height: 40, ink: ink),
              const SizedBox(width: DsSpace.s4),
            ],
          ),
        ),
      ),
    );
  }

  /// The strip over the picture's top edge: what plays naming itself in one
  /// capsule at the left, the verbs that act on the picture in one cluster
  /// at the right — the shared strip every replay page draws. The way back
  /// rides the strip only where nothing else carries it: the page's header
  /// bar owns it inline ([fills] marks the one inline shape with no header —
  /// the landscape fill), and the window-fullscreen caption band owns it on
  /// the owned shapes. The page's own header bar now carries the identity
  /// and the rail's switch (the room theater bar's seats), so the strip is
  /// the picture's own again: its verbs and, on the fullscreen shape, the
  /// archive's bookmark. Same rule as the live room's strip. The desktop's
  /// small window is the one owned mode that wears none of this: the shared
  /// chrome is its way back, its name and its close.
  Widget _vodTopStrip(Translations t, VodDetail? detail, {required bool immersive, bool fills = false}) {
    final presentation = ref.watch(roomPresentationProvider);
    final pipAvailable = _playableHandle != null && ref.read(roomPresentationProvider.notifier).pipAvailable();
    return PlayerTitleStrip(
      title: _partOf(_openedIdentity)?.title ?? detail?.title ?? '',
      immersive: immersive,
      showBack: immersive ? presentation != PresentationMode.windowFullscreen : fills,
      presentation: presentation,
      // The fullscreen shapes carry the maker's identity capsule — the room
      // immersive capsule's own seat — where the plain name would stand.
      identity: immersive ? _vodImmersiveCapsule(t, detail) : null,
      // The caption answers like the live room's: a tap opens the details
      // panel — the video's own facts and the maker's card in one sheet.
      onTitleTap: detail == null ? null : () => unawaited(showVodDetails(context, detail)),
      onBack: () {
        _wake();
        // A cold deep link leaves nothing to pop; the feed is the way
        // out (the room page's own fallback).
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          context.go(RouteNames.popular);
        }
      },
      onExit: () {
        _wake();
        _leave();
      },
      verbs: (context, {required compact}) {
        // No handle, no verbs: pills would only promise what cannot run
        // yet.
        if (_playableHandle == null) return const <Widget>[];
        // The cluster holds every verb that acts on the picture, in one
        // order on every video page: the uploader's follow first, then
        // where the picture goes — the cast, the small window, the app's
        // own corner — and the more door last. The frame's copy keeps the
        // picture's right edge with the lock, the room's own place; the
        // lock keeps it there. Folded, the picture verbs move under the
        // more door, so a narrow strip loses none of them.
        return [
          ?_stripFollow,
          if (_play != null && vodCastUrlOf(_play!) != null)
            PlayerBarButton(
              icon: DsIcons.cast,
              label: t.player.cast,
              onPressed: () {
                _wake();
                unawaited(_cast());
              },
            ),
          // The small window follows: where the picture goes comes before
          // what is done to it. A picture already in its small window
          // carries no second way into it.
          if (pipAvailable && presentation != PresentationMode.pip)
            PlayerBarButton(
              icon: DsIcons.pictureInPicture,
              label: t.player.pipOn,
              onPressed: () {
                _wake();
                unawaited(_togglePip());
              },
            ),
          // The mini window rides the cluster as the third destination —
          // keep the picture, send it to a TV, shrink it to a corner of
          // the app. Settings-governed: off, the cluster carries no chip
          // at all.
          if (_miniWindowReady && ref.watch(playbackSettingsProvider.select((settings) => settings.floatWindow)))
            PlayerBarButton(
              icon: DsIcons.appWindow,
              label: t.common.miniWindow,
              onPressed: () {
                _wake();
                unawaited(_enterMiniWindow());
              },
            ),
          PlayerBarButton(
            icon: DsIcons.ellipsis,
            label: t.common.more,
            onPressed: () {
              _wake();
              unawaited(
                showPlayerMoreContainer(
                  context,
                  content: (context, {required labeled}) => _vodMoreContent(t, compactPictureActions: compact),
                ),
              );
            },
          ),
        ];
      },
      // One pill slot, one tenant: the fullscreen picture carries the page's
      // own bookmark (the action row under the player is page chrome, and an
      // immersive surface has none of it — an action that vanished with the
      // chrome is one the viewer has to leave fullscreen to reach; one verb,
      // so a button rather than a menu of one row). The rail's switch lives
      // in the header bar now, the room's chat-toggle seat.
      trailing: immersive
          ? detail == null
                ? null
                : PlayerGlassPill(
                    child: PlayerBarButton(
                      icon: DsIcons.heart,
                      label: savedOf(detail.bvid) ? t.vod.savedVideo : t.vod.saveVideo,
                      selected: savedOf(detail.bvid),
                      onPressed: () => unawaited(_toggleFavourite()),
                    ),
                  )
          : null,
    );
  }

  /// The fullscreen identity capsule — the live room's immersive capsule
  /// carried to the replay: the archive's title over the maker and the date
  /// in one glass pill, the follow verb and the details door riding it. The
  /// window fullscreen's caption above owns the way back; the system
  /// fullscreen keeps the exit pill leading. Null while no archive stands,
  /// the plain name keeping its seat.
  Widget? _vodImmersiveCapsule(Translations t, VodDetail? detail) {
    final archive = detail;
    if (archive == null) return null;
    final theme = DsTheme.of(context);
    final title = archive.title.trim();
    if (title.isEmpty) return null;
    final uploader = (archive.uploader ?? '').trim();
    final where = [
      uploader,
      if (archive.publishedAt case final uploaded?) vodDateText(uploaded),
    ].where((part) => part.isNotEmpty).join(' · ');
    final mid = archive.uploaderMid ?? 0;
    final writable = ref.watch(vodWriteReadyProvider);
    final followState = writable && mid > 0 ? ref.watch(vodFollowUpProvider(mid)) : null;
    final followed = followState?.followed;
    final loading = followState?.loading ?? false;
    final followedNow = followed == true;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: PlayerGlassPill(
        // A moderate corner, not the capsule: the room capsule's own radius —
        // the pill's full arc used to cut its first and last words.
        radius: 10,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s3, DsSpace.s4, DsSpace.s3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s6,
            children: [
              // The identity half is a label, not a door: the details sheet
              // has its own seat at the pill's end.
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s4, vertical: DsSpace.s3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s6,
                    children: [
                      DsAvatar(
                        initials: avatarInitials(uploader.isEmpty ? title : uploader),
                        image: archive.uploaderAvatar == null || archive.uploaderAvatar!.isEmpty
                            ? null
                            : cachedImage(archive.uploaderAvatar!, policy: ImageCachePolicies.avatar),
                        size: DsSize.sm,
                        semanticLabel: uploader.isEmpty ? null : uploader,
                      ),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.bodyStrong.copyWith(color: OnVideoColors.foreground),
                            ),
                            if (where.isNotEmpty)
                              Text(
                                where,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.caption.copyWith(color: OnVideoColors.inkSubtle),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // The follow verb rides the capsule — the room's own language:
              // a faint white wash and the heart-plus for the invitation,
              // glass and a hairline once kept.
              if (followState != null)
                DsTooltip(
                  message: followedNow ? t.vod.followedUp : t.vod.followUp,
                  excludeFromSemantics: true,
                  child: DsPressable(
                    semanticLabel: followedNow ? t.vod.followedUp : t.vod.followUp,
                    onPressed: loading
                        ? null
                        : () {
                            _wake();
                            unawaited(
                              followed == null
                                  ? ref.read(vodFollowUpProvider(mid).notifier).reload()
                                  : _toggleFollowUp(),
                            );
                          },
                    builder: (context, states, _) {
                      final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                      const ink = OnVideoColors.foreground;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s4),
                        decoration: BoxDecoration(
                          color: followedNow
                              ? OnVideoColors.inkHover
                              : OnVideoColors.foreground.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(DsRadii.pill),
                          border: Border.all(
                            color: lit
                                ? OnVideoColors.foreground.withValues(alpha: 0.6)
                                : followedNow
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
                              followedNow ? DsIcons.heart : DsIcons.heartPlus,
                              size: theme.sizes.iconXs,
                              color: ink,
                            ),
                            Text(
                              followedNow ? t.vod.followedUp : t.vod.followUp,
                              style: theme.typography.caption.copyWith(color: ink, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              // The facts' door: one press opens the details sheet outright —
              // the viewer asked for the video, not for a second layer.
              DsTooltip(
                message: t.vod.detailsTitle,
                excludeFromSemantics: true,
                child: DsPressable(
                  semanticLabel: t.vod.detailsTitle,
                  onPressed: () {
                    _wake();
                    unawaited(showVodDetails(context, archive));
                  },
                  builder: (context, states, _) {
                    final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                    return Container(
                      width: theme.sizes.sm,
                      height: theme.sizes.sm,
                      alignment: Alignment.center,
                      decoration: DsBoxDecoration(
                        color: lit ? OnVideoColors.inkHover : null,
                        borderRadius: theme.radii.controlCorners(null, theme.sizes.sm),
                      ),
                      child: const DsIcon(DsIcons.info, size: 14, color: OnVideoColors.inkSubtle),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The more container's content, the room's own shape: what the panel
  /// does as round tiles over lists of settings. The bar keeps the verbs that
  /// live on it — the danmaku pair, the renditions, the pace, the words, the
  /// parts — so the container carries what has no bar: the part's download,
  /// the sound without the picture, the stream's numbers, the picture's
  /// shape, the timer that ends a long video, and the viewer's own skip
  /// points. The StatefulBuilder is the panel's own redraw, so a switch never
  /// waits for the page's rebuild to look flipped.
  Widget _vodMoreContent(Translations t, {bool compactPictureActions = false}) {
    final handle = _playableHandle;
    return StatefulBuilder(
      builder: (context, setPanel) {
        final pipAvailable = handle != null && ref.read(roomPresentationProvider.notifier).pipAvailable();
        final pictureActions = <Widget>[
          if (handle?.canCaptureScreenshot ?? false)
            PlayerMoreRow(
              label: t.player.screenshot,
              leading: DsIcons.camera,
              value: null,
              onTap: () {
                _wake();
                Navigator.of(context).pop();
                unawaited(_screenshot());
              },
            ),
          // The DASH-heavy answers have no castable URL; the row reads as a
          // dead button there — gate it exactly like the bar's cast icon.
          if (_play != null && vodCastUrlOf(_play!) != null)
            PlayerMoreRow(
              label: t.player.cast,
              leading: DsIcons.cast,
              value: null,
              onTap: () {
                _wake();
                Navigator.of(context).pop();
                unawaited(_cast());
              },
            ),
          if (pipAvailable && ref.read(roomPresentationProvider) != PresentationMode.pip)
            PlayerMoreRow(
              label: t.player.pipOn,
              leading: DsIcons.pictureInPicture,
              value: null,
              onTap: () {
                _wake();
                Navigator.of(context).pop();
                unawaited(_togglePip());
              },
            ),
          if (_miniWindowReady && ref.read(playbackSettingsProvider).floatWindow)
            PlayerMoreRow(
              label: t.common.miniWindow,
              leading: DsIcons.appWindow,
              value: null,
              onTap: () {
                _wake();
                Navigator.of(context).pop();
                unawaited(_enterMiniWindow());
              },
            ),
        ];
        final download = _partDownloadOnce();
        final fit = ref.read(playbackSettingsProvider).fit;
        final skip = ref.read(vodPlaybackSettingsProvider).skipHeadTail;
        final sleepMinutes = ref.read(sleepTimerProvider).minutes;
        // The picks run on a panel of their own, once this container is gone,
        // so they hold the notifiers.
        final playback = ref.read(playbackSettingsProvider.notifier);
        final sleep = ref.read(sleepTimerProvider.notifier);
        // Only a transfer still in motion pins the tile: a failed, paused or
        // done record must not read as a dead button — the queue answers a
        // re-ask (duplicate for a healthy record, a fresh run for the rest),
        // the way the pill over the bar already gates itself.
        final downloadActive =
            download != null &&
            (download.phase == VodDownloadPhase.running || download.phase == VodDownloadPhase.queued);
        // The catalogues a folded bar dropped: the rows its ladder sent away
        // wait here in the menu's own voice — the switches and lists the wide
        // bar carries as buttons. The gear has no bar button to hang its
        // quick card from on a folded bar, so its row opens the full danmaku
        // settings instead.
        final danmakuVisible = ref.read(playbackSettingsProvider).danmakuVisible;
        final qualities = _play?.qualities ?? const <VodQuality>[];
        final qualityLabel = _openedLabel ?? t.player.quality;
        final speedLabel = VodSpeedChoice.nearest(_speed).label;
        final subtitleLabel = vodSubtitleTrackLabel(_subtitleTrack, t.vod.subtitles);
        final hasSubtitles = _extra.subtitles.isNotEmpty;
        final hasParts = (_detail?.parts.length ?? 0) > 1;
        final parts = _detail?.parts ?? const <VodPart>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s12,
          children: [
            if (_barCataloguesFolded)
              DsListSection(
                children: [
                  PlayerMoreRow(
                    label: danmakuVisible ? t.common.danmakuOff : t.common.danmakuOn,
                    leading: DsIcons.messageSquare,
                    value: null,
                    onTap: () {
                      unawaited(ref.read(playbackSettingsProvider.notifier).setDanmakuVisible(value: !danmakuVisible));
                      setPanel(() {});
                    },
                    trailing: DsSwitch(
                      value: danmakuVisible,
                      semanticLabel: t.common.danmakuOn,
                      onChanged: (value) {
                        unawaited(ref.read(playbackSettingsProvider.notifier).setDanmakuVisible(value: value));
                        setPanel(() {});
                      },
                    ),
                  ),
                  if (_danmakuLines.isNotEmpty)
                    PlayerMoreRow(
                      label: t.room.danmakuListTitle,
                      leading: DsIcons.listVideo,
                      value: null,
                      // A track can run to thousands of comments; the menu's
                      // list carries the head of the file — where a lookup
                      // starts — and stops at two hundred rows.
                      onTap: () => unawaited(
                        showPlayerChoicePanel(
                          context,
                          title: t.room.danmakuListTitle,
                          options: [
                            for (final line in _danmakuLines.take(200))
                              PlayerChoiceOption(
                                label: '${playerDanmakuClock(line.at)} ${line.text}',
                                selected: false,
                                onPick: () => unawaited(_seekTo(line.at.inMilliseconds / 1000)),
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (qualities.isNotEmpty)
                    PlayerMoreRow(
                      label: t.player.quality,
                      leading: DsIcons.gauge,
                      value: qualityLabel,
                      onTap: () => unawaited(
                        showPlayerChoicePanel(
                          context,
                          title: t.player.quality,
                          options: [
                            for (final quality in qualities)
                              PlayerChoiceOption(
                                label: quality.label,
                                selected: quality.qn == _openedQn,
                                onPick: () => _pickQuality(quality),
                              ),
                          ],
                        ),
                      ),
                    ),
                  PlayerMoreRow(
                    label: t.player.speed,
                    leading: DsIcons.timer,
                    value: speedLabel,
                    onTap: handle == null
                        ? null
                        : () => unawaited(
                            showPlayerChoicePanel(
                              context,
                              title: t.player.speed,
                              options: [
                                for (final choice in VodSpeedChoice.values)
                                  PlayerChoiceOption(
                                    label: choice.label,
                                    selected: choice.value == _speed,
                                    onPick: () => unawaited(_setSpeed(choice.value)),
                                  ),
                              ],
                            ),
                          ),
                  ),
                  if (hasSubtitles)
                    PlayerMoreRow(
                      label: t.vod.subtitles,
                      leading: DsIcons.captions,
                      value: subtitleLabel,
                      onTap: () => unawaited(
                        showPlayerChoicePanel(
                          context,
                          title: t.vod.subtitles,
                          options: [
                            PlayerChoiceOption(
                              label: t.vod.subtitleOff,
                              selected: _subtitleTrack == null,
                              onPick: () => unawaited(_selectSubtitle(null)),
                            ),
                            for (final track in _extra.subtitles)
                              PlayerChoiceOption(
                                label: vodSubtitleTrackLabel(track, t.vod.subtitles),
                                detail: track.auto ? t.vod.subtitleAuto : null,
                                selected: _subtitleTrack?.id == track.id,
                                onPick: () => unawaited(_selectSubtitle(track)),
                              ),
                          ],
                        ),
                      ),
                    ),
                  PlayerMoreRow(
                    label: t.settings.navDanmaku,
                    leading: DsIcons.settings,
                    value: null,
                    onTap: () {
                      Navigator.of(context).pop();
                      openSettingsSectionStandalone(context, ref, SettingsSection.danmaku);
                    },
                  ),
                  if (hasParts)
                    PlayerMoreRow(
                      label: t.vod.parts,
                      leading: DsIcons.listVideo,
                      value: null,
                      onTap: () => unawaited(
                        showPlayerChoicePanel(
                          context,
                          title: t.vod.parts,
                          options: [
                            for (final candidate in parts)
                              PlayerChoiceOption(
                                label: 'P${candidate.page} ${candidate.title}',
                                selected: candidate.cid == _part?.cid,
                                onPick: () => unawaited(_openPart(candidate, resume: _resumeFor(candidate))),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            if (compactPictureActions && pictureActions.isNotEmpty) DsListSection(children: pictureActions),
            PlayerMoreTiles(
              tiles: [
                if (_detail != null)
                  PlayerMoreTile(
                    color: PlayerMoreHues.download,
                    icon: DsIcons.download,
                    // A download under way says its own percent under the
                    // circle, and stands still — the pill over the bar
                    // pauses it.
                    label: switch (download) {
                      final task?
                          when task.phase == VodDownloadPhase.running || task.phase == VodDownloadPhase.queued =>
                        task.progress == null
                            ? t.settings.downloadPercentUnknown
                            : t.settings.downloadPercent(percent: '${(task.progress! * 100).round()}'),
                      _ => t.player.download,
                    },
                    onTap: downloadActive
                        ? null
                        : () {
                            Navigator.of(context).pop();
                            unawaited(_startDownload());
                          },
                  ),
                PlayerMoreTile(
                  color: PlayerMoreHues.audio,
                  icon: DsIcons.headphones,
                  label: _audioOnly ? t.player.restoreVideo : t.player.audioOnlyMode,
                  lit: _audioOnly,
                  onTap: handle == null
                      ? null
                      : () {
                          unawaited(_toggleAudioOnly());
                          setPanel(() {});
                        },
                ),
              ],
            ),
            DsListSection(
              children: [
                PlayerMoreRow(
                  label: t.settings.fit,
                  leading: DsIcons.scaling,
                  value: fitLabels(t)[fit.index],
                  onTap: () => unawaited(
                    showPlayerChoicePanel(
                      context,
                      title: t.settings.fit,
                      options: [
                        for (final option in PlaybackFit.values)
                          PlayerChoiceOption(
                            label: fitLabels(t)[option.index],
                            selected: option == fit,
                            onPick: () => unawaited(playback.setFit(option)),
                          ),
                      ],
                    ),
                  ),
                ),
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
              ],
            ),
            // Bilibili marks an opening and an ending for its own cinema titles
            // and says nothing at all for a posted archive, so the points here
            // are the viewer's: set them where the part stands now, and the
            // player steps over them from then on.
            playerMoreSectionLabel(context, t.vod.skipHeadTail),
            DsListSection(
              children: [
                PlayerMoreRow(
                  label: t.vod.autoSkipHeadTail,
                  leading: DsIcons.skipForward,
                  value: null,
                  onTap: () {
                    unawaited(ref.read(vodPlaybackSettingsProvider.notifier).setSkipHeadTail(value: !skip));
                    setPanel(() {});
                  },
                  trailing: DsSwitch(
                    value: skip,
                    semanticLabel: t.vod.autoSkipHeadTail,
                    onChanged: (value) {
                      unawaited(ref.read(vodPlaybackSettingsProvider.notifier).setSkipHeadTail(value: value));
                      setPanel(() {});
                    },
                  ),
                ),
                PlayerMoreRow(
                  label: t.vod.setHeadHere,
                  leading: DsIcons.skipBack,
                  value: null,
                  onTap: handle == null
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          unawaited(_setHeadHere());
                        },
                ),
                PlayerMoreRow(
                  label: t.vod.setTailHere,
                  leading: DsIcons.skipForward,
                  value: null,
                  onTap: handle == null
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          unawaited(_setTailHere());
                        },
                ),
                PlayerMoreRow(
                  label: t.vod.clearSkipPoints,
                  leading: DsIcons.x,
                  value: null,
                  onTap: _headSeconds == null && _tailSeconds == null
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          unawaited(_clearSkipPoints());
                        },
                ),
              ],
            ),
            const SizedBox(height: DsSpace.s12),
          ],
        );
      },
    );
  }

  /// Hands the current part to the app-wide download queue.
  ///
  /// The queue resolves its own muxed address when the task's turn comes —
  /// a signed one would be stale by then — and the 下载管理 page (the
  /// station's sidebar, or Settings → 视频) takes over from there.
  Future<void> _startDownload() async {
    final t = context.t;
    final part = _part;
    final detail = _detail;
    if (part == null || detail == null) return;
    final result = await ref
        .read(vodDownloadsProvider.notifier)
        .download(
          bvid: widget.bvid,
          cid: part.cid,
          title: detail.title,
          part: part.title,
          index: part.page,
          parts: detail.parts.length,
          qn: ref.read(vodDownloadQualityProvider).qn,
          cover: detail.coverUrl?.toString() ?? '',
        );
    if (!mounted) return;
    switch (result.outcome) {
      case VodDownloadEnqueue.queued:
        showDsToast(context: context, title: t.settings.downloadQueuedNotice, status: DsStatus.success);
      case VodDownloadEnqueue.duplicate:
        showDsToast(context: context, title: t.player.downloadDuplicate);
      case VodDownloadEnqueue.failed:
        showDsToast(
          context: context,
          title: t.settings.downloadStatusFailed,
          description: downloadFailureText(result.error),
          status: DsStatus.danger,
        );
    }
  }

  /// The bar under the picture, in the two layers every player's bar wears:
  /// the seek line, then the control line. The line reads left to right — the
  /// part's steps around play (a serial is walked both ways: the part before,
  /// play, the part after), the sound, the danmaku's switch — a transport
  /// verb, it rides with the sound at every width — and at the end the two
  /// ways out of the box, the picture's bottom-right corner at every width.
  /// The catalogues — the comments as a list, the gear, the rendition, the
  /// speed, the station's words and, where the page runs nothing under the
  /// picture, the parts — ride the transport's line while the width carries
  /// them. A line that cannot gives them **no row of their own**: three
  /// stacked strips under a small window read as a control panel bolted onto
  /// a video, so the folded catalogues go to the strip's ⋮ menu instead (the
  /// menu reads the same verdict, `_barCataloguesFolded`), and the bar keeps
  /// its seek line and one line under it. Where the page does run under the
  /// picture, the shelf that jumps to any part lives there, or in the rail
  /// beside it. What acts on the picture (capture, cast, the small window)
  /// and the errands live on the strip above and its ⋮ menu.
  Widget _vodControlBar(BuildContext context, {required bool partsOnBar}) {
    final t = context.t;
    final handle = _playableHandle;
    final playing = _transport?.isPlaying ?? false;
    final qualities = _play?.qualities ?? const <VodQuality>[];
    final presentation = ref.watch(roomPresentationProvider);
    final danmakuVisible = ref.watch(playbackSettingsProvider).danmakuVisible;
    final previous = _hasPreviousPart;
    final next = _hasNextPart;
    final hasList = _danmakuEntries.isNotEmpty;
    final hasSubtitles = _extra.subtitles.isNotEmpty;
    // The parts catalogue stands on the bar only where the picture has no
    // page under it to keep the shelf.
    final hasParts = partsOnBar && ((_detail?.parts.length ?? 0) > 1);
    final qualityLabel = _openedLabel ?? t.player.quality;
    final speedLabel = VodSpeedChoice.nearest(_speed).label;
    final subtitleLabel = vodSubtitleTrackLabel(_subtitleTrack, t.vod.subtitles);
    // Built here, in the page's own build, and only placed by the layout
    // below: it is the one piece of the bar that reads a provider.
    final seekLayer = _vodSeekLayer();
    return PlayerControlBar(
      key: _barAnchor,
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
      onFocusChange: _onControlsFocus,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final barWidth = constraints.maxWidth;
          final tvBar = PlayerBarTier.tvOf(context);
          final gap = tvBar ? DsSpace.s8 : DsSpace.s4;
          final control = PlayerBarTier.controlFootprint(context);
          final pip = presentation == PresentationMode.pip;
          // The bar's own width is the ladder's ruler, the one every surface
          // reads — the shared volume ladder.
          final volumeWidth = playerBarVolumeWidth(barWidth);
          // The catalogues' extents, with their words and with the glyph
          // alone — measured by the control that draws them, so the line's
          // count and the drawing cannot drift (the siblings' shared
          // reading). The line is read off the bar's own width: the words go
          // first, then the line gives way to the one above.
          double picker(String label, {required bool words}) =>
              PlayerBarChoice.extentOf(context, label, compact: !words);
          final line = playerBarLine(
            barWidth: barWidth,
            gap: gap,
            fixed: [
              if (previous) control,
              control,
              if (next) control,
              control,
              ?volumeWidth,
              if (_desktop && !pip) control,
              if (!pip) control,
            ],
            worded: [
              if (hasList) control,
              control,
              if (qualities.isNotEmpty) picker(qualityLabel, words: true),
              picker(speedLabel, words: true),
              if (hasSubtitles || _extra.needsLoginForSubtitles) picker(subtitleLabel, words: true),
              if (hasParts) picker(t.vod.parts, words: true),
            ],
            glyphs: [
              if (hasList) control,
              control,
              if (qualities.isNotEmpty) picker(qualityLabel, words: false),
              picker(speedLabel, words: false),
              if (hasSubtitles || _extra.needsLoginForSubtitles) picker(subtitleLabel, words: false),
              if (hasParts) picker(t.vod.parts, words: false),
            ],
          );
          // The narrow verdict the menu reads too: the catalogues the bar
          // drops are the rows it carries.
          _barCataloguesFolded = !line.inline;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s4,
            children: [
              // The bar's first layer: the clocks at the line's ends at every
              // width, the archive's own seek line between them.
              seekLayer,
              // One line at every width: a narrow bar drops its catalogues
              // whole (to the ⋮ menu) instead of folding them to a second
              // strip — two stacked control rows read as a control panel,
              // not a video.
              PlayerBarRows(
                foldWidth: 0,
                gap: gap,
                start: Row(
                  spacing: gap,
                  children: [
                    // The steps between parts lead, the way every serial's bar
                    // carries them: the part before, play, the part after —
                    // where the thumb starts, at every width. The shelf under
                    // the picture (or the rail beside it) keeps the jump to
                    // any part.
                    if (previous)
                      PlayerBarButton(
                        icon: DsIcons.skipBack,
                        label: t.vod.previousPart,
                        onPressed: () {
                          _wake();
                          _openSteppedPart(-1);
                        },
                      ),
                    PlayerBarButton(
                      icon: playing ? DsIcons.pause : DsIcons.play,
                      label: playing ? t.player.pause : t.player.play,
                      focusNode: _playFocus,
                      onPressed: handle == null
                          ? null
                          : () {
                              _wake();
                              unawaited(_togglePlay());
                            },
                    ),
                    if (next)
                      PlayerBarButton(
                        icon: DsIcons.skipForward,
                        label: t.vod.nextPart,
                        onPressed: () {
                          _wake();
                          _openSteppedPart(1);
                        },
                      ),
                    // Mute stays one thumb away at every width; the slider
                    // beside it waits for a bar that can pay for it.
                    PlayerBarButton(
                      icon: _effectivelyMuted ? DsIcons.volumeX : DsIcons.volume2,
                      label: _effectivelyMuted ? t.player.unmute : t.player.mute,
                      onPressed: handle == null
                          ? null
                          : () {
                              _wake();
                              unawaited(_setMuted(muted: !_effectivelyMuted));
                            },
                    ),
                    if (volumeWidth case final width?)
                      SizedBox(
                        width: width,
                        child: DsSlider(
                          value: _effectivelyMuted ? 0 : _volume,
                          // The live bar's white: the track and the fill the
                          // room slider wears, so the sound reads as one
                          // app's control on every surface.
                          style: const DsSliderStyle(
                            height: 24,
                            trackHeight: 4,
                            trackColor: OnVideoColors.track,
                            fillColor: OnVideoColors.foreground,
                            thumbColor: OnVideoColors.foreground,
                            thumbSize: 12,
                          ),
                          onChanged: handle == null
                              ? null
                              : (value) {
                                  _wake();
                                  unawaited(_setVolume(value));
                                },
                          semanticLabel: t.player.volume,
                        ),
                      ),
                  ],
                ),
                // The catalogues on the transport's line while the width
                // carries them; a narrower bar drops the row whole — its
                // catalogues wait in the ⋮ menu — rather than stacking a
                // second strip under the seek line.
                middle: _barCataloguesFolded
                    ? null
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          spacing: gap,
                          children: [
                            // The danmaku's own group leads the catalogues,
                            // the official bar's order: the switch, the list
                            // against the clock and the gear stand together
                            // — the verb a viewer flips mid-watch never
                            // leaves its settings. The gear's quick sliders
                            // stay beside the picture; the full settings wait
                            // behind the advanced row, never a jump out of
                            // the player.
                            PlayerBarButton(
                              iconAsset: danmakuVisible
                                  ? 'assets/icons/danmaku-on.svg'
                                  : 'assets/icons/danmaku-off.svg',
                              label: danmakuVisible ? t.common.danmakuOff : t.common.danmakuOn,
                              onPressed: handle == null
                                  ? null
                                  : () {
                                      _wake();
                                      unawaited(
                                        ref
                                            .read(playbackSettingsProvider.notifier)
                                            .setDanmakuVisible(value: !danmakuVisible),
                                      );
                                    },
                            ),
                            if (hasList)
                              PlayerBarButton(
                                key: _panelAnchors[_VodPanel.danmakuList],
                                focusNode: _panelFocus[_VodPanel.danmakuList],
                                iconAsset: 'assets/icons/danmaku.svg',
                                label: t.room.danmakuListTitle,
                                selected: _openPanel == _VodPanel.danmakuList,
                                onPressed: handle == null
                                    ? null
                                    : () {
                                        _wake();
                                        if (_openPanel == _VodPanel.danmakuList) {
                                          _closePanel();
                                        } else {
                                          _showPanel(_VodPanel.danmakuList);
                                        }
                                      },
                              ),
                            PlayerBarButton(
                              key: _panelAnchors[_VodPanel.danmaku],
                              focusNode: _panelFocus[_VodPanel.danmaku],
                              iconAsset: 'assets/icons/danmaku-settings.svg',
                              label: t.settings.navDanmaku,
                              selected: _openPanel == _VodPanel.danmaku,
                              onPressed: handle == null
                                  ? null
                                  : () {
                                      _wake();
                                      if (_openPanel == _VodPanel.danmaku) {
                                        _closePanel();
                                      } else {
                                        _showPanel(_VodPanel.danmaku);
                                      }
                                    },
                            ),
                            // The bar's three other catalogues: the rendition,
                            // the pace and the station's words — the
                            // high-frequency reads a viewer tunes without
                            // opening a menu. The parts live under the picture
                            // in the page's own layout, and in the immersive
                            // shell, where no page runs beneath the picture,
                            // the more menu keeps the one entry (the card
                            // hangs off the bar).
                            if (qualities.isNotEmpty)
                              _vodPickerButton(
                                panel: _VodPanel.quality,
                                icon: DsIcons.gauge,
                                label: qualityLabel,
                                semanticLabel: t.player.quality,
                                compact: !line.words,
                              ),
                            _vodPickerButton(
                              panel: _VodPanel.speed,
                              icon: DsIcons.timer,
                              label: speedLabel,
                              semanticLabel: t.player.speed,
                              compact: !line.words,
                              enabled: _playableHandle != null,
                            ),
                            // The station's words for this part. Guests keep
                            // the door so the panel can explain the login
                            // requirement.
                            if (hasSubtitles || _extra.needsLoginForSubtitles)
                              _vodPickerButton(
                                panel: _VodPanel.subtitle,
                                icon: DsIcons.captions,
                                label: subtitleLabel,
                                semanticLabel: t.vod.subtitles,
                                compact: !line.words,
                              ),
                            // The parts catalogue, the bar's own: where the
                            // page runs nothing under the picture it is the
                            // only way to a part that is not a step away.
                            if (hasParts)
                              _vodPickerButton(
                                panel: _VodPanel.parts,
                                icon: DsIcons.listVideo,
                                label: t.vod.parts,
                                semanticLabel: t.vod.parts,
                                compact: !line.words,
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
                    // goes.
                    if (_desktop && !pip)
                      PlayerBarButton(
                        icon: presentation == PresentationMode.windowFullscreen
                            ? DsIcons.squareShrinkUpLeftDownRight
                            : DsIcons.squareExpandUpRightDownLeft,
                        label: presentation == PresentationMode.windowFullscreen
                            ? t.player.windowFullscreenOff
                            : t.player.windowFullscreenOn,
                        selected: presentation == PresentationMode.windowFullscreen,
                        onPressed: handle == null
                            ? null
                            : () {
                                _wake();
                                unawaited(_toggleWindowFullscreen());
                              },
                      ),
                    if (!pip)
                      PlayerBarButton(
                        icon: presentation == PresentationMode.fullscreen ? DsIcons.minimize : DsIcons.maximize,
                        label: presentation == PresentationMode.fullscreen
                            ? t.player.fullscreenOff
                            : t.player.fullscreen,
                        selected: presentation == PresentationMode.fullscreen,
                        onPressed: handle == null
                            ? null
                            : () {
                                _wake();
                                unawaited(_toggleFullscreen());
                              },
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// The seek line: the bar's first layer, and the small window's. The shared
  /// layer's clocks stand at the line's two ends at every width, and between
  /// them rides the archive's own line — the one that says three things a
  /// slider cannot: what has been watched, what the engine already holds and
  /// where the station marked a moment, and under the pointer where the
  /// picture would go. Both surfaces draw it from here, so a drag speaks the
  /// same two callbacks wherever it starts.
  Widget _vodSeekLayer() {
    final t = context.t;
    final transport = _transport;
    final duration = _durationOf(transport);
    final position = _dragSeconds != null
        ? Duration(milliseconds: (_dragSeconds! * 1000).round())
        : transport?.position ?? Duration.zero;
    return PlayerSeekLayer.replay(
      position: position,
      duration: duration,
      buffered: transport?.buffer.ranges ?? const [],
      seekBar: VodSeekBar(
        position: position,
        duration: duration,
        semanticLabel: t.player.progress,
        buffered: transport?.buffer.ranges ?? const [],
        chapters: _extra.chapters,
        preview: _extra.preview,
        coverUrl: _detail?.coverUrl,
        showPreview: ref.watch(vodPlaybackSettingsProvider).seekPreview,
        onScrub: (seconds) => setState(() => _dragSeconds = seconds),
        onSeek: (seconds) {
          setState(() => _dragSeconds = null);
          unawaited(_seekTo(seconds));
        },
      ),
    );
  }

  /// One picker on the bar: the shared choice control — the glyph, the
  /// choice in force, the chevron — with this page's click wiring and focus
  /// restore around it (the hongguo and huya bars' control, one picker
  /// language across the players). Click-only: a press opens the card,
  /// presses it closed, or switches to the picker pressed beside it.
  Widget _vodPickerButton({
    required _VodPanel panel,
    required DsIconData icon,
    required String label,
    required String semanticLabel,
    required bool compact,
    bool enabled = true,
  }) {
    final open = _openPanel == panel;
    return PlayerBarChoice(
      anchorKey: _panelAnchors[panel]!,
      // The word the control draws is the choice in force; the name a
      // reader hears leads it.
      label: semanticLabel,
      value: label,
      icon: icon,
      selected: open,
      compact: compact,
      focusNode: _panelFocus[panel],
      onPressed: enabled
          ? () {
              _wake();
              if (_openPanel == panel) {
                _closePanel();
              } else {
                _showPanel(panel);
              }
            }
          : null,
    );
  }

  /// The width each catalogue asks for; the anchored host centres the card
  /// on its picker with this measure.
  static double _panelWidth(_VodPanel panel) => switch (panel) {
    _VodPanel.quality => 200,
    _VodPanel.parts => 260,
    _VodPanel.speed => 180,
    _VodPanel.subtitle => 240,
    _VodPanel.danmaku => 280,
    _VodPanel.danmakuList => 300,
  };

  /// Reopens the playing part at [quality], keeping the viewer's own clock —
  /// the quality panel's pick and the folded bar's ⋮ menu row share the one
  /// verb, so the two doors cannot drift.
  void _pickQuality(VodQuality quality) {
    final current = _partOf(_openedIdentity);
    if (current == null) return;
    final resume = _transport?.position.inMilliseconds;
    unawaited(
      _openPart(
        current,
        qn: quality.qn,
        resume: resume == null ? null : resume / 1000,
        // The viewer's own clock, not a history lookup: it lands even inside
        // the fresh-watch window.
        resumeExplicit: true,
      ),
    );
  }

  /// The open picker's catalogue.
  Widget _vodPanel(Translations t, _VodPanel panel) {
    switch (panel) {
      case _VodPanel.quality:
        final qualities = _play?.qualities ?? const <VodQuality>[];
        return PlayerOverlayPanel(
          title: t.player.quality,
          width: _panelWidth(panel),
          children: [
            for (final quality in qualities)
              PlayerPanelOption(
                label: quality.label,
                selected: quality.qn == _openedQn,
                onPressed: () {
                  _closePanel();
                  _pickQuality(quality);
                },
              ),
          ],
        );
      case _VodPanel.parts:
        final parts = _detail?.parts ?? const <VodPart>[];
        return PlayerOverlayPanel(
          title: t.vod.parts,
          width: _panelWidth(panel),
          children: [
            for (final candidate in parts)
              KeyedSubtree(
                key: candidate.cid == _part?.cid ? _currentPartKey : null,
                child: PlayerPanelOption(
                  label: 'P${candidate.page} ${candidate.title}',
                  selected: candidate.cid == _part?.cid,
                  onPressed: () {
                    _closePanel();
                    unawaited(_openPart(candidate, resume: _resumeFor(candidate)));
                  },
                ),
              ),
          ],
        );
      case _VodPanel.speed:
        final enabled = _playableHandle != null;
        return PlayerOverlayPanel(
          title: t.player.speed,
          width: _panelWidth(panel),
          children: [
            for (final choice in VodSpeedChoice.values)
              PlayerPanelOption(
                label: choice.label,
                selected: choice.value == _speed,
                onPressed: enabled
                    ? () {
                        _closePanel();
                        unawaited(_setSpeed(choice.value));
                      }
                    : null,
              ),
          ],
        );
      // The words the station wrote for this part, as opposed to the ones the
      // viewers fly over it. It sends the list only to a signed-in viewer, so
      // an empty one says which door is shut rather than pretending the
      // archive has nothing to say.
      case _VodPanel.subtitle:
        final tracks = _extra.subtitles;
        return PlayerOverlayPanel(
          title: t.vod.subtitles,
          width: _panelWidth(panel),
          children: [
            PlayerPanelOption(
              label: t.vod.subtitleOff,
              selected: _subtitleTrack == null,
              onPressed: () {
                _closePanel();
                unawaited(_selectSubtitle(null));
              },
            ),
            for (final track in tracks)
              PlayerPanelOption(
                // The bar's pill keeps the same word (a code-only track says
                // its code, not the generic word).
                label: vodSubtitleTrackLabel(track, t.vod.subtitles),
                detail: track.auto ? t.vod.subtitleAuto : null,
                selected: _subtitleTrack?.id == track.id,
                onPressed: () {
                  _closePanel();
                  unawaited(_selectSubtitle(track));
                },
              ),
            if (tracks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s6,
                  children: [
                    Text(
                      _extra.needsLoginForSubtitles ? t.vod.subtitleNeedsLogin : t.vod.subtitleNone,
                      style: DsTheme.of(context).typography.caption.copyWith(color: OnVideoColors.inkSubtle),
                    ),
                    // The caption alone was a dead end: the sign-in the
                    // notice asks for sits beside it.
                    if (_extra.needsLoginForSubtitles && bilibiliWebLoginAvailable)
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () async {
                          final ok = await showBilibiliWebLoginPage(context);
                          // A signed-in session reads as locked until the
                          // extras are re-read: the old snapshot is all the
                          // notice has.
                          if (ok != true || !mounted) return;
                          final cid = _partOf(_openedIdentity)?.cid;
                          if (cid != null) unawaited(_loadExtra(cid));
                        },
                        child: Text(t.vod.signIn),
                      ),
                  ],
                ),
              ),
          ],
        );
      case _VodPanel.danmaku:
        // The room bar's gear card: the four quick sliders and the way to
        // the full settings — the tuning never leaves the player.
        return PlayerOverlayPanel(
          title: t.settings.navDanmaku,
          width: _panelWidth(panel),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(DsSpace.s12, 0, DsSpace.s12, DsSpace.s6),
              child: PlayerDanmakuQuickControls(
                onWake: _wake,
                onAdvanced: () {
                  _closePanel();
                  openSettingsSectionStandalone(context, ref, SettingsSection.danmaku);
                },
              ),
            ),
          ],
        );
      case _VodPanel.danmakuList:
        // The track's whole timeline: the decoded file already carries every
        // comment at its own position, so the list reads from the start — a
        // row's tap seeks the picture there.
        return PlayerDanmakuListPanel(
          lines: _danmakuLines,
          onSeek: (at) {
            _closePanel();
            unawaited(_seekTo(at.inMilliseconds / 1000));
          },
          title: t.room.danmakuListTitle,
          empty: t.room.danmakuListEmpty,
        );
    }
  }

  /// Shows the bars and, while the stream plays, lets them settle away again.
  void _wake() {
    if (mounted && !_controlsVisible) setState(() => _controlsVisible = true);
    _autoHide.schedule();
  }

  /// A tap on the picture: up when they are down, down when they are up.
  void _toggleControls() {
    if (_controlsVisible) {
      _autoHide.cancel();
      setState(() {
        _controlsVisible = false;
        _openPanel = null;
        _controlsFocused = false;
      });
    } else {
      _wake();
    }
  }

  void _onControlsFocus(bool focused) {
    if (!mounted || _controlsFocused == focused) return;
    setState(() => _controlsFocused = focused);
    if (focused && _keysDriving) {
      _autoHide.cancel();
    } else {
      _autoHide.schedule();
    }
  }

  /// Records which hand drove the page last. Under keys a focused bar is a
  /// bar being walked: it is shown and held. Under a pointer the focus a
  /// click left on a control holds nothing — the clock runs its course.
  void _keysDrive(bool keys) {
    if (_keysDriving == keys) return;
    _keysDriving = keys;
    if (!mounted) return;
    if (keys) {
      if (_controlsFocused) _wake();
    } else {
      _autoHide.schedule();
    }
  }

  /// The watching lock: taking it puts the panels away first, and locked the
  /// strip, the bar and the gestures stand down until the unlock pill says
  /// otherwise — the room's and the channel's own rule. The next-part
  /// countdown stands down with them: its notice lives on the bar the lock
  /// hides, and a viewer locking at a part's end (to keep the outro from
  /// stray taps) must not be yanked forward with no countdown to cancel.
  void _toggleLock() {
    if (!_locked && _openPanel != null) setState(() => _openPanel = null);
    setState(() => _locked = !_locked);
    if (_locked) {
      _autoHide.cancel();
      _cancelCountdown();
      return;
    }
    _wake();
  }

  /// Whether this display is the TV form factor: its chrome never hides on
  /// idle, the room's keepControls rule — the remote's focus walk is the
  /// only way through the bar, and a bar that folds under a focused button
  /// strands the walk.
  bool get _isTv => ref.read(adaptiveDeviceProvider).isTv;

  void _showPanel(_VodPanel panel) {
    if (_openPanel == panel) return;
    if (panel == _VodPanel.speed && _playableHandle == null) return;
    setState(() => _openPanel = panel);
    _autoHide.cancel();
    // The parts catalogue opens on the part being played, not on the first:
    // a multi-part upload hundreds deep would otherwise always start over.
    if (panel == _VodPanel.parts) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final keyContext = _currentPartKey.currentContext;
        if (keyContext != null && mounted) {
          // A scroll nudge is the instant class: immediate, never a transition.
          Scrollable.ensureVisible(keyContext, alignment: 0.1, duration: PlMotion.of(context).instant);
        }
      });
    }
  }

  void _closePanel({bool restoreFocus = true}) {
    final panel = _openPanel;
    if (panel == null) return;
    setState(() => _openPanel = null);
    _autoHide.schedule();
    if (!restoreFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _openPanel != null) return;
      final opener = _panelFocus[panel];
      if (opener != null && opener.context != null) {
        opener.requestFocus();
      } else if (_playFocus.context != null) {
        _playFocus.requestFocus();
      }
    });
  }

  /// Hands the first focus to the play button once there is a source: a
  /// remote or keyboard starts on the control that matters, as the room
  /// page's control bar does.
  void _giveInitialFocus() {
    if (_gaveInitialFocus) return;
    _gaveInitialFocus = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _playFocus.context == null) return;
      if (ModalRoute.of(context)?.isCurrent ?? false) {
        _playFocus.requestFocus();
      }
    });
  }

  /// The saved position for [part], when the store's entry names it.
  double? _resumeFor(VodPart part) {
    final saved = _readProgress();
    return saved != null && saved.cid == part.cid ? saved.seconds : null;
  }

  /// The archive's own sheet: the description folded to three lines until
  /// the viewer asks for more, and the tags as the search doors they are —
  /// one raised card, the app's own card language (a hairline ring over the
  /// canvas), which the bare `surface` box the old sheet drew never read
  /// as: light theme's surface is the canvas's white, and a white box on a
  /// white page is no box at all. Null while the source serves neither,
  /// the sheet then not existing at all (no orphaned panel, no divider
  /// kept alive for it).
  Widget? _descriptionSheet(BuildContext context, VodDetail detail, Translations t) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final tags = detail.tags;
    final text = detail.description.trim();
    if (text.isEmpty && tags.isEmpty) return null;
    return DsCard(
      style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s12,
        children: [
          if (text.isNotEmpty) VodFoldedText(text: text, maxLines: 3),
          if (tags.isNotEmpty)
            Wrap(
              spacing: DsSpace.s6,
              runSpacing: DsSpace.s6,
              children: [
                for (final tag in tags)
                  DsPressable(
                    semanticLabel: tag,
                    onPressed: () => unawaited(context.push('${RouteNames.vodSearch}?q=${Uri.encodeComponent(tag)}')),
                    builder: (context, states, _) {
                      final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s3),
                        decoration: BoxDecoration(
                          // A chip must always contrast its container: on
                          // the card's white the fill alone would vanish
                          // (light theme's control is white too), so the
                          // chip's own hairline carries it, the hover
                          // answering in kind.
                          color: lit ? colors.hover : colors.control,
                          borderRadius: BorderRadius.circular(theme.radii.control(theme.sizes.sm)),
                          border: Border.all(color: colors.borderChip),
                        ),
                        child: Text(
                          tag,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: lit ? colors.accentText : colors.textMuted),
                        ),
                      );
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }

  /// Posts the composer's words as the part's next comment, at the moment
  /// the transport holds — the bar under the picture's own verb. A refused
  /// post keeps its words in the field, so a retry edits rather than
  /// retypes, and both landings are said on the surface.
  Future<void> _sendDanmaku() async {
    final text = _danmakuInput.text.trim();
    final part = _partOf(_openedIdentity);
    final detail = _detail;
    if (text.isEmpty || _danmakuSending || part == null || detail == null || detail.aid <= 0) return;
    setState(() => _danmakuSending = true);
    try {
      await ref
          .read(vodClientProvider)
          .sendDanmaku(
            cid: part.cid,
            aid: detail.aid,
            bvid: detail.bvid,
            text: text,
            progress: _transport?.position ?? Duration.zero,
          );
      if (!mounted || _disposed) return;
      _danmakuInput.clear();
      showDsToast(context: context, title: context.t.vod.danmakuSent, status: DsStatus.success);
    } on Object catch (error) {
      if (!mounted || _disposed) return;
      vodLog.warning('danmaku send failed', fields: {'bvid': widget.bvid, 'error': '$error'});
      // The refusal's own word rides the toast: a risk-control rejection
      // and a csrf refusal read differently, and the next diagnosis starts
      // from what the station actually answered.
      showDsToast(
        context: context,
        title: context.t.vod.danmakuSendFailed,
        description: vodFailureText(error),
        status: DsStatus.danger,
      );
    } finally {
      if (mounted && !_disposed) setState(() => _danmakuSending = false);
    }
  }

  /// The composer under the picture: the etiquette's mark, the one field
  /// the part's comments are typed into, and the send verb — one well, the
  /// field's own: the row draws no box of its own, the two boxes-in-a-box
  /// the old bar carried read as a form control twice over. A guest's row
  /// stands read-only with the sign-in's way named on the send; the
  /// picture's shortcuts stand down while the field owns the focus (the
  /// room's activator guard, worn by the whole shortcut table).
  Widget _danmakuBar(BuildContext context, Translations t) {
    final colors = DsTheme.colorsOf(context);
    // The write verb the cookie can speak here: the comment's. A guest
    // reads a read-only row — the field asleep, the send naming the way in.
    final writable = ref.watch(vodWriteReadyProvider);
    return Row(
      spacing: DsSpace.s8,
      children: [
        Expanded(
          child: DsTextField(
            controller: _danmakuInput,
            focusNode: _danmakuFieldFocus,
            placeholder: t.vod.danmakuInputHint,
            enabled: writable,
            textInputAction: TextInputAction.send,
            onSubmitted: writable ? (_) => unawaited(_sendDanmaku()) : null,
            // The etiquette's mark rides inside the well: a badge floating
            // off the row's left edge read as a stray icon, not a part of
            // the composer.
            leading: DsTooltip(
              message: t.vod.danmakuEtiquette,
              child: DsIcon(DsIcons.shieldCheck, size: 16, color: colors.textMuted),
            ),
          ),
        ),
        DsTooltip(
          message: writable ? t.vod.danmakuSend : t.vod.signIn,
          child: DsButton(
            variant: DsButtonVariant.primary,
            size: DsSize.sm,
            loading: _danmakuSending,
            onPressed: writable ? () => unawaited(_sendDanmaku()) : null,
            child: Text(t.vod.danmakuSend),
          ),
        ),
      ],
    );
  }

  /// The rail's window on the track: the comments in the file's own order —
  /// each row says where it lands and what it says, and a tap seeks there —
  /// in the page's own palette. The section draws the official rail's own
  /// gray card: the header and the rows live inside its one padding, and
  /// the list keeps its ceiling so a long track scrolls inside the card
  /// rather than stretching it. Null while the track carries nothing, the
  /// section then not existing at all.
  Widget? _danmakuRailSection(BuildContext context, Translations t) {
    final lines = _danmakuLines;
    if (lines.isEmpty) return null;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final numeric = theme.typography.numeric(theme.typography.caption);
    // The row's own clock column, scaled with the text like the parts rows'
    // index: a fixed width would clip the time at a grown text scale.
    final timeWidth = AdaptiveLayoutScope.textScalerOf(context).scale(48);
    // The official site's own block: a quiet gray card on the page's ground,
    // the header and the rows living inside its one padding — the card's
    // fill is the whole section's surface, no sheet behind it. The list
    // keeps its ceiling so a long track scrolls inside the card rather
    // than stretching it.
    return Container(
      padding: const EdgeInsets.all(DsSpace.s12),
      decoration: BoxDecoration(color: colors.channel, borderRadius: BorderRadius.circular(theme.radii.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          SectionHeader(title: t.room.danmakuListTitle, count: lines.length),
          SizedBox(
            height: math.min(lines.length * 40 + DsSpace.s8, 320),
            child: ListView.builder(
              // The rows hover on the card's own ground, their hover an
              // inset island with the row's own corners.
              padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
              itemCount: lines.length,
              itemExtent: 40,
              itemBuilder: (context, index) {
                final line = lines[index];
                final time = playerDanmakuClock(line.at);
                return DsPressable(
                  semanticLabel: '${t.player.danmakuSeekTo(time: time)} · ${line.text}',
                  onPressed: () => unawaited(_seekTo(line.at.inMilliseconds / 1000)),
                  builder: (context, states, _) {
                    final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                    return Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
                      decoration: BoxDecoration(
                        color: lit ? colors.hover : null,
                        borderRadius: BorderRadius.circular(theme.radii.nested(theme.radii.card, DsSpace.s8)),
                      ),
                      child: Row(
                        spacing: DsSpace.s8,
                        children: [
                          SizedBox(
                            width: timeWidth,
                            child: Text(time, style: numeric.copyWith(color: colors.textMuted)),
                          ),
                          Expanded(
                            child: Text(
                              line.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.body.copyWith(color: colors.text),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// The page's own header bar, the room theater bar carried over: the way
  /// back, the archive's identity (the maker's avatar, the title, the
  /// figures' line), the follow pill, the details door, the theme toggle and
  /// the rail's switch — and, where the app draws its own caption, the
  /// window's drag band and buttons ride in the bar instead of a second
  /// strip above the page. One hairline closes it off the body.
  PreferredSizeWidget _vodAppBar(BuildContext context, VodDetail? detail, Translations t) {
    final colors = DsTheme.colorsOf(context);
    final typography = DsTheme.of(context).typography;
    final ownChrome = WindowChromeState.drawsCaptionControls;
    final facts = AdaptiveLayoutScope.of(context);
    final scaler = facts.window.textScaler;
    double lineHeight(TextStyle style) => scaler.scale(style.fontSize ?? 14) * (style.height ?? 1.4);
    // The identity's own two lines set the bar's floor: the avatar's ring
    // and the title over its figures, at the reader's text scale.
    final identityHeight = math
        .max(
          52,
          math.max(
            scaler.scale(34) + DsSpace.s12,
            lineHeight(typography.bodyStrong) + 1 + lineHeight(typography.caption) + DsSpace.s12,
          ),
        )
        .toDouble();
    var height = WindowClassScope.toolbarHeightOf(context);
    if (height < identityHeight) height = identityHeight;
    // The rail's switch reads the page's own shape verdict: only the wide
    // layout carries a rail, so only it shows the switch.
    final wide =
        detail != null &&
        PlaybackLayout.fromFacts(
              facts: facts,
              device: ref.watch(adaptiveDeviceProvider),
              containerSize: MediaQuery.sizeOf(context),
              mediaAspectRatio: _aspectRatio,
            ).containerClass ==
            PlaybackWindowClass.wide;
    final narrow = facts.area.size.width < kPlaybackCompactBreakpoint;
    return AppBar(
      backgroundColor: colors.surface,
      surfaceTintColor: const Color(0x00000000),
      elevation: 0,
      automaticallyImplyLeading: false,
      toolbarHeight: height,
      leadingWidth: 40,
      leading: Center(
        child: ChromeIconButton(
          icon: DsIcons.arrowLeft,
          semanticLabel: t.common.back,
          tooltip: t.common.back,
          size: 36,
          // A cold deep link leaves nothing to pop; the feed is the way out
          // (the strip's own fallback).
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              context.go(RouteNames.popular);
            }
          },
        ),
      ),
      titleSpacing: DsSpace.s4,
      title: ownChrome
          // The bar is the window's drag band too: the caption's drag moves
          // the window from here, the identity's presses answer for
          // themselves (the room bar's own arrangement).
          ? WindowDragArea(child: _vodIdentity(context, detail, t))
          : _vodIdentity(context, detail, t),
      actions: [
        // The follow verb does not live here — the maker's own section
        // carries it, beside the name it follows (the room's identity's own
        // seat for the verb, not the bar's far corner).
        if (wide && _railHasContent)
          ChromeIconButton(
            icon: _railOpen ? DsIcons.panelRightClose : DsIcons.panelRightOpen,
            semanticLabel: _railOpen ? t.common.previewCollapseList : t.common.previewExpandList,
            tooltip: _railOpen ? t.common.previewCollapseList : t.common.previewExpandList,
            size: 36,
            onPressed: () => _setRailOpen(!_railOpen),
          ),
        // No outer tooltip rule: the button carries its own on the same
        // side, and a second wrapper would pop two overlays for one word.
        // The narrow window spends its width on the name instead: the
        // details door stays with the identity (its tap opens the panel)
        // and the theme toggle waits in the settings — below the compact
        // width the bar keeps back, name, follow and the window's buttons.
        if (!narrow)
          ChromeIconButton(
            icon: DsIcons.badgeInfo,
            semanticLabel: t.vod.showDetails,
            tooltip: t.vod.showDetails,
            size: 36,
            onPressed: detail == null ? null : () => unawaited(showVodDetails(context, detail)),
          ),
        if (!narrow) const ThemeModeToggle(size: 36),
        if (ownChrome) ...[
          const SizedBox(width: DsSpace.s4),
          const SizedBox(height: 16, child: DsDivider.vertical()),
          const WindowCaptionControls(height: 36),
        ],
        const SizedBox(width: DsSpace.s4),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: ColoredBox(
          color: colors.border,
          child: const SizedBox(height: 1, width: double.infinity),
        ),
      ),
    );
  }

  /// The rail's follow verb: the same bare ring the glass row wears, in the
  /// page's own ink — a hairline ring over the canvas, the heart and the
  /// word, nothing filled behind it — the reference identity bar's own
  /// button. The raised theme button read as a white plaque; the state
  /// changes only the heart (outline when asking, filled when resting, the
  /// accent on the filled one), the word with it.
  Widget? _railFollowPill(BuildContext context, VodDetail detail, Translations t) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final writable = ref.watch(vodWriteReadyProvider);
    final mid = detail.uploaderMid ?? 0;
    if (!writable || mid <= 0) return null;
    final followState = ref.watch(vodFollowUpProvider(mid));
    final followed = followState.followed;
    final loading = followState.loading;
    final followedNow = followed == true;
    return DsPressable(
      semanticLabel: followedNow ? t.vod.followedUp : t.vod.followUp,
      onPressed: loading
          ? null
          : () =>
                unawaited(followed == null ? ref.read(vodFollowUpProvider(mid).notifier).reload() : _toggleFollowUp()),
      builder: (context, states, child) {
        final lit = !loading && (states.contains(WidgetState.hovered) || states.contains(WidgetState.focused));
        // The pill keeps its 32 as a least height and grows with its word: a
        // fixed one let a large text scale's label paint past the border.
        return Container(
          constraints: const BoxConstraints(minHeight: 32),
          alignment: AlignmentDirectional.center,
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s4, DsSpace.s12, DsSpace.s4),
          decoration: BoxDecoration(
            color: lit ? colors.hover : null,
            borderRadius: BorderRadius.circular(DsRadii.pill),
            border: Border.all(color: colors.borderControl),
          ),
          child: child,
        );
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s4,
        children: [
          DsIcon(
            DsIcons.heart,
            size: 14,
            color: loading ? colors.textSubtle : (followedNow ? colors.accent : colors.text),
            fill: followedNow ? true : null,
          ),
          Text(
            followed == null && !loading
                ? t.common.retry
                : followedNow
                ? t.vod.followedUp
                : t.vod.followUp,
            style: theme.typography.labelStrong.copyWith(color: colors.text),
          ),
        ],
      ),
    );
  }

  /// The follow verb the glass row wears: the on-video pill — the heart and
  /// the word in the picture's own ink over a bare hairline ring, nothing
  /// filled behind it — the reference identity bar's own button. The theme's
  /// raised button read as a plaque nailed to the dark glass, and any wash
  /// louder than the ring reads as a second accent; the state changes only
  /// the heart (outline when asking, filled when resting), the word with it.
  Widget? _onVideoFollowPill(BuildContext context, VodDetail detail, Translations t) {
    final writable = ref.watch(vodWriteReadyProvider);
    final mid = detail.uploaderMid ?? 0;
    if (!writable || mid <= 0) return null;
    final followState = ref.watch(vodFollowUpProvider(mid));
    final followed = followState.followed;
    final loading = followState.loading;
    final followedNow = followed == true;
    return DsPressable(
      semanticLabel: followedNow ? t.vod.followedUp : t.vod.followUp,
      onPressed: loading
          ? null
          : () =>
                unawaited(followed == null ? ref.read(vodFollowUpProvider(mid).notifier).reload() : _toggleFollowUp()),
      builder: (context, states, child) {
        final lit = !loading && (states.contains(WidgetState.hovered) || states.contains(WidgetState.focused));
        // The pill keeps its 32 as a least height and grows with its word: a
        // fixed one let a large text scale's label paint past the border.
        return Container(
          constraints: const BoxConstraints(minHeight: 32),
          alignment: AlignmentDirectional.center,
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s4, DsSpace.s12, DsSpace.s4),
          decoration: BoxDecoration(
            color: lit ? OnVideoColors.inkHover : null,
            borderRadius: BorderRadius.circular(DsRadii.pill),
            border: Border.all(color: OnVideoColors.foreground.withValues(alpha: 0.24)),
          ),
          child: child,
        );
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s4,
        children: [
          DsIcon(
            DsIcons.heart,
            size: 14,
            color: loading ? OnVideoColors.iconDim : OnVideoColors.foreground,
            fill: followedNow ? true : null,
          ),
          Text(
            followedNow ? t.vod.followedUp : t.vod.followUp,
            style: DsTheme.of(context).typography.labelStrong.copyWith(color: OnVideoColors.foreground),
          ),
        ],
      ),
    );
  }

  /// The rail's opening section: the maker's identity, and the follow
  /// state as the rail's own full-width pill under it — the official site's
  /// own shape, where a viewer picking what to watch next reads the maker's
  /// name first and the verb answers the whole block, not the name's side.
  /// The avatar keeps the space page's door.
  Widget? _railUploaderSection(BuildContext context, VodDetail detail, Translations t) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    // The details-off switch stands this section down with the rest of the
    // maker's surfaces.
    if (!ref.watch(vodPlaybackSettingsProvider).showDetails) return null;
    final uploader = detail.uploader ?? '';
    if (uploader.isEmpty) return null;
    final avatar = detail.uploaderAvatar;
    final uploaderCard = (detail.uploaderMid ?? 0) > 0
        ? ref.watch(vodUploaderCardProvider(detail.uploaderMid!)).value
        : null;
    final uploaderFigures = [
      if (uploaderCard?.fans case final fans?) '${AudienceFormat.format(fans)} ${t.vod.fans}',
      if (uploaderCard?.videoCount case final count?) t.vod.uploaderVideos(count: count),
    ].join(' · ');
    final uploaderSign = uploaderCard?.sign ?? '';
    final uploaderLine = [
      uploaderFigures,
      if (uploaderSign.isNotEmpty) uploaderSign,
    ].where((part) => part.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          Row(
            spacing: DsSpace.s8,
            children: [
              DsPressable(
                semanticLabel: t.vod.anchorVideosRow,
                onPressed: (detail.uploaderMid ?? 0) <= 0
                    ? null
                    : () => unawaited(context.push('/vod/u/${detail.uploaderMid}')),
                builder: (context, states, _) => Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                        ? colors.hover
                        : colors.border,
                  ),
                  child: DsAvatar(
                    initials: avatarInitials(uploader),
                    image: avatar == null || avatar.isEmpty
                        ? null
                        : cachedImage(avatar, policy: ImageCachePolicies.avatar),
                    // The official rail's own weight: the maker's face is
                    // the section's anchor, a md ring reads as a list row.
                    size: DsSize.lg,
                    toneIndex: DsAvatar.toneFor(uploader),
                    semanticLabel: uploader,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 1,
                  children: [
                    Text(
                      uploader,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.bodyStrong.copyWith(color: colors.text),
                    ),
                    Text(
                      uploaderLine.isEmpty ? t.vod.up : uploaderLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_railFollowPill(context, detail, t) case final follow?) SizedBox(width: double.infinity, child: follow),
        ],
      ),
    );
  }

  /// The archive's identity in the header bar, the room's identity bar
  /// carried over: the maker's avatar with its ring, the title in the bar's
  /// primary voice and the figures' line under it — the name, the date and
  /// the rendition's marks in one quiet line. The whole block opens the
  /// details panel (the room identity's own verb); the avatar keeps the
  /// maker's own door.
  Widget _vodIdentity(BuildContext context, VodDetail? detail, Translations t) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    if (detail == null) {
      return const Padding(
        padding: EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s4),
        child: Row(
          spacing: DsSpace.s8,
          children: [
            DsSkeleton.circle(size: 34),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s4,
                children: [DsSkeleton(width: 140, height: 14), DsSkeleton(width: 180, height: 11)],
              ),
            ),
          ],
        ),
      );
    }
    final uploader = detail.uploader ?? '';
    final avatar = detail.uploaderAvatar;
    return DsPressable(
      onPressed: () => unawaited(showVodDetails(context, detail)),
      builder: (context, states, _) => Padding(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s4),
        child: Row(
          spacing: DsSpace.s8,
          children: [
            DsTooltip(
              message: t.vod.anchorVideosRow,
              // The tip is for the pointer only: the avatar pressable's own
              // label already names the door (the identity bar's rule).
              excludeFromSemantics: true,
              child: DsPressable(
                semanticLabel: t.vod.anchorVideosRow,
                onPressed: (detail.uploaderMid ?? 0) <= 0
                    ? null
                    : () => unawaited(context.push('/vod/u/${detail.uploaderMid}')),
                builder: (context, states, _) => Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                        ? colors.hover
                        : colors.border,
                  ),
                  child: DsAvatar(
                    initials: avatarInitials(uploader),
                    image: avatar == null || avatar.isEmpty
                        ? null
                        : cachedImage(avatar, policy: ImageCachePolicies.avatar),
                    size: DsSize.sm,
                    toneIndex: DsAvatar.toneFor(uploader),
                    semanticLabel: uploader,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 1,
                children: [
                  DsTooltip(
                    // The text already speaks its own label; the tip is for
                    // the pointer, not a second thing to hear.
                    excludeFromSemantics: true,
                    message: detail.title,
                    child: Text(
                      detail.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.bodyStrong.copyWith(color: colors.text),
                    ),
                  ),
                  Text(
                    _vodMetaLine(detail, t),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The figures' line under the bar's title: the plays, the danmaku, the
  /// date and the rendition's marks, joined in the quiet voice the room's
  /// identity line keeps — 主播 · 平台 · 分区 there, the archive's facts here.
  String _vodMetaLine(VodDetail detail, Translations t) {
    final uploaded = detail.publishedAt;
    // What the source serves this part at its best — its tallest frame and,
    // from fifty up, its pace — and the lossless tracks where the station
    // has them. A page with no rendition yet names none of it.
    final videos = _play?.videos ?? const <VodDashVideo>[];
    final best = videos.isEmpty
        ? null
        : videos.reduce((tallest, video) => (video.height ?? 0) > (tallest.height ?? 0) ? video : tallest);
    final specs = <String>[
      if (_play case final play? when best != null) ?vodQualityLabel(play, best.quality),
      // 帧率符号与「REC」同类：行业通用单位，不入翻译。
      if (best?.frameRate case final rate? when rate >= 50) '${rate.round()}fps',
      if (_play?.dolby != null) t.vod.specDolby,
      if (_play?.flac != null) t.vod.specHiRes,
    ];
    return [
      if (detail.playCount case final plays?) '${AudienceFormat.format(plays)} ${t.vod.views}',
      if (uploaded != null) vodDateText(uploaded),
      ...specs,
    ].join(' · ');
  }

  /// The maker and the verbs, under the composer — on the windows no rail
  /// serves, the maker wears the picture's glass and the follow verb
  /// sits in its row, beside the name it follows. [showIdentity] stands the
  /// glass row down where the rail's opening section already carries it.
  /// The verbs always stand.
  Widget _playMeta(BuildContext context, VodDetail detail, Translations t, {required bool showIdentity}) {
    final theme = DsTheme.of(context);
    // The station's own switch: the archive's details under the picture are
    // what a viewer hides to keep the page on the parts and the rail.
    final showDetails = ref.watch(vodPlaybackSettingsProvider).showDetails;
    final saved = savedOf(detail.bvid);
    // The write verb the cookie can speak here: the like's verdict. A guest
    // reads null and keeps the read-only shapes.
    final writable = ref.watch(vodWriteReadyProvider);
    final likeState = writable && detail.aid > 0 ? ref.watch(vodLikeProvider(detail.aid)) : null;
    final liked = likeState?.liked;
    final likeLoading = likeState?.loading ?? false;
    if (liked == null || _likeBaseline?.aid != detail.aid) {
      _likeBaseline = liked == null ? null : (aid: detail.aid, liked: liked);
    }
    // The like's optimistic figure rides its baseline, and the retry stands
    // in the like's slot until the write channel answers.
    int displayedLikeCount(int count) {
      final baseline = _likeBaseline;
      if (liked == null || baseline?.aid != detail.aid) return count;
      final total = count + (liked ? 1 : 0) - (baseline!.liked ? 1 : 0);
      return total < 0 ? 0 : total;
    }

    final actions = <Widget>[
      if (detail.likeCount case final count?)
        VodStatPill(
          icon: DsIcons.thumbsUp,
          label: t.vod.likes,
          value: AudienceFormat.format(displayedLikeCount(count)),
          active: writable && liked == true,
          onPressed: writable && detail.aid > 0 && liked != null && !likeLoading
              ? () => unawaited(_toggleLike())
              : null,
        )
      else if (writable && detail.aid > 0 && liked == null && !likeLoading)
        VodStatPill(
          icon: DsIcons.refreshCw,
          label: t.common.retry,
          value: t.common.retry,
          onPressed: () => unawaited(ref.read(vodLikeProvider(detail.aid).notifier).reload()),
        ),
      if (detail.coinCount case final count?)
        VodStatPill(icon: DsIcons.coins, label: t.vod.coins, value: AudienceFormat.format(count)),
      if (detail.favoriteCount case final count?)
        VodStatPill(icon: DsIcons.star, label: t.vod.favorites, value: AudienceFormat.format(count)),
      VodStatPill(
        icon: DsIcons.heart,
        label: saved ? t.vod.savedVideo : t.vod.saveVideo,
        value: saved ? t.vod.savedVideo : t.vod.saveVideo,
        active: saved,
        // The turn in flight is a disabled pill, not a second toggle: two
        // overlapping asks would unsave what the first saved and toast
        // twice (the like pill's gate).
        onPressed: _savingFavourite ? null : () => unawaited(_toggleFavourite()),
      ),
      VodStatPill(icon: DsIcons.share, label: t.vod.share, value: t.vod.share, onPressed: () => unawaited(_share())),
      VodStatPill(
        icon: DsIcons.download,
        label: t.player.download,
        value: t.player.download,
        onPressed: _part == null ? null : () => unawaited(_startDownload()),
      ),
    ];
    final uploader = detail.uploader ?? '';
    final avatar = detail.uploaderAvatar;
    // The uploader's card — the followers, the archive count, the signature —
    // read once per uploader. Null until it answers, and for a source that
    // answers nothing.
    final uploaderCard = (detail.uploaderMid ?? 0) > 0
        ? ref.watch(vodUploaderCardProvider(detail.uploaderMid!)).value
        : null;
    final uploaderFigures = [
      if (uploaderCard?.fans case final fans?) '${AudienceFormat.format(fans)} ${t.vod.fans}',
      if (uploaderCard?.videoCount case final count?) t.vod.uploaderVideos(count: count),
    ].join(' · ');
    final uploaderSign = uploaderCard?.sign ?? '';
    final uploaderLine = [
      uploaderFigures,
      if (uploaderSign.isNotEmpty) uploaderSign,
    ].where((part) => part.isNotEmpty).join(' · ');
    // The maker wears the picture's own glass — the room's frosted chips
    // carried below the composer: a dark translucent bar with the glass
    // hairline and the light-catching wash, the maker readable on it in the
    // on-video ink. A bare row on the canvas read as a document's byline;
    // the row rides only where no rail carries the maker's section,
    // and its whole body opens the maker's space page. The follow verb
    // sits beside the name it follows, the room pill's own shape — not the
    // header bar's far corner.
    final glassUploader = showIdentity && showDetails && uploader.isNotEmpty
        ? PlayerGlassPill(
            radius: theme.radii.card,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
              child: Row(
                spacing: DsSpace.s8,
                children: [
                  DsPressable(
                    semanticLabel: t.vod.anchorVideosRow,
                    onPressed: (detail.uploaderMid ?? 0) <= 0
                        ? null
                        : () => unawaited(context.push('/vod/u/${detail.uploaderMid}')),
                    builder: (context, states, _) {
                      final ring = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                      return Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ring ? OnVideoColors.foreground.withValues(alpha: 0.22) : null,
                        ),
                        child: DsAvatar(
                          initials: avatarInitials(uploader),
                          image: avatar == null || avatar.isEmpty
                              ? null
                              : cachedImage(avatar, policy: ImageCachePolicies.avatar),
                          size: DsSize.md,
                          toneIndex: DsAvatar.toneFor(uploader),
                          semanticLabel: uploader,
                        ),
                      );
                    },
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 1,
                      children: [
                        Text(
                          uploader,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.bodyStrong.copyWith(color: OnVideoColors.foreground),
                        ),
                        Text(
                          uploaderLine.isEmpty ? t.vod.up : uploaderLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: OnVideoColors.inkSubtle),
                        ),
                      ],
                    ),
                  ),
                  ?_onVideoFollowPill(context, detail, t),
                ],
              ),
            ),
          )
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s12,
      children: [
        ?glassUploader,
        Wrap(
          spacing: DsSpace.s8,
          runSpacing: DsSpace.s8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: actions,
        ),
      ],
    );
  }

  /// The narrow column's section switch: the tab bar names the floors the
  /// wide window keeps side by side — the comments, the playlist, the
  /// related shelf — and the floor in front is the only one drawn, the
  /// stacked everything the old narrow column ran having read as one
  /// endless page. The playlist leads when the archive carries one, the
  /// comments otherwise.
  Widget _narrowSections(
    BuildContext context,
    VodDetail detail,
    Translations t, {
    required Widget? commentsSection,
    required Widget? partsSection,
    required Widget relatedSection,
  }) {
    final hasParts = partsSection != null;
    final hasComments = commentsSection != null;
    final total = hasComments ? ref.watch(vodCommentsProvider.select((state) => state[detail.aid]?.total)) : null;
    final active =
        _lowerTab ??
        (hasParts
            ? _VodLowerTab.parts
            : hasComments
            ? _VodLowerTab.comments
            : _VodLowerTab.related);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        DsTabs<_VodLowerTab>(
          value: active,
          onChanged: (tab) => setState(() => _lowerTab = tab),
          tabs: [
            if (hasComments) DsTab(value: _VodLowerTab.comments, label: Text(t.vod.comments), count: total),
            if (hasParts)
              DsTab(value: _VodLowerTab.parts, label: Text(t.vod.partsPlaylist), count: detail.parts.length),
            DsTab(value: _VodLowerTab.related, label: Text(t.vod.related)),
          ],
        ),
        switch (active) {
          _VodLowerTab.comments => commentsSection ?? const SizedBox.shrink(),
          _VodLowerTab.parts => partsSection ?? const SizedBox.shrink(),
          _VodLowerTab.related => relatedSection,
        },
      ],
    );
  }
}

/// Whether this host offers the desktop-only window-fullscreen button — the
/// room bar's own rule: the picture filling the app window while the window
/// stays a window is a desktop shell's verb.
bool get _desktop =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux);

/// The catalogues the video bar hangs over the picture. The picture's fit is
/// not one of them any more: it reads from the strip's ⋮ menu, where a choice
/// made once belongs.
enum _VodPanel { quality, parts, speed, subtitle, danmaku, danmakuList }

/// The narrow column's section switch: the floors the wide window keeps
/// side by side take turns on a phone-wide one.
enum _VodLowerTab { comments, parts, related }

/// The picture's box: a fixed 16:9 card inline, the container's own shape in
/// the immersive modes.
///
/// The compact window is already shaped to the video, and a phone turned
/// landscape has no room for bars around a card; a fixed 16:9 box there would
/// letterbox the picture a second time inside it.
final class _PictureBox extends StatelessWidget {
  const _PictureBox({required this.immersive, required this.child});

  /// Whether the surface takes the container's shape (the immersive modes).
  final bool immersive;

  /// The picture and its controls.
  final Widget child;

  @override
  Widget build(BuildContext context) => immersive ? child : AspectRatio(aspectRatio: 16 / 9, child: child);
}

/// The part's flying danmaku: the layer that owns its own timeline feed.
///
/// The engine attaches in [FlameBarrageWidget]'s own initState — one build
/// behind its parent — and a [BarrageController] keeps no data of its own:
/// every call before an engine exists is a silent no-op. A feed the page
/// fired while the layer was away (the switch off at fetch time, a surface
/// mid-rebuild) was lost for good, and the sky stayed empty whatever was
/// loaded after. So the feed waits for this state's first painted frame —
/// the engine is attached by then — and every later mount and every new
/// track list re-feeds: the switch flipped back on, a part change, a
/// recovery swap each land on a live engine holding the part's own
/// comments. [resync] rides the source stream one listener behind the
/// binding (subscribers answer in order, and the binding's clear is first):
/// its wipe is answered by the feed that follows it.
final class _VodDanmakuSky extends StatefulWidget {
  const _VodDanmakuSky({
    required this.config,
    required this.controller,
    required this.items,
    required this.resync,
    required this.positionOf,
  });

  final BarrageConfig config;
  final BarrageController controller;

  /// The track to fly; a new list instance is a new track to feed.
  final List<BarrageItem> items;

  /// The handle's source stream — the recovery swaps that clear the
  /// timeline under this layer.
  final Stream<PlayerSource?> resync;

  /// Where the transport holds when the feed lands.
  final Duration Function() positionOf;

  @override
  State<_VodDanmakuSky> createState() => _VodDanmakuSkyState();
}

final class _VodDanmakuSkyState extends State<_VodDanmakuSky> {
  StreamSubscription<PlayerSource?>? _resyncSub;

  @override
  void initState() {
    super.initState();
    // The child widget attaches its engine during this build; the first
    // painted frame is the earliest moment the feed cannot miss it.
    WidgetsBinding.instance.addPostFrameCallback((_) => _feed());
    _subscribeResync();
  }

  @override
  void didUpdateWidget(_VodDanmakuSky oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new list is a new track (part switch, fresh fetch): the engine is
    // already attached here, so the feed lands directly.
    if (!identical(oldWidget.items, widget.items)) _feed();
    if (!identical(oldWidget.resync, widget.resync)) _subscribeResync();
  }

  @override
  void dispose() {
    unawaited(_resyncSub?.cancel());
    super.dispose();
  }

  void _subscribeResync() {
    unawaited(_resyncSub?.cancel());
    _resyncSub = widget.resync.listen((_) => _feed());
  }

  void _feed() {
    widget.controller
      ..clear()
      ..loadTimeline(widget.items)
      ..seekTo(widget.positionOf());
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: FlameBarrageWidget(config: widget.config, emojiAtlas: EmojiAtlas.instance, controller: widget.controller),
    );
  }
}

/// One count in the archive's action row: the station's own reading — a
/// glyph and its number in flat ink, no capsule behind them.
final class _PartsSection extends StatefulWidget {
  const _PartsSection({required this.parts, required this.current, required this.onOpen, this.dense = false});

  final List<VodPart> parts;

  /// The part the page is playing, when one is.
  final VodPart? current;

  /// Runs when the viewer picks another part.
  final void Function(VodPart part) onOpen;

  /// Forces the head's roomy reading — the rail's own verdict, the rail
  /// already knowing it is narrow: without it the fold width a rail never
  /// reaches would push the jump verb onto a line of its own.
  final bool dense;

  @override
  State<_PartsSection> createState() => _PartsSectionState();
}

final class _PartsSectionState extends State<_PartsSection> {
  /// One row's height, and the list's ceiling: a course running to hundreds
  /// of parts scrolls inside the panel rather than stretching the rail.
  static const double _minRowHeight = 44;
  static const double _listMaxHeight = 420;

  double get _rowHeight {
    final style = DsTheme.of(context).typography.body;
    final lineHeight = AdaptiveLayoutScope.textScalerOf(context).scale(style.fontSize ?? 14) * (style.height ?? 1.4);
    return math.max(_minRowHeight, lineHeight + DsSpace.s8 * 2);
  }

  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _keepCurrentVisible();
  }

  @override
  void didUpdateWidget(_PartsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Switching the playing part — from here or from the bar's catalogue —
    // scrolls the playing row back into view.
    if (oldWidget.current?.cid != widget.current?.cid) _keepCurrentVisible();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Scrolls the playing part's row into view: a list this long opens with
  /// the thing being played on screen, not buried past the fold.
  void _keepCurrentVisible() {
    final index = _indexOf(widget.current);
    if (index < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final rowHeight = _rowHeight;
      final target = (index * rowHeight).clamp(0.0, _scroll.position.maxScrollExtent);
      _scroll.jumpTo(target);
    });
  }

  int _indexOf(VodPart? part) {
    if (part == null) return -1;
    return widget.parts.indexWhere((candidate) => candidate.cid == part.cid);
  }

  /// Asks for a part number and opens it; an empty or unknown answer leaves
  /// the list where it was.
  Future<void> _jump() async {
    final parts = widget.parts;
    if (parts.isEmpty) return;
    int? parse(String typed) {
      final number = int.tryParse(typed.trim());
      if (number == null) return null;
      final byPage = parts.where((part) => part.page == number);
      if (byPage.isNotEmpty) return parts.indexOf(byPage.first);
      return number >= 1 && number <= parts.length ? number - 1 : null;
    }

    final position = await showVodJumpDialog(
      context,
      title: context.t.vod.partsJump,
      count: parts.length,
      parse: parse,
    );
    if (position == null || position < 0 || position >= parts.length) return;
    widget.onOpen(parts[position]);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final parts = widget.parts;
    final current = _indexOf(widget.current);
    final rowHeight = _rowHeight;
    final muted = theme.typography.caption.copyWith(color: colors.textMuted);
    // The official site's own block: a quiet gray card on the page's
    // ground, the header and the rows living inside its one padding — the
    // card's fill is the whole section's surface, no sheet behind it.
    return Container(
      padding: const EdgeInsets.all(DsSpace.s12),
      decoration: BoxDecoration(color: colors.channel, borderRadius: BorderRadius.circular(theme.radii.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final jump = DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.listOrdered, size: 16),
                onPressed: () => unawaited(_jump()),
                child: Text(t.vod.partsJump),
              );
              // The rail's own verdict counts: a rail never reaches the fold
              // width on its own, so a dense section takes the roomy head
              // whatever its measured width — one rule, no second fold.
              final roomy =
                  (widget.dense || constraints.maxWidth >= kPlaybackCompactBreakpoint) &&
                  AdaptiveLayoutScope.textScalerOf(context).scale(14) <= 21;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: roomy ? 0 : DsSpace.s8,
                children: [
                  SectionHeader(
                    title: t.vod.partsPlaylist,
                    count: current >= 0 ? null : parts.length,
                    hint: current >= 0 ? '${current + 1}/${parts.length}' : null,
                    trailing: roomy ? [jump] : const <Widget>[],
                  ),
                  if (!roomy) Align(alignment: AlignmentDirectional.centerEnd, child: jump),
                ],
              );
            },
          ),
          // Rows hover on the card's own ground, their hover and their
          // playing tint reading as inset islands with the row's own
          // corners. The ceiling matches the row math: one row at a grown
          // text scale clears the ceiling rather than clipping inside it.
          SizedBox(
            height: math.min(parts.length * rowHeight + DsSpace.s8, math.max(_listMaxHeight, rowHeight + DsSpace.s8)),
            child: ListView.builder(
              controller: _scroll,
              itemExtent: rowHeight,
              padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
              itemCount: parts.length,
              itemBuilder: (context, index) {
                final part = parts[index];
                final playing = index == current;
                return DsPressable(
                  semanticLabel: 'P${part.page} ${part.title}',
                  selected: playing ? true : null,
                  onPressed: () => widget.onOpen(part),
                  builder: (context, states, child) => Container(
                    // Null keeps the card's own ground under the row; the
                    // playing row wears the accent's tint — both as inset
                    // islands with the theme's nested corners.
                    decoration: BoxDecoration(
                      color: playing
                          ? colors.accentTint
                          : states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                          ? colors.hover
                          : null,
                      borderRadius: BorderRadius.circular(theme.radii.nested(theme.radii.card, DsSpace.s8)),
                    ),
                    child: child,
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            part.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.body.copyWith(
                              color: playing ? colors.accentText : colors.text,
                              fontWeight: playing ? FontWeight.w600 : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: DsSpace.s8),
                        if (part.duration case final duration?)
                          Flexible(
                            child: Text(
                              vodDurationText(duration),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: theme.typography.numeric(muted),
                            ),
                          ),
                        if (playing) ...[
                          const SizedBox(width: DsSpace.s6),
                          DsIcon(DsIcons.play, size: 12, color: colors.accentText),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

final class _CommentsSection extends ConsumerStatefulWidget {
  const _CommentsSection({required this.aid, this.showHeader = true});

  final int aid;

  /// Whether the section names itself: the narrow column's tab bar already
  /// says 评论, and a header saying it again reads the page twice.
  final bool showHeader;

  @override
  ConsumerState<_CommentsSection> createState() => _CommentsSectionState();
}

final class _CommentsSectionState extends ConsumerState<_CommentsSection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(vodCommentsProvider.notifier).open(widget.aid));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final state = ref.watch(vodCommentsProvider.select((comments) => comments[widget.aid]));
    final comments = state?.comments ?? const <VodComment>[];
    final loading = state?.loading ?? true;
    final controller = ref.read(vodCommentsProvider.notifier);
    // The header counts what the comments endpoint reported, not the danmaku
    // figure the detail carries — until the first page lands it says nothing.
    final count = state?.total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final sort = DsSegmentedControl<int>(
              value: state?.sort ?? VodCommentsController.sortHot,
              onChanged: loading ? null : (sort) => unawaited(controller.setSort(widget.aid, sort)),
              semanticLabel: t.vod.comments,
              segments: [
                DsSegment(value: VodCommentsController.sortHot, label: Text(t.vod.commentsHot)),
                DsSegment(value: VodCommentsController.sortNewest, label: Text(t.vod.commentsNew)),
              ],
            );
            // The tab bar already names the section: the sort rides its own
            // row's end, no title saying 评论 a second time.
            if (!widget.showHeader) return Align(alignment: AlignmentDirectional.centerEnd, child: sort);
            // The mid window's column falls under the toolbar width, so the
            // old fold pushed the sort onto its own line every time there —
            // the compact width is what a sort control actually needs.
            final roomy =
                constraints.maxWidth >= kPlaybackCompactBreakpoint &&
                AdaptiveLayoutScope.textScalerOf(context).scale(14) <= 21;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s8,
              children: [
                SectionHeader(title: t.vod.comments, count: count, trailing: roomy ? [sort] : const <Widget>[]),
                if (!roomy) Align(alignment: AlignmentDirectional.centerEnd, child: sort),
              ],
            );
          },
        ),
        if (state?.error case final failure? when comments.isEmpty)
          VodRetryAlert(
            title: t.vod.commentsFailed,
            // The failure's viewer line: the state keeps the type it was
            // raised with, the text layer owns the sentence.
            description: vodFailureText(failure),
            announce: true,
            onRetry: () => unawaited(controller.retry(widget.aid)),
          ),
        if (loading && comments.isEmpty)
          const Center(child: DsSpinner(style: DsSpinnerStyle(size: 24)))
        else if (state != null && state.error == null && comments.isEmpty && !state.hasMore)
          Text(t.vod.commentsEmpty, style: theme.typography.body.copyWith(color: colors.textMuted)),
        // The floor's own column: the page's spacing stands down between
        // floors — a row's own padding and one divider make the rhythm, so
        // the old reading (spacing above and below every divider, twenty-nine
        // pixels of air between floors) is gone.
        if (comments.isNotEmpty)
          Column(
            children: [
              for (final (index, comment) in comments.indexed) ...[
                if (index > 0) const DsDivider(),
                _CommentRow(comment: comment),
              ],
            ],
          ),
        if (state?.error case final failure? when comments.isNotEmpty)
          VodRetryAlert(
            title: t.vod.commentsFailed,
            description: vodFailureText(failure),
            announce: true,
            onRetry: () => unawaited(controller.retry(widget.aid)),
          )
        else if (state?.hasMore ?? false)
          Center(
            child: (state?.loading ?? false)
                ? const DsSpinner(style: DsSpinnerStyle(size: 24))
                : DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    onPressed: () => unawaited(controller.loadMore(widget.aid)),
                    child: Text(t.vod.loadMore),
                  ),
          ),
      ],
    );
  }
}

/// One comment, drawn the way the station lays its floor out: the author's
/// avatar and name, the words, then the floor's own line — when it was
/// posted, the likes it drew, the replies it gathered.
final class _CommentRow extends StatelessWidget {
  const _CommentRow({required this.comment});

  final VodComment comment;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final t = context.t;
    final avatar = comment.avatar;
    final posted = comment.createdAt;
    final likes = comment.likeCount ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DsSpace.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s8,
        children: [
          DsAvatar(
            initials: avatarInitials(comment.author),
            image: avatar == null || avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.userAvatar),
            size: DsSize.sm,
            toneIndex: DsAvatar.toneFor(comment.author),
            semanticLabel: comment.author,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s4,
              children: [
                ExcludeSemantics(
                  child: Text(
                    comment.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.labelStrong.copyWith(color: colors.text),
                  ),
                ),
                Text(comment.message, style: theme.typography.body.copyWith(color: colors.text)),
                Wrap(
                  spacing: DsSpace.s12,
                  runSpacing: DsSpace.s4,
                  children: [
                    if (posted != null)
                      Text(
                        vodDateText(posted),
                        style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle)),
                      ),
                    if (likes > 0)
                      Semantics(
                        label: '${t.vod.likes}: ${AudienceFormat.format(likes)}',
                        child: ExcludeSemantics(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: DsSpace.s4,
                            children: [
                              DsIcon(DsIcons.thumbsUp, size: theme.sizes.iconXs, color: colors.textSubtle),
                              Text(
                                AudienceFormat.format(likes),
                                style: theme.typography.numeric(
                                  theme.typography.caption.copyWith(color: colors.textSubtle),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if ((comment.replyCount ?? 0) > 0)
                      // The floor's own words: the replies' count spoken, not
                      // a bare figure beside a bubble (the station's own
                      // 「共 N 条回复」 voice).
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: DsSpace.s4,
                        children: [
                          DsIcon(DsIcons.messageCircle, size: theme.sizes.iconXs, color: colors.textSubtle),
                          Text(
                            t.vod.commentsReplies(count: comment.replyCount ?? 0),
                            style: theme.typography.numeric(
                              theme.typography.caption.copyWith(color: colors.textSubtle),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The archive's loading shape, in the order the page reads: the headline's
/// bars where the name and its figures stand, the stage's own box, the
/// composer riding its edge, the maker's row and its verbs, a block where
/// the blurb goes, floors where the comments land, rows where the related
/// shelf will — the page opens already shaped like itself, not as a spinner
/// on an empty canvas. The rail window carries the rail's own sheet, so the
/// column never swings sideways when the body lands.
final class _VideoSkeleton extends ConsumerWidget {
  const _VideoSkeleton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The same window classes the loaded body stands on (_body's own
    // fromFacts), so the skeleton and the page never shift under the
    // viewer — one machine for both, not the window's raw width.
    final layout = PlaybackLayout.fromFacts(
      facts: AdaptiveLayoutScope.of(context),
      device: ref.watch(adaptiveDeviceProvider),
    );
    final stageClass = layout.containerClass;
    final wide = stageClass == PlaybackWindowClass.wide;
    final compact = stageClass == PlaybackWindowClass.compact;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    // The words read from the gutter the body gives them: the shell's own
    // inset on the compact window (the stage stands flush there), nothing
    // on the mid and rail windows, where the scroll's own padding sets the
    // edges — every group lands exactly where the loaded one does.
    final gutter = compact ? EdgeInsets.symmetric(horizontal: PageLayoutScope.insetOf(context)) : EdgeInsets.zero;
    // The composer: the one well and its verb, riding the picture's edge.
    const composerBody = Row(
      spacing: DsSpace.s8,
      children: [
        Expanded(child: DsSkeleton.block(width: double.infinity, height: 40)),
        DsSkeleton.block(width: 64, height: 32),
      ],
    );
    // The maker's glass bar and its verbs: the dark pill where the avatar,
    // the name and the figures stand; the pills under it.
    const metaBody = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s12,
      children: [
        DsSkeleton.block(width: double.infinity, height: 56),
        Wrap(
          spacing: DsSpace.s8,
          runSpacing: DsSpace.s8,
          children: [
            DsSkeleton.block(width: 88, height: 36),
            DsSkeleton.block(width: 72, height: 36),
            DsSkeleton.block(width: 72, height: 36),
            DsSkeleton.block(width: 72, height: 36),
          ],
        ),
      ],
    );
    const descriptionBody = DsSkeleton.block(width: double.infinity, height: 72);
    // The comments' floors: avatar, the name's bar, the words' line — the
    // rhythm the dividers make once the text lands.
    final commentsBody = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s16,
      children: [
        for (var i = 0; i < 2; i++)
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s8,
            children: [
              DsSkeleton.circle(size: 32),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s8,
                  children: [
                    DsSkeleton(width: 96, height: 12),
                    DsSkeleton(width: double.infinity, height: 14),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
    // The related shelf: the head's bar and the rows the reader walks off
    // with — cover block, name, the quiet figure.
    final relatedBody = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s8,
      children: [
        const DsSkeleton(width: 96, height: 14),
        for (var i = 0; i < 3; i++)
          const Row(
            spacing: DsSpace.s8,
            children: [
              DsSkeleton.block(width: 128, height: 72),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s8,
                  children: [
                    DsSkeleton(width: double.infinity, height: 14),
                    DsSkeleton(width: 72, height: 12),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s20,
      children: [
        // The stage's own box and the composer riding its edge — the group
        // the body reads as one. The name and its figures live in the
        // header bar, so the column opens on the picture.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            const AspectRatio(
              aspectRatio: 16 / 9,
              child: ColoredBox(color: OnVideoColors.ground),
            ),
            Padding(padding: gutter, child: composerBody),
          ],
        ),
        Padding(
          padding: gutter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s20,
            children: [metaBody, descriptionBody, commentsBody, relatedBody],
          ),
        ),
        // The spinner sits with the words, the blocks above it reading from
        // the same gutter.
        const Align(
          alignment: AlignmentDirectional.center,
          child: DsSpinner(style: DsSpinnerStyle(size: 24)),
        ),
      ],
    );
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                DsSpace.s24,
                DsSpace.s12,
                DsSpace.s24,
                DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Center(
                // The body's own cap, mirrored: the loaded column lands
                // exactly where this one stands.
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: kPlaybackColumnMaxWidth),
                  child: column,
                ),
              ),
            ),
          ),
          // The rail, where the loaded one stands: the same padding, the
          // maker's identity bare, the catalogues as the official rail's
          // own gray cards.
          SizedBox(
            width: 340, // The rail's default width; the loaded rail takes the viewer's own.
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s12, DsSpace.s12, DsSpace.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s12,
                children: [
                  const Row(
                    spacing: DsSpace.s8,
                    children: [
                      DsSkeleton.circle(size: 40),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: DsSpace.s6,
                          children: [DsSkeleton(width: 120, height: 14), DsSkeleton(width: 88, height: 12)],
                        ),
                      ),
                    ],
                  ),
                  for (var i = 0; i < 2; i++)
                    Container(
                      padding: const EdgeInsets.all(DsSpace.s12),
                      decoration: BoxDecoration(
                        color: colors.channel,
                        borderRadius: BorderRadius.circular(theme.radii.card),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: DsSpace.s12,
                        children: [
                          const DsSkeleton(width: 96, height: 14),
                          for (var j = 0; j < 5; j++) const DsSkeleton(width: double.infinity, height: 14),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    if (compact) {
      return SingleChildScrollView(
        padding: EdgeInsets.only(bottom: DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
        child: column,
      );
    }
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        PageLayoutScope.insetOf(context),
        DsSpace.s12,
        PageLayoutScope.insetOf(context),
        DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: column,
    );
  }
}
