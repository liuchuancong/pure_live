import 'package:flutter/widgets.dart';

import 'package:pure_live/shared/layout/adaptive_facts.dart';

class AdaptiveLayoutScope extends StatelessWidget {
  const AdaptiveLayoutScope({required this.child, super.key});

  final Widget child;

  static AdaptiveLayoutFacts? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_AdaptiveLayoutData>()?.value;

  static AdaptiveLayoutFacts of(BuildContext context) => maybeOf(context) ?? _resolve(context);

  static TextScaler textScalerOf(BuildContext context) => of(context).window.textScaler;

  static AdaptiveLayoutFacts _resolve(BuildContext context) {
    // The granular readers, not the whole data: subscribing the fallback to
    // every metric would rebuild every `of()` consumer on a platform-brightness
    // or accessible-navigation flip that none of the six reads answers.
    final window = AdaptiveWindowFacts.fromMetrics(
      size: MediaQuery.sizeOf(context),
      orientation: MediaQuery.orientationOf(context),
      safeArea: MediaQuery.paddingOf(context),
      keyboardHeight: MediaQuery.viewInsetsOf(context).bottom,
      textScaler: MediaQuery.textScalerOf(context),
      displayFeatures: MediaQuery.displayFeaturesOf(context),
    );
    return AdaptiveLayoutFacts(
      window: window,
      area: AdaptiveAreaFacts.resolve(
        constraints: window.size,
        window: window,
        safeArea: window.safeArea,
        keyboardHeight: window.keyboardHeight,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Same granular reads as the fallback resolve: the scope subscribes to
      // the six aspects the facts carry, and nothing else riding the data.
      final safeArea = MediaQuery.paddingOf(context);
      final window = AdaptiveWindowFacts.fromMetrics(
        size: MediaQuery.sizeOf(context),
        orientation: MediaQuery.orientationOf(context),
        safeArea: safeArea,
        keyboardHeight: MediaQuery.viewInsetsOf(context).bottom,
        textScaler: MediaQuery.textScalerOf(context),
        displayFeatures: MediaQuery.displayFeaturesOf(context),
      );
      final area = AdaptiveAreaFacts.resolve(
        constraints: Size(constraints.maxWidth, constraints.maxHeight),
        window: window,
        safeArea: safeArea,
        keyboardHeight: window.keyboardHeight,
      );
      return _AdaptiveLayoutData(
        value: AdaptiveLayoutFacts(window: window, area: area),
        child: child,
      );
    },
  );
}

class _AdaptiveLayoutData extends InheritedWidget {
  const _AdaptiveLayoutData({required this.value, required super.child});

  final AdaptiveLayoutFacts value;

  @override
  bool updateShouldNotify(_AdaptiveLayoutData oldWidget) => value != oldWidget.value;
}
