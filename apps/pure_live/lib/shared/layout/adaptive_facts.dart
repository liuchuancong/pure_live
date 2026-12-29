import 'dart:math' as math;
import 'dart:ui' show DisplayFeature;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:live_platform/live_platform.dart' show FormFactor, PlatformCapabilities;

import 'package:pure_live/shared/layout/window_class.dart';

@immutable
final class AdaptiveDeviceFacts {
  const AdaptiveDeviceFacts({required this.formFactor, required this.capabilities});

  final FormFactor formFactor;
  final PlatformCapabilities capabilities;

  bool get isTv => formFactor == FormFactor.tv;
  bool get isHandheld => formFactor == FormFactor.phone || formFactor == FormFactor.tablet;
  bool get isPhone => formFactor == FormFactor.phone;
  bool get isTablet => formFactor == FormFactor.tablet;

  @override
  bool operator ==(Object other) =>
      other is AdaptiveDeviceFacts &&
      other.formFactor == formFactor &&
      other.capabilities.mediaSession == capabilities.mediaSession &&
      other.capabilities.pictureInPicture == capabilities.pictureInPicture &&
      other.capabilities.windowing == capabilities.windowing &&
      other.capabilities.systemTray == capabilities.systemTray &&
      other.capabilities.filePicker == capabilities.filePicker;

  @override
  int get hashCode => Object.hash(
    formFactor,
    capabilities.mediaSession,
    capabilities.pictureInPicture,
    capabilities.windowing,
    capabilities.systemTray,
    capabilities.filePicker,
  );
}

@immutable
final class AdaptiveWindowFacts {
  const AdaptiveWindowFacts({
    required this.size,
    required this.orientation,
    required this.safeArea,
    required this.keyboardHeight,
    required this.textScaler,
    required this.displayFeatures,
  });

  factory AdaptiveWindowFacts.fromMediaQuery(MediaQueryData media) => AdaptiveWindowFacts.fromMetrics(
    size: media.size,
    orientation: media.orientation,
    safeArea: media.padding,
    keyboardHeight: media.viewInsets.bottom,
    textScaler: media.textScaler,
    displayFeatures: List.unmodifiable(media.displayFeatures),
  );

  /// Builds from the six granular reads the window facts actually need, so a
  /// caller can subscribe to those aspects alone instead of the whole
  /// [MediaQueryData] — a platform-brightness or accessible-navigation flip
  /// then rebuilds nobody here (the scope's own subscription rule: read the
  /// aspect, not the data).
  factory AdaptiveWindowFacts.fromMetrics({
    required Size size,
    required Orientation orientation,
    required EdgeInsets safeArea,
    required double keyboardHeight,
    required TextScaler textScaler,
    required List<DisplayFeature> displayFeatures,
  }) => AdaptiveWindowFacts(
    size: size,
    orientation: orientation,
    safeArea: safeArea,
    keyboardHeight: keyboardHeight,
    textScaler: textScaler,
    displayFeatures: displayFeatures,
  );

  final Size size;
  final Orientation orientation;
  final EdgeInsets safeArea;
  final double keyboardHeight;
  final TextScaler textScaler;
  final List<DisplayFeature> displayFeatures;

  DisplayHinge? get hinge => DisplayHinge.find(displayFeatures, size);

  Size get availableSize =>
      Size(math.max(0, size.width - safeArea.horizontal), math.max(0, size.height - safeArea.vertical));

  @override
  bool operator ==(Object other) =>
      other is AdaptiveWindowFacts &&
      other.size == size &&
      other.orientation == orientation &&
      other.safeArea == safeArea &&
      other.keyboardHeight == keyboardHeight &&
      other.textScaler == textScaler &&
      listEquals(other.displayFeatures, displayFeatures);

  @override
  int get hashCode =>
      Object.hash(size, orientation, safeArea, keyboardHeight, textScaler, Object.hashAll(displayFeatures));
}

@immutable
final class AdaptiveAreaFacts {
  const AdaptiveAreaFacts({
    required this.size,
    required this.orientation,
    required this.safeArea,
    required this.keyboardHeight,
    required this.availableSize,
  });

  factory AdaptiveAreaFacts.resolve({
    required Size constraints,
    required AdaptiveWindowFacts window,
    required EdgeInsets safeArea,
    required double keyboardHeight,
  }) {
    final size = Size(
      constraints.width.isFinite ? constraints.width : window.size.width,
      constraints.height.isFinite ? constraints.height : window.size.height,
    );
    return AdaptiveAreaFacts(
      size: size,
      orientation: size.width > size.height ? Orientation.landscape : Orientation.portrait,
      safeArea: safeArea,
      keyboardHeight: keyboardHeight,
      availableSize: Size(math.max(0, size.width - safeArea.horizontal), math.max(0, size.height - safeArea.vertical)),
    );
  }

  final Size size;
  final Orientation orientation;
  final EdgeInsets safeArea;
  final double keyboardHeight;
  final Size availableSize;

  WindowClass get windowClass => WindowClass.of(availableSize);
  WindowWidthClass get widthClass => windowClass.width;
  WindowHeightClass get heightClass => windowClass.height;

  @override
  bool operator ==(Object other) =>
      other is AdaptiveAreaFacts &&
      other.size == size &&
      other.orientation == orientation &&
      other.safeArea == safeArea &&
      other.keyboardHeight == keyboardHeight &&
      other.availableSize == availableSize;

  @override
  int get hashCode => Object.hash(size, orientation, safeArea, keyboardHeight, availableSize);
}

@immutable
final class AdaptiveLayoutFacts {
  const AdaptiveLayoutFacts({required this.window, required this.area});

  final AdaptiveWindowFacts window;
  final AdaptiveAreaFacts area;

  @override
  bool operator ==(Object other) => other is AdaptiveLayoutFacts && other.window == window && other.area == area;

  @override
  int get hashCode => Object.hash(window, area);
}
