import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show VodVideo;
import 'package:pure_live/app/app.dart' show browseSettingsProvider;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/search/bilimusic_search.dart';
import 'package:pure_live/modules/bilimusic/views/bili_song_menu_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_video_actions.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:pure_live/shared/shared.dart' show CardLayout, browseSettingsExtentForWidth, cachedImage;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;
import 'package:pure_live/shared/widgets/feed_wall.dart' show FeedWallSkeleton;
import 'package:pure_live/shared/widgets/search_condition_menu.dart' show SearchConditionMenu;
import 'package:pure_live/shared/widgets/search_history_wall.dart' show SearchHistoryWall;
import 'package:pure_live/shared/widgets/skeletons.dart' show SkeletonRows;

/// B站音乐发现 + 搜索合一视图：
/// - 顶部恒只有 **一个** 搜索输入框（发现落地与搜索结果共用同一输入行，不叠框）；
/// - `biliMusicSearchHandoffProvider` 由本视图一次性 `take()` 消费：`initState`
///   postFrame 消费一次 + `listenManual` 监听后续 handoff，`dispose` 关闭订阅；
/// - 分页严格对齐源接口固定 20 条/页与真实 `total`（`ceil(total / 20)` 页，
///   文案「第 x/y 页 · 共 total 条」），不再按 30 切漏 20–29 条或画空页；
/// - 落地页去掉通用宣传 banner，换成「继续聆听」实体卡 + 标签/热搜胶囊 + 音乐区推荐。
final class BiliMusicDiscoverView extends ConsumerStatefulWidget {
  const BiliMusicDiscoverView({super.key});

  @override
  ConsumerState<BiliMusicDiscoverView> createState() => _BiliMusicDiscoverViewState();
}

final class _BiliMusicDiscoverViewState extends ConsumerState<BiliMusicDiscoverView> {
  final TextEditingController _query = TextEditingController();
  final ScrollController _landingScroll = ScrollController();
  final ScrollController _resultsScroll = ScrollController();
  ProviderSubscription<String?>? _handoffSub;

  int _asked = 1;

  int _feedPage = 1;
  List<VodVideo> _picks = const [];
  bool _picksLoading = false;
  String? _picksError;
  int _picksGen = 0;

