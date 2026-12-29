import 'dart:async' show Completer, Timer, scheduleMicrotask, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:io' show Directory, File, FileMode, FileSystemException, HttpClient, HttpException, RandomAccessFile;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:live_vod/live_vod.dart' show HuyaVideoApi, HuyaVideoDetail, HuyaVideoQuality, VodFailure;
import 'package:path/path.dart' as p;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/modules/huya/video/huya_video.dart' show huyaVideoApiProvider;
import 'package:pure_live/shared/utils/download_file.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'huya_downloads.g.dart';

/// The preference the download queue is kept under.
const String kHuyaDownloadsKey = 'huya.downloads';
const String kHuyaHlsDownloadUnsupported = 'HLS_DOWNLOAD_UNSUPPORTED';
const String kHuyaNoDownloadQuality = 'NO_DOWNLOAD_QUALITY';

bool _isHls(HuyaVideoQuality quality) {
  final path = Uri.tryParse(quality.url)?.path ?? quality.url;
  return quality.format.toLowerCase() == 'm3u8' || p.extension(path).toLowerCase() == '.m3u8';
}

typedef HuyaVideoDetailResolver = Future<HuyaVideoDetail> Function(String videoId);

@Riverpod(keepAlive: true)
HuyaVideoDetailResolver huyaVideoDetailResolver(Ref ref) {
  return ref.watch(huyaVideoApiProvider).detail;
}

/// What a task is doing.
enum HuyaDownloadPhase {
  /// Waiting for the lane.
  queued,

  /// Bytes are moving.
  running,

  /// Stopped with its `.part` kept, so a resume carries on from there.
  paused,

  /// The file is complete.
  done,

  /// The last attempt errored; the bytes it wrote stay for a retry.
  failed,
}

/// What asking for a download did.
enum HuyaDownloadEnqueue {
  /// A new task joined the queue.
  queued,

  /// The same video is already in the queue.
  duplicate,

  /// Resolving the video failed; the result's error says why.
  failed,

  /// The source only offers a segmented stream, not a downloadable file.
  unsupported,
}

/// The result of asking for a download.
typedef HuyaDownloadResult = ({HuyaDownloadEnqueue outcome, String? error});

/// One row in the station's video download queue: which video, the target
/// file, and how far the bytes got.
final class HuyaDownloadItem {
  const HuyaDownloadItem({
    required this.videoId,
    required this.title,
    required this.qualityId,
    required this.fileName,
    required this.filePath,
    required this.phase,
    required this.stamp,
    this.cover = '',
    this.received = 0,
    this.total = 0,
    this.speed = 0,
    this.error,
  });

