import 'dart:async' show StreamSubscription, Timer, scheduleMicrotask, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show HardwareKeyboard, KeyDownEvent, KeyEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_device/live_device.dart'
    show PlatformScreenBrightnessService, ScreenBrightnessScope, ScreenBrightnessService;
import 'package:live_log/live_log.dart' show LiveLog;
import 'package:live_vod/live_vod.dart';
import 'package:material_ui/material_ui.dart' show Scaffold;
import 'package:media_core/media_core.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart' show TrayPlaybackBinding;
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show StageTopBar;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/live/room/page/shortcuts/room_shortcuts.dart' show NotWhileEditingActivator;
import 'package:pure_live/modules/live/room/player/sleep_timer/sleep_timer.dart'
    show SleepTimerController, sleepTimerProvider;
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/modules/vod/downloads/vod_downloads.dart';
import 'package:pure_live/modules/vod/library/vod_library.dart'
    show VodSeasonProgress, VodSeasonProgressController, vodSeasonProgressProvider;
import 'package:pure_live/modules/vod/login/vod_app_login.dart' show vodAppClientProvider;
import 'package:pure_live/modules/vod/pgc/vod_pgc.dart';
import 'package:pure_live/modules/vod/playback/vod_playback_settings.dart'
    show VodApiType, VodFinishAction, VodSpeedChoice, vodPlaybackSettingsProvider;
import 'package:pure_live/modules/vod/playback/vod_season_watch_tab.dart';
import 'package:pure_live/modules/vod/playback/vod_shortcuts.dart' show showVodShortcuts, vodShortcutsHelpActivators;
import 'package:pure_live/modules/vod/settings/vod_settings.dart' show vodQualityProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart' show vodWriteReadyProvider;
import 'package:pure_live/modules/vod/social/vod_view_extras.dart' show vodSeasonCommentOidProvider;
import 'package:pure_live/modules/vod/widgets/vod_comment_widgets.dart' show VodCommentsFloor;
import 'package:pure_live/modules/vod/widgets/vod_jump_dialog.dart' show showVodJumpDialog;
import 'package:pure_live/modules/vod/widgets/vod_media_source.dart'
    show
        isVodExternalAudioFailure,
        vodDashAudioUrls,
        vodDashSourceOf,
        vodDashVideoOf,
        vodDashVideoUrls,
        vodQualityLabel;
import 'package:pure_live/modules/vod/widgets/vod_picture_gestures.dart' show VodPictureGestures, VodTapSide;
import 'package:pure_live/modules/vod/widgets/vod_player_chrome.dart'
    show VodGestureKind, VodGestureTip, VodPictureNotice, VodSeekBar;
import 'package:pure_live/modules/vod/widgets/vod_watch_shell.dart';
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show VodFoldedText, VodPreviewAlert, VodRailDoor, VodStatePane, vodDurationText;
import 'package:pure_live/shared/enums/app_module.dart' show AppModule;
import 'package:pure_live/shared/motion/pl_motion.dart';
import 'package:pure_live/shared/motion/pl_shared_element.dart';
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/player/control_bar/player_bar_choice.dart' show PlayerBarChoice;
import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart'
    show PlayerBarButton, PlayerBarTier, playerBarVolumeWidth;
import 'package:pure_live/shared/player/control_bar/player_control_bar.dart' show PlayerBarRows, PlayerControlBar;
import 'package:pure_live/shared/player/overlay/chrome_auto_hide.dart';
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/player/overlay/player_overlay.dart'
    show PlayerOverlayPanel, PlayerPanelHost, PlayerPanelOption, kPlayerPanelChoiceWidth, kPlayerPanelSpeedWidth;
import 'package:pure_live/shared/player/seek/player_seek_layer.dart' show PlayerSeekLayer;
import 'package:pure_live/shared/player/transport/player_transport_edges.dart' show playerTransportEdgeBetween;
import 'package:pure_live/shared/shared.dart'
    show
        AdaptiveLayoutScope,
        AudienceFormat,
        BackgroundPlaybackGate,
        CoverFallback,
        FloatingVideoHandoff,
        FloatingVideoWindow,
        LiveWindow,
        PlaybackLayout,
        PlayerAmbientPicture,
        PlayerChoiceOption,
        PlayerChromeReveal,
        PlayerEdgeActions,
        PlayerIdleProgress,
        PlayerMoreHues,
        PlayerMoreRow,
        PlayerMoreTile,
        PlayerMoreTiles,
        PlayerOverlaySquareButton,
        PlayerSmallWindowSurface,
        PlayerStageAction,
        PlayerStageDim,
        PlayerStageScene,
        PlayerTitleStrip,
        PlayerVolumeHud,
        RoomCoverChip,
        SectionHeader,
        cachedImage,
        capturePlayerFrame,
        kPlaybackColumnMaxWidth,
        kPlaybackCompactBreakpoint,
        kRoomCoverScrim,
        playerBarLine,
        shareVideoLink,
        showPlayerChoicePanel,
        showPlayerMoreContainer,
        silencePlayer;
import 'package:url_launcher/url_launcher.dart' show LaunchMode, launchUrl;

/// The season page's own slice of the app log tree.
final LiveLog vodSeasonLog = appLog.forCategory('vod.season');

/// The bound every web read carries: the transport sets no default timeout
/// of its own, and a read that never answers would hold this page's
/// opening queue — every later episode pick only queues behind it — or
/// the follow button stuck mid-write (the video page's read keeps the
/// same bound).
const Duration _kFetchTimeout = Duration(seconds: 20);

/// The comments floor under the ladder on a column: two thirds of the
/// window, between a floor that can show three rows and one that leaves the
/// ladder's own room above it.
const double kVodSeasonCommentFloorMin = 320;
const double kVodSeasonCommentFloorMax = 560;

/// The jump dialog's parse, shared by the page's strip verb and the shelf
/// section's own: a typed number is an episode's index field first, a ladder
/// position second — one body, so the next refinement changes both verbs.
int? _parseEpisodeJump(List<VodEpisode> episodes, String typed) {
  final number = int.tryParse(typed.trim());
  if (number == null) return null;
  final byIndex = episodes.where((entry) => int.tryParse(entry.index) == number);
  if (byIndex.isNotEmpty) return episodes.indexOf(byIndex.first);
  return number >= 1 && number <= episodes.length ? number - 1 : null;
}

/// One cinema title's page: the player over media_core, the season's blurb,
/// and its episodes — the reference's PgcFeatureScreen, with the station's own
/// player chrome.
///
/// The first episode opens with the page; picking another switches the same
/// handle to it. Episodes are addressed by `ep_id` through the signed PGC
/// play endpoint, which is what the login-gated renditions need.
/// The exact episode essence the page has successfully opened.
typedef _SeasonMediaIdentity = ({int seasonId, int episodeId, int? cid, int? aid});

/// The newest episode request; a newer pick replaces an older pending one.
typedef _SeasonOpenIntent = ({VodEpisode episode, int? qn, Duration? resumeFrom});

final class VodSeasonPage extends ConsumerStatefulWidget {
  /// The season behind [seasonId], optionally opening [initialEpisodeId]
  /// (`?ep=`) instead of the saved checkpoint or first episode.
  const VodSeasonPage({required this.seasonId, this.initialEpisodeId, super.key});

  /// The season's id (`ss` number).
  final int seasonId;

  /// The episode (`ep_id`) a deep link asked to play first.
  final int? initialEpisodeId;

  @override
  ConsumerState<VodSeasonPage> createState() => _VodSeasonPageState();
}

final class _VodSeasonPageState extends ConsumerState<VodSeasonPage> with RouteAware, WidgetsBindingObserver {
  /// The cinema player's default qn (1080P); the source may serve lower.
  static const int _defaultQn = 80;

  VodEpisode? _episode;
  bool _writingSeasonFollow = false;
  VodPlayInfo? _play;
  _SeasonMediaIdentity? _openedIdentity;
  _SeasonOpenIntent? _pendingEpisode;

  /// The pick the drain last consumed. The failure path resets [_episode]
  /// to the episode that was playing (its checkpoint is the honest state),
  /// but the retry button must answer the pick the viewer made, not the
  /// one that was already on the screen.
  VodEpisode? _requestedEpisode;

  /// The next episode's zero-second checkpoint owns the archive until that
  /// episode opens: ticks and the way out must not write over it (the
  /// video page's own next-part rule).
  bool _nextEpisodeCheckpointPending = false;
  PlayerHandle? _attemptHandle;
  int _openGeneration = 0;
  int _openedGeneration = 0;
  int _qn = _defaultQn;

  /// The definition actually opened. The request names the whole ladder and
  /// this number says which rung of it the episode is playing on, so the menu
  /// checks what is on the screen rather than what was asked for.
  int _openedQn = _defaultQn;
  String? _openedLabel;

  /// The quality picker's box; the bar's panel language hangs from it.
  final GlobalKey _qualityAnchor = GlobalKey();
  final GlobalKey _speedAnchor = GlobalKey();

  /// The bar's box; the panel host measures its card against it.
  /// The volume the picture's gestures are setting, shown as the shared
  /// HUD chip while it moves — the room's own feedback, one gesture
  /// learned once (the hongguo page's chip).
  double? _volumeHud;
  Timer? _volumeHudTimer;

  final GlobalKey _barAnchor = GlobalKey();

  /// The episodes catalogue's chip: the cluster's list button, whose panel
  /// hangs centred above the pill.
  final GlobalKey _episodesAnchor = GlobalKey();
  final GlobalKey _currentEpisodeKey = GlobalKey();
  final GlobalKey _playerKey = GlobalKey(debugLabel: 'vod-season-player');

  /// The bar panel standing now; a tap anywhere else puts it away.
  String? _openPanel;

  /// The episodes catalogue's cached subtree, keyed on the catalogue's own
  /// inputs. The stage rebuilds on every transport tick, and a long season's
  /// catalogue rebuilt per tick janks the very playback it lists over; the
  /// rows read only the episodes list, the playing row and the locale, so
  /// reusing the subtree across ticks changes nothing the panel shows.
  PlayerOverlayPanel? _episodesPanelCache;
  List<VodEpisode>? _episodesPanelCacheEpisodes;
  VodEpisode? _episodesPanelCacheCurrent;

  /// The watching lock, the room's own rule: locked, the strip, the bar and
  /// the picture's gestures all stand down, and the unlock pill on the
  /// picture's right edge is the only thing left to press.
  bool _locked = false;

  /// The pointer's answers: the chip a gesture left on the picture, the sound
  /// and the rate a drag or a hold is setting, and the bar's own patience. The
  /// archive page keeps the same shapes, so the same finger means the same
  /// thing in both halves of the station.
  VodGestureKind? _gestureKind;
  String? _gestureValue;
  String? _gestureNote;
  Timer? _gestureTimer;
  bool _controlsVisible = true;
  bool _controlsFocused = false;

  /// Whether keys drove the page last: a key press says so, a pointer press
  /// takes it back. The focus a click parks on the control it hit is no
  /// walk — a bar held by it would never fold for a viewer at the mouse (the
  /// video page's own rule).
  bool _keysDriving = false;

  /// Keys reach the page through the focus chain only until a shortcut
  /// handles one; the global handler sees every press, handled or not.
  bool _keyTap(KeyEvent event) {
    if (event is KeyDownEvent) _keysDrive(true);
    return false;
  }

  /// The bars' idle clock, the shared shape every playback surface keeps
  /// (`ChromeAutoHide`): armed on wake, held by the states that must keep
  /// the bars up, fired only if those states still hold at the end. The
  /// delay is the viewer's own rest length; its zero is 常显.
  late final ChromeAutoHide _autoHide = ChromeAutoHide(
    holds: () =>
        _isTv ||
        (_controlsFocused && _keysDriving) ||
        _openPanel != null ||
        _error != null ||
        !(_transport?.isPlaying ?? false),
    delay: () => Duration(seconds: ref.read(modulePlaybackSettingsProvider(PlayerModule.vod)).controlsAutoHideSeconds),
    onHide: () => setState(() => _controlsVisible = false),
  );
  double _volume = 1;
  double _speed = 1;
  double _dragVolume = 1;
  bool _speedHeld = false;
  double _speedBeforeHold = 1;

  /// The drag's resting write: the store gets the value the gesture ends
  /// on, not every frame of it (the video page's own volume rule).
  Timer? _volumeSaveTimer;
  bool _volumeTouched = false;

  /// The module's remembered sound: the page's own handle on it, so the
  /// dispose flush writes through the same notifier the drags did.
  late final ModulePlaybackSettingsController _moduleSettings;

  /// The screen's brightness the left half of the picture adjusts, where the
  /// display will take the write.
  final ScreenBrightnessService _screenBrightness = const PlatformScreenBrightnessService();
  bool? _brightnessWritable;
  ScreenBrightnessScope _brightnessScope = ScreenBrightnessScope.application;
  double _brightness = 100;
  double _dragBrightness = 100;
  bool _dragIsBrightness = false;

  /// The horizontal drag: where it started, how far it has walked, and where
  /// that stands, so the release seeks once rather than on every frame.
  Duration? _scrubFrom;
  double _scrubWalked = 0;
  double? _scrubSeconds;

  /// The keyboard's step, which grows while the key keeps coming.
  double _seekStep = 5;
  DateTime? _lastSeekKey;

  /// What a double tap on either side of the picture steps over.
  static const double _doubleTapStep = 10;

  /// The countdown before the episode after this one opens, so the step
  /// forward can be stopped while it is still a plan.
  int _countdown = 0;
  Timer? _countdownTimer;

  /// Whether the end of the episode has already been acted on.
  bool _finished = false;

  /// The ending the station marks for the episode on the picture, where the
  /// skip switch ends it for the viewer (a posted archive has only the
  /// viewer's own marks).
  Duration? _officialEndingStart;

  /// Whether that ending has already run the finish action: the ticks
  /// between the trigger and the engine landing on its last frame must not
  /// read as a rewatch.
  bool _officialEndingParked = false;
  bool _seasonCompleted = false;
  PlayerHandle? _handle;
  StreamSubscription<PlayerTransportState>? _transportSub;
  StreamSubscription<PlayerAdapterEvent>? _eventSub;
  StreamSubscription<void>? _geometrySub;

  /// The last moment the continue checkpoint's seconds were written; the
  /// picture's ticks arrive far faster than a preference write should.
  DateTime _lastPositionSave = DateTime(0);

  /// The picture's own shape, followed from the engine's geometry: the
  /// stage sizes itself to the episode, not to a hardcoded 16:9 that
  /// letterboxes a vertical episode wrong on a portrait phone.
  double _aspectRatio = 16 / 9;
  PlayerTransportState? _transport;

  /// The wall clock the last engine state landed at: the bar walks the
  /// position forward from here between reports, so a report that lands
  /// late never parks the thumb while the picture runs on.
  DateTime _transportAt = DateTime.now();

  /// The bar's quarter-second walking beat (see [_onBarTick]).
  Timer? _barTicker;
  String? _error;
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
  bool _disposed = false;
  bool _autoOpened = false;
  double? _dragSeconds;

  /// The picture's background rule, the video page's own gate: whether
  /// leaving the app keeps the episode playing, and how it comes back.
  BackgroundPlaybackGate? _backgroundGate;
  PlayerId? _backgroundPausedHandle;

  /// The window's observer, kept for `dispose` where the provider scope may
  /// already be gone.
  AppRouteObserver? _routeObserver;
  ModalRoute<void>? _route;
  bool _routeCovered = false;
  int _routeCoverDepth = 0;

  /// The covers still standing over this page, innermost first: whether each
  /// one was counted — an opaque route, another page — or left alone, a panel
  /// or a dialog laid over the picture (the video page's own ledger).
  final List<bool> _routeCoverCounted = [];
  bool _routeResumeWhenReady = false;
  bool _routeAutoplayRequested = false;
  PlayerId? _routePausedHandleId;
  Future<void>? _routePause;
  int _routePauseGeneration = 0;

  /// The sleep timer's word once it has fired: every re-open of the
  /// picture stays silent until the viewer's own play press lifts it
  /// (the video page's same flag).
  bool _sleepStopped = false;

  /// This page's handle on the window-level timer, captured for the
  /// dispose that must outrun `ref` (the video page's same capture).
  late final SleepTimerController _sleepTimerNotifier;

  // Captured while the page is alive; `ref` is refused by the time dispose
  // runs, and the leaving page must still exit its presentation mode and
  // release its handle.
  late final RoomPresentationController _presentationNotifier;

  /// Cached in [initState]: Riverpod 3 refuses `ref` reads once the element
  /// is unmounting, and a dispose that throws there leaks the playing
  /// engine and every stream subscription it never got to cancel.
  late final AudioArbiterController _audioArbiter;
  late final PlayerKernel _kernel;

  /// The continue checkpoint's writer, captured for the same reason: the
  /// leaving page's last position lands after `ref` has stopped answering.
  late final VodSeasonProgressController _progressNotifier;

  /// The client the station's heartbeat reports through, captured for the
  /// same dispose-side reason: the leaving page's last report lands after
  /// `ref` has stopped answering.
  late final BilibiliVodClient _vodClient;

  /// The last heartbeat the station's history was told of: one report at
  /// most every fifteen seconds, the cadence the reference client keeps.
  DateTime _lastHeartbeat = DateTime(0);

  /// The season detail as plain data, followed through a manual listener:
  /// `_savePosition` names its episode ladder by it, also on the way out.
  VodSeasonDetail? _seasonDetail;

  /// The presentation mode, followed through a manual listener for the same
  /// reason: the leaving page reads its own field, not `ref`.
  PresentationMode _presentationMode = PresentationMode.normal;

  /// Whether a presentation mode is standing at all — the leave's gate is
  /// `!= normal`, not `modeOwnsWindow`: on a phone that last answers false
  /// for the system's PiP, so back would pop the page and the dispose right
  /// behind it would kill the window and the engine under it. First back
  /// folds the picture in, second leaves (the hongguo page's rule, one
  /// ladder on every replay page).
  bool get _modeStanding => ref.read(roomPresentationProvider) != PresentationMode.normal;
  bool get _effectivelyMuted => _muted || _globalMute;

  _SeasonMediaIdentity _identityOf(VodEpisode episode) =>
      (seasonId: widget.seasonId, episodeId: episode.id, cid: episode.cid, aid: episode.aid);

  VodEpisode? _episodeOf(_SeasonMediaIdentity? identity) {
    if (identity == null) return null;
    for (final episode in _seasonDetail?.episodes ?? const <VodEpisode>[]) {
      if (_identityOf(episode) == identity) return episode;
    }
    return null;
  }

  /// The caption the capsule over the picture names: the season's word and
  /// the episode playing — the small window's identity line, carried to the
  /// page's own strip. Either half may be missing before its answer lands.
  String get _capsuleTitle {
    final season = _seasonDetail?.title;
    final episode = _episodeOf(_openedIdentity) ?? _episode;
    final episodeTitle = episode?.title;
    if (episodeTitle == null || episodeTitle.isEmpty) return season ?? '';
    if (season == null || season.isEmpty) return episodeTitle;
    return '$season · $episodeTitle';
  }

  /// The shell's own title bar, the video page's arrangement: the way back
  /// and the episode's line above the stage, the picture keeping its surface
  /// clean. The verbs' window seat rides the row's end — the small picture,
  /// the rail's fold where the rail stands, and the more container carrying
  /// the picture verbs the row has no room for.
  Widget _seasonAppBar(BuildContext context, VodSeasonDetail detail, Translations t) {
    final tv = ref.watch(adaptiveDeviceProvider).isTv;
    final barHeight = tv ? 56.0 : kWatchTopBarHeight;
    // The shell's own verdict on the shape: the switch stands where the rail
    // it folds does.
    final wideShape = WatchShape.of(context).wide;
    final pipReady = _playableHandle != null && ref.read(roomPresentationProvider.notifier).pipAvailable();
    final buttonSize = tv ? 48.0 : 34.0;
    const ink = OnVideoColors.foreground;
    final episode = _episodeOf(_openedIdentity) ?? _episode;
    final title = (episode?.title ?? detail.title).trim();
    return StageTopBar(
      height: barHeight,
      title: Text(title.isEmpty ? t.common.moduleVod : title),
      // The window's keys live in the app's own strip above the page, the
      // room's arrangement; the bar carries the page's verbs alone.
      showCaptionControls: false,
      onBack: () {
        _wake();
        _leave();
      },
      actions: [
        if (pipReady)
          WindowCaptionButton(
            semanticLabel: t.player.pipOn,
            icon: DsIcons.pictureInPicture,
            size: buttonSize,
            ink: ink,
            onPressed: () {
              _wake();
              unawaited(_togglePip());
            },
          ),
        if (wideShape)
          WindowCaptionButton(
            semanticLabel: _railOpen ? t.common.previewCollapseList : t.common.previewExpandList,
            icon: _railOpen ? DsIcons.panelRightClose : DsIcons.panelRightOpen,
            size: buttonSize,
            ink: ink,
            onPressed: () {
              _wake();
              _setRailOpen(!_railOpen);
            },
          ),
        WindowCaptionButton(
          semanticLabel: t.common.more,
          icon: DsIcons.ellipsis,
          size: buttonSize,
          ink: ink,
          onPressed: () {
            _wake();
            unawaited(
              showPlayerMoreContainer(
                context,
                content: (context, {required labeled}) => _seasonMoreContent(context.t, includePictureActions: true),
              ),
            );
          },
        ),
      ],
    );
  }

