import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/l10n/translations.dart';

/// The heart beside an area: a bordered round button like its toolbar
/// neighbours — filled in the accent while followed, quiet ink while not.
/// Pressing it follows or unfollows.
///
/// This is only the mark; the page that knows the follow state wraps it in a
/// [DsTooltip] or a row of its own.
final class AreaFollowButton extends StatelessWidget {
  /// The heart for [followed].
  const AreaFollowButton({required this.followed, required this.onPressed, super.key});

  /// Whether the area is followed.
  final bool followed;

  /// Follows or unfollows the area.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    return DsButton.icon(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      semanticLabel: followed ? t.areas.unfollow : t.areas.follow,
      onPressed: onPressed,
      icon: DsIcon(DsIcons.heart, size: 16, color: followed ? colors.accent : colors.textMuted),
    );
  }
}
