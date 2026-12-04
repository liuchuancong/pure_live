import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/widgets.dart' show Size;
import 'package:pure_live/shared/layout/adaptive_facts.dart';
import 'package:pure_live/shared/layout/window_breakpoints.dart';
import 'package:pure_live/shared/layout/window_class.dart';

enum ShellNavigationMode { bottomBar, sideRail }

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
    final headWidth = window.width - (navigationMode == ShellNavigationMode.bottomBar ? 0 : railWidth);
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
