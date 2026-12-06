import 'dart:async' show StreamSubscription, unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart';

import 'package:pure_live/modules/live/recorder/data/recording_task.dart';

/// The recording tasks the viewer set up, newest session first.
///
/// A task keeps its room's identity as its key — `platform:roomId`, like a
/// follow — so re-recording a room updates its entry instead of piling up
/// copies. The engine records the sessions; the live check in
/// `recording_monitor.dart` starts the waiting ones.
final class RecordingTaskRepository {
  /// Serves the [store] (the `recordings` namespace).
  RecordingTaskRepository(this.store);

  /// The recordings store: task id → the task's JSON.
  final JsonStore store;

  /// Emits after every committed change.
  Stream<void> watch() => store.watch();

  /// The tasks, newest session first.
  List<RecordingTask> list() {
    // One row that decodes but carries a drifted type (a hand-edited entry)
    // must not blank the whole table: the store skips its own undecodable
    // rows, and a row past that gate is this layer's to judge — skip it the
    // same way (the iptv recent/reminders per-row gate's shape).
    final tasks = <RecordingTask>[];
    for (final value in store.values) {
      try {
        tasks.add(RecordingTask.fromJson(value));
      } on Object {
        // The row is skipped whole; the rest of the table still reads.
      }
    }
    return tasks..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  }

  /// Stores [task] whole, replacing any entry behind its id.
  Future<void> save(RecordingTask task) => store.put(task.id, task.toJson());

  /// The task behind [id], or null when it is not stored.
  RecordingTask? taskById(String id) {
    final stored = store.get(id);
    return stored == null ? null : RecordingTask.fromJson(stored);
  }

  /// Drops the task behind [id]; a task never stored is a no-op.
  Future<void> remove(String id) => store.delete(id);

  /// Turns the watch switch of the task behind [id].
  ///
  /// The session in flight is not touched: pausing a room stops future live
  /// checks, and a take already running is ended by its own stop. A task never
  /// stored is a no-op.
  Future<void> setEnabled(String id, {required bool enabled}) async {
    final stored = store.get(id);
    if (stored == null) return;
    await save(RecordingTask.fromJson(stored).copyWith(enabled: enabled));
  }

  /// Starts a new session on the expected row without replacing subscription
  /// settings that may have changed while the engine prepared its capture.
  ///
  /// When [fallback] is given (manual / ad-hoc start from a live room, IPTV
  /// channel, or search picker), a missing row is created from [fallback] and
  /// an idle existing row refreshes its room snapshot while preserving its
  /// subscription settings (`enabled`, schedule, check cadence). A row that is
  /// already recording or post-processing is still refused.
  Future<RecordingTask?> beginSession(
    String id, {
    required DateTime expectedStartedAt,
    required DateTime startedAt,
    bool requireEnabled = false,
    RecordingTask? fallback,
  }) async {
    final stored = store.get(id);
    if (stored == null) {
      if (fallback == null || requireEnabled) return null;
      final created = RecordingTask(
        id: fallback.id,
        platform: fallback.platform,
        roomId: fallback.roomId,
        roomTitle: fallback.roomTitle,
        quality: fallback.quality,
        enabled: fallback.enabled,
        checkSeconds: fallback.checkSeconds,
        checkBackoff: fallback.checkBackoff,
        maxCheckSeconds: fallback.maxCheckSeconds,
        anchorName: fallback.anchorName,
        anchorAvatarUrl: fallback.anchorAvatarUrl,
        coverUrl: fallback.coverUrl,
        state: RecordingTaskState.stopped,
        startedAt: startedAt,
        scheduleEnabled: fallback.scheduleEnabled,
        scheduleDays: fallback.scheduleDays,
        scheduleStartMinutes: fallback.scheduleStartMinutes,
        scheduleEndMinutes: fallback.scheduleEndMinutes,
        stopAtWindowEnd: fallback.stopAtWindowEnd,
      );
      await save(created);
      return created;
    }
    final task = RecordingTask.fromJson(stored);
    if (requireEnabled && !task.enabled) return null;
    if (fallback == null) {
      if (!task.startedAt.isAtSameMomentAs(expectedStartedAt)) return null;
    } else if (task.state == RecordingTaskState.recording || task.postProcessing) {
      return null;
    }
    final roomTitle = fallback != null && fallback.roomTitle.trim().isNotEmpty ? fallback.roomTitle : task.roomTitle;
    final quality = fallback != null && fallback.quality.trim().isNotEmpty ? fallback.quality : task.quality;
    final anchorName = fallback != null && fallback.anchorName.trim().isNotEmpty
        ? fallback.anchorName
        : task.anchorName;
    final anchorAvatarUrl = fallback != null && fallback.anchorAvatarUrl.trim().isNotEmpty
        ? fallback.anchorAvatarUrl
        : task.anchorAvatarUrl;
    final coverUrl = fallback != null && fallback.coverUrl.trim().isNotEmpty ? fallback.coverUrl : task.coverUrl;
    final started = RecordingTask(
      id: task.id,
      platform: task.platform,
      roomId: task.roomId,
      roomTitle: roomTitle,
      quality: quality,
      enabled: task.enabled,
      checkSeconds: task.checkSeconds,
      checkBackoff: task.checkBackoff,
      maxCheckSeconds: task.maxCheckSeconds,
      anchorName: anchorName,
      anchorAvatarUrl: anchorAvatarUrl,
      coverUrl: coverUrl,
      state: RecordingTaskState.stopped,
      startedAt: startedAt,
      scheduleEnabled: task.scheduleEnabled,
      scheduleDays: task.scheduleDays,
      scheduleStartMinutes: task.scheduleStartMinutes,
      scheduleEndMinutes: task.scheduleEndMinutes,
      stopAtWindowEnd: task.stopAtWindowEnd,
    );
    await save(started);
    return started;
  }

