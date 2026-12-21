import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/catalog/music_catalog.dart';
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/library/local/music_local.dart' show musicLocalProvider;
import 'package:pure_live/modules/music/library/smart/music_smart_playlists.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart' show showAddTracksToPlaylistDialog;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart';
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_smart_rules.dart' show showSmartPlaylistPanel;
import 'package:pure_live/modules/music/widgets/music_table_band.dart' show MusicDetailScroll;
import 'package:pure_live/modules/music/widgets/music_tag_edit.dart' show showEditTrackTagsDialog;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show MusicSongRow, musicFileNameOf, musicTrackCredits;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;

/// The library's own detail pages: one shape for the album, artist, genre and
/// folder shelves the catalog files, and the smart lists' live answers.
///
/// The online album and artist pages stay theirs — a platform's page answers
/// from its own endpoint and carries its own facts. This page answers from the
/// viewer's library, so its hero reads the files: the songs a shelf holds, how
/// long they run, the year the album's files agree on.
enum MusicCollectionTarget {
  /// One album of the catalog.
  album,

  /// One artist of the catalog.
  artist,

  /// One genre of the catalog.
  genre,

  /// One folder of the catalog.
  folder,

  /// One smart playlist, evaluated over the pool.
  smart;

  /// The catalog shelf this target reads; null for the smart list, whose
  /// rows are rules' answers rather than a grouping's.
  MusicCatalogKind? get catalogKind => switch (this) {
    MusicCollectionTarget.album => MusicCatalogKind.album,
    MusicCollectionTarget.artist => MusicCatalogKind.artist,
    MusicCollectionTarget.genre => MusicCatalogKind.genre,
    MusicCollectionTarget.folder => MusicCatalogKind.folder,
    MusicCollectionTarget.smart => null,
  };

  /// Parses the route's `kind` word; null when it names no target.
  static MusicCollectionTarget? parse(String word) => switch (word) {
    'album' => MusicCollectionTarget.album,
    'artist' => MusicCollectionTarget.artist,
    'genre' => MusicCollectionTarget.genre,
    'folder' => MusicCollectionTarget.folder,
    'smart' => MusicCollectionTarget.smart,
    _ => null,
  };

  @override
  String toString() => switch (this) {
    MusicCollectionTarget.album => 'album',
    MusicCollectionTarget.artist => 'artist',
    MusicCollectionTarget.genre => 'genre',
    MusicCollectionTarget.folder => 'folder',
    MusicCollectionTarget.smart => 'smart',
  };
}

/// One library shelf's page.
final class MusicCollectionPage extends ConsumerWidget {
  /// The shelf [target] names, found by [groupKey] — a smart list's id.
  const MusicCollectionPage({required this.target, required this.groupKey, super.key});

  /// Which shelf the page reads.
  final MusicCollectionTarget target;

