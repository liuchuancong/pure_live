import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:path/path.dart' as p;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/library/catalog/music_catalog.dart';
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/library/local/music_local.dart'
    show MusicLocalController, MusicLocalState, musicLocalProvider;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicPlaylistGrid;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_catalog_cards.dart' show MusicCatalogCard;
import 'package:pure_live/modules/music/widgets/music_detail_chrome.dart' show musicScrollableCenter;
import 'package:pure_live/modules/music/widgets/music_detail_tracks_view.dart'
    show musicBandIconButton, musicBandMenuButton, musicSelectionVerbButton;
import 'package:pure_live/modules/music/widgets/music_dislikes_panel.dart' show showMusicDislikesPanel;
import 'package:pure_live/modules/music/widgets/music_selection.dart';
import 'package:pure_live/modules/music/widgets/music_tag_edit.dart' show showEditTrackTagsPanel;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/shared.dart' show MusicShelf, SkeletonGrid, SkeletonRows, showAppConfirm;

/// The local view's shelves: the file list, 专辑/艺人/流派 groupings and the
/// folder tree browser.
enum _LocalTab {
  songs,
  albums,
  artists,
  genres,
  folders;

  MusicCatalogKind? get catalogKind => switch (this) {
    _LocalTab.songs => null,
    _LocalTab.albums => MusicCatalogKind.album,
    _LocalTab.artists => MusicCatalogKind.artist,
    _LocalTab.genres => MusicCatalogKind.genre,
    _LocalTab.folders => MusicCatalogKind.folder,
  };
}

enum _LocalSort { fileOrder, title, artist, album, duration, added }

/// 本地音乐 page body: one compact toolbar row of actions, `DsTabs` shelves,
/// and either the filtered song table, catalog cards, or the folder tree.
final class MusicLocalView extends ConsumerStatefulWidget {
  const MusicLocalView({super.key});

  @override
  ConsumerState<MusicLocalView> createState() => MusicLocalViewState();
}

final class MusicLocalViewState extends ConsumerState<MusicLocalView> {
  _LocalTab _tab = _LocalTab.songs;
  _LocalSort _sort = _LocalSort.fileOrder;
  final TextEditingController _filter = TextEditingController();
  String _filterWords = '';
  bool _filterExpanded = false;

  final MusicRowSelection _selection = MusicRowSelection();

  void _setSelecting({required bool selecting}) {
    setState(() => _selection.setSelecting(selecting: selecting));
  }

  List<audio.MusicTrack> _shown(List<audio.MusicTrack> tracks) {
    final needle = _filterWords.trim().toLowerCase();
    final matched = needle.isEmpty
        ? tracks
        : [
            for (final track in tracks)
              if (track.title.toLowerCase().contains(needle) ||
                  track.artist.toLowerCase().contains(needle) ||
                  track.album.toLowerCase().contains(needle))
                track,
          ];
    return switch (_sort) {
      _LocalSort.fileOrder => matched,
      _LocalSort.title => [...matched]..sort(_byTitle),
      _LocalSort.artist =>
        [...matched]..sort((a, b) {
          final byArtist = a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
          return byArtist != 0 ? byArtist : _byTitle(a, b);
        }),
      _LocalSort.album =>
        [...matched]..sort((a, b) {
          final byAlbum = a.album.toLowerCase().compareTo(b.album.toLowerCase());
          return byAlbum != 0 ? byAlbum : _byTitle(a, b);
        }),
      _LocalSort.duration =>
        [...matched]..sort((a, b) {
          final left = a.duration;
          final right = b.duration;
          if (left == null && right == null) return _byTitle(a, b);
          if (left == null) return 1;
          if (right == null) return -1;
          return left.compareTo(right);
        }),
      _LocalSort.added =>
        [...matched]..sort((a, b) {
          final left = '${a.metadata['addedMs'] ?? ''}';
          final right = '${b.metadata['addedMs'] ?? ''}';
          if (left.isEmpty && right.isEmpty) return _byTitle(a, b);
          if (left.isEmpty) return 1;
          if (right.isEmpty) return -1;
          return right.compareTo(left);
        }),
    };
  }

