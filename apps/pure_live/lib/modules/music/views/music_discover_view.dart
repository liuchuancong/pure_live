import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:custom_refresh_indicator/custom_refresh_indicator.dart' show CustomRefreshIndicator;
import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/browse/browse/music_browse.dart'
    show MusicAlbum, MusicRelatedArtist, musicNewAlbumsProvider;
import 'package:pure_live/modules/music/browse/radio/music_radio.dart'
    show musicDailyMixProvider, musicDiscoverArtistsProvider, musicRadioQueueProvider;
import 'package:pure_live/modules/music/browse/search/music_search.dart'
    show musicCatalogItemsProvider, musicCatalogsProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicRecentProvider;
import 'package:pure_live/modules/music/library/online_playlists/music_online_playlists.dart'
    show musicOnlinePlaylistsProvider, musicPlaylistTagGroupsProvider;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart'
    show musicPlayerProvider, musicQueueStoreProvider;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart'
    show MusicPlaylistInfo, MusicPlaylistTagGroup;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceProvider;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicPlaylistCard, musicPlaylistInfoHeight;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart'
    show MusicAlbumCard, MusicBrowseLoading, MusicToolAction;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show MusicArtwork, kMusicSongIndexWidth;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart' show AdaptiveLayoutScope;
import 'package:pure_live/shared/shared.dart' show MusicSectionHead, PlMotion, avatarInitials, cachedImage;
import 'package:pure_live/shared/widgets/pull_to_refresh.dart' show buildDsRefreshIndicator;

/// The music landing page: a cohesive search hero, refined library doors with
/// live counts, the plaza's own style tags, curated playlist shelf, ranked
/// chart previews and recent listens.
final class MusicDiscoverView extends ConsumerStatefulWidget {
  const MusicDiscoverView({required this.onNavigate, required this.onOpenPlaylist, required this.onOpenTag, super.key});

  final ValueChanged<MusicView> onNavigate;
  final ValueChanged<MusicPlaylistInfo> onOpenPlaylist;

  /// Opens the plaza on one tag: the tag's own category group and its id.
  final void Function(String group, String tag) onOpenTag;

  @override
  ConsumerState<MusicDiscoverView> createState() => _MusicDiscoverViewState();
}

