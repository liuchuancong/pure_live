import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/covers/hongguo_covers.dart' show hongguoCoverImage;
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart' show HongguoEpisode;
import 'package:pure_live/modules/hongguo/official/hongguo_comments.dart' show HongguoComment;
import 'package:pure_live/modules/hongguo/official/hongguo_public_reviews.dart' show HongguoPublicReview;
import 'package:pure_live/modules/hongguo/social/hongguo_social.dart'
    show HongguoCommentsState, HongguoPublicReviewsState;
import 'package:pure_live/modules/hongguo/social/hongguo_social_families.dart';
import 'package:pure_live/shared/shared.dart' show SectionHeader;
import 'package:pure_live/shared/utils/utils.dart' show avatarInitials;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;
import 'package:pure_live/shared/widgets/skeletons.dart' show SkeletonRows;

/// Formats an epoch timestamp (seconds or milliseconds) as a relative label.
String hongguoRelativeTime(Translations t, int created) {
  if (created <= 0) return '';
  final ms = created < 100000000000 ? created * 1000 : created;
  final at = DateTime.fromMillisecondsSinceEpoch(ms);
  final diff = DateTime.now().difference(at);
  if (diff.inSeconds < 60) return t.hongguo.timeJustNow;
  if (diff.inHours < 1) return t.hongguo.timeMinutesAgo(count: math.max(1, diff.inMinutes));
  if (diff.inDays < 1) return t.hongguo.timeHoursAgo(count: math.max(1, diff.inHours));
  if (diff.inDays < 30) return t.hongguo.timeDaysAgo(count: diff.inDays);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${at.year}-${two(at.month)}-${two(at.day)}';
}

/// Read-only Hongguo comments (第 N 集评论) and series reviews (全剧剧评):
/// - family providers cache pages/cursors per `(seriesId, episodeVid)` and per
///   `seriesId` (A -> B -> A never resets pages or flashes a skeleton);
/// - series reviews never depend on whether the viewer watched anything;
/// - renders avatar (URL or initial block), nickname, formatted `created`,
///   content, read-only 「赞 N」 text only when positive, review rating and
///   `total` — and NEVER an input box, reply button or tappable like button.
final class HongguoCommentPanel extends ConsumerStatefulWidget {
  const HongguoCommentPanel({
    required this.seriesId,
    required this.episodeVid,
    this.episodes = const [],
    this.showTitle = true,
    super.key,
  });

  /// The series whose comments/reviews are shown.
  final String seriesId;

  /// Default episode vid for the episode-comment tab (resume vid or playing
  /// vid); empty falls back to the first episode in [episodes].
  final String episodeVid;

  /// Full episode list for the episode-number label and the episode picker.
  final List<HongguoEpisode> episodes;

  /// Whether the panel prints its heading row.
  final bool showTitle;

  @override
  ConsumerState<HongguoCommentPanel> createState() => _HongguoCommentPanelState();
}

final class _HongguoCommentPanelState extends ConsumerState<HongguoCommentPanel> {
  bool _episodeTab = true;
  HongguoEpisode? _pickedEpisode;
  String _lastExternalVid = '';

  @override
  void initState() {
    super.initState();
    _lastExternalVid = widget.episodeVid;
  }

