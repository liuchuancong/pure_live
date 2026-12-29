import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:pure_live/app/navigation/shell_navigation.dart' show openModuleLanding, popPageOrOpenModule;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show ModuleRouteChrome;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bili_row_menu.dart';
import 'package:pure_live/modules/bilimusic/views/bili_song_menu_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_now_playing_bar.dart' show BiliMusicNowPlayingBar;
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/shared/enums/app_module.dart' show AppModule;
import 'package:pure_live/shared/shared.dart' show NavigationItem, cachedImage;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;

enum _PlaylistSort { order, title, uploader, duration }

/// `/bilimusic/playlist/:id` — 本地歌单详情（`ModuleRouteChrome` 单顶栏）。
/// - 16:9 原比例封面 Hero（不方裁）+ 唯一主按钮「播放全部」（原地播放，不跳走）；
/// - 日常行尾心形（宽行）+ 唯一 `⋮`；「整理」模式用 `DsReorderableList`（把手在行内）；
/// - 「多选」模式在普通流内给选择工具条，批量播放 / 加歌单 / 移出；
/// - 底部挂 `BiliMusicNowPlayingBar`（`publishTray: false`）。
final class BiliMusicPlaylistPage extends ConsumerStatefulWidget {
  const BiliMusicPlaylistPage({required this.id, super.key});

  final String id;

  @override
  ConsumerState<BiliMusicPlaylistPage> createState() => _BiliMusicPlaylistPageState();
}

