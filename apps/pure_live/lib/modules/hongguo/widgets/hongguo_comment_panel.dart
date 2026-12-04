import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/routing/navigation/route_observer.dart' show routeObserverProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/controller/hongguo_social.dart'
    show hongguoCommentsProvider, hongguoPublicReviewsProvider;
import 'package:pure_live/modules/hongguo/official/hongguo_official.dart' show kHongguoVidPattern;
import 'package:pure_live/modules/hongguo/official/hongguo_public_reviews.dart' show HongguoPublicReview;
import 'package:pure_live/shared/shared.dart' show SectionHeader;
import 'package:pure_live/shared/utils/utils.dart' show avatarInitials;
import 'package:pure_live/shared/widgets/skeletons.dart' show SkeletonRows;

/// One episode's comments and the series' reviews, behind the reference's two
/// tabs: the list reads its next pages through the footer button, and the
/// panel itself never scrolls — the page it is docked in does.
final class HongguoCommentPanel extends ConsumerStatefulWidget {
  /// The panel for [seriesId]'s episode [episodeVid].
  const HongguoCommentPanel({required this.seriesId, required this.episodeVid, this.showTitle = true, super.key});

  /// The series the panel reads.
  final String seriesId;

  /// The episode whose comments the panel lists; empty until one is known.
  final String episodeVid;

  /// Whether the panel prints its own heading; a host that already names the
  /// area passes false.
  final bool showTitle;

  @override
  ConsumerState<HongguoCommentPanel> createState() => _HongguoCommentPanelState();
}

final class _HongguoCommentPanelState extends ConsumerState<HongguoCommentPanel> with RouteAware {
  /// Whether the list shows this episode's comments; the other tab is the
  /// series' own reviews, read off the website.
  bool _episodeTab = true;

  ModalRoute<void>? _route;
  RouteObserver<ModalRoute<void>>? _routeObserver;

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
    // The player dock also feeds these two shared providers, and it moves
    // them with every episode it plays. Uncovered again, this host asks its
    // own pair back — `open` keeps a same-pair answer without re-asking, so
    // the panel never wears another episode's list.
    final series = widget.seriesId;
    final episode = widget.episodeVid;
    if (episode.isEmpty) return;
    unawaited(ref.read(hongguoCommentsProvider.notifier).open(series, episode));
    unawaited(ref.read(hongguoPublicReviewsProvider.notifier).open(series, episode));
  }

  @override
  void dispose() {
    if (_route != null) _routeObserver?.unsubscribe(this);
    super.dispose();
  }

  /// The reference's 到底自动续读: the next page is asked as the viewer nears
  /// the bottom of a scrollable BELOW this listener. The usual dock — the
  /// page's own scroll view — sits above, whose events never come through
  /// here; the footer button in the list is the pagination that always works.
  bool _onScroll(ScrollUpdateNotification notification) {
    final metrics = notification.metrics;
    if (metrics.axis != Axis.vertical || !_episodeTab) return false;
    if (metrics.maxScrollExtent - metrics.pixels > 120) return false;
    final state = ref.read(hongguoCommentsProvider);
    // A failed page keeps its way forward but only the footer button (or the
    // failure row's retry) re-asks — scroll ticks alone must not hammer a
    // failing endpoint.
    if (state.loading || !state.hasMore || state.error != null) return false;
    unawaited(ref.read(hongguoCommentsProvider.notifier).loadMore());
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final comments = ref.watch(hongguoCommentsProvider);
    final reviews = ref.watch(hongguoPublicReviewsProvider).data;
    final title = _episodeTab ? t.hongguo.comments : t.hongguo.reviews;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        if (widget.showTitle)
          Semantics(
            header: true,
            child: SectionHeader(
              title: title,
              count: _episodeTab && comments.total > 0 ? comments.total : null,
              hint: !_episodeTab && reviews != null && reviews.rating > 0
                  ? (reviews.ratingCount > 0
                        ? '${t.hongguo.rating(score: reviews.rating.toStringAsFixed(1))} · ${t.hongguo.ratingCount(count: reviews.ratingCount)}'
                        : t.hongguo.rating(score: reviews.rating.toStringAsFixed(1)))
                  : null,
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: DsSegmentedControl<bool>(
            value: _episodeTab,
            onChanged: (value) => setState(() => _episodeTab = value),
            segments: [
              DsSegment(value: true, label: Text(t.hongguo.reviewsEpisode)),
              DsSegment(value: false, label: Text(t.hongguo.reviewsSeries)),
            ],
          ),
        ),
        NotificationListener<ScrollUpdateNotification>(
          onNotification: _onScroll,
          child: _episodeTab
              ? _CommentsList(seriesId: widget.seriesId, episodeVid: widget.episodeVid)
              : _ReviewsList(seriesId: widget.seriesId, episodeVid: widget.episodeVid),
        ),
      ],
    );
  }
}

