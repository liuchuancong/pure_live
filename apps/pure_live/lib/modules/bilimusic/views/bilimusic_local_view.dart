import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:path/path.dart' as p;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/features/settings/pages/wallpaper_download_manager.dart' show openDownloadedPath;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bili_row_menu.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart' show biliFormatClock;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/library/local/music_local.dart' show musicLocalProvider;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart' show showAddToPlaylistDialog;
import 'package:pure_live/modules/music/widgets/music_tag_edit.dart' show showEditTrackTagsPanel;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show MusicArtwork;
import 'package:pure_live/shared/shared.dart' show SkeletonRows;

enum _LocalTab { songs, folders }

enum _LocalSort { fileOrder, title, artist, duration }

/// B站音乐的「本地音乐」页（直接读写公开的 `musicLocalProvider` 与
/// `musicPlayerProvider`）：
/// - 工具行动词全部画在页内同一工具行：`歌曲/文件夹` 分段 + 搜索本地 +
///   `重扫` + `添加文件夹`（窄屏为图标钮且恒可见，绝不再两边都不出现）；
/// - 点歌行**原地播放当前列表**走 LX 引擎，先经 `biliMusicActiveBackendProvider`
///   暂停 B站引擎并把底栏切到本地引擎，不跳播放页、点当前曲不暂停；
/// - 行尾仅高频喜欢（宽行）+ 唯一 `⋮`（含「打开播放页」、下一首、加歌单、
///   编辑标签、所在文件夹），**绝不画「下载」死动作**。
final class BiliMusicLocalView extends ConsumerStatefulWidget {
  const BiliMusicLocalView({super.key});

  @override
  ConsumerState<BiliMusicLocalView> createState() => _BiliMusicLocalViewState();
}

final class _BiliMusicLocalViewState extends ConsumerState<BiliMusicLocalView> {
  final TextEditingController _filter = TextEditingController();
  _LocalTab _tab = _LocalTab.songs;
  _LocalSort _sort = _LocalSort.fileOrder;
  String _query = '';
  String? _folderFilter;

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  Future<void> _addFolder() async {
    final t = context.t;
    try {
      final selected = (await FilePicker.pickDirectory(dialogTitle: t.music.localAddFolder))?.toFilePath();
      if (!mounted || selected == null || selected.trim().isEmpty) return;
      await ref.read(musicLocalProvider.notifier).addRoot(selected.trim());
    } on Object catch (error) {
      if (!mounted) return;
      showDsToast(
        context: context,
        title: t.music.localFolderFailed(error: '$error'),
        status: DsStatus.danger,
      );
    }
  }

  Future<void> _playAt(List<audio.MusicTrack> tracks, int index) async {
    if (tracks.isEmpty || index < 0 || index >= tracks.length) return;
    ref.read(biliMusicActiveBackendProvider.notifier).useLocal();
    final track = tracks[index];
    final key = musicTrackKey(track);
    final lx = ref.read(musicPlayerProvider);
    final player = ref.read(musicPlayerProvider.notifier);
    if (lx.track != null && musicTrackKey(lx.track!) == key) {
      if (!lx.playing) await player.playCurrent();
      return;
    }
    await player.playAll(tracks, index: index);
  }

  List<audio.MusicTrack> _shownTracks(List<audio.MusicTrack> all) {
    final needle = _query.trim().toLowerCase();
    final root = _folderFilter;
    final out = [
      for (final track in all)
        if ((root == null ||
                (track.localPath != null &&
                    (p.isWithin(root, track.localPath!) || p.equals(p.dirname(track.localPath!), root)))) &&
            (needle.isEmpty ||
                track.title.toLowerCase().contains(needle) ||
                track.artist.toLowerCase().contains(needle) ||
                track.album.toLowerCase().contains(needle) ||
                (track.localPath ?? '').toLowerCase().contains(needle)))
          track,
    ];
    switch (_sort) {
      case _LocalSort.fileOrder:
        break;
      case _LocalSort.title:
        out.sort((a, b) => a.title.compareTo(b.title));
      case _LocalSort.artist:
        out.sort((a, b) => a.artist.compareTo(b.artist));
      case _LocalSort.duration:
        out.sort((a, b) => (b.duration?.inMilliseconds ?? 0).compareTo(a.duration?.inMilliseconds ?? 0));
    }
    return out;
  }

  String _trackAlbum(audio.MusicTrack track) => track.album.isEmpty ? '' : track.album;

