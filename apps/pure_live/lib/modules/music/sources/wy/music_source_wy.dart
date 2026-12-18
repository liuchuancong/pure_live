import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/modules/music/library/comments/music_comments.dart' show MusicComment;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart'
    show
        MusicAlbum,
        MusicAlbumDetail,
        MusicAlbumSearch,
        MusicAlbumSource,
        MusicArtistDetail,
        MusicArtistDiscography,
        MusicArtistRelations,
        MusicArtistSource,
        MusicNewAlbumsSource,
        MusicRelatedArtist,
        MusicTrackRelations,
        musicArtistPageFromSearch,
        musicMainArtist;
import 'package:pure_live/modules/music/sources/browse/music_hot_words.dart';
import 'package:pure_live/modules/music/sources/comment/comment_emojis.dart' show kWyCommentEmojis;
import 'package:pure_live/modules/music/sources/comment/music_comment_source.dart';
import 'package:pure_live/modules/music/sources/lx/lx_platform_source.dart';
import 'package:pure_live/modules/music/sources/lyric/lyric_decoders.dart' show parseYrc;
import 'package:pure_live/modules/music/sources/models/music_source_failure.dart';
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart'
    show
        MusicPlaylistInfo,
        MusicPlaylistPage,
        MusicPlaylistTag,
        MusicPlaylistTagGroup,
        MusicPlazaSort,
        OnlinePlaylists,
        PlaylistTagTree,
        SonglistSearch;
import 'package:pure_live/modules/music/sources/wy/wy_crypto.dart';

/// The wy-music leaderboard view's Netease boards, in its own order.
const List<(String, String)> _kWyBoards = [
  ('19723756', '飙升榜'),
  ('3779629', '新歌榜'),
  ('2884035', '原创榜'),
  ('3778678', '热歌榜'),
  ('2250011882', '抖音榜'),
  ('991319590', '说唱榜'),
  ('71384707', '古典榜'),
  ('1978921795', '电音榜'),
  ('2006508653', '电竞榜'),
  ('5453912201', '黑胶VIP爱听榜'),
  ('71385702', 'ACG榜'),
  ('745956260', '韩语榜'),
  ('10520166', '国电榜'),
  ('180106', 'UK排行榜周榜'),
  ('60198', '美国Billboard榜'),
  ('3812895', 'Beatport全球电子舞曲榜'),
  ('21845217', 'KTV唛榜'),
  ('60131', '日本Oricon榜'),
  ('2809513713', '欧美热歌榜'),
  ('2809577409', '欧美新歌榜'),
  ('27135204', '法国NRJ Vos Hits周榜'),
  ('3001835560', 'ACG动画榜'),
  ('3001795926', 'ACG游戏榜'),
  ('3001890046', 'ACG VOCALOID榜'),
  ('3112516681', '中国新乡村音乐排行榜'),
  ('5059644681', '日语榜'),
  ('5059633707', '摇滚榜'),
  ('5059642708', '国风榜'),
  ('5338990334', '潜力爆款榜'),
  ('5059661515', '民谣榜'),
  ('6688069460', '听歌识曲榜'),
  ('6723173524', '网络热歌榜'),
  ('6732051320', '俄语榜'),
  ('6732014811', '越南语榜'),
  ('6886768100', '中文DJ榜'),
  ('6939992364', '俄罗斯top hit流行音乐榜'),
  ('7095271308', '泰语榜'),
  ('7356827205', 'BEAT排行榜'),
  ('7603212484', 'LOOK直播歌曲榜'),
  ('7775163417', '赏音榜'),
  ('7785123708', '黑胶VIP新歌榜'),
  ('7785066739', '黑胶VIP热歌榜'),
  ('7785091694', '黑胶VIP爱搜榜'),
];

const String _neteaseUserAgent =
    'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36';