final class _BiliMusicPlaylistPageState extends ConsumerState<BiliMusicPlaylistPage> {
  final TextEditingController _filter = TextEditingController();
  String _query = '';
  _PlaylistSort _sort = _PlaylistSort.order;
  bool _organizing = false;
  bool _selecting = false;
  final Set<BiliSong> _selected = <BiliSong>{};

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (_selecting) {
      setState(() {
        _selecting = false;
        _selected.clear();
      });
      return;
    }
    if (_organizing) {
      setState(() => _organizing = false);
      return;
    }
    if (_filter.text.isNotEmpty) {
      _filter.clear();
      setState(() => _query = '');
      return;
    }
    popPageOrOpenModule(
      context,
      ref,
      fallbackModule: AppModule.biliMusic,
      fallbackItem: NavigationItem.biliMusicSonglists,
    );
  }

  List<BiliSong> _displaySongs(BiliPlaylist playlist) {
    if (_organizing) return playlist.songs;
    final needle = _query.trim().toLowerCase();
    final out = [
      for (final song in playlist.songs)
        if (needle.isEmpty ||
            song.title.toLowerCase().contains(needle) ||
            song.up.toLowerCase().contains(needle) ||
            song.displayTitle.toLowerCase().contains(needle))
          song,
    ];
    switch (_sort) {
      case _PlaylistSort.order:
        break;
      case _PlaylistSort.title:
        out.sort((a, b) => a.title.compareTo(b.title));
      case _PlaylistSort.uploader:
        out.sort((a, b) => a.up.compareTo(b.up));
      case _PlaylistSort.duration:
        out.sort((a, b) => a.durationMs.compareTo(b.durationMs));
    }
    return out;
  }

  Future<void> _rename(BiliPlaylist playlist) async {
    final t = context.t;
    final name = await biliPromptName(
      context,
      title: t.bilimusic.renamePlaylist,
      placeholder: t.bilimusic.playlistName,
      initialValue: playlist.name,
    );
    if (!mounted || name == null || name.trim().isEmpty) return;
    if (!ref.read(biliMusicLibraryProvider.notifier).renamePlaylist(playlist.id, name.trim()) && mounted) {
      showDsToast(context: context, title: t.bilimusic.playlistExists, status: DsStatus.warning);
    }
  }

  Future<void> _delete(BiliPlaylist playlist) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.bilimusic.deletePlaylist,
      description: t.bilimusic.deletePlaylistDesc,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    ref.read(biliMusicLibraryProvider.notifier).deletePlaylist(playlist.id);
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      openModuleLanding(context, ref, module: AppModule.biliMusic, item: NavigationItem.biliMusicSonglists);
    }
  }

  void _playSongs(List<BiliSong> songs, {bool shuffle = false}) {
    if (songs.isEmpty) return;
    final controller = ref.read(biliMusicPlaybackProvider.notifier);
    final list = shuffle ? ([...songs]..shuffle()) : songs;
    if (shuffle) controller.setMode(BiliPlayMode.shuffle);
    unawaited(controller.playAll(list));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final library = ref.watch(biliMusicLibraryProvider);
    final playlist = library.playlistOf(widget.id);
    final title = playlist == null
        ? t.bilimusic.title
        : playlist.name.isEmpty
        ? t.bilimusic.favorite
        : playlist.name;
    final builtIn = playlist?.id == BiliMusicLibrary.kFavoritePlaylistId;

    final moreActions = <BiliRowMenuAction>[
      if (playlist != null && !builtIn) ...[
        BiliRowMenuAction(
          id: 'rename',
          icon: DsIcons.pencil,
          label: t.bilimusic.renamePlaylist,
          onPressed: () => unawaited(_rename(playlist)),
        ),
        BiliRowMenuAction(
          id: 'delete',
          icon: DsIcons.trash2,
          label: t.bilimusic.deletePlaylist,
          destructive: true,
          onPressed: () => unawaited(_delete(playlist)),
        ),
      ],
    ];

    return ModuleRouteChrome(
      module: AppModule.biliMusic,
      navItem: NavigationItem.biliMusicSonglists,
      title: title,
      onBack: _handleBack,
      actions: moreActions.isEmpty
          ? const []
          : [biliOverflowButton(context, actions: moreActions, semanticLabel: t.common.more)],
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _handleBack();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: playlist == null
                  ? Center(
                      child: DsEmptyState(
                        icon: const DsIcon(DsIcons.listMusic),
                        title: Text(t.bilimusic.playlistGone),
                        description: Text(t.bilimusic.playlistGoneDesc),
                      ),
                    )
                  : _buildBody(playlist, builtIn, title),
            ),
            const BiliMusicNowPlayingBar(publishTray: false),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BiliPlaylist playlist, bool builtIn, String title) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final shown = _displaySongs(playlist);
    final playingKey = ref.watch(biliMusicPlaybackProvider.select((s) => s.song?.key));
    final playingBvid = ref.watch(biliMusicPlaybackProvider.select((s) => s.song?.bvid));
    final downloads = ref.watch(biliMusicDownloadsProvider);

    final hero = Padding(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
      child: _PlaylistHero(
        title: title,
        songs: playlist.songs,
        builtIn: builtIn,
        onPlayAll: () => _playSongs(playlist.songs),
        onShuffle: playlist.songs.length > 1 ? () => _playSongs(playlist.songs, shuffle: true) : null,
        onDownloadAll: playlist.songs.isEmpty
            ? null
            : () => unawaited(biliDownloadSongsWithToast(context, ref, playlist.songs)),
      ),
    );

    final toolbar = Padding(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final sortBtn = biliOverflowButton(
            context,
            actions: [
              for (final entry in [
                (_PlaylistSort.order, t.music.sortByDefault),
                (_PlaylistSort.title, t.music.sortByTitle),
                (_PlaylistSort.uploader, t.bilimusic.columnUploader),
                (_PlaylistSort.duration, t.music.sortByDuration),
              ])
                BiliRowMenuAction(
                  id: 'sort-${entry.$1.name}',
                  icon: DsIcons.arrowDownWideNarrow,
                  label: entry.$2,
                  checked: _sort == entry.$1,
                  onPressed: () => setState(() => _sort = entry.$1),
                ),
            ],
            semanticLabel: t.music.playlistSort,
          );
          final organizeBtn = w >= 640
              ? DsButton(
                  variant: _organizing ? DsButtonVariant.tinted : DsButtonVariant.secondary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.listOrdered, size: 14),
                  onPressed: playlist.songs.length < 2
                      ? null
                      : () => setState(() {
                          if (!_organizing) {
                            _query = '';
                            _filter.clear();
                            _selecting = false;
                            _selected.clear();
                          }
                          _organizing = !_organizing;
                        }),
                  child: Text(_organizing ? t.common.manageDone : t.bilimusic.organizeMode, maxLines: 1),
                )
              : _toolIconButton(
                  DsIcons.listOrdered,
                  _organizing ? t.common.manageDone : t.bilimusic.organizeMode,
                  playlist.songs.length < 2
                      ? null
                      : () => setState(() {
                          if (!_organizing) {
                            _query = '';
                            _filter.clear();
                            _selecting = false;
                            _selected.clear();
                          }
                          _organizing = !_organizing;
                        }),
                  selected: _organizing,
                );
          final selectBtn = w >= 640
              ? DsButton(
                  variant: _selecting ? DsButtonVariant.tinted : DsButtonVariant.secondary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.listChecks, size: 14),
                  onPressed: playlist.songs.isEmpty
                      ? null
                      : () => setState(() {
                          _selecting = !_selecting;
                          _selected.clear();
                          if (_selecting) {
                            _organizing = false;
                            _query = '';
                            _filter.clear();
                          }
                        }),
                  child: Text(_selecting ? t.common.manageDone : t.bilimusic.multiSelect, maxLines: 1),
                )
              : _toolIconButton(
                  DsIcons.listChecks,
                  _selecting ? t.common.manageDone : t.bilimusic.multiSelect,
                  playlist.songs.isEmpty
                      ? null
                      : () => setState(() {
                          _selecting = !_selecting;
                          _selected.clear();
                          if (_selecting) {
                            _organizing = false;
                            _query = '';
                            _filter.clear();
                          }
                        }),
                  selected: _selecting,
                );

          if (w >= 760) {
            return Row(
              children: [
                Expanded(child: _filterField(t)),
                const SizedBox(width: DsSpace.s8),
                sortBtn,
                const SizedBox(width: DsSpace.s6),
                organizeBtn,
                const SizedBox(width: DsSpace.s6),
                selectBtn,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s6,
            children: [
              _filterField(t),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.bilimusic.songCount(count: playlist.songs.length),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
                    ),
                  ),
                  sortBtn,
                  const SizedBox(width: DsSpace.s4),
                  organizeBtn,
                  const SizedBox(width: DsSpace.s4),
                  selectBtn,
                ],
              ),
            ],
          );
        },
      ),
    );

    final selectionBar = _selecting
        ? Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: _SelectionBar(
              selectedCount: _selected.length,
              allSelected: shown.isNotEmpty && shown.every(_selected.contains),
              onToggleAll: (checked) => setState(() {
                if (checked) {
                  _selected.addAll(shown);
                } else {
                  _selected.clear();
                }
              }),
              onPlay: _selected.isEmpty ? null : () => _playSongs(_selected.toList()),
              onAddToPlaylist: _selected.isEmpty
                  ? null
                  : () => unawaited(biliShowAddToPlaylistDialog(context, ref, _selected.toList())),
              onRemove: _selected.isEmpty
                  ? null
                  : () {
                      ref.read(biliMusicLibraryProvider.notifier).removeSongs(playlist.id, _selected);
                      setState(() {
                        _selected.clear();
                        _selecting = false;
                      });
                    },
              removeLabel: builtIn ? t.bilimusic.unlikeLocal : t.bilimusic.removeSong,
            ),
          )
        : null;

    if (_organizing) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          hero,
          toolbar,
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: inset),
              child: DsReorderableList(
                defaultHandles: false,
                itemCount: playlist.songs.length,
                onReorder: (from, to) => ref.read(biliMusicLibraryProvider.notifier).moveSong(playlist.id, from, to),
                itemBuilder: (context, index) {
                  final song = playlist.songs[index];
                  return _buildRow(
                    song: song,
                    index: index,
                    playlist: playlist,
                    builtIn: builtIn,
                    playingKey: playingKey,
                    playingBvid: playingBvid,
                    downloads: downloads,
                    contextSongs: playlist.songs,
                    contextIndex: index,
                    onRowTap: () => unawaited(biliPlaySongInContext(ref, song, queue: playlist.songs, index: index)),
                  );
                },
              ),
            ),
          ),
        ],
      );
    }

    return CustomScrollView(
      key: PageStorageKey('bili-playlist-${playlist.id}'),
      slivers: [
        SliverToBoxAdapter(child: hero),
        SliverToBoxAdapter(child: toolbar),
        if (selectionBar != null) SliverToBoxAdapter(child: selectionBar),
        if (playlist.songs.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: DsEmptyState(
                icon: const DsIcon(DsIcons.listMusic),
                title: Text(t.bilimusic.playlistEmpty),
                description: Text(t.bilimusic.playlistEmptyDescription),
              ),
            ),
          )
        else if (shown.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: DsEmptyState(icon: const DsIcon(DsIcons.search), title: Text(t.bilimusic.queueFilteredEmpty))),
          )
        else ...[
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            sliver: const SliverToBoxAdapter(child: BiliSongTableHeader()),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final song = shown[index];
                  return _buildRow(
                    song: song,
                    index: index,
                    playlist: playlist,
                    builtIn: builtIn,
                    playingKey: playingKey,
                    playingBvid: playingBvid,
                    downloads: downloads,
                    contextSongs: shown,
                    contextIndex: index,
                    onRowTap: _selecting
                        ? () => setState(() {
                            if (!_selected.add(song)) _selected.remove(song);
                          })
                        : () => unawaited(_playRowInPlace(song, shown, index)),
                  );
                },
                childCount: shown.length,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _playRowInPlace(BiliSong song, List<BiliSong> contextSongs, int index) async {
    await biliPlaySongInContext(ref, song, queue: contextSongs, index: index);
  }

  Widget _buildRow({
    required BiliSong song,
    required int index,
    required BiliPlaylist playlist,
    required bool builtIn,
    required String? playingKey,
    required String? playingBvid,
    required List<BiliDownloadTask> downloads,
    required List<BiliSong> contextSongs,
    required int contextIndex,
    required VoidCallback onRowTap,
  }) {
    final t = context.t;
    final library = ref.read(biliMusicLibraryProvider.notifier);
    final isFav = ref.watch(biliMusicLibraryProvider.select((lib) => lib.isFavorite(song)));
    final offline = biliSongOfflineFromTasks(downloads, song);
    final isCurrent = playingKey == song.key || (song.cid <= 0 && playingBvid == song.bvid);
    final colors = DsTheme.colorsOf(context);

    final at = playlist.songs.indexOf(song);
    final extra = <BiliRowMenuAction>[
      BiliRowMenuAction(
        id: 'playlistRemove',
        icon: builtIn ? DsIcons.heartOff : DsIcons.x,
        label: builtIn ? t.bilimusic.unlikeLocal : t.bilimusic.removeSong,
        destructive: !builtIn,
        onPressed: () {
          if (builtIn) {
            library.toggleFavorite(song);
          } else {
            library.removeSongs(playlist.id, [song]);
          }
        },
      ),
      if (!_organizing && at > 0)
        BiliRowMenuAction(
          id: 'moveUpMenu',
          icon: DsIcons.chevronUp,
          label: t.bilimusic.moveUp,
          onPressed: () => ref.read(biliMusicLibraryProvider.notifier).moveSong(playlist.id, at, at - 1),
        ),
      if (!_organizing && at >= 0 && at < playlist.songs.length - 1)
        BiliRowMenuAction(
          id: 'moveDownMenu',
          icon: DsIcons.chevronDown,
          label: t.bilimusic.moveDown,
          onPressed: () => ref.read(biliMusicLibraryProvider.notifier).moveSong(playlist.id, at, at + 1),
        ),
    ];
    final menu = buildBiliSongMenuActions(
      context,
      ref,
      song: song,
      favorite: isFav,
      offline: offline,
      extraActions: extra,
    );

    final row = BiliSongRow(
      key: ValueKey('bili-pl-${playlist.id}-${song.key}'),
      song: song,
      playing: isCurrent,
      offline: offline,
      favorite: isFav,
      onToggleFavorite: builtIn || !_selecting ? () {
        final added = library.toggleFavorite(song);
        showDsToast(
          context: context,
          title: added ? t.bilimusic.likeLocalAdded : t.bilimusic.likeLocalRemoved,
          status: added ? DsStatus.success : DsStatus.neutral,
        );
      } : null,
      leadingIndex: index + 1,
      reorderHandle: _organizing,
      menuActions: menu,
      onPlay: onRowTap,
    );

    if (_selecting) {
      final checked = _selected.contains(song);
      return Container(
        decoration: BoxDecoration(
          color: checked ? colors.accentTint.withValues(alpha: 0.45) : null,
          borderRadius: BorderRadius.circular(DsTheme.of(context).radii.control(10)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              child: Center(
                child: DsCheckbox(
                  value: checked,
                  semanticLabel: song.title,
                  onChanged: (_) => setState(() {
                    if (!_selected.add(song)) _selected.remove(song);
                  }),
                ),
              ),
            ),
            Expanded(child: row),
          ],
        ),
      );
    }
    return row;
  }

  Widget _filterField(Translations t) => DsSearchField(
    controller: _filter,
    placeholder: t.common.filterCurrentList,
    semanticLabel: t.common.filterCurrentList,
    onChanged: (value) => setState(() => _query = value),
  );

  Widget _toolIconButton(DsIconData icon, String label, VoidCallback? onPressed, {required bool selected}) {
    final colors = DsTheme.colorsOf(context);
    return SizedBox(
      width: 44,
      height: 44,
      child: Center(
        child: DsButton.icon(
          variant: selected ? DsButtonVariant.tinted : DsButtonVariant.ghost,
          size: DsSize.sm,
          semanticLabel: label,
          onPressed: onPressed,
          icon: DsIcon(icon, size: 16, color: selected ? colors.accentText : null),
        ),
      ),
    );
  }
}

