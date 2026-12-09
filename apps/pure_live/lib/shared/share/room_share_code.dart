/// A room share code: a MessagePack map `{m: pure_live, p, r, ti, n, l, c, a}`
/// in URL-safe Base64 without padding — the reference app's share command
/// (`ShareCommandCodec.encodeShort`). The two apps read each other's codes,
/// so a room shared from one opens in the other.
///
/// The codec is pure Dart on purpose: no Flutter, no models — callers hand
/// plain strings and read a [DecodedShareCode] back.
library;

import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

/// The room a decoded share code names, with the display text it carried.
typedef DecodedShareCode = ({
  String platform,
  String roomId,
  String title,
  String nick,
  String link,
  String cover,
  String avatar,
});

/// The marker every encoder writes under `m` and every decoder requires.
const String kShareCodeMarker = 'pure_live';

/// Encodes a room share code; empty when [platform] or [roomId] is blank
/// (the reference's `share_failed`).
String encodeRoomShareCode({
  required String platform,
  required String roomId,
  String title = '',
  String nick = '',
  String link = '',
  String cover = '',
  String avatar = '',
}) {
  if (platform.trim().isEmpty || roomId.trim().isEmpty) return '';
  final fields = <String, String>{
    'm': kShareCodeMarker,
    'p': platform,
    'r': roomId,
    'ti': title,
    'n': nick,
    'l': link,
    'c': cover,
    'a': avatar,
  };
  final bytes = BytesBuilder(copy: false)..addByte(0x80 | fields.length);
  void string(String text) {
    final utf8Bytes = utf8.encode(text);
    final length = utf8Bytes.length;
    if (length < 32) {
      bytes.addByte(0xa0 | length);
    } else if (length < 0x100) {
      bytes
        ..addByte(0xd9)
        ..addByte(length);
    } else if (length < 0x10000) {
      bytes
        ..addByte(0xda)
        ..add([length >> 8, length & 0xff]);
    } else {
      bytes
        ..addByte(0xdb)
        ..add([
          length >> 24 & 0xff,
          length >> 16 & 0xff,
          length >> 8 & 0xff,
          length & 0xff,
        ]);
    }
    bytes.add(utf8Bytes);
  }

  for (final MapEntry(:key, :value) in fields.entries) {
    string(key);
    string(value);
  }
  return base64Url.encode(bytes.takeBytes()).replaceAll('=', '');
}

/// Decodes the share code inside [text], or null when there is none.
///
/// Reads codes of the reference app and of this app (the same format; the
/// reference's decoder also takes the standard Base64 alphabet and padding).
/// Besides a text that is only the code, a code inside other words is found
/// too, so a chat message with a line of text around it still works. The
/// room needs a platform and a usable room id (`0`, `null`, `undefined`,
/// `nan` and `none` are not).
DecodedShareCode? decodeRoomShareCode(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty || trimmed.length > maxShareCodeText) return null;
  final whole = _decodeShareCode(trimmed);
  if (whole != null) return whole;
  for (final match in _shareCodeCandidates.allMatches(trimmed)) {
    final room = _decodeShareCode(match.group(0)!);
    if (room != null) return room;
  }
  return null;
}

/// How long a text may be for the code scan to bother: a share code is a
/// short token, and skipping huge pastes keeps the scan cheap.
const int maxShareCodeText = 8192;

final RegExp _shareCodeCandidates = RegExp('[A-Za-z0-9_+/-]{24,}={0,2}');

const Set<String> _unusableRoomIds = {'0', 'null', 'undefined', 'nan', 'none'};

DecodedShareCode? _decodeShareCode(String code) {
  try {
    final bytes = base64Url.decode(base64Url.normalize(code));
    final reader = _MessagePackReader(bytes);
    final map = reader.read();
    if (map is! Map<String, Object?> || !reader.done || map['m'] != kShareCodeMarker) return null;
    String field(String key) => '${map[key] ?? ''}'.trim();
    final platform = field('p');
    final roomId = field('r');
    if (platform.isEmpty || roomId.isEmpty || _unusableRoomIds.contains(roomId.toLowerCase())) return null;
    return (
      platform: platform,
      roomId: roomId,
      title: field('ti'),
      nick: field('n'),
      link: field('l'),
      cover: field('c'),
      avatar: field('a'),
    );
  } on FormatException {
    return null;
  }
}

/// The part of MessagePack a share code holds: maps, strings, and (for
/// codes written by other encoders) nil, booleans, integers and floats.
/// Anything else, a truncated value or maps nested deeper than [maxDepth]
/// throw [FormatException].
final class _MessagePackReader {
  _MessagePackReader(this._bytes);

  static const int maxDepth = 4;

  final Uint8List _bytes;
  late final ByteData _data = ByteData.sublistView(_bytes);
  int _offset = 0;

  bool get done => _offset == _bytes.length;

  /// The offset of the next [length] bytes, which are then consumed.
  int _take(int length) {
    if (_offset + length > _bytes.length) throw const FormatException('Truncated MessagePack value');
    final start = _offset;
    _offset += length;
    return start;
  }

  int _uint(int length) {
    final start = _take(length);
    var value = 0;
    for (var i = start; i < start + length; i++) {
      value = value << 8 | _bytes[i];
    }
    return value;
  }

  String _string(int length) {
    final start = _take(length);
    return utf8.decode(Uint8List.sublistView(_bytes, start, start + length));
  }

  Map<String, Object?> _map(int length, int depth) {
    if (depth >= maxDepth) throw const FormatException('MessagePack nested too deep');
    return {for (var i = 0; i < length; i++) '${read(depth + 1)}': read(depth + 1)};
  }

  Object? read([int depth = 0]) {
    final type = _bytes[_take(1)];
    if (type <= 0x7f) return type;
    if (type >= 0xe0) return type - 0x100;
    if (type >= 0xa0 && type <= 0xbf) return _string(type & 0x1f);
    if (type >= 0x80 && type <= 0x8f) return _map(type & 0x0f, depth);
    return switch (type) {
      0xc0 => null,
      0xc2 => false,
      0xc3 => true,
      0xcc || 0xcd || 0xce || 0xcf => _uint(1 << (type - 0xcc)),
      0xd0 => _data.getInt8(_take(1)),
      0xd1 => _data.getInt16(_take(2)),
      0xd2 => _data.getInt32(_take(4)),
      0xd3 => _data.getInt64(_take(8)),
      0xca => _data.getFloat32(_take(4)),
      0xcb => _data.getFloat64(_take(8)),
      0xd9 || 0xda || 0xdb => _string(_uint(1 << (type - 0xd9))),
      0xde => _map(_uint(2), depth),
      0xdf => _map(_uint(4), depth),
      _ => throw FormatException('Unexpected MessagePack type $type'),
    };
  }
}

/// Texts the app itself put on the clipboard or into a share (room share
/// texts, copied links), so the clipboard check does not offer them back
/// (the reference's `OwnClipboardTexts`). Kept for this run, at most
/// [limit] texts.
abstract final class OwnClipboardTexts {
  /// How many texts are kept.
  static const int limit = 64;

  static final LinkedHashSet<String> _texts = LinkedHashSet();

  /// Remembers [text].
  static void remember(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _texts
      ..remove(trimmed)
      ..add(trimmed);
    while (_texts.length > limit) {
      _texts.remove(_texts.first);
    }
  }

  /// Whether the app wrote [text].
  static bool contains(String text) => _texts.contains(text.trim());

  /// Forgets everything (tests).
  static void clear() => _texts.clear();
}
