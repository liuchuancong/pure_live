import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/app.dart' show selectedNavItemProvider;
import 'package:pure_live/app/providers/navigation/navigation/navigation_providers.dart';
import 'package:pure_live/modules/music/browse/search/music_search.dart' show musicSearchHandoffProvider;
import 'package:pure_live/modules/music/deeplink/music_songlist_handoff.dart' show musicSonglistHandoffProvider;
import 'package:pure_live/modules/music/playback/hotkeys/music_hotkeys.dart' show musicHotkeyBindings;
import 'package:pure_live/modules/music/playback/open_api/music_open_api.dart' show musicOpenApiProvider;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart' show MusicPlaylistInfo;
import 'package:pure_live/modules/music/sync/server/music_sync_server.dart' show musicSyncServerProvider;
import 'package:pure_live/modules/music/views/music_charts_view.dart';
import 'package:pure_live/modules/music/views/music_discover_view.dart';
import 'package:pure_live/modules/music/views/music_downloads_view.dart';
import 'package:pure_live/modules/music/views/music_library_view.dart';
import 'package:pure_live/modules/music/views/music_local_view.dart';
import 'package:pure_live/modules/music/views/music_mine_view.dart';
import 'package:pure_live/modules/music/views/music_songlists_view.dart';
import 'package:pure_live/shared/shared.dart' show NavigationItem, PlActivationFade;

/// The music module's views. The reference's rail — 歌单 / 排行榜 / 我的
/// 列表 — is what the module's menu lists, and the app's own surfaces sit
/// beside them: the device's files and the download centre. The search is
/// not a rail entry: the head's field opens it. The online plaza is the
/// 歌单 page's 在线 tab, not a rail entry of its own.
enum MusicView {
  /// The landing page: the day's shelves — the mix, the radio, the new
  /// songs, the charts and the playlists the source offers.
  discover,

  /// The library: a search, its history, its songs, and the player that
  /// answers them.
  library,

  /// The viewer's playlists, the reference's 歌单.
  songlists,

  /// Charts: the source's own leaderboards, the reference's 排行榜.
  toplists,

  /// The viewer's own shelves — the loved songs and the recently played,
  /// each on the page [MusicPage] opens it on.
  mine,

  /// The device's own music files, the reference's 本地音乐.
  local,

  /// The download queue and its tasks, the reference's 下载管理.
  downloads;

  /// The view's icon, on its empty state.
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

/// Which of the viewer's own shelves the mine view opens: the loved songs
/// or the recent plays — the reference's two rail rows, each its own page.
enum MusicMineShelf {
  /// The songs the viewer has loved, the reference's 我喜欢.
  favourites,

  /// What the viewer played last, the reference's 最近播放.
  recent;

  /// The shelf's icon, on its empty state.
  DsIconData get icon => switch (this) {
    MusicMineShelf.favourites => DsIcons.heart,
    MusicMineShelf.recent => DsIcons.history,
  };
}

/// The music module's entry: a real player over the module's source.
///
/// The discovery shelves are the landing — the day's mix, the radio, the new
/// songs, the charts and the playlists — the library searches and plays,
/// 歌单 keeps the viewer's own lists and browses the plaza's online ones,
/// the mine pages keep the songs this module loved and played, 本地音乐
/// plays the device's files, and 下载 keeps the queue.
final class MusicPage extends ConsumerStatefulWidget {
  /// The music module's entry page, opening on [view]. The landing is the
  /// discovery page, where there is something to play the moment the module
  /// opens; the search answers a word handed to it.
  const MusicPage({
    this.view = MusicView.discover,
    this.shelf = MusicMineShelf.favourites,
    this.initialSearch,
    super.key,
  });

  /// The view the page opens on; the module's menu names it.
  final MusicView view;

  /// Which shelf the mine view opens on; the menu's two rows name each.
  final MusicMineShelf shelf;

