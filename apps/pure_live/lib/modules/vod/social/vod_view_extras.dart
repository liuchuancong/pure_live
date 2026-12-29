import 'package:live_vod/live_vod.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show kVodFetchTimeout, vodClientProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart' show vodAccountProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'vod_view_extras.g.dart';

/// The station's own summary of an archive — its AI 视频总结: a paragraph and
/// an outline whose points name a moment. The endpoint takes a signed-in
/// viewer only, and answers nothing for most archives (it is made for the
/// long, talked-through ones); every one of those answers is null here, so
/// the card simply does not stand. A refusal is silence too: the card is
/// the station's courtesy, never a floor's failure.
@riverpod
Future<VodSummary?> vodSummary(Ref ref, int aid, int cid, int upMid) async {
  final account = await ref.watch(vodAccountProvider.future);
  if (!account.isLogin || aid <= 0 || cid <= 0) return null;
  try {
    return await ref
        .read(vodClientProvider)
        .summary(aid: aid, cid: cid, upMid: upMid > 0 ? upMid : null)
        .timeout(kVodFetchTimeout);
  } on Object {
    return null;
  }
}

/// How many people the station says are watching the archive right now —
/// its own words (`10万+`), which is why the answer is a string. Silence on
/// any refusal: the figure is a courtesy line in the details.
@riverpod
Future<String?> vodOnlineCount(Ref ref, int aid, int cid, String bvid) async {
  if (aid <= 0 || cid <= 0) return null;
  try {
    return await ref.read(vodClientProvider).onlineTotal(aid: aid, cid: cid, bvid: bvid).timeout(kVodFetchTimeout);
  } on Object {
    return null;
  }
}

/// The id the station files a cinema episode's comments under. Its document
/// names no oid for a PGC episode: the episode's own id is asked first — the
/// web reader's own answer — and the archive's id stands where that one is
/// refused. Null where both are: the episode has no comments door, and the
/// season page shows no comments tab for it.
@riverpod
Future<int?> vodSeasonCommentOid(Ref ref, int episodeId, int aid) async {
  if (episodeId <= 0 && aid <= 0) return null;
  final client = ref.read(vodClientProvider);
  for (final oid in {episodeId, aid}) {
    if (oid <= 0) continue;
    try {
      await client.comments(oid).timeout(kVodFetchTimeout);
      return oid;
    } on Object {
      continue;
    }
  }
  return null;
}
