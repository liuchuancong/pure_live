import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show DesktopDistribution, FormFactor, PlatformBootstrap;
import 'package:material_ui/material_ui.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.g.dart';
import 'package:pure_live/shared/shared.dart';

/// The floating mini window's overlay mechanics, against a handoff whose
/// open always fails (a test host has no media engine): the window shows
/// its failed state, and the show/dismiss pair keeps its invariants — one
/// window at a time, a close path that runs on supersede.
void main() {
  Future<FloatingVideoHandoff> handoff() async =>
      FloatingVideoHandoff(title: '测试视频', open: (kernel) async => throw StateError('no engine in tests'));

  Future<void> pumpApp(WidgetTester tester) async {
    final runtime = PlatformBootstrap.init(
      appNamespace: 'pure_live',
      declaredDistribution: DesktopDistribution.unknown,
      formFactor: FormFactor.desktop,
      debug: true,
    );
    await tester.pumpWidget(
      TranslationProvider(
        child: ProviderScope(
          overrides: [platformRuntimeProvider.overrideWithValue(runtime)],
          child: MaterialApp(
            navigatorKey: rootNavigatorKey,
            home: const Scaffold(body: Text('页面')),
          ),
        ),
      ),
    );
  }

  test('completion uses the final transport and a five second tail', () {
    const total = Duration(minutes: 10);
    expect(isFloatingVideoPlaybackComplete(const Duration(seconds: 594), total), isFalse);
    expect(isFloatingVideoPlaybackComplete(const Duration(seconds: 595), total), isTrue);
    expect(isFloatingVideoPlaybackComplete(const Duration(seconds: 600), total), isTrue);
    expect(isFloatingVideoPlaybackComplete(const Duration(seconds: 30), Duration.zero), isFalse);
    expect(isFloatingVideoPlaybackComplete(Duration.zero, const Duration(seconds: 3)), isFalse);
  });

  testWidgets('show inserts the window and dismiss removes it', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);

    final shown = FloatingVideoWindow.show(await handoff());
    await tester.pump();
    expect(await shown, isTrue);
    await tester.pump();
    expect(FloatingVideoWindow.isShowing, isTrue);
    expect(find.byType(FloatingVideoView), findsOneWidget);

    // A failed open leaves the window's own words up, not a blank box: the
    // take's title stands in the middle of the picture until the failure is
    // known. A phone's small window has no title bar — its corners are the
    // close and the way back, nothing else — so the title reads once.
    expect(find.text('测试视频'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is PlayerBarButton && widget.iconAsset == 'assets/icons/play.svg'),
      findsNothing,
    );

    FloatingVideoWindow.dismiss();
    await tester.pump();
    expect(FloatingVideoWindow.isShowing, isFalse);
    expect(find.byType(FloatingVideoView), findsNothing);
  });

  testWidgets('the resize button expands the floating window by one step', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);

    final shown = FloatingVideoWindow.show(await handoff());
    await tester.pump();
    expect(await shown, isTrue);
    await tester.pump();

    final view = find.byType(FloatingVideoView);
    final resize = find.byWidgetPredicate(
      (widget) => widget is PlayerBarButton && widget.label == t.common.resizeWindow,
    );
    expect(resize, findsOneWidget);
    expect(tester.getSize(resize).shortestSide, 44);
    final box = find
        .ancestor(
          of: resize,
          matching: find.byWidgetPredicate((widget) => widget is Positioned && widget.width != null),
        )
        .first;
    final before = tester.widget<Positioned>(box).width!;
    final surface = find.descendant(of: view, matching: find.byType(ClipRRect)).first;
    expect(tester.getSize(surface).width, before);
    await tester.tap(resize);
    await tester.pump();
    expect(find.descendant(of: view, matching: resize), findsOneWidget);
    expect(tester.widget<Positioned>(box).width, before + 48);
    expect(tester.getSize(surface).width, before + 48);

    FloatingVideoWindow.dismiss();
    await tester.pump();
  });

  testWidgets('a second handoff supersedes the window and stays single', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);

    var firstCloses = 0;
    var secondCloses = 0;
    final first = FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: '第一个视频',
        open: (kernel) async => throw StateError('no engine in tests'),
        onClose: (_, {required reopen, duration = Duration.zero, completed = false}) => firstCloses++,
      ),
    );
    await tester.pump();
    expect(await first, isTrue);
    await tester.pump();

    final second = FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: '第二个视频',
        open: (kernel) async => throw StateError('no engine in tests'),
        onClose: (_, {required reopen, duration = Duration.zero, completed = false}) => secondCloses++,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(await second, isTrue);
    await tester.pump();
    // One window at a time: the old entry went with the supersede, and its
    // later disposal must not erase the replacement's close callback.
    expect(find.byType(FloatingVideoView), findsOneWidget);
    expect(firstCloses, 1);

    FloatingVideoWindow.dismiss();
    await tester.pump();
    expect(FloatingVideoWindow.isShowing, isFalse);
    expect(secondCloses, 1);
  });

  testWidgets('an inserted entry is removed before its first build when replaced', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);

    final first = FloatingVideoWindow.show(
      FloatingVideoHandoff(title: '尚未构建的旧窗口', open: (kernel) async => throw StateError('no engine in tests')),
    );
    late Future<bool> second;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      second = FloatingVideoWindow.show(
        FloatingVideoHandoff(title: '取而代之的新窗口', open: (kernel) async => throw StateError('no engine in tests')),
      );
    });
    await tester.pump();
    expect(await first, isTrue);
    await tester.pump();
    expect(await second, isTrue);
    await tester.pump();

    expect(find.byType(FloatingVideoView), findsOneWidget);
    expect(find.text('取而代之的新窗口'), findsOneWidget);
    expect(find.text('尚未构建的旧窗口'), findsNothing);
    FloatingVideoWindow.dismiss();
    await tester.pump();
  });

  testWidgets('a handoff waiting for its frame is replaced by the newest one', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);

    var firstCloses = 0;
    var secondCloses = 0;
    Duration? firstDuration;
    var firstCompleted = true;
    final first = FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: '排队中的旧视频',
        open: (kernel) async => throw StateError('no engine in tests'),
        onClose: (_, {required reopen, duration = Duration.zero, completed = false}) {
          firstCloses++;
          firstDuration = duration;
          firstCompleted = completed;
        },
      ),
    );
    final second = FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: '排队中的新视频',
        open: (kernel) async => throw StateError('no engine in tests'),
        onClose: (_, {required reopen, duration = Duration.zero, completed = false}) => secondCloses++,
      ),
    );
    await tester.pump();
    expect(await first, isFalse);
    expect(await second, isTrue);
    await tester.pump();

    expect(find.text('排队中的新视频'), findsWidgets);
    expect(find.text('排队中的旧视频'), findsNothing);
    FloatingVideoWindow.dismiss();
    await tester.pump();
    expect(firstCloses, 1);
    expect(firstDuration, Duration.zero);
    expect(firstCompleted, isFalse);
    expect(secondCloses, 1);
  });
}
