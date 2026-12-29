import 'dart:async' show Completer, StreamSubscription, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:live_net/live_net.dart' show ClientProfile;
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/shared/utils/storage_reload.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'huya_video.g.dart';

/// The Huya video site's client over the shared transport.
///
/// The `api` profile fits the site's fixed endpoints, and the transport stays
/// behind the shared transport, so proxies remain the app shell's business. Nothing on
/// this site asks for a login, so no account cookie rides along.
@Riverpod(keepAlive: true)
HuyaVideoApi huyaVideoApi(Ref ref) {
  // The transport is the process's own: [DioFactory.create] hands the same
  // instance to every `api` caller, so closing it here would kill the next
  // request of the whole app.
  final http = ref.watch(networkFactoryProvider).create(profile: ClientProfile.api);
  return HuyaVideoApi(http);
}

/// The home's shelves, its loading flag and the last failure.
typedef HuyaHomeState = ({HuyaVideoHome? home, bool loading, Object? error});

/// The station's home: one page of shelves, read once and kept across tabs.
@Riverpod(name: 'huyaVideoHomeProvider')
final class HuyaVideoHomeController extends _$HuyaVideoHomeController {
  @override
  HuyaHomeState build() => (home: null, loading: false, error: null);

  /// Loads the shelves when the page arrives without them.
  Future<void> open() async {
    if (state.home != null || state.loading) return;
    await refresh();
  }

  /// Reads the shelves again, keeping what is on screen while it asks. One
  /// ask at a time: a retry double press waits out the running read instead
  /// of racing it (the browse walk's own gate). Answers whether the read
  /// landed, so the head's reload-to-top only moves on a replaced wall
  /// (the vod pgc reload's own contract).
  Future<bool> refresh() async {
    if (state.loading) return false;
    state = (home: state.home, loading: true, error: null);
    try {
      final home = await ref.read(huyaVideoApiProvider).home();
      if (!ref.mounted) return false;
      state = (home: home, loading: false, error: null);
      return true;
    } on Object catch (failure) {
      if (!ref.mounted) return false;
      state = (
        home: state.home, loading: false, // The failure keeps the type it was raised with (the browse
        // walk's rule — wrapping trades the typed sentence for a string).
        error: failure,
      );
      return false;
    }
  }
}

/// The channel id the station's browse answers read as "the group itself" —
/// the wire's own word, shared by the page's selection tests.
const String kHuyaAllChannelId = 'all';

/// One listing the page may walk: a channel inside a group, in one order.
final class HuyaListRequest {
  /// A listing request.
  const new({required this.channelId, required this.setId, required this.order});

  /// The channel the listing is of; `all` stands for the group itself.
  final String channelId;

  /// The group the listing is narrowed to; zero stands for the whole site.
  final int setId;

  /// The order the station sorts in.
  final HuyaVideoOrder order;

  /// The cache key this listing is kept under.
  String get key => '$channelId|$setId|${order.key}';
}

/// One listing's videos, the next page it asks and its load state.
typedef HuyaListState = ({
  List<HuyaVideo> videos,
  int nextPage,
  bool hasMore,
  bool loading,
  bool loaded,
  Object? error,
});

const HuyaListState _emptyList = (
  videos: <HuyaVideo>[],
  nextPage: 1,
  hasMore: true,
  loading: false,
  loaded: false,
  error: null,
);

/// The browse surface: the station's groups, the listing on screen and the
/// listings already walked (a tab switch keeps what was loaded).
final class HuyaBrowseState {
  /// A browse surface.
  const new({
    this.groups = const <HuyaChannelGroup>[],
    this.groupsLoading = false,
    this.groupsLoaded = false,
    this.groupId = 0,
    this.channelId = kHuyaAllChannelId,
    this.setId = 0,
    this.order = HuyaVideoOrder.hot,
    this.lists = const <String, HuyaListState>{},
    this.error,
  });

  /// The station's channel groups, in its own order.
  final List<HuyaChannelGroup> groups;

  /// Whether the groups are being read.
  final bool groupsLoading;

  /// Whether the station has answered the groups, including an empty answer.
  final bool groupsLoaded;

  /// The group the page stands in, whichever channel is picked inside it.
  final int groupId;

  /// The channel on screen.
  final String channelId;

  /// The group on screen.
  final int setId;

  /// The order on screen.
  final HuyaVideoOrder order;

  /// Every listing walked so far, keyed by [HuyaListRequest.key].
  final Map<String, HuyaListState> lists;

  /// The last failure of the groups or of the listing on screen.
  final Object? error;

  /// The listing on screen.
  HuyaListRequest get request => HuyaListRequest(channelId: channelId, setId: setId, order: order);

  /// The listing on screen's state.
  HuyaListState get current => lists[request.key] ?? _emptyList;

  /// The state of [request]'s listing, blank when it has not walked yet.
  HuyaListState listingFor(HuyaListRequest request) => lists[request.key] ?? _emptyList;

  /// A copy with the named fields replaced.
  HuyaBrowseState copyWith({
    List<HuyaChannelGroup>? groups,
    bool? groupsLoading,
    bool? groupsLoaded,
    int? groupId,
    String? channelId,
    int? setId,
    HuyaVideoOrder? order,
    Map<String, HuyaListState>? lists,
    Object? error,
    bool clearError = false,
  }) => HuyaBrowseState(
    groups: groups ?? this.groups,
    groupsLoading: groupsLoading ?? this.groupsLoading,
    groupsLoaded: groupsLoaded ?? this.groupsLoaded,
    groupId: groupId ?? this.groupId,
    channelId: channelId ?? this.channelId,
    setId: setId ?? this.setId,
    order: order ?? this.order,
    lists: lists ?? this.lists,
    error: clearError ? null : (error ?? this.error),
  );
}

