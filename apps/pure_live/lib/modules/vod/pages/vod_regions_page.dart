import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/vod/browse/vod_controller.dart';
import 'package:pure_live/modules/vod/browse/vod_partition_names.dart' show vodPartitionName;
import 'package:pure_live/modules/vod/widgets/vod_feed_wall.dart';
import 'package:pure_live/modules/vod/widgets/vod_toolbar.dart' show VodFeedToolbar, kVodFeedTabsStyle;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show VodVideoCard, kVodCardInfoExtent, kVodCardListDesignHeight;
import 'package:pure_live/shared/shared.dart';

/// The regions the 分区 page offers: the channel ids (1xxx) the region feed
/// takes. These are not the classic partition ids — the feed refuses those.
/// The values stand in the design's strip order, so the tabs read as the
/// reference lays them out and the page opens on the strip's first name.
/// The names are the app's own words, not the platform's Chinese labels
/// pasted into a const table: every other label this row draws comes from
/// Slang, and a viewer reading the app in English had a Chinese tab strip.
enum VodRegionChannel {
  games(1008, 4),
  animation(1005, 1),
  music(1003, 3),
  dance(1004, 129),
  film(1001, 181),
  knowledge(1010, 36),
  tech(1012, 188),
  food(1020, 211),
  automotive(1013, 223),
  sports(1018, 234),
  animals(1024, 217),
  guichu(1007, 119),
  news(1009, 202),
  entertainment(1002, 5),
  fashion(1014, 155);

  VodRegionChannel(this.id, this.zone);

  /// The channel id the region feed takes.
  final int id;

  /// The classic partition the channel stands for — the zone whose sub-zones
  /// the page offers as its second filter; 0 for a channel with no zone of
  /// its own in the taxonomy.
  final int zone;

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

final class _VodRegionsPageState extends ConsumerState<VodRegionsPage> with VodFeedPage {
  late VodRegionChannel _channel = widget.channel;

  /// The sub-zone the channel is narrowed to; 0 reads the channel's own
  /// recommendation feed.
  int _sub = 0;

  /// Whether the station said it files no feed under a sub-zone of this
  /// channel — the strip then stands down, and the channel's own feed
  /// returns (the taxonomy and the feed are two of the station's answers,
  /// and this one is asked, not assumed).
  bool _subZonesRefused = false;

  String get _key => _sub > 0 ? vodFeedKey(VodFeedKind.sub, id: _sub) : vodFeedKey(VodFeedKind.region, id: _channel.id);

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
    // Another channel reads whole again; a refused strip is this channel's
    // own answer and is asked afresh there.
    setState(() {
      _channel = channel;
      _sub = 0;
      _subZonesRefused = false;
    });
    _ensureFeed(_key);
  }

  /// Narrows the channel to the sub-zone [tid]: its newest archives replace
  /// the recommendations. The first read of a sub-zone is the question
  /// whether the station files a feed under it at all.
  void _selectSub(int tid) {
    if (tid == _sub) return;
    if (tid == 0) {
      setState(() => _sub = 0);
      _ensureFeed(_key);
      return;
    }
    // Keep the viewer's sub-zone selection on an empty or refused answer: the
    // wall speaks its empty/failure state and offers 重置筛选 rather than
    // silently snapping the chip back to 推荐.
    setState(() => _sub = tid);
    _ensureFeed(_key);
  }

  /// The channel's sub-zones as a strip: the channel whole first, then each
  /// of the cuts the taxonomy files under it — absent for a channel with no
  /// zone, or one whose feed the station refused.
  Widget? _subZoneStrip(BuildContext context) {
    final zone = _channel.zone;
    if (zone <= 0 || _subZonesRefused) return null;
    final t = context.t;
    final subs = bilibiliSubPartitionsOf(zone);
    if (subs.isEmpty) return null;
    return Padding(
      padding: EdgeInsets.fromLTRB(PageLayoutScope.insetOf(context), 0, PageLayoutScope.insetOf(context), DsSpace.s8),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: DsChoiceChips<int>(
              semanticLabel: t.vod.partitionTitle,
              value: _sub,
              onChanged: _selectSub,
              options: [
                DsChipOption(value: 0, label: Text(t.vod.regionWhole)),
                for (final sub in subs) DsChipOption(value: sub.id, label: Text(vodPartitionName(t, sub.id))),
              ],
            ),
          ),
          // The reset rides the strip's own row at its end: a picked sub
          // zone is the only filter the page keeps, and the verb goes where
          // the chips it clears stand.
          if (_sub != 0)
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.x, size: 14),
              onPressed: () => _selectSub(0),
              child: Text(t.vod.resetFilters),
            ),
        ],
      ),
    );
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
    final strip = _subZoneStrip(context);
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
        ?strip,
        Expanded(
          child: _RegionFeedView(
            feedKey: _key,
            scrollController: feedScrollOf(_key),
            onOpen: _openVideo,
            emptyHint: t.vod.regionEmptyDescription,
          ),
        ),
      ],
    );
  }
}

/// One channel's cached feed as the shared card wall — the home page's
/// grid, its card/list layout and its spacing the viewer's browse settings
/// say.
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
    final feed = ref.watch(vodFeedProvider.select((feeds) => feeds[feedKey]));
    // The first frame runs before `open`'s post-frame write lands: loading
    // here skeletons the wall instead of flashing the empty state.
    final state = feed ?? vodFeedInitial(loading: true);
    final controller = ref.read(vodFeedProvider.notifier);
    return VodFeedWall<VodVideo>(
      owner: NavigationItem.vodRegions,
      storageKey: 'vod-regions-$feedKey',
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
      // The list row is the room card's: avatar-led, coverless, its own
      // design height.
      listMainAxisExtent: kVodCardListDesignHeight,
      itemBuilder: (context, video) => VodVideoCard(video: video, onOpen: () => onOpen(video), preview: true),
      listItemBuilder: (context, video) => VodVideoCard(video: video, onOpen: () => onOpen(video), listRow: true),
      emptyIcon: DsIcons.film,
      emptyHint: emptyHint,
    );
  }
}
