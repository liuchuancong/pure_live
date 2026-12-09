import 'package:desen_ui/desen_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pure_live/features/settings/surface/settings_page.dart' show SettingsCategoryPane;
import 'package:pure_live/features/settings/surface/settings_sections.dart' show SettingsSection;
import 'package:pure_live/l10n/translations.g.dart';

/// The settings category page's section cards: a card's tile grows with the
/// viewer's text scale. A fixed tile fit one description line and clipped
/// the second — the card striped "BOTTOM OVERFLOWED" the moment a
/// description wrapped.
void main() {
  const group = (
    labelKey: 'groupPersonalization',
    sections: [SettingsSection.theme, SettingsSection.background, SettingsSection.nav, SettingsSection.browsing],
  );

  Future<void> showCategory(WidgetTester tester, {required Size size, TextScaler scaler = TextScaler.noScaling}) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      TranslationProvider(
        child: DsScope(
          theme: DsThemeData.dark(),
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: scaler),
              child: child!,
            ),
            home: Scaffold(
              body: SettingsCategoryPane(group: group, onOpen: (_) {}),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('every card keeps its description whole at the default scale', (tester) async {
    await showCategory(tester, size: const Size(820, 600));
    final t = tester.element(find.byType(SettingsCategoryPane)).t;
    final desc = find.text(SettingsSection.browsing.description(t));
    expect(desc, findsOneWidget);
    expect(tester.getSize(desc).height, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a large text scale grows the tile instead of clipping the description', (tester) async {
    await showCategory(tester, size: const Size(820, 600), scaler: const TextScaler.linear(1.3));
    final t = tester.element(find.byType(SettingsCategoryPane)).t;
    final desc = find.text(SettingsSection.theme.description(t));
    expect(desc, findsOneWidget);
    expect(tester.getSize(desc).height, greaterThan(0));
    // No stripes: the tile grew with the text.
    expect(tester.takeException(), isNull);
  });

  testWidgets('a narrow category falls to the list rows', (tester) async {
    await showCategory(tester, size: const Size(560, 600));
    final t = tester.element(find.byType(SettingsCategoryPane)).t;
    expect(find.text(SettingsSection.theme.label(t)), findsOneWidget);
    expect(find.byType(DsListSection), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
