import 'dart:async';
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/modules/hongguo/client/hongguo_client.dart' show hongguoClientProvider, hongguoFailureText;
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart';
import 'package:pure_live/modules/hongguo/official/hongguo_official.dart'
    show HongguoDiscoveryCursor, HongguoSearchCursor, HongguoWebsiteBoard;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'hongguo_feeds.g.dart';

/// One shelf's browse feed: what it holds, the cursor the next page asks,
/// the selection it holds it under, and the ask's state.
typedef HongguoBrowseFeed = ({
  List<HongguoSeries> items,
  HongguoDiscoveryCursor? cursor,
  bool loading,
  bool hasMore,
  String? error,
  Map<String, String> selection,
  List<HongguoFilterRow> groups,

  /// Whether a settled answer — even an empty one — has landed for this
  /// shelf. An empty answer is an answer: without this flag `open` would
  /// re-ask a shelf the platform legitimately answered with zero rows
  /// every time the viewer switched back to it.
  bool read,
});

const HongguoBrowseFeed _idleFeed = (
  items: [],
  cursor: null,
  loading: false,
  hasMore: true,
  error: null,
  selection: {},
  groups: [],
  read: false,
);

/// The browse feeds, one per shelf, straight from the official landpage:
/// the first page carries the selector panel, later pages ride the cursor.
/// A changed selection resets the feed; a shelf's newer ask always wins.
@Riverpod(name: 'hongguoBrowseProvider')
final class HongguoBrowseController extends _$HongguoBrowseController {
  /// The ask each shelf has let out, per genre: a shelf's own newer ask
  /// wins over its older one, and a different shelf's ask never aborts
  /// this one — with one shared counter, a genre switched away from sat
  /// loading forever because another shelf's ask had silenced its answer.
  final Map<String, int> _generations = {};

  @override
  Map<String, HongguoBrowseFeed> build() => const {};

  /// The shelf's feed, or the idle one before it first opens.
  HongguoBrowseFeed feedOf(HongguoGenre genre) => state[genre.name] ?? _idleFeed;

  /// Loads the shelf's first page when it has nothing yet.
  Future<void> open(HongguoGenre genre) {
    final feed = feedOf(genre);
    if (feed.items.isEmpty && !feed.loading && feed.error == null && !feed.read) {
      return _load(genre, feed.selection);
    }
    return Future.value();
  }

  /// Asks the shelf's next page.
  Future<void> loadMore(HongguoGenre genre) {
    final feed = feedOf(genre);
    if (feed.loading || !feed.hasMore || feed.cursor == null) return Future.value();
    return _load(genre, feed.selection, cursor: feed.cursor);
  }

  /// Runs the shelf's ask again from its first page.
  Future<void> retry(HongguoGenre genre) => _load(genre, feedOf(genre).selection);

  /// Chooses [id] under [rowType], or clears the dimension when null; the
  /// feed resets and the ask goes out. A new genre discards the previous
  /// shelf's conditions, as the reference does.
  ///
  /// A 类型 choice replaces the shelf kind — the row's options are the kinds
  /// themselves (`short_play`, `comic_series`) — so the other kinds'
  /// dimensions drop, and the ask rides the chosen kind: the tab's own wire
  /// only stands in when no 类型 was picked.
  Future<void> select(HongguoGenre genre, String rowType, String? id) {
    final selection = Map<String, String>.of(feedOf(genre).selection);
    // A 类型 row rewritten — chosen or dropped back to 全部 — replaces the
    // shelf kind either way, so the other kinds' dimensions drop both ways;
    // clearing only on the select let a deselect carry the old kind's
    // conditions (an old kind's 连载中 filter) into the new kind's ask.
    if (rowType == 'genre') selection.clear();
    if (id == null || id.isEmpty) {
      selection.remove(rowType);
    } else {
      selection[rowType] = id;
    }
    return _load(genre, selection);
  }

  /// Drops every dimension's choice and asks again.
  Future<void> clear(HongguoGenre genre) => _load(genre, const {});