  /// Only a successfully opened source may answer transport controls. The
  /// handle being switched is deliberately absent from this path.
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
    _transportSub = null;
    _eventSub = null;
    _geometrySub = null;
  }

  void _releaseHandle(PlayerHandle handle) {
    unawaited(silencePlayer(handle));
    unawaited(_kernel.release(handle.id));
  }

  @override
  void initState() {
    super.initState();
    // The bar's walking clock: a quarter-second beat that keeps the thumb
    // and the clock reading while the episode plays, even where the
    // engine's reports arrive late (see [_episodePosition]). The beat
    // stands down everywhere the report-fed rebuilds already run.
    _barTicker = Timer.periodic(const Duration(milliseconds: 250), _onBarTick);
    HardwareKeyboard.instance.addHandler(_keyTap);
    _presentationNotifier = ref.read(roomPresentationProvider.notifier);
    _audioArbiter = ref.read(audioArbiterProvider.notifier);
    // The sleep timer must stop this cinema, not some global notion of one:
    // a timer armed with no player alive (the settings' ASMR dialog) dies
    // here — this page owns the fire now and inherits no leftover.
    _sleepTimerNotifier = ref.read(sleepTimerProvider.notifier);
    scheduleMicrotask(() => _sleepTimerNotifier.start(null));
    _sleepTimerNotifier.setOnFire(_onSleepFire);
    _kernel = ref.read(playerKernelProvider);
    _progressNotifier = ref.read(vodSeasonProgressProvider.notifier);
    _vodClient = ref.read(vodClientProvider);
    ref.listenManual(roomPresentationProvider, (_, next) => _presentationMode = next, fireImmediately: true);
    ref.listenManual(
      vodSeasonDetailProvider(widget.seasonId),
      (_, next) => _seasonDetail = next.value,
      fireImmediately: true,
    );
    // The station's opening quality, with the cinema's own floor: 720P is the
    // progressive endpoint's ceiling, not a PGC rendition's. An automatic
    // ask (qn=0, the default) has no tier of its own — it reads the ladder
    // ask itself, so the top rendition the answer carries is the one that
    // plays, whatever the session reaches.
    final setting = ref.read(vodQualityProvider).qn;
    _qn = setting <= 0
        ? BilibiliVodClient.ladderQuality
        : setting < _defaultQn
        ? _defaultQn
        : setting;
    // The sound and rate the picture starts with, and whether this display
    // will take a brightness write at all.
    _moduleSettings = ref.read(modulePlaybackSettingsProvider(PlayerModule.vod).notifier);
    _volume = ref.read(modulePlaybackSettingsProvider(PlayerModule.vod)).volume;
    _speed = ref.read(vodPlaybackSettingsProvider).speed.value;
    _globalMute = ref.read(playbackSettingsProvider).globalMute;
    _floatWindowOn = ref.read(playbackSettingsProvider).floatWindow;
    ref.listenManual(playbackSettingsProvider, (_, next) => _floatWindowOn = next.floatWindow);
    _primaryWindow = ref.read(isPrimaryWindowProvider);
    _kernelBackendId = ref.read(playerKernelBackendProvider).id;
    // The background rule the video page plays by: the gate decides whether
    // leaving the app pauses this picture, and what resumes it.
    WidgetsBinding.instance.addObserver(this);
    _backgroundGate = BackgroundPlaybackGate(
      backgroundEnabled: () => ref.read(playbackSettingsProvider).backgroundPlay,
      shouldPause: () {
        final presentation = _presentationMode;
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
          !(_transport?.isPlaying ?? false),
      resume: () async {
        _backgroundPausedHandle = null;
        await _playableHandle?.play();
      },
    );
    unawaited(_syncBrightness());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _backgroundGate?.handleLifecycle(state);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A locale flip re-reads the catalogue's strings; drop the cache.
    _episodesPanelCache = null;
    final route = ModalRoute.of(context);
    if (route is! ModalRoute<void> || identical(route, _route)) return;
    if (_route != null) _routeObserver?.unsubscribe(this);
    _route = route;
    final observer = ref.read(routeObserverProvider);
    _routeObserver = observer;
    observer.subscribe(this, route);
  }

  /// Another page covers this one (a related title, a menu page): the picture
  /// pauses rather than playing under it — the archive page's own rule.
  ///
  /// A panel or a dialog laid over the page is not another page — the jump
  /// box, the share panel, every confirm — and the picture plays on under
  /// them, as it does on the archive page.
  @override
  void didPushNext() {
    final route = _route;
    final covering = route == null ? null : _routeObserver?.coveringOf(route);
    final overlay = covering != null && !covering.opaque;
    _routeCoverCounted.add(!overlay);
    if (overlay) return;
    _routeCoverDepth++;
    _routeCovered = true;
    if (_routeCoverDepth != 1) return;
    final generation = ++_routePauseGeneration;
    final handle = _playableHandle;
    if (handle == null || _routePausedHandleId != null || !(_transport?.isPlaying ?? false)) return;
    _routePausedHandleId = handle.id;
    _routePause = handle.pause().catchError((Object _) {
      if (_routePauseGeneration == generation) _routePausedHandleId = null;
    });
  }

  @override
  void didPopNext() {
    // The cover that just left: an overlay's departure leaves the page as it
    // was.
    final counted = _routeCoverCounted.isEmpty || _routeCoverCounted.removeLast();
    if (!counted) return;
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
    final opening = pausedHandleId == null && (_opening || handle == null);
    _routeCovered = false;
    _routeResumeWhenReady = opening && _routeAutoplayRequested && !_sleepStopped;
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
    if (!mounted ||
        _disposed ||
        generation != _routePauseGeneration ||
        !identical(handle, _playableHandle) ||
        _sleepStopped ||
        (_transport?.isPlaying ?? false)) {
      return;
    }
    try {
      final coverDepth = _routeCoverDepth;
      await handle.play();
      if (generation != _routePauseGeneration && _routeCoverDepth > coverDepth) await handle.pause();
    } on Object {
      // Returning to the page does not turn a refused play into a page failure.
    }
  }

  /// The page's hold on the app's sound: playing an episode hushes a live
  /// window or the music the viewer left running.
  void _holdSound() {
    unawaited(
      ref
          .read(audioArbiterProvider.notifier)
          .claim(
            AudioOwner(AudioOwnerKind.vod, 'vod-season:${widget.seasonId}'),
            () => Future<void>.value(_playableHandle?.pause()),
          ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _barTicker?.cancel();
    // The timer's fire belongs to the page that armed it: detach the
    // callback and stand the countdown down before the release sequence.
    // The slot is one callback on the app-scope timer, and a page this one
    // replaced arms its own before this late dispose runs — only take the
    // slot down when it still holds this page's word.
    if (_sleepTimerNotifier.isOnFire(_onSleepFire)) {
      _sleepTimerNotifier.setOnFire(null);
    }
    scheduleMicrotask(() => _sleepTimerNotifier.start(null));
    _autoHide.dispose();
    // 返回时悬浮播放，the video pages' share of the live room's rule: a
    // playing episode leaves into the in-app mini window instead of dying,
    // and this page's engine is torn down right behind the handoff.
    if (_floatOnExitReady()) unawaited(_floatOnExit());
    final handle = _handle ?? _attemptHandle;
    _handle = null;
    _attemptHandle = null;
    // The steps this method once ran ahead of the release — the arbiter read,
    // the position write, the presentation exit — could throw, and a dispose
    // that throws skips its tail: the episode kept sounding with nothing left
    // on screen to stop it. So the release is the one step nothing above it
    // gets a vote on: the earlier work runs guarded, and the release itself
    // rides the finally.
    try {
      _audioArbiter.release(AudioOwner(AudioOwnerKind.vod, 'vod-season:${widget.seasonId}'));
      // The page's last position lands through the captured writer and
      // ladder; no `ref` read below this line.
      _savePosition(force: true);
      // The video page's own gate: a phone's system PiP window survives the
      // handle it points at unless the page leaves the mode on its way out —
      // `modeOwnsWindow` answers false there and would leave it floating.
      if (handle != null && _presentationMode != PresentationMode.normal) {
        unawaited(_presentationNotifier.exit(handle.id));
      }
    } on Object catch (error, stackTrace) {
      vodSeasonLog.error(
        'teardown steps ahead of the release threw',
        fields: {'seasonId': '${widget.seasonId}'},
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      // The player goes quiet before anything else: the route's leave
      // animation runs while the release's queue drains, and the episode must
      // not be heard over the page the viewer returned to. Everything the
      // leaving page needs was captured while it was alive.
      if (handle != null) {
        unawaited(silencePlayer(handle));
        unawaited(_kernel.release(handle.id));
      }
    }
    _routePauseGeneration++;
    _routeCovered = false;
    _routeCoverDepth = 0;
    _routeCoverCounted.clear();
    _routeResumeWhenReady = false;
    _routeAutoplayRequested = false;
    if (_route != null) _routeObserver?.unsubscribe(this);
    _route = null;
    try {
      WidgetsBinding.instance.removeObserver(this);
      HardwareKeyboard.instance.removeHandler(_keyTap);
      _backgroundGate?.dispose();
      _backgroundGate = null;
      _gestureTimer?.cancel();

      _volumeHudTimer?.cancel();
      _countdownTimer?.cancel();
      // A drag still resting when the page leaves: the resting value is
      // what the module should remember. Untouched sessions write nothing
      // (the video page's own dispose carries the same flush).
      _volumeSaveTimer?.cancel();
      if (_volumeTouched) {
        unawaited(_moduleSettings.setVolume(_volume));
      }
      _clearTransportSubscriptions();
      _railDoorFocus.dispose();
      _railCloseFocus.dispose();
    } finally {
      super.dispose();
    }
  }

  Future<void> _openEpisode(VodEpisode episode, {int? qn, Duration? resumeFrom}) async {
    if (!mounted || _disposed) return;
    // A pick made while another source is opening is intent, not noise: keep
    // only the newest one and drain it after the current attempt settles.
    _pendingEpisode = (episode: episode, qn: qn, resumeFrom: resumeFrom);
    if (_opening) return;
    await _drainEpisodeOpens();
  }

  Future<void> _drainEpisodeOpens() async {
    while (mounted && !_disposed && _pendingEpisode != null) {
      final intent = _pendingEpisode!;
      _pendingEpisode = null;
      final episode = intent.episode;
      _requestedEpisode = episode;
      _nextEpisodeCheckpointPending = false;
      // Checkpoint the source that actually reported a transport before its
      // identity is cleared; the requested episode has not opened yet. The
      // save must read before the open generation steps: its own guard
      // (_openedGeneration != _openGeneration) would refuse a write issued
      // after the bump.
      _savePosition(force: true);
      final generation = ++_openGeneration;
      final fallback = _episodeOf(_openedIdentity) ?? _episode;
      _seasonCompleted = false;
      final detail = ref.read(vodSeasonDetailProvider(widget.seasonId)).value;
      final index = detail?.episodes.indexOf(episode) ?? -1;
      VodSeasonProgress? checkpoint;
      for (final entry in ref.read(vodSeasonProgressProvider)) {
        if (entry.seasonId == '${widget.seasonId}') {
          checkpoint = entry;
          break;
        }
      }
      final Duration? from;
      if (intent.resumeFrom != null) {
        from = intent.resumeFrom;
      } else if (checkpoint != null && checkpoint.episodeIndex == index && (checkpoint.positionSeconds ?? 0) > 5) {
        // A checkpoint a breath from the end is a finished episode the end
        // event never marked: resuming there lands on the tail and reads the
        // finish again (a pause-on-finish viewer could not even rewatch).
        // The length is known only when the source gave one; without it the
        // checkpoint stands.
        final seconds = checkpoint.positionSeconds!.round();
        final duration = episode.duration;
        final nearEnd = duration != null && Duration(seconds: seconds) >= duration - const Duration(seconds: 30);
        from = nearEnd ? null : Duration(seconds: seconds);
      } else {
        from = null;
      }
      final want = intent.qn ?? _qn;
      _qn = want;
      // The opening the station marks, stepped over only where the viewer
      // asked for openings to be skipped and no saved position stands.
      final openingEnd = episode.openingEnd;
      final skipOpening =
          openingEnd != null &&
              openingEnd > const Duration(seconds: 5) &&
              from == null &&
              ref.read(vodPlaybackSettingsProvider).skipHeadTail
          ? openingEnd
          : null;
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
      _officialEndingStart = episode.endingStart;
      _officialEndingParked = false;
      _clearTransportSubscriptions();
      // Retire the old source before any network wait. Reusing it here leaves
      // the previous episode audible when the next source fails to open.
      if (previous != null) _releaseHandle(previous);
      _resetScrub();
      _cancelCountdown();
      _gestureTimer?.cancel();
      setState(() {
        _opening = true;
        _episode = episode;
        _play = null;
        _silent = false;
        _transport = null;
        _dragSeconds = null;
        _error = null;
        _finished = false;
        _officialEndingParked = false;
        _openedQn = want;
        _openedLabel = null;
        _aspectRatio = 16 / 9;
        _openPanel = null;
        _gestureKind = null;
        _gestureValue = null;
        _gestureNote = null;
        _speedHeld = false;
        _speedBeforeHold = _speed;
      });
      if (!_isCurrentGeneration(generation)) return;
      try {
        final appClient = ref.read(vodAppClientProvider);
        VodPlayInfo info;
        if (ref.read(vodPlaybackSettingsProvider).apiType == VodApiType.app && appClient != null) {
          try {
            // The app interface answers a viewer without the membership at
            // 720P where the web player serves 1080P: where its ladder stops
            // there, the web door has the next word and the wider ladder plays.
            final web = ref.read(vodClientProvider);
            info = await widenAppLadder(
              () => appClient.playPgc(epid: episode.id, cid: episode.cid),
              web: () => web.pgcPlay(episodeId: episode.id, cid: episode.cid, aid: episode.aid).timeout(_kFetchTimeout),
            );
          } on Object {
            info = await ref
                .read(vodClientProvider)
                .pgcPlay(episodeId: episode.id, cid: episode.cid, aid: episode.aid)
                .timeout(_kFetchTimeout);
          }
        } else {
          info = await ref
              .read(vodClientProvider)
              .pgcPlay(episodeId: episode.id, cid: episode.cid, aid: episode.aid)
              .timeout(_kFetchTimeout);
        }
        if (!_isCurrentGeneration(generation)) return;
        final handle = await _kernel.create(
          // The page's own volume and mute ride the opening config: a short
          // blip at the engine's default can escape before the post-open set
          // lands (the video page's own opening config). The kernel's
          // recovery ladder stands down on this handle for the same reason
          // it does there: an adapter error would otherwise have two
          // healers racing — the kernel's same-URL reopen and this page's
          // DASH ladder — and the kernel's captured position reads as zero
          // once the stream has already stopped, so a winning reopen would
          // restart the episode from the head. This page holds the last
          // good position itself and heals end to end.
          config: PlayerConfig(name: 'vod-pgc', volume: _volume, muted: _effectivelyMuted, enableRecovery: false),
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
        FloatingVideoWindow.dismiss();
        await handle.applyEngineOptions(
          playerStoredEngineOptions(
            hardwareDecoding: ref.read(playbackSettingsProvider).hardwareDecoding,
            tuning: ref.read(playerTuningProvider),
            proxy: ref.read(playerProxyProvider),
            preset: ref.read(modulePlayerPresetsProvider)[PlayerModuleScope.vod],
          ),
        );
        await handle.setMute(muted: _effectivelyMuted);
        // The gate stands before the next _holdSound, not after it: a page
        // closed mid-open has no ref left, and _holdSound's read would
        // turn the page's own departure into a misleading "episode open
        // failed" verdict.
        if (!_isCurrentGeneration(generation)) return;
        final picture = vodDashVideoOf(info, maxQuality: want);
        _openedQn = picture?.quality ?? info.servedQuality ?? want;
        _openedLabel = vodQualityLabel(info, _openedQn) ?? info.quality;
        final dash = vodDashSourceOf(info, maxQuality: want);
        _holdSound();
        await handle.setMute(muted: _effectivelyMuted);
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
              final muxed = await _openMuxedEpisode(
                handle,
                episode,
                generation,
                autoPlay: !_sleepStopped && !_routeCovered,
              );
              if (muxed == null || !_isCurrentGeneration(generation)) return;
              info = muxed;
            }
          }
        } else {
          await handle.open(_episodeSource(info, episode), autoPlay: !_sleepStopped && !_routeCovered);
        }
        if (!_isCurrentGeneration(generation)) return;
        await handle.setVolume(_volume);
        await handle.setMute(muted: _effectivelyMuted);
        await handle.setRate(_speed);
        // Any real position follows the viewer: the checkpoint's own
        // near-zero floor is a separate, deliberate gate — this ask is a
        // quality switch's captured clock, and dropping it restarts the
        // episode at 0:00 under the viewer's finger.
        if (from != null && from > Duration.zero) {
          await handle.seek(from);
        } else if (skipOpening case final end?) {
          await handle.seek(end);
        }
        if (!_isCurrentGeneration(generation)) return;
        await _settleRouteAutoplay(handle);
        if (!_isCurrentGeneration(generation)) return;
        // The identity is published only after the source and its opening
        // options succeeded. Every control and checkpoint reads this identity.
        _openedIdentity = _identityOf(episode);
        _openedGeneration = generation;
        _attemptHandle = null;
        setState(() {
          _play = info;
          _silent = info.silent;
          _opening = false;
        });
        if (_dashAudioFallbackPending) unawaited(_fallbackDashAudio(handle, generation));
        if (detail != null && index >= 0) {
          unawaited(
            ref
                .read(vodSeasonProgressProvider.notifier)
                .save(
                  seasonId: '${widget.seasonId}',
                  title: detail.title,
                  cover: detail.coverUrl,
                  episodeIndex: index,
                  total: detail.episodes.length,
                  positionSeconds: from == null ? null : from.inMilliseconds / 1000,
                ),
          );
        }
        _wake();
      } on Object catch (failure) {
        // The main open path is the one that fails most (the fetch, the
        // engine create, the source open); the surface's generic sentence
        // is the only word it leaves, so the trace starts here.
        vodSeasonLog.warning('episode open failed', fields: {'seasonId': '${widget.seasonId}', 'error': '$failure'});
        final stale = _attemptHandle ?? _handle;
        _handle = null;
        _attemptHandle = null;
        _openedIdentity = null;
        _openedGeneration = 0;
        _clearTransportSubscriptions();
        if (stale != null) _releaseHandle(stale);
        if (!mounted || _disposed) return;
        setState(() {
          _episode = fallback;
          _opening = false;
          _play = null;
          _silent = false;
          _transport = null;
          _dragSeconds = null;
          _openedLabel = null;
          _error = _episodeFailureWord(failure);
        });
      }
    }
  }

  /// The continue checkpoint's seconds: written at most once every few
  /// seconds while the picture plays, and once more on the way out. The
  /// open-time write names the ladder's position; this one adds the
  /// where within the episode.
  void _savePosition({bool force = false, Duration? positionOverride, bool markDone = false}) {
    // The next episode's zero-second checkpoint owns the archive until it opens.
    if (_nextEpisodeCheckpointPending) return;
    final episode = _episodeOf(_openedIdentity);
    final transport = _transport;
    if (episode == null || transport == null || _openedGeneration != _openGeneration) return;
    // The transport mirror can carry a zero duration for a composite DASH
    // source (the engine's one-shot duration event lands during the audio
    // attach and is swallowed — the video page's checkpoint carries the
    // same note); the episode's own length stands in.
    final total = _durationOf(transport).inMilliseconds;
    // The floating mini window hands its last second over on the way out;
    // this page's own transport stopped at the handoff, so the override
    // is the only record of what the window played since.
    final position = positionOverride?.inMilliseconds ?? transport.position.inMilliseconds;
    if (total <= 0 || position <= 0) return;
    final now = DateTime.now();
    if (!force && now.difference(_lastPositionSave) < const Duration(seconds: 5)) return;
    _lastPositionSave = now;
    // [episode] came out of this very list ([_episodeOf] walks
    // [_seasonDetail?.episodes]), so the detail is present and the index is
    // found by construction.
    final detail = _seasonDetail!;
    final index = detail.episodes.indexOf(episode);
    unawaited(
      _progressNotifier.save(
        seasonId: '${widget.seasonId}',
        title: detail.title,
        cover: detail.coverUrl,
        episodeIndex: index,
        total: detail.episodes.length,
        positionSeconds: position / 1000,
        completed: markDone || _seasonCompleted,
      ),
    );
    // The station's own history learns of this episode only through the
    // heartbeat — the season shape (type 4) that names the episode and its
    // series — at most one every fifteen seconds, one more on the forced
    // exits. A guest or a refused report stays quiet.
    if (force || now.difference(_lastHeartbeat) >= const Duration(seconds: 15)) {
      final cid = episode.cid;
      if (cid != null && cid > 0) {
        _lastHeartbeat = now;
        unawaited(
          _vodClient.reportHeartbeat(
            cid: cid,
            playedTime: position ~/ 1000,
            aid: episode.aid,
            isSeason: true,
            epid: episode.id,
            seasonId: widget.seasonId,
          ),
        );
      }
    }
  }

  /// The share of the range one arrow key or wheel step takes, the figure the
  /// 画质与音频 setting owns.
  double get _volumeStep => ref.read(playbackSettingsProvider).volumeWheelStepPercent / 100;

  void _nudgeUp() => _nudge(_volumeStep);

  void _nudgeDown() => _nudge(-_volumeStep);

  void _nudge(double delta) {
    final next = (_volume + delta).clamp(0.0, 1.0);
    _wake();
    _showVolumeHud(next);
    unawaited(_setVolume(next));
  }

  /// One step along the station's own rate ladder, the keyboard's way through
  /// it: the choices the archive page's panel lists, walked in [direction].
  Future<void> _stepSpeed(int direction) async {
    if (_playableHandle == null) return;
    const choices = VodSpeedChoice.values;
    final current = choices.indexOf(VodSpeedChoice.nearest(_speed));
    final next = (current + (direction > 0 ? 1 : -1)).clamp(0, choices.length - 1);
    if (choices[next] == choices[current]) return;
    _showGesture(VodGestureKind.speed, choices[next].label);
    await _setSpeed(choices[next].value);
  }

  /// The quality button's own name: the word for the control, plus the
  /// definition the episode is actually playing on. An icon-only button says
  /// which thing it tunes; without this it never says what it is set to.
  String _qualityMenuLabel(Translations t) {
    final label = _openedLabel;
    if (label == null || label.isEmpty) return t.player.quality;
    return '${t.player.quality} · $label';
  }

  /// The pointer's vocabulary over the picture, and the episode steps it
  /// names. These are the archive page's shapes on purpose: the same finger
  /// should mean the same thing in both halves of the station, and a page that
  /// invents its own gestures teaches the viewer twice.

  /// Brings the chrome back and starts it settling away again.
  void _wake() {
    if (mounted && !_controlsVisible) setState(() => _controlsVisible = true);
    _autoHide.schedule();
  }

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

  void _togglePanel(String panel) {
    final opening = _openPanel != panel;
    if (opening && panel == 'speed' && _playableHandle == null) return;
    setState(() => _openPanel = opening ? panel : null);
    if (opening) {
      _autoHide.cancel();
      if (panel == 'episodes') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _openPanel != 'episodes') return;
          final target = _currentEpisodeKey.currentContext;
          if (target == null) return;
          Scrollable.ensureVisible(
            target,
            alignment: 0.35,
            duration: PlMotion.of(context).move,
            curve: PlMotion.of(context).moveCurve,
          );
        });
      }
    } else {
      _autoHide.schedule();
    }
  }

  void _closePanel() {
    if (_openPanel == null) return;
    setState(() => _openPanel = null);
    _autoHide.schedule();
  }

  /// The episodes catalogue's panel, cached across the stage's transport
  /// ticks: a tick rebuilds the page, and a long season's catalogue rebuilt
  /// per tick janks the very playback it lists over. Every row reads only
  /// the catalogue's own inputs — the episodes list, the playing row, the
  /// locale — so reusing the subtree changes nothing the panel shows, and
  /// [_currentEpisodeKey] keeps pointing at the lit row for [_togglePanel]'s
  /// scroll-to-playing.
  PlayerOverlayPanel _episodesCatalogue() {
    final episodes = _seasonDetail?.episodes ?? const <VodEpisode>[];
    final current = _episode;
    final cached = _episodesPanelCache;
    if (cached != null &&
        identical(_episodesPanelCacheEpisodes, episodes) &&
        identical(_episodesPanelCacheCurrent, current)) {
      return cached;
    }
    final t = context.t;
    final panel = PlayerOverlayPanel(
      title: t.vod.episodes,
      children: [
        if (episodes.length > 1)
          PlayerPanelOption(
            label: t.vod.episodesJump,
            selected: false,
            onPressed: () {
              _closePanel();
              unawaited(_jumpEpisode());
            },
          ),
        for (final episode in episodes)
          PlayerPanelOption(
            key: current != null && episode.id == current.id ? _currentEpisodeKey : null,
            label: episode.title.isEmpty ? t.vod.episodeNo(index: episode.index) : episode.title,
            detail: episode.title.isEmpty ? null : t.vod.episodeNo(index: episode.index),
            selected: current != null && episode.id == current.id,
            onPressed: () {
              _closePanel();
              unawaited(_openEpisode(episode));
            },
          ),
      ],
    );
    _episodesPanelCache = panel;
    _episodesPanelCacheEpisodes = episodes;
    _episodesPanelCacheCurrent = current;
    return panel;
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

  /// A playing episode lets its bars down after a moment's rest; a paused one
  /// keeps them, because a stopped picture has nothing else to read.
  /// Whether this display is the TV form factor: its chrome never hides on
  /// idle, the room's keepControls rule — the remote's focus walk is the
  /// only way through the bar, and a bar that folds under a focused button
  /// strands the walk.
  bool get _isTv => ref.read(adaptiveDeviceProvider).isTv;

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

  /// Asks the display what it will take; a display that will not write has no
  /// brightness half, so that half stays the volume.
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
      if (mounted) setState(() => _brightnessWritable = false);
    }
  }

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
      final next = (_dragBrightness - delta / 2.2).clamp(0.0, 100.0);
      _dragBrightness = next;
      _showGesture(VodGestureKind.brightness, '${next.round()}%');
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

  void _wheelVolume(double delta) {
    if (_playableHandle == null) return;
    final step = ref.read(playbackSettingsProvider).volumeWheelStepPercent / 100;
    final next = (_volume + (delta > 0 ? -step : step)).clamp(0.0, 1.0);
    _showVolumeHud(next);
    unawaited(_setVolume(next));
  }

  Future<void> _setVolume(double value) async {
    final handle = _playableHandle;
    if (handle == null) return;
    setState(() {
      _volume = value;
      _volumeTouched = true;
    });
    // The module remembers it — but a drag repaints every frame, so the
    // store gets the resting value, not each beat of the gesture (the
    // video page's own volume rule).
    _volumeSaveTimer?.cancel();
    _volumeSaveTimer = Timer(const Duration(milliseconds: 500), () {
      unawaited(_moduleSettings.setVolume(value));
    });
    try {
      await handle.setVolume(value);
    } on Object {
      // A refused volume is not a playback failure.
    }
  }

  Future<void> _setMuted({required bool muted}) async {
    final handle = _playableHandle;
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

  Future<void> _toggleMute() => _setMuted(muted: !_effectivelyMuted);

  Future<void> _setSpeed(double rate) async {
    final handle = _playableHandle;
    if (handle == null) return;
    setState(() => _speed = rate);
    try {
      await handle.setRate(rate);
    } on Object {
      // Same as volume.
    }
  }

  /// Steps the episode by [seconds] and says where it landed.
  Future<void> _stepSeek(double seconds) async {
    final transport = _transport;
    final handle = _playableHandle;
    if (transport == null || handle == null) return;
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

  /// The keyboard's step, which grows while the key keeps coming.
  void _keySeek(double sign) {
    final now = DateTime.now();
    final chained = _lastSeekKey != null && now.difference(_lastSeekKey!) < const Duration(milliseconds: 900);
    final step = chained ? (_seekStep * 2).clamp(5.0, 30.0) : 5.0;
    _seekStep = step;
    _lastSeekKey = now;
    unawaited(_stepSeek(step * sign));
  }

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

  Future<void> _endScrub(bool committed) async {
    final target = committed ? _scrubSeconds : null;
    _resetScrub();
    if (target == null) return;
    await _seekTo(target);
  }

  void _resetScrub() {
    _scrubFrom = null;
    _scrubWalked = 0;
    _scrubSeconds = null;
  }

  void _speedHold(bool held) => unawaited(held ? _beginSpeedHold() : _endSpeedHold());

  Future<void> _beginSpeedHold() async {
    final handle = _playableHandle;
    if (handle == null || _speedHeld) return;
    _speedHeld = true;
    _speedBeforeHold = _speed;
    final boosted = ref.read(vodPlaybackSettingsProvider).longPressSpeed;
    final note = context.t.vod.gestureSpeedHold;
    setState(() => _speed = boosted.value);
    try {
      await handle.setRate(boosted.value);
    } on Object {
      // A rate the engine refused is not a reason to fail the hold.
    }
    _showGesture(VodGestureKind.speed, boosted.label, note: note);
  }

  Future<void> _endSpeedHold() async {
    if (!_speedHeld) return;
    _speedHeld = false;
    if (!mounted) return;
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

  /// The episode [direction] steps from the one playing, or null at either end
  /// of the season's list.
  VodEpisode? _episodeStepped(int direction) {
    if (_playableHandle == null) return null;
    final episodes = ref.read(vodSeasonDetailProvider(widget.seasonId)).value?.episodes ?? const <VodEpisode>[];
    final index = episodes.indexWhere((candidate) => _identityOf(candidate) == _openedIdentity) + direction;
    if (index < 0 || index >= episodes.length) return null;
    return episodes[index];
  }

  bool get _hasNextEpisode => _episodeStepped(1) != null;

  bool get _hasPreviousEpisode => _episodeStepped(-1) != null;

  void _openSteppedEpisode(int direction) {
    final target = _episodeStepped(direction);
    if (target == null) return;
    unawaited(_openEpisode(target));
  }

  /// The episode's own ending, where the station marks one: when the
  /// picture reaches it with the skip switch on, the episode is over for the
  /// viewer — the picture parks on its last frame and the finish action
  /// answers there (the video page's rule for the viewer's marks, read here
  /// for the station's).
  void _watchOfficialEnding(PlayerTransportState state) {
    final ending = _officialEndingStart;
    if (ending == null || _finished || _opening || _officialEndingParked) return;
    if (!ref.read(vodPlaybackSettingsProvider).skipHeadTail) return;
    final handle = _playableHandle;
    if (handle == null || !state.isPlaying || state.position < ending) return;
    _officialEndingParked = true;
    final duration = _durationOf(state);
    if (duration > Duration.zero) unawaited(handle.seek(duration));
    unawaited(_handleFinished());
  }

  /// What the end of an episode leads to: the station's own finish action,
  /// counted down first when it names the next one rather than a stop.
  Future<void> _handleFinished() async {
    if (_finished || _playableHandle == null) return;
    _finished = true;
    final next = _episodeStepped(1);
    // A preview's end is the members' wall, not the episode's end: the
    // season never reads as watched through a cut the station lent out.
    _seasonCompleted = next == null && !_inPreview;
    _savePosition(force: true, markDone: _seasonCompleted);
    if (next != null) {
      // The continue card points past the episode that just ended — the
      // video page's next-part stamp. A stamp must not wash away a place
      // the viewer already holds in that episode (rewatching an earlier
      // one would hand the archive back to its start), so the anchor
      // decides; until the stamped episode opens, ticks stand down.
      final detail = _seasonDetail;
      final nextIndex = detail?.episodes.indexOf(next) ?? -1;
      if (detail != null && nextIndex >= 0) {
        final checkpoint = ref
            .read(vodSeasonProgressProvider)
            .where((entry) => entry.seasonId == '${widget.seasonId}')
            .firstOrNull;
        final fresh =
            checkpoint == null || checkpoint.episodeIndex != nextIndex || (checkpoint.positionSeconds ?? 0) <= 15;
        if (fresh) {
          unawaited(
            _progressNotifier.save(
              seasonId: '${widget.seasonId}',
              title: detail.title,
              cover: detail.coverUrl,
              episodeIndex: nextIndex,
              total: detail.episodes.length,
              positionSeconds: 0,
            ),
          );
        }
      }
      _nextEpisodeCheckpointPending = true;
    }
    switch (ref.read(vodPlaybackSettingsProvider).finish) {
      case VodFinishAction.pause:
        break;
      case VodFinishAction.nextPart:
        if (next != null) _startCountdown(next);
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
        if (next == null) return;
        unawaited(_openEpisode(next));
    }
  }

  void _startCountdown(VodEpisode next) {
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
        unawaited(_openEpisode(next));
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

  Future<VodPlayInfo?> _openMuxedEpisode(
    PlayerHandle handle,
    VodEpisode episode,
    int generation, {
    bool autoPlay = true,
    Duration? resume,
  }) async {
    if (!_isCurrentGeneration(generation) || !identical(_handle, handle)) return null;
    _beginAdapterAttempt(handle, generation);
    _dashAudioActive = false;
    _dashAudioFallbackTried = true;
    _dashAudioFallbackPending = false;
    final info = await ref
        .read(vodClientProvider)
        .pgcPlay(episodeId: episode.id, cid: episode.cid, aid: episode.aid, dash: false)
        .timeout(_kFetchTimeout);
    if (!_isCurrentGeneration(generation) || !identical(_handle, handle)) return null;
    _openedQn = info.servedQuality ?? _openedQn;
    _openedLabel = info.quality;
    _holdSound();
    await handle.setVolume(_volume);
    await handle.setMute(muted: _effectivelyMuted);
    await handle.setRate(_speed);
    if (!_isCurrentGeneration(generation) || !identical(_handle, handle)) return null;
    await handle.open(_episodeSource(info, episode), autoPlay: autoPlay);
    if (!_isCurrentGeneration(generation) || !identical(_handle, handle)) return null;
    await handle.setVolume(_volume);
    await handle.setMute(muted: _effectivelyMuted);
    await handle.setRate(_speed);
    if (resume != null && resume > Duration.zero) {
      await handle.seek(resume);
    }
    return _isCurrentGeneration(generation) && identical(_handle, handle) ? info : null;
  }

  Future<void> _fallbackDashAudio(PlayerHandle handle, int generation) async {
    final episode = _episodeOf(_openedIdentity) ?? _episode;
    if (!_isCurrentGeneration(generation) ||
        !identical(_handle, handle) ||
        !_dashAudioActive ||
        _dashAudioFallbackTried ||
        episode == null) {
      return;
    }
    final position = _transport?.position ?? Duration.zero;
    final autoPlay = !_routeCovered && (handle.playIntent ?? _transport?.isPlaying ?? true);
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
          if (position > Duration.zero) await handle.seek(position);
          await _settleRouteAutoplay(handle);
          if (!_dashAudioFallbackPending) {
            if (!mounted || !_isCurrentGeneration(generation)) return;
            setState(() => _opening = false);
            if (_pendingEpisode != null) unawaited(_drainEpisodeOpens());
            return;
          }
          _dashAudioFallbackPending = false;
        }
      }
      final info = await _openMuxedEpisode(handle, episode, generation, autoPlay: autoPlay, resume: position);
      if (info == null || !_isCurrentGeneration(generation) || !mounted) return;
      await _settleRouteAutoplay(handle);
      if (!_isCurrentGeneration(generation) || !mounted) return;
      setState(() {
        _play = info;
        _silent = info.silent;
        _opening = false;
      });
      if (_pendingEpisode != null) unawaited(_drainEpisodeOpens());
    } on Object catch (error) {
      if (!_isCurrentGeneration(generation) || !identical(_handle, handle) || !mounted) return;
      vodSeasonLog.warning('episode open failed', fields: {'error': '$error'});
      setState(() {
        _opening = false;
        _error = _episodeFailureWord(error);
      });
      if (_pendingEpisode != null) unawaited(_drainEpisodeOpens());
    }
  }

  /// The word a failed episode open shows: where the season is walled off
  /// this region and the station refused the play door with its own
  /// "nothing there" (code -404), the area wall's own sentence — the raw
  /// refusal reads like the app broke, and this one says why. A viewer the
  /// wall allows never sees it; their door simply opens.
  String _episodeFailureWord(Object error) {
    final failure = error is VodFailure ? error : null;
    if (failure != null && failure.code == -404 && (_seasonDetail?.areaLimited ?? false)) {
      return context.t.vod.areaLimited;
    }
    return vodFailureText(error);
  }

  /// The flat source of a muxed answer: the shape a single-URL engine opens,
  /// and the fallback when the DASH pair is unsupported.
  PlayerSource _episodeSource(VodPlayInfo info, VodEpisode episode) {
    final uri = Uri.parse(info.url);
    return PlayerSource.of(
      id: SourceId('vod:pgc:${episode.id}:${DateTime.now().microsecondsSinceEpoch}'),
      uri: uri,
      type: SourceType.remote,
      protocol: SourceProtocol.fromScheme(uri.scheme),
      format: SourceFormat.fromUri(uri),
      headers: info.headers.isEmpty ? null : SourceHeaders(info.headers),
      title: episode.title,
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
        setState(() => _aspectRatio = ratio.clamp(0.5, 2.4));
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
        // A viewer who re-engages after the finish — rewinding to rewatch the
        // ending, or hitting play — has answered the countdown's question:
        // the step forward stands down and the episode is watchable to its
        // end again. The metadata length stands in for a swallowed mirror
        // duration, so a DASH episode can still unlock.
        final duration = _durationOf(state);
        // The station's ending has parked the picture on its last frame: a
        // tick before the landing is not a rewatch. A rewind to well before
        // that ending is, and hands the episode back.
        final ending = _officialEndingStart;
        if (_officialEndingParked &&
            state.isPlaying &&
            ending != null &&
            state.position + const Duration(seconds: 15) < ending) {
          _officialEndingParked = false;
        }
        final reengaged =
            !_officialEndingParked &&
            state.isPlaying &&
            duration > Duration.zero &&
            state.position + const Duration(seconds: 15) < duration;
        var unlocked = false;
        if (reengaged && (_countdown > 0 || _finished)) {
          _cancelCountdown();
          // Rewatching stands the whole finish down — including the season
          // completion (whose mark would otherwise keep the series off the
          // continue card through an unfinished rewatch) and the next
          // episode's stamp, whose episode the viewer is not going to.
          _nextEpisodeCheckpointPending = false;
          _seasonCompleted = false;
          setState(() => _finished = false);
          unlocked = true;
        }
        // The tick lands in the field either way. A rebuild is only wanted
        // where the beat can be seen — the bar's clock and slider while the
        // chrome is up, or the small window's own chrome — or where it is an
        // edge (the archive page's own rule), a healed failure or the
        // rewatch above unlocking the finish. With the chrome down, a
        // playing page builds nothing a beat.
        final edge = playerTransportEdgeBetween(_transport, state);
        final wasPlaying = _transport?.isPlaying ?? false;
        final healed = state.isPlaying && _error != null;
        _transport = state;
        _transportAt = DateTime.now();
        if (state.isPlaying) _error = null;
        _watchOfficialEnding(state);
        final chromeUp =
            (!_locked && (_controlsVisible || !state.isPlaying)) ||
            (_presentationMode == PresentationMode.pip && _presentationNotifier.pipOwnsWindow());
        if (edge || healed || unlocked || chromeUp) setState(() {});
        if (state.isPlaying) {
          // Only the playing edge restarts the idle clock: the timer rearms
          // on every call, so a tick-fed one would be reset every beat and
          // the bar would never fold (the video page's own rule — this page
          // fed it every beat, and its bar stood through every episode).
          if (wasPlaying != state.isPlaying) _autoHide.schedule();
          if (_routeCovered) unawaited(_pauseForRoute(handle));
        }
        if (_openedGeneration == generation && _openedIdentity != null) _savePosition();
      },
      onError: (Object _) {
        // A dead transport stream would strand the chrome on its last state —
        // the bar and the clock stop moving with no word of why (the room
        // page's own transport subscription guards the same way; the engine's
        // errors that matter arrive as adapter events, handled below).
      },
    );
    // The station's own events, not positions the page guesses at: the end
    // of an episode is what the finish action waits for, and a failed one
    // says so on the picture instead of spinning forever.
    _listenAdapterEvents(handle, generation, 0);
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
            if (_dashAudioActive && !_dashAudioFallbackTried) {
              _dashAudioFallbackPending = true;
              if (!_opening) unawaited(_fallbackDashAudio(handle, generation));
            } else {
              // The engine's words are diagnostics, not copy: the page's own
              // words stand in the bar while the log keeps the detail.
              vodSeasonLog.warning(
                'playback engine failed',
                fields: {'seasonId': '${widget.seasonId}', 'error': error.message},
              );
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

  /// The episode's live download row, projected to the fields the picture's
  /// pill reads: a record compares structurally, so a tick from some other
  /// task in the queue does not rebuild this page.
  ({VodDownloadPhase phase, double? progress, String id})? _episodeDownload(VodEpisode? episode, {bool live = true}) {
    ({VodDownloadPhase phase, double? progress, String id})? read(List<VodDownloadItem> items) {
      final item = vodDownloadOf(items, 'ep${episode?.id ?? 0}', episode?.cid ?? 0);
      if (item == null) return null;
      return (phase: item.phase, progress: item.progress, id: item.id);
    }

    // The overlay panels read a snapshot: a `watch` issued outside build
    // only dirties the page behind the overlay, and the panel itself would
    // never redraw on it.
    return live ? ref.watch(vodDownloadsProvider.select(read)) : read(ref.read(vodDownloadsProvider));
  }

  /// Hands the current episode to the app-wide download queue; the queue
  /// resolves its own muxed address when the task's turn comes, and the
  /// 下载管理 page (the station's sidebar, or Settings → 视频) takes over
  /// from there.
  Future<void> _startDownload() async {
    final t = context.t;
    final episode = _episode;
    final cid = episode?.cid ?? 0;
    if (episode == null || cid <= 0) return;
    final season = ref.read(vodSeasonDetailProvider(widget.seasonId)).value;
    final episodes = season?.episodes ?? const <VodEpisode>[];
    final position = episodes.indexWhere((entry) => entry.id == episode.id);
    final result = await ref
        .read(vodDownloadsProvider.notifier)
        .download(
          epId: episode.id,
          cid: cid,
          title: season?.title ?? episode.title,
          part: episode.title,
          // The episode's own number (specials count differently from the
          // ladder), the ladder's rung only where the source gave none.
          index: int.tryParse(episode.index) ?? (position >= 0 ? position + 1 : 1),
          parts: episodes.isEmpty ? 1 : episodes.length,
          qn: ref.read(vodDownloadQualityProvider).qn,
          cover: episode.coverUrl?.toString() ?? season?.coverUrl?.toString() ?? '',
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

  Future<void> _togglePlay() async {
    final handle = _playableHandle;
    if (handle == null) return;
    final t = context.t;
    try {
      final playing = _transport?.isPlaying ?? false;
      // The viewer's own play press lifts the sleep's stop (the video
      // page's same rule): a manual play after the fire resumes sound.
      if (!playing && _sleepStopped) {
        _sleepStopped = false;
        if (mounted) setState(() {});
      }
      if (playing) {
        await handle.pause();
      } else {
        _holdSound();
        await handle.play();
      }
    } on Object catch (error) {
      vodSeasonLog.warning('play toggle failed', fields: {'error': '$error'});
      if (mounted) setState(() => _error = t.vod.playerActionFailed);
    }
  }

  /// The timer's word: this cinema stops and stays stopped — the open
  /// pipeline's autoPlay gate reads [_sleepStopped] so a source switch
  /// cannot blast the sound back on, and the viewer's own play press lifts
  /// the stop (the video page's same shape).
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

  Future<void> _seekTo(double seconds) async {
    final handle = _playableHandle;
    if (handle == null) return;
    final t = context.t;
    try {
      await handle.seek(Duration(milliseconds: (seconds * 1000).round()));
    } on Object catch (error) {
      vodSeasonLog.warning('seek failed', fields: {'error': '$error'});
      if (mounted) setState(() => _error = t.vod.playerActionFailed);
    }
  }

  void _toggleFullscreen() {
    final handle = _playableHandle;
    if (handle == null) return;
    unawaited(ref.read(roomPresentationProvider.notifier).toggleFullscreen(handle.id));
  }

  Future<void> _toggleWindowFullscreen() async {
    final handle = _playableHandle;
    if (handle == null) return;
    await ref.read(roomPresentationProvider.notifier).toggleWindowFullscreen(handle.id);
  }

  TrayPlaybackSnapshot? _traySnapshot() {
    // A page sitting under another route is a suspended session: publishing
    // it would let the tray resume sound beneath the page the viewer is on.
    // Uncovered again, the binding republishes on its own.
    if (_routeCovered) return null;
    final handle = _playableHandle;
    if (handle == null) return null;
    final seasonTitle = _seasonDetail?.title.trim() ?? '';
    final episode = _episodeOf(_openedIdentity);
    final episodeTitle = episode?.title.trim() ?? '';
    final title = [
      if (seasonTitle.isNotEmpty) seasonTitle,
      if (episodeTitle.isNotEmpty && episodeTitle != seasonTitle)
        episodeTitle
      else if (episode != null && episodeTitle.isEmpty)
        episode.index,
    ].join(' · ');
    return TrayPlaybackSnapshot(
      title: title.isEmpty ? context.t.vod.opening : title,
      playing: _transport?.isPlaying ?? false,
      muted: _effectivelyMuted,
      actions: const {
        TrayPlaybackAction.show,
        TrayPlaybackAction.togglePlay,
        TrayPlaybackAction.rewind,
        TrayPlaybackAction.forward,
        TrayPlaybackAction.mute,
        TrayPlaybackAction.screenshot,
        TrayPlaybackAction.previousEpisode,
        TrayPlaybackAction.nextEpisode,
        TrayPlaybackAction.close,
      },
      disabled: {
        if (!handle.canCaptureScreenshot) TrayPlaybackAction.screenshot,
        if (!_hasPreviousEpisode) TrayPlaybackAction.previousEpisode,
        if (!_hasNextEpisode) TrayPlaybackAction.nextEpisode,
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
      case TrayPlaybackAction.previousEpisode:
        _openSteppedEpisode(-1);
      case TrayPlaybackAction.nextEpisode:
        _openSteppedEpisode(1);
      case TrayPlaybackAction.close:
        _leave();
      case TrayPlaybackAction.previous:
      case TrayPlaybackAction.next:
      case TrayPlaybackAction.previousPart:
      case TrayPlaybackAction.nextPart:
      case TrayPlaybackAction.openQueue:
      case TrayPlaybackAction.openGuide:
      case TrayPlaybackAction.openChat:
      case TrayPlaybackAction.startRecording:
      case TrayPlaybackAction.stopRecording:
        return;
    }
  }

  /// The page's own way out: a mode that took the window gives it back, and
  /// the viewer lands on the page underneath; with none standing, the page
  /// itself is left. Escape has always followed this rule, and the small
  /// window's close lands on it when the window is the page's own — the main
  /// window cannot close without taking the app with it, so "done watching"
  /// there means the episode stops and the window hands the page back.
  void _leave() {
    if (_openPanel != null) {
      _closePanel();
      return;
    }
    final handle = _handle;
    if (handle != null && _modeStanding) {
      unawaited(ref.read(roomPresentationProvider.notifier).exit(handle.id));
      return;
    }
    // A cold deep link can land this page on an empty stack: nothing to
    // pop there, and the room page's own fallback walks to the feed —
    // pop without the gate throws on an empty stack (the video page's
    // own _leave carries the same one).
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.popular);
    }
  }

  /// The system's back key takes [_leave] — Escape's own way out, held the
  /// way the channel page holds its stage: the open panel folds first, a
  /// standing window mode folds into the page next, and only a bare page
  /// is left. The route never pops behind the ladder's back, or a pop of
  /// its own would take the panel and the window mode down with the page.
  void _onSystemBack(bool didPop, Object? result) {
    if (didPop) return;
    _leave();
  }

  /// Keeps the frame the episode is showing in the viewer's screenshot
  /// folder, the way every player's picture verbs do.
  Future<void> _screenshot() async {
    final handle = _playableHandle;
    if (handle == null) return;
    final file = await capturePlayerFrame(handle, ref.read(appPathsProvider).screenshots, prefix: 'season');
    if (!mounted) return;
    final t = context.t;
    showDsToast(
      context: context,
      title: file == null ? t.player.screenshotFailed : t.player.screenshotSaved(name: file.uri.pathSegments.last),
      status: file == null ? DsStatus.danger : DsStatus.success,
    );
  }

  /// The desktop's compact window (the phone's system window on iOS); a host
  /// that refuses has to be told, or the button reads as broken.
  Future<void> _togglePip() async {
    final handle = _playableHandle;
    if (handle == null) return;
    final accepted = await ref.read(roomPresentationProvider.notifier).togglePip(handle.id);
    if (accepted || !mounted) return;
    showDsToast(context: context, title: context.t.common.pipUnavailable);
  }

  /// Whether the picture verbs may show: the frame copy needs an engine that
  /// can hand a frame back; the small windows need a source to work on and
  /// no window-owning mode standing (the picture-in-picture small window
  /// already is a small window).
  bool get _pictureVerbsReady {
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
  /// switch on, this the primary window, a playing episode at normal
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
  /// from the captured writer and detail alone, without the pop — the leave
  /// is the thing already happening.
  Future<void> _floatOnExit() async {
    final handle = _handle;
    final source = handle?.source;
    if (handle == null || source == null) return;
    final seasonId = widget.seasonId;
    final route = '/vod/season/$seasonId';
    final detail = _seasonDetail;
    final episode = _episodeOf(_openedIdentity);
    final index = episode == null || detail == null ? -1 : detail.episodes.indexOf(episode);
    final ok = await FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: detail?.title ?? '',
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
          if (detail != null && index >= 0 && duration.inMilliseconds > 0 && position.inMilliseconds > 0) {
            unawaited(
              _progressNotifier.save(
                seasonId: '$seasonId',
                title: detail.title,
                cover: detail.coverUrl,
                episodeIndex: index,
                total: detail.episodes.length,
                positionSeconds: position.inMilliseconds / 1000,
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

  /// Hands the episode to the floating mini window and leaves: the window
  /// opens its own handle from this one's source, resuming where it stopped,
  /// while the page pops back; the expand button re-opens this route (the
  /// season restarts its walk — this page keeps no progress record).
  Future<void> _enterMiniWindow() async {
    final handle = _playableHandle;
    final source = handle?.source;
    if (handle == null || source == null) return;
    final episode = _episodeOf(_openedIdentity);
    final t = context.t;
    final backend = ref.read(playerKernelBackendProvider).id;
    // The window's close path runs after this page is gone: the
    // checkpoint's writer and the ladder it names are captured now.
    final progress = ref.read(vodSeasonProgressProvider.notifier);
    final detail = ref.read(vodSeasonDetailProvider(widget.seasonId)).value;
    final index = episode == null || detail == null ? -1 : detail.episodes.indexOf(episode);
    final title = detail?.title ?? t.vod.opening;
    final ok = await FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: title,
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
          // The window's last second lands where a return to the season
          // resumes from.
          if (detail != null && index >= 0 && duration.inMilliseconds > 0 && position.inMilliseconds > 0) {
            unawaited(
              progress.save(
                seasonId: '${widget.seasonId}',
                title: detail.title,
                cover: detail.coverUrl,
                episodeIndex: index,
                total: detail.episodes.length,
                positionSeconds: position.inMilliseconds / 1000,
                completed: completed,
              ),
            );
          }
          if (reopen) {
            final root = rootNavigatorKey.currentContext;
            if (root != null && root.mounted) {
              unawaited(root.push('/vod/season/${widget.seasonId}'));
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

  /// The sideways window has no episode column: the strip's jump verb is
  /// the way through the ladder there, the section's own dialog reused —
  /// a number is an episode number first, a ladder position second.
  Future<void> _jumpEpisode() async {
    final detail = _seasonDetail;
    if (detail == null || detail.episodes.isEmpty) return;
    final episodes = detail.episodes;
    final position = await showVodJumpDialog(
      context,
      title: context.t.vod.episodesJump,
      count: episodes.length,
      parse: (typed) => _parseEpisodeJump(episodes, typed),
    );
    if (position == null || !mounted) return;
    // A refresh while the dialog stood open (a follow write invalidates the
    // detail) can have shrunk or reordered the ladder: the pick is bounded
    // against the ladder as it stands now, not the snapshot the dialog
    // quoted its count from.
    final fresh = ref.read(vodSeasonDetailProvider(widget.seasonId)).value?.episodes ?? episodes;
    if (position < 0 || position >= fresh.length) return;
    unawaited(_openEpisode(fresh[position]));
  }

  /// The picture verbs over the picture: the two small windows, then the
  /// more door — one pill, on every stage size this page draws. The compact
  /// window leads the cluster, the room's own order: where the picture goes
  /// comes before what is done to it. The desktop's small window is the one
  /// stage that draws none of this — its chrome is the shared one's, and the
  /// way back to this page rides that. The frame copy lives on the picture's
  /// right edge with the lock; the episode's download lives in the more
  /// container now. The catalogues — the episodes among them — live on the
  /// bar's middle row, where every player keeps them; the strip carries only
  /// the window verbs.
  List<Widget> _pictureVerbs(Translations t, {required bool compact}) => [
    if (!compact && _playableHandle != null && ref.read(roomPresentationProvider.notifier).pipAvailable())
      PlayerBarButton(
        // The frame with the way in while the page holds the picture, and
        // the frame with the way out once the phone's system window does —
        // the page keeps its layout under that window, so the verb it shows
        // has to say which way it goes now.
        icon: _presentationMode == PresentationMode.pip ? DsIcons.pictureInPicture2 : DsIcons.pictureInPicture,
        label: _presentationMode == PresentationMode.pip ? t.player.pipOff : t.player.pipOn,
        selected: _presentationMode == PresentationMode.pip,
        onPressed: () {
          _wake();
          unawaited(_togglePip());
        },
      ),
    if (!compact &&
        _pictureVerbsReady &&
        ref.watch(playbackSettingsProvider.select((settings) => settings.floatWindow)))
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
            content: (context, {required labeled}) => _seasonMoreContent(context.t, includePictureActions: compact),
          ),
        );
      },
    ),
  ];

  /// The more container's content, the room's own shape: what the panel does
  /// as a round tile over one list of settings — the episode's download and
  /// the home it took when the lock claimed the edge. The StatefulBuilder is
  /// the panel's own redraw; the download's percent is the snapshot the panel
  /// opened with — a tick-driven redraw never reaches an overlay.
  Widget _seasonMoreContent(Translations t, {bool includePictureActions = false}) {
    return StatefulBuilder(
      builder: (context, setPanel) {
        final download = _episodeDownload(_episode, live: false);
        final running =
            download != null &&
            (download.phase == VodDownloadPhase.running || download.phase == VodDownloadPhase.queued);
        final sleepMinutes = ref.read(sleepTimerProvider).minutes;
        final sleep = ref.read(sleepTimerProvider.notifier);
        final pictureActions = <Widget>[
          if (includePictureActions &&
              _playableHandle != null &&
              ref.read(roomPresentationProvider.notifier).pipAvailable())
            PlayerMoreRow(
              label: _presentationMode == PresentationMode.pip ? t.player.pipOff : t.player.pipOn,
              leading: _presentationMode == PresentationMode.pip ? DsIcons.pictureInPicture2 : DsIcons.pictureInPicture,
              value: null,
              onTap: () {
                Navigator.of(context).pop();
                _wake();
                unawaited(_togglePip());
              },
            ),
          if (includePictureActions && _pictureVerbsReady && ref.read(playbackSettingsProvider).floatWindow)
            PlayerMoreRow(
              label: t.common.miniWindow,
              leading: DsIcons.appWindow,
              value: null,
              onTap: () {
                Navigator.of(context).pop();
                _wake();
                unawaited(_enterMiniWindow());
              },
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s12,
          children: [
            PlayerMoreTiles(
              tiles: [
                PlayerMoreTile(
                  color: PlayerMoreHues.download,
                  icon: DsIcons.download,
                  // A download under way says its own percent under the circle.
                  label: switch (download) {
                    final task? when running =>
                      task.progress == null
                          ? t.settings.downloadPercentUnknown
                          : t.settings.downloadPercent(percent: '${(task.progress! * 100).round()}'),
                    _ => t.player.download,
                  },
                  onTap: (_episode?.cid ?? 0) <= 0
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          _wake();
                          unawaited(_startDownload());
                        },
                ),
              ],
            ),
            DsListSection(
              children: [
                ...pictureActions,
                // A long cinema ends itself; the choices stand on a panel of
                // their own — the video page's sleep row says the same.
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

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final presentation = ref.watch(roomPresentationProvider);
    final immersive = ref.read(roomPresentationProvider.notifier).modeOwnsWindow(presentation);
    ref.listen(playbackSettingsProvider.select((settings) => settings.globalMute), (previous, next) {
      if (previous == next) return;
      if (mounted) setState(() => _globalMute = next);
      final handle = _handle ?? _attemptHandle;
      if (handle != null) {
        unawaited(handle.setMute(muted: _effectivelyMuted).catchError((Object _) {}));
      }
    });
    // A sideways window (shorter than 480 tall, wider than tall, 600 or
    // more across) takes the stage alone: the page's episode column has no
    // room beside a 16:9 picture that short, and the strip's verbs stay
    // over the picture — the same judgement every other player makes
    // (与直播间同一台排版机，与平台无关).
    final device = ref.watch(adaptiveDeviceProvider);
    final playbackLayout = PlaybackLayout.fromFacts(
      facts: AdaptiveLayoutScope.of(context),
      device: device,
      mediaAspectRatio: _aspectRatio,
    );
    final sizeStage = playbackLayout.landscapeImmersive;
    // This episode's queue rows announce themselves: a finished episode
    // says where it landed, a failed one says so — however the page was left.
    ref.listen(vodDownloadsProvider, (previous, next) {
      final episode = _episode;
      if (episode == null) return;
      final prefix = 'ep${episode.id}:';
      final before = {for (final item in previous ?? const <VodDownloadItem>[]) item.id: item.phase};
      for (final item in next) {
        if (!item.id.startsWith(prefix) || before[item.id] == item.phase) continue;
        if (!mounted) return;
        final t = context.t;
        if (item.phase == VodDownloadPhase.done) {
          showDsToast(
            context: context,
            title: t.player.downloadDone(name: item.fileName),
            status: DsStatus.success,
          );
        } else if (item.phase == VodDownloadPhase.failed) {
          // The reason rides along: the auto-retry chain is exactly where
          // "why does it keep failing" needs the queue's verdict on hand.
          showDsToast(
            context: context,
            title: t.settings.downloadStatusFailed,
            description: downloadFailureText(item.error),
            status: DsStatus.danger,
          );
        }
      }
    });
    final detail = ref.watch(vodSeasonDetailProvider(widget.seasonId));
    final season = detail.value;
    if (season != null && !_autoOpened && season.episodes.isNotEmpty) {
      _autoOpened = true;
      // The continue checkpoint names the ladder's position: the episode
      // the card promised is the one that opens, not episode one again.
      VodSeasonProgress? checkpoint;
      for (final entry in ref.read(vodSeasonProgressProvider)) {
        if (entry.seasonId == '${widget.seasonId}') {
          checkpoint = entry;
          break;
        }
      }
      final index = checkpoint == null ? 0 : checkpoint.episodeIndex.clamp(0, season.episodes.length - 1);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_openEpisode(season.episodes[index]));
      });
    }
    final Widget body;
    if (season == null && detail.hasError) {
      body = VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.cloudOff),
          title: Text(t.common.loadFailed),
          description: Text(vodFailureText(detail.error)),
          actions: [
            DsButton(
              onPressed: () => ref.invalidate(vodSeasonDetailProvider(widget.seasonId)),
              child: Text(t.vod.retry),
            ),
          ],
        ),
      );
    } else if (season == null) {
      body = sizeStage
          ? const ColoredBox(
              color: OnVideoColors.ground,
              child: Center(
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: ColoredBox(color: OnVideoColors.ground),
                ),
              ),
            )
          : const _SeasonSkeleton();
    } else if (season.episodes.isEmpty) {
      body = _page(season);
    } else if (immersive) {
      body = _player(immersive: true);
    } else if (sizeStage) {
      // The sideways window plays over black: the letterbox a shorter-than-
      // 16:9 stage leaves is part of the picture, not of the page.
      body = ColoredBox(
        color: OnVideoColors.ground,
        child: Center(child: _player(immersive: false, stageOnly: true)),
      );
    } else {
      body = _page(season);
    }
    final tv = device.isTv;
    // The watch lock stands the keyboard down with the gestures — a lock a
    // keyboard could still drive would not be one (the video page's rule):
    // only the way out of the page stays.
    final locked = _locked;
    final page = PlayerBarTier(
      tv: tv,
      child: CallbackShortcuts(
        bindings: {
          if (!locked) const SingleActivator(LogicalKeyboardKey.space): _togglePlay,
          if (!locked) const SingleActivator(LogicalKeyboardKey.keyF): _toggleFullscreen,
          if (!locked) const SingleActivator(LogicalKeyboardKey.f11): _toggleWindowFullscreen,
          // A remote's arrows belong to the focus walk while the chrome is up.
          // When it is down they only raise it, the same contract as the archive
          // page; a desktop keyboard keeps the seek and volume steps.
          if (tv && !locked && !_controlsVisible) ...{
            const SingleActivator(LogicalKeyboardKey.arrowUp): _wake,
            const SingleActivator(LogicalKeyboardKey.arrowDown): _wake,
            const SingleActivator(LogicalKeyboardKey.arrowLeft): _wake,
            const SingleActivator(LogicalKeyboardKey.arrowRight): _wake,
            const SingleActivator(LogicalKeyboardKey.select): _wake,
          },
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
          if (!tv && !locked) const SingleActivator(LogicalKeyboardKey.arrowUp): _nudgeUp,
          if (!tv && !locked) const SingleActivator(LogicalKeyboardKey.arrowDown): _nudgeDown,
          if (!tv && !locked) const SingleActivator(LogicalKeyboardKey.comma): () => unawaited(_stepSpeed(-1)),
          if (!tv && !locked) const SingleActivator(LogicalKeyboardKey.period): () => unawaited(_stepSpeed(1)),
          // The M every other player in the app answers to — the archive
          // page's own mute key, the season page's table carrying it too.
          if (!tv && !locked)
            const SingleActivator(LogicalKeyboardKey.keyM): () {
              _wake();
              unawaited(_setMuted(muted: !_effectivelyMuted));
            },
          // The cheat sheet's own key: the sheet and this table read the same
          // vod table, so every row the sheet shows is a key above — and the
          // key that opened it closes it again.
          if (!tv)
            for (final activator in vodShortcutsHelpActivators())
              NotWhileEditingActivator(activator): () =>
                  unawaited(showVodShortcuts(context, tv: tv, windowFullscreen: _desktop)),
          const SingleActivator(LogicalKeyboardKey.escape): _leave,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: colors.canvas,
            // The immersive body keeps the whole surface; the page body wears
            // no pane header any more — the strip over the picture carries the
            // way back and the season's name, as the archive page's strip does.
            body: SafeArea(bottom: false, child: body),
          ),
        ),
      ),
    );
    return TrayPlaybackBinding(
      sessionId: 'vod-season:${widget.seasonId}',
      module: AppModule.vod,
      snapshot: (_) => _traySnapshot(),
      execute: _executeTray,
      // A pointer press anywhere on the page puts the pointer at the wheel.
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: _onSystemBack,
        child: Listener(onPointerDown: (_) => _keysDrive(false), child: page),
      ),
    );
  }

  Widget _page(VodSeasonDetail detail) {
    final t = context.t;
    final barHeight = ref.watch(adaptiveDeviceProvider).isTv ? 56.0 : kWatchTopBarHeight;
    final inset = PageLayoutScope.insetOf(context);
    final showDetails = ref.watch(vodPlaybackSettingsProvider).showDetails;
    final episode = _episode;
    final episodes = detail.episodes;
    // The comments door the station opens for the episode on the picture:
    // its own id where the station files them there, the archive's where
    // not, none where both are refused.
    final commentOid = episode == null
        ? null
        : ref.watch(vodSeasonCommentOidProvider(episode.id, episode.aid ?? 0)).value;
    // What the page says before its block or the rail's floors: a failed
    // switch with its way back — the failed open itself speaks on the
    // picture — then the members-only cut's notice (the video page's split).
    final alerts = [
      if (_error != null && _handle != null)
        VodRetryAlert(title: t.vod.openFailed, description: _error!, onRetry: _playNow),
      if (_inPreview) VodPreviewAlert(length: _previewLength),
    ];
    final onDownload = (episode?.cid ?? 0) > 0 ? () => unawaited(_startDownload()) : null;
    final onSetFollow = ref.watch(vodWriteReadyProvider) ? _setSeasonFollow : null;

    // A season with no episodes: the picture has nothing to open, and the
    // shell's tabbed rail has no floor to stand. The words stay where the
    // head was, on the page's own ground.
    if (episodes.isEmpty) {
      return KeyedSubtree(
        key: const PageStorageKey('vod-season-body'),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kPlaybackColumnMaxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s20,
                children: [
                  _SeasonInfoBlock(
                    season: detail,
                    episode: episode,
                    showDetails: showDetails,
                    onPlay: null,
                    onDownload: null,
                    onShare: () => unawaited(_share()),
                    writingFollow: _writingSeasonFollow,
                    onSetFollow: onSetFollow,
                    alerts: alerts,
                  ),
                  DsEmptyState(
                    icon: const DsIcon(DsIcons.listVideo),
                    title: Text(t.vod.episodesEmptyTitle),
                    description: Text(t.vod.episodesEmptyDesc),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // The doors: the picture's edge squares' floors — the season's block,
    // the ladder, the episode's comments — the room chat door's own seat at
    // the edge cluster's top. They stand ahead of the stage, whose player
    // reads them; the shell never draws them itself again — the wide
    // theatre's rail carries these floors.
    final doors = <WatchDetailDoor>[
      WatchDetailDoor(
        label: t.vod.detailsTitle,
        icon: DsIcons.info,
        title: t.vod.detailsTitle,
        builder: (context) => SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(DsSpace.s12),
          child: _SeasonInfoBlock(
            season: detail,
            episode: episode,
            showDetails: showDetails,
            onPlay: _playNow,
            onDownload: onDownload,
            onShare: () => unawaited(_share()),
            writingFollow: _writingSeasonFollow,
            onSetFollow: onSetFollow,
            alerts: alerts,
            padding: const EdgeInsetsDirectional.only(top: DsSpace.s4),
          ),
        ),
      ),
      WatchDetailDoor(
        label: t.vod.episodes,
        icon: DsIcons.listVideo,
        title: t.vod.episodes,
        builder: (context) => SizedBox(
          height: 420,
          child: _SeasonEpisodeList(
            episodes: episodes,
            current: episode,
            onOpen: (candidate) => unawaited(_openEpisode(candidate)),
          ),
        ),
      ),
      if (commentOid != null)
        WatchDetailDoor(
          label: t.vod.comments,
          icon: DsIcons.messageSquare,
          title: t.vod.comments,
          builder: (context) => SizedBox(
            height: 420,
            child: VodCommentsFloor(
              key: ValueKey('vod-season-door-comments-$commentOid'),
              aid: commentOid,
              bvid: '',
              cid: episode?.cid ?? 0,
              showSummary: true,
              onSeek: (at) => unawaited(_seekTo(at.inMilliseconds / 1000)),
            ),
          ),
        ),
    ];
    // The stage, handed to the shell as one widget: the picture in its
    // black room, flush-edged, the way back riding its own strip, the
    // room the aspect leaves the stage's own — the one place the theme
    // never reaches (the video page's stage rule).
    final stage = ColoredBox(
      color: OnVideoColors.ground,
      child: Align(
        alignment: AlignmentDirectional.topCenter,
        child: _player(immersive: false, stageOnly: true, doors: doors),
      ),
    );

    // The rail's floors and the tab row's own rule: a floor stands where
    // its shelf answered with something — the ladder always, the comments
    // where the station opens a door for the episode, the extras where a
    // group carries episodes, the credits where the details are shown and
    // the season says who made it.
    final tabs = <WatchShellTab<SeasonWatchTab>>[
      WatchShellTab(
        value: SeasonWatchTab.episodes,
        label: t.vod.episodes,
        count: episodes.length,
        builder: (context, {required narrow}) => _SeasonEpisodeList(
          episodes: episodes,
          current: episode,
          onOpen: (candidate) => unawaited(_openEpisode(candidate)),
        ),
      ),
      if (commentOid != null)
        WatchShellTab(
          value: SeasonWatchTab.comments,
          label: t.vod.comments,
          builder: (context, {required narrow}) {
            final oid = commentOid;
            // The video floor's own answer: the summary card over the
            // comments, its points seeking the picture.
            return VodCommentsFloor(
              key: ValueKey('vod-season-comments-$oid'),
              aid: oid,
              bvid: '',
              cid: episode?.cid ?? 0,
              showSummary: true,
              onSeek: (at) => unawaited(_seekTo(at.inMilliseconds / 1000)),
            );
          },
        ),
      if (detail.extras.any((section) => section.episodes.isNotEmpty))
        WatchShellTab(
          value: SeasonWatchTab.extras,
          label: t.vod.seasonExtras,
          count: [for (final section in detail.extras) ...section.episodes].length,
          builder: (context, {required narrow}) => SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s12, DsSpace.s12, DsSpace.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s16,
              children: [
                for (final (index, section) in detail.extras.indexed)
                  if (section.episodes.isNotEmpty)
                    _SeasonExtrasGroup(
                      key: ValueKey('vod-season-extra-$index'),
                      title: section.title.trim().isEmpty ? t.vod.seasonExtras : section.title.trim(),
                      episodes: section.episodes,
                      current: episode,
                      onOpen: (candidate) => unawaited(_openEpisode(candidate)),
                    ),
              ],
            ),
          ),
        ),
      if (showDetails && (detail.actors.isNotEmpty || detail.staff.trim().isNotEmpty))
        WatchShellTab(
          value: SeasonWatchTab.credits,
          label: t.vod.seasonCast,
          builder: (context, {required narrow}) => SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s16, DsSpace.s12, DsSpace.s16, DsSpace.s16),
              child: _SeasonCredits(actors: detail.actors, staff: detail.staff.trim()),
            ),
          ),
        ),
    ];
    // The floor the viewer last stood on in this season, kept for the
    // session: an episode switch rebuilds the page, and a rail that was on
    // the comments should not jump back to the ladder for it. Another
    // season opens on the ladder (the video page's own memory).
    final tab = switch (ref.watch(seasonWatchTabMemoryProvider)) {
      (:var seasonId, :var tab) when seasonId == widget.seasonId && tabs.any((candidate) => candidate.value == tab) =>
        tab,
      _ => SeasonWatchTab.episodes,
    };
    return Stack(
      children: [
        WatchShell<SeasonWatchTab>(
          // The way back rides the shell's own bar above the stage — the
          // video page's arrangement: the picture keeps its surface clean,
          // the season's line standing in the window's own strip.
          topBar: Builder(builder: (context) => _seasonAppBar(context, detail, t)),
          topBarHeight: barHeight,
          hideTopBar: _locked,
          stage: stage,
          // The wide rail's head: the poster the grid card flew here as,
          // the name and the episode on the picture beside it, the fold at
          // the row's end; a press on the words opens the details door.
          railHead: _SeasonRailHead(
            season: detail,
            episode: episode,
            showDetails: showDetails,
            open: _railOpen,
            onToggleOpen: () => _setRailOpen(!_railOpen),
            focusNode: _railCloseFocus,
            onOpenDetails: () => unawaited(openWatchDetailDoor(context, door: doors.first)),
          ),
          // The season's verbs between the head and the tabs, the room
          // drawer's own seat.
          railActions: _SeasonActionsRow(
            onPlay: _playNow,
            followed: detail.followed,
            writingFollow: _writingSeasonFollow,
            onSetFollow: onSetFollow,
            onDownload: onDownload,
            onShare: () => unawaited(_share()),
          ),
          notices: alerts,
          railVisible: _railOpen,
          tabs: tabs,
          tab: tab,
          onTabChanged: (picked) => ref.read(seasonWatchTabMemoryProvider.notifier).remember(widget.seasonId, picked),
        ),
        // The folded rail's door over the stage's end edge: the stage takes
        // the rail's width back, and the pill sits over the picture's edge
        // until asked (the page's own fold).
        if (!_railOpen) VodRailDoor(label: t.vod.episodes, focusNode: _railDoorFocus, onOpen: () => _setRailOpen(true)),
      ],
    );
  }

  // The wide window's episodes rail: open or folded to its door — the
  // video page's rail pointed at the ladder, its width the shell's own
  // fixed measure, and the floor the viewer stands on kept in the
  // session's memory rather than a field here.
  bool _railOpen = true;
  final FocusNode _railDoorFocus = FocusNode(debugLabel: 'vod-season-rail-door');
  final FocusNode _railCloseFocus = FocusNode(debugLabel: 'vod-season-rail-close');
  void _setRailOpen(bool open) {
    if (_railOpen == open) return;
    setState(() => _railOpen = open);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) (open ? _railCloseFocus : _railDoorFocus).requestFocus();
    });
  }

  /// Flips the season's follow: the write lands, the detail reads again,
  /// and the toast says which way it went.
  Future<void> _setSeasonFollow(bool follow) async {
    if (_writingSeasonFollow) return;
    final t = context.t;
    setState(() => _writingSeasonFollow = true);
    try {
      // A follow write that never answers would hold the button's busy
      // gate forever — the toast it owes would never come either.
      await ref
          .read(vodClientProvider)
          .setSeasonFollow(seasonId: widget.seasonId, follow: follow)
          .timeout(_kFetchTimeout);
      if (!mounted) return;
      ref.invalidate(vodSeasonDetailProvider(widget.seasonId));
      showDsToast(
        context: context,
        title: follow ? t.vod.seasonFollowOn : t.vod.seasonFollowOff,
        status: DsStatus.success,
      );
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: t.vod.seasonFollowFailed, status: DsStatus.danger);
    } finally {
      if (mounted) setState(() => _writingSeasonFollow = false);
    }
  }

  /// Puts a picture on: the episode already on the player resumes, and before
  /// one has opened, the season's first does — the head's 立即播放 verb.
  void _playNow() {
    final handle = _playableHandle;
    if (handle != null) {
      _holdSound();
      // The engine reports its own failures; a refused play here must not
      // land in the zone and strand the press's word (_togglePlay's rule).
      unawaited(handle.play().catchError((Object _) {}));
      return;
    }
    final episodes = ref.read(vodSeasonDetailProvider(widget.seasonId)).value?.episodes ?? const <VodEpisode>[];
    if (episodes.isEmpty) return;
    final opened = _episodeOf(_openedIdentity);
    final checkpoint = ref
        .read(vodSeasonProgressProvider)
        .where((entry) => entry.seasonId == '${widget.seasonId}')
        .firstOrNull;
    final saved = checkpoint == null ? null : episodes.elementAtOrNull(checkpoint.episodeIndex);
    // After a failed switch the failure alert's retry answers the pick the
    // viewer made — the fallback reset [_episode] to what was playing, but
    // that episode is not what the tap asked for.
    final episode = (_error != null ? _requestedEpisode : null) ?? _episode ?? opened ?? saved ?? episodes.first;
    unawaited(_openEpisode(episode));
  }

  /// Sends the season's web address through the system share sheet where the
  /// platform has one, else copies the link — the live room's share, pointed
  /// at a title rather than a room.
  Future<void> _share() async {
    final season = ref.read(vodSeasonDetailProvider(widget.seasonId)).value;
    final title = season?.title.trim() ?? '';
    final episode = _episodeOf(_openedIdentity) ?? _episode;
    final link = episode == null
        ? 'https://www.bilibili.com/bangumi/play/ss${widget.seasonId}'
        : 'https://www.bilibili.com/bangumi/play/ep${episode.id}';
    if (!mounted) return;
    await shareVideoLink(context, title, link);
  }

  /// Opens the station's membership page in the system browser: the way out
  /// the preview notice offers, since the full episode is the members' cut
  /// and the app itself has no purchase to run.
  Future<void> _openMembership() async {
    final uri = Uri.parse('https://account.bilibili.com/big');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// The picture and its controls; [immersive] drops the page's chrome and
  /// puts the way out over the picture, since the app bar is gone there.
  Widget _player({
    required bool immersive,
    bool stageOnly = false,
    List<WatchDetailDoor> doors = const <WatchDetailDoor>[],
  }) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final handle = _handle;
    final openFailure = handle == null ? _error : null;
    final playable = _playableHandle;
    final transport = _transport;
    final episode = _episode;
    final playing = transport?.isPlaying ?? false;
    // The bar follows the pointer: a tap on the picture puts it away while the
    // episode plays, and a stopped one keeps it, because a paused picture has nothing
    // else to read. Locked, nothing rides the picture: the unlock pill on the
    // right edge is the whole chrome, the room's own rule.
    final showBar = !_locked && (_controlsVisible || !playing);
    // A panel standing over the page — the doors' block, the ladder, the
    // episode's comments — is a modal route: while it stands the page cannot
    // take the pointer, and the floating dock would sit dimmed under it. The
    // dock steps down for the panel and returns when the panel closes.
    final covered = ModalRoute.of(context)?.isCurrent == false;
    final qualities = _play?.qualities ?? const <VodQuality>[];
    // The desktop's small window wears the shared chrome alone: no strip, no
    // corner pills and no bar of catalogues — the way back and the season's
    // name, the close, the transport, the sound, the seek line and the pin —
    // the picture keeping its gestures. The mode takes the window, so it only
    // ever stands on the immersive branch.
    final smallWindow = immersive && _presentationMode == PresentationMode.pip && _presentationNotifier.pipOwnsWindow();
    return ClipRRect(
      borderRadius: BorderRadius.circular(immersive || stageOnly ? 0 : theme.radii.overlay),
      child: ColoredBox(
        color: colors.overlay,
        // No fixed ratio under the stack: the view rides the frame's own
        // shape over the room's ambient stage — the season's own art
        // carrying the room the window leaves — and the chrome fills the
        // stage, the tiny-picture shrink the old AspectRatio dealt gone.
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (handle != null)
              PlayerAmbientPicture(
                player: handle,
                art: _seasonDetail?.coverUrl ?? '',
                child: MediaPlayerView(key: _playerKey, handle: handle, backgroundColor: colors.overlay),
              )
            else
              const ColoredBox(color: OnVideoColors.ground),
            // The pointer's vocabulary over the picture: a tap raises or puts
            // away the bar, a drag along it scrubs, a drag down it takes the
            // sound or the screen's brightness, a double tap on either side steps
            // ten seconds and on the middle plays or pauses, and a hold runs the
            // episode faster until the finger lifts. The same shapes the archive
            // page answers with, from the same widget.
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
              // A pointer over the picture keeps the bar; leaving it lets
              // the episode settle it away, the archive page's rule.
              child: MouseRegion(
                onHover: (_) => _wake(),
                onExit: (_) => _autoHide.schedule(),
                child: const SizedBox.expand(),
              ),
            ),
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
            if (_opening)
              Positioned.fill(
                child: PlayerStageScene(
                  title: t.vod.opening,
                  busy: true,
                  dim: PlayerStageDim.cover,
                  coverArt: _episode?.coverUrl?.toString() ?? _seasonDetail?.coverUrl?.toString() ?? '',
                ),
              )
            else if (transport?.isBuffering ?? false)
              Positioned.fill(child: PlayerStageScene(title: t.room.buffering, busy: true)),
            if (openFailure case final error? when (immersive || stageOnly) && !smallWindow)
              Positioned.fill(
                child: PlayerStageScene(
                  title: t.vod.openFailed,
                  reason: error,
                  dim: PlayerStageDim.heavy,
                  autofocusFirstAction: true,
                  actions: [PlayerStageAction(label: t.common.retry, onPressed: _playNow)],
                ),
              ),
            // The strip over the picture, the shared one every replay page
            // draws. Immersive, its leading pill is the way out of the two
            // fullscreens — it names the shape it sits in and leaves that
            // one, never falling into the other on the way, the way the
            // bar's pair never does — and the season's own line rides
            // beside it. The sideways stage-only body wears the inline
            // shape: its leading pill is the way back instead. The small
            // window draws no strip at all: its top-left is the shared
            // chrome's way back to the page.
            if (immersive && showBar && !smallWindow)
              PositionedDirectional(
                top: 0,
                start: 0,
                end: 0,
                child: PlayerChromeReveal(
                  shift: -12,
                  child: PlayerTitleStrip(
                    title: _capsuleTitle,
                    immersive: true,
                    presentation: _presentationMode,
                    onExit: () {
                      _wake();
                      _leave();
                    },
                    verbs: (context, {required compact}) => _pictureVerbs(t, compact: compact),
                  ),
                ),
              ),
            // The bare sideways body, with no shell above it, keeps its way
            // back on the picture — the video page's fills shape. The
            // shell's own stage draws none: its way back stands in the
            // window's title bar above the stage.
            if (stageOnly && showBar && doors.isEmpty)
              PositionedDirectional(
                top: 0,
                start: 0,
                end: 0,
                child: PlayerChromeReveal(
                  shift: -12,
                  child: PlayerTitleStrip(
                    title: _capsuleTitle,
                    onBack: () {
                      _wake();
                      // A cold deep link leaves nothing to pop; the
                      // feed is the way out (the video page's own
                      // back pill).
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      } else {
                        context.go(RouteNames.popular);
                      }
                    },
                    verbs: (context, {required compact}) => _pictureVerbs(t, compact: compact),
                  ),
                ),
              ),
            // The picture's right edge, the room column's shape: the
            // frame's copy above the lock — take the shot, then hand the
            // picture over to the lock. Locked, the unlock pill is the
            // only thing drawn, whatever the page does next; the download
            // lives in the more container now. The small window's corners
            // belong to the shared chrome, so the column stands down there
            // — save as that unlock pill: a locked picture with no unlock
            // on it is a door bricked from inside.
            if (handle != null && (_locked || (!smallWindow && showBar)))
              Builder(
                builder: (edgeContext) {
                  // The doors ride the picture's edge only where no rail
                  // column stands beside it — the short landscape and the
                  // narrow document; the wide theatre's floors live on the
                  // rail, the fullscreen's in the dock (the video page's
                  // own rule). No shell above reads as the wide shape.
                  final edgeDoors = WatchShape.of(edgeContext).short ? doors : const <WatchDetailDoor>[];
                  return PlayerEdgeActions(
                    locked: _locked,
                    onToggleLock: _toggleLock,
                    // The floors' way in — the room's chat door's own seat
                    // at the top of the cluster, one square per floor.
                    door: edgeDoors.isEmpty
                        ? null
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            spacing: DsSpace.s8,
                            children: [
                              for (final door in edgeDoors)
                                PlayerOverlaySquareButton(
                                  icon: door.icon,
                                  label: door.label,
                                  onPressed: () => unawaited(openWatchDetailDoor(context, door: door)),
                                ),
                            ],
                          ),
                    onScreenshot: handle.canCaptureScreenshot
                        ? () {
                            _wake();
                            unawaited(_screenshot());
                          }
                        : null,
                  );
                },
              ),
            // Keep the source notice clear of the top bar's picture verbs.
            if (_silent && !smallWindow)
              PositionedDirectional(
                top: DsSpace.s8,
                end: DsSpace.s8,
                child: DsBadge(label: Text(t.vod.pictureOnly), icon: const DsIcon(DsIcons.volumeOff)),
              ),
            // The bar away, the picture keeps one line at its foot: how far
            // the episode ran, and the strip that brings the bar back.
            // Locked, the line stands down too — nothing reads as chrome
            // but the unlock pill. The small window's chrome draws its own.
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
            if (!smallWindow && showBar && !covered)
              PositionedDirectional(
                bottom: 0,
                start: 0,
                end: 0,
                // The archive bar's own chrome, not this page's: one
                // face, one inset, and the archive's own buttons inside
                // it, so the two detail pages answer alike.
                child: PlayerChromeReveal(
                  shift: 12,
                  child: PlayerControlBar(
                    key: _barAnchor,
                    // The dock's solid slab under its hairline — the video
                    // page's and the small window's own face — so the
                    // season's bar reads as the stage's foot, the way the
                    // station's every player does.
                    solid: true,
                    padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
                    onFocusChange: _onControlsFocus,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: DsSpace.s4,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // The step to the next episode is announced and counted,
                        // so a viewer who is not done with this one can stop it.
                        if (_countdown > 0)
                          Align(alignment: AlignmentDirectional.centerEnd, child: _countdownNotice(t)),
                        // The preview's own last word: the stop is the
                        // members' wall, not the episode's end.
                        if (_previewEnded)
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: VodPictureNotice(
                              icon: DsIcons.crown,
                              text: t.vod.previewEnded,
                              actionLabel: t.vod.previewOpenMember,
                              onAction: _openMembership,
                            ),
                          ),
                        // The episode's download under way, then the line the
                        // episode is read by: the rows the page's bar and the
                        // small window's shade both carry, so neither goes
                        // unsaid because the window got small.
                        ?_downloadRow(t, theme, episode),
                        _seekLine(t),
                        // The bar's spacing and its buttons are the shared
                        // player's, so the season answers like the archive: one
                        // control line under the seek line — the transport
                        // leading it, the catalogues beside it and the way out
                        // at the line's end — and a line that cannot carry the
                        // catalogues gives them the one above, so play stays
                        // the first control of the bottom line whatever the
                        // width. The session verbs (the download, the frame
                        // copy) live in the picture's top pill and the rows
                        // over this one, not on it.
                        LayoutBuilder(
                          builder: (context, barConstraints) {
                            final barWidth = barConstraints.maxWidth;
                            final tv = PlayerBarTier.tvOf(context);
                            final gap = tv ? DsSpace.s8 : DsSpace.s4;
                            final control = PlayerBarTier.controlFootprint(context);
                            final pip = _presentationMode == PresentationMode.pip;
                            final previous = _hasPreviousEpisode;
                            final next = _hasNextEpisode;
                            // The bar's own width is the shared volume ladder's
                            // ruler.
                            final volumeWidth = playerBarVolumeWidth(barWidth);
                            // The catalogues' three answers, as their chips
                            // draw them.
                            final qualityLabel = _qualityMenuLabel(t);
                            final speedLabel = VodSpeedChoice.nearest(_speed).label;
                            final episodeLabel = episode == null
                                ? t.vod.episodes
                                : t.vod.episodeNo(index: episode.index);
                            final hasEpisodes = _seasonDetail != null && _seasonDetail!.episodes.length > 1;
                            // The line is read before it is laid out, by the
                            // shared rule and off the bar's own width: the
                            // words go first, then the line gives way to the
                            // one above.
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
                                if (qualities.isNotEmpty)
                                  PlayerBarChoice.extentOf(context, qualityLabel, compact: false),
                                PlayerBarChoice.extentOf(context, speedLabel, compact: false),
                                if (hasEpisodes) PlayerBarChoice.extentOf(context, episodeLabel, compact: false),
                              ],
                              glyphs: [
                                if (qualities.isNotEmpty)
                                  PlayerBarChoice.extentOf(context, qualityLabel, compact: true),
                                PlayerBarChoice.extentOf(context, speedLabel, compact: true),
                                if (hasEpisodes) PlayerBarChoice.extentOf(context, episodeLabel, compact: true),
                              ],
                            );
                            final compact = !line.words;
                            return PlayerBarRows(
                              // The shared reading decides: one line while the
                              // width carries all three groups, the catalogues
                              // on the line above when it does not — never a
                              // threshold of this page's own.
                              foldWidth: line.inline ? 0 : double.infinity,
                              foldAbove: true,
                              gap: gap,
                              start: Row(
                                spacing: gap,
                                children: [
                                  // The steps between episodes lead, the way
                                  // every serial's bar carries them: the
                                  // episode before, play, the episode after —
                                  // where the thumb starts, at every width. A
                                  // season is watched in both directions, and
                                  // the catalogue keeps the jump to any one.
                                  if (previous)
                                    PlayerBarButton(
                                      icon: DsIcons.skipBack,
                                      label: t.vod.previousPart,
                                      onPressed: () {
                                        _wake();
                                        _openSteppedEpisode(-1);
                                      },
                                    ),
                                  PlayerBarButton(
                                    // The station's own play and pause drawings —
                                    // the one face every player's biggest button
                                    // wears.
                                    iconAsset: playing ? 'assets/icons/pause.svg' : 'assets/icons/play.svg',
                                    label: playing ? t.player.pause : t.player.play,
                                    onPressed: playable == null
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
                                        _openSteppedEpisode(1);
                                      },
                                    ),
                                  // The volume the archive bar carries: the
                                  // pair, then the slider, exactly where the
                                  // archive keeps them.
                                  PlayerBarButton(
                                    // The glyph answers the sound actually
                                    // heard: a global mute silences this
                                    // handle without flipping its own flag
                                    // (the video page's bar reads the same
                                    // effective state).
                                    icon: _effectivelyMuted ? DsIcons.volumeX : DsIcons.volume2,
                                    label: _effectivelyMuted ? t.player.unmute : t.player.mute,
                                    onPressed: playable == null
                                        ? null
                                        : () {
                                            _wake();
                                            unawaited(_toggleMute());
                                          },
                                  ),
                                  if (volumeWidth case final width?) _volumeSlider(t, width),
                                ],
                              ),
                              // The net under the reading: a catalogue the
                              // measure said fits and the type draws a hair
                              // wider scrolls here rather than painting past
                              // the bar.
                              middle: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  spacing: gap,
                                  children: [
                                    if (qualities.isNotEmpty)
                                      PlayerBarChoice(
                                        anchorKey: _qualityAnchor,
                                        label: t.player.quality,
                                        value: qualityLabel,
                                        icon: DsIcons.gauge,
                                        selected: _openPanel == 'quality',
                                        compact: compact,
                                        onPressed: () => _togglePanel('quality'),
                                      ),
                                    // The pace, the button the keyboard's comma
                                    // and period have always walked: the same
                                    // ladder the vod page lists, now with a
                                    // door of its own.
                                    PlayerBarChoice(
                                      anchorKey: _speedAnchor,
                                      label: t.player.speed,
                                      value: speedLabel,
                                      icon: DsIcons.timer,
                                      selected: _openPanel == 'speed',
                                      compact: compact,
                                      onPressed: playable == null ? null : () => _togglePanel('speed'),
                                    ),
                                    // The episodes catalogue, where the archive
                                    // keeps its parts. It rides the bar, so it
                                    // shows and hides with it.
                                    if (hasEpisodes)
                                      PlayerBarChoice(
                                        anchorKey: _episodesAnchor,
                                        label: t.vod.episodes,
                                        value: episodeLabel,
                                        icon: DsIcons.listVideo,
                                        selected: _openPanel == 'episodes',
                                        compact: compact,
                                        onPressed: () => _togglePanel('episodes'),
                                      ),
                                  ],
                                ),
                              ),
                              end: Row(
                                spacing: gap,
                                children: [
                                  // The window's own shape with the arrows that say
                                  // which way it goes — the desktop verb, present in
                                  // the immersive shell too, its pair beside it.
                                  if (_desktop && !pip)
                                    PlayerBarButton(
                                      icon: _presentationMode == PresentationMode.windowFullscreen
                                          ? DsIcons.squareShrinkUpLeftDownRight
                                          : DsIcons.squareExpandUpRightDownLeft,
                                      label: _presentationMode == PresentationMode.windowFullscreen
                                          ? t.player.windowFullscreenOff
                                          : t.player.windowFullscreenOn,
                                      selected: _presentationMode == PresentationMode.windowFullscreen,
                                      onPressed: playable == null
                                          ? null
                                          : () {
                                              _wake();
                                              unawaited(_presentationNotifier.toggleWindowFullscreen(playable.id));
                                            },
                                    ),
                                  // The system fullscreen, the phone's way
                                  // and the F key's. It reads as the way in
                                  // from the window's own fullscreen too: the
                                  // two variants answer to their own buttons,
                                  // and neither is the other's exit.
                                  if (!pip)
                                    PlayerBarButton(
                                      icon: _presentationMode == PresentationMode.fullscreen
                                          ? DsIcons.minimize
                                          : DsIcons.maximize,
                                      label: _presentationMode == PresentationMode.fullscreen
                                          ? t.player.fullscreenOff
                                          : t.player.fullscreen,
                                      selected: _presentationMode == PresentationMode.fullscreen,
                                      onPressed: playable == null
                                          ? null
                                          : () {
                                              _wake();
                                              _toggleFullscreen();
                                            },
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                        // An open failure belongs to the alert alone — the
                        // stage is covered by it and the same sentence in
                        // the bar would read twice. The bar's line carries
                        // the post-open failures only (a seek the engine
                        // refused); the small window's chrome, which has
                        // no alert, keeps its own ungated line.
                        if (handle != null && _error != null) _barError(theme, _error!),
                      ],
                    ),
                  ),
                ),
              ),
            // The bar's pickers hang their cards over the picture: a tap
            // anywhere else closes whichever one stands. The small window
            // has no bar to hang a card from and no room for one — its
            // chrome is the shared one's — so a catalogue left open before
            // the window shrank waits there for the page to come back.
            if (!smallWindow && _openPanel != null)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _closePanel,
                  child: const SizedBox.expand(),
                ),
              ),
            if (!smallWindow && showBar && _openPanel == 'quality' && qualities.isNotEmpty)
              PlayerPanelHost(
                anchorKey: _qualityAnchor,
                barKey: _barAnchor,
                width: kPlayerPanelChoiceWidth,
                child: PlayerOverlayPanel(
                  title: t.player.quality,
                  children: [
                    // The ladder as the station's own menu lists it: a rung
                    // this session cannot open — the members', above what it
                    // reaches — stays in sight, muted with the reason, and
                    // not to be picked.
                    for (final quality in qualities)
                      PlayerPanelOption(
                        label: quality.label,
                        detail: quality.locked ? t.vod.qualityMembersOnly : null,
                        selected: !quality.locked && quality.qn == _openedQn,
                        onPressed: quality.locked
                            ? null
                            : () {
                                _closePanel();
                                final current = _episodeOf(_openedIdentity);
                                if (current != null) {
                                  unawaited(_openEpisode(current, qn: quality.qn, resumeFrom: _transport?.position));
                                }
                              },
                      ),
                  ],
                ),
              ),
            if (!smallWindow && showBar && _openPanel == 'speed')
              PlayerPanelHost(
                anchorKey: _speedAnchor,
                barKey: _barAnchor,
                width: kPlayerPanelSpeedWidth,
                // Hung on the button rather than the bar's top: the seek
                // row sits above the transport row, and the card reads as
                // the speed button's own menu.
                hugTrigger: true,
                child: PlayerOverlayPanel(
                  title: t.player.speed,
                  children: [
                    for (final choice in VodSpeedChoice.values)
                      PlayerPanelOption(
                        label: choice.label,
                        selected: choice.value == _speed,
                        onPressed: playable == null
                            ? null
                            : () {
                                _closePanel();
                                unawaited(_setSpeed(choice.value));
                              },
                      ),
                  ],
                ),
              ),
            // The episodes catalogue: the bar's list chip hangs it over
            // the picture — one row per episode, the one playing lit, the
            // number jump kept as the catalogue's own first row.
            if (!smallWindow && showBar && _openPanel == 'episodes')
              PlayerPanelHost(anchorKey: _episodesAnchor, barKey: _barAnchor, width: 280, child: _episodesCatalogue()),
            // The desktop's small window: the shared surface — the drag
            // band along its top edge and the chrome over the whole
            // picture, assembled by the shared kit — and the countdown to
            // the next episode as its pill over the two. The bar carries
            // that offer above its seek line; stacked into a shade this
            // short it would push the bar up over the corners, and over
            // the close with them. A failure that outlives recovery keeps
            // the chrome up, the error riding its own progress line.
            if (smallWindow)
              PlayerSmallWindowSurface(
                visible: showBar || _error != null,
                playing: playing,
                title: _capsuleTitle,
                onRestore: () {
                  _wake();
                  unawaited(_togglePip());
                },
                onClose: () {
                  _wake();
                  // A refused pause is the engine's event to report, not
                  // the close's (the sleep timer's fire is the same
                  // shape); the window closes either way.
                  unawaited(_playableHandle?.pause().catchError((Object _) {}));
                  final close = ref.read(roomLeaveProvider);
                  if (close != null) {
                    unawaited(close());
                    return;
                  }
                  // The page's own window cannot close itself: the
                  // episode stops and the small window hands the page
                  // back.
                  _leave();
                },
                onWake: _wake,
                // The top bar is opaque: hand its drags to the window move
                // the picture already starts, so grabbing the title moves
                // the window too.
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
                        unawaited(_toggleMute());
                      },
                volume: _playableHandle?.volume ?? _volume,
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
                progress: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s4,
                  children: [
                    ?_downloadRow(t, theme, _episode),
                    _seekLine(t),
                    if (_error case final error?) _barError(theme, error),
                  ],
                ),
                pinned: ref.watch(playbackSettingsProvider.select((settings) => settings.windowsPipAlwaysOnTop)),
                onTogglePin: () {
                  final next = !ref.read(playbackSettingsProvider).windowsPipAlwaysOnTop;
                  unawaited(ref.read(playbackSettingsProvider.notifier).setWindowsPipAlwaysOnTop(value: next));
                  // The window may be on its way down when the toggle
                  // lands: a rejected platform verb must not fall into the
                  // zone unheard (the huya player's own net).
                  unawaited(ref.read(desktopWindowHostProvider).setAlwaysOnTop(value: next).catchError((Object _) {}));
                },
              ),
            // The offer rides out the lock, the main stage's reading: the
            // step to the next episode is announced wherever it is made —
            // the bar stands down when locked, and an auto-advance with no
            // offer to cancel reads as the picture changing its own mind.
            // The cancel is a one-time offer, not a watching verb, the
            // unlock pill's own reading. One notice, whatever gates are
            // open: a second copy of it painted the pill twice over.
            if ((showBar || _locked) && _countdown > 0) Positioned.fill(child: Center(child: _countdownNotice(t))),
          ],
        ),
      ),
    );
  }

  /// The length every timeline here reads: the engine's own answer while it
  /// has one, else the episode ladder's figure — the composite DASH open can
  /// swallow the engine's one-shot duration event (the video page's mirror
  /// carries the same note), and a zero reading is the engine saying
  /// nothing, not the episode being endless.
  Duration _durationOf(PlayerTransportState? transport) {
    for (final candidate in <Duration?>[transport?.duration, _episodeOf(_openedIdentity)?.duration]) {
      if (candidate != null && candidate.inMilliseconds > 0) return candidate;
    }
    return Duration.zero;
  }

  /// How long the episode on the picture runs: the engine's own reading of
  /// it, else the figure the ladder named for the episode.
  Duration get _episodeDuration => _durationOf(_transport);

  /// Whether the opened answer is the episode's preview cut: the source said
  /// so itself, or the media it served runs meaningfully shorter than the
  /// length the ladder names — the station's members-only answer, which
  /// stops at the preview's end with no word unless the page gives it one.
  bool get _inPreview {
    final play = _play;
    if (play == null) return false;
    if (play.isPreview == true) return true;
    final served = play.length;
    if (served == null) return false;
    final whole = _episodeOf(_openedIdentity)?.duration;
    if (whole == null) return false;
    return whole - served > const Duration(minutes: 2);
  }

  /// How long the served preview actually runs: the opened file's own
  /// reading — the preview cut the source handed out — else the answer's
  /// declared length. The answer's `timelength` claims the whole episode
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

  /// The bar's quarter-second beat: builds only where the walking clock can
  /// be seen — the chrome up, the picture unlocked, the episode playing —
  /// and only where a report has not just landed (the report's own rebuild
  /// carries the fresher word; the beat must not double it).
  void _onBarTick(Timer _) {
    if (!mounted || _disposed) return;
    if (!(_transport?.isPlaying ?? false)) return;
    if (_locked || !_controlsVisible) return;
    if (DateTime.now().difference(_transportAt) < const Duration(milliseconds: 150)) return;
    setState(() {});
  }

  /// Where the episode stands: the second a drag is holding the line on,
  /// else the clock the bar reads — the engine's last word, walked forward
  /// by the page's own clock while the episode plays, so a report that
  /// lands late (an engine whose event pump paused while the picture ran
  /// on) never parks the thumb. The next report lands the reading back on
  /// the engine's own truth; the walk never reads past the episode's end.
  Duration get _episodePosition {
    if (_dragSeconds case final drag?) return Duration(milliseconds: (drag * 1000).round());
    final transport = _transport;
    final position = transport?.position ?? Duration.zero;
    if (!(transport?.isPlaying ?? false)) return position;
    final walked = position + DateTime.now().difference(_transportAt);
    final total = _episodeDuration;
    if (total > Duration.zero && walked > total) return total;
    return walked;
  }

  /// The season's own seek line: the clocks come from the shared layer, and
  /// the line — the preview, the cover thumb — rides the slot the layer
  /// leaves for it. The page's bar and the small window's shade draw the
  /// same one, so a drag speaks the same two callbacks wherever it starts.
  Widget _seekLine(Translations t) => PlayerSeekLayer.replay(
    position: _episodePosition,
    duration: _episodeDuration,
    buffered: _transport?.buffer.ranges ?? const [],
    seekBar: VodSeekBar(
      position: _episodePosition,
      duration: _episodeDuration,
      semanticLabel: t.player.progress,
      buffered: _transport?.buffer.ranges ?? const [],
      coverUrl: ref.read(vodSeasonDetailProvider(widget.seasonId)).value?.coverUrl,
      showPreview: ref.watch(vodPlaybackSettingsProvider).seekPreview,
      onScrub: (seconds) => setState(() => _dragSeconds = seconds),
      onSeek: (seconds) {
        setState(() => _dragSeconds = null);
        unawaited(_seekTo(seconds));
      },
    ),
  );

  /// The sound's level on the bar, [width] wide: the one slider the page's
  /// bar and the small window's shade trim the volume with.
  Widget _volumeSlider(Translations t, double width) => SizedBox(
    width: width,
    child: DsSlider(
      value: ((_playableHandle?.volume ?? _volume) * 100).clamp(0.0, 100.0),
      max: 100,
      style: const DsSliderStyle(
        height: 24,
        trackHeight: 4,
        trackColor: OnVideoColors.track,
        fillColor: OnVideoColors.foreground,
        thumbColor: OnVideoColors.foreground,
        thumbSize: 12,
      ),
      onChanged: _playableHandle == null
          ? null
          : (value) {
              _wake();
              unawaited(_setVolume(value / 100));
            },
      semanticLabel: t.player.volume,
    ),
  );

  /// The offer the end of an episode makes: the next one opening when the
  /// countdown runs out, and the word that stops it. A pill over what it
  /// stands on — a one-time offer that leaves when taken, not a watching
  /// verb — so the bar sets it at its line's end and the small window
  /// floats it over the picture.
  Widget _countdownNotice(Translations t) => VodPictureNotice(
    icon: DsIcons.listVideo,
    text: t.vod.nextPartIn(seconds: _countdown),
    actionLabel: t.common.cancel,
    onAction: _cancelCountdown,
  );

  /// The episode's download under way, the row the bar keeps above its seek
  /// line: how far the file is, and the pause that holds it there. Null
  /// when nothing of this episode is in the queue's hands.
  Widget? _downloadRow(Translations t, DsThemeData theme, VodEpisode? episode) {
    if (_episodeDownload(episode) case final download?
        when download.phase == VodDownloadPhase.running || download.phase == VodDownloadPhase.queued) {
      return Row(
        spacing: DsSpace.s8,
        children: [
          const DsSpinner(style: DsSpinnerStyle(size: 12)),
          Expanded(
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
          DsTooltip(
            message: t.player.downloadPause,
            excludeFromSemantics: true,
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.player.downloadPause,
              onPressed: () => unawaited(ref.read(vodDownloadsProvider.notifier).pause(download.id)),
              icon: const DsIcon(DsIcons.pause),
            ),
          ),
        ],
      );
    }
    return null;
  }

  /// What the picture has to report — a source that would not open, a seek
  /// the engine refused — [message] on one line under the transport, in the
  /// theme's danger ink. It rides the bar rather than covering the picture:
  /// a refused seek is not the end of the episode.
  Widget _barError(DsThemeData theme, String message) => Padding(
    padding: const EdgeInsetsDirectional.only(top: DsSpace.s4),
    child: Text(
      message,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.caption.copyWith(color: theme.colors.danger.text),
    ),
  );
}

