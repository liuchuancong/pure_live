import 'dart:convert' show jsonDecode, jsonEncode, utf8;
import 'dart:io' show File, gzip;
import 'dart:math' show Random;
import 'dart:math' show min;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:path/path.dart' as p;

import 'package:pure_live/l10n/translations.dart' show t;
import 'package:pure_live/modules/music/controller/library/music_library.dart'
    show
        kMusicFavouritesKey,
        kMusicRecentKey,
        kMusicRecentLimit,
        musicFavouritesProvider,
        musicLibraryMutationSinkProvider,
        musicRecentProvider,
        musicTrackFromJson,
        musicTrackKey,
        musicTrackToJson,
        serializeMusicLibraryWrite;
import 'package:pure_live/modules/music/controller/playback/music_playback_settings.dart'
    show musicPlaybackSettingsProvider;
import 'package:pure_live/modules/music/controller/sync/music_sync_data.dart' show musicSyncTrackFromInfo;

/// The preference the viewer's own playlists are kept under.
const String kMusicPlaylistsKey = 'music.playlists';

/// How many playlists the module keeps.
const int kMusicPlaylistLimit = 100;

final Random _playlistIdRandom = Random.secure();

String _freshPlaylistId() =>
    'pl_${DateTime.now().microsecondsSinceEpoch}_${_playlistIdRandom.nextInt(1 << 32).toRadixString(36)}';

/// One playlist the viewer made: a name and its songs, in order.
@immutable
final class MusicPlaylist {
  /// Creates a playlist.
  const MusicPlaylist({
    required this.id,
    required this.name,
    required this.tracks,
    required this.createdAt,
    this.source,
    this.sourceListId,
    this.position = 0,
    this.locationUpdateTime,
  });

  /// Reads a stored playlist; null when the entry is damaged.
  static MusicPlaylist? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    final createdAt = (json['createdAt'] as num?)?.toInt();
    if (id is! String || id.isEmpty || name is! String || createdAt == null) return null;
    final entries = json['tracks'];
    final locatedAt = (json['locationUpdateTime'] as num?)?.toInt();
    return MusicPlaylist(
      id: id,
      name: name,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt),
      tracks: entries is List ? [for (final entry in entries) ?musicTrackFromJson(entry)] : const [],
      source: json['source'] is String && (json['source'] as String).isNotEmpty ? json['source'] as String : null,
      sourceListId: json['sourceListId'] is String && (json['sourceListId'] as String).isNotEmpty
          ? json['sourceListId'] as String
          : null,
      position: (json['position'] as num?)?.toInt() ?? 0,
      locationUpdateTime: locatedAt == null ? null : DateTime.fromMillisecondsSinceEpoch(locatedAt),
    );
  }

  /// The playlist's id.
  final String id;

  /// The playlist's name.
  final String name;

  /// Its songs, in play order.
  final List<audio.MusicTrack> tracks;

  /// When it was made.
  final DateTime createdAt;

  /// The platform a linked online playlist came from — the reference's
  /// `my_list.source`; null for a purely local list.
  final String? source;

  /// The linked online playlist's id — the reference's `my_list.sourceListId`.
  final String? sourceListId;

  /// The playlist's place among the viewer's lists — the reference's
  /// `my_list.position`.
  final int position;

  /// When the playlist last moved — the reference's
  /// `my_list.locationUpdateTime`.
  final DateTime? locationUpdateTime;

  /// The stored shape.
  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'tracks': [for (final track in tracks) musicTrackToJson(track)],
    if (source != null) 'source': source,
    if (sourceListId != null) 'sourceListId': sourceListId,
    'position': position,
    if (locationUpdateTime != null) 'locationUpdateTime': locationUpdateTime!.millisecondsSinceEpoch,
  };

  /// A copy with selected fields replaced.
  MusicPlaylist copyWith({
    String? name,
    List<audio.MusicTrack>? tracks,
    String? source,
    String? sourceListId,
    int? position,
    DateTime? locationUpdateTime,
    bool clearLink = false,
  }) => MusicPlaylist(
    id: id,
    name: name ?? this.name,
    tracks: tracks ?? this.tracks,
    createdAt: createdAt,
    source: clearLink ? null : (source ?? this.source),
    sourceListId: clearLink ? null : (sourceListId ?? this.sourceListId),
    position: position ?? this.position,
    locationUpdateTime: locationUpdateTime ?? this.locationUpdateTime,
  );
}

/// What an `.lxmc` import changed — the counts the toast reports.
final class MusicLxmcImport {
  /// Creates the report.
  const MusicLxmcImport({required this.added, required this.overwritten, required this.songs});

