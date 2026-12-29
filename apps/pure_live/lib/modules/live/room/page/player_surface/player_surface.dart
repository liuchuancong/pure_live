import 'dart:async';
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flame_barrage/flame_barrage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart';
import 'package:live_device/live_device.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:live_sites/live_sites.dart';
import 'package:media_core/media_core.dart' hide PlayerSurface;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/archive/catalog/archive_navigation.dart';
import 'package:pure_live/modules/live/favorites/repository/follow_repository.dart';
import 'package:pure_live/modules/live/recorder/recorder.dart';
import 'package:pure_live/modules/live/room/chat/messages/room_chat.dart';
import 'package:pure_live/modules/live/room/chat/messages/room_message_actions.dart';
import 'package:pure_live/modules/live/room/controller/room_controller.dart';
import 'package:pure_live/modules/live/room/page/chrome/room_chrome.dart';
import 'package:pure_live/modules/live/room/page/details/audio_only_cover.dart';
import 'package:pure_live/modules/live/room/page/follow/room_follow.dart';
import 'package:pure_live/modules/live/room/page/layout/room_bar_plan.dart';
import 'package:pure_live/modules/live/room/page/layout/room_layout_mode.dart' show RoomLayoutMode, RoomLayoutScope;
import 'package:pure_live/modules/live/room/page/screenshot/room_screenshot.dart';
import 'package:pure_live/modules/live/room/page/status/room_status.dart';
import 'package:pure_live/modules/live/room/panels/room_panel.dart';
import 'package:pure_live/modules/live/room/player/switcher/room_switcher.dart';
import 'package:pure_live/shared/shared.dart';

part 'player_surface_control_bar.dart';
part 'player_surface_gestures.dart';
part 'player_surface_pickers.dart';
part 'player_surface_pip.dart';
part 'player_surface_stage.dart';
part 'player_surface_top_bar.dart';

/// Which layer owns an enabled danmaku stream. Every scene follows the saved
/// display mode: the scrolling overlay over the picture, or the bottom list
/// instead of it.
({bool flying, bool bottom}) resolveRoomDanmakuVisibility({required bool enabled, required DanmakuDisplayMode mode}) {
  if (!enabled) return (flying: false, bottom: false);
  final bottom = mode == DanmakuDisplayMode.bottom;
  return (flying: !bottom, bottom: bottom);
}

/// Opens the creator's replay catalog from the room: the covered decoder
/// goes quiet when a recording opens, and the room reads its own picture
/// again after the walk to resume what it parked.
Future<void> _openReplays(BuildContext context, WidgetRef ref, LiveRoom room) async {
  final controller = ref.read(roomProvider.notifier);
  final walk = await openArchives(
    context,
    room: room,
    push: (arguments) => context.push<Object?>(RouteNames.archive, extra: arguments),
    beforePlay: controller.pause,
  );
  if (!walk.walked || !context.mounted) return;
  // Only a decoder the walk itself parked plays again — the pause flag
  // cannot tell a personal pause from the walk's own, and the walk's
  // `parked` word is what the comment always claimed.
  if (walk.parked && pictureStateOf(context.t, ref.read(roomProvider)).kind == RoomPictureKind.paused) {
    await controller.togglePlayPause();
  }
}

/// The picture's own ink: the frame is dark whatever the app's theme, so
/// the bars, the state overlay and the position line never borrow the
/// surface's ink (which turns dark-on-dark in a light theme).
const Color _onVideo = OnVideoColors.foreground;
const Color _onVideoMuted = OnVideoColors.inkMuted;
const Color _onVideoSubtle = OnVideoColors.inkSubtle;
const Color _onVideoHover = OnVideoColors.inkHover;

/// The mark a not-playing picture state wears in its glass disk: the
/// failure's alert, the offline room's antenna, the ban's slash, the
/// restricted room's lock — one glanceable answer to "why is there no
/// stream here". Busy states spin instead, and the paused picture keeps
/// its bar's play button.
DsIconData? _pictureMarkOf(RoomPictureKind kind) => switch (kind) {
  RoomPictureKind.detailFailed || RoomPictureKind.playbackFailed || RoomPictureKind.notFound => DsIcons.circleAlert,
  RoomPictureKind.unplayable => DsIcons.lock,
  RoomPictureKind.offline => DsIcons.antenna,
  RoomPictureKind.banned => DsIcons.ban,
  RoomPictureKind.carousel => DsIcons.images,
  RoomPictureKind.replayEnded => DsIcons.rotateCcw,
  RoomPictureKind.slow => DsIcons.clock,
  _ => null,
};

/// The stage around and behind the video: always black, in every theme —
/// a missing frame reads as a dark screen, never as a flash of the theme's
/// surface while the window changes size.
const Color kPlayerStageColor = OnVideoColors.ground;

/// One action the overlay offers, pressed through the room controller.
final class PictureActionButton extends ConsumerWidget {
  const PictureActionButton({required this.action, this.autofocus = false, super.key});

  final RoomPictureAction action;

  /// Takes the focus when first built (the TV room's first stop while the
  /// stream is not playable).
  final bool autofocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final controller = ref.read(roomProvider.notifier);
    final room = ref.read(roomProvider).room;
    final (label, onPressed) = switch (action) {
      RoomPictureAction.back => (
        // The same word the bar above the page carries: leaving is leaving,
        // whatever surface asks for it.
        t.common.back,
        () async {
          final presentation = ref.read(roomPresentationProvider);
          final player = ref.read(roomProvider).handle?.id;
          if (presentation != PresentationMode.normal && player != null) {
            await ref.read(roomPresentationProvider.notifier).exit(player);
          } else if (ref.read(roomLeaveProvider) case final closeWindow?) {
            // A room window's native close may take the view away before the
            // page's dispose runs; stopping the room first is what keeps the
            // sound from outliving it.
            await controller.close();
            await closeWindow();
          } else if (context.mounted) {
            // A clone starts at the room route, so there is nothing to pop;
            // the picture's back still has to leave the room.
            if (context.canPop()) {
              // A double press (or Enter repeat) while the first pop's
              // transition is still on screen would pop the route below the
              // room too (the page leave's own double-guard's rule); a
              // route that is no longer current is already going away.
              final route = ModalRoute.of(context);
              if (route != null && !route.isCurrent) return;
              context.pop();
            } else {
              context.go(RouteNames.popular);
            }
          }
        },
      ),
      RoomPictureAction.refresh => (
        // Not the stream's retry: this opens the room again from its
        // detail — a different verb that used to borrow retry's word.
        t.room.reloadRoom,
        room == null
            ? null
            : () => unawaited(controller.open(platform: room.ref.platform, roomId: room.ref.roomId, known: room)),
      ),
      RoomPictureAction.retry => (t.common.retry, () => unawaited(controller.retry())),
      RoomPictureAction.switchLine => (
        t.player.line,
        () {
          final current = ref.read(roomProvider);
          if (current.lines.length < 2) return;
          unawaited(controller.selectLine((current.lineIndex + 1) % current.lines.length));
        },
      ),
      RoomPictureAction.playAgain => (t.player.play, () => unawaited(controller.retry())),
      RoomPictureAction.openReplays => (
        t.room.replayOpen,
        room == null ? null : () => unawaited(_openReplays(context, ref, room)),
      ),
    };
    return DsButton(onPressed: onPressed, autofocus: autofocus, child: Text(label));
  }
}

/// The page's hand to the surface's adjustment readout: a volume a keyboard
/// step sets flashes through the same HUD the picture's drag and wheel use,
/// so every channel that moves the audio says so the same way. The surface
/// registers its readout on mount and clears it on disposal; a call with
/// none mounted is a no-op.
final class PlayerSurfaceHud {
  void Function(double value, {bool brightness})? _show;

  /// Flashes the readout: [value] 0–1, [brightness] switches the glyph to
  /// the screen brightness the left half adjusts.
  void show(double value, {bool brightness = false}) => _show?.call(value, brightness: brightness);

