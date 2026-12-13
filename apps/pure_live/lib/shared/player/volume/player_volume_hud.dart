import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

/// The number a picture gesture is setting, shown over the frame.
///
/// A player has no slider under the finger during a drag on the picture, so the
/// gesture answers with this chip instead: the ring says where the drag has
/// reached before the figure is read at all — the amount fills the circle the
/// way the bar's own slider fills its track — and the glyph inside names which
/// figure it is (the volume, or the screen brightness the left half of the
/// picture adjusts), the number confirming what the ring already shows. It is
/// the one chip every surface uses — the room's drags and wheel, the IPTV
/// page, the vod and hongguo players, and the media preview — so a viewer who
/// learned the gesture on one finds the same feedback on the other.
///
/// The caller positions it (a room puts it at its end edge, a preview at the
/// picture's) and fades it away; the chip itself never takes pointer.
final class PlayerVolumeHud extends StatelessWidget {
  /// Shows [value] (0–1) as a ring and a percentage, under [icon]'s meaning.
  const PlayerVolumeHud({required this.value, this.icon, super.key});

  /// The volume the gesture is at, already clamped to 0–1.
  final double value;

  /// The glyph that names the figure: null draws the speaker, i.e. a volume.
  final DsIconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return IgnorePointer(
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16, vertical: DsSpace.s12),
          decoration: BoxDecoration(
            color: OnVideoColors.scrimDeep,
            borderRadius: BorderRadius.circular(theme.radii.card),
            boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 16, offset: Offset(0, 4))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s8,
            children: [
              SizedBox(
                width: 56,
                height: 56,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _HudRing(progress: value, accent: colors.accent),
                    ),
                    Center(
                      child: DsIcon(
                        icon ?? (value <= 0.001 ? DsIcons.volumeX : DsIcons.volume2),
                        size: 24,
                        color: OnVideoColors.foreground,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${(value * 100).round()}%',
                style: theme.typography.numeric(theme.typography.caption.copyWith(color: OnVideoColors.foreground)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The ring around the HUD's glyph: the amount's own track and fill, drawn
/// from the top clockwise — the bar slider's shape stood up on its end.
final class _HudRing extends CustomPainter {
  const _HudRing({required this.progress, required this.accent});

  /// The amount, 0–1.
  final double progress;

  /// The fill's colour.
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = OnVideoColors.track;
    canvas.drawCircle(center, radius, track);
    if (progress <= 0) return;
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = accent;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -math.pi / 2, 2 * math.pi * progress, false, fill);
  }

  @override
  bool shouldRepaint(_HudRing old) => old.progress != progress || old.accent != accent;
}
