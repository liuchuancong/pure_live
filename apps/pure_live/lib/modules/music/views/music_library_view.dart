import 'dart:async' show Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/navigation/shell_navigation.dart' show pushFromOverlay;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/music/browse/music_lx_browse_providers.dart';
import 'package:pure_live/modules/music/browse/search/music_search.dart';
import 'package:pure_live/modules/music/browse/search/music_search_settings.dart' show musicSearchSettingsProvider;
import 'package:pure_live/modules/music/library/downloads/music_downloads.dart' show musicDownloadsProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show MusicSourceNameType, musicPlaybackSettingsProvider, musicSourceDisplayName;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart'
    show MusicAlbumSearch, MusicArtistSearch, musicCapabilityOf;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart'
    show MusicPlaylistInfo, MusicPlaylistPage, SonglistSearch;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicPlaylistCard, MusicPlaylistGrid;
import 'package:pure_live/modules/music/views/music_search_type_results.dart'
    show MusicSearchAlbumResults, MusicSearchArtistResults;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_detail_chrome.dart' show musicCapabilityUnsupportedState;
import 'package:pure_live/modules/music/widgets/music_detail_tracks_view.dart' show musicBandIconButton;
import 'package:pure_live/modules/music/widgets/music_selection.dart';
import 'package:pure_live/modules/music/widgets/music_table_band.dart' show MusicTableBand;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/music/music_section.dart' show MusicSectionHead;
import 'package:pure_live/shared/network/failure_text.dart' show networkFailureText;
import 'package:pure_live/shared/shared.dart' show SkeletonRows, showAppConfirm;

/// The music search experience: ONE `DsSearchField`, type tabs
/// (`歌曲 / 歌单 / 专辑 / 艺人`) with a source selector visible on EVERY tab
/// reading/writing `musicSearchSourceIdProvider`, capability-gated empty
/// states with one-tap switch buttons, and source-matched songlists/comments.
final class MusicLibraryView extends ConsumerStatefulWidget {
  const MusicLibraryView({
    required this.search,
    this.onOpenSonglist,
    this.initialQuery,
    this.initialSource,
    this.queryNonce,
    this.onQueryUsed,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController search;

  /// Optional override when a caller wants songlist hits to open in place;
  /// null (default) pushes the playlist detail route directly.
  final ValueChanged<MusicPlaylistInfo>? onOpenSonglist;
  final String? initialQuery;

  /// One-shot route `?source=` override: applied to session search state only
  /// (never persisted to playback settings), before [initialQuery] runs.
  final String? initialSource;
  final int? queryNonce;
  final VoidCallback? onQueryUsed;
  final bool autofocus;

  @override
  ConsumerState<MusicLibraryView> createState() => MusicLibraryViewState();
}

const String _kSongsTab = 'songs';
const String _kSonglistsTab = 'songlists';
const String _kAlbumsTab = 'albums';
const String _kArtistsTab = 'artists';

MusicSearchKind _kindOfTab(String tab) => switch (tab) {
  _kAlbumsTab => MusicSearchKind.albums,
  _kArtistsTab => MusicSearchKind.artists,
  _ => MusicSearchKind.songs,
};

String _tabOfKind(MusicSearchKind kind) => switch (kind) {
  MusicSearchKind.albums => _kAlbumsTab,
  MusicSearchKind.artists => _kArtistsTab,
  MusicSearchKind.songs => _kSongsTab,
};

enum _SearchSort { relevance, title, artist, duration }

const int _kHotWords = 10;
const int _kHotRanked = 3;
const double _kHomeColumnsWidth = 640;
const double _kHomeColumnsGap = 32;
const double _kLoadMoreLead = 600;

final class MusicLibraryViewState extends ConsumerState<MusicLibraryView> {
  String _typed = '';
  bool _songlist = false;
  int _songlistPage = 1;
  _SearchSort _sort = _SearchSort.relevance;
  final MusicRowSelection _selection = MusicRowSelection();

  FocusNode? _focus;
  Timer? _suggestDebounce;

  List<audio.MusicTrack> _ordered(List<audio.MusicTrack> songs) => switch (_sort) {
    _SearchSort.relevance => songs,
    _SearchSort.title => [...songs]..sort(_byTitle),
    _SearchSort.artist => [...songs]..sort((a, b) {
      final byArtist = a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
      return byArtist != 0 ? byArtist : _byTitle(a, b);
    }),
    _SearchSort.duration => [...songs]..sort((a, b) {
      final left = a.duration;
      final right = b.duration;
      if (left == null && right == null) return _byTitle(a, b);
      if (left == null) return 1;
      if (right == null) return -1;
      return left.compareTo(right);
    }),
  };

  static int _byTitle(audio.MusicTrack a, audio.MusicTrack b) => a.title.toLowerCase().compareTo(b.title.toLowerCase());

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
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumeInitialInputs());
  }

