import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart';
import 'package:live_storage/live_storage.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/account/account.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/shared/shared.dart';

/// The unsupported error a platform without recommendations carries. One
/// const for the writer here and the page's translator: the verdict is
/// matched by message today, so a rewording on either side must move both
/// — change the two together or give the error a typed reason.
const String kNoDiscoveryCapability = 'no discovery capability';

/// What one platform's popular feed holds: every room fetched so far, the
/// desktop page shown over them, the size that page is measured in, and how
/// many of the fetched rooms the viewer's discovery filter hides.
///
/// The rooms are the catalogue, not one server page: fixed-window platforms
/// (Douyu's 40, Huya's ~120) and page-numbered ones both accumulate here,
/// and the desktop pager slices the list locally. That makes the viewer's
/// page size honest on both kinds of platform and stops a size change from
/// sliding the server's page boundaries under an open feed.
typedef PopularFeedState = ({
  List<LiveRoom> rooms,
  int page,
  int pageSize,
  int hidden,
  bool hasMore,
  bool loading,
  LiveSiteError? error,
});

/// The pages the pager may offer: every locally available slice, plus one
/// while the platform may still have more.
int pageCountOf(PopularFeedState feed) =>
    roomPageCount(page: feed.page, roomCount: feed.rooms.length, pageSize: feed.pageSize, hasMore: feed.hasMore);

PopularFeedState _initial(int pageSize) =>
    (rooms: const [], page: 1, pageSize: pageSize, hidden: 0, hasMore: true, loading: false, error: null);

/// The popular page's catalogues: one feed per platform, kept while the
/// app runs (the reference's `PopularCatalog`), so switching tabs or
/// coming back never fetches the same first page again.
///
/// The page asks — `open` the shown platform, `loadMore` near the end,
/// `loadPage` from the pager, `refresh` on pull or resume — a notifier
/// never loads from inside its own build.
///
/// Each platform walks its own pages through a [RoomWalk] at the platform's
/// request window (`roomFeedRequestSize`), with cursors where the platform
/// uses them and identity dedupe across pages. The phone shows the whole
/// catalogue as it grows; the desktop shows one page of the chosen size.
final class PopularCatalogController extends Notifier<Map<String, PopularFeedState>> {
  /// Each platform's walk through its own pages and cursor.
  final Map<String, RoomWalk> _walks = {};

  /// Every room identity already in a platform's catalogue.
  final Map<String, Set<String>> _seen = {};

  /// Each platform's fetched rooms in full, before the discovery filter.
  ///
  /// The filter is the viewer's answer, not the platform's, so it must not
  /// cost requests and must be reversible in place: the catalogue stays
  /// whole here and the feed's `rooms` is what passes the rule.
  final Map<String, List<LiveRoom>> _fullRooms = {};

  /// Whether [room] belongs on a discovery page as the settings stand: the
  /// reference keeps such rooms out of 热门/分区 unless the viewer shows
  /// them, and a stored credential makes a 需要登录/成年 room playable.
  bool _playable(LiveRoom room) {
    if (ref.read(showUnplayableProvider)) return true;
    final signedIn = ref.read(accountsProvider).credentials.containsKey(room.ref.platform);
    return !cannotPlayHere(room, signedIn: signedIn);
  }

  /// Re-applies the discovery filter to every loaded feed (the settings'
  /// "显示不能直接播放的直播" changed, or a sign-in altered the login part).
  /// The walks keep their place: a fetched room is never shown twice
  /// whatever the rule says, and a walk thrown back to page 1 would replay
  /// the pages it already brought, starve the stagnation rule, and end the
  /// feed while the platform still has rooms.
  void refreshVisibility() {
    for (final entry in state.entries.toList()) {
      final platform = entry.key;
      final feed = entry.value;
      final full = _fullRooms[platform] ?? feed.rooms;
      final visible = [
        for (final room in full)
          if (_playable(room)) room,
      ];
      // A feed with hidden rooms failed the old length-only check forever
      // and republished an identical answer on every rule flip — compare
      // the visible lists by value. The hidden note rides along by
      // itself: a newly hidden room changes the visible list, so the
      // comparison fails and the record (count included) republishes;
      // when the lists are equal the count cannot have moved.
      if (listEquals(visible, feed.rooms)) continue;
      // A catalogue that shrank cannot strand the viewer past its last
      // page: the pager clamps its own number, but the slice is taken from
      // the rooms here, and an unclamped page would land on an empty one.
      // The clamp measures the visible list, not the pager's offer —
      // `roomPageCount` pads with the walk's `hasMore`, which would leave
      // the number where it stood.
      final page = math.min(feed.page, roomLastPage(visible.length, feed.pageSize));
      state = {...state, platform: _with(feed, rooms: visible, hidden: full.length - visible.length, page: page)};
    }
  }