/// The station's browse page: its groups and the paged listing inside them.
@Riverpod(name: 'huyaBrowseProvider')
final class HuyaBrowseController extends _$HuyaBrowseController {
  /// Pages in a row that brought nothing new, per listing key.
  final Map<String, int> _stagnant = {};

  @override
  HuyaBrowseState build() => const HuyaBrowseState();

  /// Loads the groups and the listing on screen when the page arrives.
  Future<void> open() async {
    if (state.groups.isNotEmpty) {
      await openList();
      return;
    }
    // The groups ask is in flight: its answer calls openList itself.
    if (state.groupsLoading) return;
    // An empty groups answer is still an answer (the rank page's rule): a
    // station that serves zero groups must not pin the listing shut with
    // no error and no first page — openList runs on, a retry goes through
    // refresh().
    if (state.groupsLoaded) {
      await openList();
      return;
    }
    state = state.copyWith(groupsLoading: true, clearError: true);
    try {
      final groups = await ref.read(huyaVideoApiProvider).groups();
      if (!ref.mounted) return;
      state = state.copyWith(groups: groups, groupsLoading: false, groupsLoaded: true);
      await openList();
    } on Object catch (failure) {
      if (!ref.mounted) return;
      state = state.copyWith(
        groupsLoading: false, // The failure keeps the type it was raised with (the browse
        // walk's rule — wrapping trades the typed sentence for a string).
        error: failure,
      );
    }
  }

  /// Walks into [group] as a whole.
  Future<void> selectGroup(HuyaChannelGroup group) async {
    if (state.groupId == group.setId && state.channelId == kHuyaAllChannelId && state.setId == group.setId) return;
    state = state.copyWith(groupId: group.setId, channelId: kHuyaAllChannelId, setId: group.setId, clearError: true);
    await openList();
  }

  /// Walks into [channel] of [group]; the group's own 全部 keeps its id.
  Future<void> selectChannel(HuyaChannelGroup group, HuyaChannel channel) async {
    final channelId = channel.id;
    final setId = channelId == kHuyaAllChannelId ? group.setId : 0;
    if (state.groupId == group.setId && state.channelId == channelId && state.setId == setId) return;
    state = state.copyWith(groupId: group.setId, channelId: channelId, setId: setId, clearError: true);
    await openList();
  }

  /// Sorts the listing on screen another way.
  Future<void> selectOrder(HuyaVideoOrder order) async {
    if (state.order == order) return;
    state = state.copyWith(order: order, clearError: true);
    await openList();
  }

  /// Loads the listing on screen's first page when it has none.
  Future<void> openList() async {
    final current = state.current;
    if (current.loaded || current.loading) return;
    await _load(state.request, 1);
  }

  /// Loads the next page of the listing on screen.
  Future<void> loadMore() async {
    final current = state.current;
    if (current.loading || !current.hasMore) return;
    await _load(state.request, current.nextPage);
  }

  /// Loads the first page of [request]'s listing when it has none — the home
  /// shelf that shares a channel with the browse page walks its own state
  /// here, so the two surfaces cache one accumulation.
  Future<void> openListing(HuyaListRequest request) async {
    final current = state.lists[request.key] ?? _emptyList;
    if (current.loaded || current.loading) return;
    await _load(request, 1);
  }

  /// Loads the next page of [request]'s listing, whoever is asking.
  Future<void> loadListing(HuyaListRequest request) async {
    final current = state.lists[request.key] ?? _emptyList;
    if (current.loading || !current.hasMore) return;
    await _load(request, current.nextPage);
  }

  /// Reloads [request]'s listing from its first page, whoever is asking —
  /// the home shelf's pull and head verb, which must move the feed on
  /// screen (the walk's loaded flag keeps [openListing] still, and a
  /// pull that only re-reads the home answer would leave a walked feed
  /// exactly as it stood). Answers whether the first page landed: a
  /// failed one answers false, so the caller's reload-to-top only moves
  /// on a replaced reading (the vod pgc reload's own contract).
  Future<bool> refreshListing(HuyaListRequest request) async {
    await _load(request, 1);
    final walked = state.lists[request.key];
    return walked != null && !walked.loading && walked.error == null;
  }

  /// Reloads the listing on screen from its first page. Answers whether it
  /// landed — [refreshListing]'s own contract, the page's reload-to-top.
  Future<bool> refresh() async {
    final request = state.request;
    await _load(request, 1);
    final walked = state.lists[request.key];
    return walked != null && !walked.loading && walked.error == null;
  }

  Future<void> _load(HuyaListRequest request, int page) async {
    final current = state.lists[request.key] ?? _emptyList;
    if (current.loading) return;
    state = state.copyWith(
      lists: {
        ...state.lists,
        request.key: (
          videos: current.videos,
          nextPage: current.nextPage,
          hasMore: current.hasMore,
          loading: true,
          loaded: current.loaded,
          error: null,
        ),
      },
      clearError: true,
    );
    try {
      final answer = await ref
          .read(huyaVideoApiProvider)
          .list(channelId: request.channelId, setId: request.setId, order: request.order, page: page);
      if (!ref.mounted) return;
      final open = state.lists[request.key];
      if (open == null) return;
      final merged = page == 1 ? [...answer.videos] : [...open.videos];
      if (page > 1) {
        final seen = {for (final video in merged) video.id};
        merged.addAll(answer.videos.where((video) => seen.add(video.id)));
      }
      // The walk ends after two unchanged pages even if the station still
      // claims more, so a listing that ignores its page argument cannot spin
      // the grid's load-more.
      final fresh = page == 1 || merged.length > open.videos.length;
      final stagnant = fresh ? 0 : (_stagnant[request.key] ?? 0) + 1;
      _stagnant[request.key] = stagnant;
      state = state.copyWith(
        lists: {
          ...state.lists,
          request.key: (
            videos: List<HuyaVideo>.unmodifiable(merged),
            nextPage: answer.page + 1,
            hasMore: answer.hasMore && stagnant < 2,
            loading: false,
            loaded: true,
            error: null,
          ),
        },
      );
    } on Object catch (failure) {
      if (!ref.mounted) return;
      final open = state.lists[request.key];
      if (open == null) return;
      // The failure keeps the type it was raised with: the pages render
      // through the failure text layer, and a wrapper here would trade the
      // transport's typed sentence for a diagnostic string.
      final failureOf = failure;
      state = state.copyWith(
        lists: {
          ...state.lists,
          request.key: (
            videos: open.videos,
            nextPage: open.nextPage,
            // The walk keeps its future (the uploader walk's rule): dropping
            // hasMore would end the list at the last good page, and the only
            // retry would be a refresh that trades the whole shelf for its
            // first page.
            hasMore: open.hasMore,
            loading: false,
            loaded: true,
            error: failureOf,
          ),
        },
        error: failureOf,
      );
    }
  }
}

