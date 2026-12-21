import 'dart:async' show Timer, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/music/browse/search/music_search.dart';
import 'package:pure_live/modules/music/browse/search/music_search_settings.dart' show musicSearchSettingsProvider;
import 'package:pure_live/modules/music/library/downloads/music_downloads.dart' show musicDownloadsProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/library/online_playlists/music_online_playlists.dart'
    show musicSonglistSearchProvider;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show MusicSourceNameType, musicPlaybackSettingsProvider, musicSourceDisplayName;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart'
    show MusicAlbumSearch, musicCapabilityOf;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart'
    show MusicPlaylistInfo, MusicPlaylistPage, SonglistSearch;
import 'package:pure_live/modules/music/sources/registry/music_source.dart'
    show musicSourceListProvider, musicSourceProvider;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicPlaylistCard, MusicPlaylistGrid;
import 'package:pure_live/modules/music/views/music_search_type_results.dart'
    show MusicSearchAlbumResults, MusicSearchArtistResults;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show MusicToolAction;
import 'package:pure_live/modules/music/widgets/music_selection.dart';
import 'package:pure_live/modules/music/widgets/music_table_band.dart' show MusicTableBand;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/music/music_section.dart' show MusicSectionHead;
import 'package:pure_live/shared/shared.dart' show SkeletonRows, showAppConfirm;

/// The library: a search, its history and the songs it answers, each row
/// playing the answer from that song on. Another view can hand it a word to
/// search — 推荐's hot chip — which it runs as it mounts.
final class MusicLibraryView extends ConsumerStatefulWidget {
  const MusicLibraryView({
    required this.search,
    required this.onOpenSonglist,
    this.initialQuery,
    this.onQueryUsed,
    super.key,
  });

  final TextEditingController search;

  /// Opens a 歌单-search hit in the songlists view.
  final ValueChanged<MusicPlaylistInfo> onOpenSonglist;

  /// The word another view (推荐's hot chip) or the toolbar asked this one
  /// to search; taken once, when the view mounts or the word changes.
  final String? initialQuery;

  /// Called as [initialQuery] is taken, so a later visit does not re-run it.
  final VoidCallback? onQueryUsed;

  @override
  ConsumerState<MusicLibraryView> createState() => MusicLibraryViewState();
}

/// The head tab strip's answers, the strings the tabs carry: the songs ask,
/// the 专辑 and 艺人 asks, and the 歌单 ask. The 专辑 tab is present only
/// while the current source can answer it — a platform without a real
/// album-search endpoint hides the tab instead of showing a wall it cannot
/// fill.
const String _kSongsTab = 'songs';
const String _kAlbumsTab = 'albums';
const String _kArtistsTab = 'artists';
const String _kSonglistsTab = 'songlists';

/// The tab a kind answers with.
String _tabOf(MusicSearchKind kind) => switch (kind) {
  MusicSearchKind.songs => _kSongsTab,
  MusicSearchKind.albums => _kAlbumsTab,
  MusicSearchKind.artists => _kArtistsTab,
};

/// The kind a tab (other than the view-local 歌单 one) answers with.
MusicSearchKind _kindOfTab(String tab) => switch (tab) {
  _kAlbumsTab => MusicSearchKind.albums,
  _kArtistsTab => MusicSearchKind.artists,
  _ => MusicSearchKind.songs,
};

/// The answer's display order: the platform's own ranking first — the order
/// the rows arrived in — then the client-side sorts the other lists run.
/// The sort is the view's, never a re-ask: it orders what is in hand, and a
/// later page joins the ordering when it lands.
enum _SearchSort { relevance, title, artist, duration }

/// The search home's hot words: a numbered board this many words long, read
/// across two columns — the reference's 热门搜索.
const int _kHotWords = 10;

/// The places on that board that wear the accent: the three hottest.
const int _kHotRanked = 3;

/// The search home's two parts — the board and the recent words — stand side
/// by side from this content width, stacked under it, a section's gap apart.
const double _kHomeColumnsWidth = 640;
const double _kHomeColumnsGap = 32;

/// How far from the list's end the next page is asked for: rows enough to
/// fill a screen stay in hand while the ask is out, so the walk never shows
/// its bottom.
const double _kLoadMoreLead = 600;

/// The source menu's label at its longest: a platform's name that runs past
/// it is cut with an ellipsis, the way the tabs' own names are.
const double _kSourceLabelWidth = 120;

final class MusicLibraryViewState extends ConsumerState<MusicLibraryView> {
  /// The word typed since the last debounce tick, the field's focus, and
  /// the ask in flight — the search suggestion overlay lives on all three:
  /// it shows while the field holds the focus and a word that is not the
  /// committed query yet, the reference's tip list.
  String _typed = '';

