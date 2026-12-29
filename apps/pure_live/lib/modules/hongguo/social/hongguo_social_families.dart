import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderListenableSelect;
import 'package:pure_live/modules/hongguo/client/hongguo_client.dart' show hongguoFailureText;
import 'package:pure_live/modules/hongguo/feeds/hongguo_series_detail.dart' show hongguoSeriesDetailProvider;
import 'package:pure_live/modules/hongguo/social/hongguo_social.dart'
    show
        HongguoCommentsState,
        HongguoPublicReviewsState,
        HongguoRelatedState,
        hongguoCommentClientProvider,
        hongguoPublicReviewsClientProvider,
        hongguoRelatedClientProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'hongguo_social_families.g.dart';

/// Key of one episode's comment thread: cached per `(seriesId, episodeVid)` so
/// walking A -> B -> A never clears the other episode's pages and cursor.
@immutable
final class HongguoCommentKey {
  /// Creates the key.
  const HongguoCommentKey({required this.seriesId, required this.episodeVid});

  /// The series' id.
  final String seriesId;

  /// The episode's vid.
  final String episodeVid;

  @override
  bool operator ==(Object other) =>
      other is HongguoCommentKey && other.seriesId == seriesId && other.episodeVid == episodeVid;

  @override
  int get hashCode => Object.hash(seriesId, episodeVid);
}

/// One LRU pool of keep-alive links: at most [cap] keys stay warm after their
/// pages unmount; a key still on screen stays alive regardless (closing its
/// link cannot dispose a provider a widget still watches).
final class _LruPool {
  _LruPool(this.cap);

  final int cap;
  final Map<String, void Function()> _links = {};

  void attach(String key, Ref ref) {
    _links.remove(key)?.call();
    final link = ref.keepAlive();
    _links[key] = link.close;
    while (_links.length > cap) {
      final oldest = _links.keys.first;
      _links.remove(oldest)?.call();
    }
    ref.onDispose(() {
      final current = _links[key];
      if (identical(current, link)) _links.remove(key);
    });
  }
}

final class _SocialLruPools {
  final comments = _LruPool(8);
  final reviews = _LruPool(8);
  final related = _LruPool(8);
}

/// The pools, one per container: the keep-alive links outlive any one
/// family's page.
@Riverpod(keepAlive: true)
_SocialLruPools _socialLruPools(Ref ref) => _SocialLruPools();

const HongguoCommentsState _initialComments = (
  items: [],
  total: 0,
  cursor: '',
  hasMore: true,
  loading: true,
  error: null,
);

/// One episode's comments and cursor pagination, cached by `(seriesId, episodeVid)`.
@riverpod
final class HongguoEpisodeCommentsFamily extends _$HongguoEpisodeCommentsFamily {
  HongguoCommentsState _last = _initialComments;
  bool _started = false;
  int _generation = 0;

  /// The `(seriesId, episodeVid)` pair this slot owns.
  @override
  HongguoCommentsState build(HongguoCommentKey query) {
    ref.watch(_socialLruPoolsProvider).comments.attach('${query.seriesId}/${query.episodeVid}', ref);
    if (!_started) {
      _started = true;
      unawaited(
        Future.microtask(() async {
          if (!ref.mounted) return;
          await _load();
        }),
      );
    }
    return _last;
  }

  void _write(HongguoCommentsState next) {
    _last = next;
    state = next;
  }

  /// Runs the held pair's first page again (or a failed page's retry).
  Future<void> retry() => _load(force: true);

  /// Loads the next page after the held cursor.
  Future<void> loadMore() {
    if (_last.loading || !_last.hasMore) return Future<void>.value();
    return _load();
  }

