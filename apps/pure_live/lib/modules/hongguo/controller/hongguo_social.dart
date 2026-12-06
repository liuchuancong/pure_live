import 'dart:async' show Timer, unawaited;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_net/live_net.dart' show ClientProfile;

import 'package:pure_live/app/app.dart' show networkFactoryProvider;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/modules/hongguo/controller/hongguo_client.dart' show hongguoFailureText;
import 'package:pure_live/modules/hongguo/controller/hongguo_comfort.dart' show HongguoRecoveryBudget;
import 'package:pure_live/modules/hongguo/official/hongguo_comments.dart' show HongguoComment, HongguoCommentClient;
import 'package:pure_live/modules/hongguo/official/hongguo_public_reviews.dart'
    show HongguoPublicReviews, HongguoPublicReviewsClient;
import 'package:pure_live/modules/hongguo/official/hongguo_related.dart' show HongguoRelatedClient, HongguoRelatedWork;

/// The comment client over the shared transport.
final hongguoCommentClientProvider = Provider<HongguoCommentClient>((ref) {
  return HongguoCommentClient(http: ref.watch(networkFactoryProvider).create(profile: ClientProfile.api));
});

/// The public review reader over the shared transport.
final hongguoPublicReviewsClientProvider = Provider<HongguoPublicReviewsClient>((ref) {
  return HongguoPublicReviewsClient(http: ref.watch(networkFactoryProvider).create(profile: ClientProfile.api));
});

/// The related/reservation client over the shared transport.
final hongguoRelatedClientProvider = Provider<HongguoRelatedClient>((ref) {
  return HongguoRelatedClient(http: ref.watch(networkFactoryProvider).create(profile: ClientProfile.api));
});

/// One episode's comment list: its pages, the cursor, the ask's state.
typedef HongguoCommentsState = ({
  List<HongguoComment> items,
  int total,
  String cursor,
  bool hasMore,
  bool loading,
  String? error,
});

const HongguoCommentsState _idleComments = (
  items: [],
  total: 0,
  cursor: '',
  hasMore: false,
  loading: false,
  error: null,
);

/// Owns one episode's comment list; keyed swaps reset it.
final class HongguoCommentsController extends Notifier<HongguoCommentsState> {
  String _key = '';

  /// The ask in flight: a keyed swap while one runs would let the stale
  /// answer land on the new pair's page — the current ask is the only one
  /// allowed to write.
  int _generation = 0;

  @override
  HongguoCommentsState build() => _idleComments;

  /// Opens the series/episode pair; a repeat of the same pair keeps its
  /// list, including the answer that failed — the panel's own retry is the
  /// way out, so a rebuild never re-asks by itself.
  Future<void> open(String seriesId, String episodeVid) async {
    final key = '$seriesId/$episodeVid';
    if (_key == key) return;
    _key = key;
    state = _idleComments;
    await _load(seriesId, episodeVid);
  }

  /// Runs the held pair's read again (the panel's retry).
  Future<void> retry() async {
    final parts = _key.split('/');
    if (parts.length != 2) return;
    await _load(parts[0], parts[1]);
  }

  /// The next page of the held list.
  Future<void> loadMore() async {
    if (state.loading || !state.hasMore) return;
    final parts = _key.split('/');
    if (parts.length != 2) return;
    await _load(parts[0], parts[1]);
  }

  Future<void> _load(String seriesId, String episodeVid) async {
    final run = ++_generation;
    state = (
      items: state.items,
      total: state.total,
      cursor: state.cursor,
      hasMore: state.hasMore,
      loading: true,
      error: null,
    );
    try {
      final page = await ref.read(hongguoCommentClientProvider).comments(seriesId, episodeVid, state.cursor);
      if (!ref.mounted || run != _generation) return;
      state = (
        items: [...state.items, ...page.items],
        total: page.total,
        cursor: page.nextCursor,
        hasMore: page.hasMore,
        loading: false,
        error: null,
      );
    } on Object catch (error) {
      if (!ref.mounted || run != _generation) return;
      // A page that fails with the list already standing keeps its way
      // forward: the cursor and the next-page button stay, and the panel
      // names the failure beside the rows — one shake must not end the
      // walk. A first read that fails has nothing to keep, so the panel's
      // own error-and-retry block is the way out.
      final more = state.cursor.isNotEmpty && state.items.isNotEmpty;
      state = (
        items: state.items,
        total: state.total,
        cursor: state.cursor,
        hasMore: more,
        loading: false,
        error: hongguoFailureText(error),
      );
    }
  }
}

