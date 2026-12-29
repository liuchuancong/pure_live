import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:custom_refresh_indicator/custom_refresh_indicator.dart';
import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show HardwareKeyboard, KeyUpEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/app.dart' show BrowseSettings, browseSettingsProvider;
import 'package:pure_live/features/settings/room/cards/room_card_settings.dart'
    show kRoomCardCoverRatio, kRoomCardInfoExtent, roomCardTileHeight;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/layouts.dart' show TvGrowOnFocus;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/layout/layout.dart' show LiveWindow;
import 'package:pure_live/shared/widgets/pull_to_refresh.dart' show buildDsRefreshIndicator;
import 'package:pure_live/shared/widgets/refresh_progress_bar.dart' show RefreshProgressBar;

/// The gutter a feed keeps at the window's edge.
///
/// A page's header takes [LiveWindow.pageInset] — tighter under the compact
/// breakpoint — so a grid that hardcoded the wide value let its cards start
/// four points inside the heading above them on a narrow window, and worked
/// the card widths out of the same wrong measure. A caller that names its own
/// [custom] padding keeps it; the fallback is the window's, not a constant.
EdgeInsets feedGutter(
  BuildContext context, {
  EdgeInsetsGeometry? custom,
  double top = DsSpace.s4,
  double bottom = DsSpace.s24,
}) {
  if (custom != null) return custom.resolve(Directionality.of(context));
  final inset = PageLayoutScope.insetOf(context);
  // The glass tab shell floats its nav bar over the page and names the
  // covered strip in MediaQuery; the fallback keeps that strip clear too,
  // so the wall's last row scrolls out from behind the capsule.
  return EdgeInsets.fromLTRB(inset, top, inset, bottom + MediaQuery.paddingOf(context).bottom);
}

/// Fixed tiles keep their designed minimum, but grow with the viewer's text
/// size so large type never has to fit inside a normal-size information row.
double _responsiveTileExtent(BuildContext context, double extent) =>
    math.max(extent, AdaptiveLayoutScope.textScalerOf(context).scale(extent));

/// A ratio card whose information block is already part of [aspectRatio].
/// Large text grows only that block beyond its designed [infoExtent].
double ratioCardTileHeight(BuildContext context, double width, {required double aspectRatio, double? infoExtent}) =>
    width / aspectRatio +
    (infoExtent == null ? 0 : math.max(0, _responsiveTileExtent(context, infoExtent) - infoExtent));

/// The tile height for a cover card whose [coverAspect] is the picture's own
/// shape — a room card's 16:9, say — with the fixed [infoExtent] block laid
/// out below it, the way [roomCardTileHeight] and the grid's own room measure
/// add them. Unlike [ratioCardTileHeight], whose caller hands in an aspect
/// that already contains the block, this one keeps the block whole instead of
/// folding it into the ratio — a cover-only ratio plus a separate block given
/// to that helper leaves the block exactly nothing to stand in. Large text
/// grows only the block.
double coverCardTileHeight(
  BuildContext context,
  double width, {
  required double coverAspect,
  required double infoExtent,
}) => width / coverAspect + _responsiveTileExtent(context, infoExtent);

/// The widest a feed card gets before the grid takes another column, and the
/// narrowest one may get: the measure every card grid holds itself. A pinned
/// column count densifies — it asks for more columns than the width's own
/// count, never fewer, so a wider window answers with more cards rather than
/// wider ones.
const double kBrowseCardMaxWidth = 340;
const double kBrowseCardMinWidth = 220;

/// How close to the feed's end the next page may be asked for — the grid
/// and the list share one measure so neither grows a different lead.
const double kCardFeedLoadMoreThreshold = 600;

/// The most columns a feed takes, however wide its window.
const int kBrowseCardMaxColumns = 12;

/// The narrowest a list row keeps when its design is wider than a card — the
/// video and series rows with a fixed thumbnail. The room card's own row
/// takes the grid's card width instead.
const double kListCardMinWidth = 360;

/// The columns a wall of [content] pixels takes when the viewer has pinned
/// [pinned]: the width's own [base] count, raised to their number when it
/// asks for more and the window still holds that many at [minWidth]. A pin
/// below the width's count changes nothing — the count keeps growing with
/// the window, so a low pin cannot become a wall of giant covers. 0 — no
/// pin — leaves [base] to say.
int pinnedColumnsForWidth(
  double content, {
  required double spacing,
  required int pinned,
  required int base,
  required double minWidth,
}) {
  if (pinned <= 0 || content <= 0) return base;
  final fits = math.max(1, ((content + spacing) / (minWidth + spacing)).floor());
  return math.max(base, math.min(pinned, fits));
}

/// One column's width when [columns] share [content] pixels; the hair keeps
/// [SliverGridDelegateWithMaxCrossAxisExtent] from tipping into one more.
double columnExtentForWidth(double content, int columns, double spacing) =>
    (content - spacing * (columns - 1)) / columns + 0.01;

/// The columns a list of [content] pixels takes on width alone: the most
/// whole rows of [kListCardMinWidth] the width holds.
int listCardColumnsForWidth(double content, {double spacing = DsSpace.s12}) {
  if (content <= 0) return 1;
  return math.max(1, ((content + spacing) / (kListCardMinWidth + spacing)).floor());
}

/// The row width the list layout gives itself in [content] pixels: the
/// widest that still leaves whole columns at least [kListCardMinWidth] wide.
double listCardExtentForWidth(double content, {double spacing = DsSpace.s12}) => content <= 0
    ? kListCardMinWidth
    : columnExtentForWidth(content, listCardColumnsForWidth(content, spacing: spacing), spacing);

/// The columns a feed of [content] pixels takes on width alone: the fewest
/// that keep a card within [kBrowseCardMaxWidth], less one when that would
/// leave a card narrower than [kBrowseCardMinWidth] — so a phone shows a
/// single wide card, a laptop three or four and an ultrawide six.
int browseCardColumnsForWidth(double content, {double crossSpacing = DsSpace.s16}) {
  if (content <= 0) return 1;
  double width(int columns) => (content - crossSpacing * (columns - 1)) / columns;
  var columns = 1;
  while (columns < kBrowseCardMaxColumns && width(columns) > kBrowseCardMaxWidth) {
    columns++;
  }
  if (columns > 1 && width(columns) < kBrowseCardMinWidth) columns--;
  return columns;
}