  Future<void> _load(HongguoGenre genre, Map<String, String> selection, {HongguoDiscoveryCursor? cursor}) async {
    final current = feedOf(genre);
    final generation = (_generations[genre.name] ?? 0) + 1;
    _generations[genre.name] = generation;
    _write(genre, (
      items: current.items,
      cursor: cursor,
      loading: true,
      hasMore: current.hasMore,
      error: null,
      selection: selection,
      groups: current.groups,
      read: false,
    ));
    try {
      final page = await ref
          .read(hongguoClientProvider)
          .discovery(selection: _withGenre(genre, selection), cursor: cursor);
      if (!ref.mounted || generation != _generations[genre.name]) return;
      _write(genre, (
        items: cursor == null ? page.items : [...current.items, ...page.items],
        cursor: page.next,
        loading: false,
        hasMore: page.hasMore,
        error: null,
        selection: selection,
        groups: cursor == null ? page.groups : current.groups,
        read: true,
      ));
    } on Object catch (error) {
      appLog.forCategory('hongguo.feed').warning('feed request failed', fields: {'error': '$error'});
      if (!ref.mounted || generation != _generations[genre.name]) return;
      // A first read — or a filter change, which resets to one — that fails
      // must not wear the previous list under the new selection's name: the
      // empty state with its retry is the honest shape and the only way
      // back in. A next page that fails keeps the rows, the cursor and the
      // pager's way forward.
      final keep = cursor != null && current.items.isNotEmpty;
      _write(genre, (
        items: keep ? current.items : const [],
        cursor: keep ? cursor : null,
        loading: false,
        hasMore: keep,
        error: hongguoFailureText(error),
        selection: selection,
        groups: current.groups,
        read: false,
      ));
    }
  }

  /// The shelf's own genre rides along every ask.
  static Map<String, String> _withGenre(HongguoGenre genre, Map<String, String> selection) => {
    if (!selection.containsKey('genre')) 'genre': genre.wire,
    ...selection,
  };

  void _write(HongguoGenre genre, HongguoBrowseFeed feed) {
    state = {...state, genre.name: feed};
  }
}

/// The newest arrivals: the landpage sorted by shelf time with its
/// seven-day window chosen — the freshest list the platform offers a shelf.
typedef HongguoLatestFeed = ({
  List<HongguoSeries> items,
  HongguoDiscoveryCursor? cursor,
  bool loading,
  bool hasMore,
  String? error,

  /// The two pinned dimensions' choices: the audience and the time window.
  Map<String, String> selection,

  /// The selector rows the shelf answered with, the browse feed's same
  /// capture — the chips name the options in the server's own words.
  List<HongguoFilterRow> groups,

  /// The browse feed's `read` flag, same rule: an empty answer is an answer.
  bool read,
});

const HongguoLatestFeed _idleLatestFeed = (
  items: [],
  cursor: null,
  loading: false,
  hasMore: true,
  error: null,
  selection: {},
  groups: [],
  read: false,
);

/// The newest-arrivals feed per shelf, the browse feed with the time sort
/// pinned.
@Riverpod(name: 'hongguoLatestProvider')
final class HongguoLatestController extends _$HongguoLatestController {
  /// The ask each shelf has let out, per genre: the shelf's own newer ask
  /// wins, so two asks racing for one genre settle on the newer answer
  /// instead of whichever came home last.
  final Map<String, int> _generations = {};

  @override
  Map<String, HongguoLatestFeed> build() => const {};

  HongguoLatestFeed feedOf(HongguoGenre genre) => state[genre.name] ?? _idleLatestFeed;

  Future<void> open(HongguoGenre genre) {
    final feed = feedOf(genre);
    if (feed.items.isEmpty && !feed.loading && feed.error == null && !feed.read) return _load(genre, null);
    return Future.value();
  }

  /// Pins one of the shelf's two dimensions — the audience or the time
  /// window — and asks the shelf again from its first page (the browse
  /// shelf's select).
  Future<void> select(HongguoGenre genre, String rowType, String? id) {
    final selection = Map<String, String>.of(feedOf(genre).selection);
    if (id == null || id.isEmpty) {
      selection.remove(rowType);
    } else {
      selection[rowType] = id;
    }
    return _load(genre, selection);
  }

  /// Drops the audience and time-window choices and asks again.
  Future<void> clear(HongguoGenre genre) => _load(genre, const {});

  Future<void> loadMore(HongguoGenre genre) {
    final feed = feedOf(genre);
    if (feed.loading || !feed.hasMore || feed.cursor == null) return Future.value();
    return _load(genre, null, cursor: feed.cursor);
  }

  Future<void> retry(HongguoGenre genre) => _load(genre, null);

