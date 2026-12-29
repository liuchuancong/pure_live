import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show HuyaUploader;
import 'package:pure_live/app/app.dart' show browseSettingsProvider;
import 'package:pure_live/app/routing/navigation/route_observer.dart' show routeObserverProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show ModuleRouteChrome;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/huya/video/huya_video.dart';
import 'package:pure_live/modules/huya/widgets/huya_video_card.dart';
import 'package:pure_live/modules/huya/widgets/huya_widgets.dart';
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

/// The uploader page's surfaces, the way the station splits them.
enum _UploaderTab { home, videos, replays }

/// One uploader's public page: who they are, the videos they posted and the
/// broadcasts they recorded, each paged by scroll.
final class HuyaUploaderPage extends ConsumerStatefulWidget {
  /// The page for [uid].
  const HuyaUploaderPage({required this.uid, super.key});

  /// The station's uploader id.
  final String uid;

  @override
  ConsumerState<HuyaUploaderPage> createState() => _HuyaUploaderPageState();
}

final class _HuyaUploaderPageState extends ConsumerState<HuyaUploaderPage> with RouteAware {
  final ScrollController _home = ScrollController();
  final ScrollController _videos = ScrollController();
  final ScrollController _replays = ScrollController();
  _UploaderTab _tab = _UploaderTab.home;
  RouteObserver<ModalRoute<void>>? _routeObserver;
  ModalRoute<void>? _route;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(huyaUploaderProvider.notifier).open(widget.uid));
    });
  }

  @override
  void didUpdateWidget(HuyaUploaderPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.uid != oldWidget.uid) {
      setState(() => _tab = _UploaderTab.home);
      unawaited(ref.read(huyaUploaderProvider.notifier).open(widget.uid));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is! ModalRoute<void> || identical(route, _route)) return;
    if (_route != null) _routeObserver?.unsubscribe(this);
    _route = route;
    _routeObserver = ref.read(routeObserverProvider);
    _routeObserver!.subscribe(this, route);
  }

  @override
  void didPopNext() {
    // A deeper uploader page resets the shared provider to its own uid;
    // uncovered again, this page asks its own back — but only when the
    // provider really wears another face. An open() on the uid it already
    // holds would reset the state and refetch page 1, collapsing this page
    // to a skeleton and dropping the scroll on every return from a video.
    final held = ref.read(huyaUploaderProvider).uid;
    if (held != widget.uid) unawaited(ref.read(huyaUploaderProvider.notifier).open(widget.uid));
    if (_tab == _UploaderTab.replays) unawaited(ref.read(huyaReplayProvider.notifier).open(widget.uid));
  }

  @override
  void dispose() {
    if (_route != null) _routeObserver?.unsubscribe(this);
    _home.dispose();
    _videos.dispose();
    _replays.dispose();
    super.dispose();
  }

  void _openVideo(String id) {
    if (id.isEmpty) return;
    unawaited(context.push('/huya/$id'));
  }

  void _select(_UploaderTab tab) {
    if (tab == _tab) return;
    setState(() => _tab = tab);
    if (tab == _UploaderTab.replays) {
      unawaited(ref.read(huyaReplayProvider.notifier).open(widget.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final state = ref.watch(huyaUploaderProvider);
    final controller = ref.read(huyaUploaderProvider.notifier);
    final replay = ref.watch(huyaReplayProvider);
    final replayController = ref.read(huyaReplayProvider.notifier);
    final uploader = state.uploader;
    // The count reads the way the profile block below reads the same number —
    // a raw digit run stretches the tab strip where the block says 123.4万.
    final videosLabel = uploader == null || uploader.videoCount <= 0
        ? t.huya.tabVideos
        : '${t.huya.tabVideos}(${AudienceFormat.format(uploader.videoCount)})';
    return ModuleRouteChrome(
      module: AppModule.huya,
      title: t.huya.personalSpace,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (uploader != null)
            Padding(
              padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8),
              child: _Head(uploader: uploader),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: DsTabs<_UploaderTab>(
              value: _tab,
              onChanged: _select,
              style: kModuleTabsStyle,
              tabs: [
                DsTab(value: _UploaderTab.home, label: Text(t.huya.profileHome)),
                DsTab(value: _UploaderTab.videos, label: Text(videosLabel)),
                DsTab(value: _UploaderTab.replays, label: Text(t.huya.tabReplays)),
              ],
            ),
          ),
          Expanded(
            child: switch (_tab) {
              // The home list rides the same storage-key rule as its two
              // sibling grids: keepScrollOffset restores only through a
              // PageStorageKey on the attach path, and one uid one feed.
              _UploaderTab.home => KeyedSubtree(
                key: PageStorageKey('huya-uploader-home-${widget.uid}'),
                child: _HomeTab(
                  scrollController: _home,
                  state: state,
                  onOpen: _openVideo,
                  onMoreVideos: () => _select(_UploaderTab.videos),
                  onRetry: () => unawaited(controller.refresh()),
                ),
              ),
              _UploaderTab.videos =>
                uploader == null && state.error != null
                    ? HuyaLoadPanes(
                        loading: false,
                        error: vodFailureText(state.error),
                        onRetry: () => unawaited(controller.refresh()),
                        icon: DsIcons.circleUser,
                      )
                    : HuyaVideoGrid(
                        scrollController: _videos,
                        // One uid one feed: the shared provider changing
                        // hands is a new grid (the areas page's own rule).
                        storageKey: 'huya-uploader-videos-${widget.uid}',
                        videos: state.videos,
                        loading: state.loading,
                        hasMore: state.hasMore,
                        onLoadMore: controller.loadMore,
                        onOpen: _openVideo,
                        error: vodFailureText(state.error),
                        onRetry: () => unawaited(controller.refresh()),
                        onRefresh: controller.refresh,
                        // The tab's own words, the replays tab's way: the
                        // plain empty word alone reads as the page having
                        // nothing to give.
                        emptyTitle: t.huya.uploaderEmptyTitle,
                        emptyDescription: t.huya.uploaderEmptyDesc,
                      ),
              _UploaderTab.replays => HuyaVideoGrid(
                scrollController: _replays,
                storageKey: 'huya-uploader-replays-${widget.uid}',
                videos: replay.videoRows,
                loading: replay.loading,
                hasMore: replay.hasMore,
                onLoadMore: replayController.loadMore,
                onOpen: _openVideo,
                error: vodFailureText(replay.error),
                onRetry: () => unawaited(replayController.open(widget.uid)),
                onRefresh: replayController.refresh,
                emptyTitle: t.huya.replayEmpty,
              ),
            },
          ),
        ],
      ),
    );
  }
}

