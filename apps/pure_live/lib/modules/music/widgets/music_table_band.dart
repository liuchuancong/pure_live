import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show MusicSongTableHeader;

/// The band between a detail page's head and its rows: the page's tool row —
/// the list's count at its start, its verbs at its end — over the table's
/// column titles, on the page's own canvas with a hairline under them.
///
/// A page sets the band above its scrolling rows (or pins it as a sliver, see
/// [MusicStickyTableBand]), so the tools and the column names stay put while
/// the rows move under them — the reference details' one line that never
/// scrolls away.
final class MusicTableBand extends StatelessWidget {
  /// Draws the band with its [leading] count, its [tools] and the [above]
  /// rows that stand under them.
  const MusicTableBand({this.leading, this.tools = const <Widget>[], this.above = const <Widget>[], super.key});

  /// What stands at the row's start — the list's count; null leaves the row
  /// to its verbs.
  final Widget? leading;

  /// The row's verbs at its end — the in-list search, the selection, the
  /// list's menu.
  final List<Widget> tools;

  /// Rows that stand between the tools and the titles while they are open —
  /// a selection's verbs, the in-list search field.
  final List<Widget> above;

  /// The tool row's own height, button-sized; the row grows with the text.
  static const double _rowHeight = 44;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final inset = PageLayoutScope.insetOf(context);
    final hasRow = leading != null || tools.isNotEmpty;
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
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _rowHeight),
              child: Padding(
                padding: EdgeInsets.fromLTRB(inset, DsSpace.s6, inset, DsSpace.s6),
                child: Row(spacing: DsSpace.s8, children: [?leading, const Spacer(), ...tools]),
              ),
            ),
          // Rows that stand between the tools and the titles while they are
          // open — a selection's verbs, the in-list search field — each
          // carrying the page inset itself, the way the page's rows do.
          ...above,
          // The titles read the same width the rows do, so their columns
          // break to the narrow shape at the same width.
          Padding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: const MusicSongTableHeader(),
          ),
        ],
      ),
    );
  }
}

/// [MusicTableBand] as the sliver of a page whose head scrolls away with its
/// rows: the band stays pinned under the page's top edge from the moment it
/// reaches it.
///
/// The sliver wants its extent up front and the band grows with the text, so
/// the band is measured after each layout and the extent follows it on the
/// next frame — an estimate stands in for the first.
final class MusicStickyTableBand extends StatefulWidget {
  /// Pins the band with its [leading] count, its [tools] and the [above]
  /// rows that stand under them.
  const MusicStickyTableBand({this.leading, this.tools = const <Widget>[], this.above = const <Widget>[], super.key});

  /// See [MusicTableBand.leading].
  final Widget? leading;

  /// See [MusicTableBand.tools].
  final List<Widget> tools;

  /// See [MusicTableBand.above].
  final List<Widget> above;

  @override
  State<MusicStickyTableBand> createState() => _MusicStickyTableBandState();
}

final class _MusicStickyTableBandState extends State<MusicStickyTableBand> {
  /// Where the band sits, to read its laid-out height from.
  final GlobalKey _bandKey = GlobalKey(debugLabel: 'music-table-band');

  /// The band's height as last measured — the header's row and the column
  /// titles' before the first layout.
  double _extent = MusicTableBand._rowHeight + DsSpace.s32;

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final prototype = SizedBox(height: _extent);
    return SliverResizingHeader(
      minExtentPrototype: prototype,
      maxExtentPrototype: prototype,
      child: MusicTableBand(key: _bandKey, leading: widget.leading, tools: widget.tools, above: widget.above),
    );
  }

  /// Takes the band's laid-out height as the header's extent when it moved.
  void _measure() {
    if (!mounted) return;
    final render = _bandKey.currentContext?.findRenderObject();
    if (render is! RenderBox || !render.hasSize) return;
    final height = render.size.height;
    if ((height - _extent).abs() > 0.5) setState(() => _extent = height);
  }
}

/// A detail page as one scroll: its head, then the pinned [MusicStickyTableBand]
/// with the page's count and tools, then its rows — the reference details'
/// shape, where the head leaves with the first rows and the tools stay.
final class MusicDetailScroll extends StatelessWidget {
  /// Scrolls [head] over the band and [itemCount] rows.
  const MusicDetailScroll({
    required this.head,
    required this.itemCount,
    required this.itemBuilder,
    this.leading,
    this.tools = const <Widget>[],
    this.above = const <Widget>[],
    this.bottomPadding = DsSpace.s24,
    this.pageStorageKey,
    super.key,
  });

  /// The page's head — the detail hero.
  final Widget head;

  /// How many rows follow the band.
  final int itemCount;

  /// Builds one row.
  final Widget? Function(BuildContext context, int index) itemBuilder;

  /// The list's count, at the band's start.
  final Widget? leading;

  /// The band's verbs.
  final List<Widget> tools;

  /// Rows standing in the band between its verbs and the titles while they
  /// are open — a selection's verbs.
  final List<Widget> above;

  /// The room under the last row.
  final double bottomPadding;

  /// The scroll's own storage key: where it left off is kept under it, the
  /// way the tab pages keep theirs.
  final Key? pageStorageKey;

  @override
  Widget build(BuildContext context) {
    final inset = PageLayoutScope.insetOf(context);
    return CustomScrollView(
      key: pageStorageKey,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, 0),
          sliver: SliverToBoxAdapter(child: head),
        ),
        MusicStickyTableBand(leading: leading, tools: tools, above: above),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, 0),
          sliver: SliverList.builder(itemCount: itemCount, itemBuilder: itemBuilder),
        ),
        SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
      ],
    );
  }
}