  factory HuyaDownloadItem.fromJson(Map<String, Object?> json) {
    final phase = HuyaDownloadPhase.values.firstWhere(
      (value) => value.name == json['phase'],
      orElse: () => HuyaDownloadPhase.paused,
    );
    return HuyaDownloadItem(
      videoId: '${json['videoId'] ?? ''}',
      title: '${json['title'] ?? ''}',
      qualityId: '${json['qualityId'] ?? ''}',
      fileName: '${json['fileName'] ?? ''}',
      filePath: '${json['filePath'] ?? ''}',
      phase: phase,
      stamp: (json['stamp'] as num?)?.toInt() ?? 0,
      cover: '${json['cover'] ?? ''}',
      received: (json['received'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      error: json['error'] as String?,
    );
  }

  /// The station's video id — one task per video.
  final String videoId;

  /// The video's title, as the file name starts with it.
  final String title;

  /// The rendition the task asked for; a run falls back to the best one the
  /// source serves when the station has dropped it.
  final String qualityId;

  /// The finished file's name.
  final String fileName;

  /// Where the finished file lands; the `.part` sits beside it.
  final String filePath;

  /// Where the task stands.
  final HuyaDownloadPhase phase;

  /// When the task joined, in epoch milliseconds.
  final int stamp;

  /// The video's own cover, for a manager that previews the title it
  /// downloaded rather than a file name.
  final String cover;

  /// Bytes written so far.
  final int received;

  /// The answer's length, when the source named one.
  final int total;

  /// Bytes per second over the last windows; ephemeral, never stored.
  final int speed;

  /// What went wrong, when [phase] is failed.
  final String? error;

  /// The answered fraction, when the response named its length.
  double? get progress => total > 0 ? (received / total).clamp(0.0, 1.0) : null;

  HuyaDownloadItem copyWith({
    String? fileName,
    String? filePath,
    int? received,
    int? total,
    int? speed,
    HuyaDownloadPhase? phase,
    String? error,
  }) {
    return HuyaDownloadItem(
      videoId: videoId,
      title: title,
      qualityId: qualityId,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      phase: phase ?? this.phase,
      stamp: stamp,
      cover: cover,
      received: received ?? this.received,
      total: total ?? this.total,
      speed: speed ?? this.speed,
      error: error,
    );
  }

  Map<String, Object?> toJson() => {
    'videoId': videoId,
    'title': title,
    'qualityId': qualityId,
    'fileName': fileName,
    'filePath': filePath,
    'phase': phase.name,
    'stamp': stamp,
    'cover': cover,
    'received': received,
    'total': total,
    if (error != null) 'error': error,
  };
}

/// The station's video download queue.
///
/// The address is signed and short-lived, so every run — a start, a resume,
/// a retry — resolves a fresh one through the station's own API before a
/// byte moves. What was written stays in a `.part` file and the next run
/// carries on from there with a range request. One lane at a time: the
/// videos are whole files, and interleaving them buys nothing.
@Riverpod(keepAlive: true, name: 'huyaDownloadsProvider')
final class HuyaDownloadsController extends _$HuyaDownloadsController {
  final List<HuyaDownloadItem> _items = [];
  final Map<String, HttpClient> _clients = {};
  final Map<String, Completer<void>> _cancellations = {};
  final Map<String, _HuyaStop> _stops = {};
  final Map<String, Object> _generations = {};
  final Map<String, bool> _deleteFiles = {};
  final Set<String> _dropping = {};
  final Set<String> _enqueuing = {};

  @override
  List<HuyaDownloadItem> build() {
    _items
      ..clear()
      ..addAll(_readTasks());
    _generations
      ..clear()
      ..addAll({for (final item in _items) item.videoId: Object()});
    _deleteFiles.clear();
    _dropping.clear();
    // Stop markers name runs of past generations, and the dispose above has
    // already cancelled every one of them; a survivor here would drop a
    // future re-download of the same video the moment it starts.
    _stops.clear();
    _enqueuing.clear();
    // A run the previous session left mid-flight keeps its bytes, paused.
    // Also repair any legacy persisted rows whose file name carried a URL
    // query string (e.g. `.mp4?bitrate=...`), which Windows rejects with
    // errno 123 when opening the `.part` file.
    var repaired = false;
    final reservedPaths = <String>{};
    for (var index = 0; index < _items.length; index++) {
      var current = _items[index];
      if (current.phase == HuyaDownloadPhase.running) {
        current = current.copyWith(phase: HuyaDownloadPhase.paused, speed: 0);
      }
      final fixed = _repairIllegalFileName(current, reservedPaths);
      if (fixed != null) {
        current = fixed;
        repaired = true;
      }
      _items[index] = current;
      reservedPaths.add(current.filePath);
    }
    if (repaired) {
      unawaited(_persist());
    }
    ref.onDispose(() {
      for (final cancellation in _cancellations.values) {
        if (!cancellation.isCompleted) cancellation.complete();
      }
      _cancellations.clear();
      for (final client in _clients.values) {
        client.close(force: true);
      }
      _clients.clear();
    });
    scheduleMicrotask(_pump);
    return List.unmodifiable(_items);
  }

  /// Adds one video to the queue; the file name and its place are fixed here
  /// so a resume and its `.part` find each other after a restart.
  Future<HuyaDownloadResult> download({
    required String videoId,
    required String title,
    required String qualityId,
    String cover = '',
  }) async {
    final existing = _items.where((item) => item.videoId == videoId).firstOrNull;
    // A done record whose file the disk no longer has can come back: the
    // record without the video is a husk, and re-downloading is the only
    // way to fill it (the queue re-uses or rebuilds the target below).
    final existingMissing =
        existing != null && existing.phase == HuyaDownloadPhase.done && !File(existing.filePath).existsSync();
    if (_enqueuing.contains(videoId) ||
        _dropping.contains(videoId) ||
        (existing != null && existing.phase != HuyaDownloadPhase.failed && !existingMissing)) {
      return (outcome: HuyaDownloadEnqueue.duplicate, error: null);
    }
    _enqueuing.add(videoId);
    try {
      // The folder row is known before the ask: the network answer can
      // outlive this controller (the downloads pane closed mid-flight), and
      // a ref.read after that wait would turn a lost race into a "Bad
      // state" verdict (the vod queue's rule).
      final directory = ref.read(appPathsProvider).videos;
      final detail = await ref.read(huyaVideoDetailResolverProvider)(videoId);
      final quality = _qualityOf(detail.qualities, qualityId);
      // A detail with no rendition at all has nothing to fetch; the code is
      // the pane's own word for it, not a Bad state.
      if (quality == null) throw const VodFailure(kHuyaNoDownloadQuality);
      final format = quality.format.toLowerCase();
      // A CDN address can carry characters `Uri` refuses (an unescaped title
      // in the path). When parsing fails, the raw address — query string and
      // all — must never become file-name material: strip the query and
      // fragment from the string itself before reading an extension off it.
      final parsedUrl = Uri.tryParse(quality.url);
      final urlPath = parsedUrl?.path ?? quality.url.split('?').first.split('#').first;
      final extension = p.extension(urlPath).replaceFirst('.', '').toLowerCase();
      if (_isHls(quality)) {
        return (outcome: HuyaDownloadEnqueue.unsupported, error: null);
      }
      // A missing directory must fail here where the queue can report it,
      // not later inside the download sink.
      await directory.create(recursive: true);
      final safeExtension = format == 'mp4' ? format : extension;
      final name = downloadFileName(title: title, part: '', extension: safeExtension, fallback: 'huya');
      // A scratch (.part) may only resume into a file for the SAME quality:
      // concatenating two renditions' bytes into one target corrupts the file.
      final sameTarget =
          existing != null &&
          existing.qualityId == quality.id &&
          p.extension(existing.filePath).toLowerCase() == '.$safeExtension'.toLowerCase();
      final target = existing != null && sameTarget
          ? File(existing.filePath)
          : freeDownloadFile(directory, name, reservedPaths: _items.map((item) => item.filePath).toSet());
      if (!sameTarget && existing != null && !await _delete(File('${existing.filePath}.part'))) {
        throw FileSystemException('Cannot remove obsolete download part', existing.filePath);
      }
      final item = HuyaDownloadItem(
        videoId: videoId,
        title: title,
        qualityId: quality.id,
        fileName: p.basename(target.path),
        filePath: target.path,
        phase: HuyaDownloadPhase.queued,
        stamp: DateTime.now().millisecondsSinceEpoch,
        cover: cover,
      );
      // The ask's network wait can outlive the row: a record removed while
      // the fetch was out is not "already in the queue" — that answer would
      // promise a download no tap can produce (the enum's own words for
      // `duplicate`); the ask reports the loss instead. The entry gate above
      // keeps its duplicate for the double tap it answers (the vod queue's
      // rule, word for word).
      if (existing != null && !_items.contains(existing)) {
        return (outcome: HuyaDownloadEnqueue.failed, error: null);
      }
      if (_dropping.contains(videoId)) return (outcome: HuyaDownloadEnqueue.failed, error: null);
      if (existing != null) {
        _items[_items.indexOf(existing)] = item;
      } else {
        _items.add(item);
      }
      _generations[videoId] = Object();
      _deleteFiles.remove(videoId);
      _publish();
      await _persist();
      _pump();
      return (outcome: HuyaDownloadEnqueue.queued, error: null);
    } on Object catch (failure) {
      return (
        outcome: HuyaDownloadEnqueue.failed,
        // The verdict without its exception wrapper: a viewer reads the
        // source's answer, not the class it rode in on.
        error: failure is VodFailure ? failure.message : '$failure',
      );
    } finally {
      _enqueuing.remove(videoId);
    }
  }

  /// The rendition the task asks for, falling back to the best the source
  /// serves when the station has dropped it; null when the station listed no
  /// rendition at all.
  static HuyaVideoQuality? _qualityOf(List<HuyaVideoQuality> qualities, String qualityId) {
    for (final quality in qualities) {
      if (quality.id == qualityId) return quality;
    }
    return qualities.firstOrNull;
  }

  Future<void> pause(String videoId) async {
    final item = _items.where((row) => row.videoId == videoId).firstOrNull;
    if (item == null || _dropping.contains(videoId) || _stops[videoId] == _HuyaStop.drop) return;
    switch (item.phase) {
      case HuyaDownloadPhase.running:
        _stops[videoId] = _HuyaStop.pause;
        _clients[videoId]?.close(force: true);
        _cancelResolver(videoId);
      case HuyaDownloadPhase.queued:
        _replace(item.copyWith(phase: HuyaDownloadPhase.paused, speed: 0));
        await _persist();
      case HuyaDownloadPhase.paused || HuyaDownloadPhase.done || HuyaDownloadPhase.failed:
        break;
    }
  }

  /// Resumes a paused task, or retries a failed one — the bytes already
  /// written stay and a range request carries on from there.
  Future<void> resume(String videoId) async {
    final item = _items.where((row) => row.videoId == videoId).firstOrNull;
    if (item == null || _dropping.contains(videoId)) return;
    if (item.phase != HuyaDownloadPhase.paused && item.phase != HuyaDownloadPhase.failed) return;
    _replace(item.copyWith(phase: HuyaDownloadPhase.queued, speed: 0));
    await _persist();
    _pump();
  }

  /// Stops a task and drops its row and its `.part`; a finished task keeps
  /// its file unless [deleteFile] says otherwise.
  Future<void> remove(String videoId, {bool deleteFile = false}) async {
    final item = _items.where((row) => row.videoId == videoId).firstOrNull;
    if (item == null || _dropping.contains(videoId)) return;
    if (item.phase == HuyaDownloadPhase.running) {
      _deleteFiles[videoId] = (_deleteFiles[videoId] ?? false) || deleteFile;
      _stops[videoId] = _HuyaStop.drop;
      _clients[videoId]?.close(force: true);
      _cancelResolver(videoId);
      return;
    }
    await _drop(item, deleteFile: deleteFile);
  }

  Future<void> pauseAll() async {
    var stopped = false;
    for (final item in _items) {
      if (_dropping.contains(item.videoId) || _stops[item.videoId] == _HuyaStop.drop) continue;
      switch (item.phase) {
        case HuyaDownloadPhase.queued:
          _replace(item.copyWith(phase: HuyaDownloadPhase.paused, speed: 0));
        case HuyaDownloadPhase.running:
          _stops[item.videoId] = _HuyaStop.pause;
          _clients[item.videoId]?.close(force: true);
          _cancelResolver(item.videoId);
          stopped = true;
        case HuyaDownloadPhase.paused || HuyaDownloadPhase.done || HuyaDownloadPhase.failed:
          break;
      }
    }
    await _persist();
    if (stopped) _publish();
  }

  /// Resumes every paused and failed task.
  Future<void> resumeAll() async {
    for (var index = 0; index < _items.length; index++) {
      final item = _items[index];
      if (!_dropping.contains(item.videoId) &&
          (item.phase == HuyaDownloadPhase.paused || item.phase == HuyaDownloadPhase.failed)) {
        _items[index] = item.copyWith(phase: HuyaDownloadPhase.queued, speed: 0);
      }
    }
    _publish();
    await _persist();
    _pump();
  }

  /// Drops the finished rows; their files stay.
  Future<void> clearFinished() async {
    for (final item in _items) {
      if (item.phase == HuyaDownloadPhase.done && !_dropping.contains(item.videoId)) {
        _generations.remove(item.videoId);
        _deleteFiles.remove(item.videoId);
      }
    }
    _items.removeWhere((item) => item.phase == HuyaDownloadPhase.done && !_dropping.contains(item.videoId));
    _publish();
    await _persist();
  }

  Future<void> _drop(HuyaDownloadItem item, {bool deleteFile = false, Object? generation}) async {
    final id = item.videoId;
    final token = generation ?? _generations[id];
    if (token == null || !_dropping.add(id)) return;
    try {
      if (!await _delete(File('${item.filePath}.part'))) {
        throw FileSystemException('Cannot remove download part', item.filePath);
      }
      if (!_isCurrent(id, token)) return;
      final current = _items.where((row) => row.videoId == id).firstOrNull;
      // A stop landing between the rename and the done write leaves the
      // finished file on the target path while the row still reads running:
      // the viewer's "remove and delete file" follows the bytes, not the
      // phase label.
      if (deleteFile &&
          current != null &&
          (current.phase == HuyaDownloadPhase.done || File(current.filePath).existsSync()) &&
          !await _delete(File(current.filePath))) {
        throw FileSystemException('Cannot remove downloaded video', current.filePath);
      }
      if (!_isCurrent(id, token)) return;
      _items.removeWhere((row) => row.videoId == id);
      _generations.remove(id);
      _deleteFiles.remove(id);
      _publish();
      await _persist();
    } finally {
      _dropping.remove(id);
    }
  }

  bool _isCurrent(String id, Object generation) => identical(_generations[id], generation);

  void _cancelResolver(String id) {
    final cancellation = _cancellations[id];
    if (cancellation != null && !cancellation.isCompleted) cancellation.complete();
  }

  Future<T> _waitOrStop<T>(Future<T> operation, Completer<void> cancellation) =>
      Future.any<T>([operation, cancellation.future.then<T>((_) => throw const _HuyaStopped())]);

  static Future<bool> _delete(File file) async {
    try {
      if (file.existsSync()) await file.delete();
      return true;
    } on FileSystemException {
      return false;
    }
  }

  /// A resolver that never answers must not hold the queue's one lane: the
  /// row would sit running with no error and no retry, and every queued
  /// task behind it would wait with it — the lane's watchdog only covers
  /// the body, not this address read. The bound lands in the run's own
  /// failure path (the vod queue's dial carries the same bound).
  static const Duration _resolverTimeout = Duration(seconds: 20);

  /// Fills the one lane with a queued task, oldest first.
  void _pump() {
    if (!ref.mounted) return;
    if (_items.any((item) => item.phase == HuyaDownloadPhase.running)) return;
    for (final item in _items) {
      if (item.phase != HuyaDownloadPhase.queued || _dropping.contains(item.videoId)) continue;
      unawaited(_run(item.videoId));
      break;
    }
  }

  /// Runs one task to an end: a fresh address, the part file carried on with
  /// a range request, and the row kept in step every quarter second.
  Future<void> _run(String videoId) async {
    final found = _items.where((row) => row.videoId == videoId).firstOrNull;
    if (found == null || found.phase != HuyaDownloadPhase.queued || _dropping.contains(videoId)) return;
    final generation = _generations.putIfAbsent(videoId, Object.new);
    final cancellation = Completer<void>();
    _cancellations[videoId] = cancellation;
    var item = found.copyWith(phase: HuyaDownloadPhase.running);
    _replace(item);

    HttpClient? client;
    RandomAccessFile? file;
    Timer? watchdog;
    var received = item.received;
    var stopped = false;
    try {
      final detail = await _waitOrStop(
        ref.read(huyaVideoDetailResolverProvider)(videoId).timeout(_resolverTimeout),
        cancellation,
      );
      if (_stops.containsKey(videoId)) throw const _HuyaStopped();
      final quality = _qualityOf(detail.qualities, item.qualityId);
      // The code rides in the failure's own message: a FormatException's
      // toString prefixes its class, and the stored line then never matches
      // the pane's word for it.
      if (quality == null) throw const VodFailure(kHuyaNoDownloadQuality);
      if (_isHls(quality)) throw const VodFailure(kHuyaHlsDownloadUnsupported);
      // A row kept from the last session can outlive its folder (the viewer
      // moved or deleted it); the run makes room for itself again.
      await Directory(item.filePath).parent.create(recursive: true);
      final scratch = File('${item.filePath}.part');
      final written = scratch.existsSync() ? scratch.lengthSync() : 0;
      // A scratch already at the item's full length is a transfer that
      // finished writing but was stopped between the last flush and the
      // rename. Asking for `bytes=<total>-` only earns the bodyless 416,
      // whose handler deletes the scratch: a whole finished download would
      // be thrown away and started from the front. The length match is the
      // best verdict a pre-flight check can give, so rename straight to
      // done instead of exchanging any request (the vod queue's own
      // pre-flight — this queue's port).
      if (item.total > 0 && written >= item.total) {
        final target = File(item.filePath);
        await _delete(target);
        if (_stops.containsKey(videoId)) throw const _HuyaStopped();
        await scratch.rename(target.path);
        item = item.copyWith(received: written, speed: 0, phase: HuyaDownloadPhase.done);
        _replace(item);
        if (_stops.containsKey(videoId)) throw const _HuyaStopped();
        return;
      }
      client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
      _clients[videoId] = client;
      // connectionTimeout only covers the dial: a source that accepts the
      // connection and then goes quiet would hold this lane forever, the
      // row stuck running with no error and no retry. The watchdog closes
      // the socket when no byte has moved for a while; the dead body reads
      // as a failure here and the queue's retry takes it from there. This
      // also covers a server that never finishes sending the headers (the
      // vod queue's own watchdog — this queue's write mirrors it).
      var lastByte = DateTime.now();
      watchdog = Timer.periodic(const Duration(seconds: 15), (_) {
        if (DateTime.now().difference(lastByte) > const Duration(seconds: 60)) {
          client?.close(force: true);
        }
      });
      final request = await client.getUrl(Uri.parse(quality.url));
      for (final entry in HuyaVideoApi.pageHeaders.entries) {
        request.headers.set(entry.key, entry.value);
      }
      if (written > 0) request.headers.set('range', 'bytes=$written-');
      final response = await request.close();
      var resume = false;
      if (written > 0 && response.statusCode == 206) {
        // The source honoured the range; carry on from the part file.
        resume = true;
      } else if (written > 0 && response.statusCode == 200) {
        // It answered from the top; start over.
        await _delete(scratch);
      } else if (written > 0 && response.statusCode == 416) {
        // The part on disk begins past the end of the file the source serves
        // now: drop the scratch, drain, and fail this attempt once — the next
        // one starts from the front.
        await response.drain<void>();
        await _delete(scratch);
        throw const HttpException('HTTP 416');
      } else if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      received = resume ? written : 0;
      // A chunked body reports -1: on a resume that must not read as
      // "written - 1" — a caption over 100 % and a truncation guard that
      // can never fire. Unknown means the early-end check stands down.
      final contentLength = response.contentLength;
      final total = contentLength < 0 ? -1 : (resume ? written + contentLength : contentLength);
      item = item.copyWith(received: received, total: total);
      _replace(item);

      // Opening through RandomAccessFile directly surfaces any OS path error
      // inside this try/catch instead of leaking out of File.openWrite's
      // internal stream consumer as an uncaught async error.
      file = await scratch.open(mode: resume ? FileMode.append : FileMode.write);
      var windowBytes = 0;
      var windowStarted = DateTime.now();
      var speed = 0;
      var lastTick = DateTime.now().millisecondsSinceEpoch;
      await for (final chunk in response) {
        if (_stops.containsKey(videoId)) {
          stopped = true;
          break;
        }
        lastByte = DateTime.now();
        await file.writeFrom(chunk);
        received += chunk.length;
        windowBytes += chunk.length;
        final now = DateTime.now().millisecondsSinceEpoch;
        if (now - lastTick < 250) continue;
        lastTick = now;
        final elapsed = DateTime.now().difference(windowStarted).inMilliseconds;
        if (elapsed > 0) {
          final instant = windowBytes * 1000 ~/ elapsed;
          speed = speed == 0 ? instant : (speed * 2 + instant) ~/ 3;
        }
        windowBytes = 0;
        windowStarted = DateTime.now();
        item = item.copyWith(received: received, speed: speed);
        _replace(item);
      }
      await file.flush();
      await file.close();
      file = null;
      if (_stops.containsKey(videoId)) throw const _HuyaStopped();
      // A stream that ends early with a polite close is not a finished
      // file: the row must not claim done over bytes it never received.
      if (total > 0 && received < total) {
        throw HttpException('transfer ended at $received of $total bytes');
      }
      if (_stops.containsKey(videoId)) throw const _HuyaStopped();
      final target = File(item.filePath);
      await _delete(target);
      if (_stops.containsKey(videoId)) throw const _HuyaStopped();
      await scratch.rename(target.path);
      item = item.copyWith(received: received, speed: 0, phase: HuyaDownloadPhase.done);
      _replace(item);
      if (_stops.containsKey(videoId)) throw const _HuyaStopped();
    } on Object catch (error) {
      // A pause or remove mid-transfer usually surfaces as the socket's
      // "connection closed" before the loop can observe the stop: the row
      // must not wear that refusal as a failure (the vod queue's own rule).
      if (_isCurrent(videoId, generation) && error is! _HuyaStopped && !stopped && !_stops.containsKey(videoId)) {
        _replace(
          item.copyWith(
            received: received,
            speed: 0,
            phase: HuyaDownloadPhase.failed,
            error: error is VodFailure ? error.message : '$error',
          ),
        );
      }
    } finally {
      watchdog?.cancel();
      if (identical(_cancellations[videoId], cancellation)) _cancellations.remove(videoId);
      client?.close(force: true);
      if (file != null) {
        try {
          await file.close();
        } on Object {
          // The socket is gone; the bytes written are already on disk.
        }
      }
      if (_isCurrent(videoId, generation)) {
        _clients.remove(videoId);
        final stop = _stops.remove(videoId);
        if (stop == _HuyaStop.drop) {
          try {
            await _drop(item, deleteFile: _deleteFiles.remove(videoId) ?? false, generation: generation);
          } on Object catch (error) {
            if (_isCurrent(videoId, generation)) {
              _replace(
                item.copyWith(
                  phase: HuyaDownloadPhase.failed,
                  speed: 0,
                  error: error is VodFailure ? error.message : '$error',
                ),
              );
            }
          }
          _pump();
        } else {
          _deleteFiles.remove(videoId);
          if (stop == _HuyaStop.pause && item.phase != HuyaDownloadPhase.done) {
            _replace(item.copyWith(received: received, speed: 0, phase: HuyaDownloadPhase.paused));
          }
          await _persist();
          _pump();
        }
      }
    }
  }

  void _replace(HuyaDownloadItem item) {
    final index = _items.indexWhere((row) => row.videoId == item.videoId);
    if (index < 0) return;
    _items[index] = item;
    _publish();
  }

  void _publish() {
    if (!ref.mounted) return;
    state = List.unmodifiable(_items);
  }

  Future<void> _persist() async {
    try {
      await StoragePrefs.setString(kHuyaDownloadsKey, jsonEncode([for (final item in _items) item.toJson()]));
    } on Object catch (error) {
      // A preference; a closed store loses it — but the queue is the
      // viewer's download history, so the loss at least speaks (the vod
      // queue's persist keeps the same line).
      appLog.forCategory('huya.downloads').warning('the download queue failed to persist', fields: {'error': '$error'});
    }
  }

  static final RegExp _illegalNameChars = RegExp(r'[\\/:*?"<>|\r\n\t]');

  HuyaDownloadItem? _repairIllegalFileName(HuyaDownloadItem item, Set<String> reservedPaths) {
    final baseName = p.basename(item.filePath);
    if (baseName.isNotEmpty && !_illegalNameChars.hasMatch(baseName) && !_illegalNameChars.hasMatch(item.fileName)) {
      return null;
    }
    final stripped = baseName.split('?').first.split('#').first;
    final rawExt = p.extension(stripped).replaceFirst('.', '');
    final cleanName = downloadFileName(
      title: item.title.trim().isEmpty ? item.videoId : item.title,
      part: '',
      extension: rawExt.isEmpty ? 'mp4' : rawExt,
      fallback: 'huya',
    );
    final dirPath = p.dirname(item.filePath);
    final dir = dirPath.isEmpty || dirPath == '.' ? ref.read(appPathsProvider).videos : Directory(dirPath);
    final target = freeDownloadFile(dir, cleanName, reservedPaths: reservedPaths);
    // The repair must follow the bytes, not only the record: a done row
    // whose odd name was legal where it was written keeps its video only if
    // the file moves with the record, and a transfer's `.part` under the
    // old name would otherwise sit abandoned forever (the fresh target
    // restarts from zero).
    try {
      final legacy = File(item.filePath);
      if (legacy.existsSync()) {
        if (item.phase == HuyaDownloadPhase.done) {
          legacy.renameSync(target.path);
        } else {
          legacy.deleteSync();
        }
      }
      final part = File('${item.filePath}.part');
      if (part.existsSync()) part.deleteSync();
    } on Object {
      // A file the repair cannot move leaves the row on the fresh name: it
      // reads missing (or restarts), which redownload and retry answer.
    }
    return item.copyWith(
      fileName: p.basename(target.path),
      filePath: target.path,
      received: item.phase == HuyaDownloadPhase.done ? item.received : 0,
      speed: 0,
    );
  }

  static List<HuyaDownloadItem> _readTasks() {
    try {
      final raw = StoragePrefs.getString(kHuyaDownloadsKey);
      if (raw == null || raw.isEmpty) return const [];
      final json = jsonDecode(raw);
      if (json is! List) return const [];
      return [for (final entry in json) ?_parseRow(entry)];
    } on Object catch (error) {
      // A document-level failure reads as an empty queue — and the run's
      // finally persists on every task's tail, so the emptiness would
      // overwrite this key with no word of why the old one went away. The
      // row-level gate above keeps its own silence; only the file's verdict
      // speaks (iptv_recent's read keeps the same line).
      appLog
          .forCategory('huya.downloads')
          .warning('the download queue unreadable; reading as empty', fields: {'error': '$error'});
      return const [];
    }
  }

  /// A wrong-typed field is this row's fault, not the file's: the row is
  /// skipped and the rest of the queue survives. Letting a row's throw
  /// reach the read's catch-all would read the whole queue as empty — and
  /// the next persist would write that emptiness back over the store (the
  /// vod queue's read keeps the same gate).
  static HuyaDownloadItem? _parseRow(Object? entry) {
    if (entry is! Map) return null;
    try {
      return HuyaDownloadItem.fromJson(entry.cast<String, Object?>());
    } on Object {
      return null;
    }
  }
}

/// A stop the viewer asked for while the address was being resolved.
final class _HuyaStopped implements Exception {
  const _HuyaStopped();
}

/// What a stop in flight means: the task comes back paused, or goes away.
enum _HuyaStop { pause, drop }

/// The task for one video, when the queue has it.
HuyaDownloadItem? huyaDownloadOf(List<HuyaDownloadItem> items, String videoId) {
  return items.where((item) => item.videoId == videoId).firstOrNull;
}