  // The registration is a property write by shape, but the call site reads
  // as a verb next to [_detach]; the setter lint wants a getter that has no
  // business existing here.
  // ignore: use_setters_to_change_properties
  void _attach(void Function(double value, {bool brightness}) show) => _show = show;

  void _detach(void Function(double value, {bool brightness}) show) {
    if (identical(_show, show)) _show = null;
  }
}

final class PlayerControlsLock extends ChangeNotifier {
  bool _locked = false;

  bool get value => _locked;

  void toggle() {
    _locked = !_locked;
    notifyListeners();
  }
}

/// The player surface the room owns: media_core's bare picture
/// (`MediaPlayerView`) with the app's own control layer over it.
///
/// The layer carries what a live room needs: play/pause, mute and volume,
/// the live position, the quality and the line (menus over the site's own
/// catalogues), the flying danmaku's switch, the DLNA cast entry, and the
/// three presentation buttons — system fullscreen, window fullscreen and
/// picture-in-picture — each routed through media_core's presentation
/// drivers. It hides while the stream plays and a tap wakes it.
final class PlayerSurface extends ConsumerStatefulWidget {
  /// Shows the room's stream with the room's own controls.
  const PlayerSurface({
    required this.onLeave,
    this.onMore,
    this.controlsLock,
    this.showTopBar = true,
    this.showTitleCaption = true,
    this.showTopBack = false,
    this.topTrailingExtra,
    this.danmakuPadding = EdgeInsetsDirectional.zero,
    this.onCloseRoom,
    this.immersive = false,
    this.showCapsule,
    this.keepControls = false,
    this.autofocusFirstControl = false,
    this.tv = false,
    this.portraitFullscreen = false,
    this.onPortraitSwipe,
    this.onPortraitRestore,
    this.onSwitchRoom,
    this.ambient = false,
    this.flyingDanmaku = true,
    this.danmakuBelowPicture = false,
    this.controlBarShade = true,
    this.controlBarStartInset = 0,
    this.topInset = 0,
    this.topBandInset = 0,
    this.liftsOverKeyboard = false,
    this.overlay,
    this.bottomInset = 0,
    this.controlBarEndInset = 0,
    this.topBarEndInset = DsSpace.s12,
    this.hud,
    this.onFullscreen,
    this.flowDock = false,
    this.topChrome,
    this.edgeChrome,
    super.key,
  });

  /// Leaves the surface: the page pops in its inline layout, and leaves the
  /// presentation mode while one holds the window.
  final VoidCallback onLeave;

  /// Stops the room and leaves it. The compact window's close button uses
  /// this: closing a small window means "I am done", not "return to the
  /// page". Null falls back to [onLeave].
  final VoidCallback? onCloseRoom;

  /// Whether the surface fills the page (fullscreen, window fullscreen or
  /// PiP), where the bar starts visible and the top bar carries the way out.
  final bool immersive;

  /// Whether the stage carries the room's identity capsule. Null follows the
  /// immersive shapes; the phone's stacked stage asks for it without owning
  /// the whole window.
  final bool? showCapsule;

  /// Keeps the bars on screen (a TV room): a remote has no pointer to wake
  /// them, so hidden controls would strand the focus.
  final bool keepControls;

  /// Focuses the play button (or the first picture action) when the bars
  /// first build: the TV room's starting stop for the remote.
  final bool autofocusFirstControl;

  /// Sizes the bars for a TV screen: larger controls, wider gaps, larger
  /// label type and a focus ring, because a remote has no pointer and the
  /// viewer sits far from the picture (§10.5).
  final bool tv;

  /// Whether the room is in its portrait full-screen presentation.
  final bool portraitFullscreen;

  /// A vertical swipe in the middle third of the portrait full screen: +1
  /// for the next room, -1 for the previous (the page owns the list).
  final ValueChanged<int>? onPortraitSwipe;

  /// The portrait full screen's way back to the page's own layout: an upward
  /// swipe that starts in the picture's lowest band, or along its bottom bar
  /// (the reference's swipe up to the panel). The page owns the presentation;
  /// null where the swipe means nothing.
  final VoidCallback? onPortraitRestore;

  /// Switches to the room `step` places away in the list this room came
  /// from (+1 the next, -1 the previous). The TV room's scope hands it a
  /// held Up or Down; the page answers with its own room switch, so the
  /// surface stays mounted and only the room changes. Null leaves the
  /// arrows to the dpad's own traversal.
  final ValueChanged<int>? onSwitchRoom;

  /// Whether the frame sits over the room's own art instead of black bars (the
  /// reference's ambient presentation): the page asks for it where the room
  /// frames its stream as portrait, and on the portrait full screen whatever
  /// the stream's shape. Only the viewer's contain fit takes it — the others
  /// crop, stretch or size the frame on their own terms.
  final bool ambient;

  /// Whether the flying danmaku cross this picture. The page leaves them off
  /// where it shows the talk as pills over the picture instead — the compact
  /// window's portrait room — so one message never reads twice; there the
  /// danmaku switch answers for the pills.
  final bool flyingDanmaku;

  /// Whether the page mounts the bottom danmaku list itself (the portrait
  /// layout's overlay strip). The surface then skips its own bottom list layer
  /// so the same messages never draw twice.
  final bool danmakuBelowPicture;

  /// Whether the bottom bar paints its own deep shade. The portrait room
  /// hangs the bar on a taller ramp of its own — the talk's and composer's
  /// continuous shade — and turns this off, so the foot is one fade, not a
  /// slab on a fade.
  final bool controlBarShade;

  /// How much of the picture's bottom-left edge a layout's own control —
  /// the portrait room's chat door, parked at the bar's line — covers: the
  /// bar's transport steps right of it instead of under it.
  final double controlBarStartInset;

  /// How much of the picture's top edge the system's own chrome (a status
  /// bar drawn edge-to-edge) covers: the capsule and the strips stand below
  /// it, exactly as the page's `SafeArea` would put them where the surface
  /// fills a safe-area-less page.
  final double topInset;

  /// How much of the picture's top edge a layout's *own* permanently drawn
  /// band covers on top of [topInset] — the portrait immersive layout's info
  /// row (back, identity, follow, tools) never hides with the bars, so the
  /// floating overlays that answer taps (the recording pill, the stats
  /// panel) stand below it, or the row drawn over them takes their taps.
  final double topBandInset;

  /// Whether the bottom bar and the strip that wakes it rise above the soft
  /// keyboard while it is up (the immersive phone's composer input lives
  /// there). The page keeps its full height — `resizeToAvoidBottomInset` is
  /// the page's no — so the surface does the lifting itself.
  final bool liftsOverKeyboard;

  /// How much of the picture's bottom edge a page layer covers: the narrow
  /// room's chat sheet rides over the stream, so the control bar and the strip
  /// that wakes it stand above the sheet instead of under a panel the viewer
  /// cannot see through.
  ///
  /// The settled height, not the live one: dragging the sheet moves the sheet,
  /// not the buttons, so the control row never jitters along with a finger.
  final double bottomInset;

  /// How much of the picture's right edge a page layer covers: the theatre
  /// column and the immersive drawer ride over the frame's end, so the control
  /// bar stops short of them instead of drawing its scrim and buttons under a
  /// panel that hides them.
  final double controlBarEndInset;

  /// A page layer over the picture and under the surface's own controls: a
  /// layout that floats its chat over the frame hands it in here, so the
  /// stream's pickers, the bars and the statistics still draw above it.
  final Widget? overlay;

  /// Opens the room's more container (the room's own actions: details,
  /// switch room, share, capture…) — the redesign's single more-entry,
  /// carried by the strips' ⋯ wherever they draw. The container itself lives
  /// at the page level, so it can dock over the chat column.
  final VoidCallback? onMore;

  final PlayerControlsLock? controlsLock;

  final bool showTopBar;

  /// Whether to paint the top-left floating room title caption when not using
  /// the full identity capsule. Theater layouts move the title into the header
  /// bar so the picture's top-left stays completely unobstructed.
  final bool showTitleCaption;

