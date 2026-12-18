import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/shared/grids/card_grid.dart';

/// The feed's scroll logic in one place, the popular page's rule: one display
/// page of [pageSize] items under the kit's pagination at every width, and a
/// fresh page starting at its head. The pager is the paged feed's only
/// advancer — the wheel and the D-pad never turn a page (see
/// [CardGrid.paged]). The feeds hand the accumulated [items] in; this widget
/// slices them locally and asks [onLoadMore] for the source's next block only
/// when the block the viewer is moving to is not in hand yet.
///
/// A list that is whole in hand (the follows, the areas, the records) pages
/// the same way with [hasMore] false: the pager counts the local pages.
///
/// The pager's count is the local pages in hand plus one while [hasMore]
/// says the source may continue, so a press never skips ahead of what the
/// source has answered. A list that shrank under the shown page (a new
/// query, a switched tab, a removed item) keeps the viewer on the last page
/// that is left.
final class PagedCardGrid<T> extends StatefulWidget {
  /// A dual-mode feed over [items].
  const PagedCardGrid({
    required this.items,
    required this.itemBuilder,
    required this.hasMore,
    required this.isLoading,
    this.onLoadMore,
    this.itemFilter,
    this.showRefreshProgress = true,
    this.pageSize = 30,
    this.endless = false,
    this.scrollController,
    this.layout = CardLayout.grid,
    this.listItemBuilder,
    this.listMainAxisExtent,
    this.listFullWidth = false,
    this.listMatchesGridWidth = false,
    this.listExtent,
    this.oneColumnWhenCompact = false,
    this.compactMainAxisExtent,
    this.aspectRatio,
    this.infoExtent,
    this.cardExtent,
    this.crossSpacing = DsSpace.s16,
    this.mainSpacing = DsSpace.s16,
    this.padding,
    this.error,
    this.onRetry,
    this.onRefresh,
    this.refreshError,
    this.emptyIcon = DsIcons.tv,
    this.emptyTitle,
    this.emptyDescription,
    super.key,
  });

  /// Every block the source has answered so far, in order.
  final List<T> items;

  /// Builds one card.
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// Narrows each display page after the source's blocks are paged, so an
  /// empty filtered page can still advance to the next source block.
  final bool Function(T item)? itemFilter;

  /// Whether the source may still have more.
  final bool hasMore;

  /// Whether a source page is in flight.
  final bool isLoading;

  /// Whether a refresh with kept content draws the feed's top progress bar;
  /// see [CardGrid.showRefreshProgress].
  final bool showRefreshProgress;

  /// Fetches the source's next block. Required only while [hasMore] can be
  /// true: a list whole in hand (the device shelves, the follows) passes
  /// none and the pager counts its local pages — no dead callback to
  /// promise a page that does not exist.
  final Future<void> Function()? onLoadMore;

  /// How many items one display page (and one narrow block) holds.
  final int pageSize;

  /// Whether the feed scrolls and appends at every width instead of turning
  /// pages under the kit's pager on a wide window.
  ///
  /// A recommendation feed advances by the source's cursor, not by a page
  /// number: a station home whose blocks hold a handful of posters should
  /// fill and continue the scroll the way a phone's feed does, not show one
  /// short page and wait for the viewer to turn it.
  final bool endless;

  /// The grid's scroll controller, when the caller keeps one.
  final ScrollController? scrollController;

  /// Cards in columns or row cards; see [CardGrid.layout].
  final CardLayout layout;

  /// Builds one row when [layout] is [CardLayout.list].
  final Widget Function(BuildContext context, T item)? listItemBuilder;

  /// The fixed height of a list row; see [CardGrid.listMainAxisExtent].
  final double? listMainAxisExtent;

  /// The list's one full-width column; see [CardGrid.listFullWidth].
  final bool listFullWidth;

  /// Whether a list row takes a grid card's width; see
  /// [CardGrid.listMatchesGridWidth].
  final bool listMatchesGridWidth;

  /// The rows' own explicit width; see [CardGrid.listExtent].
  final double? listExtent;

  /// Whether a grid card keeps one full-width column on a compact page; see
  /// [CardGrid.oneColumnWhenCompact].
  final bool oneColumnWhenCompact;