/// The card width a feed of [content] pixels gives itself. The answer is the
/// exact width one column then has (plus a hair), which is what
/// [SliverGridDelegateWithMaxCrossAxisExtent] needs to stay on that column
/// count instead of tipping into one more.
double browseCardExtentForWidth(double content, {double crossSpacing = DsSpace.s16}) => content <= 0
    ? kBrowseCardMaxWidth
    : columnExtentForWidth(content, browseCardColumnsForWidth(content, crossSpacing: crossSpacing), crossSpacing);

/// The card width a feed of [content] pixels gives itself under the viewer's
/// [browse] settings — the one measure every feed that follows the settings
/// takes.
///
/// A phone cannot hold two cards at [kBrowseCardMinWidth], so there the
/// viewer's mobile column count speaks directly instead of the grid
/// collapsing to one wide card; a pinned column count raises the width's
/// own count when it asks for more, and otherwise the width's count stands.
double browseSettingsExtentForWidth(double content, BrowseSettings browse, {double crossSpacing = DsSpace.s16}) {
  if (content <= 0) return kBrowseCardMaxWidth;
  if (content < kBrowseCardMinWidth * 2 + crossSpacing) {
    return columnExtentForWidth(content, browse.phoneColumns, crossSpacing);
  }
  final columns = pinnedColumnsForWidth(
    content,
    spacing: crossSpacing,
    pinned: browse.gridColumns,
    base: browseCardColumnsForWidth(content, crossSpacing: crossSpacing),
    minWidth: kBrowseCardMinWidth,
  );
  return columnExtentForWidth(content, columns, crossSpacing);
}

/// How a collection of items is laid out: the responsive card grid, or the
/// row card in as many columns as the window can hold.
enum CardLayout {
  /// Cards in columns.
  grid,

  /// Row cards side by side; the columns follow the window, so a wide
  /// desktop shows several rows' worth across instead of one band each.
  list,
}

/// A paged collection drawn with desen_ui primitives only: the items in a
/// responsive grid (no more than the given card extent wide) or a one-column
/// list, skeletons while
/// the first page loads, an honest error or empty state in their place,
/// and the next page fetched as the viewer nears the end.
///
/// A paged feed ([CardGrid.paged]) never asks from the scroll: its pager is
/// the only thing that advances it, so the wheel can never replace the page
/// the viewer is reading — the bottom they reached stays on screen until
/// they themselves turn the page.
///
/// Every room/area feed in the app renders through this one widget, so
/// paging, spacing and the loading states stay the same everywhere.
final class CardGrid<T> extends ConsumerStatefulWidget {
  /// A grid over [items].
  const CardGrid({
    required this.items,
    required this.itemBuilder,
    this.cardExtent,
    this.crossSpacing = DsSpace.s16,
    this.mainSpacing = DsSpace.s16,
    this.aspectRatio,
    this.infoExtent,
    this.listMainAxisExtent,
    this.isLoading = false,
    this.showRefreshProgress = true,
    this.hasMore = false,
    this.onLoadMore,
    this.paged = false,
    this.error,
    this.onRetry,
    this.onRefresh,
    this.refreshError,
    this.emptyIcon = DsIcons.tv,
    this.emptyTitle,
    this.emptyDescription,
    this.padding,
    this.skeletonCount = 12,
    this.scrollController,
    this.layout = CardLayout.grid,
    this.listMatchesGridWidth = false,
    this.listFullWidth = false,
    this.listExtent,
    this.oneColumnWhenCompact = false,
    this.compactMainAxisExtent,
    this.listItemBuilder,
    super.key,
  });

  /// The items shown.
  final List<T> items;

  /// Builds one card.
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// Builds one list row when [layout] is [CardLayout.list]; null falls back
  /// to [itemBuilder].
  final Widget Function(BuildContext context, T item)? listItemBuilder;

  /// Whether the items are a card grid or a one-column list.
  final CardLayout layout;

  /// Whether a list row takes a grid card's width and columns. The room
  /// feeds set it so switching the layout keeps their cards' measure; on a
  /// compact page the row still takes the content's full width, because a
  /// phone-sized sliver leaves no room for the avatar, text and heart. A row
  /// whose design is wider than a card (a video row's fixed thumbnail)
  /// leaves it false and keeps [kListCardMinWidth].
  final bool listMatchesGridWidth;

  /// The anchors' one full-width column: the list rows keep the content's
  /// whole width and never slice into columns, so a compact row's lines
  /// stay one line each.
  final bool listFullWidth;

  /// The row width the list layout gives itself, when the wall's rows must
  /// not take [cardExtent]'s measure: the poster walls' grid keeps the
  /// season tile's narrow shelf, while their rows follow the settings' card
  /// width instead (see [browseSettingsExtentForWidth]). Null keeps the
  /// [listMatchesGridWidth] and [kListCardMinWidth] rules.
  final double? listExtent;

  /// Whether a grid card keeps one full-width column on a compact page. Row
  /// designs (an area's icon and two text lines) need the width; splitting
  /// them into two phone columns makes the information block overflow the
  /// card's own ratio.
  final bool oneColumnWhenCompact;

  /// The fixed height a grid card takes while [oneColumnWhenCompact] is in
  /// force. A row design should not keep a width-driven ratio once it owns
  /// the whole line, or it grows taller as the window widens. Null keeps the
  /// caller's aspect ratio.
  final double? compactMainAxisExtent;

  /// The widest a card gets; the columns follow the width. Null — what every
  /// feed passes now that the card width is no longer a setting — lets the
  /// grid take the width its own columns imply for the space it is given
  /// (see [browseCardExtentForWidth]); a caller with its own measure (the
  /// follows page's density) passes one.
  final double? cardExtent;

  /// The gap between cards across a row (the viewer's column spacing).
  final double crossSpacing;

  /// The gap between rows of cards (the viewer's row spacing).
  final double mainSpacing;

  /// The tile's width over height; the card fills its tile. Null — what a
  /// room feed passes — takes the room card's own shape, a 16:9 cover over a
  /// fixed information block; wide row cards (areas, history) pass their own.
  final double? aspectRatio;

  /// The information block's designed height. Room tiles take it as their
  /// block height; ratio tiles take it as the block already included in
  /// [aspectRatio], so large text grows the tile by only the extra height.
  final double? infoExtent;

  /// The fixed height of a card in the list layout's multi-column rows, so
  /// a row design keeps its proportions however wide its column gets. Null
  /// falls back to [aspectRatio].
  final double? listMainAxisExtent;

