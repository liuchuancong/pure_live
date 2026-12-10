import 'dart:async' show Completer, Timer, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flame_barrage/flame_barrage.dart' show EmojiAtlas, FlameBarrageWidget;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:media_core/media_core.dart' show MediaPlayerView, PlayerHandle;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/room/chat/messages/room_chat.dart' show RoomDanmakuStrip;
import 'package:pure_live/modules/live/room/controller/room_controller.dart' show barrageProvider, roomProvider;
import 'package:pure_live/modules/live/room/page/details/audio_only_cover.dart' show AudioOnlyCover;
import 'package:pure_live/modules/live/room/page/player_surface/player_surface.dart' show CompactRoomChrome, resolveRoomDanmakuVisibility;
import 'package:pure_live/shared/shared.dart';

/// The app-level floating live-room player (the reference's `floatPlay`).
///
/// Leaving a playing room with the setting on keeps its `PlayerHandle` alive
/// and inserts this overlay above the root navigator, so browsing other pages
/// does not stop the stream. The room controller outlives the room page; the
/// page only skips its usual close when handing over.
final class FloatingRoomPlayer {
  FloatingRoomPlayer._();

  static OverlayEntry? _entry;
  static bool _scheduled = false;
  static int _generation = 0;

  /// Whether the root overlay exists right now, so a leaving room can decide
  /// to hand off instead of stopping when the host is already tearing down.
  ///
  /// The key's context is the navigator's own element and the overlay is its
  /// child — an ancestor lookup from there finds nothing, which is why [show]
  /// reaches the overlay through the navigator's state instead.
  static bool get canShow {
    final navigator = rootNavigatorKey.currentState;
    return navigator != null && navigator.mounted && navigator.overlay != null;
  }

  /// Inserts the window above every route once the current frame is done;
  /// the future answers whether the window is (or will be) on screen. A
  /// caller that is about to lose its State must treat a false answer as
  /// "no handoff happened" and stop the room itself — the overlay never
  /// silently swallows a live handle.
  static Future<bool> show() {
    if (_entry != null) return Future.syncValue(true);
    if (_scheduled) return _showCompleter!.future;
    _scheduled = true;
    _showCompleter = Completer<bool>();
    final generation = ++_generation;
    final completer = _showCompleter!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Anything but a successful insert must complete false and release
      // the schedule flag, or the next show would be blocked forever.
      void abort() {
        _scheduled = false;
        if (_showCompleter == completer) _showCompleter = null;
        if (!completer.isCompleted) completer.complete(false);
      }

      if (generation != _generation) {
        abort();
        return;
      }
      final context = rootNavigatorKey.currentContext;
      if (context == null) {
        abort();
        return;
      }
      // The root navigator owns its overlay; an ancestor lookup from the
      // navigator's own element finds nothing (the overlay is its child),
      // so the state's own handle is the way in.
      final navigator = rootNavigatorKey.currentState;
      final overlay = (navigator != null && navigator.mounted) ? navigator.overlay : null;
      if (overlay == null) {
        abort();
        return;
      }
      final entry = OverlayEntry(builder: (_) => const FloatingRoomPlayerView());
      try {
        overlay.insert(entry);
      } on Object {
        abort();
        return;
      }
      _entry = entry;
      _scheduled = false;
      if (_showCompleter == completer) _showCompleter = null;
      if (!completer.isCompleted) completer.complete(true);
    });
    return completer.future;
  }

  /// Removes the window; the caller decides whether to stop the room.
  static void hide() {
    _generation++;
    _scheduled = false;
    final completer = _showCompleter;
    _showCompleter = null;
    if (completer != null && !completer.isCompleted) completer.complete(false);
    final entry = _entry;
    _entry = null;
    if (entry != null && entry.mounted) entry.remove();
  }

  static Completer<bool>? _showCompleter;
}