  /// The fixed compact row height; see [CardGrid.compactMainAxisExtent].
  final double? compactMainAxisExtent;

  /// The tile's width over height; see [CardGrid.aspectRatio].
  final double? aspectRatio;

  /// The information block's height on room-shaped tiles; see
  /// [CardGrid.infoExtent].
  final double? infoExtent;

  /// The widest a card gets; see [CardGrid.cardExtent].
  final double? cardExtent;

  /// The gap between cards across a row.
  final double crossSpacing;

  /// The gap between rows of cards.
  final double mainSpacing;

  /// The grid's outer padding; the grid's own default when null.
  final EdgeInsetsGeometry? padding;

  /// The failure to show when [items] is empty.
  final String? error;

  /// Retries after [error].
  final VoidCallback? onRetry;

  /// Loads the first block again when the viewer pulls the grid down.
  final Future<void> Function()? onRefresh;

  /// The failure of a refresh or later page that kept the cards on screen.
  final String? refreshError;

  /// The empty state's icon and words.
  final DsIconData emptyIcon;
  final String? emptyTitle;
  final String? emptyDescription;

  @override
  State<PagedCardGrid<T>> createState() => _PagedCardGridState<T>();
}

final class _PagedCardGridState<T> extends State<PagedCardGrid<T>> {
  /// The page the wide pager was asked for.
  int _asked = 1;

  /// Whether the kept page has been read back from the storage bucket: the
  /// first dependencies pass seeds [_asked] from the feed's slot, so a tab
  /// switch away and back lands on the page the viewer left, not page 1
  /// under a restored mid-page scroll offset (a mixed state — pixels of
  /// page 3, pager of page 1).
  bool _seededPage = false;

  /// The grid's controller while the caller passes none: a fresh page starts
  /// at its head whatever controller the grid ends up on.
  final ScrollController _ownScroll = ScrollController();

