import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_storage/live_storage.dart';
import 'package:media_core/media_core.dart' show PlayerKernel;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/app.dart'
    show AudioOwner, AudioOwnerKind, audioArbiterProvider, playerKernelProvider, selectedModuleProvider;
import 'package:pure_live/modules/bilimusic/controller/bilimusic_playback.dart' show biliMusicPlaybackProvider;
import 'package:pure_live/modules/music/controller/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/controller/playback/music_playback.dart'
    show musicModulePlayerGuardProvider, musicPlayerProvider;
import 'package:pure_live/shared/shared.dart' show AppModule;

void main() {
  setUpAll(() async {
    await StorageStores.openInMemory();
    await StoragePrefs.init();
  });

  test('switching modules invalidates musicPlayerProvider without Riverpod onDispose assertions', () async {
    await StoragePrefs.setBool('music.play.autoplay', false);
    final driver = audio.MediaSessionDriver(
      handler: audio.MediaSessionHandler(
        onPlay: () async {},
        onPause: () async {},
        onSeek: (_) async {},
        onStop: () async {},
      ),
    );
    audio.MediaSessionBootstrap.install(driver);
    addTearDown(audio.MediaSessionBootstrap.disable);

    final kernel = PlayerKernel();
    final container = ProviderContainer(
      overrides: [
        playerKernelProvider.overrideWithValue(kernel),
        musicSourceListProvider.overrideWithValue(const []),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await kernel.dispose();
    });

    container
      ..read(selectedModuleProvider.notifier).selected = AppModule.music
      ..read(musicModulePlayerGuardProvider)
      ..read(musicPlayerProvider);
    await container
        .read(audioArbiterProvider.notifier)
        .claim(const AudioOwner(AudioOwnerKind.music, 'music'), () async {});

    expect(
      () => container.read(selectedModuleProvider.notifier).selected = AppModule.live,
      returnsNormally,
    );

    // The guard releases from its own microtask, and the release's write lands
    // a microtask after that call, so the table empties a boundary or two past
    // the switch — walk boundaries until it settles rather than counting them.
    for (var i = 0; i < 10 && container.read(audioArbiterProvider).isNotEmpty; i++) {
      await Future<void>.microtask(() {});
    }
    expect(container.read(audioArbiterProvider), isEmpty);
  });

  test('disposing biliMusicPlaybackProvider does not trigger Riverpod onDispose assertions', () async {
    final kernel = PlayerKernel();
    final container = ProviderContainer(
      overrides: [
        playerKernelProvider.overrideWithValue(kernel),
      ],
    );
    addTearDown(() async {
      await kernel.dispose();
    });

    container.read(biliMusicPlaybackProvider);
    expect(container.dispose, returnsNormally);
    await Future<void>.microtask(() {});
  });
}
