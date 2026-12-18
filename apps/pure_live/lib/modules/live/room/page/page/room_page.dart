import 'dart:async';
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart';
import 'package:live_device/live_device.dart';
import 'package:live_platform/live_platform.dart';
import 'package:live_sites/live_sites.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_core/media_core.dart' hide PlayerSurface;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/history/history.dart';
import 'package:pure_live/modules/live/recorder/repository/recording_repository.dart';
import 'package:pure_live/modules/live/recorder/repository/recording_task.dart';
import 'package:pure_live/modules/live/room/chat/messages/room_chat.dart';
import 'package:pure_live/modules/live/room/controller/room_controller.dart';
import 'package:pure_live/modules/live/room/more/room_more_menu.dart';
import 'package:pure_live/modules/live/room/page/chrome/room_chrome.dart';
import 'package:pure_live/modules/live/room/page/details/room_frame.dart';
import 'package:pure_live/modules/live/room/page/details/room_glass_card.dart';
import 'package:pure_live/modules/live/room/page/follow/room_follow.dart';
import 'package:pure_live/modules/live/room/page/layout/room_layout_mode.dart';
import 'package:pure_live/modules/live/room/page/page/room_page_follows.dart';
import 'package:pure_live/modules/live/room/page/player_surface/player_surface.dart';
import 'package:pure_live/modules/live/room/page/refresh_rate/room_refresh_rate.dart';
import 'package:pure_live/modules/live/room/page/screenshot/room_screenshot.dart';
import 'package:pure_live/modules/live/room/page/shortcuts/room_shortcuts.dart';
import 'package:pure_live/modules/live/room/page/status/room_status.dart';
import 'package:pure_live/modules/live/room/panels/room_panel.dart';
import 'package:pure_live/modules/live/room/player/floating/floating_room_player.dart';
import 'package:pure_live/modules/live/room/player/playlist/room_playlist.dart';
import 'package:pure_live/modules/live/room/player/sleep_timer/sleep_timer.dart';
import 'package:pure_live/modules/live/room/player/switcher/room_switcher.dart';
import 'package:pure_live/modules/live/room/player/switcher/room_switcher_panel.dart';
import 'package:pure_live/shared/navigation/room_seed.dart';
import 'package:pure_live/shared/shared.dart';

export '../layout/room_layout_mode.dart';

part 'room_page_bar.dart';
part 'room_page_hero.dart';
part 'room_page_layouts.dart';
part 'room_page_lifecycle.dart';

/// Which composition a room page wears. The immersive full-bleed surface is a
/// handheld shape; a desktop window keeps its bar, page inset and workspace.
enum RoomSurfaceKind { handheld, desktop, tv }

RoomSurfaceKind roomSurfaceKindOf(FormFactor formFactor) => switch (formFactor) {
  FormFactor.phone || FormFactor.tablet => RoomSurfaceKind.handheld,
  FormFactor.tv => RoomSurfaceKind.tv,
  _ => RoomSurfaceKind.desktop,
};

/// The live room: media_core's picture with the app's control layer over it.
///
/// Handhelds own the full-bleed surfaces: portrait fills the page with the
/// picture and overlays identity and messages; landscape keeps a compact
/// identity strip above the picture and a message strip below it. Desktop
/// windows keep the bar and a docked workspace around a rounded stage. Fullscreen,
/// window fullscreen and PiP hand the page to the picture through media_core's
/// presentation drivers; TV keeps its focus-driven floating chat column.
final class RoomPage extends ConsumerStatefulWidget {
  /// The room to open, by platform and room id.
  const RoomPage({required this.platform, required this.roomId, this.room, super.key});

  /// The room's platform id.
  final String platform;

  /// The room's platform room id.
  final String roomId;

  /// The card the room was opened from, when the opener had it in hand: the
  /// page draws the title and cover from it while the detail request runs.
  final LiveRoom? room;

  @override
  ConsumerState<RoomPage> createState() => _RoomPageState();
}

final class _RoomPageState extends ConsumerState<RoomPage> with WidgetsBindingObserver, RouteAware {
  Timer? _slowTimer;

  /// The room the slow clock above was armed for: a same-page switch leaves
  /// the previous room's timer standing, and the new room starts honest.
  (String, String)? _slowRoomRef;

  /// The presentation controller and player in hand, kept so the page's
  /// disposal can leave a fullscreen or a small window even when the viewer
  /// left by a route pop rather than the room's own controls.
  RoomPresentationController? _presentationController;
  PlayerId? _player;

  // Riverpod refuses `ref` once the element is defunct, and State.dispose()
  // runs exactly there: the leaving page says its goodbyes through
  // notifiers captured while it was alive.
  late final RoomController _roomNotifier;
  late final RoomImmersiveController _immersiveNotifier;
  late final RoomPlaylistController _playlistNotifier;
  late final SleepTimerController _sleepTimerNotifier;

  /// The room's side panels (details, sleep timer): one at a time, hosted
  /// by the page through [RoomPanelScope].
  final RoomPanelController _panels = RoomPanelController();
  RoomPanelKind? _openPanelKind;

  /// The window-level navigator, captured while the page can still look
  /// its ancestors up: the panel routes live there, and the sweep on open
  /// and close has to reach them after dispose-time lookups are gone.
  NavigatorState? _rootNav;

  /// The screen wakelock while the picture plays: a live room is watched,
  /// not read, and the display should not sleep under it.
  final ScreenAwakeService _screenAwake = const PlatformScreenAwakeService();
  bool _screenHeld = false;

  /// The phone's orientation while the room is system-fullscreen
  /// (POR-04's policy target); inert on desktop.
  final ScreenOrientationService _screenOrientation = const PlatformScreenOrientationService();

  /// Whether the Android small window is armed for the next leave, and the
  /// size it was armed for (arming is a channel call per change, not per
  /// frame).
  bool _floatingArmed = false;
  Size? _floatingArmedSize;

  /// Whether the last arm was refused for a missing grant. While it stands
  /// the page stops re-asking every build — the grant's own callback (see
  /// [_onFloatingWindowPermitted]) clears it, and that rebuild arms again.
  bool _floatingArmRefused = false;

  /// Whether this visit already handled the auto-fullscreen preference: the
  /// room asks once, when its stream first plays, and a later exit stays.
  bool _autoFullscreenDone = false;

  /// Whether the page is showing its portrait full-screen surface.
  bool _portraitFullscreen = false;

  /// Whether the immersive room is showing its clean screen: the overlay
  /// chat and the composer bar give way to the picture alone, and a pill at
  /// the picture's side takes them back.
  bool _cleanScreen = false;

  /// Whether the cinema landscape room (phone/tablet held sideways) has its
  /// translucent right chat drawer open.
  bool _landscapeChatOpen = false;