  /// User lists that joined the viewer's lists.
  final int added;

  /// Existing lists whose songs were replaced.
  final int overwritten;

  /// Songs written across the 试听, 收藏 and user lists.
  final int songs;
}

/// How a playlist can be re-ordered — the reference's 排序.
enum MusicPlaylistSort {
  /// By song title.
  title,

  /// By artist, then title.
  artist,

  /// By album, then title.
  album,

  /// By duration, shortest first; songs with no duration go last.
  duration,

  /// Random order.
  shuffle,
}

/// The viewer's playlists — lx-music's 我的歌单.
///
/// A playlist is local: it stores enough of each song to draw its row and
/// resolve it again, so a list survives a search that found the song. A song
/// already in a list is not added twice; reordering is a move inside it.
final class MusicPlaylistsController extends Notifier<List<MusicPlaylist>> {
  @override
  List<MusicPlaylist> build() {
    final raw = _read();
    if (raw == null || raw.isEmpty) return const [];
    try {
      final json = jsonDecode(raw);
      if (json is! List) return const [];
      return [for (final entry in json) ?MusicPlaylist.fromJson(entry)];
    } on Object {
      return const [];
    }
  }

  /// The playlist with [id], or null.
  MusicPlaylist? find(String id) {
    for (final playlist in state) {
      if (playlist.id == id) return playlist;
    }
    return null;
  }

