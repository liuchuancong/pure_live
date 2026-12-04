import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

/// The ink a row pill wears: the accent pair for identity marks (multi-part,
/// a source), success for a finished download, warning for a served tier the
/// listener did not ask for, and the quiet control pair for neutral facts
/// (a saved resume point).
enum MusicRowPillTone { accent, success, warning, control }

/// One small badge inside a song row: a rounded word beside the title —
/// 无损, 已下载, P3, a resume clock. Both music modules' rows speak through
/// this one shape, so a badge learned in one list reads the same in the
/// other.
final class MusicRowPill extends StatelessWidget {
  /// Draws the pill for [label], optionally led by a small [icon].
  const MusicRowPill(this.label, {this.tone = MusicRowPillTone.control, this.icon, super.key});

  /// The words shown; one line, already short by construction.
  final String label;

  /// Which ink pair the pill wears.
  final MusicRowPillTone tone;

  /// A leading glyph, drawn at the words' own size.
  final DsIconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final (background, foreground) = switch (tone) {
      MusicRowPillTone.accent => (colors.accentTint, colors.accentText),
      MusicRowPillTone.success => (colors.success.tint, colors.success.text),
      MusicRowPillTone.warning => (colors.warning.tint, colors.warning.text),
      MusicRowPillTone.control => (colors.control, colors.textMuted),
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(4)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 3,
          children: [
            if (icon case final pillIcon?) DsIcon(pillIcon, size: 10, color: foreground),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(fontSize: 10, color: foreground, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
