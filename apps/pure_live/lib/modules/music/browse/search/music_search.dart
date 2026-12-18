import 'dart:async' show unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:math' show max;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/modules/music/browse/search/music_search_settings.dart' show musicSearchSettingsProvider;
import 'package:pure_live/modules/music/library/playlists/music_playlists.dart' show musicTextSimilarity;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart'
    show MusicAlbum, MusicAlbumSearch, MusicArtistSearch, MusicRelatedArtist, musicCapabilityOf;
import 'package:pure_live/modules/music/sources/browse/music_hot_words.dart' show MusicHotWords;
import 'package:pure_live/modules/music/sources/models/music_source_failure.dart' show noteMusicSourceSilence;
import 'package:pure_live/modules/music/sources/registry/music_source.dart'
    show musicSourceListProvider, musicSourceProvider;
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_search.g.dart';

/// What a search answers with: the songs (the reference's own kind), the
/// albums and the artists the capable platforms answer beside them.
enum MusicSearchKind {
  /// The songs a keyword matches.
  songs,

  /// The albums whose name or credit line matches; only the platforms
  /// carrying a real album-search endpoint answer.
  albums,

  /// The artists whose name matches; every platform answers, the derived
  /// walk when it has no real artist search.
  artists,
}

/// One album answer with its platform tag: the album page's route needs to
/// know which platform to ask, and a merged answer carries hits from
/// several at once.
typedef MusicAlbumHit = ({String sourceId, MusicAlbum album});

/// One artist answer with its platform tag — [MusicAlbumHit]'s rule.
typedef MusicArtistHit = ({String sourceId, MusicRelatedArtist artist});

/// What the library view holds: the committed query, the kind it answers,
/// each kind's hits, where the next page asks, the in-flight flag and the
/// last failure.
typedef MusicSearchState = ({
  String query,
  MusicSearchKind kind,
  List<audio.MusicTrack> songs,
  List<MusicAlbumHit> albums,
  List<MusicArtistHit> artists,
  int nextPage,
  bool hasMore,
  bool loading,
  String? error,
});

MusicSearchState _initial([MusicSearchKind kind = MusicSearchKind.songs]) => (
  query: '',
  kind: kind,
  songs: const <audio.MusicTrack>[],
  albums: const <MusicAlbumHit>[],
  artists: const <MusicArtistHit>[],
  nextPage: 1,
  hasMore: true,
  loading: false,
  error: null,
);

/// The page-source choice that searches every platform at once — the
/// reference's 'all' source.
const String kMusicSearchAllSourceId = 'all';

/// The search page's own source: [kMusicSearchAllSourceId] aggregates every
/// platform, a platform id searches only it. Page-local on purpose — it
/// starts on the viewer's default source and never follows it afterwards.
@Riverpod(keepAlive: true, name: 'musicSearchSourceIdProvider')
final class MusicSearchSourceController extends _$MusicSearchSourceController {
  @override
  String build() => ref.read(musicSourceProvider).id;

  /// Picks [id] for this page's searches.
  // ignore: use_setters_to_change_properties
  void setSource(String id) => state = id;
}

/// The library view's search, paged the way the station's own search pages.
///
/// A newer query always wins: an answer from a search that was replaced
/// drains without writing, so a slow page cannot overwrite a newer one.
@Riverpod(name: 'musicSearchProvider')
final class MusicSearchController extends _$MusicSearchController {
  int _generation = 0;

  /// How many pages in a row came back without one new row: a source that
  /// ignores the page number keeps the scroll asking forever otherwise.
  int _stagnant = 0;

  @override
  MusicSearchState build() => _initial();

  /// Searches [query] from its first page; a blank query clears the results.
  Future<void> search(String query) {
    final word = query.trim();
    if (word.isEmpty) {
      _generation++;
      state = _initial(state.kind);
      return Future.value();
    }
    _stagnant = 0;
    unawaited(ref.read(musicSearchHistoryProvider.notifier).record(word));
    return _load(word, 1);
  }

  /// Flips the answer kind; a committed query re-asks under the new kind
  /// from its first page. The kinds' walks are independent — flipping back
  /// re-asks too, so a stale first page never shows under a fresh word.
  void setKind(MusicSearchKind kind) {
    if (state.kind == kind) return;
    _stagnant = 0;
    final committed = state.query;
    state = (
      query: committed,
      kind: kind,
      songs: const [],
      albums: const [],
      artists: const [],
      nextPage: 1,
      hasMore: true,
      loading: false,
      error: null,
    );
    if (committed.isEmpty) return;
    unawaited(_load(committed, 1));
  }

