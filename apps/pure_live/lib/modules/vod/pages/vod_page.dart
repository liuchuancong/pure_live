import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/account/account.dart' show showBilibiliWebLoginPage;
import 'package:pure_live/features/account/bilibili_web_cookies.dart' show bilibiliWebLoginAvailable;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/vod/controller/vod_controller.dart';
import 'package:pure_live/modules/vod/controller/vod_social.dart';
import 'package:pure_live/modules/vod/widgets/vod_toolbar.dart' show VodFeedToolbar, kVodFeedTabsStyle;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show VodDynamicRow, VodStatePane, VodVideoCard, VodVideoRow, kVodCardInfoExtent, vodVideoRowExtent;
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

/// The station's home: the reference's 主页 rail entry, on its three tabs in
/// the reference's order and opening on its default tab, 动态.
enum VodTab {
  /// The signed-in viewer's dynamic feed.
  dynamics,

  /// What the platform draws for this viewer, page by page.
  recommend,

  /// The site-wide popular list.
  popular;

  /// The tab's words.
  String label(Translations t) => switch (this) {
    VodTab.recommend => t.vod.tabRecommend,
    VodTab.popular => t.vod.tabPopular,
    VodTab.dynamics => t.vod.tabDynamics,
  };
}

/// The Bilibili station's home: 动态 / 推荐 / 热门, all opening the same video
/// page. Everything the station requests lives in the controllers; the page
/// only asks.
final class VodPage extends ConsumerStatefulWidget {
  /// The station's entry page, opening on [tab].
  const VodPage({this.tab = VodTab.dynamics, super.key});

  /// The tab the station opens on.
  final VodTab tab;

  @override
  ConsumerState<VodPage> createState() => _VodPageState();
}

final class _VodPageState extends ConsumerState<VodPage> {
  late VodTab _tab = widget.tab;
  final Map<String, ScrollController> _scrolls = {};

