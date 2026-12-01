import 'dart:async';
import 'dart:io' show Directory, File;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show PlatformBootstrap;
import 'package:live_storage/live_storage.dart';
import 'package:pure_live/app/providers/boot/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/providers/settings/storage_folder_provider.dart' show AppFolders;
import 'package:pure_live/infrastructure/infrastructure.dart' show AppPaths, StoragePaths;
import 'package:pure_live/modules/live/recorder/data/recording_repository.dart';
import 'package:pure_live/modules/live/recorder/data/recording_task.dart';
import 'package:pure_live/modules/live/recorder/engine/recorder_engine.dart';
import 'package:pure_live/modules/live/recorder/engine/recording_monitor.dart';

RecordingTask _task({
  RecordingTaskState state = RecordingTaskState.waiting,
  DateTime? startedAt,
  bool enabled = true,
  bool scheduleEnabled = true,
  String quality = '原画',
  String platform = 'bili',
  int start = 1200,
  int end = 1260,
}) => RecordingTask(
  id: '$platform:1',
  platform: platform,
  roomId: '1',
  roomTitle: 'room',
  quality: quality,
  state: state,
  startedAt: startedAt ?? DateTime(2026, 10, 26, 19),
  enabled: enabled,
  scheduleEnabled: scheduleEnabled,
  scheduleStartMinutes: start,
  scheduleEndMinutes: end,
);

/// The real repository over a store whose post-processing write can be held
/// after it lands. That gives the monitor's awaited finalize a deterministic
/// window in which the row can be deleted or replaced.
final class _RecoveryStore implements JsonStore {
  final Map<String, Object?> _values = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final StreamController<String> _keys = StreamController<String>.broadcast();
  final Completer<void> finalizeWriteStarted = Completer<void>();
  final Completer<void> releaseFinalizeWrite = Completer<void>();
  final Completer<void> identityRechecked = Completer<void>();
  String? _finalizeKey;
  bool _finalizeWriteReturned = false;

  @override
  String get namespace => 'recordings';

  @override
  Object? get(String key) {
    if (_finalizeWriteReturned && key == _finalizeKey && !identityRechecked.isCompleted) {
      identityRechecked.complete();
    }
    return _values[key];
  }

  @override
  bool contains(String key) => _values.containsKey(key);

  @override
  List<String> get keys => _values.keys.toList();

  @override
  List<Object?> get values => _values.values.toList();

  @override
  Map<String, Object?> get entries => Map<String, Object?>.of(_values);

  @override
  int get length => _values.length;

  @override
  bool get isEmpty => _values.isEmpty;

  @override
  bool get isNotEmpty => _values.isNotEmpty;

  @override
  Stream<void> watch() => _changes.stream;

  @override
  Stream<String> watchKeys() => _keys.stream;

  @override
  Future<void> put(String key, Object? value) async {
    _values[key] = value;
    _keys.add(key);
    _changes.add(null);
    if (value is Map && value['state'] == 'stopped' && value['postProcessing'] == true) {
      _finalizeKey = key;
      if (!finalizeWriteStarted.isCompleted) finalizeWriteStarted.complete();
      await releaseFinalizeWrite.future;
      _finalizeWriteReturned = true;
    }
  }

  @override
  Future<void> putAll(Map<String, Object?> values) async {
    _values.addAll(values);
    _changes.add(null);
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
    _keys.add(key);
    _changes.add(null);
  }

  @override
  Future<void> deleteAll(Iterable<String> keys) async {
    keys.forEach(_values.remove);
    _changes.add(null);
  }

  @override
  Future<void> clear() async {
    _values.clear();
    _changes.add(null);
  }

  @override
  Future<void> flush() async {}

  @override
  Future<void> dispose() async {
    await _changes.close();
    await _keys.close();
  }
}

Future<({_RecoveryStore store, RecordingTaskRepository repository, RecordingTask task})> _startRecovery({
  required AppPaths appPaths,
  required RecordingTask task,
}) async {
  final take = Directory.systemTemp.createTempSync('pure-live-recording-monitor-');
  File('${take.path}/take.combined.mp4').writeAsBytesSync(List<int>.filled(64, 7));
  addTearDown(() {
    if (take.existsSync()) take.deleteSync(recursive: true);
  });
  final stored = task.copyWith(filePath: take.path);
  final store = _RecoveryStore();
  final repository = RecordingTaskRepository(store);
  await repository.save(stored);
  final container = ProviderContainer(
    overrides: [
      appPathsProvider.overrideWithValue(AppFolders(appPaths, const {})),
      recordingRepositoryProvider.overrideWith((ref) async => repository),
    ],
  );
  final engine = container.read(recorderEngineProvider);
  addTearDown(() async {
    if (!store.releaseFinalizeWrite.isCompleted) store.releaseFinalizeWrite.complete();
    await Future<void>.delayed(Duration.zero);
    await engine.settle();
    container.dispose();
    await store.dispose();
  });
  container.read(recordingLiveMonitorProvider);
  return (store: store, repository: repository, task: stored);
}

