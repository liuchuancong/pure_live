import 'dart:async' show unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:math' show max;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/modules/music/controller/library/music_playlists.dart' show musicTextSimilarity;
import 'package:pure_live/modules/music/controller/music_source.dart' show musicSourceListProvider, musicSourceProvider;
import 'package:pure_live/modules/music/controller/sources/music_browse_source.dart' show musicCapabilityOf;
import 'package:pure_live/modules/music/controller/sources/music_hot_words.dart' show MusicHotWords;
import 'package:pure_live/modules/music/controller/sources/music_source_failure.dart' show noteMusicSourceSilence;
import 'package:pure_live/shared/network/failure_text.dart';

/// What the library view holds: the committed query, its songs, where the
/// next page asks, the in-flight flag and the last failure.
typedef MusicSearchState = ({
  String query,
  List<audio.MusicTrack> songs,
  int nextPage,
  bool hasMore,
  bool loading,
  String? error,
});

MusicSearchState _initial() =>
    (query: '', songs: const <audio.MusicTrack>[], nextPage: 1, hasMore: true, loading: false, error: null);

/// The page-source choice that searches every platform at once — the
/// reference's 'all' source.
const String kMusicSearchAllSourceId = 'all';

/// The search page's own source: [kMusicSearchAllSourceId] aggregates every
/// platform, a platform id searches only it. Page-local on purpose — it
/// starts on the viewer's default source and never follows it afterwards.
final class MusicSearchSourceController extends Notifier<String> {
  @override
  String build() => ref.read(musicSourceProvider).id;

  /// The page's source choice.
  String get source => state;

  /// Picks [id] for this page's searches.
  set source(String id) => state = id;
}

/// The library search page's source.
final musicSearchSourceIdProvider = NotifierProvider<MusicSearchSourceController, String>(
  MusicSearchSourceController.new,
);

/// The library view's search, paged the way the station's own search pages.
///
/// A newer query always wins: an answer from a search that was replaced
/// drains without writing, so a slow page cannot overwrite a newer one.
final class MusicSearchController extends Notifier<MusicSearchState> {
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
      state = _initial();
      return Future.value();
    }
    _stagnant = 0;
    unawaited(ref.read(musicSearchHistoryProvider.notifier).record(word));
    return _load(word, 1);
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
    state = (
      query: query,
      songs: page == 1 ? const <audio.MusicTrack>[] : state.songs,
      nextPage: state.nextPage,
      hasMore: state.hasMore,
      loading: true,
      error: null,
    );
    try {
      final sourceId = ref.read(musicSearchSourceIdProvider);
      final answer = sourceId == kMusicSearchAllSourceId
          ? await _searchAll(query, page)
          : await _sourceOf(sourceId).search(query, page: page);
      if (!ref.mounted || generation != _generation) return;
      final previous = page == 1 ? const <audio.MusicTrack>[] : state.songs;
      final songs = [...previous];
      final seen = {for (final song in songs) '${song.sourceId}:${song.id}'};
      songs.addAll(answer.items.where((song) => seen.add('${song.sourceId}:${song.id}')));
      // A page that returned nothing the list had not seen is stagnant; two
      // in a row close the paging, so the scroll's end stops asking (the
      // vod search's own fresh-wins rule).
      _stagnant = page > 1 && songs.length == previous.length ? _stagnant + 1 : 0;
      state = (
        query: query,
        songs: songs,
        nextPage: page + 1,
        hasMore: answer.hasMore && _stagnant < 2,
        loading: false,
        error: null,
      );
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      state = (
        query: query,
        songs: state.songs,
        nextPage: page,
        hasMore: false,
        loading: false,
        error: networkFailureText(failure),
      );
    }
  }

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
    ref.read(musicSearchSourceIdProvider.notifier).source = fallback.id;
    return fallback;
  }

  /// The reference's 'all' search: every platform answers the same page
  /// concurrently, a refusal counts as an empty answer, and the merged batch
  /// ranks by how closely `title artist` matches the keyword. One dead site
  /// must not sink the merged batch — but a network that refused every
  /// platform is not a "no results": the last refusal rides out of here so
  /// the search wears its error line, the way the single-source path does,
  /// and every silenced refusal is noted like a 换源 walk's.
  Future<audio.MusicSourcePage<audio.MusicTrack>> _searchAll(String query, int page) async {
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

/// The library view's search.
final musicSearchProvider = NotifierProvider<MusicSearchController, MusicSearchState>(MusicSearchController.new);

/// The boards the module's source advertises (its 排行榜 catalogs).
final musicCatalogsProvider = FutureProvider<List<audio.MusicCatalog>>(
  (ref) => ref.watch(musicSourceProvider).catalogs(),
);

/// One board's songs; a board is one answer and has no pages. The whole
/// answer is kept — a source that describes its own board (cover, blurb)
/// hands that back on the page, and the board's head reads it.
final FutureProviderFamily<audio.MusicSourcePage<audio.MusicTrack>, audio.MusicCatalog> musicCatalogItemsProvider =
    FutureProvider.family<audio.MusicSourcePage<audio.MusicTrack>, audio.MusicCatalog>(
      (ref, catalog) => ref.watch(musicSourceProvider).catalogItems(catalog),
    );

/// The source's top searches, shown while the query box is empty.
///
/// A source that cannot answer simply has none; the idle page then shows only
/// the history, so a failed hot-word request never blocks searching.
final musicHotSearchesProvider = FutureProvider<List<String>>((ref) async {
  try {
    final hot = musicCapabilityOf<MusicHotWords>(ref.watch(musicSourceProvider));
    if (hot == null) return const <String>[];
    return await hot.hotSearches();
  } on Object {
    return const [];
  }
});

/// The completions for the text in the query box; an empty query has none and
/// a source without the capability answers none.
final FutureProviderFamily<List<String>, String> musicSearchSuggestionsProvider =
    FutureProvider.family<List<String>, String>((ref, query) async {
      final word = query.trim();
      if (word.isEmpty) return const <String>[];
      try {
        final hot = musicCapabilityOf<MusicHotWords>(ref.watch(musicSourceProvider));
        if (hot == null) return const <String>[];
        return await hot.suggestions(word);
      } on Object {
        return const [];
      }
    });

/// The preference the recent searches are kept under.
const String kMusicSearchHistoryKey = 'music.search.history';

/// How many searches the module remembers.
const int kMusicSearchHistoryLimit = 20;

/// The queries the viewer searched, newest first — the reference's 搜索历史.
final class MusicSearchHistoryController extends Notifier<List<String>> {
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
  Future<void> record(String query) async {
    final word = query.trim();
    if (word.isEmpty) return;
    if (state.isNotEmpty && state.first.toLowerCase() == word.toLowerCase()) return;
    state = [
      word,
      ...state.where((entry) => entry.toLowerCase() != word.toLowerCase()),
    ].take(kMusicSearchHistoryLimit).toList();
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

/// The viewer's recent searches.
final musicSearchHistoryProvider = NotifierProvider<MusicSearchHistoryController, List<String>>(
  MusicSearchHistoryController.new,
);

/// A word handed to the module's library search from outside (the toolbar's
/// field): the page takes it once — the library view runs it — and clears
/// it, so a back-and-forth never replays it.
final class MusicSearchHandoffController extends Notifier<String?> {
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

/// The word the module's library search should run next.
final musicSearchHandoffProvider = NotifierProvider<MusicSearchHandoffController, String?>(
  MusicSearchHandoffController.new,
);
