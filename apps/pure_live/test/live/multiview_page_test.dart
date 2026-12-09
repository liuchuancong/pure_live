import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show DesktopDistribution, FormFactor, PlatformBootstrap;
import 'package:live_sites/live_sites.dart';
import 'package:live_storage/live_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pure_live/app/providers/boot/environment_providers.dart' show platformRuntimeProvider;
import 'package:pure_live/features/settings/playback/player_tuning.dart' show playerProxyProvider;
import 'package:pure_live/l10n/translations.g.dart';
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/multiview/multiview_controller.dart';
import 'package:pure_live/modules/live/multiview/multiview_page.dart';
import 'package:pure_live/modules/live/multiview/multiview_playback.dart';

/// An assigned pane with no engine: enough for the island and its menu,
/// while selection and pause calls remain observable.
final class _TestMultiviewPlayback extends MultiviewPlaybackController {
  _TestMultiviewPlayback(this.room);

  final LiveRoom room;
  int _selections = 0;
  int _pauses = 0;

  @override
  MultiviewPlaybackState build() => (
    active: true,
    allMuted: false,
    selected: 0,
    panes: {
      0: (
        slot: 0,
        identity: room.ref.identityKey,
        room: room,
        stage: MultiviewPaneStage.opening,
        handle: null,
        error: null,
        siteMessage: null,
        qualities: const <LivePlayQuality>[],
        quality: null,
        switching: false,
        lines: const <LivePlayLine>[],
        lineIndex: 0,
        paused: false,
        volume: 1,
        audible: true,
      ),
    },
    pendingRestore: false,
    autoLowQuality: false,
  );

  @override
  void setActive({required bool active}) {}

  @override
  void select(int slot, {bool promote = false}) {
    _selections++;
  }

  @override
  Future<void> togglePause(int slot) async {
    _pauses++;
  }
}

