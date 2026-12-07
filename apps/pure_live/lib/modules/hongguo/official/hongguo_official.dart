// Dart port of hongguoTV's ContentRepository (kotlin-tv/core); GPL-3.0-only.
// Two first-party paths: the public website's pages (no signing, the data
// sits in the `_ROUTER_DATA` JSON and the `data-fn-*` script attributes) and
// the app's endpoints (the discovery landpage and search signed in-process;
// the playback model carried by the registered device identity alone).
import 'dart:convert' show jsonDecode, jsonEncode, utf8;
import 'dart:math' as math;
import 'dart:typed_data' show Uint8List;

import 'package:live_net/live_net.dart' show LiveHttp, LiveRequest;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/controller/hongguo_models.dart';
import 'package:pure_live/modules/hongguo/official/hongguo_device.dart';
import 'package:pure_live/modules/hongguo/official/hongguo_media_crypto.dart' show HongguoMediaCrypto;
import 'package:pure_live/modules/hongguo/official/hongguo_signer.dart' show HongguoSigner;
import 'package:pure_live/modules/hongguo/official/hongguo_vendor.dart' show HongguoVendor;

/// One playable rendition of an episode.
final class HongguoRendition {
  /// Creates the rendition.
  const HongguoRendition({
    required this.quality,
    required this.codec,
    required this.url,
    this.width,
    this.height,
    this.key,
  });

  /// The quality tier as a number (1080, 720…), 0 when unknown.
  final int quality;

  /// The codec label the model reports (`h264`, `h265`…).
  final String codec;

  /// The CDN URL — the encrypted file's, when a key is present.
  final String url;

  /// The coded width, when the model reports it.
  final int? width;

  /// The coded height, when the model reports it.
  final int? height;

  /// The derived CENC key; null when the rendition is not encrypted.
  final Uint8List? key;
}

/// The website's rank boards, the four the public pages serve.
enum HongguoWebsiteBoard {
  /// The cross-genre board.
  all('hot-drama', 'rank_hot-drama/page'),

  /// Live-action only.
  real('hot-real-drama', 'rank_hot-real-drama/page'),

  /// Comics only.
  comic('hot-comic-drama', 'rank_hot-comic-drama/page'),

  /// AI drama only.
  ai('hot-ai-drama', 'rank_hot-ai-drama/page');

  HongguoWebsiteBoard(this.route, this.loader);

  /// The board's route under `/rank/`.
  final String route;

  /// The router loader key its data sits behind.
  final String loader;
}

/// One discovery page: the shelf's series plus, on the first page, the
/// selector panel and the cursor the next page asks.
final class HongguoDiscoveryPage {
  /// Creates the page.
  const HongguoDiscoveryPage({required this.items, required this.hasMore, this.next, this.groups = const []});

  /// The page's series.
  final List<HongguoSeries> items;

  /// Whether another page follows.
  final bool hasMore;

  /// The cursor the next page asks, when one follows.
  final HongguoDiscoveryCursor? next;

  /// The selector panel, on the first page.
  final List<HongguoFilterRow> groups;
}

/// The discovery feed's continuation: the offset and the session the next
/// page carries.
final class HongguoDiscoveryCursor {
  /// Creates the cursor.
  const HongguoDiscoveryCursor({required this.offset, required this.session, required this.page});

  /// Where the next page starts.
  final int offset;

  /// The feed's session id.
  final String session;

  /// The page this cursor opens (2..100).
  final int page;
}

/// The search feed's continuation.
final class HongguoSearchCursor {
  /// Creates the cursor.
  const HongguoSearchCursor({required this.page, this.searchId = '', this.passback = '', this.offset});

  /// The page this cursor opens.
  final int page;

  /// The tab's search id.
  final String searchId;

  /// The tab's passback token.
  final String passback;

  /// The tab's own next offset, when it reports one.
  final int? offset;
}

/// The selector dimensions' labels, localized; the wire keys stay as the
/// reference ships them.
String? hongguoDimensionLabel(String type) => switch (type) {
  'genre' => t.hongguo.dimGenre,
  'category_dim_theme' => t.hongguo.dimTheme,
  'category_dim_role' => t.hongguo.dimRole,
  'category_dim_epoch' => t.hongguo.dimEpoch,
  'sort' => t.hongguo.dimSort,
  'gender' => t.hongguo.dimGender,
  'online_time' => t.hongguo.dimTime,
  'creation_status' => t.hongguo.dimStatus,
  _ => null,
};

/// The station's public web address, and the page a series opens on.
const String kHongguoSite = 'https://hongguoduanju.com';

/// One episode vid the platform names. The detail pages used to print plain
/// numbers; they now carry the `v1_…` base64url form beside them, and both
/// travel through the same playback and comment endpoints verbatim.
final RegExp kHongguoVidPattern = RegExp(r'^(?:[0-9]{1,30}|v[0-9]_[A-Za-z0-9_-]{8,80})$');
const String _kLandpageHost = 'https://api5-normal-sinfonlineb.fqnovel.com';
const String _kSearchHost = 'https://api5-normal-sinfonlinea.fqnovel.com';
const String _kPlayerUa =
    'com.phoenix.read/71532 (Linux; U; Android 9; SM-N9860; Build/PQ3A.190705.10241111;tt-ok/3.12.13.20)';

/// The UA the website's own pages send; its fallback play-info route is a web
/// endpoint and answers a browser client, not the app's.
const String _kWebUa =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36';

