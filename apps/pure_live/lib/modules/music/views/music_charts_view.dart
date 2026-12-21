import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/browse/search/music_search.dart'
    show musicCatalogItemsProvider, musicCatalogsProvider;
import 'package:pure_live/modules/music/library/downloads/music_downloads.dart' show musicDownloadsProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/library/playlists/music_playlists.dart' show musicPlaylistsProvider;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/views/music_chart_card.dart' show MusicChartWall;
import 'package:pure_live/modules/music/views/music_online_playlists_view.dart' show MusicDetailBackRow;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_selection.dart';
import 'package:pure_live/modules/music/widgets/music_table_band.dart' show MusicTableBand;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/shared.dart' show SkeletonRows;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// The charts: the source's own boards, each one answer rather than a feed.
/// The page opens on the wall of boards — every board as a cover card with its
/// first songs over the picture — and a card's press opens the board's own
/// page: its head and its ranked rows, with the way back to the wall.
final class MusicChartsView extends ConsumerStatefulWidget {
  /// Opens on the board [catalogId] names, or on the wall of boards when it
  /// is null or empty; [onCatalog] receives the board opened, or an empty id
  /// for the way back out.
  const MusicChartsView({required this.catalogId, required this.onCatalog, super.key});

  final String? catalogId;
  final ValueChanged<String> onCatalog;

  @override
  ConsumerState<MusicChartsView> createState() => MusicChartsViewState();
}

