import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

/// A browse page's hero banner: an accent wash breathing over the surface,
/// the page's name in the display voice, a muted line under it, and the
/// page's own opening move beneath both — a search field, a row of genre
/// chips, a folder verb. Both music modules open their landing pages with
/// this one banner, so the front door of either module feels like the same
/// house.
final class MusicHeroBanner extends StatelessWidget {
  /// Creates the banner named [title].
  const MusicHeroBanner({required this.title, this.description, this.child, super.key});

  /// The page's name; one line, in the display voice on a wide window and
  /// the heading voice on a narrow one.
  final String title;

  /// The muted line under the name — what the page is for. Null leaves the
  /// name alone.
  final String? description;

  /// The banner's opening move (a search field, genre chips, action
  /// buttons), laid out under the words and stretched with the banner.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(theme.radii.card),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [colors.accentTint.withValues(alpha: 0.72), colors.surface],
            ),
            border: Border.all(color: colors.border),
          ),
          child: Padding(
            padding: EdgeInsets.all(compact ? DsSpace.s16 : DsSpace.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s12,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (compact ? theme.typography.heading : theme.typography.display).copyWith(color: colors.text),
                ),
                if (description case final description?)
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.body.copyWith(color: colors.textMuted),
                  ),
                ?child,
              ],
            ),
          ),
        );
      },
    );
  }
}