void main() {
  late Directory storageRoot;
  late AppPaths appPaths;

  setUpAll(() async {
    storageRoot = await Directory.systemTemp.createTemp('pure-live-recording-monitor-paths-');
    final runtime = PlatformBootstrap.init(appNamespace: 'pure_live', debug: true);
    appPaths = AppPaths(
      await StoragePaths.resolve(environment: runtime.environment, dataDirOverride: storageRoot.path),
    );
  });

  tearDownAll(() async {
    await storageRoot.delete(recursive: true);
  });

  test('a response arriving after its scheduled window cannot start a take', () {
    final task = _task();

    expect(recordingWindowAllowsStart(task, DateTime(2026, 10, 26, 20, 59)), isTrue);
    expect(recordingWindowAllowsStart(task, DateTime(2026, 10, 26, 21)), isFalse);
    expect(recordingWindowAllowsStart(task, DateTime(2026, 10, 27, 20, 30)), isTrue);
  });

  test('edits made while the platform was answering are respected', () {
    expect(recordingWindowAllowsStart(_task(enabled: false), DateTime(2026, 10, 26, 20, 30)), isFalse);
    expect(recordingWindowAllowsStart(_task(scheduleEnabled: false), DateTime(2026, 10, 27, 3)), isTrue);
    expect(recordingWindowAllowsStart(_task(start: 1080, end: 1110), DateTime(2026, 10, 26, 20, 30)), isFalse);
  });

  test('a settled scheduled room cannot rearm twice in one window', () {
    final task = _task(state: RecordingTaskState.stopped, startedAt: DateTime(2026, 10, 26, 20, 30));

    expect(recordingWindowAllowsStart(task, DateTime(2026, 10, 26, 21)), isFalse);
    expect(recordingWindowAllowsStart(task, DateTime(2026, 10, 27, 20, 30)), isTrue);
  });

  test('a late stream is refused after the requested room or quality changes', () {
    final requested = _task();

    expect(recordingStreamRequestMatches(requested, requested), isTrue);
    expect(recordingStreamRequestMatches(requested.copyWith(quality: '蓝光'), requested), isFalse);
    expect(recordingStreamRequestMatches(requested.copyWith(roomId: '2', id: 'bili:2'), requested), isFalse);
    expect(recordingStreamRequestMatches(requested.copyWith(platform: 'douyu', id: 'douyu:1'), requested), isFalse);
  });

  test('unrelated subscription edits do not invalidate an answered stream', () {
    final requested = _task();

    expect(
      recordingStreamRequestMatches(
        requested.copyWith(roomTitle: '新标题', checkSeconds: 120, coverUrl: 'https://example.test/cover.jpg'),
        requested,
      ),
      isTrue,
    );
  });

  test('deleting a task during interrupted finalize does not resurrect it', () async {
    final startedAt = DateTime.utc(2026, 11, 30, 12);
    final recovery = await _startRecovery(
      appPaths: appPaths,
      task: _task(state: RecordingTaskState.recording, startedAt: startedAt, enabled: false, scheduleEnabled: false),
    );

    await recovery.store.finalizeWriteStarted.future;
    await recovery.repository.remove(recovery.task.id);
    expect(recovery.repository.taskById(recovery.task.id), isNull);

    recovery.store.releaseFinalizeWrite.complete();
    await recovery.store.identityRechecked.future;
    await Future<void>.delayed(Duration.zero);

    expect(recovery.repository.taskById(recovery.task.id), isNull, reason: 'recovery must not save the deleted row');
  });

  test('interrupted finalize cannot resume a newer take of the same subscription', () async {
    final first = DateTime.utc(2026, 11, 30, 12);
    final second = first.add(const Duration(minutes: 30));
    final recovery = await _startRecovery(
      appPaths: appPaths,
      task: _task(state: RecordingTaskState.recording, startedAt: first, enabled: false, scheduleEnabled: false),
    );

    await recovery.store.finalizeWriteStarted.future;
    await recovery.repository.save(
      recovery.task.copyWith(state: RecordingTaskState.recording, startedAt: second, roomTitle: 'new take'),
    );
    recovery.store.releaseFinalizeWrite.complete();
    await recovery.store.identityRechecked.future;
    await Future<void>.delayed(Duration.zero);

    final current = recovery.repository.taskById(recovery.task.id)!;
    expect(current.state, RecordingTaskState.recording);
    expect(current.startedAt, second);
    expect(current.roomTitle, 'new take');
  });

  test('a surviving non-IPTV task resumes with edits made during finalize', () async {
    final recovery = await _startRecovery(
      appPaths: appPaths,
      task: _task(
        state: RecordingTaskState.recording,
        startedAt: DateTime.utc(2026, 11, 30, 12),
        enabled: false,
        scheduleEnabled: false,
      ),
    );

    await recovery.store.finalizeWriteStarted.future;
    await recovery.repository.save(recovery.task.copyWith(roomTitle: 'edited while finalizing'));
    recovery.store.releaseFinalizeWrite.complete();
    await recovery.store.identityRechecked.future;
    await Future<void>.delayed(Duration.zero);

    final current = recovery.repository.taskById(recovery.task.id)!;
    expect(current.state, RecordingTaskState.waiting);
    expect(current.roomTitle, 'edited while finalizing');
  });
}
