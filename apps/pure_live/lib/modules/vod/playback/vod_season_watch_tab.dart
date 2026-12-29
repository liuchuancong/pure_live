/// The season watch page's rail floors, and the session's memory of the one
/// the viewer last stood on.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'vod_season_watch_tab.g.dart';

/// The wide window's rail panel's floors: the episodes, the comments, the
/// extras shelf and the credits. The season's own identity is no floor — it
/// is the rail head (the poster, the name, the score and the season's verbs),
/// the way the archive's block is the video watch page's rail head. The tab
/// bar names the floors, one standing in front at a time.
enum SeasonWatchTab { episodes, comments, extras, credits }

/// The rail floor the viewer last stood on in one season, kept for the
/// session alone: the page rebuilds on every episode switch, and a rail that
/// was on the comments should not jump back to the episodes for it. Another
/// season starts over. Nothing here outlives the app — it is never written
/// to disk.
@Riverpod(keepAlive: true)
final class SeasonWatchTabMemory extends _$SeasonWatchTabMemory {
  @override
  ({int seasonId, SeasonWatchTab tab})? build() => null;

  /// Remembers the floor the viewer chose in the season [seasonId].
  void remember(int seasonId, SeasonWatchTab tab) {
    final next = (seasonId: seasonId, tab: tab);
    if (state == next) return;
    state = next;
  }
}
