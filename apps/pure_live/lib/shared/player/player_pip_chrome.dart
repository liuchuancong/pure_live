import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/widgets.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/player/on_video_colors.dart';
import 'package:pure_live/shared/player/player_bar_tier.dart';
import 'package:pure_live/shared/player/player_overlay.dart' show PlayerGlassPill;

/// Whether this host has windows of its own to fill — the three desktops.
/// The small window is a window there, shrunk from the app's own, and the
/// window verbs — the way back into it, the pin above other windows — exist
/// only on it.
bool get playerHasWindowHost =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux);

/// The air between two controls on the small window's bar.
const double playerPipGap = DsSpace.s4;

/// The air a glass pill gives the control inside it.
const double playerPipGlassExtent = DsSpace.s4 * 2;

/// One control and its glass, measured before the bar places it.
double playerPipPillExtent(double control, {double? extent}) => (extent ?? control) + playerPipGlassExtent;

/// One verb of the small window's bar: the control, and the width it asks
/// for where it is not a plain control. The bar keeps what fits, so a verb
/// has to say how wide it is before it is laid out.
final class PlayerPipVerb {
  /// The verb's [child], one control wide unless [extent] says otherwise.
  const PlayerPipVerb({required this.child, this.extent});

  /// The control itself, without its glass.
  final Widget child;

  /// The width the control takes inside its glass; null is one control's
  /// footprint.
  final double? extent;
}

/// The chrome of a window this small — the one chrome every video page's
/// small window wears, where it used to be five.
///
/// A desktop's small window is the app's own window shrunk: it has a window
/// to get back into and a place in the z-order, so its two corners answer
/// those. Top-left is the way back into the picture's page, the identity
/// beside it; top-right the close, the corner every window keeps it in; the
/// pin sits at the bar's end, bottom-right, where it names the window rather
/// than the picture. The transport leads the bar, play first.
///
/// A phone's small window has neither. There the window is a thing over the
/// app, and a thumb holds it: the close moves to the top-left and the way
/// back — the app, the page — to the top-right, the two ends a hand reaches
/// without the other getting in the way; play stands in the middle of the
/// picture, under the thumb that was holding it; and the bottom keeps what
/// is read along an edge — the progress line, the danmaku, the sound.
///
/// [visible] is the host's answer to "is the pointer here": the chrome rides
/// the pointer on a desktop and a tap's afterglow on a touch screen. One
/// thing does not ride it: [alert], a take in flight's red dot, which stays
/// on screen whatever the pointer does.
final class PlayerPipChrome extends StatelessWidget {
  /// The chrome of a window [width] wide.
  const PlayerPipChrome({
    required this.width,
    required this.control,
    required this.onRestore,
    required this.onClose,
    required this.onWake,
    this.visible = true,
    this.identity,
    this.restoreLabel,
    this.playPause,
    this.progress,
    this.leading,
    this.verbs = const [],
    this.onTogglePin,
    this.pinned = false,
    this.alert,
    this.windowHost,
    this.foot = true,
    super.key,
  });

  /// The window's width.
  final double width;

  /// One top control's footprint: `PlayerBarTier.controlFootprint`, the size
  /// or the platform's tap target where that is larger.
  final double control;

  /// The way back: out of the small window and into the picture's page, or
  /// into the app itself where the window stands over other apps.
  final VoidCallback onRestore;

  /// "I am done watching": the picture stops and the window goes.
  final VoidCallback onClose;

  /// Restarts the host's idle timer after a press.
  final VoidCallback onWake;

  /// Whether the chrome is showing.
  final bool visible;

  /// What the top-left pill names once it has said the way back: the title,
  /// the streamer. Only the desktop's window carries it — a phone's corners
  /// are verbs alone.
  final Widget? identity;

  /// The way back's words for a screen reader and its tooltip; the
  /// picture-in-picture verb where null.
  final String? restoreLabel;

  /// Play and pause, the middle of a phone's small window. Null draws none
  /// and leaves the transport to the bar.
  final Widget? playPause;

  /// The line along the bottom edge above the bar — a video's progress; a
  /// live picture, having none, passes nothing.
  final Widget? progress;

  /// The bar's first control on a desktop's window — the transport, play
  /// first. It is the one verb the bar never gives up.
  final Widget? leading;

  /// The rest of the bar, in the order they are kept: a verb that does not
  /// fit gives way to the narrower one after it.
  final List<PlayerPipVerb> verbs;

