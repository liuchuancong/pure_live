import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show VodVideo;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/vod/controller/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/shared.dart'
    show MusicCoverCard, MusicCoverCardMenu, RoomCoverChip, kMusicCoverCardVideoInfoExtent;

/// The video verbs and the two video surfaces — the cover card and the song
/// row — that the BiliMusic browse views (discover, charts, radio) all
/// speak through. One body of code, so a wall of videos behaves the same
/// whichever page laid it out.

/// The quick `BiliSong` a listing row of a video becomes when it rides a
/// queue; the real songs come from `biliExpandVideoToSongs` on play.
BiliSong biliQuickSongOf(VodVideo video) => BiliSong(
  bvid: video.bvid ?? video.id,
  cid: 0,
  title: video.title,
  up: video.uploader ?? '',
  cover: video.coverUrl ?? '',
  durationMs: video.duration?.inMilliseconds ?? 0,
);

/// Plays [video], expanding its multi-part body first; a single-part video
/// in a [contextList] plays with its neighbours as the queue.
Future<void> biliPlayVideo(BuildContext context, WidgetRef ref, VodVideo video, {List<VodVideo>? contextList}) async {
  final client = ref.read(vodClientProvider);
  final songs = await biliExpandVideoToSongs(client, video);
  // The expand can take seconds; the view that asked may be gone by the
  // time it lands, and a defunct ref cannot start a playback.
  if (!context.mounted || songs.isEmpty) return;
  if (songs.length > 1 || contextList == null || contextList.length <= 1) {
    await ref.read(biliMusicPlaybackProvider.notifier).play(songs.first, queue: songs, index: 0, forceReload: true);
    return;
  }
  final queue = [
    for (final item in contextList)
      if ((item.bvid ?? item.id) == (video.bvid ?? video.id)) songs.first else biliQuickSongOf(item),
  ];
  final idx = queue.indexWhere((s) => s.bvid == songs.first.bvid);
  await ref
      .read(biliMusicPlaybackProvider.notifier)
      .play(songs.first, queue: queue, index: idx < 0 ? 0 : idx, forceReload: true);
}

/// Plays [videos] as one queue, starting at its head.
Future<void> biliPlayAllVideos(BuildContext context, WidgetRef ref, List<VodVideo> videos) async {
  if (videos.isEmpty) return;
  await biliPlayVideo(context, ref, videos.first, contextList: videos);
}

/// Puts [video] right after the song on air. A song already in the queue
/// stays where it is — the controller skips silently — so the toast keeps
/// quiet with it instead of claiming an insert that never happened (the
/// playlist page's gate, and the queue row's playNextFromQueue rule).
Future<void> biliPlayNextVideo(BuildContext context, WidgetRef ref, VodVideo video) async {
  final client = ref.read(vodClientProvider);
  final songs = await biliExpandVideoToSongs(client, video);
  if (!context.mounted || songs.isEmpty) return;
  final playback = ref.read(biliMusicPlaybackProvider);
  if (playback.queue.any((entry) => entry.key == songs.first.key)) return;
  await ref.read(biliMusicPlaybackProvider.notifier).playNext(songs);
  if (context.mounted) showDsToast(context: context, title: context.t.bilimusic.queuedNext);
}

/// Appends [video] to the queue's tail. A video whose songs all sit in the
/// queue already joins nothing, so the toast stays quiet instead of claiming
/// an insert that never happened (the play-next verb's own gate).
Future<void> biliEnqueueVideo(BuildContext context, WidgetRef ref, VodVideo video) async {
  final client = ref.read(vodClientProvider);
  final songs = await biliExpandVideoToSongs(client, video);
  if (!context.mounted || songs.isEmpty) return;
  final added = await ref.read(biliMusicPlaybackProvider.notifier).enqueue(songs);
  if (!context.mounted || added == 0) return;
  showDsToast(context: context, title: context.t.bilimusic.queuedTail);
}

/// Queues [video] for download, with the result toast.
Future<void> biliDownloadVideo(BuildContext context, WidgetRef ref, VodVideo video) async {
  final client = ref.read(vodClientProvider);
  final songs = await biliExpandVideoToSongs(client, video);
  if (!context.mounted || songs.isEmpty) return;
  biliDownloadSongsWithToast(context, ref, songs);
}

