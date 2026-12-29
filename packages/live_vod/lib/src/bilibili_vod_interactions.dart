part of 'bilibili_vod_client.dart';

/// The signed-in viewer's side of the station: the verdicts they leave on an
/// archive and its comments, the summary and the head count the reader shows,
/// the search furniture, and the cinema's index and timeline.
///
/// Every write is the web's own shape — a form with the csrf pair, the
/// station's origin and the device fingerprint beside the credential — which
/// is what [BilibiliVodClient._postForm] sends. The failures keep the
/// station's business code, so a page can say `coins run short` rather than
/// `something refused`.
extension BilibiliVodInteractions on BilibiliVodClient {
  // ---------------------------------------------------------------------------
  // The viewer's verdicts on an archive
  // ---------------------------------------------------------------------------

  /// How many coins the signed-in viewer gave an archive
  /// (`x/web-interface/archive/coins`); 0 for none.
  Future<int> coinsGiven({required int aid}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/archive/coins', {'aid': '$aid'}),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    return data is Map ? (BilibiliVodClient._intOf(data['multiply']) ?? 0) : 0;
  }

  /// Whether the signed-in viewer saved an archive to any folder
  /// (`x/v2/fav/video/favoured`).
  Future<bool> isFavoured({required int aid}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/v2/fav/video/favoured', {'aid': '$aid'}),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    return data is Map && data['favoured'] == true;
  }

  /// Gives an archive [multiply] coins (one or two), liking it on the way
  /// when [selectLike] says so (`x/web-interface/coin/add`).
  Future<void> setCoin({required int aid, required int multiply, bool selectLike = false}) async {
    await _postForm('/x/web-interface/coin/add', {
      'aid': '$aid',
      'multiply': '${multiply.clamp(1, 2)}',
      'select_like': selectLike ? '1' : '0',
    });
  }

  /// The 一键三连 (`x/web-interface/archive/like/triple`): the like, two
  /// coins and a save to the default folder in one call. The answer says
  /// which of the three landed — coins run short leaves the other two
  /// standing.
  Future<VodTripleResult> triple({required int aid}) async {
    final data = (await _postFormBody('/x/web-interface/archive/like/triple', {'aid': '$aid'}))['data'];
    return VodTripleResult(
      like: data is Map && data['like'] == true,
      coin: data is Map && data['coin'] == true,
      fav: data is Map && data['fav'] == true,
      coins: data is Map ? (BilibiliVodClient._intOf(data['multiply']) ?? 0) : 0,
    );
  }

  /// Saves an archive to the folders in [add] and takes it out of the ones
  /// in [remove], in one call (`x/v3/fav/resource/deal`).
  Future<void> setFavourite({required int aid, required Iterable<int> add, required Iterable<int> remove}) async {
    final adding = add.where((id) => id > 0).toList(growable: false);
    final removing = remove.where((id) => id > 0).toList(growable: false);
    if (adding.isEmpty && removing.isEmpty) return;
    await _postForm('/x/v3/fav/resource/deal', {
      'rid': '$aid',
      'type': '2',
      'add_media_ids': adding.join(','),
      'del_media_ids': removing.join(','),
      'platform': 'web',
      'gaia_source': 'web_normal',
    }, referer: 'https://www.bilibili.com/');
  }

  /// Counts a share of an archive (`x/web-interface/share/add`) and answers
  /// the share count it leaves behind; null when the answer named none. The
  /// station counts one share per viewer, so a repeat answers a code rather
  /// than a number.
  Future<int?> reportShare({required int aid}) async {
    final body = await _postFormBody('/x/web-interface/share/add', {'aid': '$aid', 'source': 'web_normal'});
    return BilibiliVodClient._intOf(body['data']);
  }

