import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:math' show Random;

import 'package:flutter/foundation.dart' show immutable;
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/modules/music/library/catalog/music_catalog.dart' show musicCatalogPool, musicTrackGenre;
import 'package:pure_live/modules/music/library/library/music_library.dart'
    show musicFavouritesProvider, serializeMusicLibraryWrite;
import 'package:pure_live/modules/music/library/local/music_local.dart' show musicLocalProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_smart_playlists.g.dart';

/// The preference the smart playlists are kept under.
const String kMusicSmartPlaylistsKey = 'music.smart.playlists';

/// How many smart playlists the module keeps.
const int kMusicSmartPlaylistLimit = 50;

/// The field a text rule reads.
enum MusicSmartField {
  /// The song's title.
  title,

  /// The credit line.
  artist,

  /// The album name.
  album,

  /// The genre tag, the library's own catalog words.
  genre;

  @override
  String toString() => switch (this) {
    MusicSmartField.title => 'title',
    MusicSmartField.artist => 'artist',
    MusicSmartField.album => 'album',
    MusicSmartField.genre => 'genre',
  };
}

/// The shapes a rule can take.
enum MusicSmartRuleKind {
  /// A field carries the words.
  text,

  /// The song is in the viewer's collection.
  liked,

  /// The song's length falls inside a range.
  duration,

  /// The song comes from one platform.
  source;

  @override
  String toString() => switch (this) {
    MusicSmartRuleKind.text => 'text',
    MusicSmartRuleKind.liked => 'liked',
    MusicSmartRuleKind.duration => 'duration',
    MusicSmartRuleKind.source => 'source',
  };
}

/// One condition of a smart playlist.
@immutable
final class MusicSmartRule {
  /// Creates a rule.
  const MusicSmartRule({
    required this.kind,
    this.field = MusicSmartField.title,
    this.text = '',
    this.minSeconds,
    this.maxSeconds,
    this.sourceId = '',
  });

  /// Reads a stored rule; null when the entry is damaged or names no kind.
  static MusicSmartRule? fromJson(Object? json) {
    if (json is! Map) return null;
    final kind = MusicSmartRuleKind.values.where((value) => value.toString() == json['kind']).firstOrNull;
    if (kind == null) return null;
    final field = MusicSmartField.values.where((value) => value.toString() == json['field']).firstOrNull;
    final minSeconds = (json['minSeconds'] as num?)?.toInt();
    final maxSeconds = (json['maxSeconds'] as num?)?.toInt();
    return MusicSmartRule(
      kind: kind,
      field: field ?? MusicSmartField.title,
      text: json['text'] is String ? json['text'] as String : '',
      minSeconds: minSeconds,
      maxSeconds: maxSeconds,
      sourceId: json['sourceId'] is String ? json['sourceId'] as String : '',
    );
  }

  /// Which condition this is.
  final MusicSmartRuleKind kind;

  /// The field a text rule reads.
  final MusicSmartField field;

  /// The words a text rule looks for.
  final String text;

  /// The duration range's open floor, in seconds.
  final int? minSeconds;

  /// The duration range's open ceiling, in seconds.
  final int? maxSeconds;

  /// The platform a source rule names.
  final String sourceId;

  /// The stored shape.
  Map<String, Object?> toJson() => {
    'kind': kind.toString(),
    if (kind == MusicSmartRuleKind.text) 'field': field.toString(),
    if (kind == MusicSmartRuleKind.text) 'text': text,
    if (kind == MusicSmartRuleKind.duration) ...<String, Object?>{
      'minSeconds': ?minSeconds,
      'maxSeconds': ?maxSeconds,
    },
    if (kind == MusicSmartRuleKind.source) 'sourceId': sourceId,
  };

  @override
  bool operator ==(Object other) =>
      other is MusicSmartRule &&
      other.kind == kind &&
      other.field == field &&
      other.text == text &&
      other.minSeconds == minSeconds &&
      other.maxSeconds == maxSeconds &&
      other.sourceId == sourceId;

  @override
  int get hashCode => Object.hash(kind, field, text, minSeconds, maxSeconds, sourceId);
}

/// Whether a smart playlist wants every rule answered or any one of them.
enum MusicSmartMatch {
  /// Every rule must pass.
  all,

