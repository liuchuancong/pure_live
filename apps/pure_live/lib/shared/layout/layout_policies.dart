import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/widgets.dart' show Size;
import 'package:pure_live/shared/layout/adaptive_facts.dart';
import 'package:pure_live/shared/layout/window_breakpoints.dart';
import 'package:pure_live/shared/layout/window_class.dart';

enum ShellNavigationMode { bottomBar, sideRail }

/// The resizer's hit strip between the sidebar and the head; the visible
/// line sits centered in it. Wide on purpose: the line is 1px, the hand
/// should not have to be. The shell's head facts read the same width so a
/// facts width never runs a strip's breadth ahead of the real column.
const double kSidebarResizerStripWidth = 14;

/// The hairline border that stands in for the resizer when the sidebar is
/// folded or the TV folds by preference alone.
const double kSidebarColumnBorderWidth = 1;

@immutable
final class PageLayoutFacts {
  const PageLayoutFacts({
    required this.areaWidth,
    required this.contentWidth,
    required this.inset,
    required this.widthClass,
    required this.toolbarStacked,
    required this.paging,
  });

  factory PageLayoutFacts.resolve({required double areaWidth, required double windowWidth}) {
    final inset = LiveWindow.pageInset(areaWidth);
    final contentWidth = math.max(0, areaWidth - 2 * inset).toDouble();
    return PageLayoutFacts(
      areaWidth: areaWidth,
      contentWidth: contentWidth,
      inset: inset,
      widthClass: WindowWidthClass.of(contentWidth),
      toolbarStacked: LiveWindow.stacksToolbar(contentWidth),
      paging: windowWidth >= LiveWindow.paging,
    );
  }

  final double areaWidth;
  final double contentWidth;
  final double inset;
  final WindowWidthClass widthClass;
  final bool toolbarStacked;
  final bool paging;

  bool get compact => widthClass == WindowWidthClass.compact;

  @override
  bool operator ==(Object other) =>
      other is PageLayoutFacts &&
      other.areaWidth == areaWidth &&
      other.contentWidth == contentWidth &&
      other.inset == inset &&
      other.widthClass == widthClass &&
      other.toolbarStacked == toolbarStacked &&
      other.paging == paging;

  @override
  int get hashCode => Object.hash(areaWidth, contentWidth, inset, widthClass, toolbarStacked, paging);
}

@immutable
final class ShellLayoutFacts {
  const ShellLayoutFacts({
    required this.device,
    required this.navigationMode,
    required this.sidebarWidth,
    required this.railWidth,
    required this.headWidth,
    required this.page,
  });

  factory ShellLayoutFacts.resolve({
    required Size window,
    required AdaptiveDeviceFacts device,
    required bool tv,
    required bool sidebarExpanded,
    required double requestedSidebarWidth,
    double sidebarContentFloor = 200,
    double collapsedRailWidth = 64,
  }) {
    final tablet = device.isHandheld && isTabletSized(window);
    final navigationMode = window.width < kBottomBarBreakpoint.breakpoint && !tv && !tablet
        ? ShellNavigationMode.bottomBar
        : ShellNavigationMode.sideRail;
    // Clamped at 0 like PageLayoutFacts.contentWidth: an ultra-narrow window
    // would otherwise hand DsSidebar a negative width.
    final sidebarWidth = math.max(0, math.min(requestedSidebarWidth, window.width - sidebarContentFloor)).toDouble();
    final railWidth = sidebarExpanded ? sidebarWidth : collapsedRailWidth;
    // The head's facts must read the column the page really gets: the
    // sidebar's divider sits between them — the resizer's hit strip while
    // the sidebar is expanded (a pointer's verb, so the TV keeps only the
    // hairline border), the hairline otherwise, nothing over the bottom
    // bar. Facts that ignore it misclassify windows within a strip's
    // breadth of a width threshold.
    final dividerWidth = navigationMode == ShellNavigationMode.bottomBar
        ? 0.0
        : sidebarExpanded && !tv
        ? kSidebarResizerStripWidth
        : kSidebarColumnBorderWidth;
    final headWidth = navigationMode == ShellNavigationMode.bottomBar
        ? window.width
        : window.width - railWidth - dividerWidth;
    return ShellLayoutFacts(
      device: device,
      navigationMode: navigationMode,
      sidebarWidth: sidebarWidth,
      railWidth: railWidth,
      headWidth: headWidth,
      page: PageLayoutFacts.resolve(areaWidth: headWidth, windowWidth: window.width),
    );
  }

  final AdaptiveDeviceFacts device;
  final ShellNavigationMode navigationMode;
  final double sidebarWidth;
  final double railWidth;
  final double headWidth;
  final PageLayoutFacts page;

  bool get narrow => navigationMode == ShellNavigationMode.bottomBar;

  @override
  bool operator ==(Object other) =>
      other is ShellLayoutFacts &&
      other.device == device &&
      other.navigationMode == navigationMode &&
      other.sidebarWidth == sidebarWidth &&
      other.railWidth == railWidth &&
      other.headWidth == headWidth &&
      other.page == page;

  @override
  int get hashCode => Object.hash(device, navigationMode, sidebarWidth, railWidth, headWidth, page);
}
