import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/shared/player/control_bar/media_bar_button.dart';

/// The tier the player's bars are drawn at.
///
/// A TV has no pointer and the viewer sits far from the screen: the bars'
/// controls grow, the gaps widen, labels take the next type size up and the
/// focused control draws a ring, so the remote's position is readable from the
/// sofa (§10.5). Everywhere else the bars keep the app's control sizes.
///
/// It is published once around a player's whole surface, so a bar's buttons
/// read their own size from the tier instead of threading a `tv` flag through
/// every widget that draws one — the reason the live room, the VOD page and the
/// hongguo page can share one rule instead of three.
final class PlayerBarTier extends InheritedWidget {
  /// Sizes the player's bars for a TV screen when [tv].
  const PlayerBarTier({required this.tv, required super.child, super.key});

  /// Whether the bars under this tier are drawn for a TV screen.
  final bool tv;

  /// Whether an ancestor [PlayerBarTier] sized the bars for a TV.
  static bool tvOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PlayerBarTier>()?.tv ?? false;

  /// The box a bar control occupies under this tier — the number an overlay
  /// that parks itself under a strip needs, so the strip's height is derived
  /// from the same source as its controls instead of being remembered as a
  /// literal that a tier change silently invalidates.
  static double controlSize(BuildContext context) =>
      tvOf(context) ? DsTheme.of(context).sizes.lg : DsTheme.of(context).sizes.md;

  /// The box a bar control occupies under this tier, the platform's tap target
  /// included: the control's size, or the target where the platform's is the
  /// larger — a phone gives a 40 px control 44. A bar that counts its width
  /// before laying a row out counts this, never [controlSize] alone.
  static double controlFootprint(BuildContext context) =>
      math.max(controlSize(context), DsTheme.sizesOf(context).minTapTarget);

  @override
  bool updateShouldNotify(PlayerBarTier oldWidget) => tv != oldWidget.tv;
}

/// One button on a player's bar over a picture.
///
/// It is the bar's only button widget: the glyph, the name a screen reader
/// announces and the tooltip's words, the selected state's tint, and — under
/// [PlayerBarTier]'s TV tier — the grown control, the larger glyph and the
/// focus ring a remote needs. A call site that pins its own [size] or
/// [iconSize] keeps that choice; the tier only fills in what is absent.
final class PlayerBarButton extends StatelessWidget {
  /// The control showing [icon], or the bundled svg glyph at [iconAsset].
  const PlayerBarButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.iconAsset,
    this.selected = false,
    this.selectedColor,
    this.selectedFill = false,
    this.autofocus = false,
    this.size,
    this.iconSize,
    this.focusNode,
    super.key,
  }) : assert((icon == null) != (iconAsset == null), 'give exactly one glyph source: icon or iconAsset');

  final DsIconData? icon;

  /// A bundled svg glyph drawn instead of [icon].
  final String? iconAsset;
  final String label;
  final VoidCallback? onPressed;

  /// Draws the glyph at full strength: a control that is on.
  final bool selected;

  /// The glyph's own colour while [selected] (a followed room's red heart).
  final Color? selectedColor;

  /// Draws the glyph solid while [selected].
  final bool selectedFill;

  /// Takes the focus when first built (a TV room's first control).
  final bool autofocus;

  /// A pinned box size, past which the TV tier does not reach.
  final double? size;

  /// A pinned glyph size.
  final double? iconSize;

  /// The remote's focus slot, when the page owns one.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final tv = PlayerBarTier.tvOf(context);
    final sizes = DsTheme.of(context).sizes;
    return MediaBarButton(
      icon: icon,
      iconAsset: iconAsset,
      label: label,
      onPressed: onPressed,
      selected: selected,
      selectedColor: selectedColor,
      selectedFill: selectedFill,
      autofocus: autofocus,
      focusNode: focusNode,
      size: size ?? (tv ? sizes.lg : sizes.md),
      iconSize: iconSize ?? (tv ? sizes.iconLg : null),
      focusRing: tv,
    );
  }
}

/// The width one line of bar controls takes: every control's own extent and
/// the [gap] between neighbours. A bar that decides its line before laying it
/// out — whether the catalogues stand beside the transport or take a line of
/// their own — sums them here, from the numbers the controls are drawn by, so
/// the decision and the drawing cannot drift apart.
double playerBarExtent(Iterable<double> controls, {required double gap}) {
  var width = 0.0;
  var count = 0;
  for (final control in controls) {
    width += control;
    count++;
  }
  return width + math.max(0, count - 1) * gap;
}

