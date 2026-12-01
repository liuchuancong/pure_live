import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show FormFactor, PlatformCapabilities;
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/shared/layout/adaptive_facts.dart';
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/layout/layout_policies.dart';
import 'package:pure_live/shared/layout/window_class.dart';

const _desktopCapabilities = PlatformCapabilities(
  mediaSession: true,
  pictureInPicture: false,
  windowing: true,
  systemTray: true,
  filePicker: true,
);

const _desktop = AdaptiveDeviceFacts(formFactor: FormFactor.desktop, capabilities: _desktopCapabilities);

void main() {
  group('PageLayoutFacts', () {
    test('content width owns the compact and toolbar boundaries', () {
      expect(PageLayoutFacts.resolve(areaWidth: 639, windowWidth: 1000).compact, isTrue);
      final medium = PageLayoutFacts.resolve(areaWidth: 640, windowWidth: 1000);
      expect(medium.compact, isFalse);
      expect(medium.widthClass, WindowWidthClass.medium);

      expect(PageLayoutFacts.resolve(areaWidth: 759, windowWidth: 1000).toolbarStacked, isTrue);
      expect(PageLayoutFacts.resolve(areaWidth: 760, windowWidth: 1000).toolbarStacked, isFalse);
      expect(PageLayoutFacts.resolve(areaWidth: 959, windowWidth: 1000).widthClass, WindowWidthClass.medium);
      expect(PageLayoutFacts.resolve(areaWidth: 1000, windowWidth: 1000).widthClass, WindowWidthClass.expanded);
    });

    test('paging deliberately reads the window rather than the content area', () {
      expect(PageLayoutFacts.resolve(areaWidth: 1000, windowWidth: 767).paging, isFalse);
      expect(PageLayoutFacts.resolve(areaWidth: 1000, windowWidth: 768).paging, isTrue);
    });
  });

  group('ShellLayoutFacts', () {
    ShellLayoutFacts resolve(
      Size window, {
      AdaptiveDeviceFacts device = _desktop,
      bool tv = false,
      bool expanded = true,
      double requestedSidebarWidth = 220,
    }) => ShellLayoutFacts.resolve(
      window: window,
      device: device,
      tv: tv,
      sidebarExpanded: expanded,
      requestedSidebarWidth: requestedSidebarWidth,
    );

    test('a desktop keeps the bottom bar below 768 and the rail from 768', () {
      final below = resolve(const Size(767, 900));
      expect(below.navigationMode, ShellNavigationMode.bottomBar);
      expect(below.headWidth, 767);
      expect(below.page.paging, isFalse);

      final at = resolve(const Size(768, 900));
      expect(at.navigationMode, ShellNavigationMode.sideRail);
      expect(at.headWidth, 548);
      expect(at.page.paging, isTrue);
    });

    test('TV and tablet-sized handhelds keep the desktop skeleton at narrow widths', () {
      const tv = AdaptiveDeviceFacts(formFactor: FormFactor.tv, capabilities: PlatformCapabilities.none);
      expect(resolve(const Size(400, 800), device: tv, tv: true).navigationMode, ShellNavigationMode.sideRail);

      const phone = AdaptiveDeviceFacts(formFactor: FormFactor.phone, capabilities: PlatformCapabilities.none);
      const tablet = AdaptiveDeviceFacts(formFactor: FormFactor.tablet, capabilities: PlatformCapabilities.none);
      expect(resolve(const Size(500, 800), device: phone).navigationMode, ShellNavigationMode.bottomBar);
      expect(resolve(const Size(600, 800), device: tablet).navigationMode, ShellNavigationMode.sideRail);
    });

    test('a folded rail budgets its real 64 pixels and the sidebar keeps its content floor', () {
      final folded = resolve(const Size(900, 900), expanded: false);
      expect(folded.railWidth, 64);
      expect(folded.headWidth, 836);
      expect(folded.page.toolbarStacked, isFalse);

      final expanded = resolve(const Size(900, 900));
      expect(expanded.railWidth, 220);
      expect(expanded.headWidth, 680);
      expect(expanded.page.toolbarStacked, isTrue);
      expect(resolve(const Size(300, 800)).sidebarWidth, 100);
    });
  });

  group('AdaptiveFacts', () {
    test('window facts carry safe area, keyboard, text scale and the hinge', () {
      const hinge = DisplayFeature(
        bounds: Rect.fromLTWH(499, 0, 2, 800),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureHalfOpened,
      );
      final facts = AdaptiveWindowFacts.fromMediaQuery(
        const MediaQueryData(
          size: Size(1000, 800),
          padding: EdgeInsets.fromLTRB(10, 20, 30, 40),
          viewInsets: EdgeInsets.only(bottom: 300),
          textScaler: TextScaler.linear(2),
          displayFeatures: [hinge],
        ),
      );

      expect(facts.orientation, Orientation.landscape);
      expect(facts.keyboardHeight, 300);
      expect(facts.availableSize, const Size(960, 740));
      expect(facts.hinge?.bounds, hinge.bounds);
      expect(facts.textScaler, const TextScaler.linear(2));
    });

    test('an area uses bounded constraints and falls back to the window on an unbounded axis', () {
      final window = AdaptiveWindowFacts.fromMediaQuery(
        const MediaQueryData(size: Size(1000, 800), padding: EdgeInsets.fromLTRB(10, 20, 30, 40)),
      );
      final bounded = AdaptiveAreaFacts.resolve(
        constraints: const Size(300, 200),
        window: window,
        safeArea: window.safeArea,
        keyboardHeight: 0,
      );
      expect(bounded.size, const Size(300, 200));
      expect(bounded.availableSize, const Size(260, 140));
      expect(bounded.widthClass, WindowWidthClass.compact);
      expect(bounded.heightClass, WindowHeightClass.compact);

      final unbounded = AdaptiveAreaFacts.resolve(
        constraints: Size.infinite,
        window: window,
        safeArea: window.safeArea,
        keyboardHeight: 0,
      );
      expect(unbounded.size, window.size);
      expect(unbounded.availableSize, window.availableSize);
    });
  });

  testWidgets('the layout scope separates the window from the local container', (tester) async {
    late AdaptiveLayoutFacts facts;
    late TextScaler textScaler;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(1000, 800),
          padding: EdgeInsets.fromLTRB(10, 20, 30, 40),
          viewInsets: EdgeInsets.only(bottom: 300),
          textScaler: TextScaler.linear(2),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 300,
              height: 200,
              child: AdaptiveLayoutScope(
                child: Builder(
                  builder: (context) {
                    facts = AdaptiveLayoutScope.of(context);
                    textScaler = AdaptiveLayoutScope.textScalerOf(context);
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(facts.window.size, const Size(1000, 800));
    expect(facts.area.size, const Size(300, 200));
    expect(facts.area.availableSize, const Size(260, 140));
    expect(facts.window.keyboardHeight, 300);
    expect(facts.window.textScaler, const TextScaler.linear(2));
    expect(textScaler.scale(14), 28);
  });

  testWidgets('the text scaler accessor falls back to the window media query', (tester) async {
    late TextScaler textScaler;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(800, 600), textScaler: TextScaler.linear(1.5)),
        child: Builder(
          builder: (context) {
            textScaler = AdaptiveLayoutScope.textScalerOf(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(textScaler.scale(14), 21);
  });

  testWidgets('sibling scopes do not leak facts between windows', (tester) async {
    late AdaptiveLayoutFacts left;
    late AdaptiveLayoutFacts right;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            Expanded(
              child: MediaQuery(
                data: const MediaQueryData(size: Size(1200, 800)),
                child: AdaptiveLayoutScope(
                  child: SizedBox(
                    height: 300,
                    child: Builder(
                      builder: (context) {
                        left = AdaptiveLayoutScope.of(context);
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: MediaQuery(
                data: const MediaQueryData(size: Size(800, 600)),
                child: AdaptiveLayoutScope(
                  child: SizedBox(
                    height: 300,
                    child: Builder(
                      builder: (context) {
                        right = AdaptiveLayoutScope.of(context);
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    expect(left.window.size, const Size(1200, 800));
    expect(right.window.size, const Size(800, 600));
    expect(left.area.size.width, lessThan(right.area.size.width));
  });

  testWidgets('PageLayoutScope publishes policy facts and a local adaptive scope together', (tester) async {
    late double pageContent;
    late bool pagePaging;
    late AdaptiveLayoutFacts adaptive;
    final policy = PageLayoutFacts.resolve(areaWidth: 1000, windowWidth: 1200);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1200, 800)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 500,
              height: 500,
              child: PageLayoutScope(
                layout: policy,
                child: Builder(
                  builder: (context) {
                    pageContent = PageLayoutScope.contentWidthOf(context);
                    pagePaging = PageLayoutScope.isPaging(context);
                    adaptive = AdaptiveLayoutScope.of(context);
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(pageContent, policy.contentWidth);
    expect(pagePaging, isTrue);
    expect(adaptive.area.size, const Size(500, 500));
  });
}