  /// Whether the search answers playlists (歌单) instead of songs, the
  /// reference's search-type switch.
  bool _songlist = false;

  /// How many songlist-search pages the viewer has asked for. It lives up
  /// here, not in the results widget, because the head's tab strip swaps
  /// the results subtree in and out — a walk to page 3 that survives the
  /// flip to songs and back, the plaza's held-hand rule.
  int _songlistPage = 1;

  /// The answer's display order and its picking state. Both are the view's
  /// own, over whatever rows are in hand: a new ask, a source switch or a
  /// different sort all redraw the list, so each of them drops the picks —
  /// a position the old order held is not a row any more.
  _SearchSort _sort = _SearchSort.relevance;
  final MusicRowSelection _selection = MusicRowSelection();

  FocusNode? _focus;
  Timer? _suggestDebounce;

  /// The answer in display order: the platform's ranking, or the sorted
  /// view the sort menu picked. Selection positions and the row numbers
  /// read this one list.
  List<audio.MusicTrack> _ordered(List<audio.MusicTrack> songs) => switch (_sort) {
    _SearchSort.relevance => songs,
    _SearchSort.title => [...songs]..sort(_byTitle),
    _SearchSort.artist =>
      [...songs]..sort((a, b) {
        final byArtist = a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
        return byArtist != 0 ? byArtist : _byTitle(a, b);
      }),
    _SearchSort.duration =>
      [...songs]..sort((a, b) {
        final left = a.duration;
        final right = b.duration;
        if (left == null && right == null) return _byTitle(a, b);
        if (left == null) return 1;
        if (right == null) return -1;
        return left.compareTo(right);
      }),
  };

  static int _byTitle(audio.MusicTrack a, audio.MusicTrack b) => a.title.toLowerCase().compareTo(b.title.toLowerCase());

  /// The sort menu's words, per answer — the default names what the
  /// platform ranked, the rest speak the playlist sort's own labels.
  String _sortLabel(_SearchSort sort, Translations t) => switch (sort) {
    _SearchSort.relevance => t.music.sortRelevance,
    _SearchSort.title => t.music.sortByTitle,
    _SearchSort.artist => t.music.sortByArtist,
    _SearchSort.duration => t.music.sortByDuration,
  };

