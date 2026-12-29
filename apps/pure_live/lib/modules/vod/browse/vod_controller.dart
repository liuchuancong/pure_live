import 'dart:async' show StreamSubscription, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:live_net/live_net.dart' show ClientProfile, LiveHttp;
import 'package:live_sites/live_sites.dart' show SiteIds;
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/account/account.dart';
import 'package:pure_live/modules/vod/storage/vod_storage_reload.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'vod_controller.g.dart';

/// The search page's tabs: four of the reference's result kinds (the live
/// one this module does not carry is left out).
enum VodSearchKind {
  /// Archives (`search/type` with `search_type=video`).
  video,

  /// 番剧 seasons (`media_bangumi`).
  bangumi,

  /// 影视 seasons (`media_ft`).
  cinema,

  /// Users (`bili_user`).
  user;

  /// Whether the sort/length filters apply — they are the video endpoint's.
  bool get filterable => this == VodSearchKind.video;
}

/// What the search page holds: the committed query and kind, that kind's
/// results, where the next page asks, the in-flight flag, and the last
/// failure. The four result lists are separate because the platform answers
/// a different shape per kind and only one kind is ever shown.
typedef VodState = ({
  VodSearchKind kind,
  String query,
  List<VodVideo> videos,
  List<VodSeason> seasons,
  List<VodUser> users,
  int nextPage,
  bool hasMore,
  bool loading,

  /// The failure as it was raised — a [VodFailure] keeps its own sentence,
  /// a transport failure keeps its type, and the reader asks the failure
  /// text layer for the viewer's line.
  Object? error,
});

VodState _initial(VodSearchKind kind) => (
  kind: kind,
  query: '',
  videos: const [],
  seasons: const [],
  users: const [],
  nextPage: 1,
  hasMore: true,
  loading: false,
  error: null,
);

/// The vod page's state and requests, paged by scroll like the home feed.
///
/// The station's search commits a keyword and pages its hits; with no keyword
/// there is nothing to load, and the page says so instead of asking. A newer
/// query or kind always wins: an answer from a search that was replaced
/// drains without writing. The page asks for every load — a notifier never
/// loads from inside its own build.
@Riverpod(name: 'vodProvider')
final class VodController extends _$VodController {
  int _generation = 0;
  int _stagnant = 0;

  /// The current sort key (`totalrank`, `click`, `pubdate`, `dm`, `stow`)
  /// and length tier (0 = any) — the video tab's two filters.
  String _order = 'totalrank';
  int _duration = 0;

  /// The video tab's partition (a 分区 id; 0 = any) — the station's `tids`.
  int _partition = 0;

  /// The user tab's filters: who counts (0 all, 1 uploaders, 2 plain
  /// members, 3 verified), the order (`0` default, `fans`, `level`) and its
  /// direction.
  int _userType = 0;
  String _userOrder = '0';
  bool _userAscending = false;

  /// The video tab's sort key (`totalrank`, `click`, `pubdate`, `dm`, `stow`).
  String order() => _order;

  /// The video tab's length tier (0 = any).
  int duration() => _duration;

  /// The video tab's partition id (0 = any).
  int partition() => _partition;

  /// The user tab's who-counts filter (0 all, 1 uploaders, 2 plain, 3 verified).
  int userType() => _userType;

  /// The user tab's order key (`0` default, `fans`, `level`).
  String userOrder() => _userOrder;

  /// Whether the user tab's order runs ascending.
  bool userAscending() => _userAscending;

  @override
  VodState build() {
    ref.watch(vodClientProvider);
    _generation++;
    _stagnant = 0;
    _lastTotal = 0;
    return _initial(VodSearchKind.video);
  }