/// Adds [video]'s songs to one of the viewer's playlists.
Future<void> biliAddVideoToPlaylist(BuildContext context, WidgetRef ref, VodVideo video) async {
  final client = ref.read(vodClientProvider);
  final songs = await biliExpandVideoToSongs(client, video);
  if (!context.mounted || songs.isEmpty) return;
  await biliShowAddToPlaylistDialog(context, ref, songs);
}

/// Collects [video]: one song toggles the favourite mark, a multi-part body
/// joins it whole.
Future<void> biliFavoriteVideo(BuildContext context, WidgetRef ref, VodVideo video) async {
  final client = ref.read(vodClientProvider);
  final songs = await biliExpandVideoToSongs(client, video);
  if (!context.mounted || songs.isEmpty) return;
  final library = ref.read(biliMusicLibraryProvider.notifier);
  final t = context.t;
  if (songs.length == 1) {
    // The video faces' verb: one entry per video, so the row heart's own
    // bvid match and the toggle agree — the discover row and the queue
    // neighbour are the same video to the heart.
    final added = library.toggleVideoFavorite(songs.first);
    showDsToast(context: context, title: added ? t.bilimusic.collected : t.bilimusic.favorited);
  } else {
    final added = library.addSongs(BiliMusicLibrary.kFavoritePlaylistId, songs);
    showDsToast(
      context: context,
      // Every part already in 我喜欢的 moves nothing: an "added 0" success
      // line reads as a glitch, so the neutral already-there line runs.
      title: added > 0 ? t.bilimusic.addedParts(count: added) : t.bilimusic.alreadyInList,
    );
  }
}

/// One video as the shared cover card: the card and its hover disc play,
/// the ⋮ carries the queue verbs. [badge] replaces the offline chip in the
/// cover's corner — the charts page stands its medal numbers there.
Widget biliVideoCard(
  BuildContext context,
  WidgetRef ref,
  Translations t,
  VodVideo video, {
  required bool playing,
  required bool offline,
  required List<VodVideo> contextList,
  Widget? badge,
}) {
  void play() => unawaited(biliPlayVideo(context, ref, video, contextList: contextList));
  final uploader = (video.uploader ?? '').trim().isEmpty ? 'Bilibili' : video.uploader!.trim();
  return MusicCoverCard(
    title: video.title,
    imageUrl: video.coverUrl ?? '',
    aspectRatio: 16 / 9,
    infoExtent: kMusicCoverCardVideoInfoExtent,
    metadata: uploader,
    playing: playing,
    cachePolicy: ImageCachePolicies.videoCover,
    onOpen: play,
    onPlay: play,
    badge: badge ?? (offline ? RoomCoverChip(text: t.bilimusic.downloadedBadge) : null),
    chips: [
      if (video.duration != null && video.duration! > Duration.zero)
        RoomCoverChip(text: biliFormatClock(video.duration!.inMilliseconds), compact: true),
    ],
    menuBuilder: (context) => MusicCoverCardMenu(
      semanticLabel: t.common.more,
      items: [
        DsMenuItem(
          leading: const DsIcon(DsIcons.listStart),
          label: Text(t.bilimusic.playNext),
          onPressed: () => unawaited(biliPlayNextVideo(context, ref, video)),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.listEnd),
          label: Text(t.bilimusic.enqueue),
          onPressed: () => unawaited(biliEnqueueVideo(context, ref, video)),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.heart),
          label: Text(t.bilimusic.collect),
          onPressed: () => unawaited(biliFavoriteVideo(context, ref, video)),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.listPlus),
          label: Text(t.bilimusic.addToPlaylist),
          onPressed: () => unawaited(biliAddVideoToPlaylist(context, ref, video)),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.download),
          label: Text(t.bilimusic.download),
          onPressed: () => unawaited(biliDownloadVideo(context, ref, video)),
        ),
      ],
    ),
  );
}

