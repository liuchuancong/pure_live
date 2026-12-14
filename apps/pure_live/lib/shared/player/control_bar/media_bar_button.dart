import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

/// A compact icon control that floats over the picture: a square hit target,
/// a light fill under the pointer, the glyph muted until [selected], and the
/// label screen readers announce.
///
/// The room's control bar, the IPTV strip and the floating player all use
/// this one control, so the transport and the verbs read alike wherever they
/// appear.
final class MediaBarButton extends StatelessWidget {
  /// The control showing [icon], or the bundled svg glyph at [iconAsset].
  const MediaBarButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.iconAsset,
    this.selected = false,
    this.selectedColor,
    this.selectedFill = false,
    this.onDark = true,
    this.autofocus = false,
    this.tooltip = true,
    this.focusRing = false,
    this.size,
    this.iconSize,
    this.focusNode,
    super.key,
  }) : assert((icon == null) != (iconAsset == null), 'give exactly one glyph source: icon or iconAsset');

  /// The glyph.
  final DsIconData? icon;

  /// A bundled svg glyph drawn instead of [icon], tinted with the state
  /// color like a stroke glyph.
  final String? iconAsset;

  /// The name screen readers announce, and the tooltip's words.
  final String label;

  /// Fired on press; null dims the glyph and drops the press.
  final VoidCallback? onPressed;

  /// Draws the glyph at full strength: a control that is on.
  final bool selected;

  /// The glyph's own colour while [selected] — a state the ink alone does
  /// not carry (a followed room's red heart). Null keeps the ink.
  final Color? selectedColor;

  /// Draws the glyph solid while [selected] — the same shape, filled (a
  /// followed room's heart).
  final bool selectedFill;

  /// Draws for the ink over a picture instead of the app's own surface.
  final bool onDark;

  /// Takes the focus when first built (the TV room's first control).
  final bool autofocus;

  /// Shows [label] in a tooltip; off for a touch strip that has no pointer.
  final bool tooltip;

  /// Draws an on-video focus ring while focused (a TV bar): a remote has no
  /// pointer, so the brightened fill alone does not say where the focus is.
  final bool focusRing;

  /// The square's side; the theme's small size when null.
  final double? size;

  /// The glyph's side; the theme's small icon when null.
  final double? iconSize;

  /// The node the host owns, e.g. a page that puts the focus back on play
  /// when it returns from fullscreen.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final enabled = onPressed != null;
    final side = size ?? theme.sizes.sm;
    final button = DsPressable(
      semanticLabel: label,
      selected: selected,
      onPressed: onPressed,
      autofocus: autofocus,
      focusNode: focusNode,
      builder: (context, states, _) {
        // Focus lights the button like hover does: a remote or keyboard
        // user sees where they are even where a zoom is not drawn. A TV bar
        // also draws the ring, because the fill alone is faint from a sofa.
        final focused = states.contains(WidgetState.focused);
        final lit = states.contains(WidgetState.hovered) || focused;
        final pressed = states.contains(WidgetState.pressed) && enabled;
        final corners = theme.radii.controlCorners(null, side);
        final glyphSide = iconSize ?? theme.sizes.iconLg;
        final stateColor = selected ? selectedColor : null;
        // A control the viewer turned on reads in the video's own ink: the
        // white glyph over its faint white fill says "this is latched"
        // instead of the pressed-white that momentary and latched states
        // used to share. The chrome speaks white on the picture — the
        // theme's accent stays on the panels — and a caller that names its
        // own ink (the followed room's red heart) keeps that answer.
        final latched = selected && onDark && selectedColor == null;
        final glyphColor = onDark
            ? !enabled
                  ? OnVideoColors.iconDim
                  : stateColor ?? OnVideoColors.foreground
            : !enabled
            ? colors.textSubtle
            : stateColor ?? (selected ? colors.text : colors.textMuted);
        final Color? fill;
        if (latched) {
          fill = OnVideoColors.foreground.withValues(alpha: lit ? 0.36 : 0.26);
        } else if (lit && enabled) {
          fill = onDark ? OnVideoColors.inkHover : colors.hover;
        } else if (selected && onDark) {
          fill = OnVideoColors.inkPressed;
        } else {
          fill = null;
        }
        return AnimatedScale(
          // The press answers in scale: a hair of give under the finger the
          // fill's few-percent step never carried.
          scale: pressed ? 0.94 : 1.0,
          duration: theme.motion.toneDuration,
          curve: theme.motion.toneCurve,
          child: Container(
            width: side,
            height: side,
            decoration: DsBoxDecoration(color: fill, borderRadius: corners),
            foregroundDecoration: focusRing && focused && enabled
                ? BoxDecoration(
                    border: Border.all(color: OnVideoColors.foreground, width: 2),
                    borderRadius: corners,
                  )
                : null,
            child: Center(
              child: switch (iconAsset) {
                final String asset => SvgPicture.asset(
                  asset,
                  width: glyphSide,
                  height: glyphSide,
                  colorFilter: ColorFilter.mode(glyphColor, BlendMode.srcIn),
                ),
                _ => DsIcon(icon!, size: glyphSide, color: glyphColor, fill: selected && selectedFill ? true : null),
              },
            ),
          ),
        );
      },
    );
    // The tip names the verb the pressable already announces — no second
    // thing to hear.
    final named = tooltip ? DsTooltip(message: label, excludeFromSemantics: true, child: button) : button;
    return named;
  }
}
