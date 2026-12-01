import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:live_shell/live_shell.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:pure_live/app/providers/providers.dart';
import 'package:pure_live/app/routing/router/app_router.dart' show appRouterProvider;
import 'package:pure_live/app/windows/context/app_window_context.dart' show AppWindowContext, appWindowContextProvider;
import 'package:pure_live/app/windows/tray/desktop_tray_controller.dart';
import 'package:pure_live/app/windows/tray/tray_menu.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart';
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart'
    show MusicQueueOpenRequestController, musicQueueOpenRequestProvider;
import 'package:pure_live/shared/enums/app_module.dart';
import 'package:pure_live/shared/enums/navigation_item.dart';

TrayPlaybackSession _session({
  required String id,
  required int viewId,
  required String title,
  AppModule module = AppModule.live,
  Set<TrayPlaybackAction> actions = const {TrayPlaybackAction.togglePlay, TrayPlaybackAction.mute},
  Set<TrayPlaybackAction> disabled = const {},
  bool playing = true,
  bool muted = false,
}) => TrayPlaybackSession(
  id: id,
  viewId: viewId,
  module: module,
  snapshot: TrayPlaybackSnapshot(title: title, playing: playing, muted: muted, actions: actions, disabled: disabled),
);

final class _TestWindowHost extends Fake implements WindowHost {
  _TestWindowHost(this.role);

  @override
  final WindowRole role;

  @override
  Future<void> show({bool inactive = false}) async {}
}