  /// Makes a playlist called [name]; null when the list is full or the write
  /// fails.
  Future<MusicPlaylist?> create(String name) => serializeMusicLibraryWrite(() async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || state.length >= kMusicPlaylistLimit) return null;
    final playlist = MusicPlaylist(
      id: _freshPlaylistId(),
      name: trimmed,
      tracks: const [],
      createdAt: DateTime.now(),
      position: state.isEmpty ? 0 : [for (final existing in state) existing.position].reduce(_maxOf) + 1,
    );
    return await _save([...state, playlist]) ? playlist : null;
  });

  static int _maxOf(int a, int b) => a > b ? a : b;

  /// Moves a playlist to another place among the viewer's lists — the
  /// reference's `updateUserListPosition`; the moved list's
  /// `locationUpdateTime` marks the rearrangement.
  Future<bool> move(String id, int to) => serializeMusicLibraryWrite(() async {
    final from = state.indexWhere((playlist) => playlist.id == id);
    if (from < 0 || to < 0 || to >= state.length || from == to) return false;
    final reordered = [...state]..removeAt(from);
    final movedAt = DateTime.now();
    reordered.insert(to, state[from].copyWith(position: to, locationUpdateTime: movedAt));
    return await _save([
      for (var i = 0; i < reordered.length; i++)
        if (i == to) reordered[i] else reordered[i].copyWith(position: i),
    ]);
  });

  /// Links a playlist to an online playlist — the reference stores the
  /// platform and its list id on `my_list` so the link survives a restart.
  /// The link is part of what LAN sync reconciles by `locationUpdateTime`,
  /// so the change stamps it like a move does.
  Future<bool> linkSource(String id, {required String source, required String sourceListId}) =>
      serializeMusicLibraryWrite(() async {
        if (find(id) == null) return false;
        return await _save([
          for (final playlist in state)
            if (playlist.id == id)
              playlist.copyWith(source: source, sourceListId: sourceListId, locationUpdateTime: DateTime.now())
            else
              playlist,
        ]);
      });

  /// Unlinks a playlist from its online source; the unlink stamps too.
  Future<bool> unlinkSource(String id) => serializeMusicLibraryWrite(() async {
    if (find(id) == null) return false;
    return await _save([
      for (final playlist in state)
        if (playlist.id == id) playlist.copyWith(clearLink: true, locationUpdateTime: DateTime.now()) else playlist,
    ]);
  });

  /// Renames a playlist; the rename stamps `locationUpdateTime`, so LAN sync
  /// merges it as the newer name instead of resurrecting the old one.
  Future<bool> rename(String id, String name) => serializeMusicLibraryWrite(() async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || find(id) == null) return false;
    return await _save([
      for (final playlist in state)
        if (playlist.id == id) playlist.copyWith(name: trimmed, locationUpdateTime: DateTime.now()) else playlist,
    ]);
  });

  /// Deletes a playlist; its songs stay in the library and the queue.
  Future<bool> delete(String id) => serializeMusicLibraryWrite(() async {
    if (find(id) == null) return false;
    return await _save([
      for (final playlist in state)
        if (playlist.id != id) playlist,
    ]);
  });

  /// Replaces the whole shelf with [playlists] — the sync bridge's
  /// overwrite path; positions follow the input order.
  Future<bool> replaceAll(List<MusicPlaylist> playlists, {bool notify = true}) => serializeMusicLibraryWrite(
    () => _save([for (var i = 0; i < playlists.length; i++) playlists[i].copyWith(position: i)], notify: notify),
  );

  /// Adds [track] to the playlist; false when it is already there or the
  /// playlist is gone.
  Future<bool> addTrack(String id, audio.MusicTrack track) => serializeMusicLibraryWrite(() async {
    final playlist = find(id);
    if (playlist == null || playlist.tracks.contains(track)) return false;
    final tracks = ref.read(musicPlaybackSettingsProvider).addToTop
        ? [track, ...playlist.tracks]
        : [...playlist.tracks, track];
    return await _save([
      for (final item in state)
        if (item.id == id) item.copyWith(tracks: tracks) else item,
    ]);
  });

  /// Adds [tracks] to the playlist in one save; returns how many were new.
  ///
  /// Order follows the input even when new songs go to the top, and songs
  /// already in the list are counted as duplicates rather than added twice.
  Future<int> addTracks(String id, Iterable<audio.MusicTrack> tracks) => serializeMusicLibraryWrite(() async {
    final playlist = find(id);
    if (playlist == null) return 0;
    final existing = playlist.tracks.toSet();
    final seen = <audio.MusicTrack>{};
    final fresh = <audio.MusicTrack>[
      for (final track in tracks)
        if (seen.add(track) && !existing.contains(track)) track,
    ];
    if (fresh.isEmpty) return 0;
    final merged = ref.read(musicPlaybackSettingsProvider).addToTop
        ? [...fresh, ...playlist.tracks]
        : [...playlist.tracks, ...fresh];
    final saved = await _save([
      for (final item in state)
        if (item.id == id) item.copyWith(tracks: merged) else item,
    ]);
    return saved ? fresh.length : 0;
  });

  /// Overwrites the playlist's tracks with [tracks] — the reference's
  /// `overwriteListMusics`, behind a collected list's 更新.
  Future<int> replaceTracks(String id, Iterable<audio.MusicTrack> tracks) => serializeMusicLibraryWrite(() async {
    final playlist = find(id);
    if (playlist == null) return 0;
    final fresh = <audio.MusicTrack>[];
    final seen = <audio.MusicTrack>{};
    for (final track in tracks) {
      if (seen.add(track)) fresh.add(track);
    }
    final saved = await _save([
      for (final item in state)
        if (item.id == id) item.copyWith(tracks: fresh) else item,
    ]);
    return saved ? fresh.length : 0;
  });

  /// The viewer's list collected from [source]'s playlist [sourceListId],
  /// if any — the duplicate check behind a second 收藏.
  MusicPlaylist? findLinked(String source, String sourceListId) {
    for (final playlist in state) {
      if (playlist.source == source && playlist.sourceListId == sourceListId) return playlist;
    }
    return null;
  }

  /// Drops [track] from the playlist.
  Future<bool> removeTrack(String id, audio.MusicTrack track) => serializeMusicLibraryWrite(() async {
    final playlist = find(id);
    if (playlist == null || !playlist.tracks.contains(track)) return false;
    return await _save([
      for (final item in state)
        if (item.id == id)
          item.copyWith(
            tracks: [
              for (final entry in item.tracks)
                if (entry != track) entry,
            ],
          )
        else
          item,
    ]);
  });

  /// Drops every track in [tracks] with one save — the batch form behind a
  /// multi-selection's 移除.
  Future<bool> removeTracks(String id, Iterable<audio.MusicTrack> tracks) => serializeMusicLibraryWrite(() async {
    final removed = tracks.toSet();
    final playlist = find(id);
    if (removed.isEmpty || playlist == null || !playlist.tracks.any(removed.contains)) return false;
    return await _save([
      for (final item in state)
        if (item.id == id)
          item.copyWith(
            tracks: [
              for (final entry in item.tracks)
                if (!removed.contains(entry)) entry,
            ],
          )
        else
          item,
    ]);
  });

  /// Drops the rows at [indexes] — occurrence-addressed, so a list holding
  /// the same song twice can shed one copy without the other.
  Future<bool> removeTracksAt(String id, Iterable<int> indexes) => serializeMusicLibraryWrite(() async {
    final playlist = find(id);
    final drops = indexes.where((index) => index >= 0 && index < (playlist?.tracks.length ?? 0)).toSet();
    if (playlist == null || drops.isEmpty) return false;
    final tracks = [...playlist.tracks];
    // Highest first: a removed row never shifts the positions still ahead.
    drops.toList()
      ..sort((a, b) => b.compareTo(a))
      ..forEach(tracks.removeAt);
    return await _save([
      for (final item in state)
        if (item.id == id) item.copyWith(tracks: tracks) else item,
    ]);
  });

  /// Swaps [from] for [to] where it stands — the reference's manual 换源
  /// inside a list keeps the song's position.
  Future<bool> replaceTrack(String id, audio.MusicTrack from, audio.MusicTrack to) =>
      serializeMusicLibraryWrite(() async {
        final playlist = find(id);
        final fromKey = musicTrackKey(from);
        final toKey = musicTrackKey(to);
        if (playlist == null || !playlist.tracks.any((entry) => musicTrackKey(entry) == fromKey)) {
          return false;
        }
        return await _save([
          for (final item in state)
            if (item.id == id)
              item.copyWith(
                tracks: [
                  for (final entry in item.tracks)
                    if (musicTrackKey(entry) == fromKey) to else if (musicTrackKey(entry) != toKey) entry,
                ],
              )
            else
              item,
        ]);
      });

  /// Moves a song inside the playlist.
  Future<bool> moveTrack(String id, int from, int to) => serializeMusicLibraryWrite(() async {
    final playlist = find(id);
    if (playlist == null || from < 0 || from >= playlist.tracks.length) return false;
    final destination = to.clamp(0, playlist.tracks.length - 1);
    if (from == destination) return false;
    final tracks = [...playlist.tracks];
    final track = tracks.removeAt(from);
    tracks.insert(destination, track);
    return await _save([
      for (final item in state)
        if (item.id == id) item.copyWith(tracks: tracks) else item,
    ]);
  });

  /// Moves the chosen songs to the 1-based [position] the reference's
  /// 调整位置 dialog asks for: the songs come out in their order and go
  /// back in at the spot, everything else keeps its place.
  Future<bool> moveTracksTo(String id, Iterable<audio.MusicTrack> tracks, int position) =>
      serializeMusicLibraryWrite(() async {
        final playlist = find(id);
        if (playlist == null || tracks.isEmpty) return false;
        final moving = tracks.toSet();
        final rest = [
          for (final track in playlist.tracks)
            if (!moving.contains(track)) track,
        ];
        rest.insertAll(position.clamp(1, rest.length + 1) - 1, [
          for (final track in playlist.tracks)
            if (moving.contains(track)) track,
        ]);
        return await _save([
          for (final item in state)
            if (item.id == id) item.copyWith(tracks: rest) else item,
        ]);
      });

  /// The reference's moveListMusics: the songs join [toId] — deduped,
  /// positioned by the addToTop preference — and leave [fromId].
  Future<int> moveTracks(String fromId, String toId, Iterable<audio.MusicTrack> tracks) =>
      serializeMusicLibraryWrite(() async {
        final from = find(fromId);
        final to = find(toId);
        if (fromId == toId || from == null || to == null) return 0;
        final moving = tracks.toSet();
        if (moving.isEmpty) return 0;
        final existing = to.tracks.toSet();
        final fresh = <audio.MusicTrack>[
          for (final track in moving)
            if (existing.add(track)) track,
        ];
        if (fresh.isEmpty && !from.tracks.any(moving.contains)) return 0;
        final merged = ref.read(musicPlaybackSettingsProvider).addToTop
            ? [...fresh, ...to.tracks]
            : [...to.tracks, ...fresh];
        final saved = await _save([
          for (final playlist in state)
            if (playlist.id == fromId)
              playlist.copyWith(
                tracks: [
                  for (final track in playlist.tracks)
                    if (!moving.contains(track)) track,
                ],
              )
            else if (playlist.id == toId)
              playlist.copyWith(tracks: merged)
            else
              playlist,
        ]);
        return saved ? fresh.length : 0;
      });

  /// Sorts a playlist in place.
  Future<bool> sortTracks(String id, MusicPlaylistSort by) => serializeMusicLibraryWrite(() async {
    final playlist = find(id);
    if (playlist == null || playlist.tracks.length < 2) return false;
    final tracks = [...playlist.tracks];

    switch (by) {
      case MusicPlaylistSort.title:
        tracks.sort(_titleOf);
      case MusicPlaylistSort.artist:
        tracks.sort((a, b) {
          final byArtist = a.artist.toLowerCase().compareTo(b.artist.toLowerCase());

          return byArtist != 0 ? byArtist : _titleOf(a, b);
        });
      case MusicPlaylistSort.album:
        tracks.sort((a, b) {
          final byAlbum = a.album.toLowerCase().compareTo(b.album.toLowerCase());

          return byAlbum != 0 ? byAlbum : _titleOf(a, b);
        });
      case MusicPlaylistSort.duration:
        tracks.sort((a, b) {
          final left = a.duration;
          final right = b.duration;

          if (left == null && right == null) return _titleOf(a, b);
          if (left == null) return 1;
          if (right == null) return -1;

          return left.compareTo(right);
        });
      case MusicPlaylistSort.shuffle:
        tracks.shuffle();
    }

    return await _save([
      for (final item in state)
        if (item.id == id) item.copyWith(tracks: tracks) else item,
    ]);
  });

  static int _titleOf(audio.MusicTrack a, audio.MusicTrack b) => a.title.toLowerCase().compareTo(b.title.toLowerCase());

  /// Empties a playlist without deleting it.
  Future<bool> clear(String id) => serializeMusicLibraryWrite(() async {
    final playlist = find(id);
    if (playlist == null || playlist.tracks.isEmpty) return false;
    return await _save([
      for (final item in state)
        if (item.id == id) item.copyWith(tracks: const []) else item,
    ]);
  });

  /// Writes [playlist] into [directory] as a JSON file; returns its path.
  ///
  /// The shape is the store's own: a name and the tracks the module can
  /// resolve again, so a list moves between installs without a platform
  /// login. The reference's 导出歌单.
  Future<String> exportToDirectory(MusicPlaylist playlist, String directory) async {
    final safe = audio.MusicDownloadRequest.sanitizeFileName(playlist.name);
    // Joined, not interpolated: a hand-typed Windows directory carrying `\`
    // or a trailing slash must not depend on which separator it arrived with.
    final file = File(p.join(directory, '${safe.isEmpty ? playlist.id : safe}.json'));

    await file.writeAsString(
      jsonEncode({
        'name': playlist.name,
        'tracks': [for (final track in playlist.tracks) musicTrackToJson(track)],
      }),
      flush: true,
    );

    return file.path;
  }

  /// Writes every playlist to [path] as the reference's 导出歌单为文本: one
  /// `name  singer  album` line per song, lists separated by a blank line.
  /// Returns the path written.
  Future<String> exportToTextFile(String path) async {
    final body = _exportBlocks((track) => '${track.title}  ${track.artist}  ${track.album}');
    await File(path).writeAsString('\uFEFF$body', flush: true);
    return path;
  }

  /// Writes every playlist to [path] as the reference's 导出歌单为CSV: a
  /// localized header row, then `name,singer,album` rows with quotes escaped.
  /// Returns the path written.
  Future<String> exportToCsvFile(String path, {required String header}) async {
    final body = _exportBlocks(
      (track) => '${_csvEscape(track.title)},${_csvEscape(track.artist)},${_csvEscape(track.album)}',
    );
    await File(path).writeAsString('\uFEFF$header$body', flush: true);
    return path;
  }

  /// Every playlist's rows, lists separated by a blank line — the reference
  /// exports all lists into one file.
  String _exportBlocks(String Function(audio.MusicTrack track) rowOf) => [
    for (final playlist in state) [for (final track in playlist.tracks) rowOf(track)].join('\n'),
  ].join('\n\n');

  /// Writes one file per playlist into [directory] — the reference's un-merged
  /// export, `lx_list_<name>.txt`-style names.
  Future<void> exportToTextDirectory(String directory) =>
      _exportPerList(directory, 'txt', (track) => '${track.title}  ${track.artist}  ${track.album}');

  /// Writes one CSV file per playlist into [directory], each with [header].
  Future<void> exportToCsvDirectory(String directory, {required String header}) => _exportPerList(
    directory,
    'csv',
    (track) => '${_csvEscape(track.title)},${_csvEscape(track.artist)},${_csvEscape(track.album)}',
    header: header,
  );

  Future<void> _exportPerList(
    String directory,
    String extension,
    String Function(audio.MusicTrack track) rowOf, {
    String? header,
  }) async {
    final used = <String>{};
    for (final playlist in state) {
      final safe = audio.MusicDownloadRequest.sanitizeFileName(playlist.name);
      final name = safe.isEmpty ? playlist.id : safe;
      // Two lists can sanitize to one file name (cleaned characters, a
      // shared base); the import direction's suffix rule mirrored here, so
      // the second file does not silently overwrite the first.
      var candidate = name;
      var suffix = 2;
      while (!used.add(candidate)) {
        candidate = '$name (${suffix++})';
      }
      final rows = [for (final track in playlist.tracks) rowOf(track)].join('\n');
      await File(p.join(directory, 'lx_list_$candidate.$extension'))
          .writeAsString('\uFEFF${header ?? ''}$rows', flush: true);
    }
  }

  /// [value] with CSV quoting applied — a quote doubles, and any field
  /// carrying a comma, a quote or a line break wraps in quotes: a bare quote
  /// or an embedded line break outside quotes desyncs every following
  /// column of the row.
  static String _csvEscape(String value) {
    final escaped = value.replaceAll('"', '""');
    final needsQuotes =
        escaped.contains(',') || escaped.contains('"') || escaped.contains('\n') || escaped.contains('\r');
    return needsQuotes ? '"$escaped"' : escaped;
  }

  /// Imports a file written by [exportToDirectory]; null when it cannot be
  /// read or holds no songs. A plain array of tracks is accepted too, which is
  /// what a hand-written list looks like.
  ///
  /// The list always lands as a new playlist; an existing name gets a suffix
  /// rather than being overwritten.
  Future<MusicPlaylist?> importFromFile(String path) => serializeMusicLibraryWrite(() async {
    try {
      final json = jsonDecode(await File(path).readAsString());
      final String name;
      final Object? entries;

      if (json is Map) {
        name = (json['name'] as String?)?.trim() ?? '';
        entries = json['tracks'];
      } else if (json is List) {
        name = '';
        entries = json;
      } else {
        return null;
      }

      if (entries is! List || state.length >= kMusicPlaylistLimit) return null;

      final tracks = [for (final entry in entries) ?musicTrackFromJson(entry)];

      if (tracks.isEmpty) return null;

      final base = name.isNotEmpty ? name : _nameOf(path);
      final playlist = MusicPlaylist(
        id: _freshPlaylistId(),
        name: _uniqueName(base.isEmpty ? t.music.playlistImportDefaultName : base),
        tracks: tracks,
        createdAt: DateTime.now(),
      );

      final saved = await _save([...state, playlist]);

      return saved ? playlist : null;
    } on Object {
      return null;
    }
  });

  /// Imports the reference's `.lxmc` list backup — the gzip container
  /// `saveLxConfigFile` writes, holding `playList_v2` data or the playlist
  /// section of an `allData_v2` backup (a `.json` copy of either works too).
  ///
  /// The merge rules are the reference's `importNewListData`: a user list
  /// whose id already exists has its songs replaced; an unknown list joins
  /// with its link and position time; the 试听 and 收藏 lists are replaced
  /// wholesale. Null when the file is not one of those shapes.
  Future<MusicLxmcImport?> importLxmcFile(String path) => serializeMusicLibraryWrite(() async {
    Object? json;
    try {
      final bytes = await File(path).readAsBytes();
      final text = path.toLowerCase().endsWith('.json') ? utf8.decode(bytes) : utf8.decode(gzip.decode(bytes));
      json = jsonDecode(text);
      // v1.14.0 shipped backups serialized twice; unwrap the second layer.
      if (json is String) json = jsonDecode(json);
    } on Object {
      return null;
    }
    final data = switch (json) {
      {'type': 'playList_v2', 'data': final Object? lists} => lists,
      {'type': 'allData_v2', 'playList': final Object? lists} => lists,
      _ => null,
    };
    if (data is! Map) return null;
    final defaultList = data['defaultList'];
    final loveList = data['loveList'];
    final userList = data['userList'];
    if (defaultList is! List || loveList is! List || userList is! List) return null;

    final recent = _lxmcTracksStrict(defaultList);
    final favourites = _lxmcTracksStrict(loveList);
    if (recent == null || favourites == null) return null;
    var added = 0;
    var overwritten = 0;
    var songs = recent.length + favourites.length;
    final result = [...state];
    final previousPlaylists = state;

    for (final entry in userList) {
      if (entry is! Map || entry['id'] is! String || (entry['id'] as String).isEmpty || entry['name'] is! String) {
        return null;
      }
      final tracks = _lxmcTracksStrict(entry['list']);
      if (tracks == null) return null;
      final id = entry['id'] as String;
      final locatedAt = entry['locationUpdateTime'] is int
          ? DateTime.fromMillisecondsSinceEpoch(entry['locationUpdateTime'] as int)
          : null;
      final index = result.indexWhere((playlist) => playlist.id == id);
      if (index >= 0) {
        result[index] = result[index].copyWith(tracks: tracks, locationUpdateTime: locatedAt);
        overwritten++;
      } else {
        if (result.length >= kMusicPlaylistLimit) continue;
        result.add(
          MusicPlaylist(
            id: id,
            name: entry['name'] as String,
            tracks: tracks,
            createdAt: DateTime.now(),
            source: entry['source'] is String ? entry['source'] as String? : null,
            sourceListId: entry['sourceListId'] is String ? entry['sourceListId'] as String? : null,
            position: result.isEmpty ? 0 : [for (final existing in result) existing.position].reduce(_maxOf) + 1,
            locationUpdateTime: locatedAt,
          ),
        );
        added++;
      }
      songs += tracks.length;
    }

    final saved = await _replaceMusicLibraryLists(
      ref,
      recent: recent,
      favourites: favourites,
      playlists: result,
      notify: false,
      replacePlaylists: (next) {
        if (identical(state, previousPlaylists)) state = next;
      },
    );
    if (!saved) return null;
    ref.read(musicLibraryMutationSinkProvider.notifier).notify();
    return MusicLxmcImport(added: added, overwritten: overwritten, songs: songs);
  });

  List<audio.MusicTrack>? _lxmcTracksStrict(Object? json) {
    if (json is! List) return null;
    final tracks = <audio.MusicTrack>[];
    for (final entry in json) {
      final track = musicSyncTrackFromInfo(entry);
      if (track == null) return null;
      tracks.add(track);
    }
    return tracks;
  }

  /// [base], or [base] with the first free ` (n)` suffix.
  String _uniqueName(String base) {
    final names = {for (final playlist in state) playlist.name};
    if (!names.contains(base)) return base;

    for (var index = 2; ; index++) {
      final candidate = '$base ($index)';
      if (!names.contains(candidate)) return candidate;
    }
  }

  String _nameOf(String path) {
    final separator = path.lastIndexOf(RegExp(r'[\\/]'));
    final fileName = separator >= 0 ? path.substring(separator + 1) : path;
    final dot = fileName.lastIndexOf('.');

    return dot > 0 ? fileName.substring(0, dot) : fileName;
  }

  static String? _read() {
    try {
      return StoragePrefs.getString(kMusicPlaylistsKey);
    } on Object {
      return null;
    }
  }

  void replaceIfUnchanged(List<MusicPlaylist> playlists, {required List<MusicPlaylist> previous}) {
    if (identical(state, previous)) state = playlists;
  }

  Future<bool> _save(List<MusicPlaylist> playlists, {bool notify = true}) async {
    try {
      final saved = await StoragePrefs.setString(
        kMusicPlaylistsKey,
        jsonEncode([for (final playlist in playlists) playlist.toJson()]),
      );
      if (!saved) return false;
    } on Object {
      return false;
    }
    state = playlists;
    if (notify) ref.read(musicLibraryMutationSinkProvider.notifier).notify();
    return true;
  }
}

