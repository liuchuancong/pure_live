import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/dedupe/music_dedupe.dart';
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider;
import 'package:pure_live/modules/music/library/playlists/music_playlists.dart' show musicPlaylistsProvider;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show MusicArtwork;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

/// The container id the favourites' occurrences carry — a playlist's id can
/// never collide with it (playlist ids are the store's own).
const String kMusicDedupeFavouritesContainer = 'music.dedupe.favourites';

/// Opens the duplicate review over the viewer's own shelves — the favourites
/// and every playlist. The shelves are read live, so the panel reflects each
/// removal the moment the store takes it.
Future<void> showMusicDedupePanel(BuildContext context) {
  final t = context.t;
  return showAppPanel(
    context: context,
    builder: (_) => AppPanel(
      title: Text(t.music.dedupeTitle),
      semanticLabel: t.music.dedupeTitle,
      scrollable: false,
      minChildHeight: 0,
      child: const MusicDedupePanel(),
    ),
  );
}

/// The review itself: the groups the shelves hold, each with its rows and the
/// verbs that drop one.
///
/// The panel decides nothing — a remix against the original reads as a
/// duplicate here exactly as much as a true double-add does, so every row
/// waits for the viewer's own verdict, and the group dissolves the moment
/// fewer than two rows remain.
final class MusicDedupePanel extends ConsumerWidget {
  /// The duplicate review.
  const MusicDedupePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final favourites = ref.watch(musicFavouritesProvider);
    final playlists = ref.watch(musicPlaylistsProvider);
    // The shelves walk once, each row stamped with its shelf's id; the labels
    // ride beside them so a row can name where it lives.
    final labels = <String, String>{kMusicDedupeFavouritesContainer: t.music.mineFavourites};
    final occurrences = <MusicDuplicateOccurrence>[
      for (final track in favourites) (container: kMusicDedupeFavouritesContainer, track: track),
    ];
    for (final playlist in playlists) {
      labels[playlist.id] = playlist.name;
      occurrences.addAll([for (final track in playlist.tracks) (container: playlist.id, track: track)]);
    }
    final groups = musicDuplicateGroupsOf(occurrences);
    if (groups.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.listMusic),
          title: Text(t.music.dedupeEmptyTitle),
          description: Text(t.music.dedupeEmptyDescription),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: DsSpace.s8),
      itemCount: groups.length,
      itemBuilder: (context, index) => _DuplicateGroupCard(
        group: groups[index],
        labelOf: (container) => labels[container] ?? container,
      ),
    );
  }
}

/// One group as a card: the song the rows answer to, the count, the keep-first
/// verb, and each row with its own drop verb.
final class _DuplicateGroupCard extends ConsumerWidget {
  const _DuplicateGroupCard({required this.group, required this.labelOf});

  final MusicDuplicateGroup group;

  final String Function(String container) labelOf;

  /// Drops one occurrence from its shelf; a refused write speaks, the way the
  /// shelves' own removals do.
  Future<bool> _remove(BuildContext context, WidgetRef ref, MusicDuplicateOccurrence occurrence) async {
    final t = context.t;
    final removed = await switch (occurrence.container) {
      kMusicDedupeFavouritesContainer => ref.read(musicFavouritesProvider.notifier).remove(occurrence.track),
      final playlistId => ref.read(musicPlaylistsProvider.notifier).removeTrack(playlistId, occurrence.track),
    };
    if (removed || !context.mounted) return removed;
    showDsToast(context: context, title: t.music.libraryWriteFailed, status: DsStatus.danger);
    return removed;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    // The group's face is its first row's own words — the normalized identity
    // is the match key, not a name to read.
    final face = group.occurrences.first.track;
    final rest = group.occurrences.sublist(1);
    return Padding(
      padding: const EdgeInsets.fromLTRB(DsSpace.s4, DsSpace.s4, DsSpace.s4, 0),
      child: DsCard(
        style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s5)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s4,
          children: [
            Row(
              spacing: DsSpace.s4,
              children: [
                Expanded(
                  child: Text(
                    [face.title, if (face.artist.isNotEmpty) face.artist].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.bodyStrong.copyWith(color: colors.text),
                  ),
                ),
                Text(
                  t.music.songsCount(count: group.occurrences.length),
                  maxLines: 1,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
                DsTooltip(
                  excludeFromSemantics: true,
                  message: t.music.dedupeKeepFirst(count: rest.length),
                  child: DsButton(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    semanticLabel: t.music.dedupeKeepFirst(count: rest.length),
                    onPressed: () async {
                      for (final occurrence in rest) {
                        await _remove(context, ref, occurrence);
                      }
                    },
                    child: Text(t.music.dedupeKeepFirst(count: rest.length)),
                  ),
                ),
              ],
            ),
            for (final occurrence in group.occurrences)
              Row(
                spacing: DsSpace.s4,
                children: [
                  MusicArtwork(track: occurrence.track),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: DsSpace.s3,
                      children: [
                        Text(
                          occurrence.track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.body.copyWith(color: colors.text),
                        ),
                        Text(
                          labelOf(occurrence.container),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  DsButton(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    onPressed: () => unawaited(_remove(context, ref, occurrence)),
                    child: Text(t.music.dedupeRemove),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