  /// The signed-in viewer's spendable coins (`paywallet/getUserWallet`);
  /// null when the wallet would not say.
  Future<double?> coinBalance() async {
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final response = await http.send(
        LiveRequest.json(
          Uri.https('pay.bilibili.com', '/paywallet/wallet/getUserWallet'),
          body: {'panelType': 3, 'platformType': 3, 'timestamp': now, 'traceId': 'vod-$now', 'version': '1.0'},
          headers: await _writeHeaders(),
        ),
      );
      final data = _body(response)['data'];
      if (data is! Map) return null;
      final coins = data['availableBp'];
      return coins is num ? coins.toDouble() : double.tryParse('${coins ?? ''}');
    } on Object {
      return null;
    }
  }

  /// A state-changing web form whose answer is wanted whole — [fields] with
  /// the csrf pair, the station's origin and the device fingerprint beside
  /// the credential.
  Future<Map<String, Object?>> _postFormBody(String path, Map<String, String> fields, {String? referer}) async {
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
    return _body(response);
  }

  // ---------------------------------------------------------------------------
  // Comments
  // ---------------------------------------------------------------------------

  /// One page of the replies under a comment (`x/v2/reply/reply`) — the
  /// 楼中楼. [uploaderMid] marks the uploader's own replies. The station
  /// answers at most twenty a page whatever [pageSize] says.
  Future<VodCommentPage> commentReplies({
    required int oid,
    required int root,
    int type = 1,
    int page = 1,
    int pageSize = 20,
    int? uploaderMid,
  }) async {
    final size = pageSize.clamp(1, 20);
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/v2/reply/reply', {
          'type': '$type',
          'oid': '$oid',
          'root': '$root',
          'pn': '$page',
          'ps': '$size',
        }),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) return const VodCommentPage(comments: [], total: 0, hasMore: false);
    final rows = (data['replies'] as List<Object?>?) ?? const <Object?>[];
    final stats = data['page'];
    final total = stats is Map
        ? (BilibiliVodClient._intOf(stats['count']) ?? rows.length)
        : (BilibiliVodClient._intOf(data['count']) ?? rows.length);
    return VodCommentPage(
      comments: [for (final row in rows) ?BilibiliVodClient._commentOf(row, uploaderMid: uploaderMid)],
      total: total,
      hasMore: page * size < total,
    );
  }

  /// Likes (or un-likes) a comment (`x/v2/reply/action`).
  Future<void> setCommentLike({required int oid, required int rpid, required bool like, int type = 1}) async {
    await _postForm('/x/v2/reply/action', {
      'oid': '$oid',
      'type': '$type',
      'rpid': '$rpid',
      'action': like ? '1' : '0',
    });
  }

  /// Posts a comment (`x/v2/reply/add`). A reply to a floor names it in
  /// [root]; a reply to one of its replies names the floor in [root] and
  /// that reply in [parent]. [bvid] gives the page the post reads as its
  /// own. The answer carries the new comment's id and, where the station
  /// sends it, the comment itself.
  Future<({int rpid, VodComment? reply})> addComment({
    required int oid,
    required String message,
    int? root,
    int? parent,
    int type = 1,
    String? bvid,
  }) async {
    final data = (await _postFormBody('/x/v2/reply/add', {
      'oid': '$oid',
      'type': '$type',
      'message': message,
      'plat': '1',
      if (root case final int root when root > 0) 'root': '$root',
      if (parent case final int parent when parent > 0) 'parent': '$parent',
    }, referer: bvid == null ? null : 'https://www.bilibili.com/video/$bvid/'))['data'];
    final id = data is Map
        ? (BilibiliVodClient._intOf(data['rpid']) ?? int.tryParse('${data['rpid_str'] ?? ''}') ?? 0)
        : 0;
    final reply = data is Map && data['reply'] is Map ? BilibiliVodClient._commentOf(data['reply']) : null;
    return (rpid: id, reply: reply);
  }

  /// Deletes a comment of the viewer's own (`x/v2/reply/del`).
  Future<void> deleteComment({required int oid, required int rpid, int type = 1}) async {
    await _postForm('/x/v2/reply/del', {'oid': '$oid', 'type': '$type', 'rpid': '$rpid'});
  }

  // ---------------------------------------------------------------------------
  // The reader's summary and head count
  // ---------------------------------------------------------------------------

  /// The station's summary of a part (`x/web-interface/view/conclusion/get`,
  /// wbi-signed): the paragraph and its outline. Null when the part has
  /// none — the answer says so for a part it never summarised, for one it
  /// is still working on, and for one it will not (sensitive material).
  Future<VodSummary?> summary({required int aid, required int cid, int? upMid, String? bvid}) async {
    final query = await _signed({
      'aid': '$aid',
      'cid': '$cid',
      if (upMid != null && upMid > 0) 'up_mid': '$upMid',
      if (bvid != null && bvid.isNotEmpty) 'bvid': bvid,
    });
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/view/conclusion/get', query),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map || data['code'] != 0) return null;
    final result = data['model_result'];
    if (result is! Map) return null;
    final text = '${result['summary'] ?? ''}'.trim();
    if (text.isEmpty) return null;
    final outline = (result['outline'] as List<Object?>?) ?? const <Object?>[];
    return VodSummary(
      summary: text,
      outline: [
        for (final part in outline)
          if (part is Map) ?_summaryPointOf(part),
      ],
    );
  }

  /// How many viewers the station counts on a part right now
  /// (`x/player/online/total`), as it spells the figure (`10万+`); null
  /// when the answer named none.
  Future<String?> onlineTotal({required int aid, required int cid, String? bvid}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/player/online/total', {
          'aid': '$aid',
          'cid': '$cid',
          if (bvid != null && bvid.isNotEmpty) 'bvid': bvid,
        }),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) return null;
    final total = BilibiliVodClient._plain('${data['total'] ?? data['count'] ?? ''}');
    return total.isEmpty ? null : total;
  }

  // ---------------------------------------------------------------------------
  // The search furniture
  // ---------------------------------------------------------------------------

  /// The station's trending searches (`wbi/search/square`), ranked as the
  /// billboard ranks them.
  Future<List<VodHotWord>> hotWords({int limit = 10}) async {
    final query = await _signed({'limit': '${limit.clamp(1, 50)}', 'platform': 'web'});
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/wbi/search/square', query),
        headers: await _searchHeaders(),
      ),
    );
    final data = _body(response)['data'];
    final trending = data is Map ? data['trending'] : null;
    final list = trending is Map ? (trending['list'] as List<Object?>?) ?? const <Object?>[] : const <Object?>[];
    return [
      for (final (index, row) in list.indexed)
        if (row is Map)
          if (BilibiliVodClient._plain('${row['keyword'] ?? ''}') case final keyword when keyword.isNotEmpty)
            VodHotWord(
              keyword: keyword,
              showName: BilibiliVodClient._plain('${row['show_name'] ?? ''}'),
              position: index + 1,
              icon: BilibiliVodClient._coverOf(row['icon']),
            ),
    ];
  }

  /// The word the station's own search box opens with
  /// (`wbi/search/default`); null when it names none.
  Future<String?> defaultSearchWord() async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/wbi/search/default', await _signed(const {})),
        headers: await _searchHeaders(),
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) return null;
    final word = BilibiliVodClient._plain('${data['show_name'] ?? ''}');
    return word.isEmpty ? null : word;
  }

  // ---------------------------------------------------------------------------
  // Feeds
  // ---------------------------------------------------------------------------

  /// 入站必刷 (`x/web-interface/popular/precious`): the station's own fixed
  /// list of the archives it asks every newcomer to see.
  Future<List<VodVideo>> precious() async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/x/web-interface/popular/precious'),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    final list = data is Map ? (data['list'] as List<Object?>?) ?? const <Object?>[] : const <Object?>[];
    return [
      for (final item in list)
        if (item is Map) ?_listVideoOf(item),
    ];
  }

  /// A sub-zone's newest archives ([tid]), read through the station's own
  /// search table — `wbi/search/type` narrowed to the zone, newest first.
  ///
  /// The endpoint a zone page rode (`x/web-interface/dynamic/region`) is
  /// gone: the station took it down, and its door answers `-404`
  /// (啥都木有) for every zone. The search table is the one door left open
  /// for the same reading — a zone filter (`tids`), publish-time order,
  /// and the zone's own name standing in for the word the search demands
  /// (the zone's videos carry that word, so the answer stays the zone's).
  Future<VodVideoPage> regionLatest({required int tid, int page = 1, int pageSize = 30}) async {
    final word = kBilibiliPartitionNames[tid];
    if (word == null || word.isEmpty) {
      // An id the table does not name has no search reading; the taxonomy's
      // own ranking keeps the page honest (the ranking accepts a top-level
      // id, so a leaf asks its parent).
      final parent = bilibiliPartitionOf(tid)?.parent ?? 0;
      return VodVideoPage(videos: await ranking(rid: parent > 0 ? parent : tid));
    }
    final answer = await _searchType(
      word,
      type: 'video',
      page: page,
      pageSize: pageSize,
      extra: {'tids': '$tid', 'order': 'pubtime'},
    );
    return VodVideoPage(
      videos: [
        for (final hit in answer.results)
          if (hit is Map) ?_videoOf(hit),
      ],
      hasMore: answer.hasMore,
    );
  }

  // ---------------------------------------------------------------------------
  // The cinema
  // ---------------------------------------------------------------------------

  /// One page of a season index (`pgc/season/index/result`): a catalogue
  /// narrowed by [filter] and ordered as it says. The station pages by
  /// number and says itself whether a next one follows.
  Future<VodSeasonPage> seasonIndex({
    required int seasonType,
    VodPgcFilter filter = const VodPgcFilter(),
    int page = 1,
    int pageSize = 30,
  }) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/pgc/season/index/result', {
          'season_type': '$seasonType',
          'st': '$seasonType',
          'type': '1',
          'page': '$page',
          'pagesize': '${pageSize.clamp(1, 50)}',
          'season_version': '${filter.version}',
          'spoken_language_type': '${filter.spokenLanguage}',
          'area': filter.area,
          'is_finish': '${filter.isFinish}',
          'season_status': filter.status,
          'order': '${filter.order}',
          'sort': filter.ascending ? '1' : '0',
        }),
        headers: _headers,
      ),
    );
    final data = _body(response)['data'];
    if (data is! Map) return VodSeasonPage(seasons: const [], cursor: page, hasMore: false);
    final list = (data['list'] as List<Object?>?) ?? const <Object?>[];
    return VodSeasonPage(
      seasons: [
        for (final row in list)
          if (row is Map) ?_seasonOfIndex(row),
      ],
      cursor: page + 1,
      hasMore: data['has_next'] == 1 || data['has_next'] == true,
    );
  }

  /// The airing schedule (`pgc/web/timeline`): [before] days back, today,
  /// and [after] days ahead (each at most seven) of the catalogue [type]
  /// (1 番剧, 3 电影, 4 国创).
  Future<List<VodTimelineDay>> timeline({required int type, int before = 2, int after = 6}) async {
    final response = await http.send(
      LiveRequest.custom(
        method: 'GET',
        url: Uri.https('api.bilibili.com', '/pgc/web/timeline', {
          'types': '$type',
          'before': '${before.clamp(0, 7)}',
          'after': '${after.clamp(0, 7)}',
        }),
        headers: _headers,
      ),
    );
    final days = _body(response)['result'];
    final list = days is List ? days : const <Object?>[];
    return [
      for (final day in list)
        if (day is Map) ?_timelineDayOf(day),
    ];
  }
}

