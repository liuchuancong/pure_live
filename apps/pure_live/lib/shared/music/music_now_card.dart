import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

/// The one "what is playing / what you were playing" card both music
/// modules lead their work surfaces with: the artwork in its square slot,
/// the song's name, one quiet line under it, a hairline progress bar, and
/// the card's verbs at the end. The Recent page wears it as a resume strip
/// (`onTap` continues where the listener left off); the queue panel wears
/// it as the now-playing header. One shape, so the two moments read as the
/// same sentence.
final class MusicNowCard extends StatelessWidget {
  /// Creates the card for [title].
  const MusicNowCard({
    required this.title,
    required this.subtitle,
    this.cover,
    this.progress,
    this.onTap,
    this.semanticLabel,
    this.trailing = const <Widget>[],
    super.key,
  });

  /// The song's name; one line.
  final String title;

  /// The quiet line under the name — who plays it, or where the listener
  /// left off. One line.
  final String subtitle;

  /// The artwork widget in the card's square slot; null draws the module's
  /// music mark on the accent wash.
  final Widget? cover;

  /// How far through the song the listener is, 0..1; null draws no bar.
  final double? progress;

  /// The card's own tap (continue playing); null leaves it inert.
  final VoidCallback? onTap;

  /// The tap's accessible name, when it differs from the title.
  final String? semanticLabel;

  /// The card's verbs (locate, open stage), aligned to the end.
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final artwork =
        cover ??
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [colors.accentTint, colors.control],
            ),
          ),
          child: Center(child: DsIcon(DsIcons.music, size: 20, color: colors.accentText)),
        );
    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
      child: Row(
        spacing: DsSpace.s12,
        children: [
          // The square slot every artwork wears in this app, concentric with
          // the card's own corners.
          ClipRRect(
            borderRadius: BorderRadius.circular(theme.radii.nested(theme.radii.card, DsSpace.s8)),
            child: SizedBox(width: 48, height: 48, child: artwork),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 3,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.text),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
                if (progress case final progress?) _NowProgress(progress: progress),
              ],
            ),
          ),
          ...trailing,
        ],
      ),
    );
    final radius = BorderRadius.circular(theme.radii.card);
    if (onTap == null) {
      return _NowCardShell(body: body, colors: colors, radius: radius);
    }
    return DsPressable(
      onPressed: onTap,
      semanticLabel: semanticLabel ?? title,
      builder: (context, states, _) => _NowCardShell(
        body: body,
        colors: colors,
        radius: radius,
        // Keyboard or remote focus lights like hover: the pressable draws
        // nothing of its own, and a landing here would otherwise be
        // invisible.
        lit: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused),
      ),
    );
  }
}

/// The card's shell: the surface fill, the hairline ring that becomes an
/// accent ring under the pointer (or the keyboard's focus), and the body
/// inside it.
final class _NowCardShell extends StatelessWidget {
  const _NowCardShell({required this.body, required this.colors, required this.radius, this.lit = false});

  final Widget body;
  final DsColors colors;
  final BorderRadius radius;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: DsBoxDecoration(
        color: lit ? colors.hover : colors.surface,
        borderRadius: radius,
        shadows: [DsShadow.innerRing(lit ? colors.accent.withValues(alpha: 0.40) : colors.border)],
      ),
      child: body,
    );
  }
}

/// The card's hairline progress: a track across the column's width with the
/// accent filling [progress] of it.
final class _NowProgress extends StatelessWidget {
  const _NowProgress({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth * progress.clamp(0.0, 1.0);
        return SizedBox(
          height: 3,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.border.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                ),
              ),
              PositionedDirectional(
                start: 0,
                width: width,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: colors.accent, borderRadius: BorderRadius.circular(1.5)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
