import 'dart:async' show Completer, Timer, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:io' show Directory, File, FileMode, FileSystemException, HttpClient, HttpException, IOSink;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:live_vod/live_vod.dart' show VodFailure;
import 'package:path/path.dart' as p;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/app/providers/boot/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/modules/vod/controller/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/modules/vod/controller/vod_download.dart' show freeDownloadFile, vodDownloadFileName;
import 'package:pure_live/modules/vod/controller/vod_settings.dart' show VodQualityChoice;
import 'package:pure_live/shared/shared.dart'
    show BilibiliDanmakuXml, danmakuSaveFormatsProvider, deleteDanmakuSidecars, writeDanmakuFiles;

/// The preference the download queue is kept under.
const String kVodDownloadsKey = 'vod.downloads';

/// The preference the lane count is kept under.
const String _kMaxConcurrent = 'vod.download.maxConcurrent';

/// The bound a station read carries: the transport sets no default timeout
/// of its own, and an address fetch that never answers would hold an
/// enqueue's tap or a lane forever — the dial's connectionTimeout only
/// covers the socket, not a source that accepts and goes quiet.
const Duration _kFetchTimeout = Duration(seconds: 20);

/// What a task is doing.
enum VodDownloadPhase {
  /// Waiting for a lane.
  queued,

  /// Bytes are moving.
  running,

  /// Stopped with its `.part` kept, so a resume carries on from there.
  paused,

  /// The file is complete and the danmaku sidecars written.
  done,

  /// The last attempt errored; the bytes it wrote stay for a retry.
  failed,
}

/// What asking for a download did.
enum VodDownloadEnqueue {
  /// A new task joined the queue.
  queued,

  /// The same part is already in the queue.
  duplicate,

  /// Resolving the address failed; the result's error says why.
  failed,
}

/// The result of asking for a download.
typedef VodDownloadResult = ({VodDownloadEnqueue outcome, String? error});

/// One row in the station's download queue: which archive and part, the
/// target file, and how far the bytes got.
final class VodDownloadItem {
  const VodDownloadItem({
    required this.id,
    required this.cid,
    required this.title,
    required this.part,
    required this.index,
    required this.parts,
    required this.qn,
    required this.fileName,
    required this.filePath,
    required this.phase,
    required this.stamp,
    this.bvid = '',
    this.epId = 0,
    this.cover = '',
    this.received = 0,
    this.total = 0,
    this.speed = 0,
    this.attempts = 0,
    this.error,
  });

