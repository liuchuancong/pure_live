import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/navigation/shell_navigation.dart' show openModuleLanding, popPageOrOpenModule;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show ModuleRouteChrome;
import 'package:pure_live/modules/music/browse/music_lx_browse_providers.dart' show musicCatalogSourceIdOf;
import 'package:pure_live/modules/music/browse/search/music_search.dart'
    show kMusicSearchAllSourceId, musicSearchHandoffProvider, musicSearchSourceIdProvider;
import 'package:pure_live/modules/music/deeplink/music_songlist_handoff.dart' show musicSonglistHandoffProvider;
import 'package:pure_live/modules/music/playback/hotkeys/music_hotkeys.dart' show musicHotkeyBindings;
import 'package:pure_live/modules/music/playback/open_api/music_open_api.dart' show musicOpenApiProvider;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart' show MusicPlaylistInfo;
import 'package:pure_live/modules/music/sources/registry/music_source.dart'
    show musicSourceListProvider, musicSourceProvider;
import 'package:pure_live/modules/music/sync/server/music_sync_server.dart' show musicSyncServerProvider;
import 'package:pure_live/modules/music/views/music_charts_view.dart';
import 'package:pure_live/modules/music/views/music_discover_view.dart';
import 'package:pure_live/modules/music/views/music_downloads_view.dart';
import 'package:pure_live/modules/music/views/music_library_view.dart';
import 'package:pure_live/modules/music/views/music_local_view.dart';
import 'package:pure_live/modules/music/views/music_mine_view.dart';
import 'package:pure_live/modules/music/views/music_songlists_view.dart';
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart' show MusicNowPlayingBar;
import 'package:pure_live/modules/music/widgets/music_track_menu.dart' show MusicNotWhileEditingActivator;
import 'package:pure_live/shared/shared.dart' show AppModule, NavigationItem, PlActivationFade;

/// The music module's views. Discovery is the landing; search answers a word
/// handed to it; details open on pushed routes rather than swapping `view`.
enum MusicView {
  discover,
  library,
  songlists,
  toplists,
  mine,
  local,
  downloads;

  DsIconData get icon => switch (this) {
    MusicView.discover => DsIcons.sparkles,
    MusicView.library => DsIcons.search,
    MusicView.songlists => DsIcons.listMusic,
    MusicView.toplists => DsIcons.chartColumn,
    MusicView.mine => DsIcons.library,
    MusicView.local => DsIcons.folderOpen,
    MusicView.downloads => DsIcons.download,
  };
}

enum MusicMineShelf {
  favourites,
  recent;

  DsIconData get icon => switch (this) {
    MusicMineShelf.favourites => DsIcons.heart,
    MusicMineShelf.recent => DsIcons.history,
  };
}

/// The music module's entry page.
///
/// - `standalone: false` (in-shell menu page): outputs only the page body —
///   never another `WindowChromeFrame`, `PageSurface` or `MusicNowPlayingBar`
///   (the shell supplies all three). Consumes `musicSearchHandoffProvider`
///   via `take()` on mount and `listenManual` afterwards (subscriptions closed
///   in `dispose`).
/// - `standalone: true` (`/music/search`, `/music/collection` fallback):
///   wraps the page in one `ModuleRouteChrome` with one `DsSearchField` search
///   experience (or the local shelf for `view: local` fallback), runs
///   `initialSearch` automatically and applies `initialSource` only to the
///   session `musicSearchSourceIdProvider` (never disk preferences).
final class MusicPage extends ConsumerStatefulWidget {
  const MusicPage({
    this.view = MusicView.discover,
    this.shelf = MusicMineShelf.favourites,
    this.initialSearch,
    this.initialSource,
    this.standalone = false,
    super.key,
  });

  final MusicView view;
  final MusicMineShelf shelf;
  final String? initialSearch;
  final String? initialSource;
  final bool standalone;

  @override
  ConsumerState<MusicPage> createState() => _MusicPageState();
}

