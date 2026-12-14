import 'dart:async' show unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:live_vod/live_vod.dart' show VodVideo;
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bilimusic_search.g.dart';

/// One search ask's answer: the word it ran under, the hits it holds (pages
/// appended in order), the source page last answered, whether the source
/// offers more, and the ask's state.
typedef BiliMusicSearchState = ({
  String query,
  List<VodVideo> hits,
  int page,
  bool hasMore,
  bool loading,

  /// A first page that failed leaves this set and the pane's failure face;
  /// an append that failed keeps its rows and the footer's retry.
  String? error,

  /// The ranking the source is asked to sort by (`totalrank` default).
  String order,

  /// The length band the source filters by (0 = all).
  int duration,
});

const BiliMusicSearchState _idleSearch = (
  query: '',
  hits: [],
  page: 1,
  hasMore: false,
  loading: false,
  error: null,
  order: 'totalrank',
  duration: 0,
);

/// One record's read of itself with fields carried over — records do not
/// spread, so every write spells the whole shape and this helper keeps the
/// carries in one place.
BiliMusicSearchState _copyOf(
  BiliMusicSearchState state, {
  String? query,
  List<VodVideo>? hits,
  int? page,
  bool? hasMore,
  bool? loading,
  Object? error = _unchanged,
  String? order,
  int? duration,
}) => (
  query: query ?? state.query,
  hits: hits ?? state.hits,
  page: page ?? state.page,
  hasMore: hasMore ?? state.hasMore,
  loading: loading ?? state.loading,
  error: identical(error, _unchanged) ? state.error : error as String?,
  order: order ?? state.order,
  duration: duration ?? state.duration,
);

/// The carries marker: an error write of `null` must be distinguishable
/// from not touching the error at all.
const Object _unchanged = Object();

/// The words a search word must match to read as a video's address: a pasted
/// `BV…` opens the video itself instead of a result page (the discover
/// view's own rule, moved here with the ask).
final RegExp biliMusicBvidPattern = RegExp(r'\b(BV[0-9A-Za-z]{10})\b');

/// The module's search, one ask in charge: the discover view's hand-rolled
/// state moved here so the view reads state and the controller reads the
/// wire (the module norm; the music module's search controller shape). A
/// newer ask retires the older one's answer, a bvid rides the same counter,
/// and a filter change re-asks the committed word.
@Riverpod(name: 'biliMusicSearchProvider')
final class BiliMusicSearchController extends _$BiliMusicSearchController {
  /// The ask in charge: a newer word (or filter step) invalidates the older
  /// ask, whose late answer must not repaint the list with stale results.
  int _generation = 0;

  @override
  BiliMusicSearchState build() => _idleSearch;

  /// Runs [keyword] as the next ask: a blank word clears back to the
  /// landing, a pasted video address opens the video itself, anything else
  /// is a result ask that also lands in the history.
  Future<void> search(String keyword) async {
    final clean = keyword.trim();
    if (clean.isEmpty) {
      reset();
      return;
    }
    final bvidMatch = biliMusicBvidPattern.firstMatch(clean);
    if (bvidMatch != null) {
      unawaited(_lookupBvid(bvidMatch.group(1)!, raw: clean));
      return;
    }
    final generation = ++_generation;
    state = _copyOf(state, query: clean, hits: const [], page: 1, hasMore: false, loading: true, error: null);
    unawaited(ref.read(biliMusicSearchHistoryProvider.notifier).record(clean));
    await _loadPage(1, fresh: true, generation: generation);
  }

  /// A filter change re-asks the word in force; nothing moves when the
  /// filter is already the one in force (or when nothing is searched).
  Future<void> setOrder(String order) async {
    if (order == state.order || state.query.isEmpty) return;
    state = _copyOf(state, order: order);
    await search(state.query);
  }

  /// The length band's own step, the order's same rule.
  Future<void> setDuration(int duration) async {
    if (duration == state.duration || state.query.isEmpty) return;
    state = _copyOf(state, duration: duration);
    await search(state.query);
  }

  /// The next source page appended to the held rows: the narrow table's
  /// tail ask and the wide pager's walk both land here, and a failed
  /// append keeps its door open for the footer's retry.
  Future<void> loadMore() async {
    if (state.loading || state.query.isEmpty || !state.hasMore) return;
    await _loadPage(state.page + 1, fresh: false, generation: _generation);
  }

