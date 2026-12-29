import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/navigation/shell_navigation.dart' show openModuleLanding, popPageOrOpenModule;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/music/browse/music_lx_browse_providers.dart';
import 'package:pure_live/modules/music/library/downloads/music_downloads.dart' show musicDownloadsProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/library/playlists/music_playlists.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/sources/registry/music_source.dart'
    show musicSourceListProvider, musicSourceProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart';
import 'package:pure_live/modules/music/widgets/music_detail_chrome.dart';
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_playlist_file_actions.dart';
import 'package:pure_live/modules/music/widgets/music_selection.dart';
import 'package:pure_live/modules/music/widgets/music_table_band.dart' show MusicStickyTableBand;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/network/failure_text.dart' show networkFailureText;
import 'package:pure_live/shared/shared.dart' show AppModule, AudienceFormat, NavigationItem;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// The unified pushed playlist/board detail page.
///
/// - `sourceId == 'own'`: one of the viewer's own playlists (`playlistId`).
/// - `playlistId` starting with `chart:`: a chart board (`playlistId` after
///   the prefix is the catalog id, fetched on the board's own source).
/// - otherwise: an online playlist `playlistId` on platform `sourceId`.
///
/// Because it is a real pushed route, Android back, TV BACK, Esc and the
/// top-bar back button all pop one layer naturally, and lists underneath keep
/// their scroll position and state.
final class MusicPlaylistDetailPage extends ConsumerStatefulWidget {
  const MusicPlaylistDetailPage({required this.sourceId, required this.playlistId, this.title, super.key});

  final String sourceId;
  final String playlistId;
  final String? title;

  @override
  ConsumerState<MusicPlaylistDetailPage> createState() => _MusicPlaylistDetailPageState();
}

final class _MusicPlaylistDetailPageState extends ConsumerState<MusicPlaylistDetailPage> {
  final MusicRowSelection _selection = MusicRowSelection();
  final TextEditingController _filterField = TextEditingController();
  bool _searching = false;
  String _filterWords = '';
  bool _collectBusy = false;

  bool get _isChart => widget.playlistId.startsWith('chart:');
  bool get _isOwn => !_isChart && widget.sourceId == 'own';
  String get _chartCatalogId => widget.playlistId.substring('chart:'.length);

  @override
  void dispose() {
    _filterField.dispose();
    super.dispose();
  }

  /// One local back ladder for the bar's back button, Esc, and `PopScope`.
  bool handleBack() {
    if (_selection.selecting) {
      setState(_selection.reset);
      return true;
    }
    if (_searching) {
      setState(() {
        _searching = false;
        _filterWords = '';
        _filterField.clear();
      });
      return true;
    }
    popPageOrOpenModule(
      context,
      ref,
      fallbackModule: AppModule.music,
      fallbackItem: _isChart ? NavigationItem.musicToplist : NavigationItem.musicSonglist,
    );
    return true;
  }

  void _toggleSearch() {
    setState(() {
      if (_searching) {
        _searching = false;
        _filterWords = '';
        _filterField.clear();
      } else {
        _searching = true;
      }
    });
  }

  List<int> _visibleIndices(List<audio.MusicTrack> tracks) {
    final query = _searching ? _filterWords.trim() : '';
    if (query.isEmpty) return [for (var i = 0; i < tracks.length; i++) i];
    return searchPlaylistTrackIndexes(tracks, query);
  }

  Future<void> _writeOr(Future<bool> write) async {
    final ok = await write;
    if (!ok && mounted) {
      showDsToast(context: context, title: context.t.music.playlistWriteFailed, status: DsStatus.danger);
    }
  }