/// The mini window: the live picture (or audio-only cover), a band at the top
/// that moves it, a resize corner (the desktop's), and the chrome the compact
/// window wears — the way back and the streamer's name top-left, the close
/// top-right, the transport along the bottom. The chrome rides the pointer on
/// a desktop and a tap on a touch screen; the picture is the whole window the
/// rest of the time. Controls are text-free with semantics labels so the
/// window stays usable on touch and desktop.
final class FloatingRoomPlayerView extends ConsumerStatefulWidget {
  /// Creates the overlay content.
  const FloatingRoomPlayerView({super.key});

  @override
  ConsumerState<FloatingRoomPlayerView> createState() => _FloatingRoomPlayerViewState();
}

/// The rim of the floating window a drag is pulling: each edge sets the
/// window's size along the picture's own ratio, the opposite rim staying put.
enum _FloatingResizeEdge { top, bottom, left, right }

/// How thick the window's draggable rim is, in logical pixels.
const double _kFloatingRim = 6;

final class _FloatingRoomPlayerViewState extends ConsumerState<FloatingRoomPlayerView> {
  /// The width the viewer pulled, or null to follow the size preset.
  double? _width;
  Offset? _origin;

  /// The rim a drag is pulling, where the window stood when the drag began,
  /// and how far the pointer has travelled since — the rim math is all
  /// relative to the start, so a rebuild mid-drag cannot drift the edge.
  _FloatingResizeEdge? _resizeEdge;
  Offset? _resizeStartOrigin;
  double? _resizeStartWidth;
  Offset _resizeDelta = Offset.zero;

  /// Whether the pointer is over the window.
  bool _hovered = false;

  /// Whether a tap brought the chrome up and its afterglow has not run out.
  bool _tapShown = false;
  Timer? _tapTimer;

  /// Whether a keyboard or remote is operating the chrome.
  bool _controlsFocused = false;

  @override
  void initState() {
    super.initState();
    // The Android small window shows this same player; it fills the window.
    FloatingOverlay.active.addListener(_overlayChanged);
  }

  @override
  void dispose() {
    _tapTimer?.cancel();
    FloatingOverlay.active.removeListener(_overlayChanged);
    super.dispose();
  }

  /// Whether the chrome is showing: the pointer is over the window, a tap
  /// brought it up moments ago, the stream is not playing — there is no way
  /// back to a paused picture otherwise — or the viewer asked for the
  /// controls to stay.
  bool get _chromeVisible =>
      _hovered ||
      _tapShown ||
      _controlsFocused ||
      !ref.read(roomProvider).playback.playing ||
      ref.read(playbackSettingsProvider).controlsAutoHideSeconds <= 0;

  /// A tap on the picture. A finger has no hover to show the chrome with, so
  /// the tap is its toggle: up, then down on the next one.
  void _onPictureTap(TapUpDetails details) {
    if (details.kind == PointerDeviceKind.touch && _tapShown) {
      _tapTimer?.cancel();
      setState(() => _tapShown = false);
      return;
    }
    _pokeChrome();
  }

  /// Brings the chrome up and arms the idle that puts it away again — the
  /// same delay the full-size room's bar takes, and no timer at all where the
  /// viewer asked for the controls to stay.
  void _pokeChrome() {
    _tapTimer?.cancel();
    if (!_tapShown) setState(() => _tapShown = true);
    final seconds = ref.read(playbackSettingsProvider).controlsAutoHideSeconds;
    if (seconds <= 0) return;
    _tapTimer = Timer(Duration(seconds: seconds), () {
      if (mounted) setState(() => _tapShown = false);
    });
  }

  void _onControlsFocus(bool focused) {
    if (!mounted || _controlsFocused == focused) return;
    setState(() => _controlsFocused = focused);
    if (focused) {
      _tapTimer?.cancel();
      if (_tapShown) setState(() => _tapShown = false);
    } else {
      _pokeChrome();
    }
  }

  /// Starts a rim drag with the window as it stands. The edge follows the
  /// pointer; the parallel side follows the picture's ratio.
  void _beginResize(_FloatingResizeEdge edge, double left, double top, double width) {
    _resizeEdge = edge;
    _resizeStartOrigin = Offset(left, top);
    _resizeStartWidth = width;
    _resizeDelta = Offset.zero;
  }

