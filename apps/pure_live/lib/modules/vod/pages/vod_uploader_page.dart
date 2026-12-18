import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_sites/live_sites.dart' show SiteIds;
import 'package:live_vod/live_vod.dart';
import 'package:material_ui/material_ui.dart' show Scaffold;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/account/account.dart' show showBilibiliWebLoginPage;
import 'package:pure_live/features/account/bilibili/bilibili_web_cookies.dart' show bilibiliWebLoginAvailable;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/vod/browse/vod_controller.dart';
import 'package:pure_live/modules/vod/social/vod_social.dart'
    show vodFollowUpProvider, vodUploaderCollectionsProvider, vodWriteReadyProvider;
import 'package:pure_live/modules/vod/widgets/vod_collection_panel.dart' show showVodCollectionPanel;
import 'package:pure_live/modules/vod/widgets/vod_feed_wall.dart';
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show VodStatePane, VodVideoCard, kVodCardInfoExtent, kVodCardListDesignHeight, vodDateText;
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

/// One UP主's space page: who they are over the videos they have published —
/// the same identity head the Huya uploader's page wears, over the same dual
/// feed the station's own lists speak — row cards in the viewer's list
/// layout, cover cards otherwise, paged by scroll.
final class VodUploaderPage extends ConsumerStatefulWidget {
  /// The page for [mid].
  const VodUploaderPage({required this.mid, super.key});

  /// The uploader's numeric mid.
  final String mid;

  @override
  ConsumerState<VodUploaderPage> createState() => _VodUploaderPageState();
}

