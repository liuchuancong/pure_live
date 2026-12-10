/// What a pasted text names by itself, before any resolver walk — the
/// local-first half of the link parser (the reference's `LinkParser` steps
/// one and two, cut to what this app opens): a share code names its room
/// outright, a platform's room page says its room id in the address, a
/// video page names the video, and the short-link hosts say nothing until
/// one redirect hop answers.
///
/// Everything else (douyu's alias links, a landing page that scrapes, the
/// platforms whose links only a resolver owns) stays the resolver walk's
/// job, in the link tool's controller.
library;

import 'dart:io' show HttpClient, HttpHeaders;

import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/features/settings/room/clipboard/clipboard_rooms.dart' show clipboardRoomOf;
import 'package:pure_live/modules/live/toolbox/link_text.dart' show LinkText;
import 'package:pure_live/shared/share/room_share_code.dart' show decodeRoomShareCode, maxShareCodeText;

/// A target a paste named locally.
sealed class ParseTarget {
  const ParseTarget();

  /// Classifies [text]: the share code in it, else the first link's own
  /// address. Null when the text names nothing the app opens — the gate the
  /// toolbox's clipboard offer runs on, so a stray copied string never
  /// looks like a paste the viewer made.
  static ParseTarget? classify(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || trimmed.length > maxShareCodeText) return null;
    // A share code wins: it reads offline and carries the room's own words.
    final code = decodeRoomShareCode(trimmed);
    if (code != null) {
      return RoomParseTarget(platform: code.platform, roomId: code.roomId, title: code.title, nick: code.nick);
    }
    final url = LinkText.firstHttpUrl(trimmed);
    if (url == null) return null;
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    return classifyUrl(uri);
  }

  /// Classifies [uri] by its address alone — no share-code scan, no text.
  static ParseTarget? classifyUrl(Uri uri) {
    // A video page on the same hosts answers before the room list: huya's
    // video path starts like a room whose id is the word `video`.
    final video = _videoOf(uri);
    if (video != null) return video;
    // The room list already carries the address-numbered platforms' rule:
    // a lettered segment there is an alias or a page, and names no room.
    final room = clipboardRoomOf('$uri');
    if (room != null) return RoomParseTarget(platform: room.platform, roomId: room.roomId);
    return _shortLinkOf(uri);
  }

  /// Follows a short link's redirects without reading pages (the
  /// reference's `ShortLinkSession`): one GET per hop, the body never
  /// drained for content, at most [_maxHops] hops, the answer where the
  /// chain lands. Null when the chain breaks, leaves http(s), or ends
  /// where no local rule names anything — the resolver walk's job then.
  static Future<ParseTarget?> resolveShortLink(Uri uri, {Duration hopTimeout = const Duration(seconds: 6)}) async {
    var current = uri;
    HttpClient? client;
    try {
      for (var hop = 0; hop < _maxHops; hop++) {
        final local = classifyUrl(current);
        final short = local is ShortLinkParseTarget;
        if (!short) return local;
        client ??= HttpClient()..connectionTimeout = hopTimeout;
        final request = await client.getUrl(current)
          ..followRedirects = false;
        final response = await request.close().timeout(hopTimeout);
        // The Location is the answer; the page itself is never wanted.
        await response.drain<void>().timeout(hopTimeout);
        final status = response.statusCode;
        final location = status >= 300 && status < 400 ? response.headers.value(HttpHeaders.locationHeader) : null;
        if (location == null) return null;
        final next = Uri.tryParse(location);
        if (next == null) return null;
        current = current.resolveUri(next);
        if (current.scheme != 'http' && current.scheme != 'https') return null;
      }
      return null;
    } on Object {
      return null;
    } finally {
      client?.close(force: true);
    }
  }

  /// How many redirects a short link may spend.
  static const int _maxHops = 3;

  /// The video page [uri] names, or null: bilibili's video and season
  /// pages, hongguo's series page, huya's video page. A bangumi episode
  /// link (`ep…`) names no page this app routes locally, so it stays null.
  static ParseTarget? _videoOf(Uri uri) {
    final host = uri.host.toLowerCase();
    final segments = uri.pathSegments.where((segment) => segment.isNotEmpty).toList();
    final bilibili = host == 'bilibili.com' || host == 'www.bilibili.com' || host == 'm.bilibili.com';
    if (bilibili) {
      if (segments.length >= 2 && segments.first == 'video') {
        final id = segments[1];
        // A bvid (`BV…`), the old `av…` spelling, or a bare number.
        if (RegExp(r'^(BV[0-9A-Za-z]{8,12}|av[0-9]{1,18}|[0-9]{1,18})$', caseSensitive: false).hasMatch(id)) {
          return VideoParseTarget(kind: VideoParseKind.bilibiliVideo, id: id);
        }
        return null;
      }
      if (segments.length >= 3 && segments.first == 'bangumi' && segments[1] == 'play') {
        final id = segments[2].toLowerCase();
        final season = RegExp(r'^ss[0-9]{1,12}$').firstMatch(id);
        if (season != null) {
          return VideoParseTarget(kind: VideoParseKind.bilibiliSeason, id: id.substring(2));
        }
        return null;
      }
      return null;
    }
    if (host == 'hongguoduanju.com' || host.endsWith('.hongguoduanju.com')) {
      final id = uri.queryParameters['series_id']?.trim() ?? '';
      if (segments.firstOrNull == 'detail' && id.isNotEmpty) {
        return VideoParseTarget(kind: VideoParseKind.hongguoSeries, id: id);
      }
      return null;
    }
    if (host == 'huya.com' || host.endsWith('.huya.com')) {
      // The station's own video page: /video/play/{id}.html, its `.html`
      // tail part of the address, not of the id.
      if (segments.length >= 3 && segments[0] == 'video' && segments[1] == 'play') {
        final id = segments[2].replaceFirst(RegExp(r'\.html$'), '');
        if (RegExp(r'^[1-9][0-9]{0,18}$').hasMatch(id)) {
          return VideoParseTarget(kind: VideoParseKind.huyaVideo, id: id);
        }
      }
      return null;
    }
    return null;
  }

  /// The short-link hosts that say nothing locally: where they land decides
  /// room or video, after a hop.
  static ParseTarget? _shortLinkOf(Uri uri) {
    final host = uri.host.toLowerCase();
    if (host == 'b23.tv' || host.endsWith('.b23.tv')) return ShortLinkParseTarget(uri: uri);
    if (host == 'v.douyin.com' || host.endsWith('.v.douyin.com')) return ShortLinkParseTarget(uri: uri);
    return null;
  }
}