  /// The shelf's stable key — a name pair, a folder's path, a smart list's id.
  final String groupKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    // Escape walks back, the way it leaves the player and the platform pages.
    return CallbackShortcuts(
      bindings: <SingleActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(),
      },
      child: Focus(
        autofocus: true,
        child: ColoredBox(
          color: colors.canvas,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MusicBrowseHeader(title: switch (target) {
                  MusicCollectionTarget.album => t.music.albumPageTitle,
                  MusicCollectionTarget.artist => t.music.artistPageTitle,
                  MusicCollectionTarget.smart => t.music.smartPageTitle,
                  MusicCollectionTarget.genre => t.music.genrePageTitle,
                  MusicCollectionTarget.folder => t.music.folderPageTitle,
                }),
                Expanded(child: _CollectionBody(target: target, groupKey: groupKey)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _CollectionBody extends ConsumerWidget {
  const _CollectionBody({required this.target, required this.groupKey});

  final MusicCollectionTarget target;

  final String groupKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final local = ref.watch(musicLocalProvider);
    // The scan is still walking: an empty answer would read as an empty shelf
    // rather than a library not yet counted.
    if (local.loading) return const MusicBrowseLoading();

    final (
      name,
      tracks,
      year,
      description,
      roundCover,
    ) = switch (target) {
      MusicCollectionTarget.smart => _smart(context, ref),
      _ => _shelf(ref),
    };
    if (tracks.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: switch (target) {
            MusicCollectionTarget.smart => const DsIcon(DsIcons.wand),
            MusicCollectionTarget.folder => const DsIcon(DsIcons.folderOpen),
            MusicCollectionTarget.genre => const DsIcon(DsIcons.audioLines),
            MusicCollectionTarget.artist => const DsIcon(DsIcons.userRound),
            MusicCollectionTarget.album => const DsIcon(DsIcons.discAlbum),
          },
          title: Text(
            switch (target) {
              MusicCollectionTarget.smart => t.music.smartMissing,
              _ => t.music.collectionMissing,
            },
          ),
          description: Text(t.music.collectionMissingDescription),
        ),
      );
    }
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    final favourites = ref.watch(musicFavouritesProvider);
    final favouritesController = ref.read(musicFavouritesProvider.notifier);
    final player = ref.read(musicPlayerProvider.notifier);
    final albumCount = target == MusicCollectionTarget.artist
        ? {for (final track in tracks) track.album.trim().toLowerCase()}.where((album) => album.isNotEmpty).length
        : 0;
    // A select on the controller provider is not the generated class's own
    // API here; the watch is whole and the find is cheap — one id walk per
    // rebuild, which the playing tick already pays for the table anyway.
    final playlist = target == MusicCollectionTarget.smart
        ? ref.watch(musicSmartPlaylistsProvider).where((candidate) => candidate.id == groupKey).firstOrNull
        : null;
    // One scroll: the head leaves with the first rows, and the band under
    // it — the count over the column titles — stays. (The list counts its
    // rows alone: an extra trailing item once walked one row past the end.)
    return MusicDetailScroll(
      head: _CollectionHero(
        name: name,
        tracks: tracks,
        target: target,
        year: year,
        albumCount: albumCount,
        description: description,
        roundCover: roundCover,
        playlist: playlist,
      ),
      leading: Text(
        t.music.songsSection(count: tracks.length),
        style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
      ),
      itemCount: tracks.length,
      bottomPadding: DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
      itemBuilder: (context, index) {
        final song = tracks[index];
        return MusicSongRow(
          track: song,
          number: index + 1,
          playing: playingKey == musicTrackKey(song),
          favourite: favourites.contains(song),
          onPlay: () => unawaited(player.playAll(tracks, index: index)),
          onFavourite: () => unawaited(favouritesController.toggle(song)),
          onPlayNext: () => unawaited(player.playNext(song)),
          onAddToPlaylist: () => unawaited(showAddTracksToPlaylistDialog(context, ref, [song])),
          onEditTags: song.isLocal ? () => unawaited(showEditTrackTagsDialog(context, ref, song)) : null,
          // The folder shelf is the one place the file's own name still
          // matters; the credits lead everywhere a tag line exists.
          subtitle: target == MusicCollectionTarget.folder
              ? (musicTrackCredits(song) ?? (song.localPath == null ? null : musicFileNameOf(song.localPath!)))
              : musicTrackCredits(song),
        );
      },
    );
  }

  /// The catalog shelf's answer; the tuple is (name, tracks, year, path
  /// description, round cover).
  (String, List<audio.MusicTrack>, int?, String?, bool) _shelf(WidgetRef ref) {
    final kind = target.catalogKind!;
    final groups = ref.watch(musicCatalogGroupsProvider(kind));
    final group = musicCatalogGroupByKey(groups, groupKey);
    if (group == null) return ('', const [], null, null, false);
    return (group.name, group.tracks, group.year, group.directoryPath, target == MusicCollectionTarget.artist);
  }

  /// The smart list's answer: its name and today's evaluated rows.
  (String, List<audio.MusicTrack>, int?, String?, bool) _smart(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final playlist = ref.watch(
      musicSmartPlaylistsProvider.select(
        (playlists) => playlists.where((candidate) => candidate.id == groupKey).firstOrNull,
      ),
    );
    if (playlist == null) return ('', const [], null, null, false);
    final tracks = ref.watch(musicSmartTracksProvider(groupKey));
    final description = t.music.smartSummary(
      match: playlist.match == MusicSmartMatch.all ? t.music.smartMatchAll : t.music.smartMatchAny,
      count: playlist.rules.length,
    );
    return (playlist.name, tracks, null, description, false);
  }
}

/// The shelf's head: the files' own facts, the play disc, and the verbs that
/// file the songs — plus the smart list's own edit and delete.
final class _CollectionHero extends ConsumerWidget {
  const _CollectionHero({
    required this.name,
    required this.tracks,
    required this.target,
    required this.year,
    required this.albumCount,
    required this.description,
    required this.roundCover,
    required this.playlist,
  });

