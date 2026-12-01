import 'dart:async' show Completer;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs, StorageStores;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/features/lan_sync/data/music_library_sync.dart' show applyMusicLibraryChanges;
import 'package:pure_live/modules/music/controller/library/music_dislikes.dart'
    show kMusicDislikeRemoteRulesKey, kMusicDislikeTracksKey, kMusicDislikesKey, musicDislikesProvider;
import 'package:pure_live/modules/music/controller/library/music_library.dart'
    show
        MusicLibraryMutationKind,
        kMusicRecentKey,
        musicFavouritesProvider,
        musicLibraryMutationSinkProvider,
        musicRecentProvider,
        musicTrackFromJson,
        musicTrackKey,
        musicTrackToJson;
import 'package:pure_live/modules/music/controller/library/music_playlists.dart'
    show kMusicPlaylistsKey, musicPlaylistsProvider;
import 'package:pure_live/modules/music/controller/sync/music_sync.dart'
    show MusicSyncMutationCoordinator, musicSyncProvider;

const _track = audio.MusicTrack(id: '1', sourceId: 'test', title: 'Song', artist: 'Singer');

void main() {
  late ProviderContainer container;

  setUp(() async {
    await StoragePrefs.initSeeded({});
    container = ProviderContainer();
  });

  tearDown(() => container.dispose());

  test('mutation sink is no-op by default and unregisters only its current listener', () {
    final sink = container.read(musicLibraryMutationSinkProvider.notifier);
    final first = <MusicLibraryMutationKind>[];
    final second = <MusicLibraryMutationKind>[];
    final firstListener = first.add;
    final secondListener = second.add;

    sink
      ..notify()
      ..register(firstListener)
      ..notify(MusicLibraryMutationKind.dislikes)
      ..register(secondListener)
      ..notify()
      ..unregister(firstListener)
      ..notify(MusicLibraryMutationKind.dislikes)
      ..unregister(secondListener)
      ..notify();

    expect(first, [MusicLibraryMutationKind.dislikes]);
    expect(second, [MusicLibraryMutationKind.lists, MusicLibraryMutationKind.dislikes]);
  });

  test('favourites and recent notify only after committed edits', () async {
    final mutations = <MusicLibraryMutationKind>[];
    container.read(musicLibraryMutationSinkProvider.notifier).register(mutations.add);
    final favourites = container.read(musicFavouritesProvider.notifier);
    final recent = container.read(musicRecentProvider.notifier);

    expect(await favourites.toggle(_track), isTrue);
    expect(await favourites.remove(_track), isTrue);
    expect(await recent.record(_track), isTrue);
    expect(await recent.clear(), isTrue);

    expect(mutations, List.filled(4, MusicLibraryMutationKind.lists));
    expect(StoragePrefs.getString('music.favourites'), '[]');
    expect(StoragePrefs.getString('music.recent'), '[]');
  });

  test('recent history keeps equal ids from different sources apart', () async {
    const other = audio.MusicTrack(id: '1', sourceId: 'other', title: 'Other song', artist: 'Singer');
    final recent = container.read(musicRecentProvider.notifier);

    expect(await recent.record(_track), isTrue);
    expect(await recent.record(other), isTrue);

    expect(container.read(musicRecentProvider).map(musicTrackKey), ['other:1', 'test:1']);
  });

  test('concurrent dislike toggles keep both songs', () async {
    const other = audio.MusicTrack(id: '2', sourceId: 'test', title: 'Other', artist: 'Singer');
    final dislikes = container.read(musicDislikesProvider.notifier);

    expect(await Future.wait([dislikes.toggle(_track), dislikes.toggle(other)]), [true, true]);

    expect(container.read(musicDislikesProvider), {musicTrackKey(_track), musicTrackKey(other)});
    final saved = jsonDecode(StoragePrefs.getString(kMusicDislikesKey)!) as List;
    expect(saved, unorderedEquals([musicTrackKey(_track), musicTrackKey(other)]));
  });

  test('two concurrent toggles of one song cancel each other', () async {
    final dislikes = container.read(musicDislikesProvider.notifier);

    expect(await Future.wait([dislikes.toggle(_track), dislikes.toggle(_track)]), [true, false]);

    expect(container.read(musicDislikesProvider), isEmpty);
    expect(jsonDecode(StoragePrefs.getString(kMusicDislikesKey)!), isEmpty);
  });

  test('replacing a source with a song already in the playlist keeps one copy', () async {
    const target = audio.MusicTrack(id: '2', sourceId: 'test', title: 'Target', artist: 'Singer');
    final playlists = container.read(musicPlaylistsProvider.notifier);
    final playlist = (await playlists.create('List'))!;
    await playlists.replaceTracks(playlist.id, [_track, target]);

    expect(await playlists.replaceTrack(playlist.id, _track, target), isTrue);
    expect(playlists.find(playlist.id)!.tracks, [target]);
  });

  test('a LAN favourite batch cannot erase an earlier queued local edit', () async {
    const local = audio.MusicTrack(id: 'local', sourceId: 'test', title: 'Local', artist: 'Singer');
    const remote = audio.MusicTrack(id: 'remote', sourceId: 'test', title: 'Remote', artist: 'Singer');
    final localWrite = container.read(musicFavouritesProvider.notifier).toggle(local);
    final remoteWrite = applyMusicLibraryChanges([
      (entityId: 'favourite:${musicTrackKey(remote)}', tombstone: false, payload: musicTrackToJson(remote)),
    ]);
    await Future.wait<Object?>([localWrite, remoteWrite]);

    final saved = jsonDecode(StoragePrefs.getString('music.favourites')!) as List;
    expect(
      saved.map((entry) => musicTrackKey(musicTrackFromJson(entry)!)),
      unorderedEquals([musicTrackKey(local), musicTrackKey(remote)]),
    );
  });

  test('moveTracks saves both playlists and emits one mutation', () async {
    final mutations = <MusicLibraryMutationKind>[];
    container.read(musicLibraryMutationSinkProvider.notifier).register(mutations.add);
    final playlists = container.read(musicPlaylistsProvider.notifier);
    final source = (await playlists.create('source'))!;
    final target = (await playlists.create('target'))!;
    expect(source.id, isNot(target.id));
    expect(await playlists.addTracks(source.id, [_track]), 1);
    mutations.clear();

    expect(await playlists.moveTracks(source.id, target.id, [_track]), 1);
    expect(playlists.find(source.id)!.tracks, isEmpty);
    expect(playlists.find(target.id)!.tracks, [_track]);
    expect(mutations, [MusicLibraryMutationKind.lists]);
  });

  test('silent replaceAll supports a composite import without intermediate notifications', () async {
    final mutations = <MusicLibraryMutationKind>[];
    container.read(musicLibraryMutationSinkProvider.notifier).register(mutations.add);

    expect(await container.read(musicFavouritesProvider.notifier).replaceAll([_track], notify: false), isTrue);
    expect(await container.read(musicRecentProvider.notifier).replaceAll([_track], notify: false), isTrue);
    expect(await container.read(musicPlaylistsProvider.notifier).replaceAll([], notify: false), isTrue);
    expect(mutations, isEmpty);
  });

  test('sync rule snapshots persist the unified rules without notifying local edits', () async {
    final mutations = <MusicLibraryMutationKind>[];
    container.read(musicLibraryMutationSinkProvider.notifier).register(mutations.add);
    final dislikes = container.read(musicDislikesProvider.notifier);
    await dislikes.toggle(_track);
    await dislikes.replaceRemoteRules('Song@Singer\nOther@Artist');
    mutations.clear();

    final rules = await container.read(musicSyncProvider.notifier).syncDislikeRules();

    expect(rules.split('\n'), unorderedEquals(['Song@Singer', 'Other@Artist']));
    expect(StoragePrefs.getString(kMusicDislikeRemoteRulesKey), rules);
    expect(mutations, isEmpty);
  });

  test('malformed remote snapshots cannot clear the library or dislike rules', () async {
    final recent = container.read(musicRecentProvider.notifier);
    final dislikes = container.read(musicDislikesProvider.notifier);
    await recent.record(_track);
    await dislikes.replaceRemoteRules('Keep@Rule');
    final sync = container.read(musicSyncProvider.notifier);

    await expectLater(sync.applyRemoteListData(null), throwsFormatException);
    await expectLater(sync.applyRemoteListData('broken'), throwsFormatException);
    await expectLater(sync.applyRemoteDislikeRules(null), throwsFormatException);
    await expectLater(sync.applyRemoteDislikeRules(<String, Object?>{}), throwsFormatException);

    expect(container.read(musicRecentProvider), [_track]);
    expect(container.read(musicFavouritesProvider), isEmpty);
    expect(container.read(musicPlaylistsProvider), isEmpty);
    expect(StoragePrefs.getString(kMusicDislikeRemoteRulesKey), 'Keep@Rule');
  });

  test('remote list overwrite commits all three collections in one storage change', () async {
    await StorageStores.openInMemory();
    await StoragePrefs.init();
    addTearDown(StorageStores.closeInstance);
    final sync = container.read(musicSyncProvider.notifier);
    final listKeys = {'music.recent', 'music.favourites', 'music.playlists'};
    final events = <Set<String>>[];
    final subscription = StorageStores.instance.changes.listen((change) {
      final keys = change.values.keys.toSet();
      if (keys.any(listKeys.contains)) events.add(keys);
    });
    addTearDown(subscription.cancel);

    await sync.applyRemoteListData(<String, Object?>{
      'defaultList': [
        <String, Object?>{'id': 'remote', 'name': 'Remote song'},
      ],
      'loveList': <Object?>[],
      'userList': [
        <String, Object?>{'id': 'playlist', 'name': 'Remote playlist', 'list': <Object?>[]},
      ],
    });
    await pumpEventQueue();

    expect(events, [listKeys]);
    expect(container.read(musicRecentProvider).single.id, 'remote');
    expect(container.read(musicFavouritesProvider), isEmpty);
    expect(container.read(musicPlaylistsProvider).single.id, 'playlist');
  });

  test('an earlier local recent write cannot overwrite a later remote snapshot', () async {
    final recent = container.read(musicRecentProvider.notifier);
    final sync = container.read(musicSyncProvider.notifier);
    const local = audio.MusicTrack(id: 'local', sourceId: 'test', title: 'Local', artist: 'Singer');
    const remote = audio.MusicTrack(id: 'remote', sourceId: 'test', title: 'Remote', artist: 'Singer');

    final localWrite = recent.record(local);
    final remoteWrite = sync.applyRemoteListData(<String, Object?>{
      'defaultList': [
        <String, Object?>{'id': 'remote', 'name': 'Remote', 'singer': 'Singer', 'source': 'test'},
      ],
      'loveList': <Object?>[],
      'userList': <Object?>[],
    });
    await Future.wait<Object?>([localWrite, remoteWrite]);

    expect(container.read(musicRecentProvider), [remote]);
    expect(StoragePrefs.getString(kMusicRecentKey), contains('remote'));
    expect(StoragePrefs.getString(kMusicRecentKey), isNot(contains('local')));
  });

  test('an earlier local playlist write cannot overwrite a later remote snapshot', () async {
    final playlists = container.read(musicPlaylistsProvider.notifier);
    final playlist = (await playlists.create('List'))!;
    final sync = container.read(musicSyncProvider.notifier);
    const local = audio.MusicTrack(id: 'local', sourceId: 'test', title: 'Local', artist: 'Singer');

    final localWrite = playlists.addTrack(playlist.id, local);
    final remoteWrite = sync.applyRemoteListData(<String, Object?>{
      'defaultList': <Object?>[],
      'loveList': <Object?>[],
      'userList': [
        <String, Object?>{
          'id': playlist.id,
          'name': 'Remote list',
          'list': [
            <String, Object?>{'id': 'remote', 'name': 'Remote', 'singer': 'Singer', 'source': 'test'},
          ],
        },
      ],
    });
    await Future.wait<Object?>([localWrite, remoteWrite]);

    final saved = container.read(musicPlaylistsProvider).single;
    expect(saved.name, 'Remote list');
    expect(saved.tracks.map((track) => track.id), ['remote']);
    expect(StoragePrefs.getString(kMusicPlaylistsKey), contains('remote'));
    expect(StoragePrefs.getString(kMusicPlaylistsKey), isNot(contains('local')));
  });

  test('local dislike toggle persists metadata and the matching LX rule', () async {
    final mutations = <MusicLibraryMutationKind>[];
    container.read(musicLibraryMutationSinkProvider.notifier).register(mutations.add);
    final dislikes = container.read(musicDislikesProvider.notifier);

    expect(await dislikes.toggle(_track), isTrue);
    expect(container.read(musicDislikesProvider), {musicTrackKey(_track)});
    expect(dislikes.lxRules(const []), 'Song@Singer');
    expect(StoragePrefs.getString(kMusicDislikeRemoteRulesKey), 'Song@Singer');
    final metadata = jsonDecode(StoragePrefs.getString(kMusicDislikeTracksKey)!) as Map<String, Object?>;
    final trackMetadata = metadata[musicTrackKey(_track)]! as Map<String, Object?>;
    expect(trackMetadata['title'], 'Song');

    expect(await dislikes.toggle(_track), isFalse);
    expect(container.read(musicDislikesProvider), isEmpty);
    expect(dislikes.lxRules(const []), isEmpty);
    expect(StoragePrefs.getString(kMusicDislikeTracksKey), '{}');
    expect(StoragePrefs.getString(kMusicDislikeRemoteRulesKey), isEmpty);
    expect(mutations, [MusicLibraryMutationKind.dislikes, MusicLibraryMutationKind.dislikes]);
  });

  test('clear removes local metadata and remote rules together', () async {
    final dislikes = container.read(musicDislikesProvider.notifier);
    await dislikes.toggle(_track);
    await dislikes.replaceRemoteRules('Other@Artist');

    expect(await dislikes.clear(), isTrue);
    expect(StoragePrefs.getString(kMusicDislikesKey), '[]');
    expect(StoragePrefs.getString(kMusicDislikeTracksKey), '{}');
    expect(StoragePrefs.getString(kMusicDislikeRemoteRulesKey), isEmpty);
  });

  test('remote deletion removes a common local rule instead of resurrecting it', () async {
    final dislikes = container.read(musicDislikesProvider.notifier);
    expect(await dislikes.toggle(_track), isTrue);
    expect(dislikes.lxRules(const [_track]), 'Song@Singer');

    expect(await dislikes.replaceRemoteRules('Other@Artist'), isTrue);
    expect(container.read(musicDislikesProvider), isEmpty);
    expect(dislikes.contains(_track), isFalse);
    expect(dislikes.lxRules(const [_track]), 'Other@Artist');
    expect(StoragePrefs.getString(kMusicDislikeTracksKey), '{}');
  });

  test('remote name@singer participates in controller contains without changing the public set', () async {
    final dislikes = container.read(musicDislikesProvider.notifier);

    expect(await dislikes.replaceRemoteRules('Song@Singer'), isTrue);
    expect(dislikes.contains(_track), isTrue);
    expect(dislikes.contains(_track.copyWith(title: 'song', artist: 'singer')), isTrue);
    expect(container.read(musicDislikesProvider), isEmpty);

    expect(await dislikes.toggle(_track), isFalse);
    expect(dislikes.contains(_track), isFalse);
    expect(StoragePrefs.getString(kMusicDislikeRemoteRulesKey), isEmpty);
  });

  test('direct server preference writes are observed by an existing controller', () async {
    final dislikes = container.read(musicDislikesProvider.notifier);

    expect(dislikes.contains(_track), isFalse);
    await StoragePrefs.setString(kMusicDislikeRemoteRulesKey, 'Song@Singer');

    expect(dislikes.contains(_track), isTrue);
    expect(dislikes.lxRules(const []), 'Song@Singer');
    expect(container.read(musicDislikesProvider), isEmpty);
  });

  test('legacy local keys convert only when metadata or known tracks identify them', () async {
    await StoragePrefs.initSeeded({
      kMusicDislikesKey: jsonEncode(['test:1', 'old:opaque']),
    });
    final dislikes = container.read(musicDislikesProvider.notifier);

    expect(dislikes.lxRules(const []), isEmpty);
    expect(dislikes.lxRules([_track]), 'Song@Singer');
  });

  test('stored metadata survives a new controller and takes precedence over known tracks', () async {
    final first = container.read(musicDislikesProvider.notifier);
    await first.toggle(_track);
    container.dispose();
    container = ProviderContainer();
    final restored = container.read(musicDislikesProvider.notifier);

    expect(restored.lxRules([_track.copyWith(title: 'Wrong', artist: 'Wrong')]), 'Song@Singer');
  });

  group('mutation coordinator', () {
    late MusicSyncMutationCoordinator coordinator;
    late Map<String, Object?> lists;
    late String dislikes;
    late List<(Object?, String?)> pushes;

    setUp(() {
      lists = <String, Object?>{'revision': 0};
      dislikes = 'Song@Singer';
      pushes = [];
      coordinator = MusicSyncMutationCoordinator(
        readLists: () => lists,
        readDislikes: () async => dislikes,
        push: (listSnapshot, dislikeSnapshot) async => pushes.add((listSnapshot, dislikeSnapshot)),
      );
    });

    Future<void> flushKinds(Iterable<MusicLibraryMutationKind> kinds) async {
      kinds.forEach(coordinator.markChanged);
      await coordinator.flush(canPush: () => true);
    }

    test('same-event-loop notifications coalesce into one push', () async {
      final pushed = Completer<void>();
      coordinator =
          MusicSyncMutationCoordinator(
              readLists: () => lists,
              readDislikes: () async => dislikes,
              push: (listSnapshot, dislikeSnapshot) async {
                pushes.add((listSnapshot, dislikeSnapshot));
                if (!pushed.isCompleted) pushed.complete();
              },
            )
            ..handleMutation(MusicLibraryMutationKind.lists, canPush: () => true)
            ..handleMutation(MusicLibraryMutationKind.lists, canPush: () => true)
            ..handleMutation(MusicLibraryMutationKind.dislikes, canPush: () => true);

      expect(pushes, isEmpty);
      await pushed.future.timeout(const Duration(seconds: 1));
      expect(pushes, [(lists, dislikes)]);
    });

    test('identical snapshots are not pushed twice and list/dislike baselines are independent', () async {
      await flushKinds([MusicLibraryMutationKind.lists]);
      await flushKinds([MusicLibraryMutationKind.lists]);
      expect(pushes, [(lists, null)]);

      await flushKinds([MusicLibraryMutationKind.dislikes]);
      expect(pushes, [(lists, null), (null, dislikes)]);

      lists = <String, Object?>{'revision': 1};
      await flushKinds([MusicLibraryMutationKind.lists, MusicLibraryMutationKind.dislikes]);
      expect(pushes.last, (lists, null));
      expect(pushes, hasLength(3));
    });

    test('remote overwrite updates the baseline without echoing a push', () async {
      coordinator.markChanged(MusicLibraryMutationKind.lists);
      await coordinator.overwrite(() async {
        lists = <String, Object?>{'revision': 2};
        dislikes = 'Remote@Artist';
      });
      await Future<void>.delayed(Duration.zero);
      expect(pushes, isEmpty);

      await flushKinds([MusicLibraryMutationKind.lists, MusicLibraryMutationKind.dislikes]);
      expect(pushes, isEmpty);

      lists = <String, Object?>{'revision': 3};
      await flushKinds([MusicLibraryMutationKind.lists]);
      expect(pushes, [(lists, null)]);
    });

    test('a local edit during a successful remote overwrite is pushed afterwards', () async {
      await flushKinds([MusicLibraryMutationKind.lists]);
      pushes.clear();

      await coordinator.overwrite(() async {
        lists = <String, Object?>{'revision': 2};
        await Future<void>.delayed(Duration.zero);
        lists = <String, Object?>{'revision': 3};
        dislikes = 'Local@Artist';
        coordinator
          ..handleMutation(MusicLibraryMutationKind.lists, canPush: () => true)
          ..handleMutation(MusicLibraryMutationKind.dislikes, canPush: () => true);
        await Future<void>.delayed(Duration.zero);
        expect(pushes, isEmpty);
      });
      await Future<void>.delayed(Duration.zero);
      await coordinator.flush(canPush: () => true);

      expect(pushes, [(lists, dislikes)]);
      expect(pushes.single.$1, <String, Object?>{'revision': 3});
    });

    test('an offline mutation stays pending until a current connection can push it', () async {
      coordinator.markChanged(MusicLibraryMutationKind.lists);
      await coordinator.flush(canPush: () => false);
      expect(pushes, isEmpty);

      lists = <String, Object?>{'revision': 1};
      await coordinator.flush(canPush: () => true);
      expect(pushes, [(lists, null)]);
    });

    test('a failed acknowledgement stays pending and is retried', () async {
      var fail = true;
      coordinator = MusicSyncMutationCoordinator(
        readLists: () => lists,
        readDislikes: () async => dislikes,
        push: (listSnapshot, dislikeSnapshot) async {
          pushes.add((listSnapshot, dislikeSnapshot));
          if (fail) throw Exception('not acknowledged');
        },
      );
      await flushKinds([MusicLibraryMutationKind.lists]);
      expect(pushes, hasLength(1));
      fail = false;
      await coordinator.flush(canPush: () => true);
      expect(pushes, [(lists, null), (lists, null)]);
    });

    test('a newer mutation during an in-flight push gets its own delivery', () async {
      final acknowledged = Completer<void>();
      coordinator = MusicSyncMutationCoordinator(
        readLists: () => lists,
        readDislikes: () async => dislikes,
        push: (listSnapshot, dislikeSnapshot) async {
          pushes.add((listSnapshot, dislikeSnapshot));
          if (pushes.length == 1) await acknowledged.future;
        },
      );
      final flushing = flushKinds([MusicLibraryMutationKind.lists]);
      expect(pushes, hasLength(1));

      lists = <String, Object?>{'revision': 1};
      coordinator.markChanged(MusicLibraryMutationKind.lists);
      acknowledged.complete();
      await flushing;

      expect(pushes, hasLength(2));
      expect(pushes[0].$1, <String, Object?>{'revision': 0});
      expect(pushes[0].$2, isNull);
      expect(pushes[1].$1, same(lists));
      expect(pushes[1].$2, isNull);
    });

    test('reset prevents an old acknowledgement from becoming the new baseline', () async {
      final acknowledged = Completer<void>();
      coordinator = MusicSyncMutationCoordinator(
        readLists: () => lists,
        readDislikes: () async => dislikes,
        push: (listSnapshot, dislikeSnapshot) async {
          pushes.add((listSnapshot, dislikeSnapshot));
          if (pushes.length == 1) await acknowledged.future;
        },
      );
      final flushing = flushKinds([MusicLibraryMutationKind.lists]);
      coordinator.reset();
      acknowledged.complete();
      await flushing;

      await coordinator.flush(canPush: () => true);
      expect(pushes, [(lists, null), (lists, null)]);
    });

    test('a remote overwrite invalidates an older in-flight acknowledgement', () async {
      final acknowledged = Completer<void>();
      coordinator = MusicSyncMutationCoordinator(
        readLists: () => lists,
        readDislikes: () async => dislikes,
        push: (listSnapshot, dislikeSnapshot) async {
          pushes.add((listSnapshot, dislikeSnapshot));
          if (pushes.length == 1) await acknowledged.future;
        },
      );
      final flushing = flushKinds([MusicLibraryMutationKind.lists]);
      expect(pushes, hasLength(1));

      await coordinator.overwrite(() async {
        lists = <String, Object?>{'revision': 2};
      });
      acknowledged.complete();
      await flushing;

      lists = <String, Object?>{'revision': 0};
      await flushKinds([MusicLibraryMutationKind.lists]);
      expect(pushes, hasLength(2));
      expect(pushes.last.$1, same(lists));
      expect(pushes.last.$2, isNull);
    });

    test('reset does not strand a local edit made during an old overwrite', () async {
      final releaseOverwrite = Completer<void>();
      final overwriting = coordinator.overwrite(() => releaseOverwrite.future);
      coordinator.reset();

      lists = <String, Object?>{'revision': 2};
      coordinator.handleMutation(MusicLibraryMutationKind.lists, canPush: () => true);
      expect(pushes, isEmpty);

      releaseOverwrite.complete();
      await overwriting;
      await Future<void>.delayed(Duration.zero);

      expect(pushes, [(lists, null)]);
    });

    test('a failed overwrite keeps pending work and does not become the baseline', () async {
      await flushKinds([MusicLibraryMutationKind.lists]);
      lists = <String, Object?>{'revision': 1};
      coordinator.handleMutation(MusicLibraryMutationKind.lists, canPush: () => true);

      await expectLater(
        coordinator.overwrite(() async {
          lists = <String, Object?>{'revision': 2};
          coordinator.handleMutation(MusicLibraryMutationKind.lists, canPush: () => true);
          throw StateError('not saved');
        }),
        throwsStateError,
      );
      await Future<void>.delayed(Duration.zero);
      await coordinator.flush(canPush: () => true);

      expect(pushes, hasLength(2));
      expect(pushes.last.$1, same(lists));
      expect(pushes.last.$2, isNull);
    });

    test('a stale connection predicate retains work for the next current flush', () async {
      const capturedGeneration = 1;
      var currentGeneration = capturedGeneration;
      coordinator.handleMutation(
        MusicLibraryMutationKind.lists,
        canPush: () => capturedGeneration == currentGeneration,
      );
      currentGeneration++;

      await Future<void>.delayed(Duration.zero);
      expect(pushes, isEmpty);
      await coordinator.flush(canPush: () => true);
      expect(pushes, [(lists, null)]);
    });
  });
}