/// The width a word takes on the bar, in the bar's own type at [weight],
/// merged over the text style the tree already carries — the font the
/// control will really draw with, not the painter's default.
double playerBarWordExtent(BuildContext context, String word, {FontWeight? weight}) {
  final base = DefaultTextStyle.of(context).style;
  final painter = TextPainter(
    text: TextSpan(
      text: word,
      style: base.merge(DsTheme.of(context).typography.caption.copyWith(fontWeight: weight)),
    ),
    maxLines: 1,
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// The width from which a bar's catalogues may carry their words: a value
/// beside its glyph — `1080P`, `1.25x`, the episode's number — is worth its
/// room on a wide line and is the first thing a narrow one gives up, the
/// glyph having said the same thing less exactly.
const double kPlayerBarWordsFrom = 640;

/// The bar widths the volume slider reads. From [kPlayerBarVolumeLongFrom]
/// the slider is drawn long, from [kPlayerBarVolumeShortFrom] short, and
/// under it the bar gives it no room: there the mute button and the wheel
/// still carry the sound. One ladder for every player's bar — six pages
/// used to write the three numbers out by hand.
const double kPlayerBarVolumeLongFrom = 720;
const double kPlayerBarVolumeShortFrom = 480;
const double kPlayerBarVolumeLong = 96;
const double kPlayerBarVolumeShort = 72;

/// The volume slider's width on a bar [barWidth] wide — the bar's own width,
/// inside its padding, the one ruler every surface reads — or null where the
/// bar gives the slider no room.
double? playerBarVolumeWidth(double barWidth) => switch (barWidth) {
  >= kPlayerBarVolumeLongFrom => kPlayerBarVolumeLong,
  >= kPlayerBarVolumeShortFrom => kPlayerBarVolumeShort,
  _ => null,
};

/// The extent of a bar picker in the pages' own shape — the glyph alone where
/// [compact], or the choice's word with the glyph stepped aside, the chevron
/// under it — for the pickers a page draws itself rather than with the shared
/// `PlayerBarChoice`. A word a picker cuts at a ceiling is given that ceiling
/// in [maxWord], so the measure says what the control will draw and not what
/// it was handed.
double playerBarPickerExtent(BuildContext context, String label, {required bool compact, double? maxWord}) {
  final theme = DsTheme.of(context);
  if (compact) {
    // The s6 inset, the glyph, the gap and the chevron.
    return DsSpace.s6 * 2 + theme.sizes.iconLg + DsSpace.s4 + 12;
  }
  // The s8 inset, the word, the gap and the chevron: with room for words the
  // glyph steps aside, the room bar's picker rule.
  final word = playerBarWordExtent(context, label);
  return DsSpace.s8 * 2 + DsSpace.s4 + 12 + (maxWord == null ? word : math.min(word, maxWord));
}

/// One reading of a bar's control line at the bar's own width.
///
/// The line keeps three groups, in the order a viewer reaches for them: the
/// transport, led by play — or by the step back, play and the step forward of
/// a serial — with the sound after it; the catalogues; and the tail, the
/// fullscreen pair the picture's bottom-right corner keeps at every width.
/// A line that carries all three is the wide answer. One that cannot gives
/// the catalogues a line of their own, *above* the transport's, so play stays
/// the first control of the bottom line and the tail its last, whatever the
/// width: the two ends a thumb and an eye go to without looking.
final class PlayerBarLine {
  /// The reading of one line; take it from [playerBarLine].
  const PlayerBarLine({required this.inline, required this.words});

  /// The catalogues stand on the transport's line.
  final bool inline;

  /// A catalogue names its choice beside its glyph.
  final bool words;
}

/// Reads the control line of a bar [barWidth] wide — its own width, inside
/// its padding — with [gap] between controls. [fixed] is every control that
/// never leaves the line: the transport, the sound and the volume slider,
/// the fullscreen pair. [worded] and [glyphs] are the catalogues' extents
/// with their words and with the glyph alone; a control that never carries a
/// word gives the same extent to both.
///
/// The words go first, then the line: a bar that cannot pay for both keeps
/// the line and drops to glyphs before it folds.
PlayerBarLine playerBarLine({
  required double barWidth,
  required double gap,
  required List<double> fixed,
  required List<double> worded,
  required List<double> glyphs,
}) {
  // A little air over each sum, for a word a little wider than its measure.
  const air = 16.0;
  final roomy = barWidth >= kPlayerBarWordsFrom;
  if (roomy && barWidth >= playerBarExtent([...fixed, ...worded], gap: gap) + air) {
    return const PlayerBarLine(inline: true, words: true);
  }
  if (barWidth >= playerBarExtent([...fixed, ...glyphs], gap: gap) + air) {
    return const PlayerBarLine(inline: true, words: false);
  }
  // Folded, the catalogues have the line to themselves.
  final words = roomy && barWidth >= playerBarExtent(worded, gap: gap) + air;
  return PlayerBarLine(inline: false, words: words);
}