/// The boards, the stand on screen and its rows.
final class HuyaRankState {
  /// A rank surface.
  const new({
    this.boards = const <HuyaRankBoard>[],
    this.boardId = 'all',
    this.videos = const <HuyaVideo>[],
    this.nextPage = 1,
    this.hasMore = true,
    this.loading = false,
    this.boardsLoaded = false,
    this.videosAsked = false,
    this.updatedAt,
    this.error,
  });

  /// The boards the station ranks.
  final List<HuyaRankBoard> boards;

  /// Whether the boards read has answered at all — an empty station answer
  /// is settled, not still waiting, and must not re-ask on every rebuild.
  final bool boardsLoaded;

  /// Whether the board's own first page has answered at all. A board whose
  /// ranked rows are legitimately zero is a settled answer like the boards
  /// read above: without the flag, the page's post-frame open walks into a
  /// self-sustaining loop — each empty success republishes the state, the
  /// rebuild re-fires open, open sees no rows and asks page 1 again.
  final bool videosAsked;

  /// The board on screen.
  final String boardId;

  /// Its rows, best first.
  final List<HuyaVideo> videos;

  /// The next page it asks.
  final int nextPage;

  /// Whether another page follows.
  final bool hasMore;

  /// Whether a page is in flight.
  final bool loading;

  /// When the station last recomputed the board.
  final DateTime? updatedAt;

  /// The last failure.
  final Object? error;

  /// A copy with the named fields replaced.
  HuyaRankState copyWith({
    List<HuyaRankBoard>? boards,
    String? boardId,
    List<HuyaVideo>? videos,
    int? nextPage,
    bool? hasMore,
    bool? loading,
    bool? boardsLoaded,
    bool? videosAsked,
    DateTime? updatedAt,
    Object? error,
    bool clearError = false,
    bool clearUpdatedAt = false,
  }) => HuyaRankState(
    boards: boards ?? this.boards,
    boardId: boardId ?? this.boardId,
    videos: videos ?? this.videos,
    nextPage: nextPage ?? this.nextPage,
    hasMore: hasMore ?? this.hasMore,
    loading: loading ?? this.loading,
    boardsLoaded: boardsLoaded ?? this.boardsLoaded,
    videosAsked: videosAsked ?? this.videosAsked,
    updatedAt: clearUpdatedAt ? null : (updatedAt ?? this.updatedAt),
    error: clearError ? null : (error ?? this.error),
  );
}

/// The station's ranking surface.
@Riverpod(name: 'huyaRankProvider')
final class HuyaRankController extends _$HuyaRankController {
  /// Unchanged answers per board, the browse walk's own counter: two in a
  /// row end the walk even when the station still claims more.
  final Map<String, int> _stagnant = {};

  @override
  HuyaRankState build() => const HuyaRankState();

  /// Loads the boards and the board on screen when the page arrives.
  Future<void> open() async {
    if (!state.boardsLoaded) {
      if (state.loading) return;
      state = state.copyWith(loading: true, clearError: true);
      try {
        final boards = await ref.read(huyaVideoApiProvider).boards();
        if (!ref.mounted) return;
        // An empty board list is the station's own answer, not a failure:
        // first on no boards throws a Bad state that reads as one. The
        // loaded flag settles it either way — a settled answer is not
        // asked for again by the page's every rebuild.
        state = state.copyWith(
          boards: boards,
          boardId: boards.firstOrNull?.id ?? '',
          loading: false,
          boardsLoaded: true,
        );
      } on Object catch (failure) {
        if (!ref.mounted) return;
        state = state.copyWith(
          loading: false,
          hasMore: false, // The failure keeps the type it was raised with (the browse
          // walk's rule — wrapping trades the typed sentence for a string).
          error: failure,
        );
        return;
      }
    }
    // A board whose rows already answered — empty or not — is settled: the
    // ask happens once per board, and a retry goes through refresh(). An
    // empty catalogue has no rank under it: no board id, no page-1 ask —
    // the page's settled-empty pane is the face for that (the browse
    // groups' own rule), on the first open and every re-entry alike.
    if (state.boardId.isNotEmpty && state.videos.isEmpty && !state.videosAsked) await _load(1);
  }

  /// Walks onto [boardId], keeping each board's own page walk. A page the
  /// old board still has in flight must not hold this one: its answer is
  /// dropped by the board guard, so the flag comes off here and the landed
  /// board asks its own first page.
  Future<void> select(String boardId) async {
    if (state.boardId == boardId) return;
    state = state.copyWith(
      boardId: boardId,
      videos: const <HuyaVideo>[],
      nextPage: 1,
      loading: false,
      videosAsked: false,
      clearUpdatedAt: true,
      clearError: true,
    );
    await _load(1);
  }

  /// Loads the board's next page.
  Future<void> loadMore() async {
    if (state.loading || !state.hasMore) return;
    await _load(state.nextPage);
  }