  Future<void> _load(HongguoGenre genre, Map<String, String>? selection, {HongguoDiscoveryCursor? cursor}) async {
    final current = feedOf(genre);
    // A null selection keeps the shelf's standing one (an open, a retry, a
    // next page); a map — even an empty one — replaces it (a pick, a reset).
    final picked = selection ?? current.selection;
    final generation = (_generations[genre.name] ?? 0) + 1;
    _generations[genre.name] = generation;
    _write(genre, (
      items: current.items,
      cursor: cursor,
      loading: true,
      hasMore: current.hasMore,
      error: null,
      selection: picked,
      groups: current.groups,
      read: false,
    ));
    try {
      final page = await ref
          .read(hongguoClientProvider)
          .discovery(
            selection: {
              'genre': genre.wire,
              'sort': 'online_time',
              // The shelf's own default window: a week, until the viewer
              // pins one of the server's rows.
              if (!picked.containsKey('online_time')) 'online_time': 'days_7',
              ...picked,
            },
            cursor: cursor,
          );
      if (!ref.mounted || generation != _generations[genre.name]) return;
      _write(genre, (
        items: cursor == null ? page.items : [...current.items, ...page.items],
        cursor: page.next,
        loading: false,
        hasMore: page.hasMore,
        error: null,
        selection: picked,
        groups: cursor == null ? page.groups : current.groups,
        read: true,
      ));
    } on Object catch (error) {
      appLog.forCategory('hongguo.feed').warning('feed request failed', fields: {'error': '$error'});
      if (!ref.mounted || generation != _generations[genre.name]) return;
      // Same shape as the browse shelf: a first read that fails shows its
      // own empty-and-retry, a next page that fails keeps its way forward.
      final keep = cursor != null && current.items.isNotEmpty;
      _write(genre, (
        items: keep ? current.items : const [],
        cursor: keep ? cursor : null,
        loading: false,
        hasMore: keep,
        error: hongguoFailureText(error),
        selection: picked,
        groups: current.groups,
        read: false,
      ));
    }
  }

  void _write(HongguoGenre genre, HongguoLatestFeed feed) {
    state = {...state, genre.name: feed};
  }
}

/// One board's snapshot: its whole list, when it was read, and the ask's
/// shape — a renewal keeps the rows on screen while the new read runs.
typedef HongguoRankFeed = ({List<HongguoSeries> items, int readAt, bool loading, bool renewing, String? error});

const HongguoRankFeed _idleRank = (items: [], readAt: 0, loading: false, renewing: false, error: null);

/// One topic of a board, and how many of its rows carry it.
typedef HongguoRankTopic = ({String topic, int count});

/// The website's four boards, each held as a whole-list session snapshot.
/// A board read is one call at a time; a stale board shows its rows and
/// renews behind them, and only an explicit refresh forces a new read.
@Riverpod(name: 'hongguoRankProvider')
final class HongguoRankController extends _$HongguoRankController {
  /// How long a board's snapshot answers without another read.
  static const Duration ttl = Duration(minutes: 10);

  final Set<String> _inFlight = {};

  @override
  Map<String, HongguoRankFeed> build() => const {};

  /// The board's snapshot.
  HongguoRankFeed feedOf(HongguoWebsiteBoard board) => state[board.name] ?? _idleRank;

  /// The board's rows under [topic] (empty for all of them); the rows keep
  /// the place the board gave them.
  List<HongguoSeries> rowsOf(HongguoWebsiteBoard board, String topic) {
    final items = feedOf(board).items;
    if (topic.isEmpty) return items;
    return [
      for (final series in items)
        if (_topicsOf(series).contains(topic)) series,
    ];
  }

  /// The topics the whole board carries, most frequent first.
  List<HongguoRankTopic> topicsOf(HongguoWebsiteBoard board) {
    final counts = <String, int>{};
    for (final series in feedOf(board).items) {
      for (final topic in _topicsOf(series)) {
        counts[topic] = (counts[topic] ?? 0) + 1;
      }
    }
    final topics = [for (final entry in counts.entries) (topic: entry.key, count: entry.value)]
      ..sort((a, b) => b.count.compareTo(a.count));
    return topics;
  }

