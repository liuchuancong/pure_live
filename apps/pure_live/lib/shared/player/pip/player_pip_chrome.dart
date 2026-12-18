import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/motion/pl_motion.dart';
import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart';
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/player/overlay/player_overlay.dart' show PlayerGlassPill;

/// Whether this host has windows of its own to fill — the three desktops.
/// The small window is a window there, shrunk from the app's own, and the
/// window verbs — the way back into it, the pin above other windows — exist
/// only on it.
bool get playerHasWindowHost =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux);

/// The air between two controls on the small window's bottom bar.
const double playerPipGap = DsSpace.s4;

/// The solid flat bars a room's small window wears: the same near-black
/// panel as the room's own Dock, with a single white hairline against the
/// picture and no floating pills or gradients.
const Color _pipSolidBar = Color(0xFF181B1E);
const Color _pipSolidHairline = Color(0x1FFFFFFF);

/// Extra horizontal chrome around one bottom bar verb. Controls sit directly
/// on the soft bottom gradient (matching the main player bar) rather than in
/// separate thick glass bubbles, so the extra horizontal overhead is zero.
const double playerPipGlassExtent = 0;

/// One control's horizontal footprint on the small window's bottom bar.
double playerPipPillExtent(double control, {double? extent}) => (extent ?? control) + playerPipGlassExtent;

/// One verb of the small window's bottom bar: the control, and the width it
/// asks for where it is not a plain control.
final class PlayerPipVerb {
  /// The verb's [child], one control wide unless [extent] says otherwise.
  const PlayerPipVerb({required this.child, this.extent});

  /// The control itself.
  final Widget child;

  /// The width the control takes on the bar; null is one control's footprint.
  final double? extent;
}

/// Unified chrome for compact PiP & floating windows across desktop and mobile:
/// - **Top**: a solid black bar flush with the window on a window that names
///   itself — the way back, the identity (avatar & name on a desktop host),
///   the window's mode verbs (e.g. the live room's audio mode and record
///   toggle) and the close. A window without an identity (a phone's system
///   PiP, its own chrome around it) keeps the floating glass pods. A
///   persistent recording alert outlives both.
/// - **Center** (touch/floating without desktop host): thumb play/pause pill.
/// - **Bottom**: clean gradient playback bar (transport, mute/volume, danmaku,
///   screenshot) with the window's pin at the bottom-right end, where it names
///   the window rather than the picture.
final class PlayerPipChrome extends StatelessWidget {
  /// The chrome of a window [width] wide.
  const PlayerPipChrome({
    required this.width,
    required this.control,
    required this.onRestore,
    required this.onClose,
    required this.onWake,
    this.onDragStart,
    this.visible = true,
    this.identity,
    this.restoreLabel,
    this.topTrailing = const [],
    this.playPause,
    this.progress,
    this.leading,
    this.sideVerb,
    this.verbs = const [],
    this.onTogglePin,
    this.pinned = false,
    this.alert,
    this.windowHost,
    this.solid = false,
    this.foot = true,
    super.key,
  });

  /// The window's width.
  final double width;

  /// One control's footprint: `PlayerBarTier.controlFootprint`.
  final double control;

  /// The way back: out of the small window and into the picture's page.
  final VoidCallback onRestore;

  /// "I am done watching": the picture stops and the window goes.
  final VoidCallback onClose;

  /// Restarts the host's idle timer after a press.
  final VoidCallback onWake;

  /// Starts the host window's own move when the top bar is dragged. The bar
  /// is opaque, so without this a window with no caption to grab — the
  /// desktop PiP — would swallow the press its picture carries everywhere
  /// else. Null (the in-app overlay, which moves itself) leaves the bar's
  /// empty stretches inert; buttons keep their clicks either way.
  final VoidCallback? onDragStart;

  /// Whether the chrome is showing.
  final bool visible;

  /// Optional identity placed beside exit PiP in the top-left pill.
  final Widget? identity;

  /// Accessible label & tooltip for the top-left exit PiP button.
  final String? restoreLabel;

  /// Optional mode verbs placed inside the top-right glass cluster before pin
  /// and close (for example the live room's audio-only toggle).
  final List<Widget> topTrailing;

  /// Play and pause, the middle of a phone's small window.
  final Widget? playPause;

  /// The line along the bottom edge above the bar (for VOD progress).
  final Widget? progress;

  /// The bar's first control on a desktop's window — play/pause.
  final Widget? leading;