  /// Applies one-shot route `source` override then any seeded query, in one
  /// post-frame turn so the source is in force before the search starts.
  void _consumeInitialInputs() {
    if (!mounted) return;
    final source = widget.initialSource?.trim();
    if (source != null && source.isNotEmpty) {
      final known = ref.read(musicSourceListProvider).any((s) => s.id == source) || source == kMusicSearchAllSourceId;
      if (known) {
        ref.read(musicSearchSourceIdProvider.notifier).setSource(source);
      }
    }
    final word = widget.initialQuery?.trim();
    if (word != null && word.isNotEmpty) {
      widget.onQueryUsed?.call();
      _runSearch(word);
    } else if (widget.search.text.isNotEmpty) {
      widget.search.text = '';
    } else {
      final query = ref.read(musicSearchProvider).query;
      if (query.isNotEmpty) {
        widget.search.value = TextEditingValue(text: query, selection: TextSelection.collapsed(offset: query.length));
      }
    }
  }

  @override
  void didUpdateWidget(MusicLibraryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery != oldWidget.initialQuery || widget.queryNonce != oldWidget.queryNonce) {
      final word = widget.initialQuery?.trim();
      if (word != null && word.isNotEmpty) {
        widget.onQueryUsed?.call();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _runSearch(word);
        });
      }
    }
  }

  @override
  void dispose() {
    _suggestDebounce?.cancel();
    _focus
      ?..removeListener(_onFocusChanged)
      ..dispose();
    super.dispose();
  }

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

  void _onTyped(String value) {
    _suggestDebounce?.cancel();
    if (value.trim().isEmpty) {
      if (_typed.isNotEmpty) setState(() => _typed = '');
      if (ref.read(musicSearchProvider).query.isNotEmpty) {
        unawaited(ref.read(musicSearchProvider.notifier).search(''));
      }
      return;
    }
    _suggestDebounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _typed = value);
    });
  }

  void _runSearch(String word) {
    final query = word.trim();
    widget.search
      ..text = query
      ..selection = TextSelection.collapsed(offset: query.length);
    setState(() {
      _typed = query;
      if (_songlistPage != 1) _songlistPage = 1;
      _selection.reset();
    });
    unawaited(ref.read(musicSearchProvider.notifier).search(query));
  }

  void _chooseSource(String id) {
    setState(() {
      _selection.reset();
      _songlistPage = 1;
    });
    ref.read(musicSearchSourceIdProvider.notifier).setSource(id);
    final state = ref.read(musicSearchProvider);
    if (state.query.isNotEmpty) unawaited(ref.read(musicSearchProvider.notifier).search(state.query));
  }

  @override
  Widget build(BuildContext context) {
    final search = widget.search;
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final inset = PageLayoutScope.insetOf(context);
    final state = ref.watch(musicSearchProvider);
    final controller = ref.read(musicSearchProvider.notifier);
    final searchPrefs = ref.watch(musicSearchSettingsProvider);
    final history = searchPrefs.historyLimit <= 0
        ? const <String>[]
        : ref.watch(musicSearchHistoryProvider).take(searchPrefs.historyLimit).toList();
    final settings = ref.watch(musicPlaybackSettingsProvider);
    final hot = settings.showHotSearches ? ref.watch(musicHotSearchesForProvider(ref.watch(musicSearchSourceIdProvider))).value ?? const <String>[] : const <String>[];
    final sourceId = ref.watch(musicSearchSourceIdProvider);
    final sources = ref.watch(musicSourceListProvider);
    final sourceNames = {
      for (final source in sources)
        source.id: musicSourceDisplayName(t, settings.sourceNameType, source.id, source.name),
    };
    final playingKey = ref.watch(
      musicPlayerProvider.select((s) => (s.track == null ? null : musicTrackKey(s.track!))),
    );
    final playerController = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favouriteController = ref.read(musicFavouritesProvider.notifier);
    final ordered = _ordered(state.songs);

    final currentSource = sources.where((s) => s.id == sourceId).firstOrNull;
    final songlistCapable = sourceId != kMusicSearchAllSourceId &&
        currentSource != null &&
        musicCapabilityOf<SonglistSearch>(currentSource) != null;
    final albumCapable = sourceId == kMusicSearchAllSourceId
        ? musicAlbumSearchSources(sources).isNotEmpty
        : currentSource != null && musicCapabilityOf<MusicAlbumSearch>(currentSource) != null;
    final artistCapable = sourceId == kMusicSearchAllSourceId
        ? musicArtistSearchSources(sources).isNotEmpty
        : currentSource != null && musicCapabilityOf<MusicArtistSearch>(currentSource) != null;

    Widget songAt(int index) {
      final song = ordered[index];
      return MusicSongRow(
        track: song,
        number: index + 1,
        playing: playingKey == musicTrackKey(song),
        favourite: favourites.contains(song),
        selecting: _selection.selecting,
        selected: _selection.selecting && _selection.isPicked(index),
        onSelected: () => setState(() {
          if (_selection.rangeMode) {
            _selection.rangeAt(ordered.length, index);
          } else {
            _selection.toggleAt(index);
          }
        }),
        onPlay: () => unawaited(playerController.playAll(ordered, index: index)),
        onFavourite: () => unawaited(favouriteController.toggle(song)),
        onPlayNext: () => unawaited(playerController.playNext(song)),
        onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
        onDownload: song.isLocal ? null : () => unawaited(downloadTrackWithToast(context, ref, song)),
        allowDownload: !song.isLocal,
        onToggleSource: song.isLocal ? null : () => unawaited(showToggleSourceDialog(context, ref, song)),
      );
    }

    Widget resultsBand() {
      final songs = ordered;
      return MusicTableBand(
        leading: Text(
          t.music.songsCount(count: songs.length),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.caption.copyWith(color: colors.textMuted),
        ),
        tools: [
          musicBandIconButton(
            label: t.music.playAll,
            icon: DsIcons.play,
            onPressed: songs.isEmpty ? null : () => unawaited(playerController.playAll(songs)),
          ),
          if (songs.length > 1)
            musicBandIconButton(
              label: t.music.shuffleOnce,
              icon: DsIcons.shuffle,
              onPressed: () {
                final copy = [...songs]..shuffle();
                unawaited(playerController.playAll(copy));
              },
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
                    _selection.reset();
                  }),
                ),
            ],
            builder: (context, menu, _) => DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.music.playlistSort,
              onPressed: menu.toggle,
              icon: const DsIcon(DsIcons.arrowUpDown, size: 16),
            ),
          ),
          musicBandIconButton(
            label: _selection.selecting ? t.music.selectionCancel : t.music.selectionStart,
            icon: _selection.selecting ? DsIcons.x : DsIcons.listChecks,
            onPressed: () => setState(() => _selection.setSelecting(selecting: !_selection.selecting)),
            active: _selection.selecting,
          ),
        ],
      );
    }

    Widget selectionBar() {
      final picked = _selection.pickedOf(ordered);
      return Padding(
        padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
        child: Wrap(
          spacing: DsSpace.s8,
          runSpacing: DsSpace.s8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DsSegmentedControl<bool>(
              value: _selection.rangeMode,
              onChanged: (value) => setState(() => _selection.rangeMode = value),
              segments: [
                DsSegment(value: false, label: Text(t.music.selectionSingle)),
                DsSegment(value: true, label: Text(t.music.selectionRange)),
              ],
            ),
            Text(
              t.music.selectionCount(count: picked.length),
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            ),
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: () => setState(() => _selection.toggleAll(ordered.length)),
              child: Text(picked.length == ordered.length ? t.music.selectionClear : t.music.selectionAll),
            ),
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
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
              onPressed: picked.isEmpty ? null : () => unawaited(playerController.playNextMany(picked)),
              child: Text(t.music.playNext),
            ),
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: picked.isEmpty ? null : () => unawaited(showAddTracksToPlaylistDialog(context, ref, picked)),
              child: Text(t.music.addToPlaylist),
            ),
            if (picked.any((track) => !track.isLocal))
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: picked.isEmpty ? null : () => unawaited(_downloadSelected(picked)),
                child: Text(t.music.selectionDownload),
              ),
          ],
        ),
      );
    }

    final Widget body;
    if (state.query.isEmpty) {
      final board = hot.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s12,
              children: [
                MusicSectionHead(title: t.music.searchHot),
                _HotBoard(words: hot.take(_kHotWords).toList(growable: false), onPick: _runSearch),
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
                              if (on) _runSearch(query);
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
              key: const PageStorageKey('music-library-idle'),
              padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s24),
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final sideBySide = board != null && recentWords != null && constraints.maxWidth >= _kHomeColumnsWidth;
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
                      children: [Expanded(flex: 3, child: board), Expanded(flex: 2, child: recentWords)],
                    );
                  },
                ),
              ],
            );
    } else if (_songlist) {
      if (!songlistCapable) {
        body = musicCapabilityUnsupportedState(
          context: context,
          icon: DsIcons.listMusic,
          title: t.music.songlistSearchUnsupported,
          description: t.music.songlistSearchUnsupportedDesc,
          sourceActions: [
            for (final s in musicSonglistSearchSources(sources).take(6))
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => _chooseSource(s.id),
                child: Text(t.music.switchToSource(name: sourceNames[s.id] ?? s.name)),
              ),
          ],
        );
      } else {
        body = _SonglistResults(
          query: state.query,
          page: _songlistPage,
          sourceId: sourceId,
          onLoadMore: () => setState(() => _songlistPage += 1),
          onOpen: widget.onOpenSonglist,
        );
      }
    } else if (state.kind == MusicSearchKind.albums) {
      if (!albumCapable) {
        body = musicCapabilityUnsupportedState(
          context: context,
          icon: DsIcons.discAlbum,
          title: t.music.albumSearchUnsupportedTitle,
          sourceActions: [
            for (final s in musicAlbumSearchSources(sources))
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => _chooseSource(s.id),
                child: Text(t.music.switchToSource(name: sourceNames[s.id] ?? s.name)),
              ),
          ],
        );
      } else {
        body = MusicSearchAlbumResults(
          key: PageStorageKey('music-search-albums-${state.query}-$sourceId'),
          state: state,
          onLoadMore: controller.loadMore,
          onRetry: controller.retryPage,
        );
      }
    } else if (state.kind == MusicSearchKind.artists) {
      if (!artistCapable) {
        body = musicCapabilityUnsupportedState(
          context: context,
          icon: DsIcons.userRound,
          title: t.music.artistSearchUnsupportedTitle,
          sourceActions: [
            for (final s in musicArtistSearchSources(sources).take(6))
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => _chooseSource(s.id),
                child: Text(t.music.switchToSource(name: sourceNames[s.id] ?? s.name)),
              ),
          ],
        );
      } else {
        body = MusicSearchArtistResults(
          key: PageStorageKey('music-search-artists-${state.query}-$sourceId'),
          state: state,
          onLoadMore: controller.loadMore,
          onRetry: controller.retryPage,
          onSearchArtistWorks: (artistName) {
            setState(() {
              _songlist = false;
              _songlistPage = 1;
            });
            controller.setKind(MusicSearchKind.songs);
            _runSearch(artistName);
          },
        );
      }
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
      final footer = state.hasMore || state.error != null;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          resultsBand(),
          if (_selection.selecting) selectionBar(),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.depth != 0) return false;
                if (notification.metrics.pixels < notification.metrics.maxScrollExtent - _kLoadMoreLead) return false;
                unawaited(controller.loadMore());
                return false;
              },
              child: ListView.builder(
                key: PageStorageKey('music-search-${state.query}-$sourceId'),
                padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24),
                itemCount: ordered.length + (footer ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index < ordered.length) return songAt(index);
                  if (state.loading) return const SkeletonRows(rows: 3, trailing: false);
                  if (state.error != null) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(0, DsSpace.s12, 0, DsSpace.s8),
                      child: Center(
                        child: Wrap(
                          spacing: DsSpace.s8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 220),
                              child: Text(
                                state.error!,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.caption.copyWith(color: colors.textMuted),
                              ),
                            ),
                            DsButton(
                              variant: DsButtonVariant.secondary,
                              size: DsSize.sm,
                              onPressed: () => unawaited(controller.retryPage()),
                              child: Text(t.common.retry),
                            ),
                          ],
                        ),
                      ),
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
          ),
        ],
      );
    }

    final allSourceLabel = settings.sourceNameType == MusicSourceNameType.alias
        ? t.music.sourceAliasAll
        : t.music.searchSourceAll;
    final sourceLabel = sourceId == kMusicSearchAllSourceId ? allSourceLabel : sourceNames[sourceId] ?? sourceId;
    const pickedMark = DsIcon(DsIcons.check, size: 14);

    Widget sourceMenu({required double maxLabelWidth}) => DsMenuAnchor(
      semanticLabel: t.music.searchSourceMenu,
      align: DsAlign.end,
      items: [
        DsMenuItem(
          label: Text(allSourceLabel),
          trailing: sourceId == kMusicSearchAllSourceId ? pickedMark : null,
          onPressed: () => _chooseSource(kMusicSearchAllSourceId),
        ),
        for (final entry in sourceNames.entries)
          DsMenuItem(
            label: Text(entry.value),
            trailing: entry.key == sourceId ? pickedMark : null,
            onPressed: () => _chooseSource(entry.key),
          ),
      ],
      builder: (context, menu, _) => DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.music.searchSourceMenu,
        onPressed: menu.toggle,
        trailing: const DsIcon(DsIcons.chevronDown, size: 14),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxLabelWidth),
          child: Text(sourceLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );

    void submit(String value) {
      _suggestDebounce?.cancel();
      _runSearch(value);
    }

    final word = _typed.trim();
    final showTips = (_focus?.hasFocus ?? false) && word.isNotEmpty && word != state.query && !_songlist;
    final suggestions = showTips
        ? ref.watch(musicSearchSuggestionsForProvider((sourceId: sourceId, query: word))).value ?? const <String>[]
        : const <String>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ref.watch(adaptiveDeviceProvider).isTv
                  ? TvInputField(
                      controller: search,
                      autofocus: widget.autofocus,
                      focusNode: _focus,
                      placeholder: t.music.searchHint,
                      onChanged: _onTyped,
                      onSubmitted: submit,
                    )
                  : DsSearchField(
                      controller: search,
                      autofocus: widget.autofocus,
                      focusNode: _focus,
                      placeholder: t.music.searchHint,
                      onChanged: _onTyped,
                      onSubmitted: submit,
                    ),
            ),
          ),
        ),
        if (state.query.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 520;
                return Row(
                  spacing: DsSpace.s8,
                  children: [
                    Expanded(
                      child: DsTabs<String>(
                        value: _songlist ? _kSonglistsTab : _tabOfKind(state.kind),
                        onChanged: (tab) {
                          if (tab == _kSonglistsTab) {
                            setState(() {
                              _songlist = true;
                              _songlistPage = 1;
                            });
                            return;
                          }
                          setState(() {
                            _songlist = false;
                            _selection.reset();
                          });
                          controller.setKind(_kindOfTab(tab));
                        },
                        style: kMusicFeedTabsStyle,
                        tabs: [
                          DsTab(value: _kSongsTab, label: Text(t.music.searchTypeSongs)),
                          DsTab(value: _kSonglistsTab, label: Text(t.music.searchTypeSonglists)),
                          DsTab(value: _kAlbumsTab, label: Text(t.music.searchTypeAlbums)),
                          DsTab(value: _kArtistsTab, label: Text(t.music.searchTypeArtists)),
                        ],
                        semanticLabel: t.music.searchTypeGroup,
                      ),
                    ),
                    // Source selector is ALWAYS visible on every tab.
                    sourceMenu(maxLabelWidth: narrow ? 56 : 112),
                  ],
                );
              },
            ),
          ),
        Expanded(child: showTips && suggestions.isNotEmpty ? _tips(suggestions) : body),
      ],
    );
  }

  Future<void> _downloadSelected(List<audio.MusicTrack> picked) async {
    final nonLocal = [for (final track in picked) if (!track.isLocal) track];
    if (nonLocal.isEmpty) return;
    final query = ref.read(musicSearchProvider).query;
    final queued = await ref.read(musicDownloadsProvider.notifier).downloadAll(nonLocal, listName: query);
    if (!mounted) return;
    showDsToast(
      context: context,
      title: context.t.music.downloadAllQueued(count: queued),
      status: queued > 0 ? DsStatus.success : DsStatus.warning,
    );
  }

  Widget _tips(List<String> tips) {
    final inset = PageLayoutScope.insetOf(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24),
      children: [
        DsListSection(
          children: [
            for (final tipWord in tips)
              DsListRow(
                leading: const DsIcon(DsIcons.search, size: 16),
                title: Text(tipWord),
                onPressed: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  _runSearch(tipWord);
                },
              ),
          ],
        ),
      ],
    );
  }
}