  /// Reads the board when nothing answers yet, and renews it quietly when
  /// the held snapshot has gone stale. A failed read keeps its words on the
  /// board until the viewer asks again — the page may call this on every
  /// rebuild, and a platform refusal must not turn into a read storm.
  Future<void> open(HongguoWebsiteBoard board) async {
    final feed = feedOf(board);
    if (feed.loading || _inFlight.contains(board.name)) return;
    if (feed.items.isEmpty) {
      if (feed.error != null) return;
      // An empty answer is an answer too: a settled snapshot — readAt set,
      // still inside the TTL — must not be re-asked on every open.
      if (feed.readAt > 0 && DateTime.now().millisecondsSinceEpoch - feed.readAt <= ttl.inMilliseconds) return;
      await _load(board, renew: false);
      return;
    }
    if (DateTime.now().millisecondsSinceEpoch - feed.readAt > ttl.inMilliseconds) {
      unawaited(_load(board, renew: true));
    }
  }

  /// Reads the board again, in front of the viewer.
  Future<void> refresh(HongguoWebsiteBoard board) {
    if (_inFlight.contains(board.name)) return Future.value();
    return _load(board, renew: feedOf(board).items.isNotEmpty);
  }

  Future<void> _load(HongguoWebsiteBoard board, {required bool renew}) async {
    final held = feedOf(board);
    final key = board.name;
    _inFlight.add(key);
    _write(board, (
      items: held.items,
      readAt: held.readAt,
      loading: !renew,
      renewing: renew,
      error: renew ? held.error : null,
    ));
    try {
      final items = await ref.read(hongguoClientProvider).websiteRankSnapshot(board);
      if (!ref.mounted) return;
      _write(board, (
        items: items,
        readAt: DateTime.now().millisecondsSinceEpoch,
        loading: false,
        renewing: false,
        error: null,
      ));
    } on Object catch (error) {
      appLog.forCategory('hongguo.feed').warning('feed request failed', fields: {'error': '$error'});
      if (!ref.mounted) return;
      // A read that failed leaves the board the viewer was looking at.
      _write(board, (
        items: held.items,
        readAt: held.readAt,
        loading: false,
        renewing: false,
        error: hongguoFailureText(error),
      ));
    } finally {
      _inFlight.remove(key);
    }
  }

  static List<String> _topicsOf(HongguoSeries series) => [
    for (final tag in series.category.split(RegExp(r'\s*/\s*')))
      if (tag.trim().isNotEmpty && !RegExp(r'^[0-9.]+$').hasMatch(tag.trim())) tag.trim(),
  ];

  void _write(HongguoWebsiteBoard board, HongguoRankFeed feed) {
    state = {...state, board.name: feed};
  }
}

/// What the search view holds: the committed query, the shelf it was asked
/// of, its hits, the cursor the next page asks, the words the platform
/// suggests for the half-typed query, and the machine's own search history.
typedef HongguoSearchState = ({
  String query,
  HongguoGenre genre,
  List<HongguoSeries> items,
  HongguoSearchCursor? cursor,
  bool hasMore,
  bool loading,
  String? error,
  List<String> suggestions,
  bool suggesting,
  String? suggestionError,
  List<String> history,
});

/// The most searches kept on this machine — the reference's own number.
/// (The suggestion call's count of eight lives beside its ask in the
/// official client; this constant had no consumer.)
const int kHongguoHistoryCount = 20;

const String _kHistoryKey = 'hongguo.search.history';

/// One search state, with everything the caller did not name cleared.
HongguoSearchState _searchState({
  String query = '',
  HongguoGenre genre = HongguoGenre.shortPlay,
  List<HongguoSeries> items = const [],
  HongguoSearchCursor? cursor,
  bool hasMore = false,
  bool loading = false,
  String? error,
  List<String> suggestions = const [],
  bool suggesting = false,
  String? suggestionError,
  List<String> history = const [],
}) => (
  query: query,
  genre: genre,
  items: items,
  cursor: cursor,
  hasMore: hasMore,
  loading: loading,
  error: error,
  suggestions: suggestions,
  suggesting: suggesting,
  suggestionError: suggestionError,
  history: history,
);

/// The station's search: the app's own endpoint (the richer one), paged by
/// the tab's cursor; the website's page answers that query's pages whenever
/// the app endpoint cannot. Suggestions ride the platform's word list once the
/// typing pauses, and a newer query always wins.
@Riverpod(name: 'hongguoSearchProvider')
final class HongguoSearchController extends _$HongguoSearchController {
  int _generation = 0;
  int _suggestGeneration = 0;
  Timer? _suggestTimer;

  /// Whether this query walked onto the website's search page. The walk stays
  /// there for the rest of that query's pages — asking the endpoint that just
  /// refused again per page would pay a dead round trip and then report a
  /// failure the paged fallback could answer — and a fresh ask resets it.
  bool _websiteTrack = false;