  /// Loads the next page when one is left.
  Future<void> loadMore() {
    if (state.loading || !state.hasMore || state.query.isEmpty) return Future.value();
    return _load(state.query, state.nextPage);
  }

  /// Runs the committed query again from its first page.
  Future<void> retry() {
    if (state.query.isEmpty) return Future.value();
    return _load(state.query, 1);
  }

  /// Loads the page that failed again, keeping what the search already has —
  /// the tail error row's own verb.
  Future<void> retryPage() {
    if (state.loading || state.query.isEmpty) return Future.value();
    return _load(state.query, state.nextPage);
  }

  Future<void> _load(String query, int page) async {
    final generation = ++_generation;
    final kind = state.kind;
    // A first page replaces the kind's own list and drops the other kinds'
    // lists — they belong to their own tab's walks and must not ride in
    // behind a new word or a new kind.
    state = (
      query: query,
      kind: kind,
      songs: page == 1 || kind != MusicSearchKind.songs ? const <audio.MusicTrack>[] : state.songs,
      albums: page == 1 || kind != MusicSearchKind.albums ? const <MusicAlbumHit>[] : state.albums,
      artists: page == 1 || kind != MusicSearchKind.artists ? const <MusicArtistHit>[] : state.artists,
      nextPage: state.nextPage,
      hasMore: state.hasMore,
      loading: true,
      error: null,
    );
    try {
      final sourceId = ref.read(musicSearchSourceIdProvider);
      switch (kind) {
        case MusicSearchKind.songs:
          final answer = sourceId == kMusicSearchAllSourceId
              ? await _searchAllSongs(query, page)
              : await _sourceOf(sourceId).search(query, page: page);
          await _commitSongs(generation, query, page, answer);
        case MusicSearchKind.albums:
          await _commitAlbums(generation, query, page, await _searchAlbumsOf(sourceId, query, page));
        case MusicSearchKind.artists:
          await _commitArtists(generation, query, page, await _searchArtistsOf(sourceId, query, page));
      }
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      state = (
        query: query,
        kind: kind,
        songs: state.songs,
        albums: state.albums,
        artists: state.artists,
        nextPage: page,
        hasMore: false,
        loading: false,
        error: networkFailureText(failure),
      );
    }
  }

  /// Lands a songs page: the fresh-wins generation checked, the answer
  /// appended onto what the walk holds, duplicates dropped, the stagnation
  /// rule applied (the vod search's own fresh-wins rule).
  Future<void> _commitSongs(
    int generation,
    String query,
    int page,
    audio.MusicSourcePage<audio.MusicTrack> answer,
  ) async {
    if (!ref.mounted || generation != _generation) return;
    final previous = page == 1 ? const <audio.MusicTrack>[] : state.songs;
    final songs = [...previous];
    final seen = {for (final song in songs) '${song.sourceId}:${song.id}'};
    songs.addAll(answer.items.where((song) => seen.add('${song.sourceId}:${song.id}')));
    _stagnant = page > 1 && songs.length == previous.length ? _stagnant + 1 : 0;
    state = (
      query: query,
      kind: MusicSearchKind.songs,
      songs: songs,
      albums: state.albums,
      artists: state.artists,
      nextPage: page + 1,
      hasMore: answer.hasMore && _stagnant < 2,
      loading: false,
      error: null,
    );
  }

  /// Lands an albums page — the songs committer's rule on
  /// platform-tagged hits.
  Future<void> _commitAlbums(
    int generation,
    String query,
    int page,
    audio.MusicSourcePage<MusicAlbumHit> answer,
  ) async {
    if (!ref.mounted || generation != _generation) return;
    final previous = page == 1 ? const <MusicAlbumHit>[] : state.albums;
    final albums = [...previous];
    final seen = {for (final hit in albums) '${hit.sourceId}:${hit.album.id}'};
    albums.addAll(answer.items.where((hit) => seen.add('${hit.sourceId}:${hit.album.id}')));
    _stagnant = page > 1 && albums.length == previous.length ? _stagnant + 1 : 0;
    state = (
      query: query,
      kind: MusicSearchKind.albums,
      songs: state.songs,
      albums: albums,
      artists: state.artists,
      nextPage: page + 1,
      hasMore: answer.hasMore && _stagnant < 2,
      loading: false,
      error: null,
    );
  }