  /// Reloads the board from its first page. Answers whether the first page
  /// landed: a refused ask and a failed one both answer false, so the
  /// head's reload-to-top only moves on a replaced reading (the vod pgc
  /// reload's own contract).
  Future<bool> refresh() async {
    await _load(1);
    return !state.loading && state.error == null;
  }

  Future<void> _load(int page) async {
    if (state.loading) return;
    final boardId = state.boardId;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final answer = await ref.read(huyaVideoApiProvider).rank(channelId: boardId, page: page);
      if (!ref.mounted || state.boardId != boardId) return;
      final merged = page == 1 ? [...answer.videos] : [...state.videos];
      if (page > 1) {
        final seen = {for (final video in merged) video.id};
        merged.addAll(answer.videos.where((video) => seen.add(video.id)));
      }
      // The walk ends after two unchanged pages even if the station still
      // claims more (the browse walk's rule): a board whose listing ignores
      // its page argument cannot spin the grid's load-more.
      final fresh = page == 1 || merged.length > state.videos.length;
      final stagnant = fresh ? 0 : (_stagnant[boardId] ?? 0) + 1;
      _stagnant[boardId] = stagnant;
      state = state.copyWith(
        videos: List<HuyaVideo>.unmodifiable(merged),
        nextPage: answer.page + 1,
        hasMore: answer.hasMore && stagnant < 2,
        loading: false,
        videosAsked: page == 1 ? true : null,
        updatedAt: answer.updatedAt,
      );
    } on Object catch (failure) {
      if (!ref.mounted || state.boardId != boardId) return;
      // The refusal is an answer too: it settles the first-page ask, and the
      // grid's retry verb is the way back. The walk keeps its future (the
      // uploader walk's rule) — dropping hasMore would end the list at the
      // last good page, and the only retry would be a refresh that trades
      // the whole board for its first page.
      state = state.copyWith(
        loading: false,
        hasMore: state.hasMore,
        error: failure,
        videosAsked: page == 1 ? true : null,
      );
    }
  }
}

/// One search answer: the word, its rows, the index's own count and the
/// loading flag. The index walks no pages, so the rows are the whole answer.
final class HuyaSearchState {
  /// A search answer.
  const new({this.query = '', this.videos = const <HuyaVideo>[], this.total = 0, this.loading = false, this.error});

  /// The word the answer belongs to; empty before the first search.
  final String query;

  /// The rows, best match first.
  final List<HuyaVideo> videos;

  /// How many the index says it holds.
  final int total;

  /// Whether the answer is being read.
  final bool loading;

  /// The last failure.
  final Object? error;
}

/// The station's search: one answer per word, no paging.
@Riverpod(name: 'huyaSearchProvider')
final class HuyaSearchController extends _$HuyaSearchController {
  @override
  HuyaSearchState build() => const HuyaSearchState();

  /// Searches [word]; the same word already answered is not asked again.
  Future<void> search(String word) async {
    final trimmed = word.trim();
    if (trimmed.isEmpty) return;
    final current = state;
    if (current.query == trimmed && (current.loading || current.videos.isNotEmpty || current.error == null)) return;
    await _ask(trimmed);
  }

  /// Re-asks the word on screen — the grid's pull, which must move a feed
  /// the same-word guard would otherwise hold still. No word on screen and
  /// there is nothing to re-ask.
  Future<void> refresh() async {
    final query = state.query.trim();
    if (query.isEmpty) return;
    await _ask(query);
  }

  Future<void> _ask(String trimmed) async {
    state = HuyaSearchState(query: trimmed, loading: true);
    try {
      final answer = await ref.read(huyaVideoApiProvider).search(trimmed);
      if (!ref.mounted || state.query != trimmed) return;
      state = HuyaSearchState(query: trimmed, videos: answer.videos, total: answer.total);
    } on Object catch (failure) {
      if (!ref.mounted || state.query != trimmed) return;
      state = HuyaSearchState(
        query: trimmed, // The failure keeps the type it was raised with (the browse
        // walk's rule — wrapping trades the typed sentence for a string).
        error: failure,
      );
    }
  }
}

/// The preference key the viewer's recent huya searches live under.
const String kHuyaSearchHistoryKey = 'huya.search.history';

/// How many searches the station page remembers.
const int kHuyaSearchHistoryLimit = 20;

/// The queries the viewer searched, newest first — the 搜索历史 the other
/// stations keep about themselves, the same list the live search keeps.
@Riverpod(name: 'huyaSearchHistoryProvider')
final class HuyaSearchHistoryController extends _$HuyaSearchHistoryController {
  @override
  List<String> build() {
    try {
      final raw = StoragePrefs.getString(kHuyaSearchHistoryKey);
      if (raw == null || raw.isEmpty) return const [];
      final json = jsonDecode(raw);
      if (json is! List) return const [];
      // The limit is the list's invariant, not just a write-side trim: a
      // backup restored straight into the store can carry more (the vod
      // search history's own read rule).
      return [
        for (final entry in json)
          if (entry is String && entry.trim().isNotEmpty) entry,
      ].take(kHuyaSearchHistoryLimit).toList(growable: false);
    } on Object catch (error) {
      // A document-level failure reads as an empty trail — and the next
      // record()'s _save would overwrite this key with no word of why the
      // viewer's search history went away. The entry gates above keep
      // their own silence; only the file's verdict speaks (the vod search
      // history's read keeps the same line).
      appLog
          .forCategory('huya.search')
          .warning('the search history unreadable; reading as empty', fields: {'error': '$error'});
      return const [];
    }
  }

