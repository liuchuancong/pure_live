import 'dart:convert' show jsonDecode;

import 'package:live_log/live_log.dart' show LiveLog;

import 'package:live_net/live_net.dart' show LiveHttp, LiveRequest, LiveResponse;
import 'package:live_vod/src/bilibili_partitions.dart';
import 'package:live_vod/src/bilibili_wbi.dart';
import 'package:live_vod/src/vod_models.dart';

export 'package:live_vod/src/vod_models.dart';

part 'bilibili_vod_interactions.dart';

/// The Bilibili video source: search, the page list that names the first
/// part's cid, the progressive play address, the signed-in viewer's feeds and
/// lists, and the cinema (PGC) pages.
///
/// The client speaks only [LiveHttp] and JSON, so the transport (proxies,
/// retries, cookies) stays the app's business. DASH play addresses carry the
/// picture and sound as separate essences; the muxed mp4 (`fnval=0`) remains
/// available for players that cannot join them, and the DASH audio ladder is
/// served separately for the music mode.
final class BilibiliVodClient {
  /// A client over [http].
  // A private named parameter cannot be an initializing formal.
  // ignore: prefer_initializing_formals
  new(this.http, {this.userAgent = _defaultUserAgent, this.cookie = '', LiveLog? log}) : _log = log;

  /// The transport.
  final LiveHttp http;

  /// The API verdicts' log; null keeps the client quiet.
  final LiveLog? _log;

  /// The browser string the endpoints expect.
  final String userAgent;

  /// The signed-in Bilibili cookie (`SESSDATA=...; bili_jct=...`), or empty
  /// for guest reads. The same credential the live site uses, so one sign-in
  /// serves both modes.
  final String cookie;

  /// The guest fingerprint cookies a search needs, fetched once when the
  /// viewer has not signed in: the search endpoint risk-controls a bare
  /// request (HTTP 412), while the popular, ranking and view endpoints do
  /// not ask for them.
  String? _guestCookies;

  /// The WBI keys the signed endpoints sign with, and when they were read —
  /// the nav answer rotates them, and six hours is well inside the rotation.
  ({String imgKey, String subKey})? _wbiKeys;
  DateTime? _wbiFetchedAt;

  // The string carries no comma on purpose: the player's Windows engine
  // writes the request headers as one comma-joined line and its mpv splits
  // list options on the bare comma, so the stock `(KHTML, like Gecko)`
  // segment shredded the header into fragments and the CDN answered every
  // play address with HTTP 400.
  static const String _defaultUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/124.0 Safari/537.36';

  /// The headers every Bilibili web API endpoint wants.
  Map<String, String> get _headers => {
    'user-agent': userAgent,
    'referer': 'https://www.bilibili.com/',
    if (cookie.isNotEmpty) 'cookie': cookie,
  };

  /// The headers Bilibili CDN media endpoints (.m4s / .mp4) require: Referer
  /// (with trailing slash) and User-Agent, without leaking session cookies to
  /// third-party edge/PCDN hosts or tripping mpv header parsing.
  Map<String, String> get _cdnHeaders => {'user-agent': userAgent, 'referer': 'https://www.bilibili.com/'};

  /// The headers an address this client resolved must be opened with.
  Map<String, String> get playHeaders => _cdnHeaders;

  /// The headers a play request goes out with: the sign-in, and nothing else.
  ///
  /// The device fingerprints (`buvid3`, `b_nut` …) are the ones the play
  /// endpoint risk-controls hardest, and the reference client that learned
  /// this the hard way sends only the sign-in to it. Without `SESSDATA` there
  /// is nothing to send but the site's own headers, so a guest is left with
  /// the anonymous ladder rather than a request the endpoint answers short.
  Map<String, String> get _playHeaders {
    final credential = _credentialCookie;
    return {
      'user-agent': userAgent,
      'referer': 'https://www.bilibili.com',
      if (credential.isNotEmpty) 'cookie': credential,
    };
  }

  /// The stored cookie's sign-in pair, `SESSDATA` and `DedeUserID` — the two
  /// cookies the reference client's web play request carries. Every other
  /// cookie (device fingerprints, csrf token, session handles) stays behind:
  /// the play endpoint read the wider line as a risk-control case and
  /// answered it at the guest ceiling.
  String get _credentialCookie {
    if (cookie.isEmpty) return '';
    const credentials = {'sessdata', 'dedeuserid'};
    final kept = [
      for (final part in cookie.split(RegExp('[;&]')))
        if (part.trim().isNotEmpty && credentials.contains(part.split('=').first.trim().toLowerCase())) part.trim(),
    ];
    return kept.join('; ');
  }

  /// The general popular feed (`x/web-interface/popular`), paged.
  ///
  /// The endpoint refuses a window above 50; a viewer's display page size
  /// may be larger, so the request is clamped rather than failed.
  Future<VodVideoPage> popular({int page = 1, int pageSize = 20}) async {
    final window = pageSize.clamp(1, 50);
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/popular', {'pn': '$page', 'ps': '$window'}),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    final list = data is Map ? (data['list'] as List<Object?>?) ?? const [] : const <Object?>[];
    return VodVideoPage(
      videos: [
        for (final item in list)
          if (item is Map) ?_listVideoOf(item),
      ],
      // The popular endpoint says directly whether the walk is over; an
      // empty page also ends it, for an answer that omitted the flag.
      hasMore: list.isNotEmpty && (data is! Map || data['no_more'] != true),
    );
  }

  /// A region's leaderboard (`x/web-interface/ranking/v2`), one fixed list.
  Future<List<VodVideo>> ranking({int rid = 0}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/ranking/v2', {'rid': '$rid', 'type': 'all'}),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    final list = data is Map ? (data['list'] as List<Object?>?) ?? const [] : const <Object?>[];
    return [
      for (final item in list)
        if (item is Map) ?_listVideoOf(item),
    ];
  }