  bool _turningPage = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seededPage || widget.key == null) return;
    _seededPage = true;
    final saved = PageStorage.maybeOf(context)?.readState(context, identifier: widget.key);
    if (saved is int && saved >= 1) _asked = saved;
  }

  /// Files the shown page under the grid's own key in the same bucket the
  /// kept scroll offset rides: one slot per feed, restored on the next
  /// mount. A keyless grid stays anonymous — nothing to file under, and a
  /// shared slot would leak one feed's page into another.
  void _keepPage() {
    final key = widget.key;
    if (key == null) return;
    PageStorage.maybeOf(context)?.writeState(context, _asked, identifier: key);
  }

  @override
  void dispose() {
    _ownScroll.dispose();
    super.dispose();
  }

  /// The last display page the accumulated list fills, whole or in part.
  int get _lastInHand => widget.items.isEmpty ? 1 : (widget.items.length + widget.pageSize - 1) ~/ widget.pageSize;

  /// The page actually shown: [_asked] pulled back into the list's range.
  int get _page => _asked.clamp(1, _lastInHand);

  void _jumpToTop() {
    final controller = widget.scrollController ?? _ownScroll;
    if (controller.hasClients) controller.jumpTo(0);
  }

  /// Moves the wide pager to [next]: a page already in hand moves without a
  /// request, the page past the hand asks the source for one more block
  /// and only moves when that block arrived.
  Future<void> _goToPage(int next) async {
    if (_turningPage || next < 1 || next == _page || widget.isLoading) return;
    if (next > _lastInHand) {
      if (!widget.hasMore || widget.onLoadMore == null || next > _lastInHand + 1) return;
      setState(() => _turningPage = true);
      try {
        final before = widget.items.length;
        await widget.onLoadMore?.call();
        if (!mounted) return;
        // A controller replaces its list and completes in the same microtask;
        // the parent's rebuilt widget arrives with the next frame.
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted || widget.items.length <= before) return;
      } on Object {
        // The source refused the next block; the page stays where it is and
        // the controller's own error state names the refusal. Without this
        // catch the throw would escape the pager's unawaited call as an
        // unhandled zone error (the grid's error-face contract).
      } finally {
        if (mounted) setState(() => _turningPage = false);
      }
    }
    if (!mounted) return;
    setState(() => _asked = next);
    _keepPage();
    _jumpToTop();
  }

  @override
  Widget build(BuildContext context) {
    // The width decides how the feed advances. A wide window turns pages
    // under the kit's pagination; a narrow one scrolls an appending feed —
    // a thumb never learned to aim a pager, and the page edges only break
    // the scroll. The rule lives here, so every feed that pages inherits
    // it — the same `LiveWindow.paging` verdict popular, the area's rooms,
    // history and the music library read; one decision, one breakpoint.
    // Not paging means the window is narrow: it scrolls the appending feed.
    // `isPaging` reads wide-true (the opposite of the `isNarrow` this branch
    // used to ask), so the branch guard keeps the negative — a mechanical
    // predicate swap once inverted the whole kit's feeds.
    if (widget.endless || !PageLayoutScope.isPaging(context)) {
      // The pager's display pages run the filter on the wide branch; the
      // endless feed hands the list straight through, so it filters here —
      // the inline bar's word must hold on a phone the same as anywhere.
      final filter = widget.itemFilter;
      final shown = filter == null ? widget.items : widget.items.where(filter).toList();
      return _grid(items: shown, hasMore: widget.hasMore, onLoadMore: widget.onLoadMore, pages: false);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _pagedGrid()),
        // One local page with nothing behind it has no page to turn: the
        // pager would only tell the count back to the reader.
        if (widget.items.isNotEmpty && (widget.hasMore || _lastInHand > 1))
          Padding(
            padding: feedGutter(context, custom: widget.padding, top: DsSpace.s12, bottom: DsSpace.s12),
            child: Center(
              child: DsPagination(
                page: _page,
                pageCount: widget.hasMore ? math.max(_page + 1, _lastInHand) : _lastInHand,
                onChanged: widget.isLoading || _turningPage ? null : (next) => unawaited(_goToPage(next)),
              ),
            ),
          ),
      ],
    );
  }

  CardGrid<T> _grid({
    required List<T> items,
    required bool hasMore,
    required Future<void> Function()? onLoadMore,
    required bool pages,
  }) {
    return CardGrid<T>(
      scrollController: widget.scrollController ?? _ownScroll,
      items: items,
      layout: widget.layout,
      listItemBuilder: widget.listItemBuilder,
      listMainAxisExtent: widget.listMainAxisExtent,
      listFullWidth: widget.listFullWidth,
      listMatchesGridWidth: widget.listMatchesGridWidth,
      listExtent: widget.listExtent,
      oneColumnWhenCompact: widget.oneColumnWhenCompact,
      compactMainAxisExtent: widget.compactMainAxisExtent,
      aspectRatio: widget.aspectRatio,
      infoExtent: widget.infoExtent,
      cardExtent: widget.cardExtent,
      crossSpacing: widget.crossSpacing,
      mainSpacing: widget.mainSpacing,
      padding: widget.padding,
      isLoading: widget.isLoading,
      showRefreshProgress: widget.showRefreshProgress,
      hasMore: hasMore,
      paged: pages,
      onLoadMore: onLoadMore,
      error: widget.error,
      onRetry: widget.onRetry,
      onRefresh: widget.onRefresh,
      refreshError: widget.refreshError,
      emptyIcon: widget.emptyIcon,
      emptyTitle: widget.emptyTitle,
      emptyDescription: widget.emptyDescription,
      itemBuilder: widget.itemBuilder,
    );
  }

  /// The one page the pager names; the pager is the paged feed's only
  /// advancer.
  Widget _pagedGrid() {
    final start = (_page - 1) * widget.pageSize;
    final end = math.min(widget.items.length, start + widget.pageSize);
    final pageItems = start >= widget.items.length ? <T>[] : widget.items.sublist(start, end);
    final filter = widget.itemFilter;
    final shown = filter == null
        ? pageItems
        : [
            for (final item in pageItems)
              if (filter(item)) item,
          ];
    return _grid(
      items: shown,
      hasMore: _page < _lastInHand || widget.hasMore,
      onLoadMore: () => _goToPage(_page + 1),
      pages: true,
    );
  }
}
