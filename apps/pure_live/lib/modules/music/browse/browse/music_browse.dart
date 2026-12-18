import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart';
import 'package:pure_live/modules/music/sources/registry/music_source.dart'
    show musicSourceListProvider, musicSourceProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

// The capability contracts re-exported beside their lookups: a page that
// asks whether a platform carries album/artist/relations browsing imports
// this one file, not the source-layer contract underneath.
export 'package:pure_live/modules/music/sources/browse/music_browse_source.dart'
    show
        MusicAlbum,
        MusicAlbumSource,
        MusicArtistDiscography,
        MusicArtistRelations,
        MusicArtistSource,
        MusicNewAlbumsSource,
        MusicRelatedArtist,
        MusicTrackRelations,
        musicCapabilityOf,
        musicMainArtist;

part 'music_browse.g.dart';

/// One album page's request: the platform that serves it and the album id.
typedef MusicAlbumRequest = ({String sourceId, String albumId});

/// One artist page's request.
typedef MusicArtistRequest = ({String sourceId, String name, String? artistId});

/// The album capability [sourceId] carries, or null when the platform has
/// none — the pages say so rather than asking for an album it cannot serve.
MusicAlbumSource? musicAlbumSourceIn(List<audio.MusicSource> sources, String sourceId) {
  for (final source in sources) {
    if (source.id == sourceId) return musicCapabilityOf<MusicAlbumSource>(source);
  }
  return null;
}

/// The artist capability [sourceId] carries, or null when the platform has
/// none.
MusicArtistSource? musicArtistSourceIn(List<audio.MusicSource> sources, String sourceId) {
  for (final source in sources) {
    if (source.id == sourceId) return musicCapabilityOf<MusicArtistSource>(source);
  }
  return null;
}

/// The artist-relations capability [sourceId] carries, or null when the
/// platform names no related artists.
MusicArtistRelations? musicArtistRelationsIn(List<audio.MusicSource> sources, String sourceId) {
  for (final source in sources) {
    if (source.id == sourceId) return musicCapabilityOf<MusicArtistRelations>(source);
  }
  return null;
}

/// The discography capability [sourceId] carries, or null when the platform
/// cannot page an artist's albums.
MusicArtistDiscography? musicArtistDiscographyIn(List<audio.MusicSource> sources, String sourceId) {
  for (final source in sources) {
    if (source.id == sourceId) return musicCapabilityOf<MusicArtistDiscography>(source);
  }
  return null;
}

/// The new-albums capability [sourceId] carries, or null when the platform
/// has no new-releases endpoint.
MusicNewAlbumsSource? musicNewAlbumsSourceIn(List<audio.MusicSource> sources, String sourceId) {
  for (final source in sources) {
    if (source.id == sourceId) return musicCapabilityOf<MusicNewAlbumsSource>(source);
  }
  return null;
}

/// The active platform's newest albums — the discovery page's 新碟 shelf.
///
/// A platform without a new-releases endpoint answers empty; the shelf
/// hides itself on that, the module's rule for a taste answer that never
/// arrived.
@riverpod
Future<List<MusicAlbum>> musicNewAlbums(Ref ref) async {
  final sources = ref.watch(musicSourceListProvider);
  final sourceId = ref.watch(musicSourceProvider).id;
  final source = musicNewAlbumsSourceIn(sources, sourceId);
  if (source == null) return const <MusicAlbum>[];
  return await source.newAlbums();
}

/// The track-relations capability [sourceId] carries, or null when the
/// platform names no similar songs.
MusicTrackRelations? musicTrackRelationsIn(List<audio.MusicSource> sources, String sourceId) {
  for (final source in sources) {
    if (source.id == sourceId) return musicCapabilityOf<MusicTrackRelations>(source);
  }
  return null;
}

/// One album's page, read from the platform that serves it.
@riverpod
Future<MusicAlbumDetail> musicAlbum(Ref ref, MusicAlbumRequest request) {
  final source = musicAlbumSourceIn(ref.watch(musicSourceListProvider), request.sourceId);
  if (source == null) throw StateError('${request.sourceId} has no album browsing');
  return source.album(request.albumId);
}

/// One artist's page, read from the platform that serves it.
@riverpod
Future<MusicArtistDetail> musicArtist(Ref ref, MusicArtistRequest request) {
  final source = musicArtistSourceIn(ref.watch(musicSourceListProvider), request.sourceId);
  if (source == null) throw StateError('${request.sourceId} has no artist browsing');
  return source.artist(request.name, artistId: request.artistId);
}

/// One page of an artist's discography — the「全部专辑」answer.
///
/// A platform with [MusicArtistDiscography] pages its own endpoint; one
/// without falls back to the albums the artist page itself answered — one
/// page deep, the honest extent of what a derived walk can say.
@riverpod
Future<audio.MusicSourcePage<MusicAlbum>> musicArtistAlbumsPage(
  Ref ref,
  MusicArtistRequest request, {
  int page = 1,
}) async {
  final source = musicArtistDiscographyIn(ref.watch(musicSourceListProvider), request.sourceId);
  if (source == null) {
    if (page > 1) return const audio.MusicSourcePage.empty();
    final detail = await ref.watch(musicArtistProvider(request).future);
    return audio.MusicSourcePage(items: detail.albums, total: detail.albums.length);
  }
  return await source.artistAlbums(request.name, artistId: request.artistId, page: page);
}

/// The artists one artist's page lists as its relations — the platform's own
/// taste, read beside the page itself.
///
/// Only ever watched behind a [musicArtistRelationsIn] check, so an
/// incapable platform never reaches the throw.
@riverpod
Future<List<MusicRelatedArtist>> musicRelatedArtists(Ref ref, MusicArtistRequest request) {
  final source = musicArtistRelationsIn(ref.watch(musicSourceListProvider), request.sourceId);
  if (source == null) throw StateError('${request.sourceId} has no artist relations');
  return source.relatedArtists(request.name, artistId: request.artistId);
}

/// One similar-songs page's request: the track relations answer for. The
/// fields ride the route, so they stay primitives the router can carry.
typedef MusicSimilarRequest = ({String sourceId, String trackId, String title, String artist, String? artistId});

/// The songs one similar-songs page lists, read from the platform that
/// serves it.
///
/// Only ever watched behind a [musicTrackRelationsIn] check, so an
/// incapable platform never reaches the throw.
@riverpod
Future<List<audio.MusicTrack>> musicSimilarTracks(Ref ref, MusicSimilarRequest request) {
  final source = musicTrackRelationsIn(ref.watch(musicSourceListProvider), request.sourceId);
  if (source == null) throw StateError('${request.sourceId} has no track relations');
  return source.similarTracks(
    audio.MusicTrack(
      id: request.trackId,
      sourceId: request.sourceId,
      title: request.title,
      artist: request.artist,
      metadata: {if (request.artistId != null) 'artistId': request.artistId},
    ),
  );
}
