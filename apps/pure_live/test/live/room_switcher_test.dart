import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_sites/live_sites.dart';
import 'package:live_storage/live_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pure_live/app/app.dart' show sitesProvider;
import 'package:pure_live/l10n/translations.g.dart';
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/history/history.dart';
import 'package:pure_live/modules/live/room/page/room_layout_mode.dart' show RoomLayoutMode, RoomLayoutScope;
import 'package:pure_live/modules/live/room/player/room_switcher.dart'
    show openRoomSwitcher, roomSwitcherDockedProvider, showRoomSwitcher;
import 'package:pure_live/modules/live/room/player/room_switcher_panel.dart' show RoomSwitcherPanel;
import 'package:pure_live/modules/live/search/search_controller.dart';
import 'package:pure_live/shared/shared.dart' show AppDialog;

final class _FakeFollowsController extends FollowsController {
  _FakeFollowsController(this._rooms);

  final List<LiveRoom> _rooms;
  int _refreshCalls = 0;

  @override
  FollowsState build() => (ready: true, rooms: _rooms, error: null);

  @override
  Future<int> refreshRooms(
    Iterable<LiveRoom> rooms, {
    void Function(int done, int total)? onProgress,
    bool quiet = false,
    bool bypassCooldown = false,
  }) async {
    _refreshCalls++;
    final list = rooms.toList();
    onProgress?.call(0, list.length);
    onProgress?.call(list.length, list.length);
    return 0;
  }
}

final class _FakeHistoryController extends HistoryController {
  _FakeHistoryController(this._records);

  final List<(LiveRoom, DateTime)> _records;

  @override
  HistoryState build() => (ready: true, records: _records, error: null);
}

LiveRoom _liveRoom(String id, {required String title, required String anchor, String area = '英雄联盟'}) =>
    LiveRoom.normalized(
      platform: 'douyu',
      roomId: id,
      content: RoomContent.of(title: title),
    ).rebuild(
      (b) => b
        ..anchor.name = anchor
        ..area.areaName = area
        ..audience.onlineViewers = 12345
        ..broadcast.liveStatus = LiveStatus.live,
    );

