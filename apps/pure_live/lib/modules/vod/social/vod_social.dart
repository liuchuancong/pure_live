import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart' show SiteIds;
import 'package:live_vod/live_vod.dart';

import 'package:pure_live/features/account/core/account_providers.dart' show accountsProvider;
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show kVodFetchTimeout, vodClientProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'vod_social.g.dart';

/// The viewer Bilibili's nav endpoint sees. A guest is a normal answer rather
/// than a failure: the pages that need a sign-in read `isLogin` and show the
/// invitation, because being signed out at Bilibili is not an error here.
@Riverpod(keepAlive: true)
Future<VodAccount> vodAccount(Ref ref) => ref.watch(vodClientProvider).account();

/// The signed-in viewer's 稍后再看 list, as a shelf the viewer edits: a row
/// leaves the list the moment the station takes it, and the next watch
/// re-reads the station's own answer.
@Riverpod(name: 'vodWatchLaterProvider')
final class VodWatchLaterController extends _$VodWatchLaterController {
  @override
  Future<List<VodVideo>> build() async {
    final account = await ref.watch(vodAccountProvider.future);
    if (!account.isLogin) return const [];
    return await ref.watch(vodClientProvider).watchLater();
  }

  /// Takes [video]'s row off the list. The station's answer decides: the
  /// shelf drops the row only after the removal landed, so a refused ask
  /// keeps the row it could not take — and says so through the false answer
  /// (the shelves' own removal verb's shape).
  Future<bool> remove(VodVideo video) async {
    try {
      await ref.read(vodClientProvider).watchLaterDel(bvid: video.bvid, aid: video.aid).timeout(kVodFetchTimeout);
    } on Object {
      return false;
    }
    state = AsyncData([for (final row in state.value ?? const <VodVideo>[]) if (row.id != video.id) row]);
    return true;
  }
}

/// The signed-in viewer's own favourite folders — the chips the 收藏 tab
/// reads before a folder is opened.
@riverpod
Future<List<VodFavFolder>> vodFavFolders(Ref ref) async {
  final account = await ref.watch(vodAccountProvider.future);
  final mid = account.mid;
  if (!account.isLogin || mid == null) return const [];
  return await ref.watch(vodClientProvider).createdFavFolders(mid);
}

/// One uploader's collections — the seasons and series they created,
/// newest first, the rail the space page wears over its uploads. A station
/// that refuses the call, or a space with none to give, answers an empty
/// list: the rail is then simply absent, the way the uploader card answers
/// null instead of a failure.
@riverpod
Future<List<ReplayCollection>> vodUploaderCollections(Ref ref, int mid) async {
  try {
    final answer = await ref.watch(vodClientProvider).spaceCollections(mid).timeout(kVodFetchTimeout);
    return answer.items;
  } on Object {
    return const [];
  }
}

/// The watch-history shelf's state: the rows read so far, the cursor the
/// next page asks with, and the in-flight flag.
typedef VodWatchHistoryState = ({
  List<VodHistoryItem> items,
  int? cursor,
  bool hasMore,
  bool loading,
  bool loaded,

  /// The failure as it was raised; the reader asks the failure text layer
  /// for the viewer's line.
  Object? error,
});

VodWatchHistoryState _historyInitial() =>
    (items: const [], cursor: null, hasMore: true, loading: false, loaded: false, error: null);

/// The signed-in viewer's watch history, cursored like the dynamics feed:
/// each page asks with the `view_at` cursor the last one answered, and the
/// feed ends when the answer stops naming one. The account change starts a
/// new shelf, so a late page from the previous viewer never lands in the
/// current one.
@Riverpod(name: 'vodWatchHistoryProvider')
final class VodWatchHistoryController extends _$VodWatchHistoryController {
  int _generation = 0;
  int? _failedCursor;
  Future<void>? _flight;

  @override
  VodWatchHistoryState build() {
    ref.watch(accountsProvider.select((accounts) => accounts.credentials[SiteIds.bilibili]?.userId));
    _generation++;
    _failedCursor = null;
    return _historyInitial();
  }

  /// Loads the first page when the shelf has not been read.
  Future<void> open() async {
    if (state.loaded || state.loading) return;
    await _load(null);
  }