/// The 主页 the station leads with: its 热门推荐 row over the 精彩视频 grid.
/// The videos here are the first page the owner page already asked for; 更多
/// walks to the whole 视频 list.
final class _HomeTab extends ConsumerWidget {
  const _HomeTab({
    required this.scrollController,
    required this.state,
    required this.onOpen,
    required this.onMoreVideos,
    required this.onRetry,
  });

  final ScrollController scrollController;
  final HuyaUploaderState state;
  final ValueChanged<String> onOpen;
  final VoidCallback onMoreVideos;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final inset = PageLayoutScope.insetOf(context);
    final uploader = state.uploader;
    if (uploader == null && state.error != null) {
      return HuyaLoadPanes(
        loading: false,
        error: vodFailureText(state.error),
        onRetry: onRetry,
        icon: DsIcons.circleUser,
      );
    }
    if (uploader == null) {
      // The waiting face is the module's skeleton, the panes' siblings' way
      // — a bare spinner left the first paint reading as a hang.
      return const Center(child: FeedWallSkeleton(layout: CardLayout.grid));
    }
    final recommended = state.recommended;
    final videos = state.videos;
    final browse = ref.watch(browseSettingsProvider);
    Widget head(String title, {VoidCallback? more}) => Padding(
      padding: const EdgeInsets.only(bottom: DsSpace.s12),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: theme.typography.heading.copyWith(color: colors.text)),
          ),
          if (more != null)
            DsButton(variant: DsButtonVariant.secondary, size: DsSize.sm, onPressed: more, child: Text(t.huya.more)),
        ],
      ),
    );
    return NotificationListener<ScrollUpdateNotification>(
      onNotification: (notification) {
        // The feed walls' own lead before the tail, so the station's lists
        // ask for their next page alike.
        if (notification.metrics.extentAfter < kCardFeedLoadMoreThreshold && state.hasMore && !state.loading) {
          unawaited(ref.read(huyaUploaderProvider.notifier).loadMore());
        }
        return false;
      },
      child: ListView(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
        children: [
          if (recommended.isNotEmpty) ...[
            head(t.huya.hotRecommend),
            LayoutBuilder(
              builder: (context, constraints) {
                final content = constraints.hasBoundedWidth ? constraints.maxWidth : 0.0;
                if (content <= 0) return const SizedBox.shrink();
                final width = browseSettingsExtentForWidth(content, browse, crossSpacing: browse.crossSpacing);
                final height = coverCardTileHeight(
                  context,
                  width,
                  coverAspect: 16 / 9,
                  infoExtent: kHuyaCardInfoExtent,
                );
                return SizedBox(
                  height: height,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    itemCount: recommended.length,
                    separatorBuilder: (context, index) => const SizedBox(width: DsSpace.s12),
                    itemBuilder: (context, index) {
                      final video = recommended[index];
                      return SizedBox(
                        width: width,
                        child: HuyaVideoCard(video: video.asVideo(), onOpen: () => onOpen(video.id)),
                      );
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: DsSpace.s24),
          ],
          head(t.huya.greatVideos, more: videos.isEmpty ? null : onMoreVideos),
          LayoutBuilder(
            builder: (context, constraints) {
              final content = constraints.hasBoundedWidth ? constraints.maxWidth : 0.0;
              if (content <= 0) return const SizedBox.shrink();
              final spacing = browse.crossSpacing;
              final width =
                  huyaVideoCardExtent(content, browse) ??
                  browseSettingsExtentForWidth(content, browse, crossSpacing: spacing) - .01;
              final columns = math.max(1, ((content + spacing) / (width + spacing)).floor());
              final cellWidth = (content - spacing * (columns - 1)) / columns;
              final cellHeight = coverCardTileHeight(
                context,
                cellWidth,
                coverAspect: 16 / 9,
                infoExtent: kHuyaCardInfoExtent,
              );
              return GridView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: spacing,
                  mainAxisExtent: cellHeight,
                ),
                itemCount: videos.length,
                itemBuilder: (context, index) =>
                    HuyaVideoCard(video: videos[index].asVideo(), onOpen: () => onOpen(videos[index].id)),
              );
            },
          ),
          if (videos.isEmpty && state.loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: DsSpace.s24),
              child: Center(child: FeedWallSkeleton(layout: CardLayout.grid)),
            )
          else if (videos.isEmpty && state.error != null)
            // A wall whose read failed is not an uploader who never posted:
            // the videos tab's own word and retry, kept in the scroll so the
            // profile above stays on stage.
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpace.s24),
              child: SizedBox(
                height: 220,
                child: HuyaLoadPanes(loading: false, error: vodFailureText(state.error), onRetry: onRetry),
              ),
            )
          else if (videos.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpace.s24),
              child: Center(
                child: DsEmptyState(
                  icon: const DsIcon(DsIcons.film),
                  title: Text(t.huya.uploaderEmptyTitle),
                  description: Text(t.huya.uploaderEmptyDesc),
                ),
              ),
            ),
          if (state.loading && videos.isNotEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: DsSpace.s16),
              child: Center(child: SkeletonRows(rows: 1, trailing: false)),
            ),
        ],
      ),
    );
  }
}