  /// The query the route's `?q=` carried; it opens the library already
  /// searching, the toolbar's handoff without the toolbar.
  final String? initialSearch;

  @override
  ConsumerState<MusicPage> createState() => _MusicPageState();
}

final class _MusicPageState extends ConsumerState<MusicPage> {
  /// The view the page is showing.
  late MusicView _view = widget.view;

  /// The shelf the mine view is showing.
  late MusicMineShelf _shelf = widget.shelf;

  /// Bumped on every move between the module's pages: the page's own
  /// arrival fade replays on it, the way the content area answers a shell
  /// branch change.
  int _activation = 0;

  /// The online playlist the library's songlist search or the discovery page's
  /// shelf asked to open, handed to the songlists view when it next mounts.
  MusicPlaylistInfo? _openSonglist;

  /// Whether the next songlists mount should land on the online tab, which the
  /// discovery page's 更多 asks for. Cleared as the view takes it.
  bool _startOnline = false;

  /// The library's search field, kept across view switches so a query is not
  /// lost by looking at the charts.
  final TextEditingController _search = TextEditingController();

  /// The word the toolbar's search handed over, kept for the library when it
  /// next mounts; the library clears it as it takes it.
  String? _pendingSearch;

  /// The board the charts view has open; null or empty shows the wall of
  /// boards, the charts page's own landing.
  String? _catalogId;

  NavigationItem get _navigationItem => switch (_view) {
    MusicView.library => NavigationItem.music,
    MusicView.discover => NavigationItem.musicDiscover,
    MusicView.songlists => NavigationItem.musicSonglist,
    MusicView.toplists => NavigationItem.musicToplist,
    MusicView.mine => switch (_shelf) {
      MusicMineShelf.favourites => NavigationItem.musicFavourite,
      MusicMineShelf.recent => NavigationItem.musicRecent,
    },
    MusicView.local => NavigationItem.musicLocal,
    MusicView.downloads => NavigationItem.musicDownloads,
  };

  void _syncNavigation() {
    ref.read(selectedNavItemProvider.notifier).select(_navigationItem);
  }

