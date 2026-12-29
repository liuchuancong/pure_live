import 'dart:async' show StreamSubscription, Timer, scheduleMicrotask, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/services.dart' show KeyDownEvent, KeyEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_device/live_device.dart'
    show PlatformScreenAwakeService, PlatformScreenOrientationService, ScreenAwakeService, ScreenOrientationService;
import 'package:live_iptv/live_iptv.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:live_sites/live_sites.dart'
    show LivePlayFormatSource, LivePlayLine, LiveStreamFormat, inferStreamFormat;
import 'package:media_core/media_core.dart';
import 'package:media_core_live/media_core_live.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/iptv/browse/iptv_browse_settings.dart' show iptvBrowseSettingsProvider;
import 'package:pure_live/modules/iptv/channel_selection/iptv_channel_selection.dart'
    show IptvChannelSelectionController, iptvChannelSelectionProvider;
import 'package:pure_live/modules/iptv/library/iptv_controller.dart' show iptvChannelsProvider, iptvLibraryProvider;
import 'package:pure_live/modules/iptv/now_playing/iptv_now_playing.dart'
    show IptvNowPlayingController, iptvNowPlayingProvider;
import 'package:pure_live/modules/iptv/playback/iptv_shortcuts.dart'
    show iptvDigitKeys, iptvShortcutsHelpActivators, showIptvShortcuts;
import 'package:pure_live/modules/iptv/recent/iptv_recent.dart' show iptvRecentProvider;
import 'package:pure_live/modules/iptv/reminders/iptv_reminders.dart' show IptvReminder, iptvRemindersProvider;
import 'package:pure_live/modules/iptv/user_agent/iptv_user_agent.dart'
    show iptvHeadersWithUserAgent, iptvUserAgentProvider;
import 'package:pure_live/modules/iptv/views/iptv_guide_panel.dart'
    show IptvGuidePanel, catchupUrlOf, iptvClockLabel, showIptvGuide;
import 'package:pure_live/modules/iptv/views/iptv_panels.dart' show IptvChannelLogo;
import 'package:pure_live/modules/iptv/views/iptv_zapper.dart' show IptvZapper;
import 'package:pure_live/modules/live/recorder/recorder.dart';
import 'package:pure_live/modules/live/room/page/shortcuts/room_shortcuts.dart' show NotWhileEditingActivator;
import 'package:pure_live/modules/live/room/player/sleep_timer/sleep_timer.dart'
    show SleepTimerController, sleepTimerProvider;
import 'package:pure_live/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'iptv_play_page.g.dart';

/// One IPTV channel on media_core's own player: the playlist entry's URL
/// and headers, the alternatives as the line menu, the guide's current
/// programme under the channel's name — no live-room machinery involved.
/// What a caller hands the player route: the channel it holds, the past
/// programme to start on when the caller is the guide's replay row, and
/// where that replay should pick up when the caller is the floating
/// window's own reopen.
typedef IptvPlayLaunch = ({IptvChannel channel, EpgProgramme? catchupProgramme, Duration? startAt});

/// A one-shot nudge for the inline pane to take its picture back from the
/// floating mini window: the pane keeps its own engine (paused and silenced
/// by the handoff), so returning resumes where it stands instead of opening
/// the stream again from zero.
@Riverpod(keepAlive: true)
final class IptvPaneResume extends _$IptvPaneResume {
  @override
  int build() => 0;

  void ping() => state++;
}

/// The picture's shape as the bar's menu cycles it — the reference's 画面比例
/// chip: the stream's own shape, a fixed 16:9 or 4:3 frame, or a picture
/// stretched or cropped to fill the window.
enum IptvAspectMode {
  /// The stream's own aspect, letterboxed by the playback fit setting.
  automatic,

  /// A 16:9 frame whatever the stream says.
  ratio16x9,

  /// A 4:3 frame.
  ratio4x3,

  /// Stretched to the window.
  fill,

  /// Cropped to the window.
  zoom,
}

/// The menu's name for one aspect mode.
String iptvAspectLabel(Translations t, IptvAspectMode mode) => switch (mode) {
  IptvAspectMode.automatic => t.iptv.aspectAuto,
  IptvAspectMode.ratio16x9 => t.iptv.aspect16x9,
  IptvAspectMode.ratio4x3 => t.iptv.aspect4x3,
  IptvAspectMode.fill => t.iptv.aspectFill,
  IptvAspectMode.zoom => t.iptv.aspectZoom,
};

/// The number keys a remote or a keyboard may send: the top row and the
/// numeric keypad, both bound to the same digit.
/// The auto-reconnect ladder after the controller has given up: the
/// reference retries a channel that was on air eight more times, waiting
/// 1s then backing off to a half-minute tail, and forgets the count once
/// the channel held twenty steady seconds.
const int _kReconnectMaxAttempts = 8;
const Duration _kReconnectStableWindow = Duration(seconds: 20);

final class IptvPlayPage extends ConsumerStatefulWidget {
  /// Plays [channelId]; [channel] is the card's own object when it opened
  /// the page (a deep link resolves it from the library instead), and
  /// [catchupProgramme] starts the player on that past programme instead of
  /// the live stream — the programme guide's replay action names it.
  const IptvPlayPage({
    required this.channelId,
    this.channel,
    this.catchupProgramme,
    this.startAt,
    this.autoPlay = true,
    this.embedded = false,
    this.onEmbeddedLeave,
    super.key,
  });

  /// The library channel id.
  final String channelId;

  /// The channel, when the caller already held it.
  final IptvChannel? channel;

  /// The programme to replay on open, or null for the live stream.
  final EpgProgramme? catchupProgramme;

  /// Where a floating-window reopen left the replay: the page dials the
  /// programme again — a new engine cannot inherit the window's — and seeks
  /// here once its own binds, so the viewer lands on the moment they were
  /// watching rather than at the programme's start.
  final Duration? startAt;

  /// Whether mounting this pane is itself a request to start playback.
  final bool autoPlay;

  /// Lives inside the module's three-pane browser: the page head folds away
  /// (the channel list beside it names the channel and carries the heart),
  /// the escape key does not leave the page, and a channel handed back by
  /// the list switches the picture in place instead of replacing the route.
  final bool embedded;

  /// Returns the keyboard to the browser after the embedded pane's back path.
  final VoidCallback? onEmbeddedLeave;

  /// The aspect last picked from the bar's menu.
  ///
  /// A route rebuild (a deep link, a guide replay, a floating window's
  /// reopen) drops this page's state, and the reference keeps the picture
  /// as the viewer set it while the channel changes; the choice outlives
  /// one channel, not the app.
  static IptvAspectMode lastAspect = IptvAspectMode.automatic;

  @override
  ConsumerState<IptvPlayPage> createState() => _IptvPlayPageState();
}

final class _IptvPlayPageState extends ConsumerState<IptvPlayPage> with RouteAware, WidgetsBindingObserver {
  LivePlaybackController? _playback;

  /// True from the first line of dispose() on. The framework marks the
  /// element defunct before dispose runs while `mounted` still answers
  /// true until dispose returns, so `mounted` alone misses the teardown
  /// window in which this page's own kernel teardown flushes the last
  /// playback events back into these handlers.
  bool _disposed = false;

  /// True while the element has left the tree but has not been disposed yet.
  /// `mounted` keeps answering true through that window, and the mouse
  /// tracker still walks the regions the page owned — a hover there must not
  /// look up providers through a deactivated element.
  bool _deactivated = false;
  int _playRequestEpoch = 0;
  StreamSubscription<PlayerHandle>? _handles;
  StreamSubscription<PlayerCoreState>? _states;
  StreamSubscription<PlayerFailure>? _failures;
  StreamSubscription<GeometryState>? _geometry;
  PlayerHandle? _handle;
  PlayerCoreState _playbackState = PlayerCoreState.idle;

  /// The replay's one-second clock: a seek layer that reads the handle's own
  /// position needs a tick to redraw on, and no stream exists to subscribe.
  Timer? _seekTicker;

  /// The panel the bar holds open (`line`, `aspect`), one at a time.
  String? _openPanel;

  /// The bar's own box, and the boxes its three pickers hang from.
  final GlobalKey _barAnchor = GlobalKey(debugLabel: 'iptv-bar');
  final GlobalKey _lineAnchor = GlobalKey(debugLabel: 'iptv-line');
  final GlobalKey _aspectAnchor = GlobalKey(debugLabel: 'iptv-aspect');

  IptvChannel? _channel;
  String? _error;

  /// Captured while the page is alive; `ref` is refused by the time
  /// dispose runs.
  late final RoomPresentationController _presentationNotifier;
  late final AudioArbiterController _audioNotifier;

  /// The browser's channel selection, captured while the page is alive: the
  /// mini window's reopen runs after dispose, where `ref` is gone.
  late final IptvChannelSelectionController _selectionNotifier;

  /// The shell's module and destination, captured the same way: the compact
  /// window's way back lands on the channel page, wherever the viewer went
  /// while it floated.
  late final SelectedModuleController _moduleNotifier;
  late final SelectedNavItemController _navNotifier;

  /// The mini window's resume signal, captured for its post-dispose reopen.
  late final IptvPaneResume _paneResume;

  /// The sleep timer this page owns while it stands: its fire stops this
  /// channel, and leaving disarms it.
  late final SleepTimerController _sleepTimerNotifier;

  /// The presentation mode, followed through a manual listener for the same
  /// reason: the leaving page reads its own field, not `ref`.
  PresentationMode _presentationMode = PresentationMode.normal;

  /// The picture's aspect as the engine last reported it: the fullscreen
  /// orientation policy and the compact window's shape read it.
  double _aspectRatio = 0;

  /// The phone's orientation lock (inert on a desktop).
  final ScreenOrientationService _screenOrientation = const PlatformScreenOrientationService();

  /// The player's identity across the page's layout branches: the compact
  /// window draws only the picture, and a keyed reparent keeps the surface
  /// (and the engine's view) instead of tearing it down for the move.
  final GlobalKey _playerKey = GlobalKey(debugLabel: 'iptv-player');

  /// The page's own mute and volume, the app-wide mute that overrides the
  /// former, and the platform default the page starts on.
  bool _muted = false;
  bool _globalMute = false;

  /// The small-window switch, followed through a manual listener: the
  /// leaving page reads its own field, not `ref`.
  bool _floatWindowOn = false;

  /// Whether a channel switch is in flight. The switch may replace the route
  /// (and this page's element) before the new picture opens; an auto-float
  /// at that dispose put a mini window over a page the viewer never left —
  /// only a real leave may hand the picture to the small window.
  bool _switching = false;

  /// Whether this window is the app's primary — the mini window belongs to
  /// it alone. Read once; a window's primality never changes.
  bool _primaryWindow = true;

  /// The engine backend the viewer chose; dispose reads its own field.
  String _kernelBackendId = '';
  double _volume = 1;

  /// The volume a drag on the picture or a wheel is setting right now; null
  /// while no gesture shows it. The chip fades on its own, as the room's does.
  double? _volumeHud;
  Timer? _volumeHudTimer;
  double _dragVolume = 1;

  /// Sound only: the channel keeps playing and the picture is put away — a
  /// radio-shaped way to listen to a station while the desk work continues.
  bool _audioOnly = false;

  /// The Android background-playback gate and the channel it paused.
  BackgroundPlaybackGate? _backgroundGate;
  String? _backgroundPausedChannel;

  RouteObserver<ModalRoute<void>>? _routeObserver;
  ModalRoute<void>? _route;
  bool _routeCovered = false;
  int _routeCoverDepth = 0;

  /// The programme being replayed, null while the live stream plays.
  EpgProgramme? _catchup;

  /// [IptvPlayPage.startAt] waiting for the replay's own engine: consumed
  /// on the first handle bind, so the reopen lands where the window left.
  Duration? _resumeAt;

  /// The digits typed for a channel number, and the timer that commits them
  /// after the reference's two seconds without another key.
  String _digits = '';
  Timer? _digitTimer;

  /// The picture's shape as the bar's menu last set it.
  late IptvAspectMode _aspect = IptvPlayPage.lastAspect;

  /// Whether the channel panel (groups, channels, guide) covers the picture.
  bool _zapperOpen = false;

  /// User override for the docked right-side EPG sidebar on desktop/tablet.
  /// Null uses the smart default (open on wide standalone, collapsed when
  /// embedded beside the channel browser).
  bool? _guideSidebarOpen;

  /// User override for the phone's under-stage guide board. Null keeps the
  /// board open — it is the phone layout's only guide, unlike the desktop
  /// sidebar whose smart default depends on how the page is hosted.
  bool? _stackedGuideOpen;

  /// Whether the picture is locked against adjustment (the reference's
  /// LockButton): locked, the bars and the capsule are gone and the picture
  /// answers nothing but its own unlock — the room's rule, on the channel
  /// player too.
  bool _locked = false;

  /// The channel's favourite flag as this page last saw it: the library owns
  /// the fact, and this page's own channel snapshot does not refresh.
  bool _favourite = false;

  /// The module's on-air mark: the channel list beside the pane reads it to
  /// draw its tally. Captured while alive — dispose cannot read `ref`.
  late final IptvNowPlayingController _nowPlaying;

  /// The channel whose stream last reached playing, so a failed switch cannot
  /// leave another channel's mark behind when this page closes.
  String? _onAirChannel;

  /// Takes the keyboard back when the channel panel closes.
  final FocusNode _pageFocus = FocusNode(debugLabel: 'iptv-play');

  /// The module's reminders, followed while this page is on screen so one
  /// that comes due switches the picture to its channel.
  StreamSubscription<IptvReminder>? _reminders;

  /// The addresses behind the current play: the playlist's own first, then
  /// its alternatives (or the single catch-up address).
  List<String> _urls = const [];
  int _lineIndex = 0;

  /// Whether this channel was ever on air: the auto-reconnect only revives
  /// a stream that played — a channel that never opened has a dead address,
  /// and riding out the ladder's eight rounds only delays the error.
  bool _hadPlayed = false;

  /// Watchdog for live IPTV streams stuck buffering on a half-open TCP socket.
  Timer? _stallTimer;

  /// Whether the "channel missing" error on screen came from a deep link
  /// that outran the library's load (the library's first value retries the
  /// open), rather than from a channel that truly is not there.
  bool _missingChannel = false;

  /// The zap order, cached against the library instance and the reversal it
  /// was sorted with: the build runs on every pointer wake and every typed
  /// digit, and sorting the whole library for each of those is work the
  /// "can I step at all" answer never needed. The library mutates in place —
  /// an import, a re-download or a renumber all land on the same instance —
  /// so instance identity alone would keep a stale order forever; the
  /// library's own changes stream drops the cache, and the next ask re-sorts.
  IptvLibrary? _zapLibrary;
  bool? _zapReverse;
  IptvZapSequence? _zapOrder;
  StreamSubscription<void>? _zapChanges;
  IptvLibrary? _zapChangesLibrary;

  IptvZapSequence _zapSequenceOf(IptvLibrary library, bool reverse) {
    if (!identical(_zapChangesLibrary, library)) {
      unawaited(_zapChanges?.cancel() ?? Future<void>.value());
      _zapChangesLibrary = library;
      _zapChanges = library.changes.listen(
        (_) => _zapOrder = null,
        onError: (Object _) {
          // A changes stream that dies leaves the zap order on its last sort;
          // the next page rebuild re-binds and re-arms (the zapper's rule).
        },
      );
    }
    if (!identical(_zapLibrary, library) || _zapReverse != reverse || _zapOrder == null) {
      _zapOrder = library.zapSequence(reverse: reverse);
      _zapLibrary = library;
      _zapReverse = reverse;
    }
    return _zapOrder ?? IptvZapSequence(channels: const []);
  }

  /// The auto-reconnect state: how many times in a row the controller has
  /// given up on this channel, the timer holding the next attempt, and the
  /// steady-playback window that clears the count.
  int _reconnectAttempts = 0;
  Timer? _reconnectTimer;
  Timer? _reconnectStableTimer;

  /// The pointer-idle rule: the cursor and the control bar leave the
  /// picture after a rest and any move brings them back.
  bool _cursorHidden = false;
  bool _barVisible = true;
  Timer? _cursorTimer;

  /// Keeps the on-air slot's clock moving while the page stays open.
  Timer? _tick;

  /// The display stays awake while the channel plays.
  final ScreenAwakeService _screenAwake = const PlatformScreenAwakeService();
  bool _screenHeld = false;

