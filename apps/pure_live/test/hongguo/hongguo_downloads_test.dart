import 'dart:async' show Completer;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:io' show Directory, File, FileLock, FileMode, FileSystemException, HttpException;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show PlatformBootstrap;
import 'package:live_storage/live_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:pure_live/app/providers/boot/environment_providers.dart' show platformRuntimeProvider;
import 'package:pure_live/app/providers/boot/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/providers/settings/storage_folder_provider.dart' show AppFolders, StorageFolder;
import 'package:pure_live/infrastructure/infrastructure.dart' show AppPaths, StoragePaths;
import 'package:pure_live/l10n/translations.g.dart';
import 'package:pure_live/modules/hongguo/controller/hongguo_client.dart' show hongguoClientProvider;
import 'package:pure_live/modules/hongguo/controller/hongguo_downloads.dart';
import 'package:pure_live/modules/hongguo/controller/hongguo_settings.dart' show HongguoQualityChoice;
import 'package:pure_live/modules/hongguo/official/hongguo_official.dart' show HongguoOfficialClient, HongguoRendition;
import 'package:pure_live/modules/hongguo/pages/hongguo_downloads_page.dart' show HongguoDownloadsPage;
import 'package:pure_live/shared/shared.dart' show DownloadTaskCard;
import 'package:pure_live/shared/widgets/app_dialog.dart' show AppDialog;

import '../huya/stub_http.dart' show StubHttp;

HongguoDownloadItem item(String id, {HongguoDownloadPhase phase = HongguoDownloadPhase.queued, int received = 0}) {
  return HongguoDownloadItem(
    id: id,
    seriesId: '7100001',
    title: '剧名',
    part: '第一话',
    index: 1,
    parts: 12,
    maxHeight: 1080,
    fileName: '剧名 - EP1 第一话.mp4',
    filePath: '/videos/剧名 - EP1 第一话.mp4',
    phase: phase,
    stamp: 0,
    received: received,
    total: 100,
  );
}

