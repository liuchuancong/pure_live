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
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_dedupe_panel.dart' show showMusicDedupePanel;
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_selection.dart';
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/shared.dart' show MusicSectionHead;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// 我的列表: the songs this module collected and played, each section playing
/// its own list from the chosen row — and picking rows when its selection is
/// open, the batch verbs the 本地音乐 list runs.
final class MusicMineView extends ConsumerStatefulWidget {
  const MusicMineView({super.key});

  @override
  ConsumerState<MusicMineView> createState() => MusicMineViewState();
}

/// The order a mine shelf answers in: the shelf's own order — the position
/// order is the time order here, a shelf the viewer writes with every tap —
/// or one of the sorts the menu names.
enum _MineSort { shelfOrder, title, artist, duration }

final class MusicMineViewState extends ConsumerState<MusicMineView> {
  /// Each shelf picks its own rows: entering selection from one leaves the
  /// other's rows playing as they always did, and the two bars never argue
  /// about which list a verb answers.
  final MusicRowSelection _favouriteSelection = MusicRowSelection();
  final MusicRowSelection _recentSelection = MusicRowSelection();

  /// Each shelf keeps its own sort: a look the recent list needs is not the
  /// one the favourites need, and neither outlives the view.
  _MineSort _favouriteSort = _MineSort.shelfOrder;
  _MineSort _recentSort = _MineSort.shelfOrder;

  /// The shelf as the sort shapes it — the position order is the shelf's
  /// own, the rest are the sorted views. Selection and the row numbers read
  /// the list the section is handed, so a new order resets the picks.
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