void main() {
  group('tray playback registry', () {
    test('keeps registration order across updates and replaces the executor', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final registry = container.read(trayPlaybackRegistryProvider.notifier);
      final executed = <TrayPlaybackAction>[];
      final first = _session(id: '1:room', viewId: 1, title: 'First');
      final second = _session(id: '2:room', viewId: 2, title: 'Second');
      registry
        ..register(
          id: first.id,
          viewId: first.viewId,
          module: first.module,
          snapshot: first.snapshot,
          execute: executed.add,
        )
        ..register(
          id: second.id,
          viewId: second.viewId,
          module: second.module,
          snapshot: second.snapshot,
          execute: (_) {},
        )
        ..update(first.id, first.snapshot.copyWith(playing: false))
        ..update(first.id, first.snapshot.copyWith(playing: false));

      expect(container.read(trayPlaybackRegistryProvider).map((item) => item.id), [first.id, second.id]);
      await registry.execute(first.id, TrayPlaybackAction.togglePlay);
      expect(executed, [TrayPlaybackAction.togglePlay]);

      registry.register(
        id: first.id,
        viewId: first.viewId,
        module: first.module,
        snapshot: first.snapshot,
        execute: executed.add,
      );
      await registry.execute(first.id, TrayPlaybackAction.togglePlay);
      expect(executed, [TrayPlaybackAction.togglePlay, TrayPlaybackAction.togglePlay]);
    });

    test('unregistering a window drops its sessions and executors', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final registry = container.read(trayPlaybackRegistryProvider.notifier);
      for (final session in [
        _session(id: '1:room', viewId: 1, title: 'First'),
        _session(id: '1:archive', viewId: 1, title: 'Archive'),
        _session(id: '2:room', viewId: 2, title: 'Second'),
      ]) {
        registry.register(
          id: session.id,
          viewId: session.viewId,
          module: session.module,
          snapshot: session.snapshot,
          execute: (_) {},
        );
      }

      registry.unregisterWindow(1);

      expect(container.read(trayPlaybackRegistryProvider).map((item) => item.id), ['2:room']);
      await registry.execute('1:room', TrayPlaybackAction.togglePlay);
    });
  });

  group('tray playback binding', () {
    testWidgets('replaces a reused page session and unregisters it on disposal', (tester) async {
      final host = _TestWindowHost(WindowRole.panel);
      final container = ProviderContainer(
        overrides: [
          appWindowContextProvider.overrideWithValue(
            AppWindowContext(viewId: 7, role: WindowRole.panel, host: host, initialRoute: '/'),
          ),
        ],
      );
      addTearDown(container.dispose);
      final executed = <TrayPlaybackAction>[];
      final snapshot = TrayPlaybackSnapshot(
        title: 'Room',
        playing: true,
        muted: false,
        actions: const {TrayPlaybackAction.togglePlay},
      );
      Widget binding(String sessionId) => TrayPlaybackBinding(
        sessionId: sessionId,
        module: AppModule.live,
        snapshot: (_) => snapshot,
        execute: executed.add,
        child: const SizedBox(),
      );

      await tester.pumpWidget(UncontrolledProviderScope(container: container, child: binding('first')));
      await tester.pump();
      expect(container.read(trayPlaybackRegistryProvider).map((session) => session.id), ['7:first']);

      await tester.pumpWidget(UncontrolledProviderScope(container: container, child: binding('second')));
      await tester.pump();
      expect(container.read(trayPlaybackRegistryProvider).map((session) => session.id), ['7:second']);
      await container.read(trayPlaybackRegistryProvider.notifier).execute('7:first', TrayPlaybackAction.togglePlay);
      expect(executed, isEmpty);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(container.read(trayPlaybackRegistryProvider), isEmpty);
    });

    test('queue-open requests stay inside their window scope', () {
      final first = ProviderContainer(
        overrides: [musicQueueOpenRequestProvider.overrideWith(MusicQueueOpenRequestController.new)],
      );
      final second = ProviderContainer(
        overrides: [musicQueueOpenRequestProvider.overrideWith(MusicQueueOpenRequestController.new)],
      );
      addTearDown(first.dispose);
      addTearDown(second.dispose);

      first.read(musicQueueOpenRequestProvider.notifier).request();

      expect(first.read(musicQueueOpenRequestProvider), 1);
      expect(second.read(musicQueueOpenRequestProvider), isNull);
    });
  });

  group('tray navigation', () {
    setUp(() async {
      await StoragePrefs.initSeeded({});
    });

    test('module and navigation selections stay inside each window scope', () {
      final shared = ProviderContainer();
      final first = ProviderContainer(
        parent: shared,
        overrides: [
          windowIdProvider.overrideWithValue('1'),
          selectedModuleProvider.overrideWith(SelectedModuleController.new),
          selectedNavItemProvider.overrideWith(SelectedNavItemController.new),
        ],
      );
      final second = ProviderContainer(
        parent: shared,
        overrides: [
          windowIdProvider.overrideWithValue('2'),
          selectedModuleProvider.overrideWith(SelectedModuleController.new),
          selectedNavItemProvider.overrideWith(SelectedNavItemController.new),
        ],
      );
      addTearDown(second.dispose);
      addTearDown(first.dispose);
      addTearDown(shared.dispose);

      expect(first.read(selectedModuleProvider), AppModule.live);
      expect(second.read(selectedModuleProvider), AppModule.live);

      first.read(selectedModuleProvider.notifier).selected = AppModule.music;
      first.read(selectedNavItemProvider.notifier).selected = NavigationItem.musicLibrary;

      expect(first.read(selectedModuleProvider), AppModule.music);
      expect(first.read(selectedNavItemProvider), NavigationItem.musicLibrary);
      expect(second.read(selectedModuleProvider), AppModule.live);
      expect(second.read(selectedNavItemProvider), NavigationItem.hot);

      second.read(selectedModuleProvider.notifier).selected = AppModule.iptv;
      second.read(selectedNavItemProvider.notifier).selected = NavigationItem.channels;

      expect(first.read(selectedModuleProvider), AppModule.music);
      expect(first.read(selectedNavItemProvider), NavigationItem.musicLibrary);
      expect(second.read(selectedModuleProvider), AppModule.iptv);
      expect(second.read(selectedNavItemProvider), NavigationItem.channels);
    });

    testWidgets('opens live branches and keeps IPTV recording in its module', (tester) async {
      final router = GoRouter(
        initialLocation: '/detail',
        routes: [
          GoRoute(path: '/popular', builder: (context, state) => const Text('popular')),
          GoRoute(path: '/recorder', builder: (context, state) => const Text('recorder')),
          GoRoute(path: '/detail', builder: (context, state) => const Text('detail')),
        ],
      );
      late ProviderContainer container;
      late DesktopTrayController controller;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appRouterProvider.overrideWithValue(router)],
          child: MaterialApp.router(
            routerConfig: router,
            builder: (context, child) => Consumer(
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context);
                controller = DesktopTrayController(ref);
                return child ?? const SizedBox();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('detail'), findsOneWidget);

      await controller.execute('recording.open');
      await tester.pumpAndSettle();
      expect(container.read(selectedModuleProvider), AppModule.live);
      expect(container.read(selectedNavItemProvider), NavigationItem.record);
      expect(find.text('recorder'), findsOneWidget);
      expect(find.text('detail'), findsNothing);

      await controller.execute('moduleHome');
      await tester.pumpAndSettle();
      expect(container.read(selectedNavItemProvider), NavigationItem.hot);
      expect(find.text('popular'), findsOneWidget);

      container.read(selectedModuleProvider.notifier).selected = AppModule.iptv;
      container.read(selectedNavItemProvider.notifier).selected = NavigationItem.channels;
      unawaited(router.push('/detail'));
      await tester.pumpAndSettle();
      await controller.execute('recording.open');
      await tester.pumpAndSettle();
      expect(container.read(selectedModuleProvider), AppModule.iptv);
      expect(container.read(selectedNavItemProvider), NavigationItem.record);
      expect(find.text('popular'), findsOneWidget);
      expect(find.text('detail'), findsNothing);

      container.read(selectedModuleProvider.notifier).selected = AppModule.vod;
      unawaited(router.push('/detail'));
      await tester.pumpAndSettle();
      await controller.execute('downloads.open');
      await tester.pumpAndSettle();
      expect(container.read(selectedModuleProvider), AppModule.vod);
      expect(container.read(selectedNavItemProvider), NavigationItem.vodDownloads);
      expect(find.text('popular'), findsOneWidget);
      expect(find.text('detail'), findsNothing);

      await tester.pumpWidget(const SizedBox());
    });
  });

  group('tray menu', () {
    test('shows one player directly with supported actions and disabled boundaries', () {
      final session = _session(
        id: '3:iptv:channel.id',
        viewId: 3,
        title: 'Channel',
        module: AppModule.iptv,
        actions: const {
          TrayPlaybackAction.togglePlay,
          TrayPlaybackAction.previous,
          TrayPlaybackAction.next,
          TrayPlaybackAction.screenshot,
        },
        disabled: const {TrayPlaybackAction.previous},
      );

      final entries = composeTrayMenu(
        sessions: [session],
        module: AppModule.iptv,
        recordings: const [],
        downloads: null,
        muted: false,
      );
      final actions = entries.whereType<TrayAction>().toList();
      final previous = actions.singleWhere((entry) => entry.id.endsWith('.previous'));
      final next = actions.singleWhere((entry) => entry.id.endsWith('.next'));

      expect(previous.enabled, isFalse);
      expect(next.enabled, isTrue);
      expect(actions.where((entry) => entry.id == 'recording.open'), hasLength(1));
      expect(entries.whereType<TraySubmenu>().where((entry) => entry.id == 'playingSessions'), isEmpty);
      expect(parsePlaybackMenuId(previous.id), (sessionId: session.id, action: TrayPlaybackAction.previous));
    });

    test('groups multiple windows and reports recording and download availability', () {
      final entries = composeTrayMenu(
        sessions: [
          _session(id: '1:music', viewId: 1, title: 'Song', module: AppModule.music),
          _session(id: '2:vod', viewId: 2, title: 'Video', module: AppModule.vod),
        ],
        module: AppModule.music,
        recordings: const [(id: 'room-a', title: 'Room A'), (id: 'room-b', title: 'Room B')],
        downloads: (module: AppModule.music, total: 3, active: 0, resumable: 2),
        muted: true,
      );
      final playing = entries.whereType<TraySubmenu>().singleWhere((entry) => entry.id == 'playingSessions');
      final downloads = entries.whereType<TraySubmenu>().singleWhere((entry) => entry.id == 'downloads');
      final actions = entries.whereType<TrayAction>().toList();

      expect(playing.children.whereType<TraySubmenu>().map((entry) => entry.label), ['Song', 'Video']);
      expect(actions.where((entry) => entry.id == 'recording.open'), hasLength(1));
      expect(actions.singleWhere((entry) => entry.id == 'recording.stopAll').enabled, isTrue);
      expect(
        downloads.children.whereType<TrayAction>().singleWhere((entry) => entry.id == 'downloads.pauseAll').enabled,
        isFalse,
      );
      expect(
        downloads.children.whereType<TrayAction>().singleWhere((entry) => entry.id == 'downloads.resumeAll').enabled,
        isTrue,
      );
    });

    test('ignores malformed playback menu ids', () {
      expect(parsePlaybackMenuId('play..togglePlay'), isNull);
      expect(parsePlaybackMenuId('play.1:room.unknown'), isNull);
      expect(parsePlaybackMenuId('recording.stopAll'), isNull);
    });
  });
}
