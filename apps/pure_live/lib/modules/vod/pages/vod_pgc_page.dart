import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart' show HeadVerb;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/modules/vod/pgc/vod_pgc.dart';
import 'package:pure_live/modules/vod/widgets/vod_feed_wall.dart';
import 'package:pure_live/modules/vod/widgets/vod_pgc_filter.dart'
    show VodPgcFilterChips, VodPgcFilterTrigger, showVodPgcFilterPanel, vodPgcActiveFilterCount;
import 'package:pure_live/modules/vod/widgets/vod_timeline.dart' show VodTimelineView;
import 'package:pure_live/modules/vod/widgets/vod_toolbar.dart' show VodFeedToolbar, kVodFeedTabsStyle;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show
        VodSeasonCard,
        kVodSeasonCardInfoExtent,
        kVodSeasonListDesignHeight,
        kVodSeasonTileAspect,
        vodPosterExtentForWidth;
import 'package:pure_live/shared/shared.dart';

/// The cinema's six catalogues with the platform's own names — Bilibili's
/// season types, in the reference's tab order.
String vodPgcLabel(Translations t, int type) => switch (type) {
  1 => t.vod.pgcAnime,
  2 => t.vod.pgcMovie,
  3 => t.vod.pgcDocumentary,
  4 => t.vod.pgcGuochuang,
  5 => t.vod.pgcTv,
  7 => t.vod.pgcVariety,
  _ => '$type',
};

/// The catalogues the station keeps an airing schedule for — its timeline
/// answers the anime, cinema and guochuang ones.
const List<int> kVodPgcScheduledTypes = [1, 3, 4];

/// The station's 影视 page: the reference's PGC entry — one catalogue at a
/// time, its seasons in a poster grid that pages in by cursor; under the
/// station's index filter the same wall reads the season index instead,
/// and the scheduled catalogues offer their 时间表 in the filter's place.
final class VodPgcPage extends ConsumerStatefulWidget {
  /// The cinema page, opening on [type] (Bilibili's season type).
  const VodPgcPage({this.type = 1, super.key});

  /// The catalogue the page opens on.
  final int type;

  @override
  ConsumerState<VodPgcPage> createState() => _VodPgcPageState();
}

final class _VodPgcPageState extends ConsumerState<VodPgcPage> with VodFeedPage {
  late int _type = widget.type;

  /// The index filter the wall reads under: the station's own default
  /// reads the catalogue's feed, anything else the season index.
  late VodPgcFilter _filter = const VodPgcFilter();

  /// Whether the page reads the catalogue's airing schedule instead of its
  /// wall.
  bool _schedule = false;

  String get _indexKey => 'index:$_type:${_filter.key}';

  /// Takes the panel's answer. A filter reading the same as the standing one
  /// keeps the instance — and with it the reading already under way.
  void _pickFilter(VodPgcFilter filter) {
    if (filter.key == _filter.key) return;
    setState(() => _filter = filter);
  }

  @override
  void initState() {
    super.initState();
    _ensure(_type);
  }

