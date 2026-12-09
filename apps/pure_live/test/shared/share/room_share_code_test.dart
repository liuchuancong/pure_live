import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/shared/share/room_share_code.dart';

/// The share code codec: a round trip keeps the room's words, a code inside
/// other words is still found, the reference app's spelling (standard
/// Base64, padding, its own alphabet) decodes, and unusable rooms refuse.
void main() {
  test('encode then decode keeps every field', () {
    final code = encodeRoomShareCode(
      platform: 'bilibili',
      roomId: '23058',
      title: '测试直播间',
      nick: '主播',
      link: 'https://live.bilibili.com/23058',
      cover: 'https://example.com/cover.jpg',
      avatar: 'https://example.com/avatar.jpg',
    );
    expect(code, isNotEmpty);
    expect(code.contains('='), isFalse, reason: 'the padding is stripped');
    final decoded = decodeRoomShareCode(code);
    expect(decoded, isNotNull);
    expect(decoded!.platform, 'bilibili');
    expect(decoded.roomId, '23058');
    expect(decoded.title, '测试直播间');
    expect(decoded.nick, '主播');
    expect(decoded.link, 'https://live.bilibili.com/23058');
    expect(decoded.cover, 'https://example.com/cover.jpg');
    expect(decoded.avatar, 'https://example.com/avatar.jpg');
  });

  test('a title longer than one MessagePack fixstr segment still round trips', () {
    final title = '一个超过三十二个字节的标题' * 3;
    final code = encodeRoomShareCode(platform: 'douyu', roomId: '9999', title: title);
    final decoded = decodeRoomShareCode(code);
    expect(decoded?.title, title);
  });

  test('encode refuses a room with no platform or no id', () {
    expect(encodeRoomShareCode(platform: '', roomId: '123'), isEmpty);
    expect(encodeRoomShareCode(platform: 'bilibili', roomId: '  '), isEmpty);
  });

  test('a code inside other words is found', () {
    final code = encodeRoomShareCode(platform: 'huya', roomId: '660001', title: '开黑', nick: '老王');
    final decoded = decodeRoomShareCode('你看这个：$code 一起来看！');
    expect(decoded, isNotNull);
    expect(decoded!.platform, 'huya');
    expect(decoded.roomId, '660001');
    expect(decoded.title, '开黑');
    expect(decoded.nick, '老王');
  });

  test('the reference app\u2019s spelling — standard alphabet, padding — decodes', () {
    final code = encodeRoomShareCode(platform: 'bilibili', roomId: '23058', title: '旧版口令');
    final urlSafe = code.replaceAll('_', '/').replaceAll('-', '+');
    final padded = '$urlSafe${'=' * ((4 - urlSafe.length % 4) % 4)}';
    final decoded = decodeRoomShareCode(padded);
    expect(decoded, isNotNull);
    expect(decoded!.platform, 'bilibili');
    expect(decoded.roomId, '23058');
    expect(decoded.title, '旧版口令');
  });

  test('an unusable room id refuses', () {
    final code = encodeRoomShareCode(platform: 'bilibili', roomId: '0', title: '占位');
    expect(decodeRoomShareCode(code), isNull);
  });

  test('a text without a code answers null', () {
    expect(decodeRoomShareCode('随便一句话'), isNull);
    expect(decodeRoomShareCode('https://live.bilibili.com/23058'), isNull);
    expect(decodeRoomShareCode(''), isNull);
    expect(decodeRoomShareCode('A' * 9000), isNull, reason: 'over the scan bound');
  });

  test('a truncated code answers null, never throws', () {
    final code = encodeRoomShareCode(platform: 'bilibili', roomId: '23058');
    expect(decodeRoomShareCode(code.substring(0, code.length - 4)), isNull);
    expect(decodeRoomShareCode('%%%%'), isNull);
  });

  group('OwnClipboardTexts', () {
    setUp(OwnClipboardTexts.clear);

    test('remembers what the app wrote and answers it back', () {
      const text = '标题\nhttps://live.bilibili.com/23058';
      expect(OwnClipboardTexts.contains(text), isFalse);
      OwnClipboardTexts.remember(text);
      expect(OwnClipboardTexts.contains(text), isTrue);
      expect(OwnClipboardTexts.contains(' $text '), isTrue, reason: 'the match trims');
      OwnClipboardTexts.clear();
      expect(OwnClipboardTexts.contains(text), isFalse);
    });

    test('evicts the oldest past the limit', () {
      for (var i = 0; i < OwnClipboardTexts.limit + 1; i++) {
        OwnClipboardTexts.remember('text-$i');
      }
      expect(OwnClipboardTexts.contains('text-0'), isFalse, reason: 'the oldest is forgotten');
      expect(OwnClipboardTexts.contains('text-${OwnClipboardTexts.limit}'), isTrue);
    });

    test('a repeated remember keeps its recency', () {
      for (var i = 0; i < OwnClipboardTexts.limit; i++) {
        OwnClipboardTexts.remember('text-$i');
      }
      OwnClipboardTexts.remember('text-0');
      for (var i = 1; i < OwnClipboardTexts.limit; i++) {
        OwnClipboardTexts.remember('later-$i');
      }
      expect(OwnClipboardTexts.contains('text-0'), isTrue, reason: 'the re-remember made it the newest');
      expect(OwnClipboardTexts.contains('text-1'), isFalse, reason: 'the oldest before it fell off');
    });
  });
}