  /// Whether the fullscreen room's chat overlay is open.
  bool _fullscreenChatOpen = false;

  /// Whether a room switch from the portrait full screen is in flight; the
  /// page keeps its surface while the next room opens on the same controller.
  bool _switchingPortraitRoom = false;

  /// The room the viewer swiped to, kept in the portrait surface even when
  /// its stream is landscape (the reference's ambient surface).
  String? _portraitSwipeTarget;

  /// The room this page shows; the source list is cleared on the way out.
  String _currentRoomKey = '';

  /// The auto-fullscreen preference this open started with; flipping it
  /// mid-room applies to the next room, as in the reference.
  bool _autoFullscreenArmed = false;

  /// The Android background-playback gate and the room it paused.
  BackgroundPlaybackGate? _backgroundGate;
  String? _backgroundPausedKey;

  /// Whether this route pop hands the live handle to the app-level floating
  /// player instead of stopping the room.
  bool _leaveToFloating = false;

  /// Whether the room would float on a leave, as build last laid the
  /// scope-sourced facts down: the float setting, the window-close slot and
  /// a normal presentation. Dispose reads this instead of ref — the element
  /// is defunct there and Riverpod refuses the read.
  bool _floatsEligible = false;

  /// The playback facts build last saw (the room watch carries both), kept
  /// for dispose's float decision for the same reason [_floatsEligible]
  /// exists: the notifier's `state` is protected to the controller, and ref
  /// is gone by then.
  bool _roomHandleAlive = false;
  bool _roomPlaying = false;

  /// Whether the room is being stopped by a small window's ✕. That close
  /// leaves the route like any other pop, so without this the page would read
  /// the still-playing room as a leave and hand it to the floating player.
  bool _closingRoom = false;

  /// Whether a leave's pop is already in flight. The navigator stays locked
  /// for the whole exit transition, so a second leave inside it — a double
  /// press on the back verb, a held Escape — would pop into the locked
  /// navigator and assert. One leave wins; the page is going away either way.
  bool _leaving = false;

  /// Whether going to the background applied audio-only, so the return
  /// lifts it again (V5-21). The apply guard only fires for a room that was
  /// *not* audio-only, so the restore is unconditional — there is no prior
  /// mode to remember.
  bool _backgroundAudioOnlyApplied = false;
  bool _backgroundDanmakuPaused = false;

  /// The page's shortcut holder. CallbackShortcuts answers only to a focus
  /// inside its subtree, and a mode transition (the chrome swapping under a
  /// window fullscreen, the driver resizing a system fullscreen) can leave
  /// the focus nowhere in this page at all — the keys then read as dead. The
  /// holder is named so [_keepPageFocus] can re-arm it.
  final FocusNode _shortcutFocus = FocusNode(debugLabel: 'room page shortcuts');

  /// Re-arms the shortcut holder when the focus has wandered off this page
  /// entirely. A focus inside the page — a field, a bar control — is left
  /// exactly where it is.
  void _keepPageFocus() {
    if (_shortcutFocus.hasFocus) return;
    if (!mounted) return;
    _shortcutFocus.requestFocus();
  }

  /// Whether the room was paused by closing the picture-in-picture window,
  /// so returning to the app can resume it (V5-23).
  bool _pausedByPipClose = false;
  bool _appInForeground = true;
  bool _pipWasActive = false;
  StreamSubscription<bool>? _pipSubscription;

  /// The route this page asked the observer about, so a theme change does not
  /// subscribe it twice.
  ModalRoute<void>? _observedRoute;

  /// The window's observer, kept for `dispose` where the provider scope may
  /// already be gone.
  RouteObserver<ModalRoute<void>>? _routeObserver;

  /// The stage's floor while the chat column is dragged wide: at the wide
  /// layout's own edge the column tops out under its 520 px cap rather than
  /// squeezing the picture into a strip.
  static const double _wideStageFloor = 420;

  /// The strips the picture's own top bar and control bar take at its edges.
  /// The TV's glass column starts and ends clear of them, so neither the
  /// bars nor what rises from them (a picker's catalogue) ever lands on the
  /// chat's words.
  ///
  /// Both follow the bars' own geometry rather than a look: the top is the
  /// presentation pill the strip keeps in-page (8 px of padding + a 32 px
  /// control + the pill's own air), since C7 left the identity in the page
  /// header; the bottom is the control bar's padding (8 + 8) plus one row of
  /// 32 px buttons — the live progress line C3 removed used to add 10 of them.

  /// The player's own identity across the page's layout branches: normal,
  /// immersive (fullscreen/window fullscreen/PiP) and the portrait surface
  /// all embed the same [PlayerSurface] state, so a mode switch reparents
  /// the subtree instead of tearing the video texture down and back.
  final GlobalKey _playerKey = GlobalKey();

  /// The keyboard's hand to the surface's adjustment readout: the arrows'
  /// volume steps flash the same HUD the picture's drag and wheel use.
  final PlayerSurfaceHud _surfaceHud = PlayerSurfaceHud();
  final PlayerControlsLock _controlsLock = PlayerControlsLock();

  /// Unique ownership token for this page instance, preventing an outgoing
  /// page's `dispose()` from tearing down an incoming replacement room.
  final Object _pageToken = Object();