  /// Searches [query] from its first page; a blank query clears the results.
  ///
  /// [kind] switches the result tab (which re-asks the same query); [order],
  /// [duration] and [partition] are the video tab's filters, [userType],
  /// [userOrder] and [userAscending] the user tab's. All of them stay for
  /// [loadMore] and [retry] until the viewer changes them. Answers whether
  /// the ask's own first page landed: a blank word, a superseded walk and
  /// a failure all answer false, so the page's reload-to-top only moves on
  /// a replaced reading (the areas reload's own contract).
  Future<bool> search(
    String query, {
    VodSearchKind? kind,
    String? order,
    int? duration,
    int? partition,
    int? userType,
    String? userOrder,
    bool? userAscending,
  }) async {
    if (order != null) _order = order;
    if (duration != null) _duration = duration;
    if (partition != null) _partition = partition;
    if (userType != null) _userType = userType;
    if (userOrder != null) _userOrder = userOrder;
    if (userAscending != null) _userAscending = userAscending;
    final next = kind ?? state.kind;
    final word = query.trim();
    if (word.isEmpty) {
      _generation++;
      state = _initial(next);
      return false;
    }
    await _load(word, next, 1);
    return !state.loading && state.error == null;
  }

  /// Loads the next page of the committed query when one is left.
  Future<void> loadMore() {
    if (state.loading || !state.hasMore || state.query.isEmpty) return Future.value();
    return _load(state.query, state.kind, state.nextPage);
  }

  /// Runs the failed page again, or the committed query from its head.
  Future<void> retry() {
    if (state.query.isEmpty) return Future.value();
    return _load(state.query, state.kind, state.error == null ? 1 : state.nextPage);
  }

  Future<void> _load(String query, VodSearchKind kind, int page) async {
    final generation = ++_generation;
    state = (
      kind: kind,
      query: query,
      videos: page == 1 ? const [] : state.videos,
      seasons: page == 1 ? const [] : state.seasons,
      users: page == 1 ? const [] : state.users,
      nextPage: page,
      hasMore: state.hasMore,
      loading: true,
      error: null,
    );
    try {
      final client = ref.read(vodClientProvider);
      final bool hasMore;
      switch (kind) {
        case VodSearchKind.video:
          final answer = await client
              .search(query, page: page, order: _order, duration: _duration, partition: _partition)
              .timeout(kVodFetchTimeout);
          hasMore = answer.hasMore;
          if (!ref.mounted || generation != _generation) return;
          final videos = _merged(state.videos, answer.videos, page == 1, (video) => video.bvid ?? video.id);
          state = (
            kind: kind,
            query: query,
            videos: videos,
            seasons: const [],
            users: const [],
            nextPage: page + 1,
            hasMore: hasMore && _freshWins(page, videos.length),
            loading: false,
            error: null,
          );
        case VodSearchKind.bangumi:
        case VodSearchKind.cinema:
          final answer = await client
              .searchMedia(query, bangumi: kind == VodSearchKind.bangumi, page: page)
              .timeout(kVodFetchTimeout);
          hasMore = answer.hasMore;
          if (!ref.mounted || generation != _generation) return;
          final seasons = _merged(state.seasons, answer.seasons, page == 1, (season) => '${season.seasonId}');
          state = (
            kind: kind,
            query: query,
            videos: const [],
            seasons: seasons,
            users: const [],
            nextPage: page + 1,
            hasMore: hasMore && _freshWins(page, seasons.length),
            loading: false,
            error: null,
          );
        case VodSearchKind.user:
          final answer = await client
              .searchUsers(query, page: page, userType: _userType, order: _userOrder, ascending: _userAscending)
              .timeout(kVodFetchTimeout);
          hasMore = answer.hasMore;
          if (!ref.mounted || generation != _generation) return;
          final users = _merged(state.users, answer.users, page == 1, (user) => '${user.mid}');
          state = (
            kind: kind,
            query: query,
            videos: const [],
            seasons: const [],
            users: users,
            nextPage: page + 1,
            hasMore: hasMore && _freshWins(page, users.length),
            loading: false,
            error: null,
          );
      }
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      state = (
        kind: kind,
        query: query,
        videos: state.videos,
        seasons: state.seasons,
        users: state.users,
        nextPage: state.nextPage,
        hasMore: page != 1 && state.hasMore,
        loading: false,
        // The failure keeps the type it was raised with: wrapping it here
        // would trade the transport's typed sentence for a diagnostic
        // string (the uploader's raw-error rule).
        error: failure,
      );
    }
  }

