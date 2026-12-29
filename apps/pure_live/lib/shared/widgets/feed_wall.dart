import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

/// The feed wall's own loading face, for a page whose wall has not been
/// built yet — an account ask, a local read, a shelf the page waits on.
/// It is the wall's own empty paged card grid, so the placeholder follows
/// the viewer's layout choice and the wall's exact geometry: a grid
/// layout's loading is card tiles, a list layout's is rows — the waiting
/// face never reflows into the content it becomes (the space skeleton's
/// rule, drawn once here so every page reads the same measure).
final class FeedWallSkeleton extends ConsumerWidget {
  /// A loading wall with [layout] forced; null follows the viewer's choice.
  const FeedWallSkeleton({this.layout, this.listMainAxisExtent, this.infoExtent = 80, super.key});

  /// The layout the skeleton holds, when the caller knows it; null reads
  /// the viewer's own. A caller whose wall is cards whatever the setting
  /// passes [CardLayout.grid] — the skeleton then shows tiles for a wall
  /// that never turns into rows.
  final CardLayout? layout;

  /// The list row's fixed height, the wall's own; null lets the grid's
  /// list form take its own.
  final double? listMainAxisExtent;

  /// The card's information block height, the wall's own; the video card's
  /// 80 by default, and the one measure most of the app's cover cards
  /// share. Zero draws bare cover tiles.
  final double infoExtent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final browse = ref.watch(browseSettingsProvider);
    return PagedCardGrid<Object>(
      items: const <Object>[],
      itemBuilder: (context, item) => const SizedBox.shrink(),
      isLoading: true,
      hasMore: false,
      layout: layout ?? ref.watch(browseLayoutProvider),
      listMatchesGridWidth: true,
      listMainAxisExtent: listMainAxisExtent,
      infoExtent: infoExtent > 0 ? infoExtent : null,
      aspectRatio: 16 / 9,
      crossSpacing: browse.crossSpacing,
      mainSpacing: browse.mainSpacing,
    );
  }
}

/// The feed walls' shared shell — the one `PagedCardGrid` block every wall
/// used to repeat: the viewer's browse settings (layout, spacing), the
/// toolbar's inline word (bar + the `noResults` swap + the
/// slice filter), the typed failure's viewer line, and the empty split (a
/// word over a fed wall says "no results", an unfed wall says its own
/// hint). The wall stays source-blind: the page's own feed watcher hands
/// the accumulated [items] in, so a feed update rebuilds only that watcher,
/// not the page around it.
class AppFeedWall<T> extends ConsumerWidget {
  /// A card wall over one feed's items, filtered by [owner]'s word.
  const AppFeedWall({
    required this.storageKey,
    required this.items,
    required this.isLoading,
    required this.hasMore,
    required this.onRetry,
    required this.itemBuilder,
    required this.emptyHint,
    this.owner,
    this.filterFields,
    this.layout,
    this.emptyTitle,
    this.error,
    this.scrollController,
    this.listItemBuilder,
    this.listMainAxisExtent,
    this.listExtent,
    this.aspectRatio,
    this.cardExtent,
    this.infoExtent,
    this.listFullWidth = false,
    this.onLoadMore,
    this.onRefresh,
    this.pageSize = 30,
    this.endless = false,
    this.emptyIcon = DsIcons.tv,
    this.head,
    super.key,
  });

  /// The navigation row the wall's word filters — the shell head reads it
  /// to place the field. Null on a wall that carries no toolbar word (the
  /// search results' own condition dropdowns): no bar, no slice filter.
  final NavigationItem? owner;

  /// The layout the wall keeps, when it must not follow the viewer's
  /// browse setting (the user results' rows).
  final CardLayout? layout;

  /// The unfed wall's title word, when it is not the module's plain empty
  /// one (the personal shelves' own sentences). A word filtering a fed
  /// wall answers with the plain empty word instead.
  final String? emptyTitle;

  /// The slot identity in the page's `PageStorageKey`: the wall appends the
  /// toolbar's word, so a deep offset under one word is not a position
  /// under the next (the search results' slot rule).
  final String storageKey;

  /// Every block the source has answered so far, in order.
  final List<T> items;

  /// Whether a source page is in flight.
  final bool isLoading;

  /// Whether the source may still have more.
  final bool hasMore;

  /// Fetches the source's next block; required only while [hasMore] can be
  /// true — a list whole in hand passes none and the pager counts its
  /// local pages (the device shelves' shape).
  final Future<void> Function()? onLoadMore;