  /// Loads the next page when the last one named a cursor to continue with.
  Future<void> loadMore() async {
    if (state.loading || !state.hasMore || !state.loaded) return;
    await _load(state.cursor);
  }

  /// Reads the shelf again from its newest row. The pull always lands: an
  /// in-flight page is waited out rather than dropped (the uploader's
  /// rule). Answers whether the first page landed, the reload-to-top
  /// contract the following shelf keeps.
  Future<bool> refresh() async {
    await _flight;
    if (state.loading) return false;
    await _load(null);
    return !state.loading && state.error == null;
  }

  /// Retries the failed page without discarding rows already in hand.
  Future<void> retry() => _load(_failedCursor);

  Future<void> _load(int? cursor) async {
    final generation = ++_generation;
    final flight = _runLoad(cursor, generation);
    _flight = flight;
    try {
      await flight;
    } finally {
      if (identical(_flight, flight)) _flight = null;
    }
  }

  Future<void> _runLoad(int? cursor, int generation) async {
    state = (
      items: state.items,
      cursor: state.cursor,
      hasMore: state.hasMore,
      loading: true,
      loaded: state.loaded,
      error: null,
    );
    try {
      final account = await ref.read(vodAccountProvider.future);
      if (!account.isLogin) {
        if (!ref.mounted || generation != _generation) return;
        state = (items: const [], cursor: null, hasMore: false, loading: false, loaded: true, error: null);
        return;
      }
      // The account read above can outlive the controller (the build watch
      // rebuilds it on a sign-in flip); the guest branch checks, so must the
      // login branch before its own ref.read.
      if (!ref.mounted || generation != _generation) return;
      final answer = await ref.read(vodClientProvider).historyCursor(viewAt: cursor ?? 0);
      if (!ref.mounted || generation != _generation) return;
      _failedCursor = null;
      final next = answer.cursor;
      // A re-watched item is a genuine second row on the station, so the
      // rows land as they came — only a cursor that stops moving ends the
      // feed.
      state = (
        items: [...state.items, ...answer.items],
        cursor: next,
        hasMore: next != null && next != (cursor ?? 0) && answer.items.isNotEmpty,
        loading: false,
        loaded: true,
        error: null,
      );
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      _failedCursor = cursor;
      state = (
        items: state.items,
        cursor: state.cursor,
        hasMore: state.loaded && state.hasMore,
        loading: false,
        loaded: true,
        // The failure keeps the type it was raised with (the search
        // state's rule — wrapping trades the transport's typed sentence
        // for a diagnostic string).
        error: failure,
      );
    }
  }
}

/// One favourite folder's contents' state: the videos read so far, the page
/// the next ask continues from, and the in-flight flag.
typedef VodFavResourcesState = ({
  List<VodVideo> videos,
  int nextPage,
  bool hasMore,
  bool loading,
  bool loaded,

  /// The failure as it was raised; the reader asks the failure text layer
  /// for the viewer's line.
  Object? error,
});

VodFavResourcesState _favResourcesInitial() =>
    (videos: const [], nextPage: 1, hasMore: true, loading: false, loaded: false, error: null);

/// One favourite folder's videos, newest-added first, paged by the shelf's
/// scroll. The folder switch starts a new shelf, so a late page from the
/// previous folder never lands in the current one.
@Riverpod(name: 'vodFavResourcesProvider')
final class VodFavResourcesController extends _$VodFavResourcesController {
  int _generation = 0;
  int? _failedPage;
  Future<void>? _flight;

  @override
  VodFavResourcesState build(int folderId) {
    ref.watch(accountsProvider.select((accounts) => accounts.credentials[SiteIds.bilibili]?.userId));
    _generation++;
    _failedPage = null;
    return _favResourcesInitial();
  }

  /// Loads the first page when the shelf has not been read.
  Future<void> open() async {
    if (state.loaded || state.loading) return;
    await _load(1);
  }

  /// Loads the next page when the folder says one follows.
  Future<void> loadMore() async {
    if (state.loading || !state.hasMore || !state.loaded) return;
    await _load(state.nextPage);
  }

