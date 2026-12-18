import 'dart:convert' show jsonDecode;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/browse/search/music_search.dart' show musicSearchHandoffProvider;
import 'package:pure_live/modules/music/deeplink/music_songlist_handoff.dart' show musicSonglistHandoffProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show musicPlaybackSettingsProvider;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart' show musicCapabilityOf;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart'
    show MusicPlaylistInfo, OnlinePlaylists;
import 'package:pure_live/modules/music/sources/registry/music_source.dart'
    show musicSourceListProvider, musicSourceProvider;
import 'package:pure_live/shared/network/failure_text.dart' show networkFailureText;

/// One `lxmusic://` action, parsed.
///
/// The sealed family mirrors the reference's three link types — music,
/// songlist, player — so `switch` over it is exhaustive and a new link
/// type cannot silently fall through.
sealed class MusicDeeplinkAction {
  const MusicDeeplinkAction();
}

/// `lxmusic://music/search/…` — fill the library's search field.
final class MusicDeeplinkSearch extends MusicDeeplinkAction {
  const MusicDeeplinkSearch({required this.keywords});

  /// The query, at most 128 characters like the reference keeps.
  final String keywords;
}

/// `lxmusic://music/play` — play one fully described track.
final class MusicDeeplinkPlay extends MusicDeeplinkAction {
  const MusicDeeplinkPlay({required this.track});

  final audio.MusicTrack track;
}

/// `lxmusic://music/searchPlay/…` — look the song up by name and play the
/// first hit; [playLater] queues it instead of cutting the current song.
final class MusicDeeplinkSearchPlay extends MusicDeeplinkAction {
  const MusicDeeplinkSearchPlay({required this.name, required this.singer, this.playLater = false});

  final String name;
  final String singer;
  final bool playLater;
}

/// `lxmusic://songlist/open/…` — open an online playlist's detail page.
final class MusicDeeplinkOpenSonglist extends MusicDeeplinkAction {
  const MusicDeeplinkOpenSonglist({required this.sourceId, required this.id});

  final String sourceId;
  final String id;
}

/// `lxmusic://songlist/play/…` — play an online playlist, optionally from
/// [index].
final class MusicDeeplinkPlaySonglist extends MusicDeeplinkAction {
  const MusicDeeplinkPlaySonglist({required this.sourceId, required this.id, this.index});

  final String sourceId;
  final String id;
  final int? index;
}

/// One of the player's remote commands.
enum MusicDeeplinkPlayerCommand { play, pause, skipNext, skipPrev, togglePlay, collect, uncollect, dislike }

/// `lxmusic://player/<command>`.
final class MusicDeeplinkPlayer extends MusicDeeplinkAction {
  const MusicDeeplinkPlayer({required this.command});

  final MusicDeeplinkPlayerCommand command;
}

