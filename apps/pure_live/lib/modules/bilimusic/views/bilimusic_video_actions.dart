import 'dart:async' show Future, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart' show VodVideo;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_detail_cache.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bili_row_menu.dart';
import 'package:pure_live/modules/bilimusic/views/bili_song_menu_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bili_video_card.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;

export 'package:pure_live/modules/bilimusic/views/bili_video_card.dart' show BiliMusicVideoCard;

/// The video verbs and the two video surfaces — the cover card and the song
/// row — that the BiliMusic browse views (discover, charts, radio) all
/// speak through.

/// The quick `BiliSong` a listing row of a video becomes when it rides a
/// queue; the real songs come from `detail(bvid)` on play / resolve.
BiliSong biliQuickSongOf(VodVideo video) => biliQuickSongFromVideo(video);

/// Plays [video] in place (never pushes the player route):
/// - tapping the video already sounding does nothing; tapping it while paused
///   resumes it;
/// - a multi-part video plays its own expanded parts with real `cid`s;
/// - a single-part video in a [contextList] plays with its neighbours as the
///   context queue (`cid:0` neighbours are resolved on open with real titles).
Future<void> biliPlayVideo(
  BuildContext context,
  WidgetRef ref,
  VodVideo video, {
  List<VodVideo>? contextList,
}) async {
  final bvid = video.bvid ?? video.id;
  await biliWithBusy(ref, 'play:$bvid', () async {
    final currentState = ref.read(biliMusicPlaybackProvider);
    final current = currentState.song;
    if (current != null && current.bvid == bvid && currentState.error == null) {
      final controller = ref.read(biliMusicPlaybackProvider.notifier);
      if (!currentState.playing && !currentState.loading) {
        await controller.toggle();
      }
      return;
    }
    final client = ref.read(vodClientProvider);
    final songs = await biliExpandVideoToSongs(client, video);
    if (!context.mounted || songs.isEmpty) return;
    final playback = ref.read(biliMusicPlaybackProvider.notifier);
    if (songs.length > 1 || contextList == null || contextList.length <= 1) {
      await playback.play(songs.first, queue: songs, index: 0, forceReload: true);
      return;
    }
    final queue = dedupeBiliSongs([
      for (final item in contextList)
        if ((item.bvid ?? item.id) == bvid) songs.first else biliQuickSongOf(item),
    ]);
    final idx = queue.indexWhere((s) => s.bvid == bvid);
    await playback.play(songs.first, queue: queue, index: idx < 0 ? 0 : idx, forceReload: true);
  }).catchError((Object error) {
    if (context.mounted) {
      showDsToast(context: context, title: vodFailureText(error), status: DsStatus.danger);
    }
  });
}

/// Plays every video in [videos] in one context queue (not just the first
/// video's parts!): expands the first video immediately so playback starts
/// fast, and queues the remaining videos in order for auto-next resolution.
Future<void> biliPlayAllVideos(BuildContext context, WidgetRef ref, List<VodVideo> videos) async {
  if (videos.isEmpty) return;
  final client = ref.read(vodClientProvider);
  await biliWithBusy(ref, 'playAll:${videos.first.bvid ?? videos.first.id}', () async {
    final firstSongs = await biliExpandVideoToSongs(client, videos.first);
    if (!context.mounted || firstSongs.isEmpty) return;
    final rest = [
      for (var i = 1; i < videos.length; i++) biliQuickSongOf(videos[i]),
    ];
    final queue = dedupeBiliSongs([...firstSongs, ...rest]);
    await ref.read(biliMusicPlaybackProvider.notifier).play(queue.first, queue: queue, index: 0, forceReload: true);
  }).catchError((Object error) {
    if (context.mounted) {
      showDsToast(context: context, title: vodFailureText(error), status: DsStatus.danger);
    }
  });
}

/// Puts [video]'s expanded parts right after the song on air. Refuses to
/// claim success when nothing new was inserted or `detail` failed.
Future<void> biliPlayNextVideo(BuildContext context, WidgetRef ref, VodVideo video) async {
  final client = ref.read(vodClientProvider);
  await biliWithBusy(ref, 'next:${video.bvid ?? video.id}', () async {
    final List<BiliSong> songs;
    try {
      songs = await biliExpandVideoToSongs(client, video, allowFallback: false);
    } on Object catch (error) {
      if (context.mounted) {
        showDsToast(context: context, title: vodFailureText(error), status: DsStatus.danger);
      }
      return;
    }
    if (!context.mounted || songs.isEmpty) return;
    final playback = ref.read(biliMusicPlaybackProvider);
    final freshCount = songs.where((s) => !playback.queue.any((e) => biliSongMatches(e, s))).length;
    if (freshCount == 0) {
      showDsToast(context: context, title: context.t.bilimusic.alreadyInList, status: DsStatus.neutral);
      return;
    }
    await ref.read(biliMusicPlaybackProvider.notifier).playNext(songs);
    if (context.mounted) showDsToast(context: context, title: context.t.bilimusic.queuedNext);
  });
}

/// Appends [video]'s expanded parts to the queue's tail with honest toasts.
Future<void> biliEnqueueVideo(BuildContext context, WidgetRef ref, VodVideo video) async {
  final client = ref.read(vodClientProvider);
  await biliWithBusy(ref, 'enq:${video.bvid ?? video.id}', () async {
    final List<BiliSong> songs;
    try {
      songs = await biliExpandVideoToSongs(client, video, allowFallback: false);
    } on Object catch (error) {
      if (context.mounted) {
        showDsToast(context: context, title: vodFailureText(error), status: DsStatus.danger);
      }
      return;
    }
    if (!context.mounted || songs.isEmpty) return;
    final added = await ref.read(biliMusicPlaybackProvider.notifier).enqueue(songs);
    if (!context.mounted) return;
    if (added > 0) {
      showDsToast(context: context, title: context.t.bilimusic.queuedTail, status: DsStatus.success);
    } else {
      showDsToast(context: context, title: context.t.bilimusic.alreadyInList, status: DsStatus.neutral);
    }
  });
}