  /// Appends [incoming] to [current], dropping what is already held; a first
  /// page replaces the list.
  static List<T> _merged<T>(List<T> current, List<T> incoming, bool first, String Function(T) keyOf) {
    final merged = first ? <T>[] : [...current];
    final seen = {for (final item in merged) keyOf(item)};
    merged.addAll(incoming.where((item) => seen.add(keyOf(item))));
    return merged;
  }

  /// Two pages in a row without a new hit end the walk even when the source
  /// keeps claiming more: repeating a page must not spin the grid's load-more
  /// forever.
  bool _freshWins(int page, int total) {
    final fresh = page == 1 || total > _lastTotal;
    _lastTotal = total;
    _stagnant = fresh ? 0 : _stagnant + 1;
    return _stagnant < 2;
  }

  int _lastTotal = 0;
}

/// The vod source's client over the shared transport.
///
/// The bound one station read carries: the transport sets no default timeout
/// of its own, and a source that accepts the socket and goes quiet would
/// hold a pull-to-refresh's awaited flight open forever (the download
/// paths' fetch bound keeps the same line).
const Duration kVodFetchTimeout = Duration(seconds: 20);

/// One pipeline serves the whole module — the `api` profile fits Bilibili's
/// fixed endpoints (bounded retries, caching only where a call opts in) —
/// and the transport stays behind [LiveHttp], so proxies and cookies remain
/// the app shell's business.
@Riverpod(keepAlive: true)
BilibiliVodClient vodClient(Ref ref) {
  // The transport is the process's own: [DioFactory.create] hands the same
  // instance to every `api` caller, so closing it here — which this provider
  // recomputes on every sign-in — would kill the next request of the whole
  // app and leave the freshly signed-in account reading as signed out.
  final http = ref.watch(networkFactoryProvider).create(profile: ClientProfile.api);
  // The same Bilibili sign-in the live site uses: one cookie serves the
  // video site too (higher renditions, login-only archives).
  final credential = ref.watch(accountsProvider).credentials[SiteIds.bilibili];
  final cookie = credential == null
      ? ''
      : credential.cookies.entries.map((entry) => '${entry.key}=${entry.value}').join('; ');
  return BilibiliVodClient(http, cookie: cookie, log: appLog.forCategory('vod.api'));
}

/// One uploader's card: the follower count, the archive count and the
/// signature the video page's row reads. A station that refuses the call, or
/// an account with no card to give, answers null — the row then keeps the two
/// lines the archive's own detail carries.
@riverpod
Future<VodUser?> vodUploaderCard(Ref ref, int mid) async {
  try {
    return await ref.watch(vodClientProvider).user(mid).timeout(kVodFetchTimeout);
  } on Object {
    return null;
  }
}

/// The browse feeds the video station opens: the home recommendation feed,
/// the site-wide popular list, a region's recommendation feed (paged), a
/// sub-zone's newest archives (paged), a board's fixed ranking list, and
/// the station's own 入站必刷 list.
enum VodFeedKind { recommend, popular, region, sub, ranking, precious }

/// One feed's videos, the next page it asks, and its load state.
typedef VodFeedState = ({List<VodVideo> videos, int nextPage, bool hasMore, bool loading, Object? error});

/// The empty feed before it is read — the one shape both the controller's
/// accessor and the pages' own fallbacks answer from, so the two never drift.
/// The accessor's gate answers with the idle default; the pages' first frame
/// (before `open`'s post-frame write lands) borrows it with [loading] set, so
/// the wall skeletons instead of flashing its empty state.
VodFeedState vodFeedInitial({bool loading = false}) =>
    (videos: const [], nextPage: 1, hasMore: true, loading: loading, error: null);