  /// Whether a page is in flight: the grid's footer shows a skeleton card,
  /// and the first page shows skeletons instead of the empty state.
  final bool isLoading;

  /// Whether a refresh with kept content draws the thin progress bar over the
  /// grid's top edge. A page that already places [RefreshProgressBar] above
  /// its own secondary tabs turns this off so the bar is not drawn twice.
  final bool showRefreshProgress;

  /// Whether another page may exist; [onLoadMore] fires near the end.
  final bool hasMore;

  /// Fetches the next page. Fired at most once while [isLoading].
  final Future<void> Function()? onLoadMore;

  /// Whether this feed is a pager-paged one: the pager is the only thing
  /// that advances it. Scrolling or focusing to the end asks for nothing —
  /// a page the wheel silently replaced used to hide its own bottom from
  /// the viewer, who would only meet that rows again as page two's head.
  /// Endless feeds (false) append as the viewer nears the end.
  final bool paged;

  /// The failure to show when [items] is empty.
  final String? error;

  /// Retries after [error].
  final VoidCallback? onRetry;

  /// Loads the first page again when the viewer pulls the grid down; null
  /// leaves the grid without the gesture.
  final Future<void> Function()? onRefresh;

  /// The failure of a refresh or later page that kept [items] on screen: a
  /// bar over the cards naming the reason, with retry and dismiss. Ignored
  /// while [items] is empty — a first-load failure already takes the whole
  /// pane ([error]).
  final String? refreshError;

  /// The empty state's icon and words.
  final DsIconData emptyIcon;
  final String? emptyTitle;
  final String? emptyDescription;

  /// The grid's outer padding; null keeps the window's gutter — see [feedGutter].
  final EdgeInsetsGeometry? padding;

  /// The minimum number of skeletons the first load shows; the placeholder
  /// adds rows until the available viewport is covered.
  final int skeletonCount;

  /// The grid's scroll controller; a caller that keeps one per tab (so
  /// switching back restores where the viewer was) passes it here. Null
  /// makes the grid its own.
  final ScrollController? scrollController;

  @override
  ConsumerState<CardGrid<T>> createState() => _CardGridState<T>();
}

final class _CardGridState<T> extends ConsumerState<CardGrid<T>> {
  /// The gutter the cards sit in, and the measure their widths come out of.
  EdgeInsets get _gutter => feedGutter(context, custom: widget.padding);

  /// How much room a focused card keeps from the viewport's edge when the
  /// D-pad scrolls it into view.
  static const double _focusMargin = 12;

  /// One ask in flight at a time: the notification stream fires per frame
  /// while the viewer scrolls, and one page's load is enough.
  bool _asking = false;

  /// The grid's own controller, used while the caller passes none.
  final ScrollController _ownScroll = ScrollController();

  /// The focus node each built card answers, by index: the D-pad moves by
  /// index through them, including rows not built yet (they are scrolled to
  /// and then focused).
  final Map<int, FocusNode> _itemNodes = {};

  /// The last built width and column count: the index walk needs the same
  /// rows the grid delegate made.
  double _gridWidth = 0;
  int _columns = 1;

  /// The tile ratio the last build drew: the focus walk needs the same rows
  /// the delegate made.
  double _tileAspect = kRoomCardCoverRatio;

  /// The room card's fixed tile height for the last build's column width;
  /// null for a caller that brought its own ratio.
  double? _gridItemExtent;

  /// One more than the last programmatic focus move: a retry waiting for a
  /// row to build is dropped when another arrow has moved on.
  int _focusToken = 0;

  /// The refresh failure the viewer closed. Cleared when a new failure
  /// arrives (or the old one clears), so every failed refresh shows again.
  String? _dismissedRefreshError;

  ScrollController get _scroll => widget.scrollController ?? _ownScroll;

  /// The card width the collection uses in a box [width] wide: the caller's
  /// measure when it brought one, else the settings' — the viewer's phone
  /// columns on a phone, their cap where they set one, the window's count
  /// elsewhere (see [browseSettingsExtentForWidth]).
  double _extentFor(double width, BrowseSettings browse) {
    if (widget.cardExtent != null) return widget.cardExtent!;
    final padding = _gutter;
    final content = math.max(0, width - padding.horizontal).toDouble();
    if (widget.oneColumnWhenCompact && content > 0 && content < LiveWindow.compact) {
      return columnExtentForWidth(content, 1, widget.crossSpacing);
    }
    return browseSettingsExtentForWidth(content, browse, crossSpacing: widget.crossSpacing);
  }

  /// The columns a width gets from [SliverGridDelegateWithMaxCrossAxisExtent].
  int _columnsFor(double width, BrowseSettings browse) {
    final padding = _gutter;
    final extent = math.max(0, width - padding.horizontal);
    return math.max(1, (extent / (_extentFor(width, browse) + widget.crossSpacing)).ceil());
  }

