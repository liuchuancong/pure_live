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
import 'package:pure_live/modules/music/widgets/music_selection.dart';
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/shared.dart' show LiveWindow, SkeletonRows, showAppConfirm;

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

final class MusicLibraryViewState extends ConsumerState<MusicLibraryView> {
  /// The display page the wide window's pager shows over the accumulated
  /// answers; a shorter list (a new query) reads as its first page.
  int _asked = 1;

  /// The result page's row count — the viewer's own setting, so a slow
  /// source can ask shorter pages and a fast one longer ones.
  int get _pageSize => ref.read(musicSearchSettingsProvider).pageSize;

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
  /// view the sort menu picked. Selection positions, the row numbers and
  /// the pager all read this one list.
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
  /// the overlay goes away because the word is the query now. A new ask is
  /// also a new first page — the wide pager never opens on the old query's
  /// page number (a merged 'all' page alone can outgrow one display page).
  void _runSearch(String word, MusicSearchController controller) {
    widget.search
      ..text = word
      ..selection = TextSelection.collapsed(offset: word.length);
    if (_asked != 1) setState(() => _asked = 1);
    // A new word restarts the songlist walk too — the old word's pages must
    // not ride in behind it.
    if (_songlistPage != 1) setState(() => _songlistPage = 1);
    setState(() => _typed = word);
    // The answer is about to be someone else's rows.
    setState(_selection.reset);
    unawaited(controller.search(word));
  }

  /// The page actually shown: [_asked] pulled back into the list's range.
  int _pageOf(int count) {
    if (count <= (_asked - 1) * _pageSize) return 1;
    return _asked;
  }

