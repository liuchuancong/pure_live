import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/navigation/shell_navigation.dart' show popPageOrOpenModule;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/catalog/music_catalog.dart';
import 'package:pure_live/modules/music/library/local/music_local.dart' show musicLocalProvider;
import 'package:pure_live/modules/music/library/smart/music_smart_playlists.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart' show showAddTracksToPlaylistDialog;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart';
import 'package:pure_live/modules/music/widgets/music_detail_chrome.dart';
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_detail_tracks_view.dart' show MusicDetailTracksView;
import 'package:pure_live/modules/music/widgets/music_smart_rules.dart' show showSmartPlaylistPanel;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show musicFileNameOf, musicTrackCredits;
import 'package:pure_live/shared/shared.dart' show AppModule, NavigationItem, showAppConfirm;

/// The library's own detail pages: one shape for the album, artist, genre and
/// folder shelves the catalog files, and the smart lists' live answers.
enum MusicCollectionTarget {
  album,
  artist,
  genre,
  folder,
  smart;

  MusicCatalogKind? get catalogKind => switch (this) {
    MusicCollectionTarget.album => MusicCatalogKind.album,
    MusicCollectionTarget.artist => MusicCatalogKind.artist,
    MusicCollectionTarget.genre => MusicCatalogKind.genre,
    MusicCollectionTarget.folder => MusicCatalogKind.folder,
    MusicCollectionTarget.smart => null,
  };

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

/// One library shelf's pushed detail page on `ModuleRouteChrome`.
final class MusicCollectionPage extends ConsumerWidget {
  const MusicCollectionPage({required this.target, required this.groupKey, super.key});

  final MusicCollectionTarget target;
  final String groupKey;

  String _kindLabel(Translations t) => switch (target) {
    MusicCollectionTarget.album => t.music.albumPageTitle,
    MusicCollectionTarget.artist => t.music.artistPageTitle,
    MusicCollectionTarget.smart => t.music.smartPageTitle,
    MusicCollectionTarget.genre => t.music.genrePageTitle,
    MusicCollectionTarget.folder => t.music.folderPageTitle,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final label = _kindLabel(t);
    final local = ref.watch(musicLocalProvider);
    return buildMusicDetailRouteShell(
      title: label,
      navItem: NavigationItem.musicLocal,
      body: local.loading
          ? musicScrollableCenter(const MusicBrowseLoading())
          : _CollectionBody(target: target, groupKey: groupKey, kindLabel: label),
    );
  }
}

final class _CollectionBody extends ConsumerWidget {
  const _CollectionBody({required this.target, required this.groupKey, required this.kindLabel});

  final MusicCollectionTarget target;
  final String groupKey;
  final String kindLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final (name, tracks, year, description, roundCover) = switch (target) {
      MusicCollectionTarget.smart => _smart(context, ref),
      _ => _shelf(ref),
    };
    final playlist = target == MusicCollectionTarget.smart
        ? ref.watch(musicSmartPlaylistsProvider).where((candidate) => candidate.id == groupKey).firstOrNull
        : null;
    void back() => popPageOrOpenModule(
      context,
      ref,
      fallbackModule: AppModule.music,
      fallbackItem: NavigationItem.musicLocal,
    );

    final extraMenu = <Widget>[
      if (playlist case final smart?) ...[
        DsMenuItem(
          leading: const DsIcon(DsIcons.pencil),
          label: Text(t.music.smartEdit),
          onPressed: () => unawaited(showSmartPlaylistPanel(context, existing: smart)),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.trash2),
          label: Text(t.music.smartDelete),
          destructive: true,
          onPressed: () => unawaited(_deleteSmart(context, ref, smart)),
        ),
      ],
    ];