  @override
  void initState() {
    super.initState();
    _focus = FocusNode()..addListener(_onFocusChanged);
    _seedQuery();
    // Re-entering the view shows the last search's results; the field then
    // names the words they answer to, instead of sitting empty under them.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.search.text.isNotEmpty) return;
      final query = ref.read(musicSearchProvider).query;
      if (query.isEmpty) return;
      widget.search.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    });
  }

  /// Searches the word another view handed this one — 推荐's hot chip — once
  /// the frame is up, so the ask does not move the provider mid-build.
  void _seedQuery() {
    final word = widget.initialQuery?.trim();
    if (word == null || word.isEmpty) return;
    widget.onQueryUsed?.call();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _runSearch(word, ref.read(musicSearchProvider.notifier));
    });
  }

  @override
  void didUpdateWidget(MusicLibraryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The page is kept while the module's menu moves, so a word handed
    // while this view is already showing arrives as a new query here.
    if (widget.initialQuery != oldWidget.initialQuery) _seedQuery();
  }

  @override
  void dispose() {
    _suggestDebounce?.cancel();
    _focus
      ?..removeListener(_onFocusChanged)
      ..dispose();
    super.dispose();
  }

  /// Asks before the whole wall goes: a full clear cannot be undone.
  Future<void> _clearHistory(BuildContext context) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.common.clearSearchHistoryTitle,
      description: t.common.clearSearchHistoryBody,
      confirmLabel: t.music.searchHistoryClear,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    unawaited(ref.read(musicSearchHistoryProvider.notifier).clear());
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  /// The typed word follows the keystrokes on a short debounce, so the
  /// suggestion ask trails the typing instead of riding every key.
  void _onTyped(String value) {
    _suggestDebounce?.cancel();
    if (value.trim().isEmpty) {
      if (_typed.isNotEmpty) setState(() => _typed = '');
      // An emptied field goes back to the search home: `search` treats a
      // blank word as the reset, and the committed answer under the field
      // would otherwise outlive the query it belongs to.
      if (ref.read(musicSearchProvider).query.isNotEmpty) {
        unawaited(ref.read(musicSearchProvider.notifier).search(''));
      }
      return;
    }
    _suggestDebounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _typed = value);
    });
  }

  /// Commits [word] as the search: the field reads it, the query moves, and
  /// the overlay goes away because the word is the query now.
  void _runSearch(String word, MusicSearchController controller) {
    widget.search
      ..text = word
      ..selection = TextSelection.collapsed(offset: word.length);
    // A new word restarts the songlist walk too — the old word's pages must
    // not ride in behind it.
    if (_songlistPage != 1) setState(() => _songlistPage = 1);
    setState(() => _typed = word);
    // The answer is about to be someone else's rows.
    setState(_selection.reset);
    unawaited(controller.search(word));
  }

  /// Whether the source [id] answers 专辑 searches — the merged 'all'
  /// answers while any platform carries the endpoint. The 专辑 tab lives
  /// and dies by this: a tab the source cannot fill hides itself, and a
  /// source switch that lands on a source without the endpoint walks the
  /// answer back to the songs' ask.
  bool _albumsAvailableFor(String id) {
    final sources = ref.read(musicSourceListProvider);
    return id == kMusicSearchAllSourceId
        ? sources.any((source) => musicCapabilityOf<MusicAlbumSearch>(source) != null)
        : sources.any((source) => source.id == id && musicCapabilityOf<MusicAlbumSearch>(source) != null);
  }

  @override
  Widget build(BuildContext context) {
    final search = widget.search;
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    // The page's gutter, the same measure the live module's pages keep.
    final inset = PageLayoutScope.insetOf(context);
    final state = ref.watch(musicSearchProvider);
    final controller = ref.read(musicSearchProvider.notifier);
    // The home shows only the history the viewer asked the page to keep — a
    // lowered cap clips what an older, wider limit had stored.
    final searchPrefs = ref.watch(musicSearchSettingsProvider);
    final history = searchPrefs.historyLimit <= 0
        ? const <String>[]
        : ref.watch(musicSearchHistoryProvider).take(searchPrefs.historyLimit).toList();
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    final playerController = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favouriteController = ref.read(musicFavouritesProvider.notifier);
    final settings = ref.watch(musicPlaybackSettingsProvider);
    final showSource = settings.showSource;
    final hot = settings.showHotSearches
        ? ref.watch(musicHotSearchesProvider).value ?? const <String>[]
        : const <String>[];
    final sourceId = ref.watch(musicSearchSourceIdProvider);
    final sourceNames = {
      for (final source in ref.watch(musicSourceListProvider))
        source.id: musicSourceDisplayName(t, settings.sourceNameType, source.id, source.name),
    };
    // The answer in display order — every reader below (rows, batch verbs)
    // sees the one list, whichever sort it wears.
    final ordered = _ordered(state.songs);
    void play(int index) => unawaited(playerController.playAll(ordered, index: index));
    void runHistory(String query) => _runSearch(query, controller);
    // The download the selection's verb runs — one queue, one toast, the
    // playlist detail's batch shape.
    Future<void> downloadSelected(List<audio.MusicTrack> picked) async {
      final queued = await ref.read(musicDownloadsProvider.notifier).downloadAll(picked, listName: state.query);
      if (!context.mounted) return;
      showDsToast(
        context: context,
        title: t.music.downloadAllQueued(count: queued),
        status: queued > 0 ? DsStatus.success : DsStatus.warning,
      );
    }

    // The load-more failure said at the list's end, with a retry for the one
    // page that failed — what the search already answered stays on the list.
    Widget loadMoreError() => Column(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s8,
      children: [
        Text(
          state.error!,
          textAlign: TextAlign.center,
          style: theme.typography.caption.copyWith(color: colors.textMuted),
        ),
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          onPressed: () => unawaited(controller.retryPage()),
          child: Text(t.common.retry),
        ),
      ],
    );
    // The tip list lives while the field holds the focus and a word that is
    // not the committed query yet — the reference's typing overlay.
    final word = _typed.trim();
    final showTips = (_focus?.hasFocus ?? false) && word.isNotEmpty && word != state.query;

    Widget songAt(int index) {
      final song = ordered[index];
      final subtitle = [
        song.artist,
        if (showSource) sourceNames[song.sourceId] ?? '',
      ].where((part) => part.isNotEmpty).join(' · ');
      return MusicSongRow(
        track: song,
        number: index + 1,
        playing: playingKey == musicTrackKey(song),
        favourite: favourites.contains(song),
        subtitle: subtitle.isEmpty ? null : subtitle,
        selecting: _selection.selecting,
        selected: _selection.selecting && _selection.isPicked(index),
        onSelected: () => setState(() {
          if (_selection.rangeMode) {
            _selection.rangeAt(ordered.length, index);
          } else {
            _selection.toggleAt(index);
          }
        }),
        onPlay: () => play(index),
        onFavourite: () => unawaited(favouriteController.toggle(song)),
        onPlayNext: () => unawaited(playerController.playNext(song)),
        onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
        onDownload: () => unawaited(downloadTrackWithToast(context, ref, song)),
        onToggleSource: () => unawaited(showToggleSourceDialog(context, ref, song)),
      );
    }

    // The answer's own band, the shape every song list in the module wears:
    // how many songs are in hand at its start, the whole answer's verbs at
    // its end — play, shuffle, the display order's menu, the picking mode —
    // over the column titles, and the picking mode's batch verbs standing
    // over the titles while it is open.
    Widget resultsBand() {
      final songs = ordered;
      final picked = _selection.pickedOf(songs);
      return MusicTableBand(
        above: [
          if (_selection.selecting)
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(inset, DsSpace.s4, inset, DsSpace.s8),
              child: MusicSelectionBar(
                rangeMode: _selection.rangeMode,
                pickedCount: picked.length,
                totalCount: songs.length,
                onRangeModeChanged: (value) => setState(() => _selection.rangeMode = value),
                onToggleAll: () => setState(() => _selection.toggleAll(songs.length)),
                verbs: [
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.play, size: 16),
                    onPressed: picked.isEmpty
                        ? null
                        : () async {
                            await playerController.playAll(picked);
                            if (mounted) setState(_selection.reset);
                          },
                    child: Text(t.music.playAll),
                  ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.listPlus, size: 16),
                    onPressed: picked.isEmpty ? null : () => unawaited(playerController.playNextMany(picked)),
                    child: Text(t.music.playNext),
                  ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.listMusic, size: 16),
                    onPressed: picked.isEmpty
                        ? null
                        : () => unawaited(showAddTracksToPlaylistDialog(context, ref, picked)),
                    child: Text(t.music.addToPlaylist),
                  ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.download, size: 16),
                    onPressed: picked.isEmpty ? null : () => unawaited(downloadSelected(picked)),
                    child: Text(t.music.selectionDownload),
                  ),
                ],
              ),
            ),
        ],
        leading: Text(
          t.music.songsCount(count: songs.length),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.caption.copyWith(color: colors.textMuted),
        ),
        tools: [
          MusicToolAction(
            label: t.music.playAll,
            icon: DsIcons.play,
            available: true,
            onPressed: () => unawaited(playerController.playAll(songs)),
          ),
          // A one-song answer has nothing to shuffle; the verb would be a
          // button that does not do anything.
          if (songs.length > 1)
            MusicToolAction(
              label: t.music.modeRandom,
              icon: DsIcons.shuffle,
              available: true,
              onPressed: () => unawaited(playerController.playAll([...songs]..shuffle(math.Random()))),
            ),
          DsMenuAnchor(
            semanticLabel: t.music.playlistSort,
            align: DsAlign.end,
            items: [
              for (final candidate in _SearchSort.values)
                DsMenuItem(
                  label: Text(_sortLabel(candidate, t)),
                  trailing: candidate == _sort ? const DsIcon(DsIcons.check, size: 14) : null,
                  onPressed: () => setState(() {
                    _sort = candidate;
                    // A new order is not the list the picks were made on.
                    _selection.reset();
                  }),
                ),
            ],
            builder: (context, menu, _) => MusicToolAction(
              label: _sortLabel(_sort, t),
              icon: DsIcons.arrowUpDown,
              available: true,
              onPressed: menu.toggle,
            ),
          ),
          MusicToolAction(
            label: _selection.selecting ? t.music.selectionCancel : t.music.selectionStart,
            icon: _selection.selecting ? DsIcons.x : DsIcons.listChecks,
            available: true,
            onPressed: () => setState(() => _selection.setSelecting(selecting: !_selection.selecting)),
          ),
        ],
      );
    }

    final Widget body;
    if (state.query.isEmpty) {
      // The search home under the field: the hot words as a numbered board,
      // the recent queries as chips — the type switch and the source menu
      // are the results page's, not this one's.
      final board = hot.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s12,
              children: [
                MusicSectionHead(title: t.music.searchHot),
                _HotBoard(words: hot.take(_kHotWords).toList(growable: false), onPick: runHistory),
              ],
            );
      final recentWords = history.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s12,
              children: [
                MusicSectionHead(
                  title: t.music.searchHistory,
                  trailing: [
                    DsLink(label: t.music.searchHistoryClear, onPressed: () => unawaited(_clearHistory(context))),
                  ],
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s4),
                  child: Wrap(
                    spacing: DsSpace.s8,
                    runSpacing: DsSpace.s8,
                    children: [
                      for (final query in history)
                        // A tap asks again; the chip's own menu (right-click,
                        // long press) carries the forget verb.
                        DsContextMenuRegion(
                          semanticLabel: query,
                          items: [
                            DsMenuItem(
                              leading: const DsIcon(DsIcons.x),
                              label: Text(t.music.searchHistoryRemove),
                              onPressed: () => unawaited(ref.read(musicSearchHistoryProvider.notifier).remove(query)),
                            ),
                          ],
                          child: DsChip(
                            label: Text(query),
                            selected: false,
                            onChanged: (on) {
                              if (on) runHistory(query);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
      body = board == null && recentWords == null
          ? Center(
              child: DsEmptyState(
                icon: DsIcon(MusicView.library.icon),
                title: Text(t.music.searchIdleTitle),
                description: Text(t.music.searchIdleDescription),
              ),
            )
          : ListView(
              // Same tab-body scroll contract as the keyed results walls
              // beside it — a scrolled home keeps its depth across the
              // module's tab flips instead of snapping to top.
              key: const PageStorageKey('music-library-idle'),
              padding: EdgeInsets.fromLTRB(
                inset,
                DsSpace.s8,
                inset,
                DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final sideBySide =
                        board != null && recentWords != null && constraints.maxWidth >= _kHomeColumnsWidth;
                    if (!sideBySide) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: _kHomeColumnsGap,
                        children: [?board, ?recentWords],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: _kHomeColumnsGap,
                      children: [
                        Expanded(flex: 3, child: board),
                        Expanded(flex: 2, child: recentWords),
                      ],
                    );
                  },
                ),
              ],
            );
    } else if (state.kind == MusicSearchKind.albums) {
      body = MusicSearchAlbumResults(
        key: PageStorageKey('music-search-albums-${state.query}-$sourceId'),
        state: state,
        onLoadMore: controller.loadMore,
        onRetry: controller.retryPage,
      );
    } else if (state.kind == MusicSearchKind.artists) {
      body = MusicSearchArtistResults(
        key: PageStorageKey('music-search-artists-${state.query}-$sourceId'),
        state: state,
        onLoadMore: controller.loadMore,
        onRetry: controller.retryPage,
      );
    } else if (state.songs.isEmpty && state.loading) {
      body = const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonRows());
    } else if (state.songs.isEmpty && state.error != null) {
      body = Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.cloudOff),
          title: Text(t.music.searchFailed),
          description: Text(state.error!),
          actions: [DsButton(onPressed: () => unawaited(controller.retry()), child: Text(t.common.retry))],
        ),
      );
    } else if (state.songs.isEmpty) {
      body = Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.searchX),
          title: Text(t.music.noResultsTitle),
          description: Text(t.music.noResultsDescription),
        ),
      );
    } else {
      // One walk at every width, the reference's: the answers in hand append
      // as the viewer nears the end, and the list's last row is the next
      // page — its skeleton while it loads, its failure with a retry, or the
      // way to ask for it. No page numbers: a search answer is read down,
      // not walked by page.
      final footer = state.hasMore || state.error != null;
      body = NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.depth != 0) return false;
          if (notification.metrics.pixels < notification.metrics.maxScrollExtent - _kLoadMoreLead) return false;
          unawaited(controller.loadMore());
          return false;
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            resultsBand(),
            Expanded(
              child: ListView.builder(
                // The source rides the key: the menu re-asks the same word
                // under a different platform's answer set without changing
                // it, and a new answer set must not inherit the old walk's
                // offset (the songlist search's own slot rule).
                key: PageStorageKey('music-search-${state.query}-$sourceId'),
                // The table keeps a bottom the glass bar can clear — the
                // module's fixed tab pages set the form.
                padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
                itemCount: ordered.length + (footer ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index < ordered.length) return songAt(index);
                  // No horizontal inset here: the list's own gutter above
                  // already pays it, and a second one strands the row
                  // twice-indented from the rows it follows.
                  if (state.loading) return const SkeletonRows(rows: 3, trailing: false);
                  if (state.error != null) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(0, DsSpace.s12, 0, DsSpace.s8),
                      child: loadMoreError(),
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: DsSpace.s8),
                    child: Center(
                      child: DsButton(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        onPressed: () => unawaited(controller.loadMore()),
                        child: Text(t.music.loadMore),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    // The source the answers come from, as one menu at the tabs' end — the
    // reference's 音源 switch: every platform plus the 'all' choice that
    // searches them at once. It steers the songs, not the songlists.
    final allSourceLabel = settings.sourceNameType == MusicSourceNameType.alias
        ? t.music.sourceAliasAll
        : t.music.searchSourceAll;
    final sourceLabel = sourceId == kMusicSearchAllSourceId ? allSourceLabel : sourceNames[sourceId] ?? sourceId;
    const pickedMark = DsIcon(DsIcons.check, size: 14);
    void chooseSource(String id) {
      // A different platform's answer is not the list the picks were made on.
      setState(_selection.reset);
      ref.read(musicSearchSourceIdProvider.notifier).setSource(id);
      // The 专辑 tab only exists while the source can answer it: landing on
      // a source without the endpoint walks the answer back to the songs'
      // ask — setKind re-asks on its own.
      if (state.kind == MusicSearchKind.albums && !_albumsAvailableFor(id)) {
        controller.setKind(MusicSearchKind.songs);
        return;
      }
      if (state.query.isNotEmpty) unawaited(controller.search(state.query));
    }

    Widget sourceMenu() => DsMenuAnchor(
      semanticLabel: t.music.searchSourceMenu,
      align: DsAlign.end,
      items: [
        DsMenuItem(
          label: Text(allSourceLabel),
          trailing: sourceId == kMusicSearchAllSourceId ? pickedMark : null,
          onPressed: () => chooseSource(kMusicSearchAllSourceId),
        ),
        for (final entry in sourceNames.entries)
          DsMenuItem(
            label: Text(entry.value),
            trailing: entry.key == sourceId ? pickedMark : null,
            onPressed: () => chooseSource(entry.key),
          ),
      ],
      builder: (context, menu, _) => DsTooltip(
        excludeFromSemantics: true,
        message: t.music.searchSourceMenu,
        child: DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          semanticLabel: t.music.searchSourceMenu,
          onPressed: menu.toggle,
          trailing: const DsIcon(DsIcons.chevronDown, size: 14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _kSourceLabelWidth),
            child: Text(sourceLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
      ),
    );

    // Each tab names its answer's count once one is in hand — a kind the
    // word has not been asked for yet says its name alone.
    Widget tabLabel(String label, int count) => count > 0
        ? Text.rich(
            TextSpan(
              text: label,
              children: [
                TextSpan(
                  text: ' $count',
                  style: TextStyle(color: colors.textMuted),
                ),
              ],
            ),
          )
        : Text(label);

    // The submit commits at once: the pending debounce ask drops and the
    // overlay closes because the word is the query now. _runSearch is the
    // one commit path, so the ask also lands on a fresh first page like the
    // history/hot-word entries.
    void submit(String value) {
      _suggestDebounce?.cancel();
      _runSearch(value, controller);
    }

    // The 专辑 tab's availability rides the page's source choice: the
    // merged 'all' answers while any platform carries the endpoint.
    final albumTabAvailable = _albumsAvailableFor(sourceId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
          // The settings page's own column: a field and its suggestions read
          // as one column, not a line stretched across the window.
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              // A TV build reads the field as text until OK: a live search
              // field would eat the remote's arrows for caret moves. The
              // other form factors keep the search field's own shape — its
              // clear button and search glyph.
              child: ref.watch(adaptiveDeviceProvider).isTv
                  ? TvInputField(
                      controller: search,
                      autofocus: true,
                      focusNode: _focus,
                      placeholder: t.music.searchHint,
                      onChanged: _onTyped,
                      onSubmitted: submit,
                    )
                  : DsSearchField(
                      controller: search,
                      autofocus: true,
                      focusNode: _focus,
                      placeholder: t.music.searchHint,
                      onChanged: _onTyped,
                      onSubmitted: submit,
                    ),
            ),
          ),
        ),
        // The results page's own head: the type switch reads as tabs —
        // 歌曲 / 专辑 / 艺人 / 歌单, the 专辑 tab only while the current
        // source can answer it — and, while a platform answer is the one
        // showing, the source menu closes the line's end. Only the results
        // page wears it; the search home above keeps the field alone.
        if (state.query.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                spacing: DsSpace.s12,
                children: [
                  Expanded(
                    child: DsTabs<String>(
                      value: _songlist ? _kSonglistsTab : _tabOf(state.kind),
                      onChanged: (tab) {
                        if (tab == _kSonglistsTab) {
                          setState(() => _songlist = true);
                          return;
                        }
                        setState(() => _songlist = false);
                        controller.setKind(_kindOfTab(tab));
                      },
                      style: kMusicFeedTabsStyle,
                      tabs: [
                        DsTab(value: _kSongsTab, label: tabLabel(t.music.searchTypeSongs, state.songs.length)),
                        if (albumTabAvailable)
                          DsTab(value: _kAlbumsTab, label: tabLabel(t.music.searchTypeAlbums, state.albums.length)),
                        DsTab(value: _kArtistsTab, label: tabLabel(t.music.searchTypeArtists, state.artists.length)),
                        DsTab(value: _kSonglistsTab, label: Text(t.music.searchTypeSonglists)),
                      ],
                      // A group name, not the first tab's: the screen
                      // reader reads the row through this word.
                      semanticLabel: t.music.searchTypeGroup,
                    ),
                  ),
                  if (!_songlist) sourceMenu(),
                ],
              ),
            ),
          ),
        Expanded(
          child: showTips && (ref.watch(musicSearchSuggestionsProvider(word)).value ?? const <String>[]).isNotEmpty
              ? _tips(word)
              // The idle home is the songs' body whatever the type tab says:
              // the tabs are the results page's chrome, and a cleared field
              // lands on the home, not on a second idle state.
              : state.query.isEmpty || !_songlist
              ? body
              : _SonglistResults(
                  query: state.query,
                  page: _songlistPage,
                  onLoadMore: () => setState(() => _songlistPage += 1),
                  onOpen: widget.onOpenSonglist,
                ),
        ),
      ],
    );
  }

  /// The reference's tip list: the source's completions for the typed word,
  /// one row each, a tap committing the word as the search.
  Widget _tips(String word) {
    final tips = ref.watch(musicSearchSuggestionsProvider(word)).value ?? const <String>[];
    if (tips.isEmpty) return const SizedBox.shrink();
    final inset = PageLayoutScope.insetOf(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      children: [
        DsListSection(
          children: [
            for (final tipWord in tips)
              DsListRow(
                leading: const DsIcon(DsIcons.search, size: 16),
                title: Text(tipWord),
                onPressed: () => _runSearch(tipWord, ref.read(musicSearchProvider.notifier)),
              ),
          ],
        ),
      ],
    );
  }
}

