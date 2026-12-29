/// The dock's mute with its level line. Where the dock pays for it the line
/// stands beside the button; where the composer took that room it unfolds
/// from the button under the pointer and under the keyboard's focus, and
/// folds away again — the wheel, the arrows and the picture's own drag keep
/// answering the volume meanwhile. A TV never folds it: its remote walks the
/// controls one by one and knows no hover.
library;

import 'package:flutter/widgets.dart';

import 'package:pure_live/shared/shared.dart';

/// The dock's mute with the level line beside it.
final class VodDockVolume extends StatefulWidget {
  /// The mute [button] with its [line]; [pinned] keeps the line out.
  const VodDockVolume({required this.button, required this.line, required this.pinned, super.key});

  /// The mute verb.
  final Widget button;

  /// The level line, laid out at its whole width whatever the fold shows of
  /// it.
  final Widget line;

  /// Whether the line stands without being asked. False leaves it to the
  /// pointer's hover and the keyboard's focus.
  final bool pinned;

  @override
  State<VodDockVolume> createState() => _VodDockVolumeState();
}

final class _VodDockVolumeState extends State<VodDockVolume> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final motion = PlMotion.of(context);
    final open = widget.pinned || PlayerBarTier.tvOf(context) || _hovered || _focused;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onFocusChange: (value) => setState(() => _focused = value),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            widget.button,
            // A folded line is out of the walk as well as out of sight: the
            // mute's own focus brings it back for the key that follows.
            ExcludeFocus(
              excluding: !open,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: open ? 1.0 : 0.0),
                duration: motion.move,
                curve: motion.moveCurve,
                builder: (context, value, child) => IgnorePointer(
                  ignoring: value < 1,
                  child: ClipRect(
                    // The move spring overshoots its target on purpose; the
                    // fold must not follow it past the ends — Align refuses
                    // a negative widthFactor, and a collapsed line crossing
                    // zero crashed the dock on every frame of the bounce.
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: value.clamp(0.0, 1.0),
                      child: child,
                    ),
                  ),
                ),
                child: widget.line,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
