import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_storage/live_storage.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/features/settings/surface/settings_sections.dart' show SettingsSection;
import 'package:pure_live/l10n/translations.g.dart';
import 'package:pure_live/modules/music/controller/lyric/music_desktop_lyric_settings.dart';
import 'package:pure_live/modules/music/pages/music_settings_pane.dart' show MusicLyricPane;
import 'package:pure_live/modules/music/widgets/music_lyric_preview.dart' show MusicDesktopLyricPreview;

void main() {
  setUp(() async {
    await StorageStores.openInMemory();
    await StoragePrefs.init();
  });

  Future<ProviderContainer> pumpPane(
    WidgetTester tester, {
    required Size size,
    required Brightness brightness,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TranslationProvider(
          child: DsScope(
            theme: brightness == Brightness.dark ? DsThemeData.dark() : DsThemeData.light(),
            child: const MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: MusicLyricPane(initialSection: SettingsSection.musicDesktopLyric),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    return container;
  }

  testWidgets('desktop lyric settings render cleanly across desktop/narrow and dark/light themes', (tester) async {
    for (final (size, brightness) in const [
      (Size(1000, 800), Brightness.dark),
      (Size(1000, 800), Brightness.light),
      (Size(420, 800), Brightness.dark),
      (Size(420, 800), Brightness.light),
    ]) {
      await pumpPane(tester, size: size, brightness: brightness);
      expect(find.byType(MusicDesktopLyricPreview), findsOneWidget);
      expect(find.byType(DsSlider), findsNWidgets(4));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('color swatches, alignment, vertical and extreme preview values update without overflow', (tester) async {
    final container = await pumpPane(tester, size: const Size(900, 800), brightness: Brightness.dark);
    final t = tester.element(find.byType(MusicDesktopLyricPreview)).t;

    // Default stroke width aligns with standard (1.0 px).
    expect(container.read(musicDesktopLyricsSettingsProvider).desktopLyricStrokeWidth, 1.0);

    // One-tap colour swatch updates text color immediately.
    await tester.ensureVisible(find.bySemanticsLabel(t.music.desktopLyricColorYellow));
    await tester.tap(find.bySemanticsLabel(t.music.desktopLyricColorYellow));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(container.read(musicDesktopLyricsSettingsProvider).desktopLyricTextColor, 0xFFFFE066);

    // Toggle preview wallpaper backdrop light/dark.
    await tester.ensureVisible(find.bySemanticsLabel(t.settings.themeModeLight));
    await tester.tap(find.bySemanticsLabel(t.settings.themeModeLight));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.bySemanticsLabel(t.settings.themeModeDark), findsOneWidget);

    // Exercise extreme values: max font size, max line gap, zero stroke, vertical mode.
    final notifier = container.read(musicDesktopLyricsSettingsProvider.notifier);
    unawaited(notifier.setDesktopLyricFontSize(64));
    unawaited(notifier.setDesktopLyricLineGap(25));
    unawaited(notifier.setDesktopLyricStrokeWidth(0));
    unawaited(notifier.setDesktopLyricAlignment(audio.DesktopLyricAlignment.right));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    unawaited(notifier.setDesktopLyricVertical(value: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });
}