  /// Marks the task behind [id] as recording: a new session starts now, and
  /// the last one's facts (file, size, error) are cleared with it. A task
  /// never stored is a no-op — the engine adds its stub first.
  ///
  /// [takeDirectory] is the folder the capture writes into, stored from the
  /// first byte: a process that dies mid-take leaves a row that still names
  /// where its segments are, so the next start can finish them.
  Future<bool> setRunning(
    String id, {
    String? takeDirectory,
    String? container,
    DateTime? expectedStartedAt,
    DateTime? startedAt,
  }) async {
    final stored = store.get(id);
    if (stored == null) return false;
    final task = RecordingTask.fromJson(stored);
    if (expectedStartedAt != null && !task.startedAt.isAtSameMomentAs(expectedStartedAt)) return false;
    await save(
      RecordingTask(
        id: task.id,
        platform: task.platform,
        roomId: task.roomId,
        roomTitle: task.roomTitle,
        quality: task.quality,
        enabled: task.enabled,
        checkSeconds: task.checkSeconds,
        checkBackoff: task.checkBackoff,
        maxCheckSeconds: task.maxCheckSeconds,
        anchorName: task.anchorName,
        anchorAvatarUrl: task.anchorAvatarUrl,
        coverUrl: task.coverUrl,
        container: container ?? task.container,
        state: RecordingTaskState.recording,
        startedAt: startedAt ?? DateTime.now().toUtc(),
        filePath: takeDirectory,
        scheduleEnabled: task.scheduleEnabled,
        scheduleDays: task.scheduleDays,
        scheduleStartMinutes: task.scheduleStartMinutes,
        scheduleEndMinutes: task.scheduleEndMinutes,
        stopAtWindowEnd: task.stopAtWindowEnd,
      ),
    );
    return true;
  }

  /// Marks the expected session behind [id] as ended in [state], stamping the
  /// end and what that session left behind. A newer take owns the row after a
  /// restart, so a late end from the previous one is refused.
  Future<bool> setEnded(
    String id,
    RecordingTaskState state, {
    required DateTime expectedStartedAt,
    String? filePath,
    int? bytes,
    int? durationMs,
    String? errorText,
    bool? postProcessing,
    String? warning,
  }) async {
    final stored = store.get(id);
    if (stored == null) return false;
    final task = RecordingTask.fromJson(stored);
    if (!task.startedAt.isAtSameMomentAs(expectedStartedAt)) return false;
    await save(
      task.copyWith(
        state: state,
        endedAt: DateTime.now().toUtc(),
        filePath: filePath ?? task.filePath,
        bytes: bytes ?? task.bytes,
        durationMs: durationMs ?? task.durationMs,
        errorText: errorText ?? task.errorText,
        postProcessing: postProcessing,
        postProcessingProgress: -1,
        warning: warning,
      ),
    );
    return true;
  }

