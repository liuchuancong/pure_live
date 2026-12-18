import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:path/path.dart' as p;

import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/library/local/music_local.dart' show musicLocalProvider;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart' show musicMainArtist;
import 'package:riverpod_annotation/riverpod_annotation.dart';


part 'music_catalog.g.dart';

/// The library's own shelves: the ways the viewer's songs group into albums,
/// artists, styles and folders.
enum MusicCatalogKind {
  /// Songs filed under one album name.
  album,

  /// Songs credited to one artist.
  artist,

  /// Songs carrying one genre tag.
  genre,

  /// Songs living in one folder.
  folder;

  /// The group key's label in a debug string.
  @override
  String toString() => switch (this) {
    MusicCatalogKind.album => 'album',
    MusicCatalogKind.artist => 'artist',
    MusicCatalogKind.genre => 'genre',
    MusicCatalogKind.folder => 'folder',
  };
}

/// One shelf of the library's catalog: the songs that share an album, an
/// artist, a genre or a folder, and the facts the page header repeats.
final class MusicCatalogGroup {
  /// Creates a group.
  const MusicCatalogGroup({
    required this.kind,
    required this.key,
    required this.name,
    required this.tracks,
    this.year,
    this.directoryPath,
  });

  /// Which shelf this is.
  final MusicCatalogKind kind;

  /// The stable identity the detail page resolves the group by — a name pair
  /// for albums, the artist's or genre's own words, a folder's path.
  final String key;

  /// The display name, exactly as the files credit it; an empty name is the
  /// file's answer that nothing was written, and the page names it plainly.
  final String name;

  /// The songs, in the shelf's own order.
  final List<audio.MusicTrack> tracks;

  /// The release year, when the album's files agree on one.
  final int? year;

  /// The folder's absolute path, for the folder shelf.
  final String? directoryPath;
}

/// The genre line a file carries, read from the scan's metadata.
String musicTrackGenre(audio.MusicTrack track) => (track.metadataValue<String>('genre') ?? '').trim();

/// The library's catalog pool: the device's files first, then the collected
/// songs the files don't hold, each counted once.
///
/// The streamed favourites join the shelves because a library of one's music
/// does not stop at what is on disk — a collected song carries the same album
/// and artist words a file does, and grouping them keeps 专辑 and 艺人 whole.
/// A song that is both a file and a collection stays a file: identity is
/// `sourceId:id`, and the local row wins.
List<audio.MusicTrack> musicCatalogPool(List<audio.MusicTrack> local, List<audio.MusicTrack> favourites) {
  final seen = <String>{};
  return [
    for (final track in [...local, ...favourites])
      if (seen.add(musicTrackKey(track))) track,
  ];
}

String _keyOf(String text) => text.trim().toLowerCase();

int _compareText(String a, String b) => _keyOf(a).compareTo(_keyOf(b));

/// One shelf being built: the songs landing in it while the pool is walked,
/// plus the facts the walk picks up on the way.
final class _Bucket {
  final List<audio.MusicTrack> tracks = [];

  /// The first release year the album's files carry.
  int? year;
}

/// The track-number a local file carries, for the album's own play order.
int? _trackNumberOf(audio.MusicTrack track) => track.metadataValue<int>('trackNumber');

/// Sorts a shelf's rows by record, then title — the artist's and the genre's
/// own filing order.
int _orderRecordTracks(audio.MusicTrack a, audio.MusicTrack b) {
  final byAlbum = _compareText(a.album, b.album);
  if (byAlbum != 0) return byAlbum;
  return _compareText(a.title, b.title);
}

/// The album shelf: the songs grouped by album, an album's own artist
/// belonging to its identity so two records that share a name stay two.
List<MusicCatalogGroup> musicCatalogAlbums(List<audio.MusicTrack> pool) {
  final buckets = <String, _Bucket>{};
  final names = <String, String>{};
  for (final track in pool) {
    final artist = musicMainArtist(track.artist);
    final name = track.album.trim();
    final key = '${_keyOf(name)}|${_keyOf(artist)}';
    names.putIfAbsent(key, () => name);
    buckets.putIfAbsent(key, _Bucket.new).tracks.add(track);
  }
  final keys = buckets.keys.toList()
    ..sort((a, b) {
      final byName = _compareText(names[a]!, names[b]!);
      if (byName != 0) return byName;
      return _compareText(buckets[a]!.tracks.firstOrNull?.artist ?? '', buckets[b]!.tracks.firstOrNull?.artist ?? '');
    });
  return [
    for (final key in keys)
      MusicCatalogGroup(
        kind: MusicCatalogKind.album,
        key: key,
        name: names[key]!,
        tracks: buckets[key]!.tracks..sort(_orderAlbumTracksCompare),
        year: buckets[key]!.year,
      ),
  ];
}