/// The viewer's playlists.
final musicPlaylistsProvider = NotifierProvider<MusicPlaylistsController, List<MusicPlaylist>>(
  MusicPlaylistsController.new,
);

Future<bool> replaceMusicLibraryLists(
  Ref ref, {
  required List<audio.MusicTrack> recent,
  required List<audio.MusicTrack> favourites,
  required List<MusicPlaylist> playlists,
  bool notify = true,
}) => serializeMusicLibraryWrite(
  () => _replaceMusicLibraryLists(
    ref,
    recent: recent,
    favourites: favourites,
    playlists: playlists,
    notify: notify,
    replacePlaylists: (next) {
      final controller = ref.read(musicPlaylistsProvider.notifier);
      final previous = ref.read(musicPlaylistsProvider);
      controller.replaceIfUnchanged(next, previous: previous);
    },
  ),
);

Future<bool> _replaceMusicLibraryLists(
  Ref ref, {
  required List<audio.MusicTrack> recent,
  required List<audio.MusicTrack> favourites,
  required List<MusicPlaylist> playlists,
  required void Function(List<MusicPlaylist>) replacePlaylists,
  bool notify = true,
}) async {
  final recentController = ref.read(musicRecentProvider.notifier);
  final favouritesController = ref.read(musicFavouritesProvider.notifier);
  final previousRecent = ref.read(musicRecentProvider);
  final previousFavourites = ref.read(musicFavouritesProvider);
  final nextRecent = recent.take(kMusicRecentLimit).toList();
  final nextPlaylists = [for (var i = 0; i < playlists.length; i++) playlists[i].copyWith(position: i)];
  try {
    await StoragePrefs.setPrefs(<String, Object>{
      kMusicRecentKey: jsonEncode([for (final track in nextRecent) musicTrackToJson(track)]),
      kMusicFavouritesKey: jsonEncode([for (final track in favourites) musicTrackToJson(track)]),
      kMusicPlaylistsKey: jsonEncode([for (final playlist in nextPlaylists) playlist.toJson()]),
    });
  } on Object {
    return false;
  }
  recentController.replaceIfUnchanged(nextRecent, previous: previousRecent);
  favouritesController.replaceIfUnchanged(favourites, previous: previousFavourites);
  replacePlaylists(nextPlaylists);
  if (notify) ref.read(musicLibraryMutationSinkProvider.notifier).notify();
  return true;
}