/// A feed's cache key: `recommend`, `popular`, `region:<tid>`,
/// `sub:<tid>`, `ranking:<rid>` or `precious`.
String vodFeedKey(VodFeedKind kind, {int id = 0}) => switch (kind) {
  VodFeedKind.recommend => 'recommend',
  VodFeedKind.popular => 'popular',
  VodFeedKind.region => 'region:$id',
  VodFeedKind.sub => 'sub:$id',
  VodFeedKind.ranking => 'ranking:$id',
  VodFeedKind.precious => 'precious',
};

/// The station's browse feeds, cached per key (switching tabs keeps what
/// was loaded). Each feed loads its first page on `open`; the page asks,
/// never the build.
@Riverpod(name: 'vodFeedProvider')
final class VodFeedController extends _$VodFeedController {
  /// Pages in a row that brought nothing new, per feed key.
  final Map<String, int> _stagnant = {};

  /// The page each feed's retry belongs to, which may be a failed refresh.
  final Map<String, int> _failedPages = {};

  /// Each feed's request in flight, so a pull can wait a slow tail out
  /// instead of being swallowed by it.
  final Map<String, Future<void>> _inflight = {};
  int _generation = 0;

  @override
  Map<String, VodFeedState> build() {
    ref.watch(vodClientProvider);
    _generation++;
    _stagnant.clear();
    _failedPages.clear();
    _inflight.clear();
    return const {};
  }

  VodFeedState feedOf(String key) => state[key] ?? vodFeedInitial();

  /// Loads the feed behind [key]'s first page when it is empty and idle.
  Future<void> open(String key) async {
    final feed = feedOf(key);
    if (feed.videos.isNotEmpty || feed.loading) return;
    await _load(key, 1);
  }

  /// Loads the next page when the source may have one.
  Future<void> loadMore(String key) async {
    final feed = feedOf(key);
    if (feed.loading || !feed.hasMore) return;
    await _load(key, feed.nextPage);
  }

  /// Reloads the feed from its first page (the pull gesture). The pull
  /// always lands: an in-flight page of this feed is waited out rather
  /// than dropped — a slow tail must not eat the reload. (The shared
  /// generation is not bumped here: retiring every feed's request would
  /// strand the others' loading flags mid-flight.) Answers whether the
  /// first page landed: a refused ask and a failed one both answer false,
  /// so a page's reload-to-top only moves on a replaced reading (the
  /// areas reload's own contract).
  Future<bool> refresh(String key) async {
    await _inflight[key];
    if (feedOf(key).loading) return false;
    await _load(key, 1);
    final feed = feedOf(key);
    return !feed.loading && feed.error == null;
  }

  /// Retries the failed page, including a failed refresh.
  Future<void> retry(String key) => _load(key, _failedPages[key] ?? feedOf(key).nextPage);

  Future<void> _load(String key, int page) async {
    final current = feedOf(key);
    if (current.loading) return;
    final flight = _run(key, page);
    _inflight[key] = flight;
    // This await is the gate's own hold: the pull's `refresh` waits the
    // same flight out through the map, and only this function closes it —
    // a later request's flight owns the slot then.
    await flight;
    // The slot's flight is done; dropping its completion is the cleanup.
    if (identical(_inflight[key], flight)) unawaited(_inflight.remove(key) ?? Future<void>.value());
  }