  factory VodDownloadItem.fromJson(Map<String, Object?> json) {
    final phase = VodDownloadPhase.values.firstWhere(
      (value) => value.name == json['phase'],
      orElse: () => VodDownloadPhase.paused,
    );
    final bvid = '${json['bvid'] ?? ''}';
    final storedId = '${json['id'] ?? ''}';
    // Older records kept the cinema episode only in the task id.
    final legacyEpId = storedId.startsWith('ep') ? int.tryParse(storedId.substring(2).split(':').first) ?? 0 : 0;
    final epId = (json['epId'] as num?)?.toInt() ?? legacyEpId;
    return VodDownloadItem(
      id: '${json['id'] ?? '${bvid.isNotEmpty ? bvid : 'ep$epId'}:${json['cid']}'}',
      bvid: bvid,
      epId: epId,
      cover: '${json['cover'] ?? ''}',
      cid: (json['cid'] as num?)?.toInt() ?? 0,
      title: '${json['title'] ?? ''}',
      part: '${json['part'] ?? ''}',
      index: (json['index'] as num?)?.toInt() ?? 1,
      parts: (json['parts'] as num?)?.toInt() ?? 1,
      qn: (json['qn'] as num?)?.toInt() ?? 64,
      fileName: '${json['fileName'] ?? ''}',
      filePath: '${json['filePath'] ?? ''}',
      phase: phase,
      stamp: (json['stamp'] as num?)?.toInt() ?? 0,
      received: (json['received'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      error: json['error'] as String?,
    );
  }

  /// `bvid:cid`, or `ep<epId>:cid` for a cinema title — one task per part.
  final String id;

  /// The archive's bvid; empty for a cinema title, which [epId] names.
  final String bvid;

  /// The video's own cover: the manager previews the title it downloaded
  /// rather than a file name. Empty on tasks queued before it was kept.
  final String cover;

  /// The cinema episode's id (`ep_id`), when the task is not an archive.
  final int epId;

  /// The part's cid, the address's other half.
  final int cid;

  /// The archive's title, as the file name starts with it.
  final String title;

  /// The part's own name.
  final String part;

  /// The part's place in the archive, from one.
  final int index;

  /// How many parts the archive has.
  final int parts;

  /// The quality the task asks the source for.
  final int qn;

  /// The finished file's name.
  final String fileName;

  /// Where the finished file lands; the `.part` sits beside it.
  final String filePath;

  /// Where the task stands.
  final VodDownloadPhase phase;

  /// When the task joined, in epoch milliseconds.
  final int stamp;

  /// Bytes written so far.
  final int received;

  /// The answer's length, when the source named one.
  final int total;

  /// Bytes per second over the last windows; ephemeral, never stored.
  final int speed;

  /// How many automatic retries this row has used since the viewer queued it
  /// (or retried it by hand, which starts the budget again).
  final int attempts;

  /// What went wrong, when [phase] is failed.
  final String? error;

  /// The answered fraction, when the response named its length.
  double? get progress => total > 0 ? (received / total).clamp(0.0, 1.0) : null;

  VodDownloadItem copyWith({
    int? received,
    int? total,
    int? speed,
    int? attempts,
    VodDownloadPhase? phase,
    String? error,
  }) {
    return VodDownloadItem(
      id: id,
      bvid: bvid,
      epId: epId,
      cover: cover,
      cid: cid,
      title: title,
      part: part,
      index: index,
      parts: parts,
      qn: qn,
      fileName: fileName,
      filePath: filePath,
      phase: phase ?? this.phase,
      stamp: stamp,
      received: received ?? this.received,
      total: total ?? this.total,
      speed: speed ?? this.speed,
      attempts: attempts ?? this.attempts,
      error: error,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'bvid': bvid,
    'epId': epId,
    'cover': cover,
    'cid': cid,
    'title': title,
    'part': part,
    'index': index,
    'parts': parts,
    'qn': qn,
    'fileName': fileName,
    'filePath': filePath,
    'phase': phase.name,
    'stamp': stamp,
    'received': received,
    'total': total,
    'attempts': attempts,
    if (error != null) 'error': error,
  };
}

/// How many lanes the queue runs at once.
final class VodDownloadSettingsController extends Notifier<int> {
  @override
  int build() {
    try {
      final stored = StoragePrefs.getInt(_kMaxConcurrent);
      if (stored != null && stored >= 1 && stored <= 5) return stored;
    } on Object {
      // A closed store falls back to three lanes.
    }
    return 3;
  }

  /// Chooses [count] and keeps it for the next run.
  void select(int count) {
    final value = count.clamp(1, 5);
    if (value == state) return;
    state = value;
    try {
      unawaited(StoragePrefs.setInt(_kMaxConcurrent, value).catchError((Object _) => false));
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The lane count for the station's download queue.
final vodDownloadSettingsProvider = NotifierProvider<VodDownloadSettingsController, int>(
  VodDownloadSettingsController.new,
);

/// The most automatic retries a failed run gives itself; zero is off.
const String _kRetryAttempts = 'vod.download.retryAttempts';

/// Seconds between two automatic retries.
const String _kRetryDelay = 'vod.download.retryDelaySeconds';

/// How many times a failed download retries itself.
final class VodDownloadRetryController extends Notifier<int> {
  /// The choices the settings row offers.
  static const List<int> choices = [0, 1, 2, 3];

  @override
  int build() {
    try {
      final stored = StoragePrefs.getInt(_kRetryAttempts);
      if (stored != null && stored >= 0 && stored <= 3) return stored;
    } on Object {
      // A closed store falls back to no automatic retry.
    }
    return 0;
  }

  /// Chooses [count] and keeps it for the next failure.
  void select(int count) {
    final value = count.clamp(0, 3);
    if (value == state) return;
    state = value;
    try {
      unawaited(StoragePrefs.setInt(_kRetryAttempts, value).catchError((Object _) => false));
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The retry count for the station's download queue.
final vodDownloadRetryProvider = NotifierProvider<VodDownloadRetryController, int>(VodDownloadRetryController.new);

/// The wait between two automatic retries, in seconds.
final class VodDownloadRetryDelayController extends Notifier<int> {
  /// The choices the settings row offers.
  static const List<int> choices = [5, 10, 30, 60];

  @override
  int build() {
    try {
      final stored = StoragePrefs.getInt(_kRetryDelay);
      if (stored != null && choices.contains(stored)) return stored;
    } on Object {
      // A closed store falls back to ten seconds.
    }
    return 10;
  }

  /// Chooses [seconds] and keeps it for the next failure.
  void select(int seconds) {
    if (!choices.contains(seconds) || seconds == state) return;
    state = seconds;
    try {
      unawaited(StoragePrefs.setInt(_kRetryDelay, seconds).catchError((Object _) => false));
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The retry delay for the station's download queue.
final vodDownloadRetryDelayProvider = NotifierProvider<VodDownloadRetryDelayController, int>(
  VodDownloadRetryDelayController.new,
);

/// The preference the download quality is kept under, its own choice so the
/// viewer can save in a higher rendition than they watch in.
const String _kDownloadQn = 'vod.download.qn';

/// The rendition a download asks the source for, read at enqueue time and
/// written on every change.
final class VodDownloadQualityController extends Notifier<VodQualityChoice> {
  @override
  VodQualityChoice build() {
    try {
      final qn = StoragePrefs.getInt(_kDownloadQn);
      for (final choice in VodQualityChoice.values) {
        if (choice.qn == qn) return choice;
      }
    } on Object {
      // A closed store falls back to 1080P.
    }
    return VodQualityChoice.p1080;
  }

  /// Chooses [choice] and keeps it for the next download.
  void select(VodQualityChoice choice) {
    if (choice == state) return;
    state = choice;
    try {
      unawaited(StoragePrefs.setInt(_kDownloadQn, choice.qn).catchError((Object _) => false));
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The quality a download fetches by default.
final vodDownloadQualityProvider = NotifierProvider<VodDownloadQualityController, VodQualityChoice>(
  VodDownloadQualityController.new,
);

/// The preference the danmaku sidecar toggle is kept under.
const String _kDownloadDanmaku = 'vod.download.danmaku';

/// Whether a finished download also writes the danmaku sidecars the viewer
/// chose; on until the viewer says otherwise.
final class VodDownloadDanmakuController extends Notifier<bool> {
  @override
  bool build() {
    try {
      final stored = StoragePrefs.getBool(_kDownloadDanmaku);
      if (stored != null) return stored;
    } on Object {
      // A closed store falls back to keeping them.
    }
    return true;
  }

  /// Chooses [value] and keeps it for the next download.
  void set({required bool value}) {
    if (value == state) return;
    state = value;
    try {
      unawaited(StoragePrefs.setBool(_kDownloadDanmaku, value).catchError((Object _) => false));
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// Whether downloads write danmaku sidecars.
final vodDownloadDanmakuProvider = NotifierProvider<VodDownloadDanmakuController, bool>(
  VodDownloadDanmakuController.new,
);

/// Why a running task was told to stop.
enum _VodStop { pause, drop }

/// The station's download queue: the rows kept for the next run, and the
/// lanes that fetch them.
///
/// The address is signed and short-lived, so every run — a start, a resume,
/// a retry — resolves a fresh one through the module's client before a byte
/// moves. What was written stays in a `.part` file and the next run carries
/// on from there with a range request. When a file completes, the danmaku
/// sidecars the viewer chose are written beside it, the way the video page
/// used to do for its one-shot download.
final class VodDownloadsController extends Notifier<List<VodDownloadItem>> {
  final List<VodDownloadItem> _items = [];
  final Map<String, HttpClient> _clients = {};
  final Map<String, _VodStop> _stops = {};
  final Map<String, Timer> _retryTimers = {};
  final Map<String, Object> _generations = {};
  final Map<String, bool> _deleteFiles = {};
  final Map<String, Future<void>> _sidecarWrites = {};
  final Map<String, Future<void>> _workers = {};
  final Map<String, Completer<void>> _cancellations = {};
  final Map<String, int> _taskRevisions = {};
  int _queueRevision = 0;
  final Set<String> _dropping = {};
  final Set<String> _enqueuing = {};

  @override
  List<VodDownloadItem> build() {
    _items
      ..clear()
      ..addAll(_readTasks());
    _generations
      ..clear()
      ..addAll({for (final item in _items) item.id: Object()});
    _deleteFiles.clear();
    _dropping.clear();
    // A run the previous session left mid-flight keeps its bytes, paused.
    for (var index = 0; index < _items.length; index++) {
      if (_items[index].phase == VodDownloadPhase.running) {
        _items[index] = _items[index].copyWith(phase: VodDownloadPhase.paused, speed: 0);
      }
    }
    ref.listen(vodDownloadSettingsProvider, (_, _) => _pump());
    ref.listen(vodDownloadRetryProvider, (_, _) => _rescheduleRetries());
    ref.listen(vodDownloadRetryDelayProvider, (_, _) => _rescheduleRetries());
    ref.onDispose(() {
      for (final timer in _retryTimers.values) {
        timer.cancel();
      }
      _retryTimers.clear();
      for (final cancellation in _cancellations.values) {
        if (!cancellation.isCompleted) cancellation.complete();
      }
      _cancellations.clear();
      for (final client in _clients.values) {
        client.close(force: true);
      }
      _clients.clear();
    });
    Timer.run(_pump);
    return List.unmodifiable(_items);
  }

  /// Adds one part to the queue; the file name and its place are fixed here
  /// so a resume and its `.part` find each other after a restart. A cinema
  /// episode passes [epId] and leaves [bvid] empty.
  Future<VodDownloadResult> download({
    required int cid,
    required String title,
    required String part,
    required int index,
    required int parts,
    required int qn,
    String bvid = '',
    int epId = 0,
    String cover = '',
  }) async {
    final id = '${bvid.isNotEmpty ? bvid : 'ep$epId'}:$cid';
    final existing = _items.where((item) => item.id == id).firstOrNull;
    // A done record whose file the disk no longer has can come back: the
    // record without the video is a husk, and re-downloading is the only
    // way to fill it (the queue re-uses or rebuilds the target below).
    final existingMissing =
        existing != null && existing.phase == VodDownloadPhase.done && !File(existing.filePath).existsSync();
    if (_enqueuing.contains(id) ||
        _dropping.contains(id) ||
        (existing != null && existing.phase != VodDownloadPhase.failed && !existingMissing)) {
      return (outcome: VodDownloadEnqueue.duplicate, error: null);
    }
    _enqueuing.add(id);
    try {
      // The folder row is known before the ask: the network answer can
      // outlive this controller (a rebuild mid-flight), and a ref.read after
      // that wait would turn a lost race into a "Bad state" verdict.
      final directory = ref.read(appPathsProvider).videos;
      final info = bvid.isNotEmpty
          ? await ref.read(vodClientProvider).downloadPart(bvid: bvid, cid: cid, qn: qn).timeout(_kFetchTimeout)
          : await ref
                .read(vodClientProvider)
                .pgcDownloadPart(episodeId: epId, cid: cid, qn: qn)
                .timeout(_kFetchTimeout);
      // The station's video folder is made here, not trusted to boot: the
      // folder row can point at a path that does not exist yet, and a missing
      // directory would fail the first write deep inside the sink instead of
      // here where the queue can report it.
      await directory.create(recursive: true);
      final extension = info.format.isEmpty ? 'mp4' : info.format;
      final name = vodDownloadFileName(title: title, part: part, index: index, parts: parts, extension: extension);
      final sameTarget =
          existing != null && p.extension(existing.filePath).toLowerCase() == '.$extension'.toLowerCase();
      final target = existing != null && sameTarget
          ? File(existing.filePath)
          : freeDownloadFile(directory, name, reservedPaths: _items.map((item) => item.filePath).toSet());
      if (!sameTarget && existing != null && !await _delete(File('${existing.filePath}.part'))) {
        throw FileSystemException('Cannot remove obsolete download part', existing.filePath);
      }
      final item = VodDownloadItem(
        id: id,
        bvid: bvid,
        epId: epId,
        cover: cover,
        cid: cid,
        title: title,
        part: part,
        index: index,
        parts: parts,
        qn: qn,
        fileName: p.basename(target.path),
        filePath: target.path,
        phase: VodDownloadPhase.queued,
        stamp: DateTime.now().millisecondsSinceEpoch,
      );
      // The ask's network wait can outlive the row: a record removed while
      // the fetch was out is not "already in the queue" — that answer would
      // promise a download no tap can produce (the enum's own words for
      // `duplicate`); the ask reports the loss instead. The entry gate above
      // keeps its duplicate for the double tap it answers.
      if (existing != null && !_items.contains(existing)) {
        return (outcome: VodDownloadEnqueue.failed, error: null);
      }
      if (_dropping.contains(id)) return (outcome: VodDownloadEnqueue.failed, error: null);
      if (existing != null) {
        _items[_items.indexOf(existing)] = item;
      } else {
        _items.add(item);
      }
      _generations[id] = Object();
      _taskRevisions[id] = (_taskRevisions[id] ?? 0) + 1;
      _deleteFiles.remove(id);
      _publish();
      await _persist();
      _pump();
      return (outcome: VodDownloadEnqueue.queued, error: null);
    } on Object catch (failure) {
      return (
        outcome: VodDownloadEnqueue.failed,
        // The verdict without its exception wrapper: what a viewer reads is
        // the source's answer, not the class it rode in on.
        error: failure is VodFailure ? failure.message : '$failure',
      );
    } finally {
      _enqueuing.remove(id);
    }
  }

  Future<void> pause(String id) async {
    final item = _items.where((row) => row.id == id).firstOrNull;
    if (item == null || _dropping.contains(id) || _stops[id] == _VodStop.drop) return;
    _taskRevisions[id] = (_taskRevisions[id] ?? 0) + 1;
    _retryTimers.remove(id)?.cancel();
    switch (item.phase) {
      case VodDownloadPhase.running:
        _stops[id] = _VodStop.pause;
        _clients[id]?.close(force: true);
        _cancelResolver(id);
        _replace(item.copyWith(phase: VodDownloadPhase.paused, speed: 0));
        await _persist();
      case VodDownloadPhase.queued:
        _replace(item.copyWith(phase: VodDownloadPhase.paused, speed: 0));
        await _persist();
      case VodDownloadPhase.paused || VodDownloadPhase.done || VodDownloadPhase.failed:
        break;
    }
  }

  /// Resumes a paused task, or retries a failed one — the bytes already
  /// written stay and a range request carries on from there.
  Future<void> resume(String id) async {
    final revision = _taskRevisions[id] = (_taskRevisions[id] ?? 0) + 1;
    final worker = _workers[id];
    if (worker != null) await worker;
    if (_taskRevisions[id] != revision) return;
    final item = _items.where((row) => row.id == id).firstOrNull;
    if (item == null || _dropping.contains(id)) return;
    if (item.phase != VodDownloadPhase.paused && item.phase != VodDownloadPhase.failed) return;
    _retryTimers.remove(id)?.cancel();
    _replace(item.copyWith(phase: VodDownloadPhase.queued, attempts: 0, speed: 0));
    await _persist();
    _pump();
  }

  /// Stops a task and drops its row and its `.part`; a finished task keeps
  /// its file unless [deleteFile] says otherwise.
  Future<void> remove(String id, {bool deleteFile = false}) async {
    final item = _items.where((row) => row.id == id).firstOrNull;
    if (item == null || _dropping.contains(id)) return;
    _taskRevisions[id] = (_taskRevisions[id] ?? 0) + 1;
    final worker = _workers[id];
    if (worker != null || item.phase == VodDownloadPhase.running) {
      final generation = _generations[id];
      _deleteFiles[id] = (_deleteFiles[id] ?? false) || deleteFile;
      _stops[id] = _VodStop.drop;
      _clients[id]?.close(force: true);
      _cancelResolver(id);
      await worker;
      if (generation != null && _isCurrent(id, generation) && _stops.remove(id) == _VodStop.drop) {
        await _drop(item, deleteFile: _deleteFiles[id] ?? false, generation: generation);
      }
      return;
    }
    await _drop(item, deleteFile: deleteFile);
  }

  Future<void> pauseAll() async {
    _queueRevision++;
    var stopped = false;
    for (final item in _items) {
      _taskRevisions[item.id] = (_taskRevisions[item.id] ?? 0) + 1;
      if (_dropping.contains(item.id) || _stops[item.id] == _VodStop.drop) continue;
      _retryTimers.remove(item.id)?.cancel();
      switch (item.phase) {
        case VodDownloadPhase.queued:
          _replace(item.copyWith(phase: VodDownloadPhase.paused));
        case VodDownloadPhase.running:
          _stops[item.id] = _VodStop.pause;
          _clients[item.id]?.close(force: true);
          _cancelResolver(item.id);
          stopped = true;
        case VodDownloadPhase.paused || VodDownloadPhase.done || VodDownloadPhase.failed:
          break;
      }
    }
    await _persist();
    if (stopped) _publish();
  }

  /// Resumes every paused and failed task.
  Future<void> resumeAll() async {
    final queueRevision = _queueRevision;
    final revisions = {for (final item in _items) item.id: _taskRevisions[item.id]};
    final workers = <Future<void>>[];
    for (final item in _items) {
      if (_dropping.contains(item.id) ||
          (item.phase != VodDownloadPhase.paused && item.phase != VodDownloadPhase.failed)) {
        continue;
      }
      final worker = _workers[item.id];
      if (worker != null) workers.add(worker);
    }
    await Future.wait(workers);
    if (queueRevision != _queueRevision) return;
    for (var index = 0; index < _items.length; index++) {
      final item = _items[index];
      if (!_dropping.contains(item.id) &&
          revisions[item.id] == _taskRevisions[item.id] &&
          (item.phase == VodDownloadPhase.paused || item.phase == VodDownloadPhase.failed)) {
        _retryTimers.remove(item.id)?.cancel();
        _items[index] = item.copyWith(phase: VodDownloadPhase.queued, attempts: 0, speed: 0);
      }
    }
    _publish();
    await _persist();
    _pump();
  }

  /// Drops the finished rows; their files stay.
  Future<void> clearFinished() async {
    // A done row's danmaku sidecar may still be writing: dropping the row
    // retires its generation and the write would abort mid-flight, leaving
    // the file without the comments the toggle promised. Wait the writes
    // out first, the way _drop does.
    final sidecars = <Future<void>>[
      for (final item in _items)
        if (item.phase == VodDownloadPhase.done && !_dropping.contains(item.id)) ?_sidecarWrites[item.id],
    ];
    if (sidecars.isNotEmpty) await Future.wait(sidecars);
    // A row that crossed into done while the first wait ran holds a
    // sidecar write of its own: wait it out too, or the generation
    // retirement below aborts it mid-flight (the same promise the first
    // wait keeps). Finished writes leave the map, so the walk settles.
    while (true) {
      final latecomers = <Future<void>>[
        for (final item in _items)
          if (item.phase == VodDownloadPhase.done && !_dropping.contains(item.id)) ?_sidecarWrites[item.id],
      ];
      if (latecomers.isEmpty) break;
      await Future.wait(latecomers);
    }
    for (final item in _items) {
      if (item.phase == VodDownloadPhase.done && !_dropping.contains(item.id)) {
        _generations.remove(item.id);
        _deleteFiles.remove(item.id);
      }
    }
    _items.removeWhere((item) => item.phase == VodDownloadPhase.done && !_dropping.contains(item.id));
    _publish();
    await _persist();
  }

  /// Removes a part file, and a finished task's file when asked.
  Future<void> _drop(VodDownloadItem item, {bool deleteFile = false, Object? generation}) async {
    final id = item.id;
    final token = generation ?? _generations[id];
    if (token == null || !_dropping.add(id)) return;
    try {
      _retryTimers.remove(id)?.cancel();
      final sidecarWrite = _sidecarWrites[id];
      if (sidecarWrite != null) await sidecarWrite;
      if (!await _delete(File('${item.filePath}.part'))) {
        throw FileSystemException('Cannot remove download part', item.filePath);
      }
      if (!_isCurrent(id, token)) return;
      final current = _items.where((row) => row.id == id).firstOrNull;
      // A stop landing between the rename and the done write leaves the
      // finished file on the target path while the row still reads running:
      // the viewer's "remove and delete file" follows the bytes, not the
      // phase label.
      final targetFile = current == null ? null : File(current.filePath);
      if (deleteFile &&
          current != null &&
          targetFile != null &&
          (current.phase == VodDownloadPhase.done || targetFile.existsSync())) {
        if (!await _delete(targetFile)) {
          throw FileSystemException('Cannot remove downloaded video', targetFile.path);
        }
        await deleteDanmakuSidecars(targetFile);
      }
      if (!_isCurrent(id, token)) return;
      _items.removeWhere((row) => row.id == id);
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
      Future.any<T>([operation, cancellation.future.then<T>((_) => throw const _Stopped())]);

  static Future<bool> _delete(File file) async {
    try {
      if (file.existsSync()) await file.delete();
      return true;
    } on FileSystemException {
      return false;
    }
  }

  /// Fills the free lanes with queued tasks, oldest first.
  void _pump() {
    if (!ref.mounted) return;
    final running = _items.where((item) => item.phase == VodDownloadPhase.running).length;
    var lanes = ref.read(vodDownloadSettingsProvider) - running;
    for (final item in _items) {
      if (lanes <= 0) break;
      if (item.phase != VodDownloadPhase.queued || _dropping.contains(item.id)) continue;
      lanes--;
      unawaited(_start(item.id));
    }
  }

  Future<void> _start(String id) async {
    final worker = _run(id);
    _workers[id] = worker;
    try {
      await worker;
    } finally {
      if (identical(_workers[id], worker)) unawaited(_workers.remove(id));
    }
  }

  /// Runs one task to an end: a fresh address, the part file carried on
  /// with a range request, and the row kept in step every quarter second.
  Future<void> _run(String id) async {
    final found = _items.where((row) => row.id == id).firstOrNull;
    if (found == null || found.phase != VodDownloadPhase.queued || _dropping.contains(id)) return;
    final generation = _generations.putIfAbsent(id, Object.new);
    final cancellation = Completer<void>();
    _cancellations[id] = cancellation;
    var item = found.copyWith(phase: VodDownloadPhase.running);
    _replace(item);

    HttpClient? client;
    IOSink? sink;
    Timer? watchdog;
    var received = item.received;
    var stopped = false;
    try {
      final vod = ref.read(vodClientProvider);
      final info = await _waitOrStop(
        item.epId > 0
            ? vod.pgcDownloadPart(episodeId: item.epId, cid: item.cid, qn: item.qn).timeout(_kFetchTimeout)
            : vod.downloadPart(bvid: item.bvid, cid: item.cid, qn: item.qn).timeout(_kFetchTimeout),
        cancellation,
      );
      if (info.format == 'm4s') {
        throw const VodFailure('the download source separated video and audio');
      }
      if (_stops.containsKey(id)) throw const _Stopped();
      // A row kept from the last session can outlive its folder (the viewer
      // moved or deleted it); the run makes room for itself again.
      await Directory(item.filePath).parent.create(recursive: true);
      final scratch = File('${item.filePath}.part');
      final written = scratch.existsSync() ? scratch.lengthSync() : 0;
      // A scratch already at the item's full length is a transfer that
      // finished writing but was paused or killed between the last flush
      // and the rename. Asking for `bytes=<total>-` only earns the
      // bodyless 416, whose handler deletes the scratch: a whole finished
      // download would be thrown away and started from the front. The
      // length match is the best verdict a pre-flight check can give, so
      // rename straight to done instead of exchanging any request.
      if (item.total > 0 && written >= item.total) {
        final target = File(item.filePath);
        await _delete(target);
        if (_stops.containsKey(id)) throw const _Stopped();
        final file = await scratch.rename(target.path);
        item = item.copyWith(received: written, speed: 0, phase: VodDownloadPhase.done);
        _replace(item);
        if (_stops.containsKey(id)) throw const _Stopped();
        await _saveDanmaku(id, file, item.cid, generation);
        return;
      }
      client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
      _clients[id] = client;
      // connectionTimeout only covers the dial: a source that accepts the
      // connection and then goes quiet would hold this lane forever, the
      // row stuck running with no error and no retry. The watchdog closes
      // the socket when no byte has moved for a while; the dead body reads
      // as a failure here and the queue's retry takes it from there. This
      // also covers a server that never finishes sending the headers.
      var lastByte = DateTime.now();
      watchdog = Timer.periodic(const Duration(seconds: 15), (_) {
        if (DateTime.now().difference(lastByte) > const Duration(seconds: 60)) {
          client?.close(force: true);
        }
      });
      final request = await client.getUrl(Uri.parse(info.url));
      for (final entry in info.headers.entries) {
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
        // The part on disk begins past the end of the file this cid serves
        // now: the source re-encodes, and a row kept from the last session asks
        // yesterday's length. Nothing else shrinks that scratch, so every retry
        // heard 416 and the part never finished. It carries no body, so the run
        // cannot write from here either — drop the scratch and fail this
        // attempt once, leaving the next one to start from the front.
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

      sink = scratch.openWrite(mode: resume ? FileMode.append : FileMode.write);
      // The sink's own future reports a failed write; observing it keeps the
      // failure here (the flush and close below surface it again) instead of
      // as an unattributed uncaught error in the zone.
      unawaited(sink.done.catchError((Object _) {}));
      var windowBytes = 0;
      var windowStarted = DateTime.now();
      var speed = 0;
      var lastTick = DateTime.now().millisecondsSinceEpoch;
      await for (final chunk in response) {
        if (_stops.containsKey(id)) {
          stopped = true;
          break;
        }
        lastByte = DateTime.now();
        sink.add(chunk);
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
      await sink.flush();
      await sink.close();
      sink = null;
      if (_stops.containsKey(id)) throw const _Stopped();
      // A stream that ends early with a polite close is not a finished
      // file: the row must not claim done over bytes it never received.
      // The part file stays, so the retry resumes from it instead of
      // shipping a truncated video.
      if (total > 0 && received < total) {
        throw HttpException('transfer ended at $received of $total bytes');
      }
      if (_stops.containsKey(id)) throw const _Stopped();
      final target = File(item.filePath);
      await _delete(target);
      if (_stops.containsKey(id)) throw const _Stopped();
      final file = await scratch.rename(target.path);
      item = item.copyWith(received: received, speed: 0, phase: VodDownloadPhase.done);
      _replace(item);
      if (_stops.containsKey(id)) throw const _Stopped();
      await _saveDanmaku(id, file, item.cid, generation);
    } on Object catch (error) {
      if (_isCurrent(id, generation) && error is! _Stopped && !stopped && !_stops.containsKey(id)) {
        item = item.copyWith(
          received: received,
          speed: 0,
          phase: VodDownloadPhase.failed,
          error: error is VodFailure ? error.message : '$error',
        );
        _replace(item);
        _scheduleRetry(item.id);
      }
    } finally {
      watchdog?.cancel();
      if (identical(_cancellations[id], cancellation)) _cancellations.remove(id);
      client?.close(force: true);
      if (sink != null) {
        try {
          await sink.close();
        } on Object {
          // The socket is gone; the bytes written are already on disk.
        }
      }
      if (client != null && identical(_clients[id], client)) _clients.remove(id);
      if (_isCurrent(id, generation)) {
        final stop = _stops.remove(id);
        if (stop == _VodStop.drop) {
          try {
            await _drop(item, deleteFile: _deleteFiles.remove(id) ?? false, generation: generation);
          } on Object catch (error) {
            if (_isCurrent(id, generation)) {
              _replace(
                item.copyWith(
                  phase: VodDownloadPhase.failed,
                  speed: 0,
                  error: error is VodFailure ? error.message : '$error',
                ),
              );
            }
          }
        } else {
          _deleteFiles.remove(id);
          if (stop == _VodStop.pause && item.phase != VodDownloadPhase.done) {
            item = item.copyWith(received: received, speed: 0, phase: VodDownloadPhase.paused);
            _replace(item);
          }
          await _persist();
        }
      }
      _pump();
    }
  }

  /// Queues a failed row again after the wait the viewer chose, while the
  /// row still has automatic retries left. The budget starts over when the
  /// viewer retries by hand: that is a new instruction, not a continuation.
  void _scheduleRetry(String id) {
    if (!ref.mounted) return;
    final limit = ref.read(vodDownloadRetryProvider);
    if (limit <= 0) return;
    final current = _items.where((row) => row.id == id).firstOrNull;
    if (current == null || current.phase != VodDownloadPhase.failed) return;
    if (current.attempts >= limit) return;
    final delay = Duration(seconds: ref.read(vodDownloadRetryDelayProvider));
    _retryTimers[id]?.cancel();
    _retryTimers[id] = Timer(delay, () {
      _retryTimers.remove(id);
      if (!ref.mounted) return;
      final retry = _items.where((row) => row.id == id).firstOrNull;
      if (retry == null || retry.phase != VodDownloadPhase.failed) return;
      final limit = ref.read(vodDownloadRetryProvider);
      if (retry.attempts >= limit) return;
      _replace(retry.copyWith(phase: VodDownloadPhase.queued, attempts: retry.attempts + 1, speed: 0));
      unawaited(_persist());
      _pump();
    });
    // The failed row was published before the wait began; publish again so
    // its caption can say when the queue will come back for it.
    _publish();
  }

  void _rescheduleRetries() {
    final pending = _retryTimers.keys.toList();
    for (final id in pending) {
      _retryTimers.remove(id)?.cancel();
    }
    pending.forEach(_scheduleRetry);
    // A shrunk or zeroed retry budget cancels waits without scheduling a
    // replacement; publish so the rows' captions stop promising a retry
    // that will never come (hasPendingRetry flipped under a quiet queue).
    _publish();
  }

  /// Whether [id] is waiting out an automatic retry.
  bool hasPendingRetry(String id) => _retryTimers.containsKey(id);

  /// The danmaku sidecars the viewer chose, beside the finished file — a
  /// courtesy, so a miss says nothing about the download itself.
  Future<void> _saveDanmaku(String id, File video, int cid, Object generation) {
    final previous = _sidecarWrites[id] ?? Future<void>.value();
    final write = previous.then((_) => _writeDanmaku(id, video, cid, generation));
    _sidecarWrites[id] = write;
    return write.whenComplete(() {
      if (identical(_sidecarWrites[id], write)) unawaited(_sidecarWrites.remove(id));
    });
  }

  Future<void> _writeDanmaku(String id, File video, int cid, Object generation) async {
    try {
      if (!_isCurrent(id, generation) || _dropping.contains(id) || _stops.containsKey(id)) return;
      if (!ref.read(vodDownloadDanmakuProvider)) return;
      final formats = ref.read(danmakuSaveFormatsProvider);
      if (formats.isEmpty || cid <= 0) return;
      // A courtesy fetch must still be bounded: the run's tail awaits the
      // sidecar write, and `clearFinished` and `_drop` wait on it too — a
      // hang would stall the worker's next task and those two verbs with
      // it. The miss lands in this function's own silent-exit rule.
      final xml = await ref.read(vodClientProvider).danmakuXml(cid).timeout(_kFetchTimeout);
      if (!_isCurrent(id, generation) || _dropping.contains(id) || _stops.containsKey(id)) return;
      await writeDanmakuFiles(video, BilibiliDanmakuXml.decode(xml), formats);
    } on Object {
      // The video stands on its own.
    }
  }

  void _replace(VodDownloadItem item) {
    final index = _items.indexWhere((row) => row.id == item.id);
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
      await StoragePrefs.setString(kVodDownloadsKey, jsonEncode([for (final item in _items) item.toJson()]));
    } on Object catch (error) {
      // A preference; a closed store loses it — but the queue is the
      // viewer's download history, so the loss at least speaks (the
      // recorder settings' write keeps the same line).
      appLog.forCategory('vod.downloads').warning('the download queue failed to persist', fields: {'error': '$error'});
    }
  }

  static List<VodDownloadItem> _readTasks() {
    try {
      final raw = StoragePrefs.getString(kVodDownloadsKey);
      if (raw == null || raw.isEmpty) return const [];
      final json = jsonDecode(raw);
      if (json is! List) return const [];
      return [for (final entry in json) ?_parseRow(entry)];
    } on Object catch (error) {
      // A document-level failure reads as an empty queue — and the run's
      // finally persists on every task's tail, so the emptiness would
      // overwrite this key with no word of why the old one went away. The
      // row-level gate below keeps its own silence; only the file's verdict
      // speaks (iptv_recent's read keeps the same line).
      appLog
          .forCategory('vod.downloads')
          .warning('the download queue unreadable; reading as empty', fields: {'error': '$error'});
      return const [];
    }
  }

  /// A wrong-typed field is this row's fault, not the file's: the row is
  /// skipped and the rest of the queue survives. Letting a row's throw
  /// reach the read's catch-all would read the whole queue as empty — and
  /// the next persist would write that emptiness back over the store.
  static VodDownloadItem? _parseRow(Object? entry) {
    if (entry is! Map) return null;
    try {
      return VodDownloadItem.fromJson(entry.cast<String, Object?>());
    } on Object {
      return null;
    }
  }
}

/// A stop the viewer asked for while the address was being resolved.
final class _Stopped implements Exception {
  const _Stopped();
}

/// The station's download queue.
final vodDownloadsProvider = NotifierProvider<VodDownloadsController, List<VodDownloadItem>>(
  VodDownloadsController.new,
);

/// The task for one part, when the queue has it. [key] is the archive's
/// bvid, or `ep<epId>` for a cinema episode.
VodDownloadItem? vodDownloadOf(List<VodDownloadItem> items, String key, int cid) {
  return items.where((item) => (item.epId > 0 ? 'ep${item.epId}' : item.bvid) == key && item.cid == cid).firstOrNull;
}