/// One episode's comment list.
final hongguoCommentsProvider = NotifierProvider<HongguoCommentsController, HongguoCommentsState>(
  HongguoCommentsController.new,
);

/// The danmaku windows the player has already fetched, and the window it is
/// fetching: keyed by series/episode, windows chained by `nextMs`.
@immutable
final class HongguoDanmakuState {
  /// Creates the state.
  const HongguoDanmakuState({this.items = const [], this.nextMs = 0, this.loading = false, this.error});

  /// Every fetched item so far: `(timeMs, text)`, time-ordered.
  final List<(int, String)> items;

  /// Where the next window asks.
  final int nextMs;

  /// Whether a window is in flight.
  final bool loading;

  /// The last window's failure, when one happened.
  final String? error;
}

/// Owns one episode's danmaku chain; a playback position poll feeds it.
final class HongguoDanmakuController extends Notifier<HongguoDanmakuState> {
  String _key = '';
  Timer? _poll;

  /// The chain in charge: a keyed swap while a window is in flight would
  /// let the old episode's answer and cursor land on the new one — the
  /// current run is the only one allowed to write.
  int _generation = 0;

  /// Consecutive window failures of the standing chain: the tick treats a
  /// failed window as its own retry, so a host that refuses this episode's
  /// windows deterministically was re-asked every five seconds for the rest
  /// of the episode (~12 dead requests a minute) with no trace of why. The
  /// walk stands down once the recovery budget's tries are spent; a landed
  /// window starts the count over (the comfort layer's same budget).
  int _failures = 0;

  @override
  HongguoDanmakuState build() => const HongguoDanmakuState();

  /// Starts the chain for the series/episode pair at [durationMs]; the
  /// poll walks the windows while [positionMs] answers where playback is.
  void start(String seriesId, String episodeVid, int durationMs, int Function() positionMs) {
    final key = '$seriesId/$episodeVid';
    // The same chain already stands: a caller that repeats itself — the
    // transport's every tick — must not tear the held windows down and
    // start the walk over.
    if (key == _key && _poll != null) return;
    stop();
    _key = key;
    final run = ++_generation;
    if (durationMs <= 0) return;
    unawaited(_fetch(seriesId, episodeVid, durationMs, run));
    _poll = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_key.isEmpty || state.nextMs >= durationMs) {
        timer.cancel();
        return;
      }
      // A first window that failed leaves the chain at zero: the tick
      // itself is its retry — a running ask skips its turn, and the chain
      // complete above ends the walk. A spent budget stands the walk down:
      // the host keeps refusing this episode's windows, and re-asking is
      // the dead request again (a fresh episode's start() begins a new
      // chain and a fresh count).
      if (state.loading) return;
      if (_failures >= HongguoRecoveryBudget.delays.length) {
        timer.cancel();
        return;
      }
      // Fetch the next window when playback is within a minute of it.
      if (positionMs() >= state.nextMs - 60000) {
        unawaited(_fetch(seriesId, episodeVid, durationMs, run));
      }
    });
  }

  /// Stops the chain and drops the held items.
  void stop() {
    _poll?.cancel();
    _poll = null;
    _key = '';
    _failures = 0;
    _generation++;
    state = const HongguoDanmakuState();
  }

  Future<void> _fetch(String seriesId, String episodeVid, int durationMs, int run) async {
    if (state.loading) return;
    final start = state.nextMs;
    state = HongguoDanmakuState(items: state.items, nextMs: start, loading: true);
    try {
      final window = await ref.read(hongguoCommentClientProvider).danmaku(seriesId, episodeVid, start, durationMs);
      if (!ref.mounted || run != _generation) return;
      final merged = [...state.items, ...window.items]..sort((a, b) => a.$1.compareTo(b.$1));
      // The client only ever answers a positive next window (the next ask's
      // start, or the episode's own duration); the walk ends when the tick
      // sees the chain run past the episode — a `nextMs <= 0` stop here had
      // nothing it could fire on.
      _failures = 0;
      state = HongguoDanmakuState(items: merged, nextMs: window.nextMs);
    } on Object catch (error) {
      if (!ref.mounted || run != _generation) return;
      _failures++;
      // Nothing renders this error word — the layer keeps it for the
      // transport's bookkeeping — so an unlogged refusal would be invisible
      // for the whole episode (the feed's same warning on a failed ask).
      appLog.forCategory('hongguo.danmaku').warning('danmaku window failed', fields: {'error': '$error'});
      state = HongguoDanmakuState(items: state.items, nextMs: start, error: hongguoFailureText(error));
    }
  }
}