final class _PlaylistHero extends StatelessWidget {
  const _PlaylistHero({
    required this.title,
    required this.songs,
    required this.builtIn,
    required this.onPlayAll,
    required this.onShuffle,
    required this.onDownloadAll,
  });

  final String title;
  final List<BiliSong> songs;
  final bool builtIn;
  final VoidCallback onPlayAll;
  final VoidCallback? onShuffle;
  final VoidCallback? onDownloadAll;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final firstCover = songs.where((s) => s.cover.trim().isNotEmpty).isEmpty
        ? ''
        : songs.where((s) => s.cover.trim().isNotEmpty).first.cover;
    final totalMs = songs.fold<int>(0, (sum, s) => sum + s.durationMs);
    final facts = [
      t.bilimusic.songCount(count: songs.length),
      if (totalMs > 0) biliFormatClock(totalMs),
      t.bilimusic.localPlaylists,
    ].join(' · ');

    final fallback = ColoredBox(
      color: builtIn ? colors.danger.tint : colors.control,
      child: Center(
        child: DsIcon(builtIn ? DsIcons.heart : DsIcons.listMusic, size: 28, color: builtIn ? colors.danger.text : colors.accentText),
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final coverW = w < 520 ? 132.0 : 208.0;
        final cover = SizedBox(
          width: coverW,
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(theme.radii.control(12)),
              child: firstCover.isEmpty
                  ? fallback
                  : LayoutBuilder(
                      builder: (context, c) => DsImage(
                        image: cachedImage(firstCover, policy: ImageCachePolicies.videoCover),
                        width: c.maxWidth,
                        height: c.maxHeight,
                        semanticLabel: title,
                        fallback: fallback,
                      ),
                    ),
            ),
          ),
        );

