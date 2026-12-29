import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/widgets/feed_wall.dart';

/// The module's feed wall: the shared [AppFeedWall] answering a word that
/// filtered a fed wall to nothing with the station's own sentence.
final class VodFeedWall<T> extends AppFeedWall<T> {
  const VodFeedWall({
    required super.storageKey,
    required super.items,
    required super.isLoading,
    required super.hasMore,
    required super.onRetry,
    required super.itemBuilder,
    required super.emptyHint,
    super.owner,
    super.filterFields,
    super.layout,
    super.emptyTitle,
    super.error,
    super.scrollController,
    super.listItemBuilder,
    super.listMainAxisExtent,
    super.listExtent,
    // The module's rows read full width — the search-result row, not the
    // card-width row card the shared default gives.
    super.listFullWidth = true,
    super.aspectRatio,
    super.cardExtent,
    super.infoExtent,
    super.onLoadMore,
    super.onRefresh,
    super.pageSize,
    super.endless,
    super.emptyIcon,
    super.head,
    super.key,
  });

  @override
  String noResultsDescription(BuildContext context) => context.t.vod.noResultsDescription;
}

/// The feed tabs' page plumbing in one place — the scroll controllers per
/// slot, the head verb's reload-to-top, and the controllers' disposal. The
/// pages keep their own provider verbs; this only owns the scroll
/// bookkeeping every feed page repeated (the rankings/regions/pgc trio's
/// identical `_scrolls` + `_refreshToTop` blocks).
mixin VodFeedPage<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  final Map<Object, ScrollController> feedScrolls = {};

  /// The slot's scroll controller, created on first ask and disposed with
  /// the page.
  ScrollController feedScrollOf(Object key) => feedScrolls.putIfAbsent(key, ScrollController.new);

  /// The head verb's reload: a replaced first page is a new reading, so the
  /// scroll goes with it — a refused or failed ask moves nothing (the
  /// popular head verb's own wait-and-jump).
  Future<void> refreshFeedToTop(Object key, Future<bool> Function() refresh) async {
    final landed = await refresh();
    if (!landed || !mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final scroller = feedScrolls[key];
    if (scroller == null || !scroller.hasClients) return;
    scroller.jumpTo(0);
  }

  @override
  void dispose() {
    for (final controller in feedScrolls.values) {
      controller.dispose();
    }
    feedScrolls.clear();
    super.dispose();
  }
}