  Future<void> _run(String key, int page) async {
    final generation = _generation;
    final parts = key.split(':');
    state = {...state, key: _with(feedOf(key), loading: true, clearError: true)};
    final client = ref.read(vodClientProvider);
    try {
      final VodVideoPage answer;
      switch (parts.first) {
        case 'recommend':
          final pageAnswer = await client.recommend(page: page).timeout(kVodFetchTimeout);
          answer = VodVideoPage(videos: pageAnswer.videos, hasMore: pageAnswer.videos.isNotEmpty);
        case 'region':
          answer = await client
              .regionFeed(tid: int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0, page: page)
              .timeout(kVodFetchTimeout);
        case 'sub':
          answer = await client
              .regionLatest(tid: int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0, page: page)
              .timeout(kVodFetchTimeout);
        case 'ranking':
          // A board is one fixed reading — the station answers the whole
          // list in a single call, so there is no next page to walk into.
          final list = await client
              .ranking(rid: int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0)
              .timeout(kVodFetchTimeout);
          // A board is one fixed reading, so the page carries no next one
          // (the model's own default).
          answer = VodVideoPage(videos: list);
        case 'precious':
          // 入站必刷 is the station's own fixed list too.
          answer = VodVideoPage(videos: await client.precious().timeout(kVodFetchTimeout));
        default:
          // Again the client's own window for the popular list.
          answer = await client.popular(page: page).timeout(kVodFetchTimeout);
      }
      if (!ref.mounted || generation != _generation) return;
      final open = state[key];
      if (open == null) return;
      // Feeds can overlap across pages: a video the feed already holds is
      // not appended a second time.
      final merged = page == 1 ? answer.videos : [...open.videos];
      if (page > 1) {
        final seen = {for (final video in merged) video.bvid ?? video.id};
        merged.addAll(answer.videos.where((video) => seen.add(video.bvid ?? video.id)));
      }
      // The walk ends after two unchanged pages even if the source still
      // claims more, so a feed that ignores its page argument cannot spin
      // the grid's load-more.
      final fresh = page == 1 || merged.length > open.videos.length;
      final stagnant = fresh ? 0 : (_stagnant[key] ?? 0) + 1;
      _stagnant[key] = stagnant;
      _failedPages.remove(key);
      state = {
        ...state,
        key: _with(open, videos: merged, nextPage: page + 1, hasMore: answer.hasMore && stagnant < 2, loading: false),
      };
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      final open = state[key];
      if (open == null) return;
      _failedPages[key] = page;
      state = {
        ...state,
        key: _with(
          open,
          loading: false,
          hasMore: (page != 1 || open.videos.isNotEmpty) && open.hasMore,
          // The failure keeps the type it was raised with (the search
          // state's rule — wrapping trades the transport's typed sentence
          // for a diagnostic string).
          error: failure,
        ),
      };
    }
  }

  VodFeedState _with(
    VodFeedState from, {
    List<VodVideo>? videos,
    int? nextPage,
    bool? hasMore,
    bool? loading,
    Object? error,
    bool clearError = false,
  }) => (
    videos: videos ?? from.videos,
    nextPage: nextPage ?? from.nextPage,
    hasMore: hasMore ?? from.hasMore,
    loading: loading ?? from.loading,
    error: clearError ? null : (error ?? from.error),
  );
}

/// One UP主's space videos, paged: what a live room's anchor door opens
/// onto, and the station's own space listing besides.
final class VodUploaderState {
  /// A page over [mid]'s uploads.
  const VodUploaderState({
    this.mid = '',
    this.videos = const [],
    this.nextPage = 1,
    this.hasMore = true,
    this.loading = false,
    this.error,
    this.total,
    this.order = 'pubdate',
    this.keyword = '',
  });

  /// The uploader's mid, as the route carried it.
  final String mid;

  /// Every page answered so far, in order.
  final List<VodVideo> videos;

  /// The next page the source is asked for.
  final int nextPage;

  /// Whether the source may still have more.
  final bool hasMore;

  /// Whether a page is in flight.
  final bool loading;

  /// The last failure; a [VodFailure] carries its own sentence.
  final Object? error;

  /// The space's whole size, said by the source's first page.
  final int? total;

  /// The order the uploads are read in — the station's `pubdate` (newest
  /// first), `click` (most played) or `stow` (most saved).
  final String order;

  /// The word the uploads are searched for; '' reads the whole space.
  final String keyword;
}

