import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/browse/music_lx_browse_providers.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider, musicSourceProvider;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicMosaicCover, musicPlaylistInfoHeight;
import 'package:pure_live/modules/music/widgets/music_cover_card.dart';
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

const int _kCoverRecords = 8;
const int _kCoverLines = 3;

/// A board as a cover card: its cover (or mosaic) over the top three songs on
/// a legible dark scrim, the board's name and count beneath, and a play disc
/// that REALLY plays the board (never bubbles into `onOpen`).
final class MusicChartCard extends ConsumerWidget {
  const MusicChartCard({required this.catalog, this.onOpen, super.key});

  final audio.MusicCatalog catalog;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final sources = ref.watch(musicSourceListProvider);
    final defaultSourceId = ref.watch(musicSourceProvider.select((s) => s.id));
    final sourceId = musicCatalogSourceIdOf(catalog.id, sources, fallbackSourceId: defaultSourceId);
    final query = (sourceId: sourceId, catalogId: catalog.id, name: catalog.name);
    final answer = ref.watch(musicSourceCatalogItemsForProvider(query));
    return answer.when(
      loading: () => const _ChartCardSkeleton(),
      error: (error, _) => MusicCoverCard(
        title: catalog.name,
        imageUrl: '',
        metadata: t.common.refreshFailed,
        bare: true,
        onOpen: () => ref.invalidate(musicSourceCatalogItemsForProvider(query)),
      ),
      data: (page) {
        final songs = page.items;
        return MusicCoverCard(
          title: page.catalog?.name ?? catalog.name,
          imageUrl: '',
          metadata: t.music.songsCount(count: songs.length),
          bare: true,
          onOpen: onOpen,
          onPlay: songs.isEmpty ? null : () => unawaited(ref.read(musicPlayerProvider.notifier).playAll(songs)),
          cover: MusicChartCover(catalog: page.catalog ?? catalog, tracks: songs.take(_kCoverRecords).toList()),
        );
      },
    );
  }
}

/// The board's cover with its first three songs listed on a strong dark foot
/// scrim — white text on dark scrim stays legible over any bright cover.
final class MusicChartCover extends StatelessWidget {
  const MusicChartCover({required this.catalog, required this.tracks, super.key});

  final audio.MusicCatalog catalog;
  final List<audio.MusicTrack> tracks;

  static const double _rankWidth = 14;

  @override
  Widget build(BuildContext context) {
    final boardCover = catalog.coverUri?.toString();
    final recordCovers = [
      for (final track in tracks)
        if (track.coverUri != null) track.coverUri.toString(),
    ];
    final Widget art;
    if ((boardCover ?? '').isNotEmpty) {
      art = DsImage(
        image: cachedImage(boardCover!, policy: ImageCachePolicies.albumCover),
        aspectRatio: 1,
        semanticLabel: catalog.name,
        fallback: _ChartGlyph(toneKey: catalog.id),
      );
    } else if (recordCovers.length >= 4) {
      art = MusicMosaicCover(imageUrls: recordCovers, fallbackTitle: catalog.name);
    } else if (recordCovers.isNotEmpty) {
      art = DsImage(
        image: cachedImage(recordCovers.first, policy: ImageCachePolicies.albumCover),
        aspectRatio: 1,
        semanticLabel: catalog.name,
        fallback: _ChartGlyph(toneKey: catalog.id),
      );
    } else {
      art = _ChartGlyph(toneKey: catalog.id);
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        art,
        if (tracks.isNotEmpty)
          PositionedDirectional(
            start: 0,
            end: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topCenter,
                  end: AlignmentDirectional.bottomCenter,
                  colors: [Color(0x00000000), Color(0xB3000000), Color(0xE6000000)],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(DsSpace.s8, DsSpace.s24, DsSpace.s8, DsSpace.s8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s3,
                  children: [
                    for (final (index, track) in tracks.take(_kCoverLines).indexed)
                      Row(
                        spacing: DsSpace.s6,
                        children: [
                          SizedBox(
                            width: _rankWidth,
                            child: Text(
                              '${index + 1}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: switch (index) {
                                  0 => const Color(0xFFFFD166),
                                  _ => OnVideoColors.foreground,
                                },
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: OnVideoColors.foreground,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

final class _ChartGlyph extends StatelessWidget {
  const _ChartGlyph({required this.toneKey});

  final String toneKey;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final (tone, ink) = DsAvatar.toneColors(colors, DsAvatar.toneFor(toneKey));
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [tone, colors.canvas],
        ),
      ),
      child: Center(child: DsIcon(DsIcons.trophy, size: 40, color: ink)),
    );
  }
}

const double kMusicChartCardWidth = 176;
const int kMusicChartCardMinColumns = 2;
const int kMusicChartCardMaxColumns = 8;

/// Column count for a board wall: monotone non-decreasing with [width], never
/// forcing two tiny columns on a sub-300px strip.
int musicChartColumnsFor(double width) =>
    math.min(kMusicChartCardMaxColumns, math.max(width < 300 ? 1 : kMusicChartCardMinColumns, (width / kMusicChartCardWidth).floor()));

/// Boards as a responsive wall of square cards.
final class MusicChartWall extends StatelessWidget {
  const MusicChartWall({required this.boards, required this.onOpen, super.key});

  final List<audio.MusicCatalog> boards;
  final ValueChanged<audio.MusicCatalog> onOpen;

  static const double _gap = DsSpace.s16;
  static const double _rowGap = DsSpace.s20;

  static double rowHeightFor(BuildContext context, double width) {
    final columns = musicChartColumnsFor(width);
    final cover = (width - _gap * (columns - 1)) / columns;
    return cover + musicPlaylistInfoHeight(context);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = musicChartColumnsFor(width);
        final cardWidth = math.max<double>(0, (width - _gap * (columns - 1)) / columns);
        return Wrap(
          spacing: _gap,
          runSpacing: _rowGap,
          children: [
            for (final board in boards)
              SizedBox(
                width: cardWidth,
                child: MusicChartCard(catalog: board, onOpen: () => onOpen(board)),
              ),
          ],
        );
      },
    );
  }
}

final class _ChartCardSkeleton extends StatelessWidget {
  const _ChartCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const AspectRatio(aspectRatio: 1, child: DsSkeleton.block(width: double.infinity, height: double.infinity)),
          Padding(
            padding: const EdgeInsets.fromLTRB(DsSpace.s4, DsSpace.s8, DsSpace.s4, DsSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s8,
              children: [
                DsSkeleton(width: math.min(96, math.max<double>(24, constraints.maxWidth - 16)), height: 12),
                const DsSkeleton(width: 56, height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
