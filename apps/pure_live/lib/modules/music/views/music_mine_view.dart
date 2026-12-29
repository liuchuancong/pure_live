import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/library/downloads/music_downloads.dart' show musicDownloadsProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart'
    show musicFavouritesProvider, musicRecentProvider, musicTrackKey;
import 'package:pure_live/modules/music/music_page.dart' show MusicMineShelf;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_dedupe_panel.dart' show showMusicDedupePanel;
import 'package:pure_live/modules/music/widgets/music_detail_chrome.dart' show musicScrollableCenter;
import 'package:pure_live/modules/music/widgets/music_detail_tracks_view.dart'
    show musicBandIconButton, musicBandMenuButton, musicSelectionVerbButton;
import 'package:pure_live/modules/music/widgets/music_dislikes_panel.dart' show showMusicDislikesPanel;
import 'package:pure_live/modules/music/widgets/music_selection.dart';
import 'package:pure_live/modules/music/widgets/music_table_band.dart' show MusicStickyTableBand;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// 我喜欢 / 最近播放 shelves: one clean list with no repeated hero title, no
/// side-by-side heart+X pair, and one shared selection/menu contract.
final class MusicMineView extends ConsumerStatefulWidget {
  const MusicMineView({required this.shelf, this.onDiscover, super.key});

  final MusicMineShelf shelf;
  final VoidCallback? onDiscover;

  @override
  ConsumerState<MusicMineView> createState() => MusicMineViewState();
}

enum _MineSort { shelfOrder, title, artist, duration }

final class MusicMineViewState extends ConsumerState<MusicMineView> {
  final MusicRowSelection _favouriteSelection = MusicRowSelection();
  final MusicRowSelection _recentSelection = MusicRowSelection();
  _MineSort _favouriteSort = _MineSort.shelfOrder;
  _MineSort _recentSort = _MineSort.shelfOrder;

  List<audio.MusicTrack> _ordered(List<audio.MusicTrack> songs, _MineSort sort) => switch (sort) {
    _MineSort.shelfOrder => songs,
    _MineSort.title => [...songs]..sort(_byTitle),
    _MineSort.artist => [...songs]..sort((a, b) {
      final byArtist = a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
      return byArtist != 0 ? byArtist : _byTitle(a, b);
    }),
    _MineSort.duration => [...songs]..sort((a, b) {
      final left = a.duration;
      final right = b.duration;
      if (left == null && right == null) return _byTitle(a, b);
      if (left == null) return 1;
      if (right == null) return -1;
      return left.compareTo(right);
    }),
  };

  static int _byTitle(audio.MusicTrack a, audio.MusicTrack b) => a.title.toLowerCase().compareTo(b.title.toLowerCase());

  String _sortLabel(_MineSort sort, Translations t) => switch (sort) {
    _MineSort.shelfOrder => t.music.sortByDefault,
    _MineSort.title => t.music.sortByTitle,
    _MineSort.artist => t.music.sortByArtist,
    _MineSort.duration => t.music.sortByDuration,
  };

