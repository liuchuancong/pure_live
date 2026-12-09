import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_core/media_core.dart' show PlayerSource, SourceId;
import 'package:pure_live/modules/live/archive/archive_replay_download.dart';
import 'package:pure_live/modules/live/archive/archive_replay_download_controller.dart';

final class _SequentialDownloader implements ArchiveReplayDownloading {
  final List<Completer<File>> completions = [];
  int runs = 0;
  bool cancelled = false;

  @override
  Future<File> run({
    required PlayerSource source,
    required String title,
    required void Function(double? progress) onProgress,
  }) {
    runs++;
    final completion = Completer<File>();
    completions.add(completion);
    return completion.future;
  }

  @override
  void cancel() {
    cancelled = true;
  }

  @override
  Future<void> dispose() async {}
}

final class _DirectoryController extends Notifier<Directory> {
  _DirectoryController(this.initial);

  final Directory initial;

  @override
  Directory build() => initial;

  /// Writes the directory. A notifier may not carry the read-back getter
  /// the setter lint asks for, so the write is a method (tests read `state`).
  // ignore: use_setters_to_change_properties
  void setDirectory(Directory value) => state = value;
}

final class _FakeDownloader implements ArchiveReplayDownloading {
  final Completer<File> completion = Completer<File>();
  int runs = 0;
  int disposals = 0;
  void Function(double?)? progress;
  bool cancelled = false;

  @override
  Future<File> run({
    required PlayerSource source,
    required String title,
    required void Function(double? progress) onProgress,
  }) {
    runs++;
    progress = onProgress;
    return completion.future;
  }

  @override
  void cancel() {
    cancelled = true;
    if (!completion.isCompleted) {
      completion.completeError(ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.network));
    }
  }

  @override
  Future<void> dispose() async {
    disposals++;
    cancel();
    try {
      await completion.future;
    } on Object {
      // The controller has already received the cancellation.
    }
  }
}

final class _CloseGatedSink implements IOSink {
  _CloseGatedSink(this._inner);

  final IOSink _inner;
  final closeStarted = Completer<void>();
  final _closeGate = Completer<void>();

  @override
  void add(List<int> data) => _inner.add(data);

  @override
  Future<void> flush() => _inner.flush();

  @override
  Future<void> close() async {
    if (!closeStarted.isCompleted) closeStarted.complete();
    await _closeGate.future;
    await _inner.close();
  }