/// One video as the shared song row: index, 16:9 art, queue verbs. On a
/// [compact] host (below the 560 mark the recent page and the playlist page
/// fold at) the four verbs gather behind one overflow button, so a phone's
/// title keeps its room.
Widget biliVideoRow(
  BuildContext context,
  WidgetRef ref,
  Translations t,
  VodVideo video, {
  required int index,
  // The one field the row reads from the playback: callers watch it through
  // a select, so a transport tick rebuilding the state does not rebuild the
  // wall (the playlist page's same select rule).
  required String? playingBvid,
  required BiliMusicLibrary library,
  required Set<String> doneBvids,
  required List<VodVideo> contextList,
  bool rankAccent = false,
  bool compact = false,
}) {
  final colors = DsTheme.colorsOf(context);
  final song = biliQuickSongOf(video);
  final isFav = library.favorite.songs.any((s) => s.bvid == song.bvid);
  final isOffline = doneBvids.contains(song.bvid);
  return BiliSongRow(
    song: song,
    playing: playingBvid == song.bvid,
    offline: isOffline,
    leadingIndex: index,
    rankAccent: rankAccent,
    onPlay: () => unawaited(biliPlayVideo(context, ref, video, contextList: contextList)),
    trailing: compact
        ? [
            DsMenuAnchor(
              semanticLabel: t.common.more,
              align: DsAlign.end,
              items: [
                DsMenuItem(
                  leading: const DsIcon(DsIcons.listStart),
                  label: Text(t.bilimusic.playNext),
                  onPressed: () => unawaited(biliPlayNextVideo(context, ref, video)),
                ),
                // The tail verb rides the row menu too: the card menu has
                // it, and one list surface without it reads as a shorter
                // grammar for no reason. The icon follows the card menu's
                // enqueue mark as well — listPlus is the add-to-playlist
                // verb's own mark in this same menu.
                DsMenuItem(
                  leading: const DsIcon(DsIcons.listEnd),
                  label: Text(t.bilimusic.enqueue),
                  onPressed: () => unawaited(biliEnqueueVideo(context, ref, video)),
                ),
                DsMenuItem(
                  leading: DsIcon(DsIcons.heart, color: isFav ? colors.danger.fill : null),
                  label: Text(t.bilimusic.collect),
                  onPressed: () => unawaited(biliFavoriteVideo(context, ref, video)),
                ),
                DsMenuItem(
                  leading: const DsIcon(DsIcons.listPlus),
                  label: Text(t.bilimusic.addToPlaylist),
                  onPressed: () => unawaited(biliAddVideoToPlaylist(context, ref, video)),
                ),
                DsMenuItem(
                  leading: DsIcon(DsIcons.download, color: isOffline ? colors.success.fill : null),
                  label: Text(t.bilimusic.download),
                  onPressed: () => unawaited(biliDownloadVideo(context, ref, video)),
                ),
              ],
              builder: (context, menu, _) => DsTooltip(
                message: t.common.more,
                excludeFromSemantics: true,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.common.more,
                  onPressed: menu.toggle,
                  icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
                ),
              ),
            ),
          ]
        : [
            DsTooltip(
              message: t.bilimusic.playNext,
              excludeFromSemantics: true,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.bilimusic.playNext,
                icon: const DsIcon(DsIcons.listStart, size: 15),
                onPressed: () => unawaited(biliPlayNextVideo(context, ref, video)),
              ),
            ),
            DsTooltip(
              message: t.bilimusic.collect,
              excludeFromSemantics: true,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.bilimusic.collect,
                icon: DsIcon(DsIcons.heart, size: 15, color: isFav ? colors.danger.fill : null),
                onPressed: () => unawaited(biliFavoriteVideo(context, ref, video)),
              ),
            ),
            DsTooltip(
              message: t.bilimusic.addToPlaylist,
              excludeFromSemantics: true,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.bilimusic.addToPlaylist,
                icon: const DsIcon(DsIcons.listPlus, size: 15),
                onPressed: () => unawaited(biliAddVideoToPlaylist(context, ref, video)),
              ),
            ),
            DsTooltip(
              message: t.bilimusic.download,
              excludeFromSemantics: true,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.bilimusic.download,
                icon: DsIcon(DsIcons.download, size: 15, color: isOffline ? colors.success.fill : null),
                onPressed: () => unawaited(biliDownloadVideo(context, ref, video)),
              ),
            ),
          ],
  );
}

/// Whether a video's download is complete, read off the download queue.
bool biliVideoOffline(Iterable<BiliDownloadTask> downloads, VodVideo video) {
  final bvid = video.bvid ?? video.id;
  return downloads.any((task) => task.phase == BiliDownloadPhase.done && task.song.bvid == bvid);
}