/// A link the parser rejects; the message is a viewer sentence (Slang) —
/// what the UI toasts verbatim.
final class MusicDeeplinkException implements Exception {
  const MusicDeeplinkException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The sources a play link may describe, with the id key each one's
/// payload carries — the reference's per-source verification table.
const Map<String, String> kMusicDeeplinkSourceIdKeys = <String, String>{
  'kw': 'songmid',
  'kg': 'hash',
  'tx': 'songmid',
  'wy': 'songmid',
  'mg': 'copyrightId',
};

/// Parses a `lxmusic://…` link into an action.
///
/// Throws [MusicDeeplinkException] for anything malformed — unknown type
/// or action, a play link without a usable payload, an id-less songlist.
MusicDeeplinkAction parseMusicDeeplink(String link) {
  const scheme = 'lxmusic://';
  if (!link.startsWith(scheme)) throw MusicDeeplinkException(t.music.deeplinkInvalidLink);

  final body = link.substring(scheme.length);
  final split = body.split('?');
  final segments = split.first.split('/').where((segment) => segment.isNotEmpty).map(_decode).toList();
  if (segments.isEmpty) throw MusicDeeplinkException(t.music.deeplinkInvalidLink);

  final params = <String, String>{};
  if (split.length > 1) {
    for (final pair in split[1].split('&')) {
      if (pair.isEmpty) continue;
      final equals = pair.indexOf('=');
      final key = equals < 0 ? pair : pair.substring(0, equals);
      final value = equals < 0 ? '' : _decode(pair.substring(equals + 1));
      params[key] = value;
    }
  }
  final type = segments.first;
  final action = segments.length > 1 ? segments[1] : '';
  // `lxmusic://player` and friends carry no paths at all — a plain sublist
  // would throw a bare RangeError here and toast its diagnostics instead of
  // the link-shaped verdict the handler promises.
  final paths = segments.length > 2 ? segments.sublist(2) : const <String>[];

  switch (type) {
    case 'music':
      return _parseMusicLink(action, paths, params);
    case 'songlist':
      return _parseSonglistLink(action, paths, params);
    case 'player':
      final command = MusicDeeplinkPlayerCommand.values.where((value) => value.name == action).firstOrNull;
      if (command == null) throw MusicDeeplinkException(t.music.deeplinkInvalidLink);
      return MusicDeeplinkPlayer(command: command);
    default:
      throw MusicDeeplinkException(t.music.deeplinkInvalidLink);
  }
}

/// Percent-decodes a link part; senders that skip encoding must still work.
String _decode(String part) {
  // decodeComponent throws on a stray '%', so only decode parts whose every
  // escape is a well-formed %XX.
  if (!part.contains(RegExp('%(?:[0-9A-Fa-f]{2})'))) return part;
  if (RegExp('%(?![0-9A-Fa-f]{2})').hasMatch(part)) return part;
  return Uri.decodeComponent(part);
}

MusicDeeplinkAction _parseMusicLink(String action, List<String> paths, Map<String, String> params) {
  switch (action) {
    case 'search':
      String text;
      if (params.containsKey('keywords')) {
        text = params['keywords']!;
      } else {
        if (paths.isEmpty) throw MusicDeeplinkException(t.music.deeplinkBadPayload);
        text = paths.length > 1 ? paths[1] : paths[0];
      }
      if (text.length > 128) text = text.substring(0, 128);
      return MusicDeeplinkSearch(keywords: text);

    case 'play':
      final raw = params['data'];
      if (raw == null || raw.isEmpty) throw MusicDeeplinkException(t.music.deeplinkBadPayload);
      // A payload that decodes to null (or any non-map) is a bad payload —
      // `as Object` would let a null raise TypeError past the catch and the
      // viewer would see a raw diagnostic instead of this sentence (the
      // searchPlay branch's own shape).
      final Object? decoded;
      try {
        decoded = jsonDecode(raw);
      } on FormatException {
        throw MusicDeeplinkException(t.music.deeplinkBadPayload);
      }
      if (decoded is! Map) throw MusicDeeplinkException(t.music.deeplinkBadPayload);
      return MusicDeeplinkPlay(track: _trackFromDeeplinkJson(decoded));

    case 'searchPlay':
      String name;
      var singer = '';
      if (paths.isNotEmpty) {
        name = paths.first.trim();
        if (name.contains('-')) {
          final parts = name.split('-');
          name = parts.first.trim();
          singer = parts.length > 1 ? parts[1].trim() : '';
        }
      } else {
        final data = params['data'];
        if (data == null) throw MusicDeeplinkException(t.music.deeplinkBadPayload);
        final Object? decoded;
        try {
          decoded = jsonDecode(data);
        } on FormatException {
          throw MusicDeeplinkException(t.music.deeplinkBadPayload);
        }
        if (decoded is! Map) throw MusicDeeplinkException(t.music.deeplinkBadPayload);
        name = '${decoded['name'] ?? ''}'.trim();
        singer = '${decoded['singer'] ?? ''}'.trim();
      }
      if (name.isEmpty) throw MusicDeeplinkException(t.music.deeplinkBadPayload);
      final playLater =
          params['playLater'] == 'true' || params['data'] != null && _jsonFlag(params['data'], 'playLater');
      return MusicDeeplinkSearchPlay(name: name, singer: singer, playLater: playLater);

    default:
      throw MusicDeeplinkException(t.music.deeplinkInvalidLink);
  }
}

bool _jsonFlag(String? raw, String key) {
  if (raw == null || raw.isEmpty) return false;
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    throw MusicDeeplinkException(t.music.deeplinkBadPayload);
  }
  return decoded is Map && decoded[key] == true;
}