  void release() => _closeGate.complete();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _ControlledHttpHeaders implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  String? value(String name) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _ControlledHttpRequest implements HttpClientRequest {
  _ControlledHttpRequest(this.response);

  final HttpClientResponse response;

  @override
  HttpHeaders get headers => _ControlledHttpHeaders();

  @override
  Future<HttpClientResponse> close() async => response;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _ControlledHttpResponse extends Stream<List<int>> implements HttpClientResponse {
  _ControlledHttpResponse(this._stream, {this.contentLength = -1});

  final Stream<List<int>> _stream;

  @override
  int get statusCode => 200;

  @override
  final int contentLength;

  @override
  HttpHeaders get headers => _ControlledHttpHeaders();

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => _stream.listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _ControlledHttpClient implements HttpClient {
  _ControlledHttpClient({this.transferContentLength = -1});

  final int transferContentLength;
  final transfer = StreamController<List<int>>(sync: true);

  @override
  set connectionTimeout(Duration? value) {}

  @override
  Future<HttpClientRequest> getUrl(Uri uri) async =>
      _ControlledHttpRequest(_ControlledHttpResponse(transfer.stream, contentLength: transferContentLength));

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProviderContainer _container(ArchiveReplayDownloading downloader, Directory directory, {bool disposeWithTest = true}) {
  final container = ProviderContainer(
    overrides: [
      archiveReplayDownloadDirectoryProvider.overrideWithValue(directory),
      archiveReplayDownloadProvider.overrideWith(
        () => ArchiveReplayDownloadController(downloaderFactory: (_) => downloader),
      ),
    ],
  );
  if (disposeWithTest) addTearDown(container.dispose);
  return container;
}

void main() {
  test('a replay keeps running without a page and reports its finished file', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-task-');
    addTearDown(() => directory.delete(recursive: true));
    final downloader = _FakeDownloader();
    final container = _container(downloader, directory);
    final controller = container.read(archiveReplayDownloadProvider.notifier);

    final start = controller.start(source: PlayerSource.unknown(), title: '回放');
    expect(container.read(archiveReplayDownloadProvider).isRunning, isTrue);
    await controller.start(source: PlayerSource.unknown(), title: 'duplicate');
    expect(downloader.runs, 1);

    downloader.progress?.call(0.5);
    expect(container.read(archiveReplayDownloadProvider).progress, 0.5);
    final file = File('${directory.path}/replay.ts');
    downloader.completion.complete(file);
    await start;

    final state = container.read(archiveReplayDownloadProvider);
    expect(state.phase, ArchiveReplayDownloadPhase.done);
    expect(state.filePath, file.path);
    expect(state.fileName, 'replay.ts');
    expect(state.progress, isNull);
  });

  test('a cancel waiting for the final sink close keeps the completed replay', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-close-');
    addTearDown(() => directory.delete(recursive: true));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final bytes = [1, 2, 3, 4, 5, 6];
    server.listen((request) async {
      request.response.add(bytes);
      await request.response.close();
    });
    late _CloseGatedSink sink;
    final sinkReady = Completer<_CloseGatedSink>();
    final downloader = ArchiveReplayDownloader(
      directory: directory,
      sinkFactory: (file) {
        sink = _CloseGatedSink(file.openWrite());
        sinkReady.complete(sink);
        return sink;
      },
    );
    addTearDown(downloader.dispose);

    final running = downloader.run(
      source: PlayerSource.of(
        id: SourceId('replay-close'),
        uri: Uri.parse('http://${server.address.address}:${server.port}/replay.mp4'),
      ),
      title: '回放',
      onProgress: (_) {},
    );
    sink = await sinkReady.future;
    await sink.closeStarted.future;
    downloader.cancel();
    sink.release();

    final file = await running;
    expect(file.existsSync(), isTrue);
    expect(await file.readAsBytes(), bytes);
  });

  test('cancel completes when a late chunk arrives without escaping the stream callback', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-late-chunk-');
    addTearDown(() => directory.delete(recursive: true));
    final client = _ControlledHttpClient();
    addTearDown(() async {
      if (!client.transfer.isClosed) await client.transfer.close();
    });
    final escaped = <Object>[];
    final firstChunkReceived = Completer<void>();
    late ArchiveReplayDownloader downloader;
    late File output;
    IOSink? rawSink;
    var subscriptionCancelled = false;
    client.transfer.onCancel = () => subscriptionCancelled = true;
    Object? runError;

    await runZonedGuarded(() async {
      try {
        await HttpOverrides.runZoned(() async {
          downloader = ArchiveReplayDownloader(
            directory: directory,
            sinkFactory: (file) {
              output = file;
              return rawSink = file.openWrite();
            },
          );
          final running = downloader.run(
            source: PlayerSource.of(
              id: SourceId('replay-late-chunk'),
              uri: Uri.parse('http://controlled.test/replay.mp4'),
            ),
            title: '回放',
            onProgress: (_) {
              if (!firstChunkReceived.isCompleted) firstChunkReceived.complete();
            },
          );
          client.transfer.add(const [1, 2, 3]);
          await firstChunkReceived.future.timeout(const Duration(seconds: 2));
          downloader.cancel();
          client.transfer.add(const [4, 5, 6]);
          await expectLater(
            running.timeout(const Duration(seconds: 2)),
            throwsA(
              isA<ArchiveReplayDownloadException>().having(
                (error) => error.code,
                'code',
                ArchiveReplayDownloadFailure.network,
              ),
            ),
          );
        }, createHttpClient: (_) => client);
      } on Object catch (error) {
        runError = error;
      }
    }, (error, stack) => escaped.add(error));

    // Keep the deliberately failing pre-fix regression from leaking an open
    // temporary file while its run is stuck on the uncompleted pipe.
    if (downloader.isRunning) {
      try {
        await rawSink?.close();
      } on Object {
        // The assertion below still reports the unfinished download.
      }
    }
    expect(escaped, isEmpty, reason: 'the late chunk must not escape the stream callback');
    expect(runError, isNull, reason: 'the cancelled run must finish instead of timing out');
    expect(subscriptionCancelled, isTrue);
    expect(File('${output.path}.part').existsSync(), isFalse);
    expect(output.existsSync(), isFalse);
    expect(directory.listSync(), isEmpty);
  }, timeout: const Timeout(Duration(seconds: 10)));

  test('a normally closed short replay body fails instead of publishing a file', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-short-body-');
    addTearDown(() => directory.delete(recursive: true));
    final client = _ControlledHttpClient(transferContentLength: 6);
    addTearDown(() async {
      if (!client.transfer.isClosed) await client.transfer.close();
    });
    late ArchiveReplayDownloader downloader;

    await HttpOverrides.runZoned(() async {
      downloader = ArchiveReplayDownloader(directory: directory);
      addTearDown(downloader.dispose);
      final running = downloader.run(
        source: PlayerSource.of(id: SourceId('replay-short-body'), uri: Uri.parse('http://controlled.test/replay.mp4')),
        title: '回放',
        onProgress: (_) {},
      );
      client.transfer.add(const [1, 2, 3]);
      await client.transfer.close();

      await expectLater(
        running.timeout(const Duration(seconds: 2)),
        throwsA(
          isA<ArchiveReplayDownloadException>().having(
            (error) => error.code,
            'code',
            ArchiveReplayDownloadFailure.network,
          ),
        ),
      );
      expect(directory.listSync(), isEmpty);
    }, createHttpClient: (_) => client);
  }, timeout: const Timeout(Duration(seconds: 10)));

