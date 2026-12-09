import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/features/settings/room/clipboard_rooms.dart' show clipboardRoomOf;

/// The clipboard's local room check: the address-numbered platforms name
/// their room in the link (a number only — an alias or a video page names
/// nothing), the name-named platforms take their channel's own word, and
/// everything else is no room.
void main() {
  test('bilibili\u2019s room paths', () {
    expect(clipboardRoomOf('https://live.bilibili.com/23058'), (platform: 'bilibili', roomId: '23058'));
    expect(clipboardRoomOf('https://live.bilibili.com/h5/23058'), (platform: 'bilibili', roomId: '23058'));
    expect(clipboardRoomOf('https://live.bilibili.com/blanc/23058'), (platform: 'bilibili', roomId: '23058'));
    expect(clipboardRoomOf('https://live.bilibili.com/notaroom'), isNull);
  });

  test('douyin\u2019s live host takes a number only', () {
    expect(clipboardRoomOf('https://live.douyin.com/123456'), (platform: 'douyin', roomId: '123456'));
    expect(clipboardRoomOf('https://live.douyin.com/webcast'), isNull);
  });

  test('douyu\u2019s pages and aliases name no room here', () {
    expect(clipboardRoomOf('https://www.douyu.com/9999'), (platform: 'douyu', roomId: '9999'));
    expect(clipboardRoomOf('https://www.douyu.com/topic/9999'), isNull, reason: 'a campaign page');
    expect(clipboardRoomOf('https://www.douyu.com/lpl'), isNull, reason: 'an alias — the resolver\u2019s hop');
  });

  test('huya\u2019s video pages are not rooms', () {
    expect(clipboardRoomOf('https://www.huya.com/660001'), (platform: 'huya', roomId: '660001'));
    expect(clipboardRoomOf('https://www.huya.com/lpl'), isNull, reason: 'an alias');
    expect(clipboardRoomOf('https://www.huya.com/video/play/123.html'), isNull, reason: 'a video page');
  });

  test('kuaishou\u2019s /u/ path', () {
    expect(clipboardRoomOf('https://live.kuaishou.com/u/5888508'), (platform: 'kuaishou', roomId: '5888508'));
    expect(clipboardRoomOf('https://live.kuaishou.com/'), isNull);
  });

  test('twitch\u2019s channel word is the room, its other pages are not', () {
    expect(clipboardRoomOf('https://www.twitch.tv/somechannel'), (platform: 'twitch', roomId: 'somechannel'));
    expect(clipboardRoomOf('https://clips.twitch.tv/somechannel'), isNull, reason: 'a clip page');
    expect(clipboardRoomOf('https://www.twitch.tv/videos/123456'), isNull, reason: 'a VOD page');
    expect(clipboardRoomOf('https://www.twitch.tv/directory/gaming'), isNull, reason: 'a browse page');
  });

  test('youtube\u2019s long, live and short spellings', () {
    expect(clipboardRoomOf('https://www.youtube.com/watch?v=dQw4w9WgXcQ'), (platform: 'youtube', roomId: 'dQw4w9WgXcQ'));
    expect(clipboardRoomOf('https://www.youtube.com/live/dQw4w9WgXcQ'), (platform: 'youtube', roomId: 'dQw4w9WgXcQ'));
    expect(clipboardRoomOf('https://youtu.be/dQw4w9WgXcQ'), (platform: 'youtube', roomId: 'dQw4w9WgXcQ'));
  });

  test('prose around the link and sentence punctuation on it', () {
    expect(clipboardRoomOf('来看这个直播间 https://live.bilibili.com/23058。'), (platform: 'bilibili', roomId: '23058'));
    expect(clipboardRoomOf('look: https://www.twitch.tv/somechannel.'), (platform: 'twitch', roomId: 'somechannel'));
  });

  test('nothing room-like answers null', () {
    expect(clipboardRoomOf('随便一句话'), isNull);
    expect(clipboardRoomOf('https://github.com/pure-live/pure_live'), isNull);
    expect(clipboardRoomOf('https://www.bilibili.com/video/BV1xx411c7mD'), isNull, reason: 'a video page');
    expect(clipboardRoomOf(''), isNull);
  });
}