/// Whether this host offers the desktop-only window-fullscreen button — the
/// room bar's own rule: the picture filling the app window while the window
/// stays a window is a desktop shell's verb.
bool get _desktop =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux);

/// One cinema season as the page opens with it: the mockup's poster head —
/// the front at its own 3:4 with the score on its corner, and beside it the
/// name, the tags, the figures, the episode on the picture, the actions row
/// (立即播放, download, share) and the blurb folded to two lines.
/// The wide rail's head, the live room's chat header carried over: the
/// season's poster at its start — the shared element the grid card flew
/// here as, with the score on its corner — the name and the episode on the
/// picture beside it, and the fold at the row's end. A press on the words
/// opens the details door, the room identity's own verb.
final class _SeasonRailHead extends StatelessWidget {
  const _SeasonRailHead({
    required this.season,
    required this.episode,
    required this.showDetails,
    required this.open,
    required this.onToggleOpen,
    required this.focusNode,
    required this.onOpenDetails,
  });

  final VodSeasonDetail season;
  final VodEpisode? episode;

  /// Whether the score appears — the station's own details switch.
  final bool showDetails;

  /// Whether the rail this head leads currently stands.
  final bool open;
  final VoidCallback onToggleOpen;
  final FocusNode focusNode;
  final VoidCallback onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final rating = showDetails ? season.rating : '';
    final cover = season.coverUrl;
    final current = episode;
    final fallback = CoverFallback(title: season.title, padding: const EdgeInsets.all(DsSpace.s8));
    return DecoratedBox(
      // The head carries its own bottom hairline, the room chat header's
      // own edge.
      decoration: BoxDecoration(
        border: BorderDirectional(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s12, DsSpace.s8, DsSpace.s12),
        child: Row(
          spacing: DsSpace.s8,
          children: [
            PlSharedElementTarget(
              // The flight's landing: the rail head's poster, the same
              // picture the grid card showed. The slot hides while the ghost
              // is in the air and tone-fades in as it hands over.
              tag: 'vod-season:${season.seasonId}',
              reveal: true,
              radius: BorderRadius.circular(theme.radii.control(8)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(theme.radii.control(8)),
                child: SizedBox(
                  width: 64,
                  height: 85,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (cover == null || cover.isEmpty)
                        fallback
                      else
                        DsImage(
                          image: cachedImage(cover, policy: ImageCachePolicies.videoCover),
                          width: 64,
                          height: 85,
                          semanticLabel: season.title,
                          fallback: fallback,
                        ),
                      // The score on the poster's corner, the mockup's accent
                      // stamp: the one figure worth reading before the words.
                      if (rating.isNotEmpty)
                        PositionedDirectional(
                          top: DsSpace.s4,
                          end: DsSpace.s4,
                          child: _seasonScoreBadge(context, rating),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              // The words open the details door — a press anywhere on them,
              // the room identity's own verb.
              child: DsPressable(
                semanticLabel: t.vod.detailsTitle,
                onPressed: onOpenDetails,
                builder: (context, states, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: DsSpace.s4,
                  children: [
                    Text(
                      season.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.bodyStrong.copyWith(color: colors.text),
                    ),
                    if (current != null)
                      Text(
                        _vodEpisodeTitle(current, t),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                      ),
                  ],
                ),
              ),
            ),
            DsTooltip(
              message: t.common.previewCollapseList,
              excludeFromSemantics: true,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                focusNode: focusNode,
                semanticExpanded: open,
                onPressed: onToggleOpen,
                icon: const DsIcon(DsIcons.panelRightClose),
                semanticLabel: t.common.previewCollapseList,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The score in the mockup's accent stamp: white digits on the accent fill,
/// the poster corner saying the one figure worth reading before the words.
Widget _seasonScoreBadge(BuildContext context, String text) {
  final theme = DsTheme.of(context);
  final colors = DsTheme.colorsOf(context);
  return DsBadge(
    label: Text(text),
    dot: false,
    style: DsBadgeStyle(
      background: colors.accent,
      foreground: colors.onAccent,
      borderRadius: BorderRadius.circular(theme.radii.control(18)),
      textStyle: theme.typography.numeric(
        theme.typography.caption.copyWith(color: colors.onAccent, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

/// The season's information block, the video watch page's own shape: the
/// name and where it stands, the tags, the figures, the episode on the
/// picture, the season's verbs and the folded blurb — no card, no backdrop,
/// the words on the page's ground. The narrow document carries it under its
/// picture, and the details door opens it again.
final class _SeasonInfoBlock extends StatelessWidget {
  const _SeasonInfoBlock({
    required this.season,
    required this.episode,
    required this.showDetails,
    required this.onPlay,
    required this.onDownload,
    required this.onShare,
    required this.writingFollow,
    required this.onSetFollow,
    required this.alerts,
    this.padding = const EdgeInsetsDirectional.fromSTEB(DsSpace.s16, DsSpace.s4, DsSpace.s16, DsSpace.s8),
  });

  final VodSeasonDetail season;
  final VodEpisode? episode;

  /// Whether the figures, the blurb, the cast and the makers appear — the
  /// station's own switch, the same one the video page's details answer to.
  final bool showDetails;

  /// Puts a picture on; null keeps the verb inert (no episode to open).
  final VoidCallback? onPlay;

  /// Hands the episode to the queue; null keeps it inert.
  final VoidCallback? onDownload;

  /// Shares the season's web address.
  final VoidCallback onShare;

  /// Whether a follow write is already in flight.
  final bool writingFollow;

  /// Flips the season's follow; null keeps the button away — a guest who
  /// already keeps the season reads the badge instead.
  final ValueChanged<bool>? onSetFollow;

  /// What the page says before the block: a failure and its way back, the
  /// members-only cut's notice.
  final List<Widget> alerts;
  final EdgeInsetsDirectional padding;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final rating = showDetails ? season.rating : '';
    // A film's state line is its release day, which already says the year;
    // only a series' line leaves the year for the tags to say.
    final stateNamesYear = season.subtitle.contains(RegExp(r'\d{4}'));
    final published = season.publishedAt;
    final area = season.area;
    // The tags row leads with where and when — the mockup's `2026 · 日本` —
    // then the source's own subject tags. The score stays on the poster's
    // corner; where the block stands without one, the name row says it.
    final String? lead;
    if (area.isNotEmpty) {
      lead = published != null && !stateNamesYear ? '${published.year} · $area' : area;
    } else {
      lead = published != null && !stateNamesYear ? '${published.year}' : null;
    }
    final plays = season.viewCount;
    final danmaku = season.danmakuCount;
    final facts = [
      if (showDetails && plays != null && plays > 0) '${AudienceFormat.format(plays)} ${t.vod.views}',
      if (showDetails && danmaku != null && danmaku > 0) '${AudienceFormat.format(danmaku)} ${t.vod.danmaku}',
      if (season.subtitle.isNotEmpty) season.subtitle,
    ];
    final current = episode;
    final score = rating.isEmpty ? null : _seasonScoreBadge(context, rating);
    final kept = onSetFollow == null && season.followed;
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s8,
        children: [
          for (final alert in alerts) alert,
          LayoutBuilder(
            builder: (context, constraints) {
              final title = Text(
                season.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.title.copyWith(fontWeight: FontWeight.w600, color: colors.text),
              );
              final badge = DsBadge(
                label: Text(t.vod.following, maxLines: 1, overflow: TextOverflow.ellipsis),
                dot: false,
              );
              final roomy =
                  constraints.maxWidth >= LiveWindow.pair && AdaptiveLayoutScope.textScalerOf(context).scale(14) <= 21;
              if (!roomy) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s4,
                  children: [title, ?score, if (kept) badge],
                );
              }
              return Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(child: title),
                  ?score,
                  if (kept) Flexible(child: badge),
                ],
              );
            },
          ),
          if (lead != null || season.styles.isNotEmpty)
            Wrap(
              spacing: DsSpace.s6,
              runSpacing: DsSpace.s6,
              children: [
                // A source style longer than the run stays one line: an
                // unbounded badge child cannot wrap wider than the column
                // without an overflow stripe.
                if (lead != null) DsBadge(label: Text(lead, maxLines: 1, overflow: TextOverflow.ellipsis), dot: false),
                for (final style in season.styles)
                  DsBadge(label: Text(style, maxLines: 1, overflow: TextOverflow.ellipsis), dot: false),
              ],
            ),
          if (facts.isNotEmpty)
            Text(
              facts.join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            ),
          if (current != null)
            LayoutBuilder(
              builder: (context, constraints) {
                final line = Text(
                  _vodEpisodeTitle(current, t),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.copyWith(color: colors.text),
                );
                final badge = DsBadge(
                  label: Text(t.vod.episodeNo(index: current.index), maxLines: 1, overflow: TextOverflow.ellipsis),
                  dot: false,
                );
                final roomy =
                    constraints.maxWidth >= LiveWindow.pair &&
                    AdaptiveLayoutScope.textScalerOf(context).scale(14) <= 21;
                if (!roomy) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s4,
                    children: [badge, line],
                  );
                }
                return Row(
                  spacing: DsSpace.s6,
                  children: [
                    Flexible(child: badge),
                    Expanded(child: line),
                  ],
                );
              },
            ),
          // The season's verbs, the block's own row: the ask first, the
          // keep-verbs and the session verbs after.
          Wrap(
            spacing: DsSpace.s8,
            runSpacing: DsSpace.s8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DsButton(
                variant: DsButtonVariant.primary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.play, size: 14),
                onPressed: onPlay,
                child: Text(t.vod.playNow),
              ),
              if (onSetFollow != null)
                DsButton(
                  variant: season.followed ? DsButtonVariant.secondary : DsButtonVariant.primary,
                  size: DsSize.sm,
                  onPressed: writingFollow ? null : () => onSetFollow!(!season.followed),
                  child: Text(season.followed ? t.vod.following : t.vod.seasonFollow),
                ),
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.download, size: 14),
                onPressed: onDownload,
                child: Text(t.player.download),
              ),
              DsTooltip(
                message: t.vod.share,
                excludeFromSemantics: true,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.vod.share,
                  onPressed: onShare,
                  icon: const DsIcon(DsIcons.share),
                ),
              ),
            ],
          ),
          if (showDetails && season.evaluate.isNotEmpty) VodFoldedText(text: season.evaluate, maxLines: 3),
          if (showDetails && (season.actors.isNotEmpty || season.staff.trim().isNotEmpty))
            _SeasonCredits(actors: season.actors, staff: season.staff.trim()),
        ],
      ),
    );
  }
}

