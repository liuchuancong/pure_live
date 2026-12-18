import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/core/platform/desktop_manager.dart';

void main() {
  group('macOS 标题栏让位', () {
    Future<void> pumpPage(WidgetTester tester, {required bool fullscreen, double topPadding = 0}) {
      return tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(padding: EdgeInsets.only(top: topPadding)),
          child: MaterialApp(
            home: MacosTrafficLightInset(
              fullscreen: fullscreen,
              child: Scaffold(
                appBar: AppBar(title: const Text('播放页')),
                body: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('常态下 AppBar 向下让出原生按钮的高度', (tester) async {
      await pumpPage(tester, fullscreen: false);

      expect(tester.getSize(find.byType(AppBar)).height, kToolbarHeight + kMacosTrafficLightInset);
      // 标题行整体落在按钮带之下，返回键不再压在红黄绿按钮上。
      expect(tester.getTopLeft(find.text('播放页')).dy, greaterThanOrEqualTo(kMacosTrafficLightInset));
    });

    testWidgets('全屏时收起这条带子，不在画面上方留空白', (tester) async {
      await pumpPage(tester, fullscreen: true);

      expect(tester.getSize(find.byType(AppBar)).height, kToolbarHeight);
    });

    testWidgets('已有更大的上边距时取两者较大值，不叠加', (tester) async {
      await pumpPage(tester, fullscreen: false, topPadding: 48);

      expect(tester.getSize(find.byType(AppBar)).height, kToolbarHeight + 48);
    });
  });
}
