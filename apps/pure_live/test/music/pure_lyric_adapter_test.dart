import 'package:desen_ui/desen_ui.dart';
import 'package:flutter_lyric/flutter_lyric.dart' as fl;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_storage/live_storage.dart';
import 'package:live_vod/live_vod.dart' show VodSubtitleLine;
import 'package:material_ui/material_ui.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.g.dart';
import 'package:pure_live/modules/music/controller/lyric/music_lyric_settings.dart';
import 'package:pure_live/modules/music/widgets/music_lyric_preview.dart';
import 'package:pure_live/shared/lyric/pure_lyric_adapter.dart';

void main() {
  setUp(() async {
    await StorageStores.openInMemory();
    await StoragePrefs.init();
  });

  test('toFlutterLyricDocument preserves word timing, secondary order, and offset polarity', () {
    const source = audio.LyricDocument(
      offset: Duration(milliseconds: 1000),
      metadata: {'ti': 'Sample'},
      lines: [
        audio.LyricLine(
          start: Duration(seconds: 10),
          end: Duration(seconds: 14),
          text: '夜色漫过窗台',
          translation: 'Night spills over the windowsill',
          romanization: 'ye se man guo chuang tai',
          words: [
            audio.LyricWord(
              start: Duration(seconds: 10),
              duration: Duration(milliseconds: 500),
              text: '夜色',
            ),
            audio.LyricWord(
              start: Duration(milliseconds: 10500),
              duration: Duration(milliseconds: 700),
              text: '漫过',
            ),
          ],
        ),
        audio.LyricLine(
          start: Duration(seconds: 15),
          text: '第二句',
        ),
      ],
    );

    final flDoc = toFlutterLyricDocument(
      source,
      settings: MusicLyricsSettings.standard.copyWith(swapLyricSecondary: true),
    );

    // Offset polarity inverted: +1000ms delay in media_core_audio -> -1000ms in flutter_lyric.
    expect(flDoc.offset, const Duration(milliseconds: -1000));
    expect(flDoc.title, 'Sample');
    expect(flDoc.lines, hasLength(2));
    expect(flDoc.lines.first.words, hasLength(2));
    expect(flDoc.lines.first.words!.first.end, const Duration(milliseconds: 10500));
    expect(flDoc.lines.first.translation, 'ye se man guo chuang tai\nNight spills over the windowsill');

    // Verify controller timeline matches media_core_audio indexAt(+1000ms delay).
    final controller = fl.LyricController(document: flDoc);
    addTearDown(controller.dispose);
    controller.setPosition(const Duration(milliseconds: 10500));
    expect(controller.activeLineIndex, isNull);
    controller.setPosition(const Duration(milliseconds: 11000));
    expect(controller.activeLineIndex, 0);

    // Disabling word lyrics strips word timings.
    final plain = toFlutterLyricDocument(
      source,
      settings: MusicLyricsSettings.standard.copyWith(playWordLyrics: false, showRomanization: false),
    );
    expect(plain.lines.first.words, isNull);
    expect(plain.lines.first.translation, 'Night spills over the windowsill');
  });

  test('biliLyricsToFlutterDocument converts synced lines and drops blanks', () {
    final doc = biliLyricsToFlutterDocument(const [
      VodSubtitleLine(start: Duration(seconds: 1), end: Duration(seconds: 3), text: '第一句'),
      VodSubtitleLine(start: Duration(seconds: 4), end: Duration(seconds: 5), text: '   '),
      VodSubtitleLine(start: Duration(seconds: 6), end: Duration(seconds: 9), text: '第二句'),
    ]);
    expect(doc.lines, hasLength(2));
    expect(doc.lines.first.text, '第一句');
    expect(doc.lines.first.end, const Duration(seconds: 3));
    expect(doc.lines.last.text, '第二句');
  });

  test('MusicLyricsSettingsController persists lyricStyle and lyricBlur', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(musicLyricsSettingsProvider).lyricStyle, MusicLyricStyle.appleMusic);
    expect(container.read(musicLyricsSettingsProvider).lyricBlur, isFalse);

    await container.read(musicLyricsSettingsProvider.notifier).setLyricStyle(MusicLyricStyle.aurora);
    await container.read(musicLyricsSettingsProvider.notifier).setLyricBlur(value: true);

    final reloaded = ProviderContainer();
    addTearDown(reloaded.dispose);
    expect(reloaded.read(musicLyricsSettingsProvider).lyricStyle, MusicLyricStyle.aurora);
    expect(reloaded.read(musicLyricsSettingsProvider).lyricBlur, isTrue);
  });

  testWidgets('MusicLyricPreview renders across all presets in both light and dark themes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(720, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final brightness in [Brightness.dark, Brightness.light]) {
      final container = ProviderContainer();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TranslationProvider(
            child: DsTheme(
              data: brightness == Brightness.dark ? DsThemeData.dark() : DsThemeData.light(),
              child: const MaterialApp(
                home: Scaffold(body: SingleChildScrollView(child: MusicLyricPreview())),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(fl.LyricView), findsOneWidget);

      for (final style in MusicLyricStyle.values) {
        await tester.runAsync(() => container.read(musicLyricsSettingsProvider.notifier).setLyricStyle(style));
        await tester.pump(const Duration(milliseconds: 80));
        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      container.dispose();
    }
  });
}