/// The season's verbs between the rail head and the tabs — the play, the
/// follow, the download and the share — the room drawer's own seat.
final class _SeasonActionsRow extends StatelessWidget {
  const _SeasonActionsRow({
    required this.onPlay,
    required this.followed,
    required this.writingFollow,
    required this.onSetFollow,
    required this.onDownload,
    required this.onShare,
  });

  final VoidCallback onPlay;
  final bool followed;
  final bool writingFollow;
  final ValueChanged<bool>? onSetFollow;
  final VoidCallback? onDownload;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s8),
      child: Wrap(
        spacing: DsSpace.s8,
        runSpacing: DsSpace.s8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DsButton(
            variant: DsButtonVariant.primary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.play, size: 14),
            onPressed: onPlay,
            child: Text(t.vod.playNow),
          ),
          if (onSetFollow != null)
            DsButton(
              variant: followed ? DsButtonVariant.secondary : DsButtonVariant.primary,
              size: DsSize.sm,
              onPressed: writingFollow ? null : () => onSetFollow!(!followed),
              child: Text(followed ? t.vod.following : t.vod.seasonFollow),
            ),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.download, size: 14),
            onPressed: onDownload,
            child: Text(t.player.download),
          ),
          DsTooltip(
            message: t.vod.share,
            excludeFromSemantics: true,
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.vod.share,
              onPressed: onShare,
              icon: const DsIcon(DsIcons.share),
            ),
          ),
        ],
      ),
    );
  }
}