  /// One update of a rim drag: the pulled edge follows the pointer, the
  /// opposite rim stays put, and the window never leaves [bounds]. Which rim
  /// anchors the drag is what keeps a left or top pull from sliding the whole
  /// window instead of resizing it.
  void _dragResize(Offset delta, {required double ratio, required Rect bounds}) {
    final edge = _resizeEdge;
    final startOrigin = _resizeStartOrigin;
    final startWidth = _resizeStartWidth;
    if (edge == null || startOrigin == null || startWidth == null) return;
    _resizeDelta += delta;
    final startHeight = startWidth / ratio;
    var origin = startOrigin;
    final double ceiling;
    final double width;
    switch (edge) {
      case _FloatingResizeEdge.right || _FloatingResizeEdge.bottom:
        ceiling = math.min(720, math.min(bounds.right - startOrigin.dx, (bounds.bottom - startOrigin.dy) * ratio));
        final pulled = edge == _FloatingResizeEdge.bottom ? _resizeDelta.dy * ratio : _resizeDelta.dx;
        width = (startWidth + pulled).clamp(200.0, math.max(200.0, ceiling)).toDouble();
      case _FloatingResizeEdge.left:
        final rightEdge = startOrigin.dx + startWidth;
        ceiling = math.min(720, math.min(rightEdge - bounds.left, (bounds.bottom - startOrigin.dy) * ratio));
        width = (startWidth - _resizeDelta.dx).clamp(200.0, math.max(200.0, ceiling)).toDouble();
        origin = Offset(rightEdge - width, startOrigin.dy);
      case _FloatingResizeEdge.top:
        final bottomEdge = startOrigin.dy + startHeight;
        ceiling = math.min(720, math.min(bounds.right - startOrigin.dx, (bottomEdge - bounds.top) * ratio));
        width = (startWidth - _resizeDelta.dy * ratio).clamp(200.0, math.max(200.0, ceiling)).toDouble();
        origin = Offset(startOrigin.dx, bottomEdge - width / ratio);
    }
    setState(() {
      _width = width;
      _origin = origin;
    });
  }

  /// Ends a rim drag and remembers the pulled size for the next entry, the
  /// way the corner pullers already do.
  void _endResize({required bool portrait, required double base}) {
    final pulled = _width;
    final active = _resizeEdge != null;
    _resizeEdge = null;
    _resizeStartOrigin = null;
    _resizeStartWidth = null;
    _resizeDelta = Offset.zero;
    if (!active || pulled == null) return;
    unawaited(ref.read(floatingWindowSettingsProvider.notifier).setScale(portrait: portrait, value: pulled / base));
  }

  void _overlayChanged() {
    if (mounted) setState(() {});
  }

  void _close() {
    final inWindow = FloatingOverlay.active.value;
    FloatingRoomPlayer.hide();
    // The ✕ means "I am done watching" on both hosts: the room stops, and the
    // page under the window leaves rather than showing an ended room next
    // time. The stop comes first — the page reads the still-playing room on a
    // pop as a leave and would hand it straight back to this overlay.
    unawaited(ref.read(roomProvider.notifier).close());
    if (inWindow) {
      unawaited(FloatingOverlay.close());
      // hide() has already scheduled this overlay's removal; pop the page
      // through the root navigator, the way _returnToRoom does.
      final page = rootNavigatorKey.currentContext;
      if (page != null && page.mounted && page.canPop()) page.pop();
    }
  }

  void _returnToRoom() {
    final room = ref.read(roomProvider).room;
    FloatingRoomPlayer.hide();
    if (room == null) return;
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    unawaited(context.push('/room/${Uri.encodeComponent(room.ref.platform)}/${Uri.encodeComponent(room.ref.roomId)}'));
  }

  /// Over other apps the window's expand brings the app back in front; the
  /// window goes as the activity starts, and the room page is still there.
  void _backToApp() => unawaited(FloatingOverlay.backToApp());