  /// Reads the folder again from its first page, the following shelf's
  /// reload contract.
  Future<bool> refresh() async {
    await _flight;
    if (state.loading) return false;
    await _load(1);
    return !state.loading && state.error == null;
  }

  /// Retries the failed page without discarding videos already in hand.
  Future<void> retry() => _load(_failedPage ?? state.nextPage);

  Future<void> _load(int page) async {
    final generation = ++_generation;
    final flight = _runLoad(page, generation);
    _flight = flight;
    try {
      await flight;
    } finally {
      if (identical(_flight, flight)) _flight = null;
    }
  }

  Future<void> _runLoad(int page, int generation) async {
    state = (
      videos: state.videos,
      nextPage: state.nextPage,
      hasMore: state.hasMore,
      loading: true,
      loaded: state.loaded,
      error: null,
    );
    try {
      final account = await ref.read(vodAccountProvider.future);
      if (!account.isLogin) {
        if (!ref.mounted || generation != _generation) return;
        state = (videos: const [], nextPage: 1, hasMore: false, loading: false, loaded: true, error: null);
        return;
      }
      if (!ref.mounted || generation != _generation) return;
      final answer = await ref.read(vodClientProvider).favFolderResources(folderId, page: page);
      if (!ref.mounted || generation != _generation) return;
      _failedPage = null;
      final videos = page == 1 ? <VodVideo>[] : [...state.videos];
      if (page > 1) {
        final seen = {for (final video in videos) video.bvid ?? video.id};
        videos.addAll(answer.items.where((video) => seen.add(video.bvid ?? video.id)));
      } else {
        videos.addAll(answer.items);
      }
      state = (
        videos: videos,
        nextPage: page + 1,
        hasMore: answer.hasMore && answer.items.isNotEmpty,
        loading: false,
        loaded: true,
        error: null,
      );
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      _failedPage = page;
      state = (
        videos: state.videos,
        nextPage: state.nextPage,
        hasMore: state.loaded && state.hasMore,
        loading: false,
        loaded: true,
        error: failure,
      );
    }
  }
}

/// The seasons the signed-in viewer follows, paged by the shelf's scroll.
typedef VodFollowingState = ({
  List<VodSeason> seasons,
  int nextPage,
  bool hasMore,
  bool loading,
  bool loaded,

  /// The failure as it was raised; the reader asks the failure text layer
  /// for the viewer's line.
  Object? error,
});

VodFollowingState _followingInitial() =>
    (seasons: const [], nextPage: 1, hasMore: true, loading: false, loaded: false, error: null);

/// One 追番 shelf. The account change starts a new shelf, so a late page from
/// the previous viewer never lands in the current one.
@Riverpod(name: 'vodFollowingProvider')
final class VodFollowingController extends _$VodFollowingController {
  int _generation = 0;
  int? _failedPage;
  Future<void>? _flight;

  @override
  VodFollowingState build(int type) {
    ref.watch(accountsProvider.select((accounts) => accounts.credentials[SiteIds.bilibili]?.userId));
    _generation++;
    _failedPage = null;
    return _followingInitial();
  }

  /// Loads the first page when the shelf has not been read.
  Future<void> open() async {
    if (state.loaded || state.loading) return;
    await _load(1);
  }

  /// Loads the next page when the station says one follows.
  Future<void> loadMore() async {
    if (state.loading || !state.hasMore || !state.loaded) return;
    await _load(state.nextPage);
  }

  /// Reads the shelf again from its first page. The pull always lands: an
  /// in-flight page is waited out rather than dropped (the uploader's
  /// rule). Answers whether the first page landed: a failed one answers
  /// false, so the page's reload-to-top only moves on a replaced reading
  /// (the dynamics reload's own contract).
  Future<bool> refresh() async {
    await _flight;
    if (state.loading) return false;
    await _load(1);
    return !state.loading && state.error == null;
  }

  /// Retries the failed page without discarding seasons already in hand.
  Future<void> retry() => _load(_failedPage ?? state.nextPage);

  Future<void> _load(int page) async {
    final generation = ++_generation;
    final flight = _runLoad(page, generation);
    _flight = flight;
    try {
      await flight;
    } finally {
      if (identical(_flight, flight)) _flight = null;
    }
  }

