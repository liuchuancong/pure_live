import 'dart:async' show unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:io' show Directory, FileSystemEntity, FileSystemEntityType;
import 'dart:isolate' show Isolate;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:path/path.dart' as p;

import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/modules/vod/downloads/vod_downloads.dart'
    show VodDownloadItem, VodDownloadPhase, vodDownloadsProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'vod_local.g.dart';

/// The preference the local-video folders are kept under.
const String kVodLocalRootsKey = 'vod.local.roots';

/// The file extensions a scan reads as video. A generous but honest set:
/// what the player engines behind media_core open, spelled every way a
/// camera, a recorder or a downloader writes it.
const List<String> kVodLocalExtensions = [
  '.mp4',
  '.m4v',
  '.mkv',
  '.avi',
  '.mov',
  '.webm',
  '.flv',
  '.ts',
  '.m2ts',
  '.mts',
  '.wmv',
  '.mpg',
  '.mpeg',
  '.3gp',
  '.ogv',
  '.vob',
  '.rm',
  '.rmvb',
];

/// One local video the scan found: where it lives and the facts its file
/// carries. The name is the file's own, without the extension — a video
/// file's stem is the title its maker gave it. The folder is the directory
/// holding it, so the page can say where a hit came from without re-splitting.
final class VodLocalVideo {
  const VodLocalVideo({
    required this.path,
    required this.name,
    required this.extension,
    required this.folder,
    required this.sizeBytes,
    required this.modified,
  });

  /// The file's absolute path — the playback and file verbs' whole contract.
  final String path;

  /// The file name without its extension.
  final String name;

  /// The extension, upper-case, dotless (`MP4`, `MKV`) — the badge a card
  /// wears for the container a player will meet.
  final String extension;

  /// The directory holding the file.
  final String folder;

  /// The file's size in bytes.
  final int sizeBytes;

  /// The file's last modification, the closest thing a bare file has to a
  /// date.
  final DateTime modified;
}

/// What the local view holds: the folder the app downloads into, the folders
/// the viewer added, the files they yielded, whether a scan is running and
/// the last failure.
typedef VodLocalState = ({
  String downloadRoot,
  List<String> roots,
  List<VodLocalVideo> videos,
  bool loading,
  String? error,
});

List<String> _readRoots() {
  try {
    final raw = StoragePrefs.getString(kVodLocalRootsKey);
    if (raw == null || raw.isEmpty) return const [];
    final json = jsonDecode(raw);
    if (json is! List) return const [];
    return [
      for (final entry in json)
        if (entry is String && entry.trim().isNotEmpty) entry,
    ];
  } on Object {
    return const [];
  }
}

Future<void> _writeRoots(List<String> roots) async {
  try {
    await StoragePrefs.setString(kVodLocalRootsKey, jsonEncode(roots));
  } on Object {
    // A preference; a closed store loses it.
  }
}

/// Whether [path] names a file the scan reads as video.
bool _isVideoPath(String path) => kVodLocalExtensions.any(path.toLowerCase().endsWith);

/// Walks [folders] for video files. Top-level in this file so the closure
/// `Isolate.run` sends carries only the folder list — never a notifier's
/// `this` or a state record.
List<VodLocalVideo> scanVodLocalFolders(List<String> folders) {
  final videos = <VodLocalVideo>[];
  final seen = <String>{};
  final pending = [for (final folder in folders) p.canonicalize(folder)];
  while (pending.isNotEmpty) {
    final current = pending.removeLast();
    if (!seen.add(current)) continue;
    final directory = Directory(current);
    List<FileSystemEntity> entries;
    try {
      entries = directory.listSync(followLinks: false);
    } on Object {
      // A folder that has gone, or a drive that is not mounted: the rest of
      // the scan goes on — one dead root must not read as an empty library.
      continue;
    }
    for (final entry in entries) {
      final path = entry.path;
      if (p.basename(path).startsWith('.')) continue;
      // `typeSync(followLinks: false)` answers without following links: a
      // link is skipped as itself, never walked — a recursive link would
      // loop the walk.
      switch (FileSystemEntity.typeSync(path, followLinks: false)) {
        case FileSystemEntityType.directory:
          pending.add(p.canonicalize(path));
        case FileSystemEntityType.file:
          final stat = entry.statSync();
          if (!_isVideoPath(path) || stat.size <= 0) continue;
          videos.add(
            VodLocalVideo(
              path: path,
              name: p.basenameWithoutExtension(path),
              extension: p.extension(path).toUpperCase().replaceFirst('.', ''),
              folder: p.dirname(path),
              sizeBytes: stat.size,
              modified: stat.modified,
            ),
          );
        case FileSystemEntityType.link:
        case FileSystemEntityType.notFound:
        case FileSystemEntityType.pipe:
        case FileSystemEntityType.unixDomainSock:
          // Links, sockets, pipes: nothing the library shows, and a link is
          // never walked — a recursive link would loop the walk.
          break;
      }
    }
  }
  return videos;
}