/// Queues [video]'s resolved parts for download — detail expands with real
/// `cid`s before any task is created; a failed expand never toasts success.
Future<void> biliDownloadVideo(BuildContext context, WidgetRef ref, VodVideo video) async {
  // `biliDownloadSongsWithToast` resolves through detail (`enqueueResolved`)
  // before enqueuing — pass the whole video's part list via expansion when
  // already cached, or let it resolve the video's canonical part directly.
  final client = ref.read(vodClientProvider);
  final bvid = video.bvid ?? video.id;
  await biliWithBusy(ref, 'dldone:$bvid', () async {
    final List<BiliSong> songs;
    try {
      songs = await biliExpandVideoToSongs(client, video, allowFallback: false);
    } on Object catch (error) {
      if (context.mounted) {
        showDsToast(
          context: context,
          title: context.t.bilimusic.downloadFailedDetail,
          description: vodFailureText(error),
          status: DsStatus.danger,
        );
      }
      return;
    }
    if (!context.mounted) return;
    await biliDownloadSongsWithToast(context, ref, songs);
  });
}

/// Adds [video]'s resolved parts to one of the viewer's local playlists.
/// Never opens the dialog with a `cid:0` fallback pretending expansion worked.
Future<void> biliAddVideoToPlaylist(BuildContext context, WidgetRef ref, VodVideo video) async {
  final client = ref.read(vodClientProvider);
  await biliWithBusy(ref, 'addpl:${video.bvid ?? video.id}', () async {
    final List<BiliSong> songs;
    try {
      songs = await biliExpandVideoToSongs(client, video, allowFallback: false);
    } on Object catch (error) {
      if (context.mounted) {
        showDsToast(context: context, title: vodFailureText(error), status: DsStatus.danger);
      }
      return;
    }
    if (!context.mounted || songs.isEmpty) return;
    await biliShowAddToPlaylistDialog(context, ref, songs);
  });
}

/// Local 「喜欢」toggle for a video row/card — writes local StoragePrefs
/// immediately, so it never depends on a network `detail` read to be honest,
/// and shares the exact `library.isFavorite` judgment every heart reads.
void biliFavoriteVideo(BuildContext context, WidgetRef ref, VodVideo video) {
  final song = biliQuickSongOf(video);
  final added = ref.read(biliMusicLibraryProvider.notifier).toggleFavorite(song);
  final t = context.t;
  showDsToast(
    context: context,
    title: added ? t.bilimusic.likeLocalAdded : t.bilimusic.likeLocalRemoved,
    status: added ? DsStatus.success : DsStatus.neutral,
  );
}

/// Standard local-like toggle for a [BiliSong] row: writes local library and
/// shows the clear local-favorites toast.
VoidCallback biliLocalFavoriteToggler(WidgetRef ref, BuildContext context, BiliSong song) {
  return () {
    final added = ref.read(biliMusicLibraryProvider.notifier).toggleFavorite(song);
    showDsToast(
      context: context,
      title: added ? context.t.bilimusic.likeLocalAdded : context.t.bilimusic.likeLocalRemoved,
      status: added ? DsStatus.success : DsStatus.neutral,
    );
  };
}

/// One video as a B站音乐 16:9 work card: card body opens 作品详情, play disc
/// plays audio in place, `⋮` carries the unified verb menu. [badge] replaces
/// the offline chip in the cover's corner (the charts page's medal numbers).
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
  return BiliMusicVideoCard(
    video: video,
    playing: playing,
    offline: offline,
    contextList: contextList,
    badge: badge,
  );
}

/// One video as a [BiliSongRow] using the module's single row width ruler and
/// single menu builder (no compact/wide hand-copied lists).
Widget biliVideoRow(
  BuildContext context,
  WidgetRef ref,
  Translations t,
  VodVideo video, {
  required int index,
  required String? playingBvid,
  required BiliMusicLibrary library,
  required bool offline,
  required List<VodVideo> contextList,
  bool rankAccent = false,
}) {
  final song = biliQuickSongOf(video);
  final isFav = library.isFavorite(song);
  final menuActions = buildBiliSongMenuActions(
    context,
    ref,
    song: song,
    favorite: isFav,
    offline: offline,
    includePlayNow: true,
    onPlayNow: () => unawaited(biliPlayVideo(context, ref, video, contextList: contextList)),
    includeFullVideo: true,
  );
  return BiliSongRow(
    key: ValueKey('bili-video-row-${song.bvid}-$index'),
    song: song,
    playing: playingBvid == song.bvid,
    offline: offline,
    leadingIndex: index,
    rankAccent: rankAccent,
    favorite: isFav,
    onToggleFavorite: () => biliFavoriteVideo(context, ref, video),
    menuActions: menuActions,
    onPlay: () => unawaited(biliPlayVideo(context, ref, video, contextList: contextList)),
  );
}

/// Whether a video's audio is downloaded — delegates to the module's single
/// normalized offline judgment (`biliSongOfflineFromTasks`).
bool biliVideoOffline(Iterable<BiliDownloadTask> downloads, VodVideo video) {
  return biliSongOfflineFromTasks(downloads, biliQuickSongOf(video));
}