  Future<void> _runLoad(int page, int generation) async {
    state = (
      seasons: state.seasons,
      nextPage: state.nextPage,
      hasMore: state.hasMore,
      loading: true,
      loaded: state.loaded,
      error: null,
    );
    try {
      final account = await ref.read(vodAccountProvider.future);
      final mid = account.mid;
      if (!account.isLogin || mid == null) {
        if (!ref.mounted || generation != _generation) return;
        state = (seasons: const [], nextPage: 1, hasMore: false, loading: false, loaded: true, error: null);
        return;
      }
      // The account read above can outlive the controller (the build watch
      // rebuilds it on a sign-in flip); the guest branch checks, so must the
      // login branch before its own ref.read.
      if (!ref.mounted || generation != _generation) return;
      final answer = await ref.read(vodClientProvider).followingSeasons(mid: mid, type: type, page: page);
      if (!ref.mounted || generation != _generation) return;
      _failedPage = null;
      final seasons = page == 1 ? <VodSeason>[] : [...state.seasons];
      if (page > 1) {
        final seen = {for (final season in seasons) season.seasonId};
        seasons.addAll(answer.seasons.where((season) => seen.add(season.seasonId)));
      } else {
        seasons.addAll(answer.seasons);
      }
      state = (
        seasons: seasons,
        nextPage: page + 1,
        hasMore: answer.hasMore && answer.seasons.isNotEmpty,
        loading: false,
        loaded: true,
        error: null,
      );
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      _failedPage = page;
      state = (
        seasons: state.seasons,
        nextPage: state.nextPage,
        hasMore: state.loaded && state.hasMore,
        loading: false,
        loaded: true,
        // The failure keeps the type it was raised with (the search
        // state's rule — wrapping trades the transport's typed sentence
        // for a diagnostic string).
        error: failure,
      );
    }
  }
}

/// The dynamic feed's state: the posts read so far, the cursor for the next
/// page, and the in-flight flag.
typedef VodDynamicsState = ({
  List<VodDynamic> items,
  String? offset,
  bool hasMore,
  bool loading,
  bool loaded,

  /// The failure as it was raised; the reader asks the failure text layer
  /// for the viewer's line.
  Object? error,
});

VodDynamicsState _dynamicsInitial() =>
    (items: const [], offset: null, hasMore: true, loading: false, loaded: false, error: null);

/// The signed-in viewer's dynamic feed, cursored: each page asks with the
/// cursor the last one answered, and the feed ends when the answer says so.
@Riverpod(name: 'vodDynamicsProvider')
final class VodDynamicsController extends _$VodDynamicsController {
  int _generation = 0;
  String? _failedOffset;
  Future<void>? _flight;

  @override
  VodDynamicsState build() {
    // The feed is read as one viewer: signing in, signing out or switching
    // accounts makes what was loaded someone else's answer, so the controller
    // starts over and the page's next ask reads it again with the new cookie.
    ref.watch(accountsProvider.select((accounts) => accounts.credentials[SiteIds.bilibili]?.userId));
    ref.watch(vodClientProvider);
    _generation++;
    _failedOffset = null;
    return _dynamicsInitial();
  }

  /// Loads the first page when the feed is empty and idle; the page asks.
  Future<void> open() async {
    if (state.loaded || state.loading) return;
    await _load(null);
  }

  /// Loads the next page when the answer said there is one.
  Future<void> loadMore() async {
    if (state.loading || !state.hasMore || !state.loaded) return;
    await _load(state.offset);
  }

  /// Reads the feed again from its first page. The pull always lands: an
  /// in-flight page is waited out rather than dropped (the uploader's
  /// rule). Answers whether the first page landed: a refused ask and a
  /// failed one both answer false, so the page's reload-to-top only moves
  /// on a replaced reading (the areas reload's own contract).
  Future<bool> refresh() async {
    await _flight;
    if (state.loading) return false;
    await _load(null);
    return !state.loading && state.error == null;
  }

  /// Retries the failed head or cursor.
  Future<void> retry() => _load(_failedOffset);

  Future<void> _load(String? offset) async {
    final generation = ++_generation;
    final flight = _runLoad(offset, generation);
    _flight = flight;
    try {
      await flight;
    } finally {
      if (identical(_flight, flight)) _flight = null;
    }
  }

