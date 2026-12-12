import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/browse/search/music_search.dart'
    show musicCatalogItemsProvider, musicCatalogsProvider, musicHotSearchesProvider;
import 'package:pure_live/modules/music/library/downloads/music_downloads.dart' show musicDownloadsProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart'
    show musicFavouritesProvider, musicRecentProvider;
import 'package:pure_live/modules/music/library/local/music_local.dart' show musicLocalProvider;
import 'package:pure_live/modules/music/library/online_playlists/music_online_playlists.dart'
    show musicOnlinePlaylistsProvider;
import 'package:pure_live/modules/music/library/playlists/music_playlists.dart' show musicPlaylistsProvider;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart' show MusicPlaylistInfo;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicPlaylistCard, musicPlaylistInfoHeight;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show MusicBrowseLoading, MusicToolAction;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show MusicArtwork, kMusicSongIndexWidth;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart' show AdaptiveLayoutScope;
import 'package:pure_live/shared/shared.dart' show MusicSectionHead;

/// The music landing page: a cohesive search hero, refined library doors with
/// live counts, curated playlist shelf, ranked chart previews and recent listens.
final class MusicDiscoverView extends ConsumerStatefulWidget {
  const MusicDiscoverView({required this.onNavigate, required this.onSearch, required this.onOpenPlaylist, super.key});

  final ValueChanged<MusicView> onNavigate;
  final ValueChanged<String> onSearch;
  final ValueChanged<MusicPlaylistInfo> onOpenPlaylist;

  @override
  ConsumerState<MusicDiscoverView> createState() => _MusicDiscoverViewState();
}

final class _MusicDiscoverViewState extends ConsumerState<MusicDiscoverView> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _submit(String word) {
    if (word.trim().isEmpty) return;
    widget.onSearch(word.trim());
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final tags = ref.watch(musicHotSearchesProvider).value ?? const <String>[];
    final recent = ref.watch(musicRecentProvider);
    return CustomScrollView(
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
                    _DiscoverHero(controller: _search, tags: tags, onSubmit: _submit),
                    const SizedBox(height: DsSpace.s20),
                    _DiscoverDoors(onNavigate: widget.onNavigate),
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
    );
  }
}

/// Cohesive top hero: gentle accent wash over the surface card, unified
/// left-aligned typography, embedded search bar, and pill hot-search tags.
final class _DiscoverHero extends StatelessWidget {
  const _DiscoverHero({required this.controller, required this.tags, required this.onSubmit});

