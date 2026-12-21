import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart' show PageHeadActionsScope;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/huya/video/huya_video.dart';
import 'package:pure_live/modules/huya/widgets/huya_widgets.dart';
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show vodWatchStamp;
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

/// The station's three surfaces: its home shelves, the channel listings and
/// the ranking boards.
enum HuyaView {
  /// The home's shelves.
  home,

  /// The channel directory.
  channels,

  /// The boards.
  rank;

  /// The menu entry that opens this view: the rail's row the page stands in
  /// for, and the owner the shell shows this page's verbs under.
  NavigationItem get entry => switch (this) {
    HuyaView.home => NavigationItem.huyaHome,
    HuyaView.channels => NavigationItem.huyaChannels,
    HuyaView.rank => NavigationItem.huyaRank,
  };
}

/// The station's own page: its shelves, its channel listings and its boards,
/// with the shell's search field answering over whichever is on screen.
///
/// Every view wears the app's one page head — the title, the facts beside
/// it and the view's verbs at the end — and a narrow page hands the verbs to
/// the shell's head under the entry that opened it, the live module's rule.
final class HuyaVideoPage extends ConsumerStatefulWidget {
  /// The station's page, opening on [view].
  const HuyaVideoPage({this.view = HuyaView.home, super.key});

  /// The view the page opens on.
  final HuyaView view;

  @override
  ConsumerState<HuyaVideoPage> createState() => _HuyaVideoPageState();
}

final class _HuyaVideoPageState extends ConsumerState<HuyaVideoPage> {
  late HuyaView _view = widget.view;
  final Map<HuyaView, ScrollController> _scrolls = {};

  @override
  void didUpdateWidget(HuyaVideoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The shell keeps this state while the rail moves between the module's
    // entries, so a new entry moves the page to its view.
    if (widget.view != _view) setState(() => _view = widget.view);
  }

  @override
  void dispose() {
    for (final controller in _scrolls.values) {
      controller.dispose();
    }
    _scrolls.clear();
    super.dispose();
  }

  ScrollController _scrollOf(HuyaView view) => _scrolls.putIfAbsent(view, ScrollController.new);

  void _openVideo(String id) {
    if (id.isEmpty) return;
    unawaited(context.push('/huya/$id'));
  }

  @override
  Widget build(BuildContext context) {
    return switch (_view) {
      HuyaView.home => _HomeView(
        entry: HuyaView.home.entry,
        scrollController: _scrollOf(HuyaView.home),
        onOpen: _openVideo,
      ),
      HuyaView.channels => _ChannelsView(
        entry: HuyaView.channels.entry,
        scrollController: _scrollOf(HuyaView.channels),
        onOpen: _openVideo,
      ),
      HuyaView.rank => _RankView(
        entry: HuyaView.rank.entry,
        scrollController: _scrollOf(HuyaView.rank),
        onOpen: _openVideo,
      ),
    };
  }
}

/// The head row a view wears: the title, the facts beside it and the verbs
/// at the end — a narrow page publishes the verbs to the shell's head and
/// answers with nothing, the live module's rule.
Widget _viewHead(
  BuildContext context,
  WidgetRef ref, {
  required NavigationItem entry,
  required String title,
  required List<Widget> actions,
  String? description,
}) {
  if (PageLayoutScope.isNarrow(context)) {
    return PageHeadActionsScope(owner: entry, actions: actions, child: const SizedBox.shrink());
  }
  final inset = PageLayoutScope.insetOf(context);
  return Padding(
    padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s4),
    child: ModulePageHead(title: title, description: description, actions: actions),
  );
}

/// The station's home: a 专区 bar over one card feed — the module's 热门,
/// read the way the live module reads its popular page. 推荐 is the
/// station's recommended videos merged with its shelves; a 专区 narrows the
/// feed to that shelf, and that shelf's own listing pages on from the same
/// walk the channel directory caches, so the feed keeps growing instead of
/// stopping at the home answer.
final class _HomeView extends ConsumerStatefulWidget {
  const _HomeView({required this.entry, required this.scrollController, required this.onOpen});

