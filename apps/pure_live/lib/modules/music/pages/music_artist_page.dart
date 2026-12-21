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
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart' show showAddTracksToPlaylistDialog;
import 'package:pure_live/modules/music/widgets/music_browse_links.dart'
    show openMusicAlbum, openMusicArtist, openMusicArtistAlbums;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart';
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_table_band.dart' show MusicStickyTableBand;

/// How many songs the artist page opens with — the platform's own head of
/// its list stands in for the popularity ranking no endpoint hands out.
const int kMusicArtistHotCount = 10;

/// One artist's page: who they are, the songs the platform credits to them,
/// and their albums — each album opening its own page.
///
/// An empty answer on one half is said plainly (no songs for this artist,
/// no albums listed) instead of the page pretending the other half is all
/// there is.
final class MusicArtistPage extends ConsumerWidget {
  /// The artist called [name] on [sourceId]; [artistId] rides along when the
  /// route knew the platform's own id.
  const MusicArtistPage({required this.sourceId, required this.name, this.artistId, super.key});

  /// The platform that serves the page.
  final String sourceId;

  /// The artist's name, already the first credit of the song it came from.
  final String name;

  /// The platform's artist id, when known.
  final String? artistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final request = (sourceId: sourceId, name: name, artistId: artistId);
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
                MusicBrowseHeader(title: t.music.artistPageTitle),
                Expanded(
                  child: musicArtistSourceIn(ref.watch(musicSourceListProvider), sourceId) == null
                      ? MusicBrowseUnsupported(
                          icon: DsIcons.userRound,
                          title: t.music.artistUnsupported,
                          sourceName: musicBrowseSourceLabel(ref, t, sourceId),
                        )
                      : _ArtistBody(request: request),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The artist once their platform has answered.
final class _ArtistBody extends ConsumerStatefulWidget {
  const _ArtistBody({required this.request});

  final MusicArtistRequest request;

  @override
  ConsumerState<_ArtistBody> createState() => _ArtistBodyState();
}

final class _ArtistBodyState extends ConsumerState<_ArtistBody> {
  /// Whether the song table shows every row the platform credited — the
  /// page opens on the hot ten, the platform's own head of the list, and
  /// the rest stay one verb away.
  bool _showAllSongs = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final ref = this.ref;
    // The page's gutter, the same measure the live module's pages keep.
    final inset = PageLayoutScope.insetOf(context);
    return ref
        .watch(musicArtistProvider(widget.request))
        .when(
          loading: MusicBrowseLoading.new,
          error: (error, _) => MusicBrowseFailure(
            title: t.music.artistLoadFailed,
            error: error,
            onRetry: () => ref.invalidate(musicArtistProvider(widget.request)),
          ),
          data: (detail) {
            if (detail.songs.isEmpty && detail.albums.isEmpty) {
              return Center(
                child: DsEmptyState(
                  icon: const DsIcon(DsIcons.userRound),
                  title: Text(t.music.artistEmptyTitle),
                  description: Text(t.music.artistEmptyDescription),
                ),
              );
            }
            // The hot ten is the page's opening list; the expand verb only
            // exists while the platform credited more than that.
            final shown = _showAllSongs ? detail.songs : detail.songs.take(kMusicArtistHotCount).toList();
            final canExpand = detail.songs.length > kMusicArtistHotCount;
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _ArtistHero(
                    name: detail.name,
                    avatarUri: detail.avatarUri,
                    songs: detail.songs,
                    albumCount: detail.albums.length,
                    sourceId: widget.request.sourceId,
                  ),
                ),
                if (detail.songs.isEmpty) ...[
                  SliverToBoxAdapter(child: MusicBrowseSection(title: t.music.hotSongs)),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: inset, vertical: DsSpace.s8),
                      child: Text(
                        t.music.artistSongsEmpty,
                        style: DsTheme.of(context).typography.body.copyWith(color: DsTheme.colorsOf(context).textMuted),
                      ),
                    ),
                  ),
                ] else ...[
                  // The band under the head stays while the songs move: the
                  // section's name and its expand verb over the column titles,
                  // carrying the page's gutter the way the hero and the rows do.
                  MusicStickyTableBand(
                    leading: Text(
                      t.music.hotSongs,
                      style: DsTheme.of(context).typography.heading.copyWith(color: DsTheme.colorsOf(context).text),
                    ),
                    tools: [
                      if (canExpand)
                        DsLink(
                          label: _showAllSongs
                              ? t.music.artistHotLess
                              : t.music.artistHotMore(count: detail.songs.length),
                          onPressed: () => setState(() => _showAllSongs = !_showAllSongs),
                        ),
                    ],
                  ),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: inset),
                    sliver: SliverList.builder(
                      itemCount: shown.length,
                      itemBuilder: (context, index) =>
                          MusicBrowseRow(tracks: shown, index: index, listName: detail.name),
                    ),
                  ),
                  if (canExpand && !_showAllSongs)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, 0),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: DsButton(
                            variant: DsButtonVariant.secondary,
                            size: DsSize.sm,
                            onPressed: () => setState(() => _showAllSongs = true),
                            child: Text(t.music.artistHotMore(count: detail.songs.length)),
                          ),
                        ),
                      ),
                    ),
                ],
                if (detail.albums.isNotEmpty) ...[
                  // The rail is the first shelf; the wall behind it opens
                  // from here — the platform's own discography where it can
                  // page one, the rail's answer spread out where it cannot.
                  SliverToBoxAdapter(
                    child: MusicBrowseSection(
                      title: t.music.albumPageTitle,
                      trailing: DsLink(
                        label: t.music.allAlbums,
                        onPressed: () => openMusicArtistAlbums(
                          context,
                          sourceId: widget.request.sourceId,
                          artist: detail.name,
                          artistId: detail.artistId,
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: inset),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: DsSpace.s16,
                        children: [
                          for (final album in detail.albums)
                            MusicAlbumCard(
                              album: album,
                              onPressed: () =>
                                  openMusicAlbum(context, sourceId: widget.request.sourceId, albumId: album.id),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                // The singers the platform holds close — a taste answer, so
                // the rail exists only while the platform answers it and
                // hides itself entirely when the read comes back empty.
                if (musicArtistRelationsIn(ref.watch(musicSourceListProvider), widget.request.sourceId) != null)
                  SliverToBoxAdapter(child: _RelatedArtistsRail(request: widget.request)),
                const SliverToBoxAdapter(child: SizedBox(height: DsSpace.s16)),
              ],
            );
          },
        );
  }
}

