import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/modules/music/library/library/music_library.dart'
    show
        MusicLibraryMutationKind,
        musicLibraryMutationSinkProvider,
        musicTrackFromJson,
        musicTrackKey,
        musicTrackToJson,
        serializeMusicLibraryWrite;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_dislikes.g.dart';

/// The preference the viewer's local 不喜欢 keys are kept under.
const String kMusicDislikesKey = 'music.dislikes';

/// The preference the viewer's LX 不喜欢 rules are kept under.
const String kMusicDislikeRemoteRulesKey = 'music.sync.dislikeRules';

/// Track metadata for local dislike keys, kept separately so the public
/// provider remains the legacy-compatible `Set<String>` of `sourceId:id` keys.
const String kMusicDislikeTracksKey = 'music.dislikeTracks';

/// How many rules the module keeps; the oldest falls off first.
const int kMusicDislikeLimit = 5000;

/// The reference's 不喜欢规则, reduced to what this module can honour: a song
/// that is disliked is skipped when the queue reaches it, every time, until
/// the rule is removed.
@Riverpod(keepAlive: true, name: 'musicDislikesProvider')
final class MusicDislikesController extends _$MusicDislikesController {
  Map<String, audio.MusicTrack> _dislikeTracks = const {};
  Set<String> _remoteRules = const {};

  @override
  Set<String> build() {
    final keys = _readKeys();
    _dislikeTracks = _readTracks(keys);
    _remoteRules = _readRules();
    return keys;
  }

  /// Whether [track] is excluded from playback, either by its local key or by
  /// an LX `name@singer` rule received from sync.
  bool contains(audio.MusicTrack track) {
    _refreshRemoteRules();
    return state.contains(musicTrackKey(track)) || _matchesRemoteRule(track);
  }

  /// The current LX rules string. Local keys become `title@artist` only when
  /// metadata (or [knownTracks]) can identify them; legacy opaque keys are not
  /// invented into remote rules. Existing remote-only rules are preserved.
  String lxRules(Iterable<audio.MusicTrack> knownTracks) {
    _refreshRemoteRules();
    final known = <String, audio.MusicTrack>{};
    for (final track in knownTracks) {
      known.putIfAbsent(musicTrackKey(track), () => track);
    }
    final rules = <String>{..._remoteRules};
    final seen = {for (final rule in rules) _ruleKey(rule)};
    for (final key in state) {
      final track = _dislikeTracks[key] ?? known[key];
      final rule = track == null ? null : _lxRule(track);
      if (rule != null && seen.add(_ruleKey(rule))) rules.add(rule);
    }
    return rules.join('\n');
  }

  /// Adds or removes [track]'s rule; the answer is the state after the call,
  /// or null when the write was refused — an honest “nothing changed” the
  /// wording can tell apart from either direction's success.
  Future<bool?> toggle(audio.MusicTrack track) => serializeMusicLibraryWrite(() async {
    _refreshRemoteRules();
    final key = musicTrackKey(track);
    final disliked = !contains(track);
    final next = {...state};
    final nextTracks = {..._dislikeTracks};
    final nextRules = {..._remoteRules};

    if (disliked) {
      next.add(key);
      nextTracks[key] = track;
      final rule = _lxRule(track);
      if (rule != null) _addRule(nextRules, rule);

      while (next.length > kMusicDislikeLimit) {
        final evicted = next.first;
        next.remove(evicted);
        final evictedTrack = nextTracks.remove(evicted);
        if (evictedTrack != null) _removeRule(nextRules, evictedTrack);
      }
    } else {
      next.remove(key);
      final removed = nextTracks.remove(key);
      _removeRule(nextRules, removed ?? track);
    }

    if (!await _save(next, nextTracks, nextRules)) return null;
    state = next;
    _dislikeTracks = nextTracks;
    _remoteRules = nextRules;
    ref.read(musicLibraryMutationSinkProvider.notifier).notify(MusicLibraryMutationKind.dislikes);
    return disliked;
  });