  /// Moves the pager to [next]: a page in hand moves without a request, one
  /// past the hand asks the source and only moves when the page arrived.
  Future<void> _goToPage(int next, {required MusicSearchController controller}) async {
    final songs = ref.read(musicSearchProvider).songs;
    // A partial tail is its own page — the remainder past the last whole
    // page has no other way onto the screen.
    final inHand = (songs.length / _pageSize).ceil();
    // Pages the pager can reach are at most one past the hand, so anything
    // before the shown page is already in hand and moves without a request.
    if (next == _pageOf(songs.length) || next > inHand + 1) return;
    if (next > inHand) {
      final before = songs.length;
      await controller.loadMore();
      if (!mounted) return;
      if (ref.read(musicSearchProvider).songs.length <= before) return;
    }
    if (!mounted) return;
    setState(() => _asked = next);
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
    // The wall shows only the history the viewer asked the page to keep — a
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
    // The answer in display order — every reader below (rows, pager, batch
    // verbs) sees the one list, whichever sort it wears.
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

    // The answer's own head: how many songs are in hand, and the verbs the
    // whole answer has — play, the display order's menu, and the picking
    // mode whose batch verbs ride under the head while it is open. Every
    // other song list in the module gives them — the charts, the playlists,
    // the album, the artist, 我的列表, 本地音乐 — and here the page only had
    // the number, so a search answer could only be taken one row at a time.
    Widget resultsHead() {
      final songs = ordered;
      final picked = _selection.pickedOf(songs);
      final sortMenu = DsMenuAnchor(
        semanticLabel: t.music.playlistSort,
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
        builder: (context, controller, _) => DsTooltip(
          excludeFromSemantics: true,
          message: t.music.playlistSort,
          child: DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            semanticLabel: t.music.playlistSort,
            onPressed: controller.toggle,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s4,
              children: [
                const DsIcon(DsIcons.arrowUpDown, size: 16),
                Flexible(child: Text(_sortLabel(_sort, t), maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ),
        ),
      );
      final selectionToggle = DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        onPressed: () => setState(() => _selection.setSelecting(selecting: !_selection.selecting)),
        child: Text(_selection.selecting ? t.music.selectionCancel : t.music.selectionStart),
      );
      final Widget? selectionBody = _selection.selecting
          ? Padding(
              padding: const EdgeInsets.only(top: DsSpace.s8),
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
            )
          : null;
      return Padding(
        padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final largeText = AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
            final count = Text(
              t.music.songsCount(count: songs.length),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            );
            final actions = Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s8,
              children: [
                DsButton(
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.play, size: 16),
                  onPressed: () => unawaited(playerController.playAll(songs)),
                  child: Text(t.music.playAll),
                ),
                // A one-song answer has nothing to shuffle; the verb would be
                // a button that does not do anything.
                if (songs.length > 1)
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.shuffle, size: 16),
                    onPressed: () => unawaited(playerController.playAll([...songs]..shuffle(math.Random()))),
                    child: Text(t.music.modeRandom),
                  ),
                if (!_songlist) sortMenu,
                if (!_songlist) selectionToggle,
              ],
            );
            final head = constraints.maxWidth < LiveWindow.toolbar || largeText
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DsSpace.s8,
                    children: [
                      count,
                      Align(alignment: AlignmentDirectional.centerEnd, child: actions),
                    ],
                  )
                : Row(
                    spacing: DsSpace.s8,
                    children: [
                      Expanded(child: count),
                      Flexible(
                        child: Align(alignment: AlignmentDirectional.centerEnd, child: actions),
                      ),
                    ],
                  );
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [head, ?selectionBody]);
          },
        ),
      );
    }

    final Widget body;
    if (state.query.isEmpty) {
      // The search home: a portal under the field — the hot words and the
      // recent queries as two cards on the field's own measure. The type
      // switch and the source rail are the results page's, not this one's.
      body = history.isEmpty && hot.isEmpty
          ? Center(
              child: DsEmptyState(
                icon: DsIcon(MusicView.library.icon),
                title: Text(t.music.searchIdleTitle),
                description: Text(t.music.searchIdleDescription),
              ),
            )
          : ListView(
              // Same tab-body scroll contract as the keyed results walls
              // beside it — a scrolled history wall keeps its depth across
              // the module's tab flips instead of snapping to top.
              key: const PageStorageKey('music-library-idle'),
              padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: DsSpace.s16,
                      children: [
                        // The search home reads as one flat page: a small
                        // caption over each word set, the words themselves as
                        // chips on the surface. No cards — the two bordered
                        // boxes a search home wore read as furniture between
                        // the viewer and the words.
                        if (hot.isNotEmpty) ...[
                          _SearchHomeCaption(title: t.music.searchHot),
                          Padding(
                            padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s4),
                            child: Wrap(
                              spacing: DsSpace.s8,
                              runSpacing: DsSpace.s8,
                              children: [
                                for (final word in hot)
                                  DsChip(
                                    label: Text(word),
                                    selected: false,
                                    onChanged: (on) {
                                      if (on) runHistory(word);
                                    },
                                  ),
                              ],
                            ),
                          ),
                        ],
                        if (history.isNotEmpty) ...[
                          _SearchHomeCaption(
                            title: t.music.searchHistory,
                            trailing: DsLink(
                              label: t.music.searchHistoryClear,
                              onPressed: () => unawaited(_clearHistory(context)),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s4),
                            child: Wrap(
                              spacing: DsSpace.s8,
                              runSpacing: DsSpace.s8,
                              children: [
                                for (final query in history)
                                  // A tap asks again; the chip's own menu
                                  // (right-click, long press) carries the
                                  // forget verb the old row's tail button did.
                                  DsContextMenuRegion(
                                    semanticLabel: query,
                                    items: [
                                      DsMenuItem(
                                        leading: const DsIcon(DsIcons.x),
                                        label: Text(t.music.searchHistoryRemove),
                                        onPressed: () =>
                                            unawaited(ref.read(musicSearchHistoryProvider.notifier).remove(query)),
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
                      ],
                    ),
                  ),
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
      // A wide window pages the answers by number — one display page is the
      // local slice, the pager asks the source for one more page past the
      // hand — and a narrow one appends as the viewer scrolls.
      final wide = PageLayoutScope.isPaging(context);
      final page = _pageOf(ordered.length);
      if (!wide) {
        body = NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.depth != 0) return false;
            if (notification.metrics.pixels < notification.metrics.maxScrollExtent - 600) return false;
            unawaited(controller.loadMore());
            return false;
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              resultsHead(),
              Expanded(
                child: ListView.builder(
                  // The source rides the key: the rail re-asks the same word
                  // under a different platform's answer set without changing
                  // it, and a new answer set must not inherit the old walk's
                  // offset (the songlist search's own slot rule).
                  key: PageStorageKey('music-search-${state.query}-$sourceId'),
                  // The table shares the head's page gutter (the bare rows'
                  // own s12 sits inside it) and keeps a bottom the glass
                  // bar can clear — the module's two fixed tab pages set
                  // the form.
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
                  itemCount: ordered.length + 1 + (state.hasMore || state.error != null ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == 0) return const MusicSongTableHeader();
                    final item = index - 1;
                    if (item < ordered.length) return songAt(item);
                    if (state.error != null) {
                      // No horizontal inset here: the list's own gutter above
                      // already pays it, and a second one strands the retry
                      // row twice-indented from the rows it follows (the
                      // paged path pads its single wrap exactly once).
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(0, DsSpace.s12, 0, DsSpace.s8),
                        child: loadMoreError(),
                      );
                    }
                    return const SkeletonRows(rows: 3, trailing: false);
                  },
                ),
              ),
            ],
          ),
        );
      } else {
        final start = (page - 1) * _pageSize;
        // The ceiling, not the floor: a merged 'all' answer rarely stops on a
        // whole page, and the remainder rows are unreachable without one more
        // page number.
        final pageCount = (ordered.length / _pageSize).ceil() + (state.hasMore ? 1 : 0);
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  resultsHead(),
                  Expanded(
                    child: ListView.builder(
                      key: PageStorageKey('music-search-${state.query}-$sourceId'),
                      // Same gutter-and-bottom form as the narrow results
                      // table — the paged wide one keeps the head's edge.
                      padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
                      itemCount: math.min(_pageSize, ordered.length - start) + 1,
                      itemBuilder: (context, index) =>
                          index == 0 ? const MusicSongTableHeader() : songAt(start + index - 1),
                    ),
                  ),
                ],
              ),
            ),
            if (pageCount > 1)
              Padding(
                padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s12),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s8,
                    children: [
                      if (state.loading) const SizedBox(width: 16, height: 16, child: DsSpinner()),
                      DsPagination(
                        page: page,
                        pageCount: pageCount,
                        onChanged: (next) => unawaited(_goToPage(next, controller: controller)),
                      ),
                    ],
                  ),
                ),
              ),
            if (!state.loading && state.error != null)
              Padding(padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s12), child: loadMoreError()),
          ],
        );
      }
    }

    // The pane's width decision is the shell's, never a local measure — the
    // live module's history-head rule: wide, the source rail closes the tabs'
    // line; narrow (under the shell's toolbar floor, about 640 of pane once
    // the shell's own chrome is paid) it wraps under the bar as its own
    // compact row instead.
    final narrow = PageLayoutScope.isNarrow(context);

    // The reference's source rail: every platform plus the 'all' choice that
    // searches them at once. It steers the songs, not the songlists.
    Widget sourceRail() {
      return DsChoiceChips<String>(
        options: [
          DsChipOption(
            value: kMusicSearchAllSourceId,
            label: Text(
              settings.sourceNameType == MusicSourceNameType.alias ? t.music.sourceAliasAll : t.music.searchSourceAll,
            ),
          ),
          for (final entry in sourceNames.entries) DsChipOption(value: entry.key, label: Text(entry.value)),
        ],
        value: sourceId,
        onChanged: (id) {
          // A different platform's answer is not the list the picks were
          // made on.
          setState(_selection.reset);
          ref.read(musicSearchSourceIdProvider.notifier).setSource(id);
          // The 专辑 tab only exists while the source can answer it:
          // landing on a source without the endpoint walks the answer back
          // to the songs' ask — setKind re-asks on its own.
          if (state.kind == MusicSearchKind.albums && !_albumsAvailableFor(id)) {
            controller.setKind(MusicSearchKind.songs);
            return;
          }
          if (state.query.isNotEmpty) unawaited(controller.search(state.query));
        },
      );
    }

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
        // showing, the source rail closes the line's end. Only the results
        // page wears it; the search home above keeps the field alone.
        if (state.query.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Row(
                    spacing: DsSpace.s8,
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
                            DsTab(value: _kSongsTab, label: Text(t.music.searchTypeSongs)),
                            if (albumTabAvailable) DsTab(value: _kAlbumsTab, label: Text(t.music.searchTypeAlbums)),
                            DsTab(value: _kArtistsTab, label: Text(t.music.searchTypeArtists)),
                            DsTab(value: _kSonglistsTab, label: Text(t.music.searchTypeSonglists)),
                          ],
                          // A group name, not the first tab's: the screen
                          // reader reads the row through this word.
                          semanticLabel: t.music.searchTypeGroup,
                        ),
                      ),
                      if (!narrow && !_songlist)
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.55),
                          child: sourceRail(),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        // A narrow pane wraps the rail under the bar as its own compact row —
        // every source stays one tap away instead of hiding behind a
        // switcher, the live module's rule for a stacked head.
        if (state.query.isNotEmpty && narrow && !_songlist)
          Padding(padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8), child: sourceRail()),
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

/// The search home's section caption: one quiet line naming the words under
/// it, the section's own verb at its end — the flat page's stand-in for the
/// section heads the other pages wear.
final class _SearchHomeCaption extends StatelessWidget {
  const _SearchHomeCaption({required this.title, this.trailing});

  final String title;

  /// The section's one verb, at the line's end.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s4, DsSpace.s4, 0),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          Text(title, style: theme.typography.label.copyWith(color: colors.textMuted)),
          Expanded(
            child: Align(alignment: AlignmentDirectional.centerEnd, child: trailing),
          ),
        ],
      ),
    );
  }
}
