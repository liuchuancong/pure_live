import 'dart:io' show Directory;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_iptv/live_iptv.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:material_ui/material_ui.dart';
import 'package:pure_live/app/logging/app_log.dart' show initAppLog;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/modules/iptv/controllers/iptv_controller.dart' show iptvLibraryProvider;
import 'package:pure_live/modules/iptv/controllers/iptv_source_updates.dart';
import 'package:pure_live/modules/iptv/controllers/iptv_sources_controller.dart';
import 'package:pure_live/modules/iptv/pages/iptv_sources_page.dart';
import 'package:pure_live/modules/iptv/views/iptv_panels.dart' show IptvIconAction;
import 'package:pure_live/shared/shared.dart' show NavigationItem, PageLayoutFacts, SkeletonRows;

const _playlistUrl = 'http://viewer:secret@example.com/list.m3u8';
const _playlist =
    '#EXTM3U\n'
    '#EXTINF:-1 tvg-id="one.tv" group-title="News",Network One\n'
    'http://stream/one\n'
    '#EXTINF:-1 tvg-id="two.tv" group-title="News",Network Two\n'
    'http://stream/two\n';

void main() {
  late IptvLibrary library;
  late ProviderContainer container;

  setUp(() async {
    await StoragePrefs.initSeeded({});
    initAppLog(directory: await Directory.systemTemp.createTemp('pure-live-sources-page-test'));
    library = IptvLibrary(InMemoryIptvStore());
    await library.load();
    container = ProviderContainer(
      overrides: [iptvLibraryProvider.overrideWith((ref) => Future<IptvLibrary>.syncValue(library))],
    );
    addTearDown(container.dispose);
    addTearDown(library.dispose);
    await container.read(iptvLibraryProvider.future);
  });

  Future<void> seedSources() async {
    await library.importFromText(_playlist, name: 'Network', url: _playlistUrl);
    final now = DateTime.now();
    await library.saveGuide(
      EpgSource.of(
        id: 'local-guide',
        name: 'Local Guide',
        source: '/guides/local.xml',
        createdAt: now,
        lastRefresh: now,
        autoUpdate: false,
      ),
      [EpgChannel.of(sourceId: 'local-guide', channelId: 'one.tv', displayName: 'Network One')],
      const [],
    );
  }

  Future<void> pumpPage(WidgetTester tester, {required Size size}) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final layout = PageLayoutFacts.resolve(areaWidth: size.width, windowWidth: size.width);
    await tester.pumpWidget(
      TranslationProvider(
        child: UncontrolledProviderScope(
          container: container,
          child: DsScope(
            child: MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: PageLayoutScope(layout: layout, child: const IptvSourcesPage()),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('an empty library offers playlist import', (tester) async {
    await pumpPage(tester, size: const Size(1000, 800));

    expect(find.text(t.iptv.sourcesEmptyTitle), findsOneWidget);
    expect(find.text(t.iptv.importPlaylist), findsWidgets);
    expect(find.byType(SkeletonRows), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search and kind filters narrow the combined source list', (tester) async {
    await seedSources();
    await pumpPage(tester, size: const Size(1000, 800));

    expect(find.text('Network'), findsOneWidget);
    expect(find.text('Local Guide'), findsOneWidget);
    expect(find.text('http://•••@example.com/list.m3u8'), findsOneWidget);
    expect(find.textContaining('secret'), findsNothing);
    expect(find.byWidgetPredicate((widget) => widget is IptvIconAction && widget.label == t.iptv.sync), findsOneWidget);

    await tester.enterText(find.byType(DsTextField), 'no such source');
    await tester.pumpAndSettle();
    expect(find.text(t.iptv.sourcesNoMatch), findsOneWidget);
    expect(find.text('Network'), findsNothing);

    await tester.tap(find.descendant(of: find.byType(DsEmptyState), matching: find.byType(DsButton)));
    await tester.pumpAndSettle();
    final filterMenu = find.byWidgetPredicate(
      (widget) => widget is DsMenuAnchor && widget.semanticLabel == t.iptv.sourceFilter,
    );
    await tester.tap(find.descendant(of: filterMenu, matching: find.byType(DsButton)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(DsMenuItem, t.iptv.importKindGuide));
    await tester.pumpAndSettle();
    expect(find.text('Local Guide'), findsOneWidget);
    expect(find.text('Network'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed remote source shows its reason and retry action', (tester) async {
    await seedSources();
    final remote = container.read(iptvSourcesProvider).playlists.single;
    container
        .read(iptvSourceUpdatesProvider.notifier)
        .failed('p:${remote.id}', IptvImportResult(IptvImportStatus.failed, failure: IptvImportFailure.timeout));
    await pumpPage(tester, size: const Size(1000, 800));

    expect(find.text(t.iptv.failureTimeout), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is IptvIconAction && widget.label == t.common.retry),
      findsOneWidget,
    );
    expect(find.byWidgetPredicate((widget) => widget is IptvIconAction && widget.label == t.iptv.sync), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the narrow page publishes its verbs and keeps source cards in bounds', (tester) async {
    await seedSources();
    final subscription = container.listen(pageHeadActionsProvider, (_, _) {});
    addTearDown(subscription.close);
    await pumpPage(tester, size: const Size(320, 700));

    final published = container.read(pageHeadActionsProvider).values.single;
    expect(published.owner, NavigationItem.iptvSources);
    expect(published.actions, hasLength(4));
    expect(published.actions.first, isA<DsButton>());
    expect((published.actions.first as DsButton).semanticLabel, t.iptv.sourcesSearch);
    expect(find.byType(DsTextField), findsNothing);
    expect(find.text('Network'), findsOneWidget);
    expect(find.text('Local Guide'), findsOneWidget);
    for (final name in ['Network', 'Local Guide']) {
      final rect = tester.getRect(find.text(name));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(320));
    }
    expect(tester.takeException(), isNull);
  });
}