  Future<void> _runLoad(String? offset, int generation) async {
    state = (
      items: state.items,
      offset: state.offset,
      hasMore: state.hasMore,
      loading: true,
      loaded: state.loaded,
      error: null,
    );
    try {
      // A guest has no dynamic feed: the ask would fail every time, so the
      // shelf lands empty without it — the following shelf's own rule. The
      // account watch in build restarts this controller when the viewer
      // signs in, and the page's next ask reads the feed with the cookie.
      final account = await ref.read(vodAccountProvider.future);
      if (!account.isLogin) {
        if (!ref.mounted || generation != _generation) return;
        state = (items: const [], offset: null, hasMore: false, loading: false, loaded: true, error: null);
        return;
      }
      // The account read above can outlive the controller (the build watch
      // rebuilds it on a sign-in flip); the guest branch checks, so must the
      // login branch before its own ref.read.
      if (!ref.mounted || generation != _generation) return;
      final page = await ref.read(vodClientProvider).dynamics(offset: offset);
      if (!ref.mounted || generation != _generation) return;
      _failedOffset = null;
      final items = offset == null ? page.items : [...state.items];
      if (offset != null) {
        final seen = {for (final item in items) item.id};
        items.addAll(page.items.where((item) => seen.add(item.id)));
      }
      state = (
        items: items,
        offset: page.offset,
        // A page that repeats the cursor would walk in place.
        hasMore: page.hasMore && page.offset != null && page.offset != offset,
        loading: false,
        loaded: true,
        error: null,
      );
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      _failedOffset = offset;
      state = (
        items: state.items,
        offset: state.offset,
        hasMore: state.loaded && state.hasMore,
        loading: false,
        loaded: true,
        // The failure keeps the type it was raised with (the search
        // state's rule — wrapping trades the transport's typed sentence
        // for a diagnostic string).
        error: failure,
      );
    }
  }
}

/// One archive's comment page state.
typedef VodCommentsState = ({
  List<VodComment> comments,
  int total,
  int nextPage,
  bool hasMore,
  bool loading,
  int sort,

  /// The failure as it was raised; the reader asks the failure text layer
  /// for the viewer's line.
  Object? error,
});

VodCommentsState _commentsInitial() =>
    (comments: const [], total: 0, nextPage: 1, hasMore: true, loading: false, sort: 1, error: null);

/// The comments under an archive, cached per aid and paged by demand.
@Riverpod(name: 'vodCommentsProvider')
final class VodCommentsController extends _$VodCommentsController {
  /// The orders the comments read in: Bilibili's 最热 and 最新.
  static const int sortHot = 1;
  static const int sortNewest = 2;

  int _generation = 0;
  final Map<int, int> _requests = {};
  final Map<int, int> _failedPages = {};

  @override
  Map<int, VodCommentsState> build() {
    ref.watch(vodClientProvider);
    _generation++;
    _requests.clear();
    _failedPages.clear();
    return const {};
  }

  /// The comments of [aid], or the empty page before they are read.
  VodCommentsState of(int aid) => state[aid] ?? _commentsInitial();

  /// Reads [aid]'s first page when it has none and nothing is in flight.
  Future<void> open(int aid) async {
    final comments = of(aid);
    if (comments.comments.isNotEmpty || comments.loading) return;
    await _load(aid, 1);
  }

  /// Reads the next page when one is left.
  Future<void> loadMore(int aid) async {
    final comments = of(aid);
    if (comments.loading || !comments.hasMore) return;
    await _load(aid, comments.nextPage);
  }

  /// Reads the first page again as a manual refresh. The press always
  /// lands: an in-flight page of this archive retires by its own request
  /// token and the gate reopens for the reload — a slow tail must not eat
  /// the refresh (the other archives never notice).
  Future<void> refresh(int aid) async {
    _retire(aid);
    await _load(aid, 1);
  }

  /// Retries the page that failed without discarding earlier comments.
  Future<void> retry(int aid) => _load(aid, _failedPages[aid] ?? of(aid).nextPage);