/// The wall page end to end over the real providers — the playback owner
/// among them, safe here because an empty wall never opens an engine — on
/// the in-memory store. What these argue about is the page's own
/// behaviour: the wall's shape, the picker's arrival on a wide and a
/// narrow window, and what a pick lands as.
void main() {
  setUp(() async {
    DsFocusVisibility.debugReset(keyboard: true);
    await StorageStores.openInMemory();
    await StoragePrefs.init();
  });

  LiveRoom room(String platform, String id) => LiveRoom.normalized(
    platform: platform,
    roomId: id,
    content: RoomContent.of(title: 'Room $id'),
  );

  /// Preloads one follow through its own throwaway container: the storage
  /// singleton is shared, so the widget tree's own container reads it.
  Future<void> seedFollow({bool assign = false}) async {
    final seeder = ProviderContainer();
    addTearDown(seeder.dispose);
    final followed = room('douyu', '1');
    await seeder.read(followRepositoryProvider.future);
    await seeder.read(followsProvider.notifier).add(followed);
    await seeder.read(multiviewRepositoryProvider.future);
    if (assign) await seeder.read(multiviewProvider.notifier).assign(0, followed);
  }

  Future<void> showWall(
    WidgetTester tester, {
    Size size = const Size(1200, 800),
    bool assigned = false,
    Brightness brightness = Brightness.dark,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final runtime = PlatformBootstrap.init(
      appNamespace: 'pure_live',
      declaredDistribution: DesktopDistribution.unknown,
      formFactor: FormFactor.desktop,
      debug: true,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          platformRuntimeProvider.overrideWithValue(runtime),
          // The playback owner listens to the proxy reading; the real one
          // probes the Windows registry on a three-second timer, which a
          // widget test must not carry.
          playerProxyProvider.overrideWithValue(null),
          // The menu needs an assigned pane, not a live engine. This keeps
          // its transport observable without resolving a real stream.
          if (assigned) multiviewPlaybackProvider.overrideWith(() => _TestMultiviewPlayback(room('douyu', '1'))),
        ],
        child: TranslationProvider(
          child: DsTheme(
            data: brightness == Brightness.dark ? DsThemeData.dark() : DsThemeData.light(),
            child: const MaterialApp(home: Scaffold(body: MultiviewPage())),
          ),
        ),
      ),
    );
    // Two settled beats: the dock mounts one frame after the page, and the
    // repositories it watches only start opening at that mount — the second
    // beat lets their answers land and the picker rebuild with rows.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Translations tOf(WidgetTester tester) => tester.element(find.byType(MultiviewPage)).t;

  /// Ends a test the way the wall leaves the screen: the page unmounts
  /// first, so the skeleton's repeating animation releases its timer and
  /// the playback owner's goodbye lands before the invariants check.
  Future<void> closeWall(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  }

  Finder paneControl(String label) =>
      find.byWidgetPredicate((widget) => widget is DsPressable && widget.semanticLabel == label);

  Finder paneMoreMenu(String label) =>
      find.byWidgetPredicate((widget) => widget is DsMenuAnchor && widget.semanticLabel == label);

  _TestMultiviewPlayback playbackOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MultiviewPage))).read(multiviewPlaybackProvider.notifier)
          as _TestMultiviewPlayback;

  Future<void> settleMenu(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> focusMore(WidgetTester tester, String label) async {
    final detector = find.descendant(of: paneControl(label), matching: find.byType(FocusableActionDetector));
    // Programmatic focus alone does not leave Flutter's touch highlight mode.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    tester.widget<FocusableActionDetector>(detector).focusNode!.requestFocus();
    await tester.pump();
    await tester.pump();
  }

  bool menuItemHasFocus(WidgetTester tester, String label) => find
      .descendant(
        of: find.widgetWithText(DsMenuItem, label),
        matching: find.byWidgetPredicate(
          (widget) => widget is FocusableActionDetector && (widget.focusNode?.hasPrimaryFocus ?? false),
        ),
      )
      .evaluate()
      .isNotEmpty;

  testWidgets('an empty wall invites on every pane of the default arrangement', (tester) async {
    await showWall(tester);
    final t = tOf(tester);
    // On a wide empty visit the dock opens immediately targeting cell 1, while
    // cells 2–4 invite adding rooms directly.
    expect(find.text(t.multiview.panePicking), findsOneWidget);
    expect(find.text(t.multiview.addRoom), findsNWidgets(3));
    // The cells name themselves for the picker's 「第 N 格」.
    expect(find.text('1'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    await closeWall(tester);
  });

  testWidgets('a first visit opens the picker beside the wall, and a pick fills the cell', (tester) async {
    await seedFollow();
    await showWall(tester);
    final t = tOf(tester);
    // The dock opened on the first empty cell by itself.
    expect(find.text(t.multiview.pickerTitle(index: 1)), findsOneWidget);
    // The followed room is one pick away.
    await tester.tap(find.text('Room 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    // The pick landed in cell 1 and the dock moved to cell 2 — filling a
    // wall is a run of picks.
    final container = ProviderScope.containerOf(tester.element(find.byType(MultiviewPage)));
    expect(container.read(multiviewProvider).slots, ['douyu:1', null, null, null]);
    expect(find.text(t.multiview.pickerTitle(index: 2)), findsOneWidget);
    await closeWall(tester);
  });

  testWidgets('a narrow window picks in a sheet over the wall, and one pick closes it', (tester) async {
    await seedFollow();
    await showWall(tester, size: const Size(500, 800));
    final t = tOf(tester);
    // No dock on arrival; the empty pane's tap opens the sheet for that
    // cell.
    expect(find.text(t.multiview.pickerTitle(index: 1)), findsNothing);
    await tester.tap(find.text(t.multiview.addRoom).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(t.multiview.pickerTitle(index: 1)), findsOneWidget);
    // One pick per open: the room lands, the sheet goes, the cell stays.
    await tester.tap(find.text('Room 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 300));
    final container = ProviderScope.containerOf(tester.element(find.byType(MultiviewPage)));
    expect(container.read(multiviewProvider).slots, ['douyu:1', null, null, null]);
    expect(find.text(t.multiview.pickerTitle(index: 1)), findsNothing);
    await closeWall(tester);
  });

  testWidgets('switching the arrangement redraws the wall', (tester) async {
    await showWall(tester);
    final t = tOf(tester);
    await tester.tap(find.text('2×2'));
    await settleMenu(tester);
    await tester.tap(find.widgetWithText(DsMenuItem, t.multiview.layoutSingle));
    await settleMenu(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(MultiviewPage)));
    expect(container.read(multiviewProvider).layout, MultiviewLayout.single);
    expect(find.text('4'), findsNothing);
    // Switch to 3×3 (9 panes) from the same layout thumbnail menu.
    await tester.tap(find.text('1×1'));
    await settleMenu(tester);
    await tester.tap(find.widgetWithText(DsMenuItem, t.multiview.layoutNine));
    await settleMenu(tester);
    expect(container.read(multiviewProvider).layout, MultiviewLayout.nine);
    expect(find.text('9'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeWall(tester);
  });

  testWidgets('a narrow pane puts More between sound and clear; a wide pane keeps the verbs visible', (tester) async {
    await seedFollow(assign: true);
    final semantics = tester.ensureSemantics();
    for (final (size, narrow) in [
      (const Size(320, 800), true),
      (const Size(420, 800), true),
      (const Size(1200, 800), false),
    ]) {
      await showWall(tester, size: size, assigned: true);
      final t = tOf(tester);
      final label = 'Room 1 · ${t.common.more}';
      expect(tester.takeException(), isNull);
      expect(paneControl(t.multiview.clearPane), findsOneWidget);
      if (narrow) {
        expect(paneMoreMenu(label), findsOneWidget);
        expect(find.bySemanticsLabel(label), findsOneWidget);
        expect(paneControl(t.multiview.pausePane), findsNothing);
        final moreX = tester.getCenter(paneControl(label)).dx;
        expect(moreX, greaterThan(tester.getCenter(paneControl(t.multiview.setAudible)).dx));
        expect(moreX, lessThan(tester.getCenter(paneControl(t.multiview.clearPane)).dx));
        // The inner control wins the gesture arena; the pane is not selected.
        await tester.tap(paneControl(label));
        await settleMenu(tester);
        expect(find.byType(DsMenu), findsOneWidget);
        expect(playbackOf(tester)._selections, 0);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await settleMenu(tester);
      } else {
        expect(paneMoreMenu(label), findsNothing);
        expect(paneControl(t.multiview.pausePane), findsOneWidget);
        expect(paneControl(t.multiview.swapPane), findsOneWidget);
        expect(paneControl(t.multiview.openRoom), findsOneWidget);
      }
      await closeWall(tester);
    }
    semantics.dispose();
  });

  testWidgets('More opens with Enter, walks with arrows, and Escape restores its focus without selecting', (
    tester,
  ) async {
    await seedFollow(assign: true);
    await showWall(tester, size: const Size(420, 800), assigned: true);
    final t = tOf(tester);
    final label = 'Room 1 · ${t.common.more}';
    await focusMore(tester, label);
    final trigger = paneControl(label);
    final detector = find.descendant(of: trigger, matching: find.byType(FocusableActionDetector));
    expect(tester.widget<FocusableActionDetector>(detector).focusNode!.hasPrimaryFocus, isTrue);
    final ring = find.descendant(of: paneMoreMenu(label), matching: find.byType(DsFocusRing));
    expect(tester.widget<DsFocusRing>(ring).focused, isTrue);
    final target = find.descendant(of: trigger, matching: find.byType(DsMinTapTarget));
    expect(
      tester.getSize(target).shortestSide,
      greaterThanOrEqualTo(DsTheme.sizesOf(tester.element(trigger)).minTapTarget),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settleMenu(tester);
    expect(find.byType(DsMenu), findsOneWidget);
    expect(menuItemHasFocus(tester, t.multiview.pausePane), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(menuItemHasFocus(tester, t.multiview.swapPane), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(menuItemHasFocus(tester, t.multiview.replacePane), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(menuItemHasFocus(tester, t.multiview.openRoom), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(menuItemHasFocus(tester, t.multiview.replacePane), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(menuItemHasFocus(tester, t.multiview.swapPane), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(menuItemHasFocus(tester, t.multiview.pausePane), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(menuItemHasFocus(tester, t.multiview.openRoom), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(menuItemHasFocus(tester, t.multiview.pausePane), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settleMenu(tester);
    expect(find.byType(DsMenu), findsNothing);
    expect(tester.widget<FocusableActionDetector>(detector).focusNode!.hasPrimaryFocus, isTrue);
    expect(find.byType(MultiviewPage), findsOneWidget);
    expect(playbackOf(tester)._selections, 0);
    await closeWall(tester);
  });

  testWidgets('More activates on Space release and reuses pause and both swap handlers', (tester) async {
    await seedFollow(assign: true);
    await showWall(tester, size: const Size(420, 800), assigned: true);
    final t = tOf(tester);
    final label = 'Room 1 · ${t.common.more}';
    final playback = playbackOf(tester);
    await focusMore(tester, label);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(find.byType(DsMenu), findsNothing);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await settleMenu(tester);
    expect(find.byType(DsMenu), findsOneWidget);
    expect(find.widgetWithText(DsMenuItem, t.multiview.openRoom), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(menuItemHasFocus(tester, t.multiview.swapPane), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settleMenu(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settleMenu(tester);
    expect(find.widgetWithText(DsMenuItem, t.multiview.swapHere), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settleMenu(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settleMenu(tester);
    expect(find.widgetWithText(DsMenuItem, t.multiview.swapPane), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settleMenu(tester);
    expect(playback._pauses, 1);
    expect(playback._selections, 0);
    await closeWall(tester);
  });

  testWidgets('continuous picking beyond 4 rooms auto-expands the wall to 6 panes', (tester) async {
    final seeder = ProviderContainer();
    addTearDown(seeder.dispose);
    await seeder.read(followRepositoryProvider.future);
    for (var i = 1; i <= 5; i++) {
      await seeder.read(followsProvider.notifier).add(room('douyu', '$i'));
    }
    await seeder.read(multiviewRepositoryProvider.future);

    await showWall(tester);
    for (var i = 1; i <= 5; i++) {
      await tester.tap(find.text('Room $i'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
    }
    final container = ProviderScope.containerOf(tester.element(find.byType(MultiviewPage)));
    final wallState = container.read(multiviewProvider);
    expect(wallState.layout, MultiviewLayout.six);
    expect(wallState.slots.whereType<String>().length, 5);
    expect(tester.takeException(), isNull);
    await closeWall(tester);
  });

  testWidgets('one-tap fill live follows populates live rooms in a single click', (tester) async {
    final seeder = ProviderContainer();
    addTearDown(seeder.dispose);
    await seeder.read(followRepositoryProvider.future);
    for (var i = 1; i <= 3; i++) {
      await seeder
          .read(followsProvider.notifier)
          .add(
            LiveRoom.normalized(
              platform: 'douyu',
              roomId: '$i',
              content: RoomContent.of(title: 'Live $i'),
              broadcast: RoomBroadcast.of(liveStatus: LiveStatus.live),
            ),
          );
    }
    await seeder.read(multiviewRepositoryProvider.future);

    await showWall(tester);
    final t = tOf(tester);
    await tester.tap(find.text(t.multiview.pickerFillLiveFollows).first);
    await settleMenu(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(MultiviewPage)));
    expect(container.read(multiviewProvider).slots.whereType<String>().length, 3);
    expect(tester.takeException(), isNull);
    await closeWall(tester);
  });

  testWidgets('light and dark themes render wide and 360px 9-pane walls without layout overflow', (tester) async {
    await seedFollow(assign: true);
    for (final brightness in [Brightness.light, Brightness.dark]) {
      for (final size in [const Size(1280, 800), const Size(360, 800)]) {
        await showWall(tester, size: size, assigned: true, brightness: brightness);
        final container = ProviderScope.containerOf(tester.element(find.byType(MultiviewPage)));
        await container.read(multiviewProvider.notifier).setLayout(MultiviewLayout.nine);
        await settleMenu(tester);
        expect(tester.takeException(), isNull);
        await closeWall(tester);
      }
    }
  });
}
