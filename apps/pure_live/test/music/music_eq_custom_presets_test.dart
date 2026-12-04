import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_storage/live_storage.dart';
import 'package:media_core_mpv_audio/media_core_mpv_audio.dart' show Ebur128Effect, EqualizerEffect;

import 'package:pure_live/modules/music/controller/playback/eq/music_eq_config.dart';
import 'package:pure_live/modules/music/controller/playback/eq/music_eq_custom_presets.dart';
import 'package:pure_live/modules/music/controller/playback/eq/music_eq_engine_effects.dart';

void main() {
  setUpAll(() async {
    await StorageStores.openInMemory();
    await StoragePrefs.init();
  });

  setUp(() async {
    // The store survives across tests; each starts with an empty shelf.
    await StoragePrefs.setString(kMusicCustomPresetsKey, '[]');
  });

  test('save snapshots the curve in force and applyCustomPreset rides it back', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final eq = container.read(musicEqProvider.notifier);
    await eq.applyPreset(kMusicEqPresets.first);
    await eq.setPreamp(2.5);
    await eq.setEffect('bass', enabled: true, amount: 0.6);

    final custom = container.read(musicCustomPresetsProvider.notifier);
    final saved = await custom.save('深夜人声');

    expect(container.read(musicCustomPresetsProvider), hasLength(1));
    expect(saved.name, '深夜人声');
    expect(saved.gains, kMusicEqPresets.first.gains);
    expect(saved.preampDb, 2.5);
    expect(saved.effects['bass']?.enabled, isTrue);

    // A different curve, then the saved preset back — curve, preamp,
    // effects and the preset id all return.
    await eq.applyPreset(kMusicEqPresets.last);
    await eq.applyCustomPreset(saved);
    final restored = container.read(musicEqProvider);
    expect(restored.gains, saved.gains);
    expect(restored.preampDb, 2.5);
    expect(restored.effectOf('bass').enabled, isTrue);
    expect(restored.presetId, '$kMusicCustomPresetPrefix${saved.id}');
  });

  test('remove forgets the preset and the configuration keeps its curve', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final eq = container.read(musicEqProvider.notifier);
    final custom = container.read(musicCustomPresetsProvider.notifier);
    final saved = await custom.save('roads');
    await eq.applyCustomPreset(saved);

    await custom.remove(saved.id);
    expect(container.read(musicCustomPresetsProvider), isEmpty);
    final kept = container.read(musicEqProvider);
    expect(kept.gains, saved.gains);
    // The id points nowhere now — the curve plays but no preset owns it.
    expect(customPresetIdOf(kept.presetId), isNotNull);
    expect(container.read(musicCustomPresetsProvider), isEmpty);
  });

  test('a damaged store entry is dropped, not thrown', () {
    expect(MusicCustomEqPreset.fromJson(null), isNull);
    expect(MusicCustomEqPreset.fromJson(<String, Object?>{}), isNull);
    expect(
      MusicCustomEqPreset.fromJson(<String, Object?>{
        'id': 'x',
        'name': 'n',
        'gains': <Object?>[1, 2, 3],
      }),
      isNull,
    );
  });

  test('save preserves parametric nodes and engine effects emit Ebur128 probe and vocal dip', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final eq = container.read(musicEqProvider.notifier);
    await eq.update(
      container.read(musicEqProvider).copyWith(
        enabled: true,
        analysis: true,
        nodes: const [MusicEqNode(id: 'n1', enabled: true, frequency: 520, q: 1.8, gainDb: -3)],
        effects: const {'vocal': MusicFxNode(enabled: true, amount: 0.8)},
      ),
    );

    final custom = container.read(musicCustomPresetsProvider.notifier);
    final saved = await custom.save('含参量节点');
    expect(saved.nodes, hasLength(1));
    expect(saved.nodes.first.frequency, 520);

    await eq.reset();
    await eq.applyCustomPreset(saved);
    expect(container.read(musicEqProvider).nodes, hasLength(1));
    expect(container.read(musicEqProvider).nodes.first.gainDb, -3);

    final effects = musicEqAudioEffects(container.read(musicEqProvider).copyWith(analysis: true));
    expect(effects.whereType<Ebur128Effect>(), isNotEmpty);
    final vocal300 = effects.whereType<EqualizerEffect>().where((e) => e.frequency == 300).toList();
    expect(vocal300, isNotEmpty);
    expect(vocal300.first.gain, lessThan(0));
  });
}