  /// Marks an ended task as being finished again, for a post-recording step
  /// the viewer re-runs by hand.
  ///
  /// Guarded by [expectedStartedAt] like the other late writes: a new take of
  /// the same room may already own the entry, and its own status must not be
  /// overwritten by a retry of the older one. Returns whether it applied.
  Future<bool> beginPostProcessing(String id, {required DateTime expectedStartedAt}) async {
    final stored = store.get(id);
    if (stored == null) return false;
    final task = RecordingTask.fromJson(stored);
    if (task.isRunning || !task.startedAt.isAtSameMomentAs(expectedStartedAt)) return false;
    await save(task.copyWith(postProcessing: true, postProcessingProgress: -1, warning: ''));
    return true;
  }

  /// Writes the post-processing run's progress (0–1, or -1 unknown).
  ///
  /// Guarded like [finishPostProcessing]: a new take may replace the entry
  /// while the older take is still being joined.
  Future<bool> setPostProcessingProgress(
    String id, {
    required DateTime expectedStartedAt,
    required double progress,
  }) async {
    final stored = store.get(id);
    if (stored == null) return false;
    final task = RecordingTask.fromJson(stored);
    if (!task.postProcessing || !task.startedAt.isAtSameMomentAs(expectedStartedAt)) return false;
    await save(task.copyWith(postProcessingProgress: progress.clamp(-1, 1)));
    return true;
  }

  /// Marks the post-processing run behind [id] as finished.
  ///
  /// Guarded by [expectedStartedAt]: a new take of the same room may have
  /// replaced the entry while the older take was joined, and that older work
  /// must not clear the new session's status. Returns whether it applied.
  ///
  /// The state check mirrors [beginPostProcessing] — any ended take, not
  /// only a stopped one: a retry kicked from the boot recovery or the join
  /// button runs against rows the monitor has already moved to waiting or
  /// failed, and a finish that only accepted stopped would leave those rows
  /// pinned at postProcessing forever (every later start refuses them).
  Future<bool> finishPostProcessing(String id, {required DateTime expectedStartedAt, String warning = ''}) async {
    final stored = store.get(id);
    if (stored == null) return false;
    final task = RecordingTask.fromJson(stored);
    if (task.isRunning || !task.startedAt.isAtSameMomentAs(expectedStartedAt)) {
      return false;
    }
    await save(task.copyWith(postProcessing: false, postProcessingProgress: -1, warning: warning));
    return true;
  }

  /// Points an ended task at the path the post-recording steps left.
  ///
  /// [filePath] is the joined/transcoded MP4 when there is one, otherwise the
  /// renamed take directory. Guarded by [expectedStartedAt]: a new take of the
  /// same room replaces the entry while an older take is still being finished,
  /// and that older work must not write its path over the new session.
  /// Returns whether the task was still the expected one. Like
  /// [finishPostProcessing], the state check accepts any ended take: the
  /// row a retry runs against may already sit in waiting or failed.
  Future<bool> setFinalPath(
    String id, {
    required DateTime expectedStartedAt,
    required String filePath,
    int? bytes,
  }) async {
    final stored = store.get(id);
    if (stored == null) return false;
    final task = RecordingTask.fromJson(stored);
    if (task.isRunning || !task.startedAt.isAtSameMomentAs(expectedStartedAt)) {
      return false;
    }
    await save(task.copyWith(filePath: filePath, bytes: bytes));
    return true;
  }

  /// Records the shape of the take the probe found, guarded by the session's
  /// start like every other late write: a new take of the same room must not
  /// inherit an older take's resolution.
  Future<bool> setVideo(
    String id, {
    required DateTime expectedStartedAt,
    required int width,
    required int height,
    required double frameRate,
    required String videoCodec,
    required String audioCodec,
  }) async {
    final stored = store.get(id);
    if (stored == null) return false;
    final task = RecordingTask.fromJson(stored);
    if (!task.startedAt.isAtSameMomentAs(expectedStartedAt)) return false;
    await save(
      task.copyWith(
        videoWidth: width,
        videoHeight: height,
        frameRate: frameRate,
        videoCodec: videoCodec,
        audioCodec: audioCodec,
      ),
    );
    return true;
  }