  /// The dynamics tab's own scroll: the page's reload-to-top reaches it the
  /// same way it reaches the feed walls' controllers (the page owns it, the
  /// tab's view only rides it).
  final ScrollController _dynamicsScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _ensureFeed(_keyOf(_tab));
  }

  @override
  void didUpdateWidget(VodPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The shell keeps this state while the menu moves between the station's
    // entries, so a new entry has to move the page to its tab.
    if (oldWidget.tab != widget.tab) _selectTab(widget.tab);
  }

  @override
  void dispose() {
    for (final controller in _scrolls.values) {
      controller.dispose();
    }
    _scrolls.clear();
    _dynamicsScroll.dispose();
    super.dispose();
  }

  String get _recommendKey => vodFeedKey(VodFeedKind.recommend);

  String get _popularKey => vodFeedKey(VodFeedKind.popular);

  /// The feed [tab] reads, or null for the tab that owns no feed.
  String? _keyOf(VodTab tab) => switch (tab) {
    VodTab.recommend => _recommendKey,
    VodTab.popular => _popularKey,
    VodTab.dynamics => null,
  };

  ScrollController _scrollOf(String key) => _scrolls.putIfAbsent(key, ScrollController.new);

  /// Loads [key]'s first page if it has none; safe to call on every visit.
  void _ensureFeed(String? key) {
    if (key == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(vodFeedProvider.notifier).open(key));
    });
  }

  void _selectTab(VodTab tab) {
    if (tab == _tab) return;
    ref.read(inlineFilterProvider(NavigationItem.vod).notifier).clear();
    setState(() => _tab = tab);
    switch (tab) {
      case VodTab.recommend:
        _ensureFeed(_recommendKey);
      case VodTab.popular:
        _ensureFeed(_popularKey);
      case VodTab.dynamics:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(ref.read(vodDynamicsProvider.notifier).open());
        });
    }
  }

  void _openVideo(VodVideo video) {
    final bvid = video.bvid ?? video.id;
    if (bvid.isEmpty) return;
    unawaited(context.push('/vod/$bvid'));
  }

  Future<void> _refreshCurrent() async {
    final tab = _tab;
    final landed = await switch (tab) {
      VodTab.recommend => ref.read(vodFeedProvider.notifier).refresh(_recommendKey),
      VodTab.popular => ref.read(vodFeedProvider.notifier).refresh(_popularKey),
      VodTab.dynamics => ref.read(vodDynamicsProvider.notifier).refresh(),
    };
    if (!landed || !mounted) return;
    // The replaced first page is a new reading, so the scroll goes with it.
    // The jump waits out the frame the refreshed wall rebuilds in: a wall
    // that held no list kept nothing to move (the popular head verb's own
    // wait-and-jump; a refused or failed ask never yanks a viewer parked
    // deep for nothing).
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final scroller = switch (tab) {
      VodTab.recommend => _scrollOf(_recommendKey),
      VodTab.popular => _scrollOf(_popularKey),
      VodTab.dynamics => _dynamicsScroll,
    };
    if (!scroller.hasClients) return;
    scroller.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(vodClientProvider, (_, _) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        switch (_tab) {
          case VodTab.recommend:
            _ensureFeed(_recommendKey);
          case VodTab.popular:
            _ensureFeed(_popularKey);
          case VodTab.dynamics:
            unawaited(ref.read(vodDynamicsProvider.notifier).open());
        }
      });
    });
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          // The 动态 tab is a post list with no card form, so it gets the
          // reload alone; the two feeds that switch between cards and rows
          // offer the switch where the viewer is looking at them.
          child: VodFeedToolbar(
            owner: NavigationItem.vod,
            tabs: DsTabs<VodTab>(
              value: _tab,
              onChanged: _selectTab,
              style: kVodFeedTabsStyle,
              semanticLabel: t.vod.home,
              tabs: [for (final tab in VodTab.values) DsTab(value: tab, label: Text(tab.label(t)))],
            ),
            showLayout: _tab != VodTab.dynamics,
            onRefresh: _refreshCurrent,
          ),
        ),
        Expanded(
          child: switch (_tab) {
            VodTab.recommend => _VodFeedView(
              key: ValueKey(_recommendKey),
              feedKey: _recommendKey,
              scrollController: _scrollOf(_recommendKey),
              onOpen: _openVideo,
            ),
            VodTab.popular => _VodFeedView(
              key: ValueKey(_popularKey),
              feedKey: _popularKey,
              scrollController: _scrollOf(_popularKey),
              onOpen: _openVideo,
            ),
            VodTab.dynamics => _VodDynamicsView(scrollController: _dynamicsScroll, onOpen: _openVideo),
          },
        ),
      ],
    );
  }
}

/// One cached browse feed as the shared card grid: every pick is one card of
/// the grid, in the same shape the live module's feeds lay out. The page keys
/// each tab's view on its feed, so a switch starts the wide pager on the new
/// feed's own first page instead of carrying the tab before it.
final class _VodFeedView extends ConsumerWidget {
  const _VodFeedView({required this.feedKey, required this.scrollController, required this.onOpen, super.key});

  final String feedKey;