        return Container(
          padding: const EdgeInsets.all(DsSpace.s12),
          decoration: DsBoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(colors.border)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s12,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  cover,
                  const SizedBox(width: DsSpace.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: DsSpace.s6,
                      children: [
                        Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.typography.title.copyWith(color: colors.text)),
                        Text(facts, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.typography.caption.copyWith(color: colors.textMuted)),
                      ],
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: DsSpace.s8,
                runSpacing: DsSpace.s8,
                children: [
                  DsButton(
                    variant: DsButtonVariant.primary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.play, size: 14),
                    onPressed: songs.isEmpty ? null : onPlayAll,
                    child: Text(t.bilimusic.playAll, maxLines: 1),
                  ),
                  if (onShuffle != null)
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      leading: const DsIcon(DsIcons.shuffle, size: 14),
                      onPressed: onShuffle,
                      child: Text(t.bilimusic.modeShuffle, maxLines: 1),
                    ),
                  if (onDownloadAll != null)
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      leading: const DsIcon(DsIcons.download, size: 14),
                      onPressed: onDownloadAll,
                      child: Text(t.bilimusic.downloadAll, maxLines: 1),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

final class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.selectedCount,
    required this.allSelected,
    required this.onToggleAll,
    required this.onPlay,
    required this.onAddToPlaylist,
    required this.onRemove,
    required this.removeLabel,
  });

  final int selectedCount;
  final bool allSelected;
  final ValueChanged<bool> onToggleAll;
  final VoidCallback? onPlay;
  final VoidCallback? onAddToPlaylist;
  final VoidCallback? onRemove;
  final String removeLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
      decoration: DsBoxDecoration(
        color: colors.accentTint,
        borderRadius: BorderRadius.circular(theme.radii.control(12)),
      ),
      child: Wrap(
        spacing: DsSpace.s6,
        runSpacing: DsSpace.s4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DsButton(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            leading: DsIcon(allSelected ? DsIcons.circleCheck : DsIcons.circle, size: 15),
            onPressed: () => onToggleAll(!allSelected),
            child: Text(t.bilimusic.selectedCountLabel(count: selectedCount), maxLines: 1),
          ),
          DsButton(
            variant: DsButtonVariant.primary,
            size: DsSize.sm,
            onPressed: onPlay,
            child: Text(t.bilimusic.playSelected, maxLines: 1),
          ),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: onAddToPlaylist,
            child: Text(t.bilimusic.addToPlaylist, maxLines: 1),
          ),
          DsButton(
            variant: DsButtonVariant.dangerSoft,
            size: DsSize.sm,
            onPressed: onRemove,
            child: Text(removeLabel, maxLines: 1),
          ),
        ],
      ),
    );
  }
}
