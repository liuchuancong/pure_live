import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/browse/search/music_search.dart' show musicCatalogItemsProvider;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicMosaicCover;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart' show AdaptiveLayoutScope;
import 'package:pure_live/shared/music/music_cover_card.dart';

/// How many leading records a board's cover keeps for its mosaic, and how
/// many of its songs the cover lists over its foot.
const int _kCoverRecords = 8;
const int _kCoverLines = 3;

/// A board as a card of a wall: its picture — the platform's own cover, or
/// the mosaic of the records on it — with the first three songs listed over
/// the cover's foot, and the board's name and its count under it. The hover
/// disc plays the board from its top; opening the card walks into its page.
/// The landing page's 排行榜 shelf and the charts page's wall are both built
/// of this one card.
final class MusicChartCard extends ConsumerWidget {
  /// Draws [catalog]; [onOpen] walks into the board's own page.
  const MusicChartCard({required this.catalog, this.onOpen, super.key});

  final audio.MusicCatalog catalog;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final answer = ref.watch(musicCatalogItemsProvider(catalog));
    return answer.when(
      loading: () => const _ChartCardSkeleton(),
      // The failed card is its own retry: its line says the board did not
      // come, and a tap asks again.
      error: (error, _) => MusicCoverCard(
        title: catalog.name,
        imageUrl: '',
        cover: _ChartGlyph(toneKey: catalog.id),
        metadata: t.common.refreshFailed,
        bare: true,
        onOpen: () => ref.invalidate(musicCatalogItemsProvider(catalog)),
      ),
      data: (page) {
        final songs = page.items;
        return MusicCoverCard(
          title: catalog.name,
          imageUrl: '',
          metadata: t.music.songsCount(count: songs.length),
          bare: true,
          onOpen: onOpen,
          onPlay: songs.isEmpty ? null : () => unawaited(ref.read(musicPlayerProvider.notifier).playAll(songs)),
          cover: MusicChartCover(catalog: catalog, tracks: songs.take(_kCoverRecords).toList()),
        );
      },
    );
  }
}

/// A board's picture: the platform's own cover when it carries one, else the
/// mosaic of its leading records — the way the reference players show a board
/// by what is on it — with the first songs listed over the foot on a wash of
/// the page's own canvas. A board with neither picture keeps the tinted
/// glyph.
final class MusicChartCover extends StatelessWidget {
  /// Draws [catalog] over its first [tracks].
  const MusicChartCover({required this.catalog, required this.tracks, super.key});

  final audio.MusicCatalog catalog;

  /// The board's songs as they were fetched, in board order.
  final List<audio.MusicTrack> tracks;

  /// The rank numeral's column.
  static const double _rankWidth = 12;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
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
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topCenter,
                  end: AlignmentDirectional.bottomCenter,
                  colors: [colors.canvas.withValues(alpha: 0), colors.canvas.withValues(alpha: 0.94)],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(DsSpace.s8, DsSpace.s20, DsSpace.s8, DsSpace.s8),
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
                              style: theme.typography.numeric(
                                theme.typography.caption.copyWith(
                                  color: switch (index) {
                                    0 => colors.warning.text,
                                    1 => colors.text,
                                    _ => colors.accentText,
                                  },
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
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
                                    text: ' · ${track.artist}',
                                    style: TextStyle(color: colors.textMuted, fontSize: 11),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.text, fontWeight: FontWeight.w500),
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

/// The board's stand-in when no picture came: the trophy on a tint of the
/// board's own tone — the avatar palette's, picked by the board's id, so a
/// wall of cover-less boards still tells one from the next — easing down
/// into the page's canvas, in the theme's own colours.
final class _ChartGlyph extends StatelessWidget {
  const _ChartGlyph({required this.toneKey});

  /// What picks the tone: the board's id, the same for the same board.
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

/// The width a board card wants — the landing page's shelf cover width, so
/// the walls keep one rhythm — and the fewest and the most that stand beside
/// each other.
const double kMusicChartCardWidth = 176;
const int kMusicChartCardMinColumns = 2;
const int kMusicChartCardMaxColumns = 8;

/// How many board cards a wall keeps beside each other for the width it has.
int musicChartColumnsFor(double width) =>
    math.min(kMusicChartCardMaxColumns, math.max(kMusicChartCardMinColumns, (width / kMusicChartCardWidth).floor()));

/// Boards as a wall of cards: as many beside each other as the width holds,
/// each opening its own page. The wall lays itself out at its content's
/// height — the page around it scrolls.
final class MusicChartWall extends StatelessWidget {
  /// Lays [boards] out; a card's press hands its board to [onOpen].
  const MusicChartWall({required this.boards, required this.onOpen, super.key});

  final List<audio.MusicCatalog> boards;
  final ValueChanged<audio.MusicCatalog> onOpen;

  /// The gaps between the cards.
  static const double _gap = DsSpace.s16;
  static const double _rowGap = DsSpace.s20;

  /// The height one row of the wall takes at [width] before any board has
  /// landed: a placeholder of it keeps the page from jumping when they do.
  /// The cover is the card's square, the block under it the name and the
  /// count as the text scaler grows them.
  static double rowHeightFor(BuildContext context, double width) {
    final columns = musicChartColumnsFor(width);
    final cover = (width - _gap * (columns - 1)) / columns;
    return cover + AdaptiveLayoutScope.textScalerOf(context).scale(60);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = musicChartColumnsFor(width);
        final cardWidth = (width - _gap * (columns - 1)) / columns;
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

/// The card's silhouette while its board is on its way: the cover's block
/// over two short lines where the name and the count will sit, padded the
/// way the bare card's words are so the wall does not shift when they land.
final class _ChartCardSkeleton extends StatelessWidget {
  const _ChartCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(aspectRatio: 1, child: DsSkeleton.block(height: double.infinity)),
        Padding(
          padding: EdgeInsets.fromLTRB(DsSpace.s4, DsSpace.s8, DsSpace.s4, DsSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s8,
            children: [DsSkeleton(width: 96, height: 12), DsSkeleton(width: 56, height: 10)],
          ),
        ),
      ],
    );
  }
}