  /// One passing rule is enough.
  any;

  @override
  String toString() => switch (this) {
    MusicSmartMatch.all => 'all',
    MusicSmartMatch.any => 'any',
  };
}

/// A smart playlist: a name and the rules its songs must answer — the list
/// itself is never stored, it is what the library answers with today.
@immutable
final class MusicSmartPlaylist {
  /// Creates a smart playlist.
  const MusicSmartPlaylist({
    required this.id,
    required this.name,
    required this.rules,
    required this.createdAt,
    this.match = MusicSmartMatch.all,
    this.position = 0,
  });

  /// Reads a stored playlist; null when the entry is damaged.
  static MusicSmartPlaylist? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    final createdAt = (json['createdAt'] as num?)?.toInt();
    if (id is! String || id.isEmpty || name is! String || createdAt == null) return null;
    final entries = json['rules'];
    final match = MusicSmartMatch.values.where((value) => value.toString() == json['match']).firstOrNull;
    return MusicSmartPlaylist(
      id: id,
      name: name,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt),
      rules: entries is List
          ? [for (final entry in entries) ?MusicSmartRule.fromJson(entry)].whereType<MusicSmartRule>().toList()
          : const [],
      match: match ?? MusicSmartMatch.all,
      position: (json['position'] as num?)?.toInt() ?? 0,
    );
  }

  /// The playlist's id.
  final String id;

  /// The playlist's name.
  final String name;

  /// The rules a song must answer, in the order they were written.
  final List<MusicSmartRule> rules;

  /// Whether the rules join with and or with or.
  final MusicSmartMatch match;

  /// When it was made.
  final DateTime createdAt;

  /// The playlist's place among the viewer's smart lists.
  final int position;

  /// The stored shape.
  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'rules': [for (final rule in rules) rule.toJson()],
    'match': match.toString(),
    'position': position,
  };

  /// A copy with selected fields replaced.
  MusicSmartPlaylist copyWith({
    String? name,
    List<MusicSmartRule>? rules,
    MusicSmartMatch? match,
    int? position,
  }) => MusicSmartPlaylist(
    id: id,
    name: name ?? this.name,
    rules: rules ?? this.rules,
    match: match ?? this.match,
    createdAt: createdAt,
    position: position ?? this.position,
  );

  @override
  bool operator ==(Object other) => other is MusicSmartPlaylist && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

List<MusicSmartPlaylist> _read() {
  try {
    final raw = StoragePrefs.getString(kMusicSmartPlaylistsKey);
    if (raw == null || raw.isEmpty) return const [];
    final json = jsonDecode(raw);
    if (json is! List) return const [];
    return [
      for (final entry in json)
        ?MusicSmartPlaylist.fromJson(entry),
    ];
  } on Object {
    return const [];
  }
}

Future<bool> _write(List<MusicSmartPlaylist> playlists) async {
  try {
    return await StoragePrefs.setString(kMusicSmartPlaylistsKey, jsonEncode([for (final playlist in playlists) playlist.toJson()]));
  } on Object {
    return false;
  }
}

/// The viewer's smart playlists, newest rule set at the bottom like the
/// reference's own lists — created, edited and deleted here, evaluated where
/// a page asks for their songs.
@Riverpod(keepAlive: true, name: 'musicSmartPlaylistsProvider')
final class MusicSmartPlaylistsController extends _$MusicSmartPlaylistsController {
  @override
  List<MusicSmartPlaylist> build() => _read();

  /// The playlist with [id], or null.
  MusicSmartPlaylist? find(String id) {
    for (final playlist in state) {
      if (playlist.id == id) return playlist;
    }
    return null;
  }

  /// Makes a smart playlist out of [rules]; null when the write fails or the
  /// shelf is full.
  Future<MusicSmartPlaylist?> create(String name, List<MusicSmartRule> rules, {required MusicSmartMatch match}) =>
      serializeMusicLibraryWrite(() async {
        final trimmed = name.trim();
        final kept = [for (final rule in rules) rule];
        if (trimmed.isEmpty || kept.isEmpty || state.length >= kMusicSmartPlaylistLimit) return null;
        final playlist = MusicSmartPlaylist(
          id: _freshSmartId(),
          name: trimmed,
          rules: kept,
          match: match,
          createdAt: DateTime.now(),
          position: state.isEmpty ? 0 : [for (final existing in state) existing.position].reduce((a, b) => a > b ? a : b) + 1,
        );
        return await _write([...state, playlist]) ? playlist : null;
      });

