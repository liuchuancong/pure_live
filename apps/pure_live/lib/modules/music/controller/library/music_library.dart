import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:media_core_audio/media_core_audio.dart' as audio;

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
/// and reopen its player without the search that found it.
Map<String, Object?> musicTrackToJson(audio.MusicTrack track) => {
  'id': track.id,
  'sourceId': track.sourceId,
  'title': track.title,
  'artist': track.artist,
  if (track.album.isNotEmpty) 'album': track.album,
  if (track.coverUri != null) 'cover': track.coverUri.toString(),
  if (track.duration != null) 'durationMs': track.duration!.inMilliseconds,
};

/// Reads a stored song; null when the entry is damaged.
audio.MusicTrack? musicTrackFromJson(Object? json) {
  if (json is! Map) return null;
  final id = json['id'];
  final title = json['title'];
  if (id is! String || id.isEmpty || title is! String) return null;
  final cover = json['cover'];
  final durationMs = (json['durationMs'] as num?)?.toInt();
  return audio.MusicTrack(
    id: id,
    sourceId: json['sourceId'] is String ? json['sourceId'] as String : '',
    title: title,
    artist: json['artist'] is String ? json['artist'] as String : '',
    album: json['album'] is String ? json['album'] as String : '',
    coverUri: cover is String ? Uri.tryParse(cover) : null,
    duration: durationMs == null ? null : Duration(milliseconds: durationMs),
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
final class MusicLibraryMutationSink extends Notifier<int> {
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

/// The committed-mutation sink shared by the local music libraries.
final musicLibraryMutationSinkProvider = NotifierProvider<MusicLibraryMutationSink, int>(MusicLibraryMutationSink.new);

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
final class MusicFavouritesController extends Notifier<List<audio.MusicTrack>> {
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

/// The module's collected songs.
final musicFavouritesProvider = NotifierProvider<MusicFavouritesController, List<audio.MusicTrack>>(
  MusicFavouritesController.new,
);

/// The songs the viewer played, newest first — the reference's 试听.
final class MusicRecentController extends Notifier<List<audio.MusicTrack>> {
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

/// The module's recently played songs.
final musicRecentProvider = NotifierProvider<MusicRecentController, List<audio.MusicTrack>>(MusicRecentController.new);