  @override
  Map<String, PopularFeedState> build() {
    // A re-run on the same notifier instance must not inherit the last
    // catalogue: stale walks and rooms would make [open] and [loadMore]
    // answer locally from catalogues the fresh state no longer shows.
    _walks.clear();
    _seen.clear();
    _fullRooms.clear();
    // The filter answer and the sign-ins live outside this controller: a
    // change re-runs the rule over the loaded catalogues at once (the
    // reference's setting-change listener + `visibilityChanged`).
    ref
      ..listen(showUnplayableProvider, (_, _) => refreshVisibility())
      ..listen(accountsProvider, (_, _) => refreshVisibility());
    return const {};
  }

  /// The ids of the platforms that have recommendations, in registry
  /// order; the tabs show these.
  List<String> platformIds() {
    final display = ref.read(sitesDisplayProvider.notifier);
    // The viewer's order is the menu's order: a drag in the settings
    // reorders these tabs too.
    final order = ref.read(sitesOrderProvider).order;
    final sites = {for (final site in ref.read(sitesProvider).all) site.manifest.id: site};
    return [
      for (final id in order)
        if (sites[id] case final site?
            when site.capability<LiveDiscoveryProvider>() != null && display.shown(id) && !SiteFacts.isRetired(id))
          id,
    ];
  }

  /// The feed of [platform], made on first ask measured in that platform's
  /// own feed window: the pager's size follows the site, not a setting.
  PopularFeedState feedOf(String platform) => state[platform] ?? _initial(roomFeedRequestSize(platform));

  /// Opens [platform]: its first rooms load when the feed is still empty
  /// and idle. Re-selecting a loaded tab is a no-op — an exhausted empty
  /// one too (asked and answered, no error): re-hitting page 1 on every
  /// tab revisit would turn "this platform has nothing" into a request
  /// per click; a failed feed does ask again, the retry is the point.
  Future<void> open(String platform) async {
    final feed = feedOf(platform);
    if (_accumulated(platform).isNotEmpty || feed.loading) return;
    if (!feed.hasMore && feed.error == null) return;
    await _refresh(platform);
  }

  /// Loads [platform]'s catalogue again from its first page (pull to
  /// refresh, resume, retry). A failure keeps the old catalogue on screen.
  Future<void> refresh(String platform) => _refresh(platform);

  /// [refresh] behind the running-walk refusal, answering whether the
  /// reload went out and landed — the head button, the resume path and the
  /// feed's retry share this one guard, so a refusal added here cannot be
  /// forgotten on any of them. The caller resets its scroll only on true:
  /// a failed refresh kept the old catalogue, and a yank to its head would
  /// move the viewer for nothing (the failure path's own promise).
  Future<bool> refreshIfIdle(String platform) async {
    if (feedOf(platform).loading) return false;
    final failure = await _refresh(platform);
    return failure == null;
  }

  /// The platforms whose error bar's failure came from a refresh (a pull,
  /// the head button, a resume) rather than a continuation: the bar's retry
  /// routes each to its own ask — a refresh can always re-run, while a
  /// continuation continues or re-presents the page (the exhausted feed's
  /// loadMore refuses outright, and the wide page's early exit only clears).
  final Set<String> _refreshFailures = {};

