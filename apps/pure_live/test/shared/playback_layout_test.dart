import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:live_platform/live_platform.dart' show FormFactor, PlatformCapabilities;
import 'package:pure_live/shared/layout/adaptive_facts.dart';
import 'package:pure_live/shared/player/playback_layout.dart';

const _desktop = AdaptiveDeviceFacts(
  formFactor: FormFactor.desktop,
  capabilities: PlatformCapabilities(
    mediaSession: true,
    pictureInPicture: false,
    windowing: true,
    systemTray: true,
    filePicker: true,
  ),
);

AdaptiveLayoutFacts _facts(Size window, {Size area = const Size(900, 700), EdgeInsets safeArea = EdgeInsets.zero}) {
  final windowFacts = AdaptiveWindowFacts(
    size: window,
    orientation: window.width > window.height ? Orientation.landscape : Orientation.portrait,
    safeArea: safeArea,
    keyboardHeight: 0,
    textScaler: TextScaler.noScaling,
    displayFeatures: const [],
  );
  return AdaptiveLayoutFacts(
    window: windowFacts,
    area: AdaptiveAreaFacts(
      size: area,
      orientation: area.width > area.height ? Orientation.landscape : Orientation.portrait,
      safeArea: safeArea,
      keyboardHeight: 0,
      availableSize: Size(area.width - safeArea.horizontal, area.height - safeArea.vertical),
    ),
  );
}

void main() {
  group('PlaybackLayout', () {
    test('window, container and control bar keep independent width classes', () {
      final layout = PlaybackLayout.fromFacts(
        facts: _facts(const Size(1200, 800)),
        device: _desktop,
        containerSize: const Size(500, 300),
        barWidth: 720,
      );

      expect(layout.windowClass, PlaybackWindowClass.wide);
      expect(layout.containerClass, PlaybackWindowClass.compact);
      expect(layout.barClass, PlaybackWindowClass.regular);
      expect(layout.windowClass == layout.containerClass, isFalse);
    });

    test('the retained 600 and 840 boundaries apply to every measured width', () {
      final compact = PlaybackLayout.resolve(width: 599, height: 800);
      final regular = PlaybackLayout.resolve(width: 600, height: 800);
      final wide = PlaybackLayout.resolve(width: 840, height: 800);

      expect(compact.windowClass, PlaybackWindowClass.compact);
      expect(regular.windowClass, PlaybackWindowClass.regular);
      expect(wide.windowClass, PlaybackWindowClass.wide);
    });

    test('an explicit container owns H, while an implicit area uses safe-area height', () {
      final facts = _facts(
        const Size(1200, 800),
        area: const Size(900, 600),
        safeArea: const EdgeInsets.fromLTRB(10, 20, 30, 40),
      );
      final implicit = PlaybackLayout.fromFacts(facts: facts, device: _desktop);
      final explicit = PlaybackLayout.fromFacts(facts: facts, device: _desktop, containerSize: const Size(700, 360));

      expect(implicit.availableHeight, 540);
      expect(explicit.availableHeight, 360);
      expect(explicit.availableHeight, isNot(implicit.availableHeight));
    });

    test('invalid media ratios stay unknown and valid ratios describe the picture', () {
      for (final ratio in [0.0, -1.0, double.nan, double.infinity, double.negativeInfinity]) {
        final layout = PlaybackLayout.resolve(width: 1200, height: 800, mediaAspectRatio: ratio);
        expect(layout.mediaAspectRatio, 0);
        expect(layout.mediaShape, PlaybackMediaShape.unknown);
      }

      expect(
        PlaybackLayout.resolve(width: 1200, height: 800, mediaAspectRatio: 9 / 16).mediaShape,
        PlaybackMediaShape.portrait,
      );
      expect(
        PlaybackLayout.resolve(width: 1200, height: 800, mediaAspectRatio: 1).mediaShape,
        PlaybackMediaShape.square,
      );
      expect(
        PlaybackLayout.resolve(width: 1200, height: 800, mediaAspectRatio: 16 / 9).mediaShape,
        PlaybackMediaShape.landscape,
      );
    });

    test('short landscape immersion wins over a wide window and can be disabled', () {
      final immersive = PlaybackLayout.resolve(width: 840, height: 479);
      final floor = PlaybackLayout.resolve(width: 840, height: 480);
      final portrait = PlaybackLayout.resolve(width: 700, height: 800);
      final nonStage = PlaybackLayout.resolve(width: 840, height: 479, sizeLike: false);

      expect(immersive.landscapeImmersive, isTrue);
      expect(immersive.windowClass, PlaybackWindowClass.wide);
      expect(floor.landscapeImmersive, isFalse);
      expect(portrait.landscapeImmersive, isFalse);
      expect(nonStage.landscapeImmersive, isFalse);
    });

    test('presentation capabilities gate verbs without changing geometry', () {
      final layout = PlaybackLayout.resolve(width: 1200, height: 800, mediaAspectRatio: 16 / 9, device: _desktop);

      expect(layout.canUseWindowHost, isTrue);
      expect(layout.canUsePictureInPicture, isFalse);
      expect(layout.windowClass, PlaybackWindowClass.wide);
      expect(layout.mediaShape, PlaybackMediaShape.landscape);
    });
  });
}