/// One UP主's space videos, paged.
@Riverpod(name: 'vodUploaderProvider')
final class VodUploaderController extends _$VodUploaderController {
  int _generation = 0;
  int? _failedPage;

  /// The page in flight; the pull waits it out rather than being eaten by
  /// the loading gate (the feed controller's own rule — a slow tail page
  /// must not swallow the reload).
  Future<void>? _flight;

  @override
  VodUploaderState build() {
    ref.listen(vodClientProvider, (_, _) {
      _generation++;
      _failedPage = null;
      state = const VodUploaderState();
    });
    return const VodUploaderState();
  }

  /// Opens [mid]'s space; another mid starts it over.
  Future<void> open(String mid) async {
    if (state.mid == mid && (state.videos.isNotEmpty || state.loading)) return;
    _failedPage = null;
    state = VodUploaderState(mid: mid);
    await _load(1);
  }

  /// Reads the space in another [order], from its first page; the word the
  /// space is searched for stays.
  Future<void> setOrder(String order) async {
    if (state.order == order) return;
    await _retire();
    if (!ref.mounted) return;
    state = VodUploaderState(
      mid: state.mid,
      // The wall keeps the old reading on screen while the new order's
      // first page is in flight — only the list area moves, the head and
      // the tab row never flash (the space page's own keep-previous rule).
      videos: state.videos,
      total: state.total,
      order: order,
      keyword: state.keyword,
    );
    await _load(1);
  }

  /// Searches the space for [keyword] from its first page — the station's
  /// own in-space search; an empty word reads the whole space again.
  Future<void> search(String keyword) async {
    final word = keyword.trim();
    if (state.keyword == word) return;
    await _retire();
    if (!ref.mounted) return;
    state = VodUploaderState(
      mid: state.mid,
      videos: state.videos,
      total: state.total,
      order: state.order,
      keyword: word,
    );
    await _load(1);
  }

  /// Stands an in-flight page down, its answer retired by the generation,
  /// so the reload that follows takes the gate.
  Future<void> _retire() async {
    _generation++;
    await _flight;
    if (!ref.mounted) return;
    state = VodUploaderState(
      mid: state.mid,
      videos: state.videos,
      total: state.total,
      order: state.order,
      keyword: state.keyword,
    );
  }

  /// Loads the next page.
  Future<void> loadMore() async {
    if (state.loading || !state.hasMore) return;
    await _load(state.nextPage);
  }

  /// Reads the page again from its first page. The pull always lands: an
  /// in-flight page is waited out rather than dropped.
  Future<void> refresh() async {
    await _flight;
    if (state.loading) return;
    await _load(1);
  }

  /// Retries the page that failed without discarding earlier pages.
  Future<void> retry() => _load(_failedPage ?? state.nextPage);

  Future<void> _load(int page) async {
    if (state.loading) return;
    final flight = _runLoad(page);
    _flight = flight;
    try {
      await flight;
    } finally {
      if (identical(_flight, flight)) _flight = null;
    }
  }

  Future<void> _runLoad(int page) async {
    final mid = state.mid;
    final generation = ++_generation;
    state = VodUploaderState(
      mid: mid,
      videos: state.videos,
      nextPage: state.nextPage,
      hasMore: state.hasMore,
      loading: true,
      total: state.total,
      order: state.order,
      keyword: state.keyword,
    );
    try {
      final number = int.tryParse(mid) ?? 0;
      final word = state.keyword;
      final answer = number <= 0
          ? const VodSearchPage(videos: [])
          : await ref
                .read(vodClientProvider)
                .spaceVideos(number, page: page, order: state.order, keyword: word.isEmpty ? null : word)
                .timeout(kVodFetchTimeout);
      if (!ref.mounted || generation != _generation || state.mid != mid) return;
      _failedPage = null;
      final merged = page == 1 ? [...answer.videos] : [...state.videos];
      if (page > 1) {
        final seen = {for (final video in merged) video.id};
        merged.addAll(answer.videos.where((video) => seen.add(video.id)));
      }
      final added = page > 1 ? merged.length - state.videos.length : merged.length;
      state = VodUploaderState(
        mid: mid,
        videos: List<VodVideo>.unmodifiable(merged),
        nextPage: page + 1,
        hasMore: answer.hasMore && added > 0,
        total: page == 1 ? answer.total : state.total,
        order: state.order,
        keyword: state.keyword,
      );
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation || state.mid != mid) return;
      _failedPage = page;
      state = VodUploaderState(
        mid: mid,
        videos: state.videos,
        nextPage: state.nextPage,
        hasMore: (page != 1 || state.videos.isNotEmpty) && state.hasMore,
        error: failure,
        total: state.total,
        order: state.order,
        keyword: state.keyword,
      );
    }
  }
}

