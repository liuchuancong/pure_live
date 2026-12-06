import 'dart:async' show StreamSubscription, Timer, unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart' show Either;
import 'package:live_sites/live_sites.dart';
import 'package:live_storage/live_storage.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/shared/areas/areas.dart' show AreaCardLayout;

/// What one platform's areas catalogue holds: the areas and their load.
typedef PlatformAreasState = ({List<LiveArea> areas, bool loading, LiveSiteError? error});

PlatformAreasState _initial() => (areas: const [], loading: false, error: null);

/// The areas page's catalogues: one per platform (the reference's
/// `AreaCatalog`), each loaded when its tab is first shown and kept while
/// the app runs — switching tabs never refetches.
///
/// The page asks; a notifier never loads from inside its own build.
final class AreasCatalogController extends Notifier<Map<String, PlatformAreasState>> {
  @override
  Map<String, PlatformAreasState> build() => const {};

  /// The platforms whose catalogue was already answered once. An empty
  /// catalogue is a legitimate answer (a failed one keeps its error);
  /// without this bit, every switch back to a legitimately empty platform
  /// re-ran the load and flashed a loading turn for nothing.
  final Set<String> _answered = {};

  /// The ids of the platforms that have areas, in registry order.
  List<String> platformIds() {
    final display = ref.read(sitesDisplayProvider.notifier);
    // The viewer's order is the menu's order: a drag in the settings
    // reorders these tabs too.
    final order = ref.read(sitesOrderProvider).order;
    final sites = {for (final site in ref.read(sitesProvider).all) site.manifest.id: site};
    return [
      for (final id in order)
        if (sites[id] case final site? when site.capability<LiveAreaProvider>() != null && display.shown(id)) id,
    ];
  }

  /// The catalogue of [platform], made on first ask.
  PlatformAreasState catalogOf(String platform) => state[platform] ?? _initial();

  /// Loads [platform]'s areas when it has never been answered and is idle.
  /// A site with no areas of its own keeps an honest empty catalogue.
  Future<void> open(String platform) async {
    final catalog = catalogOf(platform);
    if (_answered.contains(platform) || catalog.areas.isNotEmpty || catalog.loading) return;
    await _load(platform);
  }

  /// Loads [platform]'s areas again (a retry from its error state).
  Future<void> refresh(String platform) => _load(platform, useCache: false);

  /// The catalogue's short-lived copy: a platform's areas change rarely, so
  /// the API memory cache answers a tab opened again within the TTL without
  /// another round trip. An explicit refresh bypasses it.
  static const Duration _areasTtl = Duration(minutes: 30);

  Future<void> _load(String platform, {bool useCache = true}) async {
    final current = catalogOf(platform);
    if (current.loading) return;
    state = {...state, platform: (areas: current.areas, loading: true, error: null)};
    final capability = ref.read(sitesProvider).getById(platform)?.capability<LiveAreaProvider>();
    if (capability == null) {
      _answered.add(platform);
      state = {...state, platform: (areas: const [], loading: false, error: null)};
      return;
    }
    final api = ref.read(liveCacheManagerProvider).api;
    if (useCache) {
      final cached = api.get('areas:$platform');
      if (cached is List<LiveArea>) {
        _answered.add(platform);
        state = {...state, platform: (areas: cached, loading: false, error: null)};
        return;
      }
    }
    // A throw here would fly over every caller's Either handling and leave
    // this platform's loading flag lit forever — open, resume and refresh
    // all gate on it (the room walk's same defense): the adapters'
    // contract is "errors come back left", and one that breaks it (an
    // unguarded adapter body) lands here as a verdict like any other.
    final Either<LiveSiteError, List<LiveArea>> answer;
    try {
      answer = await capability.getAreas();
    } on Object catch (error) {
      if (!ref.mounted) return;
      state = {
        ...state,
        platform: (
          areas: current.areas,
          loading: false,
          error: LiveSiteError.unexpected(siteId: platform, message: '$error', cause: error),
        ),
      };
      return;
    }
    if (!ref.mounted) return;
    // The catalogue entries are only ever spread-written (never removed),
    // so the pre-await list `current.areas` is what the loading state shows.
    answer.match((error) => state = {...state, platform: (areas: current.areas, loading: false, error: error)}, (
      areas,
    ) {
      _answered.add(platform);
      api.set('areas:$platform', areas.toList(), ttl: _areasTtl);
      state = {...state, platform: (areas: areas.toList(), loading: false, error: null)};
    });
  }
}

/// The areas page's per-platform catalogues.
final areasCatalogProvider = NotifierProvider<AreasCatalogController, Map<String, PlatformAreasState>>(
  AreasCatalogController.new,
);

/// The areas page's tile form, stored under `areas.layout`: the icon above
/// the name (the catalogue's posters) unless the viewer chose the row.
final class AreaLayoutController extends Notifier<AreaCardLayout> {
  StreamSubscription<Set<String>>? _subscription;

