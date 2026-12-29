import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/vod/browse/vod_controller.dart';
import 'package:pure_live/modules/vod/widgets/vod_feed_wall.dart';
import 'package:pure_live/modules/vod/widgets/vod_toolbar.dart' show VodFeedToolbar, kVodFeedTabsStyle;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show VodVideoCard, kVodCardInfoExtent, kVodCardListDesignHeight;
import 'package:pure_live/shared/shared.dart';

/// The boards the 排行榜 page offers, as the classic partition ids the
/// ranking endpoint takes — the ids the region feed refuses, and the other
/// way around (the regions page's own note). The values stand in the board
/// strip's order, and every name is the app's own word in the viewer's
/// language, not the platform's Chinese label pasted into a const table
/// (the region channel's naming rule).
enum VodRankingBoard {
  precious(-1),
  all(0),
  animation(1),
  game(4),
  guichu(119),
  music(3),
  dance(129),
  film(181),
  knowledge(36),
  life(160),
  fashion(155),
  entertainment(5),
  documentary(177),
  movie(23),
  tv(11);

  VodRankingBoard(this.id);

  /// The classic partition id the ranking endpoint takes; 0 is the
  /// site-wide board, -1 the 入站必刷 list (no board at all — the station's
  /// own fixed list, read through its own feed).
  final int id;

  /// The board's name in the viewer's language.
  String label(Translations t) => switch (this) {
    VodRankingBoard.precious => t.vod.preciousTitle,
    VodRankingBoard.all => t.vod.rankingAll,
    VodRankingBoard.animation => t.vod.rankingAnimation,
    VodRankingBoard.game => t.vod.rankingGame,
    VodRankingBoard.guichu => t.vod.rankingGuichu,
    VodRankingBoard.music => t.vod.rankingMusic,
    VodRankingBoard.dance => t.vod.rankingDance,
    VodRankingBoard.film => t.vod.rankingFilm,
    VodRankingBoard.knowledge => t.vod.rankingKnowledge,
    VodRankingBoard.life => t.vod.rankingLife,
    VodRankingBoard.fashion => t.vod.rankingFashion,
    VodRankingBoard.entertainment => t.vod.rankingEntertainment,
    VodRankingBoard.documentary => t.vod.rankingDocumentary,
    VodRankingBoard.movie => t.vod.rankingMovie,
    VodRankingBoard.tv => t.vod.rankingTv,
  };
}

/// The station's 排行榜 page: one board at a time — 全站 first, then the
/// partitions — each a fixed ranking list the station answers whole. The
/// cards wear their board positions, the home popular wall's badge habit
/// carried onto a page of its own.
final class VodRankingsPage extends ConsumerStatefulWidget {
  /// The rankings page, opening on [board].
  const VodRankingsPage({this.board = VodRankingBoard.all, super.key});

  /// The board the page opens on.
  final VodRankingBoard board;

  @override
  ConsumerState<VodRankingsPage> createState() => _VodRankingsPageState();
}

final class _VodRankingsPageState extends ConsumerState<VodRankingsPage> with VodFeedPage {
  late VodRankingBoard _board = widget.board;

  String get _key => _board == VodRankingBoard.precious
      ? vodFeedKey(VodFeedKind.precious)
      : vodFeedKey(VodFeedKind.ranking, id: _board.id);

  @override
  void initState() {
    super.initState();
    _ensureFeed(_key);
  }

  @override
  void didUpdateWidget(VodRankingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.board != widget.board) _select(widget.board);
  }

  void _ensureFeed(String key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(vodFeedProvider.notifier).open(key));
    });
  }

  void _select(VodRankingBoard board) {
    if (board == _board) return;
    // A word typed for one board does not quietly filter the next — the
    // feed tabs' own habit when the selection changes (the regions page's
    // own drop-waits-for-the-frame rule).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(inlineFilterProvider(NavigationItem.vodRankings).notifier).clear();
    });
    setState(() => _board = board);
    _ensureFeed(_key);
  }

  void _openVideo(VodVideo video) {
    final bvid = video.bvid ?? video.id;
    if (bvid.isEmpty) return;
    unawaited(context.push('/vod/$bvid'));
  }

  Future<void> _refreshToTop() => refreshFeedToTop(_key, () => ref.read(vodFeedProvider.notifier).refresh(_key));

  @override
  Widget build(BuildContext context) {
    ref.listen(vodClientProvider, (_, _) => _ensureFeed(_key));
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          child: VodFeedToolbar(
            owner: NavigationItem.vodRankings,
            tabs: DsTabs<VodRankingBoard>(
              semanticLabel: t.vod.rankings,
              value: _board,
              onChanged: _select,
              style: kVodFeedTabsStyle,
              tabs: [for (final board in VodRankingBoard.values) DsTab(value: board, label: Text(board.label(t)))],
            ),
            onRefresh: _refreshToTop,
          ),
        ),
        Expanded(
          child: _BoardView(
            feedKey: _key,
            scrollController: feedScrollOf(_key),
            onOpen: _openVideo,
            emptyHint: t.vod.rankingEmptyDescription,
          ),
        ),
      ],
    );
  }
}

/// One board's cached list as the shared card wall, its positions worn on
/// the cards — the home popular wall's badge map, applied to a whole page.
final class _BoardView extends ConsumerWidget {
  const _BoardView({
    required this.feedKey,
    required this.scrollController,
    required this.onOpen,
    required this.emptyHint,
  });

  final String feedKey;
  final ScrollController scrollController;
  final ValueChanged<VodVideo> onOpen;
  final String emptyHint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(vodFeedProvider.select((feeds) => feeds[feedKey]));
    // The first frame runs before `open`'s post-frame write lands: loading
    // here skeletons the wall instead of flashing the empty state (the
    // regions feed's own first-frame rule).
    final state = feed ?? vodFeedInitial(loading: true);
    final controller = ref.read(vodFeedProvider.notifier);
    // A board is one fixed list — every position on it is the station's own
    // ranking, so the badges need no kind gate (the home wall's `ranked`
    // check collapses into always-true here). 入站必刷 is a fixed list too,
    // but its order is the station's shelf, not a ranking: no numbers.
    final ranked = feedKey != vodFeedKey(VodFeedKind.precious);
    final ranks = <String, int>{
      if (ranked)
        for (var index = 0; index < state.videos.length; index++)
          state.videos[index].bvid ?? state.videos[index].id: index + 1,
    };
    return VodFeedWall<VodVideo>(
      owner: NavigationItem.vodRankings,
      storageKey: 'vod-rankings-$feedKey',
      scrollController: scrollController,
      items: state.videos,
      isLoading: state.loading,
      hasMore: state.hasMore,
      error: state.error,
      onLoadMore: () => controller.loadMore(feedKey),
      onRetry: () => controller.retry(feedKey),
      onRefresh: () => controller.refresh(feedKey),
      filterFields: (video) => [video.title, ?video.uploader],
      infoExtent: kVodCardInfoExtent,
      listMainAxisExtent: kVodCardListDesignHeight,
      itemBuilder: (context, video) =>
          VodVideoCard(video: video, onOpen: () => onOpen(video), preview: true, rank: ranks[video.bvid ?? video.id]),
      listItemBuilder: (context, video) =>
          VodVideoCard(video: video, onOpen: () => onOpen(video), listRow: true, rank: ranks[video.bvid ?? video.id]),
      emptyIcon: ranked ? DsIcons.trophy : DsIcons.sparkles,
      emptyHint: emptyHint,
    );
  }
}