  Future<void> _confirmClearShelf({required bool loved}) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: loved ? t.music.favouritesClear : t.music.clearRecentConfirmTitle,
      description: loved ? t.music.favouritesClearDesc : t.music.clearRecentConfirmBody,
      confirmLabel: loved ? t.music.favouritesClear : t.music.clearRecent,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final cleared = loved
        ? await ref.read(musicFavouritesProvider.notifier).clear()
        : await ref.read(musicRecentProvider.notifier).clear();
    if (!mounted) return;
    if (!cleared) {
      showDsToast(context: context, title: t.music.libraryClearFailed, status: DsStatus.danger);
    }
  }

  Future<void> _removeSelected(List<audio.MusicTrack> picked, bool loved) async {
    if (picked.isEmpty) return;
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.selectionRemoveConfirmTitle(count: picked.length),
      description: t.music.selectionMineRemoveDesc(name: loved ? t.music.discoverFavourites : t.music.mineRecent),
      confirmLabel: t.music.selectionRemove,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = loved
        ? await ref.read(musicFavouritesProvider.notifier).removeMany(picked)
        : await ref.read(musicRecentProvider.notifier).removeMany(picked);
    if (!mounted) return;
    if (!ok) {
      showDsToast(context: context, title: t.music.libraryWriteFailed, status: DsStatus.danger);
      return;
    }
    final selection = loved ? _favouriteSelection : _recentSelection;
    setState(selection.reset);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final loved = widget.shelf == MusicMineShelf.favourites;
    final selection = loved ? _favouriteSelection : _recentSelection;
    final sort = loved ? _favouriteSort : _recentSort;
    final songs = _ordered(loved ? ref.watch(musicFavouritesProvider) : ref.watch(musicRecentProvider), sort);
    final player = ref.read(musicPlayerProvider.notifier);
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    final favourites = ref.watch(musicFavouritesProvider);
    final favController = ref.read(musicFavouritesProvider.notifier);

    if (songs.isEmpty) {
      return musicScrollableCenter(
        DsEmptyState(
          icon: DsIcon(widget.shelf.icon),
          title: Text(loved ? t.music.favouriteEmptyTitle : t.music.recentEmpty),
          description: Text(loved ? t.music.favouriteEmptyDescription : t.music.recentEmptyDescription),
          actions: [
            if (widget.onDiscover != null)
              DsButton(
                leading: const DsIcon(DsIcons.compass, size: 16),
                onPressed: widget.onDiscover,
                child: Text(t.music.goDiscover),
              ),
          ],
        ),
      );
    }

    final picked = selection.pickedOf(songs);
    final sortMenu = DsMenuAnchor(
      semanticLabel: t.music.playlistSort,
      align: DsAlign.end,
      items: [
        for (final candidate in _MineSort.values)
          DsMenuItem(
            label: Text(_sortLabel(candidate, t)),
            trailing: candidate == sort ? const DsIcon(DsIcons.check, size: 14) : null,
            onPressed: () => setState(() {
              if (loved) {
                _favouriteSort = candidate;
              } else {
                _recentSort = candidate;
              }
              selection.reset();
            }),
          ),
      ],
      builder: (context, menu, _) => DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: '${t.music.playlistSort} · ${_sortLabel(sort, t)}',
        onPressed: menu.toggle,
        icon: const DsIcon(DsIcons.arrowUpDown, size: 16),
      ),
    );

    final moreItems = <Widget>[
      if (loved)
        DsMenuItem(
          leading: const DsIcon(DsIcons.copyCheck),
          label: Text(t.music.dedupeEntry),
          onPressed: () => unawaited(showMusicDedupePanel(context)),
        ),
      DsMenuItem(
        leading: const DsIcon(DsIcons.ban),
        label: Text(t.music.dislikesManage),
        onPressed: () => unawaited(showMusicDislikesPanel(context)),
      ),
      const DsMenuDivider(),
      DsMenuItem(
        leading: const DsIcon(DsIcons.trash2),
        label: Text(loved ? t.music.favouritesClear : t.music.clearRecent),
        destructive: true,
        onPressed: () => unawaited(_confirmClearShelf(loved: loved)),
      ),
    ];

    final tools = <Widget>[
      musicBandIconButton(
        label: selection.selecting ? t.music.selectionCancel : t.music.selectionStart,
        icon: selection.selecting ? DsIcons.x : DsIcons.listChecks,
        onPressed: () => setState(() => selection.setSelecting(selecting: !selection.selecting)),
        active: selection.selecting,
      ),
      sortMenu,
      musicBandMenuButton(label: t.music.moreActions, items: moreItems),
    ];

    final total = songs.fold<Duration>(Duration.zero, (sum, track) => sum + (track.duration ?? Duration.zero));
    final selectionBar = selection.selecting
        ? MusicSelectionBar(
            rangeMode: selection.rangeMode,
            pickedCount: picked.length,
            totalCount: songs.length,
            onRangeModeChanged: (value) => setState(() => selection.rangeMode = value),
            onToggleAll: () => setState(() => selection.toggleAll(songs.length)),
            verbs: [
              musicSelectionVerbButton(
                t.music.playAll,
                DsIcons.play,
                picked.isEmpty
                    ? null
                    : () async {
                        await player.playAll(picked);
                        if (mounted) setState(selection.reset);
                      },
              ),
              musicSelectionVerbButton(
                t.music.playNext,
                DsIcons.listPlus,
                picked.isEmpty ? null : () => unawaited(player.playNextMany(picked)),
              ),
              if (!loved)
                musicSelectionVerbButton(
                  t.music.favourite,
                  DsIcons.heart,
                  picked.isEmpty
                      ? null
                      : () async {
                          final added = await favController.addMany(picked);
                          if (!context.mounted) return;
                          showDsToast(
                            context: context,
                            title: added > 0
                                ? context.t.music.selectionFavourited(count: added)
                                : context.t.music.selectionFavouritedNone,
                            status: added > 0 ? DsStatus.success : DsStatus.warning,
                          );
                        },
                ),
              musicSelectionVerbButton(
                t.music.addToPlaylist,
                DsIcons.listMusic,
                picked.isEmpty ? null : () => unawaited(showAddTracksToPlaylistDialog(context, ref, picked)),
              ),
              musicSelectionVerbButton(
                t.music.selectionDownload,
                DsIcons.download,
                picked.every((track) => track.isLocal)
                    ? null
                    : () => unawaited(_downloadPicked(picked)),
              ),
              musicSelectionVerbButton(
                t.music.selectionRemove,
                DsIcons.x,
                picked.isEmpty ? null : () => unawaited(_removeSelected(picked, loved)),
              ),
            ],
          )
        : null;

    return CustomScrollView(
      key: PageStorageKey(loved ? 'music-mine-favourites' : 'music-mine-recent'),
      slivers: [
        MusicStickyTableBand(
          leading: Text(
            [t.music.songsCount(count: songs.length), if (total > Duration.zero) musicDurationText(total)].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
          ),
          tools: tools,
          above: [if (selectionBar != null) Padding(padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8), child: selectionBar)],
          showFavouriteInline: !loved,
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24),
          sliver: SliverList.builder(
            itemCount: songs.length,
            itemBuilder: (context, index) {
              final song = songs[index];
              return MusicSongRow(
                track: song,
                number: index + 1,
                playing: playingKey == musicTrackKey(song),
                favourite: favourites.contains(song),
                selecting: selection.selecting,
                selected: selection.selecting && selection.isPicked(index),
                onSelected: () => setState(() {
                  if (selection.rangeMode) {
                    selection.rangeAt(songs.length, index);
                  } else {
                    selection.toggleAt(index);
                  }
                }),
                onPlay: () => unawaited(player.playAll(songs, index: index)),
                onFavourite: () => unawaited(favController.toggle(song)),
                // 我喜欢 never shows heart and X side by side: rows show
                // neither inline heart nor inline X here, and cancel-favourite
                // lives once in the menu. Recent keeps heart inline and puts
                // single-item history removal in the menu only.
                showFavouriteInline: !loved,
                onRemove: loved
                    ? null
                    : () => unawaited(_removeOneFromRecent(song)),
                onPlayNext: () => unawaited(player.playNext(song)),
                onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
                onDownload: song.isLocal ? null : () => unawaited(downloadTrackWithToast(context, ref, song)),
                allowDownload: !song.isLocal,
                onToggleSource: song.isLocal ? null : () => unawaited(showToggleSourceDialog(context, ref, song)),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _removeOneFromRecent(audio.MusicTrack track) async {
    final removed = await ref.read(musicRecentProvider.notifier).remove(track);
    if (!mounted) return;
    if (!removed) {
      showDsToast(context: context, title: context.t.music.libraryWriteFailed, status: DsStatus.danger);
    }
  }

  Future<void> _downloadPicked(List<audio.MusicTrack> picked) async {
    final nonLocal = [for (final track in picked) if (!track.isLocal) track];
    if (nonLocal.isEmpty) return;
    final queued = await ref.read(musicDownloadsProvider.notifier).downloadAll(nonLocal);
    if (!mounted) return;
    showDsToast(
      context: context,
      title: context.t.music.downloadAllQueued(count: queued),
      status: queued > 0 ? DsStatus.success : DsStatus.warning,
    );
  }
}
