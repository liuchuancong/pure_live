import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

/// A horizontal shelf of music cards: one row, one card width, and edges
/// that fade where the row runs off the screen — the scroll affordance and
/// the page gutter stay out of the cards' way. Every "related radio",
/// "albums by this artist" and "you may also like" rail of both music
/// modules rides this one shelf, so a rail learned in one place scrolls
/// the same everywhere.
final class MusicShelf extends StatelessWidget {
  /// A shelf [height] tall showing [itemCount] cards of [itemWidth].
  const MusicShelf({
    required this.height,
    required this.itemCount,
    required this.itemBuilder,
    this.itemWidth = 164,
    this.spacing = DsSpace.s12,
    this.controller,
    super.key,
  });

  /// The shelf's height — the card's own, plus any room its hover ring
  /// needs. The cards fill it.
  final double height;

  /// How many cards the shelf holds.
  final int itemCount;

  /// Builds one card; it is given [itemWidth] to fill.
  final Widget Function(BuildContext context, int index) itemBuilder;

  /// One card's width; the cards never grow or shrink.
  final double itemWidth;

  /// The gap between cards.
  final double spacing;

  /// The shelf's scroll controller, when the caller keeps one.
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: DsEdgeFade(
        child: ListView.separated(
          controller: controller,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(vertical: 2),
          itemCount: itemCount,
          separatorBuilder: (context, index) => SizedBox(width: spacing),
          itemBuilder: (context, index) => SizedBox(width: itemWidth, child: itemBuilder(context, index)),
        ),
      ),
    );
  }
}
