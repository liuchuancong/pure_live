import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show MusicSongTableHeader;

/// The band between a detail page's head and its rows: one fixed-measure
/// tool row over the column titles. [above] (selection bars, inline search)
/// sits outside the pinned extent on [MusicStickyTableBand], so a multi-select
/// bar can never inflate a sticky header to 150–300 px.
final class MusicTableBand extends StatelessWidget {
  const MusicTableBand({
    this.leading,
    this.tools = const <Widget>[],
    this.above = const <Widget>[],
    this.withHandle = false,
    this.hasAlbum = true,
    this.showFavouriteInline = true,
    super.key,
  });

  final Widget? leading;
  final List<Widget> tools;
  final List<Widget> above;
  final bool withHandle;
  final bool hasAlbum;
  final bool showFavouriteInline;

  static const double headerExtent = 34;

  /// Exact height of the tool row for [hasRow] at the current text scale.
  static double toolRowExtentOf(BuildContext context, {required bool hasRow}) {
    if (!hasRow) return 0;
    return math.max(48, MediaQuery.textScalerOf(context).scale(48));
  }

  /// Exact total height of the band itself (without [above]).
  static double extentOf(BuildContext context, {required bool hasRow}) =>
      toolRowExtentOf(context, hasRow: hasRow) + headerExtent;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final inset = PageLayoutScope.insetOf(context);
    final hasRow = leading != null || tools.isNotEmpty;
    final toolExtent = toolRowExtentOf(context, hasRow: hasRow);
    final lead = leading;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.canvas,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasRow)
            SizedBox(
              height: toolExtent,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: inset),
                child: Row(
                  children: [
                    if (lead != null)
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: DefaultTextStyle.merge(maxLines: 1, overflow: TextOverflow.ellipsis, child: lead),
                        ),
                      )
                    else
                      const Spacer(),
                    if (tools.isNotEmpty) ...[
                      const SizedBox(width: DsSpace.s8),
                      Row(mainAxisSize: MainAxisSize.min, spacing: DsSpace.s4, children: tools),
                    ],
                  ],
                ),
              ),
            ),
          ...above,
          Padding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: SizedBox(
              height: headerExtent,
              child: Center(
                child: MusicSongTableHeader(
                  withHandle: withHandle,
                  hasAlbum: hasAlbum,
                  showFavouriteInline: showFavouriteInline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pins [MusicTableBand] at its exact computed extent via
/// [SliverPersistentHeader] — never a `SliverResizingHeader` that swells with
/// selection widgets. [above] rides in its own non-pinned sliver above it.
final class MusicStickyTableBand extends StatelessWidget {
  const MusicStickyTableBand({
    this.leading,
    this.tools = const <Widget>[],
    this.above = const <Widget>[],
    this.withHandle = false,
    this.hasAlbum = true,
    this.showFavouriteInline = true,
    super.key,
  });

  final Widget? leading;
  final List<Widget> tools;
  final List<Widget> above;
  final bool withHandle;
  final bool hasAlbum;
  final bool showFavouriteInline;

  @override
  Widget build(BuildContext context) {
    final hasRow = leading != null || tools.isNotEmpty;
    return SliverMainAxisGroup(
      slivers: [
        if (above.isNotEmpty)
          SliverToBoxAdapter(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: above),
          ),
        SliverPersistentHeader(
          pinned: true,
          delegate: _FixedBandHeaderDelegate(
            extent: MusicTableBand.extentOf(context, hasRow: hasRow),
            background: DsTheme.colorsOf(context).canvas,
            child: MusicTableBand(
              leading: leading,
              tools: tools,
              withHandle: withHandle,
              hasAlbum: hasAlbum,
              showFavouriteInline: showFavouriteInline,
            ),
          ),
        ),
      ],
    );
  }
}

final class _FixedBandHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _FixedBandHeaderDelegate({required this.extent, required this.background, required this.child});

  final double extent;
  final Color background;
  final Widget child;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ColoredBox(
      color: background,
      child: SizedBox(
        width: double.infinity,
        height: extent,
        child: child,
      ),
    );
  }

  @override
  bool shouldRebuild(_FixedBandHeaderDelegate oldDelegate) =>
      oldDelegate.extent != extent || oldDelegate.child != child || oldDelegate.background != background;
}

/// A detail page as one scroll: its head, optional non-pinned [above] rows,
/// the fixed-extent pinned band and [itemCount] rows — one inset each and
/// zero double horizontal gutters around the hero.
final class MusicDetailScroll extends StatelessWidget {
  const MusicDetailScroll({
    required this.head,
    required this.itemCount,
    required this.itemBuilder,
    this.leading,
    this.tools = const <Widget>[],
    this.above = const <Widget>[],
    this.bottomPadding = DsSpace.s24,
    this.pageStorageKey,
    this.hasAlbum = true,
    this.showFavouriteInline = true,
    super.key,
  });

  final Widget head;
  final int itemCount;
  final Widget? Function(BuildContext context, int index) itemBuilder;
  final Widget? leading;
  final List<Widget> tools;
  final List<Widget> above;
  final double bottomPadding;
  final Key? pageStorageKey;
  final bool hasAlbum;
  final bool showFavouriteInline;

  @override
  Widget build(BuildContext context) {
    final inset = PageLayoutScope.insetOf(context);
    return CustomScrollView(
      key: pageStorageKey,
      slivers: [
        SliverToBoxAdapter(child: head),
        MusicStickyTableBand(
          leading: leading,
          tools: tools,
          above: above,
          hasAlbum: hasAlbum,
          showFavouriteInline: showFavouriteInline,
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, 0),
          sliver: SliverList.builder(itemCount: itemCount, itemBuilder: itemBuilder),
        ),
        SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
      ],
    );
  }
}