  @override
  void didUpdateWidget(HongguoCommentPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seriesId != widget.seriesId) {
      _pickedEpisode = null;
      _lastExternalVid = widget.episodeVid;
    } else if (oldWidget.episodeVid != widget.episodeVid && widget.episodeVid != _lastExternalVid) {
      // Player moved to another episode: episode comments follow the episode
      // unless the viewer manually picked a specific one just now.
      _pickedEpisode = null;
      _lastExternalVid = widget.episodeVid;
    }
  }

  HongguoEpisode? get _resolvedEpisode {
    final picked = _pickedEpisode;
    if (picked != null) {
      for (final ep in widget.episodes) {
        if (ep.vid == picked.vid) return ep;
      }
      return picked;
    }
    if (widget.episodeVid.isNotEmpty) {
      for (final ep in widget.episodes) {
        if (ep.vid == widget.episodeVid) return ep;
      }
    }
    return widget.episodes.isNotEmpty ? widget.episodes.first : null;
  }

  String get _effectiveVid => _resolvedEpisode?.vid ?? widget.episodeVid;

  Future<void> _openEpisodePicker(BuildContext context) async {
    final t = context.t;
    final episodes = widget.episodes;
    if (episodes.isEmpty) return;
    final current = _resolvedEpisode;
    final chosen = await showAppPanel<HongguoEpisode>(
      context: context,
      builder: (panelContext) => AppPanel(
        title: Text(t.hongguo.pickCommentEpisode),
        scrollable: false,
        minChildHeight: 0,
        child: SizedBox(
          height: math.min<double>(440, MediaQuery.sizeOf(panelContext).height * 0.55),
          child: ListView.builder(
            itemCount: episodes.length,
            itemBuilder: (context, index) {
              final ep = episodes[index];
              final selected = ep.vid == current?.vid;
              return DsListRow(
                title: Text(t.hongguo.episodeLabel(index: ep.index)),
                trailing: selected ? DsIcon(DsIcons.check, size: 16, color: DsTheme.colorsOf(context).accentText) : null,
                selected: selected,
                onPressed: () => Navigator.of(panelContext).pop(ep),
              );
            },
          ),
        ),
      ),
    );
    if (chosen != null && mounted) setState(() => _pickedEpisode = chosen);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final episodes = widget.episodes;
    final ep = _resolvedEpisode;
    final vid = _effectiveVid;
    final query = HongguoCommentKey(seriesId: widget.seriesId, episodeVid: vid);
    final commentState = _episodeTab && vid.isNotEmpty
        ? ref.watch(hongguoEpisodeCommentsFamilyProvider(query))
        : null;
    final reviewsState = !_episodeTab ? ref.watch(hongguoSeriesReviewsFamilyProvider(widget.seriesId)) : null;
    final total = _episodeTab
        ? (commentState?.total ?? 0)
        : (reviewsState?.data?.series.total ?? 0);
    final episodeTabLabel = ep != null ? t.hongguo.episodeCommentsTab(index: ep.index) : t.hongguo.reviewsEpisode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        if (widget.showTitle)
          SectionHeader(
            title: _episodeTab ? t.hongguo.comments : t.hongguo.seriesReviewsTab,
            count: total > 0 ? total : null,
          ),
        Wrap(
          spacing: DsSpace.s8,
          runSpacing: DsSpace.s8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DsSegmentedControl<bool>(
              value: _episodeTab,
              onChanged: (value) => setState(() => _episodeTab = value),
              semanticLabel: t.hongguo.comments,
              segments: [
                DsSegment(value: true, label: Text(episodeTabLabel)),
                DsSegment(value: false, label: Text(t.hongguo.seriesReviewsTab)),
              ],
            ),
            if (_episodeTab && episodes.length > 1)
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.listVideo, size: 14),
                onPressed: () => unawaited(_openEpisodePicker(context)),
                child: Text(ep != null ? t.hongguo.episodeLabel(index: ep.index) : t.hongguo.episodes),
              ),
          ],
        ),
        Text(
          t.hongguo.reviewsReadonlyNote,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.caption.copyWith(color: colors.textSubtle),
        ),
        if (_episodeTab && vid.isEmpty)
          Text(t.hongguo.commentsPickEpisode, style: theme.typography.caption.copyWith(color: colors.textMuted))
        else if (_episodeTab)
          _CommentsList(key: ValueKey('hg-comments-$vid'), query: query, state: commentState!)
        else
          _ReviewsList(seriesId: widget.seriesId, state: reviewsState!),
      ],
    );
  }
}

final class _CommentsList extends ConsumerWidget {
  const _CommentsList({required this.query, required this.state, super.key});

  final HongguoCommentKey query;
  final HongguoCommentsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final items = state.items;
    final notifier = ref.read(hongguoEpisodeCommentsFamilyProvider(query).notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        if (state.loading && items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: DsSpace.s8, horizontal: DsSpace.s12),
            child: SkeletonRows(rows: 4, leading: 32, trailing: false),
          ),
        if (state.error != null)
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: Text(
                  state.error!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ),
              DsButton(
                size: DsSize.sm,
                variant: DsButtonVariant.ghost,
                onPressed: () => unawaited(notifier.retry()),
                child: Text(t.common.retry),
              ),
            ],
          ),
        if (!state.loading && items.isEmpty && state.error == null)
          Text(t.hongguo.commentsEmpty, style: theme.typography.caption.copyWith(color: colors.textMuted)),
        if (items.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                _CommentTile.comment(items[i]),
                if (i < items.length - 1) const DsDivider(),
              ],
            ],
          ),
        if (state.hasMore && state.loading && items.isNotEmpty)
          const Center(child: DsSpinner(style: DsSpinnerStyle(size: 20)))
        else if (state.hasMore && items.isNotEmpty)
          Center(
            child: DsButton(
              size: DsSize.sm,
              variant: DsButtonVariant.ghost,
              onPressed: () => unawaited(notifier.loadMore()),
              child: Text(t.hongguo.loadMore),
            ),
          ),
      ],
    );
  }
}