/// The station's completions for a half-typed word, read once per word —
/// the search field's own ask while the viewer types. A completion is
/// best-effort: a station that refuses the ask answers an empty list rather
/// than an error the field would have to carry (the huya suggest's same
/// contract).
@riverpod
Future<List<String>> vodSearchSuggest(Ref ref, String word) async {
  final trimmed = word.trim();
  if (trimmed.isEmpty) return const [];
  try {
    return await ref.read(vodClientProvider).searchSuggestions(trimmed).timeout(kVodFetchTimeout);
  } on Object {
    return const [];
  }
}

/// The preference key the viewer's recent vod searches live under.
const String kVodSearchHistoryKey = 'vod.search.history';

/// How many searches the station page remembers.
const int kVodSearchHistoryLimit = 20;

/// The queries the viewer searched, newest first — the reference's
/// 搜索历史, the same list the other stations keep about themselves.
@Riverpod(name: 'vodSearchHistoryProvider')
final class VodSearchHistoryController extends _$VodSearchHistoryController {
  StreamSubscription<Set<String>>? _subscription;
  late final VodStorageReload _reload = VodStorageReload(() {
    if (ref.mounted) state = _read();
  });

  @override
  List<String> build() {
    // A second window (or a backup restore) writing the key directly must
    // refresh this trail instead of being flattened by the next record()'s
    // wholesale write — the library shelf's watch keeps the same line, and
    // its doc comment names this exact shape.
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (!keys.contains(kVodSearchHistoryKey)) return;
        _reload.schedule();
      },
      onError: (Object _) {
        // A watch stream that dies leaves the trail on its last read; the
        // next record() writes through either way.
      },
    );
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload.cancel();
    });
    return _read();
  }

  List<String> _read() {
    try {
      final raw = StoragePrefs.getString(kVodSearchHistoryKey);
      if (raw == null || raw.isEmpty) return const [];
      final json = jsonDecode(raw);
      if (json is! List) return const [];
      // The limit is the list's invariant, not just a write-side trim: a
      // backup restored straight into the store can carry more, and the
      // writer's order says which to keep.
      return [
        for (final entry in json)
          if (entry is String && entry.trim().isNotEmpty) entry,
      ].take(kVodSearchHistoryLimit).toList(growable: false);
    } on Object catch (error) {
      // A document-level failure reads as an empty trail — and the next
      // record()'s _save would overwrite this key with no word of why the
      // viewer's search history went away. The entry gates above keep
      // their own silence; only the file's verdict speaks (the write side
      // and iptv_recent's read keep the same line).
      appLog
          .forCategory('vod.library')
          .warning('the search history unreadable; reading as empty', fields: {'error': '$error'});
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
    ].take(kVodSearchHistoryLimit).toList();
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
      await StoragePrefs.setString(kVodSearchHistoryKey, jsonEncode(state));
    } on Object catch (error) {
      // A preference; a closed store loses it — but the wall is the
      // viewer's own search trail, so the loss at least speaks (the
      // download queue's persist keeps the same line).
      appLog.forCategory('vod.library').warning('the search history failed to persist', fields: {'error': '$error'});
    }
  }
}