  final NavigationItem entry;
  final ScrollController scrollController;
  final ValueChanged<String> onOpen;

  @override
  ConsumerState<_HomeView> createState() => _HomeViewState();
}

final class _HomeViewState extends ConsumerState<_HomeView> {
  /// The selected 专区's index; null is 推荐, the whole home feed.
  int? _shelf;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    // An exchange that came back empty-handed gets its word: the button
    // stops spinning either way, and without this the click reads as dead.
    ref.listen(huyaBatchProvider, (previous, next) {
      final failure = next.error;
      if (failure == null || identical(failure, previous?.error)) return;
      // The sibling listen below owns the same gate: a listen removed in
      // the same frame as its fire still sees a context on its way out.
      if (!mounted) return;
      showDsToast(
        context: context,
        title: t.huya.exchangeFailed,
        description: vodFailureText(failure),
        status: DsStatus.danger,
      );
    });
    // The chosen shelf's own walk says it failed: the home rows keep the
    // shelf readable, so without this word the feed just stops offering
    // more and the refusal stays invisible.
    ref.listen(huyaBrowseProvider, (previous, next) {
      final request = _request;
      if (request == null) return;
      final failure = next.listingFor(request).error;
      if (failure == null || identical(failure, previous?.listingFor(request).error)) return;
      if (!mounted) return;
      showDsToast(
        context: context,
        title: t.huya.listingFailed,
        description: vodFailureText(failure),
        status: DsStatus.danger,
      );
    });
    final state = ref.watch(huyaVideoHomeProvider);
    final controller = ref.read(huyaVideoHomeProvider.notifier);
    final batch = ref.watch(huyaBatchProvider);
    final batchController = ref.read(huyaBatchProvider.notifier);
    final browse = ref.watch(huyaBrowseProvider);
    final browseController = ref.read(huyaBrowseProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // A failure already on the wall is the pane's own answer: re-asking
      // from every failure rebuild would pump one request per round-trip
      // with the source down, error and skeleton trading places forever.
      // The pane's retry verb is the deliberate way back.
      if (state.error != null) return;
      unawaited(controller.open());
      // The chosen shelf's listing primes with the browse walk, so the feed's
      // load-more answers from the first reached row.
      if (_request case final request?) {
        unawaited(browseController.openListing(request));
      }
    });
    final home = state.home;
    final shelves = home?.shelves ?? const <HuyaVideoShelf>[];
    final selected = (_shelf != null && _shelf! >= 0 && _shelf! < shelves.length) ? _shelf : null;
    final shelf = selected == null ? null : shelves[selected];
    final request = shelf == null || shelf.channelId.isEmpty
        ? null
        : HuyaListRequest(channelId: shelf.channelId, setId: shelf.setId, order: HuyaVideoOrder.hot);
    _request = request;
    final (:videos, :hasMore, :onLoadMore) = _feedOf(
      home: home,
      shelf: shelf,
      request: request,
      batch: batch,
      browse: browse,
      browseController: browseController,
    );
    // The toolbar's word narrows the loaded videos in place - the live
    // module's list pages' way; the shelf's own walk is not re-asked. The
    // three views (推荐, 专区, 排行) share the one grid, and each reads its
    // own slot.
    final filter = ref.watch(inlineFilterProvider(NavigationItem.huyaHome));
    final shown = [
      for (final video in videos)
        if (inlineFilterKeeps(filter, [video.title, video.uploaderName])) video,
    ];

    // The pull and the head verb move the feed on screen: a 专区's rows
    // walk the browse listing, so its first page reloads beside the home
    // merge — a refresh that only re-reads the home answer would leave the
    // walked feed exactly as it stood.
    Future<void> refreshFeed() async {
      // 换一批 pins the feed to its one batch (no walk behind it): left
      // standing, the re-read below would redraw the very same page. The
      // refresh hands the feed back to the listing it re-walks; an exchange
      // still in flight discards itself against the emptied keys.
      batchController.reset();
      final homeLanded = await controller.refresh();
      final listing = request;
      final listingLanded = listing == null || await browseController.refreshListing(listing);
      // A replaced wall is a new reading: the scroll goes with it. A failed
      // ask draws its own error face and the viewer keeps their place (the
      // pgc page's reload-to-top rule).
      if (!mounted || !homeLanded || !listingLanded) return;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final scroller = widget.scrollController;
      if (!scroller.hasClients) return;
      scroller.jumpTo(0);
    }

    final refresh = DsTooltip(
      message: t.common.refresh,
      excludeFromSemantics: true,
      child: DsButton.icon(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.common.refresh,
        onPressed: () => unawaited(refreshFeed()),
        icon: const DsIcon(DsIcons.refreshCw, size: 16),
      ),
    );
    final actions = <Widget>[
      // 换一批 belongs to a 专区 with a channel: 推荐 has none to draw a
      // batch from.
      if (shelf != null && shelf.channelId.isNotEmpty)
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          loading: batch.loading,
          onPressed: batch.loading
              ? null
              // The feed stands on the listing's primed first page when it
              // has rows: the first press starts past it, so the spinner
              // never hands back what the viewer is already looking at.
              : () => unawaited(
                  batchController.exchange(
                    channelId: shelf.channelId,
                    setId: shelf.setId,
                    skipShownPage: videos.isNotEmpty,
                  ),
                ),
          leading: const DsIcon(DsIcons.shuffle, size: 15),
          child: Text(t.huya.exchange),
        ),
      refresh,
    ];
    final description = shelf == null
        ? (shown.isEmpty && videos.isNotEmpty ? null : t.huya.headVideos(count: shown.length))
        : '${shelf.title} · ${t.huya.headVideos(count: videos.length)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _viewHead(context, ref, entry: widget.entry, title: t.huya.home, description: description, actions: actions),
        if (shelves.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(
              PageLayoutScope.insetOf(context),
              DsSpace.s4,
              PageLayoutScope.insetOf(context),
              DsSpace.s8,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: DsTopNav<int>(
                value: selected ?? -1,
                items: [
                  DsTopNavItem(value: -1, label: Text(t.huya.recommend)),
                  for (final (index, item) in shelves.indexed) DsTopNavItem(value: index, label: Text(item.title)),
                ],
                onChanged: (value) => setState(() => _shelf = value < 0 ? null : value),
              ),
            ),
          ),
        if (filter != null)
          InlineFilterBar(
            word: filter,
            onClear: () => ref.read(inlineFilterProvider(NavigationItem.huyaHome).notifier).clear(),
          ),
        Expanded(
          child: HuyaVideoGrid(
            scrollController: widget.scrollController,
            preview: true,
            // One feed one grid: a shelf switch is a new feed (fresh pager,
            // top of its own scroll), the areas page's own rule.
            // The toolbar's word is part of the slot: the word narrows the
            // rows in place, and a deep offset held across it would land
            // inside the filtered reading with no word of the move (the
            // search results' slot rule, the popular inline wall's shape).
            storageKey: 'huya-home-${selected ?? -1}-${filter ?? ''}',
            videos: shown,
            loading:
                state.loading ||
                (home == null && state.error == null) ||
                (batch.loading && videos.isEmpty) ||
                (request != null && browse.listingFor(request).loading && videos.isEmpty),
            hasMore: hasMore,
            onLoadMore: onLoadMore,
            onOpen: widget.onOpen,
            error: vodFailureText(state.error),
            onRetry: () => unawaited(controller.refresh()),
            onRefresh: refreshFeed,
            // The word splits: a feed with rows the filter removed is not
            // an empty home — that difference is the whole sentence.
            emptyTitle: filter != null && videos.isNotEmpty && shown.isEmpty ? t.huya.filterNoMatch : t.huya.homeEmpty,
          ),
        ),
      ],
    );
  }

  /// The chosen shelf's listing request, kept for the post-frame prime.
  HuyaListRequest? _request;

  /// What the feed shows for the shelf on screen: the 推荐 merge, a walked
  /// listing, a fresh 换一批 batch, or the home answer's own rows until the
  /// listing lands — with the walk the grid may go on with.
  ({List<HuyaVideo> videos, bool hasMore, Future<void> Function() onLoadMore}) _feedOf({
    required HuyaVideoHome? home,
    required HuyaVideoShelf? shelf,
    required HuyaListRequest? request,
    required HuyaBatchState batch,
    required HuyaBrowseState browse,
    required HuyaBrowseController browseController,
  }) {
    Future<void> idle() async {}
    if (shelf == null) {
      final seen = <String>{};
      return (
        videos: <HuyaVideo>[
          if (home != null)
            for (final video in [...home.recommended, for (final item in home.shelves) ...item.videos])
              if (seen.add(video.id)) video,
        ],
        hasMore: false,
        onLoadMore: idle,
      );
    }
    if (request case final listing?) {
      final walked = browse.listingFor(listing);
      // Two shelves can share a channel: the batch identity includes the
      // shelf, or one 专区 would show another's swapped feed.
      if (batch.channelId == shelf.channelId && batch.setId == shelf.setId && batch.videos.isNotEmpty) {
        // 换一批 swapped the feed for one fresh page: a single-batch answer
        // has no walk behind it.
        return (videos: batch.videos, hasMore: false, onLoadMore: idle);
      }
      if (walked.videos.isNotEmpty) {
        return (
          videos: walked.videos,
          hasMore: walked.hasMore,
          onLoadMore: () => browseController.loadListing(listing),
        );
      }
      // A listing that came back settled with no rows — refused, or an
      // empty success — stands down: the home rows keep the shelf readable,
      // but a feed that claims more and never loads it is a dead end (the
      // pager would show a page the loader refuses for good). The failure
      // is said by the toast, an empty answer by nothing.
      if (walked.loaded) {
        return (videos: shelf.videos, hasMore: false, onLoadMore: idle);
      }
      // The home answer's own rows stand in until the listing lands.
      return (videos: shelf.videos, hasMore: true, onLoadMore: () => browseController.openListing(listing));
    }
    return (videos: shelf.videos, hasMore: false, onLoadMore: idle);
  }
}

