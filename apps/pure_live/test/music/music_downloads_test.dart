import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show PlatformBootstrap;
import 'package:live_storage/live_storage.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/providers/boot/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/providers/settings/settings_refresh.dart' show kSettingsProviders;
import 'package:pure_live/app/providers/settings/storage_folder_provider.dart' show AppFolders, StorageFolder;
import 'package:pure_live/infrastructure/infrastructure.dart' show AppPaths, StoragePaths;
import 'package:pure_live/modules/music/controller/library/music_downloads.dart'
    show MusicDownloadStart, kMusicDownloadsKey, musicDownloadsProvider;
import 'package:pure_live/modules/music/controller/music_source.dart' show musicSourceListProvider, musicSourceProvider;

late AppPaths appPaths;

void main() {
  setUpAll(() async {
    await StorageStores.openInMemory();
    await StoragePrefs.init();
    final root = await Directory.systemTemp.createTemp('pure-live-music-download-paths-');
    addTearDown(() => root.delete(recursive: true));
    final runtime = PlatformBootstrap.init(appNamespace: 'pure_live', debug: true);
    appPaths = AppPaths(await StoragePaths.resolve(environment: runtime.environment, dataDirOverride: root.path));
  });

  setUp(() async {
    await StoragePrefs.setString(kMusicDownloadsKey, '[]');
    await StoragePrefs.setBool('music.download.groupByList', false);
    await StoragePrefs.setBool('music.download.useOtherSource', false);
  });

  test('a settings refresh does not rebuild the live music download queue', () {
    expect(kSettingsProviders, isNot(contains(musicDownloadsProvider)));
  });

  test('the same song in two grouped lists reserves two different outputs', () async {
    await StoragePrefs.setBool('music.download.groupByList', true);
    final folder = await _folder();
    final server = await _audioServer();
    final source = _GatedSource();
    final container = _container(folder, [source]);
    addTearDown(container.dispose);
    final controller = container.read(musicDownloadsProvider.notifier);
    addTearDown(controller.pauseAll);

    final first = controller.download(_track('a'), listName: '第一张歌单');
    await pumpEventQueue();
    expect(source.calls, 1);
    final second = controller.download(_track('a'), listName: '第二张歌单');
    await pumpEventQueue();
    expect(source.calls, 2);

    source.answers[0].complete(audio.TrackSource(uri: _uri(server, '/one.mp3')));
    source.answers[1].complete(audio.TrackSource(uri: _uri(server, '/two.mp3')));
    expect((await first).outcome, MusicDownloadStart.queued);
    expect((await second).outcome, MusicDownloadStart.queued);
    await _settled(container);

    final tasks = container.read(musicDownloadsProvider);
    expect(tasks, hasLength(2));
    expect(tasks.map((task) => task.request.outputPath).toSet(), hasLength(2));
  });

  test('a retry that changes source never carries the previous source lyric', () async {
    await StoragePrefs.setBool('music.download.groupByList', false);
    await StoragePrefs.setBool('music.download.useOtherSource', true);
    final folder = await _folder();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var requests = 0;
    server.listen((request) async {
      requests++;
      if (requests == 1) {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
        return;
      }
      request.response.add([1, 2, 3]);
      await request.response.close();
    });
    final uri = _uri(server, '/audio.mp3');
    final own = _RetrySource(
      id: 'own',
      answer: (_) async => requests == 0 ? audio.TrackSource(uri: uri) : throw StateError('expired'),
      lyric: const audio.MusicLyricPayload(lyric: '[00:01.000]旧来源'),
    );
    const replacementTrack = audio.MusicTrack(
      id: 'replacement',
      sourceId: 'replacement',
      title: '晴天',
      artist: '周杰伦',
      duration: Duration(seconds: 269),
    );
    final replacement = _RetrySource(
      id: 'replacement',
      answer: (_) async => audio.TrackSource(uri: uri),
      lyricThrows: true,
      searchTrack: replacementTrack,
    );
    final container = _container(folder, [own, replacement]);
    addTearDown(container.dispose);
    final controller = container.read(musicDownloadsProvider.notifier);
    addTearDown(controller.pauseAll);

    expect((await controller.download(_track('song', sourceId: 'own'))).outcome, MusicDownloadStart.queued);
    final tasks = await _settled(container, minAttempt: 2);
    expect(tasks.single.status, audio.MusicDownloadStatus.completed, reason: tasks.single.error ?? 'no error');
    expect(tasks.single.request.url, uri.toString());
    expect(
      tasks.single.request.lyric,
      isNull,
      reason:
          'attempt=${tasks.single.attempt}, own=${own.resolves}/${own.searches}, replacement=${replacement.resolves}/${replacement.searches}',
    );
    expect(requests, 2);
  });
}