  /// The error bar's retry over kept rooms. Answers true when it re-ran
  /// the refresh — the caller resets its scroll, like [refreshIfIdle]'s
  /// callers do. A refresh failure re-runs the refresh (the pull's own
  /// ask; a walk always answers, however the feed ended); a continuation
  /// failure keeps the in-place ask the load failure was built for: the
  /// narrow walk appends, the wide page re-presents its page.
  Future<bool> retryError(String platform, {required bool wide}) async {
    if (_refreshFailures.remove(platform)) return await refreshIfIdle(platform);
    if (wide) {
      await loadPage(platform, feedOf(platform).page);
    } else {
      await loadMore(platform);
    }
    return false;
  }

  /// Loads at least one more room for the phone's endless list. A chunk is
  /// shown whole: the platform's own window decides its size.
  Future<void> loadMore(String platform) async {
    final feed = feedOf(platform);
    if (feed.loading || !feed.hasMore || _accumulated(platform).isEmpty) return;
    await _fill(platform, target: _accumulated(platform).length + 1, page: feed.page, pageSize: feed.pageSize);
  }

  /// Shows [page] of the catalogue for the desktop pager, fetching as many
  /// platform pages as that page needs. Local pages made of already-fetched
  /// rooms move without a request.
  Future<void> loadPage(String platform, int page) async {
    final feed = feedOf(platform);
    if (page < 1 || feed.loading) return;
    // The screen slices the visible list, so the ask is measured in it too:
    // a page the catalogue covers only with hidden rooms must clamp, not
    // sit on an empty slice.
    final held = feed.rooms.length;
    final target = page * feed.pageSize;
    if (held >= target || !feed.hasMore) {
      final last = roomLastPage(held, feed.pageSize);
      final shown = feed.hasMore ? page : math.min(page, last);
      // The wide layout's error-bar retry routes here, and this branch
      // answers without a request: the shown page is fully held (or the walk
      // is over), so a stale failure must not outlive it — the banner would
      // hang under a retry that can never answer (the narrow layout's retry
      // clears through [_fill] already).
      state = {...state, platform: _with(feed, page: shown, clearError: true)};
      // The banner is gone; its origin (refresh or continuation) is no
      // longer on the books either.
      _refreshFailures.remove(platform);
      return;
    }
    await _fill(platform, target: target, page: page, pageSize: feed.pageSize);
  }

  /// Builds a fresh catalogue from page 1. A failure keeps whatever the
  /// feed showed before; an empty feed then shows the error itself.
  /// Answers that verdict — null when the catalogue was rebuilt whole, so
  /// the caller knows the jump-to-head is over new content, not the same
  /// rooms re-shown (a yank for nothing).
  Future<LiveSiteError?> _refresh(String platform) async {
    final current = feedOf(platform);
    // A refused refresh moved nothing: no verdict, no jump owed.
    if (current.loading) return null;
    // One display page is one of the platform's own windows, so the pager
    // and the walk agree on the size without a viewer setting it.
    final pageSize = roomFeedRequestSize(platform);
    final discovery = ref.read(sitesProvider).getById(platform)?.capability<LiveDiscoveryProvider>();
    if (discovery == null) {
      // The refresh's own verdict: the bar's retry re-asks the refresh.
      _refreshFailures.add(platform);
      state = {
        ...state,
        platform: _with(
          current,
          loading: false,
          hasMore: false,
          error: LiveSiteError.unsupported(siteId: platform, message: kNoDiscoveryCapability),
        ),
      };
      return LiveSiteError.unsupported(siteId: platform, message: kNoDiscoveryCapability);
    }
    final walk = RoomWalk(
      fetch: (request) => discovery.getRecommendedRooms(request: request),
      pageSize: roomFeedRequestSize(platform),
      siteId: platform,
    );
    final rooms = <LiveRoom>[];
    final seen = <String>{};
    state = {...state, platform: _with(current, loading: true, clearError: true)};
    // A refresh is running: whatever the bar showed belongs to the past
    // ask. A failure below re-books the refresh origin itself.
    _refreshFailures.remove(platform);
    // The whole fetched catalogue publishes through the discovery filter,
    // so a settings change re-shows hidden rooms without another request.
    void publish({required bool loading, required bool hasMore}) {
      _walks[platform] = walk;
      _seen[platform] = seen;
      _fullRooms[platform] = List<LiveRoom>.unmodifiable(rooms);
      final visible = [
        for (final room in rooms)
          if (_playable(room)) room,
      ];
      state = {
        ...state,
        platform: (
          rooms: List.unmodifiable(visible),
          page: 1,
          pageSize: pageSize,
          hidden: rooms.length - visible.length,
          hasMore: hasMore,
          loading: loading,
          error: null,
        ),
      };
    }

    final failure = await fillRoomFeed(
      walk: walk,
      rooms: rooms,
      seen: seen,
      target: pageSize,
      onProgress: () => publish(loading: true, hasMore: walk.hasMore),
    );
    if (!ref.mounted) return null;
    // The entry went in before the ask (the loading step above) and no
    // path removes one, so it is there when the answer lands.
    if (failure != null) {
      // A failure keeps the feed standing. When pages had arrived they were
      // already published by the progress steps (catalogue and screen
      // together); when none did, the old catalogue, its walk and its dedupe
      // set stay untouched — writing the empty fresh list over them would
      // kill the endless list's continuation and desync the catalogue from
      // the rooms still on screen. The bar's retry re-asks the refresh.
      _refreshFailures.add(platform);
      state = {...state, platform: _with(state[platform]!, loading: false, error: failure)};
      return failure;
    }
    publish(loading: false, hasMore: walk.hasMore);
    return null;
  }