  final TextEditingController controller;
  final List<String> tags;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(theme.radii.card),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              // A wash, not a block of colour: the hero's title, its hint
              // and the hot words all read on the page's own surface tone,
              // and a custom accent stays a tint instead of painting the
              // page's first fold.
              colors: [colors.accentTint.withValues(alpha: 0.5), colors.surface],
            ),
            border: Border.all(color: colors.border),
          ),
          child: Padding(
            padding: EdgeInsets.all(compact ? DsSpace.s16 : DsSpace.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s4,
                  children: [
                    Text(
                      t.music.discoverTitle,
                      style: (compact ? theme.typography.heading : theme.typography.display).copyWith(
                        color: colors.text,
                      ),
                    ),
                    Text(t.music.discoverSubtitle, style: theme.typography.body.copyWith(color: colors.textMuted)),
                  ],
                ),
                // The stretch above hands every child a tight width, which
                // would ignore this cap: an Align relaxes it, so the hero
                // search stays a hand-width measure on a wide window.
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: DsSearchField(
                      controller: controller,
                      placeholder: t.music.searchHint,
                      onSubmitted: onSubmit,
                    ),
                  ),
                ),
                if (tags.isNotEmpty)
                  Wrap(
                    spacing: DsSpace.s6,
                    runSpacing: DsSpace.s6,
                    children: [
                      for (final word in tags.take(8))
                        DsChip(
                          label: Text(word),
                          selected: false,
                          onChanged: (_) => onSubmit(word),
                          // The hero's ground is the accent's wash, not the
                          // page's surface: the stock chip is transparent with
                          // a muted outline and disappears into it. The pills
                          // take the surface as their ground, so the words
                          // keep the same contrast they have anywhere else.
                          style: DsChipStyle(
                            background: colors.surface,
                            foreground: colors.text,
                            borderColor: colors.border,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

final class _DiscoverDoors extends ConsumerWidget {
  const _DiscoverDoors({required this.onNavigate});

  final ValueChanged<MusicView> onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final favCount = ref.watch(musicFavouritesProvider.select((list) => list.length));
    final localCount = ref.watch(musicLocalProvider.select((state) => state.tracks.length));
    final dlCount = ref.watch(musicDownloadsProvider.select((list) => list.length));
    final listCount = ref.watch(musicPlaylistsProvider.select((list) => list.length));

    final entries = <({String label, String? badge, DsIconData icon, Color tint, Color iconColor, MusicView target})>[
      (
        label: t.music.discoverFavourites,
        badge: favCount > 0 ? t.music.songsCount(count: favCount) : null,
        icon: DsIcons.heart,
        tint: colors.danger.tint,
        iconColor: colors.danger.text,
        target: MusicView.mine,
      ),
      (
        label: t.music.discoverSonglists,
        badge: listCount > 0 ? t.music.playlistsCount(count: listCount) : null,
        icon: DsIcons.listMusic,
        tint: colors.accentTint,
        iconColor: colors.accentText,
        target: MusicView.songlists,
      ),
      (
        label: t.music.discoverCharts,
        badge: null,
        icon: DsIcons.chartColumn,
        tint: colors.warning.tint,
        iconColor: colors.warning.text,
        target: MusicView.toplists,
      ),
      (
        label: t.music.discoverLocal,
        badge: localCount > 0 ? t.music.songsCount(count: localCount) : null,
        icon: DsIcons.folderOpen,
        tint: colors.info.tint,
        iconColor: colors.info.text,
        target: MusicView.local,
      ),
      (
        label: t.music.discoverDownloads,
        badge: dlCount > 0 ? '$dlCount' : null,
        icon: DsIcons.download,
        tint: colors.success.tint,
        iconColor: colors.success.text,
        target: MusicView.downloads,
      ),
      (
        label: t.music.search,
        badge: null,
        icon: DsIcons.search,
        tint: colors.control,
        iconColor: colors.text,
        target: MusicView.library,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 6
            : constraints.maxWidth >= 560
            ? 3
            : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: entries.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: DsSpace.s12,
            crossAxisSpacing: DsSpace.s12,
            // Grows with the viewer's text size like the recent shelf below:
            // a magnified label + badge pair must not overflow the tile.
            mainAxisExtent: math.max(74, AdaptiveLayoutScope.textScalerOf(context).scale(74)),
          ),
          itemBuilder: (context, index) {
            final item = entries[index];
            return _DoorCard(
              label: item.label,
              badge: item.badge,
              icon: item.icon,
              tint: item.tint,
              iconColor: item.iconColor,
              onPressed: () => onNavigate(item.target),
            );
          },
        );
      },
    );
  }
}

/// Restrained surface card with a soft semantic icon tile — replaces the old
/// solid-rainbow blocks with calm, legible desktop/mobile navigation tiles.
final class _DoorCard extends StatelessWidget {
  const _DoorCard({
    required this.label,
    required this.icon,
    required this.tint,
    required this.iconColor,
    required this.onPressed,
    this.badge,
  });

  final String label;
  final String? badge;
  final DsIconData icon;
  final Color tint;
  final Color iconColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return DsPressable(
      onPressed: onPressed,
      semanticLabel: label,
      builder: (context, states, _) {
        // Focus lights the card the way hover does — a TV remote or a
        // keyboard walks here, and a press without a visible focus point
        // would fire blind.
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
          decoration: DsBoxDecoration(
            color: hovered ? colors.hover : colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(hovered ? colors.accent.withValues(alpha: 0.35) : colors.border)],
          ),
          child: Row(
            spacing: DsSpace.s12,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(theme.radii.control(10))),
                child: Center(child: DsIcon(icon, color: iconColor, size: 19)),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                    ),
                    if (badge != null)
                      Text(
                        badge!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.textMuted, fontSize: 11),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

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
                duration: const Duration(milliseconds: 120),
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
                            duration: const Duration(milliseconds: 120),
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
