import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:path/path.dart' as p;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/modules/music/library/catalog/music_catalog.dart';
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/library/local/music_local.dart'
    show MusicLocalController, MusicLocalState, musicLocalProvider;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicPlaylistGrid;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show MusicToolAction;
import 'package:pure_live/modules/music/widgets/music_catalog_cards.dart' show MusicCatalogCard;
import 'package:pure_live/modules/music/widgets/music_tag_edit.dart';
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/shared.dart' show MusicShelf, NavigationItem, SkeletonRows;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;

/// The local view's shelves: the flat file list the page has always been, and
/// the catalog's 专辑/艺人/流派/文件夹 groupings of the same songs.
enum _LocalTab {
  songs,
  albums,
  artists,
  genres,
  folders;

  /// The catalog shelf this tab reads; null for the file list itself.
  MusicCatalogKind? get catalogKind => switch (this) {
    _LocalTab.songs => null,
    _LocalTab.albums => MusicCatalogKind.album,
    _LocalTab.artists => MusicCatalogKind.artist,
    _LocalTab.genres => MusicCatalogKind.genre,
    _LocalTab.folders => MusicCatalogKind.folder,
  };
}

/// The order the file list answers in: the scan's own order, or one of the
/// sorts the menu names. 添加时间 reads each file's own mtime — the closest
/// thing the filesystem knows about when the song was added.
enum _LocalSort { fileOrder, title, artist, album, duration, added }

/// 本地音乐: the folders the viewer added, the files they hold, and the way
/// to add or drop a folder — plus the catalog shelves the same songs file
/// into: 专辑, 艺人, 流派, and the folders themselves.
final class MusicLocalView extends ConsumerStatefulWidget {
  const MusicLocalView({super.key});

  @override
  ConsumerState<MusicLocalView> createState() => MusicLocalViewState();
}

final class MusicLocalViewState extends ConsumerState<MusicLocalView> {
  /// The shelf on display; the page opens on the file list.
  _LocalTab _tab = _LocalTab.songs;

  /// The file list's sort and its filter words: the view-local answer to
  /// "find one song in two thousand", both cleared by nothing — the choice
  /// outlives tab flips the way the selection does.
  _LocalSort _sort = _LocalSort.fileOrder;
  final TextEditingController _filter = TextEditingController();
  String _filterWords = '';

  bool _selecting = false;
  final Set<audio.MusicTrack> _selected = <audio.MusicTrack>{};

  /// Whether a tap picks the span up to it — the reference's 区间 — instead
  /// of toggling one row (单选).
  bool _rangeMode = false;

  /// The row a span is measured from — the reference's prevSelectIndex.
  int? _anchor;

  void _setSelecting({required bool selecting}) {
    setState(() {
      _selecting = selecting;
      if (!selecting) {
        _rangeMode = false;
        _anchor = null;
        _selected.clear();
      }
    });
  }

  void _toggleSelected(audio.MusicTrack track, int index) {
    setState(() {
      if (!_selected.remove(track)) _selected.add(track);
      _anchor = index;
    });
  }

  /// The reference's 区间 tap: it replaces the selection with the span from
  /// the anchor to the tapped row; the first tap just picks one and a tap on
  /// the anchor itself clears — and only those two move the anchor.
  void _selectRange(List<audio.MusicTrack> tracks, int index) {
    setState(() {
      // A rescan or a removed folder can shrink the list under a held
      // selection, leaving the anchor past the end — the span must never
      // read past the current rows.
      final anchor = _anchor;
      if (anchor == null || anchor >= tracks.length || _selected.isEmpty) {
        _selected
          ..clear()
          ..add(tracks[index]);
        _anchor = index;
      } else if (anchor == index) {
        _selected.clear();
      } else {
        final start = anchor < index ? anchor : index;
        final end = (anchor < index ? index : anchor).clamp(0, tracks.length - 1);
        _selected
          ..clear()
          ..addAll(tracks.sublist(start, end + 1));
      }
    });
  }