/// A live room: from a share code (which carries the room's own words) or
/// a platform's room page.
final class RoomParseTarget extends ParseTarget {
  const RoomParseTarget({required this.platform, required this.roomId, this.title = '', this.nick = ''});

  /// The platform id, lower-cased the way the storage keys are.
  final String platform;

  /// The room's id on its platform.
  final String roomId;

  /// The room's title, from a share code; empty when the text did not say.
  final String title;

  /// The streamer's name, from a share code; empty when the text did not
  /// say.
  final String nick;

  /// The router location for the room.
  String get location => RouteNames.room
      .replaceFirst(':platform', Uri.encodeComponent(platform))
      .replaceFirst(':roomId', Uri.encodeComponent(roomId));
}

/// The video pages the app routes locally.
enum VideoParseKind { bilibiliVideo, bilibiliSeason, hongguoSeries, huyaVideo }

/// A video page: bilibili's video or season, a hongguo series, a huya
/// video — the id the route wants and the location to open.
final class VideoParseTarget extends ParseTarget {
  const VideoParseTarget({required this.kind, required this.id});

  /// Which site's video this is.
  final VideoParseKind kind;

  /// The page's id: a bvid, a season number, a series id, a huya vid.
  final String id;

  /// The router location for the video.
  String get location => switch (kind) {
    VideoParseKind.bilibiliVideo => RouteNames.vodVideo.replaceFirst(':bvid', Uri.encodeComponent(id)),
    VideoParseKind.bilibiliSeason => RouteNames.vodSeason.replaceFirst(':seasonId', Uri.encodeComponent(id)),
    VideoParseKind.hongguoSeries => RouteNames.hongguoSeries.replaceFirst(':seriesId', Uri.encodeComponent(id)),
    VideoParseKind.huyaVideo => RouteNames.huyaVideo.replaceFirst(':vid', Uri.encodeComponent(id)),
  };
}

/// A known short link: `b23.tv` and `v.douyin.com`, whose landing page
/// decides room or video after a redirect hop.
final class ShortLinkParseTarget extends ParseTarget {
  const ShortLinkParseTarget({required this.uri});

  /// The short link as the text spelled it.
  final Uri uri;
}