  /// Fetches from the platform's walk until [target] rooms are held, then
  /// publishes the catalogue measured in [pageSize] for [page].
  Future<void> _fill(String platform, {required int target, required int page, required int pageSize}) async {
    final current = feedOf(platform);
    if (current.loading) return;
    final discovery = ref.read(sitesProvider).getById(platform)?.capability<LiveDiscoveryProvider>();
    if (discovery == null) {
      state = {
        ...state,
        platform: _with(
          current,
          loading: false,
          hasMore: false,
          error: LiveSiteError.unsupported(siteId: platform, message: kNoDiscoveryCapability),
        ),
      };
      return;
    }
    final walk = _walks[platform] ??= RoomWalk(
      fetch: (request) => discovery.getRecommendedRooms(request: request),
      pageSize: roomFeedRequestSize(platform),
      siteId: platform,
    );
    final seen = _seen[platform] ??= {for (final room in _accumulated(platform)) room.identityKey};
    final rooms = [..._accumulated(platform)];
    state = {...state, platform: _with(current, loading: true, clearError: true, pageSize: pageSize)};
    // A continuation is running: the bar's next verdict belongs to the
    // fill, whatever it is (the refresh marker stops here).
    _refreshFailures.remove(platform);
    // Each fetched page lands at once: a later failure keeps the rooms and
    // the walk stays on the page that failed, so nothing is stranded.
    void publishProgress() {
      _seen[platform] = seen;
      _fullRooms[platform] = List<LiveRoom>.unmodifiable(rooms);
      final visible = [
        for (final room in rooms)
          if (_playable(room)) room,
      ];
      state = {
        ...state,
        platform: (
          rooms: List.unmodifiable(visible),
          page: math.min(page, roomLastPage(visible.length, pageSize)),
          pageSize: pageSize,
          hidden: rooms.length - visible.length,
          hasMore: walk.hasMore,
          loading: true,
          error: null,
        ),
      };
    }

    final failure = await fillRoomFeed(
      walk: walk,
      rooms: rooms,
      seen: seen,
      target: target,
      onProgress: publishProgress,
    );
    if (!ref.mounted) return;
    // The entry went in before the ask (the loading step above) and no
    // path removes one, so it is there when the answer lands — the
    // progress steps may have republished it, and the failure must land
    // on that newest record.
    if (failure != null) {
      _fullRooms[platform] = List<LiveRoom>.unmodifiable(rooms);
      state = {...state, platform: _with(state[platform]!, loading: false, error: failure)};
      return;
    }
    _seen[platform] = seen;
    _fullRooms[platform] = List<LiveRoom>.unmodifiable(rooms);
    final visible = [
      for (final room in rooms)
        if (_playable(room)) room,
    ];
    final last = roomLastPage(visible.length, pageSize);
    // The screen slices the visible list: a page it cannot fill stays out
    // of the number even when the walk may have more — the progress steps
    // already clamp this way, and the terminal publish must not lift the
    // number back over an empty slice.
    final shown = math.min(page, last);
    state = {
      ...state,
      platform: (
        rooms: List.unmodifiable(visible),
        page: shown,
        pageSize: pageSize,
        hidden: rooms.length - visible.length,
        hasMore: walk.hasMore,
        loading: false,
        error: null,
      ),
    };
  }

