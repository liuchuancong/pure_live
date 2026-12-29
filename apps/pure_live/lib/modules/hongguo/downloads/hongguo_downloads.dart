import 'dart:async' show StreamIterator, Timer, scheduleMicrotask, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:io' show Directory, File, FileMode, FileSystemException, HttpClient, HttpException, IOSink;

import 'package:live_net/live_net.dart' show ClientProfile;
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:path/path.dart' as p;
import 'package:pure_live/app/app.dart' show networkFactoryProvider;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/modules/hongguo/client/hongguo_client.dart' show hongguoClientProvider, hongguoPickRendition;
import 'package:pure_live/modules/hongguo/decoder/hongguo_decoder.dart' show hongguoDecoderLessonsProvider;
import 'package:pure_live/modules/hongguo/official/hongguo_proxy.dart' show HongguoStreamProxy;
import 'package:pure_live/modules/hongguo/settings/hongguo_settings.dart' show HongguoQualityChoice;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'hongguo_downloads.g.dart';

/// The preference the download queue is kept under.
const String kHongguoDownloadsKey = 'hongguo.downloads';

/// The preference the lane count is kept under.
const String _kMaxConcurrent = 'hongguo.download.maxConcurrent';

/// The preference the download quality is kept under.
const String _kDownloadQuality = 'hongguo.download.quality';

/// What a task is doing.
enum HongguoDownloadPhase {
  /// Waiting for a lane.
  queued,

  /// Bytes are moving.
  running,

  /// The viewer stopped it; the `.part` file stays.
  paused,

  /// The last run failed; the error names why.
  failed,

  /// The file is complete and renamed into place.
  done;

  /// Reads the phase from its storage JSON; an unknown name reads as paused,
  /// so a half-written entry still lists and can be resumed.
  static HongguoDownloadPhase fromName(Object? name) =>
      HongguoDownloadPhase.values.firstWhere((phase) => phase.name == name, orElse: () => HongguoDownloadPhase.paused);
}

/// What enqueueing one episode came to.
enum HongguoDownloadEnqueue { queued, duplicate, failed }

/// The outcome of asking the queue for one episode.
typedef HongguoDownloadResult = ({HongguoDownloadEnqueue outcome, String? error});

/// One episode being fetched into the viewer's Videos folder.
///
/// The bytes land in a `.part` file beside the target and the finished file
/// is renamed into place, so a failed download leaves nothing half-written
/// behind. The stream rides the station's local decrypting proxy — the queue
/// keeps its own instance, so closing a player page never pulls a download's
/// stream out from under it.
final class HongguoDownloadItem {
  /// Creates the task.
  const HongguoDownloadItem({
    required this.id,
    required this.seriesId,
    required this.title,
    required this.part,
    required this.index,
    required this.parts,
    required this.maxHeight,
    required this.fileName,
    required this.filePath,
    required this.phase,
    required this.stamp,
    this.cover = '',
    this.received = 0,
    this.total = 0,
    this.speed = 0,
    this.attempts = 0,
    this.servedHeight = 0,
    this.error,
  });

  /// Reads the task from its storage JSON; a task without a phase reads as
  /// paused, so a half-written entry still lists.
  factory HongguoDownloadItem.fromJson(Map<String, Object?> json) {
    return HongguoDownloadItem(
      id: json['id'] as String? ?? '',
      seriesId: json['seriesId'] as String? ?? '',
      cover: json['cover'] as String? ?? '',
      title: json['title'] as String? ?? '',
      part: json['part'] as String? ?? '',
      index: json['index'] as int? ?? 1,
      parts: json['parts'] as int? ?? 1,
      maxHeight: json['maxHeight'] as int? ?? 1080,
      fileName: json['fileName'] as String? ?? '',
      filePath: json['filePath'] as String? ?? '',
      phase: HongguoDownloadPhase.fromName(json['phase']),
      // The stamp reaches DateTime.fromMillisecondsSinceEpoch in the page's
      // build path, so an in-domain read is the reader's job: a stored int
      // outside the DateTime domain would throw there every restart (the
      // reader-side clamp rule the library rows keep).
      stamp: _stampMsOf(json['stamp']),
      received: json['received'] as int? ?? 0,
      total: json['total'] as int? ?? 0,
      speed: json['speed'] as int? ?? 0,
      attempts: json['attempts'] as int? ?? 0,
      servedHeight: json['servedHeight'] as int? ?? 0,
      error: json['error'] as String?,
    );
  }

  /// The stored stamp clamped into the DateTime milliseconds domain — the
  /// row captions build DateTimes from it, and a bad value must cost its
  /// own clock, not the page's build.
  static int _stampMsOf(Object? raw) {
    final value = raw is int ? raw : (raw is num && raw.isFinite ? raw.toInt() : 0);
    const kMsDomain = 8640000000000000; // DateTime's own edge, ±this many ms.
    return value.clamp(-kMsDomain, kMsDomain);
  }

  /// The episode's vid — the queue's key.
  final String id;

  /// The series' poster: the manager previews the drama it downloaded rather
  /// than a file name. Empty on tasks queued before it was kept.
  final String cover;

  /// The series the episode belongs to, for the player page's lookup.
  final String seriesId;

  /// The series' name, the visible row title's root.
  final String title;

  /// The episode's own name.
  final String part;

  /// The episode's 1-based place in the series.
  final int index;

  /// How many episodes the series lists.
  final int parts;

  /// The tallest rendition the run may pick.
  final int maxHeight;

  /// The name the finished file carries.
  final String fileName;

  /// Where the finished file lands; the `.part` sits beside it.
  final String filePath;

