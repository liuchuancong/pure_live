import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/shared/player/overlay/on_video_colors.dart' show OnVideoColors;

/// The control bar's chrome, the one Container every surface's bottom bar
/// hangs in: the deep shade it melts out of and the inset it keeps from the
/// picture's edges. A surface hands its row — and, where the bar carries
/// one, the seek line above it — as the child and keeps its own width
/// tiers; the chrome is the app's, not the page's.
final class PlayerControlBar extends StatelessWidget {
  /// The chrome around [child].
  const PlayerControlBar({
    required this.child,
    super.key,
    this.padding,
    this.onFocusChange,
    this.shaded = true,
    this.solid = false,
  });

  /// The bar's inset. The default is the shape a bar with a seek line
  /// wears; a bar standing alone passes its own.
  final EdgeInsetsGeometry? padding;

  /// The bar's rows.
  final Widget child;

  /// Reports whether a control in the bar owns keyboard focus.
  final ValueChanged<bool>? onFocusChange;

  /// Whether the bar paints its own deep shade. A layout that hangs the bar
  /// on a taller shade of its own — the portrait room's stacked talk and
  /// composer — turns this off, so the picture sits under one ramp instead
  /// of two (the doubled slope read as a slab at the foot).
  final bool shaded;

  /// Whether the bar wears the docks' solid slab instead — the face every
  /// station's dock and top strip wear, a hairline along its top edge — so
  /// a bar over a stage's picture reads as the stage's foot, not a veil
  /// over the picture. The solid face wins over the shade; the two never
  /// paint together.
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final child = this.child;
    return Container(
      padding: padding ?? const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s12),
      decoration: solid
          ? const BoxDecoration(
              color: OnVideoColors.solidBar,
              border: Border(top: BorderSide(color: OnVideoColors.edge)),
            )
          : shaded
          ? const BoxDecoration(
              // The plate holds deep across the row's lower half instead of
              // fading linearly from the bar's top: a linear two-stop fade
              // left the icons' own height on a half-strength veil, and a
              // bright frame washed them out entirely.
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                stops: [0.0, 0.55, 1.0],
                colors: [OnVideoColors.scrimDeep, OnVideoColors.scrim, OnVideoColors.clear],
              ),
            )
          : null,
      child: onFocusChange == null
          ? child
          : Focus(canRequestFocus: false, includeSemantics: false, onFocusChange: onFocusChange, child: child),
    );
  }
}

/// The bar's button rows under the layout rule every player shares: the
/// transport with the tail on one line while the width carries them, the
/// catalogues folding to their own line when it does not — two rows, never a
/// horizontal scroll. A group is handed as one widget, so the fold keeps each
/// whole: the transport never splits from its mute, a catalogue never loses
/// its chevron, and the second line reads as the same bar's continuation
/// rather than a second bar.
///
/// A Row hands its non-flex children an uncapped width on Flutter's first
/// pass, so a group holding its own [Flexible] would assert; [middle] is
/// therefore kept a flex child of this Row — the one group that may hold
/// expanding content — while [start] and [end] must shrink-wrap cleanly.
final class PlayerBarRows extends StatelessWidget {
  /// Lays the three groups out by the width they get.
  const PlayerBarRows({
    required this.start,
    required this.end,
    this.middle,
    this.foldWidth = 560,
    this.foldAbove = false,
    this.middleAlignment = AlignmentDirectional.centerEnd,
    this.gap = DsSpace.s4,
    super.key,
  });

  /// The transport group: play, the step verbs, mute and the volume. First
  /// in the reading order, present at every width.
  final Widget start;

  /// The bar's catalogues (quality, speed, parts, the danmaku pair): the
  /// group that takes the line's slack — right-aligned against the tail —
  /// and folds to its own line when the width runs out. The one group that
  /// may hold its own [Flexible] children; null where the bar carries none,
  /// and the bar is then one line at every width.
  final Widget? middle;

  /// The tail group: the more door and the fullscreen pair. Last in the
  /// reading order, pinned to the line's end at every width.
  final Widget end;

  /// Which side of its slot the one-line [middle] takes.
  ///
  /// End by default — the catalogues sit beside the tail, the shape the
  /// live room and the video pages read by. A bar whose middle is the
  /// stream's own frame and line rather than a cluster of settings passes
  /// start, so those two follow the transport instead of floating alone at
  /// the far end.
  final AlignmentDirectional middleAlignment;

  /// The width under which [middle] folds to its own line.
  ///
  /// Zero keeps one line at every width: a bar whose groups step down by a
  /// rule of their own instead of folding — the live room's — passes it.
  final double foldWidth;

  /// Which side of the transport the folded line takes.
  ///
  /// False — the default — lays it under the bar, where a seek line above
  /// reads the transport as the bar's head and the catalogues as its foot.
  /// True lays it over the transport's line: a bar whose tail is the
  /// picture's bottom-right corner at every width — the fullscreen pair — and
  /// whose transport leads the bottom line, play first, folds its catalogues
  /// upward, so the two ends a thumb and an eye go to never move. The folded
  /// line is then [middle] in a box the bar's own width bounds, so it may hold
  /// the flexing children the one-line layout allows.
  final bool foldAbove;

  /// The space between buttons, and between the folded lines.
  final double gap;

  @override
  Widget build(BuildContext context) {
    final middle = this.middle;
    return LayoutBuilder(
      builder: (context, constraints) {
        final oneLine = middle == null || constraints.maxWidth >= foldWidth;
        if (oneLine) {
          return Row(
            spacing: gap,
            children: [
              start,
              // The catalogues as a flex child: the finite cap keeps the
              // group's own flexing children legal, the end alignment keeps
              // them beside the tail, and the fold to a second line remains
              // the narrow answer.
              if (middle != null)
                Expanded(
                  child: Align(alignment: middleAlignment, child: middle),
                ),
              if (middle == null) const Spacer(),
              end,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: [
            if (foldAbove) Align(alignment: AlignmentDirectional.centerStart, child: middle),
            Row(spacing: gap, children: [start, const Spacer(), end]),
            // Under the bar too, [middle] sits in a box the bar's own width
            // bounds — as a bare row child it would be unbounded, and the
            // flexing children the contract allows would throw.
            if (!foldAbove) Align(alignment: AlignmentDirectional.centerStart, child: middle),
          ],
        );
      },
    );
  }
}