  /// A region's recommendation feed (`x/web-interface/region/feed/rcmd`),
  /// paged by [page]; [requestCount] is the window the endpoint returns.
  ///
  /// [tid] is a top-level *channel* id (1005 animation, 1008 games, and so
  /// on), not the classic partition id the ranking endpoint takes — the
  /// feed refuses the old ids with `-400`. An empty `archives` ends it.
  Future<VodVideoPage> regionFeed({required int tid, int page = 1, int requestCount = 15}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/region/feed/rcmd', {
          'display_id': '$page',
          'request_cnt': '$requestCount',
          'from_region': '$tid',
          'device': 'web',
          'plat': '30',
        }),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    final list = data is Map ? (data['archives'] as List<Object?>?) ?? const [] : const <Object?>[];
    return VodVideoPage(
      videos: [
        for (final item in list)
          if (item is Map) ?_listVideoOf(item),
      ],
      // The feed carries no end flag; an empty page is the end.
      hasMore: list.isNotEmpty,
    );
  }

  /// One space page: the videos a member has published — newest first, most
  /// played or most saved as [order] says (`pubdate` / `click` / `stow`) and
  /// narrowed to [keyword] when one is given — the list a live room's anchor
  /// door opens onto.
  ///
  /// The space listing is a WBI-signed endpoint; the request signs with the
  /// cached key pair and reads as the space page itself (`referer`), which
  /// is what the endpoint expects of a browser.
  Future<VodSearchPage> spaceVideos(
    int mid, {
    int page = 1,
    int pageSize = 30,
    String order = 'pubdate',
    String? keyword,
  }) async {
    final window = pageSize.clamp(1, 50);
    final word = (keyword ?? '').trim();
    final signed = await _signed({
      'mid': '$mid',
      'pn': '$page',
      'ps': '$window',
      'order': order,
      // A search through the space's own uploads; empty asks for all of them.
      if (word.isNotEmpty) 'keyword': word,
    });
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/space/wbi/arc/search', signed),
        headers: {..._headers, 'referer': 'https://space.bilibili.com/$mid/'},
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) {
      return const VodSearchPage(videos: []);
    }
    final rows = ((data['list'] as Map?)?['vlist'] as List<Object?>?) ?? const [];
    final videos = [
      for (final row in rows)
        if (row is Map) ?_spaceVideoOf(row.cast<Object?, Object?>()),
    ];
    final total = _intOf((data['page'] as Map?)?['count']) ?? videos.length;
    return VodSearchPage(videos: videos, hasMore: page * window < total, total: total);
  }

  /// One row of the space listing: the search row's fields under other
  /// names (`length` where search says `duration`).
  VodVideo? _spaceVideoOf(Map<Object?, Object?> row) {
    return _videoOf({...row, 'duration': row['length']});
  }

  /// A creator's replay collections (`seasons_series_list`), paged.
  ///
  /// Only collections the station labels as broadcast recordings qualify —
  /// a plain series of uploads stays out. The [mid] is the creator's own
  /// uid, never a room number.
  Future<({List<ReplayCollection> items, bool hasMore})> replayCollections(int mid, {int page = 1}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/polymer/web-space/seasons_series_list', {
          'mid': '$mid',
          'page_num': '$page',
          'page_size': '20',
        }),
        headers: {..._headers, 'referer': 'https://space.bilibili.com/$mid/'},
      ),
    );
    final data = _body(response)['data'];
    final lists = data is Map ? data['items_lists'] : null;
    if (lists is! Map) {
      throw const VodFailure('the replay collection answer lost its lists');
    }
    final found = <ReplayCollection>[];
    final seen = <String>{};
    for (final season in const [false, true]) {
      final rows = (lists[season ? 'seasons_list' : 'series_list'] as List<Object?>?) ?? const [];
      for (final row in rows) {
        if (row is! Map) continue;
        final meta = row['meta'];
        if (meta is! Map) continue;
        final owner = _intOf(meta['mid']) ?? 0;
        final id = _intOf(meta[season ? 'season_id' : 'series_id']) ?? 0;
        final name = _plain('${meta['name'] ?? ''}');
        // The label is the proof: a collection that does not say it holds
        // broadcasts is somebody's uploads, however it sits in the list.
        if (owner != mid || id <= 0 || !kBilibiliReplayLabel.hasMatch(name)) continue;
        final collection = ReplayCollection(
          id: id,
          name: name,
          season: season,
          updated: _intOf(meta['last_update_ts']) ?? _intOf(meta['mtime']) ?? _intOf(meta['ptime']) ?? 0,
          cover: _plain('${meta['cover'] ?? ''}'),
        );
        if (seen.add(collection.key)) found.add(collection);
      }
    }
    found.sort((a, b) => b.updated.compareTo(a.updated));
    final paging = lists['page'];
    final total = paging is Map ? _intOf(paging['total']) ?? 0 : 0;
    return (items: List<ReplayCollection>.unmodifiable(found), hasMore: page * 20 < total);
  }

  /// One collection's recordings, newest first (`seasons_archives_list` for
  /// a season, `series/archives` for a series), paged.
  Future<({List<VodArchive> items, bool hasMore})> replayArchives(
    int mid,
    ReplayCollection collection, {
    int page = 1,
  }) async {
    if (collection.id <= 0) {
      throw const VodFailure('the replay collection has no id to read');
    }
    final season = collection.season;
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: season
            ? Uri.https('api.bilibili.com', '/x/polymer/web-space/seasons_archives_list', {
                'mid': '$mid',
                'season_id': '${collection.id}',
                'sort_reverse': 'false',
                'page_num': '$page',
                'page_size': '20',
              })
            : Uri.https('api.bilibili.com', '/x/series/archives', {
                'mid': '$mid',
                'series_id': '${collection.id}',
                'only_normal': 'true',
                'sort': 'desc',
                'pn': '$page',
                'ps': '20',
              }),
        headers: {..._headers, 'referer': 'https://space.bilibili.com/$mid/'},
      ),
    );
    final data = _body(response)['data'];
    final rows = data is Map ? (data['archives'] as List<Object?>?) ?? const [] : const <Object?>[];
    final found = <VodArchive>[];
    final seen = <String>{};
    for (final row in rows) {
      if (row is! Map) continue;
      final bvid = '${row['bvid'] ?? ''}';
      final title = _plain('${row['title'] ?? ''}');
      // A recording names itself with a bvid the station's own shape gives;
      // anything else is a row the parser cannot trust, and one bad row
      // must not drop the page.
      if (!RegExp(r'^BV[0-9A-Za-z]{10}$').hasMatch(bvid) || title.isEmpty || !seen.add(bvid)) continue;
      final seconds = _intOf(row['duration']) ?? 0;
      final published = _intOf(row['pubdate']) ?? 0;
      found.add(
        VodArchive(
          bvid: bvid,
          aid: _intOf(row['aid']),
          title: title,
          coverUrl: _coverOf(row['pic']),
          duration: seconds > 0 ? Duration(seconds: seconds) : null,
          publishedAt: published > 0 ? DateTime.fromMillisecondsSinceEpoch(published * 1000, isUtc: true) : null,
          playCount: _intOf(row['play']),
        ),
      );
    }
    found.sort((a, b) => (b.publishedAt ?? DateTime(1970)).compareTo(a.publishedAt ?? DateTime(1970)));
    final paging = data is Map ? data['page'] : null;
    final total = paging is Map ? _intOf(paging['total']) ?? 0 : 0;
    return (items: List<VodArchive>.unmodifiable(found), hasMore: rows.isNotEmpty && page * 20 < total);
  }

  /// One archive's full metadata and parts (`x/web-interface/view`).
  Future<VodDetail> detail(String bvid) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/view', {'bvid': bvid}),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) throw const VodFailure('the view answer carried no data');
    final owner = data['owner'];
    final stat = data['stat'];
    final pages = (data['pages'] as List<Object?>?) ?? const [];
    return VodDetail(
      bvid: bvid,
      aid: _intOf(data['aid']) ?? 0,
      title: '${data['title'] ?? ''}',
      coverUrl: _coverOf(data['pic']),
      description: '${data['desc'] ?? ''}'.trim(),
      tags: [
        for (final tag in (data['tags'] as List<Object?>?) ?? const <Object?>[])
          if (tag is Map) '${tag['name'] ?? ''}',
      ].where((name) => name.isNotEmpty).toList(),
      uploader: owner is Map ? '${owner['name'] ?? ''}' : null,
      uploaderMid: owner is Map ? _intOf(owner['mid']) : null,
      uploaderAvatar: owner is Map ? _coverOf(owner['face']) : null,
      playCount: stat is Map ? _intOf(stat['view']) : null,
      danmakuCount: stat is Map ? _intOf(stat['danmaku']) : null,
      likeCount: stat is Map ? _intOf(stat['like']) : null,
      coinCount: stat is Map ? _intOf(stat['coin']) : null,
      favoriteCount: stat is Map ? _intOf(stat['favorite']) : null,
      duration: _durationOf('${data['duration'] ?? ''}'),
      parts: [
        for (final page in pages)
          if (page is Map && _intOf(page['cid']) != null)
            VodPart(
              cid: _intOf(page['cid']) ?? 0,
              page: _intOf(page['page']) ?? 1,
              title: '${page['part'] ?? ''}',
              duration: _durationOf('${page['duration'] ?? ''}'),
            ),
      ],
      publishedAt: switch (_intOf(data['pubdate'])) {
        final stamp? => DateTime.fromMillisecondsSinceEpoch(stamp * 1000),
        null => null,
      },
      shareCount: stat is Map ? _intOf(stat['share']) : null,
      replyCount: stat is Map ? _intOf(stat['reply']) : null,
      category: '${data['tname_v2'] ?? data['tname'] ?? ''}'.trim(),
      staff: [for (final member in (data['staff'] as List<Object?>?) ?? const <Object?>[]) ?_staffOf(member)],
      collection: _collectionOf(data['ugc_season']),
      honors: [
        for (final honor
            in ((data['honor_reply'] as Map<Object?, Object?>?)?['honor'] as List<Object?>?) ?? const <Object?>[])
          if (honor is Map) '${honor['desc'] ?? ''}'.trim(),
      ].where((desc) => desc.isNotEmpty).toList(growable: false),
      chargingExclusive: _chargingWall(data['rights']),
    );
  }

  /// Whether the view answer's `rights` names the charging-exclusive cut:
  /// `pay` on the classic answer, `is_charging_arc` where the station names
  /// it outright.
  static bool _chargingWall(Object? rights) {
    if (rights is! Map) return false;
    return _intOf(rights['pay']) == 1 || _intOf(rights['is_charging_arc']) == 1;
  }

  /// Whether the season answer's `rights` walls the title off this region:
  /// `ban_area_show` hides it from the listings here, a non-zero
  /// `area_limit` marks the station's own area wall — the play door answers
  /// both with its "nothing there" for a viewer outside.
  static bool _areaWall(Object? rights) {
    if (rights is! Map) return false;
    return _intOf(rights['ban_area_show']) == 1 || ((_intOf(rights['area_limit']) ?? 0) != 0);
  }

  /// One credited member of a joint upload's `staff` list.
  static VodStaff? _staffOf(Object? member) {
    if (member is! Map) return null;
    final mid = _intOf(member['mid']) ?? 0;
    final name = _plain('${member['name'] ?? ''}');
    if (mid <= 0 || name.isEmpty) return null;
    return VodStaff(mid: mid, name: name, role: '${member['title'] ?? ''}'.trim(), avatar: _coverOf(member['face']));
  }

  /// The collection (合集) summary the view answer attaches to an archive
  /// that belongs to one.
  static VodCollection? _collectionOf(Object? value) {
    if (value is! Map<Object?, Object?>) return null;
    final id = _intOf(value['id']) ?? 0;
    if (id <= 0) return null;
    return VodCollection(
      id: id,
      title: _plain('${value['title'] ?? ''}'),
      coverUrl: _coverOf(value['cover']),
      count: _intOf(value['ep_count']) ?? 0,
      mid: _intOf(value['mid']) ?? 0,
    );
  }

  /// The archives related to [bvid] (`archive/related`).
  Future<List<VodVideo>> related(String bvid) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/archive/related', {'bvid': bvid}),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    final list = data is List
        ? data
        : data is Map
        ? (data['list'] as List<Object?>?) ?? const <Object?>[]
        : const <Object?>[];
    return [
      for (final item in list)
        if (item is Map) ?_listVideoOf(item),
    ];
  }

  /// Searches the site's videos for [keyword]; [page] starts at 1.
  ///
  /// [order] is the web's sort key (`totalrank`, `click`, `pubdate`, `dm`,
  /// `stow`); [duration] is the length tier (0 = any, 1 = under 10 min,
  /// 2 = 10–30, 3 = 30–60, 4 = over 60); [partition] narrows the hits to
  /// one zone's tid (0 = every zone). The fallback table takes a window up
  /// to 50; the signed one the search rides first fixes its own at twenty.
  Future<VodSearchPage> search(
    String keyword, {
    int page = 1,
    int pageSize = 20,
    String order = 'totalrank',
    int duration = 0,
    int partition = 0,
  }) async {
    final answer = await _searchType(
      keyword,
      type: 'video',
      page: page,
      pageSize: pageSize,
      extra: {'order': order, if (duration > 0) 'duration': '$duration', if (partition > 0) 'tids': '$partition'},
    );
    final videos = [
      for (final hit in answer.results)
        if (hit is Map) ?_videoOf(hit),
    ];
    return VodSearchPage(videos: videos, hasMore: answer.hasMore, total: answer.total ?? videos.length);
  }

  /// The station's own completions for a half-typed [term]
  /// (`s.search.bilibili.com/main/suggest`) — the words the search box
  /// offers while the viewer types, the same ask the site's own field
  /// makes. An empty or whitespace term names nothing, and an answer the
  /// field would find useless carries no words either.
  Future<List<String>> searchSuggestions(String term) async {
    final word = term.trim();
    if (word.isEmpty) return const [];
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('s.search.bilibili.com', '/main/suggest', {'term': word, 'main_ver': 'v1'}),
        headers: await _searchHeaders(),
      ),
    );
    final json = _body(response);
    final results = (json['result'] as List<Object?>?) ?? const <Object?>[];
    return [
      for (final hit in results)
        if (hit is Map) '${hit['term'] ?? hit['value'] ?? ''}'.trim(),
    ].where((word) => word.isNotEmpty).toList(growable: false);
  }

  /// Resolves [video]'s first part to a progressive address.
  Future<VodPlayInfo> play(VodVideo video, {int? cid}) async {
    final bvid = video.bvid ?? video.id;
    final partCid = cid ?? int.tryParse(await _firstCid(video)) ?? 0;
    if (partCid <= 0) throw const VodFailure('the first part names no cid');
    return await playPart(bvid: bvid, cid: partCid);
  }

  /// The definition the play endpoint is asked for: the whole ladder rather
  /// than what is about to be watched.
  ///
  /// Bilibili answers with the renditions at or below the `qn` it was given,
  /// so asking for the viewer's own tier would hide every higher definition
  /// from the answer — and from the menu that reads it. The caller picks the
  /// picture from the ladder it is handed, which is why a preference here
  /// chooses what plays and never what can be chosen.
  static const int ladderQuality = 127;

  /// Resolves one part's play data.
  ///
  /// `fnval=4048` asks for the DASH ladder — every definition the session may
  /// have, plus the sound as its own track. The muxed mp4 (`fnval=0`) tops out
  /// at 720P for a guest, so it is only asked for when [dash] is false: an
  /// engine that cannot join two essences, or a download that must be one
  /// file. A DASH answer with no audio track is marked [VodPlayInfo.silent]
  /// rather than pretending it has sound.
  ///
  /// A signed-in viewer is asked through the web player's own request first,
  /// as the reference client's web interface makes it: the unsigned
  /// `x/player/playurl` with the sign-in (`SESSDATA`, `DedeUserID`) and
  /// `platform=oc`. Where its ladder stops short, the remaining doors follow
  /// ([_ladderDoors]): the same unsigned ask with `try_look` — the web
  /// player's "let me look" flag, without which the station hands a guest
  /// nothing above 480P and with which it hands 1080P — then the signed
  /// `x/player/wbi/playurl`, then the unsigned ask carrying the site's
  /// device pair beside the sign-in. The widest ladder of the doors that
  /// answered plays, the earlier door's where two are as wide; the doors stop
  /// as soon as one reaches what the video has for a viewer without the
  /// membership — its list's best definition under [_loginLadderTop], since
  /// the rungs above that are the members' alone. A door that refuses — the
  /// risk control the reference client met — costs one request and no more;
  /// when every door refuses, the last refusal is the part's.
  ///
  /// A guest — anyone without `SESSDATA` — is asked on the unsigned door
  /// alone, with the anonymous parameters the reference's web interface
  /// sends (`try_look` among them).
  ///
  /// A non-positive [cid] — several list answers name one, and a queue
  /// restored from disk may carry zero — resolves through the page list
  /// first, so the endpoint never sees the invalid `cid=0` it answers -400
  /// to.
  Future<VodPlayInfo> playPart({required String bvid, required int cid, bool dash = true}) async {
    final partCid = cid > 0 ? cid : int.tryParse(await _firstCidByBvid(bvid)) ?? 0;
    if (partCid <= 0) throw const VodFailure('the video names no cid');
    if (!dash || !_signedIn) return await _playPartUnsigned(bvid, partCid, dash: dash);
    VodPlayInfo? widest;
    Object? refusal;
    StackTrace refusalStack = StackTrace.empty;
    for (final door in _ladderDoors) {
      VodPlayInfo? answer;
      try {
        answer = await door.ask(bvid, partCid);
      } on Object catch (error, stackTrace) {
        refusal = error;
        refusalStack = stackTrace;
        _log?.forCategory('api').info('a play door refused', fields: {'door': door.name, 'error': '$error'});
      }
      if (answer case final ladder?) {
        final top = _streamTop(ladder);
        if (widest == null || top > _streamTop(widest)) widest = ladder;
        if (top >= _wantedTop(ladder)) break;
      }
    }
    if (widest case final ladder?) return ladder;
    if (refusal case final last?) Error.throwWithStackTrace(last, refusalStack);
    throw const VodFailure('the source returned no play data');
  }

  /// The doors a signed-in viewer's DASH ladder is asked through, in
  /// [playPart]'s order.
  ///
  /// The web player's own request leads (the reference client's web
  /// interface): the unsigned `x/player/playurl` with the sign-in and
  /// `platform=oc`, carrying the login cookies and no device fingerprints.
  /// The others follow only when it stops short of what the login reaches —
  /// the same unsigned ask with `try_look`, the signed
  /// `x/player/wbi/playurl`, and the unsigned ask with the site's device
  /// pair beside the sign-in.
  List<({String name, Future<VodPlayInfo?> Function(String bvid, int cid) ask})> get _ladderDoors => [
    (name: 'web', ask: (bvid, cid) => _playPartUnsigned(bvid, cid, dash: true)),
    (name: 'look', ask: (bvid, cid) => _playPartUnsigned(bvid, cid, dash: true, look: true)),
    (name: 'signed', ask: _playPartSigned),
    (name: 'paired', ask: (bvid, cid) => _playPartUnsigned(bvid, cid, dash: true, look: true, paired: true)),
  ];

  /// The highest definition a viewer without the membership is handed (`80`,
  /// 1080P): every rung above it on a ladder is the members' alone.
  static const int _loginLadderTop = 80;

  /// The highest definition the app interface hands a viewer without the
  /// membership (`64`, 720P) — the ceiling the web page's own ladder rises
  /// above on the same archive.
  static const int guestLadderTop = 64;

  /// Whether the carried cookie carries a web session (`SESSDATA`).
  bool get _signedIn => RegExp('SESSDATA=').hasMatch(cookie);

  /// The highest definition a play answer hands a stream for; a muxed answer
  /// names none.
  static int _streamTop(VodPlayInfo info) =>
      info.videos.fold(0, (top, video) => video.quality > top ? video.quality : top);

  /// The top an answer's own ladder asks of the doors: the best definition
  /// the video is filed under (the list names the members' rungs too), under
  /// the ceiling a viewer without the membership reaches. An answer that
  /// lists no ladder is trusted at that ceiling when it hands streams and
  /// asks nothing of the doors when it hands none — nothing there says more
  /// is to be had.
  static int _wantedTop(VodPlayInfo info) {
    final listed = info.qualities.fold(0, (top, quality) => quality.qn > top ? quality.qn : top);
    if (listed > 0) return listed > _loginLadderTop ? _loginLadderTop : listed;
    return info.videos.isEmpty ? 0 : _loginLadderTop;
  }

  /// The signed door's answer for a part's DASH ladder; null when it answers
  /// nothing, so the doors below still get their turn. A refusal propagates
  /// to [playPart], which logs it and asks on.
  Future<VodPlayInfo?> _playPartSigned(String bvid, int cid) async {
    final query = await _signed({
      'bvid': bvid,
      'cid': '$cid',
      'qn': '$ladderQuality',
      'fnval': '4048',
      'fnver': '0',
      'fourk': '1',
      'platform': 'oc',
      'high_quality': '1',
      'otype': 'json',
    });
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/player/wbi/playurl', query),
        headers: await _fingerprintHeaders(),
      ),
    );
    final data = _body(response)['data'];
    return data is Map ? _playInfoOf(data, qn: ladderQuality) : null;
  }

  /// The site's headers with the whole cookie — the credential and, where
  /// the stored line carries none, the site's own device fingerprint pair
  /// borrowed as the write endpoints borrow it: the browser's play request
  /// always carries both, and the signed door reads the pair.
  Future<Map<String, String>> _fingerprintHeaders() async {
    final headers = {..._headers, 'referer': 'https://www.bilibili.com'};
    if (!RegExp('buvid3=').hasMatch(cookie)) {
      final guest = _guestCookies ?? await _fetchGuestCookies();
      if (guest.isNotEmpty) {
        _guestCookies = guest;
        headers['cookie'] = '$cookie; $guest';
      }
    }
    return headers;
  }

  /// The unsigned door: `x/player/playurl`, the reference client's web
  /// interface. The reference client that tried the signed door found it
  /// risk-controls harder, and this one's answer carries the whole
  /// `accept_quality` list.
  ///
  /// A viewer without a web session is a guest on it, whatever else the
  /// stored line carries, and gets the web player's anonymous parameters —
  /// `try_look` among them, without which the station hands a guest nothing
  /// above 480P and with which it hands 1080P. A signed-in viewer's web
  /// request sends [look] for that flag on its own, and [paired] the site's
  /// device pair beside the sign-in.
  ///
  /// `platform=oc` is the reference client's own platform value, the one
  /// whose answers the station serves at the logged-in ladder.
  Future<VodPlayInfo> _playPartUnsigned(
    String bvid,
    int partCid, {
    required bool dash,
    bool look = false,
    bool paired = false,
  }) async {
    final play = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/player/playurl', {
          'bvid': bvid,
          'cid': '$partCid',
          'qn': '$ladderQuality',
          'fnval': dash ? '4048' : '0',
          'fnver': '0',
          'fourk': '1',
          'platform': 'oc',
          'otype': 'json',
          if (look) 'try_look': '1',
          if (!_signedIn) ..._guestParams,
        }),
        headers: paired ? await _fingerprintHeaders() : _playHeaders,
      ),
    );
    final data = _body(play)['data'];
    if (data is! Map) {
      throw const VodFailure('the source returned no play data');
    }
    return _playInfoOf(data, qn: ladderQuality);
  }

  /// Resolves one part's download address: the muxed MP4 (`fnval=0`) served
  /// as a single file, which a plain HTTP download can keep as it is.
  ///
  /// The play endpoint answers a DASH ladder only for some sign-in states;
  /// the answer then names a picture-only rendition, whose
  /// [VodPlayInfo.silent] says so.
  Future<VodPlayInfo> downloadPart({required String bvid, required int cid, int qn = 64}) async {
    final play = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/player/playurl', {
          'bvid': bvid,
          'cid': '$cid',
          'qn': '$qn',
          'fnval': '0',
          'fnver': '0',
          'fourk': '1',
          'platform': 'oc',
          'otype': 'json',
          if (!_signedIn) ..._guestParams,
        }),
        headers: _playHeaders,
      ),
    );
    final data = _body(play)['data'];
    if (data is! Map) throw const VodFailure('the source returned no download data');
    return _playInfoOf(data, qn: qn);
  }

  /// Resolves one part's guest preview: the muxed MP4 the web player hands a
  /// no-credential session (`platform=html5`, `try_look`), unsigned and
  /// served by the CDN where the credential ladder's signed `pc` addresses
  /// are refused. It tops out at the preview ladder's own tier — the last
  /// rung under a DASH answer's mirrors and a logged-in muxed answer, the
  /// picture that keeps the page watching when both of those fail to open.
  Future<VodPlayInfo> playPartPreview({required String bvid, required int cid}) async {
    final play = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/player/playurl', {
          'bvid': bvid,
          'cid': '$cid',
          'qn': '80',
          'fnval': '0',
          'fnver': '0',
          'fourk': '1',
          'platform': 'html5',
          'high_quality': '1',
          'otype': 'json',
          ..._guestParams,
        }),
        // No credential on the preview ask: the ladder it names is the
        // anonymous one, and a session cookie on it reads as a mixed
        // request the endpoint answers short.
        headers: {'user-agent': userAgent, 'referer': 'https://www.bilibili.com'},
      ),
    );
    final data = _body(play)['data'];
    if (data is! Map) throw const VodFailure('the source returned no play data');
    return _playInfoOf(data, qn: 80);
  }

  /// The anonymous preview parameters the web player sends when no cookie is
  /// present (the reference TV client's risk-control lesson).
  Map<String, String> get _guestParams => const {
    'web_location': '1315873',
    'gaia_source': 'pre-load',
    'isGaiaAvoided': 'true',
    'try_look': '1',
  };

  /// One part's danmaku track, as the platform serves it: the Bilibili XML
  /// (`<d p="time,mode,size,color,unix,pool,user,row">text</d>`).
  ///
  /// The endpoint caps a part at the first thousand lines for a guest, which
  /// is the same window the web player shows; it asks for no credential, but
  /// wants the site as its referer.
  Future<String> danmakuXml(int cid) async {
    if (cid <= 0) throw const VodFailure('the part names no cid');
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/v1/dm/list.so', {'oid': '$cid'}),
        headers: _headers,
      ),
    );
    if (!response.isOk) {
      throw VodFailure('HTTP ${response.statusCode}', statusCode: response.statusCode);
    }
    return response.text;
  }

  /// The part's protobuf danmaku windows (`x/v2/dm/web/seg.so`), read in
  /// order until the station answers an empty one — the track every
  /// archive is served from, the XML door above being the fallback for a
  /// reader this one cannot reach. Each window is raw `DmSegMobileReply`
  /// bytes; the decoder walks its own wire format.
  Future<List<List<int>>> danmakuSegments({required int cid, required int aid, String? bvid}) async {
    if (cid <= 0) throw const VodFailure('the part names no cid');
    final segments = <List<int>>[];
    for (var index = 1; index <= 60; index++) {
      final response = await http.send(
        LiveRequest.custom(
          method: 'GET',
          url: Uri.https('api.bilibili.com', '/x/v2/dm/web/seg.so', {
            'type': '1',
            'oid': '$cid',
            'pid': '$aid',
            'segment_index': '$index',
          }),
          headers: {
            ..._headers,
            'referer': bvid == null || bvid.isEmpty
                ? 'https://www.bilibili.com/'
                : 'https://www.bilibili.com/video/$bvid/',
          },
        ),
      );
      // Past the part's last window the station answers an empty body —
      // the loop's own floor.
      if (!response.isOk || response.bodyBytes.isEmpty) break;
      segments.add(response.bodyBytes);
    }
    if (segments.isEmpty) throw const VodFailure('the station answered no danmaku window');
    return segments;
  }

  /// The player's own extras for one part (`/x/player/wbi/v2`): the marked
  /// moments, the subtitle tracks and the scrub filmstrip.
  ///
  /// A guest gets the marked moments and little else — the station holds the
  /// subtitle list and the filmstrip back until the viewer signs in, and the
  /// answer's own `need_login_subtitle` says so. A refusal or a shape this
  /// reader does not know answers as an empty extras record rather than a
  /// failure: the picture plays whether or not the station named its chapters.
  Future<VodPlayerExtra> playerExtra({required String bvid, required int cid}) async {
    if (cid <= 0) throw const VodFailure('the part names no cid');
    try {
      final query = await _signed({'bvid': bvid, 'cid': '$cid', 'web_location': '1315873'});
      final response = await http.send(
        LiveRequest.custom(
          method: 'GET',
          url: Uri.https('api.bilibili.com', '/x/player/wbi/v2', query),
          headers: {..._headers, 'referer': 'https://www.bilibili.com'},
        ),
      );
      final data = _body(response)['data'];
      if (data is! Map) return const VodPlayerExtra();
      return _playerExtraOf(data);
    } on Object {
      return const VodPlayerExtra();
    }
  }

  /// One subtitle track's lines. [url] comes from the track list and is a
  /// source-signed address, so it is asked exactly as it was given.
  Future<List<VodSubtitleLine>> subtitleLines(String url) async {
    if (url.isEmpty) return const [];
    final uri = Uri.parse(_https(url));
    final response = await http.send(
      LiveRequest.custom(method: 'GET', url: uri, headers: {..._headers, 'referer': 'https://www.bilibili.com'}),
    );
    if (!response.isOk) throw VodFailure('HTTP ${response.statusCode}', statusCode: response.statusCode);
    final decoded = jsonDecode(response.text);
    if (decoded is! Map) return const [];
    final body = decoded['body'];
    if (body is! List) return const [];
    return [
      for (final line in body)
        if (line is Map && '${line['content'] ?? ''}'.trim().isNotEmpty)
          VodSubtitleLine(
            start: Duration(milliseconds: ((_numOf(line['from']) ?? 0) * 1000).round()),
            end: Duration(milliseconds: ((_numOf(line['to']) ?? 0) * 1000).round()),
            text: '${line['content']}'.trim(),
          ),
    ];
  }

  /// The extras read off a player answer's data: [VodPlayerExtra]'s fields in
  /// the order the station lays them out, each defended against a shape it
  /// has not sent this time.
  VodPlayerExtra _playerExtraOf(Map<Object?, Object?> data) {
    final points = data['view_points'];
    final subtitle = data['subtitle'];
    final tracks = subtitle is Map ? subtitle['subtitles'] : null;
    return VodPlayerExtra(
      chapters: [for (final point in points is List ? points : const <Object?>[]) ?_chapterOf(point)],
      subtitles: [for (final track in tracks is List ? tracks : const <Object?>[]) ?_subtitleOf(track)],
      preview: _seekPreviewOf(data['video_shot']),
      needsLoginForSubtitles: data['need_login_subtitle'] == true,
      // The station's own record of where this viewer stopped, on any
      // device — the answer a signed-in reader gets beside the tracks.
      lastPlayTime: _secondsOf(data['last_play_time']),
      lastPlayCid: _intOf(data['last_play_cid']),
    );
  }

  /// One marked moment: the station names it and says where it stands, and
  /// sends its own thumbnail beside it when it has one.
  static VodChapter? _chapterOf(Object? point) {
    if (point is! Map) return null;
    final title = '${point['content'] ?? ''}'.trim();
    if (title.isEmpty) return null;
    final from = _intOf(point['from']);
    if (from == null || from < 0) return null;
    return VodChapter(
      title: title,
      at: Duration(seconds: from),
      coverUrl: _coverOf(point['imgUrl'] ?? point['img_url']),
      kind: _intOf(point['type']) ?? 0,
    );
  }

  /// One subtitle track: its words live at [VodSubtitleTrack.url], and a
  /// track the source generated itself is marked so the viewer can tell.
  static VodSubtitleTrack? _subtitleOf(Object? track) {
    if (track is! Map) return null;
    final url = '${track['subtitle_url'] ?? ''}'.trim();
    if (url.isEmpty) return null;
    return VodSubtitleTrack(
      id: '${track['id'] ?? track['id_string'] ?? ''}',
      language: '${track['lan'] ?? ''}'.trim(),
      languageName: '${track['lan_doc'] ?? ''}'.trim(),
      url: url,
      auto: (_intOf(track['ai_type']) ?? 0) != 0,
    );
  }

  /// The scrub filmstrip, and only when the answer says every figure the
  /// renderer needs and asks the CDN for one frame per address: a template,
  /// its per-frame crop, a frame's size, its step and its count. A partial
  /// shape answers null, so the player falls back to the chapter's own
  /// thumbnail rather than drawing a sheet it was never told the grid of.
  VodSeekPreview? _seekPreviewOf(Object? shot) {
    if (shot is! Map) return null;
    final template = '${shot['img_url_template'] ?? shot['img_url'] ?? ''}'.trim();
    if (!template.contains('%ST') || !template.contains('@m_')) return null;
    final width = _intOf(shot['img_width']);
    final height = _intOf(shot['img_height']);
    final stepMs = _intOf(shot['timespan']) ?? _intOf(shot['time_span']) ?? 10000;
    final count = _intOf(shot['total']) ?? (_intOf(shot['x']) ?? 10) * (_intOf(shot['y']) ?? 10);
    if (width == null || height == null || width <= 0 || height <= 0 || stepMs <= 0 || count <= 0) return null;
    return VodSeekPreview(
      template: template,
      frameWidth: width,
      frameHeight: height,
      step: Duration(milliseconds: stepMs),
      frames: count,
    );
  }

  /// A number the source wrote as either shape.
  static double? _numOf(Object? value) => value is num ? value.toDouble() : double.tryParse('${value ?? ''}'.trim());

  /// The headers a search asks with: Bilibili's search endpoint wants the
  /// search site as its referer, and risk-controls a bare request — a guest
  /// gets through once the fingerprint cookies are there.
  Future<Map<String, String>> _searchHeaders() async {
    final headers = {..._headers, 'referer': 'https://search.bilibili.com'};
    if (cookie.trim().isNotEmpty) return headers;
    final guest = _guestCookies ?? await _fetchGuestCookies();
    if (guest.isNotEmpty) {
      _guestCookies = guest;
      headers['cookie'] = guest;
    }
    return headers;
  }

  /// The 番剧/影视 hits of a search — the platform names seasons here, so the
  /// cards open a season's page rather than an archive. [bangumi] picks
  /// 番剧 (`media_bangumi`) over 影视 (`media_ft`).
  Future<VodSeasonSearchPage> searchMedia(
    String keyword, {
    required bool bangumi,
    int page = 1,
    int pageSize = 20,
  }) async {
    final answer = await _searchType(
      keyword,
      type: bangumi ? 'media_bangumi' : 'media_ft',
      page: page,
      pageSize: pageSize,
    );
    return VodSeasonSearchPage(
      seasons: [for (final hit in answer.results) ?_seasonOfSearch(hit)],
      hasMore: answer.hasMore,
    );
  }

  /// The user hits of a search (`bili_user`).
  ///
  /// [userType] narrows the hits — 0 everyone, 1 uploaders, 2 plain
  /// members, 3 verified accounts — and [order] sorts them: `0` the
  /// station's own, `fans` by followers, `level` by level, [ascending]
  /// turning either around.
  Future<VodUserSearchPage> searchUsers(
    String keyword, {
    int page = 1,
    int pageSize = 20,
    int userType = 0,
    String order = '0',
    bool ascending = false,
  }) async {
    final answer = await _searchType(
      keyword,
      type: 'bili_user',
      page: page,
      pageSize: pageSize,
      extra: {'user_type': '$userType', 'order': order, 'order_sort': ascending ? '1' : '0'},
    );
    return VodUserSearchPage(users: [for (final hit in answer.results) ?_userOf(hit)], hasMore: answer.hasMore);
  }

  /// One uploader's card (`web-interface/card`): the name, the face, the
  /// signature, the follower count and — where the station counts it — the
  /// archive count. A shut, private or missing account answers no card, and
  /// so does a station that refuses the call: null then, and the page keeps
  /// the two lines the archive's own detail carries.
  Future<VodUser?> user(int mid) async {
    if (mid <= 0) return null;
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/card', {'mid': '$mid'}),
        headers: await _searchHeaders(),
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) return null;
    final card = data['card'];
    if (card is! Map) return null;
    final name = _plain('${card['name'] ?? ''}');
    if (name.isEmpty) return null;
    // The space's banner rides beside the card (`space.simg`) — the head
    // picture a space page hangs its identity on.
    final space = data['space'];
    return VodUser(
      mid: _intOf(card['mid']) ?? mid,
      name: name,
      avatar: _coverOf(card['face']),
      sign: '${card['sign'] ?? ''}'.trim(),
      banner: _coverOf(space is Map ? space['simg'] : null),
      fans: _intOf(card['fans']),
      videoCount: _intOf(data['archive_count']),
      // The card spells the following count `friend` and, on older answers,
      // `attention`; the likes are the whole account's, beside the card.
      following: _intOf(card['friend']) ?? _intOf(card['attention']),
      likes: _intOf(data['like_num']),
    );
  }

  /// The live-room hits of a search (`live_room`).
  Future<VodLiveRoomSearchPage> searchLiveRooms(String keyword, {int page = 1, int pageSize = 20}) async {
    final answer = await _searchType(keyword, type: 'live_room', page: page, pageSize: pageSize);
    return VodLiveRoomSearchPage(rooms: [for (final hit in answer.results) ?_liveRoomOf(hit)], hasMore: answer.hasMore);
  }

  /// The generic answer behind the typed searches: the raw hits, whether
  /// another page follows, and the whole count when the answer names one.
  ///
  /// The signed table (`wbi/search/type`) is the one the site's own search
  /// page rides; the unsigned one beneath it is the door a reader the
  /// signature refuses has always used. [extra] carries a kind's own
  /// conditions. The signed table fixes its page at twenty hits, so
  /// [pageSize] names the fallback's window only.
  Future<({List<Object?> results, bool hasMore, int? total})> _searchType(
    String keyword, {
    required String type,
    required int page,
    required int pageSize,
    Map<String, String> extra = const {},
  }) async {
    try {
      final query = await _signed({'search_type': type, 'keyword': keyword, 'page': '$page', ...extra});
      final response = await http.send(
        LiveRequest.custom(
          method: 'GET',
          url: Uri.https('api.bilibili.com', '/x/web-interface/wbi/search/type', query),
          headers: await _searchHeaders(),
        ),
      );
      return _searchAnswer(response, page: page, window: 20);
    } on VodFailure {
      final window = pageSize.clamp(1, 50);
      final response = await http.send(
        LiveRequest.custom(
          method: 'GET',
          url: Uri.https('api.bilibili.com', '/x/web-interface/search/type', {
            'search_type': type,
            'keyword': keyword,
            'page': '$page',
            'page_size': '$window',
            ...extra,
          }),
          headers: await _searchHeaders(),
        ),
      );
      return _searchAnswer(response, page: page, window: window);
    }
  }

  /// One search answer's hits and paging: the page count when the answer
  /// gives one, else the whole count against the window, else the hits
  /// themselves.
  ({List<Object?> results, bool hasMore, int? total}) _searchAnswer(
    LiveResponse response, {
    required int page,
    required int window,
  }) {
    final data = _body(response)['data'];
    if (data is! Map) return (results: const <Object?>[], hasMore: false, total: null);
    final results = (data['result'] as List<Object?>?) ?? const <Object?>[];
    final pages = _intOf(data['numPages']);
    final total = _intOf(data['numResults']);
    final hasMore = pages != null
        ? page < pages
        : total != null
        ? page * window < total
        : results.isNotEmpty;
    return (results: results, hasMore: hasMore, total: total);
  }

  /// One 番剧/影视 hit as a season card: the score and the type's own name.
  static VodSeason? _seasonOfSearch(Object? hit) {
    if (hit is! Map) return null;
    final seasonId = _intOf(hit['season_id']) ?? 0;
    final title = _plain('${hit['title'] ?? ''}');
    if (seasonId == 0 || title.isEmpty) return null;
    final score = hit['media_score'];
    final value = score is Map ? score['score'] : null;
    return VodSeason(
      seasonId: seasonId,
      episodeId: _intOf(hit['episode_id']),
      title: title,
      subtitle: '${hit['season_type_name'] ?? ''}'.trim(),
      coverUrl: _coverOf(hit['cover']),
      rating: value is num ? '$value' : (value is String && value.trim().isNotEmpty ? value.trim() : null),
      evaluate: '${hit['desc'] ?? ''}'.trim(),
    );
  }

  /// One user hit.
  static VodUser? _userOf(Object? hit) {
    if (hit is! Map) return null;
    final mid = _intOf(hit['mid']) ?? int.tryParse('${hit['mid'] ?? ''}') ?? 0;
    final name = _plain('${hit['uname'] ?? ''}');
    if (mid == 0 || name.isEmpty) return null;
    return VodUser(
      mid: mid,
      name: name,
      avatar: _coverOf(hit['upic']),
      sign: '${hit['usign'] ?? ''}'.trim(),
      fans: _intOf(hit['fans']),
      videoCount: _intOf(hit['videos']),
    );
  }

  /// One row of a viewer's followings list, as that list names them: `mid`,
  /// `uname`, `face` and `sign`.
  static VodUser? _followingOf(Object? row) {
    if (row is! Map) return null;
    final mid = _intOf(row['mid']) ?? 0;
    final name = _plain('${row['uname'] ?? ''}');
    if (mid <= 0 || name.isEmpty) return null;
    return VodUser(mid: mid, name: name, avatar: _coverOf(row['face']), sign: '${row['sign'] ?? ''}'.trim());
  }

  /// One live-room hit.
  static VodLiveRoom? _liveRoomOf(Object? hit) {
    if (hit is! Map) return null;
    final roomId = _intOf(hit['roomid']) ?? 0;
    final title = _plain('${hit['title'] ?? ''}');
    if (roomId == 0 || title.isEmpty) return null;
    final anchor = '${hit['uname'] ?? ''}'.trim();
    return VodLiveRoom(
      roomId: roomId,
      title: title,
      coverUrl: _coverOf(hit['cover'] ?? hit['user_cover']),
      anchor: anchor.isEmpty ? null : anchor,
      avatar: _coverOf(hit['uface']),
      online: _intOf(hit['online']),
    );
  }

  /// The guest fingerprint pair (`buvid3`, `buvid4`) from the site's own
  /// endpoint; empty when the answer is unusable, so a search still asks
  /// and reports the block if it comes.
  Future<String> _fetchGuestCookies() async {
    try {
      final response = await http.send(
        LiveRequest.custom(
          method: 'GET',
          url: Uri.https('api.bilibili.com', '/x/frontend/finger/spi'),
          headers: {'user-agent': userAgent, 'referer': 'https://www.bilibili.com'},
        ),
      );
      final data = _body(response)['data'];
      if (data is! Map) return '';
      final third = '${data['b_3'] ?? ''}'.trim();
      final fourth = '${data['b_4'] ?? ''}'.trim();
      return [if (third.isNotEmpty) 'buvid3=$third', if (fourth.isNotEmpty) 'buvid4=$fourth'].join('; ');
    } on Object {
      return '';
    }
  }

  /// The audio renditions of [video]'s first part — 音乐模式 plays the sound
  /// and never needs the picture, so the DASH audio ladder is the right
  /// answer here where the video page needed the muxed mp4. Best first: the
  /// answer's own order is not guaranteed, so the ladder sorts by bitrate.
  Future<List<VodAudioStream>> audioStreams(VodVideo video) async {
    final cid = await _firstCid(video);
    final play = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/player/playurl', {
          'bvid': video.bvid ?? video.id,
          'cid': cid,
          'fnval': '16',
          'fourk': '1',
        }),
        headers: _headers,
      ),
    );
    final data = _body(play)['data'];
    final dash = data is Map ? data['dash'] : null;
    if (dash is! Map) throw const VodFailure('the video offered no audio stream');
    final audio = (dash['audio'] as List<Object?>?) ?? const <Object?>[];
    final flac = dash['flac'];
    final flacAudio = flac is Map ? flac['audio'] : null;
    final streams = <VodAudioStream>[
      for (final item in [...audio, ?flacAudio])
        if (item is Map && item['baseUrl'] is String && (item['baseUrl'] as String).isNotEmpty)
          VodAudioStream(
            id: _intOf(item['id']) ?? 0,
            url: item['baseUrl'] as String,
            bandwidth: _intOf(item['bandwidth']),
            codecs: item['codecs'] is String ? item['codecs'] as String : null,
          ),
    ];
    if (streams.isEmpty) throw const VodFailure('the video offered no audio stream');
    streams.sort((a, b) => (b.bandwidth ?? 0).compareTo(a.bandwidth ?? 0));
    return streams;
  }

  /// The first part's cid, through the page list.
  Future<String> _firstCid(VodVideo video) => _firstCidByBvid(video.bvid ?? video.id);

  Future<String> _firstCidByBvid(String bvid) async {
    final pages = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/player/pagelist', {'bvid': bvid}),
        headers: _headers,
      ),
    );
    final pageList = _body(pages)['data'];
    final first = pageList is List && pageList.isNotEmpty ? pageList.first : null;
    final cid = first is Map ? '${first['cid'] ?? ''}' : '';
    if (cid.isEmpty) {
      throw const VodFailure('the video names no cid');
    }
    return cid;
  }

  /// The first video a search returns for [keyword], or null.
  Future<VodVideo?> first(String keyword) async {
    final page = await search(keyword, pageSize: 1);
    return page.videos.isEmpty ? null : page.videos.first;
  }

  // ---------------------------------------------------------------------------
  // Account, home, dynamics, comments and the personal lists
  // ---------------------------------------------------------------------------

  /// The viewer's account as the nav endpoint sees it. A guest is a
  /// logged-out record, not a failure: the envelope's `-101` is the normal
  /// guest answer and its data is what tells the app to offer a sign-in.
  Future<VodAccount> account() async {
    final response = await http.send(
      LiveRequest.custom(method: 'GET', url: Uri.https('api.bilibili.com', '/x/web-interface/nav'), headers: _headers),
    );
    if (response.statusCode != 200) {
      throw VodFailure('HTTP ${response.statusCode}', statusCode: response.statusCode);
    }
    final json = _tryDecode(response.text);
    if (json is Map && _intOf(json['code']) == -101) {
      return const VodAccount(isLogin: false);
    }
    final data = _body(response)['data'];
    if (data is! Map) throw const VodFailure('the account answer carried no data');
    final name = '${data['uname'] ?? ''}'.trim();
    final face = '${data['face'] ?? ''}'.trim();
    return VodAccount(
      isLogin: data['isLogin'] == true,
      mid: _intOf(data['mid']),
      name: name.isEmpty ? null : name,
      avatar: face.isEmpty ? null : _https(face),
    );
  }

  /// The home recommendation feed, page by page — every page is a fresh draw,
  /// which is why it is paged rather than cursored.
  Future<VodRecommendPage> recommend({int page = 1, int pageSize = 30}) async {
    final query = await _signed({'fresh_type': '4', 'ps': '$pageSize', 'fresh_idx': '$page', 'fresh_idx_1h': '$page'});
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/wbi/index/top/feed/rcmd', query),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    final items = data is Map ? (data['item'] as List<Object?>?) ?? const <Object?>[] : const <Object?>[];
    return VodRecommendPage(
      videos: [
        for (final item in items)
          if (item is Map) ?_listVideoOf(item),
      ],
      page: page,
    );
  }

  /// The signed-in viewer's dynamic feed. [offset] is the cursor a previous
  /// page answered with; null asks the first page.
  Future<VodDynamicPage> dynamics({String? offset}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/polymer/web-dynamic/v1/feed/all', {
          'timezone_offset': '-480',
          'type': 'all',
          'page': '1',
          'offset': ?offset,
        }),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) return const VodDynamicPage(items: [], hasMore: false);
    final items = (data['items'] as List<Object?>?) ?? const <Object?>[];
    final cursor = '${data['offset'] ?? ''}'.trim();
    return VodDynamicPage(
      items: [for (final item in items) ?_dynamicOf(item)],
      offset: cursor.isEmpty ? null : cursor,
      hasMore: data['has_more'] == true,
    );
  }

  /// One space's dynamic feed (动态), cursored — the space reader of the
  /// same feed the viewer's own answers, so its posts ride the same parser.
  /// The ask needs the viewer's own cookies: the station answers a guest
  /// with the risk page, which the caller reports as a failed load.
  Future<VodDynamicPage> spaceDynamics(int mid, {String? offset}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/polymer/web-dynamic/v1/feed/space', {
          'host_mid': '$mid',
          'timezone_offset': '-480',
          if (offset != null && offset.isNotEmpty) 'offset': offset,
        }),
        headers: {..._headers, 'referer': 'https://space.bilibili.com/$mid/'},
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) return const VodDynamicPage(items: [], hasMore: false);
    final items = (data['items'] as List<Object?>?) ?? const <Object?>[];
    final cursor = '${data['offset'] ?? ''}'.trim();
    return VodDynamicPage(
      items: [for (final item in items) ?_dynamicOf(item)],
      offset: cursor.isEmpty ? null : cursor,
      hasMore: data['has_more'] == true,
    );
  }

  /// One page of an archive's comments; [sort] 1 is by likes (the hot
  /// list), 2 by time. The wbi main table is the endpoint the station's
  /// own reader rides; the legacy table stays beneath it as the fallback
  /// for a reader the main table's signature refuses.
  Future<VodCommentPage> comments(int aid, {int page = 1, int pageSize = 20, int sort = 1}) async {
    final pageNumber = page < 1 ? 1 : page;
    final size = pageSize.clamp(1, 20);
    try {
      final query = await _signed({
        'oid': '$aid',
        'type': '1',
        'mode': sort == 2 ? '2' : '3',
        // The numbered page rides the cursor's own shape: a standing
        // offset with the page number in it, the jump the station accepts
        // from its web reader.
        'pagination_str': pageNumber <= 1
            ? '{"offset":""}'
            : '{"offset":"{\\"type\\":1,\\"direction\\":1,\\"data\\":{\\"pn\\":$pageNumber}}"}',
        'plat': '1',
      });
      final response = await http.send(
        LiveRequest.custom(
          method: 'GET',
          url: Uri.https('api.bilibili.com', '/x/v2/reply/wbi/main', query),
          headers: {..._headers, 'referer': 'https://www.bilibili.com/'},
        ),
      );
      final data = _body(response)['data'];
      if (data is! Map) return const VodCommentPage(comments: [], total: 0, hasMore: false);
      final floor = _commentFloor(data);
      final cursor = data['cursor'];
      final ended = cursor is Map && cursor['is_end'] == true;
      final allCount = cursor is Map ? _intOf(cursor['all_count']) : null;
      final total = allCount ?? floor.replies.length;
      // The cursor's count is the station's "全部评论" figure — the replies
      // under the floors (楼中楼) are in it. A page that already carries every
      // top-level floor — the count less the replies these floors gathered,
      // less the floors themselves — has nothing left to walk to, whatever
      // `is_end` says: a two-floor archive whose cursor still answered
      // "not the end" used to offer a load-more that brought the same two.
      // Without a count to read, the cursor's own word stands.
      final floorsLeft = allCount == null
          ? null
          : allCount -
                floor.replies.fold<int>(0, (sum, comment) => sum + (comment.replyCount ?? 0)) -
                floor.replies.length;
      return VodCommentPage(
        comments: floor.replies,
        total: total,
        hasMore: !ended && floor.replies.isNotEmpty && (floorsLeft ?? 1) > 0,
        inputDisabled: floor.inputDisabled,
        inputHint: floor.inputHint,
        uploaderMid: floor.uploaderMid,
      );
    } on VodFailure {
      // The main table refused this reader — the legacy table stays, the
      // door the guests' readers have used for years.
      final response = await http.send(
        LiveRequest.custom(
          method: 'GET',
          url: Uri.https('api.bilibili.com', '/x/v2/reply', {
            'type': '1',
            'oid': '$aid',
            'sort': '$sort',
            'pn': '$pageNumber',
            'ps': '$size',
            'nohot': '1',
          }),
          headers: _headers,
        ),
      );
      final data = _body(response)['data'];
      if (data is! Map) return const VodCommentPage(comments: [], total: 0, hasMore: false);
      final floor = _commentFloor(data);
      final stats = data['page'];
      final total = stats is Map ? (_intOf(stats['count']) ?? floor.replies.length) : floor.replies.length;
      return VodCommentPage(
        comments: floor.replies,
        total: total,
        hasMore: pageNumber * size < total,
        inputDisabled: floor.inputDisabled,
        inputHint: floor.inputHint,
        uploaderMid: floor.uploaderMid,
      );
    }
  }

  /// The comments floor the two comment tables share: the uploader, the
  /// replies with the pinned ones leading, and what the answer says about
  /// writing there.
  ///
  /// The main table pins under `top` (`upper` for the uploader's own pick),
  /// the legacy one under `upper.top`; `top_replies` rides the main table
  /// only. A pinned reply also stands in the plain list, so the ids already
  /// pinned are left out of the rest.
  static ({List<VodComment> replies, int? uploaderMid, bool inputDisabled, String inputHint}) _commentFloor(
    Map<Object?, Object?> data,
  ) {
    final upper = data['upper'];
    final upperMid = upper is Map ? _intOf(upper['mid']) : null;
    final top = data['top'];
    final pinned = [
      if (top is Map) ?_commentOf(top['upper'], uploaderMid: upperMid, pinned: true),
      for (final reply in (data['top_replies'] as List<Object?>?) ?? const <Object?>[])
        ?_commentOf(reply, uploaderMid: upperMid, pinned: true),
      if (upper is Map) ?_commentOf(upper['top'], uploaderMid: upperMid, pinned: true),
    ];
    final pinnedIds = {for (final comment in pinned) comment.id};
    final control = data['control'];
    final closed = control is Map && control['input_disable'] == true;
    final hint = switch (control) {
      final Map<Object?, Object?> control when closed =>
        '${control['bg_text'] ?? control['answer_guide_text'] ?? ''}'.trim(),
      _ => '',
    };
    return (
      uploaderMid: upperMid,
      inputDisabled: closed,
      inputHint: hint,
      replies: [
        ...pinned,
        for (final reply in (data['replies'] as List<Object?>?) ?? const <Object?>[])
          if (_commentOf(reply, uploaderMid: upperMid) case final comment? when !pinnedIds.contains(comment.id))
            comment,
      ],
    );
  }

  /// The signed-in viewer's 稍后再看 list.
  Future<List<VodVideo>> watchLater() async {
    final response = await http.send(
      LiveRequest.custom(method: 'GET', url: Uri.https('api.bilibili.com', '/x/v2/history/toview'), headers: _headers),
    );
    final data = _body(response)['data'];
    final list = data is Map ? (data['list'] as List<Object?>?) ?? const <Object?>[] : const <Object?>[];
    return [
      for (final item in list)
        if (item is Map) ?_listVideoOf(item),
    ];
  }

  /// Removes one archive from the 稍后再看 list
  /// (`x/v2/history/toview/del`). The endpoint takes one row per call and
  /// wants the same ids the list answered with — [bvid] for an archive,
  /// [aid] standing in for a row that named only the number.
  Future<void> watchLaterDel({String? bvid, int? aid}) async {
    final hasBvid = bvid != null && bvid.isNotEmpty;
    final hasAid = aid != null && aid > 0;
    if (!hasBvid && !hasAid) {
      throw const VodFailure('the row names no archive to remove');
    }
    await _postForm('/x/v2/history/toview/del', {if (hasBvid) 'bvid': bvid, if (hasAid) 'aid': '$aid'});
  }

  /// Adds one archive to the 稍后再看 list (`x/v2/history/toview/add`) —
  /// the list [watchLater] reads and [watchLaterDel] edits. The station caps
  /// the list and refuses an archive it already holds; both answers come
  /// back as business codes the shared verdict reports.
  Future<void> watchLaterAdd({required int aid}) async {
    if (aid <= 0) {
      throw const VodFailure('the row names no archive to add');
    }
    await _postForm('/x/v2/history/toview/add', {'aid': '$aid'});
  }

  /// The signed-in viewer's watch history, cursor-paged. [viewAt] is the
  /// previous page's cursor (the answer's own `cursor.view_at`, an epoch
  /// second); 0 opens at the newest. Only archive and season rows survive —
  /// lives and articles have no door this module opens, the reference
  /// client's own filter.
  Future<({List<VodHistoryItem> items, int? cursor})> historyCursor({int viewAt = 0, int ps = 20}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/history/cursor', {
          'max': '0',
          'business': '',
          'view_at': '$viewAt',
          'ps': '${ps.clamp(1, 50)}',
        }),
        headers: {..._headers, 'referer': 'https://www.bilibili.com/'},
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) return const (items: <VodHistoryItem>[], cursor: null);
    // The answer's rows live under `list` (the reference client's model);
    // `items` is read too, for an endpoint that ever renames it back.
    final rows = (data['list'] ?? data['items']) as List<Object?>? ?? const <Object?>[];
    final items = [
      for (final row in rows)
        if (row is Map) ?_historyOf(row),
    ];
    final cursor = data['cursor'];
    final next = cursor is Map ? _intOf(cursor['view_at']) : null;
    return (items: items, cursor: next);
  }

  /// One row of the history-cursor answer.
  VodHistoryItem? _historyOf(Map<Object?, Object?> row) {
    final nested = row['history'];
    final history = nested is Map ? nested : const <Object?, Object?>{};
    final business = '${history['business'] ?? ''}'.trim();
    if (business != 'archive' && business != 'pgc') return null;
    final title = _plain('${row['title'] ?? ''}').trim();
    if (title.isEmpty) return null;
    final viewAt = _intOf(row['view_at']);
    return VodHistoryItem(
      title: title,
      longTitle: _plain('${row['long_title'] ?? ''}').trim(),
      cover: _coverOf(row['cover']) ?? '',
      uploaderName: '${row['author_name'] ?? ''}'.trim(),
      uploaderFace: _coverOf(row['author_face']) ?? '',
      uploaderMid: _intOf(row['author_mid']) ?? 0,
      viewedAt: viewAt == null || viewAt <= 0 ? null : DateTime.fromMillisecondsSinceEpoch(viewAt * 1000),
      progress: _intOf(row['progress']) ?? -1,
      duration: _intOf(row['duration']) ?? 0,
      badge: '${row['badge'] ?? ''}'.trim(),
      showTitle: _plain('${row['show_title'] ?? ''}').trim(),
      bvid: '${history['bvid'] ?? ''}'.trim(),
      aid: _intOf(history['oid']) ?? 0,
      epid: _intOf(history['epid']) ?? 0,
      cid: _intOf(history['cid']) ?? 0,
      page: _intOf(history['page']) ?? 0,
      part: _plain('${history['part'] ?? ''}').trim(),
      business: business,
      isFavourite: (_intOf(row['is_fav']) ?? 0) == 1,
      tagName: '${row['tag_name'] ?? ''}'.trim(),
      liveStatus: _intOf(row['live_status']) ?? 0,
      newDesc: _plain('${row['new_desc'] ?? ''}').trim(),
      isFinished: (_intOf(row['is_finish']) ?? 0) == 1,
    );
  }

  // ---------------------------------------------------------------------------
  // Favourite folders (收藏夹)
  // ---------------------------------------------------------------------------

  /// The folders [mid] created (默认收藏夹 included), names and counts —
  /// the shelf the music module's 收藏夹 section lists before a folder is
  /// opened. The parameter spells `up_mid` with the underscore: `upmid`
  /// reads as a missing parameter and the endpoint answers `-400` (the
  /// 收藏 tab's folder shelf never loading). A guest gets an empty answer
  /// rather than a refusal, which the caller's own sign-in check handles.
  Future<List<VodFavFolder>> createdFavFolders(int mid, {int? rid}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/v3/fav/folder/created/list-all', {
          'up_mid': '$mid',
          // Naming an archive has every folder answer whether it already
          // holds it — the pre-check a folder picker starts from.
          if (rid != null && rid > 0) ...{'rid': '$rid', 'type': '2'},
        }),
        headers: {..._headers, 'referer': 'https://space.bilibili.com/$mid/'},
      ),
    );
    final data = _body(response)['data'];
    final list = data is Map ? (data['list'] as List<Object?>?) ?? const <Object?>[] : const <Object?>[];
    return [
      for (final item in list)
        if (item is Map) ?_favFolderOf(item, mid),
    ];
  }

  /// The folders [mid] collected from other members, paged — the shelf under
  /// the viewer's own.
  Future<({List<VodFavFolder> items, bool hasMore})> collectedFavFolders(int mid, {int page = 1}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/v3/fav/folder/collected/list', {
          'up_mid': '$mid',
          'pn': '$page',
          'ps': '20',
        }),
        headers: {..._headers, 'referer': 'https://space.bilibili.com/$mid/'},
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) return const (items: <VodFavFolder>[], hasMore: false);
    final list = (data['list'] as List<Object?>?) ?? const <Object?>[];
    final folders = [
      for (final item in list)
        if (item is Map) ?_favFolderOf(item, mid),
    ];
    final total = _intOf(data['total']) ?? 0;
    return (items: folders, hasMore: page * 20 < total);
  }

  /// One folder's contents, newest-added first, paged. Works for a folder of
  /// the viewer's own and a collected one alike — the endpoint takes the
  /// media id, not the owner.
  Future<({List<VodVideo> items, bool hasMore})> favFolderResources(
    int mediaId, {
    int page = 1,
    int pageSize = 20,
  }) async {
    final window = pageSize.clamp(1, 50);
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/v3/fav/resource/list', {
          'media_id': '$mediaId',
          'pn': '$page',
          'ps': '$window',
          'order': 'mtime',
          'type': '0',
          'tid': '0',
          'platform': 'web',
        }),
        headers: {..._headers, 'referer': 'https://space.bilibili.com/'},
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) return const (items: <VodVideo>[], hasMore: false);
    // The rows now arrive under `medias` (the station's rename of the
    // documented `medies` — the 收藏 grid read the old key and showed an
    // empty shelf forever); both spellings are read.
    final medies = (data['medias'] ?? data['medies']) as List<Object?>? ?? const <Object?>[];
    final videos = [
      for (final item in medies)
        if (item is Map) ?_favVideoOf(item),
    ];
    // The answer pages by `has_more` and carries no `total`; the older
    // total arithmetic stays as the fallback for a shape that still has it.
    final more = data['has_more'];
    final total = _intOf(data['total']);
    return (
      items: videos,
      hasMore: more is bool
          ? more
          : more is num
          ? more != 0
          : total != null && page * window < total,
    );
  }

  /// One folder row of the created/collected answers. Which list a folder
  /// came from is the caller's knowledge — the rows carry no flag.
  VodFavFolder? _favFolderOf(Map<Object?, Object?> row, int ownerMid) {
    final id = _intOf(row['id']) ?? 0;
    if (id <= 0) return null;
    // `attr` is a bit field: the low bit privacy, the next one the kind —
    // 0 there is the account's default folder, 1 an ordinary one.
    final attr = _intOf(row['attr']) ?? 2;
    return VodFavFolder(
      id: id,
      title: _plain('${row['title'] ?? ''}'),
      mediaCount: _intOf(row['media_count']) ?? 0,
      ownerMid: _intOf(row['mid']) ?? ownerMid,
      cover: _plain('${row['cover'] ?? ''}'),
      containsArchive: _intOf(row['fav_state']) == 1,
      isDefault: attr & 2 == 0,
    );
  }

  /// One favourited video row of the resource answer — the same fields the
  /// listing rows carry, under the folder's own names (`cover` where a list
  /// row says `pic`, `duration` already in seconds, `upper` holding the
  /// uploader).
  VodVideo? _favVideoOf(Map<Object?, Object?> row) {
    final bvid = '${row['bvid'] ?? ''}';
    final title = _plain('${row['title'] ?? ''}');
    if (!RegExp(r'^BV[0-9A-Za-z]{10}$').hasMatch(bvid) || title.isEmpty) return null;
    final upper = row['upper'];
    final favAt = _intOf(row['fav_time']);
    return VodVideo(
      id: bvid,
      bvid: bvid,
      title: title,
      uploader: upper is Map ? '${upper['name'] ?? ''}' : null,
      uploaderAvatar: upper is Map ? _coverOf(upper['face']) : null,
      coverUrl: _coverOf(row['cover']),
      duration: _secondsOf(row['duration']),
      playProgress: _intOf(row['progress']),
      favTime: favAt == null || favAt <= 0 ? null : DateTime.fromMillisecondsSinceEpoch(favAt * 1000),
    );
  }

  /// The endpoint's seconds field, read as a duration; null for an absent
  /// or nonsense one.
  Duration? _secondsOf(Object? raw) {
    final seconds = _intOf(raw);
    if (seconds == null || seconds <= 0) return null;
    return Duration(seconds: seconds);
  }

  /// A creator's collections (合集/系列) without the broadcast filter — the
  /// music module's door into a musician's own series of uploads. The same
  /// endpoint the replay reader signs; only the label rule is dropped, so a
  /// plain series of music videos qualifies.
  Future<({List<ReplayCollection> items, bool hasMore})> spaceCollections(int mid, {int page = 1}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/polymer/web-space/seasons_series_list', {
          'mid': '$mid',
          'page_num': '$page',
          'page_size': '20',
        }),
        headers: {..._headers, 'referer': 'https://space.bilibili.com/$mid/'},
      ),
    );
    final data = _body(response)['data'];
    final lists = data is Map ? data['items_lists'] : null;
    if (lists is! Map) {
      throw const VodFailure('the collection answer lost its lists');
    }
    final found = <ReplayCollection>[];
    final seen = <String>{};
    for (final season in const [false, true]) {
      final rows = (lists[season ? 'seasons_list' : 'series_list'] as List<Object?>?) ?? const [];
      for (final row in rows) {
        if (row is! Map) continue;
        final meta = row['meta'];
        if (meta is! Map) continue;
        final owner = _intOf(meta['mid']) ?? 0;
        final id = _intOf(meta[season ? 'season_id' : 'series_id']) ?? 0;
        final name = _plain('${meta['name'] ?? ''}');
        if (owner != mid || id <= 0 || name.isEmpty) continue;
        final collection = ReplayCollection(
          id: id,
          name: name,
          season: season,
          updated: _intOf(meta['last_update_ts']) ?? _intOf(meta['mtime']) ?? _intOf(meta['ptime']) ?? 0,
          cover: _plain('${meta['cover'] ?? ''}'),
        );
        if (seen.add(collection.key)) found.add(collection);
      }
    }
    found.sort((a, b) => b.updated.compareTo(a.updated));
    final paging = lists['page'];
    final total = paging is Map ? _intOf(paging['total']) ?? 0 : 0;
    return (items: List<ReplayCollection>.unmodifiable(found), hasMore: page * 20 < total);
  }

  /// The seasons [mid] follows (追番追剧). [type] 1 is anime, 2 cinema.
  ///
  /// The endpoint is wbi-signed like its space siblings: an unsigned ask
  /// reads as an anonymous one and the station answers code 53013 (the
  /// space's own shelf treated as private) even for the viewer's own mid —
  /// the empty 追番 wall's root cause.
  Future<VodSeasonPage> followingSeasons({required int mid, int type = 1, int page = 1, int pageSize = 20}) async {
    final query = await _signed({
      'type': '$type',
      'follow_status': '0',
      'vmid': '$mid',
      'ps': '$pageSize',
      'pn': '$page',
    });
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/space/bangumi/follow/list', query),
        headers: {..._headers, 'referer': 'https://space.bilibili.com/$mid/'},
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) return const VodSeasonPage(seasons: [], hasMore: false);
    final list = (data['list'] as List<Object?>?) ?? const <Object?>[];
    final total = _intOf(data['total']) ?? list.length;
    return VodSeasonPage(
      seasons: [
        for (final item in list)
          if (item is Map) ?_seasonOf(item),
      ],
      hasMore: page * pageSize < total,
    );
  }

  // ---------------------------------------------------------------------------
  // PGC (影视)
  // ---------------------------------------------------------------------------

  /// One page of a PGC catalogue. [type] is Bilibili's season type: 1 番剧,
  /// 2 电影, 3 纪录片, 4 国创, 5 电视剧, 7 综艺.
  Future<VodSeasonPage> pgcFeed({required int type, int cursor = 0}) async {
    final v3 = type == 1 || type == 4;
    final name = switch (type) {
      1 => 'anime',
      2 => 'movie',
      3 => 'documentary',
      4 => 'guochuang',
      5 => 'tv',
      7 => 'variety',
      _ => 'anime',
    };
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', v3 ? '/pgc/page/web/v3/feed' : '/pgc/page/web/feed', {
          'name': name,
          // The endpoint spells the cursor with an `o`; `cursor` is ignored.
          'coursor': '$cursor',
          if (!v3) 'new_cursor_status': 'true',
        }),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) return VodSeasonPage(seasons: const [], cursor: cursor, hasMore: false);
    final items = (data['items'] as List<Object?>?) ?? const <Object?>[];
    final seasons = <VodSeason>[];
    for (final item in items) {
      if (item is! Map) continue;
      seasons.addAll(_seasonOfList(item));
    }
    final next = _intOf(data['coursor']) ?? cursor;
    return VodSeasonPage(seasons: seasons, cursor: next, hasMore: data['has_next'] == true && next != cursor);
  }

  /// A season's page: its own state, score and figures, its blurb, its
  /// episodes and whether the viewer follows it.
  Future<VodSeasonDetail> seasonDetail({required int seasonId}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/pgc/view/web/season', {'season_id': '$seasonId'}),
        headers: {..._headers, 'referer': 'https://www.bilibili.com'},
      ),
    );
    return _seasonDetailFrom(response, fallback: seasonId);
  }

  /// The season an episode belongs to, by the episode id — a history row's
  /// way back into its season page, which the row itself does not name.
  Future<VodSeasonDetail> seasonByEpisode({required int epid}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/pgc/view/web/season', {'ep_id': '$epid'}),
        headers: {..._headers, 'referer': 'https://www.bilibili.com'},
      ),
    );
    return _seasonDetailFrom(response, fallback: epid);
  }

  /// The shared reader of the two `/pgc/view/web/season` spellings; the
  /// fallback stands in when the answer omits its own season id.
  VodSeasonDetail _seasonDetailFrom(LiveResponse response, {int fallback = 0}) {
    final body = _body(response);
    final data = body['result'] ?? body['data'];
    if (data is! Map) throw const VodFailure('the season answer carried no data');
    final episodes = (data['episodes'] as List<Object?>?) ?? const <Object?>[];
    final status = data['user_status'];
    final publish = data['publish'];
    final started = publish is Map ? DateTime.tryParse('${publish['pub_time'] ?? ''}') : null;
    final cover = '${data['cover'] ?? data['square_cover'] ?? ''}'.trim();
    final title = '${data['title'] ?? data['season_title'] ?? ''}'.trim();
    final id = _intOf(data['season_id']) ?? fallback;
    final stat = data['stat'];
    final score = data['rating'];
    final areas = data['areas'];
    final styles = data['styles'];
    return VodSeasonDetail(
      seasonId: id,
      title: title,
      coverUrl: cover.isEmpty ? null : _https(cover),
      subtitle: _seasonStateOf(data, id),
      rating: score is Map ? _scoreOf(score['score']) : '',
      viewCount: stat is Map ? _intOf(stat['views']) ?? _intOf(stat['view']) : null,
      danmakuCount: stat is Map ? _intOf(stat['danmakus']) ?? _intOf(stat['danmaku']) : null,
      area: areas is List
          ? [
              for (final area in areas)
                if (area is Map) '${area['name'] ?? ''}'.trim(),
            ].join('、')
          : '',
      styles: styles is List
          ? [
              for (final style in styles)
                if ('$style'.trim().isNotEmpty) '$style'.trim(),
            ]
          : const [],
      evaluate: '${data['evaluate'] ?? ''}'.trim(),
      episodes: [for (final episode in episodes) ?_episodeOf(episode)],
      publishedAt: started,
      followed: status is Map && (_intOf(status['follow']) ?? 0) > 0,
      areaLimited: _areaWall(data['rights']),
      actors: _peopleOf(data['actors']),
      staff: '${data['staff'] ?? ''}'.trim(),
      extras: [
        for (final group in _sectionGroupsOf(data['section']))
          VodEpisodeSection(
            title: _plain('${group['title'] ?? ''}'),
            episodes: [
              for (final episode in (group['episodes'] as List<Object?>?) ?? const <Object?>[]) ?_episodeOf(episode),
            ],
          ),
      ].where((group) => group.episodes.isNotEmpty).toList(growable: false),
    );
  }

  /// The named people of a credits line (`演员`), as the answer writes them
  /// in one string with separators.
  static List<String> _peopleOf(Object? value) =>
      [for (final name in '${value ?? ''}'.split(RegExp(r'[;；,，/\n]'))) name.trim()]
          .where((name) => name.isNotEmpty)
          .toList(growable: false);

  /// The non-main groups of a season answer: a list of groups, or an object
  /// whose values are the groups.
  static Iterable<Map<Object?, Object?>> _sectionGroupsOf(Object? section) sync* {
    if (section is List) {
      yield* section.whereType<Map<Object?, Object?>>();
      return;
    }
    if (section is Map) yield* section.values.whereType<Map<Object?, Object?>>();
  }

  /// The answer's score in the shape both of its spellings carry: a feed card
  /// writes it as a string (`"9.1"`), a season page as a number. Zero is the
  /// source saying nothing has rated it yet, and a whole score loses its
  /// `.0`, so the wall and the detail page write the same title's figure the
  /// same way.
  static String _scoreOf(Object? value) {
    final parsed = value is num ? value.toDouble() : double.tryParse('$value');
    if (parsed == null || parsed <= 0) return '';
    return parsed == parsed.roundToDouble() ? parsed.toStringAsFixed(0) : '$value';
  }

  /// Where this season stands, in the source's own words.
  ///
  /// The answer's own `new_ep` names the schedule for an ongoing series
  /// (`每周六19:30更新`) and the release day for a film, so it is the fallback;
  /// the progress the detail page shows lives on the sibling entry `seasons`
  /// carries for this season (`更新至第1278话`), and a film's answer holds no
  /// such entry at all.
  static String _seasonStateOf(Map<Object?, Object?> data, int seasonId) {
    final siblings = (data['seasons'] as List<Object?>?) ?? const <Object?>[];
    for (final sibling in siblings) {
      if (sibling is! Map) continue;
      if (_intOf(sibling['season_id']) != seasonId) continue;
      final newEp = sibling['new_ep'];
      final shown = newEp is Map ? '${newEp['index_show'] ?? ''}'.trim() : '';
      if (shown.isNotEmpty) return shown;
    }
    final own = data['new_ep'];
    if (own is! Map) return '';
    final index = '${own['index_show'] ?? ''}'.trim();
    return index.isNotEmpty ? index : '${own['desc'] ?? ''}'.trim();
  }

  /// Resolves a PGC episode's play data, the signed endpoint behind the
  /// cinema player. [cid] and [aid] come from the season answer and narrow the
  /// request to the exact episode revision.
  ///
  /// The v2 endpoint is asked first: it carries the DASH ladder the cinema's
  /// own player uses. A refusal falls back to v1 with the same DASH flags, so
  /// an episode that only answers the old shape still plays. The ask names
  /// [ladderQuality] rather than what is about to be watched, for the same
  /// reason the archive's does: the answer only lists what sits at or below
  /// the number it was given.
  Future<VodPlayInfo> pgcPlay({required int episodeId, int? cid, int? aid, bool dash = true}) async {
    final fields = {
      'ep_id': '$episodeId',
      if (cid != null) 'cid': '$cid',
      if (aid != null) 'avid': '$aid',
      'qn': '$ladderQuality',
      'fnval': dash ? '4048' : '0',
      'fnver': '0',
      'fourk': '1',
    };
    final v2 = await _signed(fields);
    final v2Response = dash
        ? await http.send(
            LiveRequest.custom(
              method: 'GET',
              url: Uri.https('api.bilibili.com', '/pgc/player/web/v2/playurl', v2),
              headers: {..._headers, 'referer': 'https://www.bilibili.com'},
            ),
          )
        : null;
    if (v2Response != null && v2Response.statusCode == 200) {
      try {
        final body = _body(v2Response);
        final data = body['result'] ?? body['data'];
        if (data is! Map) throw const VodFailure('the episode returned no play data');
        final info = data['video_info'];
        final answer = _playInfoOf(info is Map ? info : data, qn: ladderQuality);
        if (answer.isPreview == true) {
          _log
              ?.forCategory('api')
              .info(
                'the episode answered a preview',
                fields: {'ep_id': '$episodeId', 'timelength': '${answer.length?.inMilliseconds ?? 0}'},
              );
        }
        return answer;
      } on VodFailure {
        // The v2 route refused the episode; the v1 route below still answers.
      }
    }
    final v1 = await _signed(fields);
    final v1Response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/pgc/player/web/playurl', v1),
        headers: {..._headers, 'referer': 'https://www.bilibili.com'},
      ),
    );
    final body = _body(v1Response);
    final data = body['result'] ?? body['data'];
    if (data is! Map) throw const VodFailure('the episode returned no play data');
    return _playInfoOf(data, qn: ladderQuality);
  }

  /// Resolves a PGC episode's download address: the muxed MP4 (`fnval=0`)
  /// served as a single file, the same shape the station's video download
  /// asks for. A signed, short-lived address — resolve it per attempt.
  Future<VodPlayInfo> pgcDownloadPart({required int episodeId, int? cid, int? aid, int qn = 80}) async {
    final query = await _signed({
      'ep_id': '$episodeId',
      if (cid != null) 'cid': '$cid',
      if (aid != null) 'avid': '$aid',
      'qn': '$qn',
      'fnval': '0',
      'fnver': '0',
      'fourk': '1',
    });
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/pgc/player/web/playurl', query),
        headers: {..._headers, 'referer': 'https://www.bilibili.com'},
      ),
    );
    final body = _body(response);
    final data = body['result'] ?? body['data'];
    if (data is! Map) throw const VodFailure('the episode returned no download data');
    return _playInfoOf(data, qn: qn);
  }

  /// Signs [params] with the cached WBI key pair and the current time.
  Future<Map<String, String>> _signed(Map<String, String> params) async {
    final keys = await _ensureWbiKeys();
    return BilibiliWbiSign.sign(
      params,
      imgKey: keys.imgKey,
      subKey: keys.subKey,
      wts: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
  }

  /// The WBI key pair, read from the nav answer once every six hours.
  ///
  /// A guest is fine here: the nav envelope says `-101` but still carries
  /// `data.wbi_img`, which is all the signer needs.
  Future<({String imgKey, String subKey})> _ensureWbiKeys() async {
    final cached = _wbiKeys;
    final fetchedAt = _wbiFetchedAt;
    if (cached != null && fetchedAt != null && DateTime.now().difference(fetchedAt) < const Duration(hours: 6)) {
      return cached;
    }
    final response = await http.send(
      LiveRequest.custom(method: 'GET', url: Uri.https('api.bilibili.com', '/x/web-interface/nav'), headers: _headers),
    );
    if (response.statusCode != 200) {
      throw VodFailure('HTTP ${response.statusCode}', statusCode: response.statusCode);
    }
    final keys = BilibiliWbiSign.keysOf(response.text);
    if (keys == null) throw const VodFailure('the nav answer carried no WBI keys');
    _wbiKeys = keys;
    _wbiFetchedAt = DateTime.now();
    return keys;
  }

  /// One dynamic post: the author module, the words, and what the post
  /// centres on — an archive, a season, pictures, an article, a live room, or
  /// another post it forwards.
  ///
  /// [nested] reads a forwarded post: the feed nests one level, so it has no
  /// forward of its own.
  static VodDynamic? _dynamicOf(Object? item, {bool nested = false}) {
    if (item is! Map) return null;
    final id = '${item['id_str'] ?? item['id'] ?? ''}'.trim();
    final modules = item['modules'];
    final author = modules is Map ? modules['module_author'] : null;
    final name = author is Map ? '${author['name'] ?? ''}'.trim() : '';
    if (id.isEmpty || name.isEmpty) return null;
    final card = modules is Map ? modules['module_dynamic'] : null;
    final major = card is Map ? card['major'] : null;
    final archive = major is Map ? major['archive'] : null;
    final archiveOwner = archive is Map ? archive['owner'] : null;
    final pgc = major is Map ? major['pgc'] : null;
    final draw = major is Map ? major['draw'] : null;
    final article = major is Map ? major['article'] : null;
    final opus = major is Map ? major['opus'] : null;
    final live = major is Map ? major['live_rcmd'] : null;
    final desc = card is Map ? card['desc'] : null;
    final opusSummary = opus is Map ? opus['summary'] : null;
    final stamp = author is Map ? _intOf(author['pub_ts']) : null;
    final forward = nested ? null : _dynamicOf(item['orig'], nested: true);
    final pictures = [
      if (draw is Map)
        for (final entry in (draw['items'] as List<Object?>?) ?? const <Object?>[])
          if (entry is Map) ?_coverOf(entry['src']),
      if (opus is Map)
        for (final entry in (opus['pics'] as List<Object?>?) ?? const <Object?>[])
          if (entry is Map) ?_coverOf(entry['url']),
    ];
    final ownText = [
      if (desc is Map) '${desc['text'] ?? ''}'.trim(),
      if (opusSummary is Map) '${opusSummary['text'] ?? ''}'.trim(),
    ].firstWhere((part) => part.isNotEmpty, orElse: () => '');
    final stat = modules is Map ? modules['module_stat'] : null;
    final like = stat is Map ? stat['like'] : null;
    final comment = stat is Map ? stat['comment'] : null;
    final kind = archive != null
        ? VodDynamicKind.video
        : pgc != null
        ? VodDynamicKind.season
        : article != null
        ? VodDynamicKind.article
        : pictures.isNotEmpty
        ? VodDynamicKind.images
        : live != null
        ? VodDynamicKind.live
        : forward != null
        ? VodDynamicKind.forward
        : VodDynamicKind.text;
    final liveRoom = _recommendedRoomOf(live);
    final articleCovers = article is Map ? article['covers'] : null;
    return VodDynamic(
      id: id,
      author: name,
      // The face hunt: the post's author module first, then the shared
      // archive's own owner — the station sometimes answers with only one
      // of the two, and the card rides either way. A forward's quoted post
      // is the last rung: it came in with a face of its own.
      avatar: _coverOf(
        (author is Map ? author['face'] : null) ??
            (archiveOwner is Map ? archiveOwner['face'] : null) ??
            (nested ? null : forward?.avatar),
      ),
      text: ownText,
      title: switch ((archive, pgc, article, opus, forward)) {
        (final Map<Object?, Object?> archive, _, _, _, _) => _plain('${archive['title'] ?? ''}'),
        (_, final Map<Object?, Object?> pgc, _, _, _) => _plain('${pgc['title'] ?? ''}'),
        (_, _, final Map<Object?, Object?> article, _, _) => _plain('${article['title'] ?? ''}'),
        (_, _, _, final Map<Object?, Object?> opus, _) when opus['title'] is String => _plain('${opus['title']}'),
        (_, _, _, _, final quoted?) => quoted.title,
        _ => '',
      },
      coverUrl: switch ((archive, pgc, article, opus, forward)) {
        (final Map<Object?, Object?> archive, _, _, _, _) => _coverOf(archive['cover']),
        (_, final Map<Object?, Object?> pgc, _, _, _) => _coverOf(pgc['cover']),
        (_, _, final Map<Object?, Object?> _, _, _) when articleCovers is List && articleCovers.isNotEmpty => _coverOf(
          articleCovers.first,
        ),
        (_, _, _, _, final quoted?) => quoted.coverUrl,
        _ => pictures.isNotEmpty ? pictures.first : null,
      },
      publishedAt: stamp == null ? null : DateTime.fromMillisecondsSinceEpoch(stamp * 1000),
      bvid: archive is Map && '${archive['bvid'] ?? ''}'.trim().isNotEmpty
          ? '${archive['bvid']}'.trim()
          : forward?.bvid,
      kind: kind,
      // A forward shows what it quotes: its pictures, or the quoted post's.
      images: pictures.isNotEmpty ? pictures : (forward?.images ?? const <String>[]),
      seasonId: pgc is Map ? _intOf(pgc['season_id']) : null,
      episodeId: pgc is Map ? _intOf(pgc['epid']) : null,
      forward: forward,
      likeCount: like is Map ? _intOf(like['count']) : null,
      commentCount: comment is Map ? _intOf(comment['count']) : null,
      url: article is Map
          ? _plain('${article['jump_url'] ?? ''}').isNotEmpty
                ? _plain('${article['jump_url']}')
                : 'https://www.bilibili.com/read/cv${_intOf(article['id']) ?? ''}'
          : null,
      liveRoomId: liveRoom,
    );
  }

  /// The live room a live recommendation names: its `content` is a JSON
  /// string of the room's own card.
  static int? _recommendedRoomOf(Object? live) {
    if (live is! Map<Object?, Object?>) return null;
    final content = live['content'];
    if (content is! String) return null;
    final decoded = _tryDecode(content);
    if (decoded is! Map<Object?, Object?>) return null;
    final info = decoded['live_play_info'];
    return info is Map<Object?, Object?> ? _intOf(info['room_id']) : null;
  }

  /// One reply of the `x/v2/reply` answer.
  ///
  /// [uploaderMid] is the area's own uploader: a reply by them wears the UP
  /// mark. [pinned] keeps the answer's own word that the uploader pinned it.
  /// The emoticons the text names ride along as the pictures to draw for
  /// them, the pictures the comment carries as addresses, and the replies the
  /// answer previews under it as replies of their own.
  static VodComment? _commentOf(Object? reply, {int? uploaderMid, bool pinned = false}) {
    if (reply is! Map) return null;
    final id = _intOf(reply['rpid']) ?? int.tryParse('${reply['rpid_str'] ?? ''}') ?? 0;
    if (id == 0) return null;
    final member = reply['member'];
    final content = reply['content'];
    final author = member is Map ? '${member['uname'] ?? ''}'.trim() : '';
    final message = content is Map ? '${content['message'] ?? ''}'.trim() : '';
    if (author.isEmpty || message.isEmpty) return null;
    final stamp = _intOf(reply['ctime']);
    final mid = member is Map ? _intOf(member['mid']) : null;
    final control = reply['reply_control'];
    final upAction = reply['up_action'];
    // The emotes the text names, each by the code it stands as and the
    // picture to draw for it; the pictures the comment carries.
    final emotePictures = <String, String>{};
    if (content case final Map<Object?, Object?> content) {
      final emotes = content['emote'];
      if (emotes is Map<Object?, Object?>) {
        for (final entry in emotes.entries) {
          final emote = entry.value;
          if (emote is! Map<Object?, Object?>) continue;
          if (_coverOf(emote['url']) case final url?) emotePictures['${entry.key}'] = url;
        }
      }
    }
    final rawPictures = content is Map && content['pictures'] is List ? (content['pictures'] as List<Object?>) : null;
    final nested = reply['replies'];
    return VodComment(
      id: id,
      author: author,
      avatar: member is Map ? _coverOf(member['avatar']) : null,
      message: message,
      likeCount: _intOf(reply['like']),
      replyCount: _intOf(reply['rcount']) ?? _intOf(reply['count']),
      createdAt: stamp == null ? null : DateTime.fromMillisecondsSinceEpoch(stamp * 1000),
      mid: mid,
      isUp: uploaderMid != null && mid == uploaderMid,
      isTop: pinned,
      location: control is Map ? '${control['location'] ?? ''}'.trim() : '',
      // The viewer's own verdict: 1 liked (2 disliked), 0 none; a guest's
      // answer says 0 for everything, so null is not claimed here.
      liked: _intOf(reply['action']) == 1,
      upLiked: upAction is Map && upAction['like'] == true,
      emotes: emotePictures,
      pictures: [
        if (rawPictures != null)
          for (final picture in rawPictures)
            if (picture is Map) ?_coverOf(picture['img_src']),
      ],
      previews: [
        if (nested is List)
          for (final child in nested)
            if (child != null) ?_commentOf(child, uploaderMid: uploaderMid),
      ],
    );
  }

  /// One card of the 追番 answer.
  static VodSeason? _seasonOf(Map<Object?, Object?> item) {
    final seasonId = _intOf(item['season_id']);
    final title = '${item['title'] ?? item['season_title'] ?? ''}'.trim();
    if (seasonId == null || title.isEmpty) return null;
    final newEp = item['new_ep'];
    final subtitle = item['subtitle'];
    final episodeId = _intOf(item['episode_id']);
    final score = item['rating'];
    final stat = item['stat'];
    final rating = _scoreOf(score is Map ? score['score'] : score);
    return VodSeason(
      seasonId: seasonId,
      title: title,
      subtitle: switch (newEp) {
        final Map<Object?, Object?> ep => '${ep['index_show'] ?? ''}'.trim(),
        _ => subtitle is String ? subtitle.trim() : '',
      },
      coverUrl: _coverOf(item['cover'] ?? item['square_cover']),
      rating: rating.isEmpty ? null : rating,
      evaluate: '${item['evaluate'] ?? ''}'.trim(),
      playCount: stat is Map ? (_intOf(stat['views']) ?? _intOf(stat['view'])) : _intOf(stat),
      followed: (_intOf(item['follow_status']) ?? 0) > 0,
      episodeId: episodeId == null || episodeId <= 0 ? null : episodeId,
    );
  }

  /// The season cards the PGC feed's [card] carries: a v3 card wraps its
  /// titles in `sub_items`, the older feed puts one title per item.
  static Iterable<VodSeason> _seasonOfList(Map<Object?, Object?> card) sync* {
    final subItems = card['sub_items'];
    if (subItems is List) {
      for (final sub in subItems) {
        if (sub is! Map) continue;
        final season = _seasonOf(sub);
        if (season != null) yield season;
      }
      return;
    }
    final season = _seasonOf(card);
    if (season != null) yield season;
  }

  /// One episode of a season's page.
  static VodEpisode? _episodeOf(Object? value) {
    if (value is! Map) return null;
    final id = _intOf(value['id']) ?? _intOf(value['ep_id']) ?? 0;
    if (id == 0) return null;
    final name = '${value['title'] ?? ''}'.trim();
    final long = '${value['long_title'] ?? ''}'.trim();
    // The season answer's episode duration is milliseconds.
    final millis = _intOf(value['duration']) ?? 0;
    final cid = _intOf(value['cid']) ?? 0;
    final aid = _intOf(value['aid']) ?? 0;
    // The station's own opening and ending marks, in seconds.
    final skip = value['skip'];
    final opening = skip is Map ? skip['op'] : null;
    final ending = skip is Map ? skip['ed'] : null;
    final openingEnd = opening is Map ? _intOf(opening['end']) : null;
    final endingStart = ending is Map ? _intOf(ending['start']) : null;
    return VodEpisode(
      id: id,
      title: long.isEmpty ? name : long,
      index: name.isEmpty ? '$id' : name,
      coverUrl: _coverOf(value['cover']),
      duration: millis > 0 ? Duration(milliseconds: millis) : null,
      cid: cid > 0 ? cid : null,
      aid: aid > 0 ? aid : null,
      badge: _plain('${value['badge'] ?? ''}'),
      badgeType: _intOf(value['badge_type']) ?? 0,
      openingEnd: openingEnd == null || openingEnd <= 0 ? null : Duration(seconds: openingEnd),
      endingStart: endingStart == null || endingStart <= 0 ? null : Duration(seconds: endingStart),
    );
  }

  /// The address of a play answer's data (`x/player/playurl` or the PGC
  /// player): the muxed `durl` when there is one, else the DASH ladder the
  /// player joins itself. A preview answer names itself in `is_preview` —
  /// and its `timelength` still claims the whole episode even though the
  /// file it hands out is only the preview cut, so the flag is the signal
  /// and the length comparison only stands in for answers that name
  /// nothing.
  VodPlayInfo _playInfoOf(Map<Object?, Object?> data, {required int qn}) {
    final listed = _qualitiesOf(data);
    final served = _intOf(data['quality']) ?? qn;
    // The answer's own preview verdict (the PGC answer carries it directly;
    // the archive answer names it here too when the source restricts it).
    // The station serves the verdict as a number on both PGC routes — `1`
    // — and as a boolean elsewhere, so the read takes both shapes.
    final previewMark = data['is_preview'];
    final preview = previewMark == true || _intOf(previewMark) == 1;
    // The answer's own reading of the media's length — the play URL's
    // `timelength`. A preview answer's figure still claims the whole
    // episode, so this stands beside the verdict rather than in for it.
    final millis = _intOf(data['timelength']) ?? 0;
    final length = millis > 0 ? Duration(milliseconds: millis) : null;
    final dash = data['dash'];
    final videos = _dashVideosOf(dash);
    // The ladder as the station's own menu lists it: every definition the
    // video is filed under, in the answer's order. The streams name the ones
    // this session may open, and a listed rung without a stream — the
    // membership's, above what the session reaches — stays on the list,
    // locked, the way the web player keeps it in sight behind a members' mark
    // instead of dropping it. A muxed answer names no streams, so its list
    // stands whole.
    final qualities = [
      for (final quality in listed)
        if (videos.isNotEmpty && !videos.any((video) => video.quality == quality.qn))
          VodQuality(qn: quality.qn, label: quality.label, locked: true)
        else
          quality,
    ];
    final label = _qualityLabel(qualities, served);
    final audios = _dashAudiosOf(dash);
    final flac = _dashSingleAudioOf(dash is Map ? dash['flac'] : null);
    final dolby = _dashDolbyOf(dash);
    final durl = data['durl'];
    final firstPart = durl is List && durl.isNotEmpty ? durl.first : null;
    final rawAddress = firstPart is Map ? firstPart['url'] : null;
    final address = rawAddress is String && rawAddress.isNotEmpty ? _https(rawAddress) : null;
    if (address != null && address.isNotEmpty) {
      return VodPlayInfo(
        url: address,
        headers: _cdnHeaders,
        quality: label,
        qualities: qualities,
        servedQuality: served,
        length: length,
        isPreview: preview ? true : null,
        videos: videos,
        audios: audios,
        flac: flac,
        dolby: dolby,
      );
    }
    if (videos.isNotEmpty) {
      return VodPlayInfo(
        url: videos.first.url,
        headers: _cdnHeaders,
        format: 'm4s',
        quality: label,
        qualities: qualities,
        servedQuality: served,
        silent: audios.isEmpty && flac == null && dolby == null,
        length: length,
        isPreview: preview ? true : null,
        videos: videos,
        audios: audios,
        flac: flac,
        dolby: dolby,
      );
    }
    throw const VodFailure('the video offered no address');
  }

  /// The answer's video essences, best first: quality, then bandwidth.
  List<VodDashVideo> _dashVideosOf(Object? dash) {
    if (dash is! Map) return const [];
    final rows = dash['video'];
    if (rows is! List) return const [];
    final videos = <VodDashVideo>[];
    for (final row in rows) {
      if (row is! Map) continue;
      final url = _https('${row['baseUrl'] ?? row['base_url'] ?? ''}');
      if (!url.startsWith('http')) continue;
      final quality = _intOf(row['id']) ?? 0;
      videos.add(
        VodDashVideo(
          id: quality,
          url: url,
          quality: quality,
          codec: '${row['codecs'] ?? ''}',
          codecId: _intOf(row['codecid']) ?? 0,
          width: _intOf(row['width']),
          height: _intOf(row['height']),
          frameRate: double.tryParse('${row['frameRate'] ?? ''}'),
          bandwidth: _intOf(row['bandwidth']),
          backupUrls: _urlListOf(row['backupUrl'] ?? row['backup_url']),
        ),
      );
    }
    videos.sort((a, b) {
      final quality = b.quality.compareTo(a.quality);
      return quality != 0 ? quality : (b.bandwidth ?? 0).compareTo(a.bandwidth ?? 0);
    });
    return videos;
  }

  /// The answer's standard audio essences.
  List<VodDashAudio> _dashAudiosOf(Object? dash) {
    if (dash is! Map) return const [];
    final rows = dash['audio'];
    if (rows is! List) return const [];
    return [
      for (final row in rows)
        if (row is Map) _dashAudioOf(row),
    ];
  }

  /// The FLAC item: `{"display": true, "audio": {...}}`.
  VodDashAudio? _dashSingleAudioOf(Object? item) {
    if (item is! Map) return null;
    final audio = item['audio'];
    if (audio is! Map) return null;
    final track = _dashAudioOf(audio);
    return track.id == 0 || !track.url.startsWith('http') ? null : track;
  }

  /// The Dolby item: the first entry of its `audio` list.
  VodDashAudio? _dashDolbyOf(Object? dash) {
    if (dash is! Map) return null;
    final dolby = dash['dolby'];
    if (dolby is! Map) return null;
    final rows = dolby['audio'];
    if (rows is! List || rows.isEmpty || rows.first is! Map) return null;
    final track = _dashAudioOf(rows.first as Map);
    return track.id == 0 || !track.url.startsWith('http') ? null : track;
  }

  VodDashAudio _dashAudioOf(Map<Object?, Object?> row) => VodDashAudio(
    id: _intOf(row['id']) ?? 0,
    url: _https('${row['baseUrl'] ?? row['base_url'] ?? ''}'),
    bandwidth: _intOf(row['bandwidth']),
    backupUrls: _urlListOf(row['backupUrl'] ?? row['backup_url']),
  );

  // ---- The signed-in viewer's verdicts (the write surface) ----

  /// Whether the carried cookie carries the write credential (`bili_jct`):
  /// the csrf token every state-changing endpoint requires. A pasted cookie
  /// line without it leaves these verbs inert, and the UI keeps its read-only
  /// shape — the access-key session (the app scan sign-in) is a different
  /// credential model these web endpoints do not take.
  bool get canWrite => _csrf.isNotEmpty;

  /// The csrf token the write endpoints require; it lives in the cookie.
  String get _csrf => RegExp('bili_jct=([^;]+)').firstMatch(cookie)?.group(1) ?? '';

  /// POSTs [fields] (+ the csrf pair) url-encoded — the shape every
  /// state-changing web endpoint takes — and reads the shared verdict, whose
  /// business-error and risk-control checks a write wants exactly as a read
  /// does. [referer] overrides the site-root one for endpoints that check
  /// the page the write was made from.
  Future<void> _postForm(String path, Map<String, String> fields, {String? referer}) async {
    if (_csrf.isEmpty) {
      throw const VodFailure('the write needs a signed-in cookie with bili_jct');
    }
    final response = await http.send(
      LiveRequest.form(
        Uri.https('api.bilibili.com', path),
        fields: {...fields, 'csrf': _csrf, 'csrf_token': _csrf},
        headers: await _writeHeaders(referer: referer),
      ),
    );
    _body(response);
  }

  /// The headers a state-changing web endpoint takes.
  ///
  /// The station's editor posts from its own page, and the write endpoint's
  /// risk control reads the origin before the cookie: a form without it
  /// reads as a stranger's script, whatever the credential riding it. The
  /// same control wants the device fingerprint (`buvid3`, `buvid4`) beside
  /// the credential — the interaction endpoints say so outright — so a
  /// pasted cookie that carries none borrows the site's own pair.
  Future<Map<String, String>> _writeHeaders({String? referer}) async {
    final headers = {..._headers, 'origin': 'https://www.bilibili.com', 'referer': ?referer};
    if (!RegExp('buvid3=').hasMatch(cookie)) {
      final guest = _guestCookies ?? await _fetchGuestCookies();
      if (guest.isNotEmpty) {
        _guestCookies = guest;
        headers['cookie'] = cookie.isEmpty ? guest : '$cookie; $guest';
      }
    }
    return headers;
  }

  /// Likes (or un-likes) an archive (`x/web-interface/archive/like`).
  Future<void> setLike({required int aid, required bool like}) async {
    await _postForm('/x/web-interface/archive/like', {'aid': '$aid', 'like': like ? '1' : '2'});
  }

  /// Whether the signed-in viewer has liked an archive
  /// (`x/web-interface/archive/has/like`); a guest is a plain no.
  Future<bool> hasLiked({required int aid}) async {
    if (cookie.isEmpty) return false;
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/archive/has/like', {'aid': '$aid'}),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    return data is List && data.isNotEmpty && data.first.toString() == '1';
  }

  /// Follows (or unfollows) a viewer (`x/relation/modify`).
  ///
  /// The full web parameter set — fid, act, re_src (11, from a user space) —
  /// plus the csrf pair `_postForm` appends. Omitting `re_src` made the
  /// endpoint answer code 0 while dropping the mutation, so the follow never
  /// stuck and the optimistic flip lied about it; the reference client that
  /// learned this the hard way carries the lesson, and this parameter set is
  /// it.
  Future<void> setFollowing({required int mid, required bool follow}) async {
    await _postForm('/x/relation/modify', {'fid': '$mid', 'act': follow ? '1' : '2', 're_src': '11'});
  }

  /// The uploaders [mid] follows (`x/relation/followings`), paged — the
  /// signed-in viewer's own list behind the 个人 page. [page] counts from 1;
  /// the station answers at most fifty a page, and `order: desc` puts the
  /// latest follow first. Each row carries the mid, the name, the face and
  /// the sign; the follower and archive counts are the card endpoint's own
  /// and stay unset here. A list its viewer keeps private answers empty.
  Future<({List<VodUser> items, bool hasMore})> followings(int mid, {int page = 1, int pageSize = 20}) async {
    final size = pageSize.clamp(1, 50);
    final query = await _signed({'vmid': '$mid', 'pn': '$page', 'ps': '$size', 'order': 'desc'});
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/relation/followings', query),
        headers: {..._headers, 'referer': 'https://space.bilibili.com/$mid/'},
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) return const (items: <VodUser>[], hasMore: false);
    final list = (data['list'] as List<Object?>?) ?? const <Object?>[];
    final users = [
      for (final item in list)
        if (item is Map) ?_followingOf(item),
    ];
    final total = _intOf(data['total']);
    return (items: users, hasMore: total == null ? users.length >= size : page * size < total);
  }

  /// Posts one scrolling comment to an archive's track (`x/v2/dm/post`) —
  /// [progress] the moment of the part the comment rides, [cid] the
  /// track's oid. The fixed answers (white ink, the mid font, the scrolling
  /// pool) are what the station's own editor opens with.
  ///
  /// The send rides the app door: the web door (`x/v2/dm/web/post`) sits
  /// behind a browser-only risk gate and answers every outside request —
  /// signed, fingerprinted or not — with an HTTP 404 page, while the app
  /// door takes the plain shape (the business fields and the csrf pair in
  /// the form, no wbi signature) as long as the cookie carries SESSDATA
  /// and bili_jct.
  Future<void> sendDanmaku({
    required int cid,
    required int aid,
    required String bvid,
    required String text,
    required Duration progress,
  }) async {
    if (_csrf.isEmpty) {
      throw const VodFailure('the write needs a signed-in cookie with bili_jct');
    }
    final response = await http.send(
      LiveRequest.form(
        Uri.https('api.bilibili.com', '/x/v2/dm/post'),
        fields: {
          'type': '1',
          'oid': '$cid',
          'msg': text,
          'aid': '$aid',
          'bvid': bvid,
          'progress': '${progress.inMilliseconds}',
          'color': '16777215',
          'fontsize': '25',
          'pool': '0',
          'mode': '1',
          'rnd': '${DateTime.now().millisecondsSinceEpoch ~/ 1000}',
          'csrf': _csrf,
          'csrf_token': _csrf,
        },
        headers: {
          ..._headers,
          'origin': 'https://www.bilibili.com',
          'referer': 'https://www.bilibili.com/video/$bvid/',
        },
      ),
    );
    _body(response);
  }

  /// Whether the signed-in viewer follows a viewer
  /// (`x/space/wbi/acc/relation`, wbi-signed — the plain `x/relation` ask
  /// answers code -400; the reference client reads this endpoint's
  /// `data.relation.attribute`, 1 follow, 2 follower, 3 mutual, as
  /// following). Any failure answers false — the chip then offers a plain
  /// follow, which the API will correctly refuse.
  Future<bool> isFollowing({required int mid}) async {
    if (cookie.isEmpty) return false;
    final query = await _signed({'mid': '$mid'});
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/space/wbi/acc/relation', query),
        headers: {..._headers, 'referer': 'https://space.bilibili.com/$mid/'},
      ),
    );
    final data = _body(response)['data'];
    final attribute = switch (data) {
      {'relation': final Map<Object?, Object?> relation} => _intOf(relation['attribute']),
      Map<Object?, Object?> d => _intOf(d['attribute']),
      _ => null,
    };
    return (attribute ?? 0) == 1 || attribute == 2 || attribute == 3;
  }

  /// Follows (or unfollows) a cinema season (`pgc/web/follow/add`).
  Future<void> setSeasonFollow({required int seasonId, required bool follow}) async {
    await _postForm(follow ? '/pgc/web/follow/add' : '/pgc/web/follow/del', {'season_id': '$seasonId'});
  }

  /// Reports the player's heartbeat (`x/click-interface/web/heartbeat`) —
  /// the record the station's own history is built from, [playedTime] the
  /// seconds the viewer stopped at. A season episode rides [epid] and
  /// [seasonId] with [subType] the season's type, an archive [aid]/[bvid].
  ///
  /// Best-effort: a guest has nothing to report and a refused report must
  /// not shake the playback, so both read as a quiet skip.
  Future<void> reportHeartbeat({
    required int cid,
    required int playedTime,
    int? aid,
    String? bvid,
    bool isSeason = false,
    int? subType,
    int? epid,
    int? seasonId,
  }) async {
    if (_csrf.isEmpty) return;
    try {
      await _postForm('/x/click-interface/web/heartbeat', {
        if (aid != null && aid > 0) 'aid': '$aid',
        if (bvid case final bvid? when bvid.isNotEmpty) 'bvid': bvid,
        'cid': '$cid',
        'played_time': '${playedTime.clamp(0, 1 << 30)}',
        'type': isSeason ? '4' : '3',
        if (subType != null && subType > 0) 'sub_type': '$subType',
        if (epid != null && epid > 0) 'epid': '$epid',
        if (seasonId != null && seasonId > 0) 'sid': '$seasonId',
      });
    } on Object catch (error) {
      _log?.forCategory('api').warning('the watch-history report was refused', fields: {'error': '$error'});
    }
  }

  List<String> _urlListOf(Object? value) => [
    if (value is List)
      for (final entry in value)
        if (entry is String && entry.startsWith('http')) _https(entry),
  ];

  Map<String, Object?> _body(LiveResponse response) {
    if (response.statusCode != 200) {
      _log?.forCategory('api').warning('the endpoint answered http error', fields: {'status': response.statusCode});
      throw VodFailure('HTTP ${response.statusCode}', statusCode: response.statusCode);
    }
    final text = response.text;
    final decoded = _tryDecode(text);
    if (decoded is! Map<String, Object?>) {
      _log?.forCategory('api').warning('the endpoint answered something that is not JSON');
      throw const VodFailure('the source answered something that is not JSON');
    }
    final code = _intOf(decoded['code']) ?? 0;
    if (code != 0) {
      final message = '${decoded['message'] ?? 'code $code'}';
      _log
          ?.forCategory('api')
          .warning('the endpoint answered a business error', fields: {'code': code, 'message': message});
      throw VodFailure(message, code: code);
    }
    // A code that says OK and carries a voucher is the endpoint asking for a
    // risk-control round it did not get; the failure that follows a silent
    // short ladder reads as the account's own limit, which is the wrong story.
    final data = decoded['data'];
    if (data is Map && data['v_voucher'] != null) {
      _log?.forCategory('api').warning('the endpoint asked for risk control (v_voucher)');
      throw const VodFailure('the endpoint asked this request to prove itself first');
    }
    return decoded;
  }

  VodVideo? _videoOf(Map<Object?, Object?> hit) {
    final bvid = '${hit['bvid'] ?? ''}';
    final title = _plain('${hit['title'] ?? ''}');
    if (bvid.isEmpty || title.isEmpty) {
      return null;
    }
    final duration = _durationOf('${hit['duration'] ?? ''}');
    final cover = '${hit['pic'] ?? ''}';
    return VodVideo(
      id: bvid,
      bvid: bvid,
      aid: _intOf(hit['aid']),
      title: title,
      coverUrl: cover.isEmpty ? null : _https(cover),
      uploader: '${hit['author'] ?? ''}'.isEmpty ? null : '${hit['author']}',
      uploaderAvatar: _coverOf(hit['upic']),
      duration: duration,
      playCount: _intOf(hit['play']),
      danmakuCount: _intOf(hit['video_review']),
    );
  }

  /// One entry of the browse feeds (popular, ranking, region, related):
  /// `owner`/`stat` objects and a numeric duration. The region feed names
  /// the cover `cover` and the uploader as an `author` object, where the
  /// other feeds use `pic` and `owner`.
  VodVideo? _listVideoOf(Map<Object?, Object?> item) {
    final bvid = '${item['bvid'] ?? ''}';
    final title = '${item['title'] ?? ''}'.trim();
    if (bvid.isEmpty || title.isEmpty) return null;
    final owner = item['owner'];
    final author = item['author'];
    final stat = item['stat'];
    final duration = item['duration'];
    final uploader = switch ((owner, author)) {
      (final Map<Object?, Object?> owner, _) => '${owner['name'] ?? ''}'.trim(),
      (_, final Map<Object?, Object?> author) => '${author['name'] ?? ''}'.trim(),
      (_, final String author) => author.trim(),
      _ => '',
    };
    final plays = stat is Map ? _intOf(stat['view']) : _intOf(item['play']);
    final danmaku = stat is Map ? _intOf(stat['danmaku']) : _intOf(item['danmaku']);
    // The feeds disagree about where the maker's face lives: `owner.face`
    // on the popular and related lists, an `author` map on the region
    // feed's older shape, and the newer region cards carry it at the item's
    // own top (`face`, `upface`) or under an `uploader` map. The name's own
    // hunt one switch above tells the same story.
    final uploaderMap = item['uploader'];
    final face = _coverOf(
      switch ((owner, author)) {
            (final Map<Object?, Object?> owner, _) => owner['face'],
            (_, final Map<Object?, Object?> author) => author['face'],
            _ => null,
          } ??
          item['face'] ??
          item['upface'] ??
          (uploaderMap is Map<Object?, Object?> ? uploaderMap['face'] : null),
    );
    return VodVideo(
      id: bvid,
      bvid: bvid,
      aid: _intOf(item['aid']),
      title: title,
      coverUrl: _coverOf(item['pic'] ?? item['cover']),
      uploader: uploader.isEmpty ? null : uploader,
      uploaderAvatar: face,
      duration: duration is num ? Duration(seconds: duration.toInt()) : _durationOf('${duration ?? ''}'),
      playCount: plays,
      danmakuCount: danmaku,
    );
  }

  /// An integer the source wrote as a number or as a string ("12", "12.0").
  ///
  /// Bilibili mixes the two shapes between endpoints and over time; a cast
  /// would throw over one field and lose the whole page with it.
  static int? _intOf(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) {
      final text = value.trim();
      if (text.isEmpty) return null;
      return int.tryParse(text) ?? double.tryParse(text)?.toInt();
    }
    return null;
  }

  /// A cover address with a scheme, or null when there is none.
  static String? _coverOf(Object? value) {
    final url = '${value ?? ''}'.trim();
    return url.isEmpty ? null : _https(url);
  }

  /// The answer's ladder as choices, best first: `accept_quality`'s order —
  /// the formats' own list where the answer names none — each rung named as
  /// `support_formats` names it (the web player's own words) and by
  /// `accept_description` otherwise.
  static List<VodQuality> _qualitiesOf(Map<Object?, Object?> data) {
    final formats = data['support_formats'];
    final listed = <int>[];
    final names = <int, String>{};
    if (formats is List) {
      for (final format in formats) {
        if (format is! Map) continue;
        final qn = _intOf(format['quality']);
        if (qn == null || qn <= 0) continue;
        listed.add(qn);
        final name = '${format['new_description'] ?? ''}'.trim();
        if (name.isNotEmpty) names.putIfAbsent(qn, () => name);
      }
    }
    final qns = data['accept_quality'];
    final order = qns is List ? [for (final entry in qns) ?_intOf(entry)] : listed;
    final labels = data['accept_description'];
    final seen = <int>{};
    final choices = <VodQuality>[];
    for (var index = 0; index < order.length; index++) {
      final qn = order[index];
      if (qn <= 0 || !seen.add(qn)) continue;
      choices.add(
        VodQuality(
          qn: qn,
          label: names[qn] ?? (labels is List && index < labels.length ? '${labels[index]}' : 'qn $qn'),
        ),
      );
    }
    return choices;
  }

  /// The served quality's label, by its qn.
  static String? _qualityLabel(List<VodQuality> qualities, int served) {
    for (final quality in qualities) {
      if (quality.qn == served) return quality.label;
    }
    return served > 0 ? '$served' : null;
  }

  /// Strips the `<em class="keyword">` markup the search highlights with.
  static String _plain(String title) => title.replaceAll(RegExp('<[^>]*>'), '').trim();

  /// The covers arrive as `//i0.hdslb.com/...` or a plain `http://` address;
  /// a player wants the secure scheme, which the same host serves.
  static String _https(String url) {
    if (url.startsWith('//')) return 'https:$url';
    if (url.startsWith('http://')) return 'https://${url.substring(7)}';
    return url;
  }

  /// "12:34" or "1:02:03" as a duration.
  /// The title words that mark a collection as broadcast recordings; the
  /// tolerant forms real catalogs use, in either language.
  static final RegExp kBilibiliReplayLabel = RegExp(
    r'直播[\s·・_-]*(?:回放|回看|录像|录播)|live[\s_-]*(?:replay|archive|vod)',
    caseSensitive: false,
  );

  static Duration? _durationOf(String text) {
    final parts = text.split(':');
    if (parts.isEmpty || parts.any((part) => int.tryParse(part) == null)) {
      return null;
    }
    var seconds = 0;
    for (final part in parts) {
      seconds = seconds * 60 + int.parse(part);
    }
    return Duration(seconds: seconds);
  }

  static Object? _tryDecode(String text) {
    try {
      return jsonDecode(text);
    } on Object {
      return null;
    }
  }
}
