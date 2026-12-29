import 'dart:convert';

import 'package:media_core_danmaku/media_core_danmaku.dart' show DanmakuColor, DanmakuPlacement;

import 'package:pure_live/shared/danmaku/danmaku_entry.dart';

/// The Bilibili danmaku protobuf — the `x/v2/dm/web/seg.so` wire every
/// archive's track is served from. One window is a `DmSegMobileReply`: a
/// repeated field 1 of `DanmakuElem`, whose members this reader needs are
/// `progress` (2, the millisecond inside the part), `mode` (3), `fontsize`
/// (4), `color` (5, an ARGB int) and `content` (7, the line's text). Every
/// other field walks past.
///
/// `mode` 4 pins to the bottom, 5 to the top, and everything else scrolls;
/// mode 8 (a scripted line) and empty text drop on read, the XML reader's
/// own rules. The windows arrive in order and a window's lines arrive in
/// post order, so the decoded list is sorted by the clock before it is
/// handed back.
abstract final class BilibiliDanmakuSeg {
  /// Reads the protobuf [bytes] into timeline entries, in clock order.
  static List<DanmakuEntry> decode(List<int> bytes) => decodeReply(bytes).entries;

  /// Reads the protobuf [bytes] into its timeline entries and its own
  /// emoticon table — the reply's field 20, the codes ("[黑洞]") the
  /// station's flying layer paints as pictures. In clock order, the way
  /// [decode] hands the lines alone.
  static ({List<DanmakuEntry> entries, List<BiliDanmakuEmoji> emoji}) decodeReply(List<int> bytes) {
    final entries = <DanmakuEntry>[];
    final emoji = <BiliDanmakuEmoji>[];
    final reader = _Reader(bytes);
    while (!reader.done) {
      final field = reader.field();
      if (field == null) break;
      if (field.number == 1 && field.wireType == 2) {
        final entry = _element(field.payload);
        if (entry != null) entries.add(entry);
      } else if (field.number == 20 && field.wireType == 2) {
        final emote = _emoji(field.payload);
        if (emote != null) emoji.add(emote);
      }
    }
    entries.sort((a, b) => a.time.compareTo(b.time));
    return (entries: entries, emoji: emoji);
  }

  /// One emoticon of the reply's table: its code, its picture and its box.
  /// A member without either words or picture is one the reader cannot
  /// draw, and one bad member must not drop the table.
  static BiliDanmakuEmoji? _emoji(List<int> bytes) {
    var text = '';
    var url = '';
    var width = 0;
    var height = 0;
    final reader = _Reader(bytes);
    while (!reader.done) {
      final field = reader.field();
      if (field == null) break;
      switch ((field.number, field.wireType)) {
        case (2, 2):
          text = utf8.decode(field.payload, allowMalformed: true);
        case (3, 2):
          url = utf8.decode(field.payload, allowMalformed: true);
        case (4, 0):
          width = field.varint;
        case (5, 0):
          height = field.varint;
      }
    }
    final code = text.trim();
    final picture = url.trim();
    if (code.isEmpty || picture.isEmpty) return null;
    return BiliDanmakuEmoji(text: code, url: picture, width: width, height: height);
  }

  static DanmakuEntry? _element(List<int> bytes) {
    var progressMs = 0;
    var mode = 1;
    var fontSize = 25;
    var color = 0xFFFFFF;
    var text = '';
    final reader = _Reader(bytes);
    while (!reader.done) {
      final field = reader.field();
      if (field == null) break;
      switch ((field.number, field.wireType)) {
        case (2, 0):
          progressMs = field.varint;
        case (3, 0):
          mode = field.varint;
        case (4, 0):
          fontSize = field.varint;
        case (5, 0):
          color = field.varint;
        case (7, 2):
          text = utf8.decode(field.payload, allowMalformed: true);
      }
    }
    if (mode == 8) return null;
    final trimmed = text.trim();
    if (trimmed.isEmpty || progressMs < 0) return null;
    return DanmakuEntry(
      time: Duration(milliseconds: progressMs),
      text: trimmed,
      color: DanmakuColor.fromInt(color),
      placement: switch (mode) {
        4 => DanmakuPlacement.bottom,
        5 => DanmakuPlacement.top,
        _ => DanmakuPlacement.scroll,
      },
      fontSize: fontSize <= 0 ? 25 : fontSize,
    );
  }
}

/// The protobuf wire's own arithmetic — tags, varints and length-delimited
/// payloads, enough of the format to walk two message shapes and let every
/// field the player never reads pass by.
final class _Reader {
  _Reader(this.bytes);

  final List<int> bytes;
  int _offset = 0;

  bool get done => _offset >= bytes.length;

  /// Reads one field head and its payload, or null when the bytes end
  /// mid-field.
  _Field? field() {
    final tag = _varint();
    if (tag == null) return null;
    final number = tag >> 3;
    switch (tag & 7) {
      case 0:
        final value = _varint();
        if (value == null) return null;
        return _Field(number, 0, varint: value);
      case 1:
        if (_offset + 8 > bytes.length) return null;
        final payload = bytes.sublist(_offset, _offset + 8);
        _offset += 8;
        return _Field(number, 1, payload: payload);
      case 2:
        final length = _varint();
        if (length == null || _offset + length > bytes.length) return null;
        final payload = bytes.sublist(_offset, _offset + length);
        _offset += length;
        return _Field(number, 2, payload: payload);
      case 5:
        if (_offset + 4 > bytes.length) return null;
        final payload = bytes.sublist(_offset, _offset + 4);
        _offset += 4;
        return _Field(number, 5, payload: payload);
      default:
        // Wire types 3/4 — the retired groups — end the walk rather than
        // guess where they closed.
        return null;
    }
  }

  int? _varint() {
    var value = 0;
    var shift = 0;
    while (true) {
      if (_offset >= bytes.length) return null;
      final byte = bytes[_offset++];
      value |= (byte & 0x7F) << shift;
      if (byte & 0x80 == 0) return value;
      shift += 7;
      if (shift > 63) return null;
    }
  }
}

final class _Field {
  _Field(this.number, this.wireType, {this.varint = 0, this.payload = const <int>[]});

  final int number;
  final int wireType;
  final int varint;
  final List<int> payload;
}
