import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pure_live/app/app.dart' show RouteNames;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/app/routing/navigation/route_observer.dart' show routeObserverProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/hongguo/account/hongguo_account_state.dart'
    show hongguoAccountFavoritesProvider, hongguoAccountProvider, hongguoReservationsProvider;
import 'package:pure_live/modules/hongguo/covers/hongguo_covers.dart';
import 'package:pure_live/modules/hongguo/feeds/hongguo_series_detail.dart'
    show
        hongguoSeriesDetailProvider,
        hongguoSeriesRailWidthProvider,
        kHongguoSeriesRailDefault,
        kHongguoSeriesRailMax,
        kHongguoSeriesRailMin,
        kHongguoSeriesRailStageFloor;
import 'package:pure_live/modules/hongguo/library/hongguo_library.dart';
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart';
import 'package:pure_live/modules/hongguo/official/hongguo_account.dart' show HongguoCredentials;
import 'package:pure_live/modules/hongguo/official/hongguo_official.dart' show kHongguoSite;
import 'package:pure_live/modules/hongguo/official/hongguo_related.dart' show HongguoRelatedWork;
import 'package:pure_live/modules/hongguo/social/hongguo_social.dart'
    show hongguoRelatedClientProvider, hongguoRelatedProvider;
import 'package:pure_live/modules/hongguo/widgets/hongguo_card_menu.dart' show HongguoCardMenu;
import 'package:pure_live/modules/hongguo/widgets/hongguo_comment_panel.dart' show HongguoCommentPanel;
import 'package:pure_live/modules/hongguo/widgets/hongguo_episode_shelf.dart'
    show HongguoEpisodeList, HongguoEpisodeShelf;
import 'package:pure_live/modules/hongguo/widgets/hongguo_widgets.dart'
    show HongguoProgressStripe, HongguoSeriesCard, HongguoShelf, hongguoDurationText;
import 'package:pure_live/modules/live/room/page/layout/chat_splitter.dart' show ChatSplitter;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show VodRailDoor;
import 'package:pure_live/shared/shared.dart';

/// One series' page: the series' own head, the episode shelf, its reviews and
/// related works.
///
/// The picture itself lives on its own page (`RouteNames.hongguoPlayer`), so
/// this page never holds a player handle: it reads the shelf's checkpoint,
/// offers it, and hands the chosen episode over.
final class HongguoSeriesPage extends ConsumerStatefulWidget {
  /// The series behind [seriesId].
  const HongguoSeriesPage({required this.seriesId, super.key});

  /// The series' id.
  final String seriesId;

  @override
  ConsumerState<HongguoSeriesPage> createState() => _HongguoSeriesPageState();
}

final class _HongguoSeriesPageState extends ConsumerState<HongguoSeriesPage> {
  /// Whether the episodes rail stands open on a wide window; a folded rail
  /// leaves the upright door at the reading column's end edge.
  bool _railOpen = true;

  /// The rail's two seats: folding hands the keyboard to the upright door,
  /// opening hands it to the fold button — the season page's own handover.
  final FocusNode _railDoorFocus = FocusNode(debugLabel: 'hongguo-series-rail-door');
  final FocusNode _railCloseFocus = FocusNode(debugLabel: 'hongguo-series-rail-close');

  @override
  void dispose() {
    _railDoorFocus.dispose();
    _railCloseFocus.dispose();
    super.dispose();
  }