  /// Whether to paint a compact glass back pill at the top-left when controls
  /// are awake (used by mobile compact landscape stages without a window bar).
  final bool showTopBack;

  /// Optional extra trailing control rendered beside the top-right tool cluster
  /// (for example the collapsible chat drawer toggle in cinema landscape).
  final Widget? topTrailingExtra;

  /// Safe inset applied around the flying danmaku layer so scrolling messages
  /// never collide with permanent top capsules, bottom overlays or open chat
  /// drawers.
  final EdgeInsetsDirectional danmakuPadding;

  /// The room left where the top strip's trailing verbs end: the docked chat
  /// column reserves the picture's right edge, and the strip, the statistics
  /// panel and the pickers keep out from under it.
  final double topBarEndInset;

  /// The page's readout hand: the keyboard's volume steps flash the same
  /// figure the picture's own gestures do. Null leaves the keyboard silent
  /// (a surface hosted without a page around it).
  final PlayerSurfaceHud? hud;

  /// The page's own fullscreen verb — the shape-aware one, which a portrait
  /// stream's fullscreen answers with the portrait surface. The bar's
  /// fullscreen button and the picture's double tap call it when it is
  /// here; without it both fall back to the presentation's own toggle.
  final VoidCallback? onFullscreen;

  /// Whether the dock sits in normal flow under the picture (the stacked
  /// phone/tablet shapes): its height is reserved out of the picture area so
  /// the dock never covers the frame.
  final bool flowDock;

  /// Page layers that ride the picture's own chrome visibility: the portrait
  /// room's top identity row and its right-edge chat/capture/lock cluster.
  final Widget? topChrome;
  final Widget? edgeChrome;

  @override
  ConsumerState<PlayerSurface> createState() => _PlayerSurfaceState();
}

final class _PlayerSurfaceState extends ConsumerState<PlayerSurface> {
  bool _controlsVisible = true;

  /// The bars' idle clock: armed on every wake, held by the states that
  /// must keep the bars up, fired only if those states still hold at the
  /// delay's end. The delay is the viewer's own (the 画面与浮窗 setting);
  /// its zero is 常显 — the clock never arms.
  late final ChromeAutoHide _autoHide = ChromeAutoHide(
    holds: () =>
        _panelOpen ||
        _danmakuSettingsOpen ||
        !ref.read(roomProvider).playback.playing ||
        widget.keepControls ||
        _controlsFocus.hasFocus ||
        (_compact && _pointerInside),
    delay: () => Duration(seconds: ref.read(playbackSettingsProvider).controlsAutoHideSeconds),
    onHide: () => setState(() => _controlsVisible = false),
  );

  bool get _locked => widget.controlsLock?.value ?? false;

  /// A stream picker panel is open over the picture: the bars stay while it
  /// is, or the panel would vanish under the pointer that is using it.
  bool _panelOpen = false;

  /// The video-area danmaku settings panel is open: the bars stay while it
  /// is, the same hold the pickers take.
  bool _danmakuSettingsOpen = false;

  /// The danmaku settings gear's box, for the panel host that hangs the
  /// settings above it.
  final GlobalKey _danmakuSettingsAnchor = GlobalKey(debugLabel: 'danmaku-settings-anchor');

  /// The TV room switch's debounce: a held Up or Down adds its step to
  /// [_switchStep], and only when the remote has been quiet for the window
  /// does the room switch — by as many places as the hold gathered, the way
  /// the reference's channel keys walk a long list.
  Timer? _switchDebounce;
  int _switchStep = 0;

  /// The scope's own stop: the keyboard lands here when no bar control
  /// holds it, and the scope's Up and Down switch rooms from there.
  late final FocusNode _scopeFocus = FocusNode(debugLabel: 'tv room scope');

  /// The open catalogue's stop: while a picker panel is up it holds the
  /// keyboard, so Escape closes the card and does not fall through to the
  /// page's own Escape — which would leave the presentation with the panel
  /// still meaning to be closed.
  late final FocusNode _panelFocus = FocusNode(debugLabel: 'player panel');