  /// The reference's 全选 toggle: with everything picked, the tap clears.
  /// The comparison reads the rows still on screen — a rescan or a removed
  /// folder shrinks the list under a held selection, and stale set entries
  /// must not keep the verb from reading 取消全选 when every visible row is
  /// already picked.
  void _toggleSelectAll(List<audio.MusicTrack> tracks) {
    setState(() {
      if (_picked(tracks).length == tracks.length) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(tracks);
      }
    });
  }

  /// The selected rows, in the list's own order.
  List<audio.MusicTrack> _picked(List<audio.MusicTrack> tracks) => [
    for (final track in tracks)
      if (_selected.contains(track)) track,
  ];

  /// The file list as the menu and the filter words shape it: the scan's
  /// own order, or the sorted view — the filter then keeps the rows whose
  /// title, artist or album carries the words. Selection, the row numbers
  /// and every play verb read this one list, so what plays is what shows.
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
          // Newest first; an unsized file sits with the never-stamped tail.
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

  Future<void> _playSelected(List<audio.MusicTrack> tracks) async {
    final picked = _picked(tracks);
    if (picked.isEmpty) return;
    await ref.read(musicPlayerProvider.notifier).playAll(picked);
    if (mounted) _setSelecting(selecting: false);
  }

  Future<void> _addFolder(BuildContext context) async {
    final t = context.t;
    try {
      final selected = (await FilePicker.pickDirectory(dialogTitle: t.music.localAddFolder))?.toFilePath();
      if (selected == null || selected.trim().isEmpty || !mounted) return;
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

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    // The page's gutter, the same measure the live module's pages keep.
    final inset = PageLayoutScope.insetOf(context);
    final state = ref.watch(musicLocalProvider);
    final controller = ref.read(musicLocalProvider.notifier);
    // A root that names the download folder is not listed again: that folder is
    // read either way, and one line per place is enough to steer by.
    final downloadKey = state.downloadRoot.trim().isEmpty ? null : p.canonicalize(state.downloadRoot);
    final added = [
      for (final root in state.roots)
        if (root.trim().isNotEmpty && p.canonicalize(root) != downloadKey) root,
    ];
    // The picked rows, in list order — the selection set can hold tracks a
    // rescan or a removed folder already took away, so every gate and count
    // below reads this, never the set's raw length. The verbs run on the
    // table's own rows (the sort and filter's answer), so 全选 never picks a
    // song the viewer cannot see.
    final shown = _shown(state.tracks);
    final picked = _picked(shown);
    final actions = <Widget>[
      // The escape verb survives an empty library: a selection opened while
      // tracks existed must still be leaveable after the last folder goes.
      if (state.tracks.isNotEmpty || _selecting)
        MusicToolAction(
          label: _selecting ? t.music.selectionCancel : t.music.selectionStart,
          icon: _selecting ? DsIcons.x : DsIcons.listChecks,
          available: true,
          onPressed: () => _setSelecting(selecting: !_selecting),
        ),
      MusicToolAction(
        label: t.music.localRescan,
        icon: DsIcons.refreshCw,
        // The download folder is always scanned, so there is always a folder
        // to read again.
        available: true,
        onPressed: state.loading ? null : () => unawaited(controller.rescan()),
      ),
      MusicToolAction(
        label: t.music.localAddFolder,
        icon: DsIcons.folderPlus,
        available: true,
        onPressed: () => unawaited(_addFolder(context)),
      ),
    ];
    // A narrow page hands the folder verbs to the shell's head, the live
    // module's phone rule; the tab strip keeps the row.
    final narrow = PageLayoutScope.isNarrow(context);
    final largeText = AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
    final headActions = narrow || largeText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (headActions)
          PageHeadActionsScope(owner: NavigationItem.musicLocal, actions: actions, child: const SizedBox.shrink()),
        // The page's head, one quiet line — the name, what the library holds,
        // and the folder verbs at the line's end. No banner: a library page's
        // front door is its list, and the gradient card only stood between
        // the viewer and it.
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s4),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 1,
                  children: [
                    Text(t.music.discoverLocal, style: theme.typography.heading),
                    Text(
                      state.tracks.isEmpty ? t.music.localHint : t.music.localFiles(count: state.tracks.length),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                  ],
                ),
              ),
              if (!headActions) Wrap(spacing: DsSpace.s8, runSpacing: DsSpace.s8, children: actions),
            ],
          ),
        ),
        // The page's shelves: the file list first — it is what 本地音乐 has
        // always been — then the catalog's own groupings of the same songs.
        // The head tab strip the module's other pages wear, not a segmented
        // control: one tab language across the module.
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
          child: DsTabs<_LocalTab>(
            value: _tab,
            onChanged: (value) => setState(() {
              // The selection belongs to the file list; leaving it leaves
              // the selection with it.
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
        // The selection's verbs ride the file list only — the shelves have no
        // rows to pick.
        if (_tab == _LocalTab.songs && _selecting)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            // The selection's verbs wrap, as the playlist detail's do: the
            // window's floor is 300 px and the row's controls never fit it.
            // The count and the verb gates read `picked` — the rows still on
            // screen — because the set keeps tracks that a rescan or a
            // removed folder already took away, and counting them promises
            // plays that cannot happen.
            child: Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DsSegmentedControl<bool>(
                  value: _rangeMode,
                  onChanged: (value) => setState(() => _rangeMode = value),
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
                  onPressed: () => _toggleSelectAll(shown),
                  child: Text(picked.length == shown.length ? t.music.selectionClear : t.music.selectionAll),
                ),
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.play, size: 16),
                  onPressed: picked.isEmpty ? null : () => unawaited(_playSelected(shown)),
                  child: Text(t.music.playAll),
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
              ],
            ),
          ),
        // The folder shelf: one horizontal rail of folder cards — name,
        // path, and the remove verb — riding the shared shelf so it scrolls
        // with fading edges like every other music rail. The folders tab
        // browses the files themselves, so the roots rail keeps to the list.
        if (_tab == _LocalTab.songs && (added.isNotEmpty || state.downloadRoot.trim().isNotEmpty))
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s12),
            child: MusicShelf(
              // Two text lines under s8 padding: the card grows with the
              // viewer's text size like the discover shelf's tiles do.
              height: math.max(68, AdaptiveLayoutScope.textScalerOf(context).scale(68)),
              itemWidth: 176,
              itemCount: (state.downloadRoot.trim().isNotEmpty ? 1 : 0) + added.length,
              itemBuilder: (context, index) {
                final downloadFirst = state.downloadRoot.trim().isNotEmpty;
                final isDownloadRoot = downloadFirst && index == 0;
                final root = isDownloadRoot ? state.downloadRoot : added[index - (downloadFirst ? 1 : 0)];
                final name = p.basename(root);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
                  decoration: DsBoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(theme.radii.card),
                    shadows: [DsShadow.innerRing(colors.border)],
                  ),
                  child: Row(
                    spacing: DsSpace.s12,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: colors.accentTint,
                          borderRadius: BorderRadius.circular(theme.radii.control(8)),
                        ),
                        child: Center(child: DsIcon(DsIcons.folder, size: 17, color: colors.accentText)),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 1,
                          children: [
                            Text(
                              isDownloadRoot ? t.music.downloadDirectory : (name.isEmpty ? root : name),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.label.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              root,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      if (!isDownloadRoot)
                        DsTooltip(
                          excludeFromSemantics: true,
                          message: t.music.localRemoveFolder,
                          child: DsButton.icon(
                            variant: DsButtonVariant.ghost,
                            size: DsSize.xs,
                            semanticLabel: t.music.localRemoveFolder,
                            // A mis-touch on this 14 px glyph would pull the
                            // whole folder's tracks out of the library, so
                            // the verb asks first — the ask names what it
                            // does NOT do: the files stay on disk.
                            onPressed: () async {
                              final confirmed = await showAppConfirm(
                                context: context,
                                title: t.music.localRemoveFolder,
                                description: t.music.localRemoveFolderDesc,
                                confirmLabel: t.music.localRemoveFolder,
                                cancelLabel: t.common.cancel,
                                destructive: true,
                              );
                              if (!confirmed || !context.mounted) return;
                              unawaited(controller.removeRoot(root));
                            },
                            icon: const DsIcon(DsIcons.x, size: 14),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        Expanded(
          child: switch (_tab) {
            _LocalTab.songs => _songsList(context, state: state, controller: controller),
            // The folders tab walks the tree: the roots, then a directory and
            // its own children — the flat card wall the other groupings keep
            // cannot say which folder holds which.
            _LocalTab.folders => _FolderTreeBrowser(local: state),
            _ when _tab.catalogKind != null => _CatalogShelf(tab: _tab, local: state),
            _ => const SizedBox.shrink(),
          },
        ),
      ],
    );
  }

  /// The file list, exactly what the page was before the shelves joined —
  /// the scan's rows, the table header, and the selection's verbs.
  Widget _songsList(BuildContext context, {required MusicLocalState state, required MusicLocalController controller}) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final player = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favouritesController = ref.read(musicFavouritesProvider.notifier);
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    if (state.loading) {
      return const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonRows(rows: 6));
    }
    if (state.error != null) {
      return Center(
        child: DsEmptyState(
          icon: DsIcon(MusicView.local.icon),
          title: Text(t.music.localFailed),
          description: Text(state.error!),
          actions: [DsButton(onPressed: () => unawaited(controller.rescan()), child: Text(t.common.retry))],
        ),
      );
    }
    if (state.tracks.isEmpty) {
      return Center(
        child: DsEmptyState(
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
      );
    }
    // What the sort and the filter leave on the table — every verb below
    // (play, select, the row numbers) reads this one list, so what plays is
    // what shows.
    final shown = _shown(state.tracks);
    if (shown.isEmpty) {
      return Center(
        child: DsEmptyState(icon: DsIcon(MusicView.local.icon), title: Text(t.music.noResultsTitle)),
      );
    }
    final sortMenu = DsMenuAnchor(
      semanticLabel: t.music.playlistSort,
      items: [
        for (final candidate in _LocalSort.values)
          DsMenuItem(
            label: Text(_sortLabel(candidate, t)),
            trailing: candidate == _sort ? const DsIcon(DsIcons.check, size: 14) : null,
            onPressed: () => setState(() {
              _sort = candidate;
              // A new order is not the list the picks were made on.
              _selected.clear();
            }),
          ),
      ],
      builder: (context, menu, _) => DsTooltip(
        excludeFromSemantics: true,
        message: t.music.playlistSort,
        child: DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          semanticLabel: t.music.playlistSort,
          onPressed: menu.toggle,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [const DsIcon(DsIcons.arrowUpDown, size: 16), Text(_sortLabel(_sort, t))],
          ),
        ),
      ),
    );
    return ListView.builder(
      key: const PageStorageKey('music-local'),
      // The table shares the page gutter its Play All verb rides, and keeps a
      // bottom the gesture bar can clear.
      padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      itemCount: shown.length + 2,
      // The head verbs, then the table's header, then the rows — built on
      // demand like the songlists' table, so a library of thousands of files
      // lays out a screen at a time.
      itemBuilder: (context, offset) {
        if (offset == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: DsSpace.s8),
            child: Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DsButton(
                  variant: DsButtonVariant.primary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.play, size: 16),
                  onPressed: () => unawaited(player.playAll(shown)),
                  child: Text(t.music.playAll),
                ),
                sortMenu,
                // The in-view filter: the words narrow the table live, the
                // same way the library's field narrows the answer.
                SizedBox(
                  width: 220,
                  child: DsTextField(
                    controller: _filter,
                    clearable: true,
                    placeholder: t.music.localFilterHint,
                    semanticLabel: t.music.localFilterHint,
                    onChanged: (words) => setState(() => _filterWords = words),
                  ),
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
          selecting: _selecting,
          selected: _selected.contains(song),
          onSelected: _rangeMode ? () => _selectRange(shown, index) : () => _toggleSelected(song, index),
          // Tags name the song; the file name is the fallback for the files
          // that carry none.
          // Credits the module says one way; a file the tags never named
          // falls back to its own file name.
          subtitle: musicTrackCredits(song) ?? (song.localPath == null ? null : musicFileNameOf(song.localPath!)),
          onPlay: () => unawaited(player.playAll(shown, index: index)),
          onFavourite: () => unawaited(favouritesController.toggle(song)),
          onPlayNext: () => unawaited(player.playNext(song)),
          onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
          onEditTags: song.isLocal ? () => unawaited(showEditTrackTagsDialog(context, ref, song)) : null,
        );
      },
    );
  }
}

