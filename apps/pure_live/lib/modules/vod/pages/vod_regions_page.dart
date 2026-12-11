import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/vod/browse/vod_controller.dart';
import 'package:pure_live/modules/vod/widgets/vod_toolbar.dart' show VodFeedToolbar, kVodFeedTabsStyle;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show VodVideoCard, kVodCardInfoExtent, kVodCardListDesignHeight;
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

/// The regions the 分区 page offers: the channel ids (1xxx) the region feed
/// takes. These are not the classic partition ids — the feed refuses those.
/// The values stand in the design's strip order, so the tabs read as the
/// reference lays them out and the page opens on the strip's first name.
/// The names are the app's own words, not the platform's Chinese labels
/// pasted into a const table: every other label this row draws comes from
/// Slang, and a viewer reading the app in English had a Chinese tab strip.
enum VodRegionChannel {
  games(1008),
  animation(1005),
  music(1003),
  dance(1004),
  film(1001),
  knowledge(1010),
  tech(1012),
  food(1020),
  automotive(1013),
  sports(1018),
  animals(1024),
  guichu(1007),
  news(1009),
  entertainment(1002),
  fashion(1014);

  VodRegionChannel(this.id);

  /// The channel id the region feed takes.
  final int id;

  /// The channel's name in the viewer's language.
  String label(Translations t) => switch (this) {
    VodRegionChannel.games => t.vod.regionGames,
    VodRegionChannel.animation => t.vod.regionAnimation,
    VodRegionChannel.music => t.vod.regionMusic,
    VodRegionChannel.dance => t.vod.regionDance,
    VodRegionChannel.film => t.vod.regionFilm,
    VodRegionChannel.knowledge => t.vod.regionKnowledge,
    VodRegionChannel.tech => t.vod.regionTech,
    VodRegionChannel.food => t.vod.regionFood,
    VodRegionChannel.automotive => t.vod.regionAutomotive,
    VodRegionChannel.sports => t.vod.regionSports,
    VodRegionChannel.animals => t.vod.regionAnimals,
    VodRegionChannel.guichu => t.vod.regionGuichu,
    VodRegionChannel.news => t.vod.regionNews,
    VodRegionChannel.entertainment => t.vod.regionEntertainment,
    VodRegionChannel.fashion => t.vod.regionFashion,
  };
}

/// The station's 分区 page: one channel at a time, its recommendation feed
/// paged by scroll.
final class VodRegionsPage extends ConsumerStatefulWidget {
  /// The regions page, opening on [channel] — the strip's first name unless
  /// a caller names another.
  const VodRegionsPage({this.channel = VodRegionChannel.games, super.key});

  /// The channel the page opens on.
  final VodRegionChannel channel;

  @override
  ConsumerState<VodRegionsPage> createState() => _VodRegionsPageState();
}

final class _VodRegionsPageState extends ConsumerState<VodRegionsPage> {
  late VodRegionChannel _channel = widget.channel;
  final Map<String, ScrollController> _scrolls = {};

  String get _key => vodFeedKey(VodFeedKind.region, id: _channel.id);

  @override
  void initState() {
    super.initState();
    _ensureFeed(_key);
  }