final class _VodUploaderPageState extends ConsumerState<VodUploaderPage> with RouteAware {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(vodUploaderProvider.notifier).open(widget.mid));
    });
  }

  RouteObserver<ModalRoute<void>>? _routeObserver;
  ModalRoute<void>? _route;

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
    // A deeper uploader page reset the shared provider to its own mid;
    // uncovered again, this page asks its own back, so it never wears
    // another uploader's space.
    unawaited(ref.read(vodUploaderProvider.notifier).open(widget.mid));
  }

  @override
  void didUpdateWidget(VodUploaderPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mid != oldWidget.mid) {
      unawaited(ref.read(vodUploaderProvider.notifier).open(widget.mid));
    }
  }

  @override
  void dispose() {
    if (_route != null) _routeObserver?.unsubscribe(this);
    super.dispose();
  }

  void _openVideo(VodVideo video) {
    final bvid = video.bvid ?? video.id;
    if (bvid.isEmpty) return;
    unawaited(context.push('/vod/$bvid'));
  }

  Future<void> _toggleFollowUp() async {
    final mid = int.tryParse(widget.mid) ?? 0;
    if (mid <= 0) return;
    try {
      await ref.read(vodFollowUpProvider(mid).notifier).toggle();
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: context.t.vod.followFailed, status: DsStatus.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final settings = ref.watch(browseSettingsProvider);
    final layout = ref.watch(browseLayoutProvider);
    final state = ref.watch(vodUploaderProvider);
    final controller = ref.read(vodUploaderProvider.notifier);
    final sites = ref.watch(sitesProvider).all.where((site) => site.manifest.id == SiteIds.bilibili);
    final platform = sites.isEmpty ? t.common.moduleVod : localizedSiteName(sites.first);
    final mid = int.tryParse(widget.mid) ?? 0;
    final card = mid > 0 ? ref.watch(vodUploaderCardProvider(mid)).value : null;
    final writable = ref.watch(vodWriteReadyProvider);
    final canSignIn = !writable && mid > 0 && bilibiliWebLoginAvailable;
    final followState = writable && mid > 0 ? ref.watch(vodFollowUpProvider(mid)) : null;
    final followed = followState?.followed;
    final followLoading = followState?.loading ?? false;
    final followController = writable && mid > 0 ? ref.watch(vodFollowUpProvider(mid).notifier) : null;
    final name = card?.name ?? (state.videos.isEmpty ? null : state.videos.first.uploader);
    final avatar = card?.avatar ?? (state.videos.isEmpty ? null : state.videos.first.uploaderAvatar);
    final uploadCount = card?.videoCount ?? state.total;
    // The space's collections ride their own ask: absent until it answers,
    // and simply not drawn when it answers empty — an empty rail would
    // read as a promise the space never made.
    final collections = mid > 0 ? ref.watch(vodUploaderCollectionsProvider(mid)).value : null;
    final error = state.error == null ? null : vodFailureText(state.error);
    // The space provider is one shared record: until this page's open lands
    // (its first step runs after the frame), the state is either untouched or
    // still another uploader's — both read as loading here, so the first
    // frame never flashes an empty wall or someone else's space (the pgc and
    // region pages' own first-frame rule).
    final loading = (state.videos.isEmpty && state.loading) || state.mid != widget.mid;
    return PageSurface(
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(title: platform),
            if (loading)
              Expanded(
                child: _SpaceSkeleton(
                  layout: layout,
                  canFollow: writable && mid > 0,
                  canSignIn: canSignIn,
                  crossSpacing: settings.crossSpacing,
                  mainSpacing: settings.mainSpacing,
                ),
              )
            else if (error != null && state.videos.isEmpty)
              Expanded(
                child: VodStatePane(
                  child: DsEmptyState(
                    icon: const DsIcon(DsIcons.circleUser),
                    title: Text(t.common.loadFailed),
                    description: Text(error),
                    actions: [
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        onPressed: () => unawaited(controller.retry()),
                        child: Text(t.common.retry),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  PageLayoutScope.insetOf(context),
                  DsSpace.s8,
                  PageLayoutScope.insetOf(context),
                  0,
                ),
                child: _Head(
                  name: name ?? t.common.moduleVod,
                  avatar: avatar,
                  fans: card?.fans,
                  sign: card?.sign,
                  canFollow: writable && mid > 0,
                  canSignIn: canSignIn,
                  followed: followed,
                  loading: followLoading,
                  onFollow: () => followed == null ? followController!.reload() : _toggleFollowUp(),
                ),
              ),
              if (collections case final shelves? when shelves.isNotEmpty) ...[
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    PageLayoutScope.insetOf(context),
                    DsSpace.s16,
                    PageLayoutScope.insetOf(context),
                    DsSpace.s4,
                  ),
                  child: SectionHeader(title: t.vod.collections, count: shelves.length),
                ),
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    PageLayoutScope.insetOf(context),
                    0,
                    PageLayoutScope.insetOf(context),
                    DsSpace.s4,
                  ),
                  // The music station's own shelf: one row, one card width,
                  // edges fading where the row runs off — a rail learned in
                  // one place scrolls the same everywhere. The shelf grows
                  // with the viewer's text, so a large-text run does not
                  // crop the cards' captions (the local shelf's rule).
                  child: MusicShelf(
                    height: math.max(168, AdaptiveLayoutScope.textScalerOf(context).scale(168)),
                    itemCount: shelves.length,
                    itemBuilder: (context, index) => _CollectionCard(
                      collection: shelves[index],
                      onOpen: () => unawaited(showVodCollectionPanel(context, mid: mid, collection: shelves[index])),
                    ),
                  ),
                ),
              ],
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  PageLayoutScope.insetOf(context),
                  DsSpace.s16,
                  PageLayoutScope.insetOf(context),
                  DsSpace.s4,
                ),
                child: SectionHeader(title: t.vod.uploads, count: uploadCount),
              ),
              Expanded(
                child: VodFeedWall<VodVideo>(
                  // The wall rides its own storage slot keyed by mid: this
                  // route hosts another uploader in place (didUpdateWidget
                  // reopens it), and each mid's depth must stay its own
                  // (the huya uploader's home-uid rule).
                  storageKey: 'vod-uploader-uploads-${widget.mid}',
                  items: state.videos,
                  // The list row is the room card's: avatar-led, coverless,
                  // its own design height; the rows take the walls' card
                  // width, so switching layouts never resizes the tiles.
                  listMainAxisExtent: kVodCardListDesignHeight,
                  listItemBuilder: (context, video) =>
                      VodVideoCard(video: video, onOpen: () => _openVideo(video), listRow: true),
                  infoExtent: kVodCardInfoExtent,
                  isLoading: state.loading,
                  hasMore: state.hasMore,
                  onLoadMore: controller.loadMore,
                  error: state.error,
                  onRetry: () => unawaited(controller.retry()),
                  onRefresh: controller.refresh,
                  emptyIcon: DsIcons.circleUser,
                  emptyTitle: t.vod.uploaderEmptyTitle,
                  emptyHint: t.vod.uploaderEmptyDescription,
                  itemBuilder: (context, video) =>
                      VodVideoCard(video: video, onOpen: () => _openVideo(video), preview: true),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The space's identity head: the uploader's face, name, platform and real
/// account facts over the uploads. The follow control appears only for a
/// credential that can write the web relation endpoint.
final class _Head extends StatelessWidget {
  const _Head({
    required this.name,
    required this.avatar,
    required this.fans,
    required this.sign,
    required this.canFollow,
    required this.canSignIn,
    required this.followed,
    required this.loading,
    required this.onFollow,
  });

  final String name;
  final String? avatar;
  final int? fans;
  final String? sign;
  final bool canFollow;
  final bool canSignIn;
  final bool? followed;
  final bool loading;
  final Future<void> Function() onFollow;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final signature = sign?.trim() ?? '';
    final avatarWidget = DsAvatar(
      initials: avatarInitials(name),
      image: (avatar?.isEmpty ?? true) ? null : cachedImage(avatar!, policy: ImageCachePolicies.avatar),
      size: DsSize.lg,
      semanticLabel: name,
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s4,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.title.copyWith(color: colors.text),
        ),
        if (fans != null)
          Text(
            '${AudienceFormat.format(fans)} ${t.vod.fans}',
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          ),
        if (signature.isNotEmpty)
          Text(
            signature,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          ),
      ],
    );
    final accountAction = canFollow
        ? DsButton(
            variant: followed == true || followed == null ? DsButtonVariant.secondary : DsButtonVariant.primary,
            size: DsSize.sm,
            onPressed: loading ? null : () => unawaited(onFollow()),
            child: Text(
              followed == null && !loading
                  ? t.common.retry
                  : followed == true
                  ? t.vod.followedUp
                  : t.vod.followUp,
            ),
          )
        : canSignIn
        ? DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: () => unawaited(showBilibiliWebLoginPage(context)),
            child: Text(t.vod.signIn, maxLines: 1, overflow: TextOverflow.ellipsis),
          )
        : null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final roomy =
            constraints.maxWidth >= LiveWindow.pair && AdaptiveLayoutScope.textScalerOf(context).scale(14) <= 21;
        if (!roomy) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s12,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s12,
                children: [
                  avatarWidget,
                  Expanded(child: details),
                ],
              ),
              if (accountAction != null) Align(alignment: AlignmentDirectional.centerEnd, child: accountAction),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsSpace.s12,
          children: [
            avatarWidget,
            Expanded(child: details),
            if (accountAction != null)
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.45),
                child: accountAction,
              ),
          ],
        );
      },
    );
  }
}