  /// A floating verb at the picture's right-middle edge — the frame copy —
  /// vertically centered so the pointer reaches it without visiting either
  /// bar. Null draws none.
  final Widget? sideVerb;

  /// Playback/content verbs along the bottom bar.
  final List<PlayerPipVerb> verbs;

  /// Toggles the window's always-on-top z-order (desktop hosts).
  final VoidCallback? onTogglePin;

  /// Whether the window is currently pinned above others.
  final bool pinned;

  /// Persistent mark shown even when chrome hides (e.g. active recording dot).
  final Widget? alert;

  /// Whether this is a desktop window host; null reads [playerHasWindowHost].
  final bool? windowHost;

  /// Draws the flat room chrome on every host: one solid dark top bar and
  /// bottom bar with white hairlines, no floating glass pods or gradient,
  /// and no thumb pill — the live room's own small window style.
  final bool solid;

  /// Whether the chrome draws its bottom bar.
  final bool foot;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final host = windowHost ?? playerHasWindowHost;
    const gap = playerPipGap;
    final topControl = (host || solid) ? math.min(control, 32).toDouble() : control;
    final restore = PlayerBarButton(
      // The room's small windows return with an explicit back arrow at the
      // top-right corner; the shared PiP windows of the other players keep
      // their exit-PiP glyph at the left.
      icon: solid ? DsIcons.arrowLeft : DsIcons.pictureInPicture2,
      label: restoreLabel ?? (host ? t.player.pipOff : t.player.backToApp),
      size: topControl,
      onPressed: () {
        onWake();
        onRestore();
      },
    );
    final close = PlayerBarButton(
      icon: DsIcons.x,
      label: t.common.close,
      size: topControl,
      onPressed: () {
        onWake();
        onClose();
      },
    );
    final onTogglePin = this.onTogglePin;
    final pinButton = onTogglePin == null
        ? null
        : PlayerBarButton(
            icon: pinned ? DsIcons.pin : DsIcons.pinOff,
            label: pinned ? t.player.unpin : t.player.pinOnTop,
            selected: pinned,
            // The pin rides the bottom bar, so it takes the bar's own control
            // size — not the top row's cap, which made it read half the
            // transport's size beside it.
            size: control,
            onPressed: () {
              onWake();
              onTogglePin();
            },
          );
    final identity = this.identity;
    Widget topPill(Widget child) => PlayerGlassPill(
      child: Padding(padding: const EdgeInsets.all(DsSpace.s3), child: child),
    );
    // The strip is one piece where the window names itself: the way back, the
    // identity, the room's mode verbs and the close on a single bar, so the
    // title gives way inside one surface instead of two pods talking past each
    // other. A window with no identity (a phone's system PiP) keeps the pods
    // unless the solid room chrome owns every host.
    final merged = solid || (host && identity != null);
    final lead = topPill(restore);
    // The trailing pod still carries the room's mode verbs and the close; the
    // pin lives at the bar's bottom-right end, where it names the window.
    final trail = topPill(Row(mainAxisSize: MainAxisSize.min, spacing: DsSpace.s3, children: [...topTrailing, close]));

    // Budget bottom playback verbs against the bar's own width. The pin is
    // reserved first where it fits, so a running-take dot or a wide level
    // never pushes the window's own verb off its corner. A solid room window
    // without a pin is the app's floating one: its bottom-right resize corner
    // keeps a control's footprint clear.
    final endReserve = solid && pinButton == null ? math.max(control, 44) : 0.0;
    final barWidth = width - 2 * DsSpace.s12 - endReserve;
    var taken = 0.0;
    bool keep(double extent) {
      final room = taken == 0 ? extent : gap + extent;
      if (taken + room > barWidth) return false;
      taken += room;
      return true;
    }

    final pinKept = pinButton != null && keep(playerPipPillExtent(control));
    final transport = leading;
    final playPause = this.playPause;
    final seated = host || playPause == null;
    final kept = <Widget>[
      if (transport case final transport? when seated && keep(playerPipPillExtent(control))) transport,
      for (final verb in verbs)
        if (keep(playerPipPillExtent(control, extent: verb.extent))) verb.child,
    ];

