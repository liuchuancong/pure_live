import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/browse/browse/music_browse.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart' show showAddTracksToPlaylistDialog;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart';
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_table_band.dart' show MusicStickyTableBand;

/// One similar-songs page: the songs the platform holds close to the track
/// that opened it — the「相似歌曲」the player's more menu reaches for while a
/// song plays.
///
/// The page is reachable only from a surface that checked the platform
/// carries `MusicTrackRelations`, so it has no unsupported state to say: a
/// route typed by hand onto a platform without relations lands on the same
/// failure face any other broken read does.
final class MusicSimilarPage extends ConsumerWidget {
  /// The page for the platform's songs close to that track.
  const MusicSimilarPage({
    required this.sourceId,
    required this.trackId,
    required this.title,
    required this.artist,
    this.artistId,
    super.key,
  });

  /// The platform that answers.
  final String sourceId;

  /// The track relations answer for, by its platform id.
  final String trackId;

  /// The track's name, as the route carried it.
  final String title;

  /// The track's credit line, as the route carried it.
  final String artist;

  /// The platform's artist id, when the track attached one.
  final String? artistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final request = (
      sourceId: sourceId,
      trackId: trackId,
      title: title,
      artist: artist,
      artistId: artistId,
    );
    // Escape walks back, the way it leaves the player.
    return CallbackShortcuts(
      bindings: <SingleActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(),
      },
      child: Focus(
        autofocus: true,
        child: ColoredBox(
          color: colors.canvas,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MusicBrowseHeader(title: t.music.similarPageTitle),
                Expanded(child: _SimilarBody(request: request)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The list once the platform has answered.
final class _SimilarBody extends ConsumerWidget {
  const _SimilarBody({required this.request});

  final MusicSimilarRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    // The page's gutter, the same measure the artist page's lists keep.
    final inset = PageLayoutScope.insetOf(context);
    return ref
        .watch(musicSimilarTracksProvider(request))
        .when(
          loading: MusicBrowseLoading.new,
          error: (error, _) => MusicBrowseFailure(
            title: t.music.similarLoadFailed,
            error: error,
            onRetry: () => ref.invalidate(musicSimilarTracksProvider(request)),
          ),
          data: (tracks) {
            if (tracks.isEmpty) {
              return Center(
                child: DsEmptyState(
                  icon: const DsIcon(DsIcons.sparkles),
                  title: Text(t.music.similarEmptyTitle),
                  description: Text(t.music.similarEmptyDescription),
                ),
              );
            }
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _SimilarHero(tracks: tracks, request: request),
                ),
                // The band under the head stays while the songs move: the
                // list's name over the column titles, carrying the page's
                // gutter the way the hero and the rows do.
                MusicStickyTableBand(
                  leading: Text(
                    t.music.similarListHead,
                    style: DsTheme.of(context).typography.heading.copyWith(color: DsTheme.colorsOf(context).text),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: inset),
                  sliver: SliverList.builder(
                    itemCount: tracks.length,
                    itemBuilder: (context, index) =>
                        MusicBrowseRow(tracks: tracks, index: index, listName: t.music.similarPageTitle),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: DsSpace.s16)),
              ],
            );
          },
        );
  }
}

/// The track that opened the page, above its list — the verbs play the whole
/// answer or file it in a list.
final class _SimilarHero extends ConsumerWidget {
  const _SimilarHero({required this.tracks, required this.request});

  final List<audio.MusicTrack> tracks;
  final MusicSimilarRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final player = ref.read(musicPlayerProvider.notifier);
    return MusicDetailHero(
      // The first answer's cover stands in for the opened track's own — the
      // relation list is the point of the page, and a cover borrowed from it
      // keeps the hero from repeating the stage's artwork for no fact.
      coverUri: tracks.first.coverUri,
      fallbackTitle: request.title,
      title: request.title,
      kind: t.music.similarPageTitle,
      fallbackIcon: DsIcons.sparkles,
      facts: [
        request.artist,
        musicBrowseSourceLabel(ref, t, request.sourceId),
        t.music.songsCount(count: tracks.length),
      ],
      onPlayAll: tracks.isEmpty ? null : () => unawaited(player.playAll(tracks)),
      playSemanticLabel: t.music.similarListHead,
      playLabel: t.music.playAll,
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          leading: const DsIcon(DsIcons.listPlus, size: 16),
          onPressed: () => unawaited(showAddTracksToPlaylistDialog(context, ref, tracks)),
          child: Text(t.music.addToPlaylist),
        ),
      ],
    );
  }
}
