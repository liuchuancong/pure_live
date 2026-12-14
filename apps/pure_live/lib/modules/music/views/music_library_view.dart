import 'dart:async' show Timer, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/music/browse/search/music_search.dart';
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/library/online_playlists/music_online_playlists.dart'
    show musicSonglistSearchProvider;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show MusicSourceNameType, musicPlaybackSettingsProvider, musicSourceDisplayName;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart' show musicCapabilityOf;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart'
    show MusicPlaylistInfo, MusicPlaylistPage, SonglistSearch;
import 'package:pure_live/modules/music/sources/registry/music_source.dart'
    show musicSourceListProvider, musicSourceProvider;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicPlaylistCard, MusicPlaylistGrid;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/shared.dart' show LiveWindow, MusicSectionHead, SkeletonRows, showAppConfirm;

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

/// The head tab strip's two answers, the strings the tabs carry: the songs
/// ask and the 歌单 ask.
const String _kSongsTab = 'songs';
const String _kSonglistsTab = 'songlists';

final class MusicLibraryViewState extends ConsumerState<MusicLibraryView> {
  /// The display page the wide window's pager shows over the accumulated
  /// answers; a shorter list (a new query) reads as its first page.
  int _asked = 1;

  static const int _pageSize = 30;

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

  FocusNode? _focus;
  Timer? _suggestDebounce;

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
    final history = ref.watch(musicSearchHistoryProvider);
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
    void play(int index) => unawaited(playerController.playAll(state.songs, index: index));
    void runHistory(String query) => _runSearch(query, controller);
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
      final song = state.songs[index];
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
        onPlay: () => play(index),
        onFavourite: () => unawaited(favouriteController.toggle(song)),
        onPlayNext: () => unawaited(playerController.playNext(song)),
        onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
        onDownload: () => unawaited(downloadTrackWithToast(context, ref, song)),
        onToggleSource: () => unawaited(showToggleSourceDialog(context, ref, song)),
      );
    }

    // The answer's own head: how many songs are in hand, and the two verbs
    // the whole answer has. Every other song list in the module gives them —
    // the charts, the playlists, the album, the artist, 我的列表, 本地音乐 —
    // and here the page only had the number, so a search answer could only be
    // taken one row at a time.
    Widget resultsHead() {
      final songs = state.songs;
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
              ],
            );
            if (constraints.maxWidth < LiveWindow.toolbar || largeText) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s8,
                children: [
                  count,
                  Align(alignment: AlignmentDirectional.centerEnd, child: actions),
                ],
              );
            }
            return Row(
              spacing: DsSpace.s8,
              children: [
                Expanded(child: count),
                Flexible(
                  child: Align(alignment: AlignmentDirectional.centerEnd, child: actions),
                ),
              ],
            );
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
                        if (hot.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsetsDirectional.only(top: DsSpace.s4),
                            child: MusicSectionHead(title: t.music.searchHot),
                          ),
                          DsListSection(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(DsSpace.s12),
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
                          ),
                        ],
                        if (history.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsetsDirectional.only(top: DsSpace.s4),
                            child: MusicSectionHead(
                              title: t.music.searchHistory,
                              trailing: [
                                DsButton(
                                  variant: DsButtonVariant.secondary,
                                  size: DsSize.sm,
                                  onPressed: () => unawaited(_clearHistory(context)),
                                  child: Text(t.music.searchHistoryClear),
                                ),
                              ],
                            ),
                          ),
                          DsListSection(
                            children: [
                              for (final query in history)
                                DsListRow(
                                  leading: const DsIcon(DsIcons.history),
                                  title: Text(query),
                                  showChevron: true,
                                  onPressed: () => runHistory(query),
                                  trailing: DsTooltip(
                                    excludeFromSemantics: true,
                                    message: t.music.searchHistoryRemove,
                                    child: DsButton.icon(
                                      variant: DsButtonVariant.secondary,
                                      size: DsSize.sm,
                                      semanticLabel: t.music.searchHistoryRemove,
                                      onPressed: () =>
                                          unawaited(ref.read(musicSearchHistoryProvider.notifier).remove(query)),
                                      icon: const DsIcon(DsIcons.x, size: 16),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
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
      final page = _pageOf(state.songs.length);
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
                  itemCount: state.songs.length + 1 + (state.hasMore || state.error != null ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == 0) return const MusicSongTableHeader();
                    final item = index - 1;
                    if (item < state.songs.length) return songAt(item);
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
        final pageCount = (state.songs.length / _pageSize).ceil() + (state.hasMore ? 1 : 0);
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
                      itemCount: math.min(_pageSize, state.songs.length - start) + 1,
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
          ref.read(musicSearchSourceIdProvider.notifier).setSource(id);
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
        // 歌曲 / 歌单 — and, while the songs answer is the one showing, the
        // source rail closes the line's end. Only the results page wears it;
        // the search home above keeps the field alone.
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
                          value: _songlist ? _kSonglistsTab : _kSongsTab,
                          onChanged: (tab) => setState(() => _songlist = tab == _kSonglistsTab),
                          style: kMusicFeedTabsStyle,
                          tabs: [
                            DsTab(value: _kSongsTab, label: Text(t.music.searchTypeSongs)),
                            DsTab(value: _kSonglistsTab, label: Text(t.music.searchTypeSonglists)),
                          ],
                          // A group name, not the first tab's: the screen
                          // reader reads the pair through this word.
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
