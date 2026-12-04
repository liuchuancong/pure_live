// The huya download queue's offline half: what a session's restart does to
// rows left mid-flight, and the queue verbs that answer without the wire —
// the network half needs a live station and stays out of these.

import 'dart:async' show Completer;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:io' show Directory, File, FileLock, FileMode, FileSystemException;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show PlatformBootstrap;
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:live_vod/live_vod.dart' show HuyaVideo, HuyaVideoDetail, HuyaVideoQuality;
import 'package:path/path.dart' as p;
import 'package:pure_live/app/providers/boot/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/providers/settings/storage_folder_provider.dart' show AppFolders;
import 'package:pure_live/infrastructure/infrastructure.dart' show AppPaths, StoragePaths;
import 'package:pure_live/modules/huya/controller/huya_downloads.dart';

HuyaDownloadItem _item(String id, HuyaDownloadPhase phase) => HuyaDownloadItem(
  videoId: id,
  title: '直播回放 $id',
  qualityId: 'source',
  fileName: '$id.mp4',
  filePath: 'C:\nowhere\$id.mp4',
  phase: phase,
  stamp: 1000,
);

Future<ProviderContainer> _container(List<HuyaDownloadItem> seed, {HuyaVideoDetailResolver? resolve}) async {
  await StoragePrefs.initSeeded({
    kHuyaDownloadsKey: jsonEncode([for (final item in seed) item.toJson()]),
  });
  final container = ProviderContainer(
    overrides: [
      appPathsProvider.overrideWithValue(AppFolders(_appPaths, const {})),
      if (resolve != null) huyaVideoDetailResolverProvider.overrideWithValue(resolve),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

late AppPaths _appPaths;

void main() {
  late Directory storageRoot;

  setUpAll(() async {
    storageRoot = await Directory.systemTemp.createTemp('pure-live-huya-paths-');
    final runtime = PlatformBootstrap.init(appNamespace: 'pure_live', debug: true);
    _appPaths = AppPaths(
      await StoragePaths.resolve(environment: runtime.environment, dataDirOverride: storageRoot.path),
    );
  });

  tearDownAll(() async {
    await storageRoot.delete(recursive: true);
  });

  test('HLS is rejected before a playlist can become a finished download', () async {
    final container = await _container([], resolve: (_) async => _detail(_hls));
    final controller = container.read(huyaDownloadsProvider.notifier);

    final result = await controller.download(videoId: 'hls', title: 'HLS', qualityId: 'source');

    expect(result.outcome, HuyaDownloadEnqueue.unsupported);
    expect(container.read(huyaDownloadsProvider), isEmpty);
  });

  test('a signed progressive URL keeps a safe mp4 extension', () async {
    final container = await _container([], resolve: (_) async => _detail(_mp4));
    final controller = container.read(huyaDownloadsProvider.notifier);

    final result = await controller.download(videoId: 'mp4', title: 'MP4', qualityId: 'source');
    await controller.pauseAll();

    expect(result.outcome, HuyaDownloadEnqueue.queued);
    expect(container.read(huyaDownloadsProvider).single.fileName, endsWith('.mp4'));
    expect(container.read(huyaDownloadsProvider).single.fileName, isNot(contains('?')));
  });

  test('a session restart reads the stored rows and parks the running one', () async {
    final container = await _container([
      _item('done', HuyaDownloadPhase.done),
      _item('fly', HuyaDownloadPhase.running),
    ]);
    final items = container.read(huyaDownloadsProvider);
    expect(items.map((item) => item.videoId), ['done', 'fly']);
    // The bytes a previous session was writing stay on the disk; the row
    // waits for the viewer's own resume, mid-flight is never pretended.
    expect(items[1].phase, HuyaDownloadPhase.paused);
  });

  test('taskOf answers the row it keeps', () async {
    final container = await _container([_item('only', HuyaDownloadPhase.paused)]);
    final controller = container.read(huyaDownloadsProvider.notifier);
    expect(controller.taskOf('only')?.videoId, 'only');
    expect(controller.taskOf('absent'), isNull);
  });

  test('clearFinished drops the done rows and keeps the rest', () async {
    final container = await _container([
      _item('kept', HuyaDownloadPhase.paused),
      _item('spent', HuyaDownloadPhase.done),
    ]);
    await container.read(huyaDownloadsProvider.notifier).clearFinished();
    expect(container.read(huyaDownloadsProvider).map((item) => item.videoId), ['kept']);
    final stored = jsonDecode(StoragePrefs.getString(kHuyaDownloadsKey)!) as List<Object?>;
    expect((stored.single! as Map<String, Object?>)['videoId'], 'kept');
  });

  test('remove drops a parked row and its record', () async {
    final container = await _container([_item('gone', HuyaDownloadPhase.paused)]);
    await container.read(huyaDownloadsProvider.notifier).remove('gone');
    expect(container.read(huyaDownloadsProvider), isEmpty);
    expect(StoragePrefs.getString(kHuyaDownloadsKey), jsonEncode(<Object?>[]));
  });

  test('a failed file delete keeps the task record', () async {
    final folder = await Directory.systemTemp.createTemp('pure-live-huya-delete-');
    final file = File('${folder.path}/locked.mp4');
    await file.writeAsString('keep');
    final lock = await file.open(mode: FileMode.write);
    // The explicit mode documents the Windows delete fixture.
    // ignore: avoid_redundant_argument_values
    await lock.lock(FileLock.exclusive);
    addTearDown(() async {
      await lock.close();
      await folder.delete(recursive: true);
    });
    final blocked = _item('gone', HuyaDownloadPhase.done).toJson()..['filePath'] = file.path;
    final container = await _container([HuyaDownloadItem.fromJson(blocked)]);

    await expectLater(
      container.read(huyaDownloadsProvider.notifier).remove('gone', deleteFile: true),
      throwsA(isA<FileSystemException>()),
    );

    expect(container.read(huyaDownloadsProvider).single.videoId, 'gone');
  });

  test('a concurrent remove and clear cannot race the locked delete', () async {
    final folder = await Directory.systemTemp.createTemp('pure-live-huya-remove-race-');
    final file = File(p.join(folder.path, 'locked.mp4'));
    await file.writeAsString('keep');
    final lock = await file.open(mode: FileMode.write);
    // Windows needs an explicit mode for this locked-delete fixture.
    // ignore: avoid_redundant_argument_values
    await lock.lock(FileLock.exclusive);
    addTearDown(() async {
      await lock.close();
      await folder.delete(recursive: true);
    });
    final blocked = _item('gone', HuyaDownloadPhase.done).toJson()..['filePath'] = file.path;
    final container = await _container([HuyaDownloadItem.fromJson(blocked)]);
    final controller = container.read(huyaDownloadsProvider.notifier);

    final first = controller.remove('gone', deleteFile: true);
    final second = controller.remove('gone', deleteFile: true);
    await controller.clearFinished();

    await expectLater(first, throwsA(isA<FileSystemException>()));
    await second;
    expect(container.read(huyaDownloadsProvider).single.videoId, 'gone');
  });

  test('pauseAll also parks tasks waiting for a lane', () async {
    final container = await _container([
      _item('queued', HuyaDownloadPhase.queued),
      _item('parked', HuyaDownloadPhase.paused),
    ]);
    await container.read(huyaDownloadsProvider.notifier).pauseAll();
    expect(container.read(huyaDownloadsProvider).map((item) => item.phase), everyElement(HuyaDownloadPhase.paused));
  });

  test('a store the reader cannot parse starts the queue empty', () async {
    await StoragePrefs.initSeeded({kHuyaDownloadsKey: 'not json at all'});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(huyaDownloadsProvider), isEmpty);
  });

  test('resuming the queue keeps one download in the lane', () async {
    final api = _GatedVideoApi();
    addTearDown(api.release);
    final container = await _container([
      _item('first', HuyaDownloadPhase.paused),
      _item('second', HuyaDownloadPhase.paused),
    ], resolve: api.detail);
    final controller = container.read(huyaDownloadsProvider.notifier);
    addTearDown(controller.pauseAll);

    await controller.resumeAll();
    await pumpEventQueue();

    expect(api.calls, ['first']);
    expect(container.read(huyaDownloadsProvider).map((item) => item.phase), [
      HuyaDownloadPhase.running,
      HuyaDownloadPhase.queued,
    ]);
  });

  test('deleting a resolver-gated download releases the lane without its answer', () async {
    final api = _GatedVideoApi();
    addTearDown(api.release);
    final container = await _container([
      _item('first', HuyaDownloadPhase.paused),
      _item('second', HuyaDownloadPhase.paused),
    ], resolve: api.detail);
    final controller = container.read(huyaDownloadsProvider.notifier);
    addTearDown(controller.pauseAll);
    await controller.resumeAll();
    await pumpEventQueue();
    expect(api.calls, ['first']);

    await controller.remove('first');
    await pumpEventQueue();

    expect(api.calls, ['first', 'second']);
    expect(container.read(huyaDownloadsProvider).single.videoId, 'second');
    expect(container.read(huyaDownloadsProvider).single.phase, HuyaDownloadPhase.running);
  });

  test('deleting the running download starts the next queued row', () async {
    final api = _GatedVideoApi();
    addTearDown(api.release);
    final container = await _container([
      _item('first', HuyaDownloadPhase.paused),
      _item('second', HuyaDownloadPhase.paused),
    ], resolve: api.detail);
    final controller = container.read(huyaDownloadsProvider.notifier);
    addTearDown(controller.pauseAll);
    await controller.resumeAll();
    await pumpEventQueue();
    expect(api.calls, ['first']);

    api.release();
    await controller.remove('first');
    await _until(() => api.calls.length == 2);

    expect(api.calls, ['first', 'second']);
    expect(container.read(huyaDownloadsProvider).single.videoId, 'second');
    expect(container.read(huyaDownloadsProvider).single.phase, HuyaDownloadPhase.running);
  });

  test('a stored task whose file name carried a URL query string is repaired on load', () async {
    final dirtyPath = p.join(_appPaths.videos.path, '王多多S13解说高能时刻TOP5！.mp4?bitrate=502&client=109&');
    final dirty = HuyaDownloadItem(
      videoId: '938645084',
      title: '王多多S13解说高能时刻TOP5！',
      qualityId: '350',
      fileName: '王多多S13解说高能时刻TOP5！.mp4?bitrate=502&client=109&',
      filePath: dirtyPath,
      phase: HuyaDownloadPhase.paused,
      stamp: 2000,
      received: 123,
    );
    final container = await _container([dirty]);
    final restored = container.read(huyaDownloadsProvider).single;

    expect(restored.fileName, '王多多S13解说高能时刻TOP5！.mp4');
    expect(restored.filePath, isNot(contains('?')));
    expect(restored.filePath, endsWith('.mp4'));
    expect(restored.received, 0);
  });
}

const _hls = HuyaVideoQuality(
  id: 'source',
  label: 'source',
  url: 'https://media.huya.test/playlist.m3u8?token=a',
  format: 'm3u8',
);
const _mp4 = HuyaVideoQuality(id: 'source', label: 'source', url: 'https://media.huya.test/video.mp4?token=a');

HuyaVideoDetail _detail(HuyaVideoQuality quality) => HuyaVideoDetail(
  video: const HuyaVideo(id: 'video', title: 'Video'),
  qualities: [quality],
);

Future<void> _until(bool Function() test) async {
  for (var i = 0; i < 200; i++) {
    if (test()) return;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  fail('the awaited condition never came');
}

final class _GatedVideoApi {
  final List<String> calls = [];
  final Map<String, Completer<void>> _gates = {};

  Future<HuyaVideoDetail> detail(String id) async {
    calls.add(id);
    final gate = _gates.putIfAbsent(id, Completer.new);
    await gate.future;
    throw StateError('the gated run stops here');
  }

  void release() {
    for (final gate in _gates.values) {
      if (!gate.isCompleted) gate.complete();
    }
  }
}