  /// What the task is doing.
  final HongguoDownloadPhase phase;

  /// When the task was enqueued or finished, in epoch milliseconds.
  final int stamp;

  /// The bytes already written.
  final int received;

  /// The bytes the whole file counts, when the source said.
  final int total;

  /// The smoothed bytes-per-second of the moving task.
  final int speed;

  /// How many automatic retries this row has used since the viewer queued it
  /// (or retried it by hand, which starts the budget again).
  final int attempts;

  /// The height the picked rendition carries, once the run has picked one;
  /// zero before that, or when the platform named no height.
  ///
  /// [maxHeight] is only what the viewer asked for as a ceiling: an anonymous
  /// session is served the website's own copy at 360, and a row that kept
  /// printing the ceiling would claim a picture it never downloaded.
  final int servedHeight;

  /// The failure's words, on a failed task.
  final String? error;

  /// The finished fraction, or null while the total is unknown.
  double? get progress => total > 0 ? (received / total).clamp(0.0, 1.0) : null;

  /// Returns this task with the given fields replaced.
  ///
  /// [filePath] and [fileName] move together: a row whose file was merged into
  /// another folder names the new place and the new file in one write, so no
  /// reader can catch it with one half moved. Unlike the other fields, leaving
  /// them out keeps what the row already had — [error] is the one field this
  /// copy always takes from the caller, so pass it through when you mean to
  /// keep it.
  HongguoDownloadItem copyWith({
    int? received,
    int? total,
    int? speed,
    int? attempts,
    int? servedHeight,
    HongguoDownloadPhase? phase,
    String? error,
    String? filePath,
    String? fileName,
  }) {
    return HongguoDownloadItem(
      id: id,
      seriesId: seriesId,
      // Not a copy parameter: the picture the queue kept at enqueue time
      // belongs to the row, and a progress write used to drop it — every
      // paused, retried or measured row lost its poster, and with it the list
      // header's picture.
      cover: cover,
      title: title,
      part: part,
      index: index,
      parts: parts,
      maxHeight: maxHeight,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      phase: phase ?? this.phase,
      stamp: stamp,
      received: received ?? this.received,
      total: total ?? this.total,
      speed: speed ?? this.speed,
      attempts: attempts ?? this.attempts,
      servedHeight: servedHeight ?? this.servedHeight,
      error: error,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'seriesId': seriesId,
    'cover': cover,
    'title': title,
    'part': part,
    'index': index,
    'parts': parts,
    'maxHeight': maxHeight,
    'fileName': fileName,
    'filePath': filePath,
    'phase': phase.name,
    'stamp': stamp,
    'received': received,
    'total': total,
    'speed': speed,
    'attempts': attempts,
    if (servedHeight > 0) 'servedHeight': servedHeight,
    if (error != null) 'error': error,
  };
}

/// How many lanes the queue runs at once.
@Riverpod(keepAlive: true, name: 'hongguoDownloadSettingsProvider')
final class HongguoDownloadSettingsController extends _$HongguoDownloadSettingsController {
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

/// The most automatic retries a failed run gives itself; zero is off.
const String _kRetryAttempts = 'hongguo.download.retryAttempts';

/// Seconds between two automatic retries.
const String _kRetryDelay = 'hongguo.download.retryDelaySeconds';

/// How many times a failed download retries itself.
@Riverpod(keepAlive: true, name: 'hongguoDownloadRetryProvider')
final class HongguoDownloadRetryController extends _$HongguoDownloadRetryController {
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

/// The wait between two automatic retries, in seconds.
@Riverpod(keepAlive: true, name: 'hongguoDownloadRetryDelayProvider')
final class HongguoDownloadRetryDelayController extends _$HongguoDownloadRetryDelayController {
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

/// The rendition tier a download picks, its own choice so the viewer can
/// save a series in a different tier than they watch it in.
@Riverpod(keepAlive: true, name: 'hongguoDownloadQualityProvider')
final class HongguoDownloadQualityController extends _$HongguoDownloadQualityController {
  @override
  HongguoQualityChoice build() {
    try {
      final stored = StoragePrefs.getString(_kDownloadQuality);
      for (final choice in HongguoQualityChoice.values) {
        if (choice.name == stored) return choice;
      }
    } on Object {
      // A closed store falls back to the best tier.
    }
    return HongguoQualityChoice.best;
  }