ProviderContainer _container(Directory folder, List<audio.MusicSource> sources) => ProviderContainer(
  overrides: [
    appPathsProvider.overrideWithValue(AppFolders(appPaths, {StorageFolder.music: folder.path})),
    musicSourceListProvider.overrideWithValue(sources),
    musicSourceProvider.overrideWithValue(sources.first),
  ],
);

Uri _uri(HttpServer server, String path) =>
    Uri(scheme: 'http', host: server.address.address, port: server.port, path: path);

Future<Directory> _folder() async {
  final folder = await Directory.systemTemp.createTemp('pure-live-music-download-');
  addTearDown(() => folder.delete(recursive: true));
  return folder;
}

Future<HttpServer> _audioServer() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    request.response.add([1, 2, 3]);
    await request.response.close();
  });
  addTearDown(() => server.close(force: true));
  return server;
}

audio.MusicTrack _track(String id, {String sourceId = 'a'}) =>
    audio.MusicTrack(id: id, sourceId: sourceId, title: '晴天', artist: '周杰伦', duration: const Duration(seconds: 269));

Future<List<audio.MusicDownloadTask>> _settled(ProviderContainer container, {int minAttempt = 1}) async {
  final deadline = DateTime.now().add(const Duration(seconds: 12));
  while (DateTime.now().isBefore(deadline)) {
    final tasks = container.read(musicDownloadsProvider);
    if (tasks.isNotEmpty && tasks.every((task) => task.isTerminal && task.attempt >= minAttempt)) {
      return tasks;
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  fail('music downloads did not settle: ${container.read(musicDownloadsProvider)}');
}

final class _GatedSource extends audio.MusicSource {
  final answers = <Completer<audio.TrackSource>>[];
  int calls = 0;

  @override
  String get id => 'a';

  @override
  String get name => 'a';

  @override
  Future<audio.TrackSource> resolveTrackSource(audio.MusicTrack track, {audio.MusicQuality? quality}) {
    final answer = Completer<audio.TrackSource>();
    answers.add(answer);
    calls++;
    return answer.future;
  }
}

final class _RetrySource extends audio.MusicSource {
  _RetrySource({required this.id, required this.answer, this.lyric, this.lyricThrows = false, this.searchTrack});

  @override
  final String id;
  final Future<audio.TrackSource> Function(audio.MusicTrack) answer;
  final audio.MusicLyricPayload? lyric;
  final bool lyricThrows;
  final audio.MusicTrack? searchTrack;
  int resolves = 0;
  int searches = 0;

  @override
  String get name => id;

  @override
  Future<audio.TrackSource> resolveTrackSource(audio.MusicTrack track, {audio.MusicQuality? quality}) {
    resolves++;
    return answer(track);
  }

  @override
  Future<audio.MusicLyricPayload?> resolveLyric(audio.MusicTrack track) async {
    if (lyricThrows) throw StateError('lyric unavailable');
    return lyric;
  }

  @override
  Future<audio.MusicSourcePage<audio.MusicTrack>> search(String keyword, {int page = 1, int pageSize = 30}) async {
    searches++;
    return audio.MusicSourcePage(items: searchTrack == null ? const [] : [searchTrack!]);
  }
}