/// Builds a track from a play link's payload, verifying the fields the
/// named source actually needs — a kw link without `songmid` is rejected,
/// not silently played as an empty id.
audio.MusicTrack _trackFromDeeplinkJson(Object? decoded) {
  if (decoded is! Map) throw MusicDeeplinkException(t.music.deeplinkBadPayload);
  final source = '${decoded['source'] ?? ''}';
  final idKey = kMusicDeeplinkSourceIdKeys[source];
  if (idKey == null) throw MusicDeeplinkException(t.music.deeplinkUnknownSource(source: source));

  final id = '${decoded[idKey] ?? ''}';
  final name = '${decoded['name'] ?? ''}';
  if (id.isEmpty || name.isEmpty) throw MusicDeeplinkException(t.music.deeplinkBadPayload);

  final qualities = <audio.MusicQuality>[];
  final types = decoded['types'];
  if (types is List) {
    const byScript = <String, audio.MusicQuality>{
      '128k': audio.MusicQuality.k128,
      '320k': audio.MusicQuality.k320,
      'flac': audio.MusicQuality.flac,
      'flac24bit': audio.MusicQuality.flac24bit,
      'hires': audio.MusicQuality.hires,
    };
    for (final type in types) {
      final script = type is Map ? '${type['type'] ?? ''}' : '';
      final quality = byScript[script];
      if (quality != null && !qualities.contains(quality)) qualities.add(quality);
    }
  }

  final interval = '${decoded['interval'] ?? ''}';
  // The reference's `mm:ss`: the seconds half rode in on every play link and
  // dropping it left each duration short by its remainder.
  final intervalParts = interval.split(':');
  final minutes = int.tryParse(intervalParts.firstOrNull ?? '');
  final seconds = (intervalParts.length > 1 ? int.tryParse(intervalParts[1]) ?? 0 : 0).clamp(0, 59);

  return audio.MusicTrack(
    id: id,
    sourceId: source,
    title: name,
    artist: '${decoded['singer'] ?? ''}',
    album: '${decoded['albumName'] ?? ''}',
    albumId: decoded['albumId'] == null || '${decoded['albumId']}'.isEmpty ? null : '${decoded['albumId']}',
    coverUri: decoded['img'] == null || '${decoded['img']}'.isEmpty ? null : Uri.tryParse('${decoded['img']}'),
    duration: minutes == null ? null : Duration(minutes: minutes, seconds: seconds),
    qualities: qualities,
    metadata: {
      'strMediaMid': decoded['strMediaMid'],
      'albumMid': decoded['albumMid'],
      'lrcUrl': decoded['lrcUrl'],
    }.cast<String, Object?>()..removeWhere((key, value) => value == null),
  );
}

MusicDeeplinkAction _parseSonglistLink(String action, List<String> paths, Map<String, String> params) {
  if (action != 'open' && action != 'play') throw MusicDeeplinkException(t.music.deeplinkInvalidLink);

  String? source;
  String? id;
  int? index;
  final raw = params['data'];
  if (raw != null && raw.isNotEmpty) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      throw MusicDeeplinkException(t.music.deeplinkBadPayload);
    }
    if (decoded is! Map) throw MusicDeeplinkException(t.music.deeplinkBadPayload);
    source = decoded['source'] == null ? null : '${decoded['source']}';
    id = decoded['id'] == null ? null : '${decoded['id']}';
    id ??= decoded['url'] == null ? null : '${decoded['url']}';
    if (action == 'play' && decoded['index'] is num) index = (decoded['index'] as num).toInt();
  } else {
    if (paths.isEmpty) throw MusicDeeplinkException(t.music.deeplinkBadPayload);
    source = paths[0];
    if (paths.length > 1) id = paths[1];
    if (action == 'play' && paths.length > 2) index = int.tryParse(paths[2]);
  }

  if (source == null || source.isEmpty || id == null || id.isEmpty) {
    throw MusicDeeplinkException(t.music.deeplinkBadPayload);
  }

  return action == 'open'
      ? MusicDeeplinkOpenSonglist(sourceId: source, id: id)
      : MusicDeeplinkPlaySonglist(sourceId: source, id: id, index: index);
}