final RegExp _titleVariantRxp = RegExp('[(（].+[)）]');
final RegExp _titlePunctRxp = RegExp("[\\s'.,，&\"、()（）`~\\-<>|/\\]\\[]");
final RegExp _titleGapRxp = RegExp(r'\s+');

/// The reference's duplicate filter: titles compare after dropping a trailing
/// parenthesized variant (Live/Explicit…), punctuation and spaces; a title
/// that reduces to nothing falls back to its whitespace-stripped form.
String _duplicateTitleKey(String title) {
  final lowered = title.toLowerCase();
  var key = lowered.replaceAll(_titleVariantRxp, '').replaceAll(_titlePunctRxp, '');
  if (key.isEmpty) key = lowered.replaceAll(_titleGapRxp, '');
  return key;
}

/// Groups tracks whose normalized titles collide — the reference's
/// filterDuplicateMusic. Only groups of two or more come back, ordered by
/// group key; tracks keep their original order inside a group.
List<List<audio.MusicTrack>> duplicateTrackGroups(List<audio.MusicTrack> tracks) {
  final groups = <String, List<audio.MusicTrack>>{};
  for (final track in tracks) {
    groups.putIfAbsent(_duplicateTitleKey(track.title), () => []).add(track);
  }
  final keys = [
    for (final entry in groups.entries)
      if (entry.value.length > 1) entry.key,
  ]..sort();
  return [for (final key in keys) groups[key]!];
}

