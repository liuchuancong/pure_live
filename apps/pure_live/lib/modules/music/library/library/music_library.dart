import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_library.g.dart';

/// The preference the module's collected songs are kept under.
const String kMusicFavouritesKey = 'music.favourites';

/// The preference the module's recently played songs are kept under.
const String kMusicRecentKey = 'music.recent';

/// How many songs the recent list keeps — lx-music's 试听 is a way back to
/// what was just on, not an archive.
const int kMusicRecentLimit = 100;

/// The identity saved rules, positions and lyric overrides use:
/// `sourceId:id`.
String musicTrackKey(audio.MusicTrack track) => '${track.sourceId}:${track.id}';

/// One song as the module stores it: enough to draw its row, resolve it again
/// and reopen its player without the search that found it. The album id and
/// the platform metadata ride along so a restored queue keeps the same doors
/// a live row has — the album line opens the album page, and a 换源 or
/// artist lookup reads the ids the search would have left.
Map<String, Object?> musicTrackToJson(audio.MusicTrack track) => {
  'id': track.id,
  'sourceId': track.sourceId,
  'title': track.title,
  'artist': track.artist,
  if (track.album.isNotEmpty) 'album': track.album,
  if (track.albumId?.isNotEmpty ?? false) 'albumId': track.albumId,
  if (track.coverUri != null) 'cover': track.coverUri.toString(),
  if (track.duration != null) 'durationMs': track.duration!.inMilliseconds,
  if (track.metadata.isNotEmpty) 'metadata': track.metadata,
};

/// Reads a stored song; null when the entry is damaged. Snapshots written
/// before album ids and metadata were kept read as they always did — the
/// new keys are simply absent.
audio.MusicTrack? musicTrackFromJson(Object? json) {
  if (json is! Map) return null;
  final id = json['id'];
  final title = json['title'];
  if (id is! String || id.isEmpty || title is! String) return null;
  final cover = json['cover'];
  final durationMs = (json['durationMs'] as num?)?.toInt();
  final albumId = json['albumId'];
  final metadata = <String, Object?>{
    if (json['metadata'] is Map)
      for (final MapEntry(:key, :value) in (json['metadata'] as Map).entries)
        if (key is String) key: value,
  };
  return audio.MusicTrack(
    id: id,
    sourceId: json['sourceId'] is String ? json['sourceId'] as String : '',
    title: title,
    artist: json['artist'] is String ? json['artist'] as String : '',
    album: json['album'] is String ? json['album'] as String : '',
    albumId: albumId is String && albumId.isNotEmpty ? albumId : null,
    coverUri: cover is String ? Uri.tryParse(cover) : null,
    duration: durationMs == null ? null : Duration(milliseconds: durationMs),
    metadata: metadata,
  );
}

/// The library area a successful persistent edit changed.
enum MusicLibraryMutationKind { lists, dislikes }

/// Receives a committed library mutation. The sync controller registers the
/// current listener; library controllers never depend on the sync feature.
typedef MusicLibraryMutationListener = void Function(MusicLibraryMutationKind kind);

/// A tiny event sink between the local libraries and the sync controller.
///
/// It deliberately owns no library data and has no dependency on sync, so a
/// library edit works unchanged when LX sync is disabled or not built.
@Riverpod(keepAlive: true)
final class MusicLibraryMutationSink extends _$MusicLibraryMutationSink {
  MusicLibraryMutationListener? _listener;

  @override
  int build() {
    ref.onDispose(() => _listener = null);
    return 0;
  }

  /// Replaces the current listener, if any.
  // ignore: use_setters_to_change_properties
  void register(MusicLibraryMutationListener listener) {
    _listener = listener;
  }

  /// Unregisters [listener] only when it is still the current listener.
  void unregister(MusicLibraryMutationListener listener) {
    if (identical(_listener, listener)) _listener = null;
  }

  /// Notifies the current listener; with none registered this is a no-op.
  void notify([MusicLibraryMutationKind kind = MusicLibraryMutationKind.lists]) {
    _listener?.call(kind);
  }
}

List<audio.MusicTrack> _readTracks(String key) {
  try {
    final raw = StoragePrefs.getString(key);
    if (raw == null || raw.isEmpty) return const [];
    final json = jsonDecode(raw);
    if (json is! List) return const [];
    return [for (final entry in json) ?musicTrackFromJson(entry)];
  } on Object {
    return const [];
  }
}

Future<bool> _writeTracks(String key, List<audio.MusicTrack> tracks) async {
  try {
    return await StoragePrefs.setString(key, jsonEncode([for (final track in tracks) musicTrackToJson(track)]));
  } on Object {
    return false;
  }
}

Future<T> serializeMusicLibraryWrite<T>(Future<T> Function() action) {
  final result = _musicLibraryWriteTail.then((_) => action());
  _musicLibraryWriteTail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
  return result;
}

Future<void> _musicLibraryWriteTail = Future<void>.value();

/// The songs the viewer collected, newest first — the reference's 收藏.
@Riverpod(keepAlive: true, name: 'musicFavouritesProvider')
final class MusicFavouritesController extends _$MusicFavouritesController {
  @override
  List<audio.MusicTrack> build() => _readTracks(kMusicFavouritesKey);

  /// Whether [track] is collected.
  bool contains(audio.MusicTrack track) => state.contains(track);

  /// Collects [track], or takes it out again; returns whether it is now in,
  /// or null when the write was refused — an honest “nothing changed”.
  Future<bool?> toggle(audio.MusicTrack track) => serializeMusicLibraryWrite(() async {
    final added = !state.contains(track);
    final next = added
        ? [track, ...state]
        : [
            for (final entry in state)
              if (entry != track) entry,
          ];
    if (!await _writeTracks(kMusicFavouritesKey, next)) return null;
    state = next;
    ref.read(musicLibraryMutationSinkProvider.notifier).notify();
    return added;
  });

