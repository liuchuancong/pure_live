import 'package:flutter/foundation.dart' show immutable;

int _intOf(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num && value.isFinite) return value.toInt();
  return int.tryParse('${value ?? ''}') ?? fallback;
}

/// One playable line of the BiliMusic library: a Bilibili archive's part
/// addressed by bvid + cid, with a tolerant identity that also recognizes an
/// unresolved (`cid == 0`) placeholder of the same part as the same song.
@immutable
final class BiliSong {
  const BiliSong({
    required this.bvid,
    required this.cid,
    required this.title,
    this.partIndex = 1,
    this.partCount = 1,
    this.archiveTitle = '',
    this.up = '',
    this.cover = '',
    this.durationMs = 0,
    this.aid = 0,
    this.upMid = 0,
  });

  BiliSong.fromJson(Map<String, Object?> json)
    : this(
        bvid: json['bvid'] as String? ?? '',
        cid: _intOf(json['cid']),
        partIndex: _intOf(json['partIndex'], 1).clamp(1, 1 << 20),
        partCount: _intOf(json['partCount'], 1).clamp(1, 1 << 20),
        title: json['title'] as String? ?? '',
        archiveTitle: json['archiveTitle'] as String? ?? '',
        up: json['up'] as String? ?? '',
        cover: json['cover'] as String? ?? '',
        durationMs: _intOf(json['durationMs']).clamp(0, 1 << 40),
        aid: _intOf(json['aid']).clamp(0, 1 << 50),
        upMid: _intOf(json['upMid']).clamp(0, 1 << 50),
      );

  /// Parses a stored songs array one row at a time: a corrupt song drops
  /// itself, not the playlist it rode in on.
  static List<BiliSong> rowsOf(Object? raw) {
    if (raw is! List) return const [];
    final songs = <BiliSong>[];
    for (final song in raw) {
      if (song is! Map) continue;
      try {
        songs.add(BiliSong.fromJson(Map<String, Object?>.from(song)));
      } on Object {
        // Skip this row only.
      }
    }
    return songs;
  }

  final String bvid;

  /// The part's cid; 0 until a detail lookup resolves the part.
  final int cid;

  /// The part's 1-based place in its archive.
  final int partIndex;
  final int partCount;

  /// The part's own title (single part: the archive's title).
  final String title;

  /// The archive's main title when [title] names a part; empty on legacy rows.
  final String archiveTitle;

  final String up;
  final String cover;
  final int durationMs;
  final int aid;
  final int upMid;

  /// Exact resolved key when [cid] is known, part-scoped placeholder key before.
  String get key => cid > 0 ? '$bvid:$cid' : '$bvid:0:p$partIndex';

  /// The name a row shows without repeating `P2 · 主标题 · P2` three times.
  String get displayTitle {
    final clean = title.trim();
    final main = archiveTitle.trim();
    final base = clean.isNotEmpty ? clean : (main.isNotEmpty ? main : bvid);
    if (partCount > 1 && base == main) return 'P$partIndex · $base';
    return base;
  }

  BiliSong copyWith({
    String? bvid,
    int? cid,
    int? partIndex,
    int? partCount,
    String? title,
    String? archiveTitle,
    String? up,
    String? cover,
    int? durationMs,
    int? aid,
    int? upMid,
  }) => BiliSong(
    bvid: bvid ?? this.bvid,
    cid: cid ?? this.cid,
    partIndex: partIndex ?? this.partIndex,
    partCount: partCount ?? this.partCount,
    title: title ?? this.title,
    archiveTitle: archiveTitle ?? this.archiveTitle,
    up: up ?? this.up,
    cover: cover ?? this.cover,
    durationMs: durationMs ?? this.durationMs,
    aid: aid ?? this.aid,
    upMid: upMid ?? this.upMid,
  );

  Map<String, Object?> toJson() => {
    'bvid': bvid,
    'cid': cid,
    'partIndex': partIndex,
    'partCount': partCount,
    'title': title,
    if (archiveTitle.isNotEmpty) 'archiveTitle': archiveTitle,
    'up': up,
    'cover': cover,
    'durationMs': durationMs,
    if (aid > 0) 'aid': aid,
    if (upMid > 0) 'upMid': upMid,
  };

