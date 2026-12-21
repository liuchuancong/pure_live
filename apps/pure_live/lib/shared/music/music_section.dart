import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

/// A music page's section head: the section's name, a quieter fact beside
/// it, and the section's own verbs at the row's end. The name is the whole
/// anchor — nothing is drawn before it. On a page of covers the pictures
/// are the colour, and a tick before every title made the page read as a
/// form. Every browse page of both music modules opens its sections through
/// this one row, so a screen never carries two competing section styles.
final class MusicSectionHead extends StatelessWidget {
  /// Creates the header for a section named [title].
  const MusicSectionHead({required this.title, this.hint, this.trailing = const <Widget>[], super.key});

  /// What the section is called; one line.
  final String title;

  /// A quiet fact beside the name — a count, a cadence note (`每周三更新`).
  /// Null leaves the name alone with the trailing verbs.
  final String? hint;

  /// The section's own verbs (play-all, refresh, more), aligned to the end.
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Semantics(
      header: true,
      child: Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.title.copyWith(color: colors.text),
                ),
                if (hint case final hint?)
                  Text(
                    hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
              ],
            ),
          ),
          ...trailing,
        ],
      ),
    );
  }
}