final class MusicChartsViewState extends ConsumerState<MusicChartsView> {
  /// The open board's picking state — one board at a time, so a board switch
  /// drops the picks the same way it drops the rows.
  final MusicRowSelection _selection = MusicRowSelection();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    // The page's gutter, the same measure the live module's pages keep.
    final inset = PageLayoutScope.insetOf(context);
    final catalogs = ref.watch(musicCatalogsProvider);
    return catalogs.when(
      loading: () => Padding(
        padding: EdgeInsets.symmetric(horizontal: inset, vertical: DsSpace.s16),
        child: const SkeletonRows(),
      ),
      error: (error, _) => Center(
        child: DsEmptyState(
          icon: DsIcon(MusicView.toplists.icon),
          title: Text(t.music.chartsFailed),
          description: Text('$error'),
          actions: [DsButton(onPressed: () => ref.invalidate(musicCatalogsProvider), child: Text(t.common.retry))],
        ),
      ),
      data: (boards) {
        if (boards.isEmpty) {
          return Center(
            child: DsEmptyState(
              icon: DsIcon(MusicView.toplists.icon),
              title: Text(t.music.chartsEmptyTitle),
              description: Text(t.music.chartsEmptyDescription),
            ),
          );
        }
        // No board named — or one the source no longer carries — lands on the
        // wall of boards, the charts page's own landing; a named one opens
        // its own page.
        final wanted = widget.catalogId;
        final selected = wanted == null || wanted.isEmpty
            ? null
            : boards.where((board) => board.id == wanted).firstOrNull;
        if (selected == null) {
          return Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s16, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
            child: SingleChildScrollView(
              key: const PageStorageKey('music-charts-wall'),
              child: MusicChartWall(boards: boards, onOpen: (board) => widget.onCatalog(board.id)),
            ),
          );
        }
        // The head reads the board's songs from the same fetch the list under
        // it uses: the family provider is keyed on the board, so asking twice
        // is still one ask. The fetch also knows the board better than the
        // tabs do — a source that answers with its own cover and blurb hands
        // back the enriched board, and the head wears that.
        final page = ref.watch(musicCatalogItemsProvider(selected)).value;
        final songs = page?.items ?? const <audio.MusicTrack>[];
        // The head folds under a short viewport the way the playlist details
        // do — capped at less than half the column, scrollable inside — so a
        // two-line blurb plus wrapped verbs cannot starve the song list
        // below.
        return LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The back row the details share: back to the wall of boards,
              // the page's own name start-aligned — the reference's chart
              // page has no board tabs; the wall is where boards change.
              MusicDetailBackRow(
                title: t.navigation.musicToplist,
                onBack: () {
                  // The wall is not the list the picks were made on.
                  setState(_selection.reset);
                  widget.onCatalog('');
                },
              ),
              // Both keys live on the selected board: a board switch swaps
              // the subtrees instead of reusing them, so a board the listener
              // has scrolled (a cached one especially, where data returns
              // without ever showing the skeleton) never opens mid-list.
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.45),
                  child: SingleChildScrollView(
                    key: ValueKey('chart-head-${selected.id}'),
                    child: MusicChartBoardHead(
                      catalog: page?.catalog ?? selected,
                      songs: songs,
                      selecting: _selection.selecting,
                      onToggleSelection: songs.isEmpty
                          ? null
                          : () => setState(() => _selection.setSelecting(selecting: !_selection.selecting)),
                      onCollect: () => _collect(context, ref, selected),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: MusicChartItems(
                  catalog: selected,
                  selection: _selection,
                  onChanged: () => setState(() {}),
                  key: ValueKey('chart-items-${selected.id}'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// The reference's board 收藏: the board lands in the viewer's lists as a
  /// linked one (`board__<id>`), so a later pass can pull it afresh; a
  /// second collect of the same board offers to refresh what is there.
  /// The board's songs are fetched before any list is touched, and a failure
  /// anywhere toasts — an empty linked list left behind a dead fetch would
  /// only confuse.
  Future<void> _collect(BuildContext context, WidgetRef ref, audio.MusicCatalog catalog) async {
    final t = context.t;
    final controller = ref.read(musicPlaylistsProvider.notifier);
    final split = catalog.id.indexOf(':');
    if (split < 0) return;
    final sourceId = catalog.id.substring(0, split);
    final sourceListId = 'board__${catalog.id.substring(split + 1)}';
    try {
      final existing = controller.findLinked(sourceId, sourceListId);
      if (existing != null) {
        final confirmed = await showAppDialog<bool>(
          context: context,
          builder: (context) => AppDialog(
            title: Text(t.music.playlistUpdateOnline),
            description: Text(t.music.duplicateListTip(name: existing.name)),
            actions: [
              DsButton(
                variant: DsButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(t.common.cancel),
              ),
              DsButton(onPressed: () => Navigator.of(context).pop(true), child: Text(t.common.confirm)),
            ],
          ),
        );
        if (confirmed != true || !context.mounted) return;
        final tracks = (await ref.read(musicCatalogItemsProvider(catalog).future)).items;
        // The captured controller, not a fresh read: the await above may outlive
        // this page, and a disposed WidgetRef cannot be asked again.
        final count = await controller.replaceTracks(existing.id, tracks);
        if (!context.mounted) return;
        showDsToast(
          context: context,
          title: t.music.onlineUpdatedToast(name: existing.name, count: count),
          status: DsStatus.success,
        );
        return;
      }
      final tracks = (await ref.read(musicCatalogItemsProvider(catalog).future)).items;
      final playlist = await controller.create(catalog.name);
      if (playlist == null) {
        // The shelf is full: silence reads as a dead verb, so the real
        // reason gets its own word (the playlist chooser's toast).
        if (context.mounted) {
          showDsToast(context: context, title: t.music.playlistLimitReached, status: DsStatus.warning);
        }
        return;
      }
      // No mounted check here: link and fill run on the captured controller,
      // and stopping between them would strand a half-made list the viewer
      // never hears about — the online import's own shape.
      await controller.linkSource(playlist.id, source: sourceId, sourceListId: sourceListId);
      final added = await controller.addTracks(playlist.id, tracks);
      if (!context.mounted) return;
      showDsToast(
        context: context,
        title: t.music.onlineImported(name: playlist.name, count: added),
        status: added > 0 ? DsStatus.success : DsStatus.warning,
      );
    } on Object catch (failure) {
      if (context.mounted) {
        showDsToast(
          context: context,
          title: t.music.playlistImportFailed(error: '$failure'),
          status: DsStatus.danger,
        );
      }
    }
  }
}

/// The board's own head, the layer the reference puts over a chart's rows
/// before the first numbered song: the cover the fetch names for the board —
/// the source's own when it gives one, its lead track's otherwise — the board
/// named over how many it holds and how long they run, the source's own
/// description when it gives one, and the verbs that act on the whole board
/// rather than on one row.
///
/// The same layer 在线歌单's detail page already gives a playlist; a board was
/// the module's one list you could only play one song at a time. The collect
/// verb moved here from the board tabs above, where it was a bare glyph with
/// no word — it belongs beside the board it collects.
final class MusicChartBoardHead extends ConsumerStatefulWidget {
  const MusicChartBoardHead({
    required this.catalog,
    required this.songs,
    required this.onCollect,
    this.selecting = false,
    this.onToggleSelection,
    super.key,
  });

  /// The board the rows under the head belong to.
  final audio.MusicCatalog catalog;

  /// Its songs as they were fetched. Empty while the board is still on its
  /// way, which leaves every verb out rather than leaving a button that
  /// answers nothing.
  final List<audio.MusicTrack> songs;

  /// Collects the board into the viewer's own lists; the head keeps the
  /// button busy until it settles.
  final Future<void> Function() onCollect;

  /// Whether the rows under the head are picking rows, and the verb that
  /// enters or leaves that mode — null on a board with no songs yet, where
  /// there is nothing to pick.
  final bool selecting;
  final VoidCallback? onToggleSelection;

  @override
  ConsumerState<MusicChartBoardHead> createState() => _MusicChartBoardHeadState();
}

final class _MusicChartBoardHeadState extends ConsumerState<MusicChartBoardHead> {
  /// The collect is running: the button shows it and takes no second ask.
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return _HeadBody(
      catalog: widget.catalog,
      songs: widget.songs,
      selecting: widget.selecting,
      onToggleSelection: widget.onToggleSelection,
      collectBusy: _busy,
      onCollect: () async {
        setState(() => _busy = true);
        try {
          await widget.onCollect();
        } finally {
          if (mounted) setState(() => _busy = false);
        }
      },
    );
  }
}

final class _HeadBody extends ConsumerWidget {
  const _HeadBody({
    required this.catalog,
    required this.songs,
    required this.collectBusy,
    required this.onCollect,
    this.selecting = false,
    this.onToggleSelection,
  });

  final audio.MusicCatalog catalog;
  final List<audio.MusicTrack> songs;
  final bool collectBusy;
  final Future<void> Function() onCollect;
  final bool selecting;
  final VoidCallback? onToggleSelection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final player = ref.read(musicPlayerProvider.notifier);
    // A board names no cover of its own when the tabs list it, so the head
    // wears what the fetch learned — the board's own picture when the source
    // gave one, otherwise its first track's art. The first track *with* a
    // picture, not the first track: a lead row that lists no art must not
    // grey the whole head out over it.
    final total = songs.fold<Duration>(Duration.zero, (sum, song) => sum + (song.duration ?? Duration.zero));
    return MusicDetailHero(
      kind: t.music.kindChart,
      fallbackIcon: DsIcons.trophy,
      coverUri: catalog.coverUri ?? songs.where((song) => song.coverUri != null).firstOrNull?.coverUri,
      fallbackTitle: catalog.name,
      title: catalog.name,
      facts: [
        if (songs.isNotEmpty)
          [t.music.songsCount(count: songs.length), if (total > Duration.zero) musicDurationText(total)].join(' · '),
      ],
      description: catalog.description,
      onPlayAll: songs.isEmpty ? null : () => unawaited(player.playAll(songs)),
      playSemanticLabel: t.music.playAll,
      playLabel: t.music.playAll,
      actions: [
        if (songs.isNotEmpty)
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.shuffle, size: 16),
            onPressed: () => unawaited(player.playAll([...songs]..shuffle(math.Random()))),
            child: Text(t.music.modeRandom),
          ),
        if (songs.isNotEmpty)
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            loading: collectBusy,
            leading: const DsIcon(DsIcons.listPlus, size: 16),
            onPressed: () => unawaited(onCollect()),
            child: Text(t.music.boardCollect),
          ),
        if (onToggleSelection != null)
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: onToggleSelection,
            child: Text(selecting ? t.music.selectionCancel : t.music.selectionStart),
          ),
      ],
    );
  }
}

