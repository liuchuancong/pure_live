import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/shared/widgets/app_panel.dart';

/// What an [AppPanel] does over the on-screen keyboard, in the shapes a phone
/// gives it. The sheet or the side panel is raised above the keyboard and
/// keeps its title inside the window; in a short window — a phone held
/// sideways — the panel draws itself compact so the field being typed in
/// stays in view instead of being squeezed out by the panel's own chrome.
void main() {
  Future<({Rect panel, Rect title, Rect search, Rect content})> open(
    WidgetTester tester, {
    required Size window,
    required double keyboard,
  }) async {
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      DsApp(
        home: Builder(
          builder: (context) => Center(
            child: DsButton(
              onPressed: () => showAppPanel<void>(
                context: context,
                builder: (context) => AppPanel(
                  title: const Text('Queue'),
                  scrollable: false,
                  child: SizedBox(
                    key: const Key('content'),
                    // The rule the music stage's panels size their lists by.
                    height: (MediaQuery.sizeOf(context).height * 0.62).clamp(320.0, 620.0),
                    child: Column(
                      children: [
                        const SizedBox(height: 40, child: Text('search')),
                        Expanded(child: ListView(children: const [Text('row 1'), Text('row 2')])),
                      ],
                    ),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return (
      panel: tester.getRect(find.byType(DsPanel)),
      title: tester.getRect(find.text('Queue')),
      search: tester.getRect(find.text('search')),
      content: tester.getRect(find.byKey(const Key('content'))),
    );
  }

  group('a panel over the keyboard', () {
    testWidgets('a portrait sheet sits on the keyboard with its title and its field in view', (tester) async {
      final g = await open(tester, window: const Size(360, 800), keyboard: 280);
      expect(g.panel.bottom, 800 - 280);
      expect(g.panel.top, 24);
      expect(g.title.top, greaterThanOrEqualTo(24));
      expect(g.search.top, greaterThanOrEqualTo(g.title.bottom));
      expect(g.search.bottom, lessThanOrEqualTo(800 - 280));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a small portrait sheet draws compact and keeps more of its list', (tester) async {
      final g = await open(tester, window: const Size(320, 568), keyboard: 220);
      expect(g.panel.bottom, 568 - 220);
      expect(g.search.top, greaterThanOrEqualTo(24));
      expect(g.search.bottom, lessThanOrEqualTo(568 - 220));
      // The panel's own chrome took 108 px above the field at full size;
      // compact it takes 80, and the list under the field has the difference.
      expect(g.search.top - g.panel.top, 80);
      expect(g.content.height, greaterThan(200));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a landscape side panel keeps the field in view above the keyboard', (tester) async {
      final g = await open(tester, window: const Size(800, 360), keyboard: 180);
      expect(g.panel.bottom, lessThanOrEqualTo(360 - 180));
      expect(g.panel.top, 24);
      expect(g.title.top, greaterThanOrEqualTo(24));
      expect(g.search.top, greaterThanOrEqualTo(g.title.bottom));
      expect(g.search.bottom, lessThanOrEqualTo(360 - 180));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a narrow landscape sheet keeps the field in view above the keyboard', (tester) async {
      final g = await open(tester, window: const Size(600, 360), keyboard: 180);
      expect(g.panel.top, 24);
      expect(g.panel.bottom, lessThanOrEqualTo(360 - 180));
      expect(g.title.top, greaterThanOrEqualTo(24));
      expect(g.search.top, greaterThanOrEqualTo(g.title.bottom));
      expect(g.search.bottom, lessThanOrEqualTo(360 - 180));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a keyboard that leaves a sliver still shows the title', (tester) async {
      // A keyboard covering two thirds of a sideways phone leaves the panel
      // its title and nothing else: the content has no room at all there,
      // and the panel's own chrome overruns the sliver by a few pixels.
      final g = await open(tester, window: const Size(800, 360), keyboard: 240);
      expect(g.title.top, greaterThanOrEqualTo(24));
      expect(g.title.bottom, lessThanOrEqualTo(360 - 240));
      expect(g.panel.bottom, lessThanOrEqualTo(360 - 240));
      expect(tester.takeException(), isA<FlutterError>());
    });

    testWidgets('with no keyboard up the panel keeps its full spacing', (tester) async {
      final g = await open(tester, window: const Size(360, 800), keyboard: 0);
      // No keyboard: the sheet reaches the screen's bottom edge and pads
      // the home indicator inside its surface.
      expect(g.panel.bottom, 800);
      expect(g.search.top - g.panel.top, 108);
      expect(g.content.height, closeTo(800 * 0.62, 0.5));
      expect(tester.takeException(), isNull);
    });
  });
}