/// Runs a parsed link against the module's controllers.
///
/// The OS-level `lxmusic://` registration lives in the platform manifests
/// (Android's intent filter; the desktop schemes the OS settings carry);
/// the binding at the app root feeds this executor. Unknown sources in
/// songlist links are the online playlist layer's concern at fetch time,
/// not the parser's.
Future<void> executeMusicDeeplink(Ref ref, MusicDeeplinkAction action) async {
  switch (action) {
    case MusicDeeplinkSearch(:final keywords):
      // The word walks the toolbar's road: the handoff moves the featured
      // page onto its search view and fills the field, so the answer lands
      // where the viewer is looking — a direct search call would update a
      // tab the link never opened.
      ref.read(musicSearchHandoffProvider.notifier).hand(keywords);

    case MusicDeeplinkPlay(:final track):
      await ref.read(musicPlayerProvider.notifier).play(track);

    case MusicDeeplinkSearchPlay(:final name, :final singer, :final playLater):
      // The current source answers the lookup; its first hit plays.
      final source = ref.read(musicSourceProvider);
      final query = singer.isEmpty ? name : '$name $singer';
      final answer = await source.search(query);
      final hit = answer.items.firstOrNull;
      // A silent return would leave the link's promise unkept; the caller's
      // message path says why nothing played.
      if (hit == null) throw MusicDeeplinkException(t.music.deeplinkNoMatch(query: query));
      final player = ref.read(musicPlayerProvider.notifier);
      if (playLater) {
        await player.playNext(hit);
      } else {
        await player.play(hit);
      }

    case MusicDeeplinkOpenSonglist(:final sourceId, :final id):
      // The link names its own platform; the play link's rule.
      final linked = [
        for (final candidate in ref.read(musicSourceListProvider))
          if (candidate.id == sourceId) candidate,
      ].firstOrNull;
      if (linked == null) throw MusicDeeplinkException(t.music.deeplinkUnknownSource(source: sourceId));
      final playlists = musicCapabilityOf<OnlinePlaylists>(linked);
      if (playlists == null) throw MusicDeeplinkException(t.music.deeplinkSourceNoSonglists);
      // The plaza browses the active source: a link into another platform's
      // list moves the default so the page that opens is the one the link
      // named — the reference's own behavior, and a visible, reversible
      // setting.
      if (ref.read(musicSourceProvider).id != sourceId) {
        await ref.read(musicPlaybackSettingsProvider.notifier).setDefaultSource(sourceId);
      }
      // The detail view fetches the list by id; the handoff's summary stays
      // a stub until the real answer lands.
      ref
          .read(musicSonglistHandoffProvider.notifier)
          .hand(MusicPlaylistInfo(id: id, name: '', cover: '', author: '', trackCount: 0));

    case MusicDeeplinkPlaySonglist(:final sourceId, :final id, :final index):
      // The link names its own platform; asking the active one would
      // resolve a foreign id against the wrong namespace — often a failed
      // fetch, at worst a different playlist that happens to share the
      // number. The lyric walk's rule: the candidate is asked of its own
      // source (useLyricFrom), and an unknown source is refused here the
      // play link refuses one.
      final linked = [
        for (final candidate in ref.read(musicSourceListProvider))
          if (candidate.id == sourceId) candidate,
      ].firstOrNull;
      if (linked == null) throw MusicDeeplinkException(t.music.deeplinkUnknownSource(source: sourceId));
      // OnlinePlaylists is a mixin carried by the platform under the lyric
      // wrappers, so the walk is the only way to reach its methods.
      final playlists = musicCapabilityOf<OnlinePlaylists>(linked);
      if (playlists == null) throw MusicDeeplinkException(t.music.deeplinkSourceNoSonglists);
      final (_, tracks) = await playlists.playlistDetail(id);
      if (tracks.isEmpty) throw MusicDeeplinkException(t.music.deeplinkSonglistEmpty);
      await ref.read(musicPlayerProvider.notifier).playAll(tracks, index: index ?? 0);

    case MusicDeeplinkPlayer(:final command):
      final player = ref.read(musicPlayerProvider.notifier);
      switch (command) {
        // Play and pause mean what they say: a play link into a playing
        // player does not pause it, and the other way round.
        case MusicDeeplinkPlayerCommand.play:
          if (!ref.read(musicPlayerProvider).playing) await player.toggle();
        case MusicDeeplinkPlayerCommand.pause:
          if (ref.read(musicPlayerProvider).playing) await player.toggle();
        case MusicDeeplinkPlayerCommand.togglePlay:
          await player.toggle();
        case MusicDeeplinkPlayerCommand.skipNext:
          await player.next();
        case MusicDeeplinkPlayerCommand.skipPrev:
          await player.previous();
        // Collect and uncollect are directional too: an uncollect link into
        // an uncollected song must not collect it.
        case MusicDeeplinkPlayerCommand.collect:
          final track = ref.read(musicPlayerProvider).track;
          final favourites = ref.read(musicFavouritesProvider);
          if (track != null && !favourites.contains(track)) {
            await ref.read(musicFavouritesProvider.notifier).toggle(track);
          }
        case MusicDeeplinkPlayerCommand.uncollect:
          final track = ref.read(musicPlayerProvider).track;
          final favourites = ref.read(musicFavouritesProvider);
          if (track != null && favourites.contains(track)) {
            await ref.read(musicFavouritesProvider.notifier).toggle(track);
          }
        case MusicDeeplinkPlayerCommand.dislike:
          // The controller's verb, not the rulebook's bare toggle: on air the
          // disliked song steps away at once — the row button's behavior.
          final track = ref.read(musicPlayerProvider).track;
          if (track != null) await player.toggleDislike(track);
      }
  }
}

/// Parses and runs a raw link; returns the message a failed link should
/// show, or null on success — so the caller needs no try/catch.
Future<String?> handleMusicDeeplink(Ref ref, String link) async {
  try {
    await executeMusicDeeplink(ref, parseMusicDeeplink(link));
    return null;
  } on MusicDeeplinkException catch (error) {
    return error.message;
  } on Object catch (error) {
    // The searches, the playlist fetch and the engine calls throw their own
    // failures — the contract above only holds if they land here too, and
    // the most common way a link fails (a dead network) is exactly one of
    // those. The shared text layer words the typed kinds; the rest keeps its
    // diagnostic line.
    return networkFailureText(error);
  }
}