  /// Puts the running session's [bytes] and media time on the task without
  /// touching its state or start: the engine's progress line, written on its
  /// own clock. A missing task, an ended take or a newer session is a no-op.
  Future<void> setProgress(
    String id,
    int bytes, {
    required DateTime expectedStartedAt,
    int durationMs = 0,
    int? segments,
    double? liveFps,
    int? droppedFrames,
  }) async {
    final stored = store.get(id);
    if (stored == null) return;
    final task = RecordingTask.fromJson(stored);
    if (!task.isRunning || !task.startedAt.isAtSameMomentAs(expectedStartedAt)) return;
    await save(
      task.copyWith(
        bytes: bytes,
        durationMs: durationMs,
        segments: segments,
        liveFps: liveFps,
        droppedFrames: droppedFrames,
      ),
    );
  }
}

/// The tasks with a take that the given recording folder does not hold.
///
/// A viewer who moved the recording folder leaves their old takes where they
/// were written — a take keeps the folder it started in — and this is the
/// settled subset of that: rows whose session is neither capturing nor being
/// finished, read from the task list alone, so a page can count and name them
/// without touching the disk.
List<RecordingTask> strandedTasksOf(Iterable<RecordingTask> tasks, String rootPath) {
  final normalized = _normalizePath(rootPath);
  return [
    for (final task in tasks)
      if (!task.isRunning &&
          !task.postProcessing &&
          task.filePath != null &&
          (task.filePath ?? '').trim().isNotEmpty &&
          !_isWithin(normalized, _normalizePath(task.takeDirectory)))
        task,
  ];
}

