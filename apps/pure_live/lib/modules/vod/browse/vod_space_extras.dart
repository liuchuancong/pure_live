import 'package:live_vod/live_vod.dart';

import 'package:pure_live/modules/vod/browse/vod_controller.dart' show kVodFetchTimeout, vodClientProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'vod_space_extras.g.dart';

/// One space's extra shelves — the dynamics wall (动态), the public
/// favourite folders (收藏) and the followed seasons (追番追剧) — the tabs
/// beyond the uploads and collections the space page reads up front. Each
/// shelf is its own paged reading the page opens when its tab is first
/// picked, and each keeps its load across tab flips: a shelf once read does
/// not ask again until its tab is entered with another mid or the source
/// itself is swapped (the space controller's own open rule).

/// The space dynamics wall's state: the posts read so far, the cursor the
/// next page asks with, and the in-flight flag.
typedef VodSpaceDynamicsState = ({
  int mid,
  List<VodDynamic> items,
  String? offset,
  bool hasMore,
  bool loading,
  bool loaded,
  Object? error,
});

VodSpaceDynamicsState _dynamicsInitial(int mid) =>
    (mid: mid, items: const [], offset: null, hasMore: true, loading: false, loaded: false, error: null);

/// One space's dynamics feed, cursored — the same posts the maker's own
/// page lists, read with the viewer's cookies (a guest's ask is refused by
/// the station, and lands as the shelf's failed state with the retry).
@Riverpod(name: 'vodSpaceDynamicsProvider')
final class VodSpaceDynamicsController extends _$VodSpaceDynamicsController {
  int _generation = 0;
  String? _failedOffset;
  Future<void>? _flight;

  @override
  VodSpaceDynamicsState build() {
    // Signing in, signing out or swapping the source makes what was loaded
    // a stranger's answer; the controller starts over and the page's next
    // ask reads it again (the viewer feed's own account watch).
    ref.listen(vodClientProvider, (_, _) {
      _generation++;
      _failedOffset = null;
      state = _dynamicsInitial(state.mid);
    });
    return _dynamicsInitial(0);
  }

  /// Reads [mid]'s feed when this is another mid or the first ask.
  Future<void> open(int mid) async {
    if (state.mid == mid && (state.loaded || state.loading)) return;
    _failedOffset = null;
    state = _dynamicsInitial(mid);
    await _load(null);
  }

  /// Loads the next page when the answer said there is one.
  Future<void> loadMore() async {
    if (state.loading || !state.hasMore || !state.loaded) return;
    await _load(state.offset);
  }

  /// Reads the feed again from its first page. The pull always lands: an
  /// in-flight page is waited out rather than dropped (the uploader's rule).
  Future<void> refresh() async {
    await _flight;
    if (state.loading) return;
    await _load(null);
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
      mid: state.mid,
      items: state.items,
      offset: state.offset,
      hasMore: state.hasMore,
      loading: true,
      loaded: state.loaded,
      error: null,
    );
    try {
      final answer = await ref
          .read(vodClientProvider)
          .spaceDynamics(state.mid, offset: offset)
          .timeout(kVodFetchTimeout);
      if (!ref.mounted || generation != _generation) return;
      _failedOffset = null;
      final items = offset == null ? [...answer.items] : [...state.items];
      if (offset != null) {
        final seen = {for (final item in items) item.id};
        items.addAll(answer.items.where((item) => seen.add(item.id)));
      }
      state = (
        mid: state.mid,
        items: List<VodDynamic>.unmodifiable(items),
        offset: answer.offset,
        hasMore: answer.hasMore,
        loading: false,
        loaded: true,
        error: null,
      );
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      _failedOffset = offset;
      state = (
        mid: state.mid,
        items: state.items,
        offset: state.offset,
        hasMore: state.loaded && state.hasMore,
        loading: false,
        loaded: state.loaded,
        error: failure,
      );
    }
  }
}

/// The space favourites shelf's state: the folders the maker created, the
/// one being read, and that folder's paged contents.
typedef VodSpaceFavouritesState = ({
  int mid,
  List<VodFavFolder> folders,
  int? folderId,
  List<VodVideo> videos,
  int nextPage,
  bool hasMore,
  bool loading,
  bool foldersLoaded,
  Object? foldersError,
  Object? videosError,
});

VodSpaceFavouritesState _favouritesInitial(int mid) => (
  mid: mid,
  folders: const [],
  folderId: null,
  videos: const [],
  nextPage: 1,
  hasMore: true,
  loading: false,
  foldersLoaded: false,
  foldersError: null,
  videosError: null,
);

