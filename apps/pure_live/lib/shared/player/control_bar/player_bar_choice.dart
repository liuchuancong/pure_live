import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart' show PlayerBarTier, playerBarWordExtent;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

/// A bar control that names its catalogue's answer: the glyph, the choice
/// in force, and the door's chevron — 画质 · 1080P, 倍速 · 2x. The panel
/// itself hangs where the page mounts it (`PlayerOverlayPanel` under
/// `PlayerPanelHost`); this is only the button that opens it, so a picker
/// keeps whatever hover or press wiring its page already runs.
///
/// Under a window narrower than 480 the value's word folds away and the
/// glyph speaks alone, the way the transport's other controls do — unless the
/// bar hands down its own answer in [compact], the bar's width being the
/// ruler it reads its line by.
final class PlayerBarChoice extends StatelessWidget {
  /// Draws the picker button; [anchorKey] is the box its panel measures.
  const PlayerBarChoice({
    required this.anchorKey,
    required this.label,
    required this.value,
    required this.icon,
    required this.onPressed,
    this.selected = false,
    this.compact,
    this.focusNode,
    super.key,
  });

  /// The box the page's panel hangs from.
  final GlobalKey anchorKey;

  /// The control's name (screen readers, tooltip).
  final String label;

  /// The choice in force (`1080P 高清`), drawn after the glyph.
  final String value;

  /// The catalogue's glyph.
  final DsIconData icon;

  /// Fired when the picker is asked for.
  final VoidCallback? onPressed;

  /// Draws at full strength while the catalogue stands open.
  final bool selected;

  /// Whether the value's word folds away and the glyph speaks alone. Null
  /// reads the window's own width ([compactOf]); a bar that decides its line
  /// by the bar's width — a narrow stage in a wide window — passes its own.
  final bool? compact;

  /// The remote's focus slot, when the page owns one — a picker a panel
  /// closed onto takes the focus back (the vod bar's restore rule).
  final FocusNode? focusNode;

  /// The padding on both of the control's sides.
  static const double _inset = DsSpace.s8 * 2;

  /// The glyph, the gap and the chevron: the control's chrome when it draws
  /// the glyph alone (the word folded away).
  static const double _chrome = 16 + DsSpace.s4 + 14;

  /// The word's side: the gap and the chevron, without the glyph — with room
  /// for words the glyph steps aside (the room bar's picker rule).
  static const double _wordChrome = DsSpace.s4 + 14;

  /// The most a choice's word takes on the bar: past it the word is cut with
  /// an ellipsis, so one long title never decides the shape of the line.
  static const double _wordMax = 168;

  /// Whether a window [width] wide folds the value's word away.
  static bool compactOf(double width) => width < 480;

  /// The control's extent on the bar for a [value]: the padding, the chrome
  /// and — where the word rides — the word itself, in its own type and no
  /// wider than it is drawn. A bar that counts its line before laying it out
  /// sums this.
  static double extentOf(BuildContext context, String value, {required bool compact}) =>
      compact ? _inset + _chrome : _inset + _wordChrome + playerBarWordExtent(context, value).clamp(0, _wordMax);

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final compact = this.compact ?? compactOf(MediaQuery.sizeOf(context).width);
    final control = PlayerBarTier.controlFootprint(context);
    final corners = theme.radii.controlCorners(null, control);
    final words = '$label $value';
    return KeyedSubtree(
      // The box the page's panel measures. It has to hang on the tree: a key
      // kept in a field finds no box, and the panel's host, finding no
      // anchor, waits for one forever and never draws.
      key: anchorKey,
      child: DsTooltip(
        excludeFromSemantics: true,
        message: words,
        child: DsPressable(
          focusNode: focusNode,
          semanticLabel: words,
          selected: selected,
          onPressed: onPressed,
          builder: (context, states, _) {
            final focused = states.contains(WidgetState.focused);
            final lit = states.contains(WidgetState.hovered) || focused;
            final pressed = states.contains(WidgetState.pressed);
            // The open pick wears the theme's ink over its faint fill, the
            // bar button's own latched read: the anchor that holds the card
            // is the one lit control on the line.
            final colors = DsTheme.colorsOf(context);
            final open = selected;
            final ink = onPressed == null
                ? OnVideoColors.inkMuted
                : open
                ? colors.accent
                : OnVideoColors.foreground;
            return AnimatedScale(
              scale: pressed && onPressed != null ? 0.94 : 1.0,
              duration: theme.motion.toneDuration,
              curve: theme.motion.toneCurve,
              child: Container(
                height: control,
                padding: EdgeInsets.symmetric(horizontal: compact ? DsSpace.s6 : DsSpace.s8),
                decoration: BoxDecoration(
                  color: open
                      ? colors.accent.withValues(alpha: lit ? 0.32 : 0.24)
                      : lit
                      ? OnVideoColors.inkHover
                      : null,
                  borderRadius: corners,
                ),
                foregroundDecoration: focused
                    ? BoxDecoration(
                        border: Border.all(color: OnVideoColors.foreground, width: 2),
                        borderRadius: corners,
                      )
                    : null,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s4,
                  children: [
                    // With room for words the glyph steps aside: 「线路1 ⌃」
                    // reads the way the room's pickers draw it, and the folded
                    // pass keeps the glyph alone.
                    if (compact) DsIcon(icon, size: 16, color: ink),
                    // The word is cut, never the line: a value longer than the
                    // room a bar gives a word ends in an ellipsis.
                    if (!compact)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: _wordMax),
                        child: Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: ink),
                        ),
                      ),
                    // The card opens upward over the bar, so the closed chevron
                    // points up (the room's own pickers).
                    DsIcon(open ? DsIcons.chevronDown : DsIcons.chevronUp, size: 14, color: OnVideoColors.inkMuted),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