  final String name;

  final List<audio.MusicTrack> tracks;

  final MusicCollectionTarget target;

  final int? year;

  final int albumCount;

  final String? description;

  final bool roundCover;

  final MusicSmartPlaylist? playlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final knownSeconds = tracks.fold<int>(0, (total, track) {
      final duration = track.duration;
      return total + (duration == null || duration.inMilliseconds <= 0 ? 0 : duration.inSeconds);
    });
    final player = ref.read(musicPlayerProvider.notifier);
    final display = name.isEmpty
        ? switch (target) {
            MusicCollectionTarget.album => t.music.songAlbumUnknown,
            _ => t.music.collectionMissing,
          }
        : name;
    final facts = [
      if (year != null) '$year',
      if (target == MusicCollectionTarget.artist && albumCount > 0) t.music.albumsCount(count: albumCount),
      if (playlist case final smart?) t.music.smartRulesCount(count: smart.rules.length),
      t.music.songsCount(count: tracks.length),
      if (knownSeconds > 0) t.music.albumTotalDuration(count: (knownSeconds / 60).ceil()),
    ];
    return MusicDetailHero(
      kind: switch (target) {
        MusicCollectionTarget.album => t.music.albumPageTitle,
        MusicCollectionTarget.artist => t.music.artistPageTitle,
        MusicCollectionTarget.smart => t.music.smartPageTitle,
        MusicCollectionTarget.genre => t.music.genrePageTitle,
        MusicCollectionTarget.folder => t.music.folderPageTitle,
      },
      fallbackIcon: switch (target) {
        MusicCollectionTarget.artist => DsIcons.userRound,
        MusicCollectionTarget.smart => DsIcons.wand,
        MusicCollectionTarget.genre => DsIcons.music,
        MusicCollectionTarget.folder => DsIcons.folder,
        _ => DsIcons.discAlbum,
      },
      coverUri: tracks.map((track) => track.coverUri).whereType<Uri>().firstOrNull,
      fallbackTitle: display,
      title: display,
      facts: facts,
      description: description,
      roundCover: roundCover,
      onPlayAll: tracks.isEmpty ? null : () => unawaited(player.playAll(tracks)),
      playSemanticLabel: t.music.playAll,
      playLabel: t.music.playAll,
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          leading: const DsIcon(DsIcons.listPlus, size: 16),
          onPressed: () => unawaited(showAddTracksToPlaylistDialog(context, ref, tracks)),
          child: Text(t.music.addToPlaylist),
        ),
        if (playlist case final smart?)
          ...[
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.pencil, size: 16),
              onPressed: () => unawaited(showSmartPlaylistPanel(context, existing: smart)),
              child: Text(t.music.smartEdit),
            ),
            DsTooltip(
              excludeFromSemantics: true,
              message: t.music.smartDelete,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.smartDelete,
                onPressed: () async {
                  final confirmed = await showAppConfirm(
                    context: context,
                    title: t.music.smartDelete,
                    description: t.music.smartDeleteDescription(name: smart.name),
                    confirmLabel: t.music.smartDelete,
                    cancelLabel: t.common.cancel,
                    destructive: true,
                  );
                  if (!confirmed || !context.mounted) return;
                  unawaited(ref.read(musicSmartPlaylistsProvider.notifier).remove(smart.id));
                  if (context.mounted) Navigator.of(context).maybePop();
                },
                icon: const DsIcon(DsIcons.trash2, size: 16),
              ),
            ),
          ],
      ],
    );
  }
}