final class _MusicDiscoverViewState extends ConsumerState<MusicDiscoverView> {
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final recent = ref.watch(musicRecentProvider);
    // A pull lands the page again: every shelf re-asks its own platform,
    // each answering into the shape it already has — the shelves keep their
    // content while the fetch is in flight, so the page never blanks.
    return CustomRefreshIndicator(
      onRefresh: () async {
        ref
          ..invalidate(musicCatalogsProvider)
          ..invalidate(musicOnlinePlaylistsProvider)
          ..invalidate(musicPlaylistTagGroupsProvider)
          ..invalidate(musicDailyMixProvider)
          ..invalidate(musicDiscoverArtistsProvider)
          ..invalidate(musicRadioQueueProvider)
          ..invalidate(musicNewAlbumsProvider);
      },
      builder: buildDsRefreshIndicator,
      child: CustomScrollView(
        key: const PageStorageKey('music-discovery'),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _DiscoverGreeting(),
                      const SizedBox(height: DsSpace.s16),
                      const _DiscoverResume(),
                      const SizedBox(height: DsSpace.s28),
                      // The doors row is gone: every target it named is a
                      // destination of the shell's own navigation, and the
                      // reference players keep a landing page's first fold
                      // for content, not for a second menu.
                      const _DiscoverDaily(),
                      const SizedBox(height: DsSpace.s28),
                      const _DiscoverRadio(),
                      const SizedBox(height: DsSpace.s28),
                      _DiscoverStyles(onNavigate: widget.onNavigate, onOpenTag: widget.onOpenTag),
                      const SizedBox(height: DsSpace.s28),
                      const _DiscoverNew(),
                      const SizedBox(height: DsSpace.s28),
                      const _DiscoverNewAlbums(),
                      const SizedBox(height: DsSpace.s28),
                      MusicSectionHead(
                        title: t.music.discoverPlaylists,
                        hint: t.music.discoverPlaylistsSubtitle,
                        trailing: [
                          MusicToolAction(
                            label: t.common.more,
                            icon: DsIcons.chevronRight,
                            available: true,
                            onPressed: () => widget.onNavigate(MusicView.songlists),
                          ),
                        ],
                      ),
                      const SizedBox(height: DsSpace.s12),
                      _DiscoverPlaylists(onOpen: widget.onOpenPlaylist),
                      const SizedBox(height: DsSpace.s28),
                      MusicSectionHead(
                        title: t.music.discoverCharts,
                        hint: t.music.discoverChartsSubtitle,
                        trailing: [
                          MusicToolAction(
                            label: t.common.more,
                            icon: DsIcons.chevronRight,
                            available: true,
                            onPressed: () => widget.onNavigate(MusicView.toplists),
                          ),
                        ],
                      ),
                      const SizedBox(height: DsSpace.s12),
                      const _DiscoverCharts(),
                      if (recent.isNotEmpty) ...[
                        const SizedBox(height: DsSpace.s28),
                        const _DiscoverArtists(),
                        const SizedBox(height: DsSpace.s28),
                        MusicSectionHead(
                          title: t.music.discoverContinue,
                          hint: t.music.discoverContinueSubtitle,
                          trailing: [
                            MusicToolAction(
                              label: t.common.more,
                              icon: DsIcons.chevronRight,
                              available: true,
                              onPressed: () => widget.onNavigate(MusicView.mine),
                            ),
                          ],
                        ),
                        const SizedBox(height: DsSpace.s12),
                        _DiscoverRecent(songs: recent.take(6).toList()),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The day's own opening line — the greeting the reference home answers
/// with, the shelves following under it. No search field: the module's
/// landing IS the search, and this page is the day's recommendations.
final class _DiscoverGreeting extends StatelessWidget {
  const _DiscoverGreeting();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final hour = DateTime.now().hour;
    final greeting = hour < 5 || hour >= 23
        ? t.music.greetingNight
        : hour < 12
        ? t.music.greetingMorning
        : hour < 18
        ? t.music.greetingAfternoon
        : t.music.greetingEvening;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s4,
      children: [
        Text(greeting, style: theme.typography.heading.copyWith(color: colors.text)),
        Text(t.music.discoverToday, style: theme.typography.body.copyWith(color: colors.textMuted)),
      ],
    );
  }
}

/// The plaza's own style words — the category tree's tags, the ones the
/// 歌单 browser files under 风格 and its kin. The landing page keeps the
/// first handful; the chip hands the tag's group and id to the browser so
/// the plaza lands on the same shelf, chips lit, not a search that guesses.
final class _DiscoverStyles extends ConsumerWidget {
  const _DiscoverStyles({required this.onNavigate, required this.onOpenTag});

  final ValueChanged<MusicView> onNavigate;

  final void Function(String group, String tag) onOpenTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final groups = ref.watch(musicPlaylistTagGroupsProvider).value ?? const <MusicPlaylistTagGroup>[];
    final tags = [
      for (final group in groups)
        for (final tag in group.tags) (group: group.name, tag: tag),
    ];
    // A source without the tree has no styles to name — the section keeps
    // out of the way rather than drawing an empty head.
    if (tags.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MusicSectionHead(
          title: t.music.discoverStyles,
          hint: t.music.discoverStylesSubtitle,
          trailing: [
            MusicToolAction(
              label: t.common.more,
              icon: DsIcons.chevronRight,
              available: true,
              onPressed: () => onNavigate(MusicView.songlists),
            ),
          ],
        ),
        const SizedBox(height: DsSpace.s12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s8,
              children: [
                for (final (:group, :tag) in tags.take(kDiscoverStyleTagCount))
                  DsChip(
                    label: Text(tag.name),
                    selected: false,
                    onChanged: (_) => onOpenTag(group, tag.id),
                    style: DsChipStyle(background: colors.surface, foreground: colors.text, borderColor: colors.border),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(height: theme.typography.caption.fontSize ?? 12),
      ],
    );
  }
}

/// How many style words the landing page keeps; the plaza's own browser has
/// the whole tree.
const int kDiscoverStyleTagCount = 18;

final class _ShelfFailure extends StatelessWidget {
  const _ShelfFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return DsCard(
      style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
      child: Row(
        spacing: DsSpace.s12,
        children: [
          const DsIcon(DsIcons.cloudOff, size: 18),
          Expanded(child: Text(t.common.refreshFailed)),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: onRetry,
            child: Text(t.common.retry),
          ),
        ],
      ),
    );
  }
}

final class _DiscoverPlaylists extends ConsumerWidget {
  const _DiscoverPlaylists({required this.onOpen});

