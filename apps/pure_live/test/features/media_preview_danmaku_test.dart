import 'dart:async' show Completer, StreamController, unawaited;
import 'dart:io' show Directory, File;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show DesktopDistribution, FormFactor, PlatformBootstrap;
import 'package:live_storage/live_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_core/media_core.dart' show PlayerKernel;
import 'package:pure_live/app/app.dart' show platformRuntimeProvider, playerKernelProvider;
import 'package:pure_live/features/media_preview/media_preview_item.dart' show MediaPreviewItem;
import 'package:pure_live/features/media_preview/media_preview_page.dart'
    show MediaPreviewPage, readDanmakuSidecarInIsolate;
import 'package:pure_live/l10n/translations.g.dart';
import 'package:pure_live/shared/danmaku/danmaku_format.dart' show DanmakuFormat;
import 'package:pure_live/shared/shared.dart' show AdaptiveLayoutScope;

/// Simulates a stateful widget host carrying unsendable async objects (`Future`,
/// `StreamController`) to ensure reading a sidecar from an async instance method
/// never captures `this` into the isolate message.
final class _StatefulReaderHost {
  final Completer<void> pending = Completer<void>();
  final StreamController<int> stream = StreamController<int>.broadcast();

  Future<String> load(String path) async => await readDanmakuSidecarInIsolate(path);

  Future<void> dispose() => stream.close();
}

void main() {
  setUpAll(() async {
    await StorageStores.openInMemory();
    await StoragePrefs.init();
  });

  test('readDanmakuSidecarInIsolate succeeds from an async method on an unsendable host and decodes XML', () async {
    final dir = await Directory.systemTemp.createTemp('media-preview-danmaku-');
    addTearDown(() => dir.delete(recursive: true));
    final xml = File('${dir.path}/recording.xml')
      ..writeAsStringSync(
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<i>\n'
        '<chatserver>pure_live</chatserver>\n'
        '<d p="0.000,1,25,16777215,1796262300,0,0,0" user="观众A">开场弹幕</d>\n'
        '<d p="2.242,1,25,16777215,1796262303,0,0,0" user="冷眼゛">测试录制弹幕</d>\n'
        '</i>\n',
      );

    final host = _StatefulReaderHost();
    addTearDown(host.dispose);

    final source = await host.load(xml.path);
    final entries = DanmakuFormat.xml.decode(source);

    expect(entries, hasLength(2));
    expect(entries[0].time, Duration.zero);
    expect(entries[0].text, '开场弹幕');
    expect(entries[1].time, const Duration(milliseconds: 2242));
    expect(entries[1].text, '测试录制弹幕');
  });

  testWidgets('MediaPreviewPage wide right-side list collapses and expands in dark and light themes', (tester) async {
    LocaleSettings.setLocaleRawSync('zh-CN');
    final runtime = PlatformBootstrap.init(
      appNamespace: 'pure_live',
      declaredDistribution: DesktopDistribution.unknown,
      formFactor: FormFactor.desktop,
      debug: true,
    );
    final kernel = PlayerKernel();
    addTearDown(tester.view.reset);

    Finder dsIcon(DsIconData icon) =>
        find.byWidgetPredicate((widget) => widget is DsIcon && widget.icon == icon);
    final missingPath = '${Directory.systemTemp.path}/pure_live_nonexistent_rec.mp4';

    for (final brightness in [Brightness.dark, Brightness.light]) {
      tester.view.physicalSize = const Size(1200, 760);
      tester.view.devicePixelRatio = 1;

      final theme = brightness == Brightness.dark ? DsThemeData.dark() : DsThemeData.light();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            platformRuntimeProvider.overrideWithValue(runtime),
            playerKernelProvider.overrideWithValue(kernel),
          ],
          child: TranslationProvider(
            child: DsTheme(
              data: theme,
              child: MaterialApp(
                home: AdaptiveLayoutScope(
                  child: Scaffold(
                    body: MediaPreviewPage(
                      title: '回放预览',
                      items: [
                        MediaPreviewItem(
                          id: 'rec-1',
                          title: '测试录制片段',
                          path: missingPath,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Initially expanded on wide layout: tabs and collapse buttons are present.
      expect(find.text('文件信息'), findsOneWidget);
      expect(dsIcon(DsIcons.panelRightClose), findsNWidgets(2));

      // Collapse via the panel's own close button.
      await tester.tap(dsIcon(DsIcons.panelRightClose).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('文件信息'), findsNothing);
      expect(dsIcon(DsIcons.panelRightOpen), findsOneWidget);

      // Expand back via the header button.
      await tester.tap(dsIcon(DsIcons.panelRightOpen));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('文件信息'), findsOneWidget);
      expect(dsIcon(DsIcons.panelRightClose), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 250));
    unawaited(kernel.dispose());
  });
}