  /// The read after a restore, settled like the vod shelf's — one read
  /// shortly after a burst of writes instead of one per broadcast.
  Timer? _reload;

  @override
  AreaCardLayout build() {
    // A restored backup writes the key straight into the preference store;
    // a controller still holding its pre-restore layout would stamp that
    // back on the next switch (the popular site controller's own rule).
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (!keys.contains(_key)) return;
        _reload?.cancel();
        _reload = Timer(const Duration(milliseconds: 800), () {
          if (ref.mounted) state = _resolve();
        });
      },
      onError: (Object _) {
        // A watch stream that dies leaves the layout on its last read; the
        // next switch rewrites it whole.
      },
    );
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
    });
    return _resolve();
  }

  static const String _key = 'areas.layout';

  /// The layout a fresh controller opens on, and the one a restored backup
  /// puts back.
  AreaCardLayout _resolve() {
    try {
      return StoragePrefs.getString(_key) == AreaCardLayout.row.name ? AreaCardLayout.row : AreaCardLayout.tile;
    } on Object {
      return AreaCardLayout.tile;
    }
  }

  /// Switches the tiles and writes the choice through.
  Future<void> set(AreaCardLayout layout) async {
    state = layout;
    try {
      await StoragePrefs.setString(_key, layout.name);
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The areas page's tile form.
final areaLayoutProvider = NotifierProvider<AreaLayoutController, AreaCardLayout>(AreaLayoutController.new);

/// The areas page's shown platform, remembered under `browse.areas.site`.
final class AreasSiteController extends Notifier<String> {
  StreamSubscription<Set<String>>? _subscription;

  /// The read after a restore, settled like the vod shelf's — one read
  /// shortly after a burst of writes instead of one per broadcast.
  Timer? _reload;

  @override
  String build() {
    // A restored backup writes the key straight into the preference store;
    // a controller still holding its pre-restore platform would stamp that
    // back on the next select (the popular site controller's own rule).
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (!keys.contains(_key)) return;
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

  static const String _key = 'browse.areas.site';

  /// The platform a fresh controller opens on, and the one a restored
  /// backup puts back: the stored choice when the catalogue can still show
  /// it, else the settings' preferred platform, else the first.
  String _resolve() {
    final stored = _readStored();
    final ids = ref.read(areasCatalogProvider.notifier).platformIds();
    if (stored != null && ids.contains(stored)) return stored;
    // No local choice yet: the settings' preferred platform opens first.
    final preferred = ref.read(sitesOrderProvider).preferred;
    if (preferred.isNotEmpty && ids.contains(preferred)) return preferred;
    return ids.isEmpty ? '' : ids.first;
  }

  static String? _readStored() {
    try {
      return StoragePrefs.getString(_key);
    } on Object {
      return null;
    }
  }

  /// The shown platform. No in-repo caller reads it — the page watches the
  /// provider directly — but the setter's declaration read-back keeps the
  /// getter (avoid_setters_without_getters; the sixth cycle's C round
  /// restored the same shape for the settings controllers).
  String get selected => state;

  /// Moves the shown platform, writing the choice through.
  set selected(String id) {
    state = id;
    unawaited(_persist(id));
  }

  /// Writes the choice through; a preference, a closed store loses it.
  static Future<void> _persist(String id) async {
    try {
      await StoragePrefs.setString(_key, id);
    } on Object {
      // The page still shows the choice; only the memory of it is lost.
    }
  }
}

/// The areas page's shown platform.
final areasSiteProvider = NotifierProvider<AreasSiteController, String>(AreasSiteController.new);

/// The areas page's inline search word. The toolbar's word filters the area
/// catalogue the page is showing — this page browses areas, so its search
/// stays on areas instead of being handed to the room search.
final class AreasInlineSearchController extends Notifier<String?> {
  @override
  String? build() => null;

  /// Searches [word] in the shown platform's areas (null or empty returns
  /// to browsing).
  void search(String? word) => state = (word == null || word.trim().isEmpty) ? null : word.trim();

  /// Returns to browsing every area.
  void clear() => state = null;
}

/// The areas page's inline search word.
final areasInlineSearchProvider = NotifierProvider<AreasInlineSearchController, String?>(
  AreasInlineSearchController.new,
);

/// The areas page's two views: the platform catalogue, or the followed
/// areas' own wall.
enum AreasView { platform, followed }

/// The areas view, readable above the page: a phone's top bar offers the more
/// menu, and the menu's view switch has to reach the page.
final class AreasViewController extends Notifier<AreasView> {
  @override
  AreasView build() => AreasView.platform;

  /// The shown view. Kept as the setter's read-back (see the site
  /// controller's note); the page watches the provider directly.
  AreasView get selected => state;

  /// Shows [value].
  set selected(AreasView value) => state = value;
}

/// The areas page's shown view.
final areasViewProvider = NotifierProvider<AreasViewController, AreasView>(AreasViewController.new);