/// The hot words as a numbered board, read across two columns — the first
/// pair left to right, then the next — with the hottest places in the accent:
/// the reference's 热门搜索, where a number and a word are the whole row.
final class _HotBoard extends StatelessWidget {
  const _HotBoard({required this.words, required this.onPick});

  /// The words, hottest first.
  final List<String> words;

  /// Asks for [words]' pick.
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final radius = BorderRadius.circular(theme.radii.control(40));
    Widget place(int index) {
      final word = words[index];
      final hot = index < _kHotRanked;
      return DsPressable(
        onPressed: () => onPick(word),
        semanticLabel: word,
        builder: (context, states, child) => DsFocusRing(
          focused: states.contains(WidgetState.focused),
          borderRadius: radius,
          child: DecoratedBox(
            decoration: DsBoxDecoration(
              color: states.contains(WidgetState.hovered) ? colors.hover : null,
              borderRadius: radius,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
              child: child,
            ),
          ),
        ),
        child: Row(
          spacing: DsSpace.s12,
          children: [
            SizedBox(
              width: DsSpace.s20,
              child: Text(
                '${index + 1}',
                textAlign: TextAlign.center,
                style: (hot ? theme.typography.labelStrong : theme.typography.label).copyWith(
                  color: hot ? colors.accentText : colors.textSubtle,
                ),
              ),
            ),
            Expanded(
              child: Text(
                word,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.copyWith(color: colors.text),
              ),
            ),
          ],
        ),
      );
    }