/// The episode's own comments, paged by the server cursor, read-only.
final class _CommentsList extends ConsumerStatefulWidget {
  const _CommentsList({required this.seriesId, required this.episodeVid});

  final String seriesId;
  final String episodeVid;

  @override
  ConsumerState<_CommentsList> createState() => _CommentsListState();
}

final class _CommentsListState extends ConsumerState<_CommentsList> {
  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void didUpdateWidget(_CommentsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seriesId != widget.seriesId || oldWidget.episodeVid != widget.episodeVid) _open();
  }

  /// Reads the pair once per mount or episode change — never from `build`,
  /// where every rebuild would ask again.
  void _open() {
    final episode = widget.episodeVid;
    if (!kHongguoVidPattern.hasMatch(episode)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoCommentsProvider.notifier).open(widget.seriesId, episode));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final state = ref.watch(hongguoCommentsProvider);
    final episode = widget.episodeVid;
    final items = state.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        if (state.loading && items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: DsSpace.s8, horizontal: DsSpace.s12),
            child: SkeletonRows(rows: 4, leading: 32, trailing: false),
          ),
        // The failure names itself above whatever the list holds — with the
        // rows standing (a page that failed mid-walk) the retry here and the
        // footer button are the way forward.
        if (state.error != null)
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: Text(state.error!, style: theme.typography.caption.copyWith(color: colors.textMuted)),
              ),
              DsButton(
                size: DsSize.sm,
                variant: DsButtonVariant.ghost,
                onPressed: () => unawaited(ref.read(hongguoCommentsProvider.notifier).retry()),
                child: Text(t.common.retry),
              ),
            ],
          ),
        if (!state.loading && items.isEmpty && state.error == null && episode.isNotEmpty)
          Text(t.hongguo.commentsEmpty, style: theme.typography.caption.copyWith(color: colors.textMuted)),
        // A series never watched has no episode to read yet; a bare blank
        // block would read as a broken pane, so the tab says what it waits
        // for instead.
        if (!state.loading && items.isEmpty && state.error == null && episode.isEmpty)
          Text(t.hongguo.commentsPickEpisode, style: theme.typography.caption.copyWith(color: colors.textMuted)),
        // The rows run in their own block with no spacing of its own: each
        // row carries its vertical padding and a hairline sits between
        // neighbours, so the line keeps its breathing room on both sides —
        // the station's own comment list, one thin rule to a row.
        if (items.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: DsSpace.s12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s8,
                    children: [
                      DsAvatar(
                        initials: items[i].author.isEmpty ? 'HG' : avatarInitials(items[i].author),
                        size: DsSize.xs,
                        toneIndex: DsAvatar.toneFor(items[i].id),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: DsSpace.s3,
                          children: [
                            Row(
                              spacing: DsSpace.s8,
                              children: [
                                Expanded(
                                  child: Text(
                                    items[i].author.isEmpty ? t.hongguo.anonymousUser : items[i].author,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                                  ),
                                ),
                                DsIcon(DsIcons.heart, size: theme.sizes.iconXs, color: colors.textSubtle),
                                Text(
                                  '${items[i].likes}',
                                  style: theme.typography.numeric(
                                    theme.typography.caption.copyWith(color: colors.textSubtle),
                                  ),
                                ),
                              ],
                            ),
                            Text(items[i].content, style: theme.typography.body.copyWith(color: colors.text)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < items.length - 1) const DsDivider(),
              ],
            ],
          ),
        if (state.hasMore && state.loading)
          const Center(child: DsSpinner(style: DsSpinnerStyle(size: 20)))
        else if (state.hasMore && items.isNotEmpty)
          // The panel docks inside the page's scrollable, whose scroll
          // events never pass through this subtree — the footer button is
          // the pagination that always works, wherever the panel sits.
          Center(
            child: DsButton(
              size: DsSize.sm,
              variant: DsButtonVariant.ghost,
              onPressed: () => unawaited(ref.read(hongguoCommentsProvider.notifier).loadMore()),
              child: Text(t.hongguo.loadMore),
            ),
          ),
      ],
    );
  }
}

