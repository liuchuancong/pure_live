import 'package:pure_live/shared/danmaku/danmaku_entry.dart';

/// The SRT subtitles a video player or an editor can open: one cue per
/// danmaku line, four seconds long, in timeline order.
///
/// SRT has no color, size or placement, so those are dropped rather than
/// approximated — a file that renders everywhere is worth more than one that
/// only one player understands.
abstract final class SrtDanmaku {
  /// Reads an SRT subtitle file back into scrolling timeline entries.
  static List<DanmakuEntry> decode(String source) {
    final entries = <DanmakuEntry>[];
    final timePattern = RegExp(r'(\d{1,2}):(\d{2}):(\d{2})[,.](\d{1,3})\s*-->');
    final blocks = source.replaceAll('\r\n', '\n').split(RegExp(r'\n{2,}'));
    for (final block in blocks) {
      final lines = block.trim().split('\n');
      if (lines.length < 2) continue;
      var timeIndex = -1;
      RegExpMatch? match;
      for (var i = 0; i < lines.length; i++) {
        match = timePattern.firstMatch(lines[i]);
        if (match != null) {
          timeIndex = i;
          break;
        }
      }
      if (match == null || timeIndex < 0 || timeIndex + 1 >= lines.length) continue;
      final hours = int.tryParse(match.group(1)!) ?? 0;
      final minutes = int.tryParse(match.group(2)!) ?? 0;
      final seconds = int.tryParse(match.group(3)!) ?? 0;
      final millis = int.tryParse(match.group(4)!.padRight(3, '0').substring(0, 3)) ?? 0;
      final text = lines.sublist(timeIndex + 1).map((line) => line.trim()).where((line) => line.isNotEmpty).join(' ');
      if (text.isEmpty) continue;
      entries.add(
        DanmakuEntry(
          time: Duration(hours: hours, minutes: minutes, seconds: seconds, milliseconds: millis),
          text: text,
        ),
      );
    }
    return entries;
  }

  /// Writes [entries] as an SRT file.
  static String encode(Iterable<DanmakuEntry> entries) {
    final rows = [...entries.where((entry) => !entry.isEmpty)]..sort((a, b) => a.time.compareTo(b.time));
    final buffer = StringBuffer();
    var index = 1;
    for (final entry in rows) {
      buffer.write(cue(entry, index++));
    }
    return buffer.toString();
  }

  /// One cue numbered [index], four seconds long; a recording appends these.
  static String cue(DanmakuEntry entry, int index) {
    final start = entry.time;
    final end = start + const Duration(seconds: 4);
    final text = entry.text.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
    return '$index\n${time(start)} --> ${time(end)}\n$text\n\n';
  }

  /// One SRT timestamp.
  static String time(Duration value) {
    final millis = value.inMilliseconds < 0 ? 0 : value.inMilliseconds;
    final hours = millis ~/ 3600000;
    final minutes = (millis ~/ 60000) % 60;
    final seconds = (millis ~/ 1000) % 60;
    final rest = millis % 1000;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')},${rest.toString().padLeft(3, '0')}';
  }
}