  @override
  void initState() {
    super.initState();
    _handoffSub = ref.listenManual<String?>(biliMusicSearchHandoffProvider, (_, _) => _takeHandoff());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _takeHandoff();
      if (_picks.isEmpty && ref.read(biliMusicSearchProvider).query.isEmpty) {
        unawaited(_loadPicks(page: _feedPage));
      }
    });
  }

  @override
  void dispose() {
    _handoffSub?.close();
    _query.dispose();
    _landingScroll.dispose();
    _resultsScroll.dispose();
    super.dispose();
  }

  void _takeHandoff() {
    final word = ref.read(biliMusicSearchHandoffProvider.notifier).take();
    if (word == null || word.trim().isEmpty) return;
    _runSearch(word);
  }

  void _runSearch(String word) {
    final clean = word.trim();
    if (clean.isEmpty) return;
    setState(() {
      _query.text = clean;
      _asked = 1;
    });
    unawaited(ref.read(biliMusicSearchProvider.notifier).search(clean));
  }

  void _resetSearch() {
    ref.read(biliMusicSearchProvider.notifier).reset();
    _query.clear();
    setState(() => _asked = 1);
    if (_picks.isEmpty) unawaited(_loadPicks(page: _feedPage));
  }

  Future<void> _loadPicks({required int page}) async {
    final gen = ++_picksGen;
    setState(() {
      _picksLoading = true;
      _picksError = null;
    });
    try {
      final result = await ref
          .read(vodClientProvider)
          .regionFeed(tid: kBiliMusicRegionTid, page: page, requestCount: 12);
      if (!mounted || gen != _picksGen) return;
      setState(() {
        _feedPage = page;
        _picks = result.videos;
        _picksLoading = false;
      });
    } on Object catch (error) {
      if (!mounted || gen != _picksGen) return;
      setState(() {
        _picksError = vodFailureText(error);
        _picksLoading = false;
      });
    }
  }

  Future<void> _clearHistory() async {
    final t = context.t;
    final ok = await showAppConfirm(
      context: context,
      title: t.common.clearSearchHistoryTitle,
      description: t.common.clearSearchHistoryBody,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await ref.read(biliMusicSearchHistoryProvider.notifier).clear();
  }

  void _askForNextSearchPage(BiliMusicSearchState state, int hitIndex) {
    if (!state.hasMore || state.loading || state.error != null || hitIndex < state.hits.length - 4) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final now = ref.read(biliMusicSearchProvider);
      if (!now.hasMore || now.loading || now.error != null) return;
      unawaited(ref.read(biliMusicSearchProvider.notifier).loadMore());
    });
  }

  /// Moves to display page [next] of size 20. Because display pages equal
  /// source pages, each step only fetches source page [next] once — indices
  /// 0..19 are page 1, 20..39 page 2 and so on, with zero skipped rows.
  Future<void> _goToPage(BiliMusicSearchState state, int next) async {
    if (next < 1 || next == _asked) return;
    final totalPages = _pageCountOf(state);
    if (next > totalPages) return;
    final controller = ref.read(biliMusicSearchProvider.notifier);
    var guard = 0;
    while (mounted && ref.read(biliMusicSearchProvider).page < next && guard < 50) {
      final before = ref.read(biliMusicSearchProvider);
      if (!before.hasMore) break;
      await controller.loadMore();
      if (!mounted) return;
      final after = ref.read(biliMusicSearchProvider);
      if (after.hits.length <= before.hits.length) break;
      guard++;
    }
    if (!mounted) return;
    final now = ref.read(biliMusicSearchProvider);
    final maxLoadedPage = now.hits.isEmpty ? 1 : (now.hits.length / kBiliSearchSourcePageSize).ceil();
    final target = next > maxLoadedPage ? maxLoadedPage : next;
    setState(() => _asked = target);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _resultsScroll.hasClients) _resultsScroll.jumpTo(0);
    });
  }

  int _pageCountOf(BiliMusicSearchState state) {
    if (state.total > 0) return (state.total / kBiliSearchSourcePageSize).ceil();
    final loaded = (state.hits.length / kBiliSearchSourcePageSize).ceil();
    return loaded + (state.hasMore ? 1 : 0);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    final search = ref.watch(biliMusicSearchProvider);
    final searching = search.query.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          child: Row(
            children: [
              if (searching) ...[
                SizedBox(
                  width: 40,
                  child: Center(
                    child: DsButton.icon(
                      variant: DsButtonVariant.ghost,
                      size: DsSize.sm,
                      semanticLabel: t.bilimusic.backToDiscover,
                      icon: const DsIcon(DsIcons.arrowLeft, size: 16),
                      onPressed: _resetSearch,
                    ),
                  ),
                ),
                const SizedBox(width: DsSpace.s4),
              ],
              Expanded(
                child: tv
                    ? TvInputField(
                        controller: _query,
                        placeholder: t.bilimusic.searchVideoHint,
                        semanticLabel: t.bilimusic.searchVideoHint,
                        onSubmitted: _runSearch,
                      )
                    : DsSearchField(
                        controller: _query,
                        placeholder: t.bilimusic.searchVideoHint,
                        semanticLabel: t.bilimusic.searchVideoHint,
                        onChanged: (value) {
                          if (value.isEmpty && searching) _resetSearch();
                        },
                        onSubmitted: _runSearch,
                      ),
              ),
              const SizedBox(width: DsSpace.s8),
              DsButton(
                variant: DsButtonVariant.primary,
                size: DsSize.sm,
                semanticLabel: t.navigation.search,
                leading: const DsIcon(DsIcons.search, size: 14),
                onPressed: search.loading ? null : () => _runSearch(_query.text),
                child: Text(t.navigation.search, maxLines: 1),
              ),
            ],
          ),
        ),
        Expanded(child: searching ? _buildSearchBody(t, inset, search) : _buildDiscoverBody(t, inset)),
      ],
    );
  }

  Widget _buildDiscoverBody(Translations t, double inset) {
    final history = ref.watch(biliMusicSearchHistoryProvider);
    final hotWords = ref.watch(biliMusicHotWordsProvider).value ?? const [];
    final recent = ref.watch(biliMusicLibraryProvider.select((l) => l.records.isEmpty ? null : l.records.first));
    final playingBvid = ref.watch(biliMusicPlaybackProvider.select((s) => s.song?.bvid));
    final downloads = ref.watch(biliMusicDownloadsProvider);
    final tags = [
      t.bilimusic.tagPop,
      t.bilimusic.tagAcg,
      t.bilimusic.tagInstrumental,
      t.bilimusic.tagCover,
      t.bilimusic.tagLofi,
      t.bilimusic.tagLive,
    ];

    return ListView(
      key: const PageStorageKey('bili-discover'),
      controller: _landingScroll,
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      children: [
        if (recent != null) ...[_ContinueListeningCard(record: recent), const SizedBox(height: DsSpace.s16)],
        Wrap(
          spacing: DsSpace.s6,
          runSpacing: DsSpace.s6,
          children: [
            for (final tag in tags)
              DsChip(label: Text(tag, maxLines: 1), selected: false, onChanged: (_) => _runSearch(tag)),
          ],
        ),
        if (hotWords.isNotEmpty) ...[
          const SizedBox(height: DsSpace.s12),
          Text(
            t.music.searchHot,
            style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
          ),
          const SizedBox(height: DsSpace.s6),
          Wrap(
            spacing: DsSpace.s6,
            runSpacing: DsSpace.s6,
            children: [
              for (final word in hotWords.take(8))
                DsChip(
                  label: Text(
                    word.showName.trim().isEmpty ? word.keyword : word.showName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  selected: false,
                  onChanged: (_) => _runSearch(word.keyword),
                ),
            ],
          ),
        ],
        if (history.isNotEmpty) ...[
          const SizedBox(height: DsSpace.s16),
          SearchHistoryWall(
            title: t.bilimusic.searchHistory,
            clearLabel: t.bilimusic.searchHistoryClear,
            removeLabel: (word) => t.bilimusic.searchHistoryRemove(word: word),
            words: history,
            onPick: _runSearch,
            onRemove: (word) => unawaited(ref.read(biliMusicSearchHistoryProvider.notifier).remove(word)),
            onClear: () => unawaited(_clearHistory()),
          ),
        ],
        const SizedBox(height: DsSpace.s40),
        LayoutBuilder(
          builder: (context, box) {
            final roomy = box.maxWidth >= 640;
            return Row(
              children: [
                Expanded(
                  child: Text(
                    t.bilimusic.discoverRecommended,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsTheme.of(context).typography.title.copyWith(fontSize: 16),
                  ),
                ),
                if (_picks.isNotEmpty) ...[
                  if (roomy)
                    DsButton(
                      variant: DsButtonVariant.primary,
                      size: DsSize.sm,
                      leading: const DsIcon(DsIcons.play, size: 14),
                      onPressed: () => unawaited(biliPlayAllVideos(context, ref, _picks)),
                      child: Text(t.bilimusic.playAll, maxLines: 1),
                    )
                  else
                    _iconOnly(
                      DsIcons.play,
                      t.bilimusic.playAll,
                      () => unawaited(biliPlayAllVideos(context, ref, _picks)),
                    ),
                ],
                const SizedBox(width: DsSpace.s4),
                if (roomy)
                  DsButton(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    leading: _picksLoading
                        ? const SizedBox(width: 14, height: 14, child: DsSpinner())
                        : const DsIcon(DsIcons.refresh, size: 14),
                    onPressed: _picksLoading
                        ? null
                        : () => unawaited(_loadPicks(page: _feedPage >= 10 ? 1 : _feedPage + 1)),
                    child: Text(t.bilimusic.discoverRefresh, maxLines: 1),
                  )
                else
                  _iconOnly(
                    DsIcons.refresh,
                    t.bilimusic.discoverRefresh,
                    _picksLoading ? null : () => unawaited(_loadPicks(page: _feedPage >= 10 ? 1 : _feedPage + 1)),
                  ),
              ],
            );
          },
        ),
        if (_picksError != null && _picks.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: DsSpace.s4),
            child: Text(
              _picksError!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).danger.text),
            ),
          ),
        const SizedBox(height: DsSpace.s12),
        if (_picksLoading && _picks.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: DsSpace.s32, horizontal: DsSpace.s12),
            child: FeedWallSkeleton(layout: CardLayout.grid),
          )
        else if (_picksError != null && _picks.isEmpty)
          DsEmptyState(
            icon: const DsIcon(DsIcons.music),
            title: Text(t.bilimusic.loadFailed),
            description: Text(_picksError!),
            actions: [
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(_loadPicks(page: _feedPage)),
                child: Text(t.common.retry),
              ),
            ],
          )
        else if (_picks.isEmpty)
          DsEmptyState(
            icon: const DsIcon(DsIcons.music),
            title: Text(t.bilimusic.biliRemoteEmpty),
            actions: [
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: _picksLoading ? null : () => unawaited(_loadPicks(page: _feedPage)),
                child: Text(t.common.retry),
              ),
            ],
          )
        else
          _buildPicksWall(t, _picks, playingBvid, downloads),
      ],
    );
  }

  Widget _iconOnly(DsIconData icon, String label, VoidCallback? onPressed) => SizedBox(
    width: 40,
    height: 40,
    child: Center(
      child: DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: label,
        onPressed: onPressed,
        icon: DsIcon(icon, size: 16),
      ),
    ),
  );

  Widget _buildPicksWall(Translations t, List<VodVideo> videos, String? playingBvid, List<BiliDownloadTask> downloads) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final browse = ref.watch(browseSettingsProvider);
        final content = constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
        final extent = browseSettingsExtentForWidth(content, browse, crossSpacing: browse.crossSpacing);
        final columns = (content / (extent + browse.crossSpacing)).ceil().clamp(1, 8);
        final tileWidth = (content - browse.crossSpacing * (columns - 1)) / columns;
        return Wrap(
          spacing: browse.crossSpacing,
          runSpacing: browse.mainSpacing,
          children: [
            for (final video in videos)
              SizedBox(
                width: tileWidth,
                child: biliVideoCard(
                  context,
                  ref,
                  t,
                  video,
                  playing: playingBvid == (video.bvid ?? video.id),
                  offline: biliVideoOffline(downloads, video),
                  contextList: videos,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _orderMenu(BiliMusicSearchState search) {
    final t = context.t;
    return SearchConditionMenu<String>(
      semanticLabel: t.bilimusic.searchFilterTitle,
      options: [
        ('totalrank', t.bilimusic.orderDefault),
        ('click', t.bilimusic.orderHot),
        ('pubdate', t.bilimusic.orderNew),
        ('dm', t.bilimusic.orderDm),
        ('stow', t.bilimusic.orderFav),
      ],
      value: search.order,
      filtered: search.order != 'totalrank',
      onSelected: (order) => unawaited(ref.read(biliMusicSearchProvider.notifier).setOrder(order)),
    );
  }

  Widget _durationMenu(BiliMusicSearchState search) {
    final t = context.t;
    return SearchConditionMenu<int>(
      semanticLabel: t.bilimusic.searchFilterTitle,
      options: [
        (0, t.bilimusic.durAll),
        (1, t.bilimusic.durShort),
        (2, t.bilimusic.durMid),
        (3, t.bilimusic.durLong),
        (4, t.bilimusic.durExtra),
      ],
      value: search.duration,
      filtered: search.duration != 0,
      onSelected: (duration) => unawaited(ref.read(biliMusicSearchProvider.notifier).setDuration(duration)),
    );
  }

  Widget _partitionMenu(BiliMusicSearchState search) {
    final t = context.t;
    return SearchConditionMenu<int>(
      semanticLabel: t.bilimusic.searchFilterTitle,
      options: [(0, t.bilimusic.searchPartitionAll), (kBiliMusicRegionTid, t.bilimusic.searchPartitionMusic)],
      value: search.partition,
      filtered: search.partition != 0,
      onSelected: (partition) => unawaited(ref.read(biliMusicSearchProvider.notifier).setPartition(partition)),
    );
  }

  Widget _buildSearchBody(Translations t, double inset, BiliMusicSearchState search) {
    final colors = DsTheme.colorsOf(context);

    return LayoutBuilder(
      builder: (context, box) {
        final pageW = box.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s8,
                children: [
                  if (search.hits.isNotEmpty || search.total > 0)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.bilimusic.searchResultCount(keyword: search.query, count: search.total),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DsTheme.of(context).typography.caption.copyWith(color: colors.textMuted),
                          ),
                        ),
                        if (search.hits.isNotEmpty)
                          DsButton(
                            variant: DsButtonVariant.primary,
                            size: DsSize.sm,
                            leading: const DsIcon(DsIcons.play, size: 14),
                            onPressed: () => unawaited(biliPlayAllVideos(context, ref, search.hits)),
                            child: Text(t.bilimusic.playAll, maxLines: 1),
                          ),
                      ],
                    ),
                  Wrap(
                    spacing: DsSpace.s6,
                    runSpacing: DsSpace.s6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [_orderMenu(search), _durationMenu(search), _partitionMenu(search)],
                  ),
                ],
              ),
            ),
            Expanded(
              child: search.loading && search.hits.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: DsSpace.s32, horizontal: DsSpace.s12),
                      child: SkeletonRows(rows: 6),
                    )
                  : search.error != null && search.hits.isEmpty
                  ? Center(
                      child: DsEmptyState(
                        icon: const DsIcon(DsIcons.search),
                        title: Text(t.bilimusic.searchFailed),
                        description: Text(search.error!),
                        actions: [
                          DsButton(
                            variant: DsButtonVariant.secondary,
                            size: DsSize.sm,
                            onPressed: () => unawaited(ref.read(biliMusicSearchProvider.notifier).search(search.query)),
                            child: Text(t.common.retry),
                          ),
                        ],
                      ),
                    )
                  : search.hits.isEmpty
                  ? Center(
                      child: DsEmptyState(
                        icon: const DsIcon(DsIcons.music),
                        title: Text(t.bilimusic.searchEmpty),
                        description: Text(t.bilimusic.searchEmptyDescription),
                      ),
                    )
                  : pageW >= 768
                  ? _pagedResults(t, inset, search)
                  : _appendedResults(t, inset, search),
            ),
          ],
        );
      },
    );
  }

  Widget _pagedResults(Translations t, double inset, BiliMusicSearchState search) {
    final library = ref.watch(biliMusicLibraryProvider);
    final downloads = ref.watch(biliMusicDownloadsProvider);
    final playingBvid = ref.watch(biliMusicPlaybackProvider.select((s) => s.song?.bvid));
    final pageCount = _pageCountOf(search);
    final maxLoadedPage = search.hits.isEmpty ? 1 : (search.hits.length / kBiliSearchSourcePageSize).ceil();
    final effectiveMax = pageCount < maxLoadedPage ? pageCount : maxLoadedPage;
    final shownPage = _asked.clamp(1, effectiveMax < 1 ? 1 : effectiveMax);
    final start = (shownPage - 1) * kBiliSearchSourcePageSize;
    final end = (start + kBiliSearchSourcePageSize) < search.hits.length
        ? start + kBiliSearchSourcePageSize
        : search.hits.length;
    final slice = start < end ? search.hits.sublist(start, end) : const <VodVideo>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView.builder(
            controller: _resultsScroll,
            key: PageStorageKey('bili-search-${search.query}-${search.order}-${search.duration}-${search.partition}'),
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s16),
            itemCount: slice.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) return const BiliSongTableHeader();
              return biliVideoRow(
                context,
                ref,
                t,
                slice[i - 1],
                index: start + i,
                playingBvid: playingBvid,
                library: library,
                offline: biliVideoOffline(downloads, slice[i - 1]),
                contextList: slice,
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s6, inset, DsSpace.s12 + MediaQuery.paddingOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              if (pageCount > 1)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (search.loading) ...[
                      const SizedBox(width: 14, height: 14, child: DsSpinner()),
                      const SizedBox(width: DsSpace.s8),
                    ],
                    Flexible(
                      child: DsPagination(
                        page: shownPage,
                        pageCount: pageCount < 1 ? 1 : pageCount,
                        onChanged: (next) => unawaited(_goToPage(search, next)),
                      ),
                    ),
                  ],
                ),
              Text(
                t.bilimusic.searchPageSummary(
                  page: shownPage,
                  pages: pageCount < 1 ? 1 : pageCount,
                  total: search.total > 0 ? search.total : search.hits.length,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
              ),
              if (!search.loading && search.error != null)
                Text(
                  search.error!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).danger.text),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _appendedResults(Translations t, double inset, BiliMusicSearchState search) {
    final library = ref.watch(biliMusicLibraryProvider);
    final downloads = ref.watch(biliMusicDownloadsProvider);
    final playingBvid = ref.watch(biliMusicPlaybackProvider.select((s) => s.song?.bvid));
    final hasTail = search.hasMore || search.error != null;
    return ListView.builder(
      controller: _resultsScroll,
      key: PageStorageKey('bili-search-${search.query}-${search.order}-${search.duration}-${search.partition}'),
      padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      itemCount: search.hits.length + 1 + (hasTail ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == 0) return const BiliSongTableHeader();
        final hitIndex = i - 1;
        _askForNextSearchPage(search, hitIndex);
        if (hitIndex >= search.hits.length) {
          final failed = !search.loading && search.error != null;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: DsSpace.s16),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s8,
                children: [
                  if (failed)
                    Text(
                      search.error!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: DsTheme.of(context).typography.caption
                          .copyWith(color: DsTheme.colorsOf(context).danger.text),
                    ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    onPressed: search.loading
                        ? null
                        : () => unawaited(ref.read(biliMusicSearchProvider.notifier).retryAppend()),
                    child: search.loading ? const DsSpinner() : Text(failed ? t.common.retry : t.bilimusic.loadMore),
                  ),
                ],
              ),
            ),
          );
        }
        return biliVideoRow(
          context,
          ref,
          t,
          search.hits[hitIndex],
          index: hitIndex + 1,
          playingBvid: playingBvid,
          library: library,
          offline: biliVideoOffline(downloads, search.hits[hitIndex]),
          contextList: search.hits,
        );
      },
    );
  }
}

