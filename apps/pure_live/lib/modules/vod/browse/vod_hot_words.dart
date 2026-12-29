import 'package:live_vod/live_vod.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show kVodFetchTimeout, vodClientProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'vod_hot_words.g.dart';

/// The station's trending searches — the billboard its own search page
/// opens with (`search/square`), kept for the session: a billboard is the
/// same for every viewer for a while, and the idle search face reads it
/// on every visit. A station that would not answer is an empty board — the
/// face then keeps its history alone.
@Riverpod(keepAlive: true)
Future<List<VodHotWord>> vodHotWords(Ref ref) async {
  try {
    return await ref.read(vodClientProvider).hotWords(limit: 20).timeout(kVodFetchTimeout);
  } on Object {
    return const [];
  }
}

/// The word the station's own search box holds as its hint — the page's
/// placeholder while the field is empty. Silence on any refusal keeps the
/// app's own hint.
@Riverpod(keepAlive: true)
Future<String?> vodDefaultSearchWord(Ref ref) async {
  try {
    return await ref.read(vodClientProvider).defaultSearchWord().timeout(kVodFetchTimeout);
  } on Object {
    return null;
  }
}
