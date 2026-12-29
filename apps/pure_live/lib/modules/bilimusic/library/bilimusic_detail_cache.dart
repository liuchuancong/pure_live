import 'dart:collection' show LinkedHashMap;

import 'package:live_vod/live_vod.dart'
    show BilibiliVodClient, VodDetail, VodFailure, VodPart, VodPlayerExtra, VodVideo;
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClient, vodClientProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bilimusic_detail_cache.g.dart';

/// One session LRU of `client.detail` answers plus an in-flight dedupe,
/// so playback resolving a queue neighbour, a card expanding parts and the
/// work detail page opening the same archive share one network read.
const Duration _kDetailTimeout = Duration(seconds: 15);
const int _kDetailCacheCap = 64;

BilibiliVodClient? _cacheClient;
final LinkedHashMap<String, VodDetail> _detailCache = LinkedHashMap<String, VodDetail>();
final Map<String, Future<VodDetail>> _detailInFlight = <String, Future<VodDetail>>{};

void _syncClient(BilibiliVodClient client) {
  if (identical(_cacheClient, client)) return;
  _cacheClient = client;
  _detailCache.clear();
  _detailInFlight.clear();
}

void invalidateBiliDetailCache(String bvid) {
  _detailCache.remove(bvid);
  _detailInFlight.remove(bvid)?.ignore();
}

Future<VodDetail> _fetchDetail(BilibiliVodClient client, String bvid) async {
  try {
    final detail = await client.detail(bvid).timeout(_kDetailTimeout);
    _detailInFlight.remove(bvid)?.ignore();
    _detailCache[bvid] = detail;
    while (_detailCache.length > _kDetailCacheCap) {
      _detailCache.remove(_detailCache.keys.first);
    }
    return detail;
  } on Object {
    _detailInFlight.remove(bvid)?.ignore();
    rethrow;
  }
}

Future<VodDetail> biliLoadDetailCached(BilibiliVodClient client, String bvid, {bool refresh = false}) async {
  _syncClient(client);
  final clean = bvid.trim();
  if (clean.isEmpty) {
    throw const VodFailure('missing bvid');
  }
  if (refresh) _detailCache.remove(clean);
  final cached = _detailCache.remove(clean);
  if (cached != null) {
    _detailCache[clean] = cached;
    return cached;
  }
  final running = _detailInFlight[clean];
  if (running != null) return await running;
  final future = _fetchDetail(client, clean);
  _detailInFlight[clean] = future;
  return await future;
}

/// Builds one canonical BiliSong from a detail's part: real cid, pure part
/// title without duplicating the archive title, and aid / upMid filled.
BiliSong biliSongForPart(VodDetail detail, VodPart part, {String fallbackCover = ''}) {
  final partTitle = part.title.trim();
  return BiliSong(
    bvid: detail.bvid,
    cid: part.cid,
    partIndex: part.page,
    partCount: detail.parts.isEmpty ? 1 : detail.parts.length,
    title: partTitle.isNotEmpty ? partTitle : detail.title,
    archiveTitle: detail.title,
    up: (detail.uploader ?? '').trim(),
    cover: (detail.coverUrl ?? '').trim().isNotEmpty ? detail.coverUrl! : fallbackCover,
    durationMs: (part.duration ?? detail.duration)?.inMilliseconds ?? 0,
    aid: detail.aid,
    upMid: detail.uploaderMid ?? 0,
  );
}

/// All parts of a detail as canonical songs (single part when parts list is
/// empty, with cid 0 only if the archive named no part at all).
List<BiliSong> biliSongsFromDetail(VodDetail detail) {
  if (detail.parts.isEmpty) {
    return [
      BiliSong(
        bvid: detail.bvid,
        cid: 0,
        title: detail.title,
        up: detail.uploader ?? '',
        cover: detail.coverUrl ?? '',
        durationMs: detail.duration?.inMilliseconds ?? 0,
        aid: detail.aid,
        upMid: detail.uploaderMid ?? 0,
      ),
    ];
  }
  return [for (final part in detail.parts) biliSongForPart(detail, part)];
}

/// Picks the canonical song inside a detail for a song: matches cid when
/// known, else partIndex (falling back to the first part), filling aid,
/// upMid, partCount and covers.
BiliSong canonicalizeBiliSongWithDetail(BiliSong song, VodDetail detail) {
  if (detail.parts.isEmpty) {
    return song.copyWith(
      title: song.title.isEmpty ? detail.title : song.title,
      archiveTitle: detail.title,
      partCount: 1,
      up: song.up.isNotEmpty ? song.up : (detail.uploader ?? ''),
      cover: song.cover.isNotEmpty ? song.cover : (detail.coverUrl ?? ''),
      durationMs: song.durationMs > 0 ? song.durationMs : (detail.duration?.inMilliseconds ?? 0),
      aid: detail.aid > 0 ? detail.aid : song.aid,
      upMid: (detail.uploaderMid ?? 0) > 0 ? detail.uploaderMid! : song.upMid,
    );
  }
  VodPart? match;
  if (song.cid > 0) {
    for (final part in detail.parts) {
      if (part.cid == song.cid) {
        match = part;
        break;
      }
    }
  }
  if (match == null) {
    for (final part in detail.parts) {
      if (part.page == song.partIndex) {
        match = part;
        break;
      }
    }
  }
  match ??= detail.parts.first;
  final base = biliSongForPart(detail, match);
  return base.copyWith(
    up: base.up.isNotEmpty ? base.up : song.up,
    cover: base.cover.isNotEmpty ? base.cover : song.cover,
  );
}

/// Upgrades a listing row's quick song with whatever aid / bvid the listing
/// already carried, without claiming a cid.
BiliSong biliQuickSongFromVideo(VodVideo video) => BiliSong(
  bvid: video.bvid ?? video.id,
  cid: 0,
  title: video.title,
  up: video.uploader ?? '',
  cover: video.coverUrl ?? '',
  durationMs: video.duration?.inMilliseconds ?? 0,
  aid: video.aid ?? 0,
);

/// Session-cached detail provider for widget trees (aid, uploaderMid, parts,
/// tags and statistics).
@Riverpod(keepAlive: true, dependencies: [vodClient])
Future<VodDetail> biliMusicDetail(Ref ref, String bvid) => biliLoadDetailCached(ref.watch(vodClientProvider), bvid);

/// Player extras (subtitle tracks, chapters, need-login-subtitle flag) for one
/// (bvid, cid) pair. Used by the work detail page's chapters and summary.
@Riverpod(dependencies: [vodClient])
Future<VodPlayerExtra> biliMusicPlayerExtra(Ref ref, ({String bvid, int cid}) key) async {
  if (key.cid <= 0) {
    throw const VodFailure('the video names no cid');
  }
  return await ref.watch(vodClientProvider).playerExtra(bvid: key.bvid, cid: key.cid).timeout(_kDetailTimeout);
}
