import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/modules/music/sources/source_cache/music_source_cache.dart' show CachedLyricSource;

/// One album as the browse pages present it: its identity, its artist and the
/// cover the platform gave.
final class MusicAlbum {
  /// An album page's identity.
  const MusicAlbum({
    required this.id,
    required this.name,
    required this.artist,
    this.artistId,
    this.coverUri,
    this.trackCount = 0,
    this.year,
  });

  /// The platform's album id.
  final String id;

  /// Display name.
  final String name;

  /// The artist line, as the platform credits it.
  final String artist;

  /// The artist's platform id, when the answer carried one.
  final String? artistId;

  /// Cover image.
  final Uri? coverUri;

  /// How many songs the album holds; 0 when the platform never said.
  final int trackCount;

  /// The release year, when the platform said.
  final int? year;
}

/// An album's page: its identity and its songs in the platform's order.
typedef MusicAlbumDetail = ({MusicAlbum album, List<audio.MusicTrack> tracks});

/// An artist's page: who they are, the songs the source credits to them, and
/// their albums.
typedef MusicArtistDetail = ({
  String name,
  String? artistId,
  Uri? avatarUri,
  List<audio.MusicTrack> songs,
  List<MusicAlbum> albums,
});

/// A platform that can answer an album's page beside the source contract.
///
/// Only a platform with a real album endpoint implements this; every other
/// source stays without it, so the pages can say so instead of showing an
/// empty album that looks like the platform's fault.
abstract interface class MusicAlbumSource {
  /// The album [albumId] and its songs.
  Future<MusicAlbumDetail> album(String albumId);
}

/// A platform that can answer an artist's page beside the source contract.
abstract interface class MusicArtistSource {
  /// The artist called [name], and [artistId] when the caller already knows
  /// it, with the songs and albums the platform credits to them.
  Future<MusicArtistDetail> artist(String name, {String? artistId});
}

/// One related artist as a platform's relation endpoint names them: enough to
/// open that artist's own page.
typedef MusicRelatedArtist = ({String name, String? artistId, Uri? avatarUri});

/// A platform that can name artists close to one of its own, beside the
/// source contract.
///
/// The answer is the platform's taste, not a fact: a source without such an
/// endpoint simply stays without the capability, and the pages hide the rail
/// rather than showing an empty one that reads as the platform's fault.
abstract interface class MusicArtistRelations {
  /// The artists the platform holds close to the one called [name], with
  /// [artistId] when the caller already knows it.
  Future<List<MusicRelatedArtist>> relatedArtists(String name, {String? artistId});
}

/// A platform that can name tracks close to one of its own, beside the
/// source contract — the「相似歌曲」a listener reaches for while a song plays.
abstract interface class MusicTrackRelations {
  /// The tracks the platform holds close to [track].
  Future<List<audio.MusicTrack>> similarTracks(audio.MusicTrack track);
}

/// The artist page a platform can build out of its own song search: the
/// tracks whose credit line carries [name], and the albums those very tracks
/// sit on.
///
/// This is deliberately not the platform's discography page: none of the four
/// adapters here speaks the signed endpoint that answers one, so an album kept
/// empty of counts and years stays empty — `0` and null are the model's own
/// "the platform never said".
///
/// The photo comes from whichever adapter put one on its rows: a platform that
/// ships the singer's picture beside the credit line is read from there, and
/// one that does not leaves the card wearing the artist's initials rather than
/// a cover borrowed from a song.
///
/// [albumsAnswered] says whether the platform can open an album at all. An
/// album card that leads to a "this platform cannot show an album" page is
/// worse than no card, so the list stays empty until the platform carries
/// [MusicAlbumSource] too.
Future<MusicArtistDetail> musicArtistPageFromSearch(
  Future<audio.MusicSourcePage<audio.MusicTrack>> Function(String keyword, {int page, int pageSize}) search,
  String name, {
  String? artistId,
  bool albumsAnswered = true,
}) async {
  final subject = musicMainArtist(name);
  final page = await search(subject, pageSize: 100);
  final songs = <audio.MusicTrack>[
    for (final track in page.items)
      if (track.artist.contains(subject)) track,
  ];
  final seen = <String>{};
  final albums = <MusicAlbum>[
    if (albumsAnswered)
      for (final track in songs)
        if (_albumOfSong(track, artistId: artistId) case final album? when seen.add(album.id)) album,
  ];
  return (
    name: subject,
    artistId: artistId,
    avatarUri: songs.map(_avatarOf).whereType<Uri>().firstOrNull,
    songs: songs,
    albums: albums,
  );
}

/// The singer picture a row carried, whenever the row is headlined by the very
/// artist the page is about — a featured player's photo is not the page's.
Uri? _avatarOf(audio.MusicTrack track) {
  if (musicMainArtist(track.artist) != track.artist.trim()) return null;
  final url = '${track.metadata['artistPic'] ?? ''}'.trim();
  return url.isEmpty ? null : Uri.tryParse(url);
}