  /// Puts [query] at the front, dropping an older copy. The duplicate test
  /// reads case-insensitively — a re-ask of "abc" after "ABC" is one search
  /// said twice, not two words.
  Future<void> record(String query) async {
    final word = query.trim();
    if (word.isEmpty) return;
    if (state.isNotEmpty && state.first.toLowerCase() == word.toLowerCase()) return;
    state = [
      word,
      ...state.where((entry) => entry.toLowerCase() != word.toLowerCase()),
    ].take(kHuyaSearchHistoryLimit).toList();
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
      await StoragePrefs.setString(kHuyaSearchHistoryKey, jsonEncode(state));
    } on Object catch (error) {
      // A preference; a closed store loses it — but the trail is the
      // viewer's own search history, so the loss at least speaks (the vod
      // twin's _save keeps the same line).
      appLog.forCategory('huya.search').warning('the search history failed to persist', fields: {'error': '$error'});
    }
  }
}

/// The storage key of the viewer's followed uploaders.
const String kHuyaFollowedUploadersKey = 'huya.followedUploaders';

/// The uploaders the viewer follows on this station. The station is a third
/// party with no follow of its own to call, so the list is this device's.
@Riverpod(name: 'huyaFollowedUploadersProvider')
final class HuyaFollowedUploadersController extends _$HuyaFollowedUploadersController {
  @override
  Set<String> build() {
    try {
      final raw = StoragePrefs.getString(kHuyaFollowedUploadersKey);
      if (raw == null || raw.isEmpty) return const {};
      final json = jsonDecode(raw);
      if (json is! List) return const {};
      return {
        for (final entry in json)
          if (entry is String && entry.trim().isNotEmpty) entry,
      };
    } on Object {
      return const {};
    }
  }

  /// Follows [uid], or unfollows it when it is followed already. A store
  /// that refuses the write puts the flip back and rethrows for the
  /// page's toast — a button that says 已关注 while the disk kept the old
  /// answer would read as a lie after the next start.
  Future<void> toggle(String uid) async {
    final id = uid.trim();
    if (id.isEmpty) return;
    final previous = state;
    final next = {...state};
    if (!next.remove(id)) next.add(id);
    state = next;
    try {
      await StoragePrefs.setString(kHuyaFollowedUploadersKey, jsonEncode(next.toList()));
    } on Object {
      if (ref.mounted) state = previous;
      rethrow;
    }
  }
}

/// The storage key of the viewer's favourited videos.
const String kHuyaFavouritesKey = 'huya.favouriteVideos';

/// One video the viewer kept on this device's shelf: what the shelf's rows
/// draw and what opens the video again.
final class HuyaSavedVideo {
  /// A kept video.
  const HuyaSavedVideo({
    required this.id,
    required this.title,
    required this.updatedAt,
    this.coverUrl,
    this.uploaderId,
    this.uploaderName,
    this.uploaderAvatar,
    this.durationSeconds,
  });

  /// The record for [video], kept [at].
  factory HuyaSavedVideo.of(HuyaVideo video, {DateTime? at}) => HuyaSavedVideo(
    id: video.id,
    title: video.title,
    coverUrl: video.cover.isEmpty ? null : video.cover,
    uploaderId: video.uploaderId.isEmpty ? null : video.uploaderId,
    uploaderName: video.uploaderName.isEmpty ? null : video.uploaderName,
    uploaderAvatar: video.uploaderAvatar.isEmpty ? null : video.uploaderAvatar,
    durationSeconds: video.duration == Duration.zero ? null : video.duration.inMilliseconds / 1000,
    updatedAt: at ?? DateTime.now(),
  );

  /// The station's own id of the video — the player route's parameter.
  final String id;

  /// Its title.
  final String title;

  /// Its cover.
  final String? coverUrl;

  /// The maker's id, name and face — the row's second line and the door to
  /// their page.
  final String? uploaderId;
  final String? uploaderName;
  final String? uploaderAvatar;

  /// Its length in seconds, when the source gave one.
  final double? durationSeconds;

  /// When it was kept.
  final DateTime updatedAt;

  /// The shape the app's video rows draw — the station's own `asVideo()`.
  VodVideo get video => VodVideo(
    id: id,
    title: title,
    coverUrl: coverUrl,
    uploader: uploaderName,
    uploaderAvatar: uploaderAvatar,
    duration: durationSeconds == null ? null : Duration(milliseconds: (durationSeconds! * 1000).round()),
  );

  /// Reads a stored entry; null when it is damaged. A wrong-typed field is
  /// this row's fault, not the file's: the row is skipped and the rest of the
  /// shelf survives (the vod shelf's own gate).
  static HuyaSavedVideo? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final title = json['title'];
    final updatedAt = json['updatedAt'];
    final duration = json['durationSeconds'];
    if (id is! String || id.isEmpty || title is! String) return null;
    // Numbers that decode but cannot build — the vod shelf's own bounds.
    final durationSeconds = duration is num && duration.isFinite && (duration * 1000).isFinite
        ? duration.toDouble()
        : null;
    final stamp = updatedAt is num && updatedAt.isFinite
        ? updatedAt.toInt().clamp(-8640000000000000, 8640000000000000)
        : 0;
    String? text(String key) => json[key] is String ? json[key] as String : null;
    return HuyaSavedVideo(
      id: id,
      title: title,
      coverUrl: text('coverUrl'),
      uploaderId: text('uploaderId'),
      uploaderName: text('uploaderName'),
      uploaderAvatar: text('uploaderAvatar'),
      durationSeconds: durationSeconds,
      // A stamp the record lost reads as the epoch, not as now: the list
      // sorts latest-first.
      updatedAt: DateTime.fromMillisecondsSinceEpoch(stamp),
    );
  }

  /// The stored shape.
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'coverUrl': coverUrl,
    'uploaderId': uploaderId,
    'uploaderName': uploaderName,
    'uploaderAvatar': uploaderAvatar,
    'durationSeconds': durationSeconds,
    'updatedAt': updatedAt.millisecondsSinceEpoch,
  };
}