/// One space's public favourite folders and the folder being read. The
/// station answers a guest's folders ask with an empty list rather than a
/// refusal — an empty shelf is the honest reading there, the page's own
/// sign-in invitation rides beside it.
@Riverpod(name: 'vodSpaceFavouritesProvider')
final class VodSpaceFavouritesController extends _$VodSpaceFavouritesController {
  int _foldersGeneration = 0;
  int _videosGeneration = 0;
  int? _failedVideosPage;
  Future<void>? _foldersFlight;
  Future<void>? _videosFlight;

  @override
  VodSpaceFavouritesState build() {
    ref.listen(vodClientProvider, (_, _) {
      _foldersGeneration++;
      _videosGeneration++;
      _failedVideosPage = null;
      state = _favouritesInitial(state.mid);
    });
    return _favouritesInitial(0);
  }

  /// Reads [mid]'s folders, then its first folder's contents.
  Future<void> open(int mid) async {
    if (state.mid == mid && (state.foldersLoaded || state.loading)) return;
    _failedVideosPage = null;
    state = _favouritesInitial(mid);
    await _loadFolders();
  }

  /// Reads another folder's contents from its first page.
  Future<void> selectFolder(int id) async {
    if (state.folderId == id) return;
    state = (
      mid: state.mid,
      folders: state.folders,
      folderId: id,
      videos: const [],
      nextPage: 1,
      hasMore: true,
      loading: false,
      foldersLoaded: state.foldersLoaded,
      foldersError: null,
      videosError: null,
    );
    await _loadVideos(1);
  }

  /// Loads the folder's next page.
  Future<void> loadMore() async {
    if (state.loading || !state.hasMore || state.folderId == null) return;
    await _loadVideos(state.nextPage);
  }

  /// Retries what failed: the folders ask, else the folder page that did.
  Future<void> retry() {
    if (state.foldersError != null) return _loadFolders();
    return _loadVideos(_failedVideosPage ?? state.nextPage);
  }

  Future<void> _loadFolders() async {
    final generation = ++_foldersGeneration;
    final flight = _runFolders(generation);
    _foldersFlight = flight;
    try {
      await flight;
    } finally {
      if (identical(_foldersFlight, flight)) _foldersFlight = null;
    }
  }

  Future<void> _runFolders(int generation) async {
    state = (
      mid: state.mid,
      folders: state.folders,
      folderId: state.folderId,
      videos: state.videos,
      nextPage: state.nextPage,
      hasMore: state.hasMore,
      loading: true,
      foldersLoaded: state.foldersLoaded,
      foldersError: null,
      videosError: state.videosError,
    );
    try {
      final folders = await ref.read(vodClientProvider).createdFavFolders(state.mid).timeout(kVodFetchTimeout);
      if (!ref.mounted || generation != _foldersGeneration) return;
      state = (
        mid: state.mid,
        folders: folders,
        folderId: state.folderId,
        videos: state.videos,
        nextPage: state.nextPage,
        hasMore: state.hasMore,
        loading: false,
        foldersLoaded: true,
        foldersError: null,
        videosError: state.videosError,
      );
      // The first folder reads itself once the folders land — the shelf is
      // never left asking which folder it means.
      final first = state.folderId ?? (folders.isEmpty ? null : folders.first.id);
      if (first != null && state.videos.isEmpty && state.videosError == null) {
        state = (
          mid: state.mid,
          folders: folders,
          folderId: first,
          videos: const [],
          nextPage: 1,
          hasMore: true,
          loading: false,
          foldersLoaded: true,
          foldersError: null,
          videosError: null,
        );
        await _loadVideos(1);
      }
    } on Object catch (failure) {
      if (!ref.mounted || generation != _foldersGeneration) return;
      state = (
        mid: state.mid,
        folders: state.folders,
        folderId: state.folderId,
        videos: state.videos,
        nextPage: state.nextPage,
        hasMore: state.hasMore,
        loading: false,
        foldersLoaded: false,
        foldersError: failure,
        videosError: state.videosError,
      );
    }
  }

  Future<void> _loadVideos(int page) async {
    final generation = ++_videosGeneration;
    final flight = _runVideos(page, generation);
    _videosFlight = flight;
    try {
      await flight;
    } finally {
      if (identical(_videosFlight, flight)) _videosFlight = null;
    }
  }