/// The Netease platform: search, boards and lyrics ride the eapi/weapi
/// encrypted channels; play URLs come from the lx scripts. The album and
/// artist pages ride the same two channels.
final class WyMusicSource extends LxPlatformSource
    with OnlinePlaylists, PlaylistTagTree, SonglistSearch
    implements
        MusicHotWords,
        MusicCommentsSource,
        MusicAlbumSearch,
        MusicAlbumSource,
        MusicArtistSource,
        MusicArtistRelations,
        MusicArtistDiscography,
        MusicNewAlbumsSource,
        MusicTrackRelations {
  /// A Netease source over the lx runtime.
  WyMusicSource(super.runtime, super.http);

  @override
  String get id => 'wy';

  @override
  String get name => '网易云音乐';

  Future<Map<String, Object?>> _eapi(String path, Object data) async {
    final answer = await postForm(Uri.https('interface.music.163.com', '/eapi/batch'), eapi(path, data), {
      'User-Agent': _neteaseUserAgent,
      'origin': 'https://music.163.com',
    });
    if (answer is! Map<String, Object?>) throw StateError('wy answered a non-object');
    return answer;
  }

  Future<Map<String, Object?>> _weapi(String path, Object data) async {
    final (form, _) = weapi(data);
    final answer = await postForm(Uri.https('music.163.com', path), form, {
      'User-Agent': _neteaseUserAgent,
      'origin': 'https://music.163.com',
    });
    if (answer is! Map<String, Object?>) throw StateError('wy answered a non-object');
    return answer;
  }

  @override
  Future<audio.MusicSourcePage<audio.MusicTrack>> search(String keyword, {int page = 1, int pageSize = 30}) async {
    final json = await _eapi('/api/search/song/list/page', {
      'keyword': keyword,
      'needCorrect': '1',
      'channel': 'typing',
      'offset': pageSize * (page - 1),
      'scene': 'normal',
      'total': page == 1,
      'limit': pageSize,
    });
    if (json['code'] != 200) return const audio.MusicSourcePage.empty();
    final data = json['data'];
    if (data is! Map) return const audio.MusicSourcePage.empty();
    final total = (data['totalCount'] as num?)?.toInt() ?? 0;
    final raw = data['resources'];
    final items = <audio.MusicTrack>[
      if (raw is List)
        for (final entry in raw)
          if (entry is Map && entry['baseInfo'] is Map) ?_trackOf((entry['baseInfo'] as Map)['simpleSongData']),
    ];
    return audio.MusicSourcePage(items: items, page: page, total: total, hasMore: total > page * pageSize);
  }

  @override
  Future<List<audio.MusicCatalog>> catalogs() async => [
    for (final (bangid, name) in _kWyBoards) audio.MusicCatalog(id: 'wy:$bangid', name: name),
  ];

  @override
  Future<audio.MusicSourcePage<audio.MusicTrack>> catalogItems(audio.MusicCatalog catalog, {int page = 1}) async {
    if (page > 1) return const audio.MusicSourcePage.empty();
    final json = await _weapi('/weapi/v3/playlist/detail', {'id': catalog.id.split(':').last, 'n': 100000, 'p': 1});
    if (json['code'] != 200) return const audio.MusicSourcePage.empty();
    final playlist = json['playlist'];
    if (playlist is! Map) return const audio.MusicSourcePage.empty();
    final raw = playlist['tracks'];
    final items = <audio.MusicTrack>[
      if (raw is List)
        for (final song in raw) ?_trackOf(song),
    ];
    return audio.MusicSourcePage(items: items, total: items.length);
  }

  /// The plaza's sort tabs — the reference's wy `sortList` keeps only 最热.
  @override
  List<MusicPlazaSort> get sorts => const [MusicPlazaSort(id: 'hot', name: '最热')];

  /// The viewer-browsable online playlists (在线歌单): hot tags, the pages
  /// under a tag, and one playlist's tracks. lx-music's wy `songList`.
  @override
  Future<List<MusicPlaylistTag>> hotTags() async {
    final json = await _weapi('/weapi/playlist/hottags', {});
    if (json['code'] != 200) return const <MusicPlaylistTag>[];
    final tags = json['tags'];
    // Netease filters its plaza by the tag's own words (`cat`), so here the
    // request half and the shown name are the same string.
    return [
      if (tags is List)
        for (final tag in tags)
          if (tag is Map && tag['playlistTag'] is Map)
            MusicPlaylistTag(
              id: '${(tag['playlistTag'] as Map)['name'] ?? ''}'.trim(),
              name: '${(tag['playlistTag'] as Map)['name'] ?? ''}'.trim(),
            ),
    ].where((tag) => tag.name.isNotEmpty).toList();
  }

  /// The plaza's category tree — the reference's wy `getTag` on the
  /// catalogue endpoint: categories named by id, the subs filed under them,
  /// a tag's id being its own words.
  @override
  Future<List<MusicPlaylistTagGroup>> tagGroups() async {
    final json = await _weapi('/weapi/playlist/catalogue', {});
    if (json['code'] != 200) return const <MusicPlaylistTagGroup>[];
    final categories = json['categories'];
    final sub = json['sub'];
    if (categories is! Map || sub is! List) return const <MusicPlaylistTagGroup>[];
    final byCategory = <String, List<MusicPlaylistTag>>{};
    for (final entry in sub) {
      if (entry is! Map) continue;
      final name = '${entry['name'] ?? ''}'.trim();
      final category = '${entry['category'] ?? ''}';
      if (name.isEmpty || category.isEmpty) continue;
      (byCategory[category] ??= []).add(MusicPlaylistTag(id: name, name: name));
    }
    final groups = <MusicPlaylistTagGroup>[];
    for (final key in categories.keys) {
      final tags = byCategory['$key'];
      if (tags == null || tags.isEmpty) continue;
      groups.add(MusicPlaylistTagGroup(name: '${categories[key]}', tags: tags));
    }
    return groups;
  }

  @override
  Future<MusicPlaylistPage> playlists({
    String tag = '全部',
    String order = 'hot',
    int page = 1,
    int pageSize = 30,
  }) async {
    final json = await _weapi('/weapi/playlist/list', {
      'cat': tag,
      'order': order,
      'limit': pageSize,
      'offset': pageSize * (page - 1),
      'total': true,
    });
    if (json['code'] != 200) return const MusicPlaylistPage(items: [], total: 0);
    final raw = json['playlists'];
    final total = int.tryParse('${json['total'] ?? ''}') ?? 0;
    return MusicPlaylistPage(
      items: [
        if (raw is List)
          for (final entry in raw)
            if (entry is Map) _playlistOf(entry.cast<String, Object?>()),
      ],
      total: total,
      // A page with no rows ends the list, whatever the reported count says.
      hasMore: raw is List && raw.isNotEmpty,
    );
  }

  /// The keyword's playlists, the lx wy `songList.search`: the eapi
  /// cloudsearch with type 1000 (歌单) pages over the same playlist shape
  /// the tag browser reads.
  @override
  Future<MusicPlaylistPage> searchPlaylists(String keyword, {int page = 1, int pageSize = 20}) async {
    final json = await _eapi('/api/cloudsearch/pc', {
      's': keyword,
      'type': 1000,
      'limit': pageSize,
      'total': page == 1,
      'offset': pageSize * (page - 1),
    });
    if (json['code'] != 200) return const MusicPlaylistPage(items: [], total: 0);
    final result = json['result'];
    final raw = result is Map ? result['playlists'] : null;
    final count = result is Map ? (result['playlistCount'] as num?)?.toInt() ?? 0 : 0;
    return MusicPlaylistPage(
      items: [
        if (raw is List)
          for (final entry in raw)
            if (entry is Map) _playlistOf(entry.cast<String, Object?>()),
      ],
      total: count,
      hasMore: raw is List && raw.isNotEmpty,
    );
  }

  /// lx-music's `getListId`: a share link yields its playlist id, a bare id
  /// stands as it is.
  static String _playlistIdOf(String raw) {
    final id = raw.trim();
    final query = RegExp(r'(?:\?|&)id=(\d+)').firstMatch(id);
    if (query != null) return query[1]!;
    final path = RegExp(r'/playlist/(\d+)/\d+/').firstMatch(id);
    if (path != null) return path[1]!;
    return id;
  }

  /// The albums a keyword names — cloudsearch type 10, the same signed
  /// endpoint the 歌单 ask rides with type 1000. The rows carry the album
  /// card's own shape, so the shared mapper reads them unchanged.
  @override
  Future<audio.MusicSourcePage<MusicAlbum>> searchAlbums(String keyword, {int page = 1, int pageSize = 20}) async {
    final json = await _eapi('/api/cloudsearch/pc', {
      's': keyword,
      'type': 10,
      'limit': pageSize,
      'total': page == 1,
      'offset': pageSize * (page - 1),
    });
    if (json['code'] != 200) return const audio.MusicSourcePage.empty();
    final result = json['result'];
    final raw = result is Map ? result['albums'] : null;
    final count = result is Map ? (result['albumCount'] as num?)?.toInt() ?? 0 : 0;
    final items = <MusicAlbum>[
      if (raw is List)
        for (final entry in raw)
          if (entry is Map) _albumOf(entry.cast<String, Object?>()),
    ];
    return audio.MusicSourcePage(items: items, page: page, total: count, hasMore: raw is List && raw.isNotEmpty);
  }

  /// The artists a keyword names — cloudsearch type 100, the signed ask for
  /// the platform's own singer index. The rows carry the artist's portrait,
  /// so the results open with their faces where the derived walk only had
  /// names.
  @override
  Future<audio.MusicSourcePage<MusicRelatedArtist>> searchArtists(
    String keyword, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final json = await _eapi('/api/cloudsearch/pc', {
      's': keyword,
      'type': 100,
      'limit': pageSize,
      'total': page == 1,
      'offset': pageSize * (page - 1),
    });
    if (json['code'] != 200) return const audio.MusicSourcePage.empty();
    final result = json['result'];
    final raw = result is Map ? result['artists'] : null;
    final count = result is Map ? (result['artistCount'] as num?)?.toInt() ?? 0 : 0;
    final items = <MusicRelatedArtist>[
      if (raw is List)
        for (final entry in raw)
          if (entry is Map)
            (
              name: '${entry['name'] ?? ''}'.trim(),
              artistId: '${entry['id'] ?? ''}'.trim(),
              avatarUri: () {
                final picture = '${entry['picUrl'] ?? entry['img1st'] ?? ''}'.trim();
                return picture.isEmpty ? null : Uri.tryParse(picture);
              }(),
            ),
    ];
    return audio.MusicSourcePage(
      items: [
        for (final artist in items)
          if (artist.name.isNotEmpty) artist,
      ],
      page: page,
      total: count,
      hasMore: raw is List && raw.isNotEmpty,
    );
  }

  @override
  Future<(MusicPlaylistInfo, List<audio.MusicTrack>)> playlistDetail(String rawId) async {
    final id = _playlistIdOf(rawId);
    final json = await _weapi('/weapi/v3/playlist/detail', {'id': id, 'n': 100000, 'p': 1});
    if (json['code'] != 200) throw StateError('wy playlist $id unavailable');
    final playlist = json['playlist'] as Map?;
    if (playlist == null) throw StateError('wy playlist $id unavailable');
    final privileges = _privilegeMap(json);
    final raw = playlist['tracks'];
    final tracks = <audio.MusicTrack>[
      if (raw is List)
        for (final song in raw)
          if (song is Map)
            ?_trackOf(song.cast<String, Object?>(), privilege: song['id'] == null ? null : privileges['${song['id']}']),
    ];
    return (_playlistOf(playlist.cast<String, Object?>()), tracks);
  }

  @override
  Future<audio.MusicLyricPayload?> resolveLyric(audio.MusicTrack track) async {
    try {
      final answer = await postForm(
        Uri.https('interface3.music.163.com', '/eapi/song/lyric/v1'),
        eapi('/api/song/lyric/v1', {
          'id': track.id,
          'cp': false,
          'tv': 0,
          'lv': 0,
          'rv': 0,
          'kv': 0,
          'yv': 0,
          'ytv': 0,
          'yrv': 0,
        }),
        {'User-Agent': _neteaseUserAgent, 'origin': 'https://music.163.com'},
      );
      if (answer is! Map<String, Object?>) return null;
      final json = answer;
      if (json['code'] != 200) return null;
      final yrc = json['yrc'] as Map?;
      if (yrc != null && '${yrc['lyric'] ?? ''}'.trim().isNotEmpty) {
        final ytlrc = json['ytlrc'] as Map?;
        final yromalrc = json['yromalrc'] as Map?;
        final decoded = parseYrc(
          '${yrc['lyric'] ?? ''}',
          ytlrc == null ? null : '${ytlrc['lyric'] ?? ''}',
          yromalrc == null ? null : '${yromalrc['lyric'] ?? ''}',
        );
        if (decoded != null) {
          return audio.MusicLyricPayload(
            lyric: decoded.lyric,
            translation: decoded.translation,
            romanization: decoded.romanization,
          );
        }
      }
      final lrc = json['lrc'] as Map?;
      final lyric = '${lrc?['lyric'] ?? ''}';
      if (lyric.trim().isEmpty) return null;
      final tlyric = json['tlyric'] as Map?;
      final translation = '${tlyric?['lyric'] ?? ''}';
      return audio.MusicLyricPayload(
        lyric: _fixTimeLabel(lyric),
        translation: translation.trim().isEmpty ? null : _fixTimeLabel(translation),
      );
    } on Object catch (error, stackTrace) {
      noteMusicSourceSilence('wy resolveLyric', error, stackTrace);
      return null;
    }
  }

  /// Netease stamps colon-milliseconds (`[mm:ss:cc]`); the decoder reads the
  /// dot form and scales a fraction of any width, so only the separator
  /// changes.
  static String _fixTimeLabel(String lyric) =>
      lyric.replaceAllMapped(RegExp(r'\[(\d{2}:\d{2}):(\d{2})]'), (match) => '[${match[1]}.${match[2]}]');

  /// The album's page — the classic `weapi/v1/album/<id>` read, which answers
  /// the card and its songs in one body. The rows are the search's own shape
  /// (`ar`/`al`/`dt` with a `privilege` of their own), so the shared mapper
  /// takes them as they stand.
  @override
  Future<MusicAlbumDetail> album(String albumId) async {
    final id = albumId.trim();
    if (id.isEmpty) return (album: const MusicAlbum(id: '', name: '', artist: ''), tracks: const <audio.MusicTrack>[]);
    final json = await _weapi('/weapi/v1/album/$id', {});
    final raw = json['songs'];
    final tracks = <audio.MusicTrack>[
      if (raw is List)
        for (final entry in raw) ?_trackOf(entry),
    ];
    final card = json['album'];
    if (card is! Map) return (album: MusicAlbum(id: id, name: '', artist: ''), tracks: tracks);
    return (album: _albumOf(card.cast<String, Object?>()), tracks: tracks);
  }

  /// The artist's page — the reference's wy `singer.js`, three signed reads:
  /// the head info for the name and portrait, the hot songs, the albums.
  ///
  /// The song rows are the artist shape, which names the same facts
  /// differently from the search rows (`artists`/`album`/`duration` where
  /// search says `ar`/`al`/`dt`), so they are put where the shared mapper
  /// reads them before it runs.
  ///
  /// Every one of these endpoints asks for the numeric artist id, and the
  /// pages only ever have a name to start from; when the search cannot hand
  /// one over the page falls back to what the search alone can say.
  @override
  Future<MusicArtistDetail> artist(String name, {String? artistId}) async {
    final subject = musicMainArtist(name);
    final given = (artistId ?? '').trim();
    final id = given.isEmpty ? await _artistIdOf(subject) : given;
    if (id == null || id.isEmpty) {
      return await musicArtistPageFromSearch(search, name, artistId: artistId);
    }
    final info = await _eapi('/api/artist/head/info/get', {'id': id});
    final songPage = await _eapi('/api/v2/artist/songs', {
      'id': id,
      'ordering': 'hot',
      'offset': 0,
      'limit': 100,
      'total': true,
    });
    final albumPage = await _eapi('/api/artist/albums/$id', {'offset': 0, 'limit': 50, 'total': true});
    final profile = info['data'];
    final artist = profile is Map ? profile['artist'] : null;
    final picture = artist is Map ? '${artist['avatar'] ?? ''}'.trim() : '';
    final songRows = songPage['songs'];
    final albumRows = albumPage['hotAlbums'];
    return (
      name: artist is Map && '${artist['name'] ?? ''}'.trim().isNotEmpty ? '${artist['name']}'.trim() : subject,
      artistId: id,
      avatarUri: picture.isEmpty ? null : Uri.tryParse(picture),
      songs: [
        if (songRows is List)
          for (final entry in songRows)
            if (entry is Map) ?_trackOf(_artistSongOf(entry.cast<String, Object?>())),
      ],
      albums: [
        if (albumRows is List)
          for (final entry in albumRows)
            if (entry is Map) _albumOf(entry.cast<String, Object?>()),
      ],
    );
  }

  /// The id of the artist a search row credits first — the only way from a
  /// name to the endpoints, which take nothing else.
  Future<String?> _artistIdOf(String subject) async {
    final page = await search(subject, pageSize: 20);
    for (final track in page.items) {
      if (musicMainArtist(track.artist) != subject) continue;
      final id = '${track.metadata['artistId'] ?? ''}'.trim();
      if (id.isNotEmpty) return id;
    }
    return null;
  }

  /// The artist's albums, one page at a time — the artist page's signed
  /// album read with the offset riding the page number.
  @override
  Future<audio.MusicSourcePage<MusicAlbum>> artistAlbums(
    String name, {
    String? artistId,
    int page = 1,
    int pageSize = 30,
  }) async {
    final given = (artistId ?? '').trim();
    final subject = musicMainArtist(name);
    final id = given.isEmpty ? await _artistIdOf(subject) : given;
    if (id == null || id.isEmpty) return const audio.MusicSourcePage.empty();
    final json = await _eapi('/api/artist/albums/$id', {
      'offset': (page - 1) * pageSize,
      'limit': pageSize,
      'total': true,
    });
    final rows = json['hotAlbums'];
    final total = (json['total'] as num?)?.toInt() ?? 0;
    final items = [
      if (rows is List)
        for (final entry in rows)
          if (entry is Map) _albumOf(entry.cast<String, Object?>()),
    ];
    return audio.MusicSourcePage(items: items, total: total, hasMore: items.length >= pageSize);
  }

  /// The artists the platform holds close to one of its own — the discovery
  /// channel's `simiArtist` read, the same one the web player's「相似歌手」
  /// rail rides. An empty or failed read is the rail's answer to hide by: a
  /// relation list is the platform's taste, and silence is a taste answer,
  /// not a fault to surface.
  @override
  Future<List<MusicRelatedArtist>> relatedArtists(String name, {String? artistId}) async {
    final given = (artistId ?? '').trim();
    final subject = musicMainArtist(name);
    final id = given.isEmpty ? await _artistIdOf(subject) : given;
    if (id == null || id.isEmpty) return const <MusicRelatedArtist>[];
    try {
      final json = await _weapi('/weapi/discovery/simiArtist', {'artistid': id, 'limit': 30, 'offset': 0});
      final rows = json['artists'];
      if (rows is! List) return const <MusicRelatedArtist>[];
      return [
        for (final entry in rows)
          if (entry is Map) ?_artistCardOf(entry.cast<String, Object?>()),
      ];
    } on Object catch (error, stackTrace) {
      noteMusicSourceSilence('wy relatedArtists', error, stackTrace);
      return const <MusicRelatedArtist>[];
    }
  }

  /// One related-artist row as the discovery channel describes it: a head
  /// row, not a song row — the name, the id and a portrait, and nothing the
  /// song mapper would read.
  static MusicRelatedArtist? _artistCardOf(Map<String, Object?> row) {
    final name = '${row['name'] ?? ''}'.trim();
    final id = '${row['id'] ?? ''}'.trim();
    if (name.isEmpty || id.isEmpty || id == '0') return null;
    final picture = '${row['picUrl'] ?? row['img1px'] ?? ''}'.trim();
    return (name: name, artistId: id, avatarUri: picture.isEmpty ? null : Uri.tryParse(picture));
  }

  /// The platform's newest albums — the discovery channel's new-release
  /// read, the same one the web player's 新碟 page rides, newest first.
  @override
  Future<List<MusicAlbum>> newAlbums({int limit = 12}) async {
    final json = await _eapi('/api/album/new', {
      'area': '',
      'type': '',
      'year': '',
      'offset': 0,
      'limit': limit,
      'total': true,
    });
    final rows = json['albums'];
    if (rows is! List) return const <MusicAlbum>[];
    return [
      for (final entry in rows)
        if (entry is Map) _albumOf(entry.cast<String, Object?>()),
    ];
  }

  /// The songs the platform holds close to [track] — the discovery channel's
  /// `simiSong` read, which asks for the artist id beside the song id, the
  /// same pair the web player sends. The rows come back in the artist song
  /// shape, so they reach the shared mapper dressed like the artist page's.
  @override
  Future<List<audio.MusicTrack>> similarTracks(audio.MusicTrack track) async {
    final subject = musicMainArtist(track.artist);
    final given = '${track.metadata['artistId'] ?? ''}'.trim();
    final artistId = given.isNotEmpty ? given : await _artistIdOf(subject);
    if (artistId == null || artistId.isEmpty) return const <audio.MusicTrack>[];
    try {
      final json = await _weapi('/weapi/discovery/simiSong', {
        'artistid': artistId,
        'songid': track.id,
        'limit': 50,
        'offset': 0,
      });
      final rows = json['songs'];
      if (rows is! List) return const <audio.MusicTrack>[];
      return [
        for (final entry in rows)
          if (entry is Map) ?_trackOf(_artistSongOf(entry.cast<String, Object?>())),
      ];
    } on Object catch (error, stackTrace) {
      noteMusicSourceSilence('wy similarTracks', error, stackTrace);
      return const <audio.MusicTrack>[];
    }
  }

  /// An artist song row dressed as a search row: the two channels carry the
  /// same facts under three different names.
  static Map<String, Object?> _artistSongOf(Map<String, Object?> row) => {
    ...row,
    'ar': row['artists'],
    'al': row['album'],
    'dt': row['duration'],
  };

  /// One album as either endpoint describes it: the card's own artist line
  /// wins over the credit list, `size` is the platform's song count and the
  /// release stamp is epoch milliseconds.
  MusicAlbum _albumOf(Map<String, Object?> card) {
    final id = '${card['id'] ?? ''}';
    final artist = card['artist'];
    final artists = card['artists'];
    final name = artist is Map ? '${artist['name'] ?? ''}'.trim() : '';
    final artistId = artist is Map ? '${artist['id'] ?? ''}'.trim() : '';
    final picture = '${card['picUrl'] ?? ''}'.trim();
    final published = (card['publishTime'] as num?)?.toInt() ?? 0;
    return MusicAlbum(
      id: id,
      name: '${card['name'] ?? ''}'.trim(),
      artist: name.isNotEmpty
          ? name
          : artists is List
          ? _singersOf(artists)
          : '',
      artistId: artistId.isEmpty || artistId == '0' ? null : artistId,
      coverUri: picture.isEmpty ? null : Uri.tryParse(picture),
      trackCount: (card['size'] as num?)?.toInt() ?? 0,
      // A stamp outside the epoch's valid range (a server-side unit slip, a
      // sentinel) would throw out of the conversion and sink the whole
      // artist/album page with it — the other platforms' year parses are
      // all guarded (kw's `_yearOf`, tx/mg's tryParse chains).
      year: published > 0 && published < 8640000000000000 ? DateTime.fromMillisecondsSinceEpoch(published).year : null,
    );
  }

  static audio.MusicTrack? _trackOf(Object? entry, {Map<String, Object?>? privilege}) {
    if (entry is! Map) return null;
    final row = entry.cast<String, Object?>();
    final song = ((row['simpleSongData'] as Map?) ?? row).cast<String, Object?>();
    final id = '${song['id'] ?? ''}';
    final title = '${song['name'] ?? ''}'.trim();
    if (id.isEmpty || title.isEmpty) return null;
    final album = song['al'] as Map?;
    final resolvedPrivilege = privilege ?? song['privilege'];
    final typedPrivilege = switch (resolvedPrivilege) {
      final Map<String, Object?> typed => typed,
      final Map<dynamic, dynamic> other => other.cast<String, Object?>(),
      _ => null,
    };
    final maxbr = (typedPrivilege?['maxbr'] as num?)?.toInt() ?? 0;
    final isHires = typedPrivilege?['maxBrLevel'] == 'hires';
    final qualities = <String>{
      if (isHires) 'flac24bit',
      if (maxbr >= 999000) 'flac',
      if (maxbr >= 320000) '320k',
      if (maxbr >= 128000) '128k',
    };
    final qualityIds = ['128k', '320k', 'flac', 'flac24bit'].where(qualities.contains).toList();
    final durationMs = song['dt'];
    final picUrl = '${album?['picUrl'] ?? ''}';
    final albumId = '${album?['id'] ?? ''}';
    return audio.MusicTrack(
      id: id,
      sourceId: 'wy',
      title: title,
      artist: _singersOf(song['ar']),
      album: '${album?['name'] ?? ''}',
      albumId: albumId.isEmpty ? null : albumId,
      duration: durationMs is num ? Duration(milliseconds: durationMs.toInt()) : null,
      coverUri: picUrl.isEmpty ? null : Uri.tryParse(picUrl),
      qualities: [for (final quality in qualityIds) LxPlatformSource.qualityOf(quality)],
      metadata: {
        'types': qualityIds,
        'albumId': albumId,
        if (picUrl.isNotEmpty) 'pic': picUrl,
        'artistId': ?_leadSingerId(song['ar']),
      },
    );
  }

  static String _singersOf(Object? singers) {
    if (singers is! List) return '';
    return [
      for (final singer in singers)
        if (singer is Map && singer['name'] is String) singer['name'] as String,
    ].join('、');
  }

  /// The id of the singer a credit line leads with, which is what the artist
  /// endpoints ask for.
  static String? _leadSingerId(Object? singers) {
    if (singers is! List) return null;
    for (final singer in singers) {
      if (singer is! Map) continue;
      final id = '${singer['id'] ?? ''}'.trim();
      if (id.isNotEmpty && id != '0') return id;
    }
    return null;
  }

  /// The hot-search chart lx-music's wy `hotSearch.js` rides; the request is
  /// eapi-sealed like every Netease call.
  @override
  Future<List<String>> hotSearches() async {
    try {
      final form = eapi('/api/search/chart/detail', {'id': 'HOT_SEARCH_SONG#@#'});
      final answer = await postForm(Uri.https('interface.music.163.com', '/eapi/api/search/chart/detail'), form, {
        'User-Agent': _neteaseUserAgent,
        'origin': 'https://music.163.com',
      });
      if (answer is! Map<String, Object?>) return const [];
      final data = answer['data'];
      if (data is! Map) return const [];
      final raw = data['itemList'];
      if (raw is! List) return const [];
      return [
        for (final entry in raw)
          if (entry is Map && entry['searchWord'] is String && (entry['searchWord'] as String).trim().isNotEmpty)
            (entry['searchWord'] as String).trim(),
      ];
    } on Object catch (error, stackTrace) {
      noteMusicSourceSilence('wy hotSearches', error, stackTrace);
      return const [];
    }
  }

  /// The completions for a partially typed query — the web suggest endpoint,
  /// each song rendered `name - artists` like the reference's `tipSearch.js`.
  @override
  Future<List<String>> suggestions(String query) async {
    try {
      final json = await _weapi('/weapi/search/suggest/web', {'s': query});
      final result = json['result'];
      final songs = result is Map ? result['songs'] : null;
      if (songs is! List) return const [];
      return [
        for (final song in songs)
          if (song is Map && song['name'] is String) '${song['name']} - ${_singersOf(song['artists'])}'.trim(),
      ];
    } on Object catch (error, stackTrace) {
      noteMusicSourceSilence('wy suggestions', error, stackTrace);
      return const [];
    }
  }

  /// The newest tab pages through a cursor the gateway hands back per answer,
  /// so the source remembers one per song — lx-music's `cursorTools`.
  final Map<String, ({String cursor, int orderType, int offset, int page})> _newestCursors = {};

  /// One page of a song's comments, hot or newest — the reference's wy
  /// `comment.js` over the weapi comment endpoints. `[大笑]` short codes
  /// become characters.
  @override
  Future<MusicCommentsPage> comments(
    audio.MusicTrack track, {
    required bool hot,
    required int page,
    int pageSize = 20,
  }) async {
    final id = 'R_SO_4_${track.id}';
    if (hot) {
      final json = await _weapi('/weapi/v1/resource/hotcomments/$id', {
        'rid': id,
        'limit': pageSize,
        'offset': pageSize * (page - 1),
        'beforeTime': DateTime.now().millisecondsSinceEpoch.toString(),
      });
      final total = (json['total'] as num?)?.toInt() ?? 0;
      final rows = json['hotComments'];
      return (comments: commentsOf(rows is List ? rows : const [], _commentOf), hasMore: page * pageSize < total);
    }
    final cached = _newestCursors[track.id];
    String cursor;
    int orderType;
    int offset;
    if (page == 1 || cached == null) {
      cursor = DateTime.now().millisecondsSinceEpoch.toString();
      orderType = 1;
      offset = 0;
    } else {
      cursor = cached.cursor;
      orderType = page > cached.page ? 1 : 0;
      offset = page > cached.page ? (page - cached.page - 1) * pageSize : (cached.page - page - 1) * pageSize;
      // Re-asking the page in hand (a retry) walks the formula negative —
      // no offset below zero goes on the wire.
      if (offset < 0) offset = 0;
    }
    final json = await _weapi('/weapi/comment/resource/comments/get', {
      'cursor': cursor,
      'offset': offset,
      'orderType': orderType,
      'pageNo': page,
      'pageSize': pageSize,
      'rid': id,
      'threadId': id,
    });
    final data = json['data'];
    if (data is! Map) throw StateError('wy comments answered no data');
    _newestCursors[track.id] = (cursor: '${data['cursor'] ?? ''}', orderType: orderType, offset: offset, page: page);
    final total = (data['totalCount'] as num?)?.toInt() ?? 0;
    final rows = data['comments'];
    return (comments: commentsOf(rows is List ? rows : const [], _commentOf), hasMore: page * pageSize < total);
  }

  static final RegExp _wyEmojiTag = RegExp(r'\[([^\[\]]{1,6})\]');

  /// Turns Netease's `[大笑]` short codes into their characters, unknown
  /// names left as written.
  static String _replaceEmoji(String text) =>
      text.replaceAllMapped(_wyEmojiTag, (match) => kWyCommentEmojis['${match[1]}'] ?? '${match[0]}');

  static MusicComment? _commentOf(Map<String, Object?> raw) {
    final own = _commentRowOf(raw);
    final replied = raw['beReplied'];
    final quoted = switch (replied) {
      final List<Object?> rows when rows.isNotEmpty => switch (rows.first) {
        final Map<Object?, Object?> row => row.cast<String, Object?>(),
        _ => null,
      },
      _ => null,
    };
    if (quoted == null || own == null) return own;
    final user = quoted['user'];
    return MusicComment(
      id: own.id,
      text: _replaceEmoji('${quoted['content'] ?? ''}').trim(),
      userName: user is Map ? '${user['nickname'] ?? ''}' : '',
      avatar: user is Map ? commentTextOf(user['avatarUrl']) : null,
      time: commentTimeOf(raw['time'], seconds: false),
      replies: [own],
    );
  }

  static MusicComment? _commentRowOf(Map<String, Object?> raw) {
    final text = _replaceEmoji('${raw['content'] ?? ''}').trim();
    if (text.isEmpty) return null;
    final user = raw['user'];
    return MusicComment(
      id: '${raw['commentId'] ?? ''}',
      text: text,
      userName: user is Map ? '${user['nickname'] ?? ''}' : '',
      avatar: user is Map ? commentTextOf(user['avatarUrl']) : null,
      time: commentTimeOf(raw['time'], seconds: false),
      likedCount: (raw['likedCount'] as num?)?.toInt() ?? 0,
    );
  }
}

MusicPlaylistInfo _playlistOf(Map<String, Object?> raw) => MusicPlaylistInfo(
  id: '${raw['id'] ?? ''}',
  name: '${raw['name'] ?? ''}',
  cover: '${raw['coverImgUrl'] ?? raw['picUrl'] ?? ''}',
  author: switch (raw['creator']) {
    final Map<dynamic, dynamic> creator => '${creator['nickname'] ?? ''}',
    _ => '',
  },
  trackCount: (raw['trackCount'] as num?)?.toInt() ?? 0,
  playCount: (raw['playCount'] as num?)?.toInt() ?? 0,
);

Map<String, Map<String, Object?>> _privilegeMap(Map<String, Object?> json) {
  final raw = json['privileges'];
  return {
    if (raw is List)
      for (final privilege in raw)
        if (privilege is Map && privilege['id'] != null) '${privilege['id']}': privilege.cast<String, Object?>(),
  };
}