void main() {
  setUpAll(() async {
    await StorageStores.openInMemory();
    await StoragePrefs.init();
  });

  Future<({_FakeFollowsController follows, ProviderContainer container})> openSwitcher(
    WidgetTester tester, {
    required Size size,
    required Brightness brightness,
    required List<LiveRoom> follows,
    required LiveRoom current,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final fakeFollows = _FakeFollowsController(follows);
    final container = ProviderContainer(
      overrides: [
        followsProvider.overrideWith(() => fakeFollows),
        sitesProvider.overrideWithValue(LiveSiteRegistry(const [])),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TranslationProvider(
          child: DsScope(
            theme: brightness == Brightness.dark ? DsThemeData.dark() : DsThemeData.light(),
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => DsButton(
                    onPressed: () => unawaited(showRoomSwitcher(context, current: current)),
                    child: const Text('OPEN'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('OPEN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    return (follows: fakeFollows, container: container);
  }

  testWidgets('room switcher renders cleanly across wide/narrow and dark/light themes', (tester) async {
    final current = _liveRoom('1', title: '当前房间', anchor: '当前主播');
    final followed = [
      current,
      _liveRoom('2', title: '冲分排位', anchor: '主播甲'),
      _liveRoom('3', title: '音乐电台', anchor: '主播乙', area: '音乐'),
    ];
    for (final (size, brightness) in const [
      (Size(1100, 800), Brightness.dark),
      (Size(1100, 800), Brightness.light),
      (Size(420, 800), Brightness.dark),
      (Size(420, 800), Brightness.light),
    ]) {
      await openSwitcher(tester, size: size, brightness: brightness, follows: followed, current: current);
      final t = tester.element(find.byType(DsSearchField)).t;
      expect(find.text('冲分排位'), findsOneWidget);
      expect(find.text('主播甲'), findsOneWidget);
      expect(find.text('音乐电台'), findsOneWidget);
      expect(find.byType(DsSearchField), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.bySemanticsLabel(t.common.close));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
    }
  });

  testWidgets('refresh follows, local filter, global search CTA, and grid/list toggle work', (tester) async {
    final current = _liveRoom('1', title: '当前房间', anchor: '当前主播');
    final followed = [
      current,
      _liveRoom('2', title: '冲分排位', anchor: '主播甲'),
      _liveRoom('3', title: '音乐电台', anchor: '主播乙', area: '音乐'),
    ];
    final harness = await openSwitcher(
      tester,
      size: const Size(1000, 800),
      brightness: Brightness.dark,
      follows: followed,
      current: current,
    );
    final t = tester.element(find.byType(DsSearchField)).t;

    // Refresh follows action triggers followsProvider.refreshRooms.
    await tester.tap(find.text(t.room.switchRefreshFollows));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(harness.follows._refreshCalls, 1);

    // Toggle layout between grid and list cleanly.
    await tester.tap(find.bySemanticsLabel(t.room.switchShowList));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.bySemanticsLabel(t.room.switchShowGrid), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Local filtering narrows followed rooms instantly.
    await tester.enterText(find.byType(DsSearchField), '电台');
    await tester.pump();
    expect(find.text('音乐电台'), findsOneWidget);
    expect(find.text('冲分排位'), findsNothing);

    // Unmatched local filter offers one-tap cross-platform search CTA.
    await tester.enterText(find.byType(DsSearchField), '英雄联盟总决赛');
    await tester.pump();
    final cta = find.text(t.room.switchSearchEmptyAction(query: '英雄联盟总决赛'));
    expect(cta, findsOneWidget);
    await tester.tap(cta);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(harness.container.read(searchProvider).query, '英雄联盟总决赛');
    expect(tester.takeException(), isNull);
  });

  testWidgets('RoomSwitcherPanel renders at 360px in dark/light themes, shows watching line, history tab and close', (
    tester,
  ) async {
    final current = _liveRoom('1', title: '够爷们', anchor: 'DANK1NG');
    final followed = [
      current,
      _liveRoom('2', title: '冲分排位', anchor: '主播甲'),
      _liveRoom('3', title: '音乐电台', anchor: '主播乙', area: '音乐'),
    ];
    final history = [
      (current, DateTime(2026, 12, 3, 10)),
      (_liveRoom('4', title: '昨天看过的直播', anchor: '老朋友'), DateTime(2026, 12, 2, 21)),
    ];

    for (final brightness in const [Brightness.dark, Brightness.light]) {
      await tester.binding.setSurfaceSize(const Size(360, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final container = ProviderContainer(
        overrides: [
          followsProvider.overrideWith(() => _FakeFollowsController(followed)),
          historyProvider.overrideWith(() => _FakeHistoryController(history)),
          sitesProvider.overrideWithValue(LiveSiteRegistry(const [])),
        ],
      );
      addTearDown(container.dispose);

      var closed = 0;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TranslationProvider(
            child: DsScope(
              theme: brightness == Brightness.dark ? DsThemeData.dark() : DsThemeData.light(),
              child: MaterialApp(
                key: ValueKey(brightness),
                home: Scaffold(
                  body: SizedBox(
                    width: 360,
                    height: 760,
                    child: RoomSwitcherPanel(current: current, onClose: () => closed++),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final t = tester.element(find.byType(RoomSwitcherPanel)).t;

      // Watching line names the current streamer and title.
      expect(find.text(t.room.switchWatching(name: 'DANK1NG', title: '够爷们')), findsOneWidget);
      expect(find.text('冲分排位'), findsOneWidget);

      // History tab is shown (excluding the current room) and lists watched rooms.
      await tester.tap(find.text('${t.navigation.history} 1'));
      await tester.pump();
      expect(find.text('昨天看过的直播'), findsOneWidget);
      expect(find.text('冲分排位'), findsNothing);

      // Close verb invokes onClose cleanly.
      await tester.tap(find.bySemanticsLabel(t.common.close));
      await tester.pump();
      expect(closed, 1);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('openRoomSwitcher docks in theater workspace and falls back to dialog in fullscreen or narrow layouts', (
    tester,
  ) async {
    final current = _liveRoom('1', title: '当前房间', anchor: '当前主播');
    final followed = [current, _liveRoom('2', title: '隔壁房间', anchor: '主播甲')];

    Future<ProviderContainer> pumpTrigger({
      required RoomLayoutMode mode,
      required bool canDockSwitcher,
    }) async {
      await tester.binding.setSurfaceSize(const Size(1100, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final container = ProviderContainer(
        overrides: [
          followsProvider.overrideWith(() => _FakeFollowsController(followed)),
          sitesProvider.overrideWithValue(LiveSiteRegistry(const [])),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TranslationProvider(
            child: DsScope(
              theme: DsThemeData.dark(),
              child: MaterialApp(
                key: ValueKey((mode, canDockSwitcher)),
                home: RoomLayoutScope(
                  mode: mode,
                  canDockSwitcher: canDockSwitcher,
                  child: Scaffold(
                    body: Consumer(
                      builder: (context, ref, _) => DsButton(
                        onPressed: () => unawaited(openRoomSwitcher(context, ref, current: current)),
                        child: const Text('SWITCH'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return container;
    }

    // Theater workspace with live right column: toggles docked state, no dialog.
    final theater = await pumpTrigger(mode: RoomLayoutMode.theaterWorkspace, canDockSwitcher: true);
    expect(theater.read(roomSwitcherDockedProvider), isFalse);
    await tester.tap(find.text('SWITCH'));
    await tester.pump();
    expect(theater.read(roomSwitcherDockedProvider), isTrue);
    expect(find.byType(AppDialog), findsNothing);
    await tester.tap(find.text('SWITCH'));
    await tester.pump();
    expect(theater.read(roomSwitcherDockedProvider), isFalse);

    // Fullscreen theater workspace (canDockSwitcher == false): opens dialog.
    final fullscreen = await pumpTrigger(mode: RoomLayoutMode.theaterWorkspace, canDockSwitcher: false);
    await tester.tap(find.text('SWITCH'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(fullscreen.read(roomSwitcherDockedProvider), isFalse);
    expect(find.byType(AppDialog), findsOneWidget);

    // Narrow stacked layout: opens dialog.
    final compact = await pumpTrigger(mode: RoomLayoutMode.compactLandscapeStack, canDockSwitcher: false);
    await tester.tap(find.text('SWITCH'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(compact.read(roomSwitcherDockedProvider), isFalse);
    expect(find.byType(AppDialog), findsOneWidget);
  });
}