  Future<void> _runVideos(int page, int generation) async {
    final folderId = state.folderId;
    if (folderId == null) return;
    state = (
      mid: state.mid,
      folders: state.folders,
      folderId: folderId,
      videos: state.videos,
      nextPage: state.nextPage,
      hasMore: state.hasMore,
      loading: true,
      foldersLoaded: state.foldersLoaded,
      foldersError: state.foldersError,
      videosError: null,
    );
    try {
      final answer = await ref
          .read(vodClientProvider)
          .favFolderResources(folderId, page: page)
          .timeout(kVodFetchTimeout);
      if (!ref.mounted || generation != _videosGeneration || state.folderId != folderId) return;
      _failedVideosPage = null;
      final merged = page == 1 ? [...answer.items] : [...state.videos];
      if (page > 1) {
        final seen = {for (final video in merged) video.id};
        merged.addAll(answer.items.where((video) => seen.add(video.id)));
      }
      state = (
        mid: state.mid,
        folders: state.folders,
        folderId: folderId,
        videos: List<VodVideo>.unmodifiable(merged),
        nextPage: page + 1,
        hasMore: answer.hasMore && merged.length > (page == 1 ? 0 : state.videos.length),
        loading: false,
        foldersLoaded: state.foldersLoaded,
        foldersError: null,
        videosError: null,
      );
    } on Object catch (failure) {
      if (!ref.mounted || generation != _videosGeneration || state.folderId != folderId) return;
      _failedVideosPage = page;
      state = (
        mid: state.mid,
        folders: state.folders,
        folderId: folderId,
        videos: state.videos,
        nextPage: state.nextPage,
        hasMore: (page != 1 || state.videos.isNotEmpty) && state.hasMore,
        loading: false,
        foldersLoaded: state.foldersLoaded,
        foldersError: null,
        videosError: failure,
      );
    }
  }
}

/// One kind's shelf of followed seasons: its paged list and its flight —
/// the two kinds read independently, so the tab can exist on either.
typedef VodSpaceSeasonShelf = ({
  List<VodSeason> seasons,
  int nextPage,
  bool hasMore,
  bool loading,
  bool loaded,
  Object? error,
});

const VodSpaceSeasonShelf kEmptySeasonShelf = (
  seasons: [],
  nextPage: 1,
  hasMore: true,
  loading: false,
  loaded: false,
  error: null,
);

/// The space's followed seasons' state: which kind is being read (1 番剧,
/// 2 影视) and each kind's own shelf. Both first pages are read when the
/// space opens — the tab row needs to know whether this maker follows
/// anything before it draws the tab.
typedef VodSpaceBangumiState = ({int mid, int type, VodSpaceSeasonShelf anime, VodSpaceSeasonShelf cinema});

VodSpaceBangumiState _bangumiInitial(int mid) =>
    (mid: mid, type: 1, anime: kEmptySeasonShelf, cinema: kEmptySeasonShelf);

/// One space's 追番追剧 shelves — the seasons the maker follows, anime on
/// one side and shows on the other, each its own paged reading. The ask is
/// wbi-signed by the client; a space the station treats as private lands
/// as the shelf's failed state with the retry. Switching kinds never asks
/// again: both first pages are in hand from the open.
@Riverpod(name: 'vodSpaceBangumiProvider')
final class VodSpaceBangumiController extends _$VodSpaceBangumiController {
  /// Each kind counts its own asks: the two shelves read in parallel, so
  /// one shared generation would retire the answer that lands first.
  final Map<int, int> _generations = {1: 0, 2: 0};
  final Map<int, int> _failedPages = {};
  Future<void>? _flight;

  @override
  VodSpaceBangumiState build() {
    ref.listen(vodClientProvider, (_, _) {
      _generations[1] = _generations[1]! + 1;
      _generations[2] = _generations[2]! + 1;
      _failedPages.clear();
      state = _bangumiInitial(state.mid);
    });
    return _bangumiInitial(0);
  }

  /// Reads [mid]'s two shelves at once: the tab exists when either wall has
  /// something, so both first pages are in hand before it is drawn.
  Future<void> open(int mid) async {
    if (state.mid == mid &&
        (state.anime.loaded || state.anime.loading || state.cinema.loaded || state.cinema.loading)) {
      return;
    }
    _failedPages.clear();
    state = _bangumiInitial(mid);
    final flight = Future.wait([_loadShelf(1, 1), _loadShelf(2, 1)]);
    _flight = flight;
    try {
      await flight;
    } finally {
      if (identical(_flight, flight)) _flight = null;
    }
  }

