import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType, Offset, Rect;

import 'package:flutter/widgets.dart' show EdgeInsets, Orientation, Size, TextScaler;
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show FormFactor, PlatformCapabilities;
import 'package:pure_live/shared/layout/adaptive_facts.dart';
import 'package:pure_live/shared/layout/window_class.dart';

/// The area facts every page is laid out by: the classes of a width and a
/// height, the short and sideways verdicts, and the hinge that splits a
/// fold in two.
void main() {
  group('WindowClass', () {
    test('the width classes step at 600 and 960', () {
      expect(WindowWidthClass.of(599.99), WindowWidthClass.compact);
      expect(WindowWidthClass.of(600), WindowWidthClass.medium);
      expect(WindowWidthClass.of(959.99), WindowWidthClass.medium);
      expect(WindowWidthClass.of(960), WindowWidthClass.expanded);
    });

    test('the height classes step at 480 and 900', () {
      expect(WindowHeightClass.of(479.99), WindowHeightClass.compact);
      expect(WindowHeightClass.of(windowCompactHeight), WindowHeightClass.medium);
      expect(WindowHeightClass.of(899.99), WindowHeightClass.medium);
      expect(WindowHeightClass.of(windowExpandedHeight), WindowHeightClass.expanded);
    });

    test('a class is its two halves', () {
      const wide = WindowClass(width: WindowWidthClass.expanded, height: WindowHeightClass.expanded);
      expect(WindowClass.of(const Size(1280, 1000)), wide);
      expect(WindowClass.of(const Size(390, 760)), isNot(wide));
      expect(wide.isShort, isFalse);
      expect(wide.isPhoneLandscape, isFalse);
    });

    test('short is the height alone; sideways is short and not compact', () {
      final sideways = WindowClass.of(const Size(844, 360));
      expect(sideways.isShort, isTrue);
      expect(sideways.isPhoneLandscape, isTrue);
      // A split screen's half: short, and compact both ways.
      expect(WindowClass.of(const Size(390, 360)).isPhoneLandscape, isFalse);
      // Tall enough for the upright layout whatever its width.
      expect(WindowClass.of(const Size(844, 480)).isPhoneLandscape, isFalse);
      expect(WindowClass.of(const Size(844, 480)).isShort, isFalse);
    });

    test('two classes agree and hash as their halves', () {
      const first = WindowClass(width: WindowWidthClass.compact, height: WindowHeightClass.medium);
      const same = WindowClass(width: WindowWidthClass.compact, height: WindowHeightClass.medium);
      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(first.toString(), 'WindowClass(compact, medium)');
    });
  });

  group('AdaptiveDeviceFacts', () {
    const phone = AdaptiveDeviceFacts(formFactor: FormFactor.phone, capabilities: PlatformCapabilities.none);
    const tablet = AdaptiveDeviceFacts(formFactor: FormFactor.tablet, capabilities: PlatformCapabilities.none);
    const desktop = AdaptiveDeviceFacts(formFactor: FormFactor.desktop, capabilities: PlatformCapabilities.none);
    const tv = AdaptiveDeviceFacts(formFactor: FormFactor.tv, capabilities: PlatformCapabilities.none);

    test('the handheld verdict is the phone and the tablet', () {
      expect(phone.isHandheld, isTrue);
      expect(tablet.isHandheld, isTrue);
      expect(desktop.isHandheld, isFalse);
      expect(tv.isHandheld, isFalse);
      expect(tv.isTv, isTrue);
      expect(phone.isTv, isFalse);
    });

    test('two facts agree on the form factor and the five capabilities', () {
      const windowing = AdaptiveDeviceFacts(
        formFactor: FormFactor.desktop,
        capabilities: PlatformCapabilities(
          mediaSession: false,
          pictureInPicture: false,
          windowing: true,
          systemTray: false,
          filePicker: false,
        ),
      );
      const same = AdaptiveDeviceFacts(
        formFactor: FormFactor.desktop,
        capabilities: PlatformCapabilities(
          mediaSession: false,
          pictureInPicture: false,
          windowing: true,
          systemTray: false,
          filePicker: false,
        ),
      );
      expect(windowing, same);
      expect(windowing.hashCode, same.hashCode);
      expect(windowing, isNot(desktop));
      expect(phone, isNot(tv));
    });
  });

  group('AdaptiveAreaFacts', () {
    const window = AdaptiveWindowFacts(
      size: Size(390, 844),
      orientation: Orientation.portrait,
      safeArea: EdgeInsets.zero,
      keyboardHeight: 0,
      textScaler: TextScaler.noScaling,
      displayFeatures: [],
    );

    test('the area is the constraints its parent gave, less the safe area', () {
      final resolved = AdaptiveAreaFacts.resolve(
        constraints: const Size(390, 760),
        window: window,
        safeArea: const EdgeInsets.only(bottom: 34),
        keyboardHeight: 0,
      );
      expect(resolved.size, const Size(390, 760));
      expect(resolved.orientation, Orientation.portrait);
      expect(resolved.safeArea, const EdgeInsets.only(bottom: 34));
      expect(resolved.keyboardHeight, 0);
      expect(resolved.availableSize, const Size(390, 726));
      expect(resolved.widthClass, WindowWidthClass.compact);
      expect(resolved.heightClass, WindowHeightClass.medium);
      expect(resolved.windowClass.isShort, isFalse);
    });

    test('an unbounded side reads as the window', () {
      final resolved = AdaptiveAreaFacts.resolve(
        constraints: Size.infinite,
        window: window,
        safeArea: EdgeInsets.zero,
        keyboardHeight: 0,
      );
      expect(resolved.size, window.size);
      expect(resolved.orientation, Orientation.portrait);
    });

    test("the orientation is the area's, not the window's", () {
      final resolved = AdaptiveAreaFacts.resolve(
        constraints: const Size(760, 390),
        window: window,
        safeArea: EdgeInsets.zero,
        keyboardHeight: 0,
      );
      expect(resolved.orientation, Orientation.landscape);
      expect(resolved.windowClass.isPhoneLandscape, isTrue);
    });

    test('a safe area larger than its side leaves nothing, not a negative', () {
      final resolved = AdaptiveAreaFacts.resolve(
        constraints: const Size(100, 100),
        window: window,
        safeArea: const EdgeInsets.fromLTRB(60, 0, 60, 120),
        keyboardHeight: 0,
      );
      expect(resolved.availableSize, Size.zero);
    });
  });

  group('AdaptiveWindowFacts', () {
    AdaptiveWindowFacts at({required double keyboardHeight}) => AdaptiveWindowFacts.fromMetrics(
      size: const Size(1280, 800),
      orientation: Orientation.landscape,
      safeArea: const EdgeInsets.only(top: 24),
      keyboardHeight: keyboardHeight,
      textScaler: TextScaler.noScaling,
      displayFeatures: const [],
    );

    test('two facts built from the same measures are one fact', () {
      final first = at(keyboardHeight: 0);
      final second = at(keyboardHeight: 0);
      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first.availableSize, const Size(1280, 776));
    });

    test('a keyboard opening is a different fact: a subscriber rebuilds', () {
      final closed = at(keyboardHeight: 0);
      final open = at(keyboardHeight: 300);
      expect(open, isNot(closed));
      expect(open.keyboardHeight, 300);
      expect(open.availableSize, const Size(1280, 776), reason: 'the keyboard is an inset, not padding');
    });
  });

  group('DisplayHinge', () {
    const window = Size(1000, 800);

    DisplayFeature hinge(Rect bounds, {DisplayFeatureState state = DisplayFeatureState.postureFlat}) =>
        DisplayFeature(bounds: bounds, type: DisplayFeatureType.hinge, state: state);

    test('a hinge that splits the window whole is found', () {
      final found = DisplayHinge.find([hinge(const Rect.fromLTWH(495, 0, 10, 800))], window);
      expect(found, isNotNull);
      expect(found!.vertical, isTrue);
      expect(found.bounds, const Rect.fromLTWH(495, 0, 10, 800));
    });

    test('no feature, or one that stops short, splits nothing', () {
      expect(DisplayHinge.find(const [], window), isNull);
      expect(DisplayHinge.find([hinge(const Rect.fromLTWH(495, 100, 10, 600))], window), isNull);
      expect(DisplayHinge.find([hinge(const Rect.fromLTWH(100, 100, 10, 600))], window), isNull);
    });

    test("the camera's cut-out is skipped", () {
      const cutout = DisplayFeature(
        bounds: Rect.fromLTWH(450, 0, 100, 30),
        type: DisplayFeatureType.cutout,
        // A cut-out carries no posture: the engine's own rule for one.
        state: DisplayFeatureState.unknown,
      );
      expect(DisplayHinge.find(const [cutout], window), isNull);
    });

    test('a fold half open splits its window even with no breadth', () {
      // A flat fold of no breadth is one surface: nothing to split.
      expect(DisplayHinge.find([hinge(const Rect.fromLTWH(500, 0, 0, 800))], window), isNull);
      final posture = hinge(const Rect.fromLTWH(500, 0, 0, 800), state: DisplayFeatureState.postureHalfOpened);
      final found = DisplayHinge.find([posture], window);
      expect(found, isNotNull);
      expect(found!.vertical, isTrue);
    });

    test('a side is the half the anchor sits on', () {
      final vertical = DisplayHinge.find([hinge(const Rect.fromLTWH(495, 0, 10, 800))], window)!;
      expect(vertical.sideOf(const Offset(100, 400), window), const Rect.fromLTRB(0, 0, 495, 800));
      expect(vertical.sideOf(const Offset(600, 400), window), const Rect.fromLTRB(505, 0, 1000, 800));

      final horizontal = DisplayHinge.find([hinge(const Rect.fromLTWH(0, 390, 1000, 20))], window)!;
      expect(horizontal.vertical, isFalse);
      expect(horizontal.sideOf(const Offset(500, 100), window), const Rect.fromLTRB(0, 0, 1000, 390));
      expect(horizontal.sideOf(const Offset(500, 500), window), const Rect.fromLTRB(0, 410, 1000, 800));
    });

    test('a row splits where both panes keep their minimum', () {
      final vertical = DisplayHinge.find([hinge(const Rect.fromLTWH(495, 0, 10, 800))], window)!;
      expect(vertical.splitRow(left: 100, width: 800), (start: 395.0, gap: 10.0));
      expect(vertical.splitRow(left: 100, width: 800, minPane: 400), isNull);
      expect(vertical.splitRow(left: 250, width: 500), isNull);

      final horizontal = DisplayHinge.find([hinge(const Rect.fromLTWH(0, 390, 1000, 20))], window)!;
      expect(horizontal.splitRow(left: 0, width: 1000), isNull);
    });
  });
}
