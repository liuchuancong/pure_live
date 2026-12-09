import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/modules/live/toolbox/parse_target.dart';
import 'package:pure_live/shared/share/room_share_code.dart';

/// The local classification: a share code names its room outright, a room
/// page says its room id in the address, a video page names the video, a
/// short link waits for its hop, and everything else is no target.
void main() {
  group('share codes', () {
    test('a bare code names its room with its own words', () {
      final code = encodeRoomShareCode(platform: 'bilibili', roomId: '23058', title: '测试', nick: '主播');
      final target = ParseTarget.classify(code);
      expect(target, isA<RoomParseTarget>());
      final room = target! as RoomParseTarget;
      expect(room.platform, 'bilibili');
      expect(room.roomId, '23058');
      expect(room.title, '测试');
      expect(room.nick, '主播');
      expect(room.location, '/room/bilibili/23058');
    });

    test('a code inside prose still wins', () {
      final code = encodeRoomShareCode(platform: 'huya', roomId: '660001');
      final target = ParseTarget.classify('来看 $code 一起！');
      expect(target, isA<RoomParseTarget>());
      expect((target! as RoomParseTarget).roomId, '660001');
    });

    test('a code wins over a link riding in the same text', () {
      final code = encodeRoomShareCode(platform: 'douyu', roomId: '9999');
      final target = ParseTarget.classify('$code https://live.bilibili.com/23058');
      expect((target! as RoomParseTarget).platform, 'douyu');
    });
  });

  group('room pages', () {
    test('the address-numbered platforms classify', () {
      expect(ParseTarget.classify('https://live.bilibili.com/23058'), isA<RoomParseTarget>());
      expect(ParseTarget.classify('https://www.douyu.com/9999'), isA<RoomParseTarget>());
      expect(ParseTarget.classify('https://live.douyin.com/123456'), isA<RoomParseTarget>());
      expect(ParseTarget.classify('https://www.huya.com/660001'), isA<RoomParseTarget>());
    });

    test('an alias or a video page on those hosts names no room locally', () {
      // These fall to the resolver walk, which maps them over the network.
      expect(ParseTarget.classify('https://www.douyu.com/lpl'), isNull);
      expect(ParseTarget.classify('https://www.huya.com/lpl'), isNull);
      expect(ParseTarget.classify('https://www.huya.com/video/play/123.html'), isA<VideoParseTarget>());
    });

    test('a channel-named platform keeps its word as the id', () {
      final target = ParseTarget.classify('https://www.twitch.tv/somechannel');
      expect((target! as RoomParseTarget).roomId, 'somechannel');
    });
  });

  group('video pages', () {
    test('bilibili\u2019s video spellings', () {
      final bvid = ParseTarget.classify('https://www.bilibili.com/video/BV1xx411c7mD');
      expect(bvid, isA<VideoParseTarget>());
      expect((bvid! as VideoParseTarget).location, '/vod/BV1xx411c7mD');
      final av = ParseTarget.classify('https://www.bilibili.com/video/av170001');
      expect((av! as VideoParseTarget).kind, VideoParseKind.bilibiliVideo);
      final mobile = ParseTarget.classify('https://m.bilibili.com/video/BV1xx411c7mD?p=2');
      expect(mobile, isA<VideoParseTarget>(), reason: 'the ?p= page rides along, the id still routes');
    });

    test('a bilibili season routes to the season page; an episode does not', () {
      final season = ParseTarget.classify('https://www.bilibili.com/bangumi/play/ss32679');
      expect((season! as VideoParseTarget).location, '/vod/season/32679');
      expect(ParseTarget.classify('https://www.bilibili.com/bangumi/play/ep482043'), isNull);
    });

    test('a hongguo series page', () {
      final series = ParseTarget.classify('https://hongguoduanju.com/detail?series_id=abc123');
      expect(series, isA<VideoParseTarget>());
      expect((series! as VideoParseTarget).location, '/hongguo/series/abc123');
    });

    test('a huya video page', () {
      final video = ParseTarget.classify('https://www.huya.com/video/play/531845632.html');
      expect(video, isA<VideoParseTarget>());
      expect((video! as VideoParseTarget).location, '/huya/531845632');
    });

    test('a non-video bilibili address is nothing local', () {
      expect(ParseTarget.classify('https://www.bilibili.com/video/'), isNull);
      expect(ParseTarget.classify('https://www.bilibili.com/'), isNull);
    });
  });

  group('short links', () {
    test('the two known hosts wait for their hop', () {
      expect(ParseTarget.classify('https://b23.tv/abcd123'), isA<ShortLinkParseTarget>());
      expect(ParseTarget.classify('分享 https://v.douyin.com/xyz123/ 有点意思'), isA<ShortLinkParseTarget>());
    });

    test('another site\u2019s short host is nothing local', () {
      expect(ParseTarget.classify('https://xhslink.com/abcd123'), isNull);
    });
  });

  test('nothing openable answers null', () {
    expect(ParseTarget.classify('随便一句话'), isNull);
    expect(ParseTarget.classify('https://github.com/pure-live/pure_live'), isNull);
    expect(ParseTarget.classify(''), isNull);
    expect(ParseTarget.classify('  '), isNull);
  });

  test('prose around the link classifies the link, not the prose', () {
    final target = ParseTarget.classify('这个视频不错 https://www.bilibili.com/video/BV1xx411c7mD 快看！');
    expect((target! as VideoParseTarget).id, 'BV1xx411c7mD');
  });
}