  /// The append's manual retry — the footer button's verb when a page came
  /// back refused.
  Future<void> retryAppend() async {
    if (state.loading || state.query.isEmpty) return;
    if (state.hits.isEmpty) {
      await search(state.query);
      return;
    }
    await _loadPage(state.page + 1, fresh: false, generation: _generation);
  }

  /// Back to the landing: an ask in the air must not land after the clear —
  /// its generation check reads this bump and drops the stale answer.
  void reset() {
    _generation++;
    state = _idleSearch;
  }

  Future<void> _loadPage(int page, {required bool fresh, required int generation}) async {
    final asked = state;
    if (!asked.loading) state = _copyOf(state, loading: true);
    try {
      final answer = await ref
          .read(vodClientProvider)
          .search(asked.query, page: page, order: asked.order, duration: asked.duration);
      // A newer ask took over while this one ran: its answer is not this
      // list's anymore.
      if (generation != _generation) return;
      state = _copyOf(
        state,
        page: page,
        hits: fresh ? answer.videos : [...state.hits, ...answer.videos],
        hasMore: answer.hasMore,
        loading: false,
        error: null,
      );
    } on Object catch (failure) {
      if (generation != _generation) return;
      state = _copyOf(
        state,
        loading: false,
        error: vodFailureText(failure),
        // A first page that failed has nothing to continue from; an append
        // that failed keeps its door open — the footer's retry is how the
        // page comes back.
        hasMore: state.hits.isEmpty ? false : null,
      );
    }
  }

  /// The pasted address's own answer: one row, the video itself.
  Future<void> _lookupBvid(String bvid, {required String raw}) async {
    final generation = ++_generation;
    state = _copyOf(state, query: raw, hits: const [], page: 1, hasMore: false, loading: true, error: null);
    unawaited(ref.read(biliMusicSearchHistoryProvider.notifier).record(raw));
    try {
      final detail = await ref.read(vodClientProvider).detail(bvid);
      if (generation != _generation) return;
      state = _copyOf(
        state,
        hits: [
          VodVideo(
            id: detail.bvid.isNotEmpty ? detail.bvid : bvid,
            bvid: detail.bvid.isNotEmpty ? detail.bvid : bvid,
            title: detail.title,
            uploader: detail.uploader,
            coverUrl: detail.coverUrl,
            duration: detail.duration,
          ),
        ],
        loading: false,
      );
    } on Object catch (failure) {
      // A newer ask took over while this lookup ran: its failure is not
      // this field's anymore — the same rule the success path obeys.
      if (generation != _generation) return;
      state = _copyOf(state, loading: false, error: vodFailureText(failure));
    }
  }
}

/// The search words this device asked before, newest first, stored so the
/// wall survives a restart — the hongguo shelf's own history, one source
/// behind the search view's chip wall.
@Riverpod(name: 'biliMusicSearchHistoryProvider')
final class BiliMusicSearchHistoryController extends _$BiliMusicSearchHistoryController {
  /// The wall's own depth: enough to be useful, few enough to stay a wall —
  /// the other stations' same twenty.
  static const int _kHistoryMax = 20;

  static const String _kHistoryKey = 'bilimusic.searchHistory';

  @override
  List<String> build() {
    try {
      final stored = StoragePrefs.getString(_kHistoryKey);
      if (stored == null || stored.isEmpty) return const [];
      final words = (jsonDecode(stored) as List<Object?>).cast<String>();
      return [
        for (final word in words)
          if (word.trim().isNotEmpty) word,
      ];
    } on Object {
      return const [];
    }
  }

  /// Lands a searched word at the wall's head, dropping its older self.
  Future<void> record(String word) async {
    final clean = word.trim();
    if (clean.isEmpty) return;
    state = [
      clean,
      for (final held in state)
        if (held != clean) held,
    ].take(_kHistoryMax).toList(growable: false);
    await _store();
  }

  /// Removes one word from the wall, its chip's own ✕.
  Future<void> remove(String word) async {
    state = [
      for (final held in state)
        if (held != word) held,
    ];
    await _store();
  }

  /// Clears the wall — the destructive confirm's verb.
  Future<void> clear() async {
    state = const [];
    await _store();
  }

  Future<void> _store() async {
    try {
      await StoragePrefs.setString(_kHistoryKey, jsonEncode(state));
    } on Object {
      // A closed store loses the wall; the session's words stay.
    }
  }
}