  final ScrollController scrollController;
  final ValueChanged<VodVideo> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final browse = ref.watch(browseSettingsProvider);
    final feed = ref.watch(vodFeedProvider.select((feeds) => feeds[feedKey]));
    final state = feed ?? (videos: const <VodVideo>[], nextPage: 1, hasMore: true, loading: true, error: null);
    final controller = ref.read(vodFeedProvider.notifier);
    // The toolbar's word narrows each source page after it is paged, so a
    // page with no matches can still advance to the next block.
    final filter = ref.watch(inlineFilterProvider(NavigationItem.vod));
    final ranked = feedKey == vodFeedKey(VodFeedKind.popular);
    final ranks = ranked
        ? {
            for (var index = 0; index < state.videos.length; index++)
              state.videos[index].bvid ?? state.videos[index].id: index + 1,
          }
        : const <String, int>{};
    final grid = PagedCardGrid<VodVideo>(
      // The key rides the grid itself, not an outer subtree: the pager's
      // seeding and keep-page both read a PageStorageKey off the grid's own
      // `widget.key`, so a key on the wrapper restores the scroll but never
      // the page number — page-3 pixels under a page-1 pager (the
      // pgc/regions pages' shape). The toolbar's word is part of the slot:
      // it re-slices every page in place, and a deep offset held across it
      // would land inside the filtered reading unannounced (the search
      // results' slot rule).
      key: PageStorageKey('vod-feed-$feedKey-${filter ?? ''}'),
      scrollController: scrollController,
      items: state.videos,
      itemFilter: (video) => inlineFilterKeeps(filter, [video.title, ?video.uploader]),
      layout: ref.watch(browseLayoutProvider),
      // The archive row is a cover beside two text lines: a hair taller
      // than the room row so a two-line title never presses on its edge.
      listMainAxisExtent: vodVideoRowExtent(context),
      listItemBuilder: (context, video) => VodVideoRow(video: video, onOpen: () => onOpen(video)),
      infoExtent: kVodCardInfoExtent,
      crossSpacing: browse.crossSpacing,
      mainSpacing: browse.mainSpacing,
      isLoading: state.loading,
      hasMore: state.hasMore,
      onLoadMore: () => controller.loadMore(feedKey),
      // The failure's viewer line: a typed transport failure reads as
      // the network's sentence, not the diagnostic its toString wears.
      error: state.error == null ? null : vodFailureText(state.error),
      onRetry: () => controller.retry(feedKey),
      onRefresh: () => controller.refresh(feedKey),
      refreshError: state.error == null ? null : vodFailureText(state.error),
      emptyIcon: DsIcons.film,
      // A search miss and an empty browse feed are different answers, and
      // the split lives in the description like the pgc/regions/personal
      // pages': the keyword wording belongs to the description, the title
      // stays the module's plain empty word.
      emptyTitle: t.common.empty,
      emptyDescription: filter != null && state.videos.isNotEmpty
          ? t.vod.noResultsDescription
          : t.vod.feedEmptyDescription,
      itemBuilder: (context, video) => VodVideoCard(
        video: video,
        onOpen: () => onOpen(video),
        preview: true,
        rank: ranked ? ranks[video.bvid ?? video.id] : null,
      ),
    );
    return Column(
      children: [
        if (filter != null)
          InlineFilterBar(
            word: filter,
            onClear: () => ref.read(inlineFilterProvider(NavigationItem.vod).notifier).clear(),
          ),
        // keepScrollOffset restores only through a PageStorageKey on the
        // attach path (the areas page's own rule): without one the kept
        // controller re-attaches at zero and every tab switch lands the
        // viewer back at the top. The key lives on the grid above.
        Expanded(child: grid),
      ],
    );
  }
}

/// The viewer's dynamic feed: sign-in gated, cursored, read page by page.
final class _VodDynamicsView extends ConsumerStatefulWidget {
  const _VodDynamicsView({required this.scrollController, required this.onOpen});

  /// The page's own scroll for this tab: the reload-to-top reads it, the
  /// list only rides it (the feed walls' same wiring).
  final ScrollController scrollController;

  final ValueChanged<VodVideo> onOpen;

  @override
  ConsumerState<_VodDynamicsView> createState() => _VodDynamicsViewState();
}