/// The ladder as the rail's floor: the season's episodes as compact tiles —
/// a long season wears the batch chips first (1-10, 11-20 …), and the grid
/// under them shows the picked batch only. One tile is two lines at most:
/// the number and the length, then the name folding into an ellipsis — the
/// full words stay with the page's own title. The playing tile wears the
/// selected state, the grid opens on its batch and is brought to its row,
/// and the jump verb still asks for a number whatever batch it lives in.
final class _SeasonEpisodeList extends StatefulWidget {
  const _SeasonEpisodeList({required this.episodes, required this.current, required this.onOpen});

  final List<VodEpisode> episodes;

  /// The episode the page is playing, when one is.
  final VodEpisode? current;

  /// Runs when the viewer picks another episode.
  final void Function(VodEpisode episode) onOpen;

  @override
  State<_SeasonEpisodeList> createState() => _SeasonEpisodeListState();
}

final class _SeasonEpisodeListState extends State<_SeasonEpisodeList> {
  final ScrollController _scroll = ScrollController();

  /// One batch's size: the chips read 1-10, 11-20, and a season past this
  /// many episodes wears the batch row at all — the shelf's own page size,
  /// halved for the door's narrower floor.
  static const int _batchSize = 10;

  /// A tile's own measure: the grid keeps every tile at it, so the playing
  /// episode's row is one multiplication away. [_tileMaxExtent] is the width
  /// a tile grows to before this grid lays another column.
  static const double _tileExtent = 56;
  static const double _tileMaxExtent = 168;