  /// The list layout's delegate. A row with its own explicit measure
  /// ([CardGrid.listExtent]) takes that; a row that takes the card's width
  /// ([CardGrid.listMatchesGridWidth]) uses the grid's measure except on a
  /// compact page, where the row keeps one full-width column instead of
  /// splitting into phone-sized slivers; a row with its own wider design
  /// keeps [kListCardMinWidth]. Either way the row keeps its fixed height,
  /// so its design does not stretch with the column.
  SliverGridDelegateWithMaxCrossAxisExtent _listDelegate(double width, BrowseSettings browse, double tileAspect) {
    final padding = _gutter;
    final content = math.max(0, width - padding.horizontal).toDouble();
    final extent = widget.listFullWidth
        ? content
        : widget.listExtent != null
        ? widget.listExtent!
        : widget.listMatchesGridWidth
        ? content > 0 && content < LiveWindow.compact
              ? columnExtentForWidth(content, 1, widget.crossSpacing)
              : _extentFor(width, browse)
        : content <= 0
        ? listCardExtentForWidth(content, spacing: widget.crossSpacing)
        : columnExtentForWidth(
            content,
            pinnedColumnsForWidth(
              content,
              spacing: widget.crossSpacing,
              pinned: browse.gridColumns,
              base: listCardColumnsForWidth(content, spacing: widget.crossSpacing),
              minWidth: kListCardMinWidth,
            ),
            widget.crossSpacing,
          );
    return SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: extent,
      mainAxisSpacing: widget.mainSpacing,
      crossAxisSpacing: widget.crossSpacing,
      mainAxisExtent: widget.listMainAxisExtent == null
          ? null
          : _responsiveTileExtent(context, widget.listMainAxisExtent!),
      childAspectRatio: widget.listMainAxisExtent == null ? tileAspect : 1,
    );
  }

  @override
  void dispose() {
    _itemNodes.clear();
    _ownScroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(CardGrid<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshError != widget.refreshError) _dismissedRefreshError = null;
  }

  /// Asks for the next page, once: the scroll, a short viewport and the
  /// D-pad reaching the last row all go through here.
  void _askForMore() {
    final onLoadMore = widget.onLoadMore;
    if (_asking || onLoadMore == null || !widget.hasMore || widget.isLoading) return;
    _asking = true;
    // Future.sync keeps the reset attached even when the callback throws
    // before returning a future — a throw left _asking set and this feed
    // would never page again.
    unawaited(
      Future.sync(onLoadMore).whenComplete(() {
        if (mounted) setState(() => _asking = false);
      }),
    );
  }

  void _onScroll(ScrollNotification notification) {
    // The collection's own scroll only: a horizontal strip inside a card
    // bubbles through here too, and its metrics say nothing about this
    // feed's head or end.
    if (notification.depth != 0) return;
    // A paged feed never asks from the scroll: its pager is the only
    // advancer, so reaching a page's bottom leaves it on screen until the
    // viewer turns the page themselves.
    if (widget.paged) return;
    final offset = notification.metrics.pixels;
    if (offset < notification.metrics.maxScrollExtent - kCardFeedLoadMoreThreshold) return;
    _askForMore();
  }

  /// Registers the focus node of the card at [index] while it is built.
  void _registerItem(int index, FocusNode node) => _itemNodes[index] = node;

  void _unregisterItem(int index, FocusNode node) {
    if (identical(_itemNodes[index], node)) _itemNodes.remove(index);
  }

  void _onItemFocus(int index, bool focused) {
    if (!focused) return;
    // A paged feed moves by its pager alone: a D-pad stop in the last row
    // must not flip the page under the viewer. An endless one pre-loads,
    // so the D-pad never stops one row short of the end.
    if (widget.paged) return;
    // The last two rows pre-load the next page, so the D-pad never stops
    // one row short of the end of an infinite feed.
    final columns = math.max(1, _columns);
    if (index >= widget.items.length - columns * 2) _askForMore();
  }

  /// Moves focus by index inside the collection, so the D-pad reaches rows
  /// the lazy list has not built yet; edges fall through to Flutter's
  /// geometry (the sidebar on the left, the pager below).
  KeyEventResult _onItemKey(int index, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final count = widget.items.length;
    if (count == 0) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed || keyboard.isAltPressed || keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final columns = math.max(1, _columns);
    final row = index ~/ columns;
    final lastRow = (count - 1) ~/ columns;
    int? target;
    if (key == LogicalKeyboardKey.arrowUp) {
      if (row == 0) return KeyEventResult.ignored;
      target = index - columns;
    } else if (key == LogicalKeyboardKey.arrowDown) {
      if (row >= lastRow) {
        // A paged feed moves by its pager alone — this DOWN falls through to
        // the pager below it. An endless one pre-loads, so the walk never
        // stops one row short of its end.
        if (!widget.paged) _askForMore();
        return KeyEventResult.ignored;
      }
      target = math.min(index + columns, count - 1);
    } else if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.arrowRight) {
      final forward = key == LogicalKeyboardKey.arrowRight;
      final step = forward != (Directionality.of(context) == TextDirection.rtl) ? 1 : -1;
      final column = index % columns;
      final atEdge = step > 0 ? (column == columns - 1 || index + 1 >= count) : column == 0;
      if (atEdge) return KeyEventResult.ignored;
      target = index + step;
    }
    if (target == null || target < 0 || target >= count) return KeyEventResult.ignored;
    _focusItem(target);
    return KeyEventResult.handled;
  }

  void _focusItem(int index) {
    _focusToken++;
    _revealItem(index);
    _requestItemFocus(index, token: _focusToken);
  }

  /// Requests the target card's own focus stop, retrying while a scroll
  /// brings the lazy row into the tree. [token] drops a retry that a newer
  /// arrow has superseded.
  void _requestItemFocus(int index, {required int token, int frames = 6}) {
    if (token != _focusToken) return;
    final node = _itemNodes[index];
    if (node != null && node.context != null) {
      final first = node.traversalDescendants.firstOrNull;
      if (first != null) {
        first.requestFocus();
        return;
      }
    }
    if (frames <= 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _requestItemFocus(index, frames: frames - 1, token: token);
    });
  }

  /// Jumps the collection just far enough to show the card at [index];
  /// FocusAutoScroll corrects any estimate once the card is built.
  void _revealItem(int index) {
    final controller = _scroll;
    if (!controller.hasClients) return;
    final position = controller.position;
    if (!position.hasViewportDimension) return;
    final padding = _gutter;
    final double start;
    final double extent;
    if (_gridWidth <= 0) return;
    final columns = math.max(1, _columns);
    final width = math.max(0, _gridWidth - padding.horizontal);
    if (width <= 0) return;
    final itemWidth = (width - widget.crossSpacing * (columns - 1)) / columns;
    final itemHeight = widget.layout == CardLayout.list
        ? widget.listMainAxisExtent == null
              ? itemWidth / _tileAspect
              : _responsiveTileExtent(context, widget.listMainAxisExtent!)
        : _gridItemExtent ?? itemWidth / _tileAspect;
    start = padding.top + (index ~/ columns) * (itemHeight + widget.mainSpacing);
    extent = itemHeight;
    var target = position.pixels;
    if (start < target + _focusMargin) {
      target = start - _focusMargin;
    } else if (start + extent > target + position.viewportDimension - _focusMargin) {
      target = start + extent + _focusMargin - position.viewportDimension;
    }
    target = target.clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() > 0.5) position.jumpTo(target);
  }

  /// Wraps one card with its D-pad stop and index, and — on a TV build,
  /// grid mode only — the grow that makes the highlight read from across
  /// the room; full-width list rows keep only the ring.
  Widget _focusableItem(int index, Widget child, {bool zoom = false}) => _GridFocusItem(
    index: index,
    register: _registerItem,
    unregister: _unregisterItem,
    onKey: _onItemKey,
    onFocusChanged: _onItemFocus,
    child: zoom ? TvGrowOnFocus(child: child) : child,
  );

  /// Asks for the next page when the shown one does not fill the viewport:
  /// a short list cannot be scrolled to its end, so its footer would never
  /// fire (the reference's `_fillViewport`).
  void _fillViewportIfShort() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _asking) return;
      if (_hasPaneError || widget.items.isEmpty) return;
      final controller = _scroll;
      if (!controller.hasClients || controller.position.maxScrollExtent > 0) return;
      _askForMore();
    });
  }

  /// Whether the pane's failure line carries a failure. A blank line is the
  /// text layer's "nothing failed" — the walls fed straight from a mapped
  /// failure read an empty string when there is none — and an empty reason
  /// shows no pane and raises no bar.
  bool get _hasPaneError => widget.error != null && widget.error!.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final browse = ref.watch(browseSettingsProvider);
    final tileAspect = widget.aspectRatio ?? kRoomCardCoverRatio;
    _tileAspect = tileAspect;
    if (widget.items.isEmpty && widget.isLoading) {
      final listRow = widget.layout == CardLayout.list;
      return Semantics(
        container: true,
        liveRegion: true,
        label: context.t.common.loading,
        child: _SkeletonGrid(
          layout: widget.layout,
          cardExtent: widget.cardExtent,
          crossSpacing: widget.crossSpacing,
          mainSpacing: widget.mainSpacing,
          aspectRatio: tileAspect,
          infoExtent: widget.infoExtent,
          roomCard: widget.aspectRatio == null,
          mainAxisExtent: listRow ? widget.listMainAxisExtent : null,
          listMatchesGridWidth: widget.listMatchesGridWidth,
          listFullWidth: widget.listFullWidth,
          listExtent: widget.listExtent,
          oneColumnWhenCompact: widget.oneColumnWhenCompact,
          compactMainAxisExtent: widget.compactMainAxisExtent,
          browse: browse,
          count: widget.skeletonCount,
          padding: _gutter,
        ),
      );
    }
    if (widget.items.isEmpty && _hasPaneError) {
      return _MessagePane(
        icon: const DsIcon(DsIcons.cloudOff),
        title: Text(context.t.common.loadFailed),
        description: Text(widget.error!),
        action: widget.onRetry == null
            ? null
            : DsButton(onPressed: widget.onRetry, child: Text(context.t.common.retry)),
      );
    }
    if (widget.items.isEmpty) {
      return _MessagePane(
        icon: DsIcon(widget.emptyIcon),
        title: Text(widget.emptyTitle ?? context.t.common.empty),
        description: widget.emptyDescription == null ? null : Text(widget.emptyDescription!),
      );
    }
    if (widget.hasMore && widget.onLoadMore != null && !widget.paged) _fillViewportIfShort();
    final loadingRow = widget.isLoading && widget.hasMore;
    final refresh = widget.onRefresh;
    final Widget collection;
    if (widget.layout == CardLayout.list) {
      final listBuilder = widget.listItemBuilder ?? widget.itemBuilder;
      collection = NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          _onScroll(notification);
          return false;
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The rows keep a grid card's width and columns, so switching
            // the layout never resizes the cards; a wide window shows the
            // same number of rows side by side as it would cards.
            final padding = _gutter;
            final content = math.max(0, constraints.maxWidth - padding.horizontal).toDouble();
            final delegate = _listDelegate(constraints.maxWidth, browse, tileAspect);
            _gridWidth = constraints.maxWidth;
            _columns = math.max(1, (content / (delegate.maxCrossAxisExtent + widget.crossSpacing)).ceil());
            return GridView.builder(
              controller: _scroll,
              padding: _gutter,
              physics: refresh == null ? null : const AlwaysScrollableScrollPhysics(),
              gridDelegate: delegate,
              itemCount: widget.items.length + (loadingRow ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= widget.items.length) {
                  return const _LoadingTile();
                }
                return _focusableItem(index, listBuilder(context, widget.items[index]));
              },
            );
          },
        ),
      );
    } else {
      collection = NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          _onScroll(notification);
          return false;
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The same width and columns the delegate below computes, for
            // the D-pad's row math.
            _gridWidth = constraints.maxWidth;
            _columns = _columnsFor(constraints.maxWidth, browse);
            // A room card keeps a fixed information area under its cover, so
            // its tile's height comes from the column width: a ratio would
            // grow that block along with wide tiles. A caller's ratio keeps
            // its shape, with any declared information block growing for text.
            final padding = _gutter;
            final content = math.max(0, constraints.maxWidth - padding.horizontal).toDouble();
            final tileWidth = (content - widget.crossSpacing * (_columns - 1)) / _columns;
            final infoExtent = _responsiveTileExtent(context, widget.infoExtent ?? kRoomCardInfoExtent);
            final roomExtent = widget.aspectRatio == null && content > 0
                ? roomCardTileHeight(tileWidth) - kRoomCardInfoExtent + infoExtent
                : null;
            final ratioExtent = widget.aspectRatio != null && content > 0
                ? ratioCardTileHeight(
                    context,
                    tileWidth,
                    aspectRatio: widget.aspectRatio!,
                    infoExtent: widget.infoExtent,
                  )
                : null;
            final compactRow = widget.oneColumnWhenCompact && content > 0 && content < LiveWindow.compact;
            final itemExtent = compactRow && widget.compactMainAxisExtent != null
                ? _responsiveTileExtent(context, widget.compactMainAxisExtent!)
                : roomExtent ?? ratioExtent;
            _gridItemExtent = itemExtent;
            return GridView.builder(
              controller: _scroll,
              padding: _gutter,
              // With the gesture on, a short grid still scrolls far enough
              // to pull (the reference's always-scrollable feeds).
              physics: refresh == null ? null : const AlwaysScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: _extentFor(constraints.maxWidth, browse),
                mainAxisSpacing: widget.mainSpacing,
                crossAxisSpacing: widget.crossSpacing,
                mainAxisExtent: itemExtent,
                childAspectRatio: itemExtent == null ? tileAspect : 1,
              ),
              // The footer row rides the grid: one more tile while a page
              // loads.
              itemCount: widget.items.length + (loadingRow ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= widget.items.length) {
                  return const _LoadingTile();
                }
                return _focusableItem(index, widget.itemBuilder(context, widget.items[index]), zoom: true);
              },
            );
          },
        ),
      );
    }
    final content = refresh == null
        ? collection
        : CustomRefreshIndicator(onRefresh: refresh, builder: buildDsRefreshIndicator, child: collection);
    final error = widget.refreshError;
    // The blank line again: no failure, no bar — the same "nothing" the
    // pane reads, the walls' mapped failures wear.
    final hasRefreshError = error != null && error.trim().isNotEmpty;
    final retry = widget.onRetry ?? (refresh == null ? null : () => unawaited(refresh()));
    // One Stack for good: the error bar is a keyed layer over the collection,
    // never a wrapper swapped in and out around it. A wrapper would change
    // the widget at that slot, tear the grid's element down and let its
    // scroll controller re-attach a fresh position at the head — the feed
    // snapping back to the top the moment the viewer scrolled.
    return Stack(
      children: [
        Positioned.fill(key: const ValueKey('cardGridContent'), child: content),
        // A refresh that keeps the old cards also keeps a thin indeterminate
        // bar at the top of the pane: the page's head button and the pull
        // gesture both read as "working" without blanking the grid.
        if (widget.showRefreshProgress && widget.isLoading && widget.items.isNotEmpty)
          const Positioned(top: 0, left: 0, right: 0, child: RefreshProgressBar()),
        // The bar rides over the kept cards: a failed refresh or page load
        // never empties the grid, it explains itself on top of it.
        if (hasRefreshError && error != _dismissedRefreshError)
          Positioned(
            key: const ValueKey('cardGridRefreshError'),
            top: _gutter.top,
            left: _gutter.left,
            right: _gutter.right,
            child: _ContentErrorBanner(
              reason: error,
              onRetry: retry,
              onDismiss: () => setState(() => _dismissedRefreshError = error),
            ),
          ),
      ],
    );
  }
}