  /// Lands an artists page — the songs committer's rule on
  /// platform-tagged hits.
  Future<void> _commitArtists(
    int generation,
    String query,
    int page,
    audio.MusicSourcePage<MusicArtistHit> answer,
  ) async {
    if (!ref.mounted || generation != _generation) return;
    final previous = page == 1 ? const <MusicArtistHit>[] : state.artists;
    final artists = [...previous];
    final seen = {for (final hit in artists) '${hit.sourceId}:${hit.artist.artistId ?? hit.artist.name}'};
    artists.addAll(answer.items.where((hit) => seen.add('${hit.sourceId}:${hit.artist.artistId ?? hit.artist.name}')));
    _stagnant = page > 1 && artists.length == previous.length ? _stagnant + 1 : 0;
    state = (
      query: query,
      kind: MusicSearchKind.artists,
      songs: state.songs,
      albums: state.albums,
      artists: artists,
      nextPage: page + 1,
      hasMore: answer.hasMore && _stagnant < 2,
      loading: false,
      error: null,
    );
  }

  /// The album answers for [sourceId]: a platform asks its own endpoint, the
  /// merged choice asks every platform that carries the endpoint at once —
  /// a platform without it simply has no albums to contribute, and one dead
  /// site must not sink the merged batch.
  Future<audio.MusicSourcePage<MusicAlbumHit>> _searchAlbumsOf(String sourceId, String query, int page) async {
    final sources = sourceId == kMusicSearchAllSourceId
        ? [
            for (final source in ref.read(musicSourceListProvider))
              if (musicCapabilityOf<MusicAlbumSearch>(source) != null) source,
          ]
        : [_sourceOf(sourceId)];
    var refusals = 0;
    Object? lastFailure;
    final answers = await Future.wait([
      for (final source in sources)
        () async {
          final capability = musicCapabilityOf<MusicAlbumSearch>(source);
          if (capability == null) return const audio.MusicSourcePage<MusicAlbumHit>.empty();
          try {
            final answer = await capability.searchAlbums(query, page: page);
            return audio.MusicSourcePage<MusicAlbumHit>(
              items: [for (final album in answer.items) (sourceId: source.id, album: album)],
              page: answer.page,
              total: answer.total,
              hasMore: answer.hasMore,
            );
          } on Object catch (error, stackTrace) {
            refusals++;
            lastFailure = error;
            noteMusicSourceSilence('${source.id} album search', error, stackTrace);
            return const audio.MusicSourcePage<MusicAlbumHit>.empty();
          }
        }(),
    ]);
    _throwWhenEveryPlatformRefused(sources, refusals, lastFailure);
    final merged = <MusicAlbumHit>[];
    final seen = <String>{};
    var total = 0;
    var hasMore = false;
    for (final answer in answers) {
      total = max(total, answer.total ?? 0);
      hasMore = hasMore || answer.hasMore;
      for (final hit in answer.items) {
        if (seen.add('${hit.sourceId}:${hit.album.id}')) merged.add(hit);
      }
    }
    merged.sort((a, b) => _albumMatch(query, b.album).compareTo(_albumMatch(query, a.album)));
    return audio.MusicSourcePage(items: merged, page: page, total: total, hasMore: hasMore);
  }