  @override
  bool operator ==(Object other) => other is BiliSong && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// The normalized identity key: `bvid:cid` once resolved, `bvid:0:p<partIndex>`
/// before resolution so two unresolved parts never collapse into one row.
String biliTrackKey(BiliSong song) => song.key;

/// Whether two rows name the same audio part: matching cid when both are
/// resolved, otherwise matching part position on the same archive.
bool biliSongMatches(BiliSong a, BiliSong b) {
  if (a.bvid.isEmpty || a.bvid != b.bvid) return false;
  if (a.cid > 0 && b.cid > 0) return a.cid == b.cid;
  return a.partIndex == b.partIndex;
}

/// Merges two spellings of the same song, preferring the resolved `cid > 0`
/// record and filling any blank metadata from the other row.
BiliSong mergeBiliSong(BiliSong a, BiliSong b) {
  final primary = a.cid > 0 && b.cid <= 0
      ? a
      : b.cid > 0 && a.cid <= 0
      ? b
      : a;
  final secondary = identical(primary, a) ? b : a;
  return primary.copyWith(
    partCount: primary.partCount > 1 ? primary.partCount : secondary.partCount,
    archiveTitle: primary.archiveTitle.isNotEmpty ? primary.archiveTitle : secondary.archiveTitle,
    up: primary.up.isNotEmpty ? primary.up : secondary.up,
    cover: primary.cover.isNotEmpty ? primary.cover : secondary.cover,
    durationMs: primary.durationMs > 0 ? primary.durationMs : secondary.durationMs,
    aid: primary.aid > 0 ? primary.aid : secondary.aid,
    upMid: primary.upMid > 0 ? primary.upMid : secondary.upMid,
  );
}

/// Order-preserving dedupe by [biliSongMatches], upgrading placeholders in place.
List<BiliSong> dedupeBiliSongs(Iterable<BiliSong> songs) {
  final out = <BiliSong>[];
  for (final song in songs) {
    if (song.bvid.isEmpty) continue;
    final at = out.indexWhere((entry) => biliSongMatches(entry, song));
    if (at < 0) {
      out.add(song);
    } else {
      out[at] = mergeBiliSong(out[at], song);
    }
  }
  return out;
}

/// Normalizes recent plays on read: merges `cid:0` placeholders with resolved
/// records, keeps the newest stop time and sorts newest first.
List<BiliRecord> dedupeBiliRecords(Iterable<BiliRecord> records) {
  final out = <BiliRecord>[];
  for (final record in records) {
    if (record.song.bvid.isEmpty) continue;
    final at = out.indexWhere((entry) => biliSongMatches(entry.song, record.song));
    if (at < 0) {
      out.add(record);
      continue;
    }
    final held = out[at];
    final latest = record.atMs >= held.atMs ? record : held;
    out[at] = BiliRecord(
      song: mergeBiliSong(held.song, record.song),
      positionMs: latest.positionMs,
      atMs: latest.atMs > record.atMs ? latest.atMs : record.atMs,
    );
  }
  out.sort((a, b) => b.atMs.compareTo(a.atMs));
  return out;
}

/// A user-kept list of songs: 我喜欢的 first by convention, the viewer's own
/// creations after it.
final class BiliPlaylist {
  const BiliPlaylist({required this.id, required this.name, required this.songs});

  BiliPlaylist.fromJson(Map<String, Object?> json)
    : this(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        songs: dedupeBiliSongs(BiliSong.rowsOf(json['songs'])),
      );

  final String id;
  final String name;
  final List<BiliSong> songs;

  /// Where [song] sits by normalized part identity, or -1.
  int indexOf(BiliSong song) => songs.indexWhere((entry) => biliSongMatches(entry, song));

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
        positionMs: _intOf(json['positionMs']).clamp(0, 1 << 40),
        atMs: _intOf(json['atMs']).clamp(0, 1 << 62),
      );

  final BiliSong song;
  final int positionMs;
  final int atMs;

  Map<String, Object?> toJson() => {'song': song.toJson(), 'positionMs': positionMs, 'atMs': atMs};
}

/// The persisted library: 我喜欢的, the viewer's own playlists and the recent
/// plays, newest first. Stored lists are normalized on read so legacy `cid:0`
/// rows merge with their resolved counterparts without dropping user songs.
final class BiliMusicLibrary {
  const BiliMusicLibrary({
    this.favorite = const BiliPlaylist(id: kFavoritePlaylistId, name: '', songs: []),
    this.playlists = const [],
    this.records = const [],
  });

  BiliMusicLibrary.fromJson(Map<String, Object?> json)
    : this(
        favorite:
            _rowOf(json['favorite'], BiliPlaylist.fromJson) ??
                const BiliPlaylist(id: kFavoritePlaylistId, name: '', songs: []),
        playlists: [
          if (json['playlists'] is List)
            for (final playlist in json['playlists']! as List) ?_rowOf(playlist, BiliPlaylist.fromJson),
        ],
        records: dedupeBiliRecords([
          if (json['records'] is List)
            for (final record in json['records']! as List) ?_rowOf(record, BiliRecord.fromJson),
        ]).take(kBiliRecordRestoreCap).toList(),
      );

  static T? _rowOf<T>(Object? row, T Function(Map<String, Object?>) parse) {
    if (row is! Map) return null;
    try {
      return parse(Map<String, Object?>.from(row));
    } on Object {
      return null;
    }
  }

  static const String kFavoritePlaylistId = 'favorite';
  static const int kBiliRecordRestoreCap = 100;

  final BiliPlaylist favorite;
  final List<BiliPlaylist> playlists;
  final List<BiliRecord> records;

  List<BiliPlaylist> get all => [favorite, ...playlists];

  BiliPlaylist? playlistOf(String id) {
    for (final playlist in all) {
      if (playlist.id == id) return playlist;
    }
    return null;
  }

  /// Whether [song] sits in 我喜欢的 — the one heart judgment shared by rows,
  /// cards, the player and the mini bar.
  bool isFavorite(BiliSong song) => favorite.indexOf(song) >= 0;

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