/// Whether [path] is [root] itself or below it, on either separator style.
/// Windows compares case-insensitively: NTFS folds case and package:path's
/// Windows style does too, so a root re-picked with a different spelling of
/// the same folder must not read as moved and strand every take under it.
bool _isWithin(String root, String path) {
  if (path.isEmpty) return false;
  if (root.isEmpty) return true;
  // Both sides read through one separator spelling: a root the viewer
  // pasted (or an older store kept) in the other style would otherwise
  // fail the prefix against a same-folder path and strand takes that
  // are home.
  final windows = _styleOf(path) == r'\';
  String fold(String value) {
    final unified = value.replaceAll(r'\', '/');
    return windows ? unified.toLowerCase() : unified;
  }

  final left = fold(root);
  final right = fold(path);
  return right == left || right.startsWith('$left/');
}

/// The separator [path] uses — Windows reads a POSIX one, macOS and Linux do
/// not read a Windows one, and a stranded take on the wrong platform is simply
/// not this folder's.
String _styleOf(String path) => path.contains(r'\') ? r'\' : '/';

/// [path] with its own separators and no trailing one, so two paths written on
/// different days still compare equal.
String _normalizePath(String path) {
  final value = path.trim().replaceAll(r'\', _styleOf(path));
  if (value.length <= 1) return value;
  final separator = _styleOf(value);
  final trimmed = value.endsWith(separator) ? value.substring(0, value.length - separator.length) : value;
  return trimmed.isEmpty ? value : trimmed;
}

/// How long a namespace may take to open before the wait is declared: the
/// open is normally a few milliseconds, and an undeclared one is a library
/// that never arrives — the recorder page would only ever show its spinner
/// (the multiview repository's own bound).
const Duration _storeOpenTimeout = Duration(seconds: 8);

/// The recordings repository (one namespace, one process).
final recordingRepositoryProvider = FutureProvider<RecordingTaskRepository>((ref) async {
  final store = await StorageStores.instance.openStore('recordings').timeout(_storeOpenTimeout);
  return RecordingTaskRepository(store);
});

/// What the recorder page holds: the tasks and whether the repository has
/// opened yet.
typedef RecordingTasksState = ({bool ready, List<RecordingTask> tasks});

/// Mirrors the recordings repository into the widget tree: it lists once
/// the repository opens and follows its watch stream, so every change
/// lands at once. The recording engine (arriving with the player stack)
/// will call these same methods from wherever it runs. Open, not final: a
/// room window mirrors the tasks from its seed, as its own subclass does.
class RecordingTasksController extends Notifier<RecordingTasksState> {
  StreamSubscription<void>? _subscription;
  RecordingTaskRepository? _subscribedTo;

  @override
  RecordingTasksState build() {
    // Riverpod runs the previous build's onDispose listeners before every
    // rebuild, so the cancel also fires on a rebuild that keeps the same
    // repository instance; nulling the field lets the check below re-arm
    // the stream instead of holding a cancelled one forever.
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _subscription = null;
    });
    // The refresh has to come back as the return value: a `state =` inside
    // build is discarded — the build's return is the initial state — and a
    // hardcoded loading tuple here would leave the page on its skeleton
    // forever.
    var initial = (ready: false, tasks: const <RecordingTask>[]);
    ref.watch(recordingRepositoryProvider).whenData((repository) {
      // The subscription rides the repository instance: a reopened store
      // (an invalidated provider) rebinds here instead of listening to the
      // old instance forever.
      if (!identical(_subscribedTo, repository) || _subscription == null) {
        unawaited(_subscription?.cancel() ?? Future<void>.value());
        _subscribedTo = repository;
        _subscription = repository.watch().listen(
          (_) => _refresh(repository),
          onError: (Object _) {
            // A watch stream that dies leaves the mirror on its last read;
            // an explicit reload or the page's own pull brings it back.
          },
        );
      }
      initial = (ready: true, tasks: repository.list());
    });
    return initial;
  }

  void _refresh(RecordingTaskRepository repository) {
    // An event queued as the provider tears down can land after the
    // dispose-time cancel: writing a closed notifier throws.
    if (!ref.mounted) return;
    state = (ready: true, tasks: repository.list());
  }

  /// Reads the tasks back from the store (the page's pull); the store's
  /// own changes arrive on their own, so this only re-reads what is there.
  Future<void> reload() async {
    final repository = ref.read(recordingRepositoryProvider).value;
    if (repository != null) _refresh(repository);
  }

  /// Stores [task] as given (the engine's stub before its first session).
  ///
  /// A store that is not open yet throws instead of quietly accepting: the
  /// arm paths around this verb all catch and say so, and a silent no-op
  /// would toast success while the row never appears (the engine's start
  /// path gives the same honest verdict for the same situation).
  Future<void> add(RecordingTask task) async {
    final repository = ref.read(recordingRepositoryProvider).value;
    if (repository == null) {
      throw StateError('the recordings store is not open');
    }
    await repository.save(task);
    _refresh(repository);
  }

  /// Drops the task behind [id].
  ///
  /// A store that is not open yet throws instead of quietly accepting (the
  /// add verb's rule): every caller holds this behind its own net, and a
  /// silent no-op would toast success while the row never leaves the list.
  Future<void> remove(String id) async {
    final repository = ref.read(recordingRepositoryProvider).value;
    if (repository == null) {
      throw StateError('the recordings store is not open');
    }
    await repository.remove(id);
    _refresh(repository);
  }

  /// Turns the watch switch of the task behind [id] on or off.
  ///
  /// A store that is not open yet throws instead of quietly accepting (the
  /// add verb's rule): the toggle's callers all catch and say so, and a
  /// silent no-op would leave the viewer on a switch that did not move.
  Future<void> setEnabled(String id, {required bool enabled}) async {
    final repository = ref.read(recordingRepositoryProvider).value;
    if (repository == null) {
      throw StateError('the recordings store is not open');
    }
    await repository.setEnabled(id, enabled: enabled);
    _refresh(repository);
  }

  /// Marks the task behind [id] as ended with its file saved; [warning] is
  /// the post-recording note the card shows under it.
  Future<void> setStopped(
    String id, {
    required DateTime expectedStartedAt,
    String? filePath,
    int? bytes,
    String? errorText,
    String? warning,
  }) async {
    final repository = ref.read(recordingRepositoryProvider).value;
    if (repository == null) {
      // The stop ask must not read as delivered (the add verb's rule): the
      // page's stop path catches this and says the store never took it.
      throw StateError('the recordings store is not open');
    }
    await repository.setEnded(
      id,
      RecordingTaskState.stopped,
      expectedStartedAt: expectedStartedAt,
      filePath: filePath,
      bytes: bytes,
      errorText: errorText,
      warning: warning,
    );
  }
}

final recordingTasksProvider = NotifierProvider<RecordingTasksController, RecordingTasksState>(
  RecordingTasksController.new,
);
