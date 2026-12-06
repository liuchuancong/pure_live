import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:live_vod/live_vod.dart';

import 'package:pure_live/modules/vod/controller/vod_controller.dart' show kVodFetchTimeout, vodClientProvider;

/// The cinema's six catalogues, in the reference's tab order: Bilibili's own
/// season types — anime, movie, documentary, guochuang, tv, variety.
const List<int> kVodPgcTypes = [1, 2, 3, 4, 5, 7];

/// One catalogue's seasons, the cursor its next page asks with, and its load
/// state.
typedef VodSeasonFeedState = ({
  List<VodSeason> seasons,
  int cursor,
  bool hasMore,
  bool loading,
  bool loaded,

  /// The failure as it was raised; the reader asks the failure text layer
  /// for the viewer's line.
  Object? error,
});

/// The empty page before a catalogue is read — the one shape both the
/// controller's accessor and the page's own fallback answer from, so the
/// two never drift. The accessor's gate answers with the idle default; the
/// page's first frame (before `open`'s write lands) borrows it with
/// [loading] set, so the wall skeletons instead of flashing its empty state.
VodSeasonFeedState seasonFeedInitial({bool loading = false}) =>
    (seasons: const [], cursor: 0, hasMore: true, loading: loading, loaded: false, error: null);

/// The cinema's catalogues, cached per season type.
///
/// A catalogue is cursored rather than paged: each answer names the cursor
/// the next one asks with, and the walk ends when the catalogue says so or
/// when a cursor repeats (a catalogue cannot be walked in place).
final class VodPgcController extends Notifier<Map<int, VodSeasonFeedState>> {
  int _generation = 0;
  final Map<int, int> _failedCursors = {};

  /// Each catalogue's request in flight, so a refresh can wait a slow tail
  /// out instead of being swallowed by it.
  final Map<int, Future<void>> _inflight = {};

  @override
  Map<int, VodSeasonFeedState> build() {
    ref.watch(vodClientProvider);
    _generation++;
    _failedCursors.clear();
    _inflight.clear();
    return const {};
  }

  /// The catalogue of [type], or the empty page before it is read.
  VodSeasonFeedState of(int type) => state[type] ?? seasonFeedInitial();

  /// Reads [type]'s first page when it has none and nothing is in flight.
  Future<void> open(int type) async {
    final feed = of(type);
    if (feed.loaded || feed.loading) return;
    await _load(type, 0);
  }

  /// Reads the cursor that failed again without discarding loaded seasons.
  Future<void> retry(int type) => _load(type, _failedCursors[type] ?? of(type).cursor);

  /// Reads the catalogue's next page when the last answer named one.
  Future<void> loadMore(int type) async {
    final feed = of(type);
    if (feed.loading || !feed.hasMore || !feed.loaded) return;
    await _load(type, feed.cursor);
  }

  /// Reads [type]'s first page again (the refresh button). The press always
  /// lands: an in-flight page of this catalogue is waited out rather than
  /// dropped. (The shared generation is not bumped here: retiring every
  /// catalogue's request would strand the others' loading flags.) Answers
  /// whether the first page landed: a refused ask and a failed one both
  /// answer false, so the page's reload-to-top only moves on a replaced
  /// reading (the areas reload's own contract).
  Future<bool> refresh(int type) async {
    await _inflight[type];
    if (of(type).loading) return false;
    await _load(type, 0);
    final feed = of(type);
    return !feed.loading && feed.error == null;
  }

  Future<void> _load(int type, int cursor) async {
    final current = of(type);
    if (current.loading) return;
    final flight = _run(type, cursor);
    _inflight[type] = flight;
    // This await is the gate's own hold: the refresh waits the same flight
    // out through the map, and only this function closes it — a later
    // request's flight owns the slot then.
    await flight;
    // The slot's flight is done; dropping its completion is the cleanup.
    if (identical(_inflight[type], flight)) unawaited(_inflight.remove(type) ?? Future<void>.value());
  }

  Future<void> _run(int type, int cursor) async {
    final generation = _generation;
    state = {...state, type: _with(of(type), loading: true, clearError: true)};
    try {
      final answer = await ref.read(vodClientProvider).pgcFeed(type: type, cursor: cursor).timeout(kVodFetchTimeout);
      if (!ref.mounted || generation != _generation) return;
      final open = state[type];
      if (open == null) return;
      _failedCursors.remove(type);
      final seasons = cursor == 0 ? answer.seasons : [...open.seasons];
      if (cursor != 0) {
        final seen = {for (final season in seasons) season.seasonId};
        seasons.addAll(answer.seasons.where((season) => seen.add(season.seasonId)));
      }
      state = {
        ...state,
        type: (
          seasons: seasons,
          cursor: answer.cursor,
          hasMore: answer.hasMore && answer.cursor != cursor,
          loading: false,
          loaded: true,
          error: null,
        ),
      };
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      final open = state[type];
      if (open == null) return;
      _failedCursors[type] = cursor;
      state = {
        ...state,
        // The failure keeps the type it was raised with (the search state's
        // rule — wrapping trades the transport's typed sentence for a
        // diagnostic string).
        type: _with(open, loading: false, error: failure),
      };
    }
  }

  VodSeasonFeedState _with(VodSeasonFeedState from, {bool? loading, Object? error, bool clearError = false}) => (
    seasons: from.seasons,
    cursor: from.cursor,
    hasMore: from.hasMore,
    loading: loading ?? from.loading,
    loaded: from.loaded,
    error: clearError ? null : (error ?? from.error),
  );
}

/// The cinema's catalogues.
final vodPgcProvider = NotifierProvider<VodPgcController, Map<int, VodSeasonFeedState>>(VodPgcController.new);

/// One season's page: blurb, episodes and whether the viewer follows it.
final FutureProviderFamily<VodSeasonDetail, int> vodSeasonDetailProvider = FutureProvider.family<VodSeasonDetail, int>((
  ref,
  seasonId,
) {
  return ref.watch(vodClientProvider).seasonDetail(seasonId: seasonId).timeout(kVodFetchTimeout);
});