final class _MusicPageState extends ConsumerState<MusicPage> {
  late MusicView _view = _initialView();
  late MusicMineShelf _shelf = widget.shelf;
  int _activation = 0;
  bool _startOnline = false;
  int _searchNonce = 0;
  String? _pendingSearch;

  final TextEditingController _search = TextEditingController();
  ProviderSubscription<String?>? _searchHandoffSub;
  ProviderSubscription<MusicPlaylistInfo?>? _songlistHandoffSub;

  MusicView _initialView() {
    if (widget.standalone) {
      return widget.view == MusicView.local ? MusicView.local : MusicView.library;
    }
    if (widget.initialSearch != null && widget.initialSearch!.trim().isNotEmpty) return MusicView.library;
    return widget.view;
  }

  @override
  void initState() {
    super.initState();
    _pendingSearch = widget.initialSearch?.trim();
    if (_pendingSearch?.isEmpty ?? true) _pendingSearch = null;

    _searchHandoffSub = ref.listenManual<String?>(musicSearchHandoffProvider, (_, _) => _takeSearchHandoff());
    _songlistHandoffSub = ref.listenManual<MusicPlaylistInfo?>(
      musicSonglistHandoffProvider,
      (_, _) => _takeSonglistHandoff(),
    );
    // After initState: apply one-shot `?source=` override to session search
    // state first, then consume any handoff already waiting for us.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final initialSource = widget.initialSource?.trim();
      if (initialSource != null && initialSource.isNotEmpty) {
        final known = initialSource == kMusicSearchAllSourceId ||
            ref.read(musicSourceListProvider).any((s) => s.id == initialSource);
        if (known) ref.read(musicSearchSourceIdProvider.notifier).setSource(initialSource);
      }
      _takeSearchHandoff();
      _takeSonglistHandoff();
    });
  }

  @override
  void didUpdateWidget(MusicPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.standalone) return;
    if (widget.view != oldWidget.view || widget.shelf != oldWidget.shelf) {
      setState(() {
        _view = widget.view;
        _shelf = widget.shelf;
      });
    }
    if (widget.initialSearch != oldWidget.initialSearch &&
        widget.initialSearch != null &&
        widget.initialSearch!.trim().isNotEmpty) {
      setState(() {
        _pendingSearch = widget.initialSearch!.trim();
        _searchNonce++;
        _view = MusicView.library;
      });
    }
  }

  @override
  void dispose() {
    // Close subscriptions without reading `ref`; close controller after.
    _searchHandoffSub?.close();
    _songlistHandoffSub?.close();
    _search.dispose();
    super.dispose();
  }

  void _move(VoidCallback change) {
    setState(() {
      change();
      _activation++;
    });
  }

  void _takeSearchHandoff() {
    if (!mounted) return;
    final word = ref.read(musicSearchHandoffProvider.notifier).take();
    if (word == null || word.trim().isEmpty) return;
    final query = word.trim();
    _move(() {
      _pendingSearch = query;
      _searchNonce++;
      _view = MusicView.library;
    });
  }

  void _takeSonglistHandoff() {
    if (!mounted) return;
    final info = ref.read(musicSonglistHandoffProvider.notifier).take();
    if (info == null || info.id.isEmpty) return;
    final sourceId = ref.read(musicSourceProvider).id;
    unawaited(
      context.push(
        RouteNames.musicPlaylistFor(
          sourceId: sourceId,
          playlistId: info.id,
          title: info.name.isEmpty ? null : info.name,
        ),
      ),
    );
  }

  void _clearPendingSearch() {
    _pendingSearch = null;
  }

  void _navigate(MusicView view, {MusicMineShelf? shelf}) {
    final targetShelf = shelf ?? _shelf;
    final targetItem = switch (view) {
      MusicView.library => NavigationItem.music,
      MusicView.discover => NavigationItem.musicDiscover,
      MusicView.songlists => NavigationItem.musicSonglist,
      MusicView.toplists => NavigationItem.musicToplist,
      MusicView.mine => switch (targetShelf) {
        MusicMineShelf.favourites => NavigationItem.musicFavourite,
        MusicMineShelf.recent => NavigationItem.musicRecent,
      },
      MusicView.local => NavigationItem.musicLocal,
      MusicView.downloads => NavigationItem.musicDownloads,
    };
    _move(() {
      _view = view;
      _shelf = targetShelf;
      if (view == MusicView.songlists) _startOnline = true;
    });
    openModuleLanding(context, ref, module: AppModule.music, item: targetItem);
  }

  void _openOnlinePlaylist(MusicPlaylistInfo info) {
    final sourceId = ref.read(musicSourceProvider).id;
    unawaited(
      context.push(
        RouteNames.musicPlaylistFor(
          sourceId: sourceId,
          playlistId: info.id,
          title: info.name.isEmpty ? null : info.name,
        ),
      ),
    );
  }

  /// A chart card on discover pushes the board detail route directly — no
  /// `_catalogId` that `didUpdateWidget` would wipe on a view change (P0).
  void _openChart(audio.MusicCatalog catalog) {
    final sources = ref.read(musicSourceListProvider);
    final sourceId = musicCatalogSourceIdOf(
      catalog.id,
      sources,
      fallbackSourceId: ref.read(musicSourceProvider).id,
    );
    unawaited(
      context.push(
        RouteNames.musicPlaylistFor(
          sourceId: sourceId,
          playlistId: 'chart:${catalog.id}',
          title: catalog.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Open API and sync server boot with the module's first page, unchanged.
    ref
      ..watch(musicOpenApiProvider)
      ..watch(musicSyncServerProvider);

    if (widget.standalone) {
      final t = context.t;
      final isLocal = _view == MusicView.local;
      final body = isLocal
          ? const MusicLocalView()
          : MusicLibraryView(
              search: _search,
              initialQuery: _pendingSearch,
              queryNonce: _searchNonce,
              onQueryUsed: _clearPendingSearch,
            );
      return ModuleRouteChrome(
        module: AppModule.music,
        navItem: NavigationItem.musicDiscover,
        title: isLocal ? t.music.discoverLocal : t.music.search,
        onBack: () => popPageOrOpenModule(
          context,
          ref,
          fallbackModule: AppModule.music,
          fallbackItem: NavigationItem.musicDiscover,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: body),
            const MusicNowPlayingBar(publishTray: false),
          ],
        ),
      );
    }

    // In-shell: only the page content. AppLayout supplies chrome, surface and
    // the bottom MusicNowPlayingBar.
    final bindings = <ShortcutActivator, VoidCallback>{};
    for (final entry in musicHotkeyBindings(ref).entries) {
      bindings[MusicNotWhileEditingActivator(entry.key)] = entry.value;
    }
    return CallbackShortcuts(
      bindings: bindings,
      child: Padding(
        padding: const EdgeInsets.only(top: DsSpace.s8),
        child: PlActivationFade(activation: _activation, child: _viewWidget()),
      ),
    );
  }

  Widget _viewWidget() => switch (_view) {
    MusicView.discover => MusicDiscoverView(
      onNavigate: _navigate,
      onOpenPlaylist: _openOnlinePlaylist,
      onOpenRecent: () => _navigate(MusicView.mine, shelf: MusicMineShelf.recent),
      onOpenChart: _openChart,
    ),
    MusicView.library => MusicLibraryView(
      search: _search,
      initialQuery: _pendingSearch,
      queryNonce: _searchNonce,
      onQueryUsed: _clearPendingSearch,
    ),
    MusicView.songlists => MusicPlaylistsView(
      startOnline: _startOnline,
      onOpened: () {
        _startOnline = false;
      },
    ),
    MusicView.toplists => const MusicChartsView(),
    MusicView.mine => MusicMineView(shelf: _shelf, onDiscover: () => _navigate(MusicView.discover)),
    MusicView.local => const MusicLocalView(),
    MusicView.downloads => const MusicDownloadsView(),
  };
}