  @override
  void didUpdateWidget(VodPgcPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.type != widget.type) _select(widget.type);
  }

  void _ensure(int type) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(vodPgcProvider.notifier).open(type));
    });
  }

  void _select(int type) {
    if (type == _type) return;
    // A word typed for one catalogue does not quietly filter the next —
    // the feed tabs' own habit when the selection changes. didUpdateWidget
    // reaches here too, and a provider must not move while the tree builds,
    // so the drop waits for the frame (the shell's own rule).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(inlineFilterProvider(NavigationItem.vodPgc).notifier).clear();
    });
    // Another catalogue reads whole again: its own feed, not the last one's
    // filter or schedule.
    setState(() {
      _type = type;
      _filter = const VodPgcFilter();
      _schedule = false;
    });
    _ensure(type);
  }

  void _openSeason(VodSeason season) {
    unawaited(context.push(RouteNames.vodSeasonFor(season.seasonId, episodeId: season.episodeId)));
  }

  void _ensureIndex() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_schedule && !_filter.isDefault) {
        unawaited(ref.read(vodPgcIndexProvider(_type, _filter).notifier).open());
      }
    });
  }

  /// Asks the standing wall again and jumps it back to its top: the feed,
  /// or the index reading under the filter.
  Future<void> _refreshToTop() {
    if (_schedule) return Future<void>.value();
    if (_filter.isDefault) return refreshFeedToTop(_type, () => ref.read(vodPgcProvider.notifier).refresh(_type));
    return refreshFeedToTop(_indexKey, () async {
      ref.invalidate(vodPgcIndexProvider(_type, _filter));
      await ref.read(vodPgcIndexProvider(_type, _filter).notifier).open();
      // The scroll moves only on a reading that replaced the one on screen.
      final reading = ref.read(vodPgcIndexProvider(_type, _filter));
      return reading.loaded && reading.error == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(vodClientProvider, (_, _) => _ensure(_type));
    // The reading the wall stands on is asked for once the frame is up — a
    // no-op while one is loaded or under way. The 时间表 view watches
    // neither provider, so the catalogue's feed state is dropped while it
    // shows; coming back re-asks here, or the wall would skeleton forever.
    if (!_schedule) {
      if (_filter.isDefault) {
        _ensure(_type);
      } else {
        _ensureIndex();
      }
    }
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          // The cinema's poster wall carries the layout switch like the
          // other feeds: the grid keeps its poster shelf, the list reads
          // rows (the room card's row, poster-thumb-led).
          child: VodFeedToolbar(
            owner: NavigationItem.vodPgc,
            tabs: DsTabs<int>(
              semanticLabel: t.vod.pgcTitle,
              value: _type,
              onChanged: _select,
              style: kVodFeedTabsStyle,
              tabs: [for (final type in kVodPgcTypes) DsTab(value: type, label: Text(vodPgcLabel(t, type)))],
            ),
            onRefresh: _refreshToTop,
            // The two readings and the filter stand at the row's end, the
            // live pages' toolbar tail; on a narrow window they fold into
            // the shell head's actions with the verbs.
            trailing: [
              if (kVodPgcScheduledTypes.contains(_type))
                DsSegmentedControl<bool>(
                  semanticLabel: t.vod.pgcTitle,
                  value: _schedule,
                  onChanged: (schedule) => setState(() => _schedule = schedule),
                  segments: [
                    DsSegment(value: false, label: Text(t.vod.pgcIndexTitle)),
                    DsSegment(value: true, label: Text(t.vod.timelineTitle)),
                  ],
                ),
              VodPgcFilterTrigger(filter: _filter, onChanged: _pickFilter),
            ],
            // The narrow window hands the same two up as squares: the
            // filter takes the head's direct slot, the readings' toggle and
            // the reload and the layout fold behind its ⋮.
            narrowTrailing: [
              HeadVerb(
                icon: DsIcons.slidersHorizontal,
                label: t.vod.filterWithCount(count: vodPgcActiveFilterCount(_filter)),
                onPressed: () async {
                  final picked = await showVodPgcFilterPanel(context, value: _filter);
                  if (picked != null && mounted) _pickFilter(picked);
                },
              ),
              if (kVodPgcScheduledTypes.contains(_type))
                HeadVerb(
                  icon: DsIcons.calendarDays,
                  label: _schedule ? t.vod.pgcIndexTitle : t.vod.timelineTitle,
                  onPressed: () => setState(() => _schedule = !_schedule),
                ),
            ],
          ),
        ),
        // The standing conditions stay under the toolbar only while they
        // stand: the chips row appears with the first condition, goes with
        // the last.
        if (!_schedule && vodPgcActiveFilterCount(_filter) > 0)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: VodPgcFilterChips(filter: _filter, onChanged: _pickFilter),
          ),
        Expanded(
          child: _schedule
              ? VodTimelineView(
                  type: _type,
                  scrollController: feedScrollOf('timeline:$_type'),
                  onOpen: (seasonId, epId) =>
                      unawaited(context.push(RouteNames.vodSeasonFor(seasonId, episodeId: epId))),
                )
              : _filter.isDefault
              ? _PgcFeedView(type: _type, scrollController: feedScrollOf(_type), onOpen: _openSeason)
              : _PgcIndexView(
                  type: _type,
                  filter: _filter,
                  storageKey: _indexKey,
                  scrollController: feedScrollOf(_indexKey),
                  onOpen: _openSeason,
                ),
        ),
      ],
    );
  }
}

/// One catalogue's cursor feed as the poster wall, its spacing the viewer's
/// browse settings say — posters are the wall's one form, so the grid never
/// grows a list shape and the measure stays the season tile's own.
final class _PgcFeedView extends ConsumerWidget {
  const _PgcFeedView({required this.type, required this.scrollController, required this.onOpen});

