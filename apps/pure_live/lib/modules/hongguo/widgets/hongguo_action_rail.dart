import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

/// One verb on a drama's edge rail: the disc, its glyph and the figure the
/// platform counts under it. The rail knows nothing of series or episodes —
/// the page maps its own actions onto these pairs.
final class HongguoRailAction {
  /// An action showing [icon], named [label], firing [onPressed].
  const HongguoRailAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.count,
    this.selected = false,
    this.strong = false,
  });

  /// The glyph in the disc.
  final DsIconData icon;

  /// The action's name, for the tooltip and screen readers.
  final String label;

  /// What the action does.
  final VoidCallback onPressed;

  /// The figure under the disc, when the platform has one.
  final String? count;

  /// Whether the action's state is on, as a favorite is: the disc tints to
  /// say so.
  final bool selected;

  /// The column's one strong verb — the next episode — in the accent
  /// outright.
  final bool strong;
}

/// The column of verbs over (or beside) a drama's picture: the player page's
/// episode rail and the home feed's actions are the same column with
/// different verbs — each disc 38px, the figure under it, and the whole
/// column scrolling when the picture is shorter than it. Over the picture it
/// draws in the on-video ink; beside it, on the page's own surface, in the
/// theme's.
final class HongguoActionRail extends StatelessWidget {
  /// A rail showing [actions], top to bottom.
  const HongguoActionRail({required this.actions, this.onVideo = false, super.key});

  /// The verbs, in reading order.
  final List<HongguoRailAction> actions;

  /// Whether the discs sit on the video's ink (white on glass) or on the
  /// page's own surface (theme colours).
  final bool onVideo;

  @override
  Widget build(BuildContext context) {
    final rail = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s12,
      children: [for (final action in actions) _HongguoRailDisc(action: action, onVideo: onVideo)],
    );
    return onVideo ? SingleChildScrollView(child: rail) : rail;
  }
}

/// One rail disc, the player page's drawing kept whole: the lit/hover fill,
/// the selected and strong tints, and the figure's ink following the disc's
/// seat.
final class _HongguoRailDisc extends StatelessWidget {
  const _HongguoRailDisc({required this.action, required this.onVideo});

  final HongguoRailAction action;
  final bool onVideo;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsTooltip(
      message: action.label,
      excludeFromSemantics: true,
      child: DsPressable(
        semanticLabel: action.label,
        onPressed: action.onPressed,
        builder: (context, states, _) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          final Color disc;
          final Color glyph;
          if (onVideo) {
            disc = action.selected || action.strong
                ? colors.accent
                : lit
                ? OnVideoColors.inkHover
                : OnVideoColors.dimLight;
            glyph = action.selected || action.strong ? colors.onAccent : OnVideoColors.foreground;
          } else if (action.strong) {
            disc = colors.accent;
            glyph = colors.onAccent;
          } else if (action.selected) {
            disc = colors.accent.withValues(alpha: 0.14);
            glyph = colors.accentText;
          } else {
            disc = lit ? colors.hover : colors.control;
            glyph = colors.text;
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              AnimatedContainer(
                duration: theme.motion.toneDuration,
                curve: theme.motion.toneCurve,
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: DsBoxDecoration(color: disc, borderRadius: BorderRadius.circular(theme.radii.control(38))),
                child: DsIcon(action.icon, size: theme.sizes.iconLg, color: glyph),
              ),
              if (action.count case final figure?)
                Text(
                  figure,
                  style: theme.typography.numeric(
                    theme.typography.caption.copyWith(color: onVideo ? OnVideoColors.foreground : colors.textMuted),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