int _orderAlbumTracksCompare(audio.MusicTrack a, audio.MusicTrack b) {
  final aNumber = _trackNumberOf(a);
  final bNumber = _trackNumberOf(b);
  if (aNumber != null && bNumber != null && aNumber != bNumber) return aNumber.compareTo(bNumber);
  if (aNumber != null) return -1;
  if (bNumber != null) return 1;
  return _compareText(a.title, b.title);
}

/// The artist shelf: the songs grouped by their first credit — the module
/// joins several names with `、`, and the page, like the artist page, belongs
/// to the name the song leads with.
List<MusicCatalogGroup> musicCatalogArtists(List<audio.MusicTrack> pool) => _groupByName(
  pool,
  kind: MusicCatalogKind.artist,
  nameOf: (track) => musicMainArtist(track.artist).trim(),
);

/// The genre shelf: the songs grouped by the genre their files carry — the
/// whole line as written, because splitting a tagger's own words invents
/// shelves the files never named. Files with no genre line stay out: there is
/// no style to file them under.
List<MusicCatalogGroup> musicCatalogGenres(List<audio.MusicTrack> pool) => _groupByName(
  pool,
  kind: MusicCatalogKind.genre,
  nameOf: musicTrackGenre,
);

/// The artist's and the genre's shared shape: one shelf per distinct name,
/// rows filed by record then title, shelves alphabetical.
List<MusicCatalogGroup> _groupByName(
  List<audio.MusicTrack> pool, {
  required MusicCatalogKind kind,
  required String Function(audio.MusicTrack track) nameOf,
}) {
  final buckets = <String, _Bucket>{};
  final names = <String, String>{};
  for (final track in pool) {
    final name = nameOf(track);
    if (kind == MusicCatalogKind.genre && name.isEmpty) continue;
    final key = _keyOf(name);
    names.putIfAbsent(key, () => name);
    buckets.putIfAbsent(key, _Bucket.new).tracks.add(track);
  }
  final keys = buckets.keys.toList()..sort((a, b) => _compareText(names[a]!, names[b]!));
  return [
    for (final key in keys)
      MusicCatalogGroup(
        kind: kind,
        key: key,
        name: names[key]!,
        tracks: buckets[key]!.tracks..sort(_orderRecordTracks),
      ),
  ];
}

/// The folder shelf: the directories the files live in, each folder opening
/// on its own file list — the browser the roots list never was.
List<MusicCatalogGroup> musicCatalogFolders(List<audio.MusicTrack> pool) {
  final buckets = <String, _Bucket>{};
  for (final track in pool) {
    final path = track.localPath;
    if (path == null || path.isEmpty) continue;
    final directory = p.canonicalize(p.dirname(path));
    buckets.putIfAbsent(directory, _Bucket.new).tracks.add(track);
  }
  final keys = buckets.keys.toList()..sort((a, b) => _compareText(p.basename(a), p.basename(b)));
  return [
    for (final key in keys)
      MusicCatalogGroup(
        kind: MusicCatalogKind.folder,
        key: key,
        name: p.basename(key),
        directoryPath: key,
        tracks: buckets[key]!.tracks
          ..sort((a, b) => _compareText(p.basename(a.localPath ?? a.id), p.basename(b.localPath ?? b.id))),
      ),
  ];
}

/// The catalog shelves of [kind], rebuilt whenever the library or the
/// collection changes — the grouping is pure, so a shelf is its pool's answer.
@riverpod
List<MusicCatalogGroup> musicCatalogGroups(Ref ref, MusicCatalogKind kind) {
  final local = ref.watch(musicLocalProvider).tracks;
  final favourites = ref.watch(musicFavouritesProvider);
  final pool = musicCatalogPool(local, favourites);
  return switch (kind) {
    MusicCatalogKind.album => musicCatalogAlbums(pool),
    MusicCatalogKind.artist => musicCatalogArtists(pool),
    MusicCatalogKind.genre => musicCatalogGenres(pool),
    MusicCatalogKind.folder => musicCatalogFolders(pool),
  };
}

/// Finds the shelf [key] names inside [groups]; null when the library no
/// longer holds it — a folder dropped or files gone — and the page says so.
MusicCatalogGroup? musicCatalogGroupByKey(List<MusicCatalogGroup> groups, String key) {
  for (final group in groups) {
    if (group.key == key) return group;
  }
  return null;
}
