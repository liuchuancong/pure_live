import 'package:desen_ui/desen_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show DesktopDistribution, FormFactor, PlatformBootstrap;
import 'package:live_storage/live_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pure_live/app/providers/boot/environment_providers.dart' show platformRuntimeProvider;
import 'package:pure_live/l10n/translations.g.dart';
import 'package:pure_live/modules/iptv/controllers/iptv_controller.dart' show iptvChannelsProvider, iptvLibraryProvider;
import 'package:pure_live/modules/iptv/controllers/iptv_sources_controller.dart';
import 'package:pure_live/modules/iptv/pages/iptv_page.dart';

void main() {
  late StorageStores stores;
  late ProviderContainer container;

  const playlistName = '这是一个非常长的直播源名称用于验证窄屏来源选择栏不会溢出并且能够正确省略显示';
  const playlist =
      '#EXTM3U\n'
      '#EXTINF:-1 tvg-id="one.tv" group-title="测试",测试频道\n'
      'http://stream/1\n';

  setUp(() async {
    stores = await StorageStores.openInMemory();
    await StoragePrefs.init();
    container = ProviderContainer(
      overrides: [
        platformRuntimeProvider.overrideWithValue(
          PlatformBootstrap.init(
            appNamespace: 'pure_live',
            declaredDistribution: DesktopDistribution.unknown,
            formFactor: FormFactor.desktop,
            debug: true,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(iptvLibraryProvider.future);
    final sources = container.read(iptvSourcesProvider.notifier);
    final preview = await sources.previewText(playlist);
    final result = await sources.commitPreview(preview, name: playlistName);
    expect(result.isImported, isTrue);
    final playlistId = container.read(iptvLibraryProvider).value!.playlists.single.id;
    container.read(iptvChannelsProvider.notifier).selectPlaylist(playlistId);
    await pumpEventQueue();
  });

  tearDown(() => stores.close());

  testWidgets('long source names share the narrow row without overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      TranslationProvider(
        child: UncontrolledProviderScope(
          container: container,
          child: const DsScope(
            child: MaterialApp(
              home: Scaffold(body: SizedBox(width: 320, height: 700, child: IptvPage())),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final picker = find.widgetWithText(DsButton, playlistName);
    expect(picker, findsOneWidget);
    final rect = tester.getRect(picker);
    expect(rect.left, greaterThanOrEqualTo(0));
    expect(rect.right, lessThanOrEqualTo(320));
  });
}