    Widget reveal(Widget child) => _PipReveal(visible: visible, child: child);
    final progress = this.progress;
    return Stack(
      children: [
        // Soft top scrim for crisp legibility over bright video edges when the
        // floating glass pods are shown (the merged bar paints its own opaque
        // top strip, so a scrim behind it would be dead paint).
        if (!merged)
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            height: topControl + DsSpace.s24,
            child: IgnorePointer(
              child: reveal(
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: OnVideoColors.shade(
                      edge: VerticalDirection.up,
                      mid: OnVideoColors.scrim.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
            ),
          ),
        // The top row: a solid black bar flush with the window's top edge on a
        // window that names itself — the small window's own title bar, not a
        // capsule floating over the picture. A window that does not name
        // itself keeps the two glass pods. The identity is the only part of
        // either shape that yields.
        if (merged)
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            child: reveal(
              // The bar is the window's grab as well as its chrome: a drag
              // hands the press to the host's own window move, while a plain
              // click still lands on the buttons (the detector never absorbs
              // their taps — only a drag past the slop starts the move).
              GestureDetector(
                onPanStart: onDragStart == null ? null : (_) => onDragStart!(),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: solid ? _pipSolidBar : OnVideoColors.ground,
                    border: solid ? const Border(bottom: BorderSide(color: _pipSolidHairline)) : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s6),
                    child: Row(
                      spacing: DsSpace.s3,
                      children: [
                        if (!solid) restore,
                        if (identity != null)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s4),
                              // The identity yields first, as a loose child: a
                              // title longer than the bar ellipsizes, a narrower
                              // one keeps the row's own gaps.
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                heightFactor: 1,
                                child: identity,
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        ...topTrailing,
                        close,
                        if (solid) restore,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
        else
          PositionedDirectional(
            top: DsSpace.s8,
            start: DsSpace.s8,
            end: DsSpace.s8,
            child: Row(
              spacing: DsSpace.s6,
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: DsSpace.s6,
                      children: [
                        Flexible(child: reveal(lead)),
                        ?alert,
                      ],
                    ),
                  ),
                ),
                reveal(trail),
              ],
            ),
          ),
        // A take in flight keeps its mark with the bar away: the dot at the
        // corner is all that still says the disk is filling. The solid room
        // window keeps it where the record verb lives — top-right.
        if (merged && alert != null)
          PositionedDirectional(
            top: DsSpace.s8,
            start: solid ? null : DsSpace.s8,
            end: solid ? DsSpace.s8 : null,
            child: alert!,
          ),
        if (!host && playPause != null) Positioned.fill(child: Center(child: reveal(playPause))),
        // The frame copy floats at the picture's right-middle edge, between
        // the two rows, where neither bar crowds it.
        if (sideVerb case final side?)
          PositionedDirectional(
            top: 0,
            bottom: 0,
            end: DsSpace.s8,
            child: Center(
              child: reveal(
                solid
                    ? Container(
                        padding: const EdgeInsets.all(DsSpace.s3),
                        decoration: BoxDecoration(
                          color: OnVideoColors.scrim,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: OnVideoColors.edge),
                        ),
                        child: side,
                      )
                    : PlayerGlassPill(
                        child: Padding(padding: const EdgeInsets.all(DsSpace.s3), child: side),
                      ),
              ),
            ),
          ),
        if (foot)
          PositionedDirectional(
            bottom: 0,
            start: 0,
            end: 0,
            child: reveal(
              Container(
                padding: solid
                    ? const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8)
                    : const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s12, DsSpace.s12, DsSpace.s8),
                decoration: solid
                    ? const BoxDecoration(
                        color: _pipSolidBar,
                        border: Border(top: BorderSide(color: _pipSolidHairline)),
                      )
                    : BoxDecoration(
                        gradient: OnVideoColors.shade(edge: VerticalDirection.down, strong: OnVideoColors.scrimDeep),
                      ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s4,
                  children: [
                    ?progress,
                    Row(
                      spacing: gap,
                      children: [
                        ...kept,
                        // The window's pin, at the bar's end: bottom-right,
                        // where it names the window rather than the picture.
                        if (pinKept) ...[const Spacer(), pinButton],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Shows and hides a piece of the small window's chrome without taking it
/// down: the piece fades, stops taking the pointer and leaves the semantics
/// tree, so a hidden verb is neither tappable nor announced.
final class _PipReveal extends StatelessWidget {
  const _PipReveal({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        child: ExcludeFocus(
          excluding: !visible,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: PlMotion.of(context).quick,
            curve: PlMotion.of(context).fadeCurve,
            child: child,
          ),
        ),
      ),
    );
  }
}