  /// Re-asks the source after a failure.
  final VoidCallback onRetry;

  /// The pull gesture's ask; null leaves the wall without one (a shelf the
  /// head verb re-asks on its own).
  final Future<void> Function()? onRefresh;

  /// The failure the source answered with, if any.
  final Object? error;

  /// The slot's kept scroll controller.
  final ScrollController? scrollController;

  /// Builds one grid card.
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// Builds one list row; the wall carries [listMainAxisExtent] and the
  /// walls' `listMatchesGridWidth` rule (switching layouts never resizes
  /// the tiles).
  final Widget Function(BuildContext context, T item)? listItemBuilder;

  /// The fixed height of a list row.
  final double? listMainAxisExtent;

  /// The rows' own explicit width, when a row must not take the grid's
  /// narrow tile (the poster shelf's rule).
  final double? listExtent;

  /// The cards' own shape, when a wall keeps a poster shelf.
  final double? aspectRatio;

  /// The grid tile's explicit width measure, when the wall's tiles have
  /// their own shelf width (the poster wall's measure).
  final double? cardExtent;

  /// The row layout's fixed info height.
  final double? infoExtent;

  /// Whether the list layout reads as one full-width column of rows — the
  /// search-result reading, the rows keeping their fixed height and the
  /// window's width to breathe across.
  final bool listFullWidth;

  /// How many items one display page holds; a platform cursor that
  /// answers in blocks of twenty asks for its own.
  final int pageSize;

  /// Whether the feed scrolls and appends at every width instead of
  /// turning pages on a wide window.
  final bool endless;

  /// The empty wall's icon.
  final DsIconData emptyIcon;

  /// The empty wall's own sentence, under the module's plain empty word.
  final String emptyHint;

  /// The band the wall wears above its filter bar — the recommend tab's
  /// continue-watching rail. Null reads as no band.
  final Widget? head;

  /// The words an inline filter keeps an item by; required whenever
  /// [owner] names a row.
  final List<String> Function(T item)? filterFields;

  /// A fed wall a word filtered to nothing: its description, under the
  /// plain empty word. A wall answers with its own sentence where its
  /// module keeps one.
  String noResultsDescription(BuildContext context) => context.t.common.empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final browse = ref.watch(browseSettingsProvider);
    final wallOwner = owner;
    final filter = wallOwner == null ? null : ref.watch(inlineFilterProvider(wallOwner));
    final grid = PagedCardGrid<T>(
      // The key both recreates the pager per slot and lets the kept scroll
      // controller restore: keepScrollOffset writes through a
      // PageStorageKey only (the areas page's own rule).
      key: PageStorageKey('$storageKey-${filter ?? ''}'),
      scrollController: scrollController,
      items: items,
      layout: layout ?? ref.watch(browseLayoutProvider),
      listMatchesGridWidth: true,
      listItemBuilder: listItemBuilder,
      listMainAxisExtent: listMainAxisExtent,
      listExtent: listExtent,
      listFullWidth: listFullWidth,
      aspectRatio: aspectRatio,
      cardExtent: cardExtent,
      infoExtent: infoExtent,
      crossSpacing: browse.crossSpacing,
      mainSpacing: browse.mainSpacing,
      endless: endless,
      isLoading: isLoading,
      hasMore: hasMore,
      onLoadMore: onLoadMore,
      pageSize: pageSize,
      itemFilter: wallOwner == null ? null : (item) => inlineFilterKeeps(filter, filterFields!(item)),
      // The failure's viewer line: a typed transport failure reads as the
      // network's sentence, not the diagnostic its toString wears.
      error: error == null ? null : vodFailureText(error),
      onRetry: onRetry,
      onRefresh: onRefresh,
      refreshError: error == null ? null : vodFailureText(error),
      emptyIcon: emptyIcon,
      emptyTitle: filter != null && items.isNotEmpty ? t.common.empty : emptyTitle ?? t.common.empty,
      emptyDescription: filter != null && items.isNotEmpty ? noResultsDescription(context) : emptyHint,
      itemBuilder: itemBuilder,
    );
    return Column(
      children: [
        ?head,
        if (filter != null)
          InlineFilterBar(word: filter, onClear: () => ref.read(inlineFilterProvider(wallOwner!).notifier).clear()),
        Expanded(child: grid),
      ],
    );
  }
}