/// One card with its place in the feed's D-pad walk.
///
/// The wrapper itself is not a stop: the card's own control keeps the focus
/// ring and activation, and the wrapper only hears the arrow keys bubbling
/// from it. Registering its node lets the collection move focus by index,
/// including to rows the lazy list has not built yet.
final class _GridFocusItem extends StatefulWidget {
  const _GridFocusItem({
    required this.index,
    required this.register,
    required this.unregister,
    required this.onKey,
    required this.onFocusChanged,
    required this.child,
  });

  final int index;
  final void Function(int index, FocusNode node) register;
  final void Function(int index, FocusNode node) unregister;
  final KeyEventResult Function(int index, KeyEvent event) onKey;
  // The focus flag is part of a callback signature, where a named parameter
  // would make every call site noisier without naming anything.
  final void Function(int index, bool focused) onFocusChanged;
  final Widget child;

  @override
  State<_GridFocusItem> createState() => _GridFocusItemState();
}

final class _GridFocusItemState extends State<_GridFocusItem> {
  late final FocusNode _node = FocusNode(
    debugLabel: 'feed card ${widget.index}',
    canRequestFocus: false,
    skipTraversal: true,
  );

  @override
  void initState() {
    super.initState();
    _node.addListener(_onFocus);
    widget.register(widget.index, _node);
  }