  @override
  Widget build(BuildContext context) {
    // The room object, not just its ref: a slow-refresh merge keeps the ref
    // while rewriting the metadata, and an audio-only window's cover and
    // title would otherwise hold the entry-time snapshot for good (the
    // chrome's identity watches the room itself and does move).
    final (handle, liveRoom, mediaAspectRatio, audioOnly) = ref.watch(
      roomProvider.select((state) => (state.handle, state.room, state.mediaAspectRatio, state.audioOnly)),
    );
    ref.listen<PlayerHandle?>(roomProvider.select((state) => state.handle), (previous, next) {
      if (next == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          FloatingRoomPlayer.hide();
          // A stream that stopped while the small window showed leaves nothing
          // behind on the other apps.
          if (FloatingOverlay.active.value) unawaited(FloatingOverlay.close());
        });
      }
    });
    // A pause from outside this window (tray, media keys, background gating)
    // must rebuild: the chrome's own visibility rule reads `playing`, and the
    // watch above does not carry it.
    ref.listen<bool>(roomProvider.select((state) => state.playback.playing), (previous, next) {
      if (previous != next && mounted) setState(() {});
    });
    // A size-preset change must reach the pulled width even while the window
    // sits empty: this build returns below when no stream is up, and a listen
    // past that return would only re-arm on the next playing build.
    ref.listen(floatingWindowSettingsProvider.select((value) => value.size), (previous, next) {
      if (previous != next && mounted) setState(() => _width = null);
    });
    // The chrome's visibility rule reads `controlsAutoHideSeconds` too: a
    // flip while the window is open must rebuild it, not wait for an
    // unrelated setState (the playing listen's rule above).
    ref.listen(playbackSettingsProvider.select((value) => value.controlsAutoHideSeconds), (previous, next) {
      if (previous != next && mounted) setState(() {});
    });
    if (handle == null || liveRoom == null) return const SizedBox.shrink();

    // In the Android window the viewport *is* the small window: the player
    // fills it rather than sitting in its usual corner of a page-sized screen.
    final inWindow = FloatingOverlay.active.value;
    final detected = mediaAspectRatio > 0 ? mediaAspectRatio : handle.combinedSnapshot.geometry.aspectRatio;
    final layout = PlaybackLayout.fromFacts(
      facts: AdaptiveLayoutScope.of(context),
      device: ref.watch(adaptiveDeviceProvider),
      mediaAspectRatio: detected,
    );
    final screen = layout.windowSize;
    final floating = ref.watch(floatingWindowSettingsProvider);
    // The small-window danmaku settings (the same ones the PiP surface
    // follows): the flying layer keeps running over the floating picture,
    // scaled for the window's width.
    final playback = ref.watch(playbackSettingsProvider);
    final style = ref.watch(danmakuStyleProvider);
    final danmakuFps = ref.watch(danmakuEffectiveFpsProvider);
    final pipScale = ref.watch(pipDanmakuScaleProvider);
    final danmakuFamily = resolvedFontFamily(style.fontFamily);
    final barrage = ref.watch(barrageProvider);
    final danmakuEnabled = playback.danmakuVisible && playback.miniDanmakuVisible && !audioOnly;
    final danmaku = resolveRoomDanmakuVisibility(
      enabled: danmakuEnabled,
      compact: true,
      pageShowsBottom: false,
      mode: playback.danmakuDisplayMode,
    );
    final bottomDanmaku = danmaku.bottom;
    final showDanmaku = danmaku.flying && barrage != null;
    final ratio = detected > 0 && detected.isFinite ? detected.clamp(0.5, 2.4) : 16 / 9;
    final portrait = layout.isPortraitMedia;
    final base = kFloatingWindowBaseWidth * floatingWindowSizeFactor(floating.size);
    final scale = portrait ? floating.portraitScale : floating.landscapeScale;
    final maxWidth = math.min(screen.width - 16, math.max(220, (screen.height - 16) * ratio)).toDouble();
    final width = inWindow ? screen.width : (_width ?? base * scale).clamp(200, math.max(200, maxWidth)).toDouble();
    final height = inWindow ? screen.height : width / ratio;
    // The overlay spans the whole screen, system bars included. Keeping the
    // home corner and the drag range inside the safe area: on a phone the
    // default bottom-right landing would put the 44px drag band under the
    // status bar's notch and the resize corner under the gesture bar, where
    // neither can be reached. (Both bounds keep min ≤ max so clamp never
    // throws on a window wider than the inset leaves.)
    final insets = MediaQuery.paddingOf(context);
    final maxX = inWindow ? 0.0 : math.max(insets.left, screen.width - width - 8 - insets.right);
    final maxY = inWindow ? 0.0 : math.max(insets.top, screen.height - height - 8 - insets.bottom);
    final origin = _origin ?? Offset(maxX, maxY);
    final left = inWindow ? 0.0 : math.max(insets.left, math.min(origin.dx, maxX));
    final top = inWindow ? 0.0 : math.max(insets.top, math.min(origin.dy, maxY));

    /// A rim handle: dragging it resizes the window along that edge, the
    /// opposite rim staying put. The pointer's cursor names the pull; a
    /// finger gets the same strip.
    Widget rim(_FloatingResizeEdge edge, MouseCursor cursor) {
      final bounds = Rect.fromLTRB(
        insets.left,
        insets.top,
        screen.width - 8 - insets.right,
        screen.height - 8 - insets.bottom,
      );
      return MouseRegion(
        cursor: cursor,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (_) => _beginResize(edge, left, top, width),
          onPanUpdate: (details) => _dragResize(details.delta, ratio: ratio, bounds: bounds),
          onPanEnd: (_) => _endResize(portrait: portrait, base: base),
          onPanCancel: () => _endResize(portrait: portrait, base: base),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: left,
          top: top,
          width: width,
          height: height,
          child: MouseRegion(
            // The pointer's presence is the chrome's on a desktop: in, and it
            // comes; out, and it goes.
            onEnter: (_) {
              if (!_hovered) setState(() => _hovered = true);
            },
            onExit: (_) {
              if (mounted && _hovered) setState(() => _hovered = false);
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(DsTheme.of(context).radii.card),
              child: ColoredBox(
                color: OnVideoColors.ground,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (audioOnly)
                      AudioOnlyCover(room: liveRoom)
                    else
                      MediaPlayerView(handle: handle, fit: playback.fit.boxFit),
                    if (showDanmaku)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: FlameBarrageWidget(
                            config: playerBarrageConfig(
                              style,
                              danmakuFps,
                              family: danmakuFamily,
                              compact: CompactDanmakuMetrics.resolve(
                                width: width,
                                auto: pipScale.auto,
                                pinnedScale: pipScale.scale,
                                configuredFontSize: style.fontSize,
                                configuredSpeed: style.baseSpeed,
                              ),
                            ),
                            emojiAtlas: EmojiAtlas.instance,
                            controller: barrage,
                          ),
                        ),
                      ),
                    if (bottomDanmaku)
                      PositionedDirectional(
                        start: 0,
                        end: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          // One continuous shade behind the strip and the bar
                          // below it: the veil deepens toward the window's
                          // bottom with no seam between the two layers.
                          child: DecoratedBox(
                            decoration: BoxDecoration(gradient: OnVideoColors.shade(edge: VerticalDirection.down)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  height: math.min(84, height * .28),
                                  child: const RoomDanmakuStrip(onVideo: true),
                                ),
                                // The compact transport bar's own band under the
                                // strip: control footprint plus its vertical
                                // paddings as the tier renders it today (the
                                // 44 drag band below is owned the same way).
                                const SizedBox(height: 64),
                              ],
                            ),
                          ),
                        ),
                      ),
                    // The picture's tap: where there is no pointer to hover
                    // with, it is what shows the chrome (and what puts it away).
                    Positioned.fill(
                      child: GestureDetector(behavior: HitTestBehavior.translucent, onTapUp: _onPictureTap),
                    ),
                    // The chrome the compact window wears too (CompactRoomChrome):
                    // the shared small window's chrome with the room's verbs.
                    // Over other apps the window's corner button brings the
                    // app back in front and the close ends the room; inside
                    // the app the way back returns to the room's page. No pin
                    // — the window sits above the page whatever — and the
                    // resize corner keeps the bottom-right.
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, constraints) => Focus(
                          canRequestFocus: false,
                          includeSemantics: false,
                          onFocusChange: _onControlsFocus,
                          child: CompactRoomChrome(
                            visible: _chromeVisible,
                            width: constraints.maxWidth,
                            control: PlayerBarTier.controlFootprint(context),
                            onExit: () => inWindow ? _backToApp() : _returnToRoom(),
                            // Over other apps the button's word is the shared
                            // chrome's own (返回应用); in the app it names the room.
                            exitLabel: inWindow ? null : context.t.room.backToRoom,
                            onClose: _close,
                            onWake: _pokeChrome,
                          ),
                        ),
                      ),
                    ),
                    // The band that moves the window: the top 44 px, laid over
                    // the chrome so the black bar itself is the grab — the
                    // title and avatar included, since their own text and
                    // images would otherwise swallow the press. It stays
                    // translucent: a drag outruns a press and moves the
                    // window, while a plain click still lands on the bar's
                    // buttons and empty spots.
                    PositionedDirectional(
                      start: 0,
                      top: 0,
                      end: 0,
                      height: 44,
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onPanUpdate: (details) {
                          if (inWindow) {
                            // Over other apps the native window itself moves;
                            // local offsets would only slide the picture inside
                            // an unmoving window.
                            unawaited(FloatingOverlay.moveBy(details.delta));
                            return;
                          }
                          final base = _origin ?? Offset(left, top);
                          setState(() => _origin = base + details.delta);
                        },
                      ),
                    ),
                    if (!inWindow)
                      PositionedDirectional(
                        end: 0,
                        bottom: 0,
                        child: Focus(
                          canRequestFocus: false,
                          includeSemantics: false,
                          onFocusChange: _onControlsFocus,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanUpdate: (details) {
                              final limit = math.max(220, math.min(720, maxWidth)).toDouble();
                              setState(() {
                                final current = _width ?? width;
                                _width = (current + details.delta.dx).clamp(220, limit).toDouble();
                              });
                            },
                            onPanEnd: (_) {
                              final pulled = _width;
                              if (pulled != null) {
                                unawaited(
                                  ref
                                      .read(floatingWindowSettingsProvider.notifier)
                                      .setScale(portrait: portrait, value: pulled / base),
                                );
                              }
                            },
                            child: PlayerBarButton(
                              icon: DsIcons.expand,
                              label: context.t.common.resizeWindow,
                              size: 44,
                              iconSize: 12,
                              onPressed: () {
                                final limit = math.max(220, math.min(720, maxWidth)).toDouble();
                                final smallest = math.min(240, limit);
                                final next = (width + 48 >= limit ? smallest : width + 48).toDouble();
                                if (next == width) return;
                                setState(() => _width = next);
                                unawaited(
                                  ref
                                      .read(floatingWindowSettingsProvider.notifier)
                                      .setScale(portrait: portrait, value: next / base),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    // The window's rim: every edge pulls the size along the
                    // picture's ratio, so a viewer reaches the nearest edge to
                    // the pointer instead of hunting the one corner. They sit
                    // above the chrome, whose controls stay clear of the rim.
                    if (!inWindow) ...[
                      PositionedDirectional(
                        top: 0,
                        start: 0,
                        end: 0,
                        height: _kFloatingRim,
                        child: rim(_FloatingResizeEdge.top, SystemMouseCursors.resizeUpDown),
                      ),
                      PositionedDirectional(
                        bottom: 0,
                        start: 0,
                        end: 0,
                        height: _kFloatingRim,
                        child: rim(_FloatingResizeEdge.bottom, SystemMouseCursors.resizeUpDown),
                      ),
                      PositionedDirectional(
                        top: 0,
                        bottom: 0,
                        start: 0,
                        width: _kFloatingRim,
                        child: rim(_FloatingResizeEdge.left, SystemMouseCursors.resizeLeftRight),
                      ),
                      PositionedDirectional(
                        top: 0,
                        bottom: 0,
                        end: 0,
                        width: _kFloatingRim,
                        child: rim(_FloatingResizeEdge.right, SystemMouseCursors.resizeLeftRight),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
