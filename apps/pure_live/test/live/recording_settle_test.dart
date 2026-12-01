import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_storage/live_storage.dart';
import 'package:path/path.dart' as p;
import 'package:pure_live/modules/live/recorder/data/recording_repository.dart';
import 'package:pure_live/modules/live/recorder/data/recording_task.dart';
import 'package:pure_live/modules/live/recorder/engine/recorder_engine.dart';

final class _GatedStore implements JsonStore {
  final Map<String, Object?> _values = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final StreamController<String> _keys = StreamController<String>.broadcast();
  final Completer<void> finishing = Completer<void>();
  final Completer<void> release = Completer<void>();
  bool gateFinishedWrite = false;

  @override
  String get namespace => 'recordings';

  @override
  Object? get(String key) => _values[key];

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
    if (gateFinishedWrite && value is Map && value['state'] == 'stopped' && value['postProcessing'] == false) {
      if (!finishing.isCompleted) finishing.complete();
      await release.future;
    }
    _values[key] = value;
    _keys.add(key);
    _changes.add(null);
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

void main() {
  test('settling waits for post-processing to commit before shutdown closes storage', () async {
    final base = Directory.systemTemp.createTempSync('recording_settle_test');
    addTearDown(() {
      if (base.existsSync()) base.deleteSync(recursive: true);
    });
    final take = Directory(p.join(base.path, 'take'))..createSync(recursive: true);
    final combined = File(p.join(take.path, 'take.combined.mp4'))..writeAsBytesSync(List<int>.filled(64, 7));
    final startedAt = DateTime.utc(2026, 11, 29, 12);
    final task = RecordingTask(
      id: 'bili:1',
      platform: 'bili',
      roomId: '1',
      roomTitle: '房间',
      state: RecordingTaskState.stopped,
      startedAt: startedAt,
      filePath: take.path,
      bytes: combined.lengthSync(),
    );
    final store = _GatedStore();
    final repository = RecordingTaskRepository(store);
    await repository.save(task);
    store.gateFinishedWrite = true;

    final container = ProviderContainer(
      overrides: [
        recordingRepositoryProvider.overrideWith((ref) async => repository),
        recorderEngineProvider.overrideWith((ref) => RecorderEngine(ref, managedRoot: () async => take.parent)),
      ],
    );
    final engine = container.read(recorderEngineProvider);
    await container.read(recordingRepositoryProvider.future);
    addTearDown(() async {
      if (!store.release.isCompleted) store.release.complete();
      await engine.dispose();
      await store.dispose();
      container.dispose();
    });

    expect(await engine.retryFinalize(task), isNull);
    await store.finishing.future;
    expect(engine.isPostProcessing(task.id), isTrue);

    var settled = false;
    final settling = engine.settle().then((_) => settled = true);
    await Future<void>.delayed(Duration.zero);
    expect(settled, isFalse, reason: 'shutdown must not pass a blocked final status write');

    store.release.complete();
    await settling;
    expect(engine.isPostProcessing(task.id), isFalse);
    expect(repository.taskById(task.id)!.postProcessing, isFalse);
    expect(repository.taskById(task.id)!.filePath, isNotNull);
    expect(File(repository.taskById(task.id)!.filePath!).existsSync(), isTrue);
  });
}