  @override
  HongguoSearchState build() {
    // The pending suggestion ask belongs to this scope: a page that goes
    // away stops asking.
    ref.onDispose(() => _suggestTimer?.cancel());
    return _searchState(history: _readHistory());
  }

  /// Commits [query] from its first page, over [genre]'s shelf; a blank
  /// query clears the results.
  Future<void> search(String query, {HongguoGenre genre = HongguoGenre.shortPlay}) {
    final word = query.trim();
    _suggestTimer?.cancel();
    // A suggestion ask already in flight belongs to the old typing; its late
    // answer must not land its words under the query now being committed.
    _suggestGeneration++;
    if (word.isEmpty) {
      _generation++;
      state = _searchState(history: state.history);
      return Future.value();
    }
    final sameQuery = state.query == word && state.genre == genre;
    return _load(word, genre, null, sameQuery ? state.items : const []);
  }

  /// The next page of the committed query when one is left.
  Future<void> loadMore() {
    if (state.loading || !state.hasMore || state.query.isEmpty || state.cursor == null) return Future.value();
    return _load(state.query, state.genre, state.cursor, state.items);
  }

  /// Runs the committed query again from its first page.
  Future<void> retry() {
    if (state.query.isEmpty) return Future.value();
    return _load(state.query, state.genre, null, state.items);
  }

  /// Asks for words matching [word] once the typing pauses. A blank field
  /// drops the pending ask and the held words; a failed read only says so —
  /// the viewer can still search what they typed.
  void suggest(String word) {
    _suggestTimer?.cancel();
    final clean = word.trim();
    if (clean.isEmpty) {
      _suggestGeneration++;
      state = _copy(suggestions: const [], suggesting: false);
      return;
    }
    _suggestTimer = Timer(const Duration(milliseconds: 350), () => _suggest(clean));
  }

  /// Forgets the machine's own search words; the platform keeps nothing.
  void clearHistory() {
    state = _copy(history: const []);
    try {
      unawaited(StoragePrefs.remove(_kHistoryKey).catchError((Object _) => false));
    } on Object {
      // A closed store loses the history; nothing else is affected.
    }
  }

  /// Forgets one word of the wall, its chip's own ✕ — the same way out the
  /// other stations' walls carry inside their chips.
  void removeHistory(String word) {
    final history = [
      for (final held in state.history)
        if (held != word) held,
    ];
    state = _copy(history: history);
    _persistHistory(history);
  }

  Future<void> _suggest(String word) async {
    final generation = ++_suggestGeneration;
    state = _copy(suggesting: true);
    try {
      final words = await ref.read(hongguoClientProvider).searchSuggestions(word);
      if (!ref.mounted || generation != _suggestGeneration) return;
      state = _copy(suggestions: words, suggesting: false);
    } on Object catch (error) {
      appLog.forCategory('hongguo.feed').warning('feed request failed', fields: {'error': '$error'});
      if (!ref.mounted || generation != _suggestGeneration) return;
      state = _copy(suggestions: const [], suggesting: false, suggestionError: hongguoFailureText(error));
    }
  }

  /// [held] with the series from [page] it does not show yet.
  ///
  /// The website's result pages repeat a row across pages now and then
  /// (measured: page 3 replayed one of the thirty already walked), and a
  /// listing that shows the same drama twice reads as a broken walk rather
  /// than a platform quirk. The page counter still moves by what the platform
  /// served, so a fully duplicate page simply asks for the next one.
  static List<HongguoSeries> _appended(List<HongguoSeries> held, List<HongguoSeries> page) {
    final seen = {for (final series in held) series.seriesId};
    return [
      ...held,
      for (final series in page)
        if (seen.add(series.seriesId)) series,
    ];
  }