  /// The artist answers for [sourceId]: every platform answers — the
  /// derived walk the lx platforms share, the real endpoint where the
  /// platform carries one — merged under the songs' own rules.
  Future<audio.MusicSourcePage<MusicArtistHit>> _searchArtistsOf(String sourceId, String query, int page) async {
    final sources = sourceId == kMusicSearchAllSourceId ? ref.read(musicSourceListProvider) : [_sourceOf(sourceId)];
    var refusals = 0;
    Object? lastFailure;
    final answers = await Future.wait([
      for (final source in sources)
        () async {
          final capability = musicCapabilityOf<MusicArtistSearch>(source);
          if (capability == null) return const audio.MusicSourcePage<MusicArtistHit>.empty();
          try {
            final answer = await capability.searchArtists(query, page: page);
            return audio.MusicSourcePage<MusicArtistHit>(
              items: [for (final artist in answer.items) (sourceId: source.id, artist: artist)],
              page: answer.page,
              total: answer.total,
              hasMore: answer.hasMore,
            );
          } on Object catch (error, stackTrace) {
            refusals++;
            lastFailure = error;
            noteMusicSourceSilence('${source.id} artist search', error, stackTrace);
            return const audio.MusicSourcePage<MusicArtistHit>.empty();
          }
        }(),
    ]);
    _throwWhenEveryPlatformRefused(sources, refusals, lastFailure);
    final merged = <MusicArtistHit>[];
    final seen = <String>{};
    var total = 0;
    var hasMore = false;
    for (final answer in answers) {
      total = max(total, answer.total ?? 0);
      hasMore = hasMore || answer.hasMore;
      for (final hit in answer.items) {
        if (seen.add('${hit.sourceId}:${hit.artist.artistId ?? hit.artist.name}')) merged.add(hit);
      }
    }
    merged.sort(
      (a, b) => musicTextSimilarity(query, b.artist.name).compareTo(musicTextSimilarity(query, a.artist.name)),
    );
    return audio.MusicSourcePage(items: merged, page: page, total: total, hasMore: hasMore);
  }

  /// The merged choice's honesty rule the songs ask already speaks: every
  /// platform refusing is a broken ask, not a clean miss.
  void _throwWhenEveryPlatformRefused(List<audio.MusicSource> sources, int refusals, Object? lastFailure) {
    final failure = lastFailure;
    if (refusals == sources.length && failure is Exception) {
      throw failure;
    }
  }

  /// How closely an album names the keyword — the merged album answers
  /// rank by their name's match, the way the merged songs rank by
  /// `title artist`.
  static double _albumMatch(String query, MusicAlbum album) =>
      max(musicTextSimilarity(query, album.name), musicTextSimilarity(query, album.artist));

  audio.MusicSource _sourceOf(String id) {
    for (final source in ref.read(musicSourceListProvider)) {
      if (source.id == id) return source;
    }
    // The page's choice outlived its source (a script disabled, a source
    // retired): fall back to the viewer's active source — the same rule
    // [musicSourceProvider] speaks — and normalize the stored choice, or
    // every search and retry would fail until the viewer re-picked by hand
    // while the chip still advertised the dead id.
    final fallback = ref.read(musicSourceProvider);
    ref.read(musicSearchSourceIdProvider.notifier).setSource(fallback.id);
    return fallback;
  }

  /// The reference's 'all' search: every platform answers the same page
  /// concurrently, a refusal counts as an empty answer, and the merged batch
  /// ranks by how closely `title artist` matches the keyword. One dead site
  /// must not sink the merged batch — but a network that refused every
  /// platform is not a "no results": the last refusal rides out of here so
  /// the search wears its error line, the way the single-source path does,
  /// and every silenced refusal is noted like a 换源 walk's.
  Future<audio.MusicSourcePage<audio.MusicTrack>> _searchAllSongs(String query, int page) async {
    final sources = ref.read(musicSourceListProvider);
    var refusals = 0;
    Object? lastFailure;
    final answers = await Future.wait([
      for (final source in sources)
        source.search(query, page: page).catchError((Object error, StackTrace stackTrace) {
          refusals++;
          lastFailure = error;
          noteMusicSourceSilence('${source.id} search all', error, stackTrace);
          return const audio.MusicSourcePage<audio.MusicTrack>.empty();
        }),
    ]);
    final failure = lastFailure;
    if (refusals == sources.length && failure is Exception) {
      // Every platform refused: the merged "empty" would read as a miss.
      // A refusal shaped like an Error — an adapter bug, not a transport
      // state — stays tolerated: it is already noted above, and the
      // aggregate's job is what any surviving platform holds, of which
      // there are none.
      throw failure;
    }
    final merged = <audio.MusicTrack>[];
    final seen = <String>{};
    var total = 0;
    var hasMore = false;
    for (final answer in answers) {
      total = max(total, answer.total ?? 0);
      hasMore = hasMore || answer.hasMore;
      for (final song in answer.items) {
        if (seen.add('${song.sourceId}:${song.id}')) merged.add(song);
      }
    }
    merged.sort(
      (a, b) => musicTextSimilarity(
        query,
        '${b.title} ${b.artist}',
      ).compareTo(musicTextSimilarity(query, '${a.title} ${a.artist}')),
    );
    return audio.MusicSourcePage(items: merged, page: page, total: total, hasMore: hasMore);
  }
}

