import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart' show MusicPlaylistInfo;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_songlist_handoff.g.dart';

/// An online playlist handed to the module's songlists view from outside a
/// route — a `lxmusic://songlist/open` link's destination.
///
/// The songlists surface is an in-view state of the module page, not a
/// route a link can land on, so the hand walks the same road the toolbar's
/// search word walks: the page takes the playlist once on arrival — the
/// view opens the plaza on it — and clears the hand, so a back-and-forth
/// never replays it.
@Riverpod(keepAlive: true, name: 'musicSonglistHandoffProvider')
final class MusicSonglistHandoffController extends _$MusicSonglistHandoffController {
  @override
  MusicPlaylistInfo? build() => null;

  /// Hands [info] to the music page (taken once on arrival).
  // ignore: use_setters_to_change_properties
  void hand(MusicPlaylistInfo info) => state = info;

  /// Takes the playlist (null when none was handed).
  MusicPlaylistInfo? take() {
    final info = state;
    state = null;
    return info;
  }
}