  /// The shelf's sort menu — the shared shape the library's answer head
  /// wears, resetting the picks a new order invalidates.
  Widget _sortMenu(_MineSort sort, ValueChanged<_MineSort> onChanged) {
    final t = context.t;
    return DsMenuAnchor(
      semanticLabel: t.music.playlistSort,
      items: [
        for (final candidate in _MineSort.values)
          DsMenuItem(
            label: Text(_sortLabel(candidate, t)),
            trailing: candidate == sort ? const DsIcon(DsIcons.check, size: 14) : null,
            onPressed: () => onChanged(candidate),
          ),
      ],
      builder: (context, menu, _) => DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.music.playlistSort,
        onPressed: menu.toggle,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s4,
          children: [const DsIcon(DsIcons.arrowUpDown, size: 16), Text(_sortLabel(sort, t))],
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
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    final playerController = ref.read(musicPlayerProvider.notifier);
    final favouriteController = ref.read(musicFavouritesProvider.notifier);
    final recentController = ref.read(musicRecentProvider.notifier);
    if (favourites.isEmpty && recent.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: DsIcon(MusicView.mine.icon),
          title: Text(t.music.mineEmptyTitle),
          description: Text(t.music.mineEmptyDescription),
        ),
      );
    }
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);

    /// Empties the favourites shelf after its confirmation, the recent list's
    /// own 清空 with the guard a whole-shelf wipe owes.
    Future<void> clearFavourites() async {
      final t = context.t;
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
      final t = context.t;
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

    /// The selection's enter/exit verb, as the shelves' tool rows wear it.
    Widget selectionToggle(MusicRowSelection selection) => DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      onPressed: () => setState(() => selection.setSelecting(selecting: !selection.selecting)),
      child: Text(selection.selecting ? t.music.selectionCancel : t.music.selectionStart),
    );

    /// The selection's verb row for one shelf: the shared bar's grammar —
    /// range switch, count, 全选 — plus the verbs every collected list
    /// runs, and the shelf's own remove at the end.
    Widget selectionBar({
      required MusicRowSelection selection,
      required List<audio.MusicTrack> songs,
      required String listName,
      required Future<bool> Function(Iterable<audio.MusicTrack> tracks) removeMany,
      bool canFavourite = false,
    }) {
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
          if (canFavourite)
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
            onPressed: picked.isEmpty ? null : () => unawaited(_downloadSelected(picked, listName)),
            child: Text(t.music.selectionDownload),
          ),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: () =>
                unawaited(_removeSelected(selection: selection, songs: songs, remove: removeMany, listName: listName)),
            child: Text(t.music.selectionRemove),
          ),
        ],
      );
    }

    /// One section as slivers: the caption over a card whose top carries the
    /// table header and whose rows the SliverList builds as they scroll into
    /// view — favourites are unbounded, and the eager Column built every one
    /// of them at once. The card's look travels with the pieces: the header
    /// and the cap wear the rounded corners and the shadow, the rows carry
    /// the surface between them, dividers where the card's inner padding
    /// starts. While the shelf's selection is open the rows pick instead of
    /// playing, and the bar rides under the section head.
    List<Widget> songSection(
      String title,
      List<audio.MusicTrack> songs, {
      required MusicRowSelection selection,
      required Future<bool> Function(audio.MusicTrack track) remove,
      required Future<bool> Function(Iterable<audio.MusicTrack> tracks) removeMany,
      Widget? trailing,
      bool caption = true,
      bool canFavourite = false,
    }) => [
      if (caption)
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(inset, 0, inset, DsSpace.s8),
          sliver: SliverToBoxAdapter(
            child: MusicSectionHead(
              title: title,
              hint: t.music.songsCount(count: songs.length),
              trailing: [selectionToggle(selection), ?trailing],
            ),
          ),
        ),
      if (selection.selecting)
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(inset, 0, inset, DsSpace.s8),
          sliver: SliverToBoxAdapter(
            child: selectionBar(
              selection: selection,
              songs: songs,
              listName: title,
              removeMany: removeMany,
              canFavourite: canFavourite,
            ),
          ),
        ),
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: inset),
        sliver: SliverToBoxAdapter(
          child: DecoratedBox(
            // The card is a flat fill, the module's other cards' way: a
            // shadow on the caps alone left the rows between them flat and
            // the seams showed.
            decoration: DsBoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(theme.radii.card)),
            ),
            child: const Padding(
              padding: EdgeInsets.fromLTRB(DsSpace.s5, DsSpace.s5, DsSpace.s5, 0),
              child: MusicSongTableHeader(),
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: inset),
        sliver: SliverList.builder(
          itemCount: songs.length,
          itemBuilder: (context, index) {
            final song = songs[index];
            return Container(
              color: colors.surface,
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: DsSpace.s12, end: DsSpace.s12),
                    child: DsLine(color: colors.border),
                  ),
                  MusicSongRow(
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
                    // A removal the store refuses reads as refused, the way
                    // the shelf's own 清空 speaks its failed write.
                    onRemove: () async {
                      if (await remove(song)) return;
                      if (!context.mounted) return;
                      showDsToast(context: context, title: t.music.libraryWriteFailed, status: DsStatus.danger);
                    },
                    onPlayNext: () => unawaited(playerController.playNext(song)),
                    onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
                    onDownload: () => unawaited(downloadTrackWithToast(context, ref, song, listName: title)),
                    onToggleSource: () => unawaited(showToggleSourceDialog(context, ref, song)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: inset),
        sliver: SliverToBoxAdapter(
          child: DecoratedBox(
            decoration: DsBoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(theme.radii.card)),
            ),
            child: const Padding(
              padding: EdgeInsets.fromLTRB(DsSpace.s5, 0, DsSpace.s5, DsSpace.s5),
              child: SizedBox.shrink(),
            ),
          ),
        ),
      ),
    ];
    Widget favouritesHeader() {
      final first = favourites.where((track) => track.coverUri != null).firstOrNull ?? favourites.first;
      final total = favourites.fold(Duration.zero, (sum, track) => sum + (track.duration ?? Duration.zero));
      // Uses the same record-led MusicDetailHero as charts, albums and
      // playlists so every collection page shares one cohesive visual standard.
      return MusicDetailHero(
        coverUri: first.coverUri,
        fallbackTitle: t.music.mineFavourites,
        title: t.music.mineFavourites,
        facts: [
          t.music.songsCount(count: favourites.length),
          if (total > Duration.zero) musicDurationText(total),
        ],
        onPlayAll: () => unawaited(playerController.playAll(favourites)),
        playSemanticLabel: t.music.playAll,
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.shuffle, size: 16),
            onPressed: () => unawaited(playerController.playAll([...favourites]..shuffle(math.Random()))),
            child: Text(t.music.modeRandom),
          ),
          // The review walks the favourites beside every playlist, so one
          // verb here covers the whole library's duplicates.
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: () => unawaited(showMusicDedupePanel(context)),
            child: Text(t.music.dedupeEntry),
          ),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: () => unawaited(clearFavourites()),
            child: Text(t.music.favouritesClear),
          ),
          // The shelf's own picking mode; its bar rides under the hero.
          selectionToggle(_favouriteSelection),
        ],
      );
    }

    return CustomScrollView(
      key: const PageStorageKey('music-mine'),
      slivers: [
        if (favourites.isNotEmpty) SliverToBoxAdapter(child: favouritesHeader()),
        if (favourites.isNotEmpty)
          ...songSection(
            t.music.mineFavourites,
            _ordered(favourites, _favouriteSort),
            selection: _favouriteSelection,
            remove: favouriteController.remove,
            removeMany: favouriteController.removeMany,
            // The sort rides the section's own tool line; a new order is not
            // the list the picks were made on.
            trailing: _sortMenu(
              _favouriteSort,
              (sort) => setState(() {
                _favouriteSort = sort;
                _favouriteSelection.reset();
              }),
            ),
            caption: false,
          ),
        if (favourites.isNotEmpty && recent.isNotEmpty) const SliverToBoxAdapter(child: SizedBox(height: DsSpace.s16)),
        if (recent.isNotEmpty)
          // The 清空 verb belongs on the section's own tool line, at its end
          // where the rest of the module puts the verbs that act on the
          // whole list — beside the picking mode's own toggle, whose bar
          // rides under the head when it is open.
          ...songSection(
            t.music.mineRecent,
            _ordered(recent, _recentSort),
            selection: _recentSelection,
            remove: recentController.remove,
            removeMany: recentController.removeMany,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s8,
              children: [
                _sortMenu(
                  _recentSort,
                  (sort) => setState(() {
                    _recentSort = sort;
                    _recentSelection.reset();
                  }),
                ),
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () => unawaited(clearRecent()),
                  child: Text(t.music.clearRecent),
                ),
              ],
            ),
            // The recent rows are the ones a batch collect speaks to: they
            // sit in no shelf of their own, so 收藏 is a verb there.
            canFavourite: true,
          ),
        // The closing spacer clears the glass bar and the gesture bar, the
        // module's tab pages' form.
        SliverToBoxAdapter(child: SizedBox(height: DsSpace.s24 + MediaQuery.paddingOf(context).bottom)),
      ],
    );
  }
}
