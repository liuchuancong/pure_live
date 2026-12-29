import 'package:flutter/widgets.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/app/navigation/shell_navigation.dart' show pushFromOverlay;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart' show musicMainArtist;

/// The ways into the music module's album and artist pages.
///
/// Kept apart from the pages' own widgets so a row, a stage line and a
/// detail sheet can all open them without the widgets importing each other.
/// Every route open goes through [pushFromOverlay], so a link inside a
/// dialog, menu or panel closes that overlay first instead of landing under
/// it on the page route.

/// The artist id a track carries, when its platform attached one.
String? musicTrackArtistId(audio.MusicTrack track) {
  final id = '${track.metadata['artistId'] ?? ''}'.trim();
  return id.isEmpty ? null : id;
}

/// Opens [albumId]'s page on the platform that serves it.
void openMusicAlbum(BuildContext context, {required String sourceId, required String albumId}) {
  if (albumId.trim().isEmpty || !context.mounted) return;
  pushFromOverlay(context, RouteNames.musicAlbumFor(sourceId, albumId));
}

/// Opens the page of [artist]'s first credit on the platform that serves it.
///
/// A credit naming several artists is the module's own `、` join; the page
/// belongs to the first name, the one the song is really credited to.
void openMusicArtist(BuildContext context, {required String sourceId, required String artist, String? artistId}) {
  final name = musicMainArtist(artist);
  if (name.isEmpty || !context.mounted) return;
  pushFromOverlay(context, RouteNames.musicArtistFor(sourceId, name, artistId: artistId));
}

/// Opens [artist]'s 全部专辑 page on the platform that serves it.
void openMusicArtistAlbums(BuildContext context, {required String sourceId, required String artist, String? artistId}) {
  final name = musicMainArtist(artist);
  if (name.isEmpty || !context.mounted) return;
  pushFromOverlay(context, RouteNames.musicArtistAlbumsFor(sourceId, name, artistId: artistId));
}

/// Opens the similar-songs page for [track] on the platform that serves it.
///
/// The caller has already checked the platform carries
/// `MusicTrackRelations` — a menu row that pushes into「该来源不支持」would
/// be a door to nowhere.
void openMusicSimilar(BuildContext context, {required audio.MusicTrack track}) {
  if (!context.mounted) return;
  pushFromOverlay(
    context,
    RouteNames.musicSimilarFor(
      track.sourceId,
      trackId: track.id,
      title: track.title,
      artist: track.artist,
      artistId: musicTrackArtistId(track),
    ),
  );
}