  /// Replaces the whole collection — the sync bridge's overwrite path.
  Future<bool> replaceAll(List<audio.MusicTrack> tracks, {bool notify = true}) => serializeMusicLibraryWrite(() async {
    if (!await _writeTracks(kMusicFavouritesKey, tracks)) return false;
    state = tracks;
    if (notify) ref.read(musicLibraryMutationSinkProvider.notifier).notify();
    return true;
  });

  /// Takes [tracks] in, one write for the tick — the batch collect the
  /// selection verbs offer from the lists that are not this shelf. Returns
  /// how many were actually new; a refused write reads as none of them.
  Future<int> addMany(Iterable<audio.MusicTrack> tracks) => serializeMusicLibraryWrite(() async {
    final fresh = tracks.toSet()..removeAll(state.toSet());
    if (fresh.isEmpty) return 0;
    // The picks join at the head in their own order, the way a single
    // toggle puts its one song there.
    final next = [...fresh, ...state];
    if (!await _writeTracks(kMusicFavouritesKey, next)) return 0;
    state = next;
    ref.read(musicLibraryMutationSinkProvider.notifier).notify();
    return fresh.length;
  });

  void replaceIfUnchanged(List<audio.MusicTrack> tracks, {required List<audio.MusicTrack> previous}) {
    if (identical(state, previous)) state = tracks;
  }

  /// Drops [track] from the collection.
  Future<bool> remove(audio.MusicTrack track) => serializeMusicLibraryWrite(() async {
    final next = [
      for (final entry in state)
        if (entry != track) entry,
    ];
    if (next.length == state.length || !await _writeTracks(kMusicFavouritesKey, next)) return false;
    state = next;
    ref.read(musicLibraryMutationSinkProvider.notifier).notify();
    return true;
  });

  /// Drops the selected tracks, one write for the tick — the batch manage's
  /// own verb.
  Future<bool> removeMany(Iterable<audio.MusicTrack> tracks) => serializeMusicLibraryWrite(() async {
    final dropped = tracks.toSet();
    if (dropped.isEmpty) return false;
    final next = [
      for (final entry in state)
        if (!dropped.contains(entry)) entry,
    ];
    if (next.length == state.length || !await _writeTracks(kMusicFavouritesKey, next)) return false;
    state = next;
    ref.read(musicLibraryMutationSinkProvider.notifier).notify();
    return true;
  });

  /// Empties the whole collection — the shelf's 清空, behind its own confirm.
  Future<bool> clear() => serializeMusicLibraryWrite(() async {
    if (state.isEmpty || !await _writeTracks(kMusicFavouritesKey, const [])) return false;
    state = const [];
    ref.read(musicLibraryMutationSinkProvider.notifier).notify();
    return true;
  });
}

/// The songs the viewer played, newest first — the reference's 试听.
@Riverpod(keepAlive: true, name: 'musicRecentProvider')
final class MusicRecentController extends _$MusicRecentController {
  @override
  List<audio.MusicTrack> build() => _readTracks(kMusicRecentKey);

  /// Moves [track] to the front of the recent list.
  Future<bool> record(audio.MusicTrack track) => serializeMusicLibraryWrite(() async {
    if (state.isNotEmpty && state.first == track) return false;
    final next = [
      track,
      for (final entry in state)
        if (entry != track) entry,
    ].take(kMusicRecentLimit).toList();
    if (!await _writeTracks(kMusicRecentKey, next)) return false;
    state = next;
    ref.read(musicLibraryMutationSinkProvider.notifier).notify();
    return true;
  });

  /// Drops one song from the recent list.
  Future<bool> remove(audio.MusicTrack track) => serializeMusicLibraryWrite(() async {
    final next = [
      for (final entry in state)
        if (entry != track) entry,
    ];
    if (next.length == state.length || !await _writeTracks(kMusicRecentKey, next)) return false;
    state = next;
    ref.read(musicLibraryMutationSinkProvider.notifier).notify();
    return true;
  });

  /// Drops several songs from the recent list, one write for the tick — the
  /// batch remove the selection verbs share with the favourites list.
  Future<bool> removeMany(Iterable<audio.MusicTrack> tracks) => serializeMusicLibraryWrite(() async {
    final dropped = tracks.toSet();
    if (dropped.isEmpty) return false;
    final next = [
      for (final entry in state)
        if (!dropped.contains(entry)) entry,
    ];
    if (next.length == state.length || !await _writeTracks(kMusicRecentKey, next)) return false;
    state = next;
    ref.read(musicLibraryMutationSinkProvider.notifier).notify();
    return true;
  });

  /// Replaces the whole list — the sync bridge's overwrite path.
  Future<bool> replaceAll(List<audio.MusicTrack> tracks, {bool notify = true}) => serializeMusicLibraryWrite(() async {
    final next = tracks.take(kMusicRecentLimit).toList();
    if (!await _writeTracks(kMusicRecentKey, next)) return false;
    state = next;
    if (notify) ref.read(musicLibraryMutationSinkProvider.notifier).notify();
    return true;
  });

  void replaceIfUnchanged(List<audio.MusicTrack> tracks, {required List<audio.MusicTrack> previous}) {
    if (identical(state, previous)) state = tracks;
  }

  /// Drops every song.
  Future<bool> clear() => serializeMusicLibraryWrite(() async {
    if (state.isEmpty || !await _writeTracks(kMusicRecentKey, const [])) return false;
    state = const [];
    ref.read(musicLibraryMutationSinkProvider.notifier).notify();
    return true;
  });
}
