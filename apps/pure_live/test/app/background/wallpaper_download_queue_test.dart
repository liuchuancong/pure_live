import 'dart:async' show Completer, StreamController, unawaited;
import 'dart:io' show Directory, File;
import 'dart:typed_data' show Uint8List;

import 'package:dio/dio.dart' show Headers, HttpClientAdapter, RequestOptions, ResponseBody;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_net/live_net.dart' show DioFactory;
import 'package:live_platform/live_platform.dart' show PlatformBootstrap;
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:path/path.dart' as p;
import 'package:pure_live/app/background/library/wallpaper_download_queue.dart';
import 'package:pure_live/app/providers/boot/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/providers/network/network_providers.dart' show networkFactoryProvider;
import 'package:pure_live/app/providers/settings/storage_folder_provider.dart' show AppFolders, StorageFolder;
import 'package:pure_live/infrastructure/infrastructure.dart' show AppPaths, StoragePaths;

late AppPaths appPaths;

void main() {
  setUpAll(() async {
    final root = await Directory.systemTemp.createTemp('pure-live-wallpaper-paths-');
    addTearDown(() => root.delete(recursive: true));
    final runtime = PlatformBootstrap.init(appNamespace: 'pure_live', debug: true);
    appPaths = AppPaths(await StoragePaths.resolve(environment: runtime.environment, dataDirOverride: root.path));
  });

  test('pausing keeps the partial file and never publishes a normally closed stream', () async {
    final fixture = await _fixture();
    final task = fixture.start();
    final response = await fixture.adapter.firstResponse;
    response.add(Uint8List.fromList([1, 2, 3]));
    await fixture.firstChunk;

    await fixture.controller.pause(task.id);
    await response.finish();
    await _letFileOperationsLand();

    final paused = fixture.container.read(wallpaperDownloadsProvider).single;
    expect(paused.phase, WallpaperDownloadPhase.paused);
    expect(File('${fixture.target}.part').existsSync(), isTrue);
    expect(File(fixture.target).existsSync(), isFalse);
  });

  test('resuming immediately waits for the old transfer before replacing its partial file', () async {
    final fixture = await _fixture();
    final task = fixture.start();
    final first = await fixture.adapter.firstResponse;
    first.add(Uint8List.fromList([1, 2, 3]));
    await fixture.firstChunk;

    final pausing = fixture.controller.pause(task.id);
    final resuming = fixture.controller.resume(task.id);
    await pausing;
    final second = await fixture.adapter.secondResponse;
    second.add(Uint8List.fromList([4, 5, 6]));
    await second.finish();
    await resuming;

    expect(fixture.container.read(wallpaperDownloadsProvider).single.phase, WallpaperDownloadPhase.done);
    expect(await File(fixture.target).readAsBytes(), [4, 5, 6]);
    expect(File('${fixture.target}.part').existsSync(), isFalse);
  });

  test('a normally closed short body fails instead of publishing an incomplete file', () async {
    final fixture = await _fixture(firstLength: 6);
    fixture.start();
    final response = await fixture.adapter.firstResponse;
    response.add(Uint8List.fromList([1, 2, 3]));
    await fixture.firstChunk;
    await response.finish();
    await _letFileOperationsLand();

    final failed = fixture.container.read(wallpaperDownloadsProvider).single;
    expect(failed.phase, WallpaperDownloadPhase.failed);
    expect(File('${fixture.target}.part').existsSync(), isFalse);
    expect(File(fixture.target).existsSync(), isFalse);
  });

  test('removing a running download cannot recreate its file when the stream closes normally', () async {
    final fixture = await _fixture();
    final task = fixture.start();
    final response = await fixture.adapter.firstResponse;
    response.add(Uint8List.fromList([1, 2, 3]));
    await fixture.firstChunk;

    await fixture.controller.remove(task.id);
    await response.finish();
    await _letFileOperationsLand();

    expect(fixture.container.read(wallpaperDownloadsProvider), isEmpty);
    expect(File('${fixture.target}.part').existsSync(), isFalse);
    expect(File(fixture.target).existsSync(), isFalse);
  });
}

Future<void> _letFileOperationsLand() => Future<void>.delayed(const Duration(milliseconds: 100));

Future<_Fixture> _fixture({int firstLength = 3}) async {
  await StoragePrefs.initSeeded({kWallpaperDownloadsKey: '[]'});
  final folder = await Directory.systemTemp.createTemp('pure-live-wallpaper-download-');
  addTearDown(() => folder.delete(recursive: true));
  final adapter = _StreamAdapter(firstLength: firstLength);
  final container = ProviderContainer(
    overrides: [
      appPathsProvider.overrideWithValue(AppFolders(appPaths, {StorageFolder.wallpapers: folder.path})),
      networkFactoryProvider.overrideWith((ref) => DioFactory(adapterFactory: (route) => adapter)),
    ],
  );
  addTearDown(container.dispose);
  final firstChunk = Completer<void>();
  container.listen(wallpaperDownloadsProvider, (_, tasks) {
    if (tasks.isNotEmpty && tasks.first.received > 0 && !firstChunk.isCompleted) {
      firstChunk.complete();
    }
  });
  return _Fixture(
    container,
    adapter,
    p.join(folder.path, 'picture.jpg'),
    firstChunk.future,
    container.read(wallpaperDownloadsProvider.notifier),
  );
}

final class _Fixture {
  _Fixture(this.container, this.adapter, this.target, this.firstChunk, this.controller);

  final ProviderContainer container;
  final _StreamAdapter adapter;
  final String target;
  final Future<void> firstChunk;
  final WallpaperDownloadsController controller;

  WallpaperDownloadTask start() {
    final task = controller
        .enqueueUrl(
          title: 'Picture',
          url: 'https://example.test/picture.jpg',
          fileName: p.basename(target),
          kind: WallpaperDownloadKind.image,
        )
        .task;
    return task;
  }
}

final class _StreamAdapter implements HttpClientAdapter {
  _StreamAdapter({this.firstLength = 3});

  final int firstLength;
  final first = Completer<_ControlledResponse>();
  final second = Completer<_ControlledResponse>();
  var _calls = 0;

  Future<_ControlledResponse> get firstResponse => first.future;

  Future<_ControlledResponse> get secondResponse => second.future;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final firstCall = _calls++ == 0;
    final response = _ControlledResponse(firstCall ? firstLength : 3);
    if (firstCall) {
      first.complete(response);
    } else {
      second.complete(response);
    }
    return response.body;
  }

  @override
  void close({bool force = false}) {}
}

final class _ControlledResponse {
  _ControlledResponse(this.contentLength);

  final int contentLength;
  final controller = StreamController<Uint8List>();
  late final body = ResponseBody(
    controller.stream,
    200,
    headers: {
      Headers.contentLengthHeader: ['$contentLength'],
    },
    onClose: () => unawaited(controller.close()),
  );

  void add(Uint8List bytes) {
    controller.add(bytes);
  }

  Future<void> finish() => controller.close();
}
