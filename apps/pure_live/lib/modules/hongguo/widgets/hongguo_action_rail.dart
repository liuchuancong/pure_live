import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart' show PlayerBarTier;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

/// The disc's own side, as it is drawn off a TV.
const double kHongguoRailDiscSide = 38;

/// The room a rail column takes across: the disc, and the figure under it
/// where that runs a little wider than its disc. The column is this wide
/// whatever it holds, so a layout that sets words beside a rail — the home
/// feed's card, with its title beside the verbs — can keep this clear of the
/// rail's own edge instead of letting a long title run under the discs.
double hongguoRailWidth(BuildContext context) =>
    PlayerBarTier.tvOf(context) ? DsTheme.of(context).sizes.lg + DsSpace.s8 : 48;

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
    this.fill = false,
  });

  /// Whether the glyph fills its path (a kept heart is the same heart icon
  /// filled, never a crossed-out `heartOff`).
  final bool fill;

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
/// different verbs — each disc 38px (the TV tier's own control size on a
/// TV, the bars' rule), the figure under it, and the whole column scrolling
/// when the picture is shorter than it. Over the picture it draws in the
/// on-video ink; beside it, on the page's own surface, in the theme's.
final class HongguoActionRail extends StatelessWidget {
  /// A rail showing [actions], top to bottom.
  const HongguoActionRail({
    required this.actions,
    this.onVideo = false,
    this.bare = false,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  /// The verbs, in reading order.
  final List<HongguoRailAction> actions;

  /// Whether the discs sit on the video's ink (white on glass) or on the
  /// page's own surface (theme colours).
  final bool onVideo;

  /// Whether the verbs stand bare over the picture — the official app's
  /// rail: no disc, the glyph in the white ink over a soft halo with its
  /// figure under it — instead of each verb's own plate. Only read over the
  /// video's ink; beside the picture the plates stay.
  final bool bare;

  /// Scroll padding around the rail: give both top and bottom on video so a
  /// short viewport never clips the first disc above the stack's edge.
  final EdgeInsetsGeometry padding;

  /// The room this rail takes across, for whatever lays itself out beside it.
  static double widthOf(BuildContext context) => hongguoRailWidth(context);

  @override
  Widget build(BuildContext context) {
    final bare = this.bare && onVideo;
    final rail = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: bare ? DsSpace.s16 : DsSpace.s12,
      children: [for (final action in actions) _HongguoRailDisc(action: action, onVideo: onVideo, bare: bare)],
    );
    return SizedBox(
      width: hongguoRailWidth(context),
      child: onVideo
          ? SingleChildScrollView(padding: padding, child: rail)
          : padding == EdgeInsets.zero
          ? rail
          : Padding(padding: padding, child: rail),
    );
  }
}

/// One rail disc, the player page's drawing kept whole: the lit/hover fill,
/// the selected and strong tints, and the figure's ink following the disc's
/// seat. Bare, it is the glyph alone over its halo.
final class _HongguoRailDisc extends StatelessWidget {
  const _HongguoRailDisc({required this.action, required this.onVideo, required this.bare});

  final HongguoRailAction action;
  final bool onVideo;
  final bool bare;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsTooltip(
      message: action.label,
      excludeFromSemantics: true,
      child: DsPressable(
        semanticLabel: '${action.label}${action.count == null ? '' : ' ${action.count}'}',
        onPressed: action.onPressed,
        builder: (context, states, _) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          final Color disc;
          final Color glyph;
          if (bare) {
            disc = lit ? OnVideoColors.inkHover : OnVideoColors.clear;
            glyph = action.selected || action.strong ? colors.accent : OnVideoColors.foreground;
          } else if (onVideo) {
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
          // A TV's remote reads a bigger disc from the sofa — the bar
          // controls' own size under the TV tier.
          final side = PlayerBarTier.tvOf(context) ? theme.sizes.lg : kHongguoRailDiscSide;
          return Column(
            mainAxisSize: MainAxisSize.min,
            spacing: bare ? 2 : DsSpace.s4,
            children: [
              if (bare)
                // The bare verb: the glyph over its soft halo, the hover a
                // wash behind the whole seat — the official app's rail.
                Container(
                  width: hongguoRailWidth(context),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: disc, shape: BoxShape.circle),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [Color(0x66000000), Color(0x00000000)], stops: [0.4, 1]),
                    ),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: DsIcon(action.icon, size: 34, color: glyph, fill: action.fill || action.selected),
                      ),
                    ),
                  ),
                )
              else
                AnimatedContainer(
                  duration: theme.motion.toneDuration,
                  curve: theme.motion.toneCurve,
                  width: side,
                  height: side,
                  alignment: Alignment.center,
                  decoration: DsBoxDecoration(
                    color: disc,
                    borderRadius: BorderRadius.circular(theme.radii.control(side)),
                  ),
                  child: DsIcon(action.icon, size: theme.sizes.iconLg, color: glyph, fill: action.fill ? true : null),
                ),
              // A figure a little wider than the column — 1105.2万 under a
              // 48px rail — shrinks to the rail rather than losing its tail
              // to an ellipsis: a count read as "1105...." counts nothing.
              if (action.count case final figure?)
                SizedBox(
                  width: hongguoRailWidth(context),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      figure,
                      maxLines: 1,
                      style: theme.typography.numeric(
                        theme.typography.caption.copyWith(color: onVideo ? OnVideoColors.foreground : colors.textMuted),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
