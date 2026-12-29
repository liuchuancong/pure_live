import 'dart:async' show Future, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pure_live/app/navigation/shell_navigation.dart' show pushFromOverlay;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_detail_cache.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bili_row_menu.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;

/// Opens the B站音乐 work detail page (`/bilimusic/video/:bvid`).
void biliOpenWorkDetail(BuildContext context, String bvid, {int? part, bool fromOverlay = false}) {
  final clean = bvid.trim();
  if (clean.isEmpty) return;
  final location = RouteNames.biliMusicVideoFor(clean, page: part);
  if (fromOverlay) {
    pushFromOverlay(context, location);
  } else {
    unawaited(context.push(location));
  }
}

/// Opens the uploader's B站空间 (`/vod/u/:mid`), resolving `upMid` from the
/// cached archive detail when the row's `BiliSong` did not carry it yet.
Future<void> biliOpenUploaderOfSong(
  BuildContext context,
  WidgetRef ref,
  BiliSong song, {
  bool fromOverlay = false,
}) async {
  var mid = song.upMid;
  if (mid <= 0 && song.bvid.trim().isNotEmpty) {
    try {
      final detail = await biliLoadDetailCached(ref.read(vodClientProvider), song.bvid.trim());
      mid = detail.uploaderMid ?? 0;
    } on Object catch (error) {
      if (!context.mounted) return;
      showDsToast(context: context, title: vodFailureText(error), status: DsStatus.danger);
      return;
    }
  }
  if (!context.mounted) return;
  if (mid <= 0) {
    showDsToast(context: context, title: context.t.bilimusic.loadFailed, status: DsStatus.warning);
    return;
  }
  final location = '/vod/u/$mid';
  if (fromOverlay) {
    pushFromOverlay(context, location);
  } else {
    unawaited(context.push(location));
  }
}

/// Plays [song] inside [queue] in place (no route push). Clicking the row
/// that is already sounding is a no-op; clicking it while paused resumes it —
/// never a surprise pause-and-push.
Future<void> biliPlaySongInContext(WidgetRef ref, BiliSong song, {List<BiliSong>? queue, int? index}) async {
  final controller = ref.read(biliMusicPlaybackProvider.notifier);
  final playback = ref.read(biliMusicPlaybackProvider);
  final current = playback.song;
  final isCurrent =
      current != null &&
      playback.error == null &&
      (biliSongMatches(current, song) || (song.cid <= 0 && current.bvid == song.bvid));
  if (isCurrent) {
    if (!playback.playing && !playback.loading) unawaited(controller.toggle());
    return;
  }
  await controller.play(song, queue: queue, index: index, forceReload: true);
}

/// The ONE standard `BiliSong` context menu builder used by every song list
/// (recent, playlist, remote folder, queue, player related, search, detail):
/// inline entries rendered on the row are removed by `BiliSongRow` through
/// matching `id`s, so the menu and inline tail never duplicate a verb.
List<BiliRowMenuAction> buildBiliSongMenuActions(
  BuildContext context,
  WidgetRef ref, {
  required BiliSong song,
  bool favorite = false,
  bool offline = false,
  VoidCallback? onPlayNow,
  bool includePlayNow = false,
  bool includePlayNext = true,
  bool includeEnqueue = true,
  bool includeFavorite = true,
  bool includeAddToPlaylist = true,
  bool includeDownload = true,
  bool includeWorkDetail = true,
  bool includeUploader = true,
  bool includeOpenStage = true,
  bool includeFullVideo = false,
  bool fromOverlay = false,
  List<BiliRowMenuAction> extraActions = const [],
}) {
  final t = context.t;
  final library = ref.read(biliMusicLibraryProvider.notifier);
  final playback = ref.read(biliMusicPlaybackProvider.notifier);
  final currentQueue = ref.read(biliMusicPlaybackProvider).queue;
  final alreadyQueued = currentQueue.any((entry) => biliSongMatches(entry, song));

  final actions = <BiliRowMenuAction>[
    if (includePlayNow && onPlayNow != null)
      BiliRowMenuAction(id: 'play', icon: DsIcons.play, label: t.player.play, onPressed: onPlayNow),
    if (includePlayNext)
      BiliRowMenuAction(
        id: 'playNext',
        icon: DsIcons.listStart,
        label: t.bilimusic.playNext,
        onPressed: () {
          if (alreadyQueued) return;
          unawaited(() async {
            await playback.playNext([song]);
            if (context.mounted) showDsToast(context: context, title: t.bilimusic.queuedNext);
          }());
        },
      ),
    if (includeEnqueue)
      BiliRowMenuAction(
        id: 'enqueue',
        icon: DsIcons.listEnd,
        label: t.bilimusic.enqueue,
        onPressed: () {
          unawaited(() async {
            final added = await playback.enqueue([song]);
            if (!context.mounted) return;
            if (added > 0) showDsToast(context: context, title: t.bilimusic.queuedTail);
          }());
        },
      ),
    ...extraActions,
    if (includeFavorite)
      BiliRowMenuAction(
        id: 'favorite',
        icon: DsIcons.heart,
        label: favorite ? t.bilimusic.unlikeLocal : t.bilimusic.likeLocal,
        checked: favorite,
        onPressed: () {
          final added = library.toggleFavorite(song);
          showDsToast(
            context: context,
            title: added ? t.bilimusic.likeLocalAdded : t.bilimusic.likeLocalRemoved,
            status: added ? DsStatus.success : DsStatus.neutral,
          );
        },
      ),
    if (includeAddToPlaylist)
      BiliRowMenuAction(
        id: 'addToPlaylist',
        icon: DsIcons.listPlus,
        label: t.bilimusic.addToPlaylist,
        onPressed: () => unawaited(biliShowAddToPlaylistDialog(context, ref, [song])),
      ),
    if (includeDownload)
      BiliRowMenuAction(
        id: 'download',
        icon: DsIcons.download,
        label: t.bilimusic.download,
        onPressed: () => unawaited(biliDownloadSongsWithToast(context, ref, [song])),
      ),
    if (includeWorkDetail && song.bvid.trim().isNotEmpty)
      BiliRowMenuAction(
        id: 'workDetail',
        icon: DsIcons.fileText,
        label: t.bilimusic.workDetail,
        onPressed: () => biliOpenWorkDetail(context, song.bvid, part: song.partIndex, fromOverlay: fromOverlay),
      ),
    if (includeUploader && song.bvid.trim().isNotEmpty)
      BiliRowMenuAction(
        id: 'uploader',
        icon: DsIcons.user,
        label: t.bilimusic.uploaderHome,
        onPressed: () => unawaited(biliOpenUploaderOfSong(context, ref, song, fromOverlay: fromOverlay)),
      ),
    if (includeFullVideo && song.bvid.trim().isNotEmpty)
      BiliRowMenuAction(
        id: 'fullVideo',
        icon: DsIcons.tv,
        label: t.bilimusic.openFullVideoPage,
        onPressed: () {
          final location = RouteNames.vodVideoFor(song.bvid, part: song.partIndex);
          if (fromOverlay) {
            pushFromOverlay(context, location);
          } else {
            unawaited(context.push(location));
          }
        },
      ),
    if (includeOpenStage)
      BiliRowMenuAction(
        id: 'openStage',
        icon: DsIcons.music,
        label: t.music.openPlayer,
        onPressed: () {
          if (fromOverlay) {
            pushFromOverlay(context, RouteNames.biliMusicPlayer);
          } else {
            unawaited(context.push(RouteNames.biliMusicPlayer));
          }
        },
      ),
  ];
  return dedupeBiliMenuActions(actions);
}