/// lx-music's `similar`: one minus the normalized edit distance, the rank
/// in-list search and merged 'all' answers sort by.
double musicTextSimilarity(String left, String right) {
  var a = left;
  var b = right;
  if (a.isEmpty || b.isEmpty) return 0;
  if (a.length > b.length) (a, b) = (b, a);
  final bl = b.length;
  final row = List<int>.generate(bl + 1, (index) => index);
  for (var i = 1; i <= a.length; i++) {
    var top = row[0];
    row[0] += 1;
    final ai = a.codeUnitAt(i - 1);
    for (var j = 1; j <= bl; j++) {
      final tmp = min(min(row[j] + 1, row[j - 1] + 1), top + (ai == b.codeUnitAt(j - 1) ? 0 : 1));
      top = row[j];
      row[j] = tmp;
    }
  }
  return 1 - row[bl] / bl;
}

/// The reference's searchListMusic: containment hits on title, artist then
/// album keep list order per tier; what is left matches as a character
/// subsequence over title+artist+album, ranked by similarity. Returns the
/// original indexes in answer order.
List<int> searchPlaylistTrackIndexes(List<audio.MusicTrack> tracks, String query) {
  final text = query.toLowerCase();
  final titleHits = <int>[];
  final artistHits = <int>[];
  final albumHits = <int>[];
  final rest = <int>[];
  for (var i = 0; i < tracks.length; i++) {
    final track = tracks[i];
    if (track.title.toLowerCase().contains(text)) {
      titleHits.add(i);
    } else if (track.artist.toLowerCase().contains(text)) {
      artistHits.add(i);
    } else if (track.album.toLowerCase().contains(text)) {
      albumHits.add(i);
    } else {
      rest.add(i);
    }
  }
  final pattern = RegExp("${[for (final char in text.split('')) RegExp.escape(char)].join('.*')}.*");
  final ranked = <(double, int)>[];
  for (final i in rest) {
    final track = tracks[i];
    final blob = '${track.title}${track.artist}${track.album}'.toLowerCase();
    if (pattern.hasMatch(blob)) ranked.add((musicTextSimilarity(text, blob), i));
  }
  ranked.sort((a, b) => b.$1.compareTo(a.$1));
  return [
    ...titleHits,
    ...artistHits,
    ...albumHits,
    ...[for (final entry in ranked) entry.$2],
  ];
}