/// One collection's rail card: its cover over its name and last update —
/// the poster card's shape at the shelf's own width. Opening it asks the
/// panel, not a route: the collection is a reading of the space, not a
/// destination of its own.
final class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.collection, required this.onOpen});

  final ReplayCollection collection;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final cover = collection.cover.trim();
    final updated = collection.updated > 0
        ? t.vod.collectionUpdated(date: vodDateText(DateTime.fromMillisecondsSinceEpoch(collection.updated * 1000)))
        : null;
    return DsCard(
      onPressed: onOpen,
      semanticLabel: collection.name,
      style: const DsCardStyle(padding: EdgeInsets.zero),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (cover.isEmpty)
                  ColoredBox(
                    color: colors.field,
                    child: Center(child: DsIcon(DsIcons.listMusic, size: theme.sizes.iconLg, color: colors.textSubtle)),
                  )
                else
                  DsImage(
                    image: cachedImage(cover, policy: ImageCachePolicies.topicCover),
                    semanticLabel: collection.name,
                  ),
                const Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(decoration: BoxDecoration(gradient: kRoomCoverScrim)),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s6, DsSpace.s8, DsSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s3,
              children: [
                Text(
                  collection.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.small.copyWith(color: colors.text),
                ),
                if (updated != null)
                  Text(
                    updated,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The space's loading shape: the identity head and the same paged card
/// geometry, spacing and list mode the uploads settle into.
final class _SpaceSkeleton extends StatelessWidget {
  const _SpaceSkeleton({
    required this.layout,
    required this.canFollow,
    required this.canSignIn,
    required this.crossSpacing,
    required this.mainSpacing,
  });

  final CardLayout layout;
  final bool canFollow;
  final bool canSignIn;
  final double crossSpacing;
  final double mainSpacing;

  @override
  Widget build(BuildContext context) {
    final inset = PageLayoutScope.insetOf(context);
    const identity = Row(
      spacing: DsSpace.s12,
      children: [
        DsSkeleton.circle(size: 56),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s8,
            children: [
              FractionallySizedBox(widthFactor: 0.65, child: DsSkeleton(width: double.infinity, height: 20)),
              FractionallySizedBox(widthFactor: 0.45, child: DsSkeleton(width: double.infinity, height: 12)),
            ],
          ),
        ),
      ],
    );
    final account = canFollow || canSignIn ? const DsSkeleton(width: 88, height: 32) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(inset, DsSpace.s8, inset, 0),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final roomy =
                  constraints.maxWidth >= LiveWindow.pair && AdaptiveLayoutScope.textScalerOf(context).scale(14) <= 21;
              if (!roomy) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s12,
                  children: [
                    identity,
                    if (account != null) Align(alignment: AlignmentDirectional.centerEnd, child: account),
                  ],
                );
              }
              return Row(
                spacing: DsSpace.s12,
                children: [
                  const Expanded(child: identity),
                  ?account,
                ],
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(inset, DsSpace.s16, inset, DsSpace.s4),
          child: SectionHeader(title: context.t.vod.uploads),
        ),
        Expanded(
          // The uploads wall's own loading face: an empty hand under
          // `isLoading` draws the grid's native card-wall skeleton, the
          // same tiles the uploads settle into — no stand-in grid of its
          // own, and no dead load-more to promise a page that cannot come.
          child: PagedCardGrid<VodVideo>(
            items: const <VodVideo>[],
            itemBuilder: (context, video) => const SizedBox.shrink(),
            layout: layout,
            listMatchesGridWidth: true,
            listMainAxisExtent: kVodCardListDesignHeight,
            infoExtent: kVodCardInfoExtent,
            crossSpacing: crossSpacing,
            mainSpacing: mainSpacing,
            isLoading: true,
            hasMore: false,
          ),
        ),
      ],
    );
  }
}