  @override
  void initState() {
    super.initState();
    _roomNotifier = ref.read(roomProvider.notifier)..claimPage(_pageToken);
    _immersiveNotifier = ref.read(roomImmersiveProvider.notifier);
    _playlistNotifier = ref.read(roomPlaylistProvider.notifier);
    _sleepTimerNotifier = ref.read(sleepTimerProvider.notifier);
    WidgetsBinding.instance.addObserver(this);
    _panels.addListener(_onRoomPanelChanged);
    _currentRoomKey = '${widget.platform.trim().toLowerCase()}:${widget.roomId.trim()}';
    // A new room page supersedes any older floating handoff; open() below
    // tears the old handle down.
    FloatingRoomPlayer.hide();
    // This page owns the sleep timer from here: a countdown left by the room
    // the route replaced would keep running and pause this room — one its
    // viewer never set a timer on. The ASMR arm below re-arms its own.
    // Both arms write the provider's `state`, and initState runs while the
    // tree is building — Riverpod refuses a provider write from inside one
    // (the five sibling player pages defer the same reset with Timer.run).
    // `setOnFire` below is a plain field write, so only the arms wait out the frame.
    _writeAfterFrame(() {
      if (!mounted) return;
      _sleepTimerNotifier.start(null);
      // ASMR mode auto-arms the sleep timer with the chosen duration on
      // Android; the room itself starts audio-only in RoomController.open.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final settings = ref.read(playbackSettingsProvider);
        if (settings.asmrSleepMode) {
          _sleepTimerNotifier.start(settings.asmrSleepMinutes);
        }
      }
    });
    // The sleep timer must stop this room, not some global notion of one.
    ref.read(sleepTimerProvider.notifier).setOnFire(_onSleepFire);
    _autoFullscreenArmed = ref.read(playbackSettingsProvider).fullscreenDefault;
    _backgroundGate = BackgroundPlaybackGate(
      backgroundEnabled: () => ref.read(playbackSettingsProvider).backgroundPlay,
      shouldPause: () {
        // A sleep session asked the room to keep playing until its timer.
        if (ref.read(sleepTimerProvider).endsAt != null) return false;
        final room = ref.read(roomProvider);
        final presentation = ref.read(roomPresentationProvider);
        return room.playback.playing && presentation != PresentationMode.pip;
      },
      pause: () async {
        _backgroundPausedKey = ref.read(roomProvider).room?.ref.identityKey;
        await ref.read(roomProvider.notifier).pause();
      },
      canResume: () {
        final key = _backgroundPausedKey;
        if (key == null) return false;
        final room = ref.read(roomProvider);
        return room.handle != null && room.room?.ref.identityKey == key && !room.playback.playing;
      },
      resume: () async {
        _backgroundPausedKey = null;
        await ref.read(roomProvider.notifier).togglePlayPause();
      },
    );
    // The room never opens from inside its own build; the page asks. The
    // card the opener passed (or the seed a room window left on the shared
    // shelf) is the page's first frame; the detail request replaces it.
    final seed = widget.room ?? takeRoomSeed(widget.platform, widget.roomId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_roomNotifier.ownsPage(_pageToken)) return;
      unawaited(_roomNotifier.open(platform: widget.platform, roomId: widget.roomId, known: seed));
    });
    // A PiP window closed while the app is away means "stop", when the
    // setting says so; the system ends the window without a lifecycle event.
    _pipSubscription = ref
        .read(pipDriverProvider)
        .onPipChanged
        .listen(
          _onPipChanged,
          onError: (Object _) {
            // A driver stream that dies would otherwise cancel this
            // subscription for good and silently retire the pause-on-close
            // pair for the rest of the visit (the changes mirrors' rule).
          },
        );
    // The Android small window takes the screen when the app is left; the
    // room's floating player is what fills it.
    FloatingOverlay.listen();
    FloatingOverlay.active.addListener(_onFloatingWindowChanged);
    FloatingOverlay.permitted.addListener(_onFloatingWindowPermitted);
  }

  /// The sheet's pill: the room's own full screen, routed by the picture's
  /// shape — the fullscreen verb follows the frame. A portrait stream takes
  /// the portrait full-screen surface (its chat door and its swipe list
  /// live there); a landscape one takes the system's own fullscreen, the
  /// shape the verb has always meant.
  void _enterFullscreen() {
    final state = ref.read(roomProvider);
    final handle = state.handle;
    if (handle == null) return;
    final layout = PlaybackLayout.fromFacts(
      facts: AdaptiveLayoutScope.of(context),
      device: ref.read(adaptiveDeviceProvider),
      mediaAspectRatio: _pictureRatio(state.handle, state.mediaAspectRatio),
    );
    if (layout.isPortraitMedia) {
      _setPortraitFullscreen(true);
      return;
    }
    unawaited(_toggleSystemFullscreen());
  }

  /// The system's own fullscreen, unconditionally: the F11 verb. It keeps
  /// the platform's orientation and status-bar behaviour even for a portrait
  /// stream, while F and the on-screen full-screen button follow the frame.
  void _enterSystemFullscreen() {
    if (ref.read(roomProvider).handle == null) return;
    unawaited(_toggleSystemFullscreen());
  }

  Future<void> _toggleSystemFullscreen() async {
    final handle = ref.read(roomProvider).handle;
    if (handle == null) return;
    final presentation = ref.read(roomPresentationProvider.notifier);
    final entering = ref.read(roomPresentationProvider) != PresentationMode.fullscreen;
    final accepted = await presentation.toggleFullscreenResult(handle.id);
    if (!accepted && entering && mounted) {
      showDsToast(context: context, title: context.t.room.fullscreenFailed);
    }
  }

  /// The fullscreen verb as a toggle, for F, the bar's button and the
  /// picture's double tap: out of the portrait surface first, out of the
  /// system's fullscreen next, and into the one the picture's shape asks
  /// for last.
  void _toggleFullscreenVerb() {
    if (_portraitFullscreen) {
      _setPortraitFullscreen(false);
      return;
    }
    final state = ref.read(roomProvider);
    final handle = state.handle;
    if (handle == null) return;
    final mode = ref.read(roomPresentationProvider);
    if (mode == PresentationMode.fullscreen || mode == PresentationMode.windowFullscreen) {
      unawaited(_toggleSystemFullscreen());
      return;
    }
    _enterFullscreen();
  }

  /// Shows or leaves the portrait full-screen surface and publishes it: the
  /// route's chrome hides the window strip while this page owns the window,
  /// exactly as it does for fullscreen, and the page's own layout is the only
  /// thing that can know.
  void _setPortraitFullscreen(bool value) {
    if (_portraitFullscreen == value) return;
    if (mounted) {
      setState(() => _portraitFullscreen = value);
    } else {
      _portraitFullscreen = value;
    }
    try {
      ref.read(roomImmersiveProvider.notifier).set(value: value);
    } on Object {
      // The window's container is already gone with the page.
    }
  }

  /// The timer fired: pause the stream (never resume a paused room) and say
  /// so.
  void _onSleepFire() {
    unawaited(ref.read(roomProvider.notifier).pause());
    if (mounted) {
      showDsToast(context: context, title: context.t.player.sleepDone);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rootNav = Navigator.of(context, rootNavigator: true);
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
  void didPop() {
    if (_shouldFloatOnExit) _leaveToFloating = true;
  }

  @override
  void didPopNext() {
    // Fully uncovered again: the player page that covered this one took the
    // fire slot down with it, and this page owns the timer's fire from here
    // (a callback registration only — no countdown rides on it).
    if (mounted) _sleepTimerNotifier.setOnFire(_onSleepFire);
  }

  /// Whether this leave should hand the live handle to the floating player.
  /// A room window's own close, a fullscreen/PiP exit and an already stopped
  /// room are not handoffs.
  bool get _shouldFloatOnExit {
    final room = ref.read(roomProvider);
    return !_closingRoom &&
        ref.read(playbackSettingsProvider).floatPlay &&
        room.playback.playing &&
        room.handle != null &&
        ref.read(roomLeaveProvider) == null &&
        ref.read(roomPresentationProvider) == PresentationMode.normal;
  }

  /// Whether the page's disposal should hand the live handle to the floating
  /// player. The pop paths decide in `didPop` and `leave` — but the shell's
  /// own navigation (a sidebar `go` to another module or another room) takes
  /// this route away without a pop: Flutter completes and disposes the page
  /// straight off and `didPop` never runs, so this getter re-asks the same
  /// facts for that leave. It reads fields only — by dispose the element is
  /// defunct and Riverpod refuses every ref read — failing closed whenever
  /// the facts say the room is no longer there to hand off.
  bool get _floatsOnDispose {
    // ref is defunct by the time dispose runs — Riverpod refuses the read,
    // and every bare read here used to throw, which is how the handoff died
    // (loudly first, then silently behind the guard's try). This re-asks the
    // facts from fields only: the flag didPop/leave decided while the page
    // lived, and the snapshots build laid down (the scope facts and the
    // playback facts of the last frame it drew).
    if (_leaveToFloating) return _roomHandleAlive;
    if (_closingRoom || !_floatsEligible) return false;
    return _roomPlaying && _roomHandleAlive;
  }

  @override
  void dispose() {
    final isCurrentOwner = _roomNotifier.ownsPage(_pageToken);
    _controlsLock.dispose();
    // The page may be destroyed while it fills the window; the next route
    // must get its window strip back.
    if (isCurrentOwner) {
      _writeAfterFrame(() => _immersiveNotifier.set(value: false));
    }
    _writeAfterFrame(() => _playlistNotifier.clearIfCurrent(_currentRoomKey));
    if (_openPanelKind != null) {
      _rootNav?.popUntil((route) => !isRoomPanelRoute(route));
      _openPanelKind = null;
    }
    _panels
      ..removeListener(_onRoomPanelChanged)
      ..dispose();
    _shortcutFocus.dispose();
    _routeObserver?.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_pipSubscription?.cancel() ?? Future<void>.value());
    _pipSubscription = null;
    FloatingOverlay.active.removeListener(_onFloatingWindowChanged);
    FloatingOverlay.permitted.removeListener(_onFloatingWindowPermitted);
    // The page that owned the arm is going; a room kept in the floating
    // player arms nothing until it opens a page again.
    _floatingArmed = false;
    if (isCurrentOwner && FloatingOverlay.supported) unawaited(FloatingOverlay.disarm());
    _backgroundGate?.dispose();
    _backgroundGate = null;
    _slowTimer?.cancel();
    if (isCurrentOwner) {
      unawaited(_screenAwake.disable().catchError((Object _) {}));
      // The fire slot is one callback on the app-scope timer, and a room
      // page this one was replaced by arms its own before this late dispose
      // runs: only take the slot down when it still holds this page's word.
      if (_sleepTimerNotifier.isOnFire(_onSleepFire)) {
        _sleepTimerNotifier.setOnFire(null);
      }
      _writeAfterFrame(() => _sleepTimerNotifier.start(null));
    }
    // The handoff needs a living room: a window closed a moment ago (its
    // close already emptied the state) still reads as `canShow` through its
    // leftover overlay entry, and a show() against that would return true
    // over an empty shell while the room behind the pages plays on.
    // Every decision here is field-based: `_floatsOnDispose` folds the
    // handle liveness in, so the chain carries no read at all — a bare
    // `ref.read` in dispose throws (the element is defunct there), which is
    // exactly how the handoff used to die.
    if (isCurrentOwner && _floatsOnDispose && FloatingRoomPlayer.canShow) {
      // The room controller outlives this page; the overlay takes over its
      // handle until the viewer closes or re-enters the room. A handoff
      // that did not land (a same-frame hide won, the host is gone) stops
      // the room here instead of leaving it playing behind the pages.
      final controller = _presentationController;
      final player = _player;
      unawaited(
        FloatingRoomPlayer.show().then((shown) async {
          if (shown) return;
          await _roomNotifier.close();
          if (controller != null && player != null) await controller.exit(player);
        }),
      );
    } else if (isCurrentOwner) {
      // Leaving the route stops the stream rather than keeping it behind
      // the next page.
      unawaited(_roomNotifier.closeFromPage(expectedKey: _currentRoomKey, pageToken: _pageToken));
      final controller = _presentationController;
      final player = _player;
      if (controller != null && player != null) {
        _writeAfterFrame(() => unawaited(controller.exit(player)));
      }
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) _appInForeground = false;
    if (state == AppLifecycleState.resumed) _appInForeground = true;
    _backgroundGate?.handleLifecycle(state);
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _applyBackgroundAudioOnly();
      _pauseBackgroundDanmaku();
    }
    if (state == AppLifecycleState.resumed) {
      _restoreBackgroundAudioOnly();
      _resumeBackgroundDanmaku();
      _resumeAfterPipClose();
      // The viewer may have granted "display over other apps" while away.
      unawaited(FloatingOverlay.refresh());
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    // The Android small window shows the room through its floating player;
    // the page behind it would only be laid out for the window's few hundred
    // pixels and draw underneath it.
    if (FloatingOverlay.active.value) return const ColoredBox(color: kPlayerStageColor);
    final t = context.t;
    // The skeleton answers to three facts only — the handle, whether the
    // stream plays, and which room it is. Everything else the state carries
    // (the tick, the catalogue, the chat) is the picture's and the panels'
    // to watch, so their streams stop rebuilding this layout.
    final (handle, playing, roomIdentity, reportedRatio) = ref.watch(
      roomProvider.select(
        (state) => (state.handle, state.playback.playing, state.room?.ref.identityKey, state.mediaAspectRatio),
      ),
    );
    // The dispose-time float decision reads no ref; park what this frame saw.
    _roomHandleAlive = handle != null;
    _roomPlaying = playing;
    final device = ref.watch(adaptiveDeviceProvider);
    final adaptiveFacts = AdaptiveLayoutScope.of(context);
    final windowSize = adaptiveFacts.window.size;
    final pictureRatio = _pictureRatio(handle, reportedRatio);
    // Declares the playing line's frame rate to the display while this page
    // exists; disposing the page releases it.
    ref.watch(roomRefreshRateProvider);
    _syncScreenWake(playing && ref.watch(keepScreenOnProvider));
    final presentation = ref.watch(roomPresentationProvider);
    _maybeAutoFullscreen(presentation);
    // The dispose-time float decision reads no ref (the element is defunct
    // there and Riverpod refuses the read), so build lays the scope-sourced
    // facts down while they are legal: the setting, the window-close slot
    // and the presentation the room would float from.
    _floatsEligible =
        ref.watch(playbackSettingsProvider.select((settings) => settings.floatPlay)) &&
        ref.read(roomLeaveProvider) == null &&
        presentation == PresentationMode.normal;
    _syncFloatingWindowArm(
      screen: windowSize,
      // The room must be what the viewer sees: leaving the app from settings
      // or a dialog pushed over the room is not leaving the room.
      onTop: ModalRoute.of(context)?.isCurrent ?? true,
      autoSmallWindow: ref.watch(playbackSettingsProvider.select((settings) => settings.autoPipOnLeave)),
      floating: ref.watch(floatingWindowSettingsProvider),
    );
    // POR-04: the orientation policy is asked once per entry into system
    // fullscreen — the driver's own exit path puts the lock back to the
    // side the device was held in.
    ref.listen(roomPresentationProvider, (previous, next) {
      if (next == PresentationMode.fullscreen && previous != PresentationMode.fullscreen) {
        // Any fullscreen entry — the viewer's own hand included — is the
        // auto-fullscreen's job done. The latch only lives in the auto path,
        // so a room where the viewer fullscreened first kept it armed and the
        // next rebuild fired a toggle into the just-entered fullscreen:
        // racing the exit click, the window bounced between sizes and the
        // exit landed on a half-transitioned layout.
        _autoFullscreenDone = true;
        _applyFullscreenOrientation();
      }
      if (next != PresentationMode.normal && _portraitFullscreen) {
        _setPortraitFullscreen(false);
      }
      if (next != PresentationMode.fullscreen && next != PresentationMode.windowFullscreen) {
        _fullscreenChatOpen = false;
      }
      // A mode change rebuilds the chrome under the picture (the window
      // fullscreen's caption column, the system fullscreen's frameless
      // window) and the keyboard's focus can fall out of the page with it —
      // the shortcuts, Escape first among them, then read as dead. Re-arm
      // the holder once the new chrome has laid itself out.
      if (previous != next) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _keepPageFocus();
        });
      }
    });
    // What the room says about a login (a Bilibili connection that only sees
    // masked names, a Twitch cookie the server refused): the controller has
    // no context to toast with, so the visible page carries its hints.
    ref.listen(roomHintProvider, (previous, next) {
      if (next == null || previous?.id == next.id) return;
      showDsToast(context: context, title: next.text, status: DsStatus.warning);
    });
    final colors = DsTheme.colorsOf(context);
    // A TV remote uses the arrows to move focus and its own volume keys
    // for sound; a desktop keyboard keeps the arrows on the volume.
    final surfaceKind = roomSurfaceKindOf(device.formFactor);
    final tv = surfaceKind == RoomSurfaceKind.tv;
    final handheld = surfaceKind == RoomSurfaceKind.handheld;
    // Only a real touch device inherits the phone's immersive shapes. A
    // desktop window — however narrow — keeps its bar and workspace.
    final tabletSized = handheld && isTabletSized(windowSize);
    final phone =
        handheld && (windowSize.width < kPlaybackCompactBreakpoint || windowSize.height < kPlaybackLandscapeMaxHeight);
    // The machine resolves both axes once and the page's branches read it —
    // the policy table's whole point (P1's fold): a phone held sideways in a
    // short window takes the landscape arrangement before any width is asked
    // (the compact height wins over the wide breakpoint), and the wide
    // arrangement is the wide class minus that sideways take.
    final roomLayout = PlaybackLayout.fromFacts(facts: adaptiveFacts, device: device, mediaAspectRatio: pictureRatio);
    final wideWindow = tabletSized || roomLayout.windowClass == PlaybackWindowClass.wide;

    /// T 键与栏上按钮共用：宽屏把聊天列收起/展开——收起时回到列（必要时
    /// 从弹幕流切回），开着时收起。一个方向一对动作，不再是单程门。
    void toggleChatColumn() {
      ref.read(roomSwitcherDockedProvider.notifier).close();
      final opening = ref.read(chatCollapsedProvider);
      if (opening) {
        unawaited(ref.read(chatCollapsedProvider.notifier).set(value: false));
      } else {
        unawaited(ref.read(chatCollapsedProvider.notifier).set(value: true));
      }
    }

    _watchSlow();
    final presentationController = ref.read(roomPresentationProvider.notifier);
    _presentationController = presentationController;
    _player = handle?.id;
    // Fullscreen and the desktop compact window take the app's window and
    // lay out the bare picture. A phone's picture-in-picture is the system's
    // window over the app, so this page keeps the layout it had.
    final ownsWindow = presentationController.modeOwnsWindow(presentation);

    /// The picture bar's gear asks the chat panel for its settings body. The
    /// panel answers on its own build; the page's part of the ask is making
    /// the chat face visible first — a folded column or a stream gives way to
    /// the column, the immersive room slides its drawer out, the TV's
    /// floating column unfolds. The stacked rooms carry the panel always, so
    /// a narrow window has nothing to open.
    /// The back arrow and Escape: leave the presentation mode while one
    /// holds the page, otherwise leave the room — where "leave" is the
    /// host's verb: a route pop in the app, a window close in a room window.
    void leave() {
      if (_portraitFullscreen) {
        _setPortraitFullscreen(false);
        return;
      }
      final player = handle?.id;
      final mode = ref.read(roomPresentationProvider);
      if (mode == PresentationMode.windowFullscreen && player != null) {
        unawaited(presentationController.toggleWindowFullscreen(player));
      } else if (ownsWindow && player != null) {
        unawaited(presentationController.exit(player));
      } else if (ref.read(roomLeaveProvider) case final closeWindow?) {
        // A room window's native close may take the view away before this
        // page's dispose runs; stop the room first so its sound cannot
        // outlive the window.
        unawaited(_roomNotifier.close());
        unawaited(closeWindow());
      } else if (context.canPop()) {
        if (_leaving) return;
        _leaving = true;
        if (_shouldFloatOnExit) _leaveToFloating = true;
        context.pop();
      } else {
        if (_shouldFloatOnExit) _leaveToFloating = true;
        context.go(RouteNames.popular);
      }
    }

    /// Stops the room from a compact window: leave the mode, then leave the
    /// room itself. The window's close button means "I am done watching",
    /// where the back arrow means "put the page back".
    void closeRoom() {
      _closingRoom = true;
      final player = handle?.id;
      if (player != null) unawaited(presentationController.exit(player));
      if (ref.read(roomLeaveProvider) case final closeWindow?) {
        unawaited(_roomNotifier.close());
        unawaited(closeWindow());
      } else if (context.canPop()) {
        if (_leaving) return;
        _leaving = true;
        context.pop();
      } else {
        context.go(RouteNames.popular);
      }
    }

    // F enters/leaves fullscreen, Escape leaves the mode (or, in the page's
    // own layout, the room), Space plays and pauses. A focused text field
    // consumes the keys first, so the composer never flips the playback.
    void nudgeVolume(double delta) {
      if (handle == null) return;
      final next = (handle.volume + delta).clamp(0.0, 1.0);
      _surfaceHud.show(next);
      unawaited(ref.read(roomProvider.notifier).setVolume(next));
    }

    // The arrows take the wheel's step (the 画质与音频 setting); watching it
    // keeps the bindings honest after a change.
    final volumeStep = ref.watch(playbackSettingsProvider.select((settings) => settings.volumeWheelStepPercent)) / 100;

    final viewport = adaptiveFacts.area.size.width > 0 && adaptiveFacts.area.size.height > 0
        ? adaptiveFacts.area.size
        : windowSize;
    final layoutMode = resolveRoomLayoutMode(
      formFactor: device.formFactor,
      width: viewport.width,
      height: viewport.height,
      mediaAspectRatio: pictureRatio,
      portraitFullscreen: _portraitFullscreen,
    );

    // One table feeds the keys this page answers to and the `?` help sheet:
    // a line the sheet shows is a key that works. Its conditions are the
    // same ones the verbs run under — a TV remote keeps the arrows on focus,
    // a narrow window has no chat column to fold, and a backend without a
    // capture route has no frame to save.
    final shortcuts = roomShortcutBindings(
      t,
      tv: tv,
      chatColumn: (tv || layoutMode == RoomLayoutMode.theaterWorkspace) && wideWindow,
      canCaptureScreenshot: handle?.canCaptureScreenshot ?? false,
    );
    VoidCallback shortcutAction(RoomShortcutAction action) {
      final verb = switch (action) {
        RoomShortcutAction.playPause => () => unawaited(ref.read(roomProvider.notifier).togglePlayPause()),
        RoomShortcutAction.fullscreen => _toggleFullscreenVerb,
        RoomShortcutAction.systemFullscreen => _enterSystemFullscreen,
        RoomShortcutAction.leave => leave,
        RoomShortcutAction.volumeUp => () => nudgeVolume(volumeStep),
        RoomShortcutAction.volumeDown => () => nudgeVolume(-volumeStep),
        RoomShortcutAction.mute => () => unawaited(
          ref.read(roomProvider.notifier).setMuted(value: !ref.read(roomProvider).muted),
        ),
        RoomShortcutAction.chatColumn => toggleChatColumn,
        // A frame of the stream, for when it misbehaves.
        RoomShortcutAction.screenshot => () {
          final handle = ref.read(roomProvider).handle;
          if (handle == null || !handle.canCaptureScreenshot) return;
          unawaited(takeRoomScreenshot(context, ref, handle));
        },
        RoomShortcutAction.retry => () => unawaited(ref.read(roomProvider.notifier).retry()),
        RoomShortcutAction.help => () => unawaited(showRoomShortcuts(context, shortcuts)),
      };
      if (action == RoomShortcutAction.leave || action == RoomShortcutAction.help) return verb;
      // The lock mutes the keyboard the way the surface mutes the wheel, the
      // drag and the tap: a viewer who locked the picture reached across
      // neither. Only leaving the room and the shortcuts' own help stay
      // live. The check sits inside the returned verb — the page does not
      // rebuild on lock flips, so a check at map-build time would leave a
      // locked page's keys live and a later unlock dead until the next
      // unrelated rebuild.
      return () {
        if (_controlsLock.value) return;
        verb();
      };
    }

    final keys = <ShortcutActivator, VoidCallback>{
      for (final binding in shortcuts)
        for (final activator in binding.keys)
          // A character key stands down while the viewer types in the chat
          // field, or the matched shortcut would mark the key handled and
          // the letter would never land in the message. Escape keeps its
          // way out from under the field.
          binding.action == RoomShortcutAction.leave ? activator : NotWhileEditingActivator(activator): shortcutAction(
            binding.action,
          ),
    };

    final swipeSwitch = ref.watch(portraitSwipeSwitchProvider);
    final roomKey = roomIdentity ?? '';
    // A source that rotates back to landscape leaves the portrait surface,
    // unless the viewer swiped to it: the reference keeps that room on the
    // portrait surface (ambient) while the list still has neighbours. The
    // post-frame callback keeps setState out of build.
    final keepPortrait = swipeSwitch && _portraitSwipeTarget == roomKey;
    if (_portraitFullscreen && handle != null && !keepPortrait && !_switchingPortraitRoom && pictureRatio >= 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _portraitFullscreen) _setPortraitFullscreen(false);
      });
    }
    final chatCollapsed = ref.watch(chatCollapsedProvider);

    void openMiniWindow() {
      if (!_roomHandleAlive || FloatingOverlay.active.value) return;
      if (!FloatingRoomPlayer.canShow || ref.read(roomLeaveProvider) != null) {
        showDsToast(context: context, title: t.common.miniWindowUnavailable, status: DsStatus.warning);
        return;
      }
      _leaveToFloating = true;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(RouteNames.popular);
      }
    }

    void openMore({bool immersive = false, bool onSurfaceVerbs = false}) => unawaited(
      showRoomMore(
        context,
        shortcuts: shortcuts,
        cleanScreen: immersive ? _cleanScreen : null,
        onCleanScreen: immersive ? (value) => setState(() => _cleanScreen = value) : null,
        controlsLocked: _controlsLock.value,
        onToggleControlsLock: _controlsLock.toggle,
        // The portrait room floats the capture and the lock at the picture's
        // right-middle edge; its menu then carries neither row again.
        captureAndLockOnSurface: onSurfaceVerbs,
        tileSheet: phone,
        onSwitchRoom: ref.read(roomProvider).room == null
            ? null
            : () {
                final detail = ref.read(roomProvider).room;
                if (detail == null) return;
                unawaited(openRoomSwitcher(context, ref, current: detail));
              },
        onMiniWindow: openMiniWindow,
      ),
    );

    /// The picture surface configured for the active [RoomLayoutMode].
    Widget playerWith({
      Widget? overlay,
      double bottomInset = 0,
      double controlBarEndInset = 0,
      double topBarEndInset = DsSpace.s12,
      bool? portraitSurface,
      bool? ambientOverride,
      bool? immersiveOverride,
      bool? showCapsule,
      bool flyingDanmaku = true,
      bool danmakuBelowPicture = false,
      bool controlBarShade = true,
      double controlBarStartInset = 0,
      double topInset = 0,
      double topBandInset = 0,
      bool liftsOverKeyboard = false,
      bool allowPortraitRestore = true,
      bool showTopBar = true,
      bool showTitleCaption = true,
      bool showTopBack = false,
      Widget? topTrailingExtra,
      EdgeInsetsDirectional danmakuPadding = EdgeInsetsDirectional.zero,
      VoidCallback? onMoreOverride,
      bool flowDock = false,
      Widget? topChrome,
      Widget? edgeChrome,
    }) => PlayerSurface(
      key: _playerKey,
      onLeave: leave,
      onCloseRoom: closeRoom,
      immersive: immersiveOverride ?? (ownsWindow || _portraitFullscreen),
      showCapsule: showCapsule,
      keepControls: tv,
      autofocusFirstControl: tv,
      onSwitchRoom: tv ? _switchRoomByStep : null,
      tv: tv,
      portraitFullscreen: portraitSurface ?? _portraitFullscreen,
      ambient: ambientOverride ?? (pictureRatio < 1 || _portraitFullscreen),
      flyingDanmaku: flyingDanmaku,
      danmakuBelowPicture: danmakuBelowPicture,
      controlBarShade: controlBarShade,
      controlBarStartInset: controlBarStartInset,
      overlay: overlay,
      bottomInset: bottomInset,
      controlBarEndInset: controlBarEndInset,
      onMore: onMoreOverride ?? openMore,
      controlsLock: _controlsLock,
      showTopBar: showTopBar,
      showTitleCaption: showTitleCaption,
      showTopBack: showTopBack,
      topTrailingExtra: topTrailingExtra,
      danmakuPadding: danmakuPadding,
      topBarEndInset: topBarEndInset,
      hud: _surfaceHud,
      topInset: topInset,
      topBandInset: topBandInset,
      liftsOverKeyboard: liftsOverKeyboard,
      onPortraitRestore: allowPortraitRestore ? () => _setPortraitFullscreen(false) : null,
      onPortraitSwipe: swipeSwitch && phone ? _switchRoomByStep : null,
      onFullscreen: _toggleFullscreenVerb,
      flowDock: flowDock,
      topChrome: topChrome,
      edgeChrome: edgeChrome,
    );

    final body = switch (layoutMode) {
      RoomLayoutMode.theaterWorkspace => _buildTheaterWorkspace(
        context,
        onLeave: leave,
        onMore: () => openMore(onSurfaceVerbs: true),
        player: playerWith(
          allowPortraitRestore: false,
          showTitleCaption: false,
          showTopBar: false,
          flowDock: true,
          onMoreOverride: () => openMore(onSurfaceVerbs: true),
          danmakuPadding: const EdgeInsetsDirectional.fromSTEB(0, DsSpace.s8, 0, DsSpace.s8),
        ),
      ),
      RoomLayoutMode.compactLandscapeStack => _buildCompactLandscapeStack(
        context,
        buildPlayer: () => playerWith(
          allowPortraitRestore: false,
          showTitleCaption: false,
          showTopBar: false,
          flowDock: true,
          onMoreOverride: () => openMore(onSurfaceVerbs: !phone),
          danmakuPadding: const EdgeInsetsDirectional.fromSTEB(0, DsSpace.s8, 0, 0),
        ),
        mediaAspectRatio: pictureRatio,
        onLeave: leave,
        onMore: () => openMore(onSurfaceVerbs: !phone),
      ),
      RoomLayoutMode.portraitImmersive => _buildPortraitImmersive(
        context,
        buildPlayer:
            ({
              required danmakuPadding,
              controlBarShade = true,
              controlBarStartInset = 0,
              topBandInset = 0,
              topChrome,
              edgeChrome,
              overlay,
            }) => playerWith(
              showTopBar: false,
              portraitSurface: true,
              // A landscape/square frame over a portrait window sits over
              // the room's blurred art; a portrait frame fills the stage.
              ambientOverride: pictureRatio >= 1,
              topInset: adaptiveFacts.area.safeArea.top,
              topBandInset: topBandInset,
              bottomInset: adaptiveFacts.area.safeArea.bottom,
              liftsOverKeyboard: true,
              allowPortraitRestore: _portraitFullscreen,
              danmakuBelowPicture: true,
              danmakuPadding: danmakuPadding,
              controlBarShade: controlBarShade,
              controlBarStartInset: controlBarStartInset,
              topChrome: topChrome,
              edgeChrome: edgeChrome,
              overlay: overlay,
            ),
        canSwipeRooms: swipeSwitch && phone,
        ownChrome: false,
        onLeave: leave,
        onMore: () => openMore(immersive: true, onSurfaceVerbs: true),
      ),
      RoomLayoutMode.cinemaLandscape => _buildCinemaLandscape(
        context,
        buildPlayer:
            ({
              required topBarEndInset,
              required controlBarEndInset,
              required danmakuPadding,
              required topTrailingExtra,
              overlay,
            }) => playerWith(
              immersiveOverride: true,
              showCapsule: true,
              topInset: adaptiveFacts.area.safeArea.top,
              bottomInset: adaptiveFacts.area.safeArea.bottom,
              topBarEndInset: topBarEndInset,
              controlBarEndInset: controlBarEndInset,
              danmakuPadding: danmakuPadding,
              topTrailingExtra: topTrailingExtra,
              overlay: overlay,
              allowPortraitRestore: false,
              onMoreOverride: () => openMore(immersive: true, onSurfaceVerbs: true),
            ),
      ),
      RoomLayoutMode.tvTheater => _buildTvTheater(context, chatCollapsed: chatCollapsed, buildPlayer: playerWith),
    };

    // The page, not the body, holds the shortcuts: Space and the arrows
    // must work while an AppBar action or a chat field has focus too.
    //
    // The nesting matters: keys walk from the focused node up through its
    // ancestors, so the bindings must sit ABOVE the focus holder — the other
    // way around, a holder holding the primary focus never reaches the
    // bindings under it and every key reads as dead.
    Widget withShortcuts(Widget child) => CallbackShortcuts(
      bindings: keys,
      child: Focus(
        focusNode: _shortcutFocus,
        // A mouse/keyboard room keeps the page itself as the shortcut
        // holder; the TV room leaves the focus to the player's first control.
        autofocus: !tv,
        child: child,
      ),
    );

    final systemFullscreenInsets = presentation == PresentationMode.fullscreen
        ? MediaQuery.paddingOf(context)
        : EdgeInsets.zero;
    final showThemedSurface =
        layoutMode == RoomLayoutMode.theaterWorkspace || layoutMode == RoomLayoutMode.compactLandscapeStack;
    Widget withTray(Widget child) {
      return TrayPlaybackBinding(
        sessionId: 'live:${widget.platform}:${widget.roomId}',
        module: AppModule.live,
        snapshot: (ref) {
          final state = ref.watch(
            roomProvider.select(
              (value) => (
                title: value.room?.content.title ?? widget.room?.content.title ?? '',
                anchor: value.room?.anchor?.name ?? widget.room?.anchor?.name ?? '',
                playing: value.playback.playing,
                muted: value.muted,
                ready: value.handle != null && value.error == null,
                canCapture: value.handle?.canCaptureScreenshot ?? false,
                recordingId: value.room?.ref.identityKey,
              ),
            ),
          );
          if (!state.ready || state.recordingId == null) return null;
          final recording = ref.watch(
            recordingTasksProvider.select(
              (tasks) =>
                  tasks.tasks.any((task) => task.id == state.recordingId && task.state == RecordingTaskState.recording),
            ),
          );
          final title = state.title.trim();
          return TrayPlaybackSnapshot(
            title: title.isEmpty ? state.anchor : title,
            playing: state.playing,
            muted: state.muted,
            actions: {
              TrayPlaybackAction.show,
              TrayPlaybackAction.togglePlay,
              TrayPlaybackAction.mute,
              TrayPlaybackAction.screenshot,
              if (recording) TrayPlaybackAction.stopRecording else TrayPlaybackAction.startRecording,
              TrayPlaybackAction.openChat,
              TrayPlaybackAction.close,
            },
            disabled: {if (!state.canCapture) TrayPlaybackAction.screenshot},
          );
        },
        execute: (action) async {
          if (!mounted) return;
          switch (action) {
            case TrayPlaybackAction.show:
              await ref.read(appWindowContextProvider).host.show();
            case TrayPlaybackAction.togglePlay:
              await _roomNotifier.togglePlayPause();
            case TrayPlaybackAction.mute:
              await _roomNotifier.setMuted(value: !_roomNotifier.muted());
            case TrayPlaybackAction.screenshot:
              final handle = ref.read(roomProvider).handle;
              if (handle != null && handle.canCaptureScreenshot) {
                await takeRoomScreenshot(context, ref, handle);
              }
            case TrayPlaybackAction.startRecording || TrayPlaybackAction.stopRecording:
              final recording = _roomNotifier.isRecording();
              if ((action == TrayPlaybackAction.startRecording && !recording) ||
                  (action == TrayPlaybackAction.stopRecording && recording)) {
                await toggleRoomRecording(context, ref);
              }
            case TrayPlaybackAction.openChat:
              await ref.read(chatCollapsedProvider.notifier).set(value: false);
            case TrayPlaybackAction.close:
              closeRoom();
            case TrayPlaybackAction.previous:
            case TrayPlaybackAction.next:
            case TrayPlaybackAction.previousPart:
            case TrayPlaybackAction.nextPart:
            case TrayPlaybackAction.previousEpisode:
            case TrayPlaybackAction.nextEpisode:
            case TrayPlaybackAction.rewind:
            case TrayPlaybackAction.forward:
            case TrayPlaybackAction.openQueue:
            case TrayPlaybackAction.openGuide:
              break;
          }
        },
        child: child,
      );
    }

    final fullscreenDockHeight = roomDockSpec(
      formFactor: device.formFactor,
      windowSize: windowSize,
      fullscreen: true,
      tv: tv,
    ).height;
    final fullscreenChatWidth = math.min<double>(372, math.max<double>(280, viewport.width * 0.42));

    void toggleFullscreenChat() => setState(() => _fullscreenChatOpen = !_fullscreenChatOpen);

    Widget ownsWindowSurface() {
      final fullscreenLike =
          presentation == PresentationMode.fullscreen || presentation == PresentationMode.windowFullscreen;
      final chatOpen = fullscreenLike && _fullscreenChatOpen;
      final surface = playerWith(
        topInset: systemFullscreenInsets.top,
        bottomInset: systemFullscreenInsets.bottom,
        topBarEndInset: (chatOpen ? fullscreenChatWidth : 0) + systemFullscreenInsets.right + DsSpace.s12,
        overlay: chatOpen
            ? _FullscreenChatOverlay(
                width: fullscreenChatWidth,
                top: systemFullscreenInsets.top + 12,
                bottom: systemFullscreenInsets.bottom + fullscreenDockHeight + 12,
                end: systemFullscreenInsets.right + 12,
                onClose: toggleFullscreenChat,
              )
            : null,
        topTrailingExtra: fullscreenLike && !chatOpen
            ? RoomOverlayChatButton(onPressed: toggleFullscreenChat, small: true)
            : null,
        onMoreOverride: () => openMore(onSurfaceVerbs: true),
        danmakuPadding: EdgeInsetsDirectional.fromSTEB(
          systemFullscreenInsets.left,
          systemFullscreenInsets.top + DsSpace.s8,
          (chatOpen ? fullscreenChatWidth : 0) + systemFullscreenInsets.right,
          systemFullscreenInsets.bottom + fullscreenDockHeight + DsSpace.s8,
        ),
      );
      return Stack(
        children: [
          Positioned.fill(child: surface),
          // The capture/lock cluster belongs to the full-screen picture. A
          // compact PiP window carries its own chrome — the same cluster here
          // stacked a duplicate camera and a page lock over the small window.
          if (fullscreenLike)
            PositionedDirectional(
              top: 0,
              bottom: 0,
              end: (chatOpen ? fullscreenChatWidth : 0) + systemFullscreenInsets.right + DsSpace.s12,
              child: Center(child: _captureLockCluster(context)),
            ),
        ],
      );
    }

    final page = withShortcuts(
      RoomLayoutScope(
        mode: layoutMode,
        canDockSwitcher: layoutMode == RoomLayoutMode.theaterWorkspace && !ownsWindow,
        child: RoomPanelScope(
          notifier: _panels,
          child: ColoredBox(
            color: !ownsWindow && showThemedSurface ? colors.surface : kPlayerStageColor,
            child: ownsWindow
                ? Scaffold(
                    backgroundColor: kPlayerStageColor,
                    body: presentation == PresentationMode.windowFullscreen
                        ? Column(
                            children: [
                              _WindowFullscreenCaption(onBack: leave),
                              Expanded(child: ownsWindowSurface()),
                            ],
                          )
                        : ownsWindowSurface(),
                  )
                : PopScope(
                    // The portrait full screen holds the back gesture: a pop here
                    // would leave the room itself, and the mode has its own way
                    // out first — the same first step `leave` takes. Any other
                    // layout pops as the route always did.
                    canPop: !_portraitFullscreen,
                    onPopInvokedWithResult: (didPop, _) {
                      if (!didPop && _portraitFullscreen) _setPortraitFullscreen(false);
                    },
                    child: Scaffold(
                      backgroundColor: showThemedSurface ? colors.surface : kPlayerStageColor,
                      resizeToAvoidBottomInset: false,
                      body: body,
                    ),
                  ),
          ),
        ),
      ),
    );
    return withTray(page);
  }
}
