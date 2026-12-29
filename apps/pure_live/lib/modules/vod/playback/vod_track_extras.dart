import 'dart:convert' show jsonDecode;

import 'package:flame_barrage/flame_barrage.dart' show BarrageItem;
import 'package:live_net/live_net.dart' show LiveRequest;
import 'package:live_vod/live_vod.dart';
import 'package:media_core_danmaku/media_core_danmaku.dart'
    show BarrageItemMapper, DanmakuMessage, DanmakuMessageType, DanmakuStyle;

import 'package:pure_live/shared/danmaku/danmaku_entry.dart';
import 'package:pure_live/shared/danmaku/formats/danmaku_bilibili_seg.dart';
import 'package:pure_live/shared/danmaku/formats/danmaku_bilibili_xml.dart';

/// How many protobuf danmaku windows are in flight together — bounded so a
/// long part never opens sixty sockets at once and never stalls sixty
/// windows behind one slow socket.
const int kVodDanmakuConcurrency = 4;

/// The most windows the station serves for one part (`seg.so` paginates in
/// six-minute slices; 60 covers six hours).
const int kVodDanmakuMaxSegments = 60;

/// Reads [cid]'s protobuf danmaku windows with bounded concurrency and a
/// per-window timeout. Windows that fail or time out are skipped while the
/// rest of the track is kept; when not one window yields a line, the single
/// XML track is tried before giving up (and an empty list is a valid empty
/// track).
Future<({List<DanmakuEntry> entries, List<BiliDanmakuEmoji> emoji})> loadBiliDanmakuEntries(
  BilibiliVodClient client, {
  required int cid,
  required int aid,
  String? bvid,
}) async {
  if (cid <= 0) {
    return (entries: const <DanmakuEntry>[], emoji: const <BiliDanmakuEmoji>[]);
  }
  final headers = <String, String>{
    'user-agent': client.userAgent,
    'referer': bvid == null || bvid.isEmpty ? 'https://www.bilibili.com/' : 'https://www.bilibili.com/video/$bvid/',
    if (client.cookie.isNotEmpty) 'cookie': client.cookie,
  };
  final segments = <int, List<int>>{};
  final clock = Stopwatch()..start();
  var consecutiveEmptyBatches = 0;
  for (var start = 1; start <= kVodDanmakuMaxSegments; start += kVodDanmakuConcurrency) {
    // Stay inside the page's overall bound with whatever windows already landed.
    if (clock.elapsedMilliseconds >= 13000) break;
    final indices = [for (var i = start; i < start + kVodDanmakuConcurrency && i <= kVodDanmakuMaxSegments; i++) i];
    final results = await Future.wait(
      indices.map((index) async {
        try {
          final response = await client.http
              .send(
                LiveRequest.custom(
                  method: 'GET',
                  url: Uri.https('api.bilibili.com', '/x/v2/dm/web/seg.so', {
                    'type': '1',
                    'oid': '$cid',
                    'pid': '$aid',
                    'segment_index': '$index',
                  }),
                  headers: headers,
                  timeout: const Duration(seconds: 4),
                ),
              )
              .timeout(const Duration(seconds: 4500));
          if (!response.isOk) return null;
          return MapEntry(index, response.bodyBytes);
        } on Object {
          return null;
        }
      }),
    );
    var okCount = 0;
    var nonEmptyCount = 0;
    for (final result in results) {
      if (result == null) continue;
      okCount++;
      if (result.value.isNotEmpty) {
        nonEmptyCount++;
        segments[result.key] = result.value;
      }
    }
    if (okCount == indices.length && nonEmptyCount == 0) {
      consecutiveEmptyBatches++;
    } else {
      consecutiveEmptyBatches = 0;
    }
    // Only confirmed-empty windows mark the track's tail; failed requests do
    // not discard the windows that did land.
    if (consecutiveEmptyBatches >= 2) break;
  }

  final keys = segments.keys.toList()..sort();
  final entries = <DanmakuEntry>[];
  final emoji = <String, BiliDanmakuEmoji>{};
  for (final key in keys) {
    try {
      final reply = BilibiliDanmakuSeg.decodeReply(segments[key]!);
      entries.addAll(reply.entries);
      for (final emote in reply.emoji) {
        emoji.putIfAbsent(emote.text, () => emote);
      }
    } on Object {
      // One malformed window must not drop the other windows' lines.
    }
  }
  if (entries.isEmpty) {
    try {
      final xml = await client.danmakuXml(cid).timeout(const Duration(seconds: 6));
      entries.addAll(BilibiliDanmakuXml.decode(xml));
    } on Object {
      return (entries: const <DanmakuEntry>[], emoji: const <BiliDanmakuEmoji>[]);
    }
  }
  entries.sort((a, b) {
    final byTime = a.time.compareTo(b.time);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  });
  return (entries: entries, emoji: emoji.values.toList());
}

