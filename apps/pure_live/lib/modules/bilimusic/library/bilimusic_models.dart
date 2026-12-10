import 'package:flutter/foundation.dart' show immutable;

/// One playable line of the BiliMusic library: a Bilibili archive's part
/// (usually the only one), addressed the way the station's play endpoint
/// addresses it — a bvid and a cid — with the words a library row shows.
///
/// The identity is the pair, not the title: two archives may share a name,
/// and one archive's parts must stay distinct songs. The [key] carries the
/// pair so a playlist, a queue and a play record agree on what "the same
/// song" means.
@immutable
final class BiliSong {
  const BiliSong({
    required this.bvid,
    required this.cid,
    required this.title,
    this.partIndex = 1,
    this.partCount = 1,
    this.up = '',
    this.cover = '',
    this.durationMs = 0,
  });

  BiliSong.fromJson(Map<String, Object?> json)
    : this(
        bvid: json['bvid'] as String? ?? '',
        cid: json['cid'] as int? ?? 0,
        partIndex: json['partIndex'] as int? ?? 1,
        partCount: json['partCount'] as int? ?? 1,
        title: json['title'] as String? ?? '',
        up: json['up'] as String? ?? '',
        cover: json['cover'] as String? ?? '',
        durationMs: json['durationMs'] as int? ?? 0,
      );

  /// Parses a stored songs array one row at a time: a corrupt song drops
  /// itself, not the playlist (or the restored queue) it rode in on — the
  /// shelf's `_rowOf` keeps rows apart, this keeps the songs inside one row
  /// apart the same way (a mis-typed field must not read as an emptied shelf).
  static List<BiliSong> rowsOf(Object? raw) {
    if (raw is! List) return const [];
    final songs = <BiliSong>[];
    for (final song in raw) {
      if (song is! Map) continue;
      try {
        songs.add(BiliSong.fromJson(Map<String, Object?>.from(song)));
      } on Object {
        // The row is skipped.
      }
    }
    return songs;
  }

  /// The archive's bvid.
  final String bvid;

  /// The part's cid, which the play endpoint answers for.
  final int cid;

  /// The part's 1-based place in its archive.
  final int partIndex;

  /// How many parts the archive has, so `P2/4` reads when it matters.
  final int partCount;

  /// The name a row shows: the archive's title, plus `P<n>` when several
  /// parts exist.
  final String title;

  /// The uploader's name.
  final String up;

  /// The cover's address.
  final String cover;

  /// The part's length, when the search or the detail named one.
  final int durationMs;

  /// The pair as one string — the song's identity everywhere.
  String get key => '$bvid:$cid';

  /// The row's name: `P2 · 后半` when the archive has several parts.
  String get displayTitle => partCount > 1 ? 'P$partIndex · $title' : title;

  Map<String, Object?> toJson() => {
    'bvid': bvid,
    'cid': cid,
    'partIndex': partIndex,
    'partCount': partCount,
    'title': title,
    'up': up,
    'cover': cover,
    'durationMs': durationMs,
  };

  @override
  bool operator ==(Object other) => other is BiliSong && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// A user-kept list of songs: 我喜欢的 first by convention, the viewer's own
/// creations after it.
final class BiliPlaylist {
  const BiliPlaylist({required this.id, required this.name, required this.songs});

  BiliPlaylist.fromJson(Map<String, Object?> json)
    : this(id: json['id'] as String? ?? '', name: json['name'] as String? ?? '', songs: BiliSong.rowsOf(json['songs']));

  /// The stable id (`favorite` is the built-in 我喜欢的).
  final String id;

  /// The name the rail shows.
  final String name;

  /// The songs, in the viewer's own order.
  final List<BiliSong> songs;

  /// Where [song] sits, or -1.
  int indexOf(BiliSong song) => songs.indexWhere((entry) => entry.key == song.key);

  /// A copy with the named fields replaced.
  BiliPlaylist copyWith({String? name, List<BiliSong>? songs}) =>
      BiliPlaylist(id: id, name: name ?? this.name, songs: songs ?? this.songs);

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'songs': [for (final song in songs) song.toJson()],
  };
}

/// One line of the recent plays: the song, where it stopped, and when.
final class BiliRecord {
  const BiliRecord({required this.song, required this.positionMs, required this.atMs});