  /// The batch the grid shows, and the columns the last build laid it out
  /// with — the scroll-to-playing reads both.
  int _batch = 0;
  int _columns = 1;

  @override
  void initState() {
    super.initState();
    _adoptBatch();
    _scheduleScroll();
  }

  @override
  void didUpdateWidget(_SeasonEpisodeList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current?.id != widget.current?.id || !identical(oldWidget.episodes, widget.episodes)) {
      _adoptBatch();
      _scheduleScroll();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// The batch the playing episode lives in; nothing playing keeps the
  /// first, so a cold open reads the season from its head.
  void _adoptBatch() {
    final current = widget.current;
    if (current == null || widget.episodes.isEmpty) {
      _batch = 0;
      return;
    }
    final index = widget.episodes.indexWhere((candidate) => candidate.id == current.id);
    _batch = index < 0 ? 0 : index ~/ _batchSize;
  }

  /// Brings the episode on the picture into the window: a beat late, so the
  /// grid's own extent exists to measure against. The target rides the top
  /// of the window and never past the grid's end; an episode outside the
  /// batch in view leaves the grid at its head.
  void _scheduleScroll() {
    final current = widget.current;
    if (current == null) return;
    final index = widget.episodes.indexWhere((candidate) => candidate.id == current.id);
    if (index < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final local = index - _batch * _batchSize;
      if (local < 0) {
        _scroll.jumpTo(0);
        return;
      }
      final row = local ~/ math.max(1, _columns);
      final target = row * (_tileExtent + DsSpace.s6);
      final top = _scroll.position.maxScrollExtent;
      _scroll.jumpTo(target <= 0 ? 0.0 : (target < top ? target : top));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final episodes = widget.episodes;
    final batches = (episodes.length + _batchSize - 1) ~/ _batchSize;
    final batch = batches == 0 ? 0 : _batch.clamp(0, batches - 1);
    final startNo = batch * _batchSize;
    final shown = episodes.sublist(startNo, math.min(startNo + _batchSize, episodes.length));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s4),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              if (batches > 1)
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    child: Row(
                      spacing: DsSpace.s6,
                      children: [
                        for (var i = 0; i < batches; i++)
                          DsChip(
                            label: Text('${i * _batchSize + 1}-${math.min((i + 1) * _batchSize, episodes.length)}'),
                            selected: i == batch,
                            semanticLabel:
                                '${t.vod.episodes} ${i * _batchSize + 1}-${math.min((i + 1) * _batchSize, episodes.length)}',
                            onChanged: (_) {
                              setState(() => _batch = i);
                              _scheduleScroll();
                            },
                          ),
                      ],
                    ),
                  ),
                )
              else
                const Spacer(),
              DsButton.icon(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                icon: const DsIcon(DsIcons.listOrdered, size: 16),
                semanticLabel: t.vod.episodesJump,
                onPressed: () => unawaited(_jump(context, t)),
              ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // The grid's own geometry, remembered for the scroll: the
              // playing tile's row is its place in the batch over the
              // columns this width laid out.
              final columns = math.max(1, (constraints.maxWidth / (_tileMaxExtent + DsSpace.s6)).ceil());
              _columns = columns;
              return GridView.builder(
                controller: _scroll,
                padding: EdgeInsetsDirectional.fromSTEB(
                  DsSpace.s12,
                  DsSpace.s4,
                  DsSpace.s12,
                  DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
                ),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: DsSpace.s6,
                  crossAxisSpacing: DsSpace.s6,
                  mainAxisExtent: _tileExtent,
                ),
                itemCount: shown.length,
                itemBuilder: (context, index) {
                  final candidate = shown[index];
                  final title = candidate.title.trim();
                  return _EpisodeTile(
                    episode: candidate,
                    number: int.tryParse(candidate.index.trim())?.toString().padLeft(2, '0') ?? candidate.index.trim(),
                    title: title.isEmpty ? null : title,
                    semanticLabel: _vodEpisodeTitle(candidate, t),
                    selected: candidate.id == widget.current?.id,
                    duration: candidate.duration == null ? null : vodDurationText(candidate.duration!),
                    onPressed: () => widget.onOpen(candidate),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  /// Asks for an episode number and opens it; an empty or unknown answer
  /// leaves the ladder where it was (the shelf's own jump).
  Future<void> _jump(BuildContext context, Translations t) async {
    final episodes = widget.episodes;
    if (episodes.isEmpty) return;
    final position = await showVodJumpDialog(
      context,
      title: t.vod.episodesJump,
      count: episodes.length,
      parse: (typed) => _parseEpisodeJump(episodes, typed),
    );
    if (position == null || !mounted) return;
    // Bound the pick against the ladder as it stands now: a rebuild while
    // the dialog stood open may have replaced [episodes] wholesale.
    final fresh = widget.episodes;
    if (position < 0 || position >= fresh.length) return;
    widget.onOpen(fresh[position]);
  }
}

/// One episode tile of the ladder's grid: the number and the length on the
/// first line, the name on the second — anything past it an ellipsis, the
/// full words staying with the page's own title. The playing tile wears the
/// accent the selected row does, and a named episode without a name folds
/// to the number alone.
final class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({
    required this.episode,
    required this.number,
    required this.title,
    required this.semanticLabel,
    required this.selected,
    required this.duration,
    required this.onPressed,
  });

  final VodEpisode episode;

  /// The tile's own number, as the ladder writes it (`01`).
  final String number;

  /// The episode's name; null leaves the tile the number's line alone.
  final String? title;
  final String semanticLabel;
  final bool selected;
  final String? duration;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final title = this.title;
    final duration = this.duration;
    return DsPressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      builder: (context, states, child) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed);
        return DsFocusRing(
          focused: states.contains(WidgetState.focused),
          borderRadius: BorderRadius.circular(theme.radii.control(8)),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s4, DsSpace.s8, DsSpace.s4),
            decoration: BoxDecoration(
              color: selected
                  ? colors.accent.withValues(alpha: 0.16)
                  : lit
                  ? colors.hover
                  : colors.surface,
              borderRadius: BorderRadius.circular(theme.radii.control(8)),
              border: Border.all(color: selected ? colors.accent.withValues(alpha: 0.4) : colors.border),
            ),
            alignment: AlignmentDirectional.center,
            child: child,
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s3,
        children: [
          Row(
            spacing: DsSpace.s6,
            children: [
              Text(
                number,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.numeric(
                  theme.typography.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: selected ? colors.accentText : colors.textMuted,
                  ),
                ),
              ),
              const Spacer(),
              if (duration != null)
                Text(
                  duration,
                  maxLines: 1,
                  style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
                ),
            ],
          ),
          if (title != null)
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(
                color: selected ? colors.accentText : colors.text,
                fontWeight: selected ? FontWeight.w600 : null,
              ),
            ),
        ],
      ),
    );
  }
}