  /// Shows the other kind's shelf — its first page is already in hand, and
  /// the switch moves nothing on the wire.
  Future<void> setType(int type) async {
    if (state.type == type) return;
    state = (mid: state.mid, type: type, anime: state.anime, cinema: state.cinema);
  }

  /// Loads the shelf being read's next page.
  Future<void> loadMore() async {
    final shelf = state.type == 1 ? state.anime : state.cinema;
    if (shelf.loading || !shelf.hasMore || !shelf.loaded) return;
    await _loadShelf(state.type, shelf.nextPage);
  }

  /// Reads both shelves again from their first pages.
  Future<void> refresh() async {
    await _flight;
    if (state.anime.loading || state.cinema.loading) return;
    await Future.wait([_loadShelf(1, 1), _loadShelf(2, 1)]);
  }

  /// Retries the shelf being read's failed page.
  Future<void> retry() async {
    final type = state.type;
    final shelf = type == 1 ? state.anime : state.cinema;
    await _loadShelf(type, _failedPages[type] ?? shelf.nextPage);
  }

  Future<void> _loadShelf(int type, int page) async {
    final generation = _generations[type] = _generations[type]! + 1;
    // The in-flight flag lands before the ask, so a stacked load-more sees
    // the shelf busy (the one-ask rule).
    VodSpaceSeasonShelf marking(VodSpaceSeasonShelf shelf) => (
      seasons: shelf.seasons,
      nextPage: shelf.nextPage,
      hasMore: shelf.hasMore,
      loading: true,
      loaded: shelf.loaded,
      error: null,
    );
    state = type == 1
        ? (mid: state.mid, type: state.type, anime: marking(state.anime), cinema: state.cinema)
        : (mid: state.mid, type: state.type, anime: state.anime, cinema: marking(state.cinema));
    try {
      final answer = await ref
          .read(vodClientProvider)
          .followingSeasons(mid: state.mid, type: type, page: page)
          .timeout(kVodFetchTimeout);
      if (!ref.mounted || generation != _generations[type]) return;
      _failedPages.remove(type);
      final current = type == 1 ? state.anime : state.cinema;
      final merged = page == 1 ? [...answer.seasons] : [...current.seasons];
      if (page > 1) {
        final seen = {for (final season in merged) season.seasonId};
        merged.addAll(answer.seasons.where((season) => seen.add(season.seasonId)));
      }
      final shelf = (
        seasons: List<VodSeason>.unmodifiable(merged),
        nextPage: page + 1,
        hasMore: answer.hasMore && merged.length > (page == 1 ? 0 : current.seasons.length),
        loading: false,
        loaded: true,
        error: null,
      );
      state = type == 1
          ? (mid: state.mid, type: state.type, anime: shelf, cinema: state.cinema)
          : (mid: state.mid, type: state.type, anime: state.anime, cinema: shelf);
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generations[type]) return;
      // A privacy refusal (`53013`, 用户隐私设置未公开) is the maker's
      // choice, not a failed page: the shelf settles as a read empty
      // answer — the space simply wears no 追番追剧 tab, and no retry
      // knocks on a door the maker closed.
      if (_isPrivateRefusal(failure)) {
        _failedPages.remove(type);
        const shelf = (seasons: <VodSeason>[], nextPage: 1, hasMore: false, loading: false, loaded: true, error: null);
        state = type == 1
            ? (mid: state.mid, type: state.type, anime: shelf, cinema: state.cinema)
            : (mid: state.mid, type: state.type, anime: state.anime, cinema: shelf);
        return;
      }
      _failedPages[type] = page;
      final current = type == 1 ? state.anime : state.cinema;
      final shelf = (
        seasons: current.seasons,
        nextPage: current.nextPage,
        hasMore: (page != 1 || current.seasons.isNotEmpty) && current.hasMore,
        loading: false,
        loaded: current.loaded,
        error: failure,
      );
      state = type == 1
          ? (mid: state.mid, type: state.type, anime: shelf, cinema: state.cinema)
          : (mid: state.mid, type: state.type, anime: state.anime, cinema: shelf);
    }
  }
}

/// Whether [failure] is the station's privacy refusal — the maker files
/// their season list where guests cannot read it (`53013`, or the
/// message's own words when the code travels otherwise).
bool _isPrivateRefusal(Object failure) =>
    failure is VodFailure && (failure.code == 53013 || failure.message.contains('隐私设置'));