  @override
  void didUpdateWidget(_GridFocusItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      oldWidget.unregister(oldWidget.index, _node);
      widget.register(widget.index, _node);
    }
  }

  @override
  void dispose() {
    widget.unregister(widget.index, _node);
    _node
      ..removeListener(_onFocus)
      ..dispose();
    super.dispose();
  }

  void _onFocus() => widget.onFocusChanged(widget.index, _node.hasFocus);

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _node,
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onKeyEvent: (_, event) {
      // The card itself walks by index; a control nested inside it (a
      // heart, a slider) keeps its own arrow behavior.
      final primary = FocusManager.instance.primaryFocus;
      final first = _node.traversalDescendants.firstOrNull;
      if (primary != first && primary != _node) return KeyEventResult.ignored;
      return widget.onKey(widget.index, event);
    },
    child: widget.child,
  );
}

/// The bar over a feed whose refresh or next page failed while the old cards
/// stay: the reason, a retry, and the red word that closes it until the next
/// failure.
final class _ContentErrorBanner extends StatelessWidget {
  const _ContentErrorBanner({required this.reason, required this.onRetry, required this.onDismiss});

  /// What the failed request said.
  final String reason;

  /// Retries the failed request; null when the grid has no recovery action.
  final VoidCallback? onRetry;

  /// Closes the bar.
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final actions = Wrap(
      alignment: WrapAlignment.end,
      spacing: DsSpace.s4,
      runSpacing: DsSpace.s4,
      children: [
        DsButton(variant: DsButtonVariant.secondary, size: DsSize.sm, onPressed: onRetry, child: Text(t.common.retry)),
        DsButton(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          onPressed: onDismiss,
          semanticLabel: t.common.close,
          style: DsButtonStyle(foreground: DsTheme.colorsOf(context).danger.text),
          child: Text(t.common.close),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            constraints.maxWidth < LiveWindow.table || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
        final alert = DsAlert(
          status: DsStatus.danger,
          // A failure appearing after the cards is news for a screen reader.
          announce: true,
          title: Text(t.common.loadFailed),
          description: Text(reason, maxLines: 2, overflow: TextOverflow.ellipsis),
          action: stacked
              ? null
              : ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.5),
                  child: actions,
                ),
        );
        if (!stacked) return alert;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            alert,
            Align(alignment: AlignmentDirectional.centerEnd, child: actions),
          ],
        );
      },
    );
  }
}

/// The next page's placeholder while it loads: one card-shaped shimmer in
/// the grid's own measure, so the feed never shows a lone spinner in an
/// empty cell.
final class _LoadingTile extends StatelessWidget {
  const _LoadingTile();

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    label: context.t.common.loading,
    child: const ExcludeSemantics(
      child: DsShimmer(
        child: DsSkeleton.block(width: double.infinity, height: double.infinity),
      ),
    ),
  );
}

/// How many placeholder cells fill [height] once its padding and the gaps
/// between cells are taken out. A minimum keeps a small window from asking
/// for fewer than the design's usual count; one extra row makes sure a
/// rounding difference never leaves the bottom strip empty on a full-screen
/// desktop window.
int _skeletonFillCount({
  required double height,
  required double paddingVertical,
  required int columns,
  required double tileExtent,
  required double spacing,
  required int minimum,
}) {
  if (!height.isFinite || height <= 0 || columns <= 0 || tileExtent <= 0) return minimum;
  final available = height - paddingVertical;
  if (available <= 0) return minimum;
  final rows = math.max(1, ((available + spacing) / (tileExtent + spacing)).ceil());
  return math.max(minimum, rows * columns + columns);
}

