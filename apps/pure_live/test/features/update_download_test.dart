import 'dart:async' show Completer, StreamController, unawaited;
import 'dart:io' show Directory, File;
import 'dart:typed_data' show Uint8List;

import 'package:desen_ui/desen_ui.dart';
import 'package:dio/dio.dart' show Headers, HttpClientAdapter, RequestOptions, ResponseBody;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_net/live_net.dart' show DioFactory;
import 'package:live_platform/live_platform.dart' show PlatformBootstrap;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:pure_live/app/providers/boot/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/providers/network/network_providers.dart' show networkFactoryProvider;
import 'package:pure_live/app/providers/settings/storage_folder_provider.dart' show AppFolders, StorageFolder;
import 'package:pure_live/features/version/release_builds.dart' show PackageKind, ReleaseBuild, ReleasePlatform;
import 'package:pure_live/features/version/update_download.dart' show UpdateDownloadDialog;
import 'package:pure_live/infrastructure/infrastructure.dart' show AppPaths, StoragePaths;
import 'package:pure_live/l10n/translations.g.dart';

late AppPaths appPaths;

void main() {
  setUpAll(() async {
    final root = await Directory.systemTemp.createTemp('pure-live-update-paths-');
    addTearDown(() => root.delete(recursive: true));
    final runtime = PlatformBootstrap.init(appNamespace: 'pure_live', debug: true);
    appPaths = AppPaths(await StoragePaths.resolve(environment: runtime.environment, dataDirOverride: root.path));
  });

  testWidgets('cancelling before the connection answers stops the pending request', (tester) async {
    final fixture = await _pumpDialog(tester, holdOpen: true);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect(fixture.adapter.fetchStarted.isCompleted, isTrue);

    await tester.tap(find.byType(DsButton));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));

    expect(fixture.adapter.cancelled, isTrue);
    expect(File(fixture.target).existsSync(), isFalse);
    expect(File('${fixture.target}.part').existsSync(), isFalse);

    fixture.adapter.releaseOpen();
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  });

  testWidgets('cancelling an open response never publishes its partial package', (tester) async {
    final fixture = await _pumpDialog(tester);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect(fixture.adapter.responseCreated.isCompleted, isTrue);
    final response = fixture.adapter.response;
    await tester.runAsync(() async {
      response.add(Uint8List.fromList([1, 2, 3]));
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });

    await tester.tap(find.byType(DsButton));
    await tester.pump();
    for (var attempt = 0; attempt < 5; attempt++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    }
    await tester.pump();

    expect(fixture.adapter.cancelled, isTrue);
    expect(File(fixture.target).existsSync(), isFalse);
    expect(File('${fixture.target}.part').existsSync(), isFalse);
  });

  testWidgets('a normally closed short body fails instead of publishing an installer', (tester) async {
    final fixture = await _pumpDialog(tester, contentLength: 6);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect(fixture.adapter.responseCreated.isCompleted, isTrue);
    final response = fixture.adapter.response;
    await tester.runAsync(() async {
      response.add(Uint8List.fromList([1, 2, 3]));
      await response.finish();
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    expect(find.textContaining('incomplete download'), findsOneWidget);
    expect(File(fixture.target).existsSync(), isFalse);
    expect(File('${fixture.target}.part').existsSync(), isFalse);
  });
}

Future<_Fixture> _pumpDialog(WidgetTester tester, {bool holdOpen = false, int contentLength = 3}) async {
  final folder = (await tester.runAsync(() => Directory.systemTemp.createTemp('pure-live-update-download-')))!;
  addTearDown(() => folder.delete(recursive: true));
  final adapter = _StreamAdapter(holdOpen: holdOpen, contentLength: contentLength);
  final container = ProviderContainer(
    overrides: [
      appPathsProvider.overrideWithValue(AppFolders(appPaths, {StorageFolder.updates: folder.path})),
      networkFactoryProvider.overrideWith((ref) => DioFactory(adapterFactory: (route) => adapter)),
    ],
  );
  addTearDown(container.dispose);
  final build = ReleaseBuild(
    name: 'PureLive-windows-x64-setup.exe',
    url: 'https://example.test/PureLive-windows-x64-setup.exe',
    size: contentLength,
    downloads: 0,
    platform: ReleasePlatform.windows,
    arch: 'x64',
    kind: PackageKind.installer,
  );
  await tester.runAsync(() async {
    await tester.pumpWidget(
      TranslationProvider(
        child: DsScope(
          child: UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Scaffold(body: UpdateDownloadDialog(build: build)),
            ),
          ),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pump();
  return _Fixture(adapter, p.join(folder.path, build.name));
}

final class _Fixture {
  _Fixture(this.adapter, this.target);

  final _StreamAdapter adapter;
  final String target;
}

final class _StreamAdapter implements HttpClientAdapter {
  _StreamAdapter({required this.contentLength, this.holdOpen = false});

  final int contentLength;
  final bool holdOpen;
  final fetchStarted = Completer<void>();
  final responseCreated = Completer<_ControlledResponse>();
  late final _ControlledResponse response;
  final _openGate = Completer<void>();
  bool cancelled = false;

  void releaseOpen() {
    if (!_openGate.isCompleted) _openGate.complete();
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    fetchStarted.complete();
    final cancellation = cancelFuture!.then((_) {
      cancelled = true;
    });
    if (holdOpen) await Future.any<void>([_openGate.future, cancellation]);
    if (cancelled) throw StateError('cancelled');
    final response = _ControlledResponse(contentLength);
    this.response = response;
    responseCreated.complete(response);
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

  void add(Uint8List bytes) => controller.add(bytes);

  Future<void> finish() => controller.close();
}