  static int _byTitle(audio.MusicTrack a, audio.MusicTrack b) => a.title.toLowerCase().compareTo(b.title.toLowerCase());

  String _sortLabel(_LocalSort sort, Translations t) => switch (sort) {
    _LocalSort.fileOrder => t.music.sortByDefault,
    _LocalSort.title => t.music.sortByTitle,
    _LocalSort.artist => t.music.sortByArtist,
    _LocalSort.album => t.music.sortByAlbum,
    _LocalSort.duration => t.music.sortByDuration,
    _LocalSort.added => t.music.sortByAdded,
  };

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  Future<void> _addFolder(BuildContext context) async {
    final t = context.t;
    try {
      final selected = (await FilePicker.pickDirectory(dialogTitle: t.music.localAddFolder))?.toFilePath();
      if (selected == null || selected.trim().isEmpty || !context.mounted) return;
      await ref.read(musicLocalProvider.notifier).addRoot(selected);
    } on Object catch (failure) {
      if (context.mounted) {
        showDsToast(
          context: context,
          title: t.music.localFolderFailed(error: '$failure'),
          status: DsStatus.danger,
        );
      }
    }
  }

  Future<void> _removeRoot(String root) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.localRemoveFolder,
      description: t.music.localRemoveFolderDesc,
      confirmLabel: t.music.localRemoveFolder,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    unawaited(ref.read(musicLocalProvider.notifier).removeRoot(root));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final inset = PageLayoutScope.insetOf(context);
    final state = ref.watch(musicLocalProvider);
    final controller = ref.read(musicLocalProvider.notifier);

    final sortMenu = DsMenuAnchor(
      semanticLabel: t.music.playlistSort,
      align: DsAlign.end,
      items: [
        for (final candidate in _LocalSort.values)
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
        semanticLabel: '${t.music.playlistSort} · ${_sortLabel(_sort, t)}',
        onPressed: menu.toggle,
        icon: const DsIcon(DsIcons.arrowUpDown, size: 16),
      ),
    );

    final moreItems = <Widget>[
      DsMenuItem(
        leading: const DsIcon(DsIcons.ban),
        label: Text(t.music.dislikesManage),
        onPressed: () => unawaited(showMusicDislikesPanel(context)),
      ),
    ];

    final toolButtons = <Widget>[
      if (state.tracks.isNotEmpty || _selection.selecting)
        musicBandIconButton(
          label: _selection.selecting ? t.music.selectionCancel : t.music.selectionStart,
          icon: _selection.selecting ? DsIcons.x : DsIcons.listChecks,
          onPressed: () => _setSelecting(selecting: !_selection.selecting),
          active: _selection.selecting,
        ),
      musicBandIconButton(
        label: t.music.localFilterHint,
        icon: DsIcons.search,
        onPressed: () => setState(() {
          if (_filterExpanded) {
            _filterExpanded = false;
            _filter.clear();
            _filterWords = '';
          } else {
            _filterExpanded = true;
          }
        }),
        active: _filterExpanded,
      ),
      if (_tab == _LocalTab.songs) sortMenu,
      musicBandIconButton(
        label: t.music.localRescan,
        icon: DsIcons.refreshCw,
        onPressed: state.loading ? null : () => unawaited(controller.rescan()),
      ),
      musicBandMenuButton(label: t.music.moreActions, items: moreItems),
    ];