  /// Cached metadata for local dislike keys, keyed like [state].
  Map<String, audio.MusicTrack> knownTracksByKey() {
    _refreshRemoteRules();
    return Map<String, audio.MusicTrack>.unmodifiable({
      for (final entry in _dislikeTracks.entries)
        if (state.contains(entry.key)) entry.key: entry.value,
    });
  }

  /// The current LX `title@artist` remote rules.
  List<String> remoteRulesList() {
    _refreshRemoteRules();
    return List<String>.unmodifiable(_remoteRules);
  }

  /// Removes one local rule by its `sourceId:id` key, and any matching LX
  /// rule derived from its cached track.
  Future<bool> removeLocalKey(String key) => serializeMusicLibraryWrite(() async {
    _refreshRemoteRules();
    final next = {...state}..remove(key);
    final nextTracks = {..._dislikeTracks};
    final removed = nextTracks.remove(key);
    final nextRules = {..._remoteRules};
    if (removed != null) {
      final rule = _lxRule(removed);
      if (rule != null) _removeRule(nextRules, removed);
    }
    if (!await _save(next, nextTracks, nextRules)) return false;
    state = next;
    _dislikeTracks = nextTracks;
    _remoteRules = nextRules;
    ref.read(musicLibraryMutationSinkProvider.notifier).notify(MusicLibraryMutationKind.dislikes);
    return true;
  });

  /// Removes one remote `title@artist` rule and any matching local key.
  Future<bool> removeRemoteRule(String rule) => serializeMusicLibraryWrite(() async {
    _refreshRemoteRules();
    final ruleKey = _ruleKey(rule);
    final nextRules = {..._remoteRules}..removeWhere((entry) => _ruleKey(entry) == ruleKey);
    final next = {...state};
    final nextTracks = {..._dislikeTracks};
    for (final key in next.toList()) {
      final track = nextTracks[key];
      if (track != null && _ruleKey(_lxRule(track) ?? '') == ruleKey) {
        next.remove(key);
        nextTracks.remove(key);
      }
    }
    if (!await _save(next, nextTracks, nextRules)) return false;
    state = next;
    _dislikeTracks = nextTracks;
    _remoteRules = nextRules;
    ref.read(musicLibraryMutationSinkProvider.notifier).notify(MusicLibraryMutationKind.dislikes);
    return true;
  });

  /// Drops every local and remote rule.
  Future<bool> clear() => serializeMusicLibraryWrite(() async {
    _refreshRemoteRules();
    if (state.isEmpty && _remoteRules.isEmpty) return false;
    if (!await _save(const {}, const {}, const {})) return false;
    state = const {};
    _dislikeTracks = const {};
    _remoteRules = const {};
    ref.read(musicLibraryMutationSinkProvider.notifier).notify(MusicLibraryMutationKind.dislikes);
    return true;
  });

  /// Stores the server's rules. Sync calls this after an explicit remote
  /// overwrite, and while persisting the unified local/remote rules string.
  Future<bool> replaceRemoteRules(String rules, {bool notify = true}) => serializeMusicLibraryWrite(() async {
    final previous = _readRules();
    final next = _readRules(rules);
    final nextKeys = {for (final rule in next) _ruleKey(rule)};
    final removedRules = {
      for (final rule in previous)
        if (!nextKeys.contains(_ruleKey(rule))) _ruleKey(rule),
    };
    final keys = {...state};
    final tracks = {..._dislikeTracks};
    if (removedRules.isNotEmpty) {
      for (final key in keys.toList()) {
        final track = tracks[key];
        final ruleKey = track == null ? '' : _ruleKey(_lxRule(track) ?? '');
        if (removedRules.contains(ruleKey)) {
          keys.remove(key);
          tracks.remove(key);
        }
      }
    }
    try {
      if (!await _save(keys, tracks, next)) return false;
    } on Object {
      return false;
    }
    state = keys;
    _dislikeTracks = tracks;
    _remoteRules = next;
    if (notify) {
      ref.read(musicLibraryMutationSinkProvider.notifier).notify(MusicLibraryMutationKind.dislikes);
    }
    return true;
  });

