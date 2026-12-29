import 'package:flutter/widgets.dart';

/// Publishes the height of a bottom overlay (a floating bottom bar or a
/// module's now-playing bar) without rewriting `MediaQuery.padding.bottom`.
///
/// MediaQuery.padding drives SafeArea and fixed-height chrome; inflating it
/// to clear a floating glass bar made mini bars grow an opaque slab beneath
/// themselves. Scroll views and overlay footers read [of] explicitly.
final class BottomOverlayInset extends InheritedWidget {
  const BottomOverlayInset({required this.bottom, required super.child, super.key});

  /// Bottom space reserved for overlays, in logical pixels.
  final double bottom;

  /// The current bottom overlay inset, or 0 above any publisher.
  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BottomOverlayInset>()?.bottom ?? 0;

  @override
  bool updateShouldNotify(BottomOverlayInset oldWidget) => bottom != oldWidget.bottom;
}