  String _sortLabel(Translations t) => switch (_sort) {
    _LocalSort.fileOrder => t.music.sortByDefault,
    _LocalSort.title => t.music.sortByTitle,
    _LocalSort.artist => t.music.sortByArtist,
    _LocalSort.duration => t.music.sortByDuration,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final local = ref.watch(musicLocalProvider);
    final localController = ref.read(musicLocalProvider.notifier);
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    final allTracks = local.tracks;
    final shown = _shownTracks(allTracks);

    final currentKey = ref.watch(musicPlayerProvider.select((s) => s.track == null ? null : musicTrackKey(s.track!)));
    final lxPlaying = ref.watch(musicPlayerProvider.select((s) => s.playing));
    final favourites = ref.watch(musicFavouritesProvider);

    List<BiliRowMenuAction> menuFor(audio.MusicTrack track) {
      final fav = favourites.any((e) => musicTrackKey(e) == musicTrackKey(track));
      final player = ref.read(musicPlayerProvider.notifier);
      final localPath = track.localPath;
      final dir = localPath == null ? null : p.dirname(localPath);
      return [
        BiliRowMenuAction(
          id: 'playNow',
          icon: DsIcons.play,
          label: t.player.play,
          onPressed: () => unawaited(_playAt(shown, shown.indexOf(track))),
        ),
        BiliRowMenuAction(
          id: 'playNextLocal',
          icon: DsIcons.listStart,
          label: t.bilimusic.playNext,
          onPressed: () => unawaited(() async {
            ref.read(biliMusicActiveBackendProvider.notifier).useLocal();
            await player.playNext(track);
            if (context.mounted) showDsToast(context: context, title: t.bilimusic.queuedNext);
          }()),
        ),
        BiliRowMenuAction(
          id: 'favLocal',
          icon: DsIcons.heart,
          label: fav ? t.bilimusic.unlikeLocal : t.bilimusic.likeLocal,
          checked: fav,
          onPressed: () => unawaited(ref.read(musicFavouritesProvider.notifier).toggle(track)),
        ),
        BiliRowMenuAction(
          id: 'addMusicPlaylist',
          icon: DsIcons.listPlus,
          label: t.music.addToPlaylist,
          onPressed: () => unawaited(showAddToPlaylistDialog(context, ref, track)),
        ),
        if (track.isLocal)
          BiliRowMenuAction(
            id: 'editTags',
            icon: DsIcons.pencil,
            label: t.music.tagEditTitle,
            onPressed: () => unawaited(showEditTrackTagsPanel(context, ref, track)),
          ),
        BiliRowMenuAction(
          id: 'openLxPlayer',
          icon: DsIcons.music,
          label: t.music.openPlayer,
          onPressed: () {
            ref.read(biliMusicActiveBackendProvider.notifier).useLocal();
            unawaited(context.push(RouteNames.musicPlayer));
          },
        ),
        if (dir != null)
          BiliRowMenuAction(
            id: 'openDir',
            icon: DsIcons.folderOpen,
            label: t.bilimusic.localOpenFolder,
            onPressed: () => unawaited(openDownloadedPath(context, dir)),
          ),
      ];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              final segments = DsSegmentedControl<_LocalTab>(
                value: _tab,
                onChanged: (next) => setState(() => _tab = next),
                segments: [
                  DsSegment(value: _LocalTab.songs, label: Text(t.music.searchTypeSongs, maxLines: 1)),
                  DsSegment(value: _LocalTab.folders, label: Text(t.bilimusic.localFoldersTab, maxLines: 1)),
                ],
              );
              final rescanBtn = w >= 600
                  ? DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      leading: local.loading
                          ? const SizedBox(width: 14, height: 14, child: DsSpinner())
                          : const DsIcon(DsIcons.refreshCw, size: 14),
                      onPressed: local.loading ? null : () => unawaited(localController.rescan()),
                      child: Text(t.music.localRescan, maxLines: 1),
                    )
                  : _squareIconAction(
                      DsIcons.refreshCw,
                      t.music.localRescan,
                      local.loading ? null : () => unawaited(localController.rescan()),
                    );
              final addBtn = w >= 760
                  ? DsButton(
                      variant: DsButtonVariant.primary,
                      size: DsSize.sm,
                      leading: const DsIcon(DsIcons.folderPlus, size: 14),
                      onPressed: () => unawaited(_addFolder()),
                      child: Text(t.music.localAddFolder, maxLines: 1),
                    )
                  : _squareIconAction(DsIcons.folderPlus, t.music.localAddFolder, () => unawaited(_addFolder()));

              if (w >= 760 && _tab == _LocalTab.songs) {
                return Row(
                  children: [
                    ConstrainedBox(constraints: const BoxConstraints(maxWidth: 240), child: segments),
                    const SizedBox(width: DsSpace.s12),
                    Expanded(child: _searchField(t, tv)),
                    const SizedBox(width: DsSpace.s8),
                    rescanBtn,
                    const SizedBox(width: DsSpace.s8),
                    addBtn,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s8,
                children: [
                  Row(
                    children: [
                      Expanded(child: segments),
                      const SizedBox(width: DsSpace.s8),
                      rescanBtn,
                      const SizedBox(width: DsSpace.s4),
                      addBtn,
                    ],
                  ),
                  if (_tab == _LocalTab.songs) _searchField(t, tv),
                ],
              );
            },
          ),
        ),
        if (_tab == _LocalTab.songs && (_folderFilter != null || _sort != _LocalSort.fileOrder))
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s6),
            child: Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (_folderFilter != null)
                  DsChip(
                    label: Text(p.basename(_folderFilter ?? ''), maxLines: 1, overflow: TextOverflow.ellipsis),
                    selected: true,
                    onChanged: (_) => setState(() => _folderFilter = null),
                  ),
                if (_sort != _LocalSort.fileOrder)
                  DsChip(
                    label: Text(_sortLabel(t)),
                    selected: false,
                    onChanged: (_) => setState(() => _sort = _LocalSort.fileOrder),
                  ),
              ],
            ),
          ),
        Expanded(
          child: local.loading && allTracks.isEmpty
              // The row lists' own waiting face: the rows the answer will
              // fill, shimmering — never a lone spinner over an empty pane.
              ? const SkeletonRows()
              : _tab == _LocalTab.folders
              ? _buildFolders(local.downloadRoot, local.roots, allTracks, inset)
              : _buildSongs(shown, allTracks.isEmpty, currentKey, lxPlaying, favourites, inset, menuFor),
        ),
      ],
    );
  }

  Widget _searchField(Translations t, bool tv) {
    if (tv) {
      return TvInputField(
        controller: _filter,
        placeholder: t.bilimusic.localSearchHint,
        semanticLabel: t.bilimusic.localSearchHint,
        onChanged: (value) => setState(() => _query = value),
      );
    }
    return DsSearchField(
      controller: _filter,
      placeholder: t.bilimusic.localSearchHint,
      semanticLabel: t.bilimusic.localSearchHint,
      onChanged: (value) => setState(() => _query = value),
    );
  }

  Widget _squareIconAction(DsIconData icon, String label, VoidCallback? onPressed) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Center(
        child: DsButton.icon(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          semanticLabel: label,
          onPressed: onPressed,
          icon: DsIcon(icon, size: 16),
        ),
      ),
    );
  }

  Widget _buildFolders(String downloadRoot, List<String> roots, List<audio.MusicTrack> allTracks, double inset) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final unique = <String>[
      if (downloadRoot.trim().isNotEmpty) downloadRoot,
      for (final r in roots)
        if (r.trim().isNotEmpty && p.canonicalize(r) != p.canonicalize(downloadRoot)) r,
    ];
    return ListView.separated(
      key: const PageStorageKey('bili-local-folders'),
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24),
      itemCount: unique.length,
      separatorBuilder: (_, _) => const SizedBox(height: DsSpace.s6),
      itemBuilder: (context, index) {
        final root = unique[index];
        final isDefault = downloadRoot.trim().isNotEmpty && p.canonicalize(root) == p.canonicalize(downloadRoot);
        final count = allTracks.where((tr) => tr.localPath != null && p.isWithin(root, tr.localPath!)).length;
        return Container(
          decoration: DsBoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(colors.border)],
          ),
          child: DsListRow(
            leading: DsIcon(isDefault ? DsIcons.download : DsIcons.folderOpen, size: 20, color: colors.accentText),
            title: Text(root, maxLines: 1, overflow: TextOverflow.ellipsis),
            description: Text(
              isDefault
                  ? '${t.vod.localDownloadDirectory} · ${t.bilimusic.songCount(count: count)}'
                  : t.bilimusic.songCount(count: count),
            ),
            trailing: isDefault
                ? null
                : DsButton.icon(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    semanticLabel: t.bilimusic.localRemoveFolder,
                    icon: const DsIcon(DsIcons.trash2, size: 15),
                    onPressed: () => unawaited(ref.read(musicLocalProvider.notifier).removeRoot(root)),
                  ),
            onPressed: () => setState(() {
              _folderFilter = root;
              _tab = _LocalTab.songs;
            }),
          ),
        );
      },
    );
  }

  Widget _buildSongs(
    List<audio.MusicTrack> shown,
    bool libraryEmpty,
    String? currentKey,
    bool lxPlaying,
    List<audio.MusicTrack> favourites,
    double inset,
    List<BiliRowMenuAction> Function(audio.MusicTrack) menuFor,
  ) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);

    if (libraryEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.folderOpen),
          title: Text(t.music.localHint),
          actions: [
            DsButton(
              variant: DsButtonVariant.primary,
              leading: const DsIcon(DsIcons.folderPlus, size: 16),
              onPressed: () => unawaited(_addFolder()),
              child: Text(t.music.localAddFolder),
            ),
          ],
        ),
      );
    }
    if (shown.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.search),
          title: Text(t.bilimusic.queueFilteredEmpty),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => setState(() {
                _query = '';
                _filter.clear();
                _folderFilter = null;
              }),
              child: Text(t.common.inlineFilterClear),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  t.bilimusic.songCount(count: shown.length),
                  maxLines: 1,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ),
              DsButton(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.play, size: 14),
                onPressed: () => unawaited(_playAt(shown, 0)),
                child: Text(t.bilimusic.playAll, maxLines: 1),
              ),
              biliOverflowButton(
                context,
                actions: [
                  for (final entry in [
                    (_LocalSort.fileOrder, t.music.sortByDefault),
                    (_LocalSort.title, t.music.sortByTitle),
                    (_LocalSort.artist, t.music.sortByArtist),
                    (_LocalSort.duration, t.music.sortByDuration),
                  ])
                    BiliRowMenuAction(
                      id: 'sortMenu-${entry.$1.name}',
                      icon: DsIcons.arrowDownWideNarrow,
                      label: entry.$2,
                      checked: _sort == entry.$1,
                      onPressed: () => setState(() => _sort = entry.$1),
                    ),
                ],
                semanticLabel: t.music.playlistSort,
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            key: PageStorageKey('bili-local-songs-$_folderFilter-$_query-$_sort'),
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24),
            itemCount: shown.length,
            itemBuilder: (context, index) {
              final track = shown[index];
              final key = musicTrackKey(track);
              final active = currentKey == key;
              final fav = favourites.any((e) => musicTrackKey(e) == key);
              final menu = menuFor(track);
              return LayoutBuilder(
                builder: (context, rowBox) {
                  final wide = rowBox.maxWidth >= 460;
                  final heartInline = wide;
                  return DsContextMenuRegion(
                    semanticLabel: track.title,
                    items: biliDsMenuItems(menu),
                    child: DsPressable(
                      onPressed: () => unawaited(_playAt(shown, index)),
                      builder: (context, states, _) {
                        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                        return Container(
                          constraints: const BoxConstraints(minHeight: 58),
                          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
                          decoration: DsBoxDecoration(
                            color: active
                                ? colors.accentTint
                                : hovered
                                ? colors.hover
                                : null,
                            borderRadius: BorderRadius.circular(theme.radii.control(theme.sizes.md)),
                          ),
                          child: Row(
                            spacing: DsSpace.s12,
                            children: [
                              SizedBox(
                                width: 30,
                                child: active && lxPlaying
                                    ? Center(child: DsIcon(DsIcons.audioLines, size: 16, color: colors.accent))
                                    : Text(
                                        '${index + 1}',
                                        textAlign: TextAlign.center,
                                        style: theme.typography.numeric(
                                          theme.typography.caption.copyWith(color: colors.textSubtle),
                                        ),
                                      ),
                              ),
                              MusicArtwork(track: track, side: 40, reserveSpace: true),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 2,
                                  children: [
                                    Text(
                                      track.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.typography.body.copyWith(
                                        color: active ? colors.accentText : colors.text,
                                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      track.artist.isNotEmpty ? track.artist : _trackAlbum(track),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              if (wide && track.duration != null)
                                SizedBox(
                                  width: 52,
                                  child: Text(
                                    biliFormatClock(track.duration!.inMilliseconds),
                                    textAlign: TextAlign.end,
                                    style: theme.typography.numeric(
                                      theme.typography.caption.copyWith(color: colors.textSubtle),
                                    ),
                                  ),
                                ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (heartInline)
                                    SizedBox(
                                      width: 40,
                                      child: Center(
                                        child: DsButton.icon(
                                          variant: DsButtonVariant.ghost,
                                          size: DsSize.sm,
                                          semanticLabel: fav ? t.bilimusic.unlikeLocal : t.bilimusic.likeLocal,
                                          icon: DsIcon(DsIcons.heart, size: 15, color: fav ? colors.danger.fill : null),
                                          onPressed: () =>
                                              unawaited(ref.read(musicFavouritesProvider.notifier).toggle(track)),
                                        ),
                                      ),
                                    ),
                                  biliOverflowButton(context, actions: menu, semanticLabel: t.common.more),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
