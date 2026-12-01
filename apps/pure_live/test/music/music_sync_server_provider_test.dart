import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_net/live_net.dart';
import 'package:live_storage/live_storage.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/modules/music/controller/library/music_library.dart' show musicRecentProvider;
import 'package:pure_live/modules/music/controller/sync/music_sync_client.dart';
import 'package:pure_live/modules/music/controller/sync/music_sync_data.dart';
import 'package:pure_live/modules/music/controller/sync/music_sync_server.dart';

void main() {
  setUpAll(() async {
    // The same memory-only storage the other provider tests use; a fresh
    // install keeps the sync server off, which is the path the regression
    // runs through.
    await StorageStores.openInMemory();
    await StoragePrefs.init();
  });

  test('building musicSyncServerProvider must not modify a provider while initializing', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Regression: the provider used to run its first start/stop inside its
    // own build, and the first status emit then wrote to the status notifier
    // while Riverpod still considered this provider initializing — tripping
    // the `_debugAssertNotificationAllowed` assert at startup. The build now
    // defers the sync to a microtask, so this read must complete without
    // throwing.
    container.read(musicSyncServerProvider);

    // Long enough for the deferred sync and the provider's 2s retry timer to
    // both fire while the container is still alive.
    await Future<void>.delayed(const Duration(milliseconds: 2600));

    expect(container.read(musicSyncServerStatusProvider).running, isFalse);
  });

  test('provider-wired server applies a real client overwrite to the library', () async {
    await StoragePrefs.initSeeded({
      kMusicSyncServerAuthCodeKey: 'pair-code',
      kMusicSyncServerDevicesKey: '[]',
      kMusicSyncServerIdKey: 'test-server',
      kMusicSyncServerEnabledKey: true,
      kMusicSyncServerPortKey: 0,
    });
    final container = ProviderContainer();
    final running = Completer<void>();
    final subscription = container.listen(musicSyncServerStatusProvider, (_, next) {
      if (next.running && !running.isCompleted) running.complete();
    }, fireImmediately: true);
    addTearDown(() async {
      subscription.close();
      container.dispose();
    });

    final server = container.read(musicSyncServerProvider);
    await running.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () => throw StateError('provider server did not start'),
    );
    final address = MusicSyncAddress.parse(server.address(0))!;
    final factory = DioFactory();
    final client = MusicSyncClient(
      http: factory.create(profile: ClientProfile.api),
      deviceName: 'test-client',
    );
    addTearDown(() async {
      await client.dispose();
      factory.close();
    });
    client
      ..registerHandler('getEnabledFeatures', (_) => <String, Object?>{'list': false, 'dislike': false})
      ..registerHandler('finished', (_) => null);
    final key = await client.auth(address, 'pair-code', null);
    await client.connect(address, key);
    const track = audio.MusicTrack(id: '1', sourceId: 'test', title: 'Song', artist: 'Singer');

    await client.call('onListSyncAction', [
      <String, Object?>{
        'action': 'list_data_overwrite',
        'data': musicSyncListDataFromState([track], const [], const []),
      },
    ]);

    expect(container.read(musicRecentProvider), [track]);
  });
}