  /// Reads [aid]'s comments in [sort] order, from the first page — the
  /// refresh's twin with a different sort key.
  Future<void> setSort(int aid, int sort) async {
    final comments = of(aid);
    if (comments.sort == sort) return;
    state = {
      ...state,
      aid: _with(comments, sort: sort, comments: const [], nextPage: 1, hasMore: true, clearError: true),
    };
    _retire(aid);
    await _load(aid, 1);
  }

  /// Reopens the load gate when a request of this archive is still out:
  /// its answer retires by the request token, so nothing lands behind the
  /// reload that takes the gate.
  void _retire(int aid) {
    final current = of(aid);
    if (!current.loading) return;
    _requests[aid] = ++_generation;
    state = {...state, aid: _with(current, loading: false, clearError: true)};
  }

  Future<void> _load(int aid, int page) async {
    final current = of(aid);
    if (current.loading) return;
    final sort = current.sort;
    final generation = ++_generation;
    _requests[aid] = generation;
    state = {...state, aid: _with(current, loading: true, clearError: true)};
    try {
      final answer = await ref.read(vodClientProvider).comments(aid, page: page, sort: sort);
      if (!ref.mounted || _requests[aid] != generation) return;
      final open = state[aid];
      if (open == null || open.sort != sort) return;
      _failedPages.remove(aid);
      final comments = page == 1 ? answer.comments : [...open.comments];
      if (page > 1) {
        final seen = {for (final comment in comments) comment.id};
        comments.addAll(answer.comments.where((comment) => seen.add(comment.id)));
      }
      state = {
        ...state,
        aid: (
          comments: comments,
          total: answer.total,
          nextPage: page + 1,
          // A page that brought nothing new ends the walk.
          hasMore: answer.hasMore && (page == 1 || comments.length > open.comments.length),
          loading: false,
          sort: sort,
          error: null,
        ),
      };
    } on Object catch (failure) {
      if (!ref.mounted || _requests[aid] != generation) return;
      final open = state[aid];
      if (open == null || open.sort != sort) return;
      _failedPages[aid] = page;
      state = {...state, aid: _with(open, loading: false, error: failure)};
    }
  }

  VodCommentsState _with(
    VodCommentsState from, {
    List<VodComment>? comments,
    int? total,
    int? nextPage,
    bool? hasMore,
    bool? loading,
    int? sort,
    Object? error,
    bool clearError = false,
  }) => (
    comments: comments ?? from.comments,
    total: total ?? from.total,
    nextPage: nextPage ?? from.nextPage,
    hasMore: hasMore ?? from.hasMore,
    loading: loading ?? from.loading,
    sort: sort ?? from.sort,
    error: clearError ? null : (error ?? from.error),
  );
}

// ---- The signed-in viewer's verdicts (the write surface) ----

/// Whether the bilibili cookie can speak the write endpoints: the pasted
/// credential carries the csrf token (`bili_jct`). The access-key session —
/// the app scan sign-in — is a different credential model these web
/// endpoints do not take, and the pages keep their read-only shape for it.
@riverpod
bool vodWriteReady(Ref ref) => ref.watch(vodClientProvider).canWrite;

/// One archive's like verdict and whether its relation read is in flight.
typedef VodLikeState = ({bool? liked, bool loading});

/// One archive's like verdict: whether the signed-in viewer's like stands.
/// A guest reads null — the action row keeps its read-only shape — and the
/// verdict is read as one viewer, the credential changing starting it over.
@Riverpod(name: 'vodLikeProvider')
final class VodLikeController extends _$VodLikeController {
  int _generation = 0;
  bool _writing = false;

  @override
  VodLikeState build(int aid) {
    ref.watch(accountsProvider.select((accounts) => accounts.credentials[SiteIds.bilibili]?.userId));
    _generation++;
    _writing = false;
    final client = ref.read(vodClientProvider);
    if (!client.canWrite) return (liked: null, loading: false);
    unawaited(_read(client, ++_generation));
    return (liked: null, loading: true);
  }

  Future<void> _read(BilibiliVodClient client, int generation) async {
    try {
      final liked = await client.hasLiked(aid: aid);
      // A flip that landed while the read was under way owns the state.
      if (!ref.mounted || state.liked != null || generation != _generation) return;
      state = (liked: liked, loading: false);
    } on Object {
      if (!ref.mounted || generation != _generation) return;
      state = (liked: null, loading: false);
    }
  }