  /// Chooses [choice] and keeps it for the next download.
  void select(HongguoQualityChoice choice) {
    if (choice == state) return;
    state = choice;
    try {
      unawaited(StoragePrefs.setString(_kDownloadQuality, choice.name).catchError((Object _) => false));
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The download queue's own decrypting proxy — the player's is separate, so
/// a closed player page never pulls a download's stream out from under it.
@Riverpod(keepAlive: true)
HongguoStreamProxy hongguoDownloadProxy(Ref ref) {
  final proxy = HongguoStreamProxy(http: ref.watch(networkFactoryProvider).create(profile: ClientProfile.api));
  ref.onDispose(proxy.close);
  return proxy;
}

/// Why a running task was told to stop.
enum _HongguoStop { pause, drop }

/// Thrown when a stopped run unwinds; the finally block does the bookkeeping.
final class _Stopped implements Exception {
  const _Stopped();
}

final class _MergeCancelled implements Exception {
  const _MergeCancelled();
}

/// The station's download queue: the rows kept for the next run, and the
/// lanes that fetch them.
///
/// Every run — a start, a resume, a retry — asks the platform's ladder again
/// and registers the picked rendition on the queue's own proxy, because the
/// CDN's addresses are short-lived. The proxy answers plain mp4 in at most
/// eight mebibytes a response, so the run keeps asking with a range for what
/// is left until the file is whole. What was written stays in a `.part` file
/// and the next run carries on from there.
@Riverpod(keepAlive: true, name: 'hongguoDownloadsProvider')
final class HongguoDownloadsController extends _$HongguoDownloadsController {
  final List<HongguoDownloadItem> _items = [];
  final Map<String, HttpClient> _clients = {};
  final Map<String, _HongguoStop> _stops = {};
  final Map<String, Timer> _retryTimers = {};
  final Map<String, Object> _generations = {};
  final Map<String, bool> _deleteFiles = {};
  final Set<String> _dropping = {};
  final Set<String> _pendingDrops = {};
  final Set<String> _enqueuing = {};
  Future<void> _mergeQueue = Future<void>.value();

  @override
  List<HongguoDownloadItem> build() {
    _items
      ..clear()
      ..addAll(_readTasks());
    _generations
      ..clear()
      ..addAll({for (final item in _items) item.id: Object()});
    _deleteFiles.clear();
    _dropping.clear();
    _pendingDrops.clear();
    // Stop markers name runs of past generations, and a rebuilt generation
    // table has already stranded every one of them; a survivor here would
    // drop a future re-download of the same episode the moment it starts —
    // the same reset the huya queue's rebuild carries.
    _stops.clear();
    _enqueuing.clear();
    // A run the previous session left mid-flight keeps its bytes, paused.
    for (var index = 0; index < _items.length; index++) {
      if (_items[index].phase == HongguoDownloadPhase.running) {
        _items[index] = _items[index].copyWith(phase: HongguoDownloadPhase.paused, speed: 0);
      }
    }
    ref.listen(hongguoDownloadSettingsProvider, (_, _) => _pump());
    ref.listen(hongguoDownloadRetryProvider, (_, _) => _rescheduleRetries());
    ref.listen(hongguoDownloadRetryDelayProvider, (_, _) => _rescheduleRetries());
    ref.onDispose(() {
      for (final timer in _retryTimers.values) {
        timer.cancel();
      }
      _retryTimers.clear();
      for (final client in _clients.values) {
        client.close(force: true);
      }
      _clients.clear();
    });
    scheduleMicrotask(_pump);
    return List.unmodifiable(_items);
  }

  /// Adds one episode to the queue; the file name and its place are fixed
  /// here so a resume and its `.part` find each other after a restart.
  Future<HongguoDownloadResult> download({
    required String vid,
    required String seriesId,
    required String title,
    required String part,
    required int index,
    required int parts,
    required int maxHeight,
    String cover = '',
  }) async {
    final existing = _items.where((item) => item.id == vid).firstOrNull;
    if (_enqueuing.contains(vid) ||
        _pendingDrops.contains(vid) ||
        _dropping.contains(vid) ||
        (existing != null && existing.phase != HongguoDownloadPhase.failed)) {
      return (outcome: HongguoDownloadEnqueue.duplicate, error: null);
    }
    _enqueuing.add(vid);
    try {
      final directory = ref.read(appPathsProvider).shortDramas;
      // Made here rather than trusted to boot: the folder row can name a path
      // that does not exist yet, and a missing directory fails the first
      // write inside the sink instead of failing the enqueue honestly.
      await directory.create(recursive: true);
      final name = hongguoDownloadFileName(title: title, part: part, index: index, parts: parts);
      // A re-queued failed row keeps the name its earlier run fixed: the
      // free-name walk would see that run's leftover `.part` and jump the
      // target to `EP3_2.mp4`, renaming the row mid-story and orphaning
      // the part it just walked away from — the huya queue's same-target
      // reuse. A row whose stored name no longer matches (the plain name
      // has been taken by another file since) falls back to the free walk
      // and clears the obsolete part first, so its bytes never linger.
      final sameTarget = existing != null && existing.fileName == name;
      final target = sameTarget ? File(existing.filePath) : hongguoFreeDownloadFile(directory, name);
      if (!sameTarget && existing != null && !await _delete(File('${existing.filePath}.part'))) {
        throw FileSystemException('Cannot remove obsolete download part', existing.filePath);
      }
      final item = HongguoDownloadItem(
        id: vid,
        seriesId: seriesId,
        cover: cover,
        title: title,
        part: part,
        index: index,
        parts: parts,
        maxHeight: maxHeight,
        fileName: p.basename(target.path),
        filePath: target.path,
        phase: HongguoDownloadPhase.queued,
        stamp: DateTime.now().millisecondsSinceEpoch,
      );
      if (_dropping.contains(vid) || _pendingDrops.contains(vid)) {
        return (outcome: HongguoDownloadEnqueue.duplicate, error: null);
      }
      // The row may have been replaced while the create ran (a retry timer
      // or a resume swaps failed rows out); look it up again by id — a stale
      // identity would make indexOf miss and turn this enqueue into a bogus
      // "failed" verdict.
      final at = _items.indexWhere((row) => row.id == vid);
      if (at >= 0) {
        _items[at] = item;
      } else {
        _items.add(item);
      }
      _generations[vid] = Object();
      _deleteFiles.remove(vid);
      _publish();
      await _persist();
      _pump();
      return (outcome: HongguoDownloadEnqueue.queued, error: null);
    } on Object catch (failure) {
      appLog.forCategory('hongguo.download').warning('download step failed', fields: {'error': '$failure'});
      return (outcome: HongguoDownloadEnqueue.failed, error: '$failure');
    } finally {
      _enqueuing.remove(vid);
    }
  }

  /// Re-downloads a finished row whose file was cleaned off disk: `download`
  /// treats an existing `done` row as a duplicate, so the stale record leaves
  /// first (its `.part` or absent file is not deleted) and the episode queues
  /// fresh with its original naming and ceiling.
  Future<HongguoDownloadResult> redownload(HongguoDownloadItem task) async {
    await remove(task.id);
    return await download(
      vid: task.id,
      seriesId: task.seriesId,
      title: task.title,
      part: task.part,
      index: task.index,
      parts: task.parts,
      maxHeight: task.maxHeight,
      cover: task.cover,
    );
  }

  Future<void> pause(String id) async {
    final item = _items.where((row) => row.id == id).firstOrNull;
    if (item == null || _dropping.contains(id) || _pendingDrops.contains(id) || _stops[id] == _HongguoStop.drop) {
      return;
    }
    // A cancelled automatic retry must stop being advertised too: the same
    // rule the settings reschedule follows. The Timer itself dies with the
    // removal — a removed-but-live timer would fire anyway and walk the
    // failed row back to queued under the user's pause.
    final retry = _retryTimers.remove(id);
    retry?.cancel();
    if (retry != null) _publish();
    switch (item.phase) {
      case HongguoDownloadPhase.running:
        _stops[id] = _HongguoStop.pause;
        _clients[id]?.close(force: true);
      case HongguoDownloadPhase.queued:
        _replace(item.copyWith(phase: HongguoDownloadPhase.paused, speed: 0));
        await _persist();
      case HongguoDownloadPhase.paused || HongguoDownloadPhase.done || HongguoDownloadPhase.failed:
        break;
    }
  }

  /// Resumes a paused task, or retries a failed one — the bytes already
  /// written stay and a range request carries on from there.
  Future<void> resume(String id) async {
    final item = _items.where((row) => row.id == id).firstOrNull;
    if (item == null || _dropping.contains(id) || _pendingDrops.contains(id)) return;
    if (item.phase != HongguoDownloadPhase.paused && item.phase != HongguoDownloadPhase.failed) return;
    _retryTimers.remove(id)?.cancel();
    // A new run of the same row is a new generation (the `download` entry's
    // same step): a pause run that is still unwinding — its row already
    // reads paused while its `finally` sits under an await — must not have
    // its cleanup eat the fresh run's stop marker or client registration.
    _generations[id] = Object();
    _replace(item.copyWith(phase: HongguoDownloadPhase.queued, attempts: 0, speed: 0));
    await _persist();
    _pump();
  }

  /// Stops a task and drops its row and its `.part`; a finished task keeps
  /// its file unless [deleteFile] says otherwise.
  Future<void> remove(String id, {bool deleteFile = false}) async {
    final item = _items.where((row) => row.id == id).firstOrNull;
    if (item == null || _dropping.contains(id) || _pendingDrops.contains(id)) return;
    if (item.phase == HongguoDownloadPhase.running) {
      _deleteFiles[id] = (_deleteFiles[id] ?? false) || deleteFile;
      _stops[id] = _HongguoStop.drop;
      _clients[id]?.close(force: true);
      return;
    }
    _pendingDrops.add(id);
    try {
      await _mergeQueue;
      final current = _items.where((row) => row.id == id).firstOrNull;
      if (current != null) await _drop(current, deleteFile: deleteFile);
    } finally {
      _pendingDrops.remove(id);
    }
  }

  Future<void> pauseAll() async {
    var stopped = false;
    var retryCancelled = false;
    for (final item in _items) {
      if (_dropping.contains(item.id) || _pendingDrops.contains(item.id) || _stops[item.id] == _HongguoStop.drop) {
        continue;
      }
      final retry = _retryTimers.remove(item.id);
      if (retry != null) {
        retry.cancel();
        retryCancelled = true;
      }
      switch (item.phase) {
        case HongguoDownloadPhase.queued:
          _replace(item.copyWith(phase: HongguoDownloadPhase.paused));
        case HongguoDownloadPhase.running:
          _stops[item.id] = _HongguoStop.pause;
          _clients[item.id]?.close(force: true);
          stopped = true;
        case HongguoDownloadPhase.paused || HongguoDownloadPhase.done || HongguoDownloadPhase.failed:
          break;
      }
    }
    if (retryCancelled) _publish();
    await _persist();
    if (stopped) _publish();
  }

  /// Resumes every paused and failed task.
  Future<void> resumeAll() async {
    for (var index = 0; index < _items.length; index++) {
      final item = _items[index];
      if (!_dropping.contains(item.id) &&
          !_pendingDrops.contains(item.id) &&
          (item.phase == HongguoDownloadPhase.paused || item.phase == HongguoDownloadPhase.failed)) {
        _retryTimers.remove(item.id)?.cancel();
        _items[index] = item.copyWith(phase: HongguoDownloadPhase.queued, attempts: 0, speed: 0);
      }
    }
    _publish();
    await _persist();
    _pump();
  }

  /// Drops the finished rows; their files stay.
  Future<void> clearFinished() async {
    await _mergeQueue;
    for (final item in _items) {
      if (item.phase == HongguoDownloadPhase.done && !_dropping.contains(item.id) && !_pendingDrops.contains(item.id)) {
        _generations.remove(item.id);
        _deleteFiles.remove(item.id);
      }
    }
    _items.removeWhere(
      (item) =>
          item.phase == HongguoDownloadPhase.done && !_dropping.contains(item.id) && !_pendingDrops.contains(item.id),
    );
    _publish();
    await _persist();
  }

  /// The finished episodes this queue holds whose file sits outside the folder
  /// the viewer uses for them now — what the shared 视频 folder kept before the
  /// dramas got one of their own.
  ///
  /// Only a row that finished and still names an existing file outside that
  /// folder counts. A transfer owed bytes is never a candidate: its `.part`
  /// lives beside where it is writing, and moving it mid-run would leave the
  /// writer appending to a file that is no longer there.
  List<HongguoDownloadItem> stranded() {
    final into = ref.read(appPathsProvider).shortDramas.path;
    return [
      for (final item in _items)
        if (item.phase == HongguoDownloadPhase.done && File(item.filePath).existsSync() && !_under(item.filePath, into))
          item,
    ];
  }

  /// Brings the finished rows in [stranded] under the folder the viewer uses
  /// for dramas, and rewrites each row to the place its file landed.
  ///
  /// A verified temporary copy is renamed into a free final name before the
  /// source is let go. Queue deletions wait for the whole merge, so a row cannot
  /// be removed while its new path is being committed.
  Future<({int moved, int failed})> mergeStranded(
    List<HongguoDownloadItem> stranded, {
    void Function(int done, int total, String name)? onProgress,
    bool Function()? cancelled,
  }) {
    final result = _mergeQueue.then((_) => _mergeStranded(stranded, onProgress: onProgress, cancelled: cancelled));
    _mergeQueue = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<({int moved, int failed})> _mergeStranded(
    List<HongguoDownloadItem> stranded, {
    void Function(int done, int total, String name)? onProgress,
    bool Function()? cancelled,
  }) async {
    final into = ref.read(appPathsProvider).shortDramas;
    await into.create(recursive: true);
    var moved = 0;
    var failed = 0;
    for (var index = 0; index < stranded.length; index++) {
      if (cancelled != null && cancelled()) break;
      final item = stranded[index];
      final generation = _generations[item.id];
      // A row removed or replaced while this run was going no longer owns this
      // move; its old file must not rewrite the newer task's path.
      if (generation == null ||
          !_isCurrent(item.id, generation) ||
          _dropping.contains(item.id) ||
          _pendingDrops.contains(item.id)) {
        continue;
      }
      final name = p.basename(item.filePath);
      onProgress?.call(index, stranded.length, name);
      File? temporary;
      try {
        if (cancelled != null && cancelled()) break;
        final source = File(item.filePath);
        temporary = await _mergeTemporary(into, name);
        await _copyMergeSource(source, temporary, cancelled);
        if (cancelled != null && cancelled()) throw const _MergeCancelled();
        if (!await _sameFileContents(source, temporary)) {
          throw const FileSystemException('The merged copy does not match the source');
        }
        if (!_isCurrent(item.id, generation) || _dropping.contains(item.id)) continue;
        final target = await _commitMergeTemporary(temporary, into, name);
        temporary = null;
        if (!_isCurrent(item.id, generation) || _dropping.contains(item.id)) {
          if (_deleteFiles[item.id] == true && !await _delete(target)) failed++;
          continue;
        }
        _replace(item.copyWith(filePath: target.path, fileName: p.basename(target.path), error: item.error));
        // The new path must be durable before the only old copy is removed.
        await _persist(throwOnFailure: true);
        if (!await _delete(source)) {
          appLog
              .forCategory('hongguo.download')
              .warning('merged source could not be removed', fields: {'path': source.path});
          failed++;
          continue;
        }
        moved++;
      } on _MergeCancelled {
        break;
      } on Object catch (failure) {
        // Before commit the source and row are untouched; after a persistence
        // failure both copies remain so a restart still has a valid source.
        // The count alone would leave a disk-full invisible — the source
        // delete above logs its own failure, so the copy path does too.
        appLog.forCategory('hongguo.download').warning('merge failed', fields: {'error': '$failure'});
        failed++;
      } finally {
        if (temporary != null) await _delete(temporary);
      }
    }
    onProgress?.call(stranded.length, stranded.length, '');
    return (moved: moved, failed: failed);
  }

  static Future<File> _mergeTemporary(Directory into, String name) async {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    for (var index = 0; ; index++) {
      final file = File(p.join(into.path, '.${p.basenameWithoutExtension(name)}_${stamp}_$index.merge-part'));
      try {
        await file.create(exclusive: true);
        return file;
      } on FileSystemException {
        if (!file.existsSync()) rethrow;
        // A stale temporary with the same stamp gets the next suffix.
      }
    }
  }

  static Future<void> _copyMergeSource(File source, File temporary, bool Function()? cancelled) async {
    final sink = temporary.openWrite();
    try {
      await for (final chunk in source.openRead()) {
        if (cancelled != null && cancelled()) throw const _MergeCancelled();
        sink.add(chunk);
      }
      await sink.flush();
      await sink.close();
    } on Object {
      try {
        await sink.close();
      } on Object {
        // The temporary file is removed by the merge's finally block.
      }
      rethrow;
    }
  }

  static Future<bool> _sameFileContents(File first, File second) async {
    if (await first.length() != await second.length()) return false;
    final left = StreamIterator(first.openRead());
    final right = StreamIterator(second.openRead());
    try {
      while (await left.moveNext()) {
        final chunk = left.current;
        if (!await right.moveNext() || right.current.length != chunk.length) return false;
        final other = right.current;
        for (var index = 0; index < chunk.length; index++) {
          if (chunk[index] != other[index]) return false;
        }
      }
      return !await right.moveNext();
    } finally {
      await left.cancel();
      await right.cancel();
    }
  }

  static Future<File> _commitMergeTemporary(File temporary, Directory into, String name) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final target = hongguoFreeDownloadFile(into, name);
      try {
        await temporary.rename(target.path);
        return target;
      } on FileSystemException {
        if (!target.existsSync()) rethrow;
      }
    }
    throw const FileSystemException('Cannot choose a free merged file name');
  }

  /// Whether [path] sits under [folder] — the test that decides a row is
  /// already home and needs no moving. Windows compares case-insensitively:
  /// NTFS folds case and package:path's Windows style does too, so a root
  /// re-picked with a different spelling of the same folder must not read
  /// as moved and strand every row already under it.
  static bool _under(String path, String folder) {
    final normalised = p.split(p.normalize(path)).join('/');
    final base = p.split(p.normalize(folder)).join('/');
    final windows = path.contains(r'\');
    final left = windows ? normalised.toLowerCase() : normalised;
    final right = windows ? base.toLowerCase() : base;
    return left == right || left.startsWith('$right/');
  }

  /// Removes a part file, and a finished task's file when asked.
  Future<void> _drop(HongguoDownloadItem item, {bool deleteFile = false, Object? generation}) async {
    await _mergeQueue;
    final id = item.id;
    final token = generation ?? _generations[id];
    if (token == null || !_dropping.add(id)) return;
    try {
      _retryTimers.remove(id)?.cancel();
      if (!await _delete(File('${item.filePath}.part'))) {
        throw FileSystemException('Cannot remove download part', item.filePath);
      }
      if (!_isCurrent(id, token)) return;
      final current = _items.where((row) => row.id == id).firstOrNull;
      if (deleteFile && current?.phase == HongguoDownloadPhase.done && !await _delete(File(current!.filePath))) {
        throw FileSystemException('Cannot remove downloaded video', current.filePath);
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

  static Future<bool> _delete(File file) async {
    try {
      if (file.existsSync()) await file.delete();
      return true;
    } on FileSystemException {
      return false;
    }
  }

  /// The length of the file [proxyUrl] serves right now, read from an ask for
  /// its first byte; 0 when the answer names none.
  static Future<int> _servingSize(HttpClient client, String proxyUrl) async {
    try {
      final request = await client.getUrl(Uri.parse(proxyUrl));
      request.headers.set('range', 'bytes=0-0');
      final response = await request.close();
      final contentRange = response.headers.value('content-range') ?? '';
      await response.drain<void>();
      final match = RegExp(r'bytes \d+-\d+/(\d+)').firstMatch(contentRange);
      return match == null ? 0 : int.tryParse(match.group(1) ?? '') ?? 0;
    } on Object {
      // A guard, not a requirement: when the head ask itself fails the run
      // proceeds on the resume it would have used before this check existed.
      return 0;
    }
  }

  /// Fills the free lanes with queued tasks, oldest first.
  void _pump() {
    if (!ref.mounted) return;
    var lanes = ref.read(hongguoDownloadSettingsProvider);
    for (final item in _items) {
      if (item.phase == HongguoDownloadPhase.running) lanes--;
    }
    for (final item in _items) {
      if (lanes <= 0) break;
      if (item.phase != HongguoDownloadPhase.queued || _dropping.contains(item.id) || _pendingDrops.contains(item.id)) {
        continue;
      }
      lanes--;
      unawaited(_run(item.id));
    }
  }

  /// Runs one task to an end: a fresh ladder and proxy registration, the
  /// part file carried on with range requests, and the row kept in step
  /// every quarter second.
  Future<void> _run(String id) async {
    final found = _items.where((row) => row.id == id).firstOrNull;
    if (found == null ||
        found.phase != HongguoDownloadPhase.queued ||
        _dropping.contains(id) ||
        _pendingDrops.contains(id)) {
      return;
    }
    final generation = _generations.putIfAbsent(id, Object.new);
    var item = found.copyWith(phase: HongguoDownloadPhase.running);
    _replace(item);

    HttpClient? client;
    IOSink? sink;
    Timer? watchdog;
    var received = item.received;
    var stopped = false;
    var proxyUrl = '';
    try {
      final ladder = await ref.read(hongguoClientProvider).playbackLadder(item.id);
      if (_stops.containsKey(id)) throw const _Stopped();
      final rendition = hongguoPickRendition(
        ladder,
        item.maxHeight,
        learnedFailures: ref.read(hongguoDecoderLessonsProvider),
      );
      // From here the row names the height that actually came down: the cap is
      // what the viewer asked for, and an anonymous session is served the
      // website's own 360 copy under a 1080 cap.
      if (rendition.quality > 0 && rendition.quality != item.servedHeight) {
        item = item.copyWith(servedHeight: rendition.quality);
        _replace(item);
      }
      proxyUrl = await ref.read(hongguoDownloadProxyProvider).register(rendition);
      // A row kept from the last session can outlive its folder; the run
      // makes room for itself again.
      await Directory(item.filePath).parent.create(recursive: true);
      final scratch = File('${item.filePath}.part');
      var written = scratch.existsSync() ? scratch.lengthSync() : 0;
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
      // One byte at the head names the file being served now. A scratch kept
      // from an earlier session can be as long as that file or longer: the same
      // episode changes hands between runs (an anonymous one is served the
      // website's own copy, a signed-in one the model's rendition), and a run
      // killed exactly on the seam leaves a scratch the size of the whole file.
      // A window asked past the end is then answered 416 for as long as the
      // scratch stays, because nothing else shrinks it — the row would fail on
      // every retry. Take the file again from its front instead.
      if (written > 0) {
        final serving = await _servingSize(client, proxyUrl);
        if (serving > 0 && written >= serving) {
          await scratch.delete();
          written = 0;
        }
      }
      received = written;
      // The proxy answers at most eight mebibytes a response and names the
      // whole file in its Content-Range, so the run keeps asking for what
      // is left until every byte is home.
      var windowBytes = 0;
      var windowStarted = DateTime.now();
      var speed = 0;
      var lastTick = DateTime.now().millisecondsSinceEpoch;
      var total = 0;
      IOSink? responseSink;
      while (!stopped) {
        final request = await client.getUrl(Uri.parse(proxyUrl));
        if (received > 0) request.headers.set('range', 'bytes=$received-');
        final response = await request.close();
        if (received > 0 && response.statusCode == 416) {
          await response.drain<void>();
          await responseSink?.close();
          responseSink = null;
          sink = null;
          await scratch.delete();
          received = 0;
          throw const HttpException('HTTP 416');
        }
        final transfer = hongguoDownloadTransfer(
          written: received,
          statusCode: response.statusCode,
          contentRange: response.headers.value('content-range') ?? '',
          contentLength: response.contentLength,
        );
        if (!transfer.append) {
          await responseSink?.close();
          responseSink = null;
          sink = null;
          // A fresh run lands here on the file's first window: the proxy
          // answers a range-less ask for a whole small file with 200, and
          // the scratch has not been opened yet — deleting a missing file
          // throws and fails every retry of the task. The other resets sit
          // behind guards that prove the file exists.
          await _delete(scratch);
          received = 0;
        }
        total = transfer.total;
        responseSink ??= scratch.openWrite(mode: transfer.append ? FileMode.append : FileMode.write);
        sink = responseSink;
        // The sink's own future reports a failed write; observing it keeps the
        // failure here instead of as an unattributed uncaught error.
        unawaited(sink.done.catchError((Object _) {}));
        item = item.copyWith(received: received, total: total);
        _replace(item);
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
        if (stopped) break;
        if (total <= 0 || received >= total) break;
      }
      if (_stops.containsKey(id)) throw const _Stopped();
      final completedSink = sink;
      if (completedSink == null) throw const HttpException('download produced no response');
      await completedSink.flush();
      await completedSink.close();
      sink = null;
      if (_stops.containsKey(id)) throw const _Stopped();
      if (total > 0 && received < total) {
        throw HttpException('the stream ended ${total - received} bytes short');
      }
      if (_stops.containsKey(id)) throw const _Stopped();
      final target = File(item.filePath);
      await _delete(target);
      if (_stops.containsKey(id)) throw const _Stopped();
      await scratch.rename(target.path);
      item = item.copyWith(received: received, speed: 0, phase: HongguoDownloadPhase.done);
      _replace(item);
      if (_stops.containsKey(id)) throw const _Stopped();
    } on Object catch (error) {
      if (_isCurrent(id, generation) && error is! _Stopped && !stopped) {
        appLog.forCategory('hongguo.download').error('download write failed', fields: {'error': '$error'});
        item = item.copyWith(received: received, speed: 0, phase: HongguoDownloadPhase.failed, error: '$error');
        _replace(item);
        _scheduleRetry(item.id);
      }
    } finally {
      watchdog?.cancel();
      client?.close(force: true);
      if (sink != null) {
        try {
          await sink.close();
        } on Object {
          // The socket is gone; the bytes written are already on disk.
        }
      }
      if (proxyUrl.isNotEmpty) {
        try {
          ref.read(hongguoDownloadProxyProvider).forget(proxyUrl);
        } on Object {
          // The proxy's entries end with its own lifetime anyway.
        }
      }
      if (_isCurrent(id, generation)) {
        _clients.remove(id);
        final stop = _stops.remove(id);
        if (stop == _HongguoStop.drop) {
          try {
            await _drop(item, deleteFile: _deleteFiles.remove(id) ?? false, generation: generation);
          } on Object catch (error) {
            if (_isCurrent(id, generation)) {
              _replace(item.copyWith(phase: HongguoDownloadPhase.failed, speed: 0, error: '$error'));
            }
          }
        } else {
          _deleteFiles.remove(id);
          if (stop == _HongguoStop.pause && item.phase != HongguoDownloadPhase.done) {
            if (item.phase == HongguoDownloadPhase.failed) {
              // The failure landed as the pause did: the row keeps saying why
              // it stopped — a paused caption would wipe the error — and the
              // pause is what stands, so the automatic retry stands down; a
              // hand resume is the way back. A cancelled wait must also stop
              // being advertised, or the caption keeps counting down to a
              // retry that is never coming — and the timer dies with the
              // removal, or it fires anyway and undoes the pause (the
              // `pause` entry's same step).
              final retry = _retryTimers.remove(id);
              retry?.cancel();
              if (retry != null) _publish();
            } else {
              item = item.copyWith(received: received, speed: 0, phase: HongguoDownloadPhase.paused);
              _replace(item);
            }
          }
          await _persist();
        }
        _pump();
      }
    }
  }

  /// Queues a failed row again after the wait the viewer chose, while the
  /// row still has automatic retries left. A hand retry starts the budget
  /// over: that is a new instruction, not a continuation.
  void _scheduleRetry(String id) {
    // Reached from the run's error unwind too; a container that died there
    // must not turn the retry arming into an UnmountedRefException.
    if (!ref.mounted) return;
    final limit = ref.read(hongguoDownloadRetryProvider);
    if (limit <= 0) return;
    final current = _items.where((row) => row.id == id).firstOrNull;
    if (current == null || current.phase != HongguoDownloadPhase.failed) return;
    if (current.attempts >= limit) return;
    final delay = Duration(seconds: ref.read(hongguoDownloadRetryDelayProvider));
    _retryTimers[id]?.cancel();
    _retryTimers[id] = Timer(delay, () {
      _retryTimers.remove(id);
      if (!ref.mounted) return;
      final retry = _items.where((row) => row.id == id).firstOrNull;
      if (retry == null || retry.phase != HongguoDownloadPhase.failed) return;
      final limit = ref.read(hongguoDownloadRetryProvider);
      if (retry.attempts >= limit) return;
      _replace(retry.copyWith(phase: HongguoDownloadPhase.queued, attempts: retry.attempts + 1, speed: 0));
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
    if (pending.isNotEmpty) _publish();
  }

  /// Whether [id] is waiting out an automatic retry.
  bool hasPendingRetry(String id) => _retryTimers.containsKey(id);

  void _replace(HongguoDownloadItem item) {
    final index = _items.indexWhere((row) => row.id == item.id);
    if (index < 0) return;
    _items[index] = item;
    _publish();
  }

  void _publish() {
    if (!ref.mounted) return;
    state = List.unmodifiable(_items);
  }

  Future<void> _persist({bool throwOnFailure = false}) async {
    try {
      await StoragePrefs.setString(kHongguoDownloadsKey, jsonEncode([for (final item in _items) item.toJson()]));
    } on Object catch (error) {
      if (throwOnFailure) rethrow;
      // A preference; a closed store loses it — but the queue carries the
      // viewers' progress and file paths, so the loss at least speaks (the
      // vod queue's persist keeps the same line).
      appLog
          .forCategory('hongguo.download')
          .warning('the download queue failed to persist', fields: {'error': '$error'});
    }
  }

  static List<HongguoDownloadItem> _readTasks() {
    final String? raw;
    try {
      raw = StoragePrefs.getString(kHongguoDownloadsKey);
    } on Object {
      // A closed store queues nothing; the boot itself promises browsing
      // without storage, and every sibling read here falls back the same way.
      return const [];
    }
    if (raw == null || raw.isEmpty) return const [];
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on Object {
      return const [];
    }
    if (decoded is! List) return const [];
    // One corrupt record drops itself, not the whole queue: rows here carry
    // the viewers' progress and file paths, so losing every row over a
    // single mis-typed field would read as a wiped library.
    final tasks = <HongguoDownloadItem>[];
    for (final entry in decoded) {
      if (entry is! Map) continue;
      try {
        tasks.add(HongguoDownloadItem.fromJson(entry.cast<String, Object?>()));
      } on Object {
        // The row is skipped; its file stays on disk and it can be
        // re-downloaded.
      }
    }
    return tasks;
  }
}

/// The task for one episode, when the queue has it — the pages read this
/// instead of reaching into the list.
HongguoDownloadItem? hongguoDownloadOf(List<HongguoDownloadItem> items, String vid) =>
    items.where((item) => item.id == vid).firstOrNull;

/// The file an episode writes: the series' name, the episode's place when
/// the series has more than one, and the episode's own name.
String hongguoDownloadFileName({
  required String title,
  required String part,
  int index = 1,
  int parts = 1,
  String extension = 'mp4',
}) {
  // Trim the pieces, never the line: cutting the whole name at some limit
  // would drop the `EP<index>` marker at its tail and let two episodes collide
  // under the same dodged `_2` name. The ceiling matches the music
  // downloader's own 120-character trim (`sanitizeFileName`), because a name is
  // one component of a path the viewer may have parked under a deep custom
  // folder — Windows stops a whole path near 260 characters, and the queue
  // writes a `.part` file beside the target.
  String clip(String value, int max) => value.length <= max ? value : value.substring(0, max).trim();
  final raw = parts > 1 ? '${clip(title, 80)} - EP$index ${clip(part, 30)}' : clip(title, 120);
  final clean = raw.replaceAll(RegExp(r'[\\/:*?"<>|\r\n\t]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  final name = clean.isEmpty ? 'hongguo_$index' : clean;
  // The container is name material too: keep its letters and digits alone,
  // so a source's query string can never ride into an illegal file name.
  final suffix = extension.replaceAll(RegExp('[^A-Za-z0-9]'), '').toLowerCase();
  return '$name.${suffix.isEmpty ? 'mp4' : suffix}';
}

/// A file named [name] in [folder] that does not exist yet, adding `_2`,
/// `_3` … when the name is taken.
File hongguoFreeDownloadFile(Directory folder, String name) {
  final base = p.basenameWithoutExtension(name);
  final extension = p.extension(name);
  var file = File(p.join(folder.path, name));
  for (var index = 2; file.existsSync() || File('${file.path}.part').existsSync(); index++) {
    file = File(p.join(folder.path, '${base}_$index$extension'));
  }
  return file;
}

/// How a response continues the bytes already in a `.part` file.
typedef HongguoDownloadTransfer = ({int offset, int total, bool append});

/// Validates a resume before any bytes are appended. A server that ignores
/// Range answers 200 and must replace the part, never extend it.
HongguoDownloadTransfer hongguoDownloadTransfer({
  required int written,
  required int statusCode,
  required String contentRange,
  required int contentLength,
}) {
  final match = RegExp(r'^bytes (\d+)-(\d+)/(\d+)$').firstMatch(contentRange.trim());
  if (statusCode == 206) {
    final start = int.tryParse(match?.group(1) ?? '');
    final end = int.tryParse(match?.group(2) ?? '');
    final total = int.tryParse(match?.group(3) ?? '');
    if (start == null || start != written || end == null || total == null || end < start || end >= total) {
      throw const HttpException('invalid download range response');
    }
    return (offset: written, total: total, append: true);
  }
  if (statusCode < 200 || statusCode >= 300) throw HttpException('HTTP $statusCode');
  return (offset: 0, total: contentLength > 0 ? contentLength : 0, append: false);
}
