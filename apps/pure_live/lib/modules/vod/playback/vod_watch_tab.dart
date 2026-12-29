/// The watch page's rail floors, and the session's memory of the one the
/// viewer last stood on.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'vod_watch_tab.g.dart';

/// The wide window's rail panel's floors: the comments, the parts, the track,
/// the related shelf and the downloads. The archive's own block is no floor —
/// it is the rail head, the live room's chat header carried over, and a press
/// on it opens the details panel the way a room's identity opens the room's.
/// The tab bar names the floors, one standing in front at a time.
enum VodWatchTab { danmaku, parts, related, comments, downloads }

/// The rail floor the viewer last stood on in one archive, kept for the
/// session alone: the page rebuilds on every part switch, and a rail that was
/// on the parts should not jump back to the first floor for it. Another
/// archive starts over. Nothing here outlives the app — it is never written
/// to disk.
@Riverpod(keepAlive: true)
final class VodWatchTabMemory extends _$VodWatchTabMemory {
  @override
  ({String bvid, VodWatchTab tab})? build() => null;

  /// Remembers the floor the viewer chose in the archive [bvid].
  void remember(String bvid, VodWatchTab tab) {
    final next = (bvid: bvid, tab: tab);
    if (state == next) return;
    state = next;
  }
}
