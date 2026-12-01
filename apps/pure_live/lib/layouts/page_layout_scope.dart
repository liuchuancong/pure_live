import 'package:flutter/widgets.dart';
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/layout/layout_policies.dart';

/// What the shell knows about the room a page gets, so the page and the shell
/// never disagree about it.
///
/// The shell measures the page's usable width once — the content area minus
/// the page's own insets — and publishes the decision here: whether the page's
/// toolbar stacks, and with it whether the page keeps its verbs (refresh, the
/// platform wall, the layout switch) or hands them to the shell's head line.
/// A page reads this instead of measuring the window, which includes a sidebar
/// the page does not have.
final class PageLayoutScope extends StatelessWidget {
  /// Publishes the page's measured layout facts to the page below.
  const PageLayoutScope({required this.layout, required this.child, super.key});

  /// The page's resolved geometry and presentation decisions.
  final PageLayoutFacts layout;

  /// The page below the published facts.
  final Widget child;

  /// Whether the page's usable width is under the toolbar breakpoint.
  bool get narrow => layout.toolbarStacked;

  /// Whether the window clears the paging breakpoint. This deliberately uses
  /// the window width: folding the sidebar must not turn a paged wall into an
  /// endless one.
  bool get paging => layout.paging;

  /// The horizontal inset the shell and the page both use.
  double get inset => layout.inset;

  /// The page's usable width after its horizontal insets.
  double get contentWidth => layout.contentWidth;

  static PageLayoutFacts _layoutFor(BuildContext context) {
    final inherited = context.dependOnInheritedWidgetOfExactType<_PageLayoutData>();
    if (inherited != null) return inherited.layout;
    final adaptive = AdaptiveLayoutScope.maybeOf(context);
    final windowWidth = adaptive?.window.size.width ?? MediaQuery.sizeOf(context).width;
    final areaWidth = adaptive?.area.size.width ?? windowWidth;
    return PageLayoutFacts.resolve(areaWidth: areaWidth, windowWidth: windowWidth);
  }

  /// Whether the page under [context] keeps a stacked toolbar.
  static bool isNarrow(BuildContext context) => _layoutFor(context).toolbarStacked;

  /// Whether the page under [context] clears the paging breakpoint.
  static bool isPaging(BuildContext context) => _layoutFor(context).paging;

  /// The page's shared horizontal inset.
  static double insetOf(BuildContext context) => _layoutFor(context).inset;

  /// The page's usable width after its shared insets.
  static double contentWidthOf(BuildContext context) => _layoutFor(context).contentWidth;

  /// Whether the page's usable width is in the compact class.
  static bool isCompact(BuildContext context) => _layoutFor(context).compact;

  @override
  Widget build(BuildContext context) => _PageLayoutData(
    layout: layout,
    child: AdaptiveLayoutScope(child: child),
  );
}

final class _PageLayoutData extends InheritedWidget {
  const _PageLayoutData({required this.layout, required super.child});

  final PageLayoutFacts layout;

  @override
  bool updateShouldNotify(_PageLayoutData oldWidget) => layout != oldWidget.layout;
}