/// The website's public reviews — this episode's, or the series' own, per the
/// tab. No account credential goes with the ask.
final class _ReviewsList extends ConsumerStatefulWidget {
  const _ReviewsList({required this.seriesId, required this.episodeVid});

  final String seriesId;
  final String episodeVid;

  @override
  ConsumerState<_ReviewsList> createState() => _ReviewsListState();
}

final class _ReviewsListState extends ConsumerState<_ReviewsList> {
  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void didUpdateWidget(_ReviewsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seriesId != widget.seriesId || oldWidget.episodeVid != widget.episodeVid) _open();
  }

  /// Reads the pair once per mount or episode change; `build` never asks.
  void _open() {
    final episode = widget.episodeVid;
    if (!kHongguoVidPattern.hasMatch(episode)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoPublicReviewsProvider.notifier).open(widget.seriesId, episode));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final state = ref.watch(hongguoPublicReviewsProvider);
    final data = state.data;
    final reviews = data?.series.items ?? const <HongguoPublicReview>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        if (state.loading && data == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: DsSpace.s8, horizontal: DsSpace.s12),
            child: SkeletonRows(rows: 4, leading: 32, trailing: false),
          ),
        // A failed re-read keeps the rows it already holds; the failure
        // still names itself above them, with the retry beside it.
        if (state.error != null)
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: Text(state.error!, style: theme.typography.caption.copyWith(color: colors.textMuted)),
              ),
              DsButton(
                size: DsSize.sm,
                variant: DsButtonVariant.ghost,
                onPressed: () => unawaited(ref.read(hongguoPublicReviewsProvider.notifier).retry()),
                child: Text(t.common.retry),
              ),
            ],
          ),
        if (data != null && reviews.isEmpty)
          Text(t.hongguo.reviewsEmpty, style: theme.typography.caption.copyWith(color: colors.textMuted)),
        // The reviews share the comments' row language — one thin rule to a
        // row, the row carrying its own padding — where each review used to
        // sit in its own card; a page speaking one list keeps its rhythm.
        if (reviews.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < reviews.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: DsSpace.s12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s12,
                    children: [
                      DsAvatar(
                        initials: reviews[i].author.isEmpty ? 'HG' : avatarInitials(reviews[i].author),
                        size: DsSize.sm,
                        toneIndex: DsAvatar.toneFor(reviews[i].id),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: DsSpace.s4,
                          children: [
                            Row(
                              spacing: DsSpace.s8,
                              children: [
                                Expanded(
                                  child: Text(
                                    reviews[i].author.isEmpty ? t.hongguo.anonymousUser : reviews[i].author,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.typography.caption.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: colors.text,
                                    ),
                                  ),
                                ),
                                if (reviews[i].rating > 0)
                                  Text(
                                    reviews[i].rating.toStringAsFixed(1),
                                    style: theme.typography.numeric(
                                      theme.typography.caption.copyWith(color: colors.textSubtle),
                                    ),
                                  ),
                                DsIcon(DsIcons.heart, size: theme.sizes.iconXs, color: colors.textSubtle),
                                Text(
                                  '${reviews[i].likes}',
                                  style: theme.typography.numeric(
                                    theme.typography.caption.copyWith(color: colors.textSubtle),
                                  ),
                                ),
                              ],
                            ),
                            Text(reviews[i].content, style: theme.typography.body.copyWith(color: colors.text)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < reviews.length - 1) const DsDivider(),
              ],
            ],
          ),
      ],
    );
  }
}