    return MusicDetailTracksView(
      tracks: tracks,
      listName: name.isEmpty ? kindLabel : name,
      hasAlbum: target != MusicCollectionTarget.album,
      extraMenuItems: extraMenu,
      subtitleBuilder: target == MusicCollectionTarget.folder
          ? (track) => musicTrackCredits(track) ?? (track.localPath == null ? null : musicFileNameOf(track.localPath!))
          : null,
      hero: _CollectionHero(
        name: name,
        tracks: tracks,
        target: target,
        year: year,
        description: description,
        roundCover: roundCover,
      ),
      emptyState: DsEmptyState(
        icon: switch (target) {
          MusicCollectionTarget.smart => const DsIcon(DsIcons.wand),
          MusicCollectionTarget.folder => const DsIcon(DsIcons.folderOpen),
          MusicCollectionTarget.genre => const DsIcon(DsIcons.audioLines),
          MusicCollectionTarget.artist => const DsIcon(DsIcons.userRound),
          MusicCollectionTarget.album => const DsIcon(DsIcons.discAlbum),
        },
        title: Text(
          tracks.isEmpty && name.isNotEmpty
              ? t.music.playlistEmptyTitle
              : target == MusicCollectionTarget.smart
              ? t.music.smartMissing
              : t.music.collectionMissing,
        ),
        description: Text(t.music.collectionMissingDescription),
        actions: [
          if (target != MusicCollectionTarget.smart)
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: () => unawaited(ref.read(musicLocalProvider.notifier).rescan()),
              child: Text(t.music.localRescan),
            ),
          DsButton(variant: DsButtonVariant.secondary, size: DsSize.sm, onPressed: back, child: Text(t.common.back)),
        ],
      ),
    );
  }

  (String, List<audio.MusicTrack>, int?, String?, bool) _shelf(WidgetRef ref) {
    final kind = target.catalogKind!;
    final groups = ref.watch(musicCatalogGroupsProvider(kind));
    final group = musicCatalogGroupByKey(groups, groupKey);
    if (group == null) return ('', const [], null, null, false);
    return (group.name, group.tracks, group.year, group.directoryPath, target == MusicCollectionTarget.artist);
  }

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

  Future<void> _deleteSmart(BuildContext context, WidgetRef ref, MusicSmartPlaylist smart) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.smartDelete,
      description: t.music.smartDeleteDescription(name: smart.name),
      confirmLabel: t.music.smartDelete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final removed = await ref.read(musicSmartPlaylistsProvider.notifier).remove(smart.id);
    if (!context.mounted) return;
    if (removed) {
      popPageOrOpenModule(context, ref, fallbackModule: AppModule.music, fallbackItem: NavigationItem.musicSonglist);
    } else {
      showDsToast(context: context, title: t.music.smartWriteFailed, status: DsStatus.danger);
    }
  }
}

final class _CollectionHero extends ConsumerWidget {
  const _CollectionHero({
    required this.name,
    required this.tracks,
    required this.target,
    required this.year,
    required this.description,
    required this.roundCover,
  });

  final String name;
  final List<audio.MusicTrack> tracks;
  final MusicCollectionTarget target;
  final int? year;
  final String? description;
  final bool roundCover;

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
    final albumCount = target == MusicCollectionTarget.artist
        ? {for (final track in tracks) track.album.trim().toLowerCase()}.where((album) => album.isNotEmpty).length
        : 0;
    final covers = <Uri>[];
    for (final track in tracks) {
      final uri = track.coverUri;
      if (uri != null && !covers.contains(uri)) covers.add(uri);
    }
    final facts = [
      if (year != null) '$year',
      if (target == MusicCollectionTarget.artist && albumCount > 0) t.music.albumsCount(count: albumCount),
      t.music.songsCount(count: tracks.length),
      if (knownSeconds > 0) t.music.albumTotalDuration(count: (knownSeconds / 60).ceil()),
    ];
    final kindLabel = switch (target) {
      MusicCollectionTarget.album => t.music.albumPageTitle,
      MusicCollectionTarget.artist => t.music.artistPageTitle,
      MusicCollectionTarget.smart => t.music.smartPageTitle,
      MusicCollectionTarget.genre => t.music.genrePageTitle,
      MusicCollectionTarget.folder => t.music.folderPageTitle,
    };
    return MusicDetailHero(
      kind: kindLabel,
      fallbackIcon: switch (target) {
        MusicCollectionTarget.artist => DsIcons.userRound,
        MusicCollectionTarget.smart => DsIcons.wand,
        MusicCollectionTarget.genre => DsIcons.music,
        MusicCollectionTarget.folder => DsIcons.folder,
        _ => DsIcons.discAlbum,
      },
      coverUri: covers.firstOrNull,
      mosaicUris: roundCover ? const <Uri>[] : covers,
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
      ],
    );
  }
}
