import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bilimusic_library.g.dart';

/// How many recent plays the library keeps; older ones fall off the tail.
const int kBiliRecordCap = 100;

/// Owns the BiliMusic library: 我喜欢的, the viewer's own playlists and the
/// recent plays. Every mutation writes the whole document back under one
/// stored key, so a restart reads exactly what the last action left.
@Riverpod(keepAlive: true, name: 'biliMusicLibraryProvider')
final class BiliMusicLibraryController extends _$BiliMusicLibraryController {
  static const String _storeKey = 'bilimusic.library.v1';

  StreamSubscription<Set<String>>? _subscription;
  Timer? _reload;

  /// The store text the current state was read from. The watch's reload
  /// answers only when the text differs, so this controller's own writes —
  /// which land the exact JSON it encoded — never churn the state (the iptv
  /// browse switches' rule).
  String? _rawSeen;

  @override
  BiliMusicLibrary build() {
    // The watch re-hydrates the library when a restored backup or another
    // window writes the store underneath this snapshot — without it the next
    // toggle would stamp the stale document back over the restore (the vod
    // shelf's rule). A store that never came up (the boot's best-effort
    // contract) costs the mirror, not the provider build this page's faces
    // hang from (the eq controller's same gate).
    try {
      _subscription = StoragePrefs.watch().listen(
        (keys) {
          if (!keys.contains(_storeKey)) return;
          _reload?.cancel();
          _reload = Timer(const Duration(milliseconds: 800), () {
            if (!ref.mounted) return;
            String? raw;
            try {
              raw = StoragePrefs.getString(_storeKey);
            } on Object {
              // A store that closed mid-session keeps the shelf on screen;
              // nothing was re-read, so there is nothing to re-decode.
              return;
            }
            if (raw == _rawSeen) return;
            _rawSeen = raw;
            state = _stored();
          });
        },
        onError: (Object _) {
          // A watch stream that dies leaves the library on its last read; the
          // next toggle writes through either way.
        },
      );
    } on Object {
      // No store, no mirror: the snapshot below reads as the default.
    }
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
    });
    String? raw;
    try {
      raw = StoragePrefs.getString(_storeKey);
    } on Object {
      // The boot read rides the same closed-store fallback `_stored` keeps.
    }
    _rawSeen = raw;
    return _stored();
  }

  BiliMusicLibrary _stored() {
    try {
      final raw = StoragePrefs.getString(_storeKey);
      if (raw == null || raw.isEmpty) return const BiliMusicLibrary();
      return BiliMusicLibrary.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on Object {
      // A document the reader cannot parse is the same as none: the viewer
      // starts from an empty library rather than a crash.
      return const BiliMusicLibrary();
    }
  }

  void _commit(BiliMusicLibrary library) {
    // Write-side normalization keeps one row per normalized part on disk too:
    // legacy `cid:0` rows upgrade in place rather than stacking beside the
    // resolved song, without ever dropping a playlist or favourite.
    final normalized = library.copyWith(
      favorite: library.favorite.copyWith(songs: dedupeBiliSongs(library.favorite.songs)),
      playlists: [
        for (final playlist in library.playlists)
          playlist.copyWith(songs: dedupeBiliSongs(playlist.songs)),
      ],
      records: dedupeBiliRecords(library.records).take(kBiliRecordCap).toList(growable: false),
    );
    state = normalized;
    unawaited(_write(normalized));
  }

  /// The write itself waits on the store, so a failure at the bridge lands
  /// in the catch instead of escaping as an uncaught zone error — every
  /// sibling persist in this module keeps the same shape.
  Future<void> _write(BiliMusicLibrary library) async {
    final json = jsonEncode(library.toJson());
    try {
      await StoragePrefs.setString(_storeKey, json);
      _rawSeen = json;
    } on Object catch (error) {
      // A closed store loses the write, not the session's state — but the
      // shelf is the viewer's playlists and plays, so the loss at least
      // speaks (the download queue's persist keeps the same line).
      appLog.forCategory('bilimusic.library').warning('the library failed to persist', fields: {'error': '$error'});
    }
  }

  /// Whether [song] sits in 我喜欢的 — the heart's own state.
  bool isFavorite(BiliSong song) => state.isFavorite(song);

  /// Adds [song] to 我喜欢的, or takes it back out. Answers the new state.
  /// Matches by normalized part identity so a `cid:0` placeholder and its
  /// resolved song toggle one heart instead of two.
  bool toggleFavorite(BiliSong song) {
    final favorite = state.favorite;
    final without = favorite.songs.where((entry) => !biliSongMatches(entry, song)).toList();
    final added = without.length == favorite.songs.length;
    if (added) without.insert(0, song);
    _commit(state.copyWith(favorite: favorite.copyWith(songs: without)));
    return added;
  }

  /// Kept for callers that used the video face's verb: shares [toggleFavorite]
  /// so the heart's judgment and the toggle are one function everywhere.
  bool toggleVideoFavorite(BiliSong song) => toggleFavorite(song);

  /// Adds [song] to the playlist [id], skipping a song already there.
  /// Answers whether anything was added.
  bool addSong(String id, BiliSong song) => addSongs(id, [song]) > 0;

  /// Adds every song in [songs] not already in [id] in one write, upgrading
  /// existing `cid:0` placeholders to resolved metadata in place. Answers how
  /// many new songs joined.
  int addSongs(String id, List<BiliSong> songs) {
    final playlist = state.playlistOf(id);
    if (playlist == null || songs.isEmpty) return 0;
    final next = [...playlist.songs];
    var added = 0;
    var changed = false;
    for (final song in dedupeBiliSongs(songs)) {
      final at = next.indexWhere((entry) => biliSongMatches(entry, song));
      if (at < 0) {
        next.add(song);
        added++;
        changed = true;
      } else {
        final merged = mergeBiliSong(next[at], song);
        if (merged.key != next[at].key || merged.aid != next[at].aid) {
          next[at] = merged;
          changed = true;
        }
      }
    }
    if (!changed) return 0;
    _commit(_replace(playlist.copyWith(songs: next)));
    return added;
  }

  /// Takes the song at [index] out of the playlist [id].
  void removeSong(String id, int index) {
    final playlist = state.playlistOf(id);
    if (playlist == null || index < 0 || index >= playlist.songs.length) return;
    final songs = [...playlist.songs]..removeAt(index);
    _commit(_replace(playlist.copyWith(songs: songs)));
  }

  /// Takes the first entry matching [song] out of playlist [id].
  void removeMatchingSong(String id, BiliSong song) {
    final playlist = state.playlistOf(id);
    if (playlist == null) return;
    final index = playlist.indexOf(song);
    if (index >= 0) removeSong(id, index);
  }

  /// Batch removal in one write — used by multi-select bars so removing fifty
  /// songs persists once rather than fifty times. Answers how many left.
  int removeSongs(String id, Iterable<BiliSong> targets) {
    final playlist = state.playlistOf(id);
    if (playlist == null || targets.isEmpty) return 0;
    final list = targets.toList(growable: false);
    final next = [
      for (final entry in playlist.songs)
        if (!list.any((target) => biliSongMatches(target, entry))) entry,
    ];
    final removed = playlist.songs.length - next.length;
    if (removed <= 0) return 0;
    _commit(_replace(playlist.copyWith(songs: next)));
    return removed;
  }

  /// Moves the song at [from] to [to] in playlist [id] (drag-to-order).
  void moveSong(String id, int from, int to) => _move(id, from, to);

  /// Moves the song at [index] one slot toward the list's head.
  void moveSongUp(String id, int index) => _move(id, index, index - 1);

  /// Moves the song at [index] one slot toward the list's tail.
  void moveSongDown(String id, int index) => _move(id, index, index + 1);

  void _move(String id, int from, int to) {
    final playlist = state.playlistOf(id);
    if (playlist == null || from < 0 || to < 0 || from >= playlist.songs.length || to >= playlist.songs.length) {
      return;
    }
    final songs = [...playlist.songs];
    final song = songs.removeAt(from);
    songs.insert(to, song);
    _commit(_replace(playlist.copyWith(songs: songs)));
  }

  /// Creates a playlist; an empty or duplicated name is the caller's to
  /// refuse. Answers the new playlist's id, or null when none was made.
  String? createPlaylist(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return null;
    if (state.playlists.any((playlist) => playlist.name == clean)) return null;
    final id = 'p${DateTime.now().microsecondsSinceEpoch}';
    _commit(
      state.copyWith(
        playlists: [
          ...state.playlists,
          BiliPlaylist(id: id, name: clean, songs: const []),
        ],
      ),
    );
    return id;
  }

  /// Renames the playlist [id]; a duplicated or empty name keeps the old one.
  /// Answers whether the rename landed, so the caller can name a refusal
  /// instead of closing the dialog on a silent no-op (createPlaylist's
  /// same-named refuse speaks through its null).
  bool renamePlaylist(String id, String name) {
    final clean = name.trim();
    if (clean.isEmpty) return false;
    if (state.playlists.any((playlist) => playlist.id != id && playlist.name == clean)) return false;
    final playlist = state.playlistOf(id);
    if (playlist == null) return false;
    _commit(_replace(playlist.copyWith(name: clean)));
    return true;
  }

  /// Deletes the playlist [id]; 我喜欢的 is built in and refuses.
  void deletePlaylist(String id) {
    if (id == BiliMusicLibrary.kFavoritePlaylistId) return;
    _commit(state.copyWith(playlists: state.playlists.where((playlist) => playlist.id != id).toList()));
  }

  /// Writes one play record: the song, where it stopped, and now. A song
  /// already in the list moves to its head; the tail past the cap falls off.
  void recordPlay(BiliSong song, {required int positionMs}) {
    BiliSong? existing;
    for (final record in state.records) {
      if (biliSongMatches(record.song, song)) {
        existing = record.song;
        break;
      }
    }
    final merged = existing == null ? song : mergeBiliSong(existing, song);
    final rest = state.records.where((record) => !biliSongMatches(record.song, song)).toList()
      ..insert(0, BiliRecord(song: merged, positionMs: positionMs, atMs: DateTime.now().millisecondsSinceEpoch));
    _commit(state.copyWith(records: rest));
  }

  /// Forgets every recent play.
  void clearRecords() => _commit(state.copyWith(records: const []));

  BiliMusicLibrary _replace(BiliPlaylist playlist) {
    if (playlist.id == BiliMusicLibrary.kFavoritePlaylistId) {
      return state.copyWith(favorite: playlist);
    }
    return state.copyWith(
      playlists: [
        for (final entry in state.playlists)
          if (entry.id == playlist.id) playlist else entry,
      ],
    );
  }
}