/// The uploader's own block: the picture, the name, what they say about
/// themselves and the counts the station prints.
final class _Head extends ConsumerWidget {
  const _Head({required this.uploader});

  final HuyaUploader uploader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final followed = ref.watch(huyaFollowedUploadersProvider).contains(uploader.id);
    final lines = [
      if (uploader.videoCount > 0) '${AudienceFormat.format(uploader.videoCount)} ${t.huya.videoCount}',
      if (uploader.playCount > 0) '${AudienceFormat.format(uploader.playCount)} ${t.huya.views}',
      if (uploader.subscriberCount > 0) '${AudienceFormat.format(uploader.subscriberCount)} ${t.huya.fans}',
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s12,
      children: [
        DsAvatar(
          initials: avatarInitials(uploader.name.isEmpty ? uploader.id : uploader.name),
          image: uploader.avatar.isEmpty ? null : cachedImage(uploader.avatar, policy: ImageCachePolicies.avatar),
          size: DsSize.lg,
          semanticLabel: uploader.name,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s4,
            children: [
              Row(
                spacing: DsSpace.s8,
                children: [
                  Flexible(
                    child: Text(
                      uploader.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.title.copyWith(color: colors.text),
                    ),
                  ),
                  if (uploader.isLiving) DsBadge(label: Text(t.huya.live), status: DsStatus.success),
                ],
              ),
              if (uploader.intro.isNotEmpty)
                Text(
                  uploader.intro,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              if (lines.isNotEmpty)
                Text(
                  lines.join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
            ],
          ),
        ),
        // The page's own verb, the player page's info row saying the same:
        // an uploader page without a way to follow reads as the library
        // having none, and the viewer who came here to follow has nowhere
        // to land.
        DsButton(
          variant: followed ? DsButtonVariant.secondary : DsButtonVariant.primary,
          size: DsSize.sm,
          onPressed: () => unawaited(
            ref.read(huyaFollowedUploadersProvider.notifier).toggle(uploader.id).catchError((Object _) {
              if (context.mounted) {
                showDsToast(context: context, title: t.favorites.followFailed, status: DsStatus.danger);
              }
            }),
          ),
          child: Text(followed ? t.huya.followedUp : t.huya.followUp),
        ),
      ],
    );
  }
}