/// One catalog shelf of the local view: the album, artist, genre or folder
/// cards the files group into.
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
      return const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonRows(rows: 6));
    }
    // A failed scan would read as empty shelves; the failure state — with its
    // retry — is the honest answer on every tab.
    if (local.error != null) {
      return Center(
        child: DsEmptyState(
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
      return Center(
        child: DsEmptyState(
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
        ),
      );
    }
    return MusicPlaylistGrid<MusicCatalogGroup>(
      // A new word opens on its first row: the key rides the tab, so one
      // shelf never reads another's offset.
      key: PageStorageKey('music-local-${tab.name}'),
      items: groups,
      padding: EdgeInsets.fromLTRB(
        PageLayoutScope.insetOf(context),
        0,
        PageLayoutScope.insetOf(context),
        DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
      ),
      itemBuilder: (context, group) => MusicCatalogCard(
        group: group,
        onOpen: () =>
            unawaited(context.push(RouteNames.musicCollectionFor(kind: group.kind.toString(), key: group.key))),
      ),
    );
  }
}

/// One directory in the local library's tree: the files that sit directly in
/// it, and the child directories below it — built from the scan's own file
/// paths, so the tree can never name a directory the scan does not cover.
final class _DirNode {
  final List<audio.MusicTrack> tracks = <audio.MusicTrack>[];
  final Set<String> children = <String>{};
}

