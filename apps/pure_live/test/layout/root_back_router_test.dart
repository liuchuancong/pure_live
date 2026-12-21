import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart' show SystemChannels;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pure_live/app/routing/router/app_router.dart' show appRouterConfig;

/// The system back key where a module's page stands in the routed shell's
/// place.
///
/// The live module's branches are the app's only routed tree; every other
/// module swaps its own page in where the shell was, and the location still
/// ends on the shell's match while its navigator is gone. go_router's own back
/// reads that navigator first and throws before any route is asked — the
/// panel stayed open and the app went to the background instead — so the
/// app's delegate answers from the root navigator alone.
void main() {
  /// Whether the shell (the live module) is the module showing.
  late ValueNotifier<bool> live;

  /// How deep the module page's own back ladder stands: a page that is not
  /// at its root keeps the key for itself.
  late ValueNotifier<bool> deep;

  /// The ladder's retreats: a back the page answered itself.
  late List<int> ladder;

  /// The platform channel's calls: `SystemNavigator.pop` is the framework
  /// moving the app out.
  late List<String> platform;

  setUp(() {
    live = ValueNotifier(true);
    deep = ValueNotifier(false);
    ladder = [];
    platform = [];
  });

  Future<void> mount(WidgetTester tester, {required bool wrapped}) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platform.add(call.method);
      return null;
    });
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
      live.dispose();
      deep.dispose();
    });

    final router = GoRouter(
      initialLocation: '/popular',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              _ShellHost(shell: navigationShell, live: live, deep: deep, ladder: ladder),
          branches: [
            StatefulShellBranch(
              routes: [GoRoute(path: '/popular', builder: (context, state) => const Text('live'))],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(DsApp.router(routerConfig: wrapped ? appRouterConfig(router) : router));
    await tester.pumpAndSettle();
  }

  /// The system back key, as the platform delivers it.
  Future<bool> back(WidgetTester tester) async {
    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    return handled;
  }

  /// A module page's panel: a route the router never hears of.
  Future<void> openPanel(WidgetTester tester) async {
    await tester.tap(find.text('panel'));
    await tester.pumpAndSettle();
    expect(find.text('a panel'), findsOneWidget);
  }

  testWidgets('the bare router throws on a module page: the shell it asks for is gone', (tester) async {
    await mount(tester, wrapped: false);
    live.value = false;
    await tester.pumpAndSettle();
    await openPanel(tester);

    await back(tester);

    // go_router's walk reads the shell navigator's state and finds none; the
    // panel is still open and the framework moved the app out instead.
    expect(tester.takeException(), isA<TypeError>());
    expect(find.text('a panel'), findsOneWidget);
    expect(platform, contains('SystemNavigator.pop'));
  });

  testWidgets('a panel over a module page closes on the back key', (tester) async {
    await mount(tester, wrapped: true);
    live.value = false;
    await tester.pumpAndSettle();
    await openPanel(tester);

    expect(await back(tester), isTrue);

    expect(tester.takeException(), isNull);
    expect(find.text('a panel'), findsNothing);
    expect(find.text('module'), findsOneWidget);
    expect(ladder, isEmpty);
    expect(platform, isNot(contains('SystemNavigator.pop')));
  });

  testWidgets('a module page deep in its own ladder keeps the back key', (tester) async {
    await mount(tester, wrapped: true);
    live.value = false;
    deep.value = true;
    await tester.pumpAndSettle();

    expect(await back(tester), isTrue);

    expect(tester.takeException(), isNull);
    expect(ladder, [1]);
    expect(platform, isNot(contains('SystemNavigator.pop')));
  });

  testWidgets('a module page at its root lets the system pop the app', (tester) async {
    await mount(tester, wrapped: true);
    live.value = false;
    await tester.pumpAndSettle();

    expect(await back(tester), isFalse);

    expect(tester.takeException(), isNull);
    expect(ladder, isEmpty);
    expect(platform, contains('SystemNavigator.pop'));
  });

  testWidgets('the shell on screen answers as before: its root lets the system pop the app', (tester) async {
    await mount(tester, wrapped: true);
    live.value = true;
    await tester.pumpAndSettle();

    expect(await back(tester), isFalse);

    expect(tester.takeException(), isNull);
    expect(find.text('live'), findsOneWidget);
    expect(platform, contains('SystemNavigator.pop'));
  });

  testWidgets('a pushed route pops from the root navigator either way', (tester) async {
    await mount(tester, wrapped: true);
    live.value = false;
    await tester.pumpAndSettle();
    final context = tester.element(find.text('module'));
    Navigator.of(context)
        .push<void>(PageRouteBuilder<void>(pageBuilder: (_, _, _) => const Center(child: Text('page'))));
    await tester.pumpAndSettle();

    expect(await back(tester), isTrue);

    expect(tester.takeException(), isNull);
    expect(find.text('page'), findsNothing);
    expect(platform, isNot(contains('SystemNavigator.pop')));
  });
}

/// The shell's host, the way `AppLayout` composes it: the live module shows
/// the routed shell; any other module puts its own page where the shell was,
/// and the shell leaves the tree with it.
final class _ShellHost extends StatelessWidget {
  const _ShellHost({required this.shell, required this.live, required this.deep, required this.ladder});

  final StatefulNavigationShell shell;
  final ValueListenable<bool> live;
  final ValueListenable<bool> deep;
  final List<int> ladder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: live,
      builder: (context, showing, _) => showing ? shell : _ModulePage(deep: deep, ladder: ladder),
    );
  }
}

/// A module's page: the back ladder every module page in the app wears, and
/// a verb that opens a panel the router never hears of.
final class _ModulePage extends StatelessWidget {
  const _ModulePage({required this.deep, required this.ladder});

  final ValueListenable<bool> deep;
  final List<int> ladder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: deep,
      builder: (context, deep, _) => PopScope(
        canPop: !deep,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) ladder.add(1);
        },
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('module'),
              DsButton(
                onPressed: () => Navigator.of(context)
                    .push<void>(PageRouteBuilder<void>(pageBuilder: (_, _, _) => const Center(child: Text('a panel')))),
                child: const Text('panel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