  void _setRailOpen(bool open) {
    if (_railOpen == open) return;
    setState(() => _railOpen = open);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) (open ? _railCloseFocus : _railDoorFocus).requestFocus();
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoSeriesDetailProvider(widget.seriesId).notifier).open());
    });
  }

  /// The checkpoint the shelf holds for this series, when one is worth
  /// resuming — a finished series keeps its row but is not resumed.
  HongguoWatchProgress? _checkpoint() {
    final row = ref.watch(hongguoLibraryProvider).progressOf(widget.seriesId);
    if (row == null || row.completed || row.positionMs <= 0) return null;
    return row;
  }

  /// The detail's episode at the checkpoint, matched by vid then by index.
  HongguoEpisode? _resumeEpisode(HongguoSeriesDetail detail, HongguoWatchProgress? row) {
    if (row == null) return null;
    final episodes = detail.episodes;
    if (episodes.isEmpty) return null;
    if (row.episodeVid.isNotEmpty) {
      final byVid = episodes.where((episode) => episode.vid == row.episodeVid);
      if (byVid.isNotEmpty) return byVid.first;
    }
    final byIndex = episodes.where((episode) => episode.index == row.episodeIndex);
    return byIndex.isEmpty ? null : byIndex.first;
  }

  /// Pushes the player at [episode]; the checkpoint passed as `row` rides
  /// along only for the episode it was written on, as the head asks for one
  /// and the shelf for another.
  void _play(HongguoSeriesDetail detail, HongguoEpisode? episode, {HongguoWatchProgress? row}) {
    // The page's own doors all check `hasEpisode` first; the entry itself
    // holds the same line, so a future caller cannot crash on `.first`.
    if (detail.episodes.isEmpty) return;
    final chosen = episode ?? _resumeEpisode(detail, row) ?? detail.episodes.first;
    final resume = row != null && row.episodeVid == chosen.vid ? row.positionMs / 1000 : null;
    unawaited(context.push(RouteNames.hongguoPlayerFor(widget.seriesId, vid: chosen.vid, resumeSeconds: resume)));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final state = ref.watch(hongguoSeriesDetailProvider(widget.seriesId));
    final detail = state.detail;
    return PageSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: detail?.meta.title ?? t.hongguo.opening),
          Expanded(
            child: state.loading && detail == null
                // The shelf's silhouette while the detail reads, not a bare
                // spinner that reads as a stall. The gutter is the page's own
                // (`insetOf`): the loaded body answers the shell's published
                // inset, and a skeleton on a deeper local guess would shift
                // the left edge the moment the rows land.
                ? const _SeriesSkeleton()
                : state.error != null && detail == null
                ? Center(
                    child: DsEmptyState(
                      icon: const DsIcon(DsIcons.cloudOff),
                      title: Text(t.hongguo.loadFailed),
                      description: Text(state.error!),
                      actions: [
                        DsButton(
                          onPressed: () =>
                              unawaited(ref.read(hongguoSeriesDetailProvider(widget.seriesId).notifier).retry()),
                          child: Text(t.common.retry),
                        ),
                      ],
                    ),
                  )
                : _body(context, detail, t),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, HongguoSeriesDetail? detail, Translations t) {
    if (detail == null) return const SizedBox.shrink();
    final row = _checkpoint();
    final resume = _resumeEpisode(detail, row);
    final episodeVid = resume?.vid ?? '';
    final comments = HongguoCommentPanel(seriesId: widget.seriesId, episodeVid: episodeVid);
    final related = _RelatedSection(seriesId: widget.seriesId);
    final device = ref.watch(adaptiveDeviceProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = PlaybackLayout.fromFacts(
          facts: AdaptiveLayoutScope.of(context),
          device: device,
          containerSize: constraints.biggest,
        );
        final head = HongguoSeriesHead(
          detail: detail,
          seriesId: widget.seriesId,
          posterWidth: LiveWindow.isCompact(constraints.maxWidth) ? 116 : 200,
          onPlay: ({resume = false, episode}) => _play(detail, episode, row: resume ? row : null),
        );
        // A wide window splits at the episodes: the head, the related works
        // and the comments keep the reading column — the words a viewer
        // reads top to bottom — and the whole series' episode ladder hangs
        // in its own rail beside them, the season page's episodes-in-rail
        // shape. A narrower window keeps the one reading column, the shelf
        // in the flow.
        if (layout.containerClass != PlaybackWindowClass.wide) {
          final side = PageLayoutScope.insetOf(context);
          return SingleChildScrollView(
            // The bottom padding pays the gesture bar's own inset: a pushed
            // route gets no shell bottom safety, so the last comment row would
            // otherwise sit under it.
            padding: EdgeInsets.fromLTRB(side, DsSpace.s12, side, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: kPlaybackColumnMaxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s16,
                  children: [
                    head,
                    // The one rule the season page draws: between the head and
                    // everything that follows it.
                    const DsDivider(),
                    HongguoEpisodeShelf(
                      detail: detail,
                      current: resume,
                      onOpen: (episode) => _play(detail, episode, row: row),
                    ),
                    related,
                    comments,
                  ],
                ),
              ),
            ),
          );
        }
        final railMax = (constraints.maxWidth - kHongguoSeriesRailStageFloor).clamp(
          kHongguoSeriesRailMin,
          kHongguoSeriesRailMax,
        );
        final railWidth = ref.watch(hongguoSeriesRailWidthProvider).clamp(kHongguoSeriesRailMin, railMax);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                children: [
                  SingleChildScrollView(
                    key: const PageStorageKey('hongguo-series-body'),
                    padding: EdgeInsets.fromLTRB(
                      PageLayoutScope.insetOf(context),
                      DsSpace.s12,
                      DsSpace.s16,
                      DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: kPlaybackColumnMaxWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: DsSpace.s16,
                        children: [head, const DsDivider(), related, comments],
                      ),
                    ),
                  ),
                  if (!_railOpen)
                    VodRailDoor(label: t.hongguo.episodes, focusNode: _railDoorFocus, onOpen: () => _setRailOpen(true)),
                ],
              ),
            ),
            if (_railOpen) ...[
              ChatSplitter(
                width: railWidth,
                minWidth: kHongguoSeriesRailMin,
                maxWidth: railMax,
                onResize: ref.read(hongguoSeriesRailWidthProvider.notifier).preview,
                onResizeEnd: (value) => unawaited(ref.read(hongguoSeriesRailWidthProvider.notifier).set(value)),
                onReset: () =>
                    unawaited(ref.read(hongguoSeriesRailWidthProvider.notifier).set(kHongguoSeriesRailDefault)),
                label: t.hongguo.episodes,
              ),
              SizedBox(
                width: railWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s8, DsSpace.s8, 0),
                      child: Row(
                        children: [
                          const Spacer(),
                          DsTooltip(
                            message: t.common.previewCollapseList,
                            excludeFromSemantics: true,
                            child: DsButton.icon(
                              variant: DsButtonVariant.ghost,
                              size: DsSize.sm,
                              focusNode: _railCloseFocus,
                              semanticExpanded: true,
                              onPressed: () => _setRailOpen(false),
                              icon: const DsIcon(DsIcons.panelRightClose),
                              semanticLabel: t.common.previewCollapseList,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // The list scrolls itself and opens on the episode the
                    // checkpoint holds; only a shelf with nothing in it rides
                    // the plain scrollable (the player rail's own rule).
                    Expanded(
                      child: HongguoEpisodeList(
                        detail: detail,
                        current: resume,
                        onOpen: (episode) => _play(detail, episode, row: row),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The detail page's waiting face: the head's own silhouette — the poster
/// block, the name and fact bars, the verb row — over the episode chip
/// wall's, so the page keeps the shape it will answer with (the loaded
/// body's own measure, the player page's `_HeadSkeleton` idea at page size).
final class _SeriesSkeleton extends StatelessWidget {
  const _SeriesSkeleton();

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final poster = LiveWindow.isCompact(constraints.maxWidth) ? 116.0 : 200.0;
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            PageLayoutScope.insetOf(context),
            DsSpace.s16,
            PageLayoutScope.insetOf(context),
            DsSpace.s16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s16,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s16,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(theme.radii.card),
                    child: DsSkeleton.block(width: poster, height: poster * 4 / 3),
                  ),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: DsSpace.s8,
                      children: [
                        DsSkeleton(width: 220, height: 22, strong: true),
                        Wrap(
                          spacing: DsSpace.s6,
                          runSpacing: DsSpace.s6,
                          children: [
                            DsSkeleton(width: 64, height: 22),
                            DsSkeleton(width: 88, height: 22),
                            DsSkeleton(width: 56, height: 22),
                          ],
                        ),
                        DsSkeleton(width: 320, height: 12),
                        DsSkeleton(width: 240, height: 12),
                        Wrap(
                          spacing: DsSpace.s8,
                          children: [
                            DsSkeleton(width: 96, height: 32),
                            DsSkeleton(width: 88, height: 32),
                            DsSkeleton(width: 72, height: 32),
                            DsSkeleton(width: 44, height: 32),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const DsDivider(),
              // The episode chip wall: the shelf's own silhouette, a wide
              // enough run of chips to read as the selection it will become.
              const DsSkeleton(width: 96, height: 14),
              Wrap(
                spacing: DsSpace.s8,
                runSpacing: DsSpace.s8,
                children: [for (var i = 0; i < 28; i++) const DsSkeleton(width: 44, height: 28)],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The series' own head: the poster at its 3:4 reading size with the
/// station's score stamped on its corner, the name, the rank and the
/// categories as chips, the counts demoted to one gray line, the stripe
/// saying where the viewer stopped, and one primary way into the player
/// beside the bookmarks — the season page's own composition, tuned to a
/// drama's words.
///
/// Before it sat in a card with a small cover and every verb speaking at
/// the same volume; the poster now carries the first read and the row of
/// actions keeps one primary among quiet ghosts.
final class HongguoSeriesHead extends ConsumerStatefulWidget {
  /// The head for [detail]; [onPlay] opens the chosen episode.
  const HongguoSeriesHead({
    required this.detail,
    required this.seriesId,
    required this.posterWidth,
    required this.onPlay,
    super.key,
  });

  /// The series as the detail page answered it.
  final HongguoSeriesDetail detail;

  /// The series' id, the key the library's progress and bookmark hang on.
  final String seriesId;

  /// The poster's width: the wide head's 200, the phone's 116.
  final double posterWidth;

  /// Opens the player: the checkpoint's episode when `resume` is set, another
  /// one when the viewer picks it from the head.
  final void Function({bool resume, HongguoEpisode? episode}) onPlay;

  @override
  ConsumerState<HongguoSeriesHead> createState() => _HongguoSeriesHeadState();
}

final class _HongguoSeriesHeadState extends ConsumerState<HongguoSeriesHead> {
  bool _introExpanded = false;

  /// Hands the series' public page to the system share sheet where the
  /// platform has one — the vod season's share, pointed at a hongguo title —
  /// with the link the station itself answers for; where the sheet will not
  /// run, the link goes to the clipboard with a word of thanks, the player's
  /// own share.
  Future<void> _share() async {
    final title = widget.detail.meta.title.trim();
    final link = '$kHongguoSite/detail?series_id=${Uri.encodeComponent(widget.seriesId)}';
    if (!mounted) return;
    await shareVideoLink(context, title, link);
  }

  /// The checkpoint worth resuming — a finished series keeps its row in the
  /// history but is not resumed here.
  HongguoWatchProgress? _checkpoint() {
    final row = ref.watch(hongguoLibraryProvider).progressOf(widget.seriesId);
    if (row == null || row.completed || row.positionMs <= 0) return null;
    return row;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final detail = widget.detail;
    final meta = detail.meta;
    final row = _checkpoint();
    final fallback = CoverFallback(title: meta.title, padding: const EdgeInsets.all(DsSpace.s8));
    final rating = meta.rating > 0 ? meta.rating.toStringAsFixed(1) : '';
    // The line under the name, the official head's own: how long the drama
    // runs and how far it has run — 全102集 · 更新至第6集.
    final seriesLine = [
      if (meta.episodeCount > 0) t.hongguo.allEpisodesCount(count: meta.episodeCount),
      if (meta.statusText.isNotEmpty) meta.statusText,
    ].join(' · ');
    // The stats band, the official head's own: the score, the heat, the
    // followers and the likes — the four figures the platform counts for
    // every drama.
    final stats = <({DsIconData icon, String label, String value})>[
      (icon: DsIcons.star, label: t.hongguo.statRating, value: rating),
      (icon: DsIcons.flame, label: t.hongguo.statHot, value: meta.hot),
      (
        icon: DsIcons.heart,
        label: t.hongguo.followers,
        value: meta.followedCount > 0 ? AudienceFormat.format(meta.followedCount) : '',
      ),
      (
        icon: DsIcons.thumbsUp,
        label: t.hongguo.likes,
        value: meta.likeCount > 0 ? AudienceFormat.format(meta.likeCount) : '',
      ),
    ];
    final library = ref.watch(hongguoLibraryProvider);
    final account = ref.watch(hongguoAccountProvider);
    final snapshot = HongguoSeries(
      seriesId: meta.seriesId,
      title: meta.title,
      cover: meta.cover,
      intro: meta.intro,
      episodeCount: meta.episodeCount,
    );
    final favored = library.isFavorite(meta.seriesId);
    final hasEpisode = detail.episodes.isNotEmpty;
    final headRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s16,
      children: [
        SizedBox(
          width: widget.posterWidth,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(theme.radii.card),
            child: AspectRatio(
              aspectRatio: 3 / 4,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (meta.cover.isEmpty)
                    fallback
                  else
                    DsImage(
                      image: hongguoCoverImage(meta.cover),
                      aspectRatio: 3 / 4,
                      semanticLabel: meta.title,
                      fallback: fallback,
                    ),
                  // The score on the poster's corner, the season page's own
                  // stamp: the one figure worth reading before the words.
                  if (rating.isNotEmpty)
                    PositionedDirectional(
                      top: DsSpace.s6,
                      end: DsSpace.s6,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: widget.posterWidth - DsSpace.s12),
                        child: _scoreBadge(context, rating),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s8,
            children: [
              Text(
                meta.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.title.copyWith(color: colors.text),
              ),
              if (seriesLine.isNotEmpty)
                Text(
                  seriesLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              // The chips row leads with the rank's trophy — the station's
              // own billboard — then the categories. The score stays on the
              // poster's corner: the accent stamp says it once, not twice on
              // one screen (the season page's own rule).
              if (meta.rankLabel.isNotEmpty || meta.categories.isNotEmpty)
                Wrap(
                  spacing: DsSpace.s6,
                  runSpacing: DsSpace.s6,
                  children: [
                    if (meta.rankLabel.isNotEmpty)
                      DsBadge(
                        label: Text(meta.rankLabel),
                        status: DsStatus.warning,
                        icon: const DsIcon(DsIcons.trophy),
                      ),
                    for (final category in meta.categories) DsBadge(label: Text(category), dot: false),
                  ],
                ),
              // The figures wrap the way the chips above them do: all four
              // with their captions outgrow the narrow info column a phone's
              // portrait gives them, and a row would stripe.
              if (stats.isNotEmpty)
                Wrap(
                  spacing: DsSpace.s20,
                  runSpacing: DsSpace.s8,
                  children: [for (final stat in stats) _stat(theme, colors, stat)],
                ),
              // The one place the page says where the viewer stopped, set
              // above the actions as its own strip — the stripe is the
              // history row's own reading of it.
              if (row != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s6,
                  children: [
                    Text(
                      '${t.hongguo.episodeLabel(index: row.episodeIndex)} · '
                      '${hongguoDurationText(Duration(milliseconds: row.positionMs))}',
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    HongguoProgressStripe(fraction: row.fraction),
                  ],
                ),
              Wrap(
                spacing: DsSpace.s8,
                runSpacing: DsSpace.s8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // The official pair leads with the heart: keeping the
                  // drama is the verb beside the watching verb, the same
                  // size, the same row.
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: DsIcon(DsIcons.heart, size: 14, color: favored ? colors.accent : null),
                    onPressed: () {
                      final added = ref.read(hongguoLibraryProvider.notifier).toggleFavorite(snapshot);
                      showDsToast(
                        context: context,
                        title: added ? t.hongguo.favoriteToggleOn : t.hongguo.favoriteToggleOff,
                      );
                    },
                    child: Text(favored ? t.hongguo.favorited : t.hongguo.favorite),
                  ),
                  DsButton(
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.play, size: 14),
                    onPressed: hasEpisode ? () => widget.onPlay(resume: true) : null,
                    child: Text(row == null ? t.player.play : t.hongguo.continueWatching),
                  ),
                  if (row != null && hasEpisode)
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      onPressed: () => widget.onPlay(episode: detail.episodes.first),
                      child: Text(t.player.playFromStart),
                    ),
                  if (account.signedIn)
                    DsButton(
                      variant: DsButtonVariant.ghost,
                      size: DsSize.sm,
                      leading: const DsIcon(DsIcons.cloudUpload, size: 14),
                      onPressed: () async {
                        // The write answers whether it went through; the
                        // shelf read-back settles what the shelf shows, but
                        // the tap itself must not stay silent on a refusal
                        // — the local heart beside it reports both ways.
                        final ok = await ref
                            .read(hongguoAccountFavoritesProvider.notifier)
                            .setFavorite(snapshot, add: true);
                        if (!context.mounted) return;
                        showDsToast(
                          context: context,
                          title: ok ? t.hongguo.cloudFavoriteOn : t.hongguo.cloudFavoriteSaveFailed,
                        );
                      },
                      child: Text(t.hongguo.cloudFavoriteOn),
                    ),
                  // Icon-only buttons carry their own hover word: the icon
                  // button ships no tooltip of its own.
                  DsTooltip(
                    message: t.hongguo.share,
                    excludeFromSemantics: true,
                    child: DsButton.icon(
                      variant: DsButtonVariant.ghost,
                      size: DsSize.sm,
                      semanticLabel: t.hongguo.share,
                      onPressed: () => unawaited(_share()),
                      icon: const DsIcon(DsIcons.share),
                    ),
                  ),
                ],
              ),
              if (meta.intro.isNotEmpty) _intro(context, meta.intro, theme, colors, t),
            ],
          ),
        ),
      ],
    );
    // The hero: the cover decoded small and blown up behind the words —
    // the player stage's backdrop trick, at this module's own cover
    // decoder (HEIC included) — washed in the page's own surface so the
    // ink keeps its contrast in either theme, and clipped to the head's
    // own rounding. The poster stands on it; the words keep their places.
    return ClipRRect(
      borderRadius: BorderRadius.circular(theme.radii.card),
      child: Stack(
        children: [
          if (meta.cover.isNotEmpty)
            Positioned.fill(
              child: RepaintBoundary(
                child: ClipRect(
                  child: Transform.scale(
                    scale: 1.14,
                    child: Image(
                      image: hongguoCoverImage(meta.cover, width: 24),
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (context, error, stack) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topCenter,
                  end: AlignmentDirectional.bottomCenter,
                  colors: [colors.surface.withValues(alpha: 0.80), colors.surface.withValues(alpha: 0.94)],
                ),
              ),
            ),
          ),
          Padding(padding: const EdgeInsetsDirectional.all(DsSpace.s16), child: headRow),
        ],
      ),
    );
  }

  /// One figure in the band: the number the platform counts, the word it
  /// counts it in.
  Widget _stat(DsThemeData theme, DsColors colors, ({DsIconData icon, String label, String value}) stat) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s4,
      children: [
        Text(
          stat.value.isEmpty ? '—' : stat.value,
          style: theme.typography.numeric(theme.typography.body.copyWith(fontWeight: FontWeight.w700)),
        ),
        Text(stat.label, style: theme.typography.caption.copyWith(color: colors.textMuted)),
      ],
    );
  }

  /// The score in the accent stamp: white digits on the accent fill, on the
  /// poster's corner — the season page's one-stamp rule, the figure said
  /// once per screen.
  Widget _scoreBadge(BuildContext context, String text) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsBadge(
      label: Text(text),
      dot: false,
      style: DsBadgeStyle(
        background: colors.accent,
        foreground: colors.onAccent,
        borderRadius: BorderRadius.circular(theme.radii.control(18)),
        textStyle: theme.typography.numeric(
          theme.typography.caption.copyWith(color: colors.onAccent, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  /// The story blurb: three lines until the viewer asks for the rest, and the
  /// switch only appears when the words actually run past three lines.
  Widget _intro(BuildContext context, String text, DsThemeData theme, DsColors colors, Translations t) {
    final style = theme.typography.body.copyWith(color: colors.textMuted);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          maxLines: 3,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsSpace.s4,
          children: [
            Text(
              text,
              maxLines: _introExpanded ? null : 3,
              overflow: _introExpanded ? null : TextOverflow.ellipsis,
              style: style,
            ),
            if (overflows)
              DsLink(
                label: _introExpanded ? t.hongguo.collapse : t.hongguo.expand,
                onPressed: () => setState(() => _introExpanded = !_introExpanded),
              ),
          ],
        );
      },
    );
  }
}

/// The series' related works: one row of the home shelves' poster cards, a
/// season to a card, live ones open, waiting ones reservable from the card's
/// own menu on the signed-in account.
final class _RelatedSection extends ConsumerStatefulWidget {
  const _RelatedSection({required this.seriesId});

  final String seriesId;

  @override
  ConsumerState<_RelatedSection> createState() => _RelatedSectionState();
}

final class _RelatedSectionState extends ConsumerState<_RelatedSection> with RouteAware {
  ModalRoute<void>? _route;
  RouteObserver<ModalRoute<void>>? _routeObserver;

  @override
  void initState() {
    super.initState();
    _open();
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

  /// The provider holds one series' related works at a time, and a series
  /// opened from this row overwrote it with theirs — uncovered again, this
  /// page asks its own list back (`open` keeps a held answer without
  /// re-asking), so the shelf never wears another series' works. The comment
  /// panel runs the same round-trip for the same reason.
  @override
  void didPopNext() {
    _open();
  }

  @override
  void didUpdateWidget(_RelatedSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seriesId != widget.seriesId) _open();
  }

  @override
  void dispose() {
    if (_route != null) _routeObserver?.unsubscribe(this);
    super.dispose();
  }

  /// Reads the series once per mount, route return or series change — never
  /// from `build`: a build-time postFrame re-asks on every rebuild, and two
  /// mounted series pages watching this provider would trade overwrites (and
  /// network asks) until one of them left, each build answering the other's id.
  void _open() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoRelatedProvider.notifier).open(widget.seriesId));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final state = ref.watch(hongguoRelatedProvider);
    final account = ref.watch(hongguoAccountProvider);
    // The row's figure line — the season, and whether the work runs or is yet
    // to come — is what the card stamps on its cover, so the same words ride
    // the series into the shelf and the card says its state where the row
    // used to.
    final works = <HongguoRelatedWork, HongguoSeries>{
      for (final work in state.items)
        work: work.series.copyWith(
          hot: [
            work.season,
            if (work.upcoming) t.hongguo.relatedReserve else t.hongguo.relatedLive,
          ].where((line) => line.isNotEmpty).join(' · '),
        ),
    };
    // The shelf hands each card its own `series` instance back, so the work
    // is found by identity — two works resolving to the same series id (the
    // platform can repeat a title with different tags) would both match a
    // by-id lookup and the second card would wear the first one's verbs.
    final workOfSeries = {for (final entry in works.entries) entry.value: entry.key};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        HongguoShelf(
          title: t.hongguo.related,
          items: works.values.toList(),
          loading: state.loading,
          error: state.error,
          // A failed load is the held series' failure: `open` would early-
          // return on the matching id and the retry would click dead —
          // `retry` runs the held ask again, the way the home/find views do.
          onRetry: () => unawaited(ref.read(hongguoRelatedProvider.notifier).retry()),
          cardBuilder: (context, series) {
            final work = workOfSeries[series]!;
            return _relatedCard(context, series, work, reservable: work.upcoming && account.signedIn);
          },
        ),
        if (!state.loading && state.items.isEmpty && state.error == null)
          Text(t.hongguo.relatedNone, style: theme.typography.caption.copyWith(color: colors.textMuted)),
      ],
    );
  }

  /// One related title as the shelf's poster card, inside the card's menu:
  /// an upcoming title keeps its reserve verb but no open one — a poster card
  /// has no trailing button to hold the action, and the menu is where a page
  /// hangs its own, so the signed-in viewer reserves from there while the
  /// cover's line still says 预约. The menu reads the same answer, so it
  /// offers nothing this card cannot do.
  Widget _relatedCard(BuildContext context, HongguoSeries series, HongguoRelatedWork work, {required bool reservable}) {
    final open = work.upcoming ? null : () => _openRelated(context, work.series);
    return HongguoCardMenu(
      series: series,
      onOpen: open,
      items: [
        if (reservable)
          DsMenuItem(
            leading: const DsIcon(DsIcons.bell),
            label: Text(context.t.hongguo.relatedReserve),
            onPressed: () {
              final credentials = ref.read(hongguoAccountProvider).credentials;
              if (credentials == null) return;
              unawaited(_reserve(context, credentials, work));
            },
          ),
      ],
      child: HongguoSeriesCard(series: series, onOpen: open, preview: true),
    );
  }
}

/// Pushes another series' page.
void _openRelated(BuildContext context, HongguoSeries series) {
  unawaited(context.push(RouteNames.hongguoSeries.replaceFirst(':seriesId', series.seriesId)));
}

/// The related section's reserve action, on the state above it.
extension _ReserveAction on _RelatedSectionState {
  Future<void> _reserve(BuildContext context, HongguoCredentials credentials, HongguoRelatedWork work) async {
    final t = context.t;
    // Captured before the await: the page can close while the reserve is in
    // flight, and a read on the dead ref would throw inside this try — the
    // reserve would land while the shelf refresh and the toast silently
    // didn't (the like/follow paths' rule).
    final reservations = ref.read(hongguoReservationsProvider.notifier);
    try {
      await ref.read(hongguoRelatedClientProvider).reserve(credentials, work);
      unawaited(reservations.refresh());
      if (!mounted) return;
      showDsToast(context: this.context, title: t.hongguo.reserved);
    } on Object {
      if (!mounted) return;
      // The transport's own words are noise here; the toast names what the
      // viewer was trying to do and stays openable on a retry.
      showDsToast(context: this.context, title: t.hongguo.reserveFailed, status: DsStatus.danger);
    }
  }
}