  Future<void> _confirmClearOwn(MusicPlaylist playlist) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.playlistClearTitle(name: playlist.name),
      description: t.music.playlistClearDesc,
      confirmLabel: t.music.playlistClear,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final cleared = await ref.read(musicPlaylistsProvider.notifier).clear(playlist.id);
    if (!mounted) return;
    showDsToast(
      context: context,
      title: cleared ? t.music.playlistClearDone(name: playlist.name) : t.music.libraryClearFailed,
      status: cleared ? DsStatus.success : DsStatus.danger,
    );
  }

  Future<void> _confirmDeleteOwn(MusicPlaylist playlist) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.playlistDeleteTitle(name: playlist.name),
      description: t.music.playlistDeleteDesc,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final deleted = await ref.read(musicPlaylistsProvider.notifier).delete(playlist.id);
    if (!mounted) return;
    if (deleted) {
      if (context.canPop()) {
        context.pop();
      } else {
        popPageOrOpenModule(context, ref, fallbackModule: AppModule.music, fallbackItem: NavigationItem.musicSonglist);
      }
    } else {
      showDsToast(context: context, title: t.music.playlistWriteFailed, status: DsStatus.danger);
    }
  }

  Future<void> _repositionOwn(MusicPlaylist playlist, List<audio.MusicTrack> picked) async {
    if (picked.isEmpty) return;
    final t = context.t;
    final field = TextEditingController();
    final answer = await showAppDialog<String>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: Text(t.music.repositionTitle(count: picked.length)),
        description: TvInputField(
          controller: field,
          autofocus: true,
          clearable: true,
          placeholder: t.music.repositionHint,
          semanticLabel: t.music.selectionReposition,
        ),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(t.common.cancel),
          ),
          ListenableBuilder(
            listenable: field,
            builder: (context, _) => DsButton(
              onPressed: field.text.trim().isEmpty ? null : () => Navigator.of(context).pop(field.text.trim()),
              child: Text(t.common.confirm),
            ),
          ),
        ],
      ),
    );
    field.dispose();
    final position = int.tryParse(answer?.trim() ?? '');
    if (position == null) {
      if ((answer?.trim().isNotEmpty ?? false) && mounted) {
        showDsToast(context: context, title: t.music.repositionHint, status: DsStatus.warning);
      }
      return;
    }
    if (!mounted) return;
    final moved = await ref.read(musicPlaylistsProvider.notifier).moveTracksTo(playlist.id, picked, position);
    if (!mounted) return;
    if (moved) {
      setState(_selection.reset);
    } else {
      showDsToast(context: context, title: t.music.playlistWriteFailed, status: DsStatus.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    Widget shell(String headerTitle, Widget body) => PopScope(
      canPop: !_selection.selecting && !_searching,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) handleBack();
      },
      child: buildMusicDetailRouteShell(
        title: headerTitle,
        onBack: handleBack,
        body: body,
      ),
    );

    if (_isOwn) {
      final playlists = ref.watch(musicPlaylistsProvider);
      final playlist = playlists.where((p) => p.id == widget.playlistId).firstOrNull;
      if (playlist == null) {
        return shell(
          t.music.songlistTabMine,
          musicScrollableCenter(
            DsEmptyState(
              icon: const DsIcon(DsIcons.listMusic),
              title: Text(t.music.collectionMissing),
              description: Text(t.music.collectionMissingDescription),
              actions: [
                DsButton(variant: DsButtonVariant.secondary, onPressed: handleBack, child: Text(t.common.back)),
              ],
            ),
          ),
        );
      }
      return shell(t.music.songlistTabMine, _buildOwnBody(playlist));
    }
    if (_isChart) {
      return shell(t.music.kindChart, _buildChartBody());
    }
    return shell(t.music.kindPlaylist, _buildOnlineBody());
  }

  // ------------------------------------------------------------------ own

  Widget _buildOwnBody(MusicPlaylist playlist) {
    final t = context.t;
    final tracks = playlist.tracks;
    final total = tracks.fold<Duration>(Duration.zero, (sum, s) => sum + (s.duration ?? Duration.zero));
    final covers = <Uri>[];
    for (final track in tracks) {
      final uri = track.coverUri;
      if (uri != null && !covers.contains(uri)) covers.add(uri);
    }
    final player = ref.read(musicPlayerProvider.notifier);
    final nonLocal = [
      for (final track in tracks)
        if (!track.isLocal) track,
    ];
    final hero = MusicDetailHero(
      kind: t.music.songlistTabMine,
      fallbackIcon: DsIcons.listMusic,
      coverUri: covers.firstOrNull,
      mosaicUris: covers,
      fallbackTitle: playlist.name,
      title: playlist.name,
      facts: [
        t.music.songsCount(count: tracks.length),
        if (total > Duration.zero) musicDurationText(total),
        if (playlist.source != null) musicBrowseSourceLabel(ref, t, playlist.source!),
      ],
      onPlayAll: tracks.isEmpty ? null : () => unawaited(player.playAll(tracks)),
      playLabel: t.music.playAll,
      playSemanticLabel: t.music.playAll,
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          leading: const DsIcon(DsIcons.folderPlus, size: 16),
          onPressed: () => unawaited(addLocalFilesToPlaylist(context, ref, playlist)),
          child: Text(t.music.playlistAddLocal),
        ),
      ],
    );

    final moreItems = <Widget>[
      if (tracks.length > 1)
        DsMenuItem(
          leading: const DsIcon(DsIcons.shuffle),
          label: Text(t.music.shuffleOnce),
          onPressed: () => unawaited(player.playAll([...tracks]..shuffle(math.Random()))),
        ),
      if (nonLocal.isNotEmpty)
        DsMenuItem(
          leading: const DsIcon(DsIcons.download),
          label: Text(t.music.downloadAll),
          onPressed: () => unawaited(downloadNonLocalTracks(context, ref, nonLocal, listName: playlist.name)),
        ),
      if (tracks.isNotEmpty)
        DsMenuItem(
          leading: const DsIcon(DsIcons.arrowUpFromLine),
          label: Text(t.music.playlistExport),
          onPressed: () => unawaited(exportOwnPlaylistJson(context, ref, playlist)),
        ),
      if (tracks.isNotEmpty)
        DsMenuItem(
          leading: const DsIcon(DsIcons.copy),
          label: Text(t.music.duplicateTracks),
          onPressed: () => unawaited(showPlaylistDuplicatesDialog(context, playlist.id)),
        ),
      if (playlist.source != null && playlist.sourceListId != null)
        DsMenuItem(
          leading: const DsIcon(DsIcons.refreshCw),
          label: Text(t.music.playlistUpdateOnline),
          onPressed: () => unawaited(updateLinkedPlaylistOnline(context, ref, playlist)),
        ),
      if (tracks.length > 1)
        DsMenuItem.submenu(
          leading: const DsIcon(DsIcons.arrowUpDown),
          label: Text(t.music.playlistSort),
          submenu: [
            for (final (label, sort) in [
              (t.music.sortByTitle, MusicPlaylistSort.title),
              (t.music.sortByArtist, MusicPlaylistSort.artist),
              (t.music.sortByAlbum, MusicPlaylistSort.album),
              (t.music.sortByDuration, MusicPlaylistSort.duration),
              (t.music.sortByShuffle, MusicPlaylistSort.shuffle),
            ])
              DsMenuItem(
                label: Text(label),
                onPressed: () =>
                    unawaited(_writeOr(ref.read(musicPlaylistsProvider.notifier).sortTracks(playlist.id, sort))),
              ),
          ],
        ),
      DsMenuItem(
        leading: const DsIcon(DsIcons.pencil),
        label: Text(t.music.playlistRename),
        onPressed: () => unawaited(renameOwnPlaylistDialog(context, ref, playlist)),
      ),
      DsMenuItem(
        leading: const DsIcon(DsIcons.x),
        label: Text(t.music.playlistClear),
        destructive: true,
        onPressed: tracks.isEmpty ? null : () => unawaited(_confirmClearOwn(playlist)),
      ),
      DsMenuItem(
        leading: const DsIcon(DsIcons.trash2),
        label: Text(t.music.playlistDelete),
        destructive: true,
        onPressed: () => unawaited(_confirmDeleteOwn(playlist)),
      ),
    ];

    final tools = <Widget>[
      _bandIcon(t.music.listSearch, DsIcons.search, tracks.isEmpty ? null : _toggleSearch, active: _searching),
      _bandIcon(
        _selection.selecting ? t.music.selectionCancel : t.music.selectionStart,
        _selection.selecting ? DsIcons.x : DsIcons.listChecks,
        tracks.isEmpty ? null : () => setState(() => _selection.setSelecting(selecting: !_selection.selecting)),
        active: _selection.selecting,
      ),
      _bandMenu(t.music.moreActions, moreItems),
    ];

    return _tracksScroll(
      tracks: tracks,
      hero: hero,
      tools: tools,
      listName: playlist.name,
      ownPlaylist: playlist,
      emptyActions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          leading: const DsIcon(DsIcons.folderPlus, size: 16),
          onPressed: () => unawaited(addLocalFilesToPlaylist(context, ref, playlist)),
          child: Text(t.music.playlistAddLocal),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- online

  Widget _buildOnlineBody() {
    final t = context.t;
    final key = (sourceId: widget.sourceId, id: widget.playlistId);
    final detail = ref.watch(musicSourcePlaylistDetailForProvider(key));
    return detail.when(
      skipLoadingOnReload: true,
      loading: () => musicScrollableCenter(const MusicBrowseLoading()),
      error: (error, _) => musicScrollableCenter(
        DsEmptyState(
          icon: const DsIcon(DsIcons.cloudOff),
          title: Text(t.music.onlineLoadFailed),
          description: Text(networkFailureText(error)),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => ref.invalidate(musicSourcePlaylistDetailForProvider(key)),
              child: Text(t.common.retry),
            ),
          ],
        ),
      ),
      data: (entry) {
        final (info, tracks) = entry;
        final sourceLabel = musicBrowseSourceLabel(ref, t, widget.sourceId);
        final player = ref.read(musicPlayerProvider.notifier);
        final total = tracks.fold<Duration>(Duration.zero, (sum, s) => sum + (s.duration ?? Duration.zero));
        final coverUrl = info.cover.trim().isNotEmpty ? info.cover.trim() : null;
        final nonLocal = [
          for (final track in tracks)
            if (!track.isLocal) track,
        ];
        final hero = MusicDetailHero(
          kind: '$sourceLabel · ${t.music.songlistTabOnline}',
          fallbackIcon: DsIcons.listMusic,
          // Detail response's own original cover URL — never a cropped mosaic cell.
          coverUri: coverUrl == null
              ? tracks.where((s) => s.coverUri != null).firstOrNull?.coverUri
              : Uri.tryParse(coverUrl),
          fallbackTitle: info.name,
          title: info.name.isEmpty ? (widget.title ?? info.name) : info.name,
          facts: [
            if (info.author.trim().isNotEmpty) info.author.trim(),
            if (info.playCount > 0) t.music.playsCount(count: AudienceFormat.format(info.playCount)),
            t.music.songsCount(count: tracks.length),
            if (total > Duration.zero) musicDurationText(total),
          ],
          onPlayAll: tracks.isEmpty ? null : () => unawaited(player.playAll(tracks)),
          playLabel: t.music.playAll,
          playSemanticLabel: t.music.playAll,
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              loading: _collectBusy,
              leading: const DsIcon(DsIcons.plus, size: 16),
              onPressed: _collectBusy || tracks.isEmpty
                  ? null
                  : () async {
                      setState(() => _collectBusy = true);
                      try {
                        await importOnlinePlaylistToOwn(
                          context,
                          ref,
                          sourceId: widget.sourceId,
                          info: info,
                          name: info.name,
                          initialTracks: tracks,
                        );
                      } finally {
                        if (mounted) setState(() => _collectBusy = false);
                      }
                    },
              child: Text(t.music.onlineCollect),
            ),
          ],
        );
        final moreItems = <Widget>[
          if (tracks.length > 1)
            DsMenuItem(
              leading: const DsIcon(DsIcons.shuffle),
              label: Text(t.music.shuffleOnce),
              onPressed: () => unawaited(player.playAll([...tracks]..shuffle(math.Random()))),
            ),
          if (nonLocal.isNotEmpty)
            DsMenuItem(
              leading: const DsIcon(DsIcons.download),
              label: Text(t.music.downloadAll),
              onPressed: () => unawaited(downloadNonLocalTracks(context, ref, nonLocal, listName: info.name)),
            ),
        ];
        final tools = <Widget>[
          _bandIcon(t.music.listSearch, DsIcons.search, tracks.isEmpty ? null : _toggleSearch, active: _searching),
          _bandIcon(
            _selection.selecting ? t.music.selectionCancel : t.music.selectionStart,
            _selection.selecting ? DsIcons.x : DsIcons.listChecks,
            tracks.isEmpty ? null : () => setState(() => _selection.setSelecting(selecting: !_selection.selecting)),
            active: _selection.selecting,
          ),
          if (moreItems.isNotEmpty) _bandMenu(t.music.moreActions, moreItems),
        ];
        return _tracksScroll(tracks: tracks, hero: hero, tools: tools, listName: info.name);
      },
    );
  }

  // ----------------------------------------------------------------- chart

  Widget _buildChartBody() {
    final t = context.t;
    final catalogId = _chartCatalogId;
    final sources = ref.watch(musicSourceListProvider);
    final defaultSource = ref.read(musicSourceProvider).id;
    final mapped = musicCatalogSourceIdOf(catalogId, sources, fallbackSourceId: widget.sourceId);
    final sourceId = sources.any((s) => s.id == mapped)
        ? mapped
        : (widget.sourceId.isNotEmpty ? widget.sourceId : defaultSource);
    final query = (sourceId: sourceId, catalogId: catalogId, name: widget.title ?? '');
    final items = ref.watch(musicSourceCatalogItemsForProvider(query));
    final boards = ref.watch(musicSourceCatalogsForProvider(sourceId)).value ?? const <audio.MusicCatalog>[];
    final metaBoard = boards.where((b) => b.id == catalogId).firstOrNull;
    final sourceLabel = musicBrowseSourceLabel(ref, t, sourceId);

    return items.when(
      skipLoadingOnReload: true,
      loading: () => musicScrollableCenter(const MusicBrowseLoading()),
      error: (error, _) => musicScrollableCenter(
        DsEmptyState(
          icon: const DsIcon(DsIcons.trophy),
          title: Text(t.music.chartsFailed),
          description: Text(networkFailureText(error)),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => ref.invalidate(musicSourceCatalogItemsForProvider(query)),
              child: Text(t.common.retry),
            ),
          ],
        ),
      ),
      data: (page) {
        final songs = page.items;
        final catalog = page.catalog ?? metaBoard ?? audio.MusicCatalog(id: catalogId, name: widget.title ?? '');
        final name = catalog.name.isNotEmpty ? catalog.name : (widget.title ?? catalogId);
        final coverUri = catalog.coverUri ?? songs.where((s) => s.coverUri != null).firstOrNull?.coverUri;
        final total = songs.fold<Duration>(Duration.zero, (sum, s) => sum + (s.duration ?? Duration.zero));
        final player = ref.read(musicPlayerProvider.notifier);
        final nonLocal = [
          for (final track in songs)
            if (!track.isLocal) track,
        ];
        final hero = MusicDetailHero(
          kind: '$sourceLabel · ${t.music.discoverCharts}',
          fallbackIcon: DsIcons.trophy,
          coverUri: coverUri,
          fallbackTitle: name,
          title: name,
          facts: [
            t.music.songsCount(count: songs.length),
            if (total > Duration.zero) musicDurationText(total),
          ],
          description: catalog.description,
          onPlayAll: songs.isEmpty ? null : () => unawaited(player.playAll(songs)),
          playLabel: t.music.playAll,
          playSemanticLabel: t.music.playAll,
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              loading: _collectBusy,
              leading: const DsIcon(DsIcons.listPlus, size: 16),
              onPressed: _collectBusy || songs.isEmpty
                  ? null
                  : () async {
                      setState(() => _collectBusy = true);
                      try {
                        await collectChartBoardToOwn(
                          context,
                          ref,
                          sourceId: sourceId,
                          catalog: catalog,
                          loadTracks: () async {
                            final fresh = await ref.read(musicSourceCatalogItemsForProvider(query).future);
                            return fresh.items;
                          },
                        );
                      } finally {
                        if (mounted) setState(() => _collectBusy = false);
                      }
                    },
              child: Text(t.music.boardCollect),
            ),
          ],
        );
        final moreItems = <Widget>[
          if (songs.length > 1)
            DsMenuItem(
              leading: const DsIcon(DsIcons.shuffle),
              label: Text(t.music.shuffleOnce),
              onPressed: () => unawaited(player.playAll([...songs]..shuffle(math.Random()))),
            ),
          if (nonLocal.isNotEmpty)
            DsMenuItem(
              leading: const DsIcon(DsIcons.download),
              label: Text(t.music.downloadAll),
              onPressed: () => unawaited(downloadNonLocalTracks(context, ref, nonLocal, listName: name)),
            ),
        ];
        final tools = <Widget>[
          _bandIcon(t.music.listSearch, DsIcons.search, songs.isEmpty ? null : _toggleSearch, active: _searching),
          _bandIcon(
            _selection.selecting ? t.music.selectionCancel : t.music.selectionStart,
            _selection.selecting ? DsIcons.x : DsIcons.listChecks,
            songs.isEmpty ? null : () => setState(() => _selection.setSelecting(selecting: !_selection.selecting)),
            active: _selection.selecting,
          ),
          if (moreItems.isNotEmpty) _bandMenu(t.music.moreActions, moreItems),
        ];
        return _tracksScroll(tracks: songs, hero: hero, tools: tools, listName: name, ranked: true);
      },
    );
  }

  // ------------------------------------------------------------ shared body

  Widget _tracksScroll({
    required List<audio.MusicTrack> tracks,
    required Widget hero,
    required List<Widget> tools,
    required String listName,
    MusicPlaylist? ownPlaylist,
    bool ranked = false,
    List<Widget> emptyActions = const <Widget>[],
  }) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    final player = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favController = ref.read(musicFavouritesProvider.notifier);
    final indices = _visibleIndices(tracks);
    final visibleTracks = [for (final i in indices) tracks[i]];
    final picked = _selection.pickedOf(visibleTracks);

    if (tracks.isEmpty) {
      return CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: hero),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16, vertical: DsSpace.s24),
              child: Center(
                child: DsEmptyState(
                  icon: const DsIcon(DsIcons.listMusic),
                  title: Text(t.music.playlistEmptyTitle),
                  description: Text(t.music.playlistEmptyDescription),
                  actions: [
                    ...emptyActions,
                    if (ownPlaylist != null)
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: _goDiscover,
                        child: Text(t.music.goDiscover),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    final above = <Widget>[
      if (_searching)
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
          child: ref.watch(adaptiveDeviceProvider.select((d) => d.isTv))
              ? TvInputField(
                  controller: _filterField,
                  autofocus: true,
                  clearable: true,
                  placeholder: t.music.listSearch,
                  semanticLabel: t.music.listSearch,
                  onChanged: (value) => setState(() => _filterWords = value),
                )
              : DsSearchField(
                  controller: _filterField,
                  autofocus: true,
                  placeholder: t.music.listSearch,
                  semanticLabel: t.music.listSearch,
                  onChanged: (value) => setState(() => _filterWords = value),
                ),
        ),
      if (_selection.selecting)
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
          child: MusicSelectionBar(
            rangeMode: _selection.rangeMode,
            pickedCount: picked.length,
            totalCount: visibleTracks.length,
            onRangeModeChanged: (value) => setState(() => _selection.rangeMode = value),
            onToggleAll: () => setState(() => _selection.toggleAll(visibleTracks.length)),
            verbs: [
              _selBtn(t.music.playAll, DsIcons.play, picked.isEmpty ? null : () => unawaited(_playPicked(picked))),
              _selBtn(
                t.music.playNext,
                DsIcons.listPlus,
                picked.isEmpty ? null : () => unawaited(player.playNextMany(picked)),
              ),
              _selBtn(
                t.music.addToPlaylist,
                DsIcons.listMusic,
                picked.isEmpty ? null : () => unawaited(showAddTracksToPlaylistDialog(context, ref, picked)),
              ),
              if (picked.any((s) => !s.isLocal))
                _selBtn(
                  t.music.selectionDownload,
                  DsIcons.download,
                  picked.isEmpty ? null : () => unawaited(_downloadPicked(picked, listName)),
                ),
              if (ownPlaylist != null) ...[
                _selBtn(
                  t.music.selectionMoveTo,
                  DsIcons.arrowRightLeft,
                  picked.isEmpty
                      ? null
                      : () => unawaited(showMoveTracksToPlaylistDialog(context, ref, ownPlaylist.id, picked)),
                ),
                _selBtn(
                  t.music.selectionReposition,
                  DsIcons.arrowUpDown,
                  picked.isEmpty ? null : () => unawaited(_repositionOwn(ownPlaylist, picked)),
                ),
                _selBtn(
                  t.music.selectionRemove,
                  DsIcons.x,
                  picked.isEmpty
                      ? null
                      : () => unawaited(
                          _removePickedOwn(ownPlaylist, [
                            for (var p = 0; p < visibleTracks.length; p++)
                              if (_selection.isPicked(p)) indices[p],
                          ]),
                        ),
                ),
              ],
            ],
          ),
        ),
    ];

    if (indices.isEmpty) {
      return CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: hero),
          MusicStickyTableBand(leading: _countLabel(0, tracks.length), tools: tools, above: above),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(DsSpace.s24),
              child: Center(
                child: DsEmptyState(
                  icon: const DsIcon(DsIcons.searchX),
                  title: Text(t.music.listSearchEmpty),
                  description: Text(t.music.listSearchEmptyDesc),
                ),
              ),
            ),
          ),
        ],
      );
    }

    final showHeartInline = ownPlaylist != null;
    return CustomScrollView(
      key: PageStorageKey('music-playlist-detail-${widget.sourceId}-${widget.playlistId}'),
      slivers: [
        SliverToBoxAdapter(child: hero),
        MusicStickyTableBand(
          leading: _countLabel(visibleTracks.length, tracks.length),
          tools: tools,
          above: above,
          showFavouriteInline: showHeartInline,
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24),
          sliver: SliverList.builder(
            itemCount: visibleTracks.length,
            itemBuilder: (context, position) {
              final originalIndex = indices[position];
              final song = tracks[originalIndex];
              final searching = indices.length != tracks.length || _filterWords.trim().isNotEmpty;
              return MusicSongRow(
                track: song,
                number: ranked ? originalIndex + 1 : position + 1,
                ranked: ranked,
                playing: playingKey == musicTrackKey(song),
                favourite: favourites.contains(song),
                selecting: _selection.selecting,
                selected: _selection.selecting && _selection.isPicked(position),
                onSelected: () => setState(() {
                  if (_selection.rangeMode) {
                    _selection.rangeAt(visibleTracks.length, position);
                  } else {
                    _selection.toggleAt(position);
                  }
                }),
                onPlay: () => unawaited(player.playAll(visibleTracks, index: position)),
                onFavourite: () => unawaited(favController.toggle(song)),
                showFavouriteInline: showHeartInline,
                onRemove: ownPlaylist != null
                    ? () => unawaited(
                        _writeOr(
                          ref.read(musicPlaylistsProvider.notifier).removeTracksAt(ownPlaylist.id, [originalIndex]),
                        ),
                      )
                    : null,
                onPlayNext: () => unawaited(player.playNext(song)),
                onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
                onDownload: song.isLocal
                    ? null
                    : () => unawaited(downloadTrackWithToast(context, ref, song, listName: listName)),
                onToggleSource: song.isLocal
                    ? null
                    : () => unawaited(
                        showToggleSourceDialog(
                          context,
                          ref,
                          song,
                          onSwapped: ownPlaylist != null
                              ? (swapped) => unawaited(
                                  ref.read(musicPlaylistsProvider.notifier).replaceTrack(ownPlaylist.id, song, swapped),
                                )
                              : null,
                        ),
                      ),
                onMoveUp: ownPlaylist != null && !searching && originalIndex > 0
                    ? () => unawaited(
                        _writeOr(
                          ref
                              .read(musicPlaylistsProvider.notifier)
                              .moveTrack(ownPlaylist.id, originalIndex, originalIndex - 1),
                        ),
                      )
                    : null,
                onMoveDown: ownPlaylist != null && !searching && originalIndex < tracks.length - 1
                    ? () => unawaited(
                        _writeOr(
                          ref
                              .read(musicPlaylistsProvider.notifier)
                              .moveTrack(ownPlaylist.id, originalIndex, originalIndex + 1),
                        ),
                      )
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _countLabel(int shown, int total) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Text(
      shown == total ? t.music.songsCount(count: total) : '${t.music.songsCount(count: shown)} / $total',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.caption.copyWith(color: colors.textMuted),
    );
  }

  Widget _bandIcon(String label, DsIconData icon, VoidCallback? onPressed, {bool active = false}) {
    return DsTooltip(
      excludeFromSemantics: true,
      message: label,
      child: DsButton.icon(
        variant: active ? DsButtonVariant.tinted : DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: label,
        onPressed: onPressed,
        icon: DsIcon(icon, size: 16),
      ),
    );
  }

  Widget _bandMenu(String label, List<Widget> items) => DsMenuAnchor(
    semanticLabel: label,
    align: DsAlign.end,
    items: items,
    builder: (context, controller, _) => DsTooltip(
      excludeFromSemantics: true,
      message: label,
      child: DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: label,
        onPressed: controller.toggle,
        icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
      ),
    ),
  );

  Widget _selBtn(String label, DsIconData icon, VoidCallback? onPressed) => DsButton(
    variant: DsButtonVariant.secondary,
    size: DsSize.sm,
    leading: DsIcon(icon, size: 15),
    onPressed: onPressed,
    child: Text(label),
  );

  void _goDiscover() {
    openModuleLanding(context, ref, module: AppModule.music, item: NavigationItem.musicDiscover);
  }

  Future<void> _playPicked(List<audio.MusicTrack> picked) async {
    await ref.read(musicPlayerProvider.notifier).playAll(picked);
    if (mounted) setState(_selection.reset);
  }

  Future<void> _downloadPicked(List<audio.MusicTrack> picked, String listName) async {
    final nonLocal = [
      for (final track in picked)
        if (!track.isLocal) track,
    ];
    if (nonLocal.isEmpty) return;
    final queued = await ref.read(musicDownloadsProvider.notifier).downloadAll(nonLocal, listName: listName);
    if (!mounted) return;
    showDsToast(
      context: context,
      title: context.t.music.downloadAllQueued(count: queued),
      status: queued > 0 ? DsStatus.success : DsStatus.warning,
    );
  }

  Future<void> _removePickedOwn(MusicPlaylist playlist, List<int> originalPositions) async {
    if (originalPositions.isEmpty) return;
    final confirmed = await showAppConfirm(
      context: context,
      title: context.t.music.selectionRemoveConfirmTitle(count: originalPositions.length),
      description: context.t.music.selectionRemoveConfirmDesc,
      confirmLabel: context.t.music.selectionRemove,
      cancelLabel: context.t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final removed = await ref.read(musicPlaylistsProvider.notifier).removeTracksAt(playlist.id, originalPositions);
    if (!mounted) return;
    if (removed) {
      setState(_selection.reset);
      showDsToast(
        context: context,
        title: context.t.music.selectionRemoveDone(count: originalPositions.length),
        status: DsStatus.success,
      );
    } else {
      showDsToast(context: context, title: context.t.music.playlistWriteFailed, status: DsStatus.danger);
    }
  }
}
