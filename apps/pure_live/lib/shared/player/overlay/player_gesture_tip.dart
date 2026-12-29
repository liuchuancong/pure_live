import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/shared/shared.dart';

/// What a gesture on the picture is doing, named by the chip it answers with.
///
/// A drag on the picture has no slider under the finger, so the picture answers
/// in words instead: which figure moved, where it reached, and — for a seek —
/// how far it went. A seek chip stands on the side the gesture happened on, so
/// a viewer who taps the picture's left edge learns that edge goes backwards
/// without reading anything first.
enum PlayerGestureKind {
  /// A seek that went backwards, shown at the picture's start.
  seekBack(DsIcons.chevronsLeft, AlignmentDirectional.centerStart),

  /// A seek that went forwards, shown at the picture's end.
  seekForward(DsIcons.chevronsRight, AlignmentDirectional.centerEnd),

  /// A seek the viewer watched move, shown over the middle.
  seek(DsIcons.timer, AlignmentDirectional.center),

  /// The sound a drag or a wheel set.
  volume(DsIcons.volume2, AlignmentDirectional.center),

  /// The screen's brightness the other half adjusts.
  brightness(DsIcons.sun, AlignmentDirectional.center),

  /// The rate a held picture is running at.
  speed(DsIcons.gauge, AlignmentDirectional.center);

  PlayerGestureKind(this.icon, this.alignment);

  /// The glyph that names the figure.
  final DsIconData icon;

  /// Where the chip stands over the picture.
  final AlignmentDirectional alignment;
}

/// The chip a picture gesture answers with: the figure's glyph, where the
/// gesture reached, and one short line about what it moved by.
final class PlayerGestureTip extends StatelessWidget {
  /// A tip naming [kind], reading [value] with [note] under it.
  const PlayerGestureTip({required this.kind, required this.value, this.note, super.key});

  /// Which figure moved.
  final PlayerGestureKind kind;

  /// The figure in words: a time, a percentage, a rate.
  final String value;

  /// The step the gesture took, e.g. `+10`; null leaves the line out.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final percent = (kind == PlayerGestureKind.volume || kind == PlayerGestureKind.brightness)
        ? double.tryParse(value.replaceAll('%', '').trim())
        : null;
    return IgnorePointer(
      child: Align(
        alignment: kind.alignment,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s40),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.92, end: 1),
            duration: PlMotion.of(context).move,
            curve: PlMotion.of(context).moveCurve,
            builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
            child: Container(
              // No floor: the chip rides a window that may legally shrink
              // below 200 px, and a minWidth wider than the picture's own
              // budget hands the layout unnormalizable constraints (a debug
              // exception, garbage paint in release). The maxWidth alone
              // keeps the chip polite on a real stage.
              constraints: const BoxConstraints(maxWidth: 320),
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s20, vertical: DsSpace.s12),
              decoration: BoxDecoration(
                color: OnVideoColors.scrimDeep,
                borderRadius: BorderRadius.circular(theme.radii.card),
                border: Border.all(color: OnVideoColors.foreground.withValues(alpha: 0.14)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s4,
                children: [
                  DsIcon(kind.icon, size: 22, color: OnVideoColors.foreground),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.typography.numeric(
                      theme.typography.title.copyWith(color: OnVideoColors.foreground, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (percent != null)
                    // The floor-less chip's own rule reaches its bar: on a
                    // stage narrow enough that the chip yields, the bar
                    // yields with it (112 is the roomy-stage answer, not a
                    // demand a tiny pip window must overflow for).
                    LayoutBuilder(
                      builder: (context, budget) => SizedBox(
                        width: budget.maxWidth < 112 ? budget.maxWidth : 112,
                        height: 4,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: Stack(
                            children: [
                              const Positioned.fill(child: ColoredBox(color: OnVideoColors.track)),
                              FractionallySizedBox(
                                widthFactor: (percent / 100).clamp(0.0, 1.0),
                                child: ColoredBox(color: DsTheme.colorsOf(context).accent),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (note != null && note!.isNotEmpty)
                    Text(
                      note!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.typography.caption.copyWith(color: OnVideoColors.inkSubtle),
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
