import 'dart:async' show unawaited;
import 'dart:math' as math;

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
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show MusicToolAction;
import 'package:pure_live/modules/music/widgets/music_dedupe_panel.dart' show showMusicDedupePanel;
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_selection.dart';
import 'package:pure_live/modules/music/widgets/music_table_band.dart' show MusicDetailScroll;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// One of the viewer's own shelves as its own page: the loved songs or the
/// recent plays, each playing its list from the chosen row — and picking
/// rows when its selection is open, the batch verbs the 本地音乐 list runs.
/// The reference's rail opens each shelf on its own row.
final class MusicMineView extends ConsumerStatefulWidget {
  const MusicMineView({required this.shelf, this.onDiscover, super.key});

  /// Which shelf the page shows.
  final MusicMineShelf shelf;

  /// Opens the day's shelves — the empty recent list's way out.
  final VoidCallback? onDiscover;

  @override
  ConsumerState<MusicMineView> createState() => MusicMineViewState();
}

/// The order a shelf answers in: the shelf's own order — the position order
/// is the time order here, a shelf the viewer writes with every tap — or one
/// of the sorts the menu names.
enum _MineSort { shelfOrder, title, artist, duration }

final class MusicMineViewState extends ConsumerState<MusicMineView> {
  /// Each shelf keeps its own picks and its own sort: a look the recent list
  /// needs is not the one the favourites need, and neither outlives the view.
  final MusicRowSelection _favouriteSelection = MusicRowSelection();
  final MusicRowSelection _recentSelection = MusicRowSelection();
  _MineSort _favouriteSort = _MineSort.shelfOrder;
  _MineSort _recentSort = _MineSort.shelfOrder;

  /// The shelf as the sort shapes it — the position order is the shelf's
  /// own, the rest are the sorted views. Selection and the row numbers read
  /// the list the page is handed, so a new order resets the picks.
  List<audio.MusicTrack> _ordered(List<audio.MusicTrack> songs, _MineSort sort) => switch (sort) {
    _MineSort.shelfOrder => songs,
    _MineSort.title => [...songs]..sort(_byTitle),
    _MineSort.artist =>
      [...songs]..sort((a, b) {
        final byArtist = a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
        return byArtist != 0 ? byArtist : _byTitle(a, b);
      }),
    _MineSort.duration =>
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

  String _sortLabel(_MineSort sort, Translations t) => switch (sort) {
    _MineSort.shelfOrder => t.music.sortByDefault,
    _MineSort.title => t.music.sortByTitle,
    _MineSort.artist => t.music.sortByArtist,
    _MineSort.duration => t.music.sortByDuration,
  };

  /// The shelf's sort as the band's one named menu, the plaza's own shape:
  /// the order in force on the button, the four orders under it with the
  /// current one ticked — picking another resets the picks the new order
  /// invalidates.
  Widget _sortTool(_MineSort sort, MusicRowSelection selection) {
    final t = context.t;
    return DsTooltip(
      excludeFromSemantics: true,
      message: t.music.playlistSort,
      child: DsMenuAnchor(
        semanticLabel: t.music.playlistSort,
        align: DsAlign.end,
        items: [
          for (final candidate in _MineSort.values)
            DsMenuItem(
              label: Text(_sortLabel(candidate, t)),
              trailing: candidate == sort ? const DsIcon(DsIcons.check, size: 14) : null,
              onPressed: () => setState(() {
                if (widget.shelf == MusicMineShelf.favourites) {
                  _favouriteSort = candidate;
                } else {
                  _recentSort = candidate;
                }
                selection.reset();
              }),
            ),
        ],
        builder: (context, menu, _) => DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          semanticLabel: t.music.playlistSort,
          onPressed: menu.toggle,
          trailing: const DsIcon(DsIcons.chevronDown, size: 14),
          child: Text(_sortLabel(sort, t)),
        ),
      ),
    );
  }

  /// Downloads the picked rows and words the queue's answer — the batch
  /// verb the playlist detail runs, keyed to the shelf the rows came from.
  Future<void> _downloadSelected(List<audio.MusicTrack> picked, String listName) async {
    if (picked.isEmpty) return;
    final t = context.t;
    final queued = await ref.read(musicDownloadsProvider.notifier).downloadAll(picked, listName: listName);
    if (!mounted) return;
    showDsToast(
      context: context,
      title: t.music.downloadAllQueued(count: queued),
      status: queued > 0 ? DsStatus.success : DsStatus.warning,
    );
  }

  /// Collects the picked rows into the favourites shelf and words how many
  /// were actually new — the batch form of the row heart.
  Future<void> _favouriteSelected(List<audio.MusicTrack> picked) async {
    if (picked.isEmpty) return;
    final added = await ref.read(musicFavouritesProvider.notifier).addMany(picked);
    if (!mounted) return;
    showDsToast(
      context: context,
      title: added > 0 ? t.music.selectionFavourited(count: added) : t.music.selectionFavouritedNone,
      status: added > 0 ? DsStatus.success : DsStatus.warning,
    );
  }