void main() {
  late Directory storageRoot;
  late AppPaths appPaths;

  setUpAll(() async {
    storageRoot = await Directory.systemTemp.createTemp('pure-live-hongguo-paths-');
    final runtime = PlatformBootstrap.init(appNamespace: 'pure_live', debug: true);
    appPaths = AppPaths(
      await StoragePaths.resolve(environment: runtime.environment, dataDirOverride: storageRoot.path),
    );
    // The same memory-only storage the other provider tests use.
    await StorageStores.openInMemory();
    await StoragePrefs.init();
  });

  tearDownAll(() async {
    // The queue persists under hongguo.downloads; clear it so another suite
    // reading this store starts empty.
    await StoragePrefs.setString(kHongguoDownloadsKey, '');
    await storageRoot.delete(recursive: true);
  });

  test('a task survives a JSON round trip', () {
    final source = item('7100001:1', phase: HongguoDownloadPhase.paused, received: 40);
    final decoded = jsonDecode(jsonEncode([source.toJson()])) as List;
    final restored = HongguoDownloadItem.fromJson(decoded.first as Map<String, Object?>);
    expect(restored.id, source.id);
    expect(restored.phase, HongguoDownloadPhase.paused);
    expect(restored.received, 40);
    expect(restored.total, 100);
    expect(restored.progress, 0.4);
    expect(restored.error, isNull);
  });

  test('a phase name the app does not know reads as paused', () {
    final restored = HongguoDownloadItem.fromJson(item('7100001:1').toJson()..['phase'] = 'something-new');
    expect(restored.phase, HongguoDownloadPhase.paused);
  });

  test('a run the previous session left behind comes back paused', () async {
    await StoragePrefs.setString(
      kHongguoDownloadsKey,
      jsonEncode([
        item('7100001:1', phase: HongguoDownloadPhase.running, received: 30).toJson(),
        item('7100001:2', phase: HongguoDownloadPhase.done, received: 100).toJson(),
      ]),
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final tasks = container.read(hongguoDownloadsProvider);
    expect(tasks, hasLength(2));
    expect(tasks.first.phase, HongguoDownloadPhase.paused);
    expect(tasks.first.received, 30);
    expect(tasks.last.phase, HongguoDownloadPhase.done);
  });

  test('a failed file delete keeps the task record', () async {
    final folder = await Directory.systemTemp.createTemp('pure-live-hongguo-delete-');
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
    final blocked = item('7100001:1', phase: HongguoDownloadPhase.done, received: 100);
    await StoragePrefs.setString(kHongguoDownloadsKey, jsonEncode([blocked.toJson()..['filePath'] = file.path]));
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await expectLater(
      container.read(hongguoDownloadsProvider.notifier).remove(blocked.id, deleteFile: true),
      throwsA(isA<FileSystemException>()),
    );

    expect(container.read(hongguoDownloadsProvider).single.id, blocked.id);
  });

  test('a concurrent remove and clear cannot race the locked delete', () async {
    final folder = await Directory.systemTemp.createTemp('pure-live-hongguo-remove-race-');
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
    final blocked = item('7100001:1', phase: HongguoDownloadPhase.done, received: 100);
    await StoragePrefs.setString(kHongguoDownloadsKey, jsonEncode([blocked.toJson()..['filePath'] = file.path]));
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(hongguoDownloadsProvider.notifier);

    final first = controller.remove(blocked.id, deleteFile: true);
    final second = controller.remove(blocked.id, deleteFile: true);
    await controller.clearFinished();

    await expectLater(first, throwsA(isA<FileSystemException>()));
    await second;
    expect(container.read(hongguoDownloadsProvider).single.id, blocked.id);
  });

  test('clearFinished keeps the unfinished rows', () async {
    await StoragePrefs.setString(
      kHongguoDownloadsKey,
      jsonEncode([
        item('7100001:1', phase: HongguoDownloadPhase.paused).toJson(),
        item('7100001:2', phase: HongguoDownloadPhase.done, received: 100).toJson(),
      ]),
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(hongguoDownloadsProvider.notifier).clearFinished();

    final tasks = container.read(hongguoDownloadsProvider);
    expect(tasks, hasLength(1));
    expect(tasks.single.phase, HongguoDownloadPhase.paused);
  });

  test('hongguoDownloadOf finds an episode by its vid', () {
    final tasks = [item('7100001:1', phase: HongguoDownloadPhase.running)];
    expect(hongguoDownloadOf(tasks, '7100001:1'), same(tasks.single));
    expect(hongguoDownloadOf(tasks, '7100001:2'), isNull);
  });

  test('the lane count defaults to three and follows its setting', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(hongguoDownloadSettingsProvider), 3);
    container.read(hongguoDownloadSettingsProvider.notifier).select(5);
    expect(container.read(hongguoDownloadSettingsProvider), 5);
    // The choice persists through an async write; let it land before a
    // fresh container reads the store back.
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // A fresh container reads the stored choice, not the default.
    final second = ProviderContainer();
    addTearDown(second.dispose);
    expect(second.read(hongguoDownloadSettingsProvider), 5);
  });

  test('the download quality defaults to best and follows its setting', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(hongguoDownloadQualityProvider), HongguoQualityChoice.best);
    container.read(hongguoDownloadQualityProvider.notifier).select(HongguoQualityChoice.p720);
    expect(container.read(hongguoDownloadQualityProvider), HongguoQualityChoice.p720);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final second = ProviderContainer();
    addTearDown(second.dispose);
    expect(second.read(hongguoDownloadQualityProvider), HongguoQualityChoice.p720);
  });

  test('the file name names the episode in a series and sanitizes itself', () {
    expect(hongguoDownloadFileName(title: '剧名', part: '第一话', parts: 12), '剧名 - EP1 第一话.mp4');
    expect(hongguoDownloadFileName(title: '单集', part: '正片'), '单集.mp4');
    // Windows' reserved characters never reach the file system.
    expect(hongguoDownloadFileName(title: '剧:名/上', part: '第一话', index: 2, parts: 12), '剧 名 上 - EP2 第一话.mp4');
  });

  test('a resume appends only when the response starts at the bytes already written', () {
    final resumed = hongguoDownloadTransfer(
      written: 40,
      statusCode: 206,
      contentRange: 'bytes 40-99/100',
      contentLength: 60,
    );
    expect(resumed, (offset: 40, total: 100, append: true));

    final restarted = hongguoDownloadTransfer(written: 40, statusCode: 200, contentRange: '', contentLength: 100);
    expect(restarted, (offset: 0, total: 100, append: false));
    expect(
      () => hongguoDownloadTransfer(written: 40, statusCode: 206, contentRange: 'bytes 0-99/100', contentLength: 100),
      throwsA(isA<HttpException>()),
    );
    expect(
      () => hongguoDownloadTransfer(written: 40, statusCode: 206, contentRange: '', contentLength: 60),
      throwsA(isA<HttpException>()),
    );
  });

  test('a paused part reserves its finished file name', () async {
    final folder = await Directory.systemTemp.createTemp('pure-live-hongguo-name-');
    addTearDown(() => folder.delete(recursive: true));
    await File(p.join(folder.path, '剧名 - EP1 第一话.mp4.part')).writeAsString('partial');

    final target = hongguoFreeDownloadFile(folder, '剧名 - EP1 第一话.mp4');

    expect(target.path, p.join(folder.path, '剧名 - EP1 第一话_2.mp4'));
  });

  test('the retry count defaults to off, follows its setting and rejects the extremes', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(hongguoDownloadRetryProvider), 0); // off, until asked
    container.read(hongguoDownloadRetryProvider.notifier).select(3);
    expect(container.read(hongguoDownloadRetryProvider), 3);
    container.read(hongguoDownloadRetryProvider.notifier).select(-1);
    expect(container.read(hongguoDownloadRetryProvider), 0); // clamped back to the floor
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final second = ProviderContainer();
    addTearDown(second.dispose);
    expect(second.read(hongguoDownloadRetryProvider), 0); // the last honest choice is what was stored

    await StoragePrefs.setInt('hongguo.download.retryAttempts', 2);
    final third = ProviderContainer();
    addTearDown(third.dispose);
    expect(third.read(hongguoDownloadRetryProvider), 2);

    await StoragePrefs.setInt('hongguo.download.retryAttempts', 9);
    final fourth = ProviderContainer();
    addTearDown(fourth.dispose);
    expect(fourth.read(hongguoDownloadRetryProvider), 0); // a stranger to the choices is off
  });

  test('the retry wait picks from its list, refuses strangers and keeps its pick', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(hongguoDownloadRetryDelayProvider), 10); // ten seconds, until asked
    container.read(hongguoDownloadRetryDelayProvider.notifier).select(60);
    expect(container.read(hongguoDownloadRetryDelayProvider), 60);
    container.read(hongguoDownloadRetryDelayProvider.notifier).select(7);
    expect(container.read(hongguoDownloadRetryDelayProvider), 60); // a stranger to the list changes nothing
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final second = ProviderContainer();
    addTearDown(second.dispose);
    expect(second.read(hongguoDownloadRetryDelayProvider), 60);

    await StoragePrefs.setInt('hongguo.download.retryDelaySeconds', 30);
    final third = ProviderContainer();
    addTearDown(third.dispose);
    expect(third.read(hongguoDownloadRetryDelayProvider), 30);

    await StoragePrefs.setInt('hongguo.download.retryDelaySeconds', 45); // not one of the list's own
    final fourth = ProviderContainer();
    addTearDown(fourth.dispose);
    expect(fourth.read(hongguoDownloadRetryDelayProvider), 10);
  });

  test('a stranded merge verifies a temporary copy and keeps an occupied final name', () async {
    final root = await Directory.systemTemp.createTemp('pure-live-hongguo-merge-');
    addTearDown(() => root.delete(recursive: true));
    final oldFolder = await Directory(p.join(root.path, 'old')).create();
    final into = await Directory(p.join(root.path, 'short_dramas')).create();
    const name = '剧名 - EP1 第一话.mp4';
    final source = File(p.join(oldFolder.path, name));
    await source.writeAsBytes(List<int>.generate(200000, (index) => index % 251));
    final occupied = File(p.join(into.path, name));
    await occupied.writeAsString('keep');
    final stored = item(
      '7100001:1',
      phase: HongguoDownloadPhase.done,
      received: 100,
    ).copyWith(filePath: source.path, fileName: name);
    await StoragePrefs.setString(kHongguoDownloadsKey, jsonEncode([stored.toJson()]));
    final container = ProviderContainer(
      overrides: [
        appPathsProvider.overrideWithValue(AppFolders(appPaths, {StorageFolder.shortDramas: into.path})),
      ],
    );
    addTearDown(container.dispose);

    final result = await container.read(hongguoDownloadsProvider.notifier).mergeStranded([stored]);

    expect(result, (moved: 1, failed: 0));
    expect(source.existsSync(), isFalse);
    expect(await occupied.readAsString(), 'keep');
    final target = File(p.join(into.path, '剧名 - EP1 第一话_2.mp4'));
    expect(target.existsSync(), isTrue);
    expect(await target.length(), 200000);
    final task = container.read(hongguoDownloadsProvider).single;
    expect(task.filePath, target.path);
    final persisted = jsonDecode(StoragePrefs.getString(kHongguoDownloadsKey) ?? '[]') as List;
    expect((persisted.single as Map)['filePath'], target.path);
    expect(await into.list().where((entry) => p.basename(entry.path).startsWith('.')).toList(), isEmpty);
  });

  test('a failed stranded copy leaves neither a final nor a temporary file', () async {
    final root = await Directory.systemTemp.createTemp('pure-live-hongguo-merge-failed-');
    addTearDown(() => root.delete(recursive: true));
    final into = await Directory(p.join(root.path, 'short_dramas')).create();
    final source = await Directory(p.join(root.path, 'not-a-file.mp4')).create();
    final stored = item(
      '7100001:1',
      phase: HongguoDownloadPhase.done,
      received: 100,
    ).copyWith(filePath: source.path, fileName: 'not-a-file.mp4');
    await StoragePrefs.setString(kHongguoDownloadsKey, jsonEncode([stored.toJson()]));
    final container = ProviderContainer(
      overrides: [
        appPathsProvider.overrideWithValue(AppFolders(appPaths, {StorageFolder.shortDramas: into.path})),
      ],
    );
    addTearDown(container.dispose);

    final result = await container.read(hongguoDownloadsProvider.notifier).mergeStranded([stored]);

    expect(result, (moved: 0, failed: 1));
    expect(source.existsSync(), isTrue);
    expect(await into.list().toList(), isEmpty);
    expect(container.read(hongguoDownloadsProvider).single.filePath, source.path);
  });

  test('a cancelled stranded merge keeps the source and removes its temporary', () async {
    final root = await Directory.systemTemp.createTemp('pure-live-hongguo-merge-cancel-');
    addTearDown(() => root.delete(recursive: true));
    final source = File(p.join(root.path, 'episode.mp4'));
    await source.writeAsString('complete');
    final into = await Directory(p.join(root.path, 'short_dramas')).create();
    final stored = item(
      '7100001:1',
      phase: HongguoDownloadPhase.done,
      received: 8,
    ).copyWith(filePath: source.path, fileName: 'episode.mp4');
    await StoragePrefs.setString(kHongguoDownloadsKey, jsonEncode([stored.toJson()]));
    final container = ProviderContainer(
      overrides: [
        appPathsProvider.overrideWithValue(AppFolders(appPaths, {StorageFolder.shortDramas: into.path})),
      ],
    );
    addTearDown(container.dispose);
    var cancelled = false;

    final result = await container
        .read(hongguoDownloadsProvider.notifier)
        .mergeStranded([stored], onProgress: (_, _, _) => cancelled = true, cancelled: () => cancelled);

    expect(result, (moved: 0, failed: 0));
    expect(await source.readAsString(), 'complete');
    expect(await into.list().toList(), isEmpty);
  });

  test('a removal requested during a stranded merge waits for its committed path', () async {
    final root = await Directory.systemTemp.createTemp('pure-live-hongguo-merge-remove-');
    addTearDown(() => root.delete(recursive: true));
    final source = File(p.join(root.path, 'episode.mp4'));
    await source.writeAsString('complete');
    final into = await Directory(p.join(root.path, 'short_dramas')).create();
    final stored = item(
      '7100001:1',
      phase: HongguoDownloadPhase.done,
      received: 8,
    ).copyWith(filePath: source.path, fileName: 'episode.mp4');
    await StoragePrefs.setString(kHongguoDownloadsKey, jsonEncode([stored.toJson()]));
    final container = ProviderContainer(
      overrides: [
        appPathsProvider.overrideWithValue(AppFolders(appPaths, {StorageFolder.shortDramas: into.path})),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(hongguoDownloadsProvider.notifier);
    late Future<void> removal;

    final result = await controller.mergeStranded(
      [stored],
      onProgress: (done, _, _) {
        if (done == 0) removal = controller.remove(stored.id);
      },
    );
    await removal;

    expect(result, (moved: 1, failed: 0));
    expect(container.read(hongguoDownloadsProvider), isEmpty);
    expect(await File(p.join(into.path, 'episode.mp4')).readAsString(), 'complete');
  });

  test("a task's progress reads its share, or nothing when the size is unknown", () {
    expect(item('7100001:1', received: 40).progress, 0.4);
    expect(item('7100001:1', received: 200).progress, 1.0); // no more than the whole
    const unknown = HongguoDownloadItem(
      id: '7100001:9',
      seriesId: '7100001',
      title: '剧名',
      part: '第一话',
      index: 9,
      parts: 12,
      maxHeight: 1080,
      fileName: 'f.mp4',
      filePath: '/videos/f.mp4',
      phase: HongguoDownloadPhase.queued,
      stamp: 0,
    );
    expect(unknown.progress, isNull); // no size to read a share of
  });

  testWidgets('removing a record asks first and cancelling keeps the row', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final stored = item('7100001:1', phase: HongguoDownloadPhase.paused);
    await StoragePrefs.initSeeded({
      kHongguoDownloadsKey: jsonEncode([stored.toJson()]),
    });
    final runtime = PlatformBootstrap.init(appNamespace: 'pure_live', debug: true);
    final container = ProviderContainer(
      overrides: [
        appPathsProvider.overrideWithValue(AppFolders(appPaths, const {})),
        platformRuntimeProvider.overrideWithValue(runtime),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TranslationProvider(
          child: const DsScope(
            child: MaterialApp(home: Scaffold(body: HongguoDownloadsPage())),
          ),
        ),
      ),
    );
    await tester.pump();
    final t = tester.element(find.byType(HongguoDownloadsPage)).t;

    tester.widget<DownloadTaskCard>(find.byType(DownloadTaskCard)).menu!.onRemove();
    await tester.pumpAndSettle();
    expect(find.text(t.settings.downloadRemoveBody), findsOneWidget);
    await tester.tap(find.text(t.common.cancel));
    await tester.pumpAndSettle();
    expect(container.read(hongguoDownloadsProvider).single.id, stored.id);

    tester.widget<DownloadTaskCard>(find.byType(DownloadTaskCard)).menu!.onRemove();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(AppDialog), matching: find.widgetWithText(DsButton, t.settings.downloadRemove)),
    );
    await tester.pumpAndSettle();
    expect(container.read(hongguoDownloadsProvider), isEmpty);
  });

  testWidgets('deleting a running task releases its lane to the next queued task', (tester) async {
    final (container, client) = await _gatedQueue(tester);
    final controller = container.read(hongguoDownloadsProvider.notifier);
    expect(container.read(hongguoDownloadsProvider).first.phase, HongguoDownloadPhase.running);

    await controller.remove('7100001:1');
    client.firstLadder.complete(const []);
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 100; attempt++) {
        final tasks = container.read(hongguoDownloadsProvider);
        if (tasks.length == 1 && tasks.single.id == '7100001:2') return;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pump();

    expect(client.started, ['7100001:1', '7100001:2']);
    final remaining = container.read(hongguoDownloadsProvider).single;
    expect(remaining.id, '7100001:2');
    expect(remaining.phase, HongguoDownloadPhase.running);
  });

  testWidgets('raising the lane limit starts only the additional free lane', (tester) async {
    final (container, client) = await _gatedQueue(tester, taskCount: 3);

    container.read(hongguoDownloadSettingsProvider.notifier).select(2);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();

    expect(client.started, ['7100001:1', '7100001:2']);
    expect(container.read(hongguoDownloadsProvider).last.phase, HongguoDownloadPhase.queued);
  });

  testWidgets('pausing all cancels an automatic retry that has already been scheduled', (tester) async {
    final container = await _failedQueue(tester);
    final controller = container.read(hongguoDownloadsProvider.notifier);

    await controller.pauseAll();
    await tester.pump(const Duration(seconds: 11));

    final task = container.read(hongguoDownloadsProvider).single;
    expect(controller.hasPendingRetry(task.id), isFalse);
    expect(task.phase, HongguoDownloadPhase.failed);
    expect(task.attempts, 0);
  });

  testWidgets('turning automatic retries off cancels the waiting task', (tester) async {
    final container = await _failedQueue(tester);

    container.read(hongguoDownloadRetryProvider.notifier).select(0);
    await tester.pump(const Duration(seconds: 11));

    final controller = container.read(hongguoDownloadsProvider.notifier);
    final task = container.read(hongguoDownloadsProvider).single;
    expect(controller.hasPendingRetry(task.id), isFalse);
    expect(task.phase, HongguoDownloadPhase.failed);
    expect(task.attempts, 0);
  });

  testWidgets('lowering the retry limit stops a wait that has already been spent once', (tester) async {
    final container = await _failedQueue(tester);
    final controller = container.read(hongguoDownloadsProvider.notifier);
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(container.read(hongguoDownloadsProvider).single.attempts, 1);
    expect(controller.hasPendingRetry('7100001:1'), isTrue);

    container.read(hongguoDownloadRetryProvider.notifier).select(1);
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();

    final task = container.read(hongguoDownloadsProvider).single;
    expect(controller.hasPendingRetry(task.id), isFalse);
    expect(task.phase, HongguoDownloadPhase.failed);
    expect(task.attempts, 1);
  });

  testWidgets('changing the retry wait reschedules an already waiting task', (tester) async {
    final container = await _failedQueue(tester, delay: 60);

    container.read(hongguoDownloadRetryDelayProvider.notifier).select(5);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();

    expect(container.read(hongguoDownloadsProvider).single.attempts, 1);
    await container.read(hongguoDownloadsProvider.notifier).pauseAll();
    await tester.pump(const Duration(milliseconds: 250));
  });
}