/// The videos the viewer favourited on this station, newest first — the
/// B 站 page's own shelf's twin. The station is a third party with no
/// collection of its own to call, so the shelf is this device's. It follows
/// the store's change stream, the vod shelf's own rule: a restored backup
/// writes the key straight into the preference store, and a shelf still
/// holding its pre-restore snapshot would stamp the restored list flat on
/// the next toggle.
@Riverpod(name: 'huyaFavouritesProvider')
final class HuyaFavouritesController extends _$HuyaFavouritesController {
  HuyaFavouritesController({Future<void> Function(String key, String value)? write})
    : _write = write ?? StoragePrefs.setString;

  final Future<void> Function(String key, String value) _write;
  Future<void> _pending = Future<void>.value();
  StreamSubscription<Set<String>>? _subscription;

  /// The read after a write, settled as one read shortly after a burst of
  /// broadcasts instead of one per broadcast.
  late final StorageReload _reload = StorageReload(() {
    if (ref.mounted) state = _read();
  });

  @override
  List<HuyaSavedVideo> build() {
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (!keys.contains(kHuyaFavouritesKey)) return;
        _reload.schedule();
      },
      onError: (Object _) {
        // A watch stream that dies leaves the shelf on its last read; the
        // next start brings it back.
      },
    );
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload.cancel();
    });
    return _read();
  }

  List<HuyaSavedVideo> _read() {
    try {
      final raw = StoragePrefs.getString(kHuyaFavouritesKey);
      if (raw == null || raw.isEmpty) return const [];
      final json = jsonDecode(raw);
      if (json is! List) return const [];
      return [for (final entry in json) ?HuyaSavedVideo.fromJson(entry)];
    } on Object catch (error) {
      appLog
          .forCategory('huya.favourites')
          .warning('the favourites shelf unreadable; reading as empty', fields: {'error': '$error'});
      return const [];
    }
  }

  /// Whether the video [id] is kept.
  bool contains(String id) => state.any((video) => video.id == id);

  /// Keeps [video], or drops it when it is kept already.
  Future<bool> toggle(HuyaVideo video) => _enqueue(() async {
    final before = state;
    final kept = contains(video.id);
    final next = kept
        ? [
            for (final entry in before)
              if (entry.id != video.id) entry,
          ]
        : [HuyaSavedVideo.of(video), ...before];
    state = next;
    try {
      await _persist(next);
      return !kept;
    } on Object {
      if (ref.mounted) state = before;
      rethrow;
    }
  });

  /// Drops one video.
  Future<void> remove(String id) => _enqueue(() async {
    final before = state;
    final next = [
      for (final entry in before)
        if (entry.id != id) entry,
    ];
    state = next;
    try {
      await _persist(next);
    } on Object {
      if (ref.mounted) state = before;
      rethrow;
    }
  });

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = Completer<T>();
    _pending = _pending.then((_) async {
      try {
        result.complete(await action());
      } on Object catch (error, stack) {
        result.completeError(error, stack);
      }
    });
    return result.future;
  }

  Future<void> _persist(List<HuyaSavedVideo> videos) =>
      _write(kHuyaFavouritesKey, jsonEncode([for (final video in videos) video.toJson()]));
}

/// One uploader's card — the follower count, the video count, the plays and
/// the signature the video page's row reads — read by id, apart from the
/// uploader page's own controller. A station that refuses answers null.
@riverpod
Future<HuyaUploader?> huyaUploaderCard(Ref ref, String uid) async {
  try {
    return (await ref.watch(huyaVideoApiProvider).uploader(uid)).uploader;
  } on Object {
    return null;
  }
}

/// One video's own page, read once per id and kept while the player is open.
@riverpod
Future<HuyaVideoDetail> huyaVideoDetail(Ref ref, String id) => ref.watch(huyaVideoApiProvider).detail(id);

/// The videos the station puts beside one; a refused read is an empty rail,
/// never a failed picture.
@riverpod
Future<List<HuyaVideo>> huyaRelated(Ref ref, String id) => ref.watch(huyaVideoApiProvider).related(id);

/// One uploader's page: the owner, their rows and the page walk.
final class HuyaUploaderState {
  /// An uploader page.
  const new({
    this.uid = '',
    this.uploader,
    this.videos = const <HuyaVideo>[],
    this.recommended = const <HuyaVideo>[],
    this.nextPage = 1,
    this.hasMore = true,
    this.loading = false,
    this.error,
  });

  /// The uploader the page belongs to.
  final String uid;

  /// Its owner, once the first page answered.
  final HuyaUploader? uploader;

  /// The rows, newest first.
  final List<HuyaVideo> videos;

  /// The videos the station recommends for the uploader's 主页.
  final List<HuyaVideo> recommended;

  /// The next page the page asks.
  final int nextPage;

  /// Whether another page follows.
  final bool hasMore;

  /// Whether a page is in flight.
  final bool loading;

  /// The last failure.
  final Object? error;
}

/// One uploader's videos, paged.
@Riverpod(name: 'huyaUploaderProvider')
final class HuyaUploaderController extends _$HuyaUploaderController {
  /// Pages in a row that brought nothing new, per uploader.
  final Map<String, int> _stagnant = {};
  @override
  HuyaUploaderState build() => const HuyaUploaderState();

  /// Opens [uid]'s page; another uid starts it over.
  Future<void> open(String uid) async {
    if (state.uid == uid && (state.uploader != null || state.loading)) return;
    state = HuyaUploaderState(uid: uid);
    await _load(1);
  }

  /// Loads the next page.
  Future<void> loadMore() async {
    if (state.loading || !state.hasMore) return;
    await _load(state.nextPage);
  }

  /// Reads the page again from its first page.
  Future<void> refresh() => _load(1);