  /// Rewrites [id]'s rules or name; false when the write fails.
  Future<bool> update(String id, {String? name, List<MusicSmartRule>? rules, MusicSmartMatch? match}) =>
      serializeMusicLibraryWrite(() async {
        if (find(id) == null) return false;
        final cleaned = name?.trim();
        final renamed = cleaned == null || cleaned.isEmpty ? null : cleaned;
        return await _save([
          for (final playlist in state)
            if (playlist.id == id)
              playlist.copyWith(name: renamed, rules: rules, match: match)
            else
              playlist,
        ]);
      });

  /// Removes [id]; its rules go with it.
  Future<bool> remove(String id) => serializeMusicLibraryWrite(() async {
    final next = [
      for (final playlist in state)
        if (playlist.id != id) playlist,
    ];
    if (next.length == state.length || !await _write(next)) return false;
    state = next;
    return true;
  });

  Future<bool> _save(List<MusicSmartPlaylist> playlists) async {
    if (!await _write(playlists)) return false;
    state = playlists;
    return true;
  }
}

final Random _smartIdRandom = Random.secure();

String _freshSmartId() =>
    'sp_${DateTime.now().microsecondsSinceEpoch}_${_smartIdRandom.nextInt(1 << 32).toRadixString(36)}';

/// Whether [rule] accepts [track]; [liked] is the collection's answer for the
/// song, read once per evaluation rather than once per rule.
bool musicSmartRuleAccepts(MusicSmartRule rule, audio.MusicTrack track, {required bool liked}) => switch (rule.kind) {
  MusicSmartRuleKind.text => switch (rule.field) {
    MusicSmartField.title => track.title,
    MusicSmartField.artist => track.artist,
    MusicSmartField.album => track.album,
    MusicSmartField.genre => musicTrackGenre(track),
  }.toLowerCase().contains(rule.text.trim().toLowerCase()),
  MusicSmartRuleKind.liked => liked,
  MusicSmartRuleKind.duration => switch (track.duration?.inSeconds) {
    null => false,
    final seconds =>
      (rule.minSeconds == null || seconds >= rule.minSeconds!) &&
          (rule.maxSeconds == null || seconds <= rule.maxSeconds!),
  },
  MusicSmartRuleKind.source => track.sourceId == rule.sourceId,
};

/// Evaluates [playlist] over [pool] — the library's catalog pool, the same
/// songs the album and artist shelves file — keeping the pool's order, so the
/// list plays like the library does.
List<audio.MusicTrack> musicSmartEvaluate(
  MusicSmartPlaylist playlist,
  List<audio.MusicTrack> pool,
  Set<audio.MusicTrack> liked,
) {
  if (playlist.rules.isEmpty) return const [];
  return [
    for (final track in pool)
      if (switch (playlist.match) {
        MusicSmartMatch.all => playlist.rules.every((rule) => musicSmartRuleAccepts(rule, track, liked: liked.contains(track))),
        MusicSmartMatch.any => playlist.rules.any((rule) => musicSmartRuleAccepts(rule, track, liked: liked.contains(track))),
      })
        track,
  ];
}

/// The songs [id]'s rules pick out of the library today — watched, so the list
/// follows a new file, a new collection or an edited rule without a refresh.
@riverpod
List<audio.MusicTrack> musicSmartTracks(Ref ref, String id) {
  MusicSmartPlaylist? playlist;
  for (final candidate in ref.watch(musicSmartPlaylistsProvider)) {
    if (candidate.id == id) playlist = candidate;
  }
  if (playlist == null) return const [];
  final local = ref.watch(musicLocalProvider).tracks;
  final favourites = ref.watch(musicFavouritesProvider);
  final pool = musicCatalogPool(local, favourites);
  return musicSmartEvaluate(playlist, pool, favourites.toSet());
}
