import 'dart:io' show Directory, File;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show PlatformBootstrap;
import 'package:live_storage/live_storage.dart';
import 'package:path/path.dart' as p;
import 'package:pure_live/app/providers/boot/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/providers/settings/storage_folder_provider.dart' show AppFolders;
import 'package:pure_live/infrastructure/infrastructure.dart' show AppPaths, StoragePaths;
import 'package:pure_live/modules/live/recorder/data/recording_library.dart' show recordingLibraryProvider;
import 'package:pure_live/modules/live/recorder/data/recording_repository.dart'
    show recordingRepositoryProvider, recordingTasksProvider;
import 'package:pure_live/modules/live/recorder/data/recording_task.dart' show RecordingTask, RecordingTaskState;

void main() {
  late Directory storageRoot;
  late AppPaths appPaths;

  setUpAll(() async {
    storageRoot = await Directory.systemTemp.createTemp('pure-live-recording-library-');
    final runtime = PlatformBootstrap.init(appNamespace: 'pure_live', debug: true);
    appPaths = AppPaths(
      await StoragePaths.resolve(environment: runtime.environment, dataDirOverride: storageRoot.path),
    );
    await StorageStores.openInMemory();
    await StoragePrefs.init();
  });

  tearDownAll(() async {
    await storageRoot.delete(recursive: true);
  });

  Future<({ProviderContainer container, Directory folder, RecordingTask task})> prepare({
    required String roomId,
    RecordingTaskState state = RecordingTaskState.stopped,
    bool postProcessing = false,
  }) async {
    final folder = Directory(p.join(appPaths.recordings.path, 'live', '2026-11-30', 'test', roomId, 'take'));
    addTearDown(() {
      if (folder.existsSync()) folder.deleteSync(recursive: true);
    });
    File(p.join(folder.path, 'take.mp4')).parent.createSync(recursive: true);
    File(p.join(folder.path, 'take.mp4')).writeAsBytesSync(List<int>.filled(32, 1));
    final task = RecordingTask(
      id: 'test:$roomId',
      platform: 'test',
      roomId: roomId,
      roomTitle: roomId,
      state: state,
      startedAt: DateTime(2026, 11, 30),
      filePath: folder.path,
      postProcessing: postProcessing,
    );
    final container = ProviderContainer(
      overrides: [appPathsProvider.overrideWithValue(AppFolders(appPaths, const {}))],
    );
    addTearDown(container.dispose);
    await container.read(recordingRepositoryProvider.future);
    final tasks = container.read(recordingTasksProvider.notifier);
    await tasks.add(task);
    await tasks.reload();
    expect(await container.read(recordingLibraryProvider.future), hasLength(1));
    return (container: container, folder: folder, task: task);
  }

  test('a saved current take can be deleted while its task row remains', () async {
    final prepared = await prepare(roomId: 'saved');

    expect(
      await prepared.container
          .read(recordingLibraryProvider.notifier)
          .deleteTake((await prepared.container.read(recordingLibraryProvider.future)).single),
      isTrue,
    );

    expect(prepared.folder.existsSync(), isFalse);
    expect(await prepared.container.read(recordingLibraryProvider.future), isEmpty);
    expect(prepared.container.read(recordingTasksProvider).tasks.single.id, prepared.task.id);
    await prepared.container.read(recordingTasksProvider.notifier).remove(prepared.task.id);
  });

  test('a current take still being recorded cannot be deleted', () async {
    final prepared = await prepare(roomId: 'running', state: RecordingTaskState.recording);

    expect(
      await prepared.container
          .read(recordingLibraryProvider.notifier)
          .deleteTake((await prepared.container.read(recordingLibraryProvider.future)).single),
      isFalse,
    );

    expect(prepared.folder.existsSync(), isTrue);
    await prepared.container.read(recordingTasksProvider.notifier).remove(prepared.task.id);
  });

  test('a current take still being joined cannot be deleted', () async {
    final prepared = await prepare(roomId: 'joining', postProcessing: true);

    expect(
      await prepared.container
          .read(recordingLibraryProvider.notifier)
          .deleteTake((await prepared.container.read(recordingLibraryProvider.future)).single),
      isFalse,
    );

    expect(prepared.folder.existsSync(), isTrue);
    await prepared.container.read(recordingTasksProvider.notifier).remove(prepared.task.id);
  });
}