/// The boards the module's source advertises (its 排行榜 catalogs).
@Riverpod(keepAlive: true)
Future<List<audio.MusicCatalog>> musicCatalogs(Ref ref) => ref.watch(musicSourceProvider).catalogs();

/// One board's songs; a board is one answer and has no pages. The whole
/// answer is kept — a source that describes its own board (cover, blurb)
/// hands that back on the page, and the board's head reads it.
@Riverpod(keepAlive: true)
Future<audio.MusicSourcePage<audio.MusicTrack>> musicCatalogItems(Ref ref, audio.MusicCatalog catalog) =>
    ref.watch(musicSourceProvider).catalogItems(catalog);

/// The source's top searches, shown while the query box is empty.
///
/// A source that cannot answer simply has none; the idle page then shows only
/// the history, so a failed hot-word request never blocks searching.
@riverpod
Future<List<String>> musicHotSearches(Ref ref) async {
  try {
    final hot = musicCapabilityOf<MusicHotWords>(ref.watch(musicSourceProvider));
    if (hot == null) return const <String>[];
    return await hot.hotSearches();
  } on Object {
    return const [];
  }
}

/// The completions for the text in the query box; an empty query has none and
/// a source without the capability answers none.
@riverpod
Future<List<String>> musicSearchSuggestions(Ref ref, String query) async {
  final word = query.trim();
  if (word.isEmpty) return const <String>[];
  try {
    final hot = musicCapabilityOf<MusicHotWords>(ref.watch(musicSourceProvider));
    if (hot == null) return const <String>[];
    return await hot.suggestions(word);
  } on Object {
    return const [];
  }
}

/// The preference the recent searches are kept under.
const String kMusicSearchHistoryKey = 'music.search.history';

/// How many searches the module remembers.
const int kMusicSearchHistoryLimit = 20;

/// The queries the viewer searched, newest first — the reference's 搜索历史.
@Riverpod(keepAlive: true, name: 'musicSearchHistoryProvider')
final class MusicSearchHistoryController extends _$MusicSearchHistoryController {
  @override
  List<String> build() {
    try {
      final raw = StoragePrefs.getString(kMusicSearchHistoryKey);
      if (raw == null || raw.isEmpty) return const [];
      final json = jsonDecode(raw);
      if (json is! List) return const [];
      return [
        for (final entry in json)
          if (entry is String && entry.trim().isNotEmpty) entry,
      ];
    } on Object {
      return const [];
    }
  }

  /// Puts [query] at the front, dropping an older copy. The duplicate test
  /// reads case-insensitively, the way the live search's history does — a
  /// re-ask of "abc" after "ABC" is one search said twice, not two words.
  /// The cap is the viewer's own: the search settings' limit, so a closed
  /// history remembers nothing new.
  Future<void> record(String query) async {
    final word = query.trim();
    if (word.isEmpty) return;
    final limit = ref.read(musicSearchSettingsProvider).historyLimit;
    if (limit <= 0) return;
    if (state.isNotEmpty && state.first.toLowerCase() == word.toLowerCase()) return;
    state = [word, ...state.where((entry) => entry.toLowerCase() != word.toLowerCase())].take(limit).toList();
    await _save();
  }

  /// Forgets one query.
  Future<void> remove(String query) async {
    state = [
      for (final entry in state)
        if (entry != query) entry,
    ];
    await _save();
  }

  /// Forgets every query.
  Future<void> clear() async {
    state = const [];
    await _save();
  }

  Future<void> _save() async {
    try {
      await StoragePrefs.setString(kMusicSearchHistoryKey, jsonEncode(state));
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// A word handed to the module's library search from outside (the toolbar's
/// field): the page takes it once — the library view runs it — and clears
/// it, so a back-and-forth never replays it.
@Riverpod(keepAlive: true, name: 'musicSearchHandoffProvider')
final class MusicSearchHandoffController extends _$MusicSearchHandoffController {
  @override
  String? build() => null;

  /// Hands [word] to the music page (taken once on arrival).
  // ignore: use_setters_to_change_properties
  void hand(String word) => state = word;

  /// Takes the word (null when none was handed).
  String? take() {
    final word = state;
    state = null;
    return word;
  }
}
