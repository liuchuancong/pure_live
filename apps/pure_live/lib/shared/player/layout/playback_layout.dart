import 'dart:math' as math;

import 'package:flutter/widgets.dart' show Size;

import 'package:pure_live/shared/layout/adaptive_facts.dart';

/// The width the wide arrangements start at; the chat column's toggle and
/// the `T` key answer to the same measure.
const double kPlaybackWideBreakpoint = 840;

/// The width where a narrow window's own arrangements start; under it the
/// page is compact.
const double kPlaybackCompactBreakpoint = 600;

/// Windows shorter than this are a window held sideways, whatever their
/// width (the reference's compact height, which wins over the wide
/// breakpoint).
const double kPlaybackLandscapeMaxHeight = 480;

/// The widest a watch page's stacked column reads: a stage wider than this
/// pushes a 16:9 picture past the window's height, and an ultrawide column
/// reads as a banner, not a page. The column, the rail-open body beside it
/// and the skeleton that stands in for it all keep the same cap.
const double kPlaybackColumnMaxWidth = 1100;

/// The window classes the playback arrangements answer to, wide to compact.
enum PlaybackWindowClass { wide, regular, compact }

/// The real picture's shape; unknown keeps the page's existing fallback.
enum PlaybackMediaShape { unknown, portrait, square, landscape }

/// One resolution of the window, player container, control bar and media axes.
final class PlaybackLayout {
  const PlaybackLayout._({
    required this.facts,
    required this.device,
    required this.windowSize,
    required this.containerSize,
    required this.barWidth,
    required this.mediaAspectRatio,
    required this.landscapeImmersive,
    required this.availableHeight,
  });

  /// Resolves from explicit measurements, preserving the original window-only
  /// contract while allowing a page to supply its real container and picture.
  factory PlaybackLayout.resolve({
    required double width,
    required double height,
    Size? containerSize,
    double? barWidth,
    double mediaAspectRatio = 0,
    AdaptiveDeviceFacts? device,
    bool sizeLike = true,
  }) => PlaybackLayout._resolve(
    windowSize: Size(width, height),
    containerSize: containerSize,
    barWidth: barWidth,
    mediaAspectRatio: mediaAspectRatio,
    device: device,
    sizeLike: sizeLike,
  );

  /// Resolves from the current window and local layout scope. Device facts are
  /// injected by the app boundary; no process-global window singleton is used.
  factory PlaybackLayout.fromFacts({
    required AdaptiveLayoutFacts facts,
    required AdaptiveDeviceFacts device,
    Size? containerSize,
    double? barWidth,
    double mediaAspectRatio = 0,
    bool sizeLike = true,
  }) => PlaybackLayout._resolve(
    facts: facts,
    windowSize: facts.window.size,
    containerSize: containerSize,
    barWidth: barWidth,
    mediaAspectRatio: mediaAspectRatio,
    device: device,
    sizeLike: sizeLike,
  );

  factory PlaybackLayout._resolve({
    required Size windowSize,
    required double mediaAspectRatio,
    required bool sizeLike,
    AdaptiveLayoutFacts? facts,
    Size? containerSize,
    double? barWidth,
    AdaptiveDeviceFacts? device,
  }) {
    final container = containerSize ?? facts?.area.size ?? windowSize;
    final ratio = mediaAspectRatio > 0 && mediaAspectRatio.isFinite ? mediaAspectRatio : 0.0;
    return PlaybackLayout._(
      facts: facts,
      device: device,
      windowSize: windowSize,
      containerSize: container,
      barWidth: barWidth ?? container.width,
      mediaAspectRatio: ratio,
      // A window held sideways is its own arrangement whatever its width:
      // under the compact breakpoint the stacked page would stand a stage
      // taller than the window over its content — a 9:16 picture runs to
      // twice the height — with the bar below the fold, so the class is not
      // asked at all.
      landscapeImmersive:
          sizeLike && windowSize.height < kPlaybackLandscapeMaxHeight && windowSize.width > windowSize.height,
      availableHeight: containerSize != null
          ? math.max(0, containerSize.height)
          : facts?.area.availableSize.height ?? windowSize.height,
    );
  }

  static PlaybackWindowClass _classify(double width) => switch (width) {
    >= kPlaybackWideBreakpoint => PlaybackWindowClass.wide,
    >= kPlaybackCompactBreakpoint => PlaybackWindowClass.regular,
    _ => PlaybackWindowClass.compact,
  };

  /// The window and local adaptive facts, when resolved from a layout scope.
  final AdaptiveLayoutFacts? facts;

  /// The injected device and platform capabilities.
  final AdaptiveDeviceFacts? device;

  /// W: the current window, never a process-global desktop size.
  final Size windowSize;

  /// C: the page, pane or player container that actually lays out the content.
  final Size containerSize;

  /// The control bar's own content width, which may be narrower than C.
  final double barWidth;

  /// R: the engine-reported media ratio, or zero while it is unknown.
  final double mediaAspectRatio;

  /// The width's class: wide from 840, regular from 600, compact under.
  PlaybackWindowClass get windowClass => _classify(windowSize.width);

  /// The local player or page container's class.
  PlaybackWindowClass get containerClass => _classify(containerSize.width);

  /// The control bar's own action-budget class.
  PlaybackWindowClass get barClass => _classify(barWidth);

  /// A window held sideways in a short height: its own arrangement, decided
  /// before the width's class is asked.
  final bool landscapeImmersive;

  /// H: the usable local height. An explicitly measured container is already
  /// the laid-out box; otherwise the adaptive area's safe-area height is used.
  final double availableHeight;

  /// The real picture's shape, independent of the window's orientation.
  PlaybackMediaShape get mediaShape => switch (mediaAspectRatio) {
    0 => PlaybackMediaShape.unknown,
    < 1 => PlaybackMediaShape.portrait,
    1 => PlaybackMediaShape.square,
    _ => PlaybackMediaShape.landscape,
  };

  bool get isPortraitMedia => mediaShape == PlaybackMediaShape.portrait;

  /// Platform capabilities gate presentation verbs; width still decides fit.
  bool get canUseWindowHost => device?.capabilities.windowing ?? false;

  bool get canUsePictureInPicture => device?.capabilities.pictureInPicture ?? false;
}
