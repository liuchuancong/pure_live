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
    final window = AdaptiveWindowFacts.fromMediaQuery(MediaQuery.of(context));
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
      final media = MediaQuery.of(context);
      final window = AdaptiveWindowFacts.fromMediaQuery(media);
      final area = AdaptiveAreaFacts.resolve(
        constraints: Size(constraints.maxWidth, constraints.maxHeight),
        window: window,
        safeArea: media.padding,
        keyboardHeight: media.viewInsets.bottom,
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
