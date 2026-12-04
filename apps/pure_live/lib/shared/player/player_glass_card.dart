import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

/// The players' translucent floating card over live video (chat drawer, more
/// panel, bottom sheet). Uses a crisp high-opacity surface without per-frame
/// `BackdropFilter` blur so 60 fps playback stays smooth across all GPUs.
final class PlayerGlassCard extends StatelessWidget {
  /// The card holding [child].
  const PlayerGlassCard({required this.child, this.topOnly = false, this.borderRadius, super.key});

  /// The layer inside.
  final Widget child;

  /// Whether only the top edge is rounded and bordered (a sheet over a
  /// picture) rather than a free-standing card.
  final bool topOnly;

  /// Overrides the card's own rounding; null keeps the free-standing or
  /// sheet-top shape.
  final BorderRadiusGeometry? borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final radius =
        borderRadius ??
        (topOnly
            ? BorderRadius.vertical(top: Radius.circular(theme.radii.card))
            : BorderRadius.circular(theme.radii.card));
    final side = BorderSide(color: colors.border);
    return ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: 0.94),
          borderRadius: radius,
          border: Border(
            top: side,
            left: topOnly ? BorderSide.none : side,
            right: topOnly ? BorderSide.none : side,
            bottom: topOnly ? BorderSide.none : side,
          ),
        ),
        child: child,
      ),
    );
  }
}