    final rows = (words.length / 2).ceil();
    return Column(
      spacing: DsSpace.s4,
      children: [
        for (var row = 0; row < rows; row++)
          Row(
            spacing: DsSpace.s16,
            children: [
              Expanded(child: place(row * 2)),
              if (row * 2 + 1 < words.length) Expanded(child: place(row * 2 + 1)) else const Spacer(),
            ],
          ),
      ],
    );
  }
}

/// The library's 歌单 search answers: the committed query's playlists on the
/// active source, page by page, opening the songlists view's detail.
final class _SonglistResults extends ConsumerStatefulWidget {
  const _SonglistResults({required this.query, required this.page, required this.onLoadMore, required this.onOpen});

  /// The committed keyword; empty shows the idle pane.
  final String query;

  /// How many pages are in hand, held by the view above — the tab strip
  /// swaps this subtree out and back, and the walk must survive the trip.
  final int page;

  /// Widens the hand by one page (the provider caches each, so widening
  /// re-reads, it does not re-fetch).
  final VoidCallback onLoadMore;

  /// Opens a hit in the songlists view.
  final ValueChanged<MusicPlaylistInfo> onOpen;

  @override
  ConsumerState<_SonglistResults> createState() => _SonglistResultsState();
}

final class _SonglistResultsState extends ConsumerState<_SonglistResults> {
  /// Load-mores in a row that added no new wall: a gateway past its horizon
  /// repeats its last window while swearing there is more, and with no count
  /// to stop it (migu's columns answer `total: 0`) the duplicates would pile
  /// on forever. Two stagnant asks close the paging — the songs search
  /// controller's own `_stagnant` rule, kept at the view because these pages
  /// ride a family provider.
  int _stalls = 0;
  int _lastLoadMoreLength = -1;

