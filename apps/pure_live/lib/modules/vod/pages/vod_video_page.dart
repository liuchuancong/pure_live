import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flame_barrage/flame_barrage.dart'
    show BarrageConfig, BarrageController, BarrageItem, EmojiAtlas, FlameBarrageWidget;
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show HardwareKeyboard, KeyDownEvent, KeyEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
import 'package:material_ui/material_ui.dart' show Scaffold;
import 'package:media_core/media_core.dart';
import 'package:media_core_danmaku/media_core_danmaku.dart' show DanmakuPlayerBinding;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart' show TrayPlaybackBinding;
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show StageTopBar;
import 'package:pure_live/modules/live/room/page/shortcuts/room_shortcuts.dart' show NotWhileEditingActivator;
import 'package:pure_live/modules/live/room/player/sleep_timer/sleep_timer.dart'
    show SleepTimerController, sleepTimerProvider;
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/modules/vod/downloads/vod_downloads.dart';
import 'package:pure_live/modules/vod/library/vod_library.dart';
import 'package:pure_live/modules/vod/login/vod_app_login.dart' show vodAppClientProvider;
import 'package:pure_live/modules/vod/playback/vod_playback_settings.dart';
import 'package:pure_live/modules/vod/playback/vod_shortcuts.dart' show showVodShortcuts, vodShortcutsHelpActivators;
import 'package:pure_live/modules/vod/playback/vod_sleep_guard.dart' show VodSleepGuard;
import 'package:pure_live/modules/vod/playback/vod_track_extras.dart'
    show biliDanmakuBarrageItems, loadBiliDanmakuEntries;
import 'package:pure_live/modules/vod/playback/vod_watch_tab.dart' show VodWatchTab, vodWatchTabMemoryProvider;
import 'package:pure_live/modules/vod/settings/vod_settings.dart' show vodQualityProvider;
import 'package:pure_live/modules/vod/social/vod_archive_actions.dart' show vodArchiveActionsProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart' show vodFollowUpProvider, vodWriteReadyProvider;
import 'package:pure_live/modules/vod/widgets/vod_action_row.dart' show VodActionRow;
import 'package:pure_live/modules/vod/widgets/vod_app_login_dialog.dart' show showVodSignInPrompt;
import 'package:pure_live/modules/vod/widgets/vod_archive_panels.dart' show confirmVodTriple;
import 'package:pure_live/modules/vod/widgets/vod_comment_widgets.dart' show VodCommentsFloor;
import 'package:pure_live/modules/vod/widgets/vod_danmaku_composer.dart'
    show VodDanmakuSendBar, showVodDanmakuSendPanel;
import 'package:pure_live/modules/vod/widgets/vod_details_panel.dart' show showVodDetails, toggleUploaderFollow;
import 'package:pure_live/modules/vod/widgets/vod_dock_volume.dart' show VodDockVolume;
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
    show VodGestureKind, VodGestureTip, VodPictureNotice, VodSeekBar, VodStageBox, VodSubtitleLayer;
import 'package:pure_live/modules/vod/widgets/vod_watch_info.dart'
    show VodWatchInfo, kVodWatchInlineActionsFrom, vodPartHasOwnName;
import 'package:pure_live/modules/vod/widgets/vod_watch_shell.dart';
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show VodPreviewAlert, VodStatePane, VodVideoRow, vodDateText, vodDurationText, vodSubtitleTrackLabel;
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
  /// The archive behind [bvid]; [initialPart] is the 1-based P number and
  /// [initialCid] the exact part cid from a deep link (`?p=` / `?cid=`).
  const VodVideoPage({required this.bvid, this.initialPart, this.initialCid, super.key});

  /// The archive's bvid.
  final String bvid;

  /// Optional 1-based part selector (`?p=`).
  final int? initialPart;

  /// Optional exact part cid selector (`?cid=`), takes precedence over [initialPart].
  final int? initialCid;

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

/// The stage width above which the head band's follow pill keeps its word
/// (关注 / 已关注) beside the heart — below it the glyph alone. The room
/// portrait band's own floor.
const double _bandFollowWordFloor = 340;