final class _ReviewsList extends ConsumerWidget {
  const _ReviewsList({required this.seriesId, required this.state});

  final String seriesId;
  final HongguoPublicReviewsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final data = state.data;
    final reviews = data?.series.items ?? const <HongguoPublicReview>[];
    final total = data?.series.total ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        if (state.loading && data == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: DsSpace.s8, horizontal: DsSpace.s12),
            child: SkeletonRows(rows: 4, leading: 32, trailing: false),
          ),
        if (state.error != null)
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: Text(
                  state.error!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ),
              DsButton(
                size: DsSize.sm,
                variant: DsButtonVariant.ghost,
                onPressed: () => unawaited(ref.read(hongguoSeriesReviewsFamilyProvider(seriesId).notifier).retry()),
                child: Text(t.common.retry),
              ),
            ],
          ),
        if (data != null && reviews.isEmpty && state.error == null)
          Text(t.hongguo.reviewsEmpty, style: theme.typography.caption.copyWith(color: colors.textMuted)),
        if (data == null && !state.loading && state.error == null)
          Center(child: DsSpinner(semanticLabel: t.common.loading)),
        if (reviews.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < reviews.length; i++) ...[
                _CommentTile.review(reviews[i]),
                if (i < reviews.length - 1) const DsDivider(),
              ],
            ],
          ),
        if (total > 0) ...[
          const SizedBox(height: DsSpace.s4),
          Text(
            t.hongguo.reviewTotalText(total: total),
            textAlign: TextAlign.center,
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          ),
          if (reviews.isNotEmpty && total > reviews.length)
            Text(
              t.hongguo.reviewFirstPageOnlyNote(shown: reviews.length),
              textAlign: TextAlign.center,
              style: theme.typography.caption.copyWith(color: colors.textSubtle),
            ),
        ],
      ],
    );
  }
}

/// One read-only comment/review row.
final class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.id,
    required this.author,
    required this.avatar,
    required this.content,
    required this.created,
    required this.likes,
    required this.rating,
  });

  factory _CommentTile.comment(HongguoComment item) => _CommentTile(
    id: item.id,
    author: item.author,
    avatar: item.avatar,
    content: item.content,
    created: item.created,
    likes: item.likes,
    rating: 0,
  );

  factory _CommentTile.review(HongguoPublicReview item) => _CommentTile(
    id: item.id,
    author: item.author,
    avatar: item.avatar,
    content: item.content,
    created: item.created,
    likes: item.likes,
    rating: item.rating,
  );

  final String id;
  final String author;
  final String avatar;
  final String content;
  final int created;
  final int likes;
  final double rating;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final timeText = hongguoRelativeTime(t, created);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DsSpace.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s12,
        children: [
          DsAvatar(
            initials: author.isEmpty ? 'HG' : avatarInitials(author),
            image: avatar.isEmpty ? null : hongguoCoverImage(avatar, width: 72, height: 72),
            size: DsSize.sm,
            toneIndex: DsAvatar.toneFor(id),
            semanticLabel: author,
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
                        author.isEmpty ? t.hongguo.anonymousUser : author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.text,
                        ),
                      ),
                    ),
                    if (timeText.isNotEmpty)
                      Text(
                        timeText,
                        maxLines: 1,
                        style: theme.typography.caption.copyWith(color: colors.textSubtle),
                      ),
                  ],
                ),
                Text(content, style: theme.typography.body.copyWith(color: colors.text)),
                if (likes > 0 || rating > 0)
                  Wrap(
                    spacing: DsSpace.s12,
                    runSpacing: DsSpace.s4,
                    children: [
                      if (rating > 0)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: DsSpace.s3,
                          children: [
                            DsIcon(DsIcons.star, size: 12, color: colors.accentText),
                            Text(
                              rating.toStringAsFixed(1),
                              style: theme.typography.numeric(
                                theme.typography.caption.copyWith(color: colors.accentText),
                              ),
                            ),
                          ],
                        ),
                      // Pure text, never a button or tappable disc: likes are
                      // read-only figures from the platform and hidden at 0.
                      if (likes > 0)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: DsSpace.s4,
                          children: [
                            DsIcon(DsIcons.heart, size: 12, color: colors.textSubtle),
                            Text(
                              t.hongguo.likeCountReadonly(count: likes),
                              style: theme.typography.caption.copyWith(color: colors.textSubtle),
                            ),
                          ],
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