  /// The remote's Up and Down on the TV room's picture: they switch rooms
  /// instead of moving focus, because a bar that never hides has no row the
  /// arrows should walk to first. An open picker panel or the danmaku
  /// settings' own list owns the keys until it is done with them.
  KeyEventResult _onScopeKey(FocusNode node, KeyEvent event) {
    if (!node.hasPrimaryFocus) return KeyEventResult.ignored;
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (_panelOpen || _danmakuSettingsOpen) return KeyEventResult.ignored;
    // A text field holding the focus keeps its own arrows for the caret —
    // the composer's line walk must not race the room switch.
    var editing = false;
    FocusManager.instance.primaryFocus?.context?.visitAncestorElements((element) {
      if (element.widget is EditableText) {
        editing = true;
        return false;
      }
      return true;
    });
    if (editing) return KeyEventResult.ignored;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.arrowDown => 1,
      _ => 0,
    };
    if (step == 0 || widget.onSwitchRoom == null) return KeyEventResult.ignored;
    _switchStep += step;
    _switchDebounce?.cancel();
    _switchDebounce = Timer(const Duration(milliseconds: 300), () {
      final gathered = _switchStep;
      _switchStep = 0;
      if (gathered != 0) widget.onSwitchRoom?.call(gathered);
    });
    return KeyEventResult.handled;
  }

  /// The volume the viewer is dragging, and the bar that shows it; null
  /// when no drag or wheel is in flight.
  double? _volumeHud;
  Timer? _volumeHudTimer;
  double _dragVolume = 0;

  /// Which figure the chip is showing: the volume, or the screen brightness the
  /// picture's left half adjusts.
  bool _hudIsBrightness = false;
  bool _dragIsBrightness = false;

  /// The screen brightness the left half adjusts, and whether this platform will
  /// take the write at all. Asked once: a desktop with no DDC-capable monitor
  /// answers `unsupported`, and there the whole picture stays the volume rather
  /// than offering a gesture that does nothing.
  final ScreenBrightnessService _screenBrightness = const PlatformScreenBrightnessService();
  bool? _brightnessWritable;
  ScreenBrightnessScope _brightnessScope = ScreenBrightnessScope.application;
  int _brightness = 100;
  double _dragBrightness = 100;

  /// What the picture's vertical drag in flight does, decided where it began;
  /// null for nothing at all (a locked picture, or one begun on a system
  /// gesture edge).
  _PictureDrag? _pictureDrag;

  /// Where that drag's finger went down. The system's gesture edges and the
  /// portrait full screen's restore band are judged by where the gesture
  /// started, not by where the finger had got to once it read as a drag.
  DragDownDetails? _dragDown;

  /// The room switch's travel down the picture (upwards negative), in the
  /// portrait full screen's middle third.
  double _portraitSwipeDy = 0;

  /// The restore swipe's travel up the picture, never below zero.
  double _restoreTravel = 0;

  /// The flying danmaku held under the finger from pointer-down until the
  /// tap is confirmed (its panel opens) or the gesture turns out to be a
  /// double tap, a drag or a scroll (it is released).
  BarrageItem? _heldDanmaku;
  Offset? _holdOrigin;
  Offset? _pressLocal;

  /// Watches the bars' controls: while one of them holds the focus the
  /// bars stay (a remote cannot tap the picture to bring them back).
  final FocusNode _controlsFocus = FocusNode(
    debugLabel: 'player controls',
    canRequestFocus: false,
    skipTraversal: true,
  );

  @override
  void initState() {
    super.initState();
    widget.hud?._attach(_showAdjust);
    _controlsFocus.addListener(_onControlsFocus);
    widget.controlsLock?.addListener(_onLockChanged);
    _autoHide.schedule();
    unawaited(_syncBrightness());
  }

  /// Asks the display what it can do, and where the brightness stands now.
  Future<void> _syncBrightness() async {
    try {
      final capabilities = await _screenBrightness.getCapabilities();
      final scope = capabilities.supportsScope(ScreenBrightnessScope.application)
          ? ScreenBrightnessScope.application
          : ScreenBrightnessScope.system;
      final value = capabilities.canRead ? await _screenBrightness.getBrightness(scope: scope) : null;
      if (!mounted) return;
      setState(() {
        final desktop =
            defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.macOS ||
            defaultTargetPlatform == TargetPlatform.linux;
        _brightnessWritable = !desktop && capabilities.canOfferBrightnessControl;
        _brightnessScope = scope;
        if (value != null) _brightness = value.clamp(0, 100);
      });
    } on Object {
      // A display that will not answer simply has no brightness half.
      if (mounted) setState(() => _brightnessWritable = false);
    }
  }

  @override
  void didUpdateWidget(PlayerSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controlsLock != widget.controlsLock) {
      oldWidget.controlsLock?.removeListener(_onLockChanged);
      widget.controlsLock?.addListener(_onLockChanged);
    }
    // A page that stops showing the flying layer (a window resized into the
    // compact layout) takes its settings panel with it: the gear that opened
    // it is gone, and the panel would have nothing left to close it.
    if (oldWidget.flyingDanmaku && !widget.flyingDanmaku && _danmakuSettingsOpen) {
      _danmakuSettingsOpen = false;
      _autoHide.schedule();
    }
  }

  @override
  void dispose() {
    widget.controlsLock?.removeListener(_onLockChanged);
    widget.hud?._detach(_showAdjust);
    _autoHide.dispose();
    _volumeHudTimer?.cancel();
    _switchDebounce?.cancel();
    _scopeFocus.dispose();
    _panelFocus.dispose();
    _releaseDanmaku();
    _controlsFocus
      ..removeListener(_onControlsFocus)
      ..dispose();
    super.dispose();
  }

  void _onControlsFocus() {
    if (_controlsFocus.hasFocus) {
      _wake();
      return;
    }
    // The remote left the bars: let them settle away as before.
    _autoHide.schedule();
  }

  // -- The stream's catalogues ----------------------------------------------
  // The quality, the line and the picture's fit belong beside the transport,
  // not in the strip that names the room: they change *what is playing*, and
  // the bottom bar is where a viewer reaching for them already is. Their cards
  // open upwards, over the bar that raised them.
  _Picker? _openPicker;
  final GlobalKey _barKey = GlobalKey(debugLabel: 'room-bar');
  final Map<_Picker, GlobalKey> _pickerAnchors = {
    for (final picker in _Picker.values) picker: GlobalKey(debugLabel: 'room-picker-${picker.name}'),
  };
  // One-shot guard for the close-an-unanchored-picker escape (see
  // _pickerAnchor in player_surface_pickers.dart).
  bool _pickerUnanchored = false;

  /// Shows the bar and, while the stream plays, lets it settle away again.
  ///
  /// The pointer calls this on every move, so a bar that is already up only
  /// restarts its timer instead of rebuilding the surface.
  void _wake() {
    if (mounted && !_controlsVisible) setState(() => _controlsVisible = true);
    _autoHide.schedule();
  }

  /// Whether this surface is a window the app lays out itself at compact
  /// size: the desktop's picture-in-picture window.
  bool get _compact =>
      ref.read(roomPresentationProvider) == PresentationMode.pip &&
      ref.read(roomPresentationProvider.notifier).pipOwnsWindow();

  /// The pointer's presence over this surface, mouse or pen.
  bool _pointerInside = false;

  /// The pointer left the compact window: its chrome goes with it. The paused
  /// window keeps it — there is no way back to a paused picture otherwise —
  /// and so does a viewer who asked for the controls to stay.
  void _leaveCompact() {
    // MouseTracker can deliver the exit after dispose (the same race
    // _autoHide's dispose guards); a dead state reads no store.
    if (!mounted) return;
    _autoHide.cancel();
    if (ref.read(playbackSettingsProvider).controlsAutoHideSeconds <= 0) return;
    if (!ref.read(roomProvider).playback.playing) return;
    if (_controlsVisible) setState(() => _controlsVisible = false);
  }

  /// A tap on the compact window's picture. A finger has no hover to show the
  /// chrome with, so the tap is its toggle: up, then down on the next one. A
  /// mouse click only wakes — the pointer is still there, and the chrome is
  /// its to keep until it leaves.
  void _compactTap(PointerDeviceKind kind) {
    if (kind == PointerDeviceKind.touch && _controlsVisible) {
      _autoHide.cancel();
      setState(() => _controlsVisible = false);
      return;
    }
    _wake();
  }

  /// A picker panel opened or closed: an open one holds the bars up until it
  /// is done with.
  void _setPanelOpen(bool open) {
    if (_panelOpen == open) return;
    _panelOpen = open;
    if (open) {
      _autoHide.cancel();
    } else {
      _autoHide.schedule();
    }
  }

  /// Opens or closes the video-area danmaku settings panel; the bars stay up
  /// while it is out.
  void _toggleDanmakuSettings() {
    if (!_danmakuSettingsOpen) _hidePicker();
    final opening = !_danmakuSettingsOpen;
    setState(() {
      _danmakuSettingsOpen = opening;
      if (opening) {
        _controlsVisible = true;
        _autoHide.cancel();
      }
    });
    if (!opening) _autoHide.schedule();
  }

  void _closeDanmakuSettings() {
    if (!_danmakuSettingsOpen) return;
    setState(() => _danmakuSettingsOpen = false);
    _autoHide.schedule();
  }

  void _toggleControls() {
    // The TV room cannot tap: its bars never hide, so a control always
    // exists for the remote to come back to.
    if (widget.keepControls) {
      _wake();
      return;
    }
    if (_controlsVisible) {
      _autoHide.cancel();
      _hidePicker();
      setState(() => _controlsVisible = false);
    } else {
      _wake();
    }
  }

  /// Locks or unlocks the picture.
  ///
  /// Locked, the bars are gone, the picture takes no wheel, no drag, no tap
  /// and no danmaku, and only this button stays on screen — the reference's
  /// reason for the control: a viewer who leans on the wheel, or reaches
  /// across the keyboard, should not be left having changed the volume or
  /// paused the stream they were watching.
  void _onLockChanged() {
    if (!mounted) return;
    if (_locked) _hidePicker();
    setState(() {});
    _autoHide.schedule();
  }

  @override
  Widget build(BuildContext context) {
    // The surface watches the room's state itself: the page skeleton above
    // selects only the fields its layout answers to, so the playback tick
    // reaches the picture through this watch, not through the page's build.
    final room = ref.watch(roomProvider);
    // The flying danmaku's engine, through the provider: a widget field
    // would ride the page's last build, and the engine arrives (or is
    // rebuilt on a login switch) without the page rebuilding — the sky
    // would go missing, or keep flying on a disposed controller.
    final barrage = ref.watch(barrageProvider);
    // A local for the room itself: a record field is not promotable, and the
    // picture states need to know the cover's owner is there.
    final roomInfo = room.room;
    final handle = room.handle;
    // The player the picture mounts on: the committed handle when it exists,
    // else the open's staged player (the sweep's engine, publishing itself
    // through RoomState.player from the moment it accepts a line). Mounting
    // for the staged engine is what lets the connect/probe window's frames
    // paint the moment they are decoded, instead of waiting for the commit —
    // which is itself that same player, so the mount never rebinds.
    final player = handle ?? room.player;
    final picture = pictureStateOf(context.t, room, slow: ref.watch(roomSlowProvider));
    final style = ref.watch(danmakuStyleProvider);
    final danmakuFps = ref.watch(danmakuEffectiveFpsProvider);
    final pipScale = ref.watch(pipDanmakuScaleProvider);
    final danmakuFamily = resolvedFontFamily(style.fontFamily);
    final playback = ref.watch(playbackSettingsProvider);
    final presentation = ref.watch(roomPresentationProvider);
    final device = ref.watch(adaptiveDeviceProvider);
    final dockSpec = roomDockSpec(
      formFactor: device.formFactor,
      windowSize: AdaptiveLayoutScope.of(context).window.size,
      fullscreen: presentation == PresentationMode.fullscreen || presentation == PresentationMode.windowFullscreen,
      tv: widget.tv,
    );
    // The compact, bare surface belongs to a picture-in-picture window this
    // app lays out (the desktop one). A phone's system window leaves the page
    // — and this surface — exactly as it was.
    final mini = _compact;
    final danmakuEnabled =
        widget.flyingDanmaku && playback.danmakuVisible && (!mini || playback.miniDanmakuVisible) && !room.audioOnly;
    final danmaku = resolveRoomDanmakuVisibility(enabled: danmakuEnabled, mode: playback.danmakuDisplayMode);
    final bottomDanmaku = danmaku.bottom;
    final showDanmaku = danmaku.flying;
    final longPressInteraction = showDanmaku && ref.watch(danmakuLongPressInteractionProvider);
    final playing = room.playback.playing;
    // The capture that has to outlive the chrome (see the pill below).
    final liveCapture = ref.watch(recordingTasksProvider.select((state) => roomRecordingTaskOf(state.tasks, roomInfo)));
    final recording = liveCapture?.state == RecordingTaskState.recording;
    // A paused or failed stream keeps the bar up; a playing one lets it go.
    //
    // The pause's own card counts as one: it carries no verb of its own, so a
    // bar that disappeared with the play button left the viewer with no way back
    // on a touch screen — the picture would be paused and silent of controls.
    final barOverPicture =
        picture.kind == RoomPictureKind.none ||
        picture.kind == RoomPictureKind.paused ||
        // Buffering, connecting and opening carry no verb of their own (their
        // cards ignore the pointer): a bar that vanished mid-stall left the
        // touch viewer with no way back, and the wheel went dead with it.
        // The failed and slow cards keep their own buttons, so the gesture
        // layer stays off there.
        picture.kind == RoomPictureKind.buffering ||
        picture.kind == RoomPictureKind.connecting ||
        picture.kind == RoomPictureKind.entering;
    // Locked, no bar is drawn: the lock's whole word is that the picture is
    // not to be adjusted, and a bar that stayed up under the lock would offer
    // the adjustments anyway. The in-flow stacked dock stays put like the
    // page's own bar, so the picture keeps its reserved height.
    final flowDock = widget.flowDock && !mini;
    final showBar = handle != null && !_locked && (flowDock || (barOverPicture && (_controlsVisible || !playing)));
    final dockReserve = flowDock && !_locked ? dockSpec.height : 0.0;
    // The pointer's own rule, both shapes alike: it hides only once the
    // chrome has hid itself on an idle, playing picture. A page still
    // loading — no handle yet, a state card up, the controls never shown —
    // never takes the pointer away.
    final chromeVisible = _controlsVisible || !playing;
    // The keyboard's height while the surface lifts for it (the immersive
    // phone's shapes): zero everywhere the page did not ask, so a desktop's
    // zero inset changes nothing.
    final keyboardLift = widget.liftsOverKeyboard ? AdaptiveLayoutScope.of(context).window.keyboardHeight : 0.0;
    // The shapes that fold the room's identity into the picture itself (the
    // redesign's gcap capsule): the immersive modes, the portrait fullscreen
    // and the phone held sideways, whose room card has no column to sit in.
    final capsuleIdentity = !widget.tv && (widget.showCapsule ?? (widget.immersive || widget.portraitFullscreen));
    ref.listen(roomProvider.select((state) => state.playback.playing), (previous, next) {
      if (next) {
        _autoHide.schedule();
      } else if (mounted) {
        _autoHide.cancel();
        setState(() => _controlsVisible = true);
      }
    });
    return PopScope(
      // An open picker panel or the danmaku settings is a layer the remote's
      // back peels first: the route only pops when no panel is open. The
      // dialogs above the room pop on their own and never reach this.
      canPop: !_panelOpen && !_danmakuSettingsOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_danmakuSettingsOpen) {
          _closeDanmakuSettings();
        } else {
          _hidePicker();
        }
      },
      child: PlayerBarTier(
        tv: widget.tv,
        child: Focus(
          focusNode: _controlsFocus,
          canRequestFocus: false,
          skipTraversal: true,
          includeSemantics: false,
          // The reference's own rule: moving the pointer over the picture brings
          // the overlay back, a click is not needed. A touch screen never hovers,
          // so phones keep the tap.
          child: _tvScope(
            MouseRegion(
              // The bar away and the stream playing, the pointer hides itself
              // over the picture — the player's idle rule — and a move wakes
              // the bar (and with it the pointer) back. The lock keeps its
              // pointer: the pill is the only way out.
              cursor: !_locked && !chromeVisible ? SystemMouseCursors.none : MouseCursor.defer,
              onHover: (_) => _wake(),
              onEnter: (_) => _pointerInside = true,
              // The compact window's chrome is the pointer's: it leaves when
              // the pointer does, not on a clock. The full-size picture keeps
              // the idle rule.
              onExit: (_) {
                _pointerInside = false;
                if (_compact) {
                  _leaveCompact();
                } else {
                  _autoHide.schedule();
                }
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: EdgeInsets.only(bottom: dockReserve),
                    child: player == null
                        ? const ColoredBox(color: kPlayerStageColor, child: SizedBox.expand())
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              // The picture stays mounted through audio-only
                              // mode: the cover hides it instead of removing
                              // the view, so toggling never re-attaches the
                              // decoder or re-opens the stream.
                              PlayerAmbientPicture(
                                player: player,
                                art: widget.ambient && playback.fit == PlaybackFit.contain && !mini
                                    ? _ambientArtOf(roomInfo)
                                    : '',
                                child: MediaPlayerView(handle: player, fit: playback.fit.boxFit),
                              ),
                              if (room.audioOnly && room.room != null) AudioOnlyCover(room: room.room!),
                            ],
                          ),
                  ),
                  if (barrage case final engine? when showDanmaku)
                    PositionedDirectional(
                      top: widget.danmakuPadding.top,
                      bottom: widget.danmakuPadding.bottom + dockReserve,
                      start: widget.danmakuPadding.start,
                      end: widget.danmakuPadding.end,
                      child: IgnorePointer(
                        child: mini
                            ? LayoutBuilder(
                                builder: (context, constraints) => FlameBarrageWidget(
                                  // The compact (PiP) surface keeps the main look and
                                  // adds one width-derived or pinned factor; its own
                                  // lane geometry and smaller caches follow the
                                  // reference's CompactDanmakuMetrics.
                                  config: _barrageConfig(
                                    style,
                                    danmakuFps,
                                    family: danmakuFamily,
                                    area: style.area,
                                    compact: CompactDanmakuMetrics.resolve(
                                      width: constraints.maxWidth,
                                      auto: pipScale.auto,
                                      pinnedScale: pipScale.scale,
                                      configuredFontSize: style.fontSize,
                                      configuredSpeed: style.baseSpeed,
                                    ),
                                  ),
                                  emojiAtlas: EmojiAtlas.instance,
                                  controller: engine,
                                ),
                              )
                            : FlameBarrageWidget(
                                config: _barrageConfig(style, danmakuFps, family: danmakuFamily, area: style.area),
                                emojiAtlas: EmojiAtlas.instance,
                                controller: engine,
                              ),
                      ),
                    ),
                  // The compact window's bottom mode keeps the transport clear:
                  // recent messages sit above the chrome instead of flying over
                  // the picture, and never grow past a third of a short window.
                  // The list floats on the picture with no plate or veil, the
                  // solid bottom bar below carries the compact chrome.
                  if (mini && bottomDanmaku)
                    PositionedDirectional(
                      start: 0,
                      end: 0,
                      bottom: 0,
                      child: IgnorePointer(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final stripHeight = math.min(84, constraints.maxHeight * .28).toDouble();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(height: stripHeight, child: const RoomDanmakuStrip(onVideo: true)),
                                const SizedBox(height: 64),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  // The gesture layer: a tap shows or hides the bar, a double tap
                  // enters or leaves fullscreen, a vertical drag and the wheel set
                  // the volume. The compact window keeps only the window verbs:
                  // dragging the picture moves the small window (its native caption
                  // is hidden) and a double press brings it back.
                  //
                  // A paused picture keeps this too: the tap still answers it, and a
                  // stream that answers no gesture while it is stopped reads as a
                  // frozen player. The way back to play is the bar's own button,
                  // which stays up for as long as the pause does.
                  if (barOverPicture)
                    Positioned.fill(
                      bottom: dockReserve,
                      child: Listener(
                        onPointerSignal: (event) {
                          // The lock and the open catalogue both own the wheel:
                          // scrolling over a quality card must not turn the
                          // volume under it — nor over the danmaku settings,
                          // whose sliders would slide with it.
                          if (_locked || _panelOpen || _danmakuSettingsOpen) return;
                          if (event is PointerScrollEvent && event.scrollDelta.dy != 0) {
                            _wheelVolume(event.scrollDelta.dy);
                          }
                        },
                        onPointerDown: _holdDanmaku,
                        onPointerMove: _releaseDanmakuOnMove,
                        onPointerCancel: (_) => _releaseDanmaku(),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapUp: mini ? (details) => _compactTap(details.kind) : (_) => unawaited(_onPictureTap()),
                          // A right press is the window-fullscreen toggle — in
                          // from the page, out again on the next one; the same
                          // verb the bar's button and the caption carry.
                          onSecondaryTapUp: (_) {
                            _releaseDanmaku();
                            if (_locked || mini) return;
                            // The right press dismisses the overlays the same
                            // single click would — a settings panel left up
                            // would ride onto the fullscreen presentation with
                            // its barrier still eating clicks.
                            _hidePicker();
                            _closeDanmakuSettings();
                            final committed = ref.read(roomProvider).handle?.id;
                            if (committed == null) return;
                            unawaited(ref.read(roomPresentationProvider.notifier).toggleWindowFullscreen(committed));
                          },
                          // With the switch off no long-press recognizer is registered,
                          // so it never holds back a drag.
                          onLongPressStart: longPressInteraction ? (_) => unawaited(_onPictureLongPress()) : null,
                          // A long press cancels the tap first; releasing here would
                          // drop the message before _onPictureLongPress can take it.
                          onLongPressCancel: _releaseDanmaku,
                          onDoubleTap: () {
                            _releaseDanmaku();
                            if (_locked) return;
                            if (mini) {
                              widget.onLeave();
                              return;
                            }
                            // The fullscreen button's own verb: the reference's double
                            // tap, its button and F are one toggle — the page's
                            // shape-aware one when it hands one over — and play and
                            // pause keep the bar's button. A catalogue left open would
                            // only float over the picture in its new box, so the double
                            // tap puts it away the way a single tap would.
                            _hidePicker();
                            if (widget.onFullscreen case final onFullscreen?) {
                              onFullscreen();
                              return;
                            }
                            final committed = ref.read(roomProvider).handle?.id;
                            if (committed == null) return;
                            unawaited(ref.read(roomPresentationProvider.notifier).toggleFullscreen(committed));
                          },
                          // The compact window is dragged by its picture: it has no
                          // caption of its own to grab. The main window is not — its
                          // title band is the handle (see _roomAppBar), which frees the
                          // whole picture for the two adjustment halves below.
                          onPanStart: mini
                              ? (_) {
                                  final window = ref.read(windowsPipWindowProvider);
                                  if (window != null) unawaited(window.startDragging());
                                }
                              : null,
                          // Where the finger went down decides what the drag is (see
                          // _pictureDragAt); by its start it has already moved.
                          onVerticalDragDown: mini ? null : (details) => _dragDown = details,
                          onVerticalDragStart: mini
                              ? null
                              : (details) {
                                  _releaseDanmaku();
                                  final drag = _pictureDragAt(_dragDown, details);
                                  _pictureDrag = drag;
                                  switch (drag) {
                                    case _PictureDrag.adjust:
                                      final width =
                                          context.size?.width ?? AdaptiveLayoutScope.of(context).area.size.width;
                                      _beginPictureDrag(details.localPosition.dx, width);
                                    case _PictureDrag.switchRoom:
                                      _portraitSwipeDy = 0;
                                    case _PictureDrag.restore:
                                      _restoreTravel = 0;
                                    case null:
                                      // Locked, or the system's edge: the drag is not
                                      // the picture's.
                                      break;
                                  }
                                },
                          onVerticalDragUpdate: mini
                              ? null
                              : (details) {
                                  switch (_pictureDrag) {
                                    case _PictureDrag.adjust:
                                      _dragPictureBy(details.delta.dy);
                                    case _PictureDrag.switchRoom:
                                      _portraitSwipeDy += details.delta.dy;
                                    case _PictureDrag.restore:
                                      _restoreTravel = (_restoreTravel - details.delta.dy).clamp(0.0, double.infinity);
                                    case null:
                                      break;
                                  }
                                },
                          onVerticalDragEnd: mini
                              ? null
                              : (details) {
                                  final drag = _pictureDrag;
                                  _pictureDrag = null;
                                  _dragDown = null;
                                  final velocity = details.primaryVelocity ?? 0;
                                  switch (drag) {
                                    case _PictureDrag.switchRoom:
                                      final dy = _portraitSwipeDy + velocity * 0.08;
                                      _portraitSwipeDy = 0;
                                      if (dy.abs() < 80) return;
                                      widget.onPortraitSwipe?.call(dy < 0 ? 1 : -1);
                                    case _PictureDrag.restore:
                                      final upward = _restoreTravel;
                                      _restoreTravel = 0;
                                      if (_swipeRestoresPanel(upward: upward, velocity: velocity)) {
                                        widget.onPortraitRestore?.call();
                                      }
                                    case _PictureDrag.adjust || null:
                                      break;
                                  }
                                },
                          onVerticalDragCancel: mini
                              ? null
                              : () {
                                  _pictureDrag = null;
                                  _dragDown = null;
                                  _portraitSwipeDy = 0;
                                  _restoreTravel = 0;
                                },
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  if (_volumeHud case final volume?)
                    Positioned.fill(
                      bottom: dockReserve,
                      child: Center(
                        // The glyph names the figure, so a drag on the left half
                        // never reads as the volume it is not.
                        child: PlayerVolumeHud(value: volume, icon: _hudIsBrightness ? DsIcons.sun : null),
                      ),
                    ),
                  if (picture.kind != RoomPictureKind.none)
                    Positioned.fill(
                      bottom: dockReserve,
                      // The flight's landing: the state layer the room's cover
                      // becomes. The slot only anchors the ghost's rect — the
                      // layer's own content (backdrop, veil, state card) keeps
                      // drawing, since a live picture cannot be hidden for a
                      // landing; the ghost hands over to it by fading.
                      child: PlSharedElementTarget(
                        tag: roomInfo == null ? null : 'room:${roomInfo.identityKey}',
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // The reference draws the room's own cover behind a picture
                            // that is not there: an offline room reads as *that room*, not
                            // as a black screen with a sentence on it.
                            if (picture.dim == RoomPictureDim.cover && roomInfo != null)
                              _RoomCoverBackdrop(room: roomInfo),
                            // A card that offers no verb must not eat the pointer: the
                            // pause's own word is not a control, and the picture's tap,
                            // double tap and drags have to reach the gesture layer
                            // under it. A card that does carry buttons keeps its scrim.
                            IgnorePointer(
                              ignoring: picture.actions.isEmpty,
                              child: ColoredBox(
                                color: _veilOf(
                                  picture.dim,
                                  withCover: picture.dim == RoomPictureDim.cover && roomInfo != null,
                                ),
                              ),
                            ),
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                spacing: DsSpace.s12,
                                children: [
                                  if (picture.busy)
                                    const DsSpinner(style: DsSpinnerStyle(size: 20, color: _onVideoSubtle))
                                  else if (_pictureMarkOf(picture.kind) case final mark?)
                                    Container(
                                      width: 64,
                                      height: 64,
                                      alignment: Alignment.center,
                                      decoration: DsBoxDecoration(
                                        color: OnVideoColors.inkSubtle.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: DsIcon(mark, size: 28, color: _onVideoMuted),
                                    ),
                                  Text(
                                    picture.title,
                                    textAlign: TextAlign.center,
                                    style: DsTheme.of(context).typography.title.copyWith(color: _onVideo),
                                  ),
                                  if (picture.reason case final reason?)
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 520),
                                      child: Text(
                                        reason,
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: DsTheme.of(context).typography.caption.copyWith(color: _onVideoMuted),
                                      ),
                                    ),
                                  if (picture.actions.isNotEmpty)
                                    Wrap(
                                      spacing: DsSpace.s8,
                                      runSpacing: DsSpace.s8,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        for (final (index, action) in picture.actions.indexed)
                                          PictureActionButton(
                                            action: action,
                                            autofocus: widget.autofocusFirstControl && index == 0,
                                          ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // The page's own layer: a chat that floats over the picture sits
                  // under the bars and panels, so choosing a quality while it is
                  // open still shows the catalogue.
                  if (!mini && bottomDanmaku && !widget.danmakuBelowPicture)
                    Positioned.fill(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(
                          bottom:
                              widget.bottomInset +
                              keyboardLift +
                              (flowDock ? dockReserve : dockSpec.height) +
                              DsSpace.s8,
                          end: widget.controlBarEndInset,
                        ),
                        child: Align(
                          alignment: AlignmentDirectional.bottomCenter,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final stripHeight = math.min(160, constraints.maxHeight * 0.32).toDouble();
                              if (stripHeight < 40) return const SizedBox.shrink();
                              return SizedBox(
                                height: stripHeight,
                                width: double.infinity,
                                child: const RoomDanmakuStrip(onVideo: true),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ?widget.overlay,
                  if (widget.topChrome case final topChrome?)
                    Positioned.fill(
                      child: PlayerOverlayVisibility(visible: !mini && !_locked && chromeVisible, child: topChrome),
                    ),
                  if (widget.edgeChrome case final edgeChrome?)
                    Positioned.fill(
                      child: PlayerOverlayVisibility(visible: !mini && (_locked || chromeVisible), child: edgeChrome),
                    ),
                  // The top band: the room's identity on the left and the tool
                  // cluster on the right, laid out in one row so the two can
                  // never stand on one another. The inline room's identity is
                  // its title (the page's own bar above carries the anchor, the
                  // follow and the system verbs); the capsule shapes — the
                  // immersive modes, the portrait fullscreen, the phone held
                  // sideways — fold the anchor, the follow and the facts' door
                  // into a glass capsule at the picture's top-left (the
                  // redesign's gcap). The cluster (the redesign's tcluster)
                  // holds the session verbs — the small window, the recorder
                  // and the room's more container — in one glass pill, text
                  // chips on a narrow picture.
                  if (widget.showTopBar && !mini && !widget.tv && showBar)
                    PositionedDirectional(
                      top: widget.topInset,
                      start: 0,
                      end: widget.topBarEndInset,
                      child: PlayerChromeReveal(
                        shift: -12,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final stageWidth = constraints.maxWidth;
                            final cluster = capsuleIdentity
                                ? null
                                : _TopToolCluster(
                                    room: room,
                                    onWake: _wake,
                                    onMore: widget.onMore,
                                    narrow: stageWidth < 460,
                                    locked: _locked,
                                  );
                            // A desktop window that shows a capsule shape has no
                            // strip of its own: the page fills the window, so the
                            // shell's caption stands down (see
                            // _PlayerWindowChrome), and nothing drew the window's
                            // three keys or a band to move it by. The corner gets
                            // both, over the cluster. A presentation mode that
                            // owns the window keeps neither: the system fullscreen
                            // has no window to size or move, and the window
                            // fullscreen carries its own caption above.
                            final ownCaption =
                                capsuleIdentity &&
                                WindowChromeState.drawsCaptionControls &&
                                presentation == PresentationMode.normal;
                            // The window fullscreen strips the capsule's back
                            // door: the caption strip above already carries the
                            // way out, and the system fullscreen keeps the
                            // arrow — there it is the only way back.
                            final showOverlayBack =
                                capsuleIdentity &&
                                presentation == PresentationMode.normal &&
                                !widget.portraitFullscreen;
                            final identity = capsuleIdentity
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (showOverlayBack)
                                        Padding(
                                          padding: const EdgeInsetsDirectional.only(end: 8),
                                          child: RoomOverlaySquareButton(
                                            icon: DsIcons.arrowLeft,
                                            label: context.t.common.back,
                                            onPressed: widget.onLeave,
                                          ),
                                        ),
                                      const Flexible(child: RoomOverlayRoomBar()),
                                    ],
                                  )
                                : widget.showTopBack
                                ? PlayerGlassPill(
                                    child: PlayerBarButton(
                                      icon: DsIcons.chevronLeft,
                                      label: context.t.common.back,
                                      onPressed: widget.onLeave,
                                    ),
                                  )
                                : widget.showTitleCaption
                                ? const _RoomTitleCaption()
                                : const SizedBox.shrink();
                            final leadingInset = capsuleIdentity || widget.showTopBack;
                            final leading = Padding(
                              padding: EdgeInsetsDirectional.only(
                                start: leadingInset ? DsSpace.s12 : 0,
                                top: leadingInset ? DsSpace.s12 : 0,
                              ),
                              child: Align(alignment: AlignmentDirectional.centerStart, child: identity),
                            );
                            final trailingRow = capsuleIdentity
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    spacing: DsSpace.s8,
                                    children: [
                                      const RoomRecordingAction(scrim: true),
                                      ?widget.topTrailingExtra,
                                      if (room.room != null && stageWidth >= 480)
                                        RoomOverlaySquareButton(
                                          icon: DsIcons.arrowLeftRight,
                                          label: context.t.room.switchRoom,
                                          size: 34,
                                          iconSize: 20,
                                          onPressed: () {
                                            _wake();
                                            unawaited(openRoomSwitcher(context, ref, current: room.room!));
                                          },
                                        ),
                                      if (widget.onMore != null)
                                        RoomOverlaySquareButton(
                                          icon: DsIcons.ellipsis,
                                          label: context.t.common.more,
                                          size: 34,
                                          iconSize: 20,
                                          onPressed: () {
                                            _wake();
                                            widget.onMore!();
                                          },
                                        ),
                                    ],
                                  )
                                : widget.topTrailingExtra == null
                                ? cluster!
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    spacing: DsSpace.s8,
                                    children: [widget.topTrailingExtra!, cluster!],
                                  );
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  // The band left of the cluster is the window's
                                  // handle where this band is the caption: the
                                  // capsule and the air beside it both move it.
                                  child: ownCaption
                                      ? _WindowDragBand(
                                          child: Row(
                                            children: [
                                              Flexible(child: leading),
                                              const SizedBox(width: DsSpace.s8),
                                            ],
                                          ),
                                        )
                                      : Row(
                                          children: [
                                            Flexible(child: leading),
                                            const SizedBox(width: DsSpace.s8),
                                          ],
                                        ),
                                ),
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(top: DsSpace.s12),
                                  child: ownCaption
                                      ? Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          spacing: DsSpace.s8,
                                          children: [
                                            const WindowCaptionControls(
                                              height: DsSpace.s8 * 4,
                                              ink: OnVideoColors.foreground,
                                            ),
                                            trailingRow,
                                          ],
                                        )
                                      : trailingRow,
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  // The TV keeps the full strip: the ten-foot room owns the
                  // whole screen, so the identity, the follow and the verbs all
                  // belong on it, on one reachable row. A locked picture keeps
                  // the strip like the pointer paths do — the more pill is the
                  // only way back to the unlock, and a strip that hid would
                  // leave the remote in a room it cannot un-blind.
                  if (widget.showTopBar && (showBar || _locked) && !mini && widget.tv)
                    PositionedDirectional(
                      top: 0,
                      start: 0,
                      end: 0,
                      child: _PlayerTopBar(
                        room: room,
                        onLeave: widget.onLeave,
                        onWake: _wake,
                        onMore: widget.onMore,
                        endInset: widget.topBarEndInset,
                        locked: _locked,
                      ),
                    ),
                  // The compact window's own strip: its caption is hidden, so this is
                  // the only place that carries the window verbs. It never hides —
                  // without it the small window would have no way back.
                  // A running capture outlives the chrome: whether the disk is
                  // still filling must not need a mouse wiggle to answer, and the
                  // strip's own copy hides with the bar. This is the quiet-hours
                  // version of it — the same control, so tapping it stops.
                  // While a take is writing and the immersive chrome has
                  // settled away, its clock stays at the top-right corner.
                  if (!mini && !widget.tv && capsuleIdentity)
                    PositionedDirectional(
                      top: widget.topInset + DsSpace.s12,
                      end: widget.topBarEndInset,
                      child: PlayerOverlayVisibility(
                        visible: recording && !_locked && !chromeVisible,
                        child: const RoomRecordingAction(scrim: true),
                      ),
                    ),
                  // The compact window's own chrome (CompactRoomChrome): the
                  // exit and the name top-left, the close top-right, the
                  // transport along the bottom with the pin at its end. The
                  // pointer decides when it shows — in, and it comes; out, and
                  // it goes — with the paused window keeping it and a take in
                  // flight keeping its dot. No lock, no stream menus, no more:
                  // those live in the room the exit leads back to.
                  if (mini)
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, constraints) => CompactRoomChrome(
                          visible: chromeVisible,
                          width: constraints.maxWidth,
                          control: PlayerBarTier.controlFootprint(context),
                          onExit: widget.onLeave,
                          onClose: widget.onCloseRoom ?? widget.onLeave,
                          onWake: _wake,
                          // The compact window has no caption: the bar hands
                          // its drags to the same window move the picture
                          // starts, so grabbing the title moves the window
                          // exactly like grabbing the picture.
                          onDragStart: () {
                            final window = ref.read(windowsPipWindowProvider);
                            if (window != null) unawaited(window.startDragging());
                          },
                          onTogglePin: () {
                            final next = !ref.read(playbackSettingsProvider).windowsPipAlwaysOnTop;
                            unawaited(
                              ref.read(playbackSettingsProvider.notifier).setWindowsPipAlwaysOnTop(value: next),
                            );
                            // The window may be on its way down when the
                            // toggle lands: a rejected platform verb must not
                            // fall into the zone unheard (the huya player's
                            // own net).
                            unawaited(
                              ref.read(desktopWindowHostProvider).setAlwaysOnTop(value: next).catchError((Object _) {}),
                            );
                          },
                        ),
                      ),
                    ),
                  // The dock keeps its room only while a bar is still on its
                  // way: a room that failed, is off or was refused never gets
                  // one, and the empty dock would sit at the foot of the
                  // picture as a bar with nothing in it.
                  if (flowDock && handle == null && !_locked && picture.kind.opening)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: widget.bottomInset + keyboardLift,
                      child: Container(
                        height: dockSpec.height,
                        decoration: const BoxDecoration(
                          color: RoomChrome.sidebar,
                          border: Border(top: BorderSide(color: RoomChrome.border)),
                        ),
                      ),
                    ),
                  if (showBar && !mini)
                    Positioned(
                      bottom: widget.bottomInset + keyboardLift,
                      left: 0,
                      right: widget.controlBarEndInset,
                      child: PlayerChromeReveal(
                        shift: 12,
                        child: MouseRegion(
                          onEnter: (_) => _autoHide.cancel(),
                          onExit: (_) => _autoHide.schedule(),
                          // The bar stands over the gesture layer and keeps the pointer
                          // from it, yet it is the floor of the portrait full screen's
                          // restore band: the swipe up is listened for here as well.
                          child: _RestoreSwipe(
                            onRestore: widget.onPortraitRestore,
                            child: _ControlBar(
                              key: _barKey,
                              handle: handle,
                              onWake: _wake,
                              onDanmakuSettings: _toggleDanmakuSettings,
                              danmakuSettingsAnchor: _danmakuSettingsAnchor,
                              danmakuSettingsOpen: _danmakuSettingsOpen,
                              overlayDock: !flowDock && widget.immersive && !widget.portraitFullscreen,
                              flyingDanmaku: widget.flyingDanmaku,
                              streamPickers: ({required catalogues, required spec}) => _StreamPickerRow(
                                room: room,
                                open: _openPicker,
                                anchors: _pickerAnchors,
                                catalogues: catalogues,
                                spec: spec,
                                onToggle: _togglePicker,
                              ),
                              autofocusPlay: widget.autofocusFirstControl,
                              portraitFullscreen: widget.portraitFullscreen,
                              onFullscreen: widget.onFullscreen,
                              shaded: widget.controlBarShade,
                              startInset: widget.controlBarStartInset,
                            ),
                          ),
                        ),
                      ),
                    )
                  // The bar away, the picture keeps the shared idle line along
                  // its bottom edge: a live stream has no played share, so the
                  // line is the faint track alone — an affordance to wake the
                  // chrome from that thickens under the pointer first.
                  else if (playing && !mini && handle != null && !_locked && !widget.portraitFullscreen)
                    Positioned(
                      bottom: widget.bottomInset + keyboardLift,
                      left: 0,
                      right: widget.controlBarEndInset,
                      child: _RestoreSwipe(
                        onRestore: widget.onPortraitRestore,
                        child: PlayerIdleProgress(onWake: _wake),
                      ),
                    ),
                  // The open catalogue, above the bar that raised it. The layer
                  // is the panel's own modal: the keyboard lands on it (Escape
                  // puts the card away instead of leaving the presentation), and
                  // the transparent fill under the card takes an outside tap —
                  // the picture behind it unchanged, the panel gone with the
                  // click.
                  if (_openPicker case final picker?)
                    Positioned.fill(
                      child: Focus(
                        focusNode: _panelFocus,
                        autofocus: true,
                        onKeyEvent: (node, event) {
                          if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.escape) {
                            return KeyEventResult.ignored;
                          }
                          _hidePicker();
                          return KeyEventResult.handled;
                        },
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _hidePicker),
                            ),
                            PlayerPanelHost(
                              anchorKey: _pickerAnchor(picker),
                              barKey: _barKey,
                              width: _panelWidth(picker),
                              child: _pickerPanel(context.t, picker),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // The danmaku settings panel, hung above the bar's gear: the
                  // quick sliders (area, size, opacity, speed) and the way to
                  // the advanced settings, the same panel layer the pickers
                  // take — an outside tap or Escape closes it, the picture
                  // behind it unchanged.
                  if (_danmakuSettingsOpen)
                    Positioned.fill(
                      child: Focus(
                        focusNode: _panelFocus,
                        autofocus: true,
                        onKeyEvent: (node, event) {
                          if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.escape) {
                            return KeyEventResult.ignored;
                          }
                          _closeDanmakuSettings();
                          return KeyEventResult.handled;
                        },
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _closeDanmakuSettings),
                            ),
                            PlayerPanelHost(
                              anchorKey: _danmakuSettingsAnchor,
                              barKey: _barKey,
                              width: 280,
                              child: PlayerOverlayPanel(
                                title: context.t.settings.navDanmaku,
                                width: 280,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(DsSpace.s12, 0, DsSpace.s12, DsSpace.s6),
                                    child: PlayerDanmakuQuickControls(
                                      // The room owns the 贴底 choice: its
                                      // strip is the only one the app draws.
                                      showDisplayMode: true,
                                      onWake: _wake,
                                      onAdvanced: () {
                                        _closeDanmakuSettings();
                                        unawaited(showDanmakuAdvancedPanel(context));
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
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
  }
}