  BiliRecord.fromJson(Map<String, Object?> json)
    : this(
        song: BiliSong.fromJson(Map<String, Object?>.from(json['song'] as Map? ?? const {})),
        positionMs: json['positionMs'] as int? ?? 0,
        atMs: json['atMs'] as int? ?? 0,
      );

  final BiliSong song;

  /// Where the last listen stopped — the resume point.
  final int positionMs;

  /// When it was last played (epoch milliseconds).
  final int atMs;

  Map<String, Object?> toJson() => {'song': song.toJson(), 'positionMs': positionMs, 'atMs': atMs};
}

/// The persisted library: the built-in 我喜欢的, the viewer's own playlists
/// and the recent plays, newest first.
final class BiliMusicLibrary {
  const BiliMusicLibrary({
    this.favorite = const BiliPlaylist(id: kFavoritePlaylistId, name: '', songs: []),
    this.playlists = const [],
    this.records = const [],
  });

  BiliMusicLibrary.fromJson(Map<String, Object?> json)
    : this(
        // The built-in shelf reads through the same per-row guard: a corrupt
        // favorite line falling to the document's outer catch would reset
        // the whole library — playlists and records with it.
        favorite:
            _rowOf(json['favorite'], BiliPlaylist.fromJson) ??
            const BiliPlaylist(id: kFavoritePlaylistId, name: '', songs: []),
        // One corrupt row drops itself, not the whole shelf: a playlist or
        // record with a mis-typed field must not read as an emptied library.
        // The shelf keys themselves get the same `is List` gate the songs
        // array's rowsOf keeps — a cell that is not a list (a cross-version
        // writer, a damaged document) must not throw past the per-row guards
        // into the document-level catch and read as an emptied shelf (the
        // queue's `_restoredQueue` rule).
        playlists: [
          if (json['playlists'] is List)
            for (final playlist in json['playlists']! as List) ?_rowOf(playlist, BiliPlaylist.fromJson),
        ],
        records: [
          if (json['records'] is List)
            for (final record in json['records']! as List) ?_rowOf(record, BiliRecord.fromJson),
        ].take(kBiliRecordRestoreCap).toList(),
      );

  /// Parses one document row, answering null when the row cannot survive its
  /// own read — the shelf keeps its other rows instead of the whole write.
  static T? _rowOf<T>(Object? row, T Function(Map<String, Object?>) parse) {
    if (row is! Map) return null;
    try {
      return parse(Map<String, Object?>.from(row));
    } on Object {
      return null;
    }
  }

  /// The built-in 我喜欢的 playlist's id.
  static const String kFavoritePlaylistId = 'favorite';

  /// The restore-only ceiling on a read-back records list. The writer keeps
  /// its own `kBiliRecordCap` fresh on every row, but a document from an
  /// older writer or a restored backup can carry more rows than the sheet
  /// should hold — the trim lives here at the read, not in the session's
  /// own list (the queue's restore-cap rule).
  static const int kBiliRecordRestoreCap = 100;

  final BiliPlaylist favorite;

  /// The viewer's own playlists, in creation order.
  final List<BiliPlaylist> playlists;

  /// The recent plays, newest first, capped by the writer.
  final List<BiliRecord> records;

  /// Every playlist, 我喜欢的 leading.
  List<BiliPlaylist> get all => [favorite, ...playlists];

  /// The playlist [id] names, or null.
  BiliPlaylist? playlistOf(String id) {
    for (final playlist in all) {
      if (playlist.id == id) return playlist;
    }
    return null;
  }

  /// Whether [song] sits in 我喜欢的 — the heart's own state.
  bool isFavorite(BiliSong song) => favorite.indexOf(song) >= 0;

  /// A copy with the named fields replaced.
  BiliMusicLibrary copyWith({BiliPlaylist? favorite, List<BiliPlaylist>? playlists, List<BiliRecord>? records}) =>
      BiliMusicLibrary(
        favorite: favorite ?? this.favorite,
        playlists: playlists ?? this.playlists,
        records: records ?? this.records,
      );

  Map<String, Object?> toJson() => {
    'favorite': favorite.toJson(),
    'playlists': [for (final playlist in playlists) playlist.toJson()],
    'records': [for (final record in records) record.toJson()],
  };
}