  @override
  void didUpdateWidget(VodRegionsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.channel != widget.channel) _select(widget.channel);
  }

  @override
  void dispose() {
    for (final controller in _scrolls.values) {
      controller.dispose();
    }
    _scrolls.clear();
    super.dispose();
  }

  ScrollController _scrollOf(String key) => _scrolls.putIfAbsent(key, ScrollController.new);

  void _ensureFeed(String key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(vodFeedProvider.notifier).open(key));
    });
  }

  void _select(VodRegionChannel channel) {
    if (channel == _channel) return;
    // A word typed for one channel does not quietly filter the next —
    // the feed tabs' own habit when the selection changes. didUpdateWidget
    // reaches here too, and a provider must not move while the tree builds,
    // so the drop waits for the frame (the shell's own rule).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(inlineFilterProvider(NavigationItem.vodRegions).notifier).clear();
    });
    setState(() => _channel = channel);
    _ensureFeed(_key);
  }

  void _openVideo(VodVideo video) {
    final bvid = video.bvid ?? video.id;
    if (bvid.isEmpty) return;
    unawaited(context.push('/vod/$bvid'));
  }

  /// The head verb's reload: a replaced first page is a new reading, so the
  /// scroll goes with it — a refused or failed ask moves nothing (the
  /// popular head verb's own wait-and-jump).
  Future<void> _refreshToTop() async {
    final landed = await ref.read(vodFeedProvider.notifier).refresh(_key);
    if (!landed || !mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final scroller = _scrolls[_key];
    if (scroller == null || !scroller.hasClients) return;
    scroller.jumpTo(0);
  }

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
            owner: NavigationItem.vodRegions,
            tabs: DsTabs<VodRegionChannel>(
              semanticLabel: t.vod.regions,
              value: _channel,
              onChanged: _select,
              style: kVodFeedTabsStyle,
              tabs: [
                for (final channel in VodRegionChannel.values) DsTab(value: channel, label: Text(channel.label(t))),
              ],
            ),
            onRefresh: _refreshToTop,
          ),
        ),
        Expanded(
          child: _RegionFeedView(
            feedKey: _key,
            scrollController: _scrollOf(_key),
            onOpen: _openVideo,
            emptyHint: t.vod.regionEmptyDescription,
          ),
        ),
      ],
    );
  }
}

/// One channel's cached feed as the shared card grid — the home page's grid,
/// its card/list layout and its spacing the viewer's browse settings say.
final class _RegionFeedView extends ConsumerWidget {
  const _RegionFeedView({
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
    final t = context.t;
    final browse = ref.watch(browseSettingsProvider);
    final feed = ref.watch(vodFeedProvider.select((feeds) => feeds[feedKey]));
    // The first frame runs before `open`'s post-frame write lands: loading
    // here skeletons the wall instead of flashing the empty state.
    final state = feed ?? vodFeedInitial(loading: true);
    final controller = ref.read(vodFeedProvider.notifier);
    final filter = ref.watch(inlineFilterProvider(NavigationItem.vodRegions));
    final grid = PagedCardGrid<VodVideo>(
      // The key both recreates the pager per channel and lets the kept
      // scroll controller restore: keepScrollOffset writes through a
      // PageStorageKey only (the areas page's own rule). The toolbar's
      // word rides along: it re-slices the wall in place, so a deep offset
      // under one word is not a position under the next (the search
      // results' slot rule).
      key: PageStorageKey('vod-regions-$feedKey-${filter ?? ''}'),
      scrollController: scrollController,
      items: state.videos,
      layout: ref.watch(browseLayoutProvider),
      // The rows take the walls' card width: switching layouts never
      // resizes the tiles (the live channel lists' own rule).
      listMatchesGridWidth: true,
      // The list row is the room card's: avatar-led, coverless, its own
      // design height.
      listMainAxisExtent: kVodCardListDesignHeight,
      listItemBuilder: (context, video) => VodVideoCard(video: video, onOpen: () => onOpen(video), listRow: true),
      infoExtent: kVodCardInfoExtent,
      crossSpacing: browse.crossSpacing,
      mainSpacing: browse.mainSpacing,
      isLoading: state.loading,
      hasMore: state.hasMore,
      onLoadMore: () => controller.loadMore(feedKey),
      itemFilter: (video) => inlineFilterKeeps(filter, [video.title, ?video.uploader]),
      // The failure's viewer line: a typed transport failure reads as
      // the network's sentence, not the diagnostic its toString wears.
      error: state.error == null ? null : vodFailureText(state.error),
      onRetry: () => controller.retry(feedKey),
      onRefresh: () => controller.refresh(feedKey),
      refreshError: state.error == null ? null : vodFailureText(state.error),
      emptyIcon: DsIcons.film,
      emptyTitle: t.common.empty,
      emptyDescription: filter != null && state.videos.isNotEmpty ? t.vod.noResultsDescription : emptyHint,
      itemBuilder: (context, video) => VodVideoCard(video: video, onOpen: () => onOpen(video), preview: true),
    );
    return Column(
      children: [
        if (filter != null)
          InlineFilterBar(
            word: filter,
            onClear: () => ref.read(inlineFilterProvider(NavigationItem.vodRegions).notifier).clear(),
          ),
        Expanded(child: grid),
      ],
    );
  }
}