/// The official client the station's feeds ask.
///
/// Base, not final: the feeds controllers' tests substitute the client with
/// a subclass that answers from a script, so no network ever runs there.
base class HongguoOfficialClient {
  /// Creates the client over [http].
  HongguoOfficialClient({required LiveHttp http})
    : _http = http,
      _signer = HongguoSigner(),
      _session = HongguoDeviceSession(http: http);

  final LiveHttp _http;
  final HongguoSigner _signer;
  final HongguoDeviceSession _session;

  /// host → name → (value, expiry); a null expiry lives as long as the
  /// process, as the platform's own session cookies do.
  final Map<String, Map<String, (String value, int? expiresAtMs)>> _cookies = {};

  /// The website's suggestion call names the browsing session; the platform
  /// issues one per page load, so a random id per client is what it sees.
  final String _webId = _sessionId();

  static String _sessionId() {
    final random = math.Random.secure();
    final hex = List<String>.generate(32, (_) => random.nextInt(16).toRadixString(16));
    return '${hex.sublist(0, 8).join()}-${hex.sublist(8, 12).join()}-${hex.sublist(12, 16).join()}'
        '-${hex.sublist(16, 20).join()}-${hex.sublist(20, 32).join()}';
  }

  // ---- transport ---------------------------------------------------------

  Map<String, String> _cookieHeaderFor(Uri uri) {
    final jar = _cookies[uri.host];
    if (jar == null || jar.isEmpty) return const {};
    final now = DateTime.now().millisecondsSinceEpoch;
    // A cookie the platform let go must not ride on the next request: the
    // rank boards answer a fresh session each visit, and a stale one reads
    // as an empty board.
    jar.removeWhere((_, cookie) => cookie.$2 != null && cookie.$2! <= now);
    if (jar.isEmpty) return const {};
    return {
      'Cookie': [for (final entry in jar.entries) '${entry.key}=${entry.value.$1}'].join('; '),
    };
  }

  void _storeCookies(Uri uri, List<String> setCookies) {
    if (setCookies.isEmpty) return;
    final jar = _cookies.putIfAbsent(uri.host, () => {});
    for (final header in setCookies) {
      final attributes = header.split(';');
      final pair = attributes.first.trim();
      final at = pair.indexOf('=');
      if (at <= 0) continue;
      final name = pair.substring(0, at).trim();
      final value = pair.substring(at + 1).trim();
      int? expiresAtMs;
      // RFC 6265 §5.3: when a header carries both, Max-Age wins and the
      // Expires attribute is ignored — reading them in attribute order would
      // let a later Expires (e.g. a future date next to Max-Age=0) keep a
      // cookie the server deleted alive for the whole process.
      var sawMaxAge = false;
      for (final attribute in attributes.skip(1)) {
        final parts = attribute.split('=');
        final key = parts.first.trim().toLowerCase();
        if (key == 'max-age' && parts.length > 1) {
          sawMaxAge = true;
          expiresAtMs = DateTime.now().millisecondsSinceEpoch + (int.tryParse(parts[1].trim()) ?? 0);
        } else if (key == 'expires' && parts.length > 1 && !sawMaxAge) {
          expiresAtMs = _httpDateMs(parts.skip(1).join('=').trim());
        }
      }
      jar[name] = (value, expiresAtMs);
    }
  }

  /// Sends the request; [retry] repeats once on a transient failure (the
  /// platform's CDN soft-blocks a page now and then).
  Future<String> _text(
    Uri uri, {
    Uint8List? body,
    Map<String, String> headers = const {},
    String userAgent = HongguoVendor.videoUa,
    bool retry = false,
  }) async {
    Future<String> fetch() async {
      final response = await _http.send(
        LiveRequest.custom(
          method: body == null ? 'GET' : 'POST',
          url: uri,
          bodyBytes: body,
          contentType: body == null ? null : 'application/json; charset=utf-8',
          headers: {'User-Agent': userAgent, 'Accept-Language': 'zh-CN,zh;q=0.9', ..._cookieHeaderFor(uri), ...headers},
          timeout: const Duration(seconds: 30),
        ),
      );
      _storeCookies(uri, response.setCookies);
      if (!response.isOk) {
        throw HongguoOfficialFailure(t.hongguo.httpFailed(code: response.statusCode));
      }
      return response.text;
    }

    try {
      return await fetch();
    } on Object {
      if (!retry) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 700));
      return await fetch();
    }
  }

  /// Reads a body these endpoints answer with a JSON object.
  ///
  /// A bare `jsonDecode` throws `FormatException` for the two shapes this CDN
  /// really does hand back now and then — a 200 whose body is empty, and an HTML
  /// wall where the object was expected — and a `FormatException` that reaches the
  /// player is a card reading `Unexpected end of input (at character 1)` over a
  /// video the viewer only asked to watch. The module's own failure is what the
  /// error card, its wording and its auto-retry are built to carry, so the two
  /// refusals are said here once, in the caller's words.
  static Map<String, Object?> _jsonBody(String raw, {required String emptyMessage}) {
    if (raw.trim().isEmpty) {
      throw HongguoOfficialFailure(emptyMessage);
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (error) {
      throw HongguoOfficialFailure(t.hongguo.officialFormatChanged(error: '$error'));
    }
    if (decoded is! Map<String, Object?>) {
      throw HongguoOfficialFailure(emptyMessage);
    }
    return decoded;
  }

  // ---- website pages -----------------------------------------------------

  /// The `_ROUTER_DATA` JSON embedded in a page, braces matched, strings
  /// respected.
  static Map<String, Object?> extractRouter(String html) {
    final marker = html.indexOf('_ROUTER_DATA');
    if (marker < 0) {
      throw HongguoOfficialFailure(t.hongguo.pageEmpty);
    }
    final first = html.indexOf('{', marker);
    if (first < 0) {
      throw HongguoOfficialFailure(t.hongguo.pageDataMalformed);
    }
    var depth = 0;
    var quoted = false;
    var escaped = false;
    for (var i = first; i < html.length; i++) {
      final code = html.codeUnitAt(i);
      if (quoted) {
        if (escaped) {
          escaped = false;
        } else if (code == 0x5C) {
          escaped = true;
        } else if (code == 0x22) {
          quoted = false;
        }
        continue;
      }
      if (code == 0x22) {
        quoted = true;
      } else if (code == 0x7B || code == 0x5B) {
        depth++;
      } else if (code == 0x7D || code == 0x5D) {
        depth--;
        if (depth == 0) {
          // Brace balance is not well-formedness: a bare `jsonDecode` lets a
          // `FormatException` reach the player as engine words over an error
          // card — `_jsonBody`'s own note, on the third 200-but-not-JSON path.
          final Object? decoded;
          try {
            decoded = jsonDecode(html.substring(first, i + 1));
          } on FormatException {
            throw HongguoOfficialFailure(t.hongguo.pageDataMalformed);
          }
          if (decoded is Map<String, Object?>) return decoded;
          throw HongguoOfficialFailure(t.hongguo.pageDataMalformed);
        }
      }
    }
    throw HongguoOfficialFailure(t.hongguo.pageDataIncomplete);
  }

  Map<String, Object?> _routerOf(String html) {
    final root = extractRouter(html);
    final loader = root['loaderData'];
    return loader is Map<String, Object?> ? loader : const {};
  }

  /// One board page from the public website.
  Future<({List<HongguoSeries> items, bool hasMore, int totalPages})> websiteRank(
    HongguoWebsiteBoard board, {
    int page = 1,
  }) async {
    final html = await _text(Uri.parse('$kHongguoSite/rank/${board.route}?page=$page'), retry: true);
    final payload = _rankPayload(html, board);
    if (payload['isSuccess'] != true) {
      throw HongguoOfficialFailure(t.hongguo.boardUnavailable);
    }
    final rows = payload['rankList'];
    if (rows is! List<Object?>) {
      throw HongguoOfficialFailure(t.hongguo.boardFormatChanged);
    }
    final pagination = payload['pagination'];
    final totalPages = pagination is Map<String, Object?> ? _intOf(pagination['totalPages']) ?? 0 : 0;
    if (totalPages < 1) {
      throw HongguoOfficialFailure(t.hongguo.boardPageMissing);
    }
    final items = <HongguoSeries>[];
    for (final row in rows) {
      if (row is! Map<String, Object?>) continue;
      final series = _seriesFromRank(row);
      if (series != null) items.add(series);
    }
    return (items: items, hasMore: items.isNotEmpty && page < totalPages && page < 100, totalPages: totalPages);
  }

  /// A board read whole: every page it claims, so the题材 filter and the
  /// board positions cover the full list rather than the page on screen. The
  /// website's boards are five pages of twenty; more than that means the
  /// source changed shape, and reading it unbounded is not worth the risk.
  Future<List<HongguoSeries>> websiteRankSnapshot(HongguoWebsiteBoard board) async {
    final first = await websiteRank(board);
    if (first.totalPages > 5) {
      throw HongguoOfficialFailure(t.hongguo.boardPageOverflow);
    }
    final items = [...first.items];
    for (var page = 2; page <= first.totalPages; page++) {
      final next = await websiteRank(board, page: page);
      // A page that answers nothing is a source change, not an empty board:
      // stop rather than serve half a list as the whole of it.
      if (next.items.isEmpty) {
        throw HongguoOfficialFailure(t.hongguo.boardIncomplete);
      }
      items.addAll(next.items);
    }
    return items;
  }

  /// The rank payload behind the page's `data-fn-*` script attributes —
  /// read as data only, never executed. The renderer wraps it two ways, and
  /// which one a page gets is up to it: a `mergeLoaderData` tag carrying the
  /// JSON inline (`p`), or one pointing at a separate `r` tag that registered
  /// the same loader and key (`s`). The board's own page answers the first
  /// shape and its continuation pages the second, so both are read, the `r`
  /// tags are collected first, and the tag pattern tolerates quoted `>`.
  static Map<String, Object?> _rankPayload(String html, HongguoWebsiteBoard board) {
    final tagPattern = RegExp(r"""<script\b(?:[^>"']|"[^"]*"|'[^']*')*>""");
    // `loader → key → value`, as the page's own `r` registry holds it.
    final registry = <String, Map<String, Object?>>{};
    final pointers = <Object?>[];
    for (final match in tagPattern.allMatches(html)) {
      final tag = match.group(0)!;
      final name = _scriptAttribute(tag, 'data-fn-name');
      if (name != 'r' && name != 'mergeLoaderData') continue;
      final argsRaw = _scriptAttribute(tag, 'data-fn-args');
      if (argsRaw == null) continue;
      final List<Object?> args;
      try {
        final decoded = jsonDecode(_unescapeAttribute(argsRaw));
        if (decoded is! List<Object?>) continue;
        args = decoded;
      } on FormatException {
        // One script tag whose arguments are not JSON is not a reason to give
        // up on the page: another tag may carry the board.
        continue;
      }
      if (args.isEmpty || args[0] != board.loader) continue;
      if (name == 'r' && args.length > 2 && args[1] is String && args[2] is Map<String, Object?>) {
        registry.putIfAbsent(args[1]! as String, () => args[2]! as Map<String, Object?>);
      } else if (name == 'mergeLoaderData' && args.length > 1 && args[1] is List<Object?>) {
        for (final entry in args[1]! as List<Object?>) {
          if (entry is! Map<String, Object?> || entry['key'] != 'content') continue;
          final fnArgs = entry['routerDataFnArgs'];
          if (fnArgs is! List<Object?> || fnArgs.isEmpty) continue;
          final inlined = entry['routerDataFnName'] == 'p';
          // A pointer names its registry entry by its quoted loader and key.
          final named = fnArgs.length > 1 && fnArgs[1] == '"content"';
          if (inlined || named) pointers.add(inlined ? fnArgs[0] : registry[namespacedLoaderKey(fnArgs[0])]);
        }
      }
    }
    for (final raw in [...pointers, registry['content']]) {
      if (raw is Map<String, Object?>) return raw;
      if (raw is! String) continue;
      final Object? decoded;
      try {
        decoded = jsonDecode(raw);
      } on FormatException {
        continue;
      }
      if (decoded is Map<String, Object?>) return decoded;
    }
    throw HongguoOfficialFailure(t.hongguo.boardUnavailable);
  }

  /// The registry key a `mergeLoaderData` pointer names: the platform writes
  /// the loader's own slash as `/-`, which the quoted argument then escapes.
  static String namespacedLoaderKey(Object? raw) => '${raw ?? ''}'.replaceAll(r'\/', '/').replaceAll('"', '');

  /// One `data-fn-*` attribute of a script tag, whichever quote style the
  /// renderer used for it.
  static String? _scriptAttribute(String tag, String name) {
    final match = RegExp('$name=(?:"([^"]*)"|\'([^\']*)\')').firstMatch(tag);
    return match?.group(1) ?? match?.group(2);
  }

  static String _unescapeAttribute(String value) => value
      .replaceAll('&quot;', '"')
      .replaceAll('&amp;', '&')
      .replaceAll('&#x27;', "'")
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  /// One series' detail and its episode vid list, from the public page.
  Future<HongguoSeriesDetail> detail(String seriesId) async {
    // The id rides the first-party URL raw and a deep link hands it over
    // unvetted — the siblings' own entry gates (`related`, `playbackLadder`)
    // keep junk out of the query string.
    if (!RegExp(r'^[0-9]{1,30}$').hasMatch(seriesId)) {
      throw HongguoOfficialFailure(t.hongguo.episodeIdInvalid);
    }
    final html = await _text(Uri.parse('$kHongguoSite/detail?series_id=$seriesId'));
    final detailPage = _routerOf(html)['detail_page'];
    final raw = detailPage is Map<String, Object?> ? detailPage['seriesDetail'] : null;
    if (raw is! Map<String, Object?>) {
      throw HongguoOfficialFailure(t.hongguo.detailUnavailable);
    }
    final vidList = raw['vid_list'];
    if (vidList is! List<Object?> || vidList.isEmpty) {
      throw HongguoOfficialFailure(t.hongguo.episodesUnavailable);
    }
    final vids = [for (final vid in vidList) vid.toString()];
    if (vids.any((vid) => !kHongguoVidPattern.hasMatch(vid))) {
      throw HongguoOfficialFailure(t.hongguo.episodesDataBad);
    }
    // The figures the phone prints under the series' own star sit beside the
    // detail rather than in it, and the counts arrive as strings.
    final social = detailPage is Map<String, Object?> ? detailPage['seriesSocialInfo'] : null;
    final socialJson = social is Map<String, Object?> ? social : const <String, Object?>{};
    final heat = socialJson['hot_score_data'];
    final meta = HongguoSeriesMeta(
      seriesId: seriesId,
      title: _str(raw, 'series_name'),
      intro: _str(raw, 'series_intro'),
      episodeCount: vids.length,
      statusText: _str(raw, 'episode_right_text'),
      followedCount: _intOf(socialJson['series_favorite_count']) ?? 0,
      likeCount: _intOf(socialJson['series_like_count']) ?? 0,
      rating: _doubleOf(socialJson['rating']) ?? 0,
      hot: heat is Map<String, Object?> ? _str(heat, 'text') : _str(socialJson, 'hot_text'),
      rankLabel: _str(socialJson, 'rank_label'),
      cover: _cleanUrl(_str(raw, 'series_cover')),
      categories: _tagNames(raw),
    );
    return HongguoSeriesDetail(
      meta: meta,
      episodes: [for (var i = 0; i < vids.length; i++) HongguoEpisode(index: i + 1, vid: vids[i])],
    );
  }

  /// Anonymous server suggestions for a half-typed word — the platform does
  /// the pinyin matching here, so a failed read never blocks the search
  /// itself. Eight at most, as the website asks for.
  Future<List<String>> searchSuggestions(String keyword) async {
    final clean = keyword.trim();
    if (clean.isEmpty || clean.length > 80) return const [];
    final raw = await _text(
      Uri.parse(
        '$kHongguoSite/incent_resource/suggestion?app_id=8662&web_id=$_webId'
        '&query=${Uri.encodeQueryComponent(clean)}&count=8',
      ),
      retry: true,
    );
    final decoded = _jsonBody(raw, emptyMessage: t.hongguo.suggestUnavailable);
    final rows = decoded['suggest_list'];
    if (rows is! List<Object?>) {
      throw HongguoOfficialFailure(t.hongguo.suggestUnavailable);
    }
    final words = <String>[];
    for (final row in rows) {
      if (row is! Map<String, Object?>) continue;
      var word = _str(row, 'name');
      if (word.isEmpty) {
        final display = row['display_words'];
        if (display is List<Object?> && display.isNotEmpty) word = '${display.first}'.trim();
      }
      if (word.isEmpty || word.length > 80 || words.contains(word)) continue;
      words.add(word);
      if (words.length >= 8) break;
    }
    return words;
  }

  /// The website's cross-category search page.
  Future<({List<HongguoSeries> items, bool hasMore})> websiteSearch(String keyword, {int page = 1}) async {
    // The word is the one user-typed string that reaches the wire uncapped;
    // the suggestions' own bound is the platform's convention for how long a
    // word may be, and a refusal beats a 414's bare error code.
    final clean = keyword.trim();
    if (clean.length > 80) {
      throw HongguoOfficialFailure(t.hongguo.searchQueryTooLong);
    }
    final raw = await _text(
      Uri.parse('$kHongguoSite/api/search/result?query=${Uri.encodeQueryComponent(clean)}&page=$page'),
      retry: true,
    );
    final section = _jsonBody(raw, emptyMessage: t.hongguo.searchResponseFormatChanged);
    final pageNum = section['pageNum'];
    if (pageNum is num && pageNum.toInt() != page) {
      throw HongguoOfficialFailure(t.hongguo.searchPageMismatch);
    }
    final rows = section['searchList'];
    if (rows is! List<Object?>) {
      throw HongguoOfficialFailure(t.hongguo.searchFormatChanged);
    }
    final items = <HongguoSeries>[];
    for (final row in rows) {
      if (row is! Map<String, Object?>) continue;
      final series = _seriesFromCard(row);
      if (series != null) items.add(series);
    }
    final totalPages = _intOf(section['totalPages']) ?? 0;
    final more = section['hasMore'] == true || (totalPages > 0 && page < totalPages);
    return (items: items, hasMore: items.isNotEmpty && page < 100 && more);
  }

  // ---- signed app endpoints ----------------------------------------------

  /// The discovery landpage: one shelf under a selection, paged by cursor.
  Future<HongguoDiscoveryPage> discovery({
    Map<String, String> selection = const {},
    HongguoDiscoveryCursor? cursor,
  }) async {
    final values = {
      ...HongguoVendor.device,
      'version_code': '73532',
      'manifest_version_code': '73532',
      'update_version_code': '73532',
      'pv_player': '73532',
      'version_name': '7.3.5.32',
    };
    final selected = <String, Object?>{};
    for (final type in const [
      'genre',
      'category_dim_theme',
      'category_dim_role',
      'category_dim_epoch',
      'sort',
      'gender',
      'online_time',
      'creation_status',
    ]) {
      final chosen = selection[type];
      selected[type] = chosen == null ? <Object?>[] : <Object?>[chosen];
    }
    final scene = selection['genre'] == 'comic_series' || selection['genre'] == 'ai_series'
        ? selection['genre']!
        : 'default';
    final body = utf8.encode(
      jsonEncode({
        'offset': cursor?.offset ?? 0,
        'limit': 24,
        'need_selector_panel': cursor == null,
        'select_items': selected,
        'session_id': cursor?.session ?? '',
        'req_type': cursor == null ? 'default' : 'only_content',
        'client_req_type': 3,
        'filter_ids': '',
        'req_scene': scene,
      }),
    );
    final signed = _signer.sign(
      '$_kLandpageHost/reading/distribution/category/landpage/v/',
      values,
      body: Uint8List.fromList(body),
    );
    final raw = await _text(Uri.parse(signed.url), body: signed.body, headers: signed.headers, retry: true);
    final root = _jsonBody(raw, emptyMessage: t.hongguo.categoriesUnavailable);
    if ((root['code'] is num ? (root['code']! as num).toInt() : -1) != 0) {
      throw HongguoOfficialFailure(t.hongguo.categoriesUnavailable);
    }
    final data = root['data'];
    if (data is! Map<String, Object?>) {
      throw HongguoOfficialFailure(t.hongguo.categoryDataMissing);
    }
    final rows = data['video_data'];
    if (rows is! List<Object?>) {
      throw HongguoOfficialFailure(t.hongguo.categoryListMissing);
    }
    final items = <HongguoSeries>[];
    for (final row in rows) {
      if (row is! Map<String, Object?>) continue;
      final id = _str(row, 'series_id');
      final title = _str(row, 'title');
      if (!RegExp(r'^[0-9]{1,30}$').hasMatch(id) || title.isEmpty) continue;
      items.add(
        HongguoSeries(
          seriesId: id,
          title: title,
          episodeCount: _intOf(row['episode_cnt']) ?? 0,
          cover: _cleanUrl(_str(row, 'cover')),
          intro: _str(row, 'video_desc'),
          category: _schemaTags(row['category_schema']),
        ),
      );
    }
    if (rows.isNotEmpty && items.isEmpty) {
      throw HongguoOfficialFailure(t.hongguo.categoryItemsMalformed);
    }
    var groups = const <HongguoFilterRow>[];
    final selectorRows = data['selector_rows'];
    if (cursor == null && selectorRows is List<Object?>) {
      final parsed = <HongguoFilterRow>[];
      for (final row in selectorRows) {
        if (row is! Map<String, Object?>) continue;
        final type = _str(row, 'type');
        final label = hongguoDimensionLabel(type);
        if (label == null) continue;
        final options = <HongguoFilterOption>[];
        final rawItems = row['items'];
        if (rawItems is List<Object?>) {
          for (final item in rawItems) {
            if (item is! Map<String, Object?>) continue;
            final id = _str(item, 'selector_item_id');
            final name = _str(item, 'show_name');
            if (RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(id) && name.isNotEmpty && name.length <= 40) {
              options.add(HongguoFilterOption(id: id, name: name));
            }
          }
        }
        parsed.add(HongguoFilterRow(type: type, rowName: label, items: options));
      }
      groups = parsed;
      if (groups.every((group) => group.type != 'genre')) {
        throw HongguoOfficialFailure(t.hongguo.categoryFilterMissing);
      }
    }
    final page = cursor?.page ?? 1;
    final more = data['has_more'] == true && page < 100;
    HongguoDiscoveryCursor? next;
    if (more) {
      final offset = _intOf(data['next_offset']) ?? -1;
      final session = _str(data, 'session_id').isNotEmpty ? _str(data, 'session_id') : cursor?.session ?? '';
      if (offset <= (cursor?.offset ?? 0) || session.isEmpty) {
        throw HongguoOfficialFailure(t.hongguo.categoryNextBad);
      }
      next = HongguoDiscoveryCursor(offset: offset, session: session, page: page + 1);
    }
    return HongguoDiscoveryPage(items: items, hasMore: more, next: next, groups: groups);
  }

  /// The app's own search: richer than the website's, but the tab's cursor
  /// must be carried between pages.
  Future<({List<HongguoSeries> items, bool hasMore, HongguoSearchCursor? next})> appSearch(
    String keyword, {
    HongguoSearchCursor? cursor,
    HongguoGenre genre = HongguoGenre.shortPlay,
  }) async {
    // The app's own search is scoped to one shelf: 11 is the live-action
    // short drama tab, 19 everything animated — asking 11 alone can never
    // answer a comic.
    final tabType = genre == HongguoGenre.shortPlay ? 11 : 19;
    final page = cursor?.page ?? 1;
    // The word rides the signed query raw; the website search's own bound is
    // this word's ceiling too (the suggestions' 80), and the typed refusal
    // reads better than the transport's bare code.
    final clean = keyword.trim();
    if (clean.length > 80) {
      throw HongguoOfficialFailure(t.hongguo.searchQueryTooLong);
    }
    final values = {
      ...HongguoVendor.device,
      'version_code': '72232',
      'manifest_version_code': '72232',
      'update_version_code': '72232',
      'pv_player': '72232',
      'version_name': '7.2.2.32',
      'query': clean,
      'count': '20',
      'offset': '${(page - 1) * 20}',
      'tab_type': '$tabType',
      'bookshelf_search_plan': '4',
      'use_correct': 'true',
      'user_is_login': '0',
    };
    final searchId = cursor?.searchId ?? '';
    final passback = cursor?.passback ?? '';
    if (searchId.isNotEmpty) values['search_id'] = searchId;
    if (passback.isNotEmpty) values['passback'] = passback;
    final offsetOverride = cursor?.offset;
    if (offsetOverride != null && offsetOverride >= 0) values['offset'] = '$offsetOverride';
    final signed = _signer.sign('$_kSearchHost/reading/bookapi/search/tab/v', values);
    // The CDN soft-blocks a page now and then, and every sibling read here
    // retries once — this signed ask now retries like its siblings.
    final raw = await _text(
      Uri.parse(signed.url),
      headers: signed.headers,
      userAgent: HongguoVendor.appUa,
      retry: true,
    );
    final data = _jsonBody(raw, emptyMessage: t.hongguo.searchUnavailable);
    if ((data['code'] is num ? (data['code']! as num).toInt() : -1) != 0) {
      throw HongguoOfficialFailure(t.hongguo.searchUnavailable);
    }
    final tabsValue =
        data['search_tabs'] ??
        (data['data'] is Map<String, Object?> ? (data['data']! as Map<String, Object?>)['search_tabs'] : null);
    final tabs = tabsValue is List<Object?> ? tabsValue : null;
    if (tabs == null) {
      throw HongguoOfficialFailure(t.hongguo.searchItemsMalformed);
    }
    Map<String, Object?>? tab;
    for (final row in tabs) {
      if (row is Map<String, Object?> && _intOf(row['tab_type']) == tabType) tab = row;
    }
    if (tab == null) {
      throw HongguoOfficialFailure(t.hongguo.searchServiceUnavailable);
    }
    final items = <HongguoSeries>[];
    final cells = tab['data'];
    if (cells is List<Object?>) {
      for (final cell in cells) {
        if (cell is! Map<String, Object?>) continue;
        final videoRows = cell['video_data'];
        final video = videoRows is List<Object?> && videoRows.isNotEmpty && videoRows[0] is Map<String, Object?>
            ? videoRows[0]! as Map<String, Object?>
            : null;
        if (video == null) continue;
        final id = _str(video, 'series_id').isNotEmpty
            ? _str(video, 'series_id')
            : _str(cell, 'book_id').isNotEmpty
            ? _str(cell, 'book_id')
            : _str(cell, 'search_result_id');
        final highlight = cell['search_high_light'];
        final title = highlight is Map<String, Object?> && highlight['title'] is Map<String, Object?>
            ? _str(highlight['title']! as Map<String, Object?>, 'text')
            : '';
        // _intOf, not a bare cast: a numeric-string cell would throw straight
        // through the loop and cost the whole page its results (the same rule
        // hongguo_related.dart:159 states for its own read).
        final count = _intOf(video['episode_cnt']) ?? 0;
        if (!RegExp(r'^[0-9]{1,30}$').hasMatch(id)) continue;
        items.add(
          HongguoSeries(
            seriesId: id,
            title: title.isNotEmpty ? _stripTags(title) : _str(video, 'title'),
            episodeCount: count,
            cover: _cleanUrl(_str(video, 'cover').isNotEmpty ? _str(video, 'cover') : _str(video, 'cover_url')),
            intro: _str(video, 'video_desc'),
            hot: _str(video, 'rec_text'),
            category: _str(video, 'sub_title'),
          ),
        );
      }
    }
    final hasMore = tab['has_more'] == true && page < 100;
    final nextOffset = _intOf(tab['next_offset']);
    final next = hasMore
        ? HongguoSearchCursor(
            page: page + 1,
            searchId: _str(tab, 'search_id'),
            passback: _str(tab, 'passback'),
            offset: nextOffset,
          )
        : null;
    return (items: items, hasMore: hasMore, next: next);
  }

  // ---- playback ----------------------------------------------------------

  /// Forgets the playback identity, so the next ladder asks registers a
  /// fresh anonymous device.
  Future<void> resetDevice() => _session.reset();

  /// The models fetched ahead of playback, with the moment they were read. An
  /// ahead entry lives a minute and is taken once, so a failed retry never
  /// reuses the same stale address — the reference's rule.
  final Map<String, (List<HongguoRendition> ladder, DateTime savedAt)> _aheadLadders = {};

  static const Duration _aheadTtl = Duration(seconds: 60);
  static const int _aheadLimit = 6;

  /// Every playable rendition of one episode, best tier last. [ahead] names
  /// the next episodes' vids (at most two): their models come back in the
  /// same round trip and wait for the handoff, as the reference's
  /// `metadataAhead` does. The model endpoint needs no signature — the
  /// registered device identity is the ticket.
  ///
  /// That ticket only reaches so far: an anonymous session is answered a 200
  /// with no bytes at all (`播放信息为空`), so the episode falls to the
  /// website's own fallback play info — [_webFallbackRendition], the full file
  /// its own player takes. Only when no address answers at all does the model
  /// call's own refusal reach the viewer.
  Future<List<HongguoRendition>> playbackLadder(String vid, {List<String> ahead = const []}) async {
    if (!kHongguoVidPattern.hasMatch(vid)) {
      throw HongguoOfficialFailure(t.hongguo.episodeIdBad);
    }
    final wanted = [
      for (final id in ahead)
        if (id != vid) id,
    ].take(2).toList();
    if (wanted.any((id) => !kHongguoVidPattern.hasMatch(id))) {
      throw HongguoOfficialFailure(t.hongguo.episodeIdBad);
    }
    final cached = _takeAhead(vid);
    if (cached != null) return cached;
    final ids = [vid, ...wanted];
    List<HongguoRendition> ladder;
    try {
      ladder = await _modelLadder(ids, vid);
    } on Object catch (error) {
      if (error is! HongguoOfficialFailure && error is! HongguoDeviceException) rethrow;
      // The app's model refused this session. The website's own fallback play
      // info hands the full episode over without a signature, so the episode
      // keeps its length.
      final fallback = <String, HongguoRendition>{};
      for (final next in ids) {
        try {
          final rendition = await _webFallbackRendition(next);
          if (rendition != null) fallback[next] = rendition;
        } on Object {
          // The next episode asks again when its turn comes.
        }
      }
      final current = fallback[vid];
      // No full copy anywhere: the model's own words describe the refusal
      // better than the site's ten-second public teaser would.
      if (current == null) rethrow;
      // A session refused for this episode is refused for the two queued
      // behind it too; hand them their address now so the next episode starts
      // from the cache. This episode's own address goes back uncached — an
      // ahead entry is taken once so a failed retry reads fresh, and caching
      // the very address that just failed would replay the failure for a
      // whole TTL (`_modelLadder`'s loop skips the current vid the same way).
      for (final next in ids.skip(1)) {
        final rendition = fallback[next];
        if (rendition != null) _rememberAhead(next, [rendition]);
      }
      return [current];
    }
    return ladder;
  }

  /// The website's own fallback play info: the episode's whole file, the copy
  /// its `video` element plays when the protected path is refused.
  ///
  /// The app's playback model answers an anonymous session with no bytes at
  /// all; this route answers a bare JSON holding `main_url` (measured: the
  /// same 143-second file the site plays, where `/video/public/<vid>/360p.mp4`
  /// is a ten-second teaser). No signature, no device identity, no cookie.
  Future<HongguoRendition?> _webFallbackRendition(String vid) async {
    final body = utf8.encode(jsonEncode({'item_id': vid}));
    final raw = await _text(
      Uri.parse('$kHongguoSite/api/video/protected/fallback-play-info?aid=8662'),
      body: Uint8List.fromList(body),
      headers: const {
        'User-Agent': _kWebUa,
        'Accept': 'application/json; charset=utf-8',
        'Content-Type': 'application/json',
        'Referer': '$kHongguoSite/',
      },
      retry: true,
    );
    final data = _jsonBody(raw, emptyMessage: t.hongguo.playUrlEmpty);
    final status = data['base_resp'];
    final code = status is Map<String, Object?> ? _intOf(status['StatusCode']) : null;
    if (code != null && code != 0) return null;
    final url = _cleanUrl(_str(data, 'main_url'));
    if (!url.startsWith('http')) return null;
    final expire = _intOf(data['url_expire']) ?? 0;
    if (expire > 0 && expire < DateTime.now().millisecondsSinceEpoch ~/ 1000) return null;
    return HongguoRendition(quality: 0, codec: 'h264', url: url);
  }

  /// The app's own ladder for [ids], read from the row named [vid].
  Future<List<HongguoRendition>> _modelLadder(List<String> ids, String vid) async {
    final models = await _playbackModels(ids);
    Map<String, Object?>? entry;
    final named = models[vid];
    if (named is Map<String, Object?>) {
      entry = named;
    } else {
      for (final value in models.values) {
        if (value is Map<String, Object?>) {
          entry = value;
          break;
        }
      }
    }
    if (entry == null) {
      throw HongguoOfficialFailure(t.hongguo.playInfoEmpty);
    }
    final model = _modelOf(entry);
    if (model == null) {
      throw HongguoOfficialFailure(t.hongguo.playModelEmpty);
    }
    for (final next in ids.skip(1)) {
      final row = models[next];
      if (row is! Map<String, Object?>) continue;
      final aheadModel = _modelOf(row);
      if (aheadModel == null) continue;
      final renditions = _inlineRenditions(aheadModel);
      // Only an inline ladder is worth keeping: a fallback envelope would
      // need its own round trip, which the handoff would pay anyway.
      if (renditions.isEmpty) continue;
      _rememberAhead(next, renditions);
    }
    final inline = _inlineRenditions(model);
    if (inline.isNotEmpty) return inline;
    return await _fallbackLadder(model);
  }

  /// The `data` map of the player-model call for [ids] — the current vid plus
  /// at most two ahead, in one request.
  Future<Map<String, Object?>> _playbackModels(List<String> ids) async {
    final identity = await _session.profile();
    final body = utf8.encode(
      '{"biz_param":{"detail_page_version":0,"device_level":3,"disable_digg_stat":false,'
      '"need_all_video_definition":true,"need_mp4_align":false,"use_os_player":false,'
      '"use_server_dns":false,"video_platform":1024},"mixed_video_id_map":{"1004":'
      '${jsonEncode(ids)}}}',
    );
    final query = HongguoSigner.encodeValues({
      ...identity.values,
      '_rticket': '${DateTime.now().millisecondsSinceEpoch}',
    });
    final url = '$_kLandpageHost/novel/player/multi_video_model/v1/?$query';
    final headers = <String, String>{
      'User-Agent': _kPlayerUa,
      'Accept': 'application/json; charset=utf-8,application/x-protobuf',
      if (identity.cookie.isNotEmpty) 'Cookie': identity.cookie,
    };
    var raw = await _text(Uri.parse(url), body: Uint8List.fromList(body), headers: headers, retry: true);
    // An empty answer is transient: read again, up to three reads in all,
    // each with a fresh ticket and never a new device identity.
    for (final delay in const [700, 1500]) {
      if (raw.trim().isNotEmpty) break;
      await Future<void>.delayed(Duration(milliseconds: delay));
      final again = HongguoSigner.encodeValues({
        ...identity.values,
        '_rticket': '${DateTime.now().millisecondsSinceEpoch}',
      });
      raw = await _text(
        Uri.parse('$_kLandpageHost/novel/player/multi_video_model/v1/?$again'),
        body: Uint8List.fromList(body),
        headers: headers,
      );
    }
    final data = _jsonBody(raw, emptyMessage: t.hongguo.playInfoEmpty);
    final code = _intOf(data['Code']) ?? _intOf(data['code']) ?? 0;
    if (code != 0) {
      throw HongguoOfficialFailure(t.hongguo.playUnavailable(code: code));
    }
    final map = data['data'];
    if (map is! Map<String, Object?>) {
      throw HongguoOfficialFailure(t.hongguo.playInfoEmpty);
    }
    return map;
  }

  /// The `video_model` of one model row, decoded when it came as a string.
  static Map<String, Object?>? _modelOf(Map<String, Object?> entry) {
    final rawModel = entry['video_model'];
    final model = rawModel is Map<String, Object?>
        ? rawModel
        : rawModel is String && rawModel.isNotEmpty
        ? () {
            try {
              return jsonDecode(rawModel);
            } on Object {
              // A corrupt model string is one row lost, not a playback
              // failure: _jsonBody's own note says a bare FormatException
              // here would bypass the web fallback the ladder runs.
              return null;
            }
          }()
        : null;
    return model is Map<String, Object?> ? model : null;
  }

  void _rememberAhead(String vid, List<HongguoRendition> ladder) {
    final now = DateTime.now();
    _aheadLadders.removeWhere((_, entry) => now.difference(entry.$2) > _aheadTtl);
    _aheadLadders[vid] = (ladder, now);
    while (_aheadLadders.length > _aheadLimit) {
      _aheadLadders.remove(_aheadLadders.keys.first);
    }
  }

  List<HongguoRendition>? _takeAhead(String vid) {
    final entry = _aheadLadders.remove(vid);
    if (entry == null) return null;
    if (DateTime.now().difference(entry.$2) > _aheadTtl) return null;
    return entry.$1;
  }

  /// The model's own `video_list`, decrypted; empty when it carries none.
  static List<HongguoRendition> _inlineRenditions(Map<String, Object?> model) {
    final inline = <HongguoRendition>[];
    final videoList = model['video_list'];
    if (videoList is List<Object?>) {
      for (final row in videoList) {
        if (row is! Map<String, Object?>) continue;
        final meta = row['video_meta'];
        final encryption = row['encrypt_info'];
        if (meta is! Map<String, Object?> || encryption is! Map<String, Object?>) continue;
        final codec = _str(meta, 'codec_type').toLowerCase();
        final url = _cleanUrl(_str(row, 'main_url'));
        if (codec.isEmpty || codec == 'bytevc2' || codec == 'bvc2' || !url.startsWith('http')) continue;
        final width = _intOf(meta['vwidth']) ?? _intOf(meta['width']);
        final height = _intOf(meta['vheight']) ?? _intOf(meta['height']);
        final spade = _str(encryption, 'spade_a');
        Uint8List? key;
        if (spade.isNotEmpty) {
          try {
            key = HongguoMediaCrypto.deriveKey(spade);
          } on Object {
            continue;
          }
        }
        final encrypted = encryption['encrypt'];
        if (key == null && encrypted != false && encrypted != 0 && encrypted != '0' && encrypted != 'false') {
          continue;
        }
        inline.add(
          HongguoRendition(
            quality: _qualityNumber(_str(meta, 'definition')),
            codec: codec,
            width: width == null || width <= 0 ? null : width,
            height: height == null || height <= 0 ? null : height,
            url: url,
            key: key,
          ),
        );
      }
    }
    return inline..sort((a, b) => a.quality.compareTo(b.quality));
  }

  /// The legacy fallback: an envelope URL decrypted with the key seed.
  Future<List<HongguoRendition>> _fallbackLadder(Map<String, Object?> model) async {
    final rawFallback = model['fallback_api'];
    final fallback = rawFallback is Map<String, Object?>
        ? _str(rawFallback, 'fallback_api')
        : rawFallback is List<Object?> && rawFallback.isNotEmpty && rawFallback[0] is String
        ? rawFallback[0]! as String
        : rawFallback is String
        ? rawFallback
        : '';
    if (!fallback.startsWith('https://')) {
      throw HongguoOfficialFailure(t.hongguo.playUrlMalformed);
    }
    final infoRaw = await _text(Uri.parse(fallback));
    final infoJson = _jsonBody(infoRaw, emptyMessage: t.hongguo.playNoResource);
    final info = infoJson['video_info'] is Map<String, Object?>
        ? (infoJson['video_info']! as Map<String, Object?>)['data']
        : null;
    if (info is! Map<String, Object?>) {
      throw HongguoOfficialFailure(t.hongguo.playNoResource);
    }
    final videoMap = info['video_list'];
    if (videoMap is! Map<String, Object?>) {
      throw HongguoOfficialFailure(t.hongguo.playNoQuality);
    }
    final seedRaw = _str(info, 'key_seed');
    final renditions = <HongguoRendition>[];
    for (final entry in videoMap.entries) {
      final row = entry.value;
      if (row is! Map<String, Object?>) continue;
      final codec = _str(row, 'codec_type').toLowerCase();
      if (codec == 'bytevc2' || codec == 'bvc2') continue;
      var url = _cleanUrl(_str(row, 'main_url'));
      try {
        if (seedRaw.isNotEmpty) {
          url = HongguoMediaCrypto.decryptUrl(url, HongguoVendor.decode64(seedRaw));
        }
      } on Object {
        continue;
      }
      if (!url.startsWith('http')) continue;
      final qualityText = _str(row, 'quality_desc').isNotEmpty
          ? _str(row, 'quality_desc')
          : _str(row, 'height').isNotEmpty
          ? _str(row, 'height')
          : entry.key;
      final spade = _str(row, 'spade_a');
      Uint8List? key;
      if (spade.isNotEmpty) {
        try {
          key = HongguoMediaCrypto.deriveKey(spade);
        } on Object {
          // _inlineRenditions guards this the same way: a malformed spade_a
          // costs the key alone, not the whole fallback ladder.
          key = null;
        }
      }
      renditions.add(
        HongguoRendition(
          quality: _qualityNumber(qualityText),
          codec: codec,
          width: _intOf(row['vwidth']),
          height: _intOf(row['vheight']),
          url: url,
          key: key,
        ),
      );
    }
    if (renditions.isEmpty) {
      throw HongguoOfficialFailure(t.hongguo.playNoPlayableQuality);
    }
    return renditions..sort((a, b) => a.quality.compareTo(b.quality));
  }
}