/// One episode's danmaku chain.
final hongguoDanmakuProvider = NotifierProvider<HongguoDanmakuController, HongguoDanmakuState>(
  HongguoDanmakuController.new,
);

/// One series/episode pair's public reviews and rating.
typedef HongguoPublicReviewsState = ({HongguoPublicReviews? data, bool loading, String? error});

/// Owns the public pages' reviews; a pair change resets it.
final class HongguoPublicReviewsController extends Notifier<HongguoPublicReviewsState> {
  String _key = '';

  /// The ask in flight: a keyed swap while one runs would let the stale
  /// answer land on the new pair's page — the current ask is the only one
  /// allowed to write.
  int _generation = 0;

  @override
  HongguoPublicReviewsState build() => (data: null, loading: false, error: null);

  /// Reads the pair's reviews; the pair already asked — answered or failed —
  /// keeps its answer until the viewer retries.
  Future<void> open(String seriesId, String episodeVid) async {
    final key = '$seriesId/$episodeVid';
    if (_key == key) return;
    state = (data: null, loading: false, error: null); // the old pair's answer is not this pair's
    await _load(seriesId, episodeVid);
  }

  /// Runs the held pair's read again.
  Future<void> retry() async {
    final parts = _key.split('/');
    if (parts.length != 2) return;
    await _load(parts[0], parts[1]);
  }

  Future<void> _load(String seriesId, String episodeVid) async {
    _key = '$seriesId/$episodeVid';
    final run = ++_generation;
    state = (data: state.data, loading: true, error: null);
    try {
      final data = await ref.read(hongguoPublicReviewsClientProvider).read(seriesId, episodeVid);
      if (!ref.mounted || run != _generation) return;
      state = (data: data, loading: false, error: null);
    } on Object catch (error) {
      if (!ref.mounted || run != _generation) return;
      state = (data: state.data, loading: false, error: hongguoFailureText(error));
    }
  }
}

/// One series/episode pair's public reviews.
final hongguoPublicReviewsProvider = NotifierProvider<HongguoPublicReviewsController, HongguoPublicReviewsState>(
  HongguoPublicReviewsController.new,
);

/// One series' related works and the ask's state.
typedef HongguoRelatedState = ({List<HongguoRelatedWork> items, bool loading, String? error});

/// Owns one series' related list; keyed swaps reset it.
final class HongguoRelatedController extends Notifier<HongguoRelatedState> {
  String _seriesId = '';

  /// The ask in flight: a keyed swap while one runs would let the stale
  /// answer land on the new series' page — the current ask is the only one
  /// allowed to write.
  int _generation = 0;

  @override
  HongguoRelatedState build() => (items: const [], loading: false, error: null);

  /// Loads the series' related works when it is not the one held. A held
  /// series keeps whatever it settled on — items, an empty answer, or the
  /// failure the panel's retry is the way out of; asking again here would
  /// turn one failed answer into an ask on every rebuild.
  Future<void> open(String seriesId) {
    if (_seriesId == seriesId) return Future.value();
    return _load(seriesId);
  }

  /// Runs the held series' ask again.
  Future<void> retry() => _load(_seriesId);

  Future<void> _load(String seriesId) async {
    _seriesId = seriesId;
    final run = ++_generation;
    state = (items: const [], loading: true, error: null);
    try {
      final items = await ref.read(hongguoRelatedClientProvider).related(seriesId);
      if (!ref.mounted || run != _generation) return;
      state = (items: items, loading: false, error: null);
    } on Object catch (error) {
      if (!ref.mounted || run != _generation) return;
      state = (items: const [], loading: false, error: hongguoFailureText(error));
    }
  }
}

/// One series' related works.
final hongguoRelatedProvider = NotifierProvider<HongguoRelatedController, HongguoRelatedState>(
  HongguoRelatedController.new,
);