  test('cancel completes when the response ends without another chunk', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-cancel-done-');
    addTearDown(() => directory.delete(recursive: true));
    final client = _ControlledHttpClient();
    addTearDown(() async {
      if (!client.transfer.isClosed) await client.transfer.close();
    });
    late ArchiveReplayDownloader downloader;
    final firstChunkReceived = Completer<void>();

    await HttpOverrides.runZoned(() async {
      downloader = ArchiveReplayDownloader(directory: directory);
      addTearDown(downloader.dispose);
      final running = downloader.run(
        source: PlayerSource.of(
          id: SourceId('replay-cancel-done'),
          uri: Uri.parse('http://controlled.test/replay.mp4'),
        ),
        title: '回放',
        onProgress: (_) {
          if (!firstChunkReceived.isCompleted) firstChunkReceived.complete();
        },
      );
      client.transfer.add(const [1, 2, 3]);
      await firstChunkReceived.future.timeout(const Duration(seconds: 2));
      downloader.cancel();
      await client.transfer.close();

      await expectLater(
        running.timeout(const Duration(seconds: 2)),
        throwsA(
          isA<ArchiveReplayDownloadException>().having(
            (error) => error.code,
            'code',
            ArchiveReplayDownloadFailure.network,
          ),
        ),
      );
      expect(directory.listSync(), isEmpty);
    }, createHttpClient: (_) => client);
  }, timeout: const Timeout(Duration(seconds: 10)));

  test('a refused playlist is kept as a retryable failed task', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-failure-');
    addTearDown(() => directory.delete(recursive: true));
    final downloader = _FakeDownloader();
    final container = _container(downloader, directory);

    final start = container
        .read(archiveReplayDownloadProvider.notifier)
        .start(source: PlayerSource.unknown(), title: '加密回放');
    downloader.completion.completeError(ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.encrypted));
    await start;

    final state = container.read(archiveReplayDownloadProvider);
    expect(state.phase, ArchiveReplayDownloadPhase.failed);
    expect(state.error, ArchiveReplayDownloadFailure.encrypted);
    expect(state.title, '加密回放');
  });

  test('cancel waits for the transfer and does not call it a network failure', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-cancel-');
    addTearDown(() => directory.delete(recursive: true));
    final downloader = _FakeDownloader();
    final container = _container(downloader, directory);
    final controller = container.read(archiveReplayDownloadProvider.notifier);
    final start = controller.start(source: PlayerSource.unknown(), title: '回放');

    await controller.cancel();
    await start;

    expect(downloader.cancelled, isTrue);
    expect(container.read(archiveReplayDownloadProvider).phase, ArchiveReplayDownloadPhase.canceled);
  });

  test('a synchronous restart keeps cancel waiting for the replacement transfer', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-restart-');
    addTearDown(() => directory.delete(recursive: true));
    final downloader = _SequentialDownloader();
    final container = _container(downloader, directory);
    final controller = container.read(archiveReplayDownloadProvider.notifier);
    late Future<void> secondStart;
    container.listen(archiveReplayDownloadProvider, (previous, next) {
      if (next.phase == ArchiveReplayDownloadPhase.done && downloader.runs == 1) {
        secondStart = controller.start(source: PlayerSource.unknown(), title: '第二条回放');
      }
    });

    final firstStart = controller.start(source: PlayerSource.unknown(), title: '第一条回放');
    downloader.completions.single.complete(File('${directory.path}/first.ts'));
    await firstStart;
    expect(downloader.runs, 2);

    var cancelFinished = false;
    final cancelling = controller.cancel().then((_) => cancelFinished = true);
    await Future<void>.delayed(Duration.zero);
    final waitedForReplacement = !cancelFinished;
    downloader.completions[1].completeError(ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.network));
    await cancelling;
    await secondStart;

    expect(downloader.cancelled, isTrue);
    expect(waitedForReplacement, isTrue);
    expect(container.read(archiveReplayDownloadProvider).phase, ArchiveReplayDownloadPhase.canceled);
  });

  test('a binary replay is copied without UTF-8 decoding or a duplicate request', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-binary-');
    addTearDown(() => directory.delete(recursive: true));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final bytes = [0, 0, 0, 24, 0x66, 0x74, 0x79, 0x70, 0xff, 0x80, 0x00];
    var requests = 0;
    server.listen((request) async {
      requests++;
      request.response.headers.contentType = ContentType('video', 'mp4');
      request.response.add(bytes);
      await request.response.close();
    });
    final downloader = ArchiveReplayDownloader(directory: directory);
    addTearDown(downloader.dispose);

    final file = await downloader.run(
      source: PlayerSource.of(
        id: SourceId('replay-binary'),
        uri: Uri.parse('http://${server.address.address}:${server.port}/replay.mp4'),
      ),
      title: '回放',
      onProgress: (_) {},
    );

    expect(await file.readAsBytes(), bytes);
    expect(requests, 1);
  });

  test('an extensionless binary replay is sniffed without decoding its body', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-binary-sniff-');
    addTearDown(() => directory.delete(recursive: true));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final bytes = [0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70, 0xff, 0xfe, 0xfd];
    var requests = 0;
    server.listen((request) async {
      requests++;
      request.response.headers.contentType = ContentType('video', 'mp4');
      request.response.add(bytes);
      await request.response.close();
    });
    final downloader = ArchiveReplayDownloader(directory: directory);
    addTearDown(downloader.dispose);

    final file = await downloader.run(
      source: PlayerSource.of(
        id: SourceId('replay-binary-sniff'),
        uri: Uri.parse('http://${server.address.address}:${server.port}/replay'),
      ),
      title: '回放',
      onProgress: (_) {},
    );

    expect(await file.readAsBytes(), bytes);
    expect(requests, 1);
  });

  test('an extensionless replay continues the response that passed the sniff', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-single-request-');
    addTearDown(() => directory.delete(recursive: true));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final bytes = [0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70, 0xff, 0xfe, 0xfd];
    var requests = 0;
    server.listen((request) async {
      requests++;
      if (requests > 1) {
        request.response.statusCode = HttpStatus.forbidden;
      } else {
        request.response.headers.contentType = ContentType('video', 'mp4');
        request.response.add(bytes);
      }
      await request.response.close();
    });
    final downloader = ArchiveReplayDownloader(directory: directory);
    addTearDown(downloader.dispose);

    final file = await downloader.run(
      source: PlayerSource.of(
        id: SourceId('replay-single-request'),
        uri: Uri.parse('http://${server.address.address}:${server.port}/replay'),
      ),
      title: '回放',
      onProgress: (_) {},
    );

    expect(await file.readAsBytes(), bytes);
    expect(requests, 1);
  });

  for (final scenario in [
    (name: 'an HTML error body is not a playlist', path: 'replay.m3u8', body: '<html>sign in</html>', playlist: true),
    (name: 'an empty playlist has no media to download', path: 'replay.m3u8', body: '', playlist: true),
    (
      name: 'a header-only media list is not downloaded as a file',
      path: 'replay.m3u8',
      body: '#EXTM3U\n',
      playlist: true,
    ),
    (name: 'an empty progressive response is not a finished replay', path: 'replay', body: '', playlist: false),
  ]) {
    test(scenario.name, () async {
      final directory = await Directory.systemTemp.createTemp('pure-live-replay-invalid-body-');
      addTearDown(() => directory.delete(recursive: true));
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      var requests = 0;
      server.listen((request) async {
        requests++;
        if (scenario.playlist) {
          request.response.headers.contentType = ContentType('application', 'vnd.apple.mpegurl');
        }
        request.response.write(scenario.body);
        await request.response.close();
      });
      final downloader = ArchiveReplayDownloader(directory: directory);
      addTearDown(downloader.dispose);

      await expectLater(
        downloader
            .run(
              source: PlayerSource.of(
                id: SourceId('replay-invalid-body'),
                uri: Uri.parse('http://${server.address.address}:${server.port}/${scenario.path}'),
              ),
              title: '回放',
              onProgress: (_) {},
            )
            .timeout(const Duration(seconds: 2)),
        throwsA(
          isA<ArchiveReplayDownloadException>().having(
            (error) => error.code,
            'code',
            scenario.playlist ? ArchiveReplayDownloadFailure.playlist : ArchiveReplayDownloadFailure.network,
          ),
        ),
      );

      expect(requests, 1);
      expect(directory.listSync(), isEmpty);
    });
  }

  test('a self-referencing master playlist fails after a bounded read', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-master-loop-');
    addTearDown(() => directory.delete(recursive: true));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var requests = 0;
    server.listen((request) async {
      requests++;
      if (requests >= 10) {
        request.response.statusCode = HttpStatus.internalServerError;
      } else {
        request.response.headers.contentType = ContentType('application', 'vnd.apple.mpegurl');
        request.response.write('#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1000\nmaster.m3u8\n');
      }
      await request.response.close();
    });
    final downloader = ArchiveReplayDownloader(directory: directory);
    addTearDown(downloader.dispose);

    await expectLater(
      downloader
          .run(
            source: PlayerSource.of(
              id: SourceId('replay-master-loop'),
              uri: Uri.parse('http://${server.address.address}:${server.port}/master.m3u8'),
            ),
            title: '回放',
            onProgress: (_) {},
          )
          .timeout(const Duration(seconds: 2)),
      throwsA(
        isA<ArchiveReplayDownloadException>().having(
          (error) => error.code,
          'code',
          ArchiveReplayDownloadFailure.playlist,
        ),
      ),
    );

    expect(requests, lessThan(3));
    expect(directory.listSync(), isEmpty);
  });

  test('a chained master playlist stops after one redirect', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-master-chain-');
    addTearDown(() => directory.delete(recursive: true));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final paths = <String>[];
    server.listen((request) async {
      paths.add(request.uri.path);
      request.response.headers.contentType = ContentType('application', 'vnd.apple.mpegurl');
      switch (request.uri.path) {
        case '/first.m3u8':
          request.response.write('#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1000\nsecond.m3u8\n');
        case '/second.m3u8':
          request.response.write('#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1000\nthird.m3u8\n');
        default:
          request.response.statusCode = HttpStatus.internalServerError;
      }
      await request.response.close();
    });
    final downloader = ArchiveReplayDownloader(directory: directory);
    addTearDown(downloader.dispose);

    await expectLater(
      downloader.run(
        source: PlayerSource.of(
          id: SourceId('replay-master-chain'),
          uri: Uri.parse('http://${server.address.address}:${server.port}/first.m3u8'),
        ),
        title: '回放',
        onProgress: (_) {},
      ),
      throwsA(
        isA<ArchiveReplayDownloadException>().having(
          (error) => error.code,
          'code',
          ArchiveReplayDownloadFailure.playlist,
        ),
      ),
    );

    expect(paths, ['/first.m3u8', '/second.m3u8']);
    expect(directory.listSync(), isEmpty);
  });

  test('one master redirect still joins its selected media playlist', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-master-');
    addTearDown(() => directory.delete(recursive: true));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final segment = [0x47, 0x00, 0x01, 0xff];
    final paths = <String>[];
    server.listen((request) async {
      paths.add(request.uri.path);
      request.response.headers.contentType = ContentType('application', 'vnd.apple.mpegurl');
      switch (request.uri.path) {
        case '/master.m3u8':
          request.response.write(
            '#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1000\nlow.m3u8\n'
            '#EXT-X-STREAM-INF:BANDWIDTH=4000\nhigh.m3u8\n',
          );
        case '/high.m3u8':
          request.response.write('#EXTM3U\n#EXTINF:4.0,\nsegment.ts\n');
        case '/segment.ts':
          request.response.headers.contentType = ContentType('video', 'mp2t');
          request.response.add(segment);
        default:
          request.response.statusCode = HttpStatus.notFound;
      }
      await request.response.close();
    });
    final downloader = ArchiveReplayDownloader(directory: directory);
    addTearDown(downloader.dispose);

    final file = await downloader.run(
      source: PlayerSource.of(
        id: SourceId('replay-master'),
        uri: Uri.parse('http://${server.address.address}:${server.port}/master.m3u8'),
      ),
      title: '回放',
      onProgress: (_) {},
    );

    expect(await file.readAsBytes(), segment);
    expect(paths, ['/master.m3u8', '/high.m3u8', '/segment.ts']);
  });

  test('changing the download directory releases the previous idle downloader', () async {
    final firstDirectory = await Directory.systemTemp.createTemp('pure-live-replay-first-dir-');
    final secondDirectory = await Directory.systemTemp.createTemp('pure-live-replay-second-dir-');
    addTearDown(() => firstDirectory.delete(recursive: true));
    addTearDown(() => secondDirectory.delete(recursive: true));
    final first = _FakeDownloader();
    final second = _FakeDownloader();
    final directoryProvider = NotifierProvider<_DirectoryController, Directory>(
      () => _DirectoryController(firstDirectory),
    );
    final container = ProviderContainer(
      overrides: [
        directoryProvider,
        archiveReplayDownloadDirectoryProvider.overrideWith((ref) => ref.watch(directoryProvider)),
        archiveReplayDownloadProvider.overrideWith(
          () => ArchiveReplayDownloadController(
            downloaderFactory: (directory) => identical(directory, firstDirectory) ? first : second,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(archiveReplayDownloadProvider.notifier);

    final firstStart = controller.start(source: PlayerSource.unknown(), title: '第一次回放');
    first.completion.complete(File('${firstDirectory.path}/replay.ts'));
    await firstStart;
    container.read(directoryProvider.notifier).setDirectory(secondDirectory);
    final secondStart = controller.start(source: PlayerSource.unknown(), title: '第二次回放');
    second.completion.complete(File('${secondDirectory.path}/replay.ts'));
    await secondStart;

    expect(first.disposals, 1);
    expect(second.runs, 1);
    expect(container.read(archiveReplayDownloadProvider).filePath, '${secondDirectory.path}/replay.ts');
  });

  test('the window scope stops its transfer when the container goes away', () async {
    final directory = await Directory.systemTemp.createTemp('pure-live-replay-dispose-');
    addTearDown(() => directory.delete(recursive: true));
    final downloader = _FakeDownloader();
    final container = _container(downloader, directory, disposeWithTest: false);
    final start = container
        .read(archiveReplayDownloadProvider.notifier)
        .start(source: PlayerSource.unknown(), title: '回放');

    container.dispose();
    await start;

    expect(downloader.disposals, 1);
    expect(downloader.cancelled, isTrue);
  });
}