  Future<void> _load(String query, HongguoGenre genre, HongguoSearchCursor? cursor, List<HongguoSeries> held) async {
    final generation = ++_generation;
    final history = cursor == null ? _remember(query) : state.history;
    state = _searchState(
      query: query,
      genre: genre,
      items: held,
      cursor: cursor,
      hasMore: true,
      loading: true,
      history: history,
    );
    // A fresh ask — first page or a retry — tries the app endpoint again, so a
    // station that comes back is picked up without leaving the viewer stuck on
    // the fallback for the rest of the run.
    if (cursor == null) _websiteTrack = false;
    if (_websiteTrack) {
      await _loadWebsite(query, genre, cursor?.page ?? 1, held, generation, history);
      return;
    }
    try {
      final result = await ref.read(hongguoClientProvider).appSearch(query, cursor: cursor, genre: genre);
      if (!ref.mounted || generation != _generation) return;
      state = _searchState(
        query: query,
        genre: genre,
        items: cursor == null ? result.items : _appended(held, result.items),
        cursor: result.next,
        hasMore: result.hasMore,
        history: history,
      );
    } on Object catch (error) {
      appLog.forCategory('hongguo.feed').warning('feed request failed', fields: {'error': '$error'});
      if (!ref.mounted || generation != _generation) return;
      // The website's page answers what the app endpoint could not, and it is
      // paged too (measured: pages 1/2/3 each serve ten distinct series), so
      // the walk moves there instead of paying a refused round trip per page
      // and then reporting a failure the fallback could have answered.
      _websiteTrack = true;
      await _loadWebsite(query, genre, cursor?.page ?? 1, held, generation, history, appFailure: error);
    }
  }

  /// One page of the website's own search result.
  ///
  /// The trade to know about: the website answers a word across every shelf —
  /// its rows carry tag strings, not the app's `short_play`/`comic_series`
  /// kind — so a shelf picked by the viewer is not honoured while this track
  /// serves. That was already true of the first page the app endpoint could
  /// not serve; extending it is the choice, and the app endpoint's shelf
  /// filter returns as soon as a fresh ask reaches it.
  Future<void> _loadWebsite(
    String query,
    HongguoGenre genre,
    int page,
    List<HongguoSeries> held,
    int generation,
    List<String> history, {
    Object? appFailure,
  }) async {
    final cursor = HongguoSearchCursor(page: page);
    try {
      final fallback = await ref.read(hongguoClientProvider).websiteSearch(query, page: page);
      if (!ref.mounted || generation != _generation) return;
      state = _searchState(
        query: query,
        genre: genre,
        items: page == 1 ? fallback.items : _appended(held, fallback.items),
        cursor: HongguoSearchCursor(page: page + 1),
        hasMore: fallback.hasMore,
        history: history,
      );
    } on Object catch (error) {
      appLog.forCategory('hongguo.feed').warning('feed request failed', fields: {'error': '$error'});
      if (!ref.mounted || generation != _generation) return;
      // Both doors refused: the words the viewer's own shelf endpoint gave are
      // the more useful of the two, since that is the one the page names. A
      // next page that failed keeps the walk open — rows and cursor stay,
      // one shake must not end it (browse/latest's own rule); a first page
      // with nothing held still lands on the honest empty state.
      state = _searchState(
        query: query,
        genre: genre,
        items: held,
        cursor: cursor,
        hasMore: held.isNotEmpty,
        history: history,
        error: hongguoFailureText(appFailure ?? error),
      );
    }
  }

  /// The held state with only the named parts changed.
  HongguoSearchState _copy({
    List<String>? suggestions,
    bool? suggesting,
    String? suggestionError,
    List<String>? history,
  }) => _searchState(
    query: state.query,
    genre: state.genre,
    items: state.items,
    cursor: state.cursor,
    hasMore: state.hasMore,
    loading: state.loading,
    error: state.error,
    suggestions: suggestions ?? state.suggestions,
    suggesting: suggesting ?? state.suggesting,
    suggestionError: suggestionError == null && suggestions != null ? null : suggestionError ?? state.suggestionError,
    history: history ?? state.history,
  );

  /// The committed word moves to the head of the history, once each.
  List<String> _remember(String query) {
    // The duplicate test reads case-insensitively, the way the live
    // search's history does — one search said twice, not two words.
    final lowered = query.toLowerCase();
    final history = [
      query,
      ...state.history.where((word) => word.toLowerCase() != lowered),
    ].take(kHongguoHistoryCount).toList();
    _persistHistory(history);
    return history;
  }

  static void _persistHistory(List<String> history) {
    try {
      unawaited(StoragePrefs.setString(_kHistoryKey, jsonEncode(history)).catchError((Object _) => false));
    } on Object {
      // A closed store keeps the history for this run only.
    }
  }

  static List<String> _readHistory() {
    try {
      final raw = StoragePrefs.getString(_kHistoryKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List<Object?>) return const [];
      return [
        for (final word in decoded.take(kHongguoHistoryCount))
          if (word is String && word.isNotEmpty) word,
      ];
    } on Object {
      return const [];
    }
  }
}