/// One board's songs, playing the whole board from the chosen row — and
/// picking rows when the head's selection is open, its batch verbs riding
/// above the table.
final class MusicChartItems extends ConsumerWidget {
  const MusicChartItems({required this.catalog, required this.selection, required this.onChanged, super.key});

  final audio.MusicCatalog catalog;

  /// The open board's picking state, held by the view above so the head's
  /// toggle and these rows drive the same picks.
  final MusicRowSelection selection;

  /// Tells the view above a pick moved — the state is not this widget's, so
  /// the mutation is not its rebuild either.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final items = ref.watch(musicCatalogItemsProvider(catalog));
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    final playerController = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favouriteController = ref.read(musicFavouritesProvider.notifier);
    final inset = PageLayoutScope.insetOf(context);
    final picked = selection.pickedOf(items.value?.items ?? const <audio.MusicTrack>[]);
    final selectionBar = selection.selecting
        ? Padding(
            padding: EdgeInsetsDirectional.fromSTEB(inset, DsSpace.s4, inset, DsSpace.s8),
            child: MusicSelectionBar(
              rangeMode: selection.rangeMode,
              pickedCount: picked.length,
              totalCount: items.value?.items.length ?? 0,
              onRangeModeChanged: (value) {
                selection.rangeMode = value;
                onChanged();
              },
              onToggleAll: () {
                selection.toggleAll(items.value?.items.length ?? 0);
                onChanged();
              },
              verbs: [
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.play, size: 16),
                  onPressed: picked.isEmpty
                      ? null
                      : () async {
                          await playerController.playAll(picked);
                          selection.reset();
                          onChanged();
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
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.listMusic, size: 16),
                  onPressed: picked.isEmpty
                      ? null
                      : () => unawaited(showAddTracksToPlaylistDialog(context, ref, picked)),
                  child: Text(t.music.addToPlaylist),
                ),
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.download, size: 16),
                  onPressed: picked.isEmpty
                      ? null
                      : () async {
                          final queued = await ref
                              .read(musicDownloadsProvider.notifier)
                              .downloadAll(picked, listName: catalog.name);
                          selection.reset();
                          onChanged();
                          if (!context.mounted) return;
                          showDsToast(
                            context: context,
                            title: t.music.downloadAllQueued(count: queued),
                            status: queued > 0 ? DsStatus.success : DsStatus.warning,
                          );
                        },
                  child: Text(t.music.selectionDownload),
                ),
              ],
            ),
          )
        : null;
    return items.when(
      loading: () => Padding(
        padding: EdgeInsets.symmetric(horizontal: inset, vertical: DsSpace.s16),
        child: const SkeletonRows(),
      ),
      error: (error, _) => Center(
        child: DsEmptyState(
          icon: DsIcon(MusicView.toplists.icon),
          title: Text(t.music.chartsFailed),
          description: Text('$error'),
          actions: [
            DsButton(onPressed: () => ref.invalidate(musicCatalogItemsProvider(catalog)), child: Text(t.common.retry)),
          ],
        ),
      ),
      data: (page) {
        final songs = page.items;
        if (songs.isEmpty) {
          return Center(
            child: DsEmptyState(
              icon: DsIcon(MusicView.toplists.icon),
              title: Text(t.music.chartsEmptyTitle),
              description: Text(t.music.chartsEmptyDescription),
            ),
          );
        }
        // The band above the rows stays while they move: the batch verbs,
        // when the picks are on, over the column titles.
        return Column(
          children: [
            ?selectionBar,
            const MusicTableBand(),
            Expanded(
              child: ListView.builder(
                // The key rides the board: one constant string made every
                // board read and write the same storage bucket, so board B
                // opened at board A's offset — exactly what the subtree
                // swap above means to prevent.
                key: PageStorageKey('music-charts-${catalog.id}'),
                padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
                itemCount: songs.length,
                itemBuilder: (context, index) {
                  final song = songs[index];
                  // The board is a ranking, not a plain list: the # column
                  // prints the place, and the three first wear the accent —
                  // the reference's 排名列进 # 列,前三名高亮.
                  return MusicSongRow(
                    track: song,
                    number: index + 1,
                    ranked: true,
                    playing: playingKey == musicTrackKey(song),
                    favourite: favourites.contains(song),
                    selecting: selection.selecting,
                    selected: selection.selecting && selection.isPicked(index),
                    onSelected: () {
                      if (selection.rangeMode) {
                        selection.rangeAt(songs.length, index);
                      } else {
                        selection.toggleAt(index);
                      }
                      onChanged();
                    },
                    onPlay: () => unawaited(playerController.playAll(songs, index: index)),
                    onFavourite: () => unawaited(favouriteController.toggle(song)),
                    onPlayNext: () => unawaited(playerController.playNext(song)),
                    onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
                    onDownload: () => unawaited(downloadTrackWithToast(context, ref, song, listName: catalog.name)),
                    onToggleSource: () => unawaited(showToggleSourceDialog(context, ref, song)),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