/// The official client's failure, safe to show as sent.
final class HongguoOfficialFailure implements Exception {
  /// Creates the failure.
  const HongguoOfficialFailure(this.message);

  /// One line on what went wrong.
  final String message;

  @override
  String toString() => message;
}

// ---- small parsing helpers ---------------------------------------------

String _str(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return '';
  if (value is String) return value.trim();
  if (value is num) return value.toInt() == value ? value.toInt().toString() : value.toString();
  return value.toString();
}

/// One count as the service sends it: a number, or a string of digits.
int? _intOf(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

/// The published score, which the service sends as a number or a string.
double? _doubleOf(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

String _cleanUrl(String value) => value
    .replaceAll(r'\/', '/')
    .replaceAll(r'\u002F', '/')
    .replaceAll(r'\u002f', '/')
    .replaceAll(r'\u0026', '&')
    .replaceAll('&amp;', '&');

String _stripTags(String value) => value.replaceAll(RegExp('<[^>]+>'), '');

List<String> _tagNames(Map<String, Object?> json) {
  final tags = json['tags'] ?? json['category_list'];
  if (tags is! List<Object?>) return const [];
  return [
    for (final tag in tags.take(5))
      if (tag is Map<String, Object?>) _str(tag, 'name') else if (tag is String && tag.trim().isNotEmpty) tag.trim(),
  ];
}

String _schemaTags(Object? schema) {
  if (schema is! String || schema.isEmpty) return '';
  try {
    final decoded = jsonDecode(schema);
    if (decoded is! List<Object?>) return '';
    final names = [
      for (final entry in decoded.take(8))
        if (entry is Map<String, Object?>) _str(entry, 'name'),
    ].where((name) => name.isNotEmpty).toList();
    return names.join(' / ');
  } on Object {
    return '';
  }
}

HongguoSeries? _seriesFromCard(Map<String, Object?> item) {
  final o = item['video_data'] is Map<String, Object?> ? item['video_data']! as Map<String, Object?> : item;
  final id = _str(o, 'series_id');
  var title = _str(o, 'series_name');
  if (title.isEmpty) title = _str(o, 'series_title');
  if (title.isEmpty) title = _str(item, 'name');
  if (!RegExp(r'^[0-9]{1,30}$').hasMatch(id) || title.isEmpty) return null;
  // The website's cells put the heat in its own block, while
  // `episode_right_text` is only the "全N集" line the episode count already
  // carries — reading that as heat duplicates the count and loses the figure.
  final heat = o['hot_score_data'];
  final hot = heat is Map<String, Object?> ? _str(heat, 'text') : _str(o, 'hot');
  return HongguoSeries(
    seriesId: id,
    title: title,
    episodeCount: _intOf(o['episode_cnt']) ?? 0,
    cover: _cleanUrl(_str(o, 'series_cover')),
    intro: _str(o, 'series_intro'),
    hot: hot,
    category: _tagNames(o).join(' / '),
  );
}

HongguoSeries? _seriesFromRank(Map<String, Object?> row) {
  final id = _str(row, 'seriesId').isNotEmpty ? _str(row, 'seriesId') : _str(row, 'id');
  final title = _str(row, 'title');
  if (!RegExp(r'^[0-9]{1,30}$').hasMatch(id) || title.isEmpty) return null;
  final episodeVids = row['episodeVids'];
  final count = _intOf(row['episodeCount']) ?? (episodeVids is List<Object?> ? episodeVids.length : 0);
  final tags = row['tags'];
  // The board stamps its own tags (新剧 / 爆剧) beside each row's score, the
  // same corner marks a listing's cover carries.
  final statusTags = row['statusTags'];
  return HongguoSeries(
    seriesId: id,
    title: title,
    episodeCount: count,
    cover: _cleanUrl(_str(row, 'cover')),
    intro: _str(row, 'description'),
    hot: _str(row, 'heatText'),
    favoriteText: _str(row, 'favoriteText'),
    likeText: _str(row, 'likeText'),
    score: _str(row, 'scoreText'),
    rank: _intOf(row['rank']),
    category: tags is List<Object?> ? [for (final tag in tags.take(5)) tag.toString()].join(' / ') : '',
    coverTags: statusTags is List<Object?>
        ? [
            for (final tag in statusTags.take(2))
              if (tag is String && tag.trim().isNotEmpty) tag.trim(),
          ]
        : const [],
  );
}

int _qualityNumber(String value) {
  final match = RegExp('2160|1440|1080|720|576|540|480|360').firstMatch(value);
  if (match != null) return int.parse(match.group(0)!);
  return const {'1920': 1080, '1280': 720, '1024': 576, '854': 480, '640': 360}[value] ?? int.tryParse(value) ?? 0;
}

/// Reads an RFC-1123 HTTP-date (the `Expires` attribute's only legal
/// shape, e.g. `Wed, 21 Oct 2026 07:28:00 GMT`). `DateTime.tryParse` reads
/// ISO-8601 only, so it never accepted one of these — every dated cookie
/// sat in the jar forever, and the stale-cookie sweep never swept it.
int? _httpDateMs(String value) {
  final match = RegExp(r'^[A-Za-z]{3}, (\d{2}) ([A-Za-z]{3}) (\d{2,4}) (\d{2}):(\d{2}):(\d{2}) GMT$')
      .firstMatch(value.trim());
  if (match == null) return null;
  const months = {
    'Jan': 1,
    'Feb': 2,
    'Mar': 3,
    'Apr': 4,
    'May': 5,
    'Jun': 6,
    'Jul': 7,
    'Aug': 8,
    'Sep': 9,
    'Oct': 10,
    'Nov': 11,
    'Dec': 12,
  };
  final month = months[match.group(2)];
  if (month == null) return null;
  var year = int.parse(match.group(3)!);
  if (year < 100) year += year < 70 ? 2000 : 1900;
  return DateTime.utc(
    year,
    month,
    int.parse(match.group(1)!),
    int.parse(match.group(4)!),
    int.parse(match.group(5)!),
    int.parse(match.group(6)!),
  ).millisecondsSinceEpoch;
}