/// A season's credits: the cast as name badges, and the makers' line —
/// the station writes it as `导演: … / 编剧: …` — folded behind its own
/// heading until asked for.
final class _SeasonCredits extends StatefulWidget {
  const _SeasonCredits({required this.actors, required this.staff});

  final List<String> actors;
  final String staff;

  @override
  State<_SeasonCredits> createState() => _SeasonCreditsState();
}

final class _SeasonCreditsState extends State<_SeasonCredits> {
  bool _staffOpen = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final staff = widget.staff;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s6,
      children: [
        Text(
          t.vod.seasonCast,
          style: theme.typography.caption.copyWith(color: colors.textMuted, fontWeight: FontWeight.w600),
        ),
        if (widget.actors.isNotEmpty)
          Wrap(
            spacing: DsSpace.s6,
            runSpacing: DsSpace.s6,
            children: [
              for (final actor in widget.actors)
                if (actor.trim().isNotEmpty)
                  DsBadge(label: Text(actor.trim(), maxLines: 1, overflow: TextOverflow.ellipsis), dot: false),
            ],
          ),
        if (staff.isNotEmpty) ...[
          DsPressable(
            semanticLabel: t.vod.seasonStaff,
            selected: _staffOpen,
            onPressed: () => setState(() => _staffOpen = !_staffOpen),
            builder: (context, states, _) {
              final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
              return DsFocusRing(
                focused: states.contains(WidgetState.focused),
                borderRadius: BorderRadius.circular(theme.radii.control(8)),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s4,
                    children: [
                      Text(
                        t.vod.seasonStaff,
                        style: theme.typography.caption.copyWith(
                          color: lit || _staffOpen ? colors.accentText : colors.textMuted,
                        ),
                      ),
                      DsIcon(
                        _staffOpen ? DsIcons.chevronUp : DsIcons.chevronDown,
                        size: theme.sizes.iconXs,
                        color: lit || _staffOpen ? colors.accentText : colors.textMuted,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: AlignmentDirectional.topStart,
            child: _staffOpen
                ? Padding(
                    padding: const EdgeInsetsDirectional.only(top: DsSpace.s4),
                    child: Text(staff, style: theme.typography.caption.copyWith(color: colors.textMuted, height: 1.6)),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ],
    );
  }
}

/// One group of a season's non-feature episodes — the trailers, the
/// behind-the-scenes — folded behind its own name under the main ladder;
/// opening it shows the same shelf the episodes read.
final class _SeasonExtrasGroup extends StatefulWidget {
  const _SeasonExtrasGroup({
    required this.title,
    required this.episodes,
    required this.current,
    required this.onOpen,
    super.key,
  });

  final String title;
  final List<VodEpisode> episodes;
  final VodEpisode? current;
  final ValueChanged<VodEpisode> onOpen;

  @override
  State<_SeasonExtrasGroup> createState() => _SeasonExtrasGroupState();
}

final class _SeasonExtrasGroupState extends State<_SeasonExtrasGroup> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final playing = widget.current;
    final playingHere = playing != null && widget.episodes.any((episode) => episode.id == playing.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        DsPressable(
          semanticLabel: widget.title,
          selected: _open,
          onPressed: () => setState(() => _open = !_open),
          builder: (context, states, _) {
            final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
            return DsFocusRing(
              focused: states.contains(WidgetState.focused),
              borderRadius: BorderRadius.circular(theme.radii.control(8)),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s4),
                child: Row(
                  spacing: DsSpace.s8,
                  children: [
                    DsIcon(DsIcons.film, size: theme.sizes.iconSm, color: colors.textMuted),
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.labelStrong.copyWith(
                          color: lit || _open ? colors.accentText : colors.text,
                        ),
                      ),
                    ),
                    Text(
                      '${widget.episodes.length}',
                      style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle)),
                    ),
                    DsIcon(
                      _open ? DsIcons.chevronUp : DsIcons.chevronDown,
                      size: theme.sizes.iconSm,
                      color: colors.textMuted,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          alignment: AlignmentDirectional.topStart,
          // A group holding the episode on the picture opens by itself: the
          // playing row must not sit folded out of sight.
          child: _open || playingHere
              ? _EpisodesSection(
                  episodes: widget.episodes,
                  current: playingHere ? playing : null,
                  onOpen: widget.onOpen,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// A season's episodes, [kVodEpisodeGroup] at a time with a pager and a jump
/// box when they run past one group — the episode shelf's pattern shared with
/// the video page's parts, for the seasons that run to hundreds of episodes.
const int kVodEpisodeGroup = 20;

/// The information line under an episode card's cover: one caption line held
/// at a fixed height, so a row's cards all end at the same line whatever the
/// column width — the season card's own measure, at an episode's size.
const double kVodEpisodeInfoExtent = 46;

double vodEpisodeInfoExtent(BuildContext context) {
  final caption = DsTheme.of(context).typography.caption;
  final line = AdaptiveLayoutScope.textScalerOf(context).scale((caption.fontSize ?? 12) * (caption.height ?? 1.2));
  return math.max(kVodEpisodeInfoExtent, line * 2 + DsSpace.s8 + DsSpace.s3);
}

/// The widest an episode card gets before the shelf takes another column, and
/// the bounds it keeps whatever the window says: four across on a desktop,
/// two on a phone — the mockup's own two counts.
const double kVodEpisodeMaxExtent = 280;
const int kVodEpisodeMaxColumns = 4;
const int kVodEpisodeMinColumns = 2;

/// The columns a shelf [content] pixels wide takes: as many as keep a card at
/// or under [kVodEpisodeMaxExtent], within the mockup's two-to-four bounds.
/// [crossSpacing] is the viewer's own column spacing, so the count always
/// leaves room for the gaps it will really draw.
int episodeColumnsForWidth(double content, {required double crossSpacing}) {
  if (content <= 0) return kVodEpisodeMinColumns;
  double width(int columns) => (content - crossSpacing * (columns - 1)) / columns;
  var columns = 1;
  while (columns < kVodEpisodeMaxColumns && width(columns) > kVodEpisodeMaxExtent) {
    columns++;
  }
  if (columns < kVodEpisodeMinColumns) return kVodEpisodeMinColumns;
  return columns;
}

String _vodEpisodeTitle(VodEpisode episode, Translations t) =>
    episode.title.trim().isEmpty ? t.vod.episodeNo(index: episode.index) : episode.title;

final class _EpisodesSection extends ConsumerStatefulWidget {
  const _EpisodesSection({required this.episodes, required this.current, required this.onOpen});

  final List<VodEpisode> episodes;

  /// The episode the page is playing, when one is.
  final VodEpisode? current;

  /// Runs when the viewer picks another episode.
  final void Function(VodEpisode episode) onOpen;

  @override
  ConsumerState<_EpisodesSection> createState() => _EpisodesSectionState();
}

final class _EpisodesSectionState extends ConsumerState<_EpisodesSection> {
  int _group = 0;

  @override
  void initState() {
    super.initState();
    _group = _groupOf(widget.current);
  }

  @override
  void didUpdateWidget(_EpisodesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Switching the playing episode turns the shelf to the page it sits on.
    if (oldWidget.current?.id != widget.current?.id) {
      setState(() => _group = _groupOf(widget.current));
    }
  }

  /// The group [episode] sits in, by its place in the season's list.
  int _groupOf(VodEpisode? episode) {
    if (episode == null) return 0;
    final position = widget.episodes.indexWhere((candidate) => candidate.id == episode.id);
    return position < 0 ? 0 : position ~/ kVodEpisodeGroup;
  }

  /// Asks for an episode number and opens it; an empty or unknown answer
  /// leaves the shelf where it was.
  Future<void> _jump() async {
    final episodes = widget.episodes;
    if (episodes.isEmpty) return;
    final position = await showVodJumpDialog(
      context,
      title: context.t.vod.episodesJump,
      count: episodes.length,
      parse: (typed) => _parseEpisodeJump(episodes, typed),
    );
    if (position == null || !mounted) return;
    // Bound the pick against the ladder as it stands now: a rebuild while
    // the dialog stood open may have replaced [widget.episodes] wholesale.
    final fresh = widget.episodes;
    if (position < 0 || position >= fresh.length) return;
    widget.onOpen(fresh[position]);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    // The gaps between the cards are the viewer's browsing spacing, the same
    // measure every feed on the station pages by.
    final browse = ref.watch(browseSettingsProvider);
    final crossSpacing = browse.crossSpacing;
    final mainSpacing = browse.mainSpacing;
    final episodes = widget.episodes;
    final groups = (episodes.length + kVodEpisodeGroup - 1) ~/ kVodEpisodeGroup;
    // An empty shelf has no groups to clamp into — the callers keep this
    // branch away today, and the guard keeps a future caller honest.
    final group = groups == 0 ? 0 : _group.clamp(0, groups - 1);
    final first = group * kVodEpisodeGroup;
    final shown = episodes.skip(first).take(kVodEpisodeGroup).toList();
    final last = first + shown.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final narrow =
                constraints.maxWidth < kPlaybackCompactBreakpoint ||
                AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
            final controls = <Widget>[
              if (groups > 1) ...[
                DsTooltip(
                  message: t.vod.episodesPrevious,
                  excludeFromSemantics: true,
                  child: DsButton.icon(
                    icon: const DsIcon(DsIcons.chevronLeft),
                    semanticLabel: t.vod.episodesPrevious,
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    onPressed: group > 0 ? () => setState(() => _group = group - 1) : null,
                  ),
                ),
                DsTooltip(
                  message: t.vod.episodesNext,
                  excludeFromSemantics: true,
                  child: DsButton.icon(
                    icon: const DsIcon(DsIcons.chevronRight),
                    semanticLabel: t.vod.episodesNext,
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    onPressed: group < groups - 1 ? () => setState(() => _group = group + 1) : null,
                  ),
                ),
              ],
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.listOrdered, size: 16),
                onPressed: () => unawaited(_jump()),
                child: Text(t.vod.episodesJump),
              ),
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s8,
              children: [
                SectionHeader(
                  title: t.vod.episodes,
                  count: episodes.length,
                  hint: groups > 1 ? '${first + 1}–$last / ${episodes.length}' : null,
                  trailing: narrow ? const <Widget>[] : controls,
                ),
                if (narrow)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: DsSpace.s8,
                      runSpacing: DsSpace.s8,
                      children: controls,
                    ),
                  ),
              ],
            );
          },
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final content = constraints.maxWidth;
            // A column with nothing to divide cannot size a tile; the page's
            // own layout never hands one in, but a guard keeps the delegate
            // honest.
            if (content <= 0) return const SizedBox.shrink();
            final columns = episodeColumnsForWidth(content, crossSpacing: crossSpacing);
            final tileWidth = (content - crossSpacing * (columns - 1)) / columns;
            final infoExtent = vodEpisodeInfoExtent(context);
            return GridView.builder(
              shrinkWrap: true,
              // The page's own scroll carries the shelf; the grid never
              // competes with it.
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: crossSpacing,
                mainAxisSpacing: mainSpacing,
                mainAxisExtent: tileWidth * 9 / 16 + infoExtent,
              ),
              itemCount: shown.length,
              itemBuilder: (context, index) {
                final candidate = shown[index];
                final playing = candidate.id == widget.current?.id;
                final title = _vodEpisodeTitle(candidate, t);
                return DsCard(
                  onPressed: () => widget.onOpen(candidate),
                  semanticLabel: candidate.title.trim().isEmpty
                      ? title
                      : '${t.vod.episodeNo(index: candidate.index)} ${candidate.title}',
                  style: DsCardStyle(
                    padding: EdgeInsets.zero,
                    hovered: DsCardStyle(background: colors.hover),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _episodeCover(candidate, context),
                            const Positioned.fill(
                              child: IgnorePointer(
                                child: DecoratedBox(decoration: BoxDecoration(gradient: kRoomCoverScrim)),
                              ),
                            ),
                            // The episode's number on the cover's corner;
                            // the one on the picture wears the accent, so
                            // the shelf always answers 观看到第几话.
                            PositionedDirectional(
                              top: DsSpace.s6,
                              start: DsSpace.s6,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(maxWidth: tileWidth - DsSpace.s12),
                                child: playing
                                    ? DsBadge(
                                        label: Text(
                                          t.vod.episodeNo(index: candidate.index),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        dot: false,
                                        style: DsBadgeStyle(
                                          background: colors.accent,
                                          foreground: colors.onAccent,
                                          borderRadius: BorderRadius.circular(theme.radii.control(18)),
                                          textStyle: theme.typography.numeric(
                                            theme.typography.caption.copyWith(
                                              color: colors.onAccent,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      )
                                    : RoomCoverChip(
                                        compact: true,
                                        text: t.vod.episodeNo(index: candidate.index),
                                        maxLines: 1,
                                        style: theme.typography.numeric(theme.typography.caption),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: infoExtent,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(DsSpace.s6, DsSpace.s4, DsSpace.s6, DsSpace.s4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            spacing: DsSpace.s3,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.caption.copyWith(
                                  color: playing ? colors.accent : colors.text,
                                  fontWeight: playing ? FontWeight.w600 : null,
                                ),
                              ),
                              if (candidate.duration != null)
                                Text(
                                  vodDurationText(candidate.duration!),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.numeric(
                                    theme.typography.caption.copyWith(color: colors.textMuted),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  /// An episode's cover, or the theme's stand-in.
  static Widget _episodeCover(VodEpisode episode, BuildContext context) {
    final title = _vodEpisodeTitle(episode, context.t);
    final fallback = CoverFallback(title: title, padding: const EdgeInsets.all(DsSpace.s8));
    final url = episode.coverUrl;
    if (url == null || url.isEmpty) return fallback;
    return DsImage(
      image: cachedImage(url, policy: ImageCachePolicies.videoCover),
      aspectRatio: 16 / 9,
      semanticLabel: title,
      fallback: fallback,
    );
  }
}

/// The season's loading shape: on a wide window the picture's room and the
/// rail's head, verbs and tab names; below the rail's width the picture over
/// the poster's block — the page opens shaped like itself instead of a
/// spinner on an empty canvas.
final class _SeasonSkeleton extends StatelessWidget {
  const _SeasonSkeleton();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = WatchShell.isWideShape(
          constraints.maxWidth.isFinite ? constraints.maxWidth : 1280,
          constraints.maxHeight.isFinite ? constraints.maxHeight : 720,
        );
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(
                child: ColoredBox(
                  color: OnVideoColors.ground,
                  child: Align(
                    alignment: AlignmentDirectional.topCenter,
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: ColoredBox(color: OnVideoColors.ground),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: kWatchSideRailDefault,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // The head: the poster's 3:4, the words beside it, the
                    // fold at the row's end.
                    const Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s12, DsSpace.s8, DsSpace.s12),
                      child: Row(
                        spacing: DsSpace.s8,
                        children: [
                          DsSkeleton(width: 64, height: 85),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: DsSpace.s8,
                              children: [
                                DsSkeleton(width: double.infinity, height: 14, strong: true),
                                DsSkeleton(width: 88, height: 12),
                              ],
                            ),
                          ),
                          DsSkeleton.circle(size: 28),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s8),
                      child: Wrap(
                        spacing: DsSpace.s8,
                        runSpacing: DsSpace.s8,
                        children: [
                          DsSkeleton(width: 84, height: 28),
                          DsSkeleton(width: 72, height: 28),
                          DsSkeleton(width: 72, height: 28),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12),
                      child: Wrap(
                        spacing: DsSpace.s12,
                        children: [DsSkeleton(width: 56, height: 22), DsSkeleton(width: 56, height: 22)],
                      ),
                    ),
                    const DsDivider(),
                    for (final _ in List<int>.generate(6, (i) => i))
                      const Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
                        child: SizedBox(
                          height: 40,
                          child: Row(
                            spacing: DsSpace.s8,
                            children: [
                              DsSkeleton(width: 120, height: 12),
                              Expanded(child: DsSkeleton(height: 12)),
                            ],
                          ),
                        ),
                      ),
                    const Expanded(
                      child: Center(child: DsSpinner(style: DsSpinnerStyle(size: 24))),
                    ),
                  ],
                ),
              ),
            ],
          );
        }
        // The narrow document: the picture, then the poster's block.
        final inset = PageLayoutScope.insetOf(context);
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kPlaybackColumnMaxWidth),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s20,
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ColoredBox(color: OnVideoColors.ground),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s12,
                    children: [
                      SizedBox(
                        width: 110,
                        child: AspectRatio(
                          aspectRatio: 3 / 4,
                          child: DsSkeleton.block(width: double.infinity),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: DsSpace.s8,
                          children: [
                            DsSkeleton(width: double.infinity, height: 20, strong: true),
                            Wrap(
                              spacing: DsSpace.s6,
                              runSpacing: DsSpace.s6,
                              children: [
                                DsSkeleton(width: 56, height: 20),
                                DsSkeleton(width: 72, height: 20),
                                DsSkeleton(width: 64, height: 20),
                              ],
                            ),
                            Wrap(
                              spacing: DsSpace.s8,
                              runSpacing: DsSpace.s8,
                              children: [
                                DsSkeleton(width: 84, height: 28),
                                DsSkeleton(width: 72, height: 28),
                                DsSkeleton(width: 72, height: 28),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: AlignmentDirectional.center,
                    child: DsSpinner(style: DsSpinnerStyle(size: 24)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