/// The artist's identity above their lists: the avatar at the design's oval
/// reading size, the name, what the page holds, and the verbs that play the
/// hot songs — or file them in a list.
final class _ArtistHero extends ConsumerWidget {
  const _ArtistHero({
    required this.name,
    required this.avatarUri,
    required this.songs,
    required this.albumCount,
    required this.sourceId,
  });

  final String name;
  final Uri? avatarUri;
  final List<audio.MusicTrack> songs;
  final int albumCount;
  final String sourceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final facts = [
      musicBrowseSourceLabel(ref, t, sourceId),
      if (albumCount > 0) t.music.albumsCount(count: albumCount),
      if (songs.isNotEmpty) t.music.songsCount(count: songs.length),
    ];
    final player = ref.read(musicPlayerProvider.notifier);
    return MusicDetailHero(
      kind: t.music.artistPageTitle,
      fallbackIcon: DsIcons.userRound,
      coverUri: avatarUri,
      fallbackTitle: name,
      title: name,
      facts: facts,
      roundCover: true,
      onPlayAll: songs.isEmpty ? null : () => unawaited(player.playAll(songs)),
      playSemanticLabel: t.music.hotSongs,
      playLabel: t.music.playAll,
      actions: [
        if (songs.isNotEmpty)
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.listPlus, size: 16),
            onPressed: () => unawaited(showAddTracksToPlaylistDialog(context, ref, songs)),
            child: Text(t.music.addToPlaylist),
          ),
      ],
    );
  }
}

/// The platform's related artists, as a rail under the albums.
///
/// The read is a taste answer beside the page's facts, so it loads on its
/// own: a slow or empty relations answer never holds the songs and albums
/// hostage, and a failed one leaves the page as it was without the rail.
final class _RelatedArtistsRail extends ConsumerWidget {
  const _RelatedArtistsRail({required this.request});

  final MusicArtistRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    return ref
        .watch(musicRelatedArtistsProvider(request))
        .when(
          loading: () => const SizedBox.shrink(),
          error: (error, _) => const SizedBox.shrink(),
          data: (artists) {
            if (artists.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MusicBrowseSection(title: t.music.relatedArtists),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: inset),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s16,
                    children: [
                      for (final artist in artists)
                        MusicArtistCard(
                          name: artist.name,
                          sourceLabel: musicBrowseSourceLabel(ref, t, request.sourceId),
                          avatarUri: artist.avatarUri?.toString(),
                          onPressed: () => openMusicArtist(
                            context,
                            sourceId: request.sourceId,
                            artist: artist.name,
                            artistId: artist.artistId,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: DsSpace.s8),
              ],
            );
          },
        );
  }
}