/// The dock's widths, read off what its one line must carry. The danmaku
/// composer stands in the line's middle from the first; beside it the
/// volume line unfolds from the mute between the second and the third and
/// stands pinned from the third — under the second the dock carries no
/// line at all, and the wheel, the arrows and the picture's drag answer.
const double _kDockComposerFrom = 800;
const double _kDockVolumeRevealFrom = 860;
const double _kDockVolumePinnedFrom = 900;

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

  /// The list panel's rows, projected once per loaded track. The page
  /// rebuilds on every position tick; re-projecting thousands of comments
  /// each tick is jank the panel never asked for.
  List<PlayerDanmakuLine> _danmakuLines = const [];

  /// The track's timeline, projected beside [_danmakuLines] — the flying
  /// layer ([_VodDanmakuSky]) feeds itself from it on every mount and every
  /// new list, the page never feeding the engine directly.
  List<BarrageItem> _danmakuTimeline = const [];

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

  /// The wall clock the last engine state landed at: the bar walks the
  /// position forward from here between reports, so a report that lands
  /// late never parks the thumb while the picture runs on.
  DateTime _transportAt = DateTime.now();

  /// The bar's quarter-second walking beat (see [_onBarTick]).
  Timer? _barTicker;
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

  /// Whether the part now opening has no place of this device's own — the
  /// cue for the station's own record to put the picture where the viewer
  /// stopped elsewhere, once its answer lands.
  bool _stationResumeCandidate = false;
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

  /// The dock slab's own key — the seek line and the control row, the part
  /// a windowed picture keeps under itself.
  final GlobalKey _dockSlabKey = GlobalKey(debugLabel: 'vod-dock-slab');

  /// The dock slab's rendered height, read once it has laid out: the room a
  /// windowed picture keeps under itself for the dock in the flow (the live
  /// room's own `dockReserve`, there a fixed measure — here the seek line
  /// rides the dock, so the slab is read rather than guessed). Zero until
  /// the first reading; the surface seeds its estimate from the ladder.
  double _dockSlabHeight = 0;

  /// Whether the surface last built its dock in the flow — written as the
  /// surface builds, so the reading after the frame is taken only off a slab
  /// that stands under a windowed picture. A floating dock stands by its own
  /// ladder (a shape that owns the window 64 against the desktop's 60), and a
  /// reading off it would hold the picture wrong for a frame on the way back.
  bool _dockInFlow = false;

  /// The slab before its control row: the top hairline and the seek line's
  /// own row (the shared layer's 8 + 24 + 4) — the estimate the first frame
  /// reserves until the slab has been measured.
  static const double _dockSlabOverhead = 37;

  /// The dock's reserve under a windowed picture: nothing where the dock
  /// floats over the picture, the measured slab in the flow — or, before the
  /// first reading, the ladder's row under the overhead.
  double _dockReserve({required bool inFlow, required double dockHeight}) =>
      inFlow && !_locked ? (_dockSlabHeight > 0 ? _dockSlabHeight : _dockSlabOverhead + dockHeight) : 0;

  void _measureBottomChrome() {
    final box = _bottomChromeKey.currentContext?.findRenderObject();
    // A hidden bar has no box: the seed guess below would trade the last
    // measured inset for it, and the subtitle would jump twice around the
    // bar's return. The last reading stands until a real box lands.
    if (box is! RenderBox || !mounted) return;
    // The slab's own height first: it sizes the picture above it, so a
    // wrong reading would hold the picture under the dock. Read only off a
    // dock in the flow; off a floating dock the last in-flow reading stands.
    final slab = _dockInFlow ? _dockSlabKey.currentContext?.findRenderObject() : null;
    final slabHeight = slab is RenderBox ? slab.size.height : _dockSlabHeight;
    if (slabHeight > 0 && (slabHeight - _dockSlabHeight).abs() >= 1) {
      setState(() => _dockSlabHeight = slabHeight);
      return;
    }
    final height = box.size.height;
    if ((height - _subtitleInset).abs() < 1) return;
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

  /// Whether the dock's danmaku composer holds the focus: the bar stays up
  /// while the viewer types into it, whatever hand drove the page last.
  bool _composerFocused = false;

  /// Whether the bar's width made it send its catalogues to the ⋮ menu —
  /// the verdict the bar's own ladder reads, kept so the menu the strip
  /// opens carries what the bar dropped. Derived layout state, written by
  /// the bar's build and read by a menu opened over it.
  bool _barCataloguesFolded = false;

  /// The fullscreen drawer's rail floor in front. Null rides the drawer's
  /// own default: the playlist when the archive carries one, the related
  /// shelf, the track and the comments after it. The windowed rail's floor
  /// is the session's own memory ([vodWatchTabMemoryProvider]).
  _VodRailTab? _railTab;
  bool _initialSelectorApplied = false;

  /// The wide window's rail (the parts shelf, the track's list and the
  /// related videos): open or folded to the header bar's switch, and the
  /// width the seam's drag left it at.
  bool _railOpen = true;
  final double _railWidth = kVodRailDefault;

  /// Whether the rail stands over a fullscreen picture as its drawer — the
  /// live room's fullscreen chat drawer: the strip's door and the drawer's
  /// own fold both write it. The fullscreen shapes are its only home; the
  /// windowed layouts have the column beside the picture.
  bool _railOverlayOpen = false;

  /// The rail over a fullscreen picture — the live room's fullscreen chat
  /// drawer carried to the archive: the column the wide window shows, seated
  /// by the window's shape ([PlayerRailDrawer.at]): at the picture's end edge
  /// on a wide window, under the picture on a tall small one, over it on a
  /// short one; between the strip's band and the dock's where it stands at
  /// the edge, its fold in its own head. The card is the app's themed surface
  /// over the picture's own black, the way the room's drawer is.
  Widget? _vodRailOverlay(
    BuildContext context,
    VodDetail? detail,
    Translations t,
    EdgeInsets insets,
    PlayerRailDrawerSeat seat,
  ) {
    if (detail == null || !_railOverlayOpen) return null;
    return PlayerRailDrawer.at(
      seat: seat,
      insets: insets,
      dock: _vodDockLadder(context, fullscreenShape: true).$1,
      child: _vodRailPanel(context, detail, t, onClose: () => setState(() => _railOverlayOpen = false)),
    );
  }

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
        _composerFocused ||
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
  AppRouteObserver? _routeObserver;
  ModalRoute<void>? _route;
  bool _routeCovered = false;
  int _routeCoverDepth = 0;

  /// The covers still standing over this page, innermost first: whether each
  /// one was counted — an opaque route, another page — or left alone, a panel
  /// or a dialog laid over the picture.
  final List<bool> _routeCoverCounted = [];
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
    // The bar's walking clock: a quarter-second beat that keeps the thumb
    // and the clock reading while the picture plays, even where the
    // engine's reports arrive late (see [_displayPosition]). The beat
    // stands down everywhere the report-fed rebuilds already run.
    _barTicker = Timer.periodic(const Duration(milliseconds: 250), _onBarTick);
    HardwareKeyboard.instance.addHandler(_keyTap);
    _presentationNotifier = ref.read(roomPresentationProvider.notifier);
    _audioArbiter = ref.read(audioArbiterProvider.notifier);
    // The sleep timer stays global across player pages; only attach our pause callback.
    _sleepTimerNotifier = ref.read(sleepTimerProvider.notifier);
    VodSleepGuard.attach(_sleepTimerNotifier, _onSleepFire);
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

  /// Another page covers this one (a related archive, a menu page): the
  /// picture pauses rather than playing under it.
  ///
  /// A panel or a dialog laid over the page is not another page — the coin
  /// and save panels, the picture viewer, every confirm — and the picture
  /// plays on under them, the way the station's own reader does.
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
    final handle = _handle;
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
    VodSleepGuard.attach(_sleepTimerNotifier, _onSleepFire);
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
    _barTicker?.cancel();
    _routePauseGeneration++;
    _routeCovered = false;
    _routeCoverDepth = 0;
    _routeCoverCounted.clear();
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
      VodSleepGuard.detach(_onSleepFire);
      _clearTransportSubscriptions();
      // Detach already retired the binding and nulled the field
      // ([_clearTransportSubscriptions]); a dispose after it would always
      // see null, so the binding's own teardown is the detach.
      _barrage.dispose();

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
      VodPart? requested;
      if (!_initialSelectorApplied) {
        _initialSelectorApplied = true;
        if (widget.initialCid case final initialCid? when initialCid > 0) {
          requested = detail.parts.where((candidate) => candidate.cid == initialCid).firstOrNull;
        }
        if (requested == null) {
          if (widget.initialPart case final initialPart? when initialPart > 0) {
            requested =
                detail.parts.where((candidate) => candidate.page == initialPart).firstOrNull ??
                detail.parts.elementAtOrNull(initialPart - 1);
          }
        }
      }
      final part =
          requested ??
          (saved == null
              ? detail.parts.first
              : detail.parts.where((candidate) => candidate.cid == saved.cid).firstOrNull ?? detail.parts.first);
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
        // An automatic ask (qn=0, the default) has no tier of its own — its
        // ceiling is the ladder ask itself, so the top rendition the answer
        // carries is the one that plays, whatever the session reaches.
        final want = intent.qn ?? _qn;
        _qn = want;
        final ceiling = want <= 0 ? BilibiliVodClient.ladderQuality : want;
        if (ref.read(vodPlaybackSettingsProvider).apiType == VodApiType.app && appClient != null && aid > 0) {
          try {
            // The app interface answers a viewer without the membership at
            // 720P where the web page serves 1080P: where its ladder stops
            // there, the web door has the next word and the wider ladder plays.
            info = await widenAppLadder(
              () => appClient.playUgc(aid: aid, cid: part.cid),
              web: () => client.playPart(bvid: widget.bvid, cid: part.cid).timeout(_kFetchTimeout),
            );
          } on Object {
            if (!_isCurrentGeneration(generation)) return;
            info = await client.playPart(bvid: widget.bvid, cid: part.cid).timeout(_kFetchTimeout);
          }
        } else {
          info = await client.playPart(bvid: widget.bvid, cid: part.cid).timeout(_kFetchTimeout);
        }
        if (!_isCurrentGeneration(generation)) return;
        final handle = await kernel.create(
          config: PlayerConfig(
            name: 'vod',
            volume: _volume,
            muted: _effectivelyMuted,
            // The kernel's recovery ladder stands down on this handle: an
            // adapter error would otherwise have two healers racing — the
            // kernel's same-URL reopen and this page's DASH ladder
            // (_fallbackDashAudio) — the loser dying mid-sweep with a
            // `superseded` failure, the winner restarting the part from the
            // position the kernel captured after the stream had already
            // stopped (a dead engine reads as zero). This page holds the
            // last good position itself and knows the part's CDN mirrors
            // and the muxed downgrade, so it heals end to end; the error
            // still arrives here as an adapter event either way.
            enableRecovery: false,
          ),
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
        final picture = vodDashVideoOf(info, maxQuality: ceiling);
        _openedQn = picture?.quality ?? info.servedQuality ?? want;
        _openedLabel = vodQualityLabel(info, _openedQn) ?? info.quality;
        final dash = vodDashSourceOf(info, maxQuality: ceiling);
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
            final videoUrls = vodDashVideoUrls(info, maxQuality: ceiling);
            final audioUrls = vodDashAudioUrls(info);
            var openedBackup = false;
            if (error is! UnsupportedError) {
              while (_dashVideoUrlIndex + 1 < videoUrls.length && _isCurrentGeneration(generation)) {
                final backup = vodDashSourceOf(
                  info,
                  maxQuality: ceiling,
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
          // The answer named whole files (no DASH ladder): open it as is,
          // and on a refusal walk the same ladder down — the guest preview's
          // plain html5 muxed file is the rung every signed address falls to.
          try {
            await handle.open(_partSource(info, part), autoPlay: !_sleepStopped && !_routeCovered);
          } on Object {
            final preview = await _openPreviewPart(
              handle,
              part,
              generation,
              autoPlay: !_sleepStopped && !_routeCovered,
            );
            if (preview == null || !_isCurrentGeneration(generation)) return;
            info = preview;
          }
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
        // No place of this device's own for the part: the station's own
        // record, when its answer carries one, may still put the picture
        // where the viewer stopped on Bilibili.
        _stationResumeCandidate = !intent.resumeExplicit && (intent.resume ?? 0) <= 5;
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
          _error = _partFailureWord(error);
        });
      }
    }
  }

  /// The word a failed part open shows: where the archive is the uploader's
  /// charging-exclusive cut and the station refused the play door with its
  /// own "nothing there" (code -404), the charging wall's own sentence —
  /// the raw refusal reads like the app broke, and this one says what to
  /// do. A charged viewer's door opens, so this never pre-empts the ask.
  String _partFailureWord(Object error) {
    final failure = error is VodFailure ? error : null;
    if (failure != null && failure.code == -404 && (_detail?.chargingExclusive ?? false)) {
      return context.t.vod.chargingOnly;
    }
    return vodFailureText(error);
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
    VodPlayInfo info;
    try {
      info = await ref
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
    } on Object {
      // The credential ladder's muxed ask or address refused: the guest
      // preview ask hands the plain html5 muxed file — the last rung, the
      // picture that keeps the page watching when every signed request is
      // refused.
      final preview = await _openPreviewPart(handle, part, generation, autoPlay: autoPlay);
      if (preview == null) return null;
      info = preview;
    }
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

  /// Opens the guest preview on the same handle — the last rung under a
  /// refused answer: the plain html5 muxed file (`platform=html5`, no
  /// credential), the one address the CDN still serves when every signed
  /// `pc` address is refused. The caller keeps ownership of the generation
  /// and of the post-open restores; a refusal here propagates.
  Future<VodPlayInfo?> _openPreviewPart(
    PlayerHandle handle,
    VodPart part,
    int generation, {
    required bool autoPlay,
  }) async {
    if (!_isCurrentGeneration(generation) || !identical(_handle, handle)) return null;
    final info = await ref
        .read(vodClientProvider)
        .playPartPreview(bvid: widget.bvid, cid: part.cid)
        .timeout(_kFetchTimeout);
    if (!_isCurrentGeneration(generation) || !identical(_handle, handle)) return null;
    _openedQn = info.servedQuality ?? _openedQn;
    _openedLabel = info.quality;
    _holdSound();
    await handle.setVolume(_volume);
    await handle.setMute(muted: _effectivelyMuted);
    await handle.setRate(_speed);
    if (!_isCurrentGeneration(generation) || !identical(_handle, handle)) return null;
    _beginAdapterAttempt(handle, generation);
    await handle.open(_partSource(info, part), autoPlay: autoPlay);
    return info;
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
        _transportAt = DateTime.now();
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
    // all reach the timeline through this one binding. The seek's refill of
    // the comments the position has on screen is the engine's own since
    // flame_barrage 0.0.12, from the timeline it was loaded.
    _danmakuBinding = DanmakuPlayerBinding.forHandle(controller: _barrage, handle: handle)..attach();
  }

  /// Moves the comment track to [position] — through the binding when one
  /// stands, the bare engine's seek when none does.
  void _seekDanmaku(Duration position) {
    final binding = _danmakuBinding;
    if (binding != null) {
      binding.seekTo(position);
    } else {
      _barrage.seekTo(position);
    }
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
              vodLog.warning('playback engine failed', fields: {'bvid': widget.bvid, 'error': error.message});
              // A session the fallback chain already healed keeps playing: a
              // late engine complaint over a playing picture is the log line
              // above, not the open-failure banner pinned back over it — the
              // transport's playing edge cleared the stale one, and re-pinning
              // it here read as a broken page playing under a red alert.
              if (!(_transport?.isPlaying ?? false)) {
                _autoHide.cancel();
                setState(() => _error = t.vod.playerActionFailed);
              }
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
      // Danmaku reads the station's protobuf windows first — the seg.so
      // ladder is what the web player itself pulls, and it answers for
      // archives whose list.so track the guest roll no longer serves. The
      // single XML track stays beneath it as the ladder's last rung.
      final client = ref.read(vodClientProvider);
      final track = await loadBiliDanmakuEntries(
        client,
        cid: cid,
        aid: _detail?.aid ?? 0,
        bvid: widget.bvid,
      ).timeout(_kFetchTimeout);
      if (!mounted || _disposed || _partOf(_openedIdentity)?.cid != cid) return;
      // The track's own emoticons join the atlas out of band: a picture
      // lands when it lands, and a line already flying keeps its text.
      unawaited(registerDanmakuEmoji(track.emoji));
      setState(() {
        _danmakuLines = [
          for (final entry in track.entries)
            (
              at: entry.time,
              text: entry.text,
              color: 0xFF000000 | (entry.color.r << 16) | (entry.color.g << 8) | entry.color.b,
            ),
        ];
        _danmakuTimeline = biliDanmakuBarrageItems(track.entries);
      });
    } on Object catch (error) {
      // The picture never depends on a comment track — the failure stays
      // off the surface, but it still leaves a trace.
      vodLog.warning('danmaku load failed', fields: {'cid': cid, 'error': '$error'});
    }
  }

  /// A comment the viewer sent lands at once: the line joins the list at
  /// the playing position's slot, and the track gains the item — the flying
  /// layer reads a new list as a new track, refires from the position and
  /// the comment flies over the picture, the way the station's own player
  /// shows a send. Without it a send succeeded somewhere unseen.
  void _emitLocalDanmaku(String message) {
    final text = message.trim();
    if (text.isEmpty || !mounted) return;
    final at = _transport?.position ?? Duration.zero;
    final line = (at: at, text: text, color: 0xFFFFFFFF);
    final lines = [..._danmakuLines];
    var slot = lines.indexWhere((candidate) => candidate.at > at);
    if (slot < 0) slot = lines.length;
    lines.insert(slot, line);
    setState(() {
      _danmakuLines = lines;
      _danmakuTimeline = [..._danmakuTimeline, BarrageItem(content: text, at: at, textColor: const Color(0xFFFFFFFF))];
    });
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
            popPageOrOpenModule(context, ref, fallbackModule: AppModule.vod, fallbackItem: NavigationItem.vod);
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
        context.pushReplacement(RouteNames.vodVideoFor(bvid));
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
      await _adoptStationResume(extra, cid);
    } on Object catch (error) {
      // The extras are garnish: a failed answer leaves the surface without
      // them, the way an empty one would — but the failure itself stays
      // traceable.
      vodLog.warning('player extras failed', fields: {'cid': cid, 'error': '$error'});
    }
  }

  /// The station remembers where the viewer stopped on Bilibili itself, per
  /// part. This device's own record leads when it has one; where it has
  /// none, and the picture still stands at its opening when the answer
  /// lands, the station's place is taken — with the same word the local
  /// record gets, and the same way back to the start. A place the viewer
  /// has already walked past, or one within a minute of the end (a part
  /// watched through elsewhere), is left alone.
  Future<void> _adoptStationResume(VodPlayerExtra extra, int cid) async {
    final candidate = _stationResumeCandidate;
    _stationResumeCandidate = false;
    if (!candidate) return;
    final place = extra.lastPlayTime;
    if (place == null || place.inSeconds <= 5) return;
    if (extra.lastPlayCid case final watched? when watched != cid) return;
    final transport = _transport;
    if (transport == null || transport.position.inSeconds >= 8) return;
    final length = _durationOf(transport);
    if (length > Duration.zero && place > length - const Duration(seconds: 60)) return;
    final handle = _playableHandle;
    if (handle == null) return;
    try {
      await handle.seek(place);
    } on Object {
      return;
    }
    if (!mounted || _partOf(_openedIdentity)?.cid != cid) return;
    _noteResumed(place.inMilliseconds / 1000);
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
        cover: detail?.coverUrl?.toString() ?? '',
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
        cover: detail?.coverUrl?.toString() ?? '',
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
    // The fullscreen drawer is a layer over the picture too: back folds it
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
    // A cold deep link can land this page on an empty stack: nothing to
    // pop there, and the room page's own fallback walks to the feed.
    popPageOrOpenModule(context, ref, fallbackModule: AppModule.vod, fallbackItem: NavigationItem.vod);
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

  /// Re-reads the archive's figures after a verdict write: the row carries
  /// the viewer's own change on its own until the station's counts catch
  /// up, and this is the moment they do. Only the figures move — the parts,
  /// the maker and everything the player holds stay the objects they were,
  /// and the page's reading never steps back: a count the station has not
  /// moved yet keeps what the row showed. A station that would not answer
  /// costs nothing — the row's own figures keep carrying the change.
  Future<void> _refreshFigures() async {
    final current = _detail;
    if (current == null) return;
    final VodDetail fresh;
    try {
      fresh = await ref.read(vodClientProvider).detail(current.bvid).timeout(_kFetchTimeout);
    } on Object {
      return;
    }
    if (!mounted || !identical(_detail, current)) return;
    final actions = ref.read(vodArchiveActionsProvider(current.aid));
    // The station's figure where it has caught up with the row, the row's
    // own reading where it has not — the page's count never steps back.
    int kept(int? figure, int shown) => figure == null ? shown : math.max(figure, shown);
    setState(() {
      _detail = current.withFigures(
        playCount: kept(fresh.playCount, current.playCount ?? 0),
        danmakuCount: kept(fresh.danmakuCount, current.danmakuCount ?? 0),
        likeCount: kept(fresh.likeCount, (current.likeCount ?? 0) + actions.likeDelta),
        coinCount: kept(fresh.coinCount, (current.coinCount ?? 0) + actions.coinDelta),
        favoriteCount: kept(fresh.favoriteCount, (current.favoriteCount ?? 0) + actions.favouriteDelta),
        shareCount: kept(fresh.shareCount, (current.shareCount ?? 0) + actions.shareDelta),
        replyCount: kept(fresh.replyCount, current.replyCount ?? 0),
      );
    });
    ref.read(vodArchiveActionsProvider(current.aid).notifier).adoptFigures();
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
  /// has one, else the opened part's own length, else the archive's. The
  /// composite DASH open can swallow the engine's one-shot duration event
  /// (it lands during the audio attach, before the open flag flips), and a
  /// zero reading is the engine saying nothing — not the archive being
  /// endless — so the archive's own figures stand in wherever the mirror
  /// falls short. The part comes first: the detail's top-level duration is
  /// the whole archive, every part added together, and a multi-part read
  /// that fell back to it would name a timeline four parts long.
  Duration _durationOf(PlayerTransportState? transport) {
    for (final candidate in <Duration?>[transport?.duration, _partOf(_openedIdentity)?.duration, _detail?.duration]) {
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
    // The rail's drawer is the fullscreen shapes' alone: leaving them by any
    // hand — the dock's button, a key, the system's own back — folds it, so
    // the next fullscreen opens on the bare picture.
    ref.listen(roomPresentationProvider, (previous, next) {
      if (!_railOverlayOpen || !mounted) return;
      if (next == PresentationMode.fullscreen || next == PresentationMode.windowFullscreen) return;
      setState(() => _railOverlayOpen = false);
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
    // The door's sheet shows this page's own build of the rail: on every
    // shape that reaches the rail only through the door — the narrow and
    // middle windows, handheld or desktop — every rebuild makes a fresh
    // panel (its reads are the page's), and, while the sheet stands, hands
    // it to the sheet's host after the frame.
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
          NotWhileEditingActivator(activator): () =>
              unawaited(showVodShortcuts(context, tv: tv, windowFullscreen: _desktop)),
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
      // The system fullscreen fills the display edge to edge — the picture
      // under the notch and the gesture bar, the live room's own fullscreen
      // — and the chrome keeps the safe area by itself: the strip's band,
      // the edge column, the dock and the flying words. Every other owned
      // shape sits inside a window the system already framed (the window
      // fullscreen under its caption, the small window), where there is
      // nothing to keep.
      final safe = presentationNow == PresentationMode.fullscreen ? MediaQuery.paddingOf(context) : EdgeInsets.zero;
      // The rail's seat, by the window's own shape: the surface is the window
      // without its caption and its safe area, the picture as tall as its
      // frame at that width, the dock as tall as its ladder.
      final viewport = MediaQuery.sizeOf(context);
      final surfaceWidth = viewport.width - safe.horizontal;
      final surfaceHeight = viewport.height - safe.vertical - (caption == null ? 0 : _kWindowFullscreenCaptionHeight);
      final seat = playerRailDrawerSeat(
        width: surfaceWidth,
        height: surfaceHeight,
        pictureHeight: viewport.width / (_aspectRatio > 0 ? _aspectRatio : 16 / 9),
        dock: _vodDockLadder(context, fullscreenShape: true).$1,
      );
      final overlay = _vodRailOverlay(context, detail, t, safe, seat);
      final surface = _playerSurface(
        context,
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
      page = PlayerBarTier(
        tv: tv,
        child: Scaffold(
          backgroundColor: colors.canvas,
          body: CallbackShortcuts(
            bindings: shortcuts,
            child: Focus(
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
      );
    } else {
      // The window strip above everything — the room window's own frame:
      // the drag band, the caption ("title — Pure Live"), the theme switch
      // and the window's buttons in one full-width line, every non-owned
      // mode of this page sitting under it (the immersive branches above
      // own the window instead and keep their own bands).
      //
      // A short landscape window — a phone held sideways, a desktop window
      // dragged flat — is the one windowed shape that fills its window edge
      // to edge (the live room's cinema landscape): the page's own safe-area
      // guard stands down at its sides for it, and the stage's chrome keeps
      // them by itself, the picture under the notch's side. The top stays
      // with the page's guard — the bar under the status bar, where the
      // Scaffold's own app bar kept it.
      final fillsWindow =
          detail != null &&
          PlaybackLayout.fromFacts(
            facts: AdaptiveLayoutScope.of(context),
            device: ref.watch(adaptiveDeviceProvider),
            mediaAspectRatio: _aspectRatio,
          ).landscapeImmersive;
      final media = MediaQuery.paddingOf(context);
      final bodyContent = _loading && detail == null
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
          : _body(
              context,
              detail,
              t,
              stageInsets: fillsWindow
                  ? EdgeInsetsDirectional.only(start: media.left, end: media.right, bottom: media.bottom)
                  : EdgeInsetsDirectional.zero,
            );
      // The page keeps the app theme, the live room's windowed page: its
      // ground is the theme's own surface, and the stage alone — painting its
      // black inside its column — is where the theme's light or dark never
      // reaches.
      page = PlayerBarTier(
        tv: tv,
        child: CallbackShortcuts(
          bindings: shortcuts,
          child: Scaffold(
            backgroundColor: colors.surface,
            body: SafeArea(left: !fillsWindow, right: !fillsWindow, bottom: false, child: bodyContent),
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

  /// [stageInsets] is the sides a short landscape stage keeps by itself — the
  /// one windowed shape the page draws outside its own side guard — and zero
  /// on every other.
  Widget _body(
    BuildContext context,
    VodDetail? detail,
    Translations t, {
    EdgeInsetsDirectional stageInsets = EdgeInsetsDirectional.zero,
  }) {
    if (detail == null) return const SizedBox.shrink();
    final barHeight = ref.watch(adaptiveDeviceProvider).isTv ? 56.0 : kWatchTopBarHeight;
    // The doors: the picture's edge squares' floors — the parts, the
    // archive's block with the comments, the danmaku list — the room chat
    // door's own seat at the edge cluster's top. The stage's Builder reads
    // them, so they stand ahead of it; the shell never draws them itself
    // again — the wide theatre's rail carries these floors.
    final doors = <WatchDetailDoor>[
      if (detail.parts.length > 1)
        WatchDetailDoor(
          label: t.vod.parts,
          icon: DsIcons.listVideo,
          title: t.vod.partsPlaylist,
          builder: (context) => _watchTabBody(context, detail, t, _VodRailTab.parts, narrow: true),
        ),
      if (detail.aid > 0)
        WatchDetailDoor(
          label: '${t.vod.detailsTitle}·${t.vod.comments}',
          icon: DsIcons.messageSquare,
          title: t.vod.detailsTitle,
          builder: (context) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _watchInfo(context, detail, dense: true),
              const DsDivider(),
              _watchTabBody(context, detail, t, _VodRailTab.comments, narrow: true),
            ],
          ),
        ),
      WatchDetailDoor(
        label: t.room.danmakuListTitle,
        icon: DsIcons.messageSquare,
        title: t.room.danmakuListTitle,
        // The list is the door: it fills the floor's whole height and
        // scrolls itself, the tuning folded into the row above it.
        fill: true,
        builder: (context) => Padding(
          padding: const EdgeInsetsDirectional.only(top: DsSpace.s4),
          child: _danmakuPanel(context, t),
        ),
      ),
    ];
    // Build the stage once and hand that exact instance to WatchShell: its
    // fixed slot keeps the GlobalKey'd MediaPlayerView at one ancestor path.
    // The shell is the one that settles the shape — on its own constraints,
    // not the window's raw size — and the stage's build flags read its
    // verdict, so the picture and the layout never disagree at a threshold.
    final stage = Builder(
      builder: (context) {
        // The stage takes its column's whole shape: beside the rail it is
        // the left column under the top bar, and the picture fits itself
        // inside it over the dock — the live room's theatre, where nothing
        // but the player stands on that side. The narrow document and the
        // short landscape read as [portrait]: the short one keeps its dock
        // floating over the filling picture, while the narrow document is
        // the room's compact stack — the dock a slab in the flow under the
        // picture instead of a cover over its foot.
        final short = WatchShape.of(context).short;
        return _playerSurface(
          context,
          immersive: false,
          flush: true,
          fillsHeight: true,
          portrait: short,
          // The doors ride the picture's edge only where no rail column
          // stands beside it — the short landscape and the narrow document;
          // the wide theatre's floors live on the rail.
          doors: short ? doors : const <WatchDetailDoor>[],
          insets: stageInsets,
        );
      },
    );
    // The rail's floors, the comments first — the archive's own block is no
    // floor: it is the rail head, and a press on it opens the details panel
    // the way a room's identity opens the room's. The parts stand where
    // there is a course to list, the track and the related shelf after, and
    // the download floor stands for every archive, the room drawer's own
    // last door. The narrow document keeps the archive's block under its
    // picture instead.
    final tabValues = <_VodRailTab>[
      if (detail.aid > 0) _VodRailTab.comments,
      // A single P is no course to list: the tab stands where there is a
      // choice to make, the fullscreen drawer's own rule.
      if (detail.parts.length > 1) _VodRailTab.parts,
      _VodRailTab.danmaku,
      _VodRailTab.related,
      _VodRailTab.downloads,
    ];
    // The floor the viewer last stood on in this archive leads where it
    // still stands: a part switch rebuilds the page, and the rail should not
    // jump for it. Another archive opens on the first floor.
    final activeTab = switch (ref.watch(vodWatchTabMemoryProvider)) {
      (:var bvid, :var tab) when bvid == widget.bvid && tabValues.contains(tab) => tab,
      _ => tabValues.first,
    };
    final tabs = <WatchShellTab<_VodRailTab>>[
      for (final value in tabValues)
        WatchShellTab<_VodRailTab>(
          value: value,
          label: switch (value) {
            _VodRailTab.parts => t.vod.parts,
            _VodRailTab.comments => t.vod.comments,
            _VodRailTab.danmaku => t.room.danmakuListTitle,
            _VodRailTab.related => t.vod.related,
            _VodRailTab.downloads => t.player.download,
          },
          // The two figures a name is worth: what the station counts as the
          // archive's comments, and how long the course runs.
          count: switch (value) {
            _VodRailTab.comments when (detail.replyCount ?? 0) > 0 => detail.replyCount,
            _VodRailTab.parts => detail.parts.length,
            _ => null,
          },
          builder: (context, {required narrow}) => _watchTabBody(context, detail, t, value, narrow: narrow),
        ),
    ];
    return WatchShell<_VodRailTab>(
      // The bar reads the shell's shape for its rail switch: the switch
      // stands where the rail it folds does.
      topBar: Builder(builder: (context) => _vodAppBar(context, detail, t)),
      topBarHeight: barHeight,
      stage: stage,
      // The rail's fixed head, the live room's chat header carried over: a
      // press anywhere on it opens the details panel, the room identity's
      // own verb.
      railHead: _vodRailHead(context, detail, t, showFollow: true),
      // The station's own row between the head and the tabs — the like, the
      // coin, the save, the share, the 稍后再看 — the room drawer's own seat.
      railActions: detail.aid > 0
          ? VodActionRow(
              detail: detail,
              part: _part?.page,
              onWritten: () {
                if (mounted) unawaited(_refreshFigures());
              },
            )
          : null,
      notices: _watchAlerts(t),
      tabs: tabs,
      tab: activeTab,
      onTabChanged: (next) {
        // The choice outlives the page for this archive: the next part
        // rebuilds it, and the rail should open where the viewer left it.
        ref.read(vodWatchTabMemoryProvider.notifier).remember(widget.bvid, next);
        if (_railTab != next) setState(() => _railTab = next);
      },
      hideTopBar: _locked,
      railVisible: _railOpen,
      railWidth: _railWidth.clamp(kWatchSideRailMin, kWatchSideRailMax),
    );
  }

  /// The archive's block — its name and figures, its maker with the follow and
  /// the station's verbs, the blurb and the tags — with the page's own state
  /// folded in. It stands under the picture on the narrow document and behind
  /// the short landscape's door; on the wide rail the head opens the same
  /// archive in the details panel instead. [showTitle] is false on the narrow
  /// document, where the bar above the picture already carries the name.
  Widget _watchInfo(BuildContext context, VodDetail detail, {bool dense = false, bool showTitle = true}) {
    final t = context.t;
    return VodWatchInfo(
      detail: detail,
      part: _part,
      dense: dense,
      showTitle: showTitle,
      onFiguresWritten: () {
        if (mounted) unawaited(_refreshFigures());
      },
      alerts: _watchAlerts(t),
    );
  }

  /// What the page has to say before the archive's block or the rail's
  /// floors: the failure and its way back first, then the notices about the
  /// sound and the cut.
  List<Widget> _watchAlerts(Translations t) {
    final silent = _play?.silent ?? _silent;
    return [
      if (_error != null && _handle != null)
        VodRetryAlert(title: t.vod.openFailed, description: _error!, onRetry: _part == null ? null : _retryOpen),
      if (silent) DsAlert(status: DsStatus.warning, title: Text(t.vod.silentNotice)),
      if (_inPreview) VodPreviewAlert(length: _previewLength),
    ];
  }

  Widget _watchTabBody(
    BuildContext context,
    VodDetail detail,
    Translations t,
    _VodRailTab tab, {
    required bool narrow,
  }) {
    switch (tab) {
      case _VodRailTab.parts:
        if (narrow) {
          return Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final part in detail.parts)
                  DsListRow(
                    title: Text(
                      'P${part.page}${part.title.trim().isNotEmpty && part.title.trim() != '${part.page}' ? ' · ${part.title.trim()}' : ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    description: part.duration == null ? null : Text(vodDurationText(part.duration!)),
                    selected: part.cid == _part?.cid,
                    onPressed: () => unawaited(_openPart(part, resume: _resumeFor(part))),
                  ),
              ],
            ),
          );
        }
        return _PartsSection(
          parts: detail.parts,
          current: _part,
          onOpen: (part) => unawaited(_openPart(part, resume: _resumeFor(part))),
          onDownloadAll: detail.parts.length > 1 ? () => unawaited(_startDownloadAll()) : null,
          fill: true,
        );
      case _VodRailTab.comments:
        return VodCommentsFloor(
          aid: detail.aid,
          bvid: detail.bvid,
          cid: _part?.cid ?? 0,
          uploaderMid: detail.uploaderMid,
          showSummary: true,
          shrinkWrap: narrow,
          onSeek: (at) => unawaited(_seekTo(at.inMilliseconds / 1000)),
        );
      case _VodRailTab.danmaku:
        final panel = Padding(padding: const EdgeInsetsDirectional.all(DsSpace.s8), child: _danmakuPanel(context, t));
        return narrow ? SizedBox(height: 360, child: panel) : panel;
      case _VodRailTab.related:
        final shelf = Padding(
          padding: const EdgeInsetsDirectional.only(top: DsSpace.s4, bottom: DsSpace.s16),
          child: _relatedWindow.isEmpty && !_relatedFailed
              ? DsEmptyState(icon: const DsIcon(DsIcons.compass), title: Text(t.vod.relatedEmpty))
              : _relatedSection(context, t, compact: true),
        );
        return narrow ? shelf : SingleChildScrollView(child: shelf);
      case _VodRailTab.downloads:
        return narrow ? SizedBox(height: 240, child: _downloadsTab(context, t)) : _downloadsTab(context, t);
    }
  }

  // The list reads one archive per line — the cover at the row's start, the
  // words beside it — the station's own shelf and the live room's chat
  // column alike. The rail's cut keeps the narrow cover and the one-line
  // words the row itself picks for a 280–520px column. Flat rows ride the
  // page's ground: a bordered card per line would stutter the rail into a
  // stack of plaques.
  Widget _relatedList(BuildContext context, {required bool compact}) {
    final window = _relatedWindow;
    return Column(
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
              onOpen: () => context.pushReplacement(RouteNames.vodVideoFor(video.bvid ?? video.id)),
            ),
          ),
      ],
    );
  }

  // Related reads as one shelf under its own tab: the tab bar names it, so
  // the floor repeats no title — only the shelf's one verb, a fresh window
  // of the pool, a quiet button at the row's end where the pool is deep
  // enough to have one (the 换一换 action, the page's own columns' pair).
  Widget _relatedSection(BuildContext context, Translations t, {required bool compact}) {
    final window = _relatedWindow;
    if (window.isEmpty) {
      // The ask never landed: a word and a way back instead of a section
      // that quietly does not exist (the comments' own failure row says
      // the same).
      return _relatedFailed
          ? Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
              child: VodRetryAlert(
                title: t.vod.relatedFailed,
                description: t.common.networkFailed,
                onRetry: () => unawaited(_loadRelated(ref.read(vodClientProvider))),
              ),
            )
          : const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        if (_relatedPool.length > 20)
          Padding(
            // One left edge with the rows: the rail's own margin.
            padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: DsButton(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.refreshCw, size: 14),
                onPressed: _relatedBusy ? null : () => unawaited(_changeRelated()),
                child: Text(t.vod.changeRelated),
              ),
            ),
          ),
        _relatedList(context, compact: compact),
      ],
    );
  }

  // The panel itself, the room's chat column carried over: the head — the
  // maker's face, the name, the follow verb — then the tab bar naming the
  // floors (the track, the parts, the related shelf, the comments), one in
  // front at a time. Each floor scrolls itself; the picture never waits on
  // any of them.
  Widget _vodRailPanel(BuildContext context, VodDetail detail, Translations t, {VoidCallback? onClose}) {
    final hasDanmaku = _danmakuLines.isNotEmpty;
    final hasParts = detail.parts.length > 1;
    final hasRelated = _relatedWindow.isNotEmpty || _relatedFailed;
    final hasComments = detail.aid > 0;
    final allowed = switch (_railTab) {
      _VodRailTab.danmaku => hasDanmaku,
      _VodRailTab.parts => hasParts,
      _VodRailTab.related => hasRelated,
      _VodRailTab.comments => hasComments,
      // The download floor stands for every archive: any part can go to
      // the queue, the room rail's recording tab's own answer.
      _VodRailTab.downloads => true,
      null => false,
    };
    final active = _railTab != null && allowed
        ? _railTab!
        : hasParts
        ? _VodRailTab.parts
        : hasRelated
        ? _VodRailTab.related
        : hasDanmaku
        ? _VodRailTab.danmaku
        : _VodRailTab.comments;
    // The drawer under the fullscreen band leaves the follow to the band
    // above the picture — the room's fullscreen chat drawer does the same.
    final head = _vodRailHead(context, detail, t, showFollow: onClose == null);
    // The verdicts stand under the head wherever the maker's surfaces do:
    // a column the viewer asked to strip of the archive's data keeps the
    // row out with it.
    final showActions = detail.aid > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?head,
        // The station's own row — the like, the coin, the save, the share,
        // the 稍后再看 — between the head and the tabs, on every shape the
        // rail takes (the column, the side drawer, the fullscreen drawer).
        if (showActions)
          VodActionRow(
            detail: detail,
            part: _part?.page,
            onWritten: () {
              if (mounted) unawaited(_refreshFigures());
            },
          ),
        // The tab row stands bare under the head, the room chat panel's own
        // seat: no margin of its own — the bar's padding is the first label's
        // inset, so the labels, the floors' rows and the head's words share
        // one left edge. The drawer's fold rides the row's end where the
        // column stands as an overlay of its own.
        Row(
          spacing: DsSpace.s4,
          children: [
            Expanded(
              child: DsTabs<_VodRailTab>(
                value: active,
                style: kPlayerRailTabsStyle,
                // The drawer's floor is the rail's, remembered the same way:
                // leaving fullscreen, the column opens where the drawer left
                // off. A floor the windowed rail does not carry — the
                // downloads — falls back to its first there.
                onChanged: (tab) {
                  ref.read(vodWatchTabMemoryProvider.notifier).remember(widget.bvid, tab);
                  setState(() => _railTab = tab);
                },
                tabs: [
                  // The names alone — the counts live in the floors' own
                  // heads, and a badge on every name crowds a narrow strip
                  // into clipping its last door.
                  if (hasDanmaku) DsTab(value: _VodRailTab.danmaku, label: Text(t.room.danmakuListTitle)),
                  if (hasParts) DsTab(value: _VodRailTab.parts, label: Text(t.vod.partsPlaylist)),
                  if (hasRelated) DsTab(value: _VodRailTab.related, label: Text(t.vod.related)),
                  if (hasComments) DsTab(value: _VodRailTab.comments, label: Text(t.vod.comments)),
                  DsTab(value: _VodRailTab.downloads, label: Text(t.player.download)),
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
            child: switch (active) {
              // The drawer rides the picture: its list keeps the player's
              // dark plate, the windowed seats read the theme instead.
              _VodRailTab.danmaku => _danmakuPanel(context, t, dark: true),
              _VodRailTab.parts => _PartsSection(
                parts: detail.parts,
                current: _part,
                onOpen: (part) => unawaited(_openPart(part, resume: _resumeFor(part))),
                onDownloadAll: detail.parts.length > 1 ? () => unawaited(_startDownloadAll()) : null,
                fill: true,
              ),
              // The rows and the shelf's verb carry the rail's own margin
              // themselves, so the scroll adds only the room under its last
              // row.
              _VodRailTab.related => SingleChildScrollView(
                padding: const EdgeInsetsDirectional.only(bottom: DsSpace.s24),
                child: _relatedSection(context, t, compact: true),
              ),
              // The tab bar says 评论 already; the floor keeps its own sort row and
              // its rows without naming itself twice. The summary follows the
              // part on the picture — the station reads one part at a time.
              _VodRailTab.comments => VodCommentsFloor(
                aid: detail.aid,
                bvid: detail.bvid,
                cid: _part?.cid ?? 0,
                uploaderMid: detail.uploaderMid,
                showSummary: true,
                onSeek: (at) => unawaited(_seekTo(at.inMilliseconds / 1000)),
              ),
              _VodRailTab.downloads => _downloadsTab(context, t),
            },
          ),
        ),
      ],
    );
  }

  /// The rail's head — the room chat header's own shape, the shared
  /// [PlayerRailHead]: the maker's face beside the archive's name over its
  /// maker-and-day line, the follow verb at the row's end. The block opens
  /// the details panel (the room identity's own verb) and the face keeps the
  /// maker's page. The details switch stands the head down with the rest of
  /// the maker's surfaces; [showFollow] is false in the fullscreen drawer,
  /// where the band above the picture carries the verb.
  Widget? _vodRailHead(BuildContext context, VodDetail detail, Translations t, {required bool showFollow}) {
    if (!ref.watch(vodPlaybackSettingsProvider).showDetails) return null;
    final uploader = (detail.uploader ?? '').trim();
    if (uploader.isEmpty) return null;
    final mid = detail.uploaderMid ?? 0;
    return PlayerRailHead(
      title: detail.title.trim(),
      avatarName: uploader,
      avatarUrl: detail.uploaderAvatar,
      subtitle: switch (detail.publishedAt) {
        final day? => '$uploader · ${vodDateText(day)}',
        _ => uploader,
      },
      onOpen: () => unawaited(showVodDetails(context, detail, cid: _part?.cid, part: _part?.page)),
      onAvatar: mid <= 0 ? null : () => unawaited(context.push('/vod/u/$mid')),
      follow: showFollow && mid > 0 && ref.watch(vodWriteReadyProvider) ? _railFollowButton(context, mid, t) : null,
    );
  }

  /// The head's follow verb — the room chat header's own button: the
  /// accent-filled ask with the heart-plus, the outlined state with the
  /// filled heart once kept. It runs the band pill's own verb, so the two
  /// never disagree about the maker.
  Widget _railFollowButton(BuildContext context, int mid, Translations t) {
    final theme = DsTheme.of(context);
    final followState = ref.watch(vodFollowUpProvider(mid));
    final followed = followState.followed == true;
    return DsButton(
      variant: followed ? DsButtonVariant.secondary : DsButtonVariant.primary,
      size: DsSize.sm,
      leading: DsIcon(followed ? DsIcons.heart : DsIcons.heartPlus, size: theme.sizes.iconSm),
      onPressed: followState.loading
          ? null
          : () => unawaited(
              followState.followed == null ? ref.read(vodFollowUpProvider(mid).notifier).reload() : _toggleFollowUp(),
            ),
      child: Text(followed ? t.vod.followedUp : t.vod.followUp),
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
  Widget _playerSurface(
    BuildContext context, {
    required bool immersive,
    bool fills = false,
    bool flush = false,
    bool fillsHeight = false,
    Widget? composerOverlay,
    EdgeInsetsDirectional insets = EdgeInsetsDirectional.zero,
    Widget? overlay,
    double overlayInset = 0,
    PlayerRailDrawerSeat? railSeat,
    bool portrait = false,
    List<WatchDetailDoor> doors = const <WatchDetailDoor>[],
  }) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final handle = _handle;
    final transport = _transport;
    final playing = transport?.isPlaying ?? false;
    _syncScreenWake(playing && ref.watch(keepScreenOnProvider));
    final detail = _detail;
    final playback = ref.watch(playbackSettingsProvider);
    final danmakuStyle = ref.watch(danmakuStyleProvider);
    final danmakuFps = ref.watch(danmakuEffectiveFpsProvider);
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
    final dockHeight = _vodDockLadder(context, fullscreenShape: false).$1;
    final reserve = _dockReserve(inFlow: inFlow, dockHeight: dockHeight);
    // The room under the picture layer where the rail stacks under the
    // picture on a tall small window: the picture, and everything drawn on
    // it, keep to the band above the card, where elsewhere the picture takes
    // the whole surface and the dock floats over its foot.
    final seated = railSeat;
    final underRail = seated != null && seated.form == PlayerRailDrawerForm.stacked ? seated.height - seated.band : 0.0;
    final stage = reserve + underRail;
    final showBar = inFlow ? !_locked : (!_locked && (_controlsVisible || !playing));
    // A panel standing over the page — the doors' floors, the details — is a
    // modal route: while it stands the page cannot take the pointer, and a
    // dock that floats would sit dimmed under it. The floating dock steps
    // down for the panel and returns when the panel closes; the dock that is
    // part of the layout stays, the picture's own foot.
    final covered = ModalRoute.of(context)?.isCurrent == false;
    // The edge cluster's own rule, the room's: a phone's picture carries no
    // capture and lock at its edge (they live in the more container), and a
    // locked phone keeps the unlock — nothing else is left to press. The
    // portrait stage is the exception the room makes too: its edge carries
    // the door into the column, the capture and the lock, three squares.
    final edgeOnSurface = portrait || !ref.watch(adaptiveDeviceProvider).isPhone || _locked;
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
    // The room's pointer rule: over a playing picture whose chrome has
    // settled away, the pointer hides itself with the chrome, and a move
    // brings both back. The lock keeps its pointer — the square is the only
    // way out — and so does the small window, whose chrome is the pointer's.
    final chromeSettled = !_locked && !_controlsVisible && playing && !smallWindow;
    // The room the flying words keep for a dock that floats — its control
    // row, read off the ladder of the shape it floats in, and the air above
    // it (the live room's own `dockH + 8`). A dock in the flow is no bar over
    // the picture: there the words stand on the picture's own bottom edge.
    final danmakuFoot = inFlow ? DsSpace.s8 : _vodDockLadder(context, fullscreenShape: immersive).$1 + DsSpace.s8;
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
        // The stage's own ink: the letterbox bands read as the theater's
        // ground whatever the theme says — the theme's overlay is the
        // light page's white, and a white band around a film read as a
        // broken page, not a stage.
        color: OnVideoColors.ground,
        child: VodStageBox(
          immersive: immersive || fills || fillsHeight,
          foot: reserve,
          child: MouseRegion(
            onHover: (_) => _wake(),
            onExit: (_) => _autoHide.schedule(),
            // The pointer goes with the chrome it hid (the room's rule); the
            // lock and the small window keep theirs.
            cursor: chromeSettled ? SystemMouseCursors.none : MouseCursor.defer,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // The picture keeps the dock's room under itself where the
                // dock sits in the flow (the room's own dockReserve); the
                // layer is positioned the same way at every reserve, so the
                // global-keyed view is never re-parented when it changes.
                Positioned.fill(
                  bottom: stage,
                  child: handle != null
                      ? PlayerAmbientPicture(
                          // The room's ambient stage: the room the fit
                          // leaves is the archive's own art, not a black
                          // pit — the picture rides its frame's own shape,
                          // the art carrying the stage around it. A fit
                          // that fills the stage by choice carries no art:
                          // the viewer asked for the picture whole.
                          player: handle,
                          art: playback.fit == PlaybackFit.contain || playback.fit == PlaybackFit.scaleDown
                              ? _detail?.coverUrl ?? ''
                              : '',
                          child: MediaPlayerView(key: _playerKey, handle: handle, fit: playback.fit.boxFit),
                        )
                      : const ColoredBox(color: OnVideoColors.ground),
                ),
                // The part's danmaku, on a clock the player's binding keeps
                // equal to the picture's; hidden while the layer is switched
                // off. The sky feeds itself — mount, re-mount and every new
                // track each land on a live engine (see [_VodDanmakuSky]) —
                // and the source stream rides along, a recovery swap's clear
                // answered by the feed that follows it. The words keep the
                // room's own margins off the chrome: the safe area's edges
                // and the dock's band.
                if (handle != null && playback.danmakuVisible)
                  PositionedDirectional(
                    // 贴底 belongs to the live room alone: a recording's
                    // words always fly, whatever a legacy stored mode says.
                    top: insets.top + DsSpace.s8,
                    // Stacked, the words fly in the picture's band alone:
                    // lanes laid over the whole surface would put most of
                    // them behind the card.
                    bottom: underRail > 0
                        ? insets.bottom + underRail + DsSpace.s8
                        : insets.bottom + reserve + danmakuFoot,
                    start: insets.start + overlayInset,
                    end: insets.end + overlayInset,
                    child: _VodDanmakuSky(
                      config: playerBarrageConfig(
                        danmakuStyle,
                        danmakuFps,
                        family: resolvedFontFamily(danmakuStyle.fontFamily),
                      ),
                      controller: _barrage,
                      items: _danmakuTimeline,
                      resync: handle.sourceChanges,
                      seekTo: _seekDanmaku,
                      positionOf: () => _transport?.position ?? Duration.zero,
                      playingOf: () => _transport?.isPlaying ?? false,
                    ),
                  ),
                // 音频模式 covers the frame rather than replacing the surface:
                // the part keeps playing, and the episode's name says what is
                // still running behind the card.
                if (_audioOnly && handle != null)
                  PositionedDirectional(
                    top: insets.top,
                    bottom: stage + insets.bottom,
                    start: insets.start,
                    end: insets.end + overlayInset,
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
                    bottom: stage + insets.bottom,
                    child: Center(child: PlayerVolumeHud(value: value)),
                  ),
                if (_gestureKind case final kind?)
                  Positioned.fill(
                    bottom: stage + insets.bottom,
                    child: VodGestureTip(kind: kind, value: _gestureValue ?? '', note: _gestureNote),
                  ),
                // The subtitle the part is on, above the bar and under the
                // flying danmaku: the words the station sent, not the ones the
                // viewers typed. It is content rather than chrome, so it keeps
                // standing while the bar settles away and on a TV too. A dock
                // in the flow is no bar over the picture: the words stand on
                // the picture's own bottom edge, the way they do bar-less.
                if (_subtitleText case final words?)
                  Positioned.fill(
                    bottom: stage + insets.bottom,
                    child: VodSubtitleLayer(text: words, bottomInset: reserve > 0 ? 0 : (showBar ? _subtitleInset : 0)),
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
                    bottom: stage + insets.bottom,
                    child: PlayerStageScene(
                      title: t.vod.opening,
                      busy: true,
                      dim: PlayerStageDim.cover,
                      coverArt: detail?.coverUrl?.toString() ?? '',
                    ),
                  )
                else if (transport?.isBuffering ?? false)
                  Positioned.fill(
                    bottom: stage + insets.bottom,
                    child: PlayerStageScene(title: t.room.buffering, busy: true),
                  ),
                if ((fills || immersive) && !smallWindow && _error != null)
                  Positioned.fill(
                    bottom: underRail,
                    // The card keeps clear of the display's edges — its buttons
                    // stay off the notch's side and the gesture bar.
                    child: Padding(
                      padding: insets,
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
                    ),
                  )
                else if ((fills || immersive) && !smallWindow && (_play?.silent ?? _silent))
                  Positioned.fill(
                    bottom: underRail,
                    child: Align(
                      child: SingleChildScrollView(
                        padding: EdgeInsetsDirectional.fromSTEB(
                          insets.start + DsSpace.s16,
                          insets.top + (showBar ? 88 : DsSpace.s16),
                          insets.end + DsSpace.s16,
                          insets.bottom + DsSpace.s16,
                        ),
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
                // The page's own layer — a column drawn over the picture, the
                // room's fullscreen chat drawer's own seat — sits under the
                // bars and their panels, so a catalogue opened from the dock
                // stays above it and keeps its pointer.
                ?overlay,
                // The strip stays mounted through its hide: the layer sinks
                // and fades in place (the visibility layer), so chrome
                // leaving the picture reads as chrome, not as a frame
                // dropped — the vanish-and-replay cycle was the flicker's
                // other half. Immersive rides the same layer: the strip —
                // the way back included — hides with the chrome and the wake
                // brings it all back, the live room's top band's own rule.
                // The room's rule it answers to: a pinned stage draws no
                // second bar above its picture — the stage strip owns the
                // name and the rail's switch, the picture verbs live on the
                // control bar — so the strip only stands where no page bar
                // runs under it, the fullscreen shapes.
                if (!smallWindow && (immersive || fills))
                  PositionedDirectional(
                    top: 0,
                    start: 0,
                    end: 0,
                    child: PlayerOverlayVisibility(
                      // A rail taking the window over owns the surface's top:
                      // the strip's verbs are behind the card, and the card's
                      // own fold is the way back to them.
                      visible: barUp && railSeat?.form != PlayerRailDrawerForm.takeover,
                      slideFrom: const Offset(0, -0.08),
                      child: _vodTopStrip(
                        t,
                        detail,
                        immersive: immersive,
                        fills: fills,
                        insets: insets,
                        overlayInset: overlayInset,
                      ),
                    ),
                  ),
                // The picture's right edge is the room column's shape: the
                // frame's copy floats at the middle of the edge, the lock
                // under it — the live room's own capture-and-lock cluster,
                // in its own squares. It centres on the picture alone, above
                // a dock in the flow. Locked, the unlock square is the only
                // thing drawn, whatever the page does next; the download
                // lives in the more container now. The small window draws
                // none of the column, the room's own rule for its compact
                // window, and a phone keeps its pair in the more container
                // — but a locked picture is never left without its unlock:
                // locked, the square stands whatever the bar does, on the
                // phone too.
                if ((barUp || _locked) && edgeOnSurface && (_locked || railSeat?.form != PlayerRailDrawerForm.takeover))
                  PlayerEdgeActions(
                    locked: _locked,
                    onToggleLock: _toggleLock,
                    bottomInset: stage,
                    // The edge keeps the safe area's own side and the width
                    // of a drawer standing at it, the room's reading.
                    endInset: insets.end + overlayInset + DsSpace.s8,
                    // The floors' way in on the shapes that hold no rail
                    // column of their own — the room's chat door's own seat
                    // at the top of the cluster, one square per floor.
                    door: doors.isEmpty
                        ? null
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            spacing: DsSpace.s8,
                            children: [
                              for (final door in doors)
                                PlayerOverlaySquareButton(
                                  icon: door.icon,
                                  label: door.label,
                                  onPressed: () => unawaited(openWatchDetailDoor(context, door: door)),
                                ),
                            ],
                          ),
                    onScreenshot: (_playableHandle?.canCaptureScreenshot ?? false)
                        ? () {
                            _wake();
                            unawaited(_screenshot());
                          }
                        : null,
                  ),
                if (!smallWindow)
                  PositionedDirectional(
                    // The dock stands above the system's own strip — the
                    // gesture bar's — where the shape fills the display.
                    bottom: insets.bottom,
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
                      visible: showBar && !(covered && !inFlow),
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
                            // The narrow picture's own composer: the room
                            // overlay pill's seat, riding the picture's
                            // bottom edge above the dock — the talk lives
                            // on the picture, not under it.
                            if (composerOverlay case final overlay?)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(bottom: DsSpace.s4),
                                child: overlay,
                              ),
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
                            _vodControlBar(
                              context,
                              partsOnBar: immersive || fills,
                              overlay: !inFlow,
                              slabKey: _dockSlabKey,
                            ),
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
                    bottom: insets.bottom,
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
                    // The archive's own face beside the name, and its frame's
                    // copy at the picture's edge — the live room's small
                    // window's own two.
                    cover: detail?.coverUrl?.toString() ?? '',
                    onScreenshot: (_playableHandle?.canCaptureScreenshot ?? false)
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
                    audioOnly: _audioOnly,
                    onToggleAudioOnly: _playableHandle == null
                        ? null
                        : () {
                            _wake();
                            unawaited(_toggleAudioOnly());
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
    // The room caption's own seat: the archive's name rides the band — a
    // fullscreen window's title lives on its caption, not in a pill the
    // chrome's idle can fold away.
    final title = (_detail?.title ?? '').trim();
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
                    padding: const EdgeInsetsDirectional.only(start: 4, end: 12),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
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

  /// The strip over the picture's top edge — the page's own header bar
  /// carried over the picture: the same solid band the windowed stage pins
  /// above it, so the fullscreen shapes read the page's chrome as the
  /// windowed one does instead of floating chips on the picture. The way
  /// back rides the band where no caption owns it (the window fullscreen's
  /// caption band above does), the identity and its follow verb keep the
  /// band's own seats, and the verbs are the page's one order — the column's
  /// door first (it opens the drawer at the picture's end edge), then where
  /// the picture goes, the fullscreen bookmark, and the more door last.
  Widget _vodTopStrip(
    Translations t,
    VodDetail? detail, {
    required bool immersive,
    bool fills = false,
    EdgeInsetsDirectional insets = EdgeInsetsDirectional.zero,
    double overlayInset = 0,
  }) {
    final presentation = ref.watch(roomPresentationProvider);
    final pipAvailable = _playableHandle != null && ref.read(roomPresentationProvider.notifier).pipAvailable();
    // The fullscreen shapes are the ones a column cannot stand beside: there
    // the door into it rides the band's own row, the live room's chat door's
    // seat, and opens the column as a drawer at the picture's end edge.
    final railDoor = immersive && detail != null && presentation != PresentationMode.pip;
    final railOpen = railDoor && _railOverlayOpen;
    // The identity, the windowed band's own reading: the maker's face beside
    // the name over its maker-and-day line, the follow verb at its end.
    final uploader = (detail?.uploader ?? '').trim();
    final identityLine = switch ((uploader, detail?.publishedAt)) {
      (final name, final day?) when name.isNotEmpty => '$name · ${vodDateText(day)}',
      (final name, _) when name.isNotEmpty => name,
      _ => null,
    };
    return Padding(
      padding: EdgeInsetsDirectional.only(top: insets.top, end: railOpen ? overlayInset + DsSpace.s12 : 0),
      child: PlayerStageTopBar(
        title: _partOf(_openedIdentity)?.title ?? detail?.title ?? '',
        onBack: () {
          _wake();
          _leave();
        },
        // The window fullscreen's caption band above owns the way back
        // there; the system fullscreen and the landscape fill keep it.
        showBack: !immersive || presentation != PresentationMode.windowFullscreen,
        avatarName: uploader.isEmpty ? null : uploader,
        avatarUrl: detail?.uploaderAvatar ?? '',
        subtitle: identityLine,
        // The block's two doors, the windowed band's own: the details panel
        // over the fullscreen picture from the words, the maker's page from
        // the face.
        onIdentity: detail == null
            ? null
            : () => unawaited(showVodDetails(context, detail, cid: _part?.cid, part: _part?.page)),
        onAvatar: (detail?.uploaderMid ?? 0) <= 0
            ? null
            : () => unawaited(context.push('/vod/u/${detail!.uploaderMid}')),
        follow: detail == null ? null : _bandFollowPill(context, detail, t),
        actions: [
          if (railDoor)
            PlayerStageTopBarAction(
              icon: railOpen ? DsIcons.panelRightClose : DsIcons.panelRightOpen,
              label: railOpen ? t.common.previewCollapseList : t.common.previewExpandList,
              selected: railOpen,
              onPressed: () {
                _wake();
                setState(() => _railOverlayOpen = !railOpen);
              },
            ),
          if (_play != null && vodCastUrlOf(_play!) != null)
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
          // The fullscreen picture carries the page's own bookmark — an
          // action that vanished with the chrome is one the viewer has to
          // leave fullscreen to reach.
          if (detail != null)
            PlayerStageTopBarAction(
              icon: DsIcons.bookmark,
              label: savedOf(detail.bvid) ? t.vod.localBookmarkRemove : t.vod.localBookmarkAdd,
              selected: savedOf(detail.bvid),
              onPressed: () => unawaited(_toggleFavourite()),
            ),
          PlayerStageTopBarAction(
            icon: DsIcons.ellipsis,
            label: t.common.more,
            onPressed: () {
              _wake();
              unawaited(showPlayerMoreContainer(context, content: (context, {required labeled}) => _vodMoreContent(t)));
            },
          ),
        ],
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
  /// waits for the page's rebuild to look flipped. The save stands here on
  /// every shape — the band's chip and this row are the one verb, and a menu
  /// without it read as a page where saving depended on how the picture
  /// stood. [carryBandVerbs] says the caller's band keeps no chips of its
  /// own for the cast and the small window — the windowed band's case, whose
  /// verbs wait here; the fullscreen band carries the two on its row, so it
  /// passes nothing and the container never copies what the chrome keeps.
  Widget _vodMoreContent(Translations t, {bool carryBandVerbs = false}) {
    final handle = _playableHandle;
    return StatefulBuilder(
      builder: (context, setPanel) {
        // The 三连 is the like pair's long press where a pointer can hold
        // one; a remote cannot, so the panel is its door. The write needs the
        // pasted-cookie credential — a guest sees no tile the station would
        // refuse.
        final detail = _detail;
        final writable = ref.watch(vodWriteReadyProvider);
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
        // Whether the picture's edge carries the capture-and-lock cluster: a
        // phone's does not (the room's own rule), so the menu carries the
        // pair there and nowhere else.
        final edgeOnSurface = !ref.read(adaptiveDeviceProvider).isPhone;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s12,
          children: [
            // The panel's verbs, the share sheet's round tiles: the do-words
            // a glance can pick, the lists below carrying only what sets a
            // value. The bookmark's flip redraws in place — its label reads
            // the shelf's own watch, and a kept one wears the lit accent.
            PlayerMoreTiles(
              tiles: [
                if (detail != null && writable)
                  PlayerMoreTile(
                    color: PlayerMoreHues.triple,
                    icon: DsIcons.sparkles,
                    label: t.vod.actionTriple,
                    onTap: () {
                      Navigator.of(context).pop();
                      unawaited(confirmVodTriple(this.context, ref, aid: detail.aid));
                    },
                  ),
                if (detail != null)
                  PlayerMoreTile(
                    color: PlayerMoreHues.watchLater,
                    icon: DsIcons.bookmark,
                    label: savedOf(detail.bvid) ? t.vod.localBookmarkRemove : t.vod.localBookmarkAdd,
                    lit: savedOf(detail.bvid),
                    onTap: () {
                      unawaited(_toggleFavourite());
                      setPanel(() {});
                    },
                  ),
                if (detail != null && (_part?.cid ?? 0) > 0)
                  PlayerMoreTile(
                    color: PlayerMoreHues.copyLink,
                    icon: DsIcons.send,
                    label: t.vod.danmakuSend,
                    onTap: () {
                      final cid = _part?.cid ?? 0;
                      final aid = detail.aid;
                      final bvid = detail.bvid;
                      Navigator.of(context).pop();
                      unawaited(
                        Future<void>.delayed(Duration.zero, () {
                          if (mounted) {
                            unawaited(
                              showVodDanmakuSendPanel(
                                this.context,
                                cid: cid,
                                aid: aid,
                                bvid: bvid,
                                position: () => _transport?.position ?? Duration.zero,
                              ),
                            );
                          }
                        }),
                      );
                    },
                  ),
                PlayerMoreTile(
                  color: PlayerMoreHues.guide,
                  icon: DsIcons.listVideo,
                  label: t.room.danmakuListTitle,
                  onTap: () => unawaited(
                    showAppPanel<void>(
                      context: context,
                      builder: (sheetContext) => AppPanel(
                        title: Text(sheetContext.t.room.danmakuListTitle),
                        child: SizedBox(
                          height: 420,
                          child: PlayerDanmakuListPanel(
                            lines: _danmakuLines,
                            onSeek: (at) {
                              Navigator.of(sheetContext).pop();
                              unawaited(_seekTo(at.inMilliseconds / 1000));
                            },
                            title: sheetContext.t.room.danmakuListTitle,
                            empty: sheetContext.t.room.danmakuListEmpty,
                            // The sheet reads on the theme's ground, the
                            // station's own list from the top.
                            dark: false,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (detail != null)
                  PlayerMoreTile(
                    color: PlayerMoreHues.download,
                    icon: DsIcons.download,
                    label: t.player.download,
                    // A transfer still in motion pins the tile grey: the
                    // queue answers a re-ask, the pill over the bar carries
                    // the progress while it runs.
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
                  onTap: handle == null
                      ? null
                      : () {
                          unawaited(_toggleAudioOnly());
                          setPanel(() {});
                        },
                ),
                if (detail != null)
                  PlayerMoreTile(
                    color: PlayerMoreHues.info,
                    icon: DsIcons.badgeInfo,
                    label: t.vod.detailsTitle,
                    onTap: () {
                      Navigator.of(context).pop();
                      unawaited(showVodDetails(context, detail, cid: _part?.cid, part: _part?.page));
                    },
                  ),
                // The windowed band's dropped verbs: the two windows' words
                // the fullscreen band keeps on its own row. The cast gates
                // exactly like the bar's cast icon — a DASH-heavy answer has
                // no castable URL and the tile reads grey there.
                if (carryBandVerbs && _play != null && vodCastUrlOf(_play!) != null)
                  PlayerMoreTile(
                    color: PlayerMoreHues.cast,
                    icon: DsIcons.cast,
                    label: t.player.cast,
                    onTap: () {
                      _wake();
                      Navigator.of(context).pop();
                      unawaited(_cast());
                    },
                  ),
                if (carryBandVerbs && _miniWindowReady && ref.read(playbackSettingsProvider).floatWindow)
                  PlayerMoreTile(
                    color: PlayerMoreHues.switchOver,
                    icon: DsIcons.appWindow,
                    label: t.common.miniWindow,
                    onTap: () {
                      _wake();
                      Navigator.of(context).pop();
                      unawaited(_enterMiniWindow());
                    },
                  ),
              ],
            ),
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
                            // The ladder's automatic rung on top — an auto
                            // ask plays whatever the session reaches, and
                            // while it stands only it carries the mark.
                            PlayerChoiceOption(
                              label: t.settings.vodQualityAuto,
                              selected: _qn <= 0,
                              onPick: () => _pickQualityQn(0),
                            ),
                            // Then the ladder as the station's own menu lists it.
                            // A rung this session cannot open — the members',
                            // above what it reaches — stays in sight the way
                            // the web player keeps it: listed under the
                            // station's own name, muted, with the reason, and
                            // not to be picked.
                            for (final quality in qualities)
                              PlayerChoiceOption(
                                label: quality.label,
                                selected: !quality.locked && _qn > 0 && quality.qn == _openedQn,
                                detail: quality.locked ? t.vod.qualityMembersOnly : null,
                                onPick: quality.locked ? null : () => _pickQuality(quality),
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
            // A phone draws no edge cluster — the room's own rule: its
            // capture and lock live in the more container. The two rows
            // stand only there; a picture that carries the cluster at its
            // edge never repeats them here.
            if (!edgeOnSurface)
              DsListSection(
                children: [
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
                  PlayerMoreRow(
                    label: _locked ? t.room.unlockControls : t.room.lockControls,
                    leading: _locked ? DsIcons.unlock : DsIcons.lock,
                    value: null,
                    onTap: () {
                      _toggleLock();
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

  /// Hands the playing part to the app-wide download queue.
  Future<void> _startDownload() => _startDownloadFor(_part);

  /// Hands every part of the archive to the queue at the download quality,
  /// after one confirm — the playlist's own verb. Each part answers as the
  /// single download does (a duplicate or a refusal is counted, not toasted
  /// one by one); the one toast at the end says how the course went.
  Future<void> _startDownloadAll() async {
    final t = context.t;
    final detail = _detail;
    if (detail == null || detail.parts.isEmpty) return;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.vod.downloadAllParts,
      description: t.vod.downloadAllConfirmDesc(count: detail.parts.length),
      confirmLabel: t.player.download,
    );
    if (!confirmed || !mounted) return;
    final queue = ref.read(vodDownloadsProvider.notifier);
    final qn = ref.read(vodDownloadQualityProvider).qn;
    var queued = 0;
    var failed = 0;
    for (final part in detail.parts) {
      try {
        final result = await queue.download(
          bvid: widget.bvid,
          cid: part.cid,
          title: detail.title,
          part: part.title,
          index: part.page,
          parts: detail.parts.length,
          qn: qn,
          cover: detail.coverUrl?.toString() ?? '',
        );
        switch (result.outcome) {
          case VodDownloadEnqueue.queued:
            queued++;
          case VodDownloadEnqueue.failed:
            failed++;
          case VodDownloadEnqueue.duplicate:
            break;
        }
      } on Object {
        failed++;
      }
      if (!mounted) return;
    }
    if (failed > 0) {
      showDsToast(
        context: context,
        title: t.vod.downloadAllFailed(count: failed),
        status: DsStatus.warning,
      );
    }
    if (queued > 0) {
      showDsToast(
        context: context,
        title: t.vod.downloadAllQueued(count: queued),
        status: DsStatus.success,
      );
    } else if (failed == 0) {
      showDsToast(context: context, title: t.player.downloadDuplicate);
    }
  }

  /// Hands [part] to the app-wide download queue.
  ///
  /// The queue resolves its own muxed address when the task's turn comes —
  /// a signed one would be stale by then — and the 下载管理 page (the
  /// station's sidebar, or Settings → 视频) takes over from there.
  Future<void> _startDownloadFor(VodPart? part) async {
    final t = context.t;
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

  /// The download floor — the room rail's recording tab carried over: one
  /// row per part, the part's number leading, its queue state said beside
  /// the title, and the hand offering the next move — a download to start,
  /// a pause under way, a resume where the bytes stopped, a retry where
  /// they failed, the finished file named done. Opening files and folders
  /// stays with the download manager; this floor only moves tasks.
  Widget _downloadsTab(BuildContext context, Translations t) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final items = ref.watch(vodDownloadsProvider);
    final parts = _detail?.parts ?? const <VodPart>[];
    final muted = theme.typography.caption.copyWith(color: colors.textMuted);
    return ListView.builder(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s24),
      itemCount: parts.length,
      itemBuilder: (context, index) {
        final part = parts[index];
        final item = vodDownloadOf(items, widget.bvid, part.cid);
        final state = switch (item?.phase) {
          VodDownloadPhase.running =>
            item?.progress == null
                ? t.settings.downloadPercentUnknown
                : t.settings.downloadPercent(percent: '${((item!.progress ?? 0) * 100).round()}'),
          VodDownloadPhase.queued => t.settings.downloadPercentUnknown,
          VodDownloadPhase.done => t.settings.downloadStatusDone,
          VodDownloadPhase.failed => t.settings.downloadStatusFailed,
          _ => null,
        };
        final busy = item?.phase == VodDownloadPhase.running || item?.phase == VodDownloadPhase.queued;
        return Padding(
          padding: const EdgeInsetsDirectional.symmetric(vertical: 2),
          child: SizedBox(
            height: 44,
            child: Row(
              spacing: DsSpace.s8,
              children: [
                SizedBox(width: 30, child: Text('${part.page}', style: theme.typography.numeric(muted))),
                Expanded(
                  child: Text(
                    part.title,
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
                if (item?.phase == VodDownloadPhase.running)
                  DsButton.icon(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    semanticLabel: t.player.pause,
                    icon: const DsIcon(DsIcons.pause, size: 16),
                    onPressed: item == null
                        ? null
                        : () => unawaited(ref.read(vodDownloadsProvider.notifier).pause(item.id)),
                  )
                else if (item?.phase == VodDownloadPhase.paused)
                  DsButton.icon(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    semanticLabel: t.music.downloadResume,
                    icon: const DsIcon(DsIcons.play, size: 16),
                    onPressed: item == null
                        ? null
                        : () => unawaited(ref.read(vodDownloadsProvider.notifier).resume(item.id)),
                  )
                else if (!busy)
                  DsButton.icon(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    semanticLabel: item?.phase == VodDownloadPhase.failed ? t.common.retry : t.player.download,
                    icon: DsIcon(
                      item?.phase == VodDownloadPhase.failed ? DsIcons.refreshCw : DsIcons.download,
                      size: 16,
                    ),
                    onPressed: () => unawaited(_startDownloadFor(part)),
                  ),
              ],
            ),
          ),
        );
      },
    );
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
  /// The mute glyph's level ladder, the room dock's own: silence (muted or
  /// at zero) is the crossed speaker, then the sound grows — low, mid, high.
  /// The glyph says where the level stands, not one speaker for every state.
  DsIconData _vodVolumeGlyph({required bool muted, required double volume}) {
    if (muted || volume <= 0) return DsIcons.volumeX;
    if (volume <= 1 / 3) return DsIcons.volume1;
    if (volume <= 2 / 3) return DsIcons.volume;
    return DsIcons.volume2;
  }

  /// The room dock's own ladder (the roomDockSpec's readings, taken from the
  /// same facts): the dock's height, the button and glyph squares and the
  /// dock's side padding — TV 68/44/24, a shape that owns the window
  /// 64/42/22/24, a phone 52/36/20/6, a tablet 56/40/20/12, a narrow desktop
  /// 56/36/20/10 and the wide desktop 60/40/20/14. The bar above the picture
  /// reads the height too: the room's windowed layouts match the dock's, so
  /// the chrome above and below the picture reads as one pair.
  (double, double, double, double, bool) _vodDockLadder(BuildContext context, {required bool fullscreenShape}) {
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

  /// The dock under the picture — the room's own face: one solid slab under a
  /// top hairline, the seek line its first row and the controls in one
  /// fixed-height line under it. [overlay] is the floating placement — the
  /// shapes that fill their window — where the slab lifts off the picture
  /// with the overlay dock's soft shadow; in the flow under a windowed
  /// picture the slab is the room dock's own flat surface at the foot of
  /// the stage. [slabKey] names the slab, whose height the picture keeps
  /// under itself in the flow.
  Widget _vodControlBar(
    BuildContext context, {
    required bool partsOnBar,
    required bool overlay,
    required GlobalKey slabKey,
  }) {
    final t = context.t;
    final handle = _playableHandle;
    final playing = _transport?.isPlaying ?? false;
    final qualities = _play?.qualities ?? const <VodQuality>[];
    final presentation = ref.watch(roomPresentationProvider);
    final danmakuVisible = ref.watch(playbackSettingsProvider).danmakuVisible;
    final previous = _hasPreviousPart;
    final next = _hasNextPart;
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
      // The dock paints its own solid face — no chrome shade of its own, no
      // inset: the room dock's slab runs flush to the picture's foot.
      shaded: false,
      padding: EdgeInsets.zero,
      onFocusChange: _onControlsFocus,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final barWidth = constraints.maxWidth;
          final pip = presentation == PresentationMode.pip;
          final phone = ref.watch(adaptiveDeviceProvider).isPhone;
          final fullscreenShape =
              presentation == PresentationMode.fullscreen || presentation == PresentationMode.windowFullscreen;
          final (dockHeight, dockButton, dockIcon, dockPad, dockCompact) = _vodDockLadder(
            context,
            fullscreenShape: fullscreenShape,
          );
          // The dock's hairline, the room's own readings: a phone pad 3 with
          // height 16, a compact dock 4 and 18, the rest 6 and 20.
          final divider = Padding(
            padding: EdgeInsets.symmetric(horizontal: phone ? 3 : (dockCompact ? 4 : 6)),
            child: Container(width: 1, height: phone ? 16 : (dockCompact ? 18 : 20), color: OnVideoColors.edge),
          );
          // The room's own fold: a phone's dock drops the catalogues whole —
          // to the ⋮ menu's rows, where they already wait — and keeps only
          // the transport and the way out of the picture's box. A dock too
          // narrow to carry the level slider and the catalogues folds the
          // same way: buttons that cannot fit say less, not smaller.
          _barCataloguesFolded = phone || barWidth < 640;
          final tv = _isTv;
          final cid = _part?.cid ?? 0;
          final aid = _detail?.aid ?? 0;
          final bvid = _detail?.bvid ?? '';
          // The danmaku composer takes the line's middle where the dock can
          // carry it whole — the transport before it, the danmaku pair and
          // the catalogues after, the station's own client's line. A TV has
          // no keyboard worth the typing, a phone's would lift the picture
          // for its field, a dock under the width cannot pay for it, and a
          // text scale past its own line outgrows it; there the send verb
          // opens the composer in a panel instead.
          final composerInline =
              !tv &&
              !phone &&
              !pip &&
              MediaQuery.textScalerOf(context).scale(14) <= 18 &&
              barWidth >= _kDockComposerFrom &&
              cid > 0 &&
              aid > 0;
          final composer = composerInline
              ? VodDanmakuSendBar(
                  cid: cid,
                  aid: aid,
                  bvid: bvid,
                  position: () => _transport?.position ?? Duration.zero,
                  onFocusChange: _onComposerFocus,
                  onEscape: _leaveComposer,
                  // The viewer's own comment shows at once — on the picture
                  // and in the list — the station player's way.
                  onSent: _emitLocalDanmaku,
                )
              : null;
          // Mute stays one thumb away at every width; the glyph says the
          // level, the room dock's own ladder — silence crossed, then low,
          // mid, high as it climbs.
          final mute = PlayerBarButton(
            size: dockButton,
            iconSize: dockIcon,
            icon: _vodVolumeGlyph(muted: _effectivelyMuted, volume: _volume),
            label: _effectivelyMuted ? t.player.unmute : t.player.mute,
            onPressed: handle == null
                ? null
                : () {
                    _wake();
                    unawaited(_setMuted(muted: !_effectivelyMuted));
                  },
          );
          // The room slider's own body: 88 long, a 20 px lane, the white ink
          // over the room's track, wherever a pointer drives it AND the dock
          // can pay for it — a dock that narrow folds it away with the
          // catalogues.
          final line = phone || pip || handle == null || barWidth < 640
              ? null
              : Padding(
                  padding: const EdgeInsetsDirectional.only(start: 2, end: 4),
                  child: SizedBox(
                    width: 88,
                    child: DsSlider(
                      value: (_volume * 100).clamp(0.0, 100.0),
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
                );
          // Beside the composer the line has a place of its own only on a
          // wide dock. Under that it unfolds from the mute under the pointer
          // and the focus; under the reveal's floor the dock carries none —
          // the wheel, the arrows and the picture's drag answer.
          final volume = line == null || (composerInline && barWidth < _kDockVolumeRevealFrom)
              ? mute
              : VodDockVolume(button: mute, line: line, pinned: !composerInline || barWidth >= _kDockVolumePinnedFrom);
          // The danmaku pair, the room dock's own: the switch and the gear
          // stand together — the verb a viewer flips mid-watch never leaves
          // its settings. The list has no seat on the dock (the room dock's
          // own rule); it waits in the rail's own tab.
          final danmakuPair = <Widget>[
            divider,
            PlayerBarButton(
              size: dockButton,
              iconSize: dockIcon,
              iconAsset: danmakuVisible ? 'assets/icons/danmaku-on.svg' : 'assets/icons/danmaku-off.svg',
              label: danmakuVisible ? t.common.danmakuOff : t.common.danmakuOn,
              onPressed: handle == null
                  ? null
                  : () {
                      _wake();
                      unawaited(ref.read(playbackSettingsProvider.notifier).setDanmakuVisible(value: !danmakuVisible));
                    },
            ),
            PlayerBarButton(
              key: _panelAnchors[_VodPanel.danmaku],
              focusNode: _panelFocus[_VodPanel.danmaku],
              size: dockButton,
              iconSize: dockIcon,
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
          ];
          // The composer's door where the line carries no field: the same box
          // in a panel, its field asking for the focus itself.
          final sendDanmaku = !tv && !composerInline && cid > 0 && aid > 0 && _detail != null
              ? PlayerBarButton(
                  size: dockButton,
                  iconSize: dockIcon,
                  icon: DsIcons.textCursorInput,
                  label: t.vod.danmakuSend,
                  onPressed: () {
                    _wake();
                    unawaited(
                      showVodDanmakuSendPanel(
                        context,
                        cid: cid,
                        aid: aid,
                        bvid: bvid,
                        position: () => _transport?.position ?? Duration.zero,
                      ),
                    );
                  },
                )
              : null;
          // The dock's left group first — the room dock's own assembly: one
          // row of square buttons at the room's own two-pixel spacing.
          final left = <Widget>[
            // The steps between parts lead, the way every serial's bar
            // carries them: the part before, play, the part after —
            // where the thumb starts, at every width. The shelf under
            // the picture (or the rail beside it) keeps the jump to
            // any part.
            if (previous)
              PlayerBarButton(
                size: dockButton,
                iconSize: dockIcon,
                icon: DsIcons.skipBack,
                label: t.vod.previousPart,
                onPressed: () {
                  _wake();
                  _openSteppedPart(-1);
                },
              ),
            PlayerBarButton(
              size: dockButton,
              iconSize: dockIcon,
              // The room dock's own glyphs: the station's play and
              // pause drawings, not the outline pair — the one face
              // every player's biggest button wears.
              iconAsset: playing ? 'assets/icons/pause.svg' : 'assets/icons/play.svg',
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
                size: dockButton,
                iconSize: dockIcon,
                icon: DsIcons.skipForward,
                label: t.vod.nextPart,
                onPressed: () {
                  _wake();
                  _openSteppedPart(1);
                },
              ),
            volume,
            // Without the composer in the line the danmaku pair keeps its
            // place beside the transport, and the send verb its own: the
            // field is what a panel opens there.
            if (composer == null) ...danmakuPair,
            ?sendDanmaku,
          ];

          // The dock's right group: the catalogues and the way out of the
          // picture's box, pinned to the line's end. A phone — or a dock
          // too narrow to carry them — drops the catalogues whole, the ⋮
          // menu carrying them there (the room dock's own answer), leaving
          // only the way out.
          final right = <Widget>[
            // With the composer in the line's middle the danmaku pair
            // stands its ground: the switch and the gear beside the field
            // they answer.
            if (composer != null) ...danmakuPair,
            if (!phone && barWidth >= 640) ...[
              // The catalogues the room bar keeps on the right: the
              // rendition, the pace, the station's words and the parts
              // — a narrow bar compacts them to glyphs.
              if (qualities.isNotEmpty)
                _vodPickerButton(
                  panel: _VodPanel.quality,
                  icon: DsIcons.gauge,
                  label: qualityLabel,
                  semanticLabel: t.player.quality,
                  compact: barWidth < 720,
                ),
              _vodPickerButton(
                panel: _VodPanel.speed,
                icon: DsIcons.timer,
                label: speedLabel,
                semanticLabel: t.player.speed,
                compact: barWidth < 720,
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
                  compact: barWidth < 720,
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
                  compact: barWidth < 720,
                ),
              divider,
            ],
            // The window verbs, then the way out of the picture's box —
            // the room bar's pair: the desktop's window-fullscreen first,
            // then the system fullscreen the phone turns for. The
            // window's own shape with the arrows that say which way it
            // goes.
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
                onPressed: handle == null
                    ? null
                    : () {
                        _wake();
                        unawaited(_toggleWindowFullscreen());
                      },
              ),
            if (!pip)
              PlayerBarButton(
                size: dockButton,
                iconSize: dockIcon,
                icon: presentation == PresentationMode.fullscreen ? DsIcons.minimize : DsIcons.maximize,
                label: presentation == PresentationMode.fullscreen ? t.player.fullscreenOff : t.player.fullscreen,
                selected: presentation == PresentationMode.fullscreen,
                onPressed: handle == null
                    ? null
                    : () {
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
          // surface at the foot of the stage.
          return Container(
            key: slabKey,
            decoration: BoxDecoration(
              color: OnVideoColors.solidBar,
              border: const Border(top: BorderSide(color: OnVideoColors.edge)),
              boxShadow: overlay
                  ? const [BoxShadow(color: Color(0x47000000), blurRadius: 24, offset: Offset(0, -8))]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The bar's first layer: the clocks at the line's ends at
                // every width, the archive's own seek line between them.
                seekLayer,
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: dockPad),
                  child: SizedBox(
                    height: dockHeight,
                    child: composer == null
                        // No composer: the catalogues take the line's slack
                        // against the tail, as they always did.
                        ? Row(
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
                          )
                        // The composer in the middle: the transport before
                        // it, the danmaku pair and the catalogues after,
                        // each group whole on the one line.
                        : Row(
                            children: [
                              Row(mainAxisSize: MainAxisSize.min, spacing: 2, children: left),
                              const SizedBox(width: DsSpace.s12),
                              // The field takes the line's slack and no more:
                              // the tail keeps a capped share of the width
                              // and scrolls inside it when a long catalogue
                              // word, or the parts picker of a fullscreen
                              // shape, outgrows that — the line never
                              // overflows and the field never vanishes.
                              Expanded(child: composer),
                              const SizedBox(width: DsSpace.s12),
                              ConstrainedBox(
                                constraints: BoxConstraints(maxWidth: barWidth * 0.47),
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  reverse: true,
                                  child: Row(mainAxisSize: MainAxisSize.min, spacing: 2, children: right),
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
      ),
    );
  }

  /// The bar's quarter-second beat: builds only where the walking clock can
  /// be seen — the chrome up, the picture unlocked, the part playing — and
  /// only where a report has not just landed (the report's own rebuild
  /// carries the fresher word; the beat must not double it).
  void _onBarTick(Timer _) {
    if (!mounted || _disposed) return;
    if (!(_transport?.isPlaying ?? false)) return;
    if (_locked || !_controlsVisible) return;
    if (DateTime.now().difference(_transportAt) < const Duration(milliseconds: 150)) return;
    setState(() {});
  }

  /// The clock the bar reads: the engine's last word, walked forward by the
  /// page's own clock while the picture plays. A report that lands late (an
  /// engine whose event pump paused while the picture ran on) must not park
  /// the thumb mid-part — the walk rides the gap, and the next report lands
  /// the reading back on the engine's own truth. It never reads past the
  /// part's end.
  Duration get _displayPosition {
    final transport = _transport;
    final position = transport?.position ?? Duration.zero;
    if (!(transport?.isPlaying ?? false)) return position;
    final walked = position + DateTime.now().difference(_transportAt);
    final total = _durationOf(transport);
    if (total > Duration.zero && walked > total) return total;
    return walked;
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
    final position = _dragSeconds != null ? Duration(milliseconds: (_dragSeconds! * 1000).round()) : _displayPosition;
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
  };

  /// Reopens the playing part at [quality], keeping the viewer's own clock —
  /// the quality panel's pick and the folded bar's ⋮ menu row share the one
  /// verb, so the two doors cannot drift.
  void _pickQuality(VodQuality quality) => _pickQualityQn(quality.qn);

  /// The same verb at the source's own tier: `0` is the ladder ask itself —
  /// the official player's 自动, playing whatever the session reaches.
  void _pickQualityQn(int qn) {
    final current = _partOf(_openedIdentity);
    if (current == null) return;
    final resume = _transport?.position.inMilliseconds;
    unawaited(
      _openPart(
        current,
        qn: qn,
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
            // The ladder's automatic rung on top, the official player's own
            // head: an auto ask plays whatever the session reaches, so it —
            // and only it — carries the mark while it stands.
            PlayerPanelOption(
              label: t.settings.vodQualityAuto,
              selected: _qn <= 0,
              onPressed: () {
                _closePanel();
                _pickQualityQn(0);
              },
            ),
            // Then the ladder as the station's own menu lists it: a rung this
            // session cannot open — the members', above what it reaches —
            // stays in sight, muted with the reason, and not to be picked.
            for (final quality in qualities)
              PlayerPanelOption(
                label: quality.label,
                detail: quality.locked ? t.vod.qualityMembersOnly : null,
                selected: !quality.locked && _qn > 0 && quality.qn == _openedQn,
                onPressed: quality.locked
                    ? null
                    : () {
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
                    if (_extra.needsLoginForSubtitles)
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () async {
                          await showVodSignInPrompt(context);
                          if (!mounted) return;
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

  /// An Escape in the dock's composer, once the field has let its focus go:
  /// the play button takes it, where the page's own keys are already
  /// listening — the next press of the key is the page's.
  void _leaveComposer() {
    _playFocus.requestFocus();
  }

  /// The dock's composer taking or leaving the focus: the bar is held while
  /// the viewer types into the field, and its idle clock starts again when
  /// they stop.
  void _onComposerFocus(bool focused) {
    if (!mounted || _composerFocused == focused) return;
    setState(() => _composerFocused = focused);
    if (focused) {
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

  /// The panel's danmaku tab: the track in the file's own order, the rows
  /// running the floor's standing height — the old stacked rail's card with
  /// its 320 px ceiling is gone, the tab being the ceiling now. A tap seeks
  /// where the row lands. [dark] is the fullscreen drawer's seat over the
  /// picture; the windowed rail's, the narrow document's and the door
  /// panel's seat reads the app theme instead — a dark plate there would
  /// stand as a black card on a light page.
  Widget _danmakuPanel(BuildContext context, Translations t, {VoidCallback? onSeekDone, bool dark = false}) {
    // One surface carries the list and its tuning (the room's gear card
    // beside its lines), with the list as the floor and the tuning folded
    // into a row above it; the advanced settings open in place, over
    // whatever seat the panel stands on.
    return _VodDanmakuSurface(
      lines: _danmakuLines,
      onSeek: (at) {
        onSeekDone?.call();
        unawaited(_seekTo(at.inMilliseconds / 1000));
      },
      title: t.room.danmakuListTitle,
      settingsLabel: t.common.previewDanmakuSettings,
      empty: t.room.danmakuListEmpty,
      dark: dark,
      onWake: _wake,
      onAdvanced: () => unawaited(showDanmakuAdvancedPanel(context)),
    );
  }

  /// The stage column's own header bar, the room theater bar carried over:
  /// the way back, the archive's name and the verb row the room keeps — dark
  /// whatever the theme, riding the stage column alone under the app's own
  /// caption strip, which carries the window's keys there (the room's page
  /// under its strip). A presentation that fills the window hides the strip;
  /// the page's own fullscreen caption takes the keys over.
  Widget _vodAppBar(BuildContext context, VodDetail? detail, Translations t) {
    final tv = ref.watch(adaptiveDeviceProvider).isTv;
    final barHeight = tv ? 56.0 : kWatchTopBarHeight;
    // The shell's own verdict on the shape: the switch stands where the rail
    // it folds does.
    final wideShape = WatchShape.of(context).wide;
    final pipReady = _playableHandle != null && ref.read(roomPresentationProvider.notifier).pipAvailable();
    final buttonSize = tv ? 48.0 : 34.0;
    const ink = OnVideoColors.foreground;
    final title = (_partOf(_openedIdentity)?.title ?? detail?.title ?? '').trim();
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
        if (wideShape && _railHasContent)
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
                content: (context, {required labeled}) => _vodMoreContent(t, carryBandVerbs: true),
              ),
            );
          },
        ),
      ],
    );
  }

  /// The head band's follow verb, the room info band's own pill: a 30-tall
  /// capsule on the band's dark ground — accent-filled with the heart-plus
  /// while asking, the band's hover ink with the filled heart once kept, a
  /// lit ring under the pointer — and the word beside the heart where the
  /// stage gives it room (the room band's own floor).
  Widget? _bandFollowPill(BuildContext context, VodDetail detail, Translations t) {
    final writable = ref.watch(vodWriteReadyProvider);
    final mid = detail.uploaderMid ?? 0;
    if (!writable || mid <= 0) return null;
    final followState = ref.watch(vodFollowUpProvider(mid));
    final followed = followState.followed;
    final loading = followState.loading;
    final followedNow = followed == true;
    final worded = AdaptiveLayoutScope.of(context).area.size.width >= _bandFollowWordFloor;
    return DsPressable(
      semanticLabel: followedNow ? t.room.unfollow : t.room.follow,
      onPressed: loading
          ? null
          : () =>
                unawaited(followed == null ? ref.read(vodFollowUpProvider(mid).notifier).reload() : _toggleFollowUp()),
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        final theme = DsTheme.of(context);
        return Container(
          height: 30,
          alignment: AlignmentDirectional.center,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8),
          decoration: BoxDecoration(
            color: followedNow ? OnVideoColors.inkHover : DsTheme.colorsOf(context).accent,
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
                color: OnVideoColors.foreground,
              ),
              if (worded)
                Text(
                  followedNow ? t.room.unfollow : t.room.follow,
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
}

/// The window-fullscreen caption's own height — the room caption's measure:
/// the surface under it is the window without it.
const double _kWindowFullscreenCaptionHeight = 40;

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
enum _VodPanel { quality, parts, speed, subtitle, danmaku }

/// The wide window's rail panel's floors, under the page's own name for
/// them: the shared watch tab, the one the session remembers.
typedef _VodRailTab = VodWatchTab;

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
///
/// The feed lands the run state too. An engine starts running the moment it
/// attaches, whatever the player is doing, and a [BarrageController] keeps no
/// memory of a pause it was handed while no engine was there to take it: fed
/// under a paused picture, the new clock walks on from the position it was
/// given, releasing the part's comments to a screen nobody is watching, and
/// the play that follows finds nothing left to release. So the feed asks the
/// player whether it is playing and starts the engine that way.
///
/// The feed's seek goes through the page, not the bare controller: a track
/// landing under a picture already part-way in opens on that position with
/// the comments it should find on screen, the same re-lay a drag gets.
final class _VodDanmakuSky extends StatefulWidget {
  const _VodDanmakuSky({
    required this.config,
    required this.controller,
    required this.items,
    required this.resync,
    required this.seekTo,
    required this.positionOf,
    required this.playingOf,
  });

  final BarrageConfig config;
  final BarrageController controller;

  /// The track to fly; a new list instance is a new track to feed.
  final List<BarrageItem> items;

  /// The handle's source stream — the recovery swaps that clear the
  /// timeline under this layer.
  final Stream<PlayerSource?> resync;

  /// Moves the track to a position, the page's own way.
  final ValueChanged<Duration> seekTo;

  /// Where the transport holds when the feed lands.
  final Duration Function() positionOf;

  /// Whether the transport is playing when the feed lands.
  final bool Function() playingOf;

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
      ..loadTimeline(widget.items);
    widget.seekTo(widget.positionOf());
    // The engine starts on the player's own terms (see the class).
    if (widget.playingOf()) {
      widget.controller.resume();
    } else {
      widget.controller.pause();
    }
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: FlameBarrageWidget(config: widget.config, emojiAtlas: EmojiAtlas.instance, controller: widget.controller),
    );
  }
}

/// The part's danmaku as one surface: the list is the floor — it fills the
/// seat and scrolls itself — under one row that names it and folds the
/// tuning away. Opened, the quick controls stand between the row and the
/// list and the list gives way; closed, the words have the whole seat. No
/// seat overflows: the tuning takes at most three fifths of the height and
/// scrolls inside that share, so the 360-high rail tab and the door that
/// fills its floor both read alike.
final class _VodDanmakuSurface extends StatefulWidget {
  const _VodDanmakuSurface({
    required this.lines,
    required this.onSeek,
    required this.title,
    required this.settingsLabel,
    required this.empty,
    required this.onWake,
    required this.onAdvanced,
    this.dark = false,
  });

  /// The part's track, in the recording's own order.
  final List<PlayerDanmakuLine> lines;

  /// Runs when a line is tapped, with the line's own position.
  final ValueChanged<Duration> onSeek;

  /// The list's name, and the tuning's, in the viewer's words.
  final String title;
  final String settingsLabel;

  /// The words shown when no comment has arrived yet.
  final String empty;

  /// Keeps the host's chrome up while a slider moves, and opens the full bench.
  final VoidCallback onWake;
  final VoidCallback onAdvanced;

  /// Whether the seat is the player's dark plate; false reads the theme.
  final bool dark;

  @override
  State<_VodDanmakuSurface> createState() => _VodDanmakuSurfaceState();
}

final class _VodDanmakuSurfaceState extends State<_VodDanmakuSurface> {
  /// Whether the tuning stands open over the list.
  bool _tuning = false;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final motion = PlMotion.of(context);
    final lines = widget.lines;
    final dark = widget.dark;
    final ink = dark ? OnVideoColors.foreground : colors.text;
    final inkMuted = dark ? OnVideoColors.inkMuted : colors.textMuted;
    final inkHover = dark ? OnVideoColors.inkHover : colors.hover;
    final lit = dark ? OnVideoColors.inkHover : colors.control.withValues(alpha: 0.5);
    return LayoutBuilder(
      builder: (context, constraints) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The list's one row: its name and count at the start, the
            // tuning's fold at the end — the place every floor keeps its verb.
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s6, DsSpace.s8, DsSpace.s4),
              child: Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(
                    child: Text(
                      '${widget.title} · ${lines.length}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: inkMuted, fontWeight: FontWeight.w600),
                    ),
                  ),
                  // The fold wears the quick controls' own chip — the same
                  // plate, ring and inks — so it reads as their handle.
                  DsPressable(
                    semanticLabel: widget.settingsLabel,
                    selected: _tuning,
                    onPressed: () {
                      widget.onWake();
                      setState(() => _tuning = !_tuning);
                    },
                    builder: (context, states, _) {
                      final hovered = states.contains(WidgetState.hovered);
                      final focused = states.contains(WidgetState.focused);
                      return Container(
                        height: 32,
                        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
                        decoration: BoxDecoration(
                          color: _tuning
                              ? lit
                              : hovered
                              ? inkHover
                              : null,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        foregroundDecoration: focused ? BoxDecoration(border: Border.all(color: ink, width: 2)) : null,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: DsSpace.s4,
                          children: [
                            DsIcon(DsIcons.slidersHorizontal, size: 14, color: inkMuted),
                            Text(
                              widget.settingsLabel,
                              style: theme.typography.caption.copyWith(color: ink, fontWeight: FontWeight.w500),
                            ),
                            DsIcon(_tuning ? DsIcons.chevronUp : DsIcons.chevronDown, size: 14, color: inkMuted),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: motion.tone,
              curve: motion.toneCurve,
              alignment: AlignmentDirectional.topCenter,
              child: _tuning
                  ? ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.6),
                      child: SingleChildScrollView(
                        padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s4),
                        child: PlayerDanmakuQuickControls(
                          dark: dark,
                          onWake: widget.onWake,
                          onAdvanced: widget.onAdvanced,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Expanded(
              child: PlayerDanmakuListPanel(
                lines: lines,
                onSeek: widget.onSeek,
                title: widget.title,
                empty: widget.empty,
                dark: dark,
                // The row above already wrote the name.
                showHeader: false,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The archive's parts: the floor's toolbar — where the playing part stands
/// and the way to any part by its number — then the rows on the rail's own
/// ground, the playing row lit, one line per part, the shared list's own
/// shape (the theme's list rows, flat, at the library's compact measure).
final class _PartsSection extends StatefulWidget {
  const _PartsSection({
    required this.parts,
    required this.current,
    required this.onOpen,
    this.onDownloadAll,
    this.fill = false,
  });

  final List<VodPart> parts;

  /// The part the page is playing, when one is.
  final VodPart? current;

  /// Runs when the viewer picks another part.
  final void Function(VodPart part) onOpen;

  /// Hands every part to the download queue; null leaves the toolbar
  /// without the verb (a single-part archive has the bar's own download).
  final VoidCallback? onDownloadAll;

  /// Whether the rows fill the standing height — the rail panel's tab
  /// floor — instead of keeping the card's own ceiling.
  final bool fill;

  @override
  State<_PartsSection> createState() => _PartsSectionState();
}

final class _PartsSectionState extends State<_PartsSection> {
  /// The list's ceiling when it stands on its own: a course running to
  /// hundreds of parts scrolls inside the card rather than stretching the
  /// page. The rail's tab floor (fill) hands its own height instead.
  static const double _listMaxHeight = 420;

  /// The playing row's key: the list opens with the thing being played on
  /// screen, and a part switch brings it back into view.
  final GlobalKey _currentRowKey = GlobalKey();

  /// The width under which the toolbar's verbs drop their names for their
  /// glyphs, and the text scale from which they do: the narrowest rail still
  /// carries both names written out, a drawer narrower than it does not.
  static const double _namedVerbsFrom = 250;
  static const double _namedVerbsFromScale = 1.3;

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

  /// Scrolls the playing part's row into view: a list this long opens with
  /// the thing being played on screen, not buried past the fold.
  void _keepCurrentVisible() {
    if (_indexOf(widget.current) < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final rowContext = _currentRowKey.currentContext;
      if (rowContext == null || !rowContext.mounted) return;
      Scrollable.ensureVisible(rowContext, alignment: 0.1, duration: PlDurations.normal);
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
    // The floor's one toolbar: where the playing part stands in the course,
    // and its two verbs at the row's end — the shelf's own seat for its verbs
    // (the season page's shelf seats its jump the same way). The verbs are
    // bordered small buttons: a strip of words right under a tab strip of
    // words read as two rows of tabs. Their names are the short ones — the
    // tab already says 播放列表 — and a strip too narrow for them, or a text
    // scale that outgrows them, keeps the glyphs.
    final toolbar = LayoutBuilder(
      builder: (context, constraints) {
        final named =
            constraints.maxWidth >= _namedVerbsFrom &&
            MediaQuery.textScalerOf(context).scale(14) / 14 < _namedVerbsFromScale;
        final downloadAll = widget.onDownloadAll;
        // The playing part's place in the course: the part in the page's ink
        // and weight, the course's length in the quiet one.
        final place = Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${current >= 0 ? current + 1 : parts.length}',
                style: TextStyle(color: colors.text, fontWeight: FontWeight.w600),
              ),
              if (current >= 0) TextSpan(text: ' / ${parts.length}'),
            ],
          ),
          style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
        );
        return Padding(
          padding: const EdgeInsetsDirectional.only(start: DsSpace.s12, end: DsSpace.s12, top: DsSpace.s8),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              place,
              const Spacer(),
              if (downloadAll != null)
                DsTooltip(
                  message: t.vod.downloadAllParts,
                  excludeFromSemantics: true,
                  child: named
                      ? DsButton(
                          // The floor's one accent verb: queueing the whole
                          // course is the action this shelf exists for.
                          variant: DsButtonVariant.primary,
                          size: DsSize.sm,
                          leading: const DsIcon(DsIcons.download, size: 16),
                          semanticLabel: t.vod.downloadAllParts,
                          onPressed: downloadAll,
                          child: Text(t.vod.downloadAllPartsShort),
                        )
                      : DsButton.icon(
                          variant: DsButtonVariant.primary,
                          size: DsSize.sm,
                          icon: const DsIcon(DsIcons.download, size: 16),
                          semanticLabel: t.vod.downloadAllParts,
                          onPressed: downloadAll,
                        ),
                ),
              DsTooltip(
                message: t.vod.partsJump,
                excludeFromSemantics: true,
                child: named
                    ? DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        leading: const DsIcon(DsIcons.listOrdered, size: 16),
                        semanticLabel: t.vod.partsJump,
                        onPressed: () => unawaited(_jump()),
                        child: Text(t.vod.partsJumpShort),
                      )
                    : DsButton.icon(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        icon: const DsIcon(DsIcons.listOrdered, size: 16),
                        semanticLabel: t.vod.partsJump,
                        onPressed: () => unawaited(_jump()),
                      ),
              ),
            ],
          ),
        );
      },
    );
    // The rows ride the rail's own ground — no card inside the column, the
    // list's hairlines between them — at the library's compact measure: a
    // course runs to hundreds of parts. The block keeps the floor's own side
    // inset, the tabs' rhythm continued, and the playing row takes the
    // theme's selection fill without its ring: on the page's ground the ring
    // read as a second, heavier card.
    const sectionStyle = DsListSectionStyle(
      background: Color(0x00000000),
      shadows: <DsShadow>[],
      borderRadius: BorderRadius.zero,
      padding: EdgeInsetsDirectional.only(start: DsSpace.s12, end: DsSpace.s12, bottom: DsSpace.s8),
      dividerEndIndent: DsSpace.s12,
    );
    final rowStyle = DsListRowStyle(
      height: DsSizes.compact.listRow,
      selected: DsListRowStyle(background: theme.selectedFill, borderColor: const Color(0x00000000)),
    );
    final rows = DsListSection(
      style: sectionStyle,
      children: [
        for (final (index, part) in parts.indexed)
          DsListRow(
            key: index == current ? _currentRowKey : null,
            style: rowStyle,
            // One line says the part twice over at most once: the station
            // names most parts by their number alone, and a row that
            // printed the number and then that name read "1 1". The number
            // leads in the muted ink; the name follows only where the part
            // has one of its own.
            title: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'P${part.page}',
                    style: index == current ? null : TextStyle(color: colors.textSubtle),
                  ),
                  if (_hasOwnName(part)) TextSpan(text: '  ${part.title}'),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.body.copyWith(
                color: index == current ? colors.accentText : colors.text,
                fontWeight: index == current ? FontWeight.w600 : null,
              ),
            ),
            detail: switch (part.duration) {
              final duration? => Text(vodDurationText(duration)),
              _ => null,
            },
            selected: index == current,
            onPressed: () => widget.onOpen(part),
            semanticLabel: 'P${part.page} ${part.title}',
          ),
      ],
    );
    final list = SingleChildScrollView(child: rows);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        toolbar,
        if (widget.fill)
          Expanded(child: list)
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: _listMaxHeight),
            child: list,
          ),
      ],
    );
  }

  /// Whether the part carries a name of its own — anything but its number,
  /// bare or behind a P: the station's own naming for an unnamed part.
  static bool _hasOwnName(VodPart part) => vodPartHasOwnName(part);
}

/// The dock's height as the shell keeps it in mind for a stage's foot. The
/// skeleton's dock wears it, so the loaded dock lands where the placeholder
/// stood and the picture above it does not move when it does.
const double _kDockSkeletonHeight = 92;

/// The archive's loading shape, in the order the page reads: on a wide window
/// the stage's own black box with its dock at the foot and, beside it on the
/// theme's surface, the rail's tabs and the archive's block — the floor the
/// rail opens on; on the narrow document the picture with the dock floating
/// over its foot, the block under it, the switcher's bar and the rows of the
/// first floor. The page opens already shaped like itself, not as a spinner
/// on an empty canvas.
final class _VideoSkeleton extends StatelessWidget {
  const _VideoSkeleton();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The shell's own verdicts on this window, read off the constraints
        // it will read, so the loaded body lands on the shape the skeleton
        // wore and nothing swings sideways when it does.
        final width = constraints.maxWidth.isFinite ? constraints.maxWidth : 1280.0;
        final height = constraints.maxHeight.isFinite ? constraints.maxHeight : 720.0;
        if (WatchShell.isWideShape(width, height)) {
          // The left column opens on the bar's own dark strip — the loaded
          // page's bar lands exactly there — over the stage's black box with
          // its dock at the foot; the rail stands beside it.
          return const Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: kWatchTopBarHeight,
                      child: ColoredBox(color: OnVideoColors.solidBar),
                    ),
                    Expanded(child: ColoredBox(color: OnVideoColors.ground)),
                    ColoredBox(color: OnVideoColors.solidBar, child: _DockSkeleton()),
                  ],
                ),
              ),
              SizedBox(width: kWatchSideRailDefault, child: _RailSkeleton()),
            ],
          );
        }
        // The narrow document: the bar over the picture, the dock's slab in
        // the flow under it — the room's compact stack — then the block, the
        // switcher's bar and the rows that follow. A short landscape window
        // reads as the same column, its dock floating over the picture's
        // foot there.
        return const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: kWatchTopBarHeight,
                child: ColoredBox(color: OnVideoColors.solidBar),
              ),
              AspectRatio(
                aspectRatio: 16 / 9,
                child: ColoredBox(color: OnVideoColors.ground),
              ),
              ColoredBox(color: OnVideoColors.solidBar, child: _DockSkeleton()),
              Padding(
                padding: EdgeInsetsDirectional.only(top: DsSpace.s12, bottom: DsSpace.s12),
                child: _InfoSkeleton(dense: true),
              ),
              DsDivider(),
              _TabsSkeleton(),
              Padding(
                padding: EdgeInsetsDirectional.all(DsSpace.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s16,
                  children: [_CommentSkeleton(), _CommentSkeleton()],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The dock's two lines — the seek line, then a row of the controls' squares
/// with the composer's well between — at the dock's own height: the slab
/// under the picture in both windowed shapes, floating over the short
/// landscape's.
final class _DockSkeleton extends StatelessWidget {
  const _DockSkeleton();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: _kDockSkeletonHeight,
      child: Padding(
        padding: EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s12,
          children: [
            DsSkeleton(height: 4),
            Row(
              children: [
                DsSkeleton.circle(size: 36),
                SizedBox(width: DsSpace.s8),
                DsSkeleton.circle(size: 36),
                // The composer's well takes what the squares leave it.
                Expanded(
                  child: Center(child: LimitedBox(maxWidth: 160, child: DsSkeleton.block(height: 32))),
                ),
                DsSkeleton.block(width: 72, height: 32),
                SizedBox(width: DsSpace.s8),
                DsSkeleton.block(width: 36, height: 32),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A text line's bar: [width] wide where the column has it, filling the
/// column where it has not.
final class _BarSkeleton extends StatelessWidget {
  const _BarSkeleton(this.width, this.height);

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: DsSkeleton(height: height),
    );
  }
}

/// The archive's block, line for line as the narrow document's header reads
/// it: the figures — the name living in the bar above the picture — then the
/// maker with the follow and the station's verbs, the blurb's two and the
/// tags. No air of its own above or below: the surface it stands on sets
/// that.
final class _InfoSkeleton extends StatelessWidget {
  const _InfoSkeleton({this.dense = false});

  /// The narrow document's and the rail's cut: the block keeps the page
  /// gutter's own inset instead of the theatre's.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    const maker = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s8,
      children: [
        DsSkeleton.circle(size: 32),
        // The name takes what the face and the follow leave it.
        Flexible(child: _BarSkeleton(200, 14)),
        DsSkeleton.block(width: 72, height: 32),
      ],
    );
    const verbs = Wrap(
      spacing: DsSpace.s8,
      runSpacing: DsSpace.s8,
      children: [
        DsSkeleton.block(width: 64, height: 32),
        DsSkeleton.block(width: 64, height: 32),
        DsSkeleton.block(width: 64, height: 32),
        DsSkeleton.block(width: 64, height: 32),
        DsSkeleton.block(width: 64, height: 32),
      ],
    );
    return Padding(
      padding: EdgeInsetsDirectional.symmetric(horizontal: dense ? DsSpace.s16 : DsSpace.s20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final identity = constraints.maxWidth < kVodWatchInlineActionsFrom
              ? const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s8,
                  children: [maker, verbs],
                )
              : const Row(
                  children: [
                    maker,
                    SizedBox(width: DsSpace.s12),
                    Expanded(
                      child: Align(alignment: AlignmentDirectional.centerEnd, child: verbs),
                    ),
                  ],
                );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s12,
            children: [
              // The maker's row, then the figures' line under it — the
              // loaded block's own order.
              identity,
              const _BarSkeleton(180, 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s8,
                children: [DsSkeleton(height: 14), _BarSkeleton(260, 14)],
              ),
              const Wrap(
                spacing: DsSpace.s6,
                runSpacing: DsSpace.s6,
                children: [
                  DsSkeleton.block(width: 72, height: 26),
                  DsSkeleton.block(width: 72, height: 26),
                  DsSkeleton.block(width: 72, height: 26),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The switcher's bars where the tab names land, in the rhythm of the bar
/// they stand in for: [inset] is that bar's own horizontal inset.
final class _TabsSkeleton extends StatelessWidget {
  const _TabsSkeleton({this.inset = DsSpace.s16});

  final double inset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.only(start: inset, end: inset, top: DsSpace.s4, bottom: DsSpace.s4),
      child: const Wrap(
        spacing: DsSpace.s12,
        runSpacing: DsSpace.s8,
        children: [
          DsSkeleton(width: 48, height: 14),
          DsSkeleton(width: 48, height: 14),
          DsSkeleton(width: 72, height: 14),
          DsSkeleton(width: 72, height: 14),
        ],
      ),
    );
  }
}

/// One comment's shape: the face, the name's bar, the words' line.
final class _CommentSkeleton extends StatelessWidget {
  const _CommentSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s8,
      children: [
        DsSkeleton.circle(size: 32),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s8,
            children: [_BarSkeleton(96, 12), DsSkeleton(height: 14), _BarSkeleton(160, 12)],
          ),
        ),
      ],
    );
  }
}

/// The rail on a wide window as the shell draws it — the theme's surface, a
/// hairline of the theme's border at its start — the tabs' bar and, under it
/// in the first floor's own air, the archive's block.
final class _RailSkeleton extends StatelessWidget {
  const _RailSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: BorderDirectional(start: BorderSide(color: colors.border)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The head's own row — the face, the name's two lines and the
          // follow's pill — over the hairline the loaded head carries.
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(DsSpace.s12, 10, DsSpace.s8, 10),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                DsSkeleton.circle(size: 32),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s6,
                    children: [_BarSkeleton(140, 14), _BarSkeleton(180, 12)],
                  ),
                ),
                DsSkeleton.block(width: 72, height: 32),
              ],
            ),
          ),
          // The station's own row under the hairline: the verbs' blocks.
          Padding(
            padding: EdgeInsetsDirectional.only(start: DsSpace.s12, end: DsSpace.s12, bottom: DsSpace.s8),
            child: Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s8,
              children: [
                DsSkeleton.block(width: 64, height: 32),
                DsSkeleton.block(width: 64, height: 32),
                DsSkeleton.block(width: 64, height: 32),
                DsSkeleton.block(width: 64, height: 32),
                DsSkeleton.block(width: 64, height: 32),
              ],
            ),
          ),
          _TabsSkeleton(inset: DsSpace.s12),
          SizedBox(height: DsSpace.s12),
          // The floor the rail opens on — the comments.
          _CommentSkeleton(),
          Padding(
            padding: EdgeInsetsDirectional.only(top: DsSpace.s16),
            child: _CommentSkeleton(),
          ),
        ],
      ),
    );
  }
}
