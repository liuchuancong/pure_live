import 'package:desen_ui/desen_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:live_platform/live_platform.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pure_live/app/providers/boot/environment_providers.dart';
import 'package:pure_live/app/providers/settings/settings_section_provider.dart';
import 'package:pure_live/app/routing/router/app_router.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.g.dart';
import 'package:pure_live/modules/live/shield/shield.dart';

/// In-memory shield rules controller so widget tests never block on SQLite
/// I/O inside `FakeAsync`.
final class _MemoryShieldRules extends ShieldRulesController {
  @override
  ShieldRules build() => (enabled: true, keywords: const [], users: const []);

  @override
  Future<void> persist(String key, Object? value) async {}
}

/// The room shield panel's settings gear, end to end: the tap runs the
/// shared stand-alone opener, which selects the shield section on the
/// settings surface, raises the stand-alone mark (the pushed screen must
/// not retire itself into a pane this caller is not looking at), and
/// travels to the section's route.
///
/// The destination here is a stand-in `GoRoute`: the real typed route's
/// imperative push does not survive the first frame under `FakeAsync`, so
/// page persistence itself is verified in the running app, not here.
void main() {
  testWidgets("the room shield panel's gear opens the shield section", (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final container = ProviderContainer(
      overrides: [
        platformRuntimeProvider.overrideWithValue(
          PlatformBootstrap.init(appNamespace: 'pure_live_test', debug: true, packageIdentity: false),
        ),
        shieldRulesProvider.overrideWith(_MemoryShieldRules.new),
      ],
    );
    addTearDown(container.dispose);
    String? routedTo;
    final router = GoRouter(
      initialLocation: '/room/live/1',
      routes: [
        GoRoute(path: '/room/:platform/:roomId', builder: (_, _) => const RoomShieldPanel()),
        GoRoute(
          path: '/settings/:section',
          builder: (_, state) {
            routedTo = state.pathParameters['section'];
            return const Scaffold(body: Text('SECTION SCREEN'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TranslationProvider(
          child: DsScope(
            theme: DsThemeData(brightness: Brightness.dark),
            child: MaterialApp.router(routerConfig: router),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await container.read(shieldRulesProvider.notifier).addKeyword('广告');
    await tester.pump();

    settingsSectionStandsAlone = false;
    final gear = find.byWidgetPredicate((widget) => widget is DsIcon && widget.icon == DsIcons.settings);
    expect(gear, findsOneWidget);
    await tester.tap(gear);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // The route was asked for the shield section…
    expect(routedTo, 'shield');
    expect(find.text('SECTION SCREEN'), findsOneWidget);
    // …and the surface remembers the section for its pane. The stand-alone
    // mark stays raised here: this stand-in route has no real section screen
    // to consume it (the real one reads and clears it as it arrives).
    expect(container.read(settingsSectionProvider), SettingsSection.shield);
    expect(settingsSectionStandsAlone, isTrue);
    settingsSectionStandsAlone = false;
  });
}