/// The first page's placeholder: the same grid shape — or the same row
/// shape, when the list layout fixed a row height — with no content.
final class _SkeletonGrid extends StatelessWidget {
  const _SkeletonGrid({
    required this.crossSpacing,
    required this.mainSpacing,
    required this.aspectRatio,
    required this.count,
    required this.padding,
    required this.browse,
    required this.layout,
    this.cardExtent,
    this.roomCard = false,
    this.infoExtent,
    this.mainAxisExtent,
    this.listMatchesGridWidth = false,
    this.listFullWidth = false,
    this.listExtent,
    this.oneColumnWhenCompact = false,
    this.compactMainAxisExtent,
  });

  final double? cardExtent;
  final double crossSpacing;
  final double mainSpacing;
  final double aspectRatio;

  /// Grid or list: the measure the real collection takes — and so the
  /// placeholder's, or the first items reflow the page — depends on it
  /// (the [_CardGridState._extentFor] / `_listDelegate` rules).
  final CardLayout layout;

  /// Whether these tiles are room cards: their height comes from the column
  /// width plus the fixed information block, as the real grid's does. False
  /// for a caller with its own ratio.
  final bool roomCard;

  /// The information block's height when these are room tiles; see
  /// [CardGrid.infoExtent].
  final double? infoExtent;

  /// The fixed height of a list row; null draws the card's own ratio.
  final double? mainAxisExtent;

  /// Whether the rows keep the grid's card width; when false a row is held
  /// to [kListCardMinWidth], as the live list delegate does.
  final bool listMatchesGridWidth;

  /// Whether the rows keep the content's whole width, as the live list
  /// delegate does for [CardGrid.listFullWidth].
  final bool listFullWidth;

  /// The rows' own explicit width; see [CardGrid.listExtent]. It wins over
  /// the card measure below only in the list layout, the delegate's own
  /// precedence.
  final double? listExtent;

  /// Whether a grid card keeps one full-width column on a compact page; see
  /// [CardGrid.oneColumnWhenCompact].
  final bool oneColumnWhenCompact;

  /// The fixed compact row height; see [CardGrid.compactMainAxisExtent].
  final double? compactMainAxisExtent;

  /// The viewer's browsing settings, the placeholder's measure's source.
  final BrowseSettings browse;
  final int count;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The same measure the live collection takes, per layout: the
        // placeholder must not reflow the page when the first rooms arrive.
        final resolved = padding.resolve(Directionality.of(context));
        final content = math.max(0, constraints.maxWidth - resolved.horizontal).toDouble();
        final isList = layout == CardLayout.list;
        // The grid's compact rule is the caller's own opt-in; the list's is
        // a `listMatchesGridWidth` row refusing to split into slivers.
        final compactRow = !isList && oneColumnWhenCompact && content > 0 && content < LiveWindow.compact;
        // The plain list's pinned columns do not depend on a row height: the
        // real delegate lays them out with or without a [mainAxisExtent], so
        // the placeholder branches the same way (the _listDelegate's rule).
        final wideRows = isList && !listFullWidth && !listMatchesGridWidth;
        final extent = isList && listExtent != null
            ? listExtent!
            : cardExtent ??
                  (compactRow
                      ? columnExtentForWidth(content, 1, crossSpacing)
                      : !isList
                      // The grid's measure for every other width: the viewer's
                      // settings, the browse feed's own answer (the _extentFor).
                      ? browseSettingsExtentForWidth(content, browse, crossSpacing: crossSpacing)
                      : listFullWidth
                      ? content
                      : wideRows
                      ? content <= 0
                            ? listCardExtentForWidth(content, spacing: crossSpacing)
                            : columnExtentForWidth(
                                content,
                                pinnedColumnsForWidth(
                                  content,
                                  spacing: crossSpacing,
                                  pinned: browse.gridColumns,
                                  base: listCardColumnsForWidth(content, spacing: crossSpacing),
                                  minWidth: kListCardMinWidth,
                                ),
                                crossSpacing,
                              )
                      : listMatchesGridWidth && content > 0 && content < LiveWindow.compact
                      ? columnExtentForWidth(content, 1, crossSpacing)
                      : browseSettingsExtentForWidth(content, browse, crossSpacing: crossSpacing));
        final columnCount = math.max(1, (content / (extent + crossSpacing)).ceil());
        final tileWidth = (content - crossSpacing * (columnCount - 1)) / columnCount;
        final scaledInfoExtent = _responsiveTileExtent(context, infoExtent ?? kRoomCardInfoExtent);
        final roomExtent = mainAxisExtent == null && roomCard && content > 0
            ? roomCardTileHeight(tileWidth) - kRoomCardInfoExtent + scaledInfoExtent
            : null;
        final ratioExtent = content > 0 && aspectRatio > 0
            ? ratioCardTileHeight(context, tileWidth, aspectRatio: aspectRatio, infoExtent: infoExtent)
            : null;
        final fixedExtent = compactRow && compactMainAxisExtent != null
            ? _responsiveTileExtent(context, compactMainAxisExtent!)
            : mainAxisExtent != null
            ? _responsiveTileExtent(context, mainAxisExtent!)
            : roomExtent ?? ratioExtent;
        final tileExtent = fixedExtent ?? (aspectRatio > 0 ? tileWidth / aspectRatio : 0.0);
        final itemCount = _skeletonFillCount(
          height: constraints.maxHeight,
          paddingVertical: resolved.vertical,
          columns: columnCount,
          tileExtent: tileExtent,
          spacing: mainSpacing,
          minimum: count,
        );
        return GridView.builder(
          padding: padding,
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: extent,
            mainAxisSpacing: mainSpacing,
            crossAxisSpacing: crossSpacing,
            mainAxisExtent: fixedExtent,
            childAspectRatio: fixedExtent == null ? aspectRatio : 1,
          ),
          itemCount: itemCount,
          // The shimmer's sweep over the plain block: one shared animation
          // across the whole placeholder grid, the loading idiom the kit
          // draws by.
          itemBuilder: (context, index) => const ExcludeSemantics(
            child: DsShimmer(
              child: DsSkeleton.block(width: double.infinity, height: double.infinity),
            ),
          ),
        );
      },
    );
  }
}