/// The landing's 「继续聆听」 entity card — real last-played song with its
/// 16:9 cover, UP name, resume position and in-place resume button.
final class _ContinueListeningCard extends ConsumerWidget {
  const _ContinueListeningCard({required this.record});

  final BiliRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final song = record.song;
    final hasResume = record.positionMs > 3000;
    final progress = hasResume && song.durationMs > 0 ? (record.positionMs / song.durationMs).clamp(0.0, 1.0) : null;

    void resume() {
      unawaited(
        ref
            .read(biliMusicPlaybackProvider.notifier)
            .playResumed(song, positionMs: record.positionMs, queue: [song], index: 0),
      );
    }

    return Container(
      padding: const EdgeInsets.all(DsSpace.s12),
      decoration: DsBoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(theme.radii.card),
        shadows: [DsShadow.innerRing(colors.border)],
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 480;
          final cover = SizedBox(
            width: wide ? 152 : 112,
            height: wide ? 85.5 : 63,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: song.cover.trim().isEmpty
                  ? ColoredBox(
                      color: colors.control,
                      child: Center(child: DsIcon(DsIcons.music, size: 20, color: colors.textMuted)),
                    )
                  : DsImage(
                      image: cachedImage(song.cover, policy: ImageCachePolicies.videoCover),
                      width: wide ? 152 : 112,
                      height: wide ? 85.5 : 63,
                      semanticLabel: song.title,
                      fallback: ColoredBox(color: colors.control),
                    ),
            ),
          );