  /// The batch remove's ask, shared by both shelves: one confirm naming the
  /// count, then the write, then either the exit or the refusal — a write
  /// that fails leaves the selection open so the verb can be asked again.
  Future<void> _removeSelected({
    required MusicRowSelection selection,
    required List<audio.MusicTrack> songs,
    required Future<bool> Function(Iterable<audio.MusicTrack> tracks) remove,
    required String listName,
  }) async {
    final picked = selection.pickedOf(songs);
    if (picked.isEmpty) return;
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.selectionRemoveConfirmTitle(count: picked.length),
      description: t.music.selectionMineRemoveDesc(name: listName),
      confirmLabel: t.music.selectionRemove,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final removed = await remove(picked);
    if (!mounted) return;
    if (!removed) {
      showDsToast(context: context, title: t.music.libraryWriteFailed, status: DsStatus.danger);
      return;
    }
    showDsToast(
      context: context,
      title: t.music.selectionRemoveDone(count: picked.length),
      status: DsStatus.success,
    );
    setState(selection.reset);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    // The page's gutter, the same measure the live module's pages keep.
    final inset = PageLayoutScope.insetOf(context);
    final favourites = ref.watch(musicFavouritesProvider);
    final recent = ref.watch(musicRecentProvider);
    final loved = widget.shelf == MusicMineShelf.favourites;
    final selection = loved ? _favouriteSelection : _recentSelection;
    final sort = loved ? _favouriteSort : _recentSort;
    final songs = _ordered(loved ? favourites : recent, sort);
    final title = loved ? t.music.discoverFavourites : t.music.mineRecent;
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    if (songs.isEmpty) {
      final onDiscover = widget.onDiscover;
      return Center(
        child: DsEmptyState(
          icon: DsIcon(widget.shelf.icon),
          title: Text(loved ? t.music.favouriteEmptyTitle : t.music.recentEmpty),
          description: Text(loved ? t.music.favouriteEmptyDescription : t.music.recentEmptyDescription),
          actions: [
            if (!loved && onDiscover != null)
              DsButton(
                leading: const DsIcon(DsIcons.compass, size: 16),
                onPressed: onDiscover,
                child: Text(t.music.goDiscover),
              ),
          ],
        ),
      );
    }
    final playerController = ref.read(musicPlayerProvider.notifier);
    final favouriteController = ref.read(musicFavouritesProvider.notifier);
    final recentController = ref.read(musicRecentProvider.notifier);
    final remove = loved ? favouriteController.remove : recentController.remove;
    final removeMany = loved ? favouriteController.removeMany : recentController.removeMany;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);

    /// Empties the favourites shelf after its confirmation, the recent list's
    /// own 清空 with the guard a whole-shelf wipe owes.
    Future<void> clearFavourites() async {
      final confirmed = await showAppConfirm(
        context: context,
        title: t.music.favouritesClear,
        description: t.music.favouritesClearDesc,
        confirmLabel: t.common.delete,
        cancelLabel: t.common.cancel,
        destructive: true,
      );
      if (!confirmed) return;
      // A wipe that cannot be written must not read as done — the shelf
      // stays and the viewer gets the reason.
      final cleared = await favouriteController.clear();
      if (cleared || !context.mounted) return;
      showDsToast(context: context, title: t.music.libraryClearFailed, status: DsStatus.danger);
    }

    /// The recent shelf's own 清空 with the guard the favourites' wipe has —
    /// the player page's recent panel asks too, and a whole-shelf wipe that
    /// cannot be undone does not run on one tap.
    Future<void> clearRecent() async {
      final confirmed = await showAppConfirm(
        context: context,
        title: t.music.clearRecentConfirmTitle,
        description: t.music.clearRecentConfirmBody,
        confirmLabel: t.music.clearRecent,
        cancelLabel: t.common.cancel,
        destructive: true,
      );
      if (!confirmed) return;
      final cleared = await recentController.clear();
      if (cleared || !context.mounted) return;
      showDsToast(context: context, title: t.music.libraryClearFailed, status: DsStatus.danger);
    }

    /// The selection's enter/exit verb, the band's glyph the way every
    /// detail's band wears it.
    final selectionToggle = MusicToolAction(
      label: selection.selecting ? t.music.selectionCancel : t.music.selectionStart,
      icon: selection.selecting ? DsIcons.x : DsIcons.listChecks,
      available: true,
      onPressed: () => setState(() => selection.setSelecting(selecting: !selection.selecting)),
    );