  Future<void> _load(int page) async {
    if (state.loading) return;
    final uid = state.uid;
    state = HuyaUploaderState(
      uid: uid,
      uploader: state.uploader,
      videos: state.videos,
      recommended: state.recommended,
      nextPage: state.nextPage,
      hasMore: state.hasMore,
      loading: true,
    );
    try {
      final answer = await ref.read(huyaVideoApiProvider).uploader(uid, page: page);
      if (!ref.mounted || state.uid != uid) return;
      final merged = page == 1 ? [...answer.videos] : [...state.videos];
      if (page > 1) {
        final seen = {for (final video in merged) video.id};
        merged.addAll(answer.videos.where((video) => seen.add(video.id)));
      }
      // The walk ends after two unchanged pages even if the station still
      // claims more, so a listing that ignores its page argument cannot
      // spin the grid's load-more (the browse walk's rule).
      final fresh = page == 1 || merged.length > state.videos.length;
      final stagnant = fresh ? 0 : (_stagnant[uid] ?? 0) + 1;
      _stagnant[uid] = stagnant;
      state = HuyaUploaderState(
        uid: uid,
        uploader: answer.uploader,
        videos: List<HuyaVideo>.unmodifiable(merged),
        recommended: page == 1 ? List<HuyaVideo>.unmodifiable(answer.recommended) : state.recommended,
        nextPage: answer.page + 1,
        hasMore: answer.hasMore && stagnant < 2,
      );
    } on Object catch (failure) {
      if (!ref.mounted || state.uid != uid) return;
      // The walk keeps its future, the replay walk's rule: dropping hasMore
      // would end the list at the last good page, and the only retry would
      // be a refresh that trades the whole shelf for its first page.
      state = HuyaUploaderState(
        uid: uid,
        uploader: state.uploader,
        videos: state.videos,
        recommended: state.recommended,
        nextPage: state.nextPage,
        hasMore: state.hasMore,
        error: failure,
      );
    }
  }
}

/// The station's live-record archive, over the same shared transport: the
/// uploader page's 直播回放 tab reads it, and a replay opens through the
/// video player the same way an uploaded video does.
@riverpod
HuyaArchiveApi huyaArchiveApi(Ref ref) {
  final http = ref.watch(networkFactoryProvider).create(profile: ClientProfile.api);
  return HuyaArchiveApi(http);
}

/// One uploader's live replays, paged apart from their uploaded videos.
final class HuyaReplayState {
  /// A replay page.
  const new({
    this.uid = '',
    this.videos = const <HuyaArchiveVideo>[],
    this.page = 0,
    this.hasMore = false,
    this.loaded = false,
    this.loading = false,
    this.error,
  });

  /// The uploader the replays belong to.
  final String uid;

  /// The recordings, newest first.
  final List<HuyaArchiveVideo> videos;

  /// The last page read.
  final int page;

  /// Whether another page follows.
  final bool hasMore;

  /// Whether the first page answered.
  final bool loaded;

  /// Whether a page is in flight.
  final bool loading;

  /// The last failure.
  final Object? error;

  /// The recordings as the grid's video rows, so a replay opens through the
  /// same page an uploaded video does.
  List<HuyaVideo> get videoRows => [
    for (final record in videos)
      HuyaVideo(
        id: record.id,
        title: record.title,
        cover: record.cover,
        duration: record.duration,
        uploaderId: record.authorId,
        uploaderName: record.authorName,
        publishedAt: DateTime.tryParse(record.date),
      ),
  ];
}

/// One uploader's live replays.
@Riverpod(name: 'huyaReplayProvider')
final class HuyaReplayController extends _$HuyaReplayController {
  /// Pages in a row that brought nothing new, per uid.
  final Map<String, int> _stagnant = {};
  @override
  HuyaReplayState build() => const HuyaReplayState();

  /// Opens [uid]'s replays; another uid starts them over. A page whose
  /// first read failed answers the tab's retry ask again — only an answer
  /// that stands is not asked for twice. A walk that failed past its first
  /// page resumes its own step: the rows in hand stay and the retry
  /// refetches only the page that failed, so one network抖动's cost is not
  /// the whole list.
  Future<void> open(String uid) async {
    if (state.uid == uid && (state.loading || (state.loaded && state.error == null))) return;
    if (state.uid == uid && state.loaded && state.error != null && state.page > 0) {
      await _load(uid, state.page + 1);
      return;
    }
    state = HuyaReplayState(uid: uid);
    await _load(uid, 1);
  }

  /// Reads the next page.
  Future<void> loadMore() async {
    if (state.loading || !state.hasMore) return;
    await _load(state.uid, state.page + 1);
  }

  /// Reads the first page again from the top: the pull-to-refresh ask. The
  /// open-path's guard answers a settled page with nothing, so the refresh
  /// carries its own unconditional run.
  Future<void> refresh() {
    if (state.uid.isEmpty || state.loading) return Future<void>.value();
    return _load(state.uid, 1);
  }

  Future<void> _load(String uid, int page) async {
    // The flag goes up before the first await, so the loadMore guard and
    // the grid's footer spinner both see the page in flight — a run without
    // it let a scroll spill its request again while the first was walking.
    if (state.loading) return;
    state = HuyaReplayState(
      uid: uid,
      videos: state.videos,
      page: state.page,
      hasMore: state.hasMore,
      loaded: state.loaded,
      loading: true,
    );
    try {
      final answer = await ref.read(huyaArchiveApiProvider).list(uid, page: page);
      if (!ref.mounted || state.uid != uid) return;
      final List<HuyaArchiveVideo> merged;
      if (page == 1) {
        merged = [...answer.videos];
      } else {
        merged = [...state.videos];
        final seen = {for (final video in merged) video.id};
        merged.addAll(answer.videos.where((video) => seen.add(video.id)));
      }
      // The walk ends after two unchanged pages even if the station still
      // claims more, so a listing that ignores its page argument cannot
      // spin the grid's load-more (the browse walk's rule).
      final fresh = page == 1 || merged.length > state.videos.length;
      final stagnant = fresh ? 0 : (_stagnant[uid] ?? 0) + 1;
      _stagnant[uid] = stagnant;
      state = HuyaReplayState(
        uid: uid,
        videos: List<HuyaArchiveVideo>.unmodifiable(merged),
        page: page,
        hasMore: answer.hasMore && stagnant < 2,
        loaded: true,
      );
    } on Object catch (failure) {
      if (!ref.mounted || state.uid != uid) return;
      // The walk keeps its future: dropping hasMore here would end the
      // list at the last good page — 加载更多 would simply never return.
      state = HuyaReplayState(
        uid: uid,
        videos: state.videos,
        page: state.page,
        hasMore: state.hasMore,
        loaded: true,
        error: failure,
      );
    }
  }
}