  /// Reads the verdict again when the first check did not answer.
  Future<void> reload() {
    state = (liked: null, loading: true);
    return _read(ref.read(vodClientProvider), ++_generation);
  }

  /// Flips the viewer's like: the flip lands at once, and the endpoint's
  /// refusal puts it back and rethrows for the page's toast.
  Future<void> toggle() async {
    if (_writing) return;
    _writing = true;
    final generation = ++_generation;
    final previous = state.liked;
    final next = !(previous ?? false);
    // The write in flight is loading: the page's gate then stands the
    // button down and a second click never arrives to be swallowed.
    state = (liked: next, loading: true);
    try {
      await ref.read(vodClientProvider).setLike(aid: aid, like: next);
      if (!ref.mounted || generation != _generation) return;
      state = (liked: next, loading: false);
    } on Object {
      if (!ref.mounted || generation != _generation) return;
      // The refusal puts back exactly what the flip replaced: a first read
      // that had not answered yet goes back to unknown, not to a definite
      // "not liked" nobody confirmed. That read's late answer cannot land —
      // this flip stepped the generation it checks — so the verdict stays
      // unknown until `reload` asks again.
      state = (liked: previous, loading: false);
      rethrow;
    } finally {
      // The flag serializes writes, it does not arbitrate verdicts: a flip
      // a `reload` superseded is done writing all the same, and gating the
      // release on the generation would strand the flag — every later
      // toggle dies at the busy return for the provider's lifetime.
      _writing = false;
    }
  }
}

/// One uploader's follow verdict and whether its first relation read is in flight.
typedef VodFollowUpState = ({bool? followed, bool loading});

/// One uploader's follow verdict: whether the signed-in viewer follows them.
/// A guest reads null — the uploader row keeps its door without the chip.
@Riverpod(name: 'vodFollowUpProvider')
final class VodFollowUpController extends _$VodFollowUpController {
  int _generation = 0;
  bool _writing = false;

  @override
  VodFollowUpState build(int mid) {
    ref.watch(accountsProvider.select((accounts) => accounts.credentials[SiteIds.bilibili]?.userId));
    _generation++;
    _writing = false;
    final client = ref.read(vodClientProvider);
    if (!client.canWrite) return (followed: null, loading: false);
    unawaited(_read(client, ++_generation));
    return (followed: null, loading: true);
  }

  Future<void> _read(BilibiliVodClient client, int generation) async {
    try {
      final followed = await client.isFollowing(mid: mid);
      // A flip that landed while the read was under way owns the state.
      if (!ref.mounted || state.followed != null || generation != _generation) return;
      state = (followed: followed, loading: false);
    } on Object {
      if (!ref.mounted || generation != _generation) return;
      state = (followed: null, loading: false);
    }
  }

  /// Reads the verdict again when the first check did not answer.
  Future<void> reload() {
    state = (followed: null, loading: true);
    return _read(ref.read(vodClientProvider), ++_generation);
  }

  /// Flips the viewer's follow: the flip lands at once, and the endpoint's
  /// refusal puts it back and rethrows for the page's toast.
  Future<void> toggle() async {
    if (_writing) return;
    _writing = true;
    final generation = ++_generation;
    final previous = state.followed;
    final next = !(previous ?? false);
    // The write in flight is loading: the page's gate then stands the
    // button down and a second click never arrives to be swallowed.
    state = (followed: next, loading: true);
    try {
      await ref.read(vodClientProvider).setFollowing(mid: mid, follow: next);
      if (!ref.mounted || generation != _generation) return;
      state = (followed: next, loading: false);
    } on Object {
      if (!ref.mounted || generation != _generation) return;
      // The refusal puts back exactly what the flip replaced: a first read
      // that had not answered yet goes back to unknown, not to a definite
      // "not followed" nobody confirmed. That read's late answer cannot
      // land — this flip stepped the generation it checks — so the verdict
      // stays unknown until `reload` asks again.
      state = (followed: previous, loading: false);
      rethrow;
    } finally {
      // The like flip's rule: the flag serializes writes, it does not
      // arbitrate verdicts — a superseded flip releases it all the same.
      _writing = false;
    }
  }
}