    /// The shelf's rarer verbs behind one menu: the whole-shelf review the
    /// favourites carry, and the shelf's own 清空.
    final moreMenu = DsTooltip(
      excludeFromSemantics: true,
      message: t.music.moreActions,
      child: DsMenuAnchor(
        semanticLabel: t.music.moreActions,
        align: DsAlign.end,
        items: [
          if (loved)
            // The review walks the favourites beside every playlist, so one
            // verb here covers the whole library's duplicates.
            DsMenuItem(
              leading: const DsIcon(DsIcons.copyCheck),
              label: Text(t.music.dedupeEntry),
              onPressed: () => unawaited(showMusicDedupePanel(context)),
            ),
          DsMenuItem(
            leading: const DsIcon(DsIcons.trash2),
            label: Text(loved ? t.music.favouritesClear : t.music.clearRecent),
            destructive: true,
            onPressed: () => unawaited(loved ? clearFavourites() : clearRecent()),
          ),
        ],
        builder: (context, menu, _) => DsButton.icon(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          semanticLabel: t.music.moreActions,
          onPressed: menu.toggle,
          icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
        ),
      ),
    );

    /// The selection's verb row for one shelf: the shared bar's grammar —
    /// range switch, count, 全选 — plus the verbs every collected list
    /// runs, and the shelf's own remove at the end.
    Widget selectionBar() {
      final picked = selection.pickedOf(songs);
      return MusicSelectionBar(
        rangeMode: selection.rangeMode,
        pickedCount: picked.length,
        totalCount: songs.length,
        onRangeModeChanged: (value) => setState(() => selection.rangeMode = value),
        onToggleAll: () => setState(() => selection.toggleAll(songs.length)),
        verbs: [
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.play, size: 16),
            onPressed: picked.isEmpty
                ? null
                : () async {
                    await playerController.playAll(picked);
                    if (mounted) setState(selection.reset);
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
          // The recent rows are the ones a batch collect speaks to: they
          // sit in no shelf of their own, so 收藏 is a verb there.
          if (!loved)
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.heart, size: 16),
              onPressed: picked.isEmpty ? null : () => unawaited(_favouriteSelected(picked)),
              child: Text(t.music.favourite),
            ),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.listMusic, size: 16),
            onPressed: picked.isEmpty ? null : () => unawaited(showAddTracksToPlaylistDialog(context, ref, picked)),
            child: Text(t.music.addToPlaylist),
          ),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.download, size: 16),
            onPressed: picked.isEmpty ? null : () => unawaited(_downloadSelected(picked, title)),
            child: Text(t.music.selectionDownload),
          ),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: () =>
                unawaited(_removeSelected(selection: selection, songs: songs, remove: removeMany, listName: title)),
            child: Text(t.music.selectionRemove),
          ),
        ],
      );
    }

    // The shelf's head, the reference's collected list: the records inside
    // it as one mosaic of covers, the shelf's name, the count and the running
    // time, the play pill, and the shuffle beside it. The shelf's other
    // verbs — the selection, the sort, the review and the 清空 — wait in the
    // band under it, where every detail keeps its tools.
    // The records' covers, each once, in the shelf's own order.
    final covers = <Uri>[];
    for (final track in songs) {
      final uri = track.coverUri;
      if (uri != null && !covers.contains(uri)) covers.add(uri);
    }
    final total = songs.fold(Duration.zero, (sum, track) => sum + (track.duration ?? Duration.zero));
    final header = MusicDetailHero(
      mosaicUris: covers,
      coverUri: covers.firstOrNull,
      fallbackIcon: widget.shelf.icon,
      fallbackTitle: title,
      title: title,
      facts: [
        t.music.songsCount(count: songs.length),
        if (total > Duration.zero) musicDurationText(total),
      ],
      onPlayAll: () => unawaited(playerController.playAll(songs)),
      playSemanticLabel: t.music.playAll,
      playLabel: t.music.playAll,
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          leading: const DsIcon(DsIcons.shuffle, size: 16),
          onPressed: () => unawaited(playerController.playAll([...songs]..shuffle(math.Random()))),
          child: Text(t.music.modeRandom),
        ),
      ],
    );

    return MusicDetailScroll(
      pageStorageKey: PageStorageKey(loved ? 'music-mine-favourites' : 'music-mine-recent'),
      head: header,
      above: [
        if (selection.selecting)
          Padding(padding: EdgeInsetsDirectional.fromSTEB(inset, DsSpace.s4, inset, DsSpace.s8), child: selectionBar()),
      ],
      leading: Text(
        t.music.songsCount(count: songs.length),
        style: theme.typography.caption.copyWith(color: colors.textMuted),
      ),
      tools: [selectionToggle, _sortTool(sort, selection), moreMenu],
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
          onPlay: () => unawaited(playerController.playAll(songs, index: index)),
          onFavourite: () => unawaited(favouriteController.toggle(song)),
          // A removal the store refuses reads as refused, the way the
          // shelf's own 清空 speaks its failed write.
          onRemove: () async {
            if (await remove(song)) return;
            if (!context.mounted) return;
            showDsToast(context: context, title: t.music.libraryWriteFailed, status: DsStatus.danger);
          },
          onPlayNext: () => unawaited(playerController.playNext(song)),
          onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
          onDownload: () => unawaited(downloadTrackWithToast(context, ref, song, listName: title)),
          onToggleSource: () => unawaited(showToggleSourceDialog(context, ref, song)),
        );
      },
      // The closing room clears the glass bar and the gesture bar, the
      // module's tab pages' form.
      bottomPadding: DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
    );
  }
}