  Future<void> _load({bool force = false}) async {
    if (_last.loading && !force && _last.items.isNotEmpty) return;
    final run = ++_generation;
    final cursor = _last.cursor;
    final replace = cursor.isEmpty;
    _write((
      items: _last.items,
      total: _last.total,
      cursor: cursor,
      hasMore: _last.hasMore || force,
      loading: true,
      error: null,
    ));
    try {
      final page = await ref.read(hongguoCommentClientProvider).comments(query.seriesId, query.episodeVid, cursor);
      if (!ref.mounted || run != _generation) return;
      _write((
        items: replace ? page.items : [..._last.items, ...page.items],
        total: page.total,
        cursor: page.nextCursor,
        hasMore: page.hasMore,
        loading: false,
        error: null,
      ));
    } on Object catch (error) {
      if (!ref.mounted || run != _generation) return;
      final more = cursor.isNotEmpty && _last.items.isNotEmpty;
      _write((
        items: _last.items,
        total: _last.total,
        cursor: cursor,
        hasMore: more,
        loading: false,
        error: hongguoFailureText(error),
      ));
    }
  }
}

const HongguoPublicReviewsState _initialReviews = (data: null, loading: false, error: null);

/// A series' public reviews (整剧剧评), cached by `seriesId` alone.
///
/// Never blocked by an empty watch history: the pair read needs one real
/// episode vid for its player page URL, which is always the series' first
/// episode's vid from the detail listing (independent of where the viewer
/// stopped).
@riverpod
final class HongguoSeriesReviewsFamily extends _$HongguoSeriesReviewsFamily {
  HongguoPublicReviewsState _last = _initialReviews;
  String _askedVid = '';
  int _generation = 0;

  /// The series whose public reviews this slot holds.
  @override
  HongguoPublicReviewsState build(String seriesId) {
    ref.watch(_socialLruPoolsProvider).reviews.attach(seriesId, ref);
    final episodes = ref.watch(hongguoSeriesDetailProvider(seriesId).select((s) => s.detail?.episodes));
    final firstVid = episodes != null && episodes.isNotEmpty ? episodes.first.vid : '';
    if (firstVid.isNotEmpty && firstVid != _askedVid) {
      _askedVid = firstVid;
      if (_last.data == null) _last = (data: null, loading: true, error: null);
      unawaited(
        Future.microtask(() async {
          if (!ref.mounted) return;
          await _load(firstVid);
        }),
      );
    }
    return _last;
  }

  Future<void> retry() {
    if (_askedVid.isEmpty) return Future<void>.value();
    return _load(_askedVid);
  }

  Future<void> _load(String episodeVid) async {
    final run = ++_generation;
    _last = (data: _last.data, loading: true, error: null);
    state = _last;
    try {
      final data = await ref.read(hongguoPublicReviewsClientProvider).read(seriesId, episodeVid);
      if (!ref.mounted || run != _generation) return;
      _last = (data: data, loading: false, error: null);
      state = _last;
    } on Object catch (error) {
      if (!ref.mounted || run != _generation) return;
      _last = (data: _last.data, loading: false, error: hongguoFailureText(error));
      state = _last;
    }
  }
}

const HongguoRelatedState _initialRelated = (items: [], loading: true, error: null);

/// Related works of one series, cached by `seriesId`.
@riverpod
final class HongguoRelatedFamily extends _$HongguoRelatedFamily {
  HongguoRelatedState _last = _initialRelated;
  bool _started = false;
  int _generation = 0;

  /// The series whose related works this slot holds.
  @override
  HongguoRelatedState build(String seriesId) {
    ref.watch(_socialLruPoolsProvider).related.attach(seriesId, ref);
    if (!_started) {
      _started = true;
      unawaited(
        Future.microtask(() async {
          if (!ref.mounted) return;
          await _load();
        }),
      );
    }
    return _last;
  }

  Future<void> retry() => _load();

  Future<void> _load() async {
    final run = ++_generation;
    _last = (items: _last.items, loading: true, error: null);
    state = _last;
    try {
      final items = await ref.read(hongguoRelatedClientProvider).related(seriesId);
      if (!ref.mounted || run != _generation) return;
      _last = (items: items, loading: false, error: null);
      state = _last;
    } on Object catch (error) {
      if (!ref.mounted || run != _generation) return;
      _last = (items: _last.items, loading: false, error: hongguoFailureText(error));
      state = _last;
    }
  }
}