/// The error or empty pane the grid shows in its content's place.
final class _MessagePane extends StatelessWidget {
  const _MessagePane({required this.icon, required this.title, this.description, this.action});

  final DsIcon icon;
  final Text title;
  final Text? description;
  final DsButton? action;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(DsSpace.s24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: math.max(0, constraints.maxHeight - DsSpace.s48)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: DsEmptyState(
                icon: icon,
                title: title,
                description: description,
                actions: action == null ? const <Widget>[] : [action!],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The single-column sibling of [CardGrid]: full-width list cards that page
/// in exactly like the grid, so every feed pages the same way.
final class CardList<T> extends StatefulWidget {
  /// A list over [items].
  const CardList({
    required this.items,
    this.itemBuilder,
    this.isLoading = false,
    this.hasMore = false,
    this.onLoadMore,
    this.gap = DsSpace.s12,
    this.padding,
    this.skeletonCount = 8,
    this.skeletonBuilder,
    this.scrollController,
    this.onRefresh,
    super.key,
  });

  /// The items shown.
  final List<T> items;

  /// Builds one row card; null on a skeleton-only list.
  final Widget Function(BuildContext context, T item)? itemBuilder;

  /// Loads the list again when the viewer pulls it down; null offers no
  /// pull (the grid's own gesture, so every feed refreshes the same way).
  final Future<void> Function()? onRefresh;

  /// Whether a page is in flight: the footer shows a skeleton row, and the
  /// first page shows skeletons instead of the empty state.
  final bool isLoading;

  /// Whether another page may exist; [onLoadMore] fires near the end.
  final bool hasMore;

  /// Fetches the next page.
  final Future<void> Function()? onLoadMore;

  /// The rows' spacing.
  final double gap;

  /// The list's outer padding; null keeps the window's gutter — see [feedGutter].
  final EdgeInsetsGeometry? padding;

  /// The minimum number of skeleton rows the first load shows; the
  /// placeholder adds rows until the available viewport is covered.
  final int skeletonCount;

  /// Builds a skeleton row; the plain block when null.
  final WidgetBuilder? skeletonBuilder;

  /// The list's scroll controller, when the caller keeps one.
  final ScrollController? scrollController;

  @override
  State<CardList<T>> createState() => _CardListState<T>();
}

final class _CardListState<T> extends State<CardList<T>> {
  /// The next page's request is already out: the scroll fires per frame near
  /// the end, and the parent's `isLoading` lags one frame behind the ask.
  bool _asking = false;

  @override
  Widget build(BuildContext context) {
    final gutter = feedGutter(context, custom: widget.padding);
    if (widget.items.isEmpty && widget.isLoading) {
      final skeleton = widget.skeletonBuilder ?? (context) => const DsSkeleton(width: double.infinity, height: 64);
      return LayoutBuilder(
        builder: (context, constraints) {
          final resolved = gutter.resolve(Directionality.of(context));
          final itemCount = _skeletonFillCount(
            height: constraints.maxHeight,
            paddingVertical: resolved.vertical,
            columns: 1,
            tileExtent: 64,
            spacing: widget.gap,
            minimum: widget.skeletonCount,
          );
          // The grid's loading dialect: the sweep plus the loading
          // announcement, exactly as the skeleton wall above the grid and
          // the footer row below the list carry them.
          return Semantics(
            container: true,
            liveRegion: true,
            label: context.t.common.loading,
            child: ListView.builder(
              padding: gutter,
              itemCount: itemCount,
              itemBuilder: (context, index) => Padding(
                padding: EdgeInsets.only(bottom: widget.gap),
                child: DsShimmer(child: skeleton(context)),
              ),
            ),
          );
        },
      );
    }
    final loadingRow = widget.isLoading && widget.hasMore;
    final refresh = widget.onRefresh;
    final list = NotificationListener<ScrollNotification>(
      onNotification: _endReached,
      child: ListView.separated(
        controller: widget.scrollController,
        padding: gutter,
        // With the gesture on, a short list still scrolls far enough to
        // pull (the grid's rule).
        physics: refresh == null ? null : const AlwaysScrollableScrollPhysics(),
        itemCount: widget.items.length + (loadingRow ? 1 : 0),
        separatorBuilder: (context, index) => SizedBox(height: widget.gap),
        itemBuilder: (context, index) {
          if (index >= widget.items.length) {
            // The next row's placeholder: the same skeleton the first load
            // gets, so a pending page never reads as an empty row. The
            // announcement rides here too, as on the grid's loading tile.
            final skeleton =
                widget.skeletonBuilder ?? (context) => const DsSkeleton(width: double.infinity, height: 64);
            return Semantics(
              container: true,
              liveRegion: true,
              label: context.t.common.loading,
              child: DsShimmer(child: skeleton(context)),
            );
          }
          final builder = widget.itemBuilder;
          return builder == null ? const SizedBox.shrink() : builder(context, widget.items[index]);
        },
      ),
    );
    final content = refresh == null
        ? list
        : CustomRefreshIndicator(onRefresh: refresh, builder: buildDsRefreshIndicator, child: list);
    if (!widget.isLoading || widget.items.isEmpty) return content;
    return Stack(
      children: [
        Positioned.fill(child: content),
        const Positioned(top: 0, left: 0, right: 0, child: RefreshProgressBar()),
      ],
    );
  }

  /// Asks for the next page once the viewer nears the end.
  bool _endReached(ScrollNotification notification) {
    // The collection's own scroll only: a horizontal strip inside a row
    // bubbles through here too, and its metrics say nothing about this
    // list's head or end (the grid's rule in [_onScroll]).
    if (notification.depth != 0) return false;
    final onLoadMore = widget.onLoadMore;
    if (_asking || onLoadMore == null || !widget.hasMore || widget.isLoading) return false;
    if (notification.metrics.pixels < notification.metrics.maxScrollExtent - kCardFeedLoadMoreThreshold) {
      return false;
    }
    _asking = true;
    // Future.sync keeps the reset attached even when the callback throws
    // before returning a future — a throw left _asking set and this feed
    // would never page again.
    unawaited(
      Future.sync(onLoadMore).whenComplete(() {
        if (mounted) setState(() => _asking = false);
      }),
    );
    return false;
  }
}
