import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_storage/live_storage.dart';
import 'package:pure_live/app/providers/browse/sites_providers.dart' show sitesProvider;
import 'package:pure_live/app/providers/network/network_providers.dart' show networkFactoryProvider;
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/history/history.dart';
import 'package:pure_live/modules/live/recorder/data/recording_repository.dart';
import 'package:pure_live/modules/live/recorder/data/recording_settings.dart';
import 'package:pure_live/modules/live/recorder/data/recording_task.dart';
import 'package:pure_live/modules/live/recorder/engine/recorder_engine.dart' show recorderEngineProvider;
import 'package:pure_live/modules/live/recorder/pages/recorder_page.dart'
    show RecordingPageScope, recorderScopedTaskStructuresProvider;

void main() {
  setUpAll(() async {
    await StorageStores.openInMemory();
    await StoragePrefs.init();
  });

  test('the providers the recorder page watches all build', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(recordingRepositoryProvider.future);
    final tasks = container.read(recordingTasksProvider);
    expect(tasks.ready, isTrue);

    container.read(recordingSettingsProvider);

    await container.read(followRepositoryProvider.future);
    container.read(followsProvider);

    await container.read(historyRepositoryProvider.future);
    container
      ..read(historyProvider)
      ..read(sitesProvider)
      ..read(recorderEngineProvider)
      ..read(networkFactoryProvider);
  });

  test('progress writes keep the recorder page structure projection stable', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(recordingRepositoryProvider.future);
    final tasks = container.read(recordingTasksProvider.notifier);
    final repository = await container.read(recordingRepositoryProvider.future);
    final task = RecordingTask(
      id: 'test:structure',
      platform: 'test',
      roomId: 'structure',
      roomTitle: '结构投影',
      state: RecordingTaskState.recording,
      startedAt: DateTime(2026),
    );
    await tasks.add(task);
    await tasks.reload();
    final projection = recorderScopedTaskStructuresProvider(RecordingPageScope.live);
    final before = container.read(projection);

    // The progress write is the repository's verb: the controller's own
    // store-facing verbs (add/reload/remove/setEnabled) wrap it above.
    await repository.setProgress(task.id, 2048, expectedStartedAt: task.startedAt, durationMs: 1000);
    await tasks.reload();

    expect(container.read(recordingTasksProvider).tasks.single.bytes, 2048);
    expect(container.read(projection), same(before));

    await tasks.setEnabled(task.id, enabled: true);
    await tasks.reload();
    expect(container.read(projection), isNot(same(before)));
    expect(container.read(projection).single.enabled, isTrue);
    await tasks.remove(task.id);
  });
}