  @override
  void didUpdateWidget(covariant _SonglistResults oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new word walks again from its first page.
    if (oldWidget.query != widget.query) {
      _stalls = 0;
      _lastLoadMoreLength = -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final source = ref.watch(musicSourceProvider);
    if (musicCapabilityOf<SonglistSearch>(source) == null) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.listMusic),
          title: Text(t.music.songlistSearchUnsupported),
          description: Text(t.music.songlistSearchUnsupportedDesc),
        ),
      );
    }
    // The view mounts only behind a committed word — the parent shows the
    // songs' home while the field is empty — so an idle state here would be
    // a second empty state for the same screen.
    final pages = <AsyncValue<MusicPlaylistPage>>[
      for (var page = 1; page <= widget.page; page++)
        ref.watch(musicSonglistSearchProvider((keyword: widget.query, page: page))),
    ];
    final seen = <String>{};
    final items = <MusicPlaylistInfo>[
      for (final page in pages)
        for (final info in page.value?.items ?? const <MusicPlaylistInfo>[])
          // Pages concatenate deduped: a gateway past its horizon hands the
          // same window back (netease's own habit) and a repeated card reads
          // as a page that never ends.
          if (seen.add(info.id)) info,
    ];
    final loading = pages.any((page) => page.isLoading);
    final error = pages.where((page) => page.hasError).firstOrNull;
    final total = pages.lastOrNull?.value?.total ?? 0;
    // The source's word and its count both have to allow another page: an
    // empty answer ends the road, and a platform that repeats its last window
    // is stopped by the count it did report — or, when it reports none, by
    // the stagnant ask counter.
    final statedMore = pages.lastOrNull?.value?.hasMore;
    if (!loading && items.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.searchX),
          title: Text(error != null ? t.music.onlineLoadFailed : t.music.noResultsTitle),
          // A failure names its error like the module's other failure states;
          // only a true empty answer says "no results".
          description: error != null ? Text('${error.error}') : Text(t.music.noResultsDescription),
          actions: [
            if (error != null)
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () {
                  for (var page = 1; page <= widget.page; page++) {
                    ref.invalidate(musicSonglistSearchProvider((keyword: widget.query, page: page)));
                  }
                },
                child: Text(t.common.retry),
              ),
          ],
        ),
      );
    }
    // Any page's failure closes the road and says itself above the grid: a
    // skipped middle page reads as a short answer (its rows are simply
    // absent while the later pages still render), and the load-more would
    // keep walking on a list with a hole in it.
    final failedIndex = pages.indexWhere((page) => page.hasError);
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (failedIndex >= 0)
          Padding(
            padding: EdgeInsets.fromLTRB(
              PageLayoutScope.insetOf(context),
              DsSpace.s4,
              PageLayoutScope.insetOf(context),
              DsSpace.s4,
            ),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                Expanded(
                  child: Text(
                    t.music.onlineLoadFailed,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
                ),
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  // Only the page that failed asks again; the pages in hand stay.
                  onPressed: () =>
                      ref.invalidate(musicSonglistSearchProvider((keyword: widget.query, page: failedIndex + 1))),
                  child: Text(t.common.retry),
                ),
              ],
            ),
          ),
        Expanded(
          child: MusicPlaylistGrid<MusicPlaylistInfo>(
            // The grid's own scroll survives the tab flip under this key —
            // the walk to page 3 lands where it left, not at the top of a
            // rebuilt first page. The source rides along: the provider
            // watches the active source, so a switch re-fetches the same
            // word under a different answer set that must not inherit the
            // old walk's offset.
            key: PageStorageKey('music-songlist-search-${widget.query}-${source.id}'),
            items: items,
            isLoading: loading,
            // A hole in the wall (a failed middle page) also stops the walk:
            // appending past it would read as a short answer until the retry
            // fills the gap back in. Two load-mores that deduped to no growth
            // close it — a gateway that repeats its window with no count to
            // stop it never ends otherwise.
            hasMore: failedIndex < 0 && (statedMore ?? true) && (total == 0 || items.length < total) && _stalls < 2,
            onLoadMore: () async {
              setState(() {
                _stalls = items.length == _lastLoadMoreLength ? _stalls + 1 : 0;
                _lastLoadMoreLength = items.length;
                widget.onLoadMore();
              });
            },
            itemBuilder: (context, info) => MusicPlaylistCard.online(info: info, onOpen: () => widget.onOpen(info)),
          ),
        ),
      ],
    );
  }
}