  void _refreshRemoteRules() {
    // The server half also writes this preference directly. Reading before a
    // decision keeps an already-built controller aligned with those writes.
    _remoteRules = _readRules();
  }

  bool _matchesRemoteRule(audio.MusicTrack track) {
    final key = _ruleKey(_lxRule(track) ?? '');
    return key.isNotEmpty && _remoteRules.any((rule) => _ruleKey(rule) == key);
  }

  void _addRule(Set<String> rules, String rule) {
    final key = _ruleKey(rule);
    if (key.isEmpty) return;
    rules
      ..removeWhere((existing) => _ruleKey(existing) == key)
      ..add(rule);
  }

  void _removeRule(Set<String> rules, audio.MusicTrack track) {
    final key = _ruleKey(_lxRule(track) ?? '');
    if (key.isEmpty) return;
    rules.removeWhere((existing) => _ruleKey(existing) == key);
  }

  Future<bool> _save(Set<String> keys, Map<String, audio.MusicTrack> tracks, Set<String> remoteRules) async {
    try {
      await StoragePrefs.setPrefs({
        kMusicDislikesKey: jsonEncode(keys.toList()),
        kMusicDislikeTracksKey: jsonEncode({
          for (final entry in tracks.entries) entry.key: musicTrackToJson(entry.value),
        }),
        kMusicDislikeRemoteRulesKey: remoteRules.join('\n'),
      });
      return true;
    } on Object {
      return false;
    }
  }

  static Set<String> _readKeys() {
    try {
      final raw = StoragePrefs.getString(kMusicDislikesKey);
      if (raw == null || raw.isEmpty) return const <String>{};
      final json = jsonDecode(raw);
      if (json is! List) return const <String>{};
      return <String>{
        for (final entry in json)
          if (entry is String && entry.isNotEmpty) entry,
      };
    } on Object {
      return const <String>{};
    }
  }

  static Map<String, audio.MusicTrack> _readTracks(Set<String> keys) {
    try {
      final raw = StoragePrefs.getString(kMusicDislikeTracksKey);
      if (raw == null || raw.isEmpty) return const {};
      final json = jsonDecode(raw);
      if (json is! Map) return const {};
      final tracks = <String, audio.MusicTrack>{};
      for (final entry in json.entries) {
        final key = entry.key;
        if (key is! String || !keys.contains(key)) continue;
        final track = musicTrackFromJson(entry.value);
        if (track != null && musicTrackKey(track) == key) tracks[key] = track;
      }
      return tracks;
    } on Object {
      return const {};
    }
  }

  static Set<String> _readRules([String? text]) {
    final raw = text ?? _readStoredRules();
    final rules = <String>{};
    final seen = <String>{};
    for (final line in raw.split('\n')) {
      final rule = line.trim();
      final key = _ruleKey(rule);
      if (rule.isNotEmpty && seen.add(key)) rules.add(rule);
    }
    return rules;
  }

  static String _readStoredRules() {
    try {
      return StoragePrefs.getString(kMusicDislikeRemoteRulesKey) ?? '';
    } on Object {
      return '';
    }
  }
}

String? _lxRule(audio.MusicTrack track) {
  final title = track.title.trim();
  final artist = track.artist.trim();
  if (title.isEmpty || artist.isEmpty) return null;
  return '${title.replaceAll('@', '#')}@${artist.replaceAll('@', '#')}';
}

String _ruleKey(String rule) {
  final parts = rule.split('@');
  if (parts.length < 2) return '';
  final title = _normalizeRulePart(parts.first);
  final artist = _normalizeRulePart(parts.skip(1).join('@'));
  if (title.isEmpty || artist.isEmpty) return '';
  return '$title#$artist';
}

String _normalizeRulePart(String value) => value.replaceAll('@', '#').trim().toLowerCase();
