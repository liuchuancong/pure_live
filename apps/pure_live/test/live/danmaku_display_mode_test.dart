import 'package:desen_ui/desen_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_sites/live_sites.dart';
import 'package:live_storage/live_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pure_live/features/settings/playback/playback_settings_providers.dart';
import 'package:pure_live/features/settings/playback/player_tuning.dart' show playerProxyProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/room/chat/room_chat.dart';
import 'package:pure_live/modules/live/room/controller/room_controller.dart';
import 'package:pure_live/modules/live/room/page/player_surface.dart';

LiveMessage _line(String id) => LiveMessage.normalized(text: 'line $id', messageId: id);

void main() {
  late StorageStores stores;
  late ProviderContainer container;

  setUp(() async {
    stores = await StorageStores.openInMemory();
    await StoragePrefs.init();
    container = ProviderContainer(overrides: [playerProxyProvider.overrideWithValue(null)]);
  });

  tearDown(() async {
    container.dispose();
    await stores.close();
  });

  group('the danmaku layer', () {
    test('bottom mode moves compact and page-owned lists off the flying layer', () {
      expect(
        resolveRoomDanmakuVisibility(
          enabled: true,
          compact: true,
          pageShowsBottom: false,
          mode: DanmakuDisplayMode.bottom,
        ),
        (flying: false, bottom: true),
      );
      expect(
        resolveRoomDanmakuVisibility(
          enabled: true,
          compact: false,
          pageShowsBottom: true,
          mode: DanmakuDisplayMode.bottom,
        ),
        (flying: false, bottom: true),
      );
    });

    test('overlay mode and ordinary full-size pages keep the flying layer', () {
      expect(
        resolveRoomDanmakuVisibility(
          enabled: true,
          compact: true,
          pageShowsBottom: false,
          mode: DanmakuDisplayMode.overlay,
        ),
        (flying: true, bottom: false),
      );
      expect(
        resolveRoomDanmakuVisibility(
          enabled: true,
          compact: false,
          pageShowsBottom: false,
          mode: DanmakuDisplayMode.bottom,
        ),
        (flying: true, bottom: false),
      );
    });

    test('a hidden layer is not replaced by the other one', () {
      expect(
        resolveRoomDanmakuVisibility(
          enabled: false,
          compact: true,
          pageShowsBottom: false,
          mode: DanmakuDisplayMode.bottom,
        ),
        (flying: false, bottom: false),
      );
    });
  });

  testWidgets('the bottom strip shows recent messages oldest to newest', (tester) async {
    container.read(roomChatProvider.notifier)
      ..add(_line('a'))
      ..add(_line('b'))
      ..add(_line('c'));

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TranslationProvider(
          child: const DsScope(
            child: MaterialApp(
              home: Scaffold(body: SizedBox(width: 320, height: 120, child: RoomDanmakuStrip())),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('line a'), findsOneWidget);
    expect(find.text('line b'), findsOneWidget);
    expect(find.text('line c'), findsOneWidget);
    expect(tester.getTopLeft(find.text('line a')).dy, lessThan(tester.getTopLeft(find.text('line c')).dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the bottom strip shows a connecting spinner before chat is ready', (tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TranslationProvider(
          child: const DsScope(
            child: MaterialApp(
              home: Scaffold(body: SizedBox(width: 320, height: 120, child: RoomDanmakuStrip())),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(DsSpinner), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