/// One album as the song that carries it names it: a blank album line and a
/// `0` id are both no album, and the counts and years the search never said
/// stay unset.
MusicAlbum? _albumOfSong(audio.MusicTrack track, {String? artistId}) {
  final name = track.album.trim();
  final id = (track.albumId ?? '').trim();
  if (name.isEmpty || id.isEmpty || id == '0') return null;
  return MusicAlbum(id: id, name: name, artist: track.artist, artistId: artistId, coverUri: track.coverUri);
}

/// The artist a credit line leads with — the module joins several names with
/// `、`, so the first one is the page's subject and the rest are features.
String musicMainArtist(String artist) {
  final separator = artist.indexOf('、');
  return (separator < 0 ? artist : artist.substring(0, separator)).trim();
}

/// A platform that can search its own albums beside the source contract —
/// the 专辑 answers a search carries.
///
/// Only a platform with a real album-search endpoint implements this; the
/// search page hides the tab where none answers, instead of deriving a
/// stand-in that only names the albums a keyword's songs happen to sit on.
abstract interface class MusicAlbumSearch {
  /// The albums whose name or credit line matches [keyword], paged.
  Future<audio.MusicSourcePage<MusicAlbum>> searchAlbums(String keyword, {int page = 1, int pageSize = 20});
}

/// A platform that can name its artists for a keyword beside the source
/// contract — the 艺人 answers a search carries.
abstract interface class MusicArtistSearch {
  /// The artists whose name matches [keyword], paged.
  Future<audio.MusicSourcePage<MusicRelatedArtist>> searchArtists(String keyword, {int page = 1, int pageSize = 20});
}

/// A platform that can page through one artist's albums beside the source
/// contract — the「全部专辑」answer an artist page's rail opens into.
///
/// Newest first where the platform says so; a platform without such an
/// endpoint stays without the capability, and the discography page falls
/// back to the albums the artist page itself answered — one page deep, said
/// plainly.
abstract interface class MusicArtistDiscography {
  /// The artist called [name]'s albums, [page] pages in.
  Future<audio.MusicSourcePage<MusicAlbum>> artistAlbums(
    String name, {
    String? artistId,
    int page = 1,
    int pageSize = 30,
  });
}

/// A platform that can list its own newest albums — the 新碟 answer the
/// discovery page's shelf rides.
///
/// Only a platform with a real new-releases endpoint implements this; the
/// shelf hides where none answers, instead of dressing an arbitrary album
/// search up as 新碟.
abstract interface class MusicNewAlbumsSource {
  /// The platform's newest albums, at most [limit] of them, newest first.
  Future<List<MusicAlbum>> newAlbums({int limit});
}

/// The artists a keyword names, read off the platform's own song search: the
/// credits whose main name carries the keyword, in the answer's own order.
///
/// This is deliberately a derived answer, and it is one page deep — a
/// platform's first hundred song rows are the honest extent of what the
/// keyword can name. A platform with a real artist-search endpoint
/// overrides it; one without still gets a useful artist rail, because the
/// module's own artist page is built the same way.
Future<audio.MusicSourcePage<MusicRelatedArtist>> musicArtistsFromSongSearch(
  Future<audio.MusicSourcePage<audio.MusicTrack>> Function(String keyword, {int page, int pageSize}) search,
  String keyword, {
  int page = 1,
}) async {
  if (page > 1) return const audio.MusicSourcePage.empty();
  final subject = keyword.trim();
  if (subject.isEmpty) return const audio.MusicSourcePage.empty();
  final needle = subject.toLowerCase();
  final answer = await search(subject, page: 1, pageSize: 100);
  final seen = <String, MusicRelatedArtist>{};
  for (final track in answer.items) {
    final name = musicMainArtist(track.artist).trim();
    if (name.isEmpty || !name.toLowerCase().contains(needle)) continue;
    final id = '${track.metadata['artistId'] ?? ''}'.trim();
    final pic = '${track.metadata['artistPic'] ?? ''}'.trim();
    final key = id.isEmpty ? 'name:$name' : 'id:$id';
    seen.putIfAbsent(
      key,
      () => (
        name: name,
        artistId: id.isEmpty ? null : id,
        avatarUri: (id.isEmpty || pic.isEmpty) ? null : Uri.tryParse(pic),
      ),
    );
  }
  final artists = seen.values.toList(growable: false);
  return audio.MusicSourcePage(items: artists, total: artists.length);
}

/// The capability [source] carries, looked for underneath the lyric wrappers.
///
/// The module wraps every platform in [CachedLyricSource] (and the display
/// layer extends it), so the wrappers have to be walked or every decorated
/// source would look incapable.
T? musicCapabilityOf<T extends Object>(audio.MusicSource source) {
  audio.MusicSource? current = source;
  while (current != null) {
    if (current is T) return current as T;
    current = switch (current) {
      CachedLyricSource(:final inner) => inner,
      _ => null,
    };
  }
  return null;
}
