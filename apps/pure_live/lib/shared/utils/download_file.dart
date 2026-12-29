import 'dart:io' show Directory, File;

import 'package:path/path.dart' as p;

/// The file a download writes: the video's name, the part's name when it
/// has more than one, and the container the source served. [fallback] is
/// the word an empty name falls back to — the station's own, so two
/// stations' nameless parts never share a file.
String downloadFileName({
  required String title,
  required String part,
  int index = 1,
  int parts = 1,
  String extension = 'mp4',
  String fallback = 'video',
}) {
  // Trim the pieces, never the line: cutting the whole name at some limit
  // would drop the `P<index>` marker at its tail and let two parts of one
  // archive collide under the same dodged `_2` name. The ceiling matches the
  // music downloader's own 120-character trim (`sanitizeFileName`), because a
  // name is one component of a path the viewer may have parked under a deep
  // custom folder — Windows stops a whole path near 260 characters.
  // A surrogate pair cut in half leaves a lone surrogate, which Windows
  // reads as an illegal path character (errno 123) — the cut walks code
  // points, not UTF-16 code units.
  String clip(String value, int max) =>
      value.length <= max ? value : String.fromCharCodes(value.runes.take(max)).trim();
  final raw = parts > 1 ? '${clip(title, 80)} - P$index ${clip(part, 30)}' : clip(title, 120);
  // The whole C0 control range, not just the line breaks: Windows rejects
  // every one of them in a path (errno 123).
  final clean = raw.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  final name = clean.isEmpty ? '${fallback}_$index' : clean;
  // The container is name material too: keep its letters and digits alone,
  // so a URL's query string that leaked into an extension can never ride
  // along into a Windows-illegal file name (errno 123 on the `.part`).
  final suffix = extension.replaceAll(RegExp('[^A-Za-z0-9]'), '').toLowerCase();
  return '$name.${suffix.isEmpty ? 'mp4' : suffix}';
}

/// A file named [name] in [folder] that does not exist yet, adding `_2`,
/// `_3` … when the name is taken or already reserved by a queued task.
File freeDownloadFile(Directory folder, String name, {Set<String> reservedPaths = const {}}) {
  final base = p.basenameWithoutExtension(name);
  final extension = p.extension(name);
  var file = File(p.join(folder.path, name));
  for (
    var index = 2;
    file.existsSync() ||
        File('${file.path}.part').existsSync() ||
        reservedPaths.any((path) => p.equals(p.normalize(path), file.path));
    index++
  ) {
    file = File(p.join(folder.path, '${base}_$index$extension'));
  }
  return file;
}