  @override
  void initState() {
    super.initState();
    // Riverpod refuses `ref` once the element is defunct, and dispose() runs
    // exactly there: the leaving page exits its presentation mode through a
    // notifier captured while it was alive.
    _presentationNotifier = ref.read(roomPresentationProvider.notifier);
    _audioNotifier = ref.read(audioArbiterProvider.notifier);
    _selectionNotifier = ref.read(iptvChannelSelectionProvider.notifier);
    _moduleNotifier = ref.read(selectedModuleProvider.notifier);
    _navNotifier = ref.read(selectedNavItemProvider.notifier);
    _paneResume = ref.read(iptvPaneResumeProvider.notifier);
    ref.listenManual(iptvPaneResumeProvider, (_, _) => unawaited(_resumeFromMiniWindow()));
    ref.listenManual(roomPresentationProvider, (_, next) => _presentationMode = next, fireImmediately: true);
    // The sleep timer must stop this channel, not some global notion of one.
    _sleepTimerNotifier = ref.read(sleepTimerProvider.notifier);
    // A timer armed with no player alive (the settings' ASMR dialog) dies
    // here: this page owns the fire now and inherits no leftover.
    scheduleMicrotask(() => _sleepTimerNotifier.start(null));
    _sleepTimerNotifier.setOnFire(_onSleepFire);
    WidgetsBinding.instance.addObserver(this);
    _globalMute = ref.read(playbackSettingsProvider).globalMute;
    _floatWindowOn = ref.read(playbackSettingsProvider).floatWindow;
    ref.listenManual(playbackSettingsProvider, (_, next) => _floatWindowOn = next.floatWindow);
    _primaryWindow = ref.read(isPrimaryWindowProvider);
    _kernelBackendId = ref.read(playerKernelBackendProvider).id;
    _volume = ref.read(modulePlaybackSettingsProvider(PlayerModule.iptv)).volume;
    _backgroundGate = BackgroundPlaybackGate(
      backgroundEnabled: () => ref.read(playbackSettingsProvider).backgroundPlay,
      shouldPause: () {
        final presentation = ref.read(roomPresentationProvider);
        return _playbackState.playing &&
            presentation != PresentationMode.pip &&
            presentation != PresentationMode.floating;
      },
      pause: () async {
        _backgroundPausedChannel = _channel?.id;
        await _playback?.pause();
      },
      canResume: () =>
          _backgroundPausedChannel != null &&
          _playback != null &&
          !_playbackState.playing &&
          _channel?.id == _backgroundPausedChannel,
      resume: () async {
        _backgroundPausedChannel = null;
        await _playback?.resume();
      },
    );
    _nowPlaying = ref.read(iptvNowPlayingProvider.notifier);
    _channel = widget.channel ?? ref.read(iptvLibraryProvider).value?.channelById(widget.channelId);
    _favourite = _channel?.favorite ?? false;
    _reminders = ref
        .read(iptvRemindersProvider.notifier)
        .fired()
        .listen(
          _onReminder,
          onError: (Object _) {
            // A fired stream that dies would retire the on-air toasts for the
            // rest of the visit (the zap changes' rule).
          },
        );
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _revealPointer();
        if (widget.autoPlay) unawaited(_open());
      }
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
    // A page above this one does not pause the picture: the guide and the
    // settings are read *while* watching, and stopping the channel under
    // them was an unasked-for stop (the viewer's rule: nothing pauses
    // unless they press pause).
    _routeCoverDepth++;
    _routeCovered = true;
  }

  @override
  void didPopNext() {
    if (_routeCoverDepth > 0) _routeCoverDepth--;
    if (_routeCoverDepth > 0) return;
    _routeCovered = false;
    // Fully uncovered again: the player page that covered this one took the
    // fire slot down with it, and this page owns the timer's fire from here
    // (a callback registration only — no countdown rides on it).
    _sleepTimerNotifier.setOnFire(_onSleepFire);
    // A reconnect attempt scheduled while covered died at the covered gate:
    // its timer fired blind (the waiting strip stays up with no timer behind
    // it) or its failure was swallowed (no strip and no card at all — the
    // gate sits before both). Pick the ladder back up instead of leaving the
    // picture frozen on return.
    if (mounted &&
        !_disposed &&
        _reconnectTimer == null &&
        _catchup == null &&
        _hadPlayed &&
        _reconnectAttempts > 0 &&
        _reconnectAttempts < _kReconnectMaxAttempts &&
        !_playbackState.playing) {
      setState(() {});
      _scheduleLiveReconnect(immediate: true);
    }
  }

  @override
  void didUpdateWidget(IptvPlayPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The module's channel list drives the embedded pane: a newly selected
    // row is a switch, made in place — no route, no teardown of the pane.
    final next = widget.channel;
    if (next != null && next.id != oldWidget.channel?.id && next.id != _channel?.id) {
      _switchTo(next);
    } else if (widget.autoPlay && !oldWidget.autoPlay) {
      // A flipped-on autoplay means "start", not "toggle": pausing a
      // picture already playing is the opposite of what was asked.
      if (!_playbackState.playing) unawaited(_togglePlayPause());
    }
  }

  Future<void> _togglePlayPause() async {
    final playback = _playback;
    if (playback == null) {
      await _open();
      return;
    }
    if (_playbackState.isTransitioning) return;
    if (_playbackState.canPause) {
      try {
        await playback.pause();
      } on Object {
        // Same word as _retry: the engine reports its own failures through
        // onError; the verb's job is only to not throw through the gesture.
      }
      return;
    }
    if (_playbackState.canPlay) {
      try {
        await playback.resume();
      } on Object {
        // Same word as _retry (see the pause branch above).
      }
      return;
    }
    await _open();
  }

  /// The page's hold on the app's sound: opening a channel hushes a live
  /// window or the music the viewer left running. The pause verb reads the
  /// field, so a hush lands on the channel the page holds when it lands.
  void _holdSound() {
    final id = _channel?.id ?? widget.channelId;
    unawaited(_audioNotifier.claim(AudioOwner(AudioOwnerKind.iptv, id), () => Future<void>.value(_playback?.pause())));
  }

  @override
  void deactivate() {
    _deactivated = true;
    super.deactivate();
  }

  @override
  void activate() {
    _deactivated = false;
    super.activate();
  }

  @override
  void dispose() {
    // This page tears its player kernel down inside dispose(), and a
    // recovery sweep mid-flight flushes its last events right then. The
    // framework marks the element defunct BEFORE dispose() runs (mounted
    // still answers true until dispose returns), so the handlers' mounted
    // guard alone cannot stop a setState inside that flush — the disposed
    // flag below closes the window. Cancelling the subscriptions first
    // also cuts the deliveries off before the cascade starts.
    _disposed = true;
    // 返回时悬浮播放，the video pages' share of the live room's rule: a
    // playing channel leaves into the in-app mini window instead of dying,
    // and this page's engine is torn down right behind the handoff.
    if (_floatOnExitReady()) unawaited(_floatOnExit());
    if (_route != null) _routeObserver?.unsubscribe(this);
    _route = null;
    _routeCovered = false;
    _routeCoverDepth = 0;
    unawaited(_handles?.cancel() ?? Future<void>.value());
    unawaited(_states?.cancel() ?? Future<void>.value());
    unawaited(_failures?.cancel() ?? Future<void>.value());
    unawaited(_geometry?.cancel() ?? Future<void>.value());
    _handles = null;
    _states = null;
    _failures = null;
    _geometry = null;
    _audioNotifier.release(AudioOwner(AudioOwnerKind.iptv, _channel?.id ?? widget.channelId));
    // The fire slot is one callback on the app-scope timer, and a page this
    // one replaced arms its own before this late dispose runs: only take
    // the slot down when it still holds this page's word.
    if (_sleepTimerNotifier.isOnFire(_onSleepFire)) {
      _sleepTimerNotifier.setOnFire(null);
    }
    scheduleMicrotask(() => _sleepTimerNotifier.start(null));
    WidgetsBinding.instance.removeObserver(this);
    _backgroundGate?.dispose();
    _backgroundGate = null;
    _tick?.cancel();
    _digitTimer?.cancel();
    _volumeHudTimer?.cancel();
    _reconnectTimer?.cancel();
    _reconnectStableTimer?.cancel();
    _stallTimer?.cancel();
    _seekTicker?.cancel();
    _cursorTimer?.cancel();
    _pageFocus.dispose();
    unawaited(_zapChanges?.cancel() ?? Future<void>.value());
    unawaited(_reminders?.cancel() ?? Future<void>.value());
    unawaited(_screenAwake.disable().catchError((Object _) {}));
    // The route unmounts while the tree is being torn down, and riverpod
    // refuses a provider write there; the on-air mark drops after the
    // frame — and only if it still names the channel this page played: an
    // in-place switch means a newer page's mark must not be wiped by the
    // one leaving.
    final leavingChannel = _onAirChannel;
    scheduleMicrotask(() {
      if (leavingChannel != null) _nowPlaying.clearIf(leavingChannel);
    });
    final player = _handle?.id;
    if (player != null && _presentationMode != PresentationMode.normal) {
      unawaited(_presentationNotifier.exit(player));
    }
    // The session's dispose is queued behind whatever the playback is doing
    // (an open still dialling a dead address takes its whole budget); mute
    // first — it lands at once — then pause, so the channel cannot sound over
    // the page the viewer returned to while that queue drains.
    final handle = _handle;
    if (handle != null) unawaited(silencePlayer(handle));
    // The queued dispose is exactly the state where pause can refuse (the
    // comment above owns that word) — the page is going away either way.
    unawaited((_playback?.pause() ?? Future<void>.value()).catchError((Object _) {}));
    unawaited(_playback?.dispose() ?? Future<void>.value());
    super.dispose();
  }

  Future<void> _open() async {
    // A deep link that beat the library's load finds its channel here on the
    // retry: the library was behind the play, not gone.
    _channel ??= ref.read(iptvLibraryProvider).value?.channelById(widget.channelId);
    final channel = _channel;
    if (channel == null) {
      setState(() {
        _error = context.t.iptv.playerChannelMissing;
        _missingChannel = true;
      });
      return;
    }
    _favourite = channel.favorite;
    _wake();
    // The module's own 最近观看: opening a channel is what the record follows,
    // whether it plays live or from the guide's catch-up.
    unawaited(ref.read(iptvRecentProvider.notifier).record(channel.id));
    // The programme guide can hand the player a past programme; its replay
    // address comes from the playlist's own catch-up attributes. The
    // hand-off names one programme on one channel — spent once the viewer
    // steps to another.
    final replay = _skipInitialCatchup ? null : widget.catchupProgramme;
    if (replay != null) {
      _skipInitialCatchup = true;
      _resumeAt = widget.startAt;
      await _playCatchup(replay);
      return;
    }
    final urls = <String>{
      if (channel.entry.url.trim().isNotEmpty) channel.entry.url.trim(),
      for (final alternative in channel.entry.alternatives)
        if (alternative.trim().isNotEmpty) alternative.trim(),
    }.toList();
    if (urls.isEmpty) {
      final handle = _handle;
      _playRequestEpoch++;
      _cancelReconnect();
      _reconnectStableTimer?.cancel();
      _reconnectAttempts = 0;
      _hadPlayed = false;
      if (handle != null) unawaited(silencePlayer(handle));
      // The silenced handle's paused event is filtered out by the request
      // epoch bumped above, so the state must be let go here — a stale
      // playing would keep the screen-keep-on alive over an error card.
      setState(() {
        _urls = const [];
        _lineIndex = 0;
        _handle = null;
        _playbackState = PlayerCoreState.idle;
        _error = context.t.iptv.playerNoStream;
      });
      return;
    }
    setState(() {
      _catchup = null;
      _error = null;
      // A fresh dial puts an open picker away: the panel belongs to the
      // channel it was opened on, and a zap that re-aims the picture must
      // not leave the next channel's lines hanging over it unasked.
      _openPanel = null;
    });
    await _play(urls, channel);
  }

  /// Replays [programme] from the provider's catch-up URL; a channel whose
  /// playlist cannot build one says why instead of opening the live stream
  /// under the programme's name.
  Future<void> _playCatchup(EpgProgramme programme) async {
    final channel = _channel;
    if (channel == null) return;
    final url = catchupUrlOf(channel, programme);
    if (url == null) {
      if (mounted) showDsToast(context: context, title: context.t.iptv.catchupFailed, status: DsStatus.danger);
      // The open this replay belongs to may have nothing on screen yet — a
      // fresh entry, or a floating-window reopen whose programme has since
      // slid out of the catch-up window. A toast alone would leave that
      // page on the spinner forever, so with no picture committed the open
      // falls back to the live stream; the flag keeps it from re-entering
      // the replay branch.
      if (_handle == null && mounted && !_disposed) {
        _skipInitialCatchup = true;
        unawaited(_open());
      }
      return;
    }
    setState(() {
      _catchup = programme;
      _error = null;
    });
    await _play([url], channel);
  }

  Future<void> _play(List<String> urls, IptvChannel channel) async {
    final requestEpoch = ++_playRequestEpoch;
    bool isCurrent() => mounted && !_disposed && requestEpoch == _playRequestEpoch;
    if (mounted) {
      setState(() {
        _urls = List.of(urls);
        _lineIndex = 0;
      });
    }
    // The playlist line's own User-Agent wins; otherwise the viewer's custom
    // one is sent, matching what the importer uses for downloads.
    final playbackHeaders = iptvHeadersWithUserAgent(channel.entry.headers.asMap(), ref.read(iptvUserAgentProvider));
    final headers = playbackHeaders.isEmpty ? null : SourceHeaders(playbackHeaders);
    final replay = _catchup;
    final idPrefix = replay == null
        ? 'iptv:${channel.id}'
        : 'iptv:${channel.id}:catchup:${replay.start.millisecondsSinceEpoch}';
    final sources = [
      for (final (index, url) in urls.indexed)
        PlayerSource.of(
          id: SourceId('$idPrefix:$index'),
          uri: Uri.parse(url),
          type: replay == null ? SourceType.live : SourceType.remote,
          protocol: SourceProtocol.fromScheme(Uri.parse(url).scheme),
          format: SourceFormat.fromUri(Uri.parse(url)),
          headers: headers,
          title: replay?.title ?? channel.entry.name,
        ),
    ];
    final playback = _playback ?? LivePlaybackController(ref.read(playerKernelProvider));
    _playback = playback;
    // A fresh play (a channel switch, a line pick, back to live) supersedes
    // whatever reconnect was waiting; the failure count restarts with it,
    // and the new stream must prove itself again before the ladder revives
    // it — an embedded switch to a dead address fails fast, not twenty
    // seconds of silent retries late.
    _cancelReconnect();
    _reconnectStableTimer?.cancel();
    _reconnectAttempts = 0;
    _hadPlayed = false;
    unawaited(_states?.cancel() ?? Future<void>.value());
    unawaited(_handles?.cancel() ?? Future<void>.value());
    unawaited(_failures?.cancel() ?? Future<void>.value());
    _states = playback.onStateChanged.listen(
      (state) {
        if (isCurrent()) _onPlaybackState(state);
      },
      onError: (Object _) {
        // A state stream that dies would freeze the transport word for the
        // rest of the channel (the zap changes' rule); the next _play rebinds.
      },
    );
    _handles = playback.onHandleChanged.listen(
      (handle) {
        // A teardown announcement binds nothing: the handle it names is
        // already gone. The audio and engine options below read the stored
        // settings off `ref`; an event in flight past dispose or a newer play
        // request must not reach them either.
        if (!isCurrent() || handle.disposed) return;
        // A playing mini window belongs to the channel the viewer just left;
        // a new one here supersedes it (its close path checkpoints the old).
        FloatingVideoWindow.dismiss();
        setState(() {
          _handle = handle;
          _aspectRatio = 0;
        });
        _switching = false;
        _holdSound();
        unawaited(_applyAudio(handle));
        unawaited(_applyEngineOptions(handle));
        _bindGeometry(handle);
        // A floating-window reopen landed here: the fresh engine takes the
        // moment the window had, so the replay continues instead of
        // starting over.
        if (_resumeAt case final at?) {
          _resumeAt = null;
          if (at > Duration.zero) unawaited(handle.seek(at));
        }
      },
      onError: (Object _) {
        // A handle stream that dies would strand the page on its last staged
        // word for the rest of the channel (the zap changes' rule); the next
        // _play rebinds.
      },
    );
    _failures = playback.onError.listen(
      (failure) {
        if (isCurrent()) _onPlaybackFailure(failure);
      },
      onError: (Object _) {
        // A failure stream that dies would retire the channel's failure voice
        // for the rest of the visit (the zap changes' rule); the next _play
        // rebinds.
      },
    );
    final request = LiveSourceRequest(
      sources: sources,
      title: replay?.title ?? channel.entry.name,
      allowEngineFallback: true,
      engineOptions: _storedEngineOptions(),
    );
    try {
      await playback.play(request, preferredBackend: ref.read(playerKernelBackendProvider).id);
    } on Object catch (failure) {
      if (!isCurrent()) return;
      // The engine's failure events usually land first through onError; a
      // throw here is the open refusing outright — the page says so instead
      // of leaving the word to the zone. One refusal has a shape worth a
      // second ask: the release pool still draining the engine a fast
      // switch let go, the kernel refusing a fourth engine while two hang
      // unfinished. A beat later the same sources go out once more.
      if ('$failure'.contains('engine_release_pending')) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        if (!isCurrent()) return;
        try {
          await playback.play(request, preferredBackend: ref.read(playerKernelBackendProvider).id);
          return;
        } on Object catch (retryFailure) {
          if (isCurrent()) {
            appLog.forCategory('player').warning('iptv open retry threw', fields: {'error': '$retryFailure'});
            setState(() => _error = context.t.iptv.playerOpenFailedDetail);
          }
          return;
        }
      }
      appLog.forCategory('player').warning('iptv open threw', fields: {'error': '$failure'});
      setState(() => _error = context.t.iptv.playerOpenFailedDetail);
    }
  }

  Future<void> _retry() async {
    final playback = _playback;
    if (playback == null) {
      await _open();
      return;
    }
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _reconnectStableTimer?.cancel();
    _reconnectAttempts = 0;
    setState(() => _error = null);
    try {
      await playback.retry();
    } on Object {
      // The engine reports its own failures through onError; the button's
      // job is only to not throw through the gesture.
    }
  }

  /// The state stream's page-side half: a channel that reached playing has
  /// proven its address, a pause is the viewer taking over, and an error the
  /// engine recovered from leaves by itself.
  void _onPlaybackState(PlayerCoreState state) {
    if (!mounted || _disposed) return;
    final wasPlaying = _playbackState.playing;
    setState(() => _playbackState = state);
    if (state.playing && !wasPlaying) _onPlaying();
    if (!state.playing && (_cursorHidden || !_barVisible)) _revealPointer();
    if (state.paused) {
      _cancelReconnect();
      _cancelStallWatchdog();
    } else if (_catchup == null && _hadPlayed && !_routeCovered) {
      // Many IPTV HLS/TS/FLV relays drop TCP cleanly or end a sliding window,
      // surfacing as `completed` (EOF) rather than a fatal error. Revive live
      // streams automatically instead of freezing permanently.
      if (state.completed) {
        _cancelStallWatchdog();
        _scheduleLiveReconnect(immediate: true);
      } else if (state.buffering) {
        _armStallWatchdog();
      } else if (state.playing) {
        _cancelStallWatchdog();
      }
    }
    _syncSeekTicker();
  }

  /// The replay's seek layer reads the handle once a second while it and the
  /// bar both stand, or while the channel board below the picture shows the
  /// replay's progress. A hidden fullscreen has neither and lets the clock rest.
  void _syncSeekTicker() {
    final boardClock =
        _presentationMode == PresentationMode.normal &&
        ref.read(platformRuntimeProvider).environment.runtime.formFactor != FormFactor.tv;
    final needsClock = _catchup != null && _playbackState.playing && (_barVisible || boardClock);
    if (needsClock && _seekTicker == null) {
      _seekTicker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!needsClock && _seekTicker != null) {
      _seekTicker?.cancel();
      _seekTicker = null;
    }
  }

  /// The channel is on air again: forget the pending attempt and start the
  /// steady window that clears the failure count — one clean twenty seconds
  /// and the next drop counts as a fresh trouble, not a fifth round.
  void _onPlaying() {
    if (!mounted || _disposed) return;
    _hadPlayed = true;
    final channel = _channel;
    if (channel != null) {
      _onAirChannel = channel.id;
      // Only a stream that actually reached playing moves the host's selected
      // channel. A rejected zap leaves the list on the channel still on air.
      _nowPlaying.set(channel.id);
    }
    _cancelReconnect();
    if (_error != null) setState(() => _error = null);
    _reconnectStableTimer?.cancel();
    _reconnectStableTimer = Timer(_kReconnectStableWindow, () => _reconnectAttempts = 0);
  }

  void _cancelReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _cancelStallWatchdog();
  }

  void _cancelStallWatchdog() {
    _stallTimer?.cancel();
    _stallTimer = null;
  }

  void _armStallWatchdog() {
    if (_stallTimer != null || _catchup != null || !_hadPlayed) return;
    _stallTimer = Timer(const Duration(seconds: 18), () {
      _stallTimer = null;
      if (!mounted || _disposed || _catchup != null || !_playbackState.buffering) return;
      _scheduleLiveReconnect(immediate: true);
    });
  }

  void _scheduleLiveReconnect({bool immediate = false}) {
    if (!mounted || _disposed || !_hadPlayed || _reconnectAttempts >= _kReconnectMaxAttempts) return;
    // A failure is a spent round wherever it arrives: counting it before the
    // covered check is what lets the return trip's pickup gate (attempts
    // > 0, no timer behind them) restart the ladder. Below this line the
    // covered swallow would leave attempts at zero — a stream that died
    // under a covering page froze with no card, no countdown and no pickup.
    _reconnectAttempts += 1;
    // Another page holds the route: its pause was the point, and a retry
    // here would dial a channel nobody is watching, only to be paused
    // again the moment it connects.
    if (_routeCovered) return;
    final attempt = _reconnectAttempts;
    const steps = [1, 2, 4, 8, 15, 30, 30, 30];
    final delay = immediate
        ? const Duration(milliseconds: 600)
        : Duration(seconds: steps[(attempt - 1).clamp(0, steps.length - 1)]);
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () {
      _reconnectTimer = null;
      if (!mounted || _disposed || _routeCovered) return;
      setState(() => _error = null);
      if (!immediate && (_playbackState.playing || _playbackState.buffering || _playbackState.opening)) return;
      if (_playbackState.playing) return;
      // The engine reports its own failures through onError; a refusal here
      // must not land in the zone and strand the ladder's word (_retry's
      // rule — the sleep timer's fire is the same shape).
      unawaited((_playback?.retry() ?? Future<void>.value()).catchError((Object _) {}));
    });
    setState(() => _error = null);
  }

  /// The controller's own ladder has run out — its sweep, its bounded retry
  /// rounds and the offline probe all failed — and the failure is final as
  /// far as it will go. The reference keeps trying a channel that was on
  /// air: eight more attempts, one second then doubling out to a
  /// half-minute tail, about two minutes in all — a live signal most often
  /// comes back long before the ladder ends. A channel that never played
  /// fails for real here; the countdown strip says which attempt waits.
  void _onPlaybackFailure(PlayerFailure failure) {
    if (!mounted || _disposed) return;
    // The kernel's failure is a diagnostics record, not a sentence — its
    // message names sources, engines and addresses in a log's vocabulary.
    // The card says the localized line; the raw record goes to the log.
    appLog
        .forCategory('player')
        .warning('iptv playback failed', fields: {'code': failure.code.name, 'message': failure.message});
    if (!_hadPlayed || _reconnectAttempts >= _kReconnectMaxAttempts) {
      setState(() => _error = context.t.iptv.playerOpenFailedDetail);
      return;
    }
    _scheduleLiveReconnect();
  }

  /// The pointer-idle rule: a rest takes the cursor and the control bar
  /// while the picture plays, any move gives both back — the reference's
  /// player, where a still hand leaves nothing between the viewer and the
  /// picture.
  /// Opens or folds the guide from the picture's top-left verb — the same
  /// three hosts the old bar toggle served: the phone's under-stage board,
  /// the docked sidebar, and the modal sheet for a pane too narrow for
  /// either.
  void _toggleGuideBoard() {
    final channel = _channel;
    if (channel == null) return;
    final verdict = _guideDockVerdict();
    if (!verdict.stacked && !verdict.sidebar) {
      unawaited(
        showIptvGuide(context, channel: channel, catchup: _catchup, onCatchup: _playCatchup, onBackToLive: _open),
      );
      return;
    }
    setState(() {
      if (verdict.stacked) {
        _stackedGuideOpen = !verdict.up;
      } else {
        _guideSidebarOpen = !verdict.up;
      }
    });
  }

  /// The guide's docked verdict at this moment: which board the width has
  /// chosen — the phone's under-stage one or the docked sidebar — and
  /// whether either stands up right now. The layout, the head capsule and
  /// the taps all read the same facts, asked at each one's own moment, so
  /// a fold can never disagree with what is on the screen.
  ({bool stacked, bool sidebar, bool up}) _guideDockVerdict() {
    final tv = ref.read(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv;
    if (tv || _presentationMode != PresentationMode.normal) {
      return (stacked: false, sidebar: false, up: false);
    }
    final width = AdaptiveLayoutScope.of(context).area.size.width;
    if (!widget.embedded && width < 680) {
      return (stacked: true, sidebar: false, up: _stackedGuideOpen ?? true);
    }
    if (width >= 720) {
      return (stacked: false, sidebar: true, up: _guideSidebarOpen ?? (!widget.embedded && width >= 1040));
    }
    return (stacked: false, sidebar: false, up: false);
  }

  /// The picture's blank tap: a docked guide takes it as its fold — the
  /// door that opened the board stays for the way back — and with nothing
  /// docked the tap wakes the chrome. The zapper keeps its own catcher
  /// under its panel; a locked picture answers neither.
  void _foldBlank() {
    if (_locked) {
      _wake();
      return;
    }
    if (_zapperOpen) {
      _closeZapper();
      return;
    }
    final verdict = _guideDockVerdict();
    if (!verdict.up) {
      _wake();
      return;
    }
    setState(() {
      if (verdict.stacked) {
        _stackedGuideOpen = false;
      } else {
        _guideSidebarOpen = false;
      }
    });
  }

  void _revealPointer() {
    // The tracker still walks the regions a leaving page owned: its exit
    // lands here after the element left the tree, and a dead state reads no
    // store — `mounted` still answers true while deactivated, so the flag
    // closes that window before the provider lookup below.
    if (!mounted || _deactivated) return;
    _cursorTimer?.cancel();
    if ((_cursorHidden || !_barVisible) && mounted) {
      setState(() {
        _cursorHidden = false;
        _barVisible = true;
      });
      // The bar came back over a replay: its clock resumes with it.
      _syncSeekTicker();
    }
    // The station's own seconds name the rest; zero is 常显 — the bar and
    // the cursor stay while the channel plays.
    final seconds = ref.read(modulePlaybackSettingsProvider(PlayerModule.iptv)).controlsAutoHideSeconds;
    if (seconds <= 0) return;
    _armBarFold(Duration(seconds: seconds));
  }

  /// Arms the bar's fold after [delay], one timer at a time.
  ///
  /// A catalogue (the line or the aspect menu) or the zapper standing over
  /// the picture holds the bar under it: the catalogues draw only while the
  /// bar is up, so folding the bar took the menu with it from under the
  /// viewer reading it. The timer re-arms while one stands — nothing in
  /// their closing wakes a new timer — and the bar folds a whole interval
  /// after the last of them goes.
  void _armBarFold(Duration delay) {
    _cursorTimer?.cancel();
    _cursorTimer = Timer(delay, () {
      if (!mounted) return;
      if (_openPanel != null || _zapperOpen) {
        _armBarFold(delay);
        return;
      }
      if (!_playbackState.playing) return;
      setState(() {
        _cursorHidden = true;
        _barVisible = false;
      });
    });
  }

  /// The desktop's window-fullscreen: the app window goes full-bleed — the
  /// channel edge to edge without the system fullscreen's device turn.
  Future<void> _toggleWindowFullscreen() async {
    final handle = _handle;
    if (handle == null) return;
    await ref.read(roomPresentationProvider.notifier).toggleWindowFullscreen(handle.id);
  }

  /// The sleep timer's end: the channel pauses where it stands, said with
  /// the room's own toast.
  void _onSleepFire() {
    // The refused pause is the engine's own event to report, not the sleep
    // timer's: the toast says the timer fired either way (_retry's rule).
    unawaited((_handle?.pause() ?? Future<void>.value()).catchError((Object _) {}));
    if (mounted) showDsToast(context: context, title: context.t.player.sleepDone);
  }

  /// The picture's double click: fullscreen in, fullscreen out — the
  /// keyboard twin already binds F.
  void _togglePictureFullscreen() {
    final handle = _handle;
    if (handle == null) return;
    final controller = ref.read(roomPresentationProvider.notifier);
    final current = ref.read(roomPresentationProvider);
    unawaited(current == PresentationMode.normal ? controller.toggleFullscreen(handle.id) : controller.exit(handle.id));
  }

  /// Moves to another address the playlist carries for this channel, without
  /// re-reading the list: the player switches source and keeps its session.
  Future<void> _selectLine(int index) async {
    if (index == _lineIndex || index < 0 || index >= _urls.length) return;
    setState(() {
      _lineIndex = index;
      _error = null;
    });
    try {
      await _playback?.switchLine(index);
    } on Object {
      // Same word as _retry: an engine that refuses the switch answers
      // through onError; the pick's job is only to not throw through the
      // gesture (the room's line switch logs its twin).
    }
  }

  /// Steps through the visible channels in zap order, wrapping at the ends;
  /// the switch happens in place, the one engine re-aimed at the next
  /// address.
  void _switchChannel(int delta) {
    final channel = _channel;
    final library = ref.read(iptvLibraryProvider).value;
    if (channel == null || library == null) return;
    // The viewer's reversal applies here too: the reference's up key walks
    // down the list when 换台反转 is on, and the step is what carries it —
    // the channels keep their display order either way. The order comes off
    // the page's own memo; a keypress re-sorts nothing.
    final order = _zapSequenceOf(library, ref.read(iptvBrowseSettingsProvider).reverseChannels);
    // A list of one has nowhere to step; the step itself answers a channel
    // outside the order by starting from its ends.
    if (order.length <= 1) return;
    final target = order.step(delta, fromId: channel.id).channel;
    if (target == null || target.id == channel.id) return;
    _openChannel(target);
  }

  /// The moment of the last switch: a burst of presses lands one switch a
  /// quarter-second, the rest dropped — each press used to tear the whole
  /// page and its engine down, and the release pool filled faster than it
  /// drained.
  DateTime? _lastSwitchAt;

  /// Whether the guide's hand-off (a catch-up programme the page was opened
  /// with) is spent — it names one programme on one channel, and a viewer
  /// who has stepped elsewhere is not replaying it.
  bool _skipInitialCatchup = false;

  /// Switches the picture to [channel] in place: the one engine is re-aimed
  /// at the next address, the way the embedded pane always did it — no route
  /// replacement, no teardown. The teardown was the switch lag: the kernel's
  /// release pool filled faster than the engines drained, and the third fast
  /// press found it refusing a fourth. The route's address follows silently,
  /// so a deep link stays true; a router that refuses the swap costs
  /// nothing, the picture being already on the channel.
  void _openChannel(IptvChannel channel) {
    if (!mounted || channel.id == _channel?.id) return;
    final now = DateTime.now();
    if (_lastSwitchAt != null && now.difference(_lastSwitchAt!) < const Duration(milliseconds: 250)) return;
    _lastSwitchAt = now;
    _switchTo(channel);
    if (!widget.embedded) {
      context.replace(RouteNames.iptvPlay.replaceFirst(':channelId', channel.id));
    }
  }

  /// Shows [channel] in this very pane: the state's channel swaps and the
  /// play re-runs on it.
  void _switchTo(IptvChannel channel) {
    if (!mounted || channel.id == _channel?.id) return;
    _switching = true;
    setState(() {
      _channel = channel;
      _skipInitialCatchup = true;
    });
    // The embedded switch answers the host's now-playing follow in the
    // selection's own words: the follow re-points the selection at whatever
    // is on air, and one still naming the old channel is what turns that
    // follow into a demotion that swaps this playing pane for the quiet
    // door about a second in (see iptv_page's listenManual).
    //
    // The write lands after the frame: a new channel arrives through
    // didUpdateWidget while the host is still updating its tree, and Riverpod
    // refuses a state write there. The demotion window is a second wide, not
    // a frame.
    if (widget.embedded) {
      final id = channel.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _disposed) return;
        ref.read(iptvChannelSelectionProvider.notifier).select(id, play: true);
      });
    }
    unawaited(_open());
  }

  /// Types one digit of a channel number; the reference swaps channels after
  /// two seconds without another key, at four digits at most.
  void _typeDigit(int digit) {
    if (_channel == null) return;
    _digits = _digits.length >= 4 ? '$digit' : '$_digits$digit';
    _digitTimer?.cancel();
    _digitTimer = Timer(const Duration(seconds: 2), () => unawaited(_commitDigits()));
    setState(() {});
  }

  /// Throws away the half-typed number — Escape's first work while the OSD
  /// stands, before the key reaches the leave verb.
  void _clearDigits() {
    _digitTimer?.cancel();
    _digitTimer = null;
    if (_digits.isEmpty) return;
    setState(() => _digits = '');
  }

  /// Looks the typed number up and switches to that channel, or says there is
  /// none — a typed number is a lookup, not a number of steps.
  Future<void> _commitDigits() async {
    _digitTimer?.cancel();
    _digitTimer = null;
    final typed = _digits;
    if (typed.isEmpty) return;
    final number = int.tryParse(typed);
    setState(() => _digits = '');
    if (number == null) return;
    final channel = _channelByNumber(number);
    if (channel == null) {
      if (mounted) {
        showDsToast(
          context: context,
          title: context.t.iptv.digitNoChannel(number: number),
          status: DsStatus.warning,
        );
      }
      return;
    }
    _openChannel(channel);
  }

  /// The channel [number] names, off the memoized plain order — the digits
  /// name a channel wherever the reversal walks, so the lookup reads the
  /// unreversed sort and a keystroke re-sorts nothing.
  IptvChannel? _channelByNumber(int number) {
    final library = ref.read(iptvLibraryProvider).value;
    if (library == null) return null;
    return _zapSequenceOf(library, false).byNumber(number);
  }

  /// The channel the typed digits name so far, for the on-screen display.
  IptvChannel? get _digitPreview {
    final number = int.tryParse(_digits);
    return number == null ? null : _channelByNumber(number);
  }

  /// Shows the bottom info strip for the app's own pace (画面与浮窗): zero
  /// is 常显, the strip stays until the next channel change puts it away.
  /// The strip's wake is the chrome's too — the room's rule: what brings one
  /// layer back brings both, so a tap or the remote's OK never leaves a
  /// viewer on a picture with no way to reach the bars over it.
  void _wake() => _revealPointer();

  /// Locks or unlocks the picture: an open panel is a control the lock puts
  /// away first, and locked the bars stand down until the unlock pill says
  /// otherwise.
  void _toggleLock() {
    if (!_locked && _openPanel != null) setState(() => _openPanel = null);
    setState(() => _locked = !_locked);
    if (_locked) return;
    _wake();
  }

  /// The remote's OK key raises the info strip, the tap path's keyboard twin;
  /// a focused control keeps the key for its own activation.
  KeyEventResult _onPageKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (FocusManager.instance.primaryFocus != node) return KeyEventResult.ignored;
    if (event.logicalKey != LogicalKeyboardKey.select && event.logicalKey != LogicalKeyboardKey.enter) {
      return KeyEventResult.ignored;
    }
    _wake();
    return KeyEventResult.handled;
  }

  void _openZapper() {
    if (_channel == null) return;
    setState(() => _zapperOpen = true);
  }

  void _closeZapper() {
    if (!_zapperOpen) return;
    setState(() => _zapperOpen = false);
    // The panel's focus node dies with it; the page takes the keys back.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _pageFocus.requestFocus();
    });
  }

  /// The zapper as a layer standing on [foot] pixels of chrome: over a stage
  /// the panel's bottom edge sits on the transport's own top edge; over the
  /// stacked phone page it runs to the page's floor, its transport being up
  /// on the picture's own edge with no row below it to keep clear of. The
  /// blank around the panel folds it: a catcher spans the same band — it
  /// stops at the foot line, so the transport's buttons stay alive — and
  /// sits under the panel, whose own surface answers first.
  Widget _zapperOverlay(BuildContext context, IptvChannel channel, {required double foot}) {
    return Stack(
      fit: StackFit.expand,
      children: [
        PositionedDirectional(
          start: 0,
          top: 0,
          end: 0,
          bottom: foot,
          child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _closeZapper, child: const SizedBox.expand()),
        ),
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: foot,
          child: LayoutBuilder(
            builder: (context, stage) {
              final width = math.min<double>(720, stage.maxWidth * .92);
              return Padding(
                padding: const EdgeInsets.all(DsSpace.s8),
                child: SizedBox(
                  width: width - DsSpace.s8 * 2,
                  child: IptvZapper(
                    channel: channel,
                    onPlayChannel: (next) {
                      _closeZapper();
                      if (next.id == _channel?.id) {
                        // The same channel: a replay goes back to the live
                        // stream, live stays live.
                        if (_catchup != null) unawaited(_open());
                        return;
                      }
                      _openChannel(next);
                    },
                    onCatchup: (next, programme) async {
                      _closeZapper();
                      await _replayOn(next, programme);
                    },
                    onClose: () => unawaited(_leave()),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// One way out for the header, the system and Escape. The zapper, a
  /// docked guide board and a presentation this page owns are layers above
  /// the route: each back press closes one. An embedded pane never pops its
  /// host, and hands the list its focus once the final layer is gone.
  Future<void> _leave() async {
    if (!mounted) return;
    if (_zapperOpen) {
      _closeZapper();
      return;
    }
    // A docked guide board folds before the route leaves: the back key
    // takes one layer at a time, the same order the blank tap reads.
    final verdict = _guideDockVerdict();
    if (verdict.up) {
      setState(() {
        if (verdict.stacked) {
          _stackedGuideOpen = false;
        } else {
          _guideSidebarOpen = false;
        }
      });
      return;
    }
    final handle = _handle;
    if (_presentationMode != PresentationMode.normal && handle != null) {
      final leavingPip = _presentationMode == PresentationMode.pip;
      try {
        if (leavingPip) {
          // The compact window remembers the mode it was entered from:
          // leaving it restores that mode — a picture-in-picture opened over
          // fullscreen returns to fullscreen, one opened over the inline
          // page returns to the inline page. `exit` would always land on the
          // inline mode and lose the fullscreen the viewer came from.
          await _presentationNotifier.togglePip(handle.id);
        } else {
          await _presentationNotifier.exit(handle.id);
        }
      } on Object {
        // A refused presentation exit must not fall through and pop the route
        // out from under the fullscreen or compact window that is still shown.
        return;
      }
      if (!mounted) return;
      if (leavingPip && widget.embedded && _presentationMode == PresentationMode.normal) {
        // The compact window's way back is the channel page it was opened
        // from — the module's own 直播 page, playing in its pane — even when
        // the viewer moved to another destination while it floated.
        final channel = _channel;
        if (channel != null) {
          _moduleNotifier.select(AppModule.iptv);
          _navNotifier.select(NavigationItem.channels);
          _selectionNotifier.select(channel.id, play: true);
        }
        rootNavigatorKey.currentState?.popUntil((route) => route.isFirst);
        return;
      }
      // Restored to a fullscreen: the page stays in that mode, nothing to
      // focus or hand back to the browser.
      if (_presentationMode != PresentationMode.normal) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.embedded) {
          widget.onEmbeddedLeave?.call();
        } else {
          _pageFocus.requestFocus();
        }
      });
      return;
    }
    if (widget.embedded) {
      widget.onEmbeddedLeave?.call();
      return;
    }
    if (context.canPop()) context.pop();
  }

  /// A reminder came due: when it names another channel, the picture follows
  /// it the way the reference's 预约 does. The toast is the controller's.
  void _onReminder(IptvReminder reminder) {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (_channel?.id == reminder.channelId) return;
    final channel = ref.read(iptvLibraryProvider).value?.channelById(reminder.channelId);
    if (channel == null) return;
    _closeZapper();
    _openChannel(channel);
  }

  /// Replays [programme] on [channel]: on this page's own channel the player
  /// switches source, on another one the replay starts here in place and the
  /// route's address is re-pointed without the props — the play route's
  /// stable key hands a replaced route's props to didUpdateWidget, whose
  /// switch spends the catch-up (see _switchTo) and would open the new
  /// channel live under the programme's name.
  Future<void> _replayOn(IptvChannel channel, EpgProgramme programme) async {
    if (channel.id == _channel?.id) {
      await _playCatchup(programme);
      return;
    }
    // The catch-up address is decided before the identity moves: a
    // programme that just slid out of the replay window must not leave
    // the header naming a channel whose picture never came. Both branches
    // below say so instead of silently falling back to the live stream.
    final catchupReady = catchupUrlOf(channel, programme) != null;
    if (!mounted) return;
    if (!catchupReady) {
      showDsToast(context: context, title: context.t.iptv.catchupFailed, status: DsStatus.danger);
      return;
    }
    setState(() => _channel = channel);
    _favourite = channel.favorite;
    _wake();
    unawaited(ref.read(iptvRecentProvider.notifier).record(channel.id));
    if (widget.embedded) {
      // The embedded pane switches in place (see _switchTo): the host page
      // stays, and the named channel opens on its replay right here — a
      // route replacement would throw the browser away. The selection sync
      // rides along for the same reason: an on-air channel the selection
      // does not name is a demotion waiting for the now-playing follow.
      ref.read(iptvChannelSelectionProvider.notifier).select(channel.id, play: true);
      unawaited(_playCatchup(programme));
      return;
    }
    // The standalone page runs the same in-place replay; the replace lands
    // on the stable key this state already holds, so didUpdateWidget sees
    // the channel it carries and stays out of the way, and the empty extra
    // keeps the spent catch-up out of the props.
    context.replace(RouteNames.iptvPlay.replaceFirst(':channelId', channel.id));
    unawaited(_playCatchup(programme));
  }

  /// The heart as the library holds it now: the zapper and the channel page
  /// write through the same instance, and a flag captured at open keeps
  /// showing their toggles' stale side. The field only answers while the
  /// library is still closed.
  bool get _favouriteNow {
    final id = _channel?.id;
    if (id == null) return _favourite;
    return ref.read(iptvLibraryProvider).value?.channelById(id)?.favorite ?? _favourite;
  }

  /// Toggles the channel's favourite flag, the same library fact the channel
  /// list's heart writes.
  Future<void> _toggleFavourite(IptvChannel channel) async {
    final library = ref.read(iptvLibraryProvider).value;
    if (library == null) return;
    try {
      await library.toggleFavorite(channel.id);
    } on Object {
      // A store write failing is rare; the heart stays as it was rather
      // than throwing through the gesture.
      return;
    }
    // The library is the flag's home: the rebuild reads it back through
    // _favouriteNow, and the field only keeps the fallback fresh.
    if (mounted) setState(() => _favourite = library.channelById(channel.id)?.favorite ?? !_favourite);
  }

  /// Sends the address currently playing to a DLNA receiver.
  void _cast(IptvChannel channel) {
    final url = _lineIndex < _urls.length ? _urls[_lineIndex] : '';
    if (url.isEmpty) return;
    final line = LivePlayLine.of(
      url: url,
      format: inferStreamFormat(url) ?? LiveStreamFormat.other,
      formatSource: LivePlayFormatSource.inferred,
      headers: iptvHeadersWithUserAgent(channel.entry.headers.asMap(), ref.read(iptvUserAgentProvider)),
      lineLabel: channel.entry.name,
    );
    unawaited(showCastDialog(context, line: line, title: channel.entry.name));
  }

  /// The recording identity the recorder centre files this channel under —
  /// the `platform:roomId` shape every task carries.
  String get _recordingId => '$kIptvRecordingPlatform:${_channel?.id ?? ''}';

  /// Opens the shared preview page on this channel's take, with the other
  /// channels' takes beside it: IPTV records into the recording centre's own
  /// task library, so this is that list filtered to the platform rather than
  /// a second store of files. The files are walked here, on the press, and a
  /// take whose folder came up empty is said so instead of showing a
  /// neighbour from another channel.
  Future<void> _openRecordings() async {
    final channel = _channel;
    if (channel == null) return;
    final t = context.t;
    // Every take of this channel, read from the tree the recorder wrote. The
    // task store keys one row per channel, so a list built from it can only ever
    // show the last session — the second-to-last recording exists on disk and
    // would stay unreachable from here. The press waits out the library's
    // own load: reading the snapshot instead would call an empty first
    // walk a missing take.
    final takes = [
      for (final take in await ref.read(recordingLibraryProvider.future).catchError((Object error) {
        appLog.forCategory('recorder').warning('iptv recordings load failed', fields: {'error': '$error'});
        return const <RecordingTake>[];
      }))
        if (take.platformId == kIptvRecordingPlatform && take.roomId == channel.id && take.playable) take,
    ];
    final newest = takes.isEmpty ? null : takes.first;
    if (!mounted) return;
    if (newest == null) {
      showDsToast(context: context, title: t.recorder.previewUnavailable, status: DsStatus.warning);
      return;
    }
    // The same door the module's recording page uses: the player's list groups
    // by day and channel, and a file deleted inside it marks its row.
    await playRecordingTake(context, ref, around: takes, take: newest, platformName: (_) => t.common.moduleIptv);
  }

  /// Starts or stops the channel's recording; answers the engine's reason
  /// when the action failed, null on success. A playlist address is static,
  /// so the capture needs no URL refresher, room or danmaku.
  Future<String?> _toggleRecording() async {
    final channel = _channel;
    if (channel == null) return 'no channel';
    final engine = ref.read(recorderEngineProvider);
    if (engine.isRecording(_recordingId)) return await engine.stop(_recordingId);
    final url = _lineIndex < _urls.length ? _urls[_lineIndex] : '';
    if (url.isEmpty) return 'no line to record';
    final line = LivePlayLine.of(
      url: url,
      format: inferStreamFormat(url) ?? LiveStreamFormat.other,
      formatSource: LivePlayFormatSource.inferred,
      headers: iptvHeadersWithUserAgent(channel.entry.headers.asMap(), ref.read(iptvUserAgentProvider)),
      lineLabel: channel.entry.name,
    );
    final task = RecordingTask(
      id: _recordingId,
      platform: kIptvRecordingPlatform,
      roomId: channel.id,
      roomTitle: channel.entry.name,
      // The channel's logo rides the subscription: the centre's tile shows
      // it, and it survives the playlist dropping the channel.
      coverUrl: (channel.entry.tvgLogo ?? '').trim(),
      state: RecordingTaskState.stopped,
      startedAt: DateTime.now().toUtc(),
    );
    return await engine.start(task, line, allowCreate: true);
  }

  /// The record verb's whole flow: flips the capture and answers with a
  /// toast. Shared by the route page's head and the embedded pane's bar.
  Future<void> _recordWithToast() async {
    final t = context.t;
    final channel = _channel;
    if (channel == null) return;
    // The engine, not the store's mirror: the mirror arrives through a
    // watch stream, and a quick double-press would read a stale side for
    // the second toast.
    final wasRecording = ref.read(recorderEngineProvider).isRecording('$kIptvRecordingPlatform:${channel.id}');
    // The toast is this verb's only answer, so a throw must land in it too.
    String? failure;
    try {
      failure = await _toggleRecording();
    } on Object catch (error) {
      appLog.forCategory('recorder').warning('iptv recording toggle threw', fields: {'error': '$error'});
      failure = 'cannot start: $error';
    }
    if (!mounted) return;
    showDsToast(
      context: context,
      title: failure == null
          ? (wasRecording ? t.room.recordStopped : t.room.recordStarted)
          : recorderFailureText(t, failure),
      status: failure == null ? DsStatus.success : DsStatus.danger,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _backgroundGate?.handleLifecycle(state);
  }

  bool get _effectivelyMuted => _muted || _globalMute;

  /// Feeds the picture's real size to the presentation drivers and keeps it
  /// for the fullscreen orientation policy: the compact window locks to the
  /// stream's shape, and a landscape channel turns the phone sideways.
  void _bindGeometry(PlayerHandle handle) {
    unawaited(_geometry?.cancel() ?? Future<void>.value());
    _geometry = handle.geometryController.state.listen(
      (state) {
        if (!mounted || _disposed || !identical(_handle, handle)) return;
        final size = state.geometry.videoSize;
        if (size.width <= 0 || size.height <= 0) return;
        final ratio = size.width / size.height;
        if (!ratio.isFinite || (ratio - _aspectRatio).abs() < 0.01) return;
        setState(() => _aspectRatio = ratio);
        ref.read(fullscreenDriverProvider).onVideoSize(size.width, size.height);
        ref.read(pipDriverProvider).onVideoSize(size.width, size.height);
      },
      onError: (Object _) {
        // A geometry stream that dies would freeze the aspect ratio and the
        // fullscreen/PiP drivers on their last size for the rest of the
        // channel (the room's own wiring's rule).
      },
    );
  }

  /// Enters or leaves picture-in-picture; a host that refuses (iOS without
  /// an on-screen player layer, a device without the window) says so.
  ///
  /// The window shrinks in place: the channel page behind keeps the pane
  /// mounted, so leaving the compact window brings that same page back — no
  /// route was pushed over it. In the compact window the page lays its
  /// picture out as the whole surface (the browser hides its list while the
  /// mode stands).
  Future<void> _togglePip(PlayerHandle handle) async {
    // One picture, one window: a floating mini window left from the same
    // channel (or another surface) would stack a second chrome inside the
    // compact window — the viewer saw two title bars.
    FloatingVideoWindow.dismiss();
    final accepted = await ref.read(roomPresentationProvider.notifier).togglePip(handle.id);
    if (accepted || !mounted) return;
    showDsToast(context: context, title: context.t.common.pipUnavailable);
  }

  /// Whether the 小窗 verb may show: the handle carries a source to hand
  /// over, no window-owning mode stands, no mini window is up yet, and the
  /// stage is the page's own (a multi-view tile does not float away from
  /// its grid).
  bool get _miniWindowReady {
    // The 小窗 overlay belongs to the primary window: its root navigator
    // is the only one registered as the app's, so a secondary's handoff
    // would land its picture on the primary's overlay. Secondary windows
    // keep their own picture instead.
    if (!ref.read(isPrimaryWindowProvider)) return false;
    final handle = _handle;
    return !widget.embedded &&
        handle != null &&
        handle.source != null &&
        _presentationMode == PresentationMode.normal &&
        !FloatingVideoWindow.isShowing;
  }

  /// Whether leaving right now hands the picture to the mini window: the
  /// switch on, this the primary window, a playing channel at normal
  /// presentation, and no window showing yet. Every field here is cached —
  /// dispose cannot read `ref`.
  bool _floatOnExitReady() {
    return _floatWindowOn &&
        _primaryWindow &&
        !_switching &&
        !FloatingVideoWindow.isShowing &&
        _handle != null &&
        _handle!.source != null &&
        _channel != null &&
        _presentationMode == PresentationMode.normal &&
        _playbackState.playing;
  }

  /// The handoff both small-window entries build — the channel and the
  /// programme the page holds now, carried with the handle's sound and
  /// pace; expanding re-opens the same channel and programme rather than
  /// falling back to the live stream. The replay is a parameter because
  /// the two callers read it at different moments: the exit path must use
  /// the page's current programme even as it is being disposed.
  FloatingVideoHandoff _iptvHandoff({required EpgProgramme? catchup, required String backendId}) {
    final handle = _handle!;
    final source = handle.source!;
    final channel = _channel!;
    return FloatingVideoHandoff(
      title: channel.entry.name,
      module: AppModule.iptv,
      live: catchup == null,
      // A replay continues from the moment the page showed; a live line
      // has no position to carry — its fresh handle rejoins the live edge.
      resume: catchup == null ? Duration.zero : handle.position,
      rate: handle.rate,
      muted: handle.muted,
      volume: handle.volume,
      open: (kernel) => kernel.create(
        source: source,
        config: PlayerConfig(name: 'floating-video', playbackRate: handle.rate, muted: handle.muted),
        preferredBackend: backendId,
      ),
      onClose: (position, {required reopen, duration = Duration.zero, completed = false}) {
        if (reopen) {
          // A live picture goes back into the channel page's own pane — the
          // inline player the window was handed from, not a second
          // full-screen player over it. A replay has a programme to keep,
          // which only the page route can carry, so it reopens the page —
          // at the moment the window had.
          if (catchup != null) {
            final root = rootNavigatorKey.currentContext;
            if (root != null && root.mounted) {
              unawaited(
                root.push(
                  RouteNames.iptvPlay.replaceFirst(':channelId', channel.id),
                  extra: (channel: channel, catchupProgramme: catchup, startAt: position),
                ),
              );
            }
          } else {
            _moduleNotifier.select(AppModule.iptv);
            _navNotifier.select(NavigationItem.channels);
            _selectionNotifier.select(channel.id, play: true);
            rootNavigatorKey.currentState?.popUntil((route) => route.isFirst);
            _paneResume.ping();
          }
        }
      },
    );
  }

  /// The dispose-side share of [_enterMiniWindow]: the same handoff, built
  /// from cached fields alone, without the pop — the leave is the thing
  /// already happening.
  Future<void> _floatOnExit() async {
    final handle = _handle;
    final source = handle?.source;
    final channel = _channel;
    if (handle == null || source == null || channel == null) return;
    // The replay the page is on now — not the one the route was launched
    // with: the viewer may have switched programmes (or arrived live and
    // chosen a replay since), and the reopening window must say the same
    // picture the page held.
    final ok = await FloatingVideoWindow.show(_iptvHandoff(catchup: _catchup, backendId: _kernelBackendId));
    if (!ok) return;
    unawaited(silencePlayer(handle));
  }

  /// The floating mini window hands the picture back: the pane kept its own
  /// handle (silenced and paused by the handoff), so returning resumes it
  /// where it stands instead of opening the stream again from zero.
  Future<void> _resumeFromMiniWindow() async {
    if (!mounted || _disposed || !widget.embedded) return;
    final handle = _handle;
    if (handle == null) {
      await _open();
      return;
    }
    unawaited(_applyAudio(handle));
    if (!_playbackState.playing && !_playbackState.isTransitioning) {
      await _togglePlayPause();
    }
  }

  /// Hands the channel and its current replay programme to the floating mini
  /// window and leaves; expanding re-opens the same channel and programme
  /// rather than falling back to the live stream.
  Future<void> _enterMiniWindow() async {
    final handle = _handle;
    final source = handle?.source;
    final channel = _channel;
    if (handle == null || source == null || channel == null) return;
    // The backend is read fresh — the exit path must keep its cached copy,
    // but a live press can carry a preference the page opened under.
    final ok = await FloatingVideoWindow.show(
      _iptvHandoff(catchup: _catchup, backendId: ref.read(playerKernelBackendProvider).id),
    );
    if (!ok || !mounted) return;
    // The window now carries the sound: this page goes quiet before it pops.
    unawaited(silencePlayer(handle));
    if (mounted && context.mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  /// Stops the channel from the compact window: stop the stream, then leave
  /// by the window's own close — the ✕ means "I am done watching", and a
  /// window that cannot close itself falls back to leaving the page.
  void _closeChannel() {
    final handle = _handle;
    // A refused pause is the engine's event to report, not the close's
    // (the sleep timer's fire is the same shape); the window closes either
    // way.
    unawaited((handle?.pause() ?? Future<void>.value()).catchError((Object _) {}));
    final close = ref.read(roomLeaveProvider);
    if (close != null) {
      unawaited(close());
      return;
    }
    if (handle != null) unawaited(ref.read(roomPresentationProvider.notifier).exit(handle.id));
    // A cold-start deep link makes this page the root: there is nothing to pop.
    if (context.canPop()) context.pop();
  }

  Future<void> _applyAudio(PlayerHandle handle) async {
    try {
      await handle.setVolume(_volume);
      await handle.setMute(muted: _effectivelyMuted);
      // Audio-only rides every fresh handle like volume and mute: a channel
      // switch, line switch or recovery must not silently put the video
      // decoder back to work under the audio-only card (_toggleAudioOnly
      // promises "the next channel gets the same try"; room controller's
      // _applyAudioPreferences is the three-part precedent).
      await handle.setAudioOnly(audioOnly: _audioOnly);
    } on Object {
      // A refused audio preference is not a playback failure.
    }
  }

  /// One replay step from either seek layer: a refusal is the stream
  /// standing with the step alone failed — the engine's failure events own
  /// the word for it (hongguo's _seekTo rule), and neither layer carries a
  /// toast of its own.
  Future<void> _seekHandle(PlayerHandle handle, Duration position) async {
    try {
      await handle.seek(position);
    } on Object {
      // The next position read paints the truth; nothing to stage here.
    }
  }

  /// The engine options every IPTV channel keeps for its next line or
  /// recovery: hardware decoding and the player proxy.
  List<EngineOption> _storedEngineOptions() => playerStoredEngineOptions(
    hardwareDecoding: ref.read(playbackSettingsProvider).hardwareDecoding,
    tuning: ref.read(playerTuningProvider),
    proxy: ref.read(playerProxyProvider),
    preset: ref.read(modulePlayerPresetsProvider)[PlayerModuleScope.iptv],
  );

  /// Routes and decodes this channel like every other live player; every
  /// handle gets the stored options, so a channel switch cannot keep an old
  /// decoder or route. [extra] carries the previous preset's key resets when
  /// a recipe change happens on the running channel.
  Future<void> _applyEngineOptions(PlayerHandle handle, {List<EngineOption> extra = const []}) async {
    try {
      await handle.applyEngineOptions(<EngineOption>[..._storedEngineOptions(), ...extra]);
    } on Object {
      // A refused engine option is not a playback failure.
    }
  }

  /// A custom-output or driver change applies to the running channel: the
  /// stored options feed the next line, the handle gets them now, and a
  /// changed video/audio output rebuilds the render context in place.
  Future<void> _applyTuning(PlayerTuning? previous, PlayerTuning next) async {
    final playback = _playback;
    if (playback != null) unawaited(playback.updateEngineOptions(_storedEngineOptions()));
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

  Future<void> _setVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    if (mounted) setState(() => _volume = clamped);
    // The module remembers it: the next channel opens here.
    unawaited(ref.read(modulePlaybackSettingsProvider(PlayerModule.iptv).notifier).setVolume(clamped));
    final handle = _handle;
    if (handle == null) return;
    try {
      await handle.setVolume(clamped);
    } on Object {
      // Same as mute.
    }
  }

  /// The channel's sleep picker: the choices on the shared choice panel —
  /// the list every player's timer is picked from, the live one check-marked
  /// — writing the shared session timer. The room's ASMR panel stays with
  /// the room. Both doors reach it: the header's own timer verb, with nothing
  /// over the page to close, and the more container's row, which has put
  /// itself away first.
  Future<void> _pickSleep() {
    final t = context.t;
    final minutes = ref.read(sleepTimerProvider).minutes;
    final timer = ref.read(sleepTimerProvider.notifier);
    return showPlayerChoicePanel(
      context,
      title: t.player.sleep,
      closeOver: false,
      options: [
        for (final choice in const [0, 15, 30, 60, 90])
          PlayerChoiceOption(
            label: choice == 0 ? t.player.sleepOff : asmrSleepDurationLabel(t, choice),
            selected: (minutes ?? 0) == choice,
            onPick: () => timer.start(choice == 0 ? null : choice),
          ),
      ],
    );
  }

  /// The player bar's mute button. Unmuting while the app-wide mute is on
  /// clears that setting, so the button always does what its icon promises.
  Future<void> _toggleMute() async {
    final handle = _handle;
    if (handle == null) return;
    if (_globalMute && _effectivelyMuted) {
      _globalMute = false;
      _muted = false;
      unawaited(ref.read(playbackSettingsProvider.notifier).setGlobalMute(value: false));
    } else {
      _muted = !_effectivelyMuted;
    }
    if (mounted) setState(() {});
    await _applyAudio(handle);
  }

  /// Shows [value] on the picture's own volume chip, and lets it settle away a
  /// moment after the last move — the room's gesture, so a viewer learns it
  /// once and finds it on every player in the app.
  void _showVolumeHud(double value) {
    _volumeHudTimer?.cancel();
    setState(() => _volumeHud = value.clamp(0.0, 1.0));
    _volumeHudTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _volumeHud = null);
    });
  }

  void _beginVolumeDrag() {
    _dragVolume = _volume;
    _showVolumeHud(_dragVolume);
  }

  void _dragVolumeBy(double delta) {
    final next = (_dragVolume - delta / 220).clamp(0.0, 1.0);
    _dragVolume = next;
    _showVolumeHud(next);
    unawaited(_setVolume(next));
  }

  /// A wheel step takes the viewer's own share of the range (the 画质与音频
  /// setting), so a desktop mouse has a usable granularity without the slider.
  void _wheelVolume(double delta) {
    if (_handle == null) return;
    final step = ref.read(playbackSettingsProvider).volumeWheelStepPercent / 100;
    final next = (_volume + (delta > 0 ? -step : step)).clamp(0.0, 1.0);
    _showVolumeHud(next);
    unawaited(_setVolume(next));
  }

  /// 音频模式: keep the station's sound and put the picture away. A live TV
  /// stream has no seek, so this is the "listen while I work" mode rather than
  /// a battery saving.
  Future<void> _toggleAudioOnly() async {
    final handle = _handle;
    setState(() => _audioOnly = !_audioOnly);
    if (handle == null) return;
    try {
      await handle.setAudioOnly(audioOnly: _audioOnly);
    } on Object {
      // A kernel without the mode keeps the picture; the switch says what was
      // asked and the next channel gets the same try.
    }
  }

  /// Writes the frame the channel is showing into the viewer's screenshot
  /// folder, and says how it went.
  Future<void> _screenshot() async {
    final handle = _handle;
    if (handle == null) return;
    final file = await capturePlayerFrame(handle, ref.read(appPathsProvider).screenshots, prefix: 'pure_live_iptv');
    if (!mounted) return;
    final t = context.t;
    showDsToast(
      context: context,
      title: file == null ? t.player.screenshotFailed : t.player.screenshotSaved(name: file.uri.pathSegments.last),
      status: file == null ? DsStatus.danger : DsStatus.success,
    );
  }

  /// Holds the display awake exactly while the channel plays and the
  /// preference allows it.
  void _syncScreenWake(bool hold) {
    if (hold == _screenHeld) return;
    _screenHeld = hold;
    unawaited((hold ? _screenAwake.enable() : _screenAwake.disable()).catchError((Object _) {}));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    // The app-wide mute can change while this page is on screen; apply it
    // to the live handle without tearing the stream down.
    ref.listen(playbackSettingsProvider.select((settings) => settings.globalMute), (previous, next) {
      if (previous == next) return;
      if (mounted) setState(() => _globalMute = next);
      final current = _handle;
      if (current != null) unawaited(_applyAudio(current));
    });
    ref.listen(playerProxyProvider, (previous, next) {
      if (previous == next) return;
      final playback = _playback;
      if (playback != null) unawaited(playback.updateEngineOptions(_storedEngineOptions()));
    });
    ref.listen(playbackSettingsProvider.select((settings) => settings.hardwareDecoding), (previous, next) {
      if (previous == next) return;
      final playback = _playback;
      if (playback != null) unawaited(playback.updateEngineOptions(_storedEngineOptions()));
    });
    ref.listen(playerTuningProvider, (previous, next) {
      if (previous == next) return;
      unawaited(_applyTuning(previous, next));
    });
    // The room page's own rule, here too: a phone entering system fullscreen
    // asks the viewer's portrait policy which way it turns. The driver's exit
    // path puts the lock back.
    ref.listen(roomPresentationProvider, (previous, next) {
      if (next != PresentationMode.fullscreen || previous == PresentationMode.fullscreen) return;
      applyFullscreenOrientation(_screenOrientation, aspectRatio: _aspectRatio);
    });
    ref.listen(roomPresentationProvider, (previous, next) {
      if (previous != next) _syncSeekTicker();
    });
    // A deep link that beat the library's load said "channel missing" too
    // soon; the library's first value re-runs the open on its own, without
    // asking the viewer to press retry for a race they never saw.
    ref.listen(iptvLibraryProvider, (previous, next) {
      if (_channel != null || !_missingChannel || !next.hasValue) return;
      unawaited(_open());
    });
    final theme = DsTheme.of(context);
    final device = ref.watch(adaptiveDeviceProvider);
    final adaptiveFacts = AdaptiveLayoutScope.of(context);
    final playbackLayout = PlaybackLayout.fromFacts(
      facts: adaptiveFacts,
      device: device,
      mediaAspectRatio: _aspectRatio,
    );
    // A full header outruns a narrow window: first the clock steps out, then
    // the channel verbs fold behind one entry — a title squeezed between ten
    // unlabelled glyphs stops naming the channel — while the arrow keys, the
    // zapper panel and the line menu keep doing the same work. The page's own
    // container decides, including the embedded pane.
    final tv = device.isTv;
    final headerWidth = playbackLayout.containerSize.width;
    final headerCompact = headerWidth < 560;
    final headerNarrow = headerWidth < 420;
    // The TV band's own condition, and the top the typed number's OSD stands
    // at: the picture's top edge while nothing hangs over it, under the band
    // while it is up — by the band's own measure, its two paddings and the
    // control that sets its row's height — so the OSD never sits on the
    // channel's title the band is there to name.
    final tvBandUp = tv && _barVisible && !widget.embedded && !_locked;
    final tvBandFoot = DsSpace.s12 * 2 + DsTheme.of(context).sizes.lg;
    final digitOsdTop = tvBandUp ? tvBandFoot + DsSpace.s8 : DsSpace.s16;
    final channel = _channel;
    final handle = _handle;
    final muted = _effectivelyMuted;
    // The task store is the truth the record button follows, so a recording
    // started in an earlier visit still reads as running. The facts select
    // down to scalars: the store re-emits about once a second while a take
    // writes, and this whole page must not follow every tick of it.
    final recordingStart = channel == null
        ? null
        : ref.watch(
            recordingTasksProvider.select((state) {
              for (final task in state.tasks) {
                if (task.id == '$kIptvRecordingPlatform:${channel.id}' && task.state == RecordingTaskState.recording) {
                  return task.startedAt;
                }
              }
              return null;
            }),
          );
    final recording = recordingStart != null;
    // The door stands where the store files a settled take under this channel.
    // Only the store's own facts are read here — this header redraws on the
    // minute tick, and a walk of the recordings folder would then run per
    // frame rather than per press.
    final hasTake =
        channel != null &&
        ref.watch(
          recordingTasksProvider.select(
            (state) => state.tasks.any(
              (task) =>
                  task.id == '$kIptvRecordingPlatform:${channel.id}' &&
                  task.state != RecordingTaskState.recording &&
                  !task.postProcessing &&
                  (task.filePath ?? '').trim().isNotEmpty,
            ),
          ),
        );
    final presentation = ref.watch(roomPresentationProvider);
    final presentationController = ref.read(roomPresentationProvider.notifier);
    // The desktop's window fullscreen, named on its own button: the system
    // fullscreen is the controller's own answer (PresentationMode.fullscreen),
    // and the two variants answer to their own buttons only.
    final windowFullscreen = presentation == PresentationMode.windowFullscreen;
    final playing = _playbackState.playing;
    _syncScreenWake(playing && ref.watch(keepScreenOnProvider));
    final library = ref.watch(iptvLibraryProvider).value;
    final browse = ref.watch(iptvBrowseSettingsProvider);
    final slot = channel == null ? null : library?.programmeSlot(channel);
    final canStep = channel != null && library != null && _zapSequenceOf(library, browse.reverseChannels).length > 1;
    final replay = _catchup;
    // The line under the title: a status pill (on air, upcoming, replaying)
    // followed by the programme's name — the reference's ON AIR tag inside a
    // muted facts line, not one flat string wearing the badge's colour. The
    // replay keeps its own accent pill whether or not the programme line is
    // being shown.
    // The capsule names the channel; what is on stays on the programme
    // board while a board actually sits beside (or under) the picture —
    // keyed off the board's own visibility, not merely off the normal
    // presentation: a folded board used to leave the capsule mute on the
    // very window that had nothing else showing what is on. Non-normal
    // presentations never carry a board, so their capsule keeps the line.
    // The same facts the guide toggle reads decide it.
    final areaWidth = AdaptiveLayoutScope.of(context).area.size.width;
    final normal = presentation == PresentationMode.normal;
    final canDockSidebar = channel != null && normal && areaWidth >= 720;
    final sidebarOpen = canDockSidebar && (_guideSidebarOpen ?? (!widget.embedded && areaWidth >= 1040));
    final stackedMobile = channel != null && normal && !widget.embedded && areaWidth < 680;
    // _withBoard's own stacked verdict, TV included (its `bare`): the page
    // that lays the zapper over its whole column, and the stage that
    // therefore stands the zapper down.
    final zapperRidesPage = stackedMobile && !tv;
    final stackedGuideOpen = _stackedGuideOpen ?? true;
    final boardBesidePicture = (canDockSidebar && sidebarOpen) || (stackedMobile && stackedGuideOpen);
    final subtitle = replay != null
        ? (badge: t.iptv.playingCatchup, text: replay.title, accent: true)
        : !browse.showProgrammeLine || boardBesidePicture
        ? null
        : switch (slot?.title) {
            final programme? => (
              badge: slot?.current != null ? t.iptv.onAir : t.iptv.upNext,
              text: programme,
              accent: slot?.current != null,
            ),
            _ => null,
          };
    // The header's verbs, spelled once: flat glyphs while the title has room,
    // and in the folded state the same list read as named rows — which is what
    // a menu is for, and what an icon-only header never said. The heart and the
    // recorder stay out of this list: their colour is the answer they carry,
    // and an entry that has to be opened to be read cannot report one.
    ({DsIconData icon, String label, VoidCallback onPressed, bool selected}) headerVerb(
      DsIconData icon,
      String label,
      VoidCallback onPressed, {
      bool selected = false,
    }) => (icon: icon, label: label, onPressed: onPressed, selected: selected);
    // The head's verbs, in the room top bar's two clusters: the picture's own
    // doors (the panel, the guide, the way back to live) first, the capture
    // cluster after — a hair line between them, the same grouping the bar
    // under the picture reads.
    final guideVerb = channel == null
        ? null
        : headerVerb(
            DsIcons.list,
            t.iptv.guideTitle,
            () => unawaited(
              showIptvGuide(context, channel: channel, catchup: _catchup, onCatchup: _playCatchup, onBackToLive: _open),
            ),
          );
    final navVerbs = [
      if (channel != null) headerVerb(DsIcons.layoutGrid, t.iptv.zapperOpen, _openZapper, selected: _zapperOpen),
      ?guideVerb,
      if (replay != null) headerVerb(DsIcons.radio, t.iptv.backToLive, () => unawaited(_open())),
    ];
    final demoVerbs = [
      // The cast lives on the desktop's top-right cluster now; the TV's
      // header band keeps its own.
      if (tv && channel != null && _urls.isNotEmpty && !headerNarrow)
        headerVerb(DsIcons.cast, t.player.cast, () => _cast(channel)),
      // A channel ends itself when the viewer falls asleep: the timer's
      // panel reads the same choices the room's reads.
      if (channel != null) headerVerb(DsIcons.timer, t.player.sleep, () => unawaited(_pickSleep())),
      if (hasTake) headerVerb(DsIcons.listVideo, t.iptv.viewRecordings, () => unawaited(_openRecordings())),
    ];
    final verbs = [...navVerbs, ...demoVerbs];
    final menuVerbs = [
      ...verbs,
      if (tv && headerNarrow && channel != null)
        headerVerb(
          _favouriteNow ? DsIcons.heart : DsIcons.heartPlus,
          _favouriteNow ? t.iptv.unfavouriteAction : t.iptv.favouriteAction,
          () => unawaited(_toggleFavourite(channel)),
          selected: _favouriteNow,
        ),
      if (tv && headerNarrow && channel != null && canStep) ...[
        headerVerb(DsIcons.chevronUp, t.iptv.previousChannel, () => _switchChannel(-1)),
        headerVerb(DsIcons.chevronDown, t.iptv.nextChannel, () => _switchChannel(1)),
      ],
    ];
    // The TV's full-width band carries these verbs itself — as buttons on a
    // wide band, or folded behind the band's own more entry on a narrow one
    // — so the more panel must not re-list what the band already shows: a
    // remote walking the same verb twice reads as a menu that forgot its
    // page. The embedded pane renders no band, so there the panel stays the
    // verbs' home.
    final bandCarriesVerbs = tv && !widget.embedded;
    // The more container — the shared panel, a side sheet on a wide window
    // and a bottom sheet on a narrow one, the room's own shape: round tiles
    // over one list of settings. It carries the verbs whose home is not a
    // bar — the cast and the picture's ratio, as the room's own menu does;
    // the line stands on the bar beside the transport.
    Future<void> showMore() {
      return showPlayerMoreContainer(
        context,
        content: (context, {required labeled}) {
          // The StatefulBuilder is the panel's own redraw: a pick flips the
          // page's fields synchronously and the panel reads them again, so the
          // switches never wait for the page's rebuild to look flipped.
          return StatefulBuilder(
            builder: (context, setPanel) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s12,
                children: [
                  PlayerMoreTiles(
                    tiles: [
                      // The cast is the room menu's tile at every width: the
                      // picture's top-right cluster no longer carries a glyph
                      // for it.
                      if (!tv && channel != null && _urls.isNotEmpty)
                        PlayerMoreTile(
                          color: PlayerMoreHues.cast,
                          icon: DsIcons.cast,
                          label: t.player.cast,
                          onTap: () {
                            Navigator.of(context).pop();
                            _cast(channel);
                          },
                        ),
                      // The cast on a TV — its header band is the only other row a
                      // remote walks — and this channel's recordings.
                      if (!bandCarriesVerbs)
                        for (final verb in demoVerbs)
                          if (verb.icon != DsIcons.timer)
                            PlayerMoreTile(
                              color: verb.icon == DsIcons.cast ? PlayerMoreHues.cast : PlayerMoreHues.folder,
                              icon: verb.icon,
                              label: verb.label,
                              lit: verb.selected,
                              onTap: verb.onPressed,
                            ),
                      if (handle != null)
                        PlayerMoreTile(
                          color: PlayerMoreHues.audio,
                          icon: DsIcons.headphones,
                          label: _audioOnly ? t.player.restoreVideo : t.player.audioOnlyMode,
                          lit: _audioOnly,
                          onTap: () {
                            unawaited(_toggleAudioOnly());
                            setPanel(() {});
                          },
                        ),
                      // The compact window is a settings-governed verb: off, the
                      // panel carries no tile at all.
                      // Read, not watch: this runs inside the more-panel's
                      // content closure, where a watch would pile up a
                      // listenable subscription per open without rebuilding
                      // anything.
                      if (_miniWindowReady && ref.read(playbackSettingsProvider).floatWindow)
                        PlayerMoreTile(
                          color: PlayerMoreHues.switchOver,
                          icon: DsIcons.appWindow,
                          label: t.common.miniWindow,
                          onTap: () => unawaited(_enterMiniWindow()),
                        ),
                    ],
                  ),
                  DsListSection(
                    children: [
                      // The nav verbs too keep off the panel while the TV band
                      // carries them (the rule the tiles above read); the
                      // desktop's head capsule owns the guide's door, so the
                      // row stays its menu's surface there.
                      if (!bandCarriesVerbs)
                        if (guideVerb case final guide?)
                          PlayerMoreRow(
                            label: guide.label,
                            leading: guide.icon,
                            value: null,
                            // The guide's sheet takes the container's place.
                            onTap: () {
                              Navigator.of(context).pop();
                              guide.onPressed();
                            },
                          ),
                      // A replay's way back to the live stream: its bar-side
                      // button went with the strip, so the menu carries it
                      // (the room menu's own door for a picture verb).
                      if (!bandCarriesVerbs && replay != null)
                        PlayerMoreRow(
                          label: t.iptv.backToLive,
                          leading: DsIcons.radio,
                          value: null,
                          onTap: () {
                            Navigator.of(context).pop();
                            unawaited(_open());
                          },
                        ),
                      if (!bandCarriesVerbs && channel != null)
                        PlayerMoreRow(
                          label: t.player.sleep,
                          leading: DsIcons.timer,
                          value: null,
                          // The timer's own sheet takes the container's place —
                          // the room's ASMR panel stays with the room.
                          onTap: () {
                            Navigator.of(context).pop();
                            unawaited(_pickSleep());
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: DsSpace.s12),
                ],
              );
            },
          );
        },
      );
    }

    final headerActions = [
      if (headerCompact && menuVerbs.isNotEmpty)
        DsMenuAnchor(
          semanticLabel: t.common.more,
          align: DsAlign.end,
          items: [
            for (final verb in menuVerbs)
              DsMenuItem(
                leading: DsIcon(verb.icon),
                label: Text(verb.label),
                checked: verb.selected ? true : null,
                checkRole: DsMenuCheckRole.checkbox,
                onPressed: verb.onPressed,
              ),
          ],
          builder: (context, controller, _) =>
              PlayerBarButton(label: t.common.more, icon: DsIcons.ellipsis, onPressed: controller.toggle),
        )
      else ...[
        for (final verb in navVerbs)
          PlayerBarButton(label: verb.label, icon: verb.icon, selected: verb.selected, onPressed: verb.onPressed),
        if (demoVerbs.isNotEmpty) ...[
          const _ClusterDivider(),
          for (final verb in demoVerbs)
            PlayerBarButton(label: verb.label, icon: verb.icon, selected: verb.selected, onPressed: verb.onPressed),
        ],
      ],
    ];

    // The compact window is the whole app window: the page's header and
    // control bar would be squeezed into it, so only the picture and the
    // shared small window's chrome are drawn — the way back and the channel's
    // name top-left, the close top-right, the transport along the bottom with
    // the pin at its end, every video page's small window. The window hides
    // its own caption, so the chrome's way back is the only one.
    if (presentation == PresentationMode.pip && presentationController.pipOwnsWindow()) {
      // The pin's state is the app's setting, the one the Settings switch and
      // the live room's own pin read.
      final pinTop = ref.watch(playbackSettingsProvider.select((settings) => settings.windowsPipAlwaysOnTop));
      final title = channel == null ? t.common.appTitle : channel.entry.name;
      // The small window keeps its page's keys: Escape is the way back to
      // it. The autofocus keeps the bindings live with nothing else in the
      // window to hold focus.
      final pip = PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_leave());
        },
        child: CallbackShortcuts(
          bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => unawaited(_leave())},
          child: Focus(
            autofocus: true,
            child: ColoredBox(
              color: OnVideoColors.ground,
              child: MouseRegion(
                // The chrome rides the pointer the way the bar does below: in,
                // and it comes; out, and it goes.
                onEnter: (_) => _cursorTimer?.cancel(),
                onHover: (_) => _revealPointer(),
                onExit: (_) => _revealPointer(),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (handle != null)
                      MediaPlayerView(
                        key: _playerKey,
                        handle: handle,
                        fit: ref.watch(playbackSettingsProvider).fit.boxFit,
                      ),
                    // The band that moves the window: the top 44 px, under the
                    // chrome. A double press on it hands the page back.
                    PositionedDirectional(
                      start: 0,
                      end: 0,
                      top: 0,
                      height: 44,
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onPanStart: (_) =>
                            unawaited(ref.read(windowsPipWindowProvider)?.startDragging() ?? Future<void>.value()),
                        onDoubleTap: () => unawaited(_leave()),
                      ),
                    ),
                    // The picture's own tap: where there is no pointer to hover
                    // with, it is what shows the chrome.
                    Positioned.fill(
                      child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: _wake),
                    ),
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final control = PlayerBarTier.controlFootprint(context);
                          // The name's room: what the two corner pills and the
                          // window's insets leave of the window.
                          final nameMax = (constraints.maxWidth - 2 * control - 56)
                              .clamp(0, double.infinity)
                              .toDouble();
                          return PlayerPipChrome(
                            visible: _barVisible,
                            width: constraints.maxWidth,
                            control: control,
                            // The room's solid window, in full: the flat bars,
                            // and the way back an explicit arrow leading the
                            // top-left corner — not the pip glyph in a pod.
                            solid: true,
                            onRestore: () => unawaited(_leave()),
                            onClose: _closeChannel,
                            onWake: _wake,
                            // The top bar is opaque: hand its drags to the
                            // window move the picture already starts, so
                            // grabbing the title moves the window too.
                            onDragStart: () {
                              final window = ref.read(windowsPipWindowProvider);
                              if (window != null) unawaited(window.startDragging());
                            },
                            // The room's small window's own anatomy: the take's
                            // control rides the top pill, the frame's copy floats
                            // at the right-middle edge with the pin below.
                            topTrailing: [
                              if (channel != null)
                                PlayerBarButton(
                                  label: recording ? t.room.stopRecording : t.room.record,
                                  icon: recording ? DsIcons.squareStop : DsIcons.disc,
                                  selected: recording,
                                  onPressed: () => unawaited(_recordWithToast()),
                                ),
                              // The room's headphones toggle, beside its take:
                              // a channel's sound without the picture.
                              if (handle != null)
                                PlayerBarButton(
                                  icon: _audioOnly ? DsIcons.video : DsIcons.headphones,
                                  label: _audioOnly ? t.player.restoreVideo : t.player.audioOnlyMode,
                                  selected: _audioOnly,
                                  onPressed: () => unawaited(_toggleAudioOnly()),
                                ),
                            ],
                            sideVerb: (handle?.canCaptureScreenshot ?? false)
                                ? PlayerBarButton(
                                    icon: DsIcons.camera,
                                    label: t.player.screenshot,
                                    onPressed: () {
                                      _wake();
                                      unawaited(_screenshot());
                                    },
                                  )
                                : null,
                            identity: ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: nameMax),
                              // The room's small window names its anchor with
                              // the avatar beside the name; the channel's own
                              // mark takes that place.
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: DsSpace.s6,
                                children: [
                                  if (channel != null) IptvChannelLogo(channel: channel, size: DsSize.xs),
                                  Flexible(
                                    child: Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: DsTheme.of(context).typography.labelStrong
                                          .copyWith(color: OnVideoColors.foreground),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            leading: PlayerBarButton(
                              iconAsset: playing ? 'assets/icons/pause.svg' : 'assets/icons/play.svg',
                              label: playing ? t.player.pause : t.player.play,
                              onPressed: () => unawaited(_togglePlayPause()),
                            ),
                            playPause: PlayerGlassPill(
                              child: Padding(
                                padding: const EdgeInsets.all(DsSpace.s8),
                                child: PlayerBarButton(
                                  iconAsset: playing ? 'assets/icons/pause.svg' : 'assets/icons/play.svg',
                                  label: playing ? t.player.pause : t.player.play,
                                  size: DsTheme.of(context).sizes.lg,
                                  iconSize: DsSpace.s24,
                                  onPressed: () => unawaited(_togglePlayPause()),
                                ),
                              ),
                            ),
                            verbs: [
                              PlayerPipVerb(
                                child: PlayerBarButton(
                                  icon: muted ? DsIcons.volumeX : DsIcons.volume2,
                                  label: muted ? t.player.unmute : t.player.mute,
                                  onPressed: handle == null ? null : () => unawaited(_toggleMute()),
                                ),
                              ),
                              // The level where the window is wide enough to
                              // trim it; the mute pill alone names the sound.
                              if (handle != null && constraints.maxWidth >= 480)
                                PlayerPipVerb(
                                  extent: 88,
                                  child: SizedBox(
                                    width: 88,
                                    child: DsSlider(
                                      value: (_effectivelyMuted ? 0.0 : _volume * 100).clamp(0.0, 100.0),
                                      max: 100,
                                      style: const DsSliderStyle(
                                        height: 24,
                                        trackHeight: 4,
                                        trackColor: OnVideoColors.track,
                                        fillColor: OnVideoColors.foreground,
                                        thumbColor: OnVideoColors.foreground,
                                        thumbSize: 12,
                                      ),
                                      onChanged: (value) => unawaited(_setVolume(value / 100)),
                                      semanticLabel: t.player.volume,
                                    ),
                                  ),
                                ),
                            ],
                            // A catch-up is a video: its line runs along the
                            // bottom edge above the bar.
                            progress: _catchup != null && handle != null
                                ? PlayerSeekLayer.replay(
                                    position: handle.position,
                                    duration: handle.duration,
                                    buffered: handle.buffer.ranges,
                                    onSeek: (seconds) => unawaited(
                                      _seekHandle(handle, Duration(milliseconds: (seconds * 1000).round())),
                                    ),
                                  )
                                : null,
                            // The window's pin: live on the host, remembered for the next entry.
                            onTogglePin: () {
                              final next = !ref.read(playbackSettingsProvider).windowsPipAlwaysOnTop;
                              unawaited(
                                ref.read(playbackSettingsProvider.notifier).setWindowsPipAlwaysOnTop(value: next),
                              );
                              // The window may be on its way down when the
                              // toggle lands: a rejected platform verb must
                              // not fall into the zone unheard (the huya
                              // player's own net).
                              unawaited(
                                ref
                                    .read(desktopWindowHostProvider)
                                    .setAlwaysOnTop(value: next)
                                    .catchError((Object _) {}),
                              );
                            },
                            pinned: pinTop,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      return _withTrayPlayback(pip);
    }

    final stage = PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        // The system's back key follows the same layer order as Escape and
        // the header; the embedded pane cannot pop its host accidentally.
        if (!didPop) unawaited(_leave());
      },
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          // A remote's up and down keys walk the channel list while the
          // picture stands alone, as the reference's zapping does; with the
          // bar up they belong to the bar's own focus walk, the way every
          // TV surface answers them. Left opens the panel it walks: groups,
          // channels and the guide — not while the panel is open, where it
          // walks the rows and the back key closes it.
          //
          // The lock mutes the keyboard the way it mutes the wheel, the drag
          // and the double-tap: locked, the picture answers nothing but its
          // own unlock pill and leaving. The check sits inside each verb —
          // the map is built once per build, and only Escape (the leave path,
          // like the room's) stays live under the lock.
          if (!tv || !_barVisible) ...{
            const SingleActivator(LogicalKeyboardKey.arrowUp): () {
              if (_locked) return;
              _switchChannel(-1);
            },
            const SingleActivator(LogicalKeyboardKey.arrowDown): () {
              if (_locked) return;
              _switchChannel(1);
            },
          },
          if (!_zapperOpen)
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
              if (_locked) return;
              _openZapper();
            },
          if (!_zapperOpen)
            const SingleActivator(LogicalKeyboardKey.escape): () {
              // A half-typed number is Escape's first work: the OSD on the
              // screen is the thing to dismiss, and leaving the channel
              // under it would read as a mistake (the room's own rule — an
              // open layer closes before the page does).
              if (_digits.isNotEmpty) {
                _clearDigits();
                return;
              }
              unawaited(_leave());
            },
          // Space plays and pauses, the baseline the other players already
          // bind — through the button's own verb, so a not-yet-open playback
          // opens instead of dropping the key.
          const SingleActivator(LogicalKeyboardKey.space): () {
            if (_locked) return;
            unawaited(_togglePlayPause());
          },
          // The reference's number keys: four digits at most, two seconds
          // between the last key and the switch — silenced while the zapper
          // holds the keys, whose field reads the digits; the OSD must not
          // race it.
          if (!_zapperOpen)
            for (final (key, digit) in iptvDigitKeys)
              SingleActivator(key): () {
                if (_locked) return;
                _typeDigit(digit);
              },
          const SingleActivator(LogicalKeyboardKey.keyF): () {
            if (_locked) return;
            if (handle == null) return;
            final controller = ref.read(roomPresentationProvider.notifier);
            unawaited(
              presentation == PresentationMode.normal
                  ? controller.toggleFullscreen(handle.id)
                  : controller.exit(handle.id),
            );
          },
          const SingleActivator(LogicalKeyboardKey.f11): () {
            if (_locked) return;
            if (handle == null) return;
            final controller = ref.read(roomPresentationProvider.notifier);
            unawaited(
              presentation == PresentationMode.normal
                  ? controller.toggleFullscreen(handle.id)
                  : controller.exit(handle.id),
            );
          },
          // The cheat sheet's own key: the sheet and these bindings read the
          // same iptv table, so every row the sheet shows is a key above —
          // and the key that opened it closes it again. The editing guard
          // keeps a `?` typed into the zapper's search field a character.
          if (!tv)
            for (final activator in iptvShortcutsHelpActivators())
              NotWhileEditingActivator(activator): () => unawaited(showIptvShortcuts(context)),
        },
        child: Focus(
          focusNode: _pageFocus,
          // The embedded pane sits beside the channel list: taking the page's
          // first focus would steal it from the search field the pane serves.
          autofocus: !widget.embedded,
          onKeyEvent: _onPageKey,
          child: MouseRegion(
            cursor: _cursorHidden ? SystemMouseCursors.none : MouseCursor.defer,
            onHover: (_) => _revealPointer(),
            child: ColoredBox(
              // The stage: always black, in every theme — the room's own rule,
              // so the bars' white ink and the state cards never depend on the
              // theme's light or dark pick.
              color: OnVideoColors.ground,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The window fullscreen takes the app's window and loses its
                  // caption, so the page draws the room's own slim strip back:
                  // a drag band with the way out and the window's buttons.
                  if (presentation == PresentationMode.windowFullscreen)
                    _IptvWindowCaption(
                      title: channel?.entry.name ?? t.common.appTitle,
                      onBack: () => unawaited(_leave()),
                    ),
                  Expanded(
                    child: PlayerBarTier(
                      tv: tv,
                      child: SafeArea(
                        // The room's arrangement, the picture first: the channel fills
                        // the page edge to edge, the head hangs over its top edge and
                        // the transport over its bottom, both on the shades the player
                        // bars hang on, both folding away while the channel plays — a
                        // move or a tap brings them back. The zapper draws over the lot
                        // while it is open: choosing a channel outranks the chrome.
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Positioned.fill(
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  // The picture's shape: the stream's own ratio by
                                  // default, or the fixed frame / stretch / crop the bar's
                                  // menu picked. The keyed view keeps the engine's surface
                                  // whichever box it is told to fill.
                                  final fit = switch (_aspect) {
                                    IptvAspectMode.automatic => ref.watch(playbackSettingsProvider).fit.boxFit,
                                    IptvAspectMode.ratio16x9 ||
                                    IptvAspectMode.ratio4x3 ||
                                    IptvAspectMode.fill => BoxFit.fill,
                                    IptvAspectMode.zoom => BoxFit.cover,
                                  };
                                  Widget video() => MediaPlayerView(key: _playerKey, handle: handle!, fit: fit);
                                  return Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      if (handle != null)
                                        Listener(
                                          onPointerSignal: (signal) {
                                            // The lock owns the wheel: a locked
                                            // picture takes no volume from it.
                                            if (_locked) return;
                                            if (signal is PointerScrollEvent) _wheelVolume(signal.scrollDelta.dy);
                                          },
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            // The blank's single tap folds a panel
                                            // before it wakes the chrome.
                                            onTap: _foldBlank,
                                            // A double click is the fullscreen toggle,
                                            // the reference's click on the picture; the
                                            // tap alone keeps naming the channel's info.
                                            // Locked, the picture answers neither.
                                            onDoubleTap: _locked ? null : _togglePictureFullscreen,
                                            // A vertical drag is the volume, the room's
                                            // rule; locked, the picture answers
                                            // nothing but its own unlock — the
                                            // wheel and the double click above.
                                            onVerticalDragStart: _locked ? null : (_) => _beginVolumeDrag(),
                                            onVerticalDragUpdate: _locked
                                                ? null
                                                : (move) => _dragVolumeBy(move.delta.dy),
                                            child: switch (_aspect) {
                                              IptvAspectMode.ratio16x9 => Center(
                                                child: AspectRatio(aspectRatio: 16 / 9, child: video()),
                                              ),
                                              IptvAspectMode.ratio4x3 => Center(
                                                child: AspectRatio(aspectRatio: 4 / 3, child: video()),
                                              ),
                                              _ => video(),
                                            },
                                          ),
                                        )
                                      else
                                        PlayerStageScene(title: t.iptv.playerOpening, busy: true),
                                      // 音频模式 puts a quiet card over the station: the
                                      // sound keeps running, the picture is deliberately
                                      // gone, and the channel's name says what is playing.
                                      if (_audioOnly && handle != null)
                                        Positioned.fill(
                                          child: ColoredBox(
                                            color: OnVideoColors.ground,
                                            child: Center(
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                spacing: DsSpace.s8,
                                                children: [
                                                  const DsIcon(
                                                    DsIcons.headphones,
                                                    size: 32,
                                                    color: OnVideoColors.inkSubtle,
                                                  ),
                                                  Text(
                                                    channel?.entry.name ?? '',
                                                    textAlign: TextAlign.center,
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: theme.typography.title.copyWith(
                                                      color: OnVideoColors.foreground,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      // The capture's own mark while the chrome is away:
                                      // a breathing red point, the minutes it has run,
                                      // and the tap that ends it — at the picture's left
                                      // corner, the room's quiet-hours rule. The cluster
                                      // carries the take while it is up.
                                      if (recordingStart != null && handle != null && !_barVisible)
                                        PositionedDirectional(
                                          top: DsSpace.s12,
                                          start: DsSpace.s12,
                                          child: RecordingIndicator(
                                            startedAt: recordingStart,
                                            label: t.room.stopRecording,
                                            // Locked, it is a mark and not a
                                            // switch — the room's quiet-hours
                                            // rule.
                                            onStop: _locked ? null : () => unawaited(_recordWithToast()),
                                          ),
                                        ),
                                      // The figure rides the picture's middle, the
                                      // room's own place for it: the right edge
                                      // belongs to the pin and the camera.
                                      if (_volumeHud case final value?)
                                        Positioned.fill(
                                          child: Center(child: PlayerVolumeHud(value: value)),
                                        ),
                                      // A scheduled reconnect waits here instead of the
                                      // error card: the drop is being worked on, and the
                                      // count says which attempt is coming.
                                      if (_reconnectTimer != null)
                                        Positioned.fill(
                                          child: PlayerStageScene(
                                            title: t.iptv.reconnectAttempt(
                                              attempt: _reconnectAttempts,
                                              total: _kReconnectMaxAttempts,
                                            ),
                                            busy: true,
                                            dim: PlayerStageDim.heavy,
                                          ),
                                        )
                                      else if (_error != null)
                                        Positioned.fill(
                                          child: PlayerStageScene(
                                            title: t.iptv.playerOpenFailed,
                                            reason: _error,
                                            dim: PlayerStageDim.heavy,
                                            autofocusFirstAction: true,
                                            actions: [
                                              PlayerStageAction(
                                                label: t.common.retry,
                                                onPressed: () => unawaited(_retry()),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                            // The bottom layers on the picture's own edge: the info
                            // strip — the channel, what is on and the line it plays
                            // from, for a few seconds — riding above the transport bar.
                            // The bar keeps the room bar's shade and its tiers, and it
                            // rides the pointer-idle rule: a still hand during playback
                            // takes it away and the picture keeps its whole size, a move
                            // brings it back. A pointer resting on either layer is using
                            // it — the idle timer holds while it stands there.
                            PositionedDirectional(
                              start: 0,
                              end: 0,
                              bottom: 0,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Locked, no bar: the lock's whole word is
                                  // that the picture is not to be adjusted, and
                                  // a bar that stayed up under the lock would
                                  // offer the adjustments anyway.
                                  if (_barVisible && !_locked)
                                    MouseRegion(
                                      onEnter: (_) => _cursorTimer?.cancel(),
                                      onExit: (_) => _revealPointer(),
                                      child: PlayerChromeReveal(
                                        shift: 12,
                                        child: PlayerControlBar(
                                          key: _barAnchor,
                                          padding: const EdgeInsets.fromLTRB(DsSpace.s12, 0, DsSpace.s12, DsSpace.s8),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment: CrossAxisAlignment.stretch,
                                            children: [
                                              // The bar's first layer is a replay's: the
                                              // seek line and its clocks. A live channel
                                              // draws nothing above the transport — the
                                              // room bar's own rule (no live badge, no
                                              // timeline for a stream that has none).
                                              if (_catchup != null && handle != null)
                                                PlayerSeekLayer.replay(
                                                  position: handle.position,
                                                  duration: handle.duration,
                                                  buffered: handle.buffer.ranges,
                                                  onSeek: (seconds) => unawaited(
                                                    _seekHandle(
                                                      handle,
                                                      Duration(milliseconds: (seconds * 1000).round()),
                                                    ),
                                                  ),
                                                ),
                                              LayoutBuilder(
                                                builder: (context, constraints) {
                                                  final layout = PlaybackLayout.fromFacts(
                                                    facts: AdaptiveLayoutScope.of(context),
                                                    device: device,
                                                    containerSize: constraints.biggest,
                                                    barWidth: constraints.maxWidth,
                                                    mediaAspectRatio: _aspectRatio,
                                                  );
                                                  final barWidth = layout.barWidth;
                                                  final control = PlayerBarTier.controlFootprint(context);
                                                  const gap = DsSpace.s4;
                                                  // The bar's own width is the
                                                  // ladder's ruler, the one every
                                                  // surface reads — the shared
                                                  // volume ladder.
                                                  final volumeWidth = playerBarVolumeWidth(barWidth);
                                                  // The stream's two catalogues. The channel
                                                  // steps and the recorder live in the TV's top
                                                  // band; the bar keeps transport, sound,
                                                  // catalogues, PiP, more and fullscreen.
                                                  final hasLine = _urls.length > 1;
                                                  final lineValue = t.player.lineNumber(n: '${_lineIndex + 1}');
                                                  final aspectValue = iptvAspectLabel(t, _aspect);
                                                  final pip = presentation == PresentationMode.pip;
                                                  // The line under the shared rule: play first — the channel
                                                  // steps either side of it, a serial's own order — then the
                                                  // sound; the catalogues beside them while the width carries
                                                  // them, and on the line above once it does not, so the
                                                  // fullscreen pair keeps the picture's bottom-right corner at
                                                  // every width. The record and the small window live at the
                                                  // picture's top-right cluster; a TV keeps them here, its band
                                                  // being the only other row a remote walks.
                                                  final line = playerBarLine(
                                                    barWidth: barWidth,
                                                    gap: gap,
                                                    fixed: [
                                                      if (canStep && !tv) control,
                                                      control,
                                                      if (canStep && !tv) control,
                                                      control,
                                                      // The four footprints above are the row's own:
                                                      // the step back, play, the step forward and
                                                      // the mute, in the order the start row renders
                                                      // them (vod_video's line keeps the same ladder).
                                                      ?volumeWidth,
                                                      if (tv && handle != null && presentationController.pipAvailable())
                                                        control,
                                                      if (tv) control,
                                                      if (layout.canUseWindowHost && !pip) control,
                                                      if (!pip) control,
                                                    ],
                                                    worded: [
                                                      if (hasLine)
                                                        PlayerBarChoice.extentOf(context, lineValue, compact: false),
                                                      PlayerBarChoice.extentOf(context, aspectValue, compact: false),
                                                    ],
                                                    glyphs: [
                                                      if (hasLine)
                                                        PlayerBarChoice.extentOf(context, lineValue, compact: true),
                                                      PlayerBarChoice.extentOf(context, aspectValue, compact: true),
                                                    ],
                                                  );
                                                  return PlayerBarRows(
                                                    foldWidth: line.inline ? 0 : double.infinity,
                                                    foldAbove: true,
                                                    start: Row(
                                                      spacing: gap,
                                                      children: [
                                                        // The channel steps lead: the channel above, play, the
                                                        // channel below — the step back, the transport and the step
                                                        // forward of a serial, where the thumb starts. On TV the
                                                        // top band owns those two steps.
                                                        if (canStep && !tv)
                                                          PlayerBarButton(
                                                            label: t.iptv.previousChannel,
                                                            icon: DsIcons.chevronUp,
                                                            onPressed: () => _switchChannel(-1),
                                                          ),
                                                        PlayerBarButton(
                                                          label: playing ? t.player.pause : t.player.play,
                                                          icon: playing ? DsIcons.pause : DsIcons.play,
                                                          onPressed: () => unawaited(_togglePlayPause()),
                                                        ),
                                                        if (canStep && !tv)
                                                          PlayerBarButton(
                                                            label: t.iptv.nextChannel,
                                                            icon: DsIcons.chevronDown,
                                                            onPressed: () => _switchChannel(1),
                                                          ),
                                                        PlayerBarButton(
                                                          label: muted ? t.player.unmute : t.player.mute,
                                                          icon: muted ? DsIcons.volumeX : DsIcons.volume2,
                                                          onPressed: handle == null
                                                              ? null
                                                              : () => unawaited(_toggleMute()),
                                                        ),
                                                        if (volumeWidth case final width?)
                                                          SizedBox(
                                                            width: width,
                                                            child: DsSlider(
                                                              // Same muted contract as the
                                                              // compact-bar slider above:
                                                              // silence reads as an empty track.
                                                              value: (muted ? 0.0 : (handle?.volume ?? _volume) * 100)
                                                                  .clamp(0.0, 100.0),
                                                              max: 100,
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
                                                                  : (value) => unawaited(_setVolume(value / 100)),
                                                              semanticLabel: t.player.volume,
                                                            ),
                                                          ),
                                                      ],
                                                    ),
                                                    // The catalogues beside the transport, the
                                                    // room bar's own pair: the line the channel
                                                    // plays from and the picture's frame, the
                                                    // words coming back while the bar can pay
                                                    // for them. No horizontal scroll — the
                                                    // rows fold, the bars' own contract.
                                                    middle: Row(
                                                      spacing: gap,
                                                      children: [
                                                        if (hasLine)
                                                          PlayerBarChoice(
                                                            anchorKey: _lineAnchor,
                                                            label: t.player.line,
                                                            value: lineValue,
                                                            icon: DsIcons.route,
                                                            selected: _openPanel == 'line',
                                                            compact: !line.words,
                                                            onPressed: () => setState(
                                                              () => _openPanel = _openPanel == 'line' ? null : 'line',
                                                            ),
                                                          ),
                                                        PlayerBarChoice(
                                                          anchorKey: _aspectAnchor,
                                                          label: t.iptv.aspectLabel,
                                                          value: aspectValue,
                                                          icon: DsIcons.aspectRatio,
                                                          selected: _openPanel == 'aspect',
                                                          compact: !line.words,
                                                          onPressed: () => setState(
                                                            () => _openPanel = _openPanel == 'aspect' ? null : 'aspect',
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    end: Row(
                                                      spacing: gap,
                                                      children: [
                                                        if (tv &&
                                                            handle != null &&
                                                            presentationController.pipAvailable())
                                                          PlayerBarButton(
                                                            label: presentation == PresentationMode.pip
                                                                ? t.player.pipOff
                                                                : t.player.pipOn,
                                                            icon: DsIcons.pictureInPicture2,
                                                            onPressed: () => unawaited(_togglePip(handle)),
                                                          ),
                                                        // The more door is the TV bar's own: on
                                                        // desktop the top-right cluster owns the
                                                        // same anchor key, so two mounts of one
                                                        // GlobalKey would collide.
                                                        if (tv)
                                                          PlayerBarButton(
                                                            label: t.common.more,
                                                            icon: DsIcons.ellipsis,
                                                            onPressed: () {
                                                              _wake();
                                                              unawaited(showMore());
                                                            },
                                                          ),
                                                        // The two variants answer to their own buttons only — the
                                                        // room bar's pair: the window's shape with the arrows that
                                                        // say which way it goes, and the system fullscreen beside
                                                        // it. Either switches straight over from the other; a press
                                                        // on the one that is on leaves it, and neither is lit while
                                                        // the other is.
                                                        if (layout.canUseWindowHost && !pip)
                                                          PlayerBarButton(
                                                            label: windowFullscreen
                                                                ? t.player.windowFullscreenOff
                                                                : t.player.windowFullscreenOn,
                                                            icon: windowFullscreen
                                                                ? DsIcons.squareShrinkUpLeftDownRight
                                                                : DsIcons.squareExpandUpRightDownLeft,
                                                            selected: windowFullscreen,
                                                            onPressed: handle == null
                                                                ? null
                                                                : () => unawaited(_toggleWindowFullscreen()),
                                                          ),
                                                        if (!pip)
                                                          PlayerBarButton(
                                                            label: presentation == PresentationMode.fullscreen
                                                                ? t.room.fullscreenOff
                                                                : t.room.fullscreenOn,
                                                            icon: presentation == PresentationMode.fullscreen
                                                                ? DsIcons.minimize
                                                                : DsIcons.maximize,
                                                            selected: presentation == PresentationMode.fullscreen,
                                                            onPressed: handle == null
                                                                ? null
                                                                : () => unawaited(
                                                                    ref
                                                                        .read(roomPresentationProvider.notifier)
                                                                        .toggleFullscreen(handle.id),
                                                                  ),
                                                          ),
                                                      ],
                                                    ),
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            // The head is one capsule now: identity at the
                            // picture's top-left — the way back, the channel's
                            // name over its programme line, the heart. The
                            // session verbs — the recorder, the small window
                            // and the page's more door — sit at the picture's
                            // top-right cluster, the room's own arrangement:
                            // identity left, session verbs right, adjustment
                            // on the bar below. The capsule folds with the
                            // transport bar and wakes with it. The TV keeps
                            // the full-width band: a remote walks one row.
                            if (_barVisible && !tv && !_locked && !_zapperOpen)
                              PositionedDirectional(
                                top: DsSpace.s12,
                                start: DsSpace.s12,
                                child: MouseRegion(
                                  onEnter: (_) => _cursorTimer?.cancel(),
                                  onExit: (_) => _revealPointer(),
                                  child: PlayerChromeReveal(
                                    shift: -12,
                                    child: _IptvCapsule(
                                      channel: channel,
                                      subtitle: subtitle,
                                      showNumber: browse.showChannelNumber,
                                      favourite: _favouriteNow,
                                      onBack: widget.embedded ? null : () => unawaited(_leave()),
                                      onOpenZapper: _openZapper,
                                      // The guide's one door sits at the head's
                                      // start, where the room's own picture verbs
                                      // live; the under-stage board and the
                                      // docked sidebar fold from it, and the
                                      // phone's board keeps its own fold line.
                                      onToggleGuide:
                                          widget.embedded || AdaptiveLayoutScope.of(context).area.size.width >= 680
                                          ? _toggleGuideBoard
                                          : null,
                                      onToggleFavourite: channel == null
                                          ? null
                                          : () => unawaited(_toggleFavourite(channel)),
                                    ),
                                  ),
                                ),
                              ),
                            // The picture's own tool cluster, top-right (the
                            // room's cluster): every verb that acts on the
                            // picture, in one order on every video page — the
                            // recorder's dot, the frame's copy, where the
                            // picture goes (the cast, the small window), and
                            // the page's more door, whose panel opens below
                            // the pill it hangs from. The lock keeps the
                            // picture's right edge.
                            if (_barVisible && !tv && !_locked)
                              PositionedDirectional(
                                top: DsSpace.s12,
                                end: DsSpace.s12,
                                child: MouseRegion(
                                  onEnter: (_) => _cursorTimer?.cancel(),
                                  onExit: (_) => _revealPointer(),
                                  child: PlayerChromeReveal(
                                    shift: -12,
                                    child: PlayerGlassPill(
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        spacing: DsSpace.s4,
                                        children: [
                                          // The zapper sits with the
                                          // session verbs, left of the take:
                                          // a panel read while watching.
                                          if (channel != null)
                                            PlayerBarButton(
                                              icon: DsIcons.layoutGrid,
                                              label: t.iptv.zapperOpen,
                                              selected: _zapperOpen,
                                              onPressed: _openZapper,
                                            ),
                                          // The recorder keeps its red dot
                                          // while it runs; the press starts or
                                          // stops it.
                                          if (channel != null)
                                            Stack(
                                              clipBehavior: Clip.none,
                                              children: [
                                                PlayerBarButton(
                                                  label: recording ? t.room.stopRecording : t.room.record,
                                                  icon: recording ? DsIcons.squareStop : DsIcons.disc,
                                                  selected: recording,
                                                  onPressed: () => unawaited(_recordWithToast()),
                                                ),
                                                if (recording)
                                                  PositionedDirectional(
                                                    top: 5,
                                                    end: 5,
                                                    child: Container(
                                                      width: 7,
                                                      height: 7,
                                                      decoration: const BoxDecoration(
                                                        color: OnVideoColors.signal,
                                                        shape: BoxShape.circle,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          // The frame's copy floats at the right-middle
                                          // edge with the lock (the room's side verb),
                                          // off this cluster.
                                          // The cast is the more panel's tile now
                                          // (the room menu's home for it).
                                          if (handle != null && presentationController.pipAvailable())
                                            PlayerBarButton(
                                              label: presentation == PresentationMode.pip
                                                  ? t.player.pipOff
                                                  : t.player.pipOn,
                                              // The room cluster's own pair: the
                                              // frame with the way in while the
                                              // page holds the picture, the frame
                                              // with the way out once the window
                                              // does.
                                              icon: presentation == PresentationMode.pip
                                                  ? DsIcons.pictureInPicture2
                                                  : DsIcons.pictureInPicture,
                                              onPressed: () => unawaited(_togglePip(handle)),
                                            ),
                                          PlayerBarButton(
                                            label: t.common.more,
                                            icon: DsIcons.ellipsis,
                                            onPressed: () {
                                              _wake();
                                              unawaited(showMore());
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            // The picture's right edge keeps the lock alone,
                            // the room's own place. Locked, the unlock pill is
                            // the only thing drawn, whatever the page does
                            // next.
                            if (!tv && (_locked || _barVisible))
                              PositionedDirectional(
                                end: DsSpace.s12,
                                top: 0,
                                bottom: 0,
                                child: Center(
                                  child: PlayerChromeReveal(
                                    shift: 0,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      spacing: DsSpace.s8,
                                      children: [
                                        // The frame's copy: the room's side verb,
                                        // above the lock on the picture's right
                                        // edge. Locked, the lock's word is the
                                        // whole edge, as before.
                                        if (!_locked && _barVisible && (handle?.canCaptureScreenshot ?? false))
                                          PlayerGlassPill(
                                            child: PlayerBarButton(
                                              icon: DsIcons.camera,
                                              label: t.player.screenshot,
                                              onPressed: () {
                                                _wake();
                                                unawaited(_screenshot());
                                              },
                                            ),
                                          ),
                                        PlayerGlassPill(
                                          child: PlayerBarButton(
                                            icon: _locked ? DsIcons.unlock : DsIcons.lock,
                                            label: _locked ? t.room.unlockControls : t.room.lockControls,
                                            onPressed: _toggleLock,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            // The bar's pickers hang their cards over the picture:
                            // a tap anywhere else closes whichever one stands.
                            if (_barVisible && _openPanel != null)
                              Positioned.fill(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => setState(() => _openPanel = null),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            if (_barVisible && _openPanel == 'line' && _urls.length > 1)
                              PlayerPanelHost(
                                anchorKey: _lineAnchor,
                                barKey: _barAnchor,
                                width: kPlayerPanelChoiceWidth,
                                child: PlayerOverlayPanel(
                                  title: t.player.line,
                                  children: [
                                    for (final (index, _) in _urls.indexed)
                                      PlayerPanelOption(
                                        label: t.player.lineNumber(n: '${index + 1}'),
                                        selected: index == _lineIndex,
                                        onPressed: () {
                                          setState(() => _openPanel = null);
                                          unawaited(_selectLine(index));
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            if (_barVisible && _openPanel == 'aspect')
                              PlayerPanelHost(
                                anchorKey: _aspectAnchor,
                                barKey: _barAnchor,
                                width: kPlayerPanelChoiceWidth,
                                child: PlayerOverlayPanel(
                                  title: t.iptv.aspectLabel,
                                  children: [
                                    for (final mode in IptvAspectMode.values)
                                      PlayerPanelOption(
                                        label: iptvAspectLabel(t, mode),
                                        selected: mode == _aspect,
                                        onPressed: () {
                                          setState(() {
                                            _openPanel = null;
                                            _aspect = mode;
                                            IptvPlayPage.lastAspect = mode;
                                          });
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            // The TV keeps the full-width band over the picture's top
                            // edge, the room's own TV strip: the way back, the channel's
                            // name and its programme, the heart, the zap pair and the
                            // verbs, on the shade the room's strip hangs.
                            if (tvBandUp)
                              PositionedDirectional(
                                start: 0,
                                end: 0,
                                top: 0,
                                child: MouseRegion(
                                  onEnter: (_) => _cursorTimer?.cancel(),
                                  onExit: (_) => _revealPointer(),
                                  child: PlayerChromeReveal(
                                    shift: -12,
                                    child: Container(
                                      padding: const EdgeInsets.fromLTRB(
                                        DsSpace.s16,
                                        DsSpace.s12,
                                        DsSpace.s16,
                                        DsSpace.s12,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: OnVideoColors.shade(edge: VerticalDirection.up),
                                      ),
                                      child: Row(
                                        spacing: DsSpace.s8,
                                        children: [
                                          PlayerBarButton(
                                            label: t.common.back,
                                            icon: DsIcons.arrowLeft,
                                            onPressed: () => unawaited(_leave()),
                                          ),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              spacing: DsSpace.s3,
                                              children: [
                                                Text(
                                                  channel == null
                                                      ? t.iptv.playerOpening
                                                      : [
                                                          if (browse.showChannelNumber && channel.number != null)
                                                            '${channel.number}',
                                                          channel.entry.name,
                                                        ].join(' · '),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: theme.typography.title.copyWith(
                                                    color: OnVideoColors.foreground,
                                                  ),
                                                ),
                                                if (subtitle case final sub?)
                                                  Row(
                                                    spacing: DsSpace.s6,
                                                    children: [
                                                      _HeaderStatusBadge(label: sub.badge, accent: sub.accent),
                                                      Flexible(
                                                        child: Text(
                                                          sub.text,
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: theme.typography.caption.copyWith(
                                                            color: OnVideoColors.inkMuted,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                              ],
                                            ),
                                          ),
                                          // The reference's corner clock, on the viewer's
                                          // switch: the page's minute tick already redraws
                                          // it.
                                          if (browse.showClock && !headerNarrow)
                                            Text(
                                              iptvClockLabel(DateTime.now()),
                                              style: theme.typography.numeric(
                                                theme.typography.caption.copyWith(color: OnVideoColors.inkSubtle),
                                              ),
                                            ),
                                          if (channel != null && !headerNarrow)
                                            PlayerBarButton(
                                              label: _favouriteNow ? t.iptv.unfavouriteAction : t.iptv.favouriteAction,
                                              icon: _favouriteNow ? DsIcons.heart : DsIcons.heartPlus,
                                              selected: _favouriteNow,
                                              selectedColor: OnVideoColors.signal,
                                              selectedFill: _favouriteNow,
                                              onPressed: () => unawaited(_toggleFavourite(channel)),
                                            ),
                                          if (channel != null && canStep && !headerNarrow) ...[
                                            PlayerBarButton(
                                              label: t.iptv.previousChannel,
                                              icon: DsIcons.chevronUp,
                                              onPressed: () => _switchChannel(-1),
                                            ),
                                            PlayerBarButton(
                                              label: t.iptv.nextChannel,
                                              icon: DsIcons.chevronDown,
                                              onPressed: () => _switchChannel(1),
                                            ),
                                          ],
                                          if (channel != null)
                                            PlayerBarButton(
                                              label: recording ? t.room.stopRecording : t.room.record,
                                              icon: recording ? DsIcons.squareStop : DsIcons.disc,
                                              selected: recording,
                                              onPressed: () => unawaited(_recordWithToast()),
                                            ),
                                          ...headerActions,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            // The typed channel number, in the middle of the top edge
                            // where the reference draws it.
                            if (_digits.isNotEmpty)
                              PositionedDirectional(
                                start: 0,
                                end: 0,
                                top: digitOsdTop,
                                child: Center(
                                  child: _DigitOsd(digits: _digits, channel: _digitPreview),
                                ),
                              ),
                            // The zapper over the lot: choosing a channel outranks the
                            // chrome, so the panel covers the bars along its edge while
                            // it is open. Its width reads the stage it stands in — the
                            // embedded pane's own measure, not the window's — so the
                            // panel never runs past the pane that hosts it. The stacked
                            // phone page is the exception: its stage is the picture
                            // alone, a couple of hundred pixels tall, and the panel
                            // over it stood no taller than a row of channels — there
                            // _withBoard lays the same panel over the whole page.
                            if (_zapperOpen && channel != null && !zapperRidesPage)
                              _zapperOverlay(
                                context,
                                channel,
                                // The panel's bottom edge sits on the
                                // transport's own top edge (the bar is the
                                // control plus its 8px foot).
                                foot: PlayerBarTier.controlFootprint(context) + DsSpace.s8,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return _withTrayPlayback(_withBoard(stage));
  }

  Widget _withTrayPlayback(Widget child) {
    return TrayPlaybackBinding(
      sessionId: 'iptv:${widget.channelId}',
      module: AppModule.iptv,
      snapshot: (ref) {
        final channel = _channel;
        final handle = _handle;
        if (!mounted || _disposed || channel == null || handle?.source == null || _error != null) return null;
        final library = ref.watch(iptvLibraryProvider.select((value) => value.value));
        // The library mutates in place; its browser mirror supplies the
        // discrete revision that invalidates the cached zap order.
        ref.watch(iptvChannelsProvider.select((state) => state.channels));
        final reverse = ref.watch(iptvBrowseSettingsProvider.select((settings) => settings.reverseChannels));
        final order = library == null ? const <IptvChannel>[] : _zapSequenceOf(library, reverse).channels;
        final index = order.indexWhere((candidate) => candidate.id == channel.id);
        final recording = ref.watch(
          recordingTasksProvider.select(
            (tasks) => tasks.tasks.any((task) => task.id == _recordingId && task.state == RecordingTaskState.recording),
          ),
        );
        final canRecord = _lineIndex >= 0 && _lineIndex < _urls.length && _urls[_lineIndex].trim().isNotEmpty;
        return TrayPlaybackSnapshot(
          title: _catchup?.title ?? channel.entry.name,
          playing: _playbackState.playing,
          muted: _effectivelyMuted,
          actions: {
            TrayPlaybackAction.show,
            TrayPlaybackAction.previous,
            TrayPlaybackAction.next,
            TrayPlaybackAction.togglePlay,
            TrayPlaybackAction.mute,
            TrayPlaybackAction.screenshot,
            TrayPlaybackAction.openGuide,
            if (recording) TrayPlaybackAction.stopRecording else TrayPlaybackAction.startRecording,
            TrayPlaybackAction.close,
          },
          disabled: {
            // Channel steps wrap (the keyboard's own arithmetic), so the
            // tray's verbs stay enabled at the ends too.
            if (index < 0 || order.length <= 1) TrayPlaybackAction.previous,
            if (index < 0 || order.length <= 1) TrayPlaybackAction.next,
            if (_playbackState.isTransitioning) TrayPlaybackAction.togglePlay,
            if (!(handle?.canCaptureScreenshot ?? false)) TrayPlaybackAction.screenshot,
            if (!recording && !canRecord) TrayPlaybackAction.startRecording,
          },
        );
      },
      execute: (action) async {
        if (!mounted || _disposed) return;
        switch (action) {
          case TrayPlaybackAction.show:
            await ref.read(appWindowContextProvider).host.show();
          case TrayPlaybackAction.previous:
            _switchChannel(-1);
          case TrayPlaybackAction.next:
            _switchChannel(1);
          case TrayPlaybackAction.togglePlay:
            await _togglePlayPause();
          case TrayPlaybackAction.mute:
            await _toggleMute();
          case TrayPlaybackAction.screenshot:
            await _screenshot();
          case TrayPlaybackAction.openGuide:
            final channel = _channel;
            if (channel != null) {
              await showIptvGuide(
                context,
                channel: channel,
                catchup: _catchup,
                onCatchup: _playCatchup,
                onBackToLive: _open,
              );
            }
          case TrayPlaybackAction.startRecording || TrayPlaybackAction.stopRecording:
            final recording = ref.read(recorderEngineProvider).isRecording(_recordingId);
            if ((action == TrayPlaybackAction.startRecording && !recording) ||
                (action == TrayPlaybackAction.stopRecording && recording)) {
              await _recordWithToast();
            }
          case TrayPlaybackAction.close:
            if (widget.embedded) {
              await _leave();
            } else {
              _closeChannel();
            }
          case TrayPlaybackAction.previousPart:
          case TrayPlaybackAction.nextPart:
          case TrayPlaybackAction.previousEpisode:
          case TrayPlaybackAction.nextEpisode:
          case TrayPlaybackAction.rewind:
          case TrayPlaybackAction.forward:
          case TrayPlaybackAction.openQueue:
          case TrayPlaybackAction.openChat:
            break;
        }
      },
      child: child,
    );
  }

  /// Cinema-first IPTV layout: on desktop/tablet (`>= 680px`), the video fills
  /// the full viewport height above a sleek single-row channel bar, with the
  /// EPG schedule docked in a collapsible right-hand sidebar beside the video
  /// instead of dumped underneath it. On narrow mobile portrait, keeps a crisp
  /// 16:9 stage + channel bar + scrollable day guide.
  Widget _withBoard(Widget stage) {
    final channel = _channel;
    final tv = ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv;
    final bare = channel == null || tv || _presentationMode != PresentationMode.normal;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final t = context.t;

    // Keep `stage` inside this single LayoutBuilder + Row + Column across
    // normal <-> fullscreen transitions so MediaPlayerView never crosses a
    // LayoutBuilder boundary or restarts playback.
    return LayoutBuilder(
      builder: (context, constraints) {
        final canDockSidebar = !bare && constraints.maxWidth >= 720;
        final stackedMobile = !bare && !widget.embedded && constraints.maxWidth < 680;
        final sidebarOpen = canDockSidebar && (_guideSidebarOpen ?? (!widget.embedded && constraints.maxWidth >= 1040));
        // The stacked phone layout keeps its guide docked under the stage —
        // the toggle folds that board instead of stacking a modal on top of
        // the very panel it already shows.
        final stackedGuideOpen = _stackedGuideOpen ?? true;

        void toggleGuide() {
          if (channel == null) return;
          if (stackedMobile) {
            setState(() => _stackedGuideOpen = !stackedGuideOpen);
          } else if (canDockSidebar) {
            setState(() => _guideSidebarOpen = !sidebarOpen);
          } else {
            unawaited(
              showIptvGuide(context, channel: channel, catchup: _catchup, onCatchup: _playCatchup, onBackToLive: _open),
            );
          }
        }

        if (stackedMobile) {
          // num.clamp throws when the lower bound overtakes the upper one
          // (short viewports), so the ceiling must never drop below 180.
          final ceiling = math.max<double>(180, constraints.maxHeight * 0.48);
          final picture = (constraints.maxWidth * 9 / 16).clamp(180.0, ceiling);
          // The strip under the stage is the guide's title bar, not a
          // programme strip with one lone toggle left on it: open, it names
          // the board and folds it away; folded, the same strip brings it
          // back, and a replay keeps its way back to live where the board's
          // own button cannot be seen.
          return SafeArea(
            top: false,
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: picture, child: stage),
                    Container(
                      decoration: BoxDecoration(
                        color: colors.surface,
                        border: Border(top: BorderSide(color: colors.border)),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
                      child: Row(
                        spacing: DsSpace.s8,
                        children: [
                          DsIcon(DsIcons.calendarDays, size: 16, color: colors.accent),
                          Expanded(
                            child: Text(
                              t.iptv.guideTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.bodyStrong.copyWith(color: colors.text),
                            ),
                          ),
                          if (!stackedGuideOpen && _catchup != null)
                            DsButton(
                              variant: DsButtonVariant.secondary,
                              size: DsSize.xs,
                              leading: const DsIcon(DsIcons.radio, size: 13),
                              onPressed: () => unawaited(_open()),
                              child: Text(t.iptv.backToLive),
                            ),
                          DsTooltip(
                            excludeFromSemantics: true,
                            message: stackedGuideOpen ? t.iptv.guideCollapse : t.iptv.guideExpand,
                            child: DsButton.icon(
                              variant: DsButtonVariant.ghost,
                              size: DsSize.sm,
                              semanticLabel: stackedGuideOpen ? t.iptv.guideCollapse : t.iptv.guideExpand,
                              onPressed: toggleGuide,
                              icon: DsIcon(stackedGuideOpen ? DsIcons.chevronUp : DsIcons.chevronDown, size: 16),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ColoredBox(
                        color: colors.canvas,
                        child: stackedGuideOpen
                            ? Padding(
                                padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s12, DsSpace.s12, 0),
                                child: IptvGuidePanel(
                                  channel: channel,
                                  catchup: _catchup,
                                  onCatchup: _playCatchup,
                                  onBackToLive: _open,
                                  docked: true,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
                // The zapper over the whole stacked page, not its stage: the
                // stage here is the picture alone, and the panel pinned
                // inside it stood about one channel row tall on a phone —
                // the list whose whole job is choosing a channel showing
                // barely a channel. Over the page it has the column's full
                // height, the way the docked arrangements give it theirs.
                if (_zapperOpen) _zapperOverlay(context, channel, foot: 0),
              ],
            ),
          );
        }

        final rounded = !bare && widget.embedded;
        final videoPane = ClipRRect(
          borderRadius: rounded ? BorderRadius.circular(theme.radii.card) : BorderRadius.zero,
          child: DecoratedBox(
            decoration: rounded
                ? DsBoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(theme.radii.card),
                    shadows: [DsShadow.innerRing(colors.border)],
                  )
                : BoxDecoration(color: bare ? OnVideoColors.ground : colors.canvas),
            // The picture fills the pane, the room's shape: the head capsule
            // names the channel and carries the guide's door, so the old
            // strip of one lone toggle is gone.
            child: stage,
          ),
        );

        final sidebarWidth = constraints.maxWidth >= 1200 ? 340.0 : 304.0;
        // Same rule as the stacked mobile branch: the channel strip sits
        // flush with the screen's bottom edge, and on a touch device wide
        // enough to reach this branch (landscape phones, portrait tablets)
        // the gesture bar would ride over it. Desktop insets are zero, so
        // the wrapper is a no-op there.
        return SafeArea(
          top: false,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: videoPane),
              AnimatedSize(
                // A panel's expand/collapse draws on the tone spring — the
                // accordion's rule; a bouncing sidebar reads as wobble.
                duration: PlMotion.of(context).tone,
                curve: PlMotion.of(context).toneCurve,
                alignment: AlignmentDirectional.centerStart,
                child: sidebarOpen
                    ? Padding(
                        padding: EdgeInsetsDirectional.only(start: widget.embedded ? DsSpace.s12 : 0),
                        child: SizedBox(
                          width: sidebarWidth,
                          child: DecoratedBox(
                            decoration: widget.embedded
                                ? DsBoxDecoration(
                                    color: colors.surface,
                                    borderRadius: BorderRadius.circular(theme.radii.card),
                                    shadows: [DsShadow.innerRing(colors.border)],
                                  )
                                : BoxDecoration(
                                    color: colors.surface,
                                    border: Border(left: BorderSide(color: colors.border)),
                                  ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(DsSpace.s16, DsSpace.s12, DsSpace.s8, DsSpace.s8),
                                  child: Row(
                                    spacing: DsSpace.s8,
                                    children: [
                                      DsIcon(DsIcons.calendarDays, size: 17, color: colors.accent),
                                      Expanded(
                                        child: Text(
                                          t.iptv.guideTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.typography.bodyStrong.copyWith(color: colors.text),
                                        ),
                                      ),
                                      DsButton.icon(
                                        variant: DsButtonVariant.ghost,
                                        size: DsSize.sm,
                                        semanticLabel: t.common.close,
                                        onPressed: () => setState(() => _guideSidebarOpen = false),
                                        icon: const DsIcon(DsIcons.x, size: 16),
                                      ),
                                    ],
                                  ),
                                ),
                                DsLine(color: colors.border),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s12, DsSpace.s12, 0),
                                    child: IptvGuidePanel(
                                      channel: channel,
                                      catchup: _catchup,
                                      onCatchup: _playCatchup,
                                      onBackToLive: _open,
                                      docked: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The status pill beside the channel's name in the head band: the
/// reference's ON AIR tag — an outlined pill in the accent that says the
/// programme is on now (or being replayed), and the same outline in the
/// picture's muted ink when the named programme has yet to start.
final class _HeaderStatusBadge extends StatelessWidget {
  const _HeaderStatusBadge({required this.label, required this.accent});

  /// The words, e.g. 正在播出 or 正在回看.
  final String label;

  /// Draws the accent outline: the programme is on air or replaying. The
  /// upcoming state keeps the muted ink so a live channel still stands out.
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    // The pill that says this is not the ordinary now — on air, or a replay
    // in progress — reads the over-video signal red: the theme's accent is
    // chosen against the app's panes, not against a picture of any colour.
    final ink = accent ? OnVideoColors.signal : OnVideoColors.inkMuted;
    return DsBadge(
      dot: false,
      label: Text(label),
      style: DsBadgeStyle(
        height: 18,
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6),
        background: OnVideoColors.clear,
        foreground: ink,
        borderColor: ink,
        borderRadius: BorderRadius.circular(5),
        textStyle: theme.typography.overline.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// The channel number being typed, over the picture's top edge: the digits,
/// and the channel they name so far when the lookup already answers.
final class _DigitOsd extends StatelessWidget {
  const _DigitOsd({required this.digits, this.channel});

  final String digits;
  final IptvChannel? channel;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    return DsSurface(
      decoration: DsBoxDecoration(
        color: OnVideoColors.coverDimHeavy,
        borderRadius: BorderRadius.circular(DsRadii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s20, vertical: DsSpace.s8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s12,
          children: [
            Text(
              digits,
              style: theme.typography.numeric(
                theme.typography.heading.copyWith(color: OnVideoColors.foreground, fontWeight: FontWeight.w600),
              ),
            ),
            Flexible(
              child: Text(
                channel?.entry.name ?? t.iptv.digitHint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                // The hint steps back to the tertiary ink; the channel the
                // digits already name reads in the full foreground.
                style: theme.typography.body.copyWith(
                  color: channel == null ? OnVideoColors.inkSubtle : OnVideoColors.foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A hair divider between the page header's verb clusters — its transport,
/// picture and capture groups — on the picture's own ink, where the theme's
/// border colour would not read.
final class _ClusterDivider extends StatelessWidget {
  const _ClusterDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 18,
      margin: const EdgeInsets.symmetric(horizontal: DsSpace.s4),
      color: OnVideoColors.inkHover,
    );
  }
}

/// The head's identity half, the room capsule's place: a glass pill at the
/// picture's top-left with the way back (the route page), the channel's
/// number and name over its programme line with the on-air badge, and the
/// heart. A press on the name opens the zapper — the door the channel list
/// walks through, and the same door the Left key opens.
final class _IptvCapsule extends StatelessWidget {
  const _IptvCapsule({
    required this.channel,
    required this.subtitle,
    required this.showNumber,
    required this.favourite,
    required this.onOpenZapper,
    this.onBack,
    this.onToggleGuide,
    this.onToggleFavourite,
  });

  final IptvChannel? channel;
  final ({String badge, String text, bool accent})? subtitle;
  final bool showNumber;
  final bool favourite;

  /// The way back; null on the embedded pane, whose escape belongs to the
  /// browser around it.
  final VoidCallback? onBack;

  /// Opens or folds the guide; null where the page's own board carries the
  /// fold line (the stacked phone layout).
  final VoidCallback? onToggleGuide;
  final VoidCallback? onToggleFavourite;
  final VoidCallback onOpenZapper;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final name = channel == null
        ? t.iptv.playerOpening
        : [if (showNumber && channel!.number != null) '${channel!.number}', channel!.entry.name].join(' · ');
    return LayoutBuilder(
      builder: (context, constraints) {
        // The name's room: the top-right tool pill (record, the small window,
        // the more door) shares this row, so the cap folds below 420 by that
        // pill's own extent — the pip chrome's measured nameMax rule. The
        // frame's copy left the pill for the picture's right edge, so the
        // reserve shrank with it. The capsule keeps the same top line as the
        // pill: the reserved extent is what keeps them apart, not a second
        // row.
        final compactStage = AdaptiveLayoutScope.of(context).area.size.width < LiveWindow.toolbar;
        final reserve = compactStage ? 168.0 : 0.0;
        final cap = (constraints.maxWidth - reserve).clamp(0, 420.0).toDouble();
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: cap),
          child: PlayerGlassPill(
            // A moderate corner, not the capsule arc: the facts line under the
            // name runs wide, and the pill's own round used to cut its words.
            radius: 10,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s3, DsSpace.s4, DsSpace.s3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s4,
                children: [
                  if (onBack != null) PlayerBarButton(label: t.common.back, icon: DsIcons.arrowLeft, onPressed: onBack),
                  if (onToggleGuide case final guide?)
                    PlayerBarButton(label: t.iptv.guideTitle, icon: DsIcons.calendarDays, onPressed: guide),
                  Flexible(
                    child: DsPressable(
                      semanticLabel: t.iptv.zapperOpen,
                      onPressed: onOpenZapper,
                      builder: (context, states, _) => Container(
                        padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s6, vertical: DsSpace.s3),
                        decoration: DsBoxDecoration(
                          color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                              ? OnVideoColors.inkHover
                              : null,
                          borderRadius: BorderRadius.circular(theme.radii.control(theme.sizes.sm)),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(
                                color: OnVideoColors.foreground,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (subtitle case final sub?)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: DsSpace.s6,
                                children: [
                                  _HeaderStatusBadge(label: sub.badge, accent: sub.accent),
                                  Flexible(
                                    child: Text(
                                      sub.text,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (onToggleFavourite case final toggle?)
                    DsPressable(
                      semanticLabel: favourite ? t.iptv.unfavouriteAction : t.iptv.favouriteAction,
                      onPressed: toggle,
                      builder: (context, states, _) {
                        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                        const ink = OnVideoColors.foreground;
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s4),
                          decoration: BoxDecoration(
                            // The room's follow language: an open invitation
                            // wears a faint white wash with the heart-plus; a
                            // kept one steps back onto the glass under a
                            // hairline.
                            color: favourite
                                ? OnVideoColors.inkHover
                                : OnVideoColors.foreground.withValues(alpha: 0.24),
                            borderRadius: BorderRadius.circular(DsRadii.pill),
                            border: Border.all(
                              color: lit
                                  ? OnVideoColors.foreground.withValues(alpha: 0.6)
                                  : favourite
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
                                favourite ? DsIcons.heart : DsIcons.heartPlus,
                                size: theme.sizes.iconXs,
                                color: ink,
                              ),
                              if (!compactStage)
                                Text(
                                  favourite ? t.iptv.unfavouriteAction : t.iptv.favouriteAction,
                                  style: theme.typography.caption.copyWith(color: ink, fontWeight: FontWeight.w600),
                                ),
                            ],
                          ),
                        );
                      },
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

/// The window-fullscreen caption: a slim drag band over the stage with the
/// way back and the window's own buttons — the room's strip, without which
/// a borderless window can neither be dragged nor closed from itself.
final class _IptvWindowCaption extends StatelessWidget {
  const _IptvWindowCaption({required this.title, required this.onBack});

  /// The channel's name, the band's middle.
  final String title;

  /// Leaves the mode; the band's arrow walks the same way out the Escape
  /// key and the cluster's verbs do.
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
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
                onPressed: onBack,
              ),
              const SizedBox(width: DsSpace.s8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsTheme.of(context).typography.caption.copyWith(color: ink),
                ),
              ),
              const WindowCaptionControls(height: 40, ink: ink),
              const SizedBox(width: DsSpace.s4),
            ],
          ),
        ),
      ),
    );
  }
}