  /// Toggles the window's z-order. Null on a host that has none of its own —
  /// an overlay inside the page, a phone's window — and the pin stays off the
  /// bar.
  final VoidCallback? onTogglePin;

  /// Whether the window is above the others now.
  final bool pinned;

  /// A mark that stays whatever the pointer does: a take in flight's red dot.
  /// It stands beside the top-left pill.
  final Widget? alert;

  /// Whether this is a desktop's window, the two shapes' switch. Null reads
  /// the platform ([playerHasWindowHost]).
  final bool? windowHost;

  /// Whether the chrome draws its bar. A host whose transport is a bar of
  /// its own — a player the page does not drive — passes false and keeps the
  /// corners and the middle alone, the host's bar standing where this one
  /// would.
  final bool foot;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final host = windowHost ?? playerHasWindowHost;
    const gap = playerPipGap;
    final restore = PlayerBarButton(
      // The arrow is the desktop's way back into the window; the frame with
      // the way out of it is the phone's, into the app.
      icon: host ? DsIcons.arrowLeft : DsIcons.pictureInPicture2,
      label: restoreLabel ?? (host ? t.player.pipOff : t.player.backToApp),
      size: control,
      onPressed: () {
        onWake();
        onRestore();
      },
    );
    final close = PlayerBarButton(
      icon: DsIcons.x,
      label: t.common.close,
      size: control,
      onPressed: () {
        onWake();
        onClose();
      },
    );
    Widget pill(Widget child) => PlayerGlassPill(
      child: Padding(padding: const EdgeInsets.all(DsSpace.s4), child: child),
    );
    final identity = this.identity;
    final lead = pill(
      host ? Row(mainAxisSize: MainAxisSize.min, spacing: DsSpace.s6, children: [restore, ?identity]) : close,
    );
    final trail = pill(host ? close : restore);

    // What fits is read off the bar's own width: the pin is counted first
    // where it fits, then the transport and the verbs in their order. A verb
    // that does not fit gives way to any narrower one after it.
    final barWidth = width - 2 * DsSpace.s12;
    var taken = 0.0;
    bool keep(double extent) {
      final room = taken == 0 ? extent : gap + extent;
      if (taken + room > barWidth) return false;
      taken += room;
      return true;
    }

    final onTogglePin = this.onTogglePin;
    final pinKept = onTogglePin != null && keep(playerPipPillExtent(control));
    final transport = leading;
    final playPause = this.playPause;
    // Play sits once: in the middle of a phone's picture, or — where no
    // middle button was handed — at the head of the bar.
    final seated = host || playPause == null;
    final kept = <Widget>[
      if (transport case final transport? when seated && keep(playerPipPillExtent(control))) pill(transport),
      for (final verb in verbs)
        if (keep(playerPipPillExtent(control, extent: verb.extent))) pill(verb.child),
    ];

    Widget reveal(Widget child) => _PipReveal(visible: visible, child: child);
    final progress = this.progress;
    return Stack(
      children: [
        PositionedDirectional(
          top: DsSpace.s8,
          start: DsSpace.s8,
          child: Row(mainAxisSize: MainAxisSize.min, spacing: DsSpace.s6, children: [reveal(lead), ?alert]),
        ),
        PositionedDirectional(top: DsSpace.s8, end: DsSpace.s8, child: reveal(trail)),
        // The middle of the picture: a button where the thumb was holding
        // the window. The box around it takes no pointer of its own, so the
        // picture's own tap — the chrome's toggle — still lands.
        if (!host && playPause != null) Positioned.fill(child: Center(child: reveal(playPause))),
        if (foot)
          PositionedDirectional(
            bottom: 0,
            start: 0,
            end: 0,
            child: reveal(
              Container(
                padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
                decoration: BoxDecoration(
                  // The control bar's own shade: the pane's ink deepening to the
                  // edge.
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
                        if (onTogglePin case final onTogglePin? when pinKept) ...[
                          const Spacer(),
                          pill(
                            PlayerBarButton(
                              icon: pinned ? DsIcons.pin : DsIcons.pinOff,
                              label: pinned ? t.player.unpin : t.player.pinOnTop,
                              selected: pinned,
                              size: control,
                              onPressed: () {
                                onWake();
                                onTogglePin();
                              },
                            ),
                          ),
                        ],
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
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            child: child,
          ),
        ),
      ),
    );
  }
}