Future<(ProviderContainer, _GatedDownloadsClient)> _gatedQueue(WidgetTester tester, {int taskCount = 2}) async {
  await StoragePrefs.initSeeded({
    'hongguo.download.maxConcurrent': 1,
    'hongguo.download.retryAttempts': 0,
    kHongguoDownloadsKey: jsonEncode([
      for (var index = 1; index <= taskCount; index++) item('7100001:$index').toJson(),
    ]),
  });
  final client = _GatedDownloadsClient();
  final container = ProviderContainer(overrides: [hongguoClientProvider.overrideWithValue(client)]);
  addTearDown(container.dispose);
  container.read(hongguoDownloadsProvider);
  await tester.pump(const Duration(milliseconds: 1));
  await tester.pump();
  expect(client.started, ['7100001:1']);
  return (container, client);
}

final class _GatedDownloadsClient extends HongguoOfficialClient {
  _GatedDownloadsClient() : super(http: StubHttp());

  final started = <String>[];
  final firstLadder = Completer<List<HongguoRendition>>();
  final ladders = <String, Completer<List<HongguoRendition>>>{};

  Completer<List<HongguoRendition>> ladderFor(String vid) =>
      ladders.putIfAbsent(vid, Completer<List<HongguoRendition>>.new);

  @override
  Future<List<HongguoRendition>> playbackLadder(String vid, {List<String> ahead = const []}) {
    started.add(vid);
    if (vid == '7100001:1') return firstLadder.future;
    return ladderFor(vid).future;
  }
}

Future<ProviderContainer> _failedQueue(WidgetTester tester, {int delay = 10}) async {
  await StoragePrefs.initSeeded({
    'hongguo.download.retryAttempts': 3,
    'hongguo.download.retryDelaySeconds': delay,
    kHongguoDownloadsKey: jsonEncode([item('7100001:1').toJson()]),
  });
  final container = ProviderContainer(overrides: [hongguoClientProvider.overrideWithValue(_FailingDownloadsClient())]);
  addTearDown(container.dispose);
  container.read(hongguoDownloadsProvider);
  await tester.pump(const Duration(milliseconds: 1));
  await tester.pump();
  expect(container.read(hongguoDownloadsProvider).single.phase, HongguoDownloadPhase.failed);
  expect(container.read(hongguoDownloadsProvider.notifier).hasPendingRetry('7100001:1'), isTrue);
  return container;
}

final class _FailingDownloadsClient extends HongguoOfficialClient {
  _FailingDownloadsClient() : super(http: StubHttp());

  @override
  Future<List<HongguoRendition>> playbackLadder(String vid, {List<String> ahead = const []}) async {
    throw StateError('the scripted ladder refuses $vid');
  }
}