final class _HotBoard extends StatelessWidget {
  const _HotBoard({required this.words, required this.onPick});

  final List<String> words;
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

/// The library's 歌单 search answers on `musicSearchSourceIdProvider`.
final class _SonglistResults extends ConsumerStatefulWidget {
  const _SonglistResults({
    required this.query,
    required this.page,
    required this.sourceId,
    required this.onLoadMore,
    this.onOpen,
  });

  final String query;
  final int page;
  final String sourceId;
  final VoidCallback onLoadMore;
  final ValueChanged<MusicPlaylistInfo>? onOpen;

  @override
  ConsumerState<_SonglistResults> createState() => _SonglistResultsState();
}

final class _SonglistResultsState extends ConsumerState<_SonglistResults> {
  int _stalls = 0;
  int _lastLoadMoreLength = -1;

  @override
  void didUpdateWidget(covariant _SonglistResults oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query || oldWidget.sourceId != widget.sourceId) {
      _stalls = 0;
      _lastLoadMoreLength = -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final sourceId = widget.sourceId;
    final pages = <AsyncValue<MusicPlaylistPage>>[
      for (var page = 1; page <= widget.page; page++)
        ref.watch(musicSonglistSearchForProvider((keyword: widget.query, page: page, sourceId: sourceId))),
    ];
    final seen = <String>{};
    final items = <MusicPlaylistInfo>[
      for (final page in pages)
        for (final info in page.value?.items ?? const <MusicPlaylistInfo>[])
          if (seen.add(info.id)) info,
    ];
    final loading = pages.any((page) => page.isLoading);
    final error = pages.where((page) => page.hasError).firstOrNull;
    final total = pages.lastOrNull?.value?.total ?? 0;
    final statedMore = pages.lastOrNull?.value?.hasMore;
    if (!loading && items.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.searchX),
          title: Text(error != null ? t.music.onlineLoadFailed : t.music.noResultsTitle),
          description: Text(error != null && error.error != null ? networkFailureText(error.error!) : t.music.noResultsDescription),
          actions: [
            if (error != null)
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () {
                  for (var page = 1; page <= widget.page; page++) {
                    ref.invalidate(
                      musicSonglistSearchForProvider((keyword: widget.query, page: page, sourceId: sourceId)),
                    );
                  }
                },
                child: Text(t.common.retry),
              ),
          ],
        ),
      );
    }
    final failedIndex = pages.indexWhere((page) => page.hasError);
    final inset = PageLayoutScope.insetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (failedIndex >= 0)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: inset, vertical: DsSpace.s4),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                Expanded(
                  child: Text(
                    t.music.onlineLoadFailed,
                    style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
                  ),
                ),
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () => ref.invalidate(
                    musicSonglistSearchForProvider((
                      keyword: widget.query,
                      page: failedIndex + 1,
                      sourceId: sourceId,
                    )),
                  ),
                  child: Text(t.common.retry),
                ),
              ],
            ),
          ),
        Expanded(
          child: MusicPlaylistGrid<MusicPlaylistInfo>(
            key: PageStorageKey('music-songlist-search-${widget.query}-$sourceId'),
            items: items,
            isLoading: loading,
            hasMore: failedIndex < 0 && (statedMore ?? true) && (total == 0 || items.length < total) && _stalls < 2,
            onLoadMore: () async {
              setState(() {
                _stalls = items.length == _lastLoadMoreLength ? _stalls + 1 : 0;
                _lastLoadMoreLength = items.length;
                widget.onLoadMore();
              });
            },
            itemBuilder: (context, info) => MusicPlaylistCard.online(
              info: info,
              onOpen: () {
                final openOverride = widget.onOpen;
                if (openOverride != null) {
                  openOverride(info);
                } else {
                  pushFromOverlay(
                    context,
                    RouteNames.musicPlaylistFor(sourceId: sourceId, playlistId: info.id, title: info.name),
                  );
                }
              },
              onPlay: () => unawaited(playOnlinePlaylistById(context, ref, sourceId: sourceId, playlistId: info.id)),
            ),
          ),
        ),
      ],
    );
  }
}