/// The words the station completes a search to, read once per partial word.
@riverpod
Future<List<String>> huyaSearchSuggest(Ref ref, String word) => ref.watch(huyaVideoApiProvider).suggest(word);

/// One fresh batch of a game's hot videos, for the home's 换一批. The station's
/// own 换一批 rides its WebSocket recommendation service, which an anonymous
/// HTTP client cannot reach; the same effect is drawn from the game's hot
/// listing, one page per batch, wrapping to the first page at the end.
final class HuyaBatchState {
  /// A batch.
  const new({
    this.channelId = '',
    this.setId = 0,
    this.videos = const <HuyaVideo>[],
    this.page = 0,
    this.loading = false,
    this.error,
  });

  /// The channel the batch belongs to.
  final String channelId;

  /// The shelf (专区) the batch belongs to; two shelves can share a channel,
  /// and their batches must not hand over to each other.
  final int setId;

  /// The videos in the batch.
  final List<HuyaVideo> videos;

  /// The listing page the batch came from; 0 before the first exchange.
  final int page;

  /// Whether an exchange is in flight.
  final bool loading;

  /// The last failure.
  final Object? error;
}

/// Exchanges one game's home feed for a fresh batch of its hot videos.
@Riverpod(name: 'huyaBatchProvider')
final class HuyaBatchController extends _$HuyaBatchController {
  @override
  HuyaBatchState build() => const HuyaBatchState();

  /// Stands the batch down: the feed falls back to the walked listing or
  /// the shelf's own rows again. Without it a refresh after 换一批 re-reads
  /// home and listing yet redraws the same batch — the feed picker's batch
  /// branch would pin the shelf to this one page for the whole session.
  void reset() {
    state = const HuyaBatchState();
  }

  /// Reads the next batch for [channelId]; another channel — or another
  /// shelf of the same channel — starts at page one. [skipShownPage] says
  /// the shelf's feed already stands on the listing's primed first page,
  /// so that first press starts past it instead of handing back what the
  /// viewer is looking at.
  Future<void> exchange({required String channelId, required int setId, bool skipShownPage = false}) async {
    if (channelId.isEmpty || state.loading) return;
    final sameBatch = state.channelId == channelId && state.setId == setId;
    final kept = sameBatch ? state.videos : const <HuyaVideo>[];
    final keptPage = sameBatch ? state.page : (skipShownPage ? 1 : 0);
    final start = keptPage + 1;
    state = HuyaBatchState(channelId: channelId, setId: setId, videos: kept, page: keptPage, loading: true);
    try {
      final api = ref.read(huyaVideoApiProvider);
      var answer = await api.list(channelId: channelId, setId: setId, page: start);
      if (answer.videos.isEmpty && start > 1) {
        answer = await api.list(channelId: channelId, setId: setId);
      }
      if (!ref.mounted || state.channelId != channelId || state.setId != setId) return;
      state = HuyaBatchState(
        channelId: channelId,
        setId: setId,
        videos: List<HuyaVideo>.unmodifiable(answer.videos),
        page: answer.page,
      );
    } on Object catch (failure) {
      if (!ref.mounted || state.channelId != channelId || state.setId != setId) return;
      state = HuyaBatchState(channelId: channelId, setId: setId, videos: kept, page: keptPage, error: failure);
    }
  }
}

/// How narrow and how wide the player page's information column may be
/// dragged, and where it starts — the room's chat column measures, applied
/// to the video page's own column: it opens at the room column's own 360,
/// the width the identity head and the tabs were dressed for.
const double kHuyaVideoColumnMin = 320;
const double kHuyaVideoColumnMax = 520;
const double kHuyaVideoColumnDefault = 360;

/// The stage's own floor: however wide the window, the picture keeps at
/// least this much before the information column takes its share — the
/// room's chat column rule over the video page.
const double kHuyaStageFloor = 420;

const String _kVideoColumnWidthKey = 'huya.videoColumnWidth';

/// The player page's information column width: the seam's drags land here,
/// live through [preview], stored through [set], so the next video opens at
/// the width the viewer left.
@Riverpod(name: 'huyaVideoColumnWidthProvider')
base class HuyaVideoColumnWidthController extends _$HuyaVideoColumnWidthController {
  @override
  double build() {
    try {
      return (StoragePrefs.getDouble(_kVideoColumnWidthKey) ?? kHuyaVideoColumnDefault).clamp(
        kHuyaVideoColumnMin,
        kHuyaVideoColumnMax,
      );
    } on Object {
      return kHuyaVideoColumnDefault;
    }
  }

  /// The width while the seam is being dragged — shown, not stored.
  void preview(double value) {
    state = value.clamp(kHuyaVideoColumnMin, kHuyaVideoColumnMax);
  }

  /// The width a drag ended on — shown and stored.
  Future<void> set(double value) async {
    final next = value.clamp(kHuyaVideoColumnMin, kHuyaVideoColumnMax);
    state = next;
    try {
      await StoragePrefs.setDouble(_kVideoColumnWidthKey, next);
    } on Object {
      // The width is a preference; a closed store loses it.
    }
  }
}
