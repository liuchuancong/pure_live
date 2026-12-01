import 'dart:async';

import 'package:live_iptv/src/library/in_memory_iptv_store/in_memory_iptv_store.dart';
import 'package:live_iptv/src/library/iptv_library/iptv_library.dart';
import 'package:live_iptv/src/library/iptv_store/iptv_store.dart';
import 'package:live_iptv/src/model/model.dart';
import 'package:test/test.dart';

/// A store that can pause a reload after it read the old playlist document,
/// then pause a commit before that document is replaced.
final class _InterleavingStore implements IptvStore {
  final inner = InMemoryIptvStore();
  final changeController = StreamController<void>.broadcast();
  Completer<void>? holdPlaylistRead;
  Completer<void>? holdPlaylistWrite;

  void notify() => changeController.add(null);

  @override
  Stream<void> get changes => changeController.stream;

  @override
  Future<List<IptvPlaylist>> loadPlaylists() async {
    final snapshot = await inner.loadPlaylists();
    await holdPlaylistRead?.future;
    return snapshot;
  }

  @override
  Future<void> saveChannels(List<IptvChannel> channels) async {
    await inner.saveChannels(channels);
    notify();
  }

  @override
  Future<void> savePlaylists(List<IptvPlaylist> playlists) async {
    await holdPlaylistWrite?.future;
    await inner.savePlaylists(playlists);
    notify();
  }

  @override
  Future<List<IptvChannel>> loadChannels() => inner.loadChannels();
  @override
  Future<List<EpgSource>> loadGuideSources() => inner.loadGuideSources();
  @override
  Future<List<EpgChannel>> loadGuideChannels() => inner.loadGuideChannels();
  @override
  Future<List<EpgProgramme>> loadGuideProgrammes() => inner.loadGuideProgrammes();
  @override
  Future<List<EpgMapping>> loadGuideMappings() => inner.loadGuideMappings();
  @override
  Future<List<IptvGroup>> loadGroups() => inner.loadGroups();
  @override
  Future<List<IptvLineHealth>> loadLineHealth() => inner.loadLineHealth();
  @override
  Future<void> saveGuideSources(List<EpgSource> sources) => inner.saveGuideSources(sources);
  @override
  Future<void> saveGuideChannels(List<EpgChannel> channels) => inner.saveGuideChannels(channels);
  @override
  Future<void> saveGuideProgrammes(List<EpgProgramme> programmes) => inner.saveGuideProgrammes(programmes);
  @override
  Future<void> saveGuideMappings(List<EpgMapping> mappings) => inner.saveGuideMappings(mappings);
  @override
  Future<void> saveGroups(List<IptvGroup> groups) => inner.saveGroups(groups);
  @override
  Future<void> saveLineHealth(List<IptvLineHealth> health) => inner.saveLineHealth(health);

  Future<void> close() => changeController.close();
}

void main() {
  test('a reload cannot install an old playlist over a commit still writing', () async {
    final store = _InterleavingStore();
    final library = IptvLibrary(store);
    addTearDown(library.dispose);
    addTearDown(store.close);
    const original =
        '#EXTM3U\n'
        '#EXTINF:-1 tvg-id="one.tv",One\n'
        'http://stream/one\n';
    const added =
        '#EXTM3U\n'
        '#EXTINF:-1 tvg-id="two.tv",Two\n'
        'http://stream/two\n';
    await library.importFromText(original, name: 'Original');

    store
      ..holdPlaylistRead = Completer<void>()
      ..notify();
    await pumpEventQueue();

    store.holdPlaylistWrite = Completer<void>();
    final commit = library.importFromText(added, name: 'Added');
    await pumpEventQueue();
    expect(library.playlists, hasLength(2));

    store.holdPlaylistRead!.complete();
    await pumpEventQueue();
    expect(library.playlists, hasLength(2));
    expect(library.playlistNamed('Added'), isNotNull);

    store.holdPlaylistWrite!.complete();
    await commit;
    await pumpEventQueue();
    expect(library.playlists, hasLength(2));
    expect(library.playlistNamed('Original'), isNotNull);
    expect(library.playlistNamed('Added'), isNotNull);
  });
}