/// How many files a directory holds, counting every directory below it.
final class _DirTree {
  const _DirTree(this.nodes, this.roots);

  /// The tree of the scan's files, rooted at the folders the viewer added
  /// (the download folder leads, the way the roots rail reads).
  factory _DirTree.of(MusicLocalState local) {
    final nodes = <String, _DirNode>{};
    void dirOf(String directory) {
      // The chain above a file's own directory has to exist before a child
      // can point at it — a scan that reaches three levels deep names two
      // intermediate directories the files never sat in directly.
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

  /// Every file under [directory], the tree walked down — the count a root
  /// or folder card reads beside its name.
  int deepCount(String directory) {
    final node = nodes[directory];
    if (node == null) return 0;
    var total = node.tracks.length;
    for (final child in node.children) {
      total += deepCount(child);
    }
    return total;
  }

  /// How many directories sit below [directory], one level down.
  int childCount(String directory) => nodes[directory]?.children.length ?? 0;
}

/// The folders tab's drill-down: the roots as cards, then a directory's own
/// subdirectories and files — what the flat card wall could not say about
/// which folder holds which. The files play as rows, the same row the file
/// list runs; the picking mode stays with that list.
final class _FolderTreeBrowser extends ConsumerStatefulWidget {
  const _FolderTreeBrowser({required this.local});

  final MusicLocalState local;

  @override
  ConsumerState<_FolderTreeBrowser> createState() => _FolderTreeBrowserState();
}

final class _FolderTreeBrowserState extends ConsumerState<_FolderTreeBrowser> {
  /// The directory on display; null shows the roots.
  String? _current;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final tree = _DirTree.of(widget.local);
    final node = _current == null ? null : tree.nodeOf(_current!);
    // A rescan or a removed folder can take the open directory away; the
    // view falls back to the roots rather than holding a dead path.
    final effective = node == null ? null : _current;
    if (widget.local.loading) {
      return const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonRows(rows: 6));
    }
    if (widget.local.error != null) {
      return Center(
        child: DsEmptyState(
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
    final directories = <String>[if (effective == null) ...tree.roots else ...?tree.nodeOf(effective)?.children]
      ..sort();
    final songs = effective == null ? const <audio.MusicTrack>[] : (node?.tracks ?? const <audio.MusicTrack>[]);
    final inset = PageLayoutScope.insetOf(context);
    return ListView.builder(
      key: PageStorageKey('music-local-folders-${effective ?? ''}'),
      padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      itemCount: 2 + directories.length + songs.length,
      itemBuilder: (context, offset) {
        // The drill-down's own head: the up verb (the roots need none) and
        // where the viewer stands, the full path as the caption.
        if (offset == 0) {
          if (effective == null) return const SizedBox.shrink();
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
                    onPressed: () {
                      // The walk stays inside the library: up from a root is
                      // the roots view, not the drive the root sits on.
                      final parent = p.canonicalize(p.dirname(effective));
                      final atTop = parent == effective || tree.roots.contains(parent);
                      setState(() => _current = atTop ? null : parent);
                    },
                    icon: const DsIcon(DsIcons.arrowLeft, size: 16),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.basename(effective),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.label.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        effective,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.textSubtle),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        // The directory's own cards — at the top of the walk these are the
        // roots, beneath it the children, each naming what it holds.
        if (offset < 2 + directories.length) {
          final directory = directories[offset - 2];
          final name = p.basename(directory);
          return Padding(
            padding: const EdgeInsets.only(bottom: DsSpace.s8),
            child: _FolderCard(
              name: name.isEmpty ? directory : name,
              path: directory,
              hint: t.music.folderCounts(tracks: tree.deepCount(directory), folders: tree.childCount(directory)),
              onTap: () => setState(() => _current = directory),
            ),
          );
        }
        // The files this directory itself holds, the same row the file list
        // runs — one row shape across the library's lists.
        final index = offset - 2 - directories.length;
        final song = songs[index];
        return _FolderSongRow(track: song, directorySongs: songs);
      },
    );
  }
}

/// A directory card in the tree walk — the roots rail's own card shape, one
/// shape from the roots down through every level.
final class _FolderCard extends ConsumerWidget {
  const _FolderCard({required this.name, required this.path, required this.hint, required this.onTap});

  final String name;
  final String path;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsPressable(
      onPressed: onTap,
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered);
        final focused = states.contains(WidgetState.focused);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
          decoration: DsBoxDecoration(
            color: hovered || focused ? colors.hover : colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(colors.border)],
          ),
          child: Row(
            spacing: DsSpace.s12,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: BorderRadius.circular(theme.radii.control(8)),
                ),
                child: Center(child: DsIcon(DsIcons.folder, size: 17, color: colors.accentText)),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 1,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.label.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      path,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    Text(hint, style: theme.typography.caption.copyWith(color: colors.textSubtle)),
                  ],
                ),
              ),
              const DsIcon(DsIcons.chevronRight, size: 16),
            ],
          ),
        );
      },
    );
  }
}

/// One file row inside the tree walk — the shared song row with the local
/// file's own verbs; the play scope is the directory the row sits in.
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
      // Tags name the song; the file name is the fallback for the files
      // that carry none — the file list's own credits line.
      subtitle: musicTrackCredits(track) ?? (track.localPath == null ? null : musicFileNameOf(track.localPath!)),
      onPlay: () => unawaited(player.playAll(directorySongs, index: directorySongs.indexOf(track))),
      onFavourite: () => unawaited(ref.read(musicFavouritesProvider.notifier).toggle(track)),
      onPlayNext: () => unawaited(player.playNext(track)),
      onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, track)),
      onDownload: () => unawaited(downloadTrackWithToast(context, ref, track)),
      onEditTags: track.isLocal ? () => unawaited(showEditTrackTagsDialog(context, ref, track)) : null,
    );
  }
}