/// One heading of a summary's outline: the heading, and where its stretch
/// starts — the heading's own stamp, else the first line's under it.
VodSummaryPoint? _summaryPointOf(Map<Object?, Object?> part) {
  final lines = (part['part_outline'] as List<Object?>?) ?? const <Object?>[];
  final first = lines.isEmpty ? null : lines.first;
  final seconds =
      BilibiliVodClient._intOf(part['timestamp']) ??
      (first is Map ? BilibiliVodClient._intOf(first['timestamp']) : null);
  if (seconds == null) return null;
  final title = BilibiliVodClient._plain('${part['title'] ?? ''}');
  return VodSummaryPoint(
    title: title.isNotEmpty ? title : (first is Map ? BilibiliVodClient._plain('${first['content'] ?? ''}') : ''),
    at: Duration(seconds: seconds),
  );
}

/// One row of a season index as a season card.
VodSeason? _seasonOfIndex(Map<Object?, Object?> row) {
  final seasonId = BilibiliVodClient._intOf(row['season_id']) ?? 0;
  final title = BilibiliVodClient._plain('${row['title'] ?? ''}');
  if (seasonId <= 0 || title.isEmpty) return null;
  final first = row['first_ep'];
  return VodSeason(
    seasonId: seasonId,
    title: title,
    // The index writes its progress (`全48话`, `连载中`) as its own line.
    subtitle: BilibiliVodClient._plain('${row['index_show'] ?? row['subTitle'] ?? ''}'),
    coverUrl: BilibiliVodClient._coverOf(row['cover']),
    rating: BilibiliVodClient._scoreOf(row['score']),
    episodeId: first is Map ? BilibiliVodClient._intOf(first['ep_id']) : null,
  );
}