  final ValueChanged<MusicPlaylistInfo> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final answer = ref.watch(musicOnlinePlaylistsProvider((tag: '', order: 'recommend', page: 1)));
    // The shelf's height is the card's own measure — cover (the 164 px lane's
    // square) plus the info block as the text scaler grows it — not a fixed
    // guess: a fixed height clips every card once the system text grows past
    // it. The placeholder keeps the same height so the page does not jump.
    final shelfHeight = 164.0 + musicPlaylistInfoHeight(context);
    return answer.when(
      loading: () => SizedBox(height: shelfHeight, child: const MusicBrowseLoading()),
      error: (error, _) => _ShelfFailure(
        onRetry: () => ref.invalidate(musicOnlinePlaylistsProvider((tag: '', order: 'recommend', page: 1))),
      ),
      data: (page) {
        final colors = DsTheme.colorsOf(context);
        final theme = DsTheme.of(context);
        if (page.items.isEmpty) {
          // A section with nothing in it still says what it would hold: the
          // glyph and one muted line, not a naked sentence in a full-width
          // card that reads as a loading row left behind.
          return DsCard(
            style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
            child: Row(
              spacing: DsSpace.s12,
              children: [
                DsIcon(DsIcons.listMusic, size: 18, color: colors.textMuted),
                Expanded(
                  child: Text(
                    context.t.music.discoverPlaylistsEmpty,
                    style: theme.typography.body.copyWith(color: colors.textMuted),
                  ),
                ),
              ],
            ),
          );
        }
        return SizedBox(
          height: shelfHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: page.items.length,
            separatorBuilder: (_, _) => const SizedBox(width: DsSpace.s12),
            itemBuilder: (context, index) => SizedBox(
              width: 164,
              child: MusicPlaylistCard.online(info: page.items[index], onOpen: () => onOpen(page.items[index])),
            ),
          ),
        );
      },
    );
  }
}

