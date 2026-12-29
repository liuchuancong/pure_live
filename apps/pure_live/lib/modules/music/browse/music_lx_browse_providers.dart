import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/modules/music/browse/search/music_search.dart' show kMusicSearchAllSourceId;
import 'package:pure_live/modules/music/library/online_playlists/music_online_playlists.dart'
    show MusicOnlinePlaylistDetail;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart'
    show MusicAlbumSearch, MusicArtistSearch, musicCapabilityOf;
import 'package:pure_live/modules/music/sources/browse/music_hot_words.dart' show MusicHotWords;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart';
import 'package:pure_live/modules/music/sources/registry/music_source.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_lx_browse_providers.g.dart';

// Source-isolated browsing. Unlike the legacy providers that silently read
// `musicSourceProvider` (the default setting), these always ask the platform
// named in their key, so switching the browse/search source never mixes two
// platforms' lists or opens an id on the wrong gateway. Kept alive: a page
// answered for one key stays in hand for the walk back.

typedef MusicPlazaPageQuery = ({String sourceId, String tag, String order, int page});
typedef MusicSourceItemKey = ({String sourceId, String id});
typedef MusicCatalogItemsQuery = ({String sourceId, String catalogId, String name});
typedef MusicSonglistSearchQuery = ({String keyword, int page, String sourceId});
typedef MusicSuggestionQuery = ({String sourceId, String query});

/// Finds a source by id among [enabled] sources first, then [all].
audio.MusicSource? musicSourceByIdIn(List<audio.MusicSource> enabled, List<audio.MusicSource> all, String sourceId) {
  for (final source in enabled) {
    if (source.id == sourceId) return source;
  }
  for (final source in all) {
    if (source.id == sourceId) return source;
  }
  return null;
}

audio.MusicSource? _sourceFor(Ref ref, String sourceId) =>
    musicSourceByIdIn(ref.watch(musicSourceListProvider), ref.watch(musicAllSourcesProvider), sourceId);

/// Whether [sourceId] (or `all` when any platform qualifies) has a plaza.
bool musicSourceHasPlaza(List<audio.MusicSource> sources, String sourceId) {
  if (sourceId == kMusicSearchAllSourceId) {
    return sources.any((source) => musicCapabilityOf<OnlinePlaylists>(source) != null);
  }
  for (final source in sources) {
    if (source.id == sourceId) return musicCapabilityOf<OnlinePlaylists>(source) != null;
  }
  return false;
}

/// Enabled sources carrying the online-playlist plaza capability.
List<audio.MusicSource> musicPlazaSources(List<audio.MusicSource> sources) => [
  for (final source in sources)
    if (musicCapabilityOf<OnlinePlaylists>(source) != null) source,
];

/// Enabled sources carrying `SonglistSearch`.
List<audio.MusicSource> musicSonglistSearchSources(List<audio.MusicSource> sources) => [
  for (final source in sources)
    if (musicCapabilityOf<SonglistSearch>(source) != null) source,
];

/// Enabled sources carrying `MusicAlbumSearch`.
List<audio.MusicSource> musicAlbumSearchSources(List<audio.MusicSource> sources) => [
  for (final source in sources)
    if (musicCapabilityOf<MusicAlbumSearch>(source) != null) source,
];

/// Enabled sources carrying `MusicArtistSearch`.
List<audio.MusicSource> musicArtistSearchSources(List<audio.MusicSource> sources) => [
  for (final source in sources)
    if (musicCapabilityOf<MusicArtistSearch>(source) != null) source,
];

@Riverpod(keepAlive: true)
Future<List<MusicPlaylistTag>> musicPlazaHotTagsFor(Ref ref, String sourceId) async {
  final source = _sourceFor(ref, sourceId);
  final plaza = source == null ? null : musicCapabilityOf<OnlinePlaylists>(source);
  if (plaza == null) return const <MusicPlaylistTag>[];
  return await plaza.hotTags();
}

@Riverpod(keepAlive: true)
Future<List<MusicPlaylistTagGroup>> musicPlazaTagGroupsFor(Ref ref, String sourceId) async {
  final source = _sourceFor(ref, sourceId);
  final tree = source == null ? null : musicCapabilityOf<PlaylistTagTree>(source);
  if (tree == null) return const <MusicPlaylistTagGroup>[];
  return await tree.tagGroups();
}