    final addFolderButton = LayoutBuilder(
      builder: (context, constraints) {
        final wide = MediaQuery.sizeOf(context).width >= 640 && MediaQuery.textScalerOf(context).scale(14) <= 21;
        return wide
            ? DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.folderPlus, size: 16),
                onPressed: () => unawaited(_addFolder(context)),
                child: Text(t.music.localAddFolder),
              )
            : musicBandIconButton(
                label: t.music.localAddFolder,
                icon: DsIcons.folderPlus,
                onPressed: () => unawaited(_addFolder(context)),
              );
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s4),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final rowW = constraints.maxWidth;
              return Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(
                    child: Text(
                      state.tracks.isEmpty ? t.music.localHint : t.music.localFiles(count: state.tracks.length),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                  ),
                  ...toolButtons,
                  if (rowW >= 360)
                    addFolderButton
                  else
                    musicBandIconButton(
                      label: t.music.localAddFolder,
                      icon: DsIcons.folderPlus,
                      onPressed: () => unawaited(_addFolder(context)),
                    ),
                ],
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s4),
          child: DsTabs<_LocalTab>(
            value: _tab,
            onChanged: (value) => setState(() {
              if (value != _LocalTab.songs) _setSelecting(selecting: false);
              _tab = value;
            }),
            style: kMusicFeedTabsStyle,
            tabs: [
              DsTab(value: _LocalTab.songs, label: Text(t.music.localTabSongs)),
              DsTab(value: _LocalTab.albums, label: Text(t.music.localTabAlbums)),
              DsTab(value: _LocalTab.artists, label: Text(t.music.localTabArtists)),
              DsTab(value: _LocalTab.genres, label: Text(t.music.localTabGenres)),
              DsTab(value: _LocalTab.folders, label: Text(t.music.localTabFolders)),
            ],
            semanticLabel: t.music.discoverLocal,
          ),
        ),
        if (_tab == _LocalTab.songs && _filterExpanded)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: DsTextField(
              controller: _filter,
              clearable: true,
              autofocus: true,
              placeholder: t.music.localFilterHint,
              semanticLabel: t.music.localFilterHint,
              onChanged: (words) => setState(() => _filterWords = words),
            ),
          ),
        Expanded(
          child: switch (_tab) {
            _LocalTab.songs => _songsTab(context, state: state, controller: controller),
            _LocalTab.folders => _FolderTreeBrowser(local: state),
            _ when _tab.catalogKind != null => _CatalogShelf(tab: _tab, local: state),
            _ => const SizedBox.shrink(),
          },
        ),
      ],
    );
  }

  Widget _songsTab(BuildContext context, {required MusicLocalState state, required MusicLocalController controller}) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final player = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favController = ref.read(musicFavouritesProvider.notifier);
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );

    if (state.loading) {
      return const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonRows(rows: 6));
    }
    if (state.error != null) {
      return musicScrollableCenter(
        DsEmptyState(
          icon: DsIcon(MusicView.local.icon),
          title: Text(t.music.localFailed),
          description: Text(state.error!),
          actions: [DsButton(onPressed: () => unawaited(controller.rescan()), child: Text(t.common.retry))],
        ),
      );
    }

    final downloadKey = state.downloadRoot.trim().isEmpty ? null : p.canonicalize(state.downloadRoot);
    final added = [
      for (final root in state.roots)
        if (root.trim().isNotEmpty && p.canonicalize(root) != downloadKey) root,
    ];
    final roots = <String>[?state.downloadRoot.trim().isNotEmpty ? state.downloadRoot : null, ...added];
    final shown = _shown(state.tracks);
    final picked = _selection.pickedOf(shown);
    final showRootsShelf = roots.isNotEmpty;

    if (state.tracks.isEmpty) {
      return Column(
        children: [
          if (showRootsShelf) _rootsShelf(roots, state.downloadRoot),
          Expanded(
            child: musicScrollableCenter(
              DsEmptyState(
                icon: DsIcon(MusicView.local.icon),
                title: Text(t.music.localEmptyTitle),
                description: Text(t.music.localEmptyDescription),
                actions: [
                  DsButton(
                    leading: const DsIcon(DsIcons.folderPlus, size: 16),
                    onPressed: () => unawaited(_addFolder(context)),
                    child: Text(t.music.localAddFolder),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showRootsShelf) _rootsShelf(roots, state.downloadRoot),
        if (_selection.selecting)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
            child: MusicSelectionBar(
              rangeMode: _selection.rangeMode,
              pickedCount: picked.length,
              totalCount: shown.length,
              onRangeModeChanged: (value) => setState(() => _selection.rangeMode = value),
              onToggleAll: () => setState(() => _selection.toggleAll(shown.length)),
              verbs: [
                musicSelectionVerbButton(
                  t.music.playAll,
                  DsIcons.play,
                  picked.isEmpty
                      ? null
                      : () async {
                          await player.playAll(picked);
                          if (mounted) _setSelecting(selecting: false);
                        },
                ),
                musicSelectionVerbButton(
                  t.music.playNext,
                  DsIcons.listPlus,
                  picked.isEmpty ? null : () => unawaited(player.playNextMany(picked)),
                ),
                musicSelectionVerbButton(
                  t.music.addToPlaylist,
                  DsIcons.listMusic,
                  picked.isEmpty ? null : () => unawaited(showAddTracksToPlaylistDialog(context, ref, picked)),
                ),
              ],
            ),
          ),
        Expanded(
          child: shown.isEmpty
              ? musicScrollableCenter(
                  DsEmptyState(
                    icon: DsIcon(MusicView.local.icon),
                    title: Text(t.music.noResultsTitle),
                    actions: [
                      if (_filterWords.isNotEmpty)
                        DsButton(
                          variant: DsButtonVariant.secondary,
                          onPressed: () => setState(() {
                            _filter.clear();
                            _filterWords = '';
                          }),
                          child: Text(t.common.retry),
                        ),
                    ],
                  ),
                )
              : ListView.builder(
                  key: const PageStorageKey('music-local'),
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24),
                  itemCount: shown.length + 2,
                  itemBuilder: (context, offset) {
                    if (offset == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: DsSpace.s4),
                        child: Row(
                          spacing: DsSpace.s8,
                          children: [
                            DsButton(
                              variant: DsButtonVariant.primary,
                              size: DsSize.sm,
                              leading: const DsIcon(DsIcons.play, size: 16),
                              onPressed: () => unawaited(player.playAll(shown)),
                              child: Text(t.music.playAll),
                            ),
                          ],
                        ),
                      );
                    }
                    if (offset == 1) return const MusicSongTableHeader();
                    final index = offset - 2;
                    final song = shown[index];
                    return MusicSongRow(
                      track: song,
                      number: index + 1,
                      playing: playingKey == musicTrackKey(song),
                      favourite: favourites.contains(song),
                      selecting: _selection.selecting,
                      selected: _selection.isPicked(index),
                      onSelected: () => setState(() {
                        if (_selection.rangeMode) {
                          _selection.rangeAt(shown.length, index);
                        } else {
                          _selection.toggleAt(index);
                        }
                      }),
                      subtitle: song.artist.isNotEmpty
                          ? null
                          : (song.localPath == null ? null : musicFileNameOf(song.localPath!)),
                      onPlay: () => unawaited(player.playAll(shown, index: index)),
                      onFavourite: () => unawaited(favController.toggle(song)),
                      onPlayNext: () => unawaited(player.playNext(song)),
                      onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
                      onEditTags: song.isLocal ? () => unawaited(showEditTrackTagsPanel(context, ref, song)) : null,
                      allowDownload: false,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _rootsShelf(List<String> roots, String downloadRoot) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        PageLayoutScope.insetOf(context),
        DsSpace.s4,
        PageLayoutScope.insetOf(context),
        DsSpace.s8,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemW = (constraints.maxWidth * 0.72).clamp(208.0, 268.0);
          final shelfH = MediaQuery.textScalerOf(context).scale(72);
          return SizedBox(
            height: shelfH,
            child: MusicShelf(
              height: shelfH,
              itemWidth: itemW,
              itemCount: roots.length,
              itemBuilder: (context, index) {
                final root = roots[index];
                final isDownloadRoot = root == downloadRoot;
                final name = p.basename(root);
                return DsPressable(
                  onPressed: () => setState(() => _tab = _LocalTab.folders),
                  semanticLabel: name.isEmpty ? root : name,
                  builder: (context, states, _) {
                    final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
                      decoration: DsBoxDecoration(
                        color: lit ? colorsHover(context) : DsTheme.colorsOf(context).surface,
                        borderRadius: BorderRadius.circular(DsTheme.of(context).radii.card),
                        shadows: [DsShadow.innerRing(DsTheme.colorsOf(context).border)],
                      ),
                      child: Row(
                        spacing: DsSpace.s12,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: DsTheme.colorsOf(context).accentTint,
                              borderRadius: BorderRadius.circular(DsTheme.of(context).radii.control(8)),
                            ),
                            child: Center(
                              child: DsIcon(DsIcons.folder, size: 16, color: DsTheme.colorsOf(context).accentText),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              spacing: 1,
                              children: [
                                Text(
                                  isDownloadRoot ? context.t.music.downloadDirectory : (name.isEmpty ? root : name),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: DsTheme.of(context).typography.label.copyWith(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  root,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: DsTheme.of(context).typography.caption
                                      .copyWith(color: DsTheme.colorsOf(context).textMuted),
                                ),
                              ],
                            ),
                          ),
                          if (!isDownloadRoot)
                            DsButton.icon(
                              variant: DsButtonVariant.ghost,
                              size: DsSize.xs,
                              semanticLabel: context.t.music.localRemoveFolder,
                              onPressed: () => unawaited(_removeRoot(root)),
                              icon: const DsIcon(DsIcons.x, size: 14),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  static Color colorsHover(BuildContext context) => DsTheme.colorsOf(context).hover;
}

/// One catalog shelf of the local view: the album, artist or genre cards.
final class _CatalogShelf extends ConsumerWidget {
  const _CatalogShelf({required this.tab, required this.local});

  final _LocalTab tab;
  final MusicLocalState local;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final kind = tab.catalogKind!;
    final groups = ref.watch(musicCatalogGroupsProvider(kind));
    if (local.loading) {
      return const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonGrid());
    }
    if (local.error != null) {
      return musicScrollableCenter(
        DsEmptyState(
          icon: DsIcon(MusicView.local.icon),
          title: Text(t.music.localFailed),
          description: Text(local.error!),
          actions: [
            DsButton(
              onPressed: () => unawaited(ref.read(musicLocalProvider.notifier).rescan()),
              child: Text(t.common.retry),
            ),
          ],
        ),
      );
    }
    if (groups.isEmpty) {
      return musicScrollableCenter(
        DsEmptyState(
          icon: DsIcon(MusicCatalogCard.iconOf(kind)),
          title: Text(switch (kind) {
            MusicCatalogKind.album => t.music.catalogAlbumsEmptyTitle,
            MusicCatalogKind.artist => t.music.catalogArtistsEmptyTitle,
            MusicCatalogKind.genre => t.music.catalogGenresEmptyTitle,
            MusicCatalogKind.folder => t.music.localEmptyTitle,
          }),
          description: Text(switch (kind) {
            MusicCatalogKind.album => t.music.catalogAlbumsEmptyDescription,
            MusicCatalogKind.artist => t.music.catalogArtistsEmptyDescription,
            MusicCatalogKind.genre => t.music.catalogGenresEmptyDescription,
            MusicCatalogKind.folder => t.music.localEmptyDescription,
          }),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => unawaited(ref.read(musicLocalProvider.notifier).rescan()),
              child: Text(t.music.localRescan),
            ),
          ],
        ),
      );
    }
    final inset = PageLayoutScope.insetOf(context);
    return MusicPlaylistGrid<MusicCatalogGroup>(
      key: PageStorageKey('music-local-${tab.name}'),
      items: groups,
      padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24),
      itemBuilder: (context, group) => MusicCatalogCard(
        group: group,
        onOpen: () =>
            unawaited(context.push(RouteNames.musicCollectionFor(kind: group.kind.toString(), key: group.key))),
      ),
    );
  }
}

final class _DirNode {
  final List<audio.MusicTrack> tracks = <audio.MusicTrack>[];
  final Set<String> children = <String>{};
}

final class _DirTree {
  const _DirTree(this.nodes, this.roots);

  factory _DirTree.of(MusicLocalState local) {
    final nodes = <String, _DirNode>{};
    void dirOf(String directory) {
      var current = directory;
      while (!nodes.containsKey(current)) {
        nodes[current] = _DirNode();
        final parent = p.canonicalize(p.dirname(current));
        if (parent == current) break;
        nodes[parent]!.children.add(current);
        current = parent;
      }
    }

    for (final track in local.tracks) {
      final path = track.localPath;
      if (path == null || path.trim().isEmpty) continue;
      final directory = p.canonicalize(p.dirname(path));
      dirOf(directory);
      nodes[directory]!.tracks.add(track);
    }
    final downloadKey = local.downloadRoot.trim().isEmpty ? null : p.canonicalize(local.downloadRoot);
    final roots = <String>[
      ?downloadKey,
      for (final root in local.roots)
        if (root.trim().isNotEmpty && p.canonicalize(root) != downloadKey) p.canonicalize(root),
    ];
    return _DirTree(nodes, roots);
  }

  final Map<String, _DirNode> nodes;
  final List<String> roots;

  _DirNode? nodeOf(String directory) => nodes[directory];

  int deepCount(String directory) {
    final node = nodes[directory];
    if (node == null) return 0;
    var total = node.tracks.length;
    for (final child in node.children) {
      total += deepCount(child);
    }
    return total;
  }

  int childCount(String directory) => nodes[directory]?.children.length ?? 0;
}

// Explicit folder row models — itemCount is rows.length and index never
// computes an offset into `directories[-1]`.
sealed class _FolderRowModel {
  const _FolderRowModel();
}

final class _FolderHeaderModel extends _FolderRowModel {
  const _FolderHeaderModel(this.directory);
  final String? directory;
}

final class _FolderDirModel extends _FolderRowModel {
  const _FolderDirModel(this.directory);
  final String directory;
}

final class _FolderSongModel extends _FolderRowModel {
  const _FolderSongModel(this.track);
  final audio.MusicTrack track;
}

/// The folders tab's drill-down: explicit row model list + lazy builder.
final class _FolderTreeBrowser extends ConsumerStatefulWidget {
  const _FolderTreeBrowser({required this.local});

  final MusicLocalState local;

  @override
  ConsumerState<_FolderTreeBrowser> createState() => _FolderTreeBrowserState();
}

final class _FolderTreeBrowserState extends ConsumerState<_FolderTreeBrowser> {
  String? _current;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final tree = _DirTree.of(widget.local);
    if (widget.local.loading) {
      return const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonRows(rows: 6));
    }
    if (widget.local.error != null) {
      return musicScrollableCenter(
        DsEmptyState(
          icon: DsIcon(MusicView.local.icon),
          title: Text(t.music.localFailed),
          description: Text(widget.local.error!),
          actions: [
            DsButton(
              onPressed: () => unawaited(ref.read(musicLocalProvider.notifier).rescan()),
              child: Text(t.common.retry),
            ),
          ],
        ),
      );
    }
    final currentPath = _current;
    final currentNode = currentPath == null ? null : tree.nodeOf(currentPath);
    final effective = currentNode == null ? null : currentPath;
    final nodeChildren = currentNode?.children ?? const <String>[];
    final nodeTracks = currentNode?.tracks ?? const <audio.MusicTrack>[];
    final directories = <String>[if (effective == null) ...tree.roots else ...nodeChildren]..sort();
    final songs = effective == null ? const <audio.MusicTrack>[] : nodeTracks;
    final inset = PageLayoutScope.insetOf(context);

    final models = <_FolderRowModel>[
      _FolderHeaderModel(effective),
      for (final dir in directories) _FolderDirModel(dir),
      for (final track in songs) _FolderSongModel(track),
    ];

    return ListView.builder(
      key: PageStorageKey('music-local-folders-${effective ?? 'roots'}'),
      padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24),
      itemCount: models.length,
      itemBuilder: (context, index) {
        final model = models[index];
        return switch (model) {
          _FolderHeaderModel(:final directory) =>
            directory == null
                ? Padding(
                    padding: const EdgeInsets.only(bottom: DsSpace.s8),
                    child: Text(
                      t.music.localFolders,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.label.copyWith(color: colors.textMuted),
                    ),
                  )
                : _FolderBreadcrumbBar(
                    path: directory,
                    onUp: () {
                      final parent = p.canonicalize(p.dirname(directory));
                      final atTop = parent == directory || tree.roots.contains(parent);
                      setState(() => _current = atTop ? null : parent);
                    },
                    onRoots: () => setState(() => _current = null),
                  ),
          _FolderDirModel(:final directory) => Padding(
            padding: const EdgeInsets.only(bottom: DsSpace.s4),
            child: DsListRow(
              leading: const DsIcon(DsIcons.folder),
              title: Text(
                p.basename(directory).isEmpty ? directory : p.basename(directory),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              description: Text(
                t.music.folderCounts(tracks: tree.deepCount(directory), folders: tree.childCount(directory)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              showChevron: true,
              onPressed: () => setState(() => _current = directory),
            ),
          ),
          _FolderSongModel(:final track) => _FolderSongRow(track: track, directorySongs: songs),
        };
      },
    );
  }
}

final class _FolderBreadcrumbBar extends StatelessWidget {
  const _FolderBreadcrumbBar({required this.path, required this.onUp, required this.onRoots});

  final String path;
  final VoidCallback onUp;
  final VoidCallback onRoots;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpace.s8),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          DsTooltip(
            excludeFromSemantics: true,
            message: t.music.folderUp,
            child: DsButton.icon(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              semanticLabel: t.music.folderUp,
              onPressed: onUp,
              icon: const DsIcon(DsIcons.arrowLeft, size: 16),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  p.basename(path).isEmpty ? path : p.basename(path),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.label.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  path,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textSubtle),
                ),
              ],
            ),
          ),
          DsTooltip(
            excludeFromSemantics: true,
            message: t.music.localTabFolders,
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.music.localTabFolders,
              onPressed: onRoots,
              icon: const DsIcon(DsIcons.home, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

final class _FolderSongRow extends ConsumerWidget {
  const _FolderSongRow({required this.track, required this.directorySongs});

  final audio.MusicTrack track;
  final List<audio.MusicTrack> directorySongs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favourites = ref.watch(musicFavouritesProvider);
    final player = ref.read(musicPlayerProvider.notifier);
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    return MusicSongRow(
      track: track,
      playing: playingKey == musicTrackKey(track),
      favourite: favourites.contains(track),
      subtitle: track.artist.isNotEmpty ? null : (track.localPath == null ? null : musicFileNameOf(track.localPath!)),
      onPlay: () => unawaited(player.playAll(directorySongs, index: directorySongs.indexOf(track))),
      onFavourite: () => unawaited(ref.read(musicFavouritesProvider.notifier).toggle(track)),
      onPlayNext: () => unawaited(player.playNext(track)),
      onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, track)),
      onEditTags: track.isLocal ? () => unawaited(showEditTrackTagsPanel(context, ref, track)) : null,
      allowDownload: false,
    );
  }
}