final class _DiscoverCharts extends ConsumerWidget {
  const _DiscoverCharts();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogs = ref.watch(musicCatalogsProvider);
    // Keep the placeholder close to the settled shelf height (one card row of
    // compact ranked previews) so the page does not jump when data lands.
    return catalogs.when(
      loading: () => const SizedBox(height: 260, child: MusicBrowseLoading()),
      error: (error, _) => _ShelfFailure(onRetry: () => ref.invalidate(musicCatalogsProvider)),
      data: (boards) {
        if (boards.isEmpty) {
          return DsCard(
            style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
            child: Text(context.t.music.discoverChartsEmpty),
          );
        }
        final previews = boards.take(4).toList();
        return LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 820 ? 2 : 1;
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: (previews.length / columns).ceil(),
              separatorBuilder: (_, _) => const SizedBox(height: DsSpace.s12),
              itemBuilder: (context, index) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s12,
                children: [
                  for (var column = 0; column < columns; column++)
                    if (index * columns + column < previews.length)
                      Expanded(child: _ChartShelf(catalog: previews[index * columns + column]))
                    else
                      const Expanded(child: SizedBox.shrink()),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

final class _ChartShelf extends ConsumerWidget {
  const _ChartShelf({required this.catalog});

  final audio.MusicCatalog catalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final answer = ref.watch(musicCatalogItemsProvider(catalog));
    return answer.when(
      loading: () => const SizedBox(height: 260, child: MusicBrowseLoading()),
      error: (error, _) => _ShelfFailure(onRetry: () => ref.invalidate(musicCatalogItemsProvider(catalog))),
      data: (page) {
        final songs = page.items;
        if (songs.isEmpty) {
          return DsCard(
            style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
            child: Text(t.music.discoverChartsEmpty),
          );
        }
        final player = ref.read(musicPlayerProvider.notifier);
        final theme = DsTheme.of(context);
        final colors = DsTheme.colorsOf(context);
        return DecoratedBox(
          decoration: DsBoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(colors.border)],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(DsSpace.s16, DsSpace.s12, DsSpace.s8, DsSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: DsSpace.s8),
                  child: Row(
                    spacing: DsSpace.s8,
                    children: [
                      Expanded(
                        child: Text(
                          catalog.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.title.copyWith(color: colors.text),
                        ),
                      ),
                      DsTooltip(
                        excludeFromSemantics: true,
                        message: t.music.playAll,
                        child: DsButton.icon(
                          variant: DsButtonVariant.secondary,
                          size: DsSize.sm,
                          semanticLabel: t.music.playAll,
                          icon: DsIcon(DsIcons.play, size: 15, color: colors.accentText),
                          onPressed: () => unawaited(player.playAll(songs)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: DsSpace.s4),
                for (var index = 0; index < songs.length && index < 6; index++)
                  _RankedPreviewRow(
                    rank: index + 1,
                    track: songs[index],
                    onPlay: () => unawaited(player.playAll(songs, index: index)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Compact QQ音乐/网易云-style ranked preview: oversized colored rank numeral
/// plus a single-line title · artist entry, play affordance revealed on hover.
/// Artwork is intentionally omitted so six entries fit a discover-page card.
final class _RankedPreviewRow extends StatelessWidget {
  const _RankedPreviewRow({required this.rank, required this.track, required this.onPlay});

  final int rank;
  final audio.MusicTrack track;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final rankColor = switch (rank) {
      1 => colors.warning.text,
      2 => colors.text,
      3 => colors.accentText,
      _ => colors.textSubtle,
    };
    return DsPressable(
      onPressed: onPlay,
      builder: (context, states, _) {
        // The play glyph and the wash answer to focus as well as hover —
        // the module's hovered||focused rule, so a keyboard walk shows the
        // same cue a pointer does.
        final rowHovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          // The rank figures set the row's voice; a magnified font gets a
          // taller row instead of a clipped numeral.
          height: math.max(34, AdaptiveLayoutScope.textScalerOf(context).scale(34)),
          padding: const EdgeInsetsDirectional.only(start: DsSpace.s6, end: DsSpace.s8),
          decoration: DsBoxDecoration(
            color: rowHovered ? colors.hover : null,
            borderRadius: BorderRadius.circular(theme.radii.control(8)),
          ),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              SizedBox(
                width: kMusicSongIndexWidth,
                child: Text(
                  '$rank',
                  textAlign: TextAlign.center,
                  style: theme.typography.numeric(
                    theme.typography.body.copyWith(
                      color: rankColor,
                      fontSize: rank <= 3 ? 17 : 13,
                      fontWeight: rank <= 3 ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: track.title),
                      TextSpan(
                        text: '  ${track.artist}',
                        style: TextStyle(color: colors.textMuted, fontWeight: FontWeight.w400, fontSize: 12),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.copyWith(color: colors.text, fontWeight: FontWeight.w500),
                ),
              ),
              AnimatedOpacity(
                duration: PlMotion.of(context).quick,
                curve: PlMotion.of(context).fadeCurve,
                opacity: rowHovered ? 1 : 0,
                child: DsIcon(DsIcons.play, size: 14, color: colors.accentText),
              ),
            ],
          ),
        );
      },
    );
  }
}

final class _DiscoverRecent extends ConsumerWidget {
  const _DiscoverRecent({required this.songs});

  final List<audio.MusicTrack> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 2 : 1;
        return DecoratedBox(
          decoration: DsBoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(colors.border)],
          ),
          child: Padding(
            padding: const EdgeInsets.all(DsSpace.s12),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: songs.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: DsSpace.s8,
                mainAxisSpacing: DsSpace.s4,
                // The tile's designed height, grown with the system text —
                // the page's other surfaces already scale, a fixed 56 px
                // cell clips the two lines once the scaler doubles.
                mainAxisExtent: math.max(56, AdaptiveLayoutScope.textScalerOf(context).scale(56)),
              ),
              itemBuilder: (context, index) {
                final track = songs[index];
                return DsPressable(
                  onPressed: () => unawaited(ref.read(musicPlayerProvider.notifier).playAll(songs, index: index)),
                  builder: (context, states, _) {
                    // Focus counts as hover here too: the tile is the
                    // recent list's only door, and the module's rule keeps
                    // a keyboard walk visibly placed.
                    final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s6),
                      decoration: DsBoxDecoration(
                        color: hovered ? colors.hover : null,
                        borderRadius: BorderRadius.circular(theme.radii.control(8)),
                      ),
                      child: Row(
                        spacing: DsSpace.s12,
                        children: [
                          MusicArtwork(track: track, size: DsSize.md),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.body.copyWith(
                                    color: colors.text,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.caption.copyWith(color: colors.textMuted, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          AnimatedOpacity(
                            duration: PlMotion.of(context).quick,
                            curve: PlMotion.of(context).fadeCurve,
                            opacity: hovered ? 1 : 0,
                            child: DsIcon(DsIcons.play, size: 14, color: colors.accentText),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// A muted one-line note where a shelf would have stood — the house empty
/// face: a glyph, the sentence, no button row pretending to be an error.
final class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.icon, required this.message});

  final DsIconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsCard(
      style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
      child: Row(
        spacing: DsSpace.s12,
        children: [
          DsIcon(icon, size: 18, color: colors.textMuted),
          Expanded(
            child: Text(message, style: theme.typography.body.copyWith(color: colors.textMuted)),
          ),
        ],
      ),
    );
  }
}

/// The stored queue's way back: when the engine has no song on air but a
/// queue still sits in its store, the landing page offers the continuation
/// instead of making the viewer dig for it. A running player takes the bar
/// away — the dock below the page already answers that case.
final class _DiscoverResume extends ConsumerWidget {
  const _DiscoverResume();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    // Only the song's identity is read, not every position tick: the page
    // must not rebuild each second to keep the bar standing.
    final onAir = ref.watch(musicPlayerProvider.select((state) => state.track));
    if (onAir != null) return const SizedBox.shrink();
    final snapshot = ref.watch(musicQueueStoreProvider).read();
    if (snapshot == null || snapshot.tracks.isEmpty) return const SizedBox.shrink();
    final current = snapshot.tracks[snapshot.index];
    return DsPressable(
      onPressed: () =>
          unawaited(ref.read(musicPlayerProvider.notifier).playAll(snapshot.tracks, index: snapshot.index)),
      semanticLabel: t.music.discoverResume,
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return DecoratedBox(
          decoration: DsBoxDecoration(
            color: hovered ? colors.hover : colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(hovered ? colors.accent.withValues(alpha: 0.35) : colors.border)],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
            child: Row(
              spacing: DsSpace.s12,
              children: [
                MusicArtwork(track: current, size: DsSize.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        t.music.discoverResume,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.body.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${current.title} · ${current.artist}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                      ),
                    ],
                  ),
                ),
                DsTooltip(
                  excludeFromSemantics: true,
                  message: t.music.discoverResumeHint,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colors.accentTint,
                      borderRadius: BorderRadius.circular(theme.radii.control(10)),
                    ),
                    child: Center(child: DsIcon(DsIcons.play, size: 16, color: colors.accentText)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The 每日推荐 mix: one rail of the day's hand, the artwork leading as the
/// reference's tiles do. A listener without a library yet gets the honest
/// note instead of an empty rail.
final class _DiscoverDaily extends ConsumerWidget {
  const _DiscoverDaily();

  /// The rail's height: the square artwork plus its two caption lines, grown
  /// with the system text like the page's other measured shelves.
  double _shelfHeight(BuildContext context) => 132 + AdaptiveLayoutScope.textScalerOf(context).scale(52);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final mix = ref.watch(musicDailyMixProvider);
    return mix.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MusicSectionHead(title: t.music.discoverDaily, hint: t.music.discoverDailySubtitle),
          const SizedBox(height: DsSpace.s12),
          SizedBox(height: _shelfHeight(context), child: const MusicBrowseLoading()),
        ],
      ),
      error: (error, _) => _ShelfFailure(onRetry: () => ref.invalidate(musicDailyMixProvider)),
      data: (tracks) {
        if (tracks.isEmpty) return _EmptyNote(icon: DsIcons.sparkles, message: t.music.discoverDailyEmpty);
        final player = ref.read(musicPlayerProvider.notifier);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MusicSectionHead(
              title: t.music.discoverDaily,
              hint: t.music.discoverDailySubtitle,
              trailing: [
                MusicToolAction(
                  label: t.music.playAll,
                  icon: DsIcons.play,
                  available: true,
                  onPressed: () => unawaited(player.playAll(tracks)),
                ),
              ],
            ),
            const SizedBox(height: DsSpace.s12),
            SizedBox(
              height: _shelfHeight(context),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: tracks.length,
                separatorBuilder: (_, _) => const SizedBox(width: DsSpace.s12),
                itemBuilder: (context, index) => SizedBox(
                  width: 132,
                  child: _MixTile(
                    track: tracks[index],
                    onPlay: () => unawaited(player.playAll(tracks, index: index)),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One mix tile: the square artwork with the title and artist under it — a
/// flat tile, not a card, the way the reference's mixes read.
final class _MixTile extends StatelessWidget {
  const _MixTile({required this.track, required this.onPlay});

  final audio.MusicTrack track;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsPressable(
      onPressed: onPlay,
      semanticLabel: track.title,
      builder: (context, states, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsSpace.s6,
          children: [
            DsImage(
              image: track.coverUri == null
                  ? null
                  : cachedImage(track.coverUri.toString(), policy: ImageCachePolicies.albumCover),
              aspectRatio: 1,
              semanticLabel: track.title,
              fallback: DecoratedBox(
                decoration: BoxDecoration(color: colors.control, borderRadius: BorderRadius.circular(4)),
                child: Center(child: DsIcon(DsIcons.music, size: 26, color: colors.textSubtle)),
              ),
              style: DsImageStyle(borderRadius: BorderRadius.circular(theme.radii.card)),
            ),
            Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.body.copyWith(color: colors.text, fontWeight: FontWeight.w500),
            ),
            Text(
              track.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            ),
          ],
        );
      },
    );
  }
}

/// The 私人电台 banner: one accent-washed card, the radio's mark, the sentence
/// and the start verb. The hand builds while the page stands; a library too
/// small to deal from keeps the banner honest with the empty note.
final class _DiscoverRadio extends ConsumerWidget {
  const _DiscoverRadio();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final hand = ref.watch(musicRadioQueueProvider);
    return hand.when(
      loading: () => const _RadioBanner(busy: true),
      error: (error, _) => _EmptyNote(icon: DsIcons.radio, message: t.music.discoverRadioEmpty),
      data: (tracks) {
        if (tracks.isEmpty) return _EmptyNote(icon: DsIcons.radio, message: t.music.discoverRadioEmpty);
        return _RadioBanner(
          busy: false,
          onStart: () => unawaited(ref.read(musicPlayerProvider.notifier).playAll(tracks)),
        );
      },
    );
  }
}

final class _RadioBanner extends StatelessWidget {
  const _RadioBanner({required this.busy, this.onStart});

  final bool busy;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DecoratedBox(
      // The reference's radio strip is a quiet card: one paint, one hairline,
      // the colour kept for the mark and the verb.
      decoration: DsBoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(theme.radii.card),
        shadows: [DsShadow.innerRing(colors.border)],
      ),
      child: Padding(
        padding: const EdgeInsets.all(DsSpace.s16),
        child: Row(
          spacing: DsSpace.s12,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.accentTint,
                borderRadius: BorderRadius.circular(theme.radii.control(12)),
              ),
              child: Center(child: DsIcon(DsIcons.radio, size: 21, color: colors.accentText)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    t.music.discoverRadio,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.title.copyWith(color: colors.text),
                  ),
                  Text(
                    t.music.discoverRadioSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
            ),
            if (busy)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: DsSpace.s12),
                child: DsSpinner(style: DsSpinnerStyle(size: 18)),
              )
            else
              DsButton(
                variant: DsButtonVariant.primary,
                size: DsSize.sm,
                onPressed: onStart,
                child: Text(t.music.playAll),
              ),
          ],
        ),
      ),
    );
  }
}

/// The 新歌速递 shelf: the active source's own newest-song board, shown the
/// way the charts preview shows its boards. A source without a new-song board
/// keeps the section off the page — an empty board would read as the
/// platform's fault, and a scoped one (ACG新歌榜, 综艺新歌榜) would dress a
/// niche list up as the whole platform's new songs, so the plain names rank
/// first and a platform that only carries scoped boards hides with the
/// platforms that carry none.
final class _DiscoverNew extends ConsumerWidget {
  const _DiscoverNew();

  /// The board names the module reads as 新歌: the Chinese board names the
  /// adapters carry, and the English ones beside them.
  static final RegExp _newBoard = RegExp('新歌|新曲|new', caseSensitive: false);

  /// The genre-scoped names: they carry 新歌 but answer for a corner of the
  /// platform, not for it.
  static final RegExp _scopedNewBoard = RegExp('^(?:ACG|综艺|古风|网红|影视|欧美|华语|日韩|电音|抖音|说唱|民谣)[「· -]?');

  /// How well [board] speaks for the whole platform's new songs: the plain
  /// 新歌榜 first, any unscoped match next, a scoped one last.
  static int _rank(audio.MusicCatalog board) {
    if (board.name == '新歌榜' || board.name.toLowerCase() == 'new') return 0;
    return _scopedNewBoard.hasMatch(board.name) ? 2 : 1;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final catalogs = ref.watch(musicCatalogsProvider);
    return catalogs.when(
      loading: () => const SizedBox.shrink(),
      error: (error, _) => const SizedBox.shrink(),
      data: (boards) {
        final candidates = boards.where((board) => _newBoard.hasMatch(board.name)).toList()
          ..sort((a, b) => _rank(a).compareTo(_rank(b)));
        final board = candidates.firstOrNull;
        if (board == null) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MusicSectionHead(title: t.music.discoverNew, hint: t.music.discoverNewSubtitle),
            const SizedBox(height: DsSpace.s12),
            _ChartShelf(catalog: board),
          ],
        );
      },
    );
  }
}

/// The 新碟速递 shelf: the active source's newest albums, where the
/// platform has a new-releases endpoint — a rail of the shared album cards,
/// each opening its album page. A source without the endpoint keeps the
/// section off the page, the same honesty the 新歌 shelf answers with.
final class _DiscoverNewAlbums extends ConsumerWidget {
  const _DiscoverNewAlbums();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final albums = ref.watch(musicNewAlbumsProvider).value ?? const <MusicAlbum>[];
    if (albums.isEmpty) return const SizedBox.shrink();
    final sourceId = ref.watch(musicSourceProvider.select((source) => source.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MusicSectionHead(title: t.music.discoverNewAlbums, hint: t.music.discoverNewAlbumsSubtitle),
        const SizedBox(height: DsSpace.s12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s16,
            children: [
              for (final album in albums)
                MusicAlbumCard(
                  album: album,
                  onPressed: () => unawaited(context.push(RouteNames.musicAlbumFor(sourceId, album.id))),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The 为你推荐艺人 rail: the voices close to the artists the listener has
/// been playing, one avatar tile each, leading to the artist's own page.
final class _DiscoverArtists extends ConsumerWidget {
  const _DiscoverArtists();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final artists = ref.watch(musicDiscoverArtistsProvider);
    return artists.when(
      loading: () => const SizedBox.shrink(),
      error: (error, _) => const SizedBox.shrink(),
      data: (found) {
        if (found.isEmpty) return const SizedBox.shrink();
        final sourceId = ref.watch(musicSourceProvider.select((source) => source.id));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MusicSectionHead(title: t.music.discoverArtists, hint: t.music.discoverArtistsSubtitle),
            const SizedBox(height: DsSpace.s12),
            SizedBox(
              height: 48 + AdaptiveLayoutScope.textScalerOf(context).scale(44),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: found.length,
                separatorBuilder: (_, _) => const SizedBox(width: DsSpace.s16),
                itemBuilder: (context, index) => SizedBox(
                  width: 88,
                  child: _ArtistTile(artist: found[index], sourceId: sourceId),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One artist tile: the platform's photo in a round, the name under it — a
/// tap opens the artist's page on the same platform.
final class _ArtistTile extends StatelessWidget {
  const _ArtistTile({required this.artist, required this.sourceId});

  final MusicRelatedArtist artist;
  final String sourceId;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsPressable(
      onPressed: () =>
          unawaited(context.push(RouteNames.musicArtistFor(sourceId, artist.name, artistId: artist.artistId))),
      semanticLabel: artist.name,
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Column(
          spacing: DsSpace.s6,
          children: [
            DsAvatar(
              initials: avatarInitials(artist.name),
              image: artist.avatarUri == null
                  ? null
                  : cachedImage(artist.avatarUri.toString(), policy: ImageCachePolicies.albumCover),
              size: DsSize.lg,
              toneIndex: DsAvatar.toneFor(artist.name),
              // The tile's own measure: a rail avatar sits between the
              // component's lg and the page's tiles.
              style: const DsAvatarStyle(diameter: 56),
            ),
            Text(
              artist.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.typography.caption.copyWith(color: hovered ? colors.text : colors.textMuted),
            ),
          ],
        );
      },
    );
  }
}