/// Projects decoded danmaku entries onto the flying barrage's items, keeping
/// each line's placement (top / bottom / scroll) and font size.
List<BarrageItem> biliDanmakuBarrageItems(List<DanmakuEntry> entries) => [
  for (final entry in entries)
    BarrageItemMapper.toItem(
      DanmakuMessage(
        type: DanmakuMessageType.chat,
        userName: entry.user,
        text: entry.text,
        color: entry.color,
        messageId: entry.id,
        style: DanmakuStyle(
          fontSize: entry.fontSize.toDouble(),
          baseSpeed: 120,
          fontWeight: 400,
          placement: entry.placement,
        ),
      ),
      at: entry.time,
    ),
];

/// Reads the sibling seasons (`seasons`) and the episode `bvid` map from a
/// season's raw `pgc/view/web/season` answer. The typed season model drops
/// both siblings and per-episode bvids; the player needs the bvid to ask
/// `playerExtra` for subtitles and chapters.
Future<({List<VodSeason> seasons, Map<int, String> episodeBvids})> fetchBiliSeasonWatchMeta(
  BilibiliVodClient client,
  int seasonId,
) async {
  if (seasonId <= 0) return (seasons: const <VodSeason>[], episodeBvids: const <int, String>{});
  try {
    final response = await client.http
        .send(
          LiveRequest.custom(
            method: 'GET',
            url: Uri.https('api.bilibili.com', '/pgc/view/web/season', {'season_id': '$seasonId'}),
            headers: {
              'user-agent': client.userAgent,
              'referer': 'https://www.bilibili.com/bangumi/play/ss$seasonId/',
              if (client.cookie.isNotEmpty) 'cookie': client.cookie,
            },
            timeout: const Duration(seconds: 6),
          ),
        )
        .timeout(const Duration(seconds: 7));
    if (!response.isOk) return (seasons: const <VodSeason>[], episodeBvids: const <int, String>{});
    final decoded = jsonDecode(response.text);
    if (decoded is! Map) return (seasons: const <VodSeason>[], episodeBvids: const <int, String>{});
    final body = decoded['result'] ?? decoded['data'];
    if (body is! Map) return (seasons: const <VodSeason>[], episodeBvids: const <int, String>{});
    final bvids = <int, String>{};
    void collect(Object? raw) {
      if (raw is! List) return;
      for (final item in raw) {
        if (item is! Map) continue;
        final id = _intOf(item['id'] ?? item['ep_id']);
        final bvid = '${item['bvid'] ?? ''}'.trim();
        if (id != null && id > 0 && bvid.isNotEmpty) bvids[id] = bvid;
      }
    }

    collect(body['episodes']);
    final sections = body['section'];
    if (sections is List) {
      for (final section in sections) {
        if (section is Map) collect(section['episodes']);
      }
    }
    return (seasons: parseBiliSeasonSiblings(body['seasons']), episodeBvids: bvids);
  } on Object {
    return (seasons: const <VodSeason>[], episodeBvids: const <int, String>{});
  }
}

/// Reads the sibling seasons a season's raw `pgc/view/web/season` answer
/// carries under `seasons`. Best effort: a failure answers an empty list.
Future<List<VodSeason>> fetchBiliSeasonSiblings(BilibiliVodClient client, int seasonId) async =>
    (await fetchBiliSeasonWatchMeta(client, seasonId)).seasons;

/// Maps the raw `seasons` array onto [VodSeason] rows.
List<VodSeason> parseBiliSeasonSiblings(Object? raw) {
  if (raw is! List) return const [];
  final out = <VodSeason>[];
  for (final row in raw) {
    if (row is! Map) continue;
    final id = _intOf(row['season_id']) ?? 0;
    final title = '${row['title'] ?? ''}'.trim();
    if (id <= 0 || title.isEmpty) continue;
    final newEp = row['new_ep'];
    final epId = newEp is Map ? _intOf(newEp['id']) : null;
    out.add(
      VodSeason(
        seasonId: id,
        title: title,
        subtitle: '${row['sub_title'] ?? row['subtitle'] ?? (newEp is Map ? newEp['index_show'] ?? '' : '')}'.trim(),
        coverUrl: '${row['cover'] ?? ''}',
        episodeId: epId,
      ),
    );
  }
  return out;
}

int? _intOf(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}
