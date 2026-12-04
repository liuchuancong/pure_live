import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_storage/live_storage.dart';
import 'package:live_vod/live_vod.dart' show VodDashAudio, VodLyric, VodPlayInfo;

import 'package:pure_live/modules/bilimusic/controller/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_eq.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_playback.dart' show parseBiliLrc;
import 'package:pure_live/modules/bilimusic/controller/bilimusic_settings.dart';
import 'package:pure_live/modules/music/controller/playback/eq/music_eq_config.dart';
import 'package:pure_live/modules/music/controller/playback/eq/music_eq_custom_presets.dart';

void main() {
  setUpAll(() async {
    await StorageStores.openInMemory();
    await StoragePrefs.init();
  });

  setUp(() async {
    await StoragePrefs.setString('bilimusic.settings.v1', '');
    await StoragePrefs.setString('bilimusic.library.v1', '');
    await StoragePrefs.setString(kBiliMusicEqKey, '');
  });

  group('BiliAudioQualityPick', () {
    const a64 = VodDashAudio(id: 30216, url: 'https://cdn/64', bandwidth: 64000);
    const a132 = VodDashAudio(id: 30232, url: 'https://cdn/132', bandwidth: 132000);
    const a192 = VodDashAudio(id: 30280, url: 'https://cdn/192', bandwidth: 192000);
    const flac = VodDashAudio(id: 30251, url: 'https://cdn/flac', bandwidth: 960000);
    const dolby = VodDashAudio(id: 30250, url: 'https://cdn/dolby', bandwidth: 640000);

    test('picks exact tier when available and falls down ladder honestly when missing', () {
      const full = VodPlayInfo(url: '', audios: [a64, a132, a192], flac: flac, dolby: dolby);
      expect(BiliAudioQuality.dolby.pickFrom(full)?.id, 30250);
      expect(BiliAudioQuality.flac.pickFrom(full)?.id, 30251);
      expect(BiliAudioQuality.k192.pickFrom(full)?.id, 30280);
      expect(BiliAudioQuality.k132.pickFrom(full)?.id, 30232);
      expect(BiliAudioQuality.k64.pickFrom(full)?.id, 30216);
      expect(BiliAudioQuality.auto.pickFrom(full)?.id, 30280);

      // Without dolby: dolby falls back to flac.
      const noDolby = VodPlayInfo(url: '', audios: [a64, a132], flac: flac);
      expect(BiliAudioQuality.dolby.pickFrom(noDolby)?.id, 30251);

      // Without dolby or flac: both fall back to highest standard track.
      const standardOnly = VodPlayInfo(url: '', audios: [a64, a132]);
      expect(BiliAudioQuality.dolby.pickFrom(standardOnly)?.id, 30232);
      expect(BiliAudioQuality.flac.pickFrom(standardOnly)?.id, 30232);
      expect(BiliAudioQuality.k192.pickFrom(standardOnly)?.id, 30232);
    });
  });

  group('BiliMusicSettingsController', () {
    test('persists all new preferences and clamps concurrent downloads to 1..5', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(biliMusicSettingsProvider.notifier)
        ..setAudioQuality(BiliAudioQuality.flac)
        ..setDownloadQuality(BiliAudioQuality.dolby)
        ..setDownloadConcurrent(99)
        ..setDownloadWriteLyric(value: false)
        ..setFollowMusicEq(value: true)
        ..setOfflineFirst(value: false)
        ..setLyricFallback(value: false)
        ..setQueueRestore(value: false);

      final state = container.read(biliMusicSettingsProvider);
      expect(state.audioQuality, BiliAudioQuality.flac);
      expect(state.downloadQuality, BiliAudioQuality.dolby);
      expect(state.downloadConcurrent, 5);
      expect(state.downloadWriteLyric, isFalse);
      expect(state.followMusicEq, isTrue);
      expect(state.offlineFirst, isFalse);
      expect(state.lyricFallback, isFalse);
      expect(state.queueRestore, isFalse);

      ctrl.setDownloadConcurrent(0);
      expect(container.read(biliMusicSettingsProvider).downloadConcurrent, 1);

      // Roundtrip via JSON
      final restored = BiliMusicSettings.fromJson(container.read(biliMusicSettingsProvider).toJson());
      expect(restored.audioQuality, BiliAudioQuality.flac);
      expect(restored.downloadQuality, BiliAudioQuality.dolby);
      expect(restored.downloadConcurrent, 1);
      expect(restored.followMusicEq, isTrue);
    });
  });

  group('BiliMusicEqController', () {
    test('stores independent EQ profile and restores custom preset nodes', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(biliMusicEqProvider.notifier);
      final custom = MusicCustomEqPreset(
        id: 'c1',
        name: 'B站人声',
        gains: List<double>.filled(10, 1.5),
        preampDb: 2,
        effects: const {'vocal': MusicFxNode(enabled: true, amount: 0.7)},
        nodes: const [MusicEqNode(id: 'n1', enabled: true, frequency: 420, q: 1.4, gainDb: -2.5)],
      );
      await ctrl.applyCustomPreset(custom);

      final eq = container.read(biliMusicEqProvider);
      expect(eq.preampDb, 2);
      expect(eq.effectOf('vocal').enabled, isTrue);
      expect(eq.nodes, hasLength(1));
      expect(eq.nodes.first.frequency, 420);
      expect(eq.presetId, '${kMusicCustomPresetPrefix}c1');

      await ctrl.reset();
      final afterReset = container.read(biliMusicEqProvider);
      expect(afterReset.preampDb, 0);
      expect(afterReset.gains.every((g) => g == 0), isTrue);
    });
  });

  group('BiliMusicLibraryController', () {
    test('addSongs deduplicates and adds in one batch', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(biliMusicLibraryProvider.notifier);
      final id = ctrl.createPlaylist('ACG 精选');
      expect(id, isNotNull);

      const s1 = BiliSong(bvid: 'BV1xx411c7mD', cid: 1, title: 'Track 1');
      const s2 = BiliSong(bvid: 'BV1xx411c7mD', cid: 2, title: 'Track 2');

      expect(ctrl.addSongs(id!, const [s1, s2, s1]), 2);
      expect(ctrl.addSongs(id, const [s1]), 0);
      expect(container.read(biliMusicLibraryProvider).playlistOf(id)?.songs, hasLength(2));
    });
  });

  group('parseBiliLrc', () {
    test('parses timed multi-stamp LRC lines sorted by start time', () {
      const raw = VodLyric(
        lyric: '[00:12.50][00:30.00]Chorus line\n[00:05.00]First verse\n[ar:Artist]\n',
      );
      final lines = parseBiliLrc(raw);
      expect(lines, hasLength(3));
      expect(lines[0].text, 'First verse');
      expect(lines[0].start, const Duration(seconds: 5));
      expect(lines[0].end, const Duration(seconds: 12, milliseconds: 500));
      expect(lines[1].text, 'Chorus line');
      expect(lines[1].start, const Duration(seconds: 12, milliseconds: 500));
      expect(lines[2].start, const Duration(seconds: 30));
    });

    test('falls back to single untimed line for plain text and empty for blank', () {
      expect(parseBiliLrc(null), isEmpty);
      expect(parseBiliLrc(const VodLyric(lyric: '   ')), isEmpty);
      final plain = parseBiliLrc(const VodLyric(lyric: 'Plain lyric text'));
      expect(plain, hasLength(1));
      expect(plain.first.text, 'Plain lyric text');
    });
  });

  group('BiliDownloadTask', () {
    test('sanitizes file paths, appends multi-part index, and selects flac/m4a extension', () {
      const single = BiliSong(bvid: 'BV1aa1111111', cid: 1, title: 'A/B:C*D? "Song"');
      const multi = BiliSong(bvid: 'BV1bb2222222', cid: 2, title: 'Concert', partIndex: 3, partCount: 5);

      const tM4a = BiliDownloadTask(
        id: 't1',
        song: single,
        quality: BiliAudioQuality.k192,
        phase: BiliDownloadPhase.done,
      );
      const tFlac = BiliDownloadTask(
        id: 't2',
        song: multi,
        quality: BiliAudioQuality.flac,
        phase: BiliDownloadPhase.queued,
      );

      final p1 = tM4a.filePath('/music/bilimusic');
      expect(p1.endsWith('.m4a'), isTrue);
      expect(p1.contains(':'), isFalse);
      expect(p1.contains('*'), isFalse);
      expect(p1.contains('?'), isFalse);

      final p2 = tFlac.filePath('/music/bilimusic');
      expect(p2, '/music/bilimusic/Concert P3.flac');

      // JSON roundtrip
      final restored = BiliDownloadTask.fromJson(tM4a.toJson());
      expect(restored.id, 't1');
      expect(restored.quality, BiliAudioQuality.k192);
      expect(restored.phase, BiliDownloadPhase.done);
      expect(restored.song.bvid, 'BV1aa1111111');
    });
  });
}