@Riverpod(keepAlive: true)
Future<MusicPlaylistPage> musicPlazaPageFor(Ref ref, MusicPlazaPageQuery query) async {
  final source = _sourceFor(ref, query.sourceId);
  final plaza = source == null ? null : musicCapabilityOf<OnlinePlaylists>(source);
  if (plaza == null) return const MusicPlaylistPage(items: [], total: 0);
  final order = query.order.isNotEmpty ? query.order : (plaza.sorts.firstOrNull?.id ?? '');
  return await plaza.playlists(tag: query.tag, order: order, page: query.page, pageSize: 30);
}

@Riverpod(keepAlive: true)
Future<MusicOnlinePlaylistDetail> musicSourcePlaylistDetailFor(Ref ref, MusicSourceItemKey key) async {
  final source = _sourceFor(ref, key.sourceId);
  final plaza = source == null ? null : musicCapabilityOf<OnlinePlaylists>(source);
  if (plaza == null) throw StateError('playlist unsupported');
  return await plaza.playlistDetail(key.id);
}

@Riverpod(keepAlive: true)
Future<MusicPlaylistPage> musicSonglistSearchFor(Ref ref, MusicSonglistSearchQuery query) async {
  final source = _sourceFor(ref, query.sourceId);
  final search = source == null ? null : musicCapabilityOf<SonglistSearch>(source);
  if (search == null) throw StateError('songlist search unsupported');
  return await search.searchPlaylists(query.keyword, page: query.page);
}

@Riverpod(keepAlive: true)
Future<List<audio.MusicCatalog>> musicSourceCatalogsFor(Ref ref, String sourceId) async {
  final source = _sourceFor(ref, sourceId);
  if (source == null) return const <audio.MusicCatalog>[];
  return await source.catalogs();
}

@Riverpod(keepAlive: true)
Future<audio.MusicSourcePage<audio.MusicTrack>> musicSourceCatalogItemsFor(Ref ref, MusicCatalogItemsQuery key) async {
  final source = _sourceFor(ref, key.sourceId);
  if (source == null) throw StateError('unknown source');
  return await source.catalogItems(audio.MusicCatalog(id: key.catalogId, name: key.name));
}

/// Maps a board's `catalog.id` (`kw:...`, `bilibili:...`) to the module's
/// `sourceId` (`kw`, `bili`, ...). Bilibili's boards carry a `bilibili:` prefix
/// while its source id is `bili`, so this cannot be a bare `split(':')`.
String musicCatalogSourceIdOf(String catalogId, List<audio.MusicSource> sources, {String? fallbackSourceId}) {
  for (final source in sources) {
    if (catalogId.startsWith('${source.id}:')) return source.id;
  }
  if (catalogId.startsWith('bilibili:')) return 'bili';
  final prefix = catalogId.contains(':') ? catalogId.split(':').first : '';
  return prefix.isNotEmpty ? prefix : (fallbackSourceId ?? '');
}

@Riverpod(keepAlive: true)
Future<List<String>> musicHotSearchesFor(Ref ref, String sourceId) async {
  final source = sourceId == kMusicSearchAllSourceId ? ref.watch(musicSourceProvider) : _sourceFor(ref, sourceId);
  final hot = source == null ? null : musicCapabilityOf<MusicHotWords>(source);
  if (hot == null) return const <String>[];
  try {
    return await hot.hotSearches();
  } on Object {
    return const <String>[];
  }
}

@Riverpod(keepAlive: true)
Future<List<String>> musicSearchSuggestionsFor(Ref ref, MusicSuggestionQuery key) async {
  final word = key.query.trim();
  if (word.isEmpty) return const <String>[];
  final source = key.sourceId == kMusicSearchAllSourceId
      ? ref.watch(musicSourceProvider)
      : _sourceFor(ref, key.sourceId);
  final hot = source == null ? null : musicCapabilityOf<MusicHotWords>(source);
  if (hot == null) return const <String>[];
  try {
    return await hot.suggestions(word);
  } on Object {
    return const <String>[];
  }
}