/// The channel and rank head verbs' reload: a replaced first page is a new
/// reading, so the scroll goes with it — a refused or failed ask moves
/// nothing (the vod pgc page's own wait-and-jump, the mounted gates and
/// all).
Future<void> _refreshToTop(BuildContext context, Future<bool> Function() refresh, ScrollController scroller) async {
  final landed = await refresh();
  if (!landed || !context.mounted) return;
  await WidgetsBinding.instance.endOfFrame;
  if (!context.mounted) return;
  if (!scroller.hasClients) return;
  scroller.jumpTo(0);
}

/// The station's listings: the group strip, the group's own channels and the
/// order, over the paged card grid.
final class _ChannelsView extends ConsumerWidget {
  const _ChannelsView({required this.entry, required this.scrollController, required this.onOpen});

  final NavigationItem entry;
  final ScrollController scrollController;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final state = ref.watch(huyaBrowseProvider);
    final controller = ref.read(huyaBrowseProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      // A standing groups failure is the pane's answer; the retry verb
      // re-asks. Re-firing from every rebuild would pump the source forever.
      if (state.groups.isEmpty && state.error != null) return;
      unawaited(controller.open());
    });
    if (state.groups.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _viewHead(context, ref, entry: entry, title: t.huya.channels, actions: const []),
          Expanded(
            child: state.groupsLoaded && !state.groupsLoading && state.error == null
                ? Center(
                    child: DsEmptyState(
                      icon: const DsIcon(DsIcons.clapperboardPlay),
                      title: Text(t.huya.homeEmpty),
                      description: Text(t.huya.homeEmptyDesc),
                    ),
                  )
                : HuyaLoadPanes(
                    loading: state.groupsLoading || !state.groupsLoaded,
                    error: vodFailureText(state.error),
                    onRetry: () => unawaited(controller.open()),
                  ),
          ),
        ],
      );
    }
    final group = state.groups.where((group) => group.setId == state.groupId).firstOrNull ?? state.groups.first;
    final channel = group.channels.where((item) => item.id == state.channelId).firstOrNull;
    final list = state.current;
    // The toolbar's word narrows the loaded rows in place, the home view's
    // rule — and this view reads its own slot. The three views used to
    // share the home's: a word typed over 专区 narrowed nothing here and
    // waited on the home wall instead, where it surfaced unasked.
    final filter = ref.watch(inlineFilterProvider(entry));
    final shown = [
      for (final video in list.videos)
        if (inlineFilterKeeps(filter, [video.title, video.uploaderName])) video,
    ];
    final facts = [
      group.title,
      if (channel != null && channel.id != kHuyaAllChannelId) channel.name,
      huyaOrderLabel(t, state.order),
    ].join(' · ');
    final refresh = DsTooltip(
      message: t.common.refresh,
      excludeFromSemantics: true,
      child: DsButton.icon(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.common.refresh,
        onPressed: () => unawaited(_refreshToTop(context, controller.refresh, scrollController)),
        icon: const DsIcon(DsIcons.refreshCw, size: 16),
      ),
    );
    final order = DsSegmentedControl<HuyaVideoOrder>(
      value: state.order,
      semanticLabel: t.huya.sort,
      segments: [
        for (final order in HuyaVideoOrder.values) DsSegment(value: order, label: Text(huyaOrderLabel(t, order))),
      ],
      onChanged: (order) => unawaited(controller.selectOrder(order)),
    );
    final channelStrip = ShaderMask(
      // The strip's end fades under the order control beside it. A dstIn
      // mask reads only the shader's alpha — the whites here are the mask
      // idiom's constant, not theme ink.
      shaderCallback: (bounds) => const LinearGradient(
        begin: AlignmentDirectional.centerStart,
        end: AlignmentDirectional.centerEnd,
        colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
        stops: [0.0, 0.92, 1.0],
      ).createShader(bounds),
      blendMode: BlendMode.dstIn,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.only(end: DsSpace.s20),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s8,
          children: [
            for (final channel in group.channels)
              DsChip(
                label: Text(channel.name),
                selected:
                    channel.id == state.channelId && (channel.id != kHuyaAllChannelId || state.setId == group.setId),
                onChanged: (on) {
                  if (on) unawaited(controller.selectChannel(group, channel));
                },
              ),
          ],
        ),
      ),
    );
    // One toolbar line while the window pays for it — the channels narrowing
    // and the order beside it; under the toolbar width the two stack, the
    // live module's own rule.
    final toolbar = PageLayoutScope.isNarrow(context)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              channelStrip,
              Align(alignment: AlignmentDirectional.centerEnd, child: order),
            ],
          )
        : Row(
            spacing: DsSpace.s12,
            children: [
              Expanded(child: channelStrip),
              order,
            ],
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _viewHead(
          context,
          ref,
          entry: entry,
          title: t.huya.channels,
          description: '$facts · ${t.huya.headVideos(count: shown.length)}',
          actions: [refresh],
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, 0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: DsTopNav<int>(
              value: group.setId,
              items: [for (final item in state.groups) DsTopNavItem(value: item.setId, label: Text(item.title))],
              onChanged: (setId) {
                final next = state.groups.where((item) => item.setId == setId).firstOrNull;
                if (next != null) unawaited(controller.selectGroup(next));
              },
            ),
          ),
        ),
        Padding(padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, 0), child: toolbar),
        if (filter != null)
          InlineFilterBar(word: filter, onClear: () => ref.read(inlineFilterProvider(entry).notifier).clear()),
        Expanded(
          child: HuyaVideoGrid(
            scrollController: scrollController,
            // A channel, a stand or an order is a new feed: the pager and
            // the scroll start over (the areas page's own rule). The word is
            // part of the slot with them — a deep offset held across a
            // narrowed reading would land inside rows it never named.
            storageKey: 'huya-channels-${state.groupId}-${state.channelId}-${state.order.name}-${filter ?? ''}',
            preview: true,
            videos: shown,
            loading: list.loading,
            hasMore: list.hasMore,
            onLoadMore: controller.loadMore,
            onOpen: onOpen,
            error: vodFailureText(list.error),
            onRetry: () => unawaited(controller.refresh()),
            onRefresh: controller.refresh,
            emptyDescription: t.huya.emptyDescription,
          ),
        ),
      ],
    );
  }
}

