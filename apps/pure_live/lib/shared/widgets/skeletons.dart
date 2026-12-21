import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';

/// The loading shapes the data pages settle into: the grid of cover blocks a
/// wall of cards becomes, and the rows of face-and-words a list becomes —
/// so a page's first paint already has the content's own silhouette instead
/// of a spinner's dot.
final class SkeletonGrid extends StatelessWidget {
  /// A viewport-filling grid of [tiles] cover blocks.
  const SkeletonGrid({
    this.tiles = 12,
    this.childAspectRatio = 16 / 13,
    this.padding,
    this.crossAxisSpacing = DsSpace.s12,
    this.mainAxisSpacing = DsSpace.s12,
    super.key,
  });

  /// How many blocks fill the first paint.
  final int tiles;

  /// The block's tile shape, the room card's own.
  final double childAspectRatio;

  /// Null keeps the page gutter the loaded grid will use, so the wall
  /// doesn't jump sideways when the skeleton hands over — a fixed 16 sat
  /// inside [PageLayoutScope.insetOf]'s 20 on a wide window.
  final EdgeInsetsGeometry? padding;
  final double crossAxisSpacing;
  final double mainAxisSpacing;

  @override
  Widget build(BuildContext context) {
    final effective = padding ?? EdgeInsets.all(PageLayoutScope.insetOf(context));
    // The card grid's own loading dialect: the sweep and the "loading"
    // announcement live here, so every caller inherits them.
    return Semantics(
      container: true,
      liveRegion: true,
      label: context.t.common.loading,
      child: ExcludeSemantics(
        child: DsShimmer(
          child: GridView.builder(
            padding: effective,
            // Scrollable like [SkeletonRows] used to be: an extremely short
            // viewport (a landscape phone) would cut the lower tiles off
            // otherwise.
            physics: const AlwaysScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 240,
              mainAxisSpacing: mainAxisSpacing,
              crossAxisSpacing: crossAxisSpacing,
              childAspectRatio: childAspectRatio,
            ),
            itemCount: tiles,
            itemBuilder: (context, index) => const DsSkeleton.block(width: double.infinity),
          ),
        ),
      ),
    );
  }
}

/// A column of [rows] list rows: a face circle over two quiet bars, the
/// shape a row of names settles into.
final class SkeletonRows extends StatelessWidget {
  const SkeletonRows({this.rows = 8, this.leading = 40, this.trailing = true, this.squareLeading = false, super.key});

  final int rows;

  /// The face circle's size.
  final double leading;

  /// Whether each row ends in a short bar (a duration, a count).
  final bool trailing;

  /// Whether the leading placeholder is a rounded square rather than a
  /// circle — the silhouette of a row that leads with album art or a cover,
  /// where a circle is an avatar's shape.
  final bool squareLeading;

  @override
  Widget build(BuildContext context) {
    // Shrink-wrapped on purpose: some hosts hand an unbounded column down
    // (a scrollable AppPanel, a page's SingleChildScrollView) and a viewport
    // there would throw; the rows are a few hundred px, so the host scrolls
    // them instead. A host that hands a bounded height only fits the rows
    // that fit: a fixed 260 px shelf held the eight-row shape as a 212 px
    // overflow at boot. The sweep and the "loading" announcement are the
    // card grid's dialect, inherited here.
    return Semantics(
      container: true,
      liveRegion: true,
      label: context.t.common.loading,
      child: ExcludeSemantics(
        child: DsShimmer(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: DsSpace.s12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final slot = leading + DsSpace.s12;
                final visible = constraints.hasBoundedHeight
                    ? (constraints.maxHeight / slot).floor().clamp(1, rows)
                    : rows;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final _ in List<int>.generate(visible, (index) => index))
                      Padding(
                        padding: const EdgeInsets.only(bottom: DsSpace.s12),
                        child: Row(
                          spacing: DsSpace.s12,
                          children: [
                            if (squareLeading)
                              DsSkeleton.block(width: leading, height: leading)
                            else
                              DsSkeleton.circle(size: leading),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: DsSpace.s8,
                                children: [
                                  const DsSkeleton(width: double.infinity, height: 14),
                                  // The short bar cedes to a narrower host instead of
                                  // tearing the row's column.
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 140),
                                    child: const DsSkeleton(width: double.infinity, height: 12),
                                  ),
                                ],
                              ),
                            ),
                            if (trailing) const DsSkeleton(width: 48, height: 12),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