  final int type;
  final ScrollController scrollController;
  final ValueChanged<VodSeason> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final browse = ref.watch(browseSettingsProvider);
    // The first frame runs before `open`'s write lands: loading here
    // skeletons the wall instead of flashing the empty state.
    final feed = ref.watch(vodPgcProvider.select((feeds) => feeds[type])) ?? seasonFeedInitial(loading: true);
    final controller = ref.read(vodPgcProvider.notifier);
    // The wall's own measure: the width the page's inset leaves, spent on
    // the poster shelf's narrow tiles instead of the browse feed's landscape
    // ceiling — the viewer's column pin still raises the count.
    final content = PageLayoutScope.contentWidthOf(context);
    return VodFeedWall<VodSeason>(
      owner: NavigationItem.vodPgc,
      storageKey: 'vod-pgc-$type',
      scrollController: scrollController,
      items: feed.seasons,
      isLoading: feed.loading,
      hasMore: feed.hasMore,
      error: feed.error,
      onLoadMore: () => controller.loadMore(type),
      onRetry: () => controller.retry(type),
      onRefresh: () => controller.refresh(type),
      filterFields: (season) => [season.title, season.subtitle],
      cardExtent: vodPosterExtentForWidth(content, spacing: browse.crossSpacing, pinned: browse.gridColumns),
      aspectRatio: kVodSeasonTileAspect,
      infoExtent: kVodSeasonCardInfoExtent,
      // The list row is the room card's, poster-thumb-led: its own design
      // height, at the settings' card width — the row must not take the
      // poster shelf's narrow tile, so the rows carry their own measure.
      listMainAxisExtent: kVodSeasonListDesignHeight,
      itemBuilder: (context, season) => VodSeasonCard(season: season, onOpen: () => onOpen(season), preview: true),
      listItemBuilder: (context, season) => VodSeasonCard(season: season, onOpen: () => onOpen(season), listRow: true),
      emptyIcon: DsIcons.clapperboard,
      emptyHint: context.t.vod.pgcEmptyDescription,
    );
  }
}

/// One reading of the season index as the same poster wall the catalogue's
/// feed reads — the filter's answer where the feed would be.
final class _PgcIndexView extends ConsumerWidget {
  const _PgcIndexView({
    required this.type,
    required this.filter,
    required this.storageKey,
    required this.scrollController,
    required this.onOpen,
  });

  final int type;
  final VodPgcFilter filter;
  final String storageKey;
  final ScrollController scrollController;
  final ValueChanged<VodSeason> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final browse = ref.watch(browseSettingsProvider);
    final index = ref.watch(vodPgcIndexProvider(type, filter));
    // The first frame runs before `open`'s write lands.
    final state = index.loaded || index.error != null ? index : pgcIndexInitial(loading: true);
    final controller = ref.read(vodPgcIndexProvider(type, filter).notifier);
    final content = PageLayoutScope.contentWidthOf(context);
    return VodFeedWall<VodSeason>(
      owner: NavigationItem.vodPgc,
      storageKey: 'vod-pgc-$storageKey',
      scrollController: scrollController,
      items: state.seasons,
      isLoading: state.loading,
      hasMore: state.hasMore,
      error: state.error,
      onLoadMore: controller.loadMore,
      onRetry: controller.retry,
      onRefresh: () async {
        // The pull reads the filter's first page again.
        ref.invalidate(vodPgcIndexProvider(type, filter));
        await ref.read(vodPgcIndexProvider(type, filter).notifier).open();
      },
      filterFields: (season) => [season.title, season.subtitle],
      cardExtent: vodPosterExtentForWidth(content, spacing: browse.crossSpacing, pinned: browse.gridColumns),
      aspectRatio: kVodSeasonTileAspect,
      infoExtent: kVodSeasonCardInfoExtent,
      listMainAxisExtent: kVodSeasonListDesignHeight,
      itemBuilder: (context, season) => VodSeasonCard(season: season, onOpen: () => onOpen(season), preview: true),
      listItemBuilder: (context, season) => VodSeasonCard(season: season, onOpen: () => onOpen(season), listRow: true),
      emptyIcon: DsIcons.listFilter,
      emptyHint: context.t.vod.pgcIndexEmpty,
    );
  }
}
