import 'package:desen_ui/desen_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pure_live/l10n/translations.g.dart';
import 'package:pure_live/modules/live/shield/shield.dart';

/// In-memory shield rules controller so widget tests never block on SQLite I/O
/// inside `FakeAsync`.
final class _MemoryShieldRules extends ShieldRulesController {
  @override
  ShieldRules build() => (enabled: true, keywords: const [], users: const []);

  @override
  Future<void> persist(String key, Object? value) async {}
}

/// Widget-level verification for the redesigned shield UI:
/// - [RoomShieldPanel] renders without overflow in narrow dark/light columns,
///   opens directly to keyword input, switches across keywords/users/rules,
///   and reflects master pause state.
/// - `ShieldEntryWall` distinguishes `/…/` regex entries visually and unlocks
///   inline search when a list grows past the threshold.
/// - [ShieldPane] renders the overview card and segmented rule sections cleanly.
void main() {
  Future<ProviderContainer> pumpHarness(
    WidgetTester tester, {
    required Widget child,
    Size size = const Size(320, 600),
    Brightness brightness = Brightness.dark,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final container = ProviderContainer(overrides: [shieldRulesProvider.overrideWith(_MemoryShieldRules.new)]);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TranslationProvider(
          child: DsScope(
            theme: DsThemeData(brightness: brightness),
            child: MaterialApp(home: Scaffold(body: child)),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    return container;
  }

  Finder dsIcon(DsIconData data) => find.byWidgetPredicate((widget) => widget is DsIcon && widget.icon == data);

  testWidgets('RoomShieldPanel opens directly on keywords and switches tabs cleanly in narrow dark column', (
    tester,
  ) async {
    final container = await pumpHarness(tester, child: const RoomShieldPanel(), size: const Size(290, 520));
    await container.read(shieldRulesProvider.notifier).addKeyword('广告');
    await container.read(shieldRulesProvider.notifier).addKeyword('/代练[0-9]+/');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    // Opens straight to keyword list with both plain and regex chips visible.
    expect(find.text('广告'), findsOneWidget);
    expect(find.text('/代练[0-9]+/'), findsOneWidget);
    expect(dsIcon(DsIcons.regex), findsOneWidget);

    // Switch to users tab.
    await tester.tap(find.text('用户'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('还没有屏蔽的用户'), findsOneWidget);

    // Switch to rules tab and verify grouped controls render without overflow.
    await tester.tap(find.text('规则'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('屏蔽纯表情'), findsOneWidget);
    expect(find.text('等级门槛'), findsOneWidget);
    expect(find.text('防刷屏'), findsOneWidget);

    // Pausing master switch shows paused badge and shieldOff icon.
    await container.read(shieldRulesProvider.notifier).setEnabled(value: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('已暂停'), findsOneWidget);
    expect(dsIcon(DsIcons.shieldOff), findsOneWidget);
  });

  testWidgets('RoomShieldPanel reveals inline search for large lists and filters chips', (tester) async {
    final container = await pumpHarness(tester, child: const RoomShieldPanel(), size: const Size(340, 640));
    await container.read(shieldRulesProvider.notifier).setKeywords([for (var i = 0; i < 15; i++) '词条_$i', '特别目标词']);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(dsIcon(DsIcons.search), findsOneWidget);
    final searchField = find.byWidgetPredicate((widget) => widget is DsTextField && widget.placeholder == '筛选已屏蔽条目');
    expect(searchField, findsOneWidget);
    await tester.enterText(searchField, '特别目标');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('特别目标词'), findsOneWidget);
    expect(find.text('词条_0'), findsNothing);
    expect(find.text('1 / 16'), findsOneWidget);
  });

  testWidgets('ShieldPane renders overview card and switches between content, keywords and users', (tester) async {
    final container = await pumpHarness(
      tester,
      size: const Size(900, 800),
      brightness: Brightness.light,
      child: const SingleChildScrollView(padding: EdgeInsets.all(16), child: ShieldPane()),
    );
    await container.read(shieldRulesProvider.notifier).addKeyword('推广');
    await container.read(danmakuFilterProvider.notifier).setBlockEmoteOnly(value: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('启用屏蔽'), findsOneWidget);
    expect(find.text('规则 1 项'), findsOneWidget);
    expect(find.text('关键词 1 条'), findsOneWidget);
    expect(find.text('用户 0 人'), findsOneWidget);

    // Switch to keywords segment.
    await tester.tap(find.text('关键词 (1)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('推广'), findsOneWidget);

    // Switch to users segment.
    await tester.tap(find.text('用户'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('还没有屏蔽的用户'), findsOneWidget);
  });
}