/// The station's boards: one strip of boards over the ranked grid.
final class _RankView extends ConsumerWidget {
  const _RankView({required this.entry, required this.scrollController, required this.onOpen});

  final NavigationItem entry;
  final ScrollController scrollController;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final state = ref.watch(huyaRankProvider);
    final controller = ref.read(huyaRankProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      // A standing failure (boards or the videos under them) is the pane's
      // answer; the retry verb re-asks. Re-firing from every rebuild would
      // pump the source forever.
      if (state.error != null) return;
      unawaited(controller.open());
    });
    if (state.boards.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _viewHead(context, ref, entry: entry, title: t.huya.rank, actions: const []),
          Expanded(
            child: HuyaLoadPanes(
              // The boards' ask waits out the first frame (`open()` runs
              // post-frame), so "never asked yet" rides the loading term —
              // the settled-empty pane would flash for one frame otherwise
              // (_ChannelsView's `groupsLoaded` shares the shape).
              loading: state.loading || !state.boardsLoaded,
              error: vodFailureText(state.error),
              // A failed boards ask keeps the flag down, so the retry rides
              // open() again; settled-empty boards never reach a rank ask,
              // and their face is the settled-empty pane with nothing to
              // retry (the browse groups' own rule).
              onRetry: () => unawaited(state.boardsLoaded ? controller.refresh() : controller.open()),
            ),
          ),
        ],
      );
    }
    final refresh = DsTooltip(
      message: t.common.refresh,
      excludeFromSemantics: true,
      child: DsButton.icon(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.common.refresh,
        onPressed: () => unawaited(_refreshToTop(context, controller.refresh, scrollController)),
        icon: const DsIcon(DsIcons.refreshCw, size: 16),
      ),
    );
    final updated = state.updatedAt;
    // This view's own slot, the channels view's rule: the word narrows the
    // board's loaded rows in place.
    final filter = ref.watch(inlineFilterProvider(entry));
    final shown = [
      for (final video in state.videos)
        if (inlineFilterKeeps(filter, [video.title, video.uploaderName])) video,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _viewHead(
          context,
          ref,
          entry: entry,
          title: t.huya.rank,
          description: updated == null ? null : t.huya.rankUpdated(time: _stamp(updated)),
          actions: [refresh],
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, 0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: DsTopNav<String>(
              value: state.boardId,
              items: [for (final board in state.boards) DsTopNavItem(value: board.id, label: Text(board.name))],
              onChanged: (id) => unawaited(controller.select(id)),
            ),
          ),
        ),
        if (filter != null)
          InlineFilterBar(word: filter, onClear: () => ref.read(inlineFilterProvider(entry).notifier).clear()),
        Expanded(
          child: HuyaVideoGrid(
            scrollController: scrollController,
            // A board is a new feed: the pager and the scroll start over —
            // the word with it.
            storageKey: 'huya-rank-${state.boardId}-${filter ?? ''}',
            preview: true,
            videos: shown,
            loading: state.loading,
            hasMore: state.hasMore,
            onLoadMore: controller.loadMore,
            onOpen: onOpen,
            error: vodFailureText(state.error),
            onRetry: () => unawaited(controller.refresh()),
            onRefresh: controller.refresh,
            ranked: true,
            // The board is the feed's own answer: the plain empty word
            // alone reads as the page having no rows to give.
            emptyDescription: t.huya.rankEmpty,
          ),
        ),
      ],
    );
  }
}

/// One order's words.
String huyaOrderLabel(Translations t, HuyaVideoOrder order) => switch (order) {
  HuyaVideoOrder.hot => t.huya.orderHot,
  HuyaVideoOrder.new_ => t.huya.orderNew,
  HuyaVideoOrder.most => t.huya.orderMost,
};

/// A wall clock the station prints, as the board's own line reads it: the
/// shared date, the clock beside it.
String _stamp(DateTime time) => vodWatchStamp(time, namedDay: false);
