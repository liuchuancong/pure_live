import 'package:flutter/widgets.dart' show EdgeInsets, Orientation, Size, TextScaler;
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show FormFactor, PlatformCapabilities;
import 'package:pure_live/shared/layout/adaptive_facts.dart';
import 'package:pure_live/shared/layout/window_breakpoints.dart';
import 'package:pure_live/shared/layout/window_class.dart';
import 'package:pure_live/shared/player/layout/playback_layout.dart';

/// The watch pages' one layout verdict: which class the window, the player
/// container and the control bar each read as, when a window held sideways
/// gets its own arrangement, and what shape the picture is.
void main() {
  group('PlaybackLayout', () {
    PlaybackLayout at(double width, double height) => PlaybackLayout.resolve(width: width, height: height);

    test('the width classes step at the two named breakpoints', () {
      expect(at(390, 760).windowClass, PlaybackWindowClass.compact);
      expect(at(kPlaybackCompactBreakpoint - 0.01, 760).windowClass, PlaybackWindowClass.compact);
      expect(at(kPlaybackCompactBreakpoint, 760).windowClass, PlaybackWindowClass.regular);
      expect(at(kPlaybackWideBreakpoint - 0.01, 760).windowClass, PlaybackWindowClass.regular);
      expect(at(kPlaybackWideBreakpoint, 760).windowClass, PlaybackWindowClass.wide);
      expect(at(1920, 1080).windowClass, PlaybackWindowClass.wide);
    });

    test('the container and the bar are classed by their own widths', () {
      final layout = PlaybackLayout.resolve(
        width: 1920,
        height: 1080,
        containerSize: const Size(700, 900),
        barWidth: 500,
      );
      expect(layout.windowClass, PlaybackWindowClass.wide);
      expect(layout.containerClass, PlaybackWindowClass.regular);
      expect(layout.barClass, PlaybackWindowClass.compact);
      expect(layout.containerSize, const Size(700, 900));
      expect(layout.barWidth, 500);
      expect(layout.availableHeight, 900);
    });

    test('without a container and a bar the window stands in for both', () {
      final layout = at(844, 390);
      expect(layout.containerSize, const Size(844, 390));
      expect(layout.barWidth, 844);
      expect(layout.barClass, layout.windowClass);
      expect(layout.containerClass, layout.windowClass);
      expect(layout.availableHeight, 390);
    });

    test('a window held sideways is its own arrangement, decided before its width', () {
      expect(at(844, 360).landscapeImmersive, isTrue);
      // Tall enough: not sideways, whatever its width.
      expect(at(844, kPlaybackLandscapeMaxHeight).landscapeImmersive, isFalse);
      // Narrow and short is still a window held sideways: the stacked page
      // would stand a stage taller than the window over its content, so the
      // width's class is never asked. One pixel under the old width leg.
      expect(at(kPlaybackCompactBreakpoint - 1, 360).landscapeImmersive, isTrue);
      expect(at(320, 300).landscapeImmersive, isTrue);
      // Taller than wide: a portrait window.
      expect(at(600, 700).landscapeImmersive, isFalse);
    });

    test('a page may opt out of the sideways verdict', () {
      expect(PlaybackLayout.resolve(width: 844, height: 360, sizeLike: false).landscapeImmersive, isFalse);
    });

    test('the picture keeps its own shape, whatever the window', () {
      const shapes = <(double, PlaybackMediaShape)>[
        (0.5625, PlaybackMediaShape.portrait),
        (1, PlaybackMediaShape.square),
        (16 / 9, PlaybackMediaShape.landscape),
      ];
      for (final (ratio, shape) in shapes) {
        final layout = PlaybackLayout.resolve(width: 1280, height: 720, mediaAspectRatio: ratio);
        expect(layout.mediaAspectRatio, ratio, reason: 'ratio $ratio');
        expect(layout.mediaShape, shape, reason: 'ratio $ratio');
        expect(layout.isPortraitMedia, shape == PlaybackMediaShape.portrait, reason: 'ratio $ratio');
      }
    });

    test('a ratio the engine never reported, or a broken one, reads as unknown', () {
      const ratios = <double>[0, -1, double.infinity, double.nan];
      for (final ratio in ratios) {
        final layout = PlaybackLayout.resolve(width: 1280, height: 720, mediaAspectRatio: ratio);
        expect(layout.mediaAspectRatio, 0, reason: 'ratio $ratio');
        expect(layout.mediaShape, PlaybackMediaShape.unknown, reason: 'ratio $ratio');
      }
      expect(at(1280, 720).mediaShape, PlaybackMediaShape.unknown);
    });

    test('the presentation verbs answer to the device facts', () {
      final anonymous = at(1280, 720);
      expect(anonymous.canUseWindowHost, isFalse);
      expect(anonymous.canUsePictureInPicture, isFalse);

      const facts = AdaptiveLayoutFacts(
        window: AdaptiveWindowFacts(
          size: Size(1280, 720),
          orientation: Orientation.landscape,
          safeArea: EdgeInsets.zero,
          keyboardHeight: 0,
          textScaler: TextScaler.noScaling,
          displayFeatures: [],
        ),
        area: AdaptiveAreaFacts(
          size: Size(700, 600),
          orientation: Orientation.landscape,
          safeArea: EdgeInsets.zero,
          keyboardHeight: 0,
          availableSize: Size(700, 600),
        ),
      );
      const desktop = AdaptiveDeviceFacts(
        formFactor: FormFactor.desktop,
        capabilities: PlatformCapabilities(
          mediaSession: true,
          pictureInPicture: true,
          windowing: true,
          systemTray: true,
          filePicker: true,
        ),
      );
      final layout = PlaybackLayout.fromFacts(facts: facts, device: desktop);
      expect(layout.canUseWindowHost, isTrue);
      expect(layout.canUsePictureInPicture, isTrue);
      // The area the page really has, not the window behind it: the window
      // reads wide, the page beside a rail only regular.
      expect(layout.windowSize, const Size(1280, 720));
      expect(layout.containerSize, const Size(700, 600));
      expect(layout.barWidth, 700);
      expect(layout.availableHeight, 600);
      expect(layout.containerClass, PlaybackWindowClass.regular);
      expect(layout.barClass, PlaybackWindowClass.regular);
      expect(layout.windowClass, PlaybackWindowClass.wide);
    });

    test('the wide arrangement starts before a page calls itself expanded', () {
      // Two vocabularies meet here: the watch pages read this class, the
      // feeds and toolbars read LiveWindow and WindowWidthClass. They agree
      // on compact (600) and part on wide — 840 against 960 — so a window
      // between the two already lays a watch page out wide while its feed
      // page still stacks its toolbar. Closing that seam is a layout
      // decision: move these numbers on purpose, together.
      expect(kPlaybackCompactBreakpoint, LiveWindow.compact);
      expect(WindowWidthClass.of(kPlaybackCompactBreakpoint - 0.01), WindowWidthClass.compact);
      expect(WindowWidthClass.of(kPlaybackCompactBreakpoint), WindowWidthClass.medium);
      expect(at(kPlaybackWideBreakpoint, 800).windowClass, PlaybackWindowClass.wide);
      expect(WindowWidthClass.of(kPlaybackWideBreakpoint), WindowWidthClass.medium);
      expect(LiveWindow.isExpanded(kPlaybackWideBreakpoint), isFalse);
      expect(WindowWidthClass.of(LiveWindow.expanded), WindowWidthClass.expanded);
    });
  });
}
