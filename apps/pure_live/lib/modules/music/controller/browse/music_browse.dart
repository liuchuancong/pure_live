import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/modules/music/controller/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/controller/sources/music_browse_source.dart';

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

/// One album's page, read from the platform that serves it.
final FutureProviderFamily<MusicAlbumDetail, MusicAlbumRequest> musicAlbumProvider =
    FutureProvider.family<MusicAlbumDetail, MusicAlbumRequest>((ref, request) {
      final source = musicAlbumSourceIn(ref.watch(musicSourceListProvider), request.sourceId);
      if (source == null) throw StateError('${request.sourceId} has no album browsing');
      return source.album(request.albumId);
    });

/// One artist's page, read from the platform that serves it.
final FutureProviderFamily<MusicArtistDetail, MusicArtistRequest> musicArtistProvider =
    FutureProvider.family<MusicArtistDetail, MusicArtistRequest>((ref, request) {
      final source = musicArtistSourceIn(ref.watch(musicSourceListProvider), request.sourceId);
      if (source == null) throw StateError('${request.sourceId} has no artist browsing');
      return source.artist(request.name, artistId: request.artistId);
    });