  /// The catalogue as fetched, hidden rooms included.
  List<LiveRoom> _accumulated(String platform) => _fullRooms[platform] ?? const [];

  PopularFeedState _with(
    PopularFeedState from, {
    List<LiveRoom>? rooms,
    int? page,
    int? pageSize,
    int? hidden,
    bool? hasMore,
    bool? loading,
    LiveSiteError? error,
    bool clearError = false,
  }) {
    return (
      rooms: rooms ?? from.rooms,
      page: page ?? from.page,
      pageSize: pageSize ?? from.pageSize,
      hidden: hidden ?? from.hidden,
      hasMore: hasMore ?? from.hasMore,
      loading: loading ?? from.loading,
      error: clearError ? null : (error ?? from.error),
    );
  }
}

/// The popular page's per-platform feeds.
final popularCatalogProvider = NotifierProvider<PopularCatalogController, Map<String, PopularFeedState>>(
  PopularCatalogController.new,
);

/// The popular page's shown platform, remembered across visits under
/// `browse.popular.site`; the first platform when never chosen.
final class PopularSiteController extends Notifier<String> {
  /// The key the shown platform lives under.
  static const String key = 'browse.popular.site';

  StreamSubscription<Set<String>>? _subscription;

  /// The read after a restore, settled like the vod shelf's — one read
  /// shortly after a burst of writes instead of one per broadcast.
  Timer? _reload;

  @override
  String build() {
    // A restored backup writes the key straight into the preference store;
    // a controller still holding its pre-restore platform would stamp that
    // back on the next select (the vod shelf's own rule).
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (!keys.contains(key)) return;
        _reload?.cancel();
        _reload = Timer(const Duration(milliseconds: 800), () {
          if (ref.mounted) state = _resolve();
        });
      },
      onError: (Object _) {
        // A watch stream that dies leaves the choice on its last read; the
        // next select rewrites it whole.
      },
    );
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
    });
    return _resolve();
  }

  /// The platform a fresh controller opens on, and the one a restored
  /// backup puts back: the stored choice when the catalogue can still show
  /// it, else the settings' preferred platform, else the first.
  String _resolve() {
    final stored = _readStored();
    final ids = ref.read(popularCatalogProvider.notifier).platformIds();
    if (stored != null && ids.contains(stored)) return stored;
    // No local choice yet: the settings' preferred platform opens first.
    final preferred = ref.read(sitesOrderProvider).preferred;
    if (preferred.isNotEmpty && ids.contains(preferred)) return preferred;
    return ids.isEmpty ? '' : ids.first;
  }

  static String? _readStored() {
    try {
      return StoragePrefs.getString(key);
    } on Object {
      return null;
    }
  }

  /// Moves the shown platform, writing the choice through.
  void select(String id) {
    state = id;
    unawaited(_persist(id));
  }

  /// Writes the choice through; a preference, a closed store loses it.
  static Future<void> _persist(String id) async {
    try {
      await StoragePrefs.setString(key, id);
    } on Object {
      // The page still shows the choice; only the memory of it is lost.
    }
  }
}

/// The popular page's shown platform.
final popularSiteProvider = NotifierProvider<PopularSiteController, String>(PopularSiteController.new);

/// The popular page's inline search word, or null while it browses: the
/// toolbar's field submits into the page itself — the results grid takes
/// the feed's place under a search bar, ESC or the × returns to browsing.
final class PopularInlineSearchController extends Notifier<String?> {
  @override
  String? build() => null;

  /// Searches [word] inline (null or empty returns to browsing).
  void search(String? word) => state = (word == null || word.trim().isEmpty) ? null : word.trim();

  /// Returns to browsing.
  void clear() => state = null;
}

/// The popular page's inline search word.
final popularInlineSearchProvider = NotifierProvider<PopularInlineSearchController, String?>(
  PopularInlineSearchController.new,
);
