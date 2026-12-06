import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/l10n/translations.dart';

/// Compact user-level badge for live chat lines and user cards.
///
/// Uses a clean borderless gradient pill with crisp icon and tabular digits so
/// level tiers stay vivid and readable without a harsh outline.
///
/// Tiers follow Huya's ladder and continue past it:
/// - 1–9 green leaf
/// - 10–19 blue star
/// - 20–29 red moon
/// - 30–39 pink flower
/// - 40–49 purple gem
/// - 50–59 gold crown
/// - 60–79 amber crown
/// - 80–99 platinum star
/// - 100–199 diamond gem
/// - 200+ mythic sparkles
///
/// The tier colours are the platform ladder's own physical hues, read as such
/// on every surface (light, dark, over video) — deliberately outside the
/// theme's semantic palette, the same exemption the on-video overlay inks keep.
final class UserLevelBadge extends StatelessWidget {
  /// Creates a level badge for [level]. Values `<= 0` render nothing.
  const UserLevelBadge({required this.level, this.height = 18, super.key});

  /// The numeric level; values at or below zero render nothing.
  final int level;

  /// Badge height; width and glyph size scale proportionally from it.
  final double height;

  @override
  Widget build(BuildContext context) {
    if (level <= 0) return const SizedBox.shrink();
    final style = _styleOf(level);
    final iconSize = (height * 0.56).clamp(9.0, 14.0);
    final fontSize = (height * 0.56).clamp(9.5, 13.5);
    return Semantics(
      label: context.t.room.levelBadge(level: level),
      // The label carries the full word ("等级 9"); the visible digits would
      // read as a bare "9" beside it without this.
      excludeSemantics: true,
      child: Container(
        height: height,
        padding: EdgeInsets.symmetric(horizontal: (height * 0.28).clamp(4.5, 7.0)),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [style.top, style.bottom],
          ),
          borderRadius: BorderRadius.circular(height * 0.28),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: (height * 0.14).clamp(2.0, 3.5),
          children: [
            DsIcon(_iconOf(style.tier), size: iconSize, color: style.ink),
            Text(
              '$level',
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                height: 1,
                letterSpacing: -0.2,
                color: style.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

DsIconData _iconOf(_LevelTier tier) => switch (tier) {
  _LevelTier.leaf => DsIcons.leaf,
  _LevelTier.star || _LevelTier.platinum => DsIcons.star,
  _LevelTier.moon => DsIcons.moon,
  _LevelTier.bloom => DsIcons.flower,
  _LevelTier.gem || _LevelTier.diamond => DsIcons.gem,
  _LevelTier.crown || _LevelTier.amber => DsIcons.crown,
  _LevelTier.mythic => DsIcons.sparkles,
};

enum _LevelTier { leaf, star, moon, bloom, gem, crown, amber, platinum, diamond, mythic }

final class _LevelTierStyle {
  const _LevelTierStyle(this.tier, this.top, this.bottom, {this.ink = const Color(0xFFFFFFFF)});

  final _LevelTier tier;
  final Color top;
  final Color bottom;

  /// The glyph and number ink; the silver tier uses dark ink for contrast.
  final Color ink;
}

_LevelTierStyle _styleOf(int level) {
  if (level >= 200) return const _LevelTierStyle(_LevelTier.mythic, Color(0xFFFF4D6D), Color(0xFF7A1230));
  if (level >= 100) return const _LevelTierStyle(_LevelTier.diamond, Color(0xFF7FF0FF), Color(0xFF1BA8D8));
  if (level >= 80) {
    return const _LevelTierStyle(_LevelTier.platinum, Color(0xFFC7D7EA), Color(0xFF6E829B), ink: Color(0xFF1F2937));
  }
  if (level >= 60) return const _LevelTierStyle(_LevelTier.amber, Color(0xFFFFC24A), Color(0xFFE07A00));
  if (level >= 50) return const _LevelTierStyle(_LevelTier.crown, Color(0xFFFFD45A), Color(0xFFF08A00));
  if (level >= 40) return const _LevelTierStyle(_LevelTier.gem, Color(0xFFB18CFF), Color(0xFF7048D8));
  if (level >= 30) return const _LevelTierStyle(_LevelTier.bloom, Color(0xFFFF8AC8), Color(0xFFD7288C));
  if (level >= 20) return const _LevelTierStyle(_LevelTier.moon, Color(0xFFFF7A7A), Color(0xFFE5354A));
  if (level >= 10) return const _LevelTierStyle(_LevelTier.star, Color(0xFF7FC4FF), Color(0xFF2F7BFF));
  return const _LevelTierStyle(_LevelTier.leaf, Color(0xFF2BD9B2), Color(0xFF12A67C));
}