          return Row(
            children: [
              cover,
              const SizedBox(width: DsSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s4,
                  children: [
                    Text(
                      t.bilimusic.continueListening,
                      maxLines: 1,
                      style: theme.typography.caption.copyWith(color: colors.accentText, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      song.displayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.bodyStrong.copyWith(color: colors.text),
                    ),
                    Text(
                      hasResume
                          ? t.bilimusic.resumeFrom(time: biliFormatClock(record.positionMs))
                          : (song.up.isEmpty ? 'Bilibili' : song.up),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    if (progress != null) DsProgressBar(value: progress, semanticLabel: t.player.progress),
                    const SizedBox(height: DsSpace.s4),
                    Wrap(
                      spacing: DsSpace.s6,
                      runSpacing: DsSpace.s4,
                      children: [
                        DsButton(
                          variant: DsButtonVariant.primary,
                          size: DsSize.sm,
                          leading: const DsIcon(DsIcons.play, size: 13),
                          onPressed: resume,
                          child: Text(hasResume ? t.bilimusic.playThisPart : t.player.play, maxLines: 1),
                        ),
                        DsButton(
                          variant: DsButtonVariant.ghost,
                          size: DsSize.sm,
                          onPressed: () => biliOpenWorkDetail(context, song.bvid, part: song.partIndex),
                          child: Text(t.bilimusic.workDetail, maxLines: 1),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