  @override
  void initState() {
    super.initState();
    // The toolbar's word runs through the library's search: the page hands
    // it over and moves to the library itself, the module's search surface.
    // The listener catches a word handed while the page is showing; the
    // post-frame take catches one handed as the page arrives.
    ref.listenManual(musicSearchHandoffProvider, (_, _) => _takeHandoff());
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeHandoff());
    // The deep link's word outranks the toolbar's: a word handed in before
    // arrival is taken off the one-shot store now, so the post-frame take
    // below finds nothing and cannot overwrite this one.
    if (widget.initialSearch case final word? when word.isNotEmpty) {
      ref.read(musicSearchHandoffProvider.notifier).take();
      _pendingSearch = word;
      _view = MusicView.library;
    }
    // A songlist link walks the same road: the handoff lands the plaza on
    // the link's list, taken once like the word.
    ref.listenManual(musicSonglistHandoffProvider, (_, _) => _takeSonglistHandoff());
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeSonglistHandoff());
  }

  /// Moves the handed word into the library (the discovery page's hot chip
  /// walks the same road): the view switch lands on the search, which takes
  /// the word as its initial query.
  void _takeHandoff() {
    if (!mounted) return;
    final word = ref.read(musicSearchHandoffProvider.notifier).take();
    if (word == null || word.isEmpty) return;
    _move(() {
      _pendingSearch = word;
      _view = MusicView.library;
    });
    _syncNavigation();
  }

  /// Moves a songlist link's playlist into the songlists view: the plaza
  /// mounts already open on the link's list, the detail fetch bringing the
  /// real name and tracks.
  void _takeSonglistHandoff() {
    if (!mounted) return;
    final info = ref.read(musicSonglistHandoffProvider.notifier).take();
    if (info == null) return;
    _move(() {
      _view = MusicView.songlists;
      _openSonglist = info;
      _startOnline = true;
    });
    _syncNavigation();
  }

  @override
  void didUpdateWidget(MusicPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The shell keeps this state while the menu moves between the module's
    // entries, so a new entry has to move the page to its view. The charts
    // entry lands on the wall of boards, not on whichever board was opened
    // last.
    if (widget.view != oldWidget.view || widget.shelf != oldWidget.shelf) {
      _move(() {
        _view = widget.view;
        _shelf = widget.shelf;
        if (widget.view == MusicView.toplists) _catalogId = '';
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Applies [change] under one rebuild and counts it as an arrival: the
  /// page fades in on the view it lands on.
  void _move(VoidCallback change) {
    setState(() {
      change();
      _activation++;
    });
  }

  /// Moves to [view]; a move to the mine pages names the [shelf] it opens
  /// on, a move to the songlists opens on the plaza, and a move to the
  /// charts opens on the wall of boards.
  void _navigate(MusicView view, {MusicMineShelf? shelf}) {
    _move(() {
      _view = view;
      if (shelf != null) _shelf = shelf;
      if (view == MusicView.songlists) _startOnline = true;
      if (view == MusicView.toplists) _catalogId = '';
    });
    _syncNavigation();
  }

  /// Opens one board's own page under the charts — the landing page's chart
  /// card's door.
  void _openBoard(String id) {
    _move(() {
      _view = MusicView.toplists;
      _catalogId = id;
    });
    _syncNavigation();
  }

  @override
  Widget build(BuildContext context) {
    // The open API and the sync server boot with the module: the keepAlive
    // providers start their endpoints when the gates are on and keep them
    // answering for the session.
    ref
      ..watch(musicOpenApiProvider)
      ..watch(musicSyncServerProvider);
    // The module's mark and name belong to the shell's head (its breadcrumb);
    // every view starts on its own tool line, the live module's shape.
    return CallbackShortcuts(
      bindings: musicHotkeyBindings(ref),
      child: Focus(
        autofocus: true,
        // The head line names the view; the view's own row keeps the live
        // module's top measure under it.
        child: Padding(
          padding: const EdgeInsets.only(top: DsSpace.s12),
          child: PlActivationFade(
            activation: _activation,
            child: KeyedSubtree(key: ValueKey((_view, _shelf)), child: _viewWidget()),
          ),
        ),
      ),
    );
  }

  /// The view on show. The songlists and charts views keep their own state
  /// in their widgets' keys' place across the page's rebuilds.
  Widget _viewWidget() => switch (_view) {
    MusicView.discover => MusicDiscoverView(
      onNavigate: _navigate,
      onOpenPlaylist: (info) {
        _move(() {
          _view = MusicView.songlists;
          _openSonglist = info;
          _startOnline = true;
        });
        _syncNavigation();
      },
      onOpenRecent: () => _navigate(MusicView.mine, shelf: MusicMineShelf.recent),
      onOpenChart: (catalog) => _openBoard(catalog.id),
    ),
    MusicView.library => MusicLibraryView(
      search: _search,
      initialQuery: _pendingSearch,
      onQueryUsed: () => _pendingSearch = null,
      onOpenSonglist: (info) {
        _move(() {
          _view = MusicView.songlists;
          _openSonglist = info;
          _startOnline = false;
        });
        _syncNavigation();
      },
    ),
    MusicView.songlists => MusicPlaylistsView(
      initialOnlineOpen: _openSonglist,
      startOnline: _startOnline,
      onOpened: () {
        _openSonglist = null;
        _startOnline = false;
      },
    ),
    MusicView.toplists => MusicChartsView(catalogId: _catalogId, onCatalog: (id) => setState(() => _catalogId = id)),
    MusicView.mine => MusicMineView(shelf: _shelf, onDiscover: () => _navigate(MusicView.discover)),
    MusicView.local => const MusicLocalView(),
    MusicView.downloads => const MusicDownloadsView(),
  };
}
