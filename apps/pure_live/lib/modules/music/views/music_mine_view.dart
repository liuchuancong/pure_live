import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/controller/library/music_library.dart'
    show musicFavouritesProvider, musicRecentProvider, musicTrackKey;
import 'package:pure_live/modules/music/controller/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/shared.dart' show MusicSectionHead;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// 我的列表: the songs this module collected and played, each section playing
/// its own list from the chosen row.
final class MusicMineView extends ConsumerWidget {
  const MusicMineView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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

    // One section as slivers: the caption over a card whose top carries the
    // table header and whose rows the SliverList builds as they scroll into
    // view — favourites are unbounded, and the eager Column built every one
    // of them at once. The card's look travels with the pieces: the header
    // and the cap wear the rounded corners and the shadow, the rows carry
    // the surface between them, dividers where the card's inner padding
    // starts.
    List<Widget> songSection(
      String title,
      List<audio.MusicTrack> songs, {
      required Future<bool> Function(audio.MusicTrack track) remove,
      Widget? trailing,
      bool caption = true,
    }) => [
      if (caption)
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(inset, 0, inset, DsSpace.s8),
          sliver: SliverToBoxAdapter(
            child: MusicSectionHead(
              title: title,
              hint: t.music.songsCount(count: songs.length),
              trailing: [?trailing],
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
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: () => unawaited(clearFavourites()),
            child: Text(t.music.favouritesClear),
          ),
        ],
      );
    }

    return CustomScrollView(
      key: const PageStorageKey('music-mine'),
      slivers: [
        if (favourites.isNotEmpty) SliverToBoxAdapter(child: favouritesHeader()),
        if (favourites.isNotEmpty)
          ...songSection(t.music.mineFavourites, favourites, remove: favouriteController.remove, caption: false),
        if (favourites.isNotEmpty && recent.isNotEmpty) const SliverToBoxAdapter(child: SizedBox(height: DsSpace.s16)),
        if (recent.isNotEmpty)
          // The 清空 verb belongs on the section's own tool line, at its end
          // where the rest of the module puts the verbs that act on the
          // whole list.
          ...songSection(
            t.music.mineRecent,
            recent,
            remove: recentController.remove,
            trailing: DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: () => unawaited(clearRecent()),
              child: Text(t.music.clearRecent),
            ),
          ),
        // The closing spacer clears the glass bar and the gesture bar, the
        // module's tab pages' form.
        SliverToBoxAdapter(child: SizedBox(height: DsSpace.s24 + MediaQuery.paddingOf(context).bottom)),
      ],
    );
  }
}