/// One day of the schedule.
VodTimelineDay? _timelineDayOf(Map<Object?, Object?> day) {
  final stamp = BilibiliVodClient._intOf(day['date_ts']);
  if (stamp == null) return null;
  final episodes = (day['episodes'] as List<Object?>?) ?? const <Object?>[];
  return VodTimelineDay(
    date: DateTime.fromMillisecondsSinceEpoch(stamp * 1000),
    dayOfWeek: BilibiliVodClient._intOf(day['day_of_week']) ?? 1,
    isToday: day['is_today'] == true,
    items: [
      for (final episode in episodes)
        if (episode is Map)
          if (BilibiliVodClient._intOf(episode['season_id']) case final int seasonId when seasonId > 0)
            VodTimelineItem(
              seasonId: seasonId,
              title: BilibiliVodClient._plain('${episode['title'] ?? ''}'),
              episodeId: BilibiliVodClient._intOf(episode['episode_id']),
              index: BilibiliVodClient._plain('${episode['pub_index'] ?? ''}'),
              coverUrl: BilibiliVodClient._coverOf(episode['cover'] ?? episode['ep_cover']),
              publishedAt: switch (BilibiliVodClient._intOf(episode['pub_ts'])) {
                final pubTs? => DateTime.fromMillisecondsSinceEpoch(pubTs * 1000),
                null => null,
              },
              published: episode['published'] == 1 || episode['published'] == true,
              delayed: episode['delay'] == 1 || episode['delay'] == true,
            ),
    ],
  );
}