final class _VodDynamicsViewState extends ConsumerState<_VodDynamicsView> {
  void _openPost(BuildContext context, VodDynamic post) {
    final bvid = post.bvid;
    if (bvid == null || bvid.isEmpty) return;
    unawaited(context.push('/vod/$bvid'));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(vodDynamicsProvider.notifier).open());
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final ref = this.ref;
    final inset = PageLayoutScope.insetOf(context);
    final account = ref.watch(vodAccountProvider);
    final login = account.value;
    if (account.isLoading && login == null) {
      return const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonRows(rows: 5));
    }
    if (account.hasError && login == null) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.rss),
          title: Text(t.common.loadFailed),
          description: Text(vodFailureText(account.error)),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => ref.invalidate(vodAccountProvider),
              child: Text(t.common.retry),
            ),
          ],
        ),
      );
    }
    if (login == null || !login.isLogin) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.rss),
          title: Text(t.vod.dynamicsLoginTitle),
          description: Text(t.vod.dynamicsLoginDescription),
          actions: [
            if (bilibiliWebLoginAvailable)
              DsButton(
                variant: DsButtonVariant.primary,
                onPressed: () => unawaited(showBilibiliWebLoginPage(context)),
                child: Text(t.vod.signIn),
              ),
          ],
        ),
      );
    }
    final state = ref.watch(vodDynamicsProvider);
    final controller = ref.read(vodDynamicsProvider.notifier);
    final filter = ref.watch(inlineFilterProvider(NavigationItem.vod));
    final shownPosts = [
      for (final post in state.items)
        if (inlineFilterKeeps(filter, [post.author, post.text, ?post.bvid])) post,
    ];
    Widget framed(Widget child) => Column(
      children: [
        // A refresh of a feed that still has pages also gets the top bar:
        // the tail skeleton alone sits at the list's far end and reads as
        // nothing happening (the personal page's rule).
        if (state.loading && state.items.isNotEmpty) const RefreshProgressBar(),
        if (filter != null)
          InlineFilterBar(
            word: filter,
            onClear: () => ref.read(inlineFilterProvider(NavigationItem.vod).notifier).clear(),
          ),
        Expanded(child: child),
      ],
    );
    if (state.error != null && state.items.isEmpty) {
      return framed(
        VodStatePane(
          child: DsEmptyState(
            icon: const DsIcon(DsIcons.rss),
            title: Text(t.vod.dynamicsFailed),
            description: Text(vodFailureText(state.error)),
            actions: [
              DsButton(
                variant: DsButtonVariant.secondary,
                onPressed: () => unawaited(controller.retry()),
                child: Text(t.common.retry),
              ),
            ],
          ),
        ),
      );
    }
    if (state.loading && state.items.isEmpty) {
      return framed(const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonRows(rows: 6)));
    }
    if (state.items.isEmpty) {
      return framed(
        VodStatePane(
          child: DsEmptyState(
            icon: const DsIcon(DsIcons.rss),
            title: Text(t.vod.dynamicsEmptyTitle),
            description: Text(t.vod.dynamicsEmptyDescription),
          ),
        ),
      );
    }
    final loadMore = !state.hasMore && state.error == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: DsSpace.s12),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: state.loading
                    ? const SkeletonRows(rows: 2, trailing: false)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: DsSpace.s12,
                        children: [
                          if (state.error case final failure?)
                            DsAlert(
                              status: DsStatus.danger,
                              announce: true,
                              title: Text(t.vod.dynamicsFailed),
                              description: Text(vodFailureText(failure)),
                            ),
                          DsButton(
                            variant: DsButtonVariant.secondary,
                            onPressed: () =>
                                unawaited(state.error == null ? controller.loadMore() : controller.retry()),
                            child: Text(state.error == null ? t.vod.loadMore : t.common.retry),
                          ),
                        ],
                      ),
              ),
            ),
          );
    if (shownPosts.isEmpty) {
      return Column(
        children: [
          if (state.loading && !state.hasMore && state.items.isNotEmpty) const RefreshProgressBar(),
          if (filter != null)
            InlineFilterBar(
              word: filter,
              onClear: () => ref.read(inlineFilterProvider(NavigationItem.vod).notifier).clear(),
            ),
          Expanded(
            child: VodStatePane(
              child: DsEmptyState(
                icon: const DsIcon(DsIcons.searchX),
                title: Text(t.common.empty),
                description: Text(t.vod.noResultsDescription),
              ),
            ),
          ),
          loadMore,
        ],
      );
    }
    final posts = ListView.separated(
      // The glass tab shell floats its capsule over the list's tail; the
      // scroll's last row clears it the way every other bare list here does.
      controller: widget.scrollController,
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      itemCount: shownPosts.length + 1,
      separatorBuilder: (context, index) => const SizedBox(height: DsSpace.s4),
      itemBuilder: (context, index) {
        if (index == shownPosts.length) return loadMore;
        final post = shownPosts[index];
        return VodDynamicRow(post: post, onOpen: post.bvid == null ? null : () => _openPost(context, post));
      },
    );
    // Same-page tabs keep their scroll only through a PageStorageKey (the
    // feed view above :265): without one dynamics ↔ feed ↔ dynamics lands
    // the viewer back at the top while the other tabs hold their place.
    // The toolbar's word rides along: it narrows the posts in place, so a
    // deep offset under one word is not a position under the next (the
    // feed wall's same rule).
    return framed(KeyedSubtree(key: PageStorageKey('vod-dynamics-${filter ?? ''}'), child: posts));
  }
}