/// The device's own videos: the folder the app downloads into, the folders
/// the viewer added, and the files they hold.
///
/// The scan reads the file tree directly — a bare directory walk, no engine
/// probe — because a file's facts (name, container, size, modified) are what
/// a library row can show without opening it, and playback hands the path to
/// the media preview page whole. The download folder is a root whether or not
/// anyone added it: a video the viewer downloaded is a file on their device,
/// and until now it sat outside the library until they pointed at the same
/// folder by hand. It is not a choice, so it is not stored in
/// [kVodLocalRootsKey] and offers no way to be dropped — and moving the
/// download folder in settings moves the root with it, because this reads it
/// from the storage layout rather than remembering a path.
///
/// The download queue is watched the music library's way: the settled set of
/// finished downloads decides whether a rescan has anything new to read, so
/// progress ticks never rescan a dozen times a minute.
@Riverpod(keepAlive: true, name: 'vodLocalProvider')
final class VodLocalController extends _$VodLocalController {
  int _generation = 0;

  @override
  VodLocalState build() {
    final downloadRoot = ref.watch(appPathsProvider).videos.path;
    final roots = _readRoots();
    ref.listen(vodDownloadsProvider, (previous, next) {
      if (_settledPaths(previous ?? const []) == _settledPaths(next)) return;
      // The current state, not the roots captured here: a folder added after
      // this build belongs to the next scan.
      unawaited(_scan(state.downloadRoot, state.roots));
    });
    final folders = _folders(downloadRoot, roots);
    // Deferred: the scan writes state, and build has not returned yet.
    if (folders.isNotEmpty) unawaited(Future<void>.microtask(() => _scan(downloadRoot, roots)));
    return (
      downloadRoot: downloadRoot,
      roots: roots,
      videos: const <VodLocalVideo>[],
      loading: folders.isNotEmpty,
      error: null,
    );
  }

  /// Adds a folder to the library and scans it.
  Future<void> addRoot(String path) async {
    final normalized = path.trim();
    if (normalized.isEmpty || state.roots.contains(normalized)) return;
    final roots = [...state.roots, normalized];
    state = (downloadRoot: state.downloadRoot, roots: roots, videos: state.videos, loading: true, error: null);
    await _writeRoots(roots);
    await _scan(state.downloadRoot, roots);
  }

  /// Drops a folder and rescans what is left. The files stay on disk: the
  /// folder only stops being read.
  Future<void> removeRoot(String path) async {
    final roots = [
      for (final root in state.roots)
        if (root != path) root,
    ];
    state = (downloadRoot: state.downloadRoot, roots: roots, videos: state.videos, loading: true, error: null);
    await _writeRoots(roots);
    await _scan(state.downloadRoot, roots);
  }

  /// Scans the current folders again.
  Future<void> rescan() => _scan(state.downloadRoot, state.roots);

  /// The folders a scan reads: the download folder first, then what the viewer
  /// added. One place named twice — the download folder added by hand, or a
  /// parent of it — is read once, because the same file arriving under two root
  /// paths is two rows for one video.
  static List<String> _folders(String downloadRoot, List<String> roots) {
    final out = <String, String>{};
    for (final path in [downloadRoot, ...roots]) {
      final trimmed = path.trim();
      if (trimmed.isEmpty) continue;
      out.putIfAbsent(p.canonicalize(trimmed), () => trimmed);
    }
    return out.values.toList();
  }

  /// The downloads the queue has settled, as one stable string — the music
  /// library's own answer to a queue that republishes on every tick.
  static String _settledPaths(List<VodDownloadItem> tasks) {
    final paths = [
      for (final task in tasks)
        if (task.phase == VodDownloadPhase.done) task.filePath,
    ]..sort();
    return paths.join('|');
  }

  Future<void> _scan(String downloadRoot, List<String> roots) async {
    final generation = ++_generation;
    final folders = _folders(downloadRoot, roots);
    if (folders.isEmpty) {
      if (!ref.mounted) return;
      state = (downloadRoot: downloadRoot, roots: roots, videos: const [], loading: false, error: null);
      return;
    }
    // The deferred first scan can land after an invalidate disposed this
    // instance; the empty-folder path above already guards, and this write
    // sits behind the same window.
    if (!ref.mounted) return;
    state = (downloadRoot: downloadRoot, roots: roots, videos: state.videos, loading: true, error: null);
    try {
      final found = await Isolate.run(() => scanVodLocalFolders(folders));
      if (!ref.mounted || generation != _generation) return;
      // One file, one row: a root nested inside another yields the same path
      // twice, and a list that counts a video twice tells the viewer nothing
      // new.
      final videos = <VodLocalVideo>[];
      final seen = <String>{};
      for (final video in found) {
        if (!seen.add(p.canonicalize(video.path))) continue;
        videos.add(video);
      }
      state = (downloadRoot: downloadRoot, roots: roots, videos: videos, loading: false, error: null);
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      state = (downloadRoot: downloadRoot, roots: roots, videos: state.videos, loading: false, error: '$failure');
    }
  }
}

/// A file size the page's meta lines read: bytes under a kilobyte, then the
/// largest unit that keeps the number whole.
String vodLocalSizeText(int sizeBytes) {
  if (sizeBytes < 1024) return '${sizeBytes}B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var value = sizeBytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(value >= 100 || value == value.roundToDouble() ? 0 : 1)}${units[unit]}';
}
