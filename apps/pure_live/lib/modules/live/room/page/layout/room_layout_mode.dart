import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:pure_live/shared/player/layout/playback_layout.dart'
    show kPlaybackCompactBreakpoint, kPlaybackLandscapeMaxHeight, kPlaybackWideBreakpoint;

/// The structural composition of the live room page, determined jointly by
/// device form factor, container geometry and true media aspect ratio.
enum RoomLayoutMode {
  /// Desktop and tablet landscape at any width where the workspace holds its
  /// columns (width >= 840, and landscape windows from 600): unified theater
  /// header, edge-to-edge stage and a collapsible right chat column with a
  /// 1px divider.
  theaterWorkspace,

  /// Desktop narrow portrait and phone/tablet portrait with landscape/square
  /// media (R >= 1): seamless dark top chrome (on desktop), ratio-fitted
  /// edge-to-edge stage, dedicated inline streamer info bar, and edge-to-edge
  /// chat/recording panel below.
  compactLandscapeStack,

  /// Full-bleed immersive stage for portrait/narrow viewports (height >=
  /// width) and explicit portrait fullscreen: portrait streams fill it;
  /// landscape and square streams sit over their blurred ambient art with the
  /// same overlay bars, identity row, message/chat sheet and clean screen.
  portraitImmersive,

  /// Phone/tablet held sideways in short height (height < 480, width > height):
  /// 100% full-bleed cinema stage with auto-hiding gradient bars and an optional
  /// collapsible translucent right chat drawer.
  cinemaLandscape,

  /// 10-foot TV room: full-bleed stage with D-pad focus, overscan-safe bars and
  /// collapsible translucent right chat column.
  tvTheater,
}

/// Height budget for [RoomLayoutMode.compactLandscapeStack].
typedef CompactLandscapeBudget = ({
  double topChromeHeight,
  double stageHeight,
  double infoBarHeight,
  double chatHeight,
  bool showInfoBar,
  bool showChatPanel,
});

/// Height of the seamless dark window chrome bar on narrow desktop rooms.
const double kCompactDesktopChromeHeight = 38;

/// Minimum height preserved for the video stage in stacked compact layouts.
const double kCompactStageMinHeight = 140;

/// Minimum height required to render a usable bottom chat/recording panel.
const double kCompactChatMinHeight = 120;

/// Resolves which [RoomLayoutMode] the live room should render for the current
/// device, viewport size and stream aspect ratio.
RoomLayoutMode resolveRoomLayoutMode({
  required FormFactor formFactor,
  required double width,
  required double height,
  required double mediaAspectRatio,
  bool portraitFullscreen = false,
}) {
  if (formFactor == FormFactor.tv) return RoomLayoutMode.tvTheater;
  if (portraitFullscreen) return RoomLayoutMode.portraitImmersive;

  final isHandheld = formFactor == FormFactor.phone || formFactor == FormFactor.tablet;
  final shortLandscape =
      height > 0 && height < kPlaybackLandscapeMaxHeight && width > height && width >= kPlaybackCompactBreakpoint;
  if (isHandheld && shortLandscape) {
    return RoomLayoutMode.cinemaLandscape;
  }

  if (width >= kPlaybackWideBreakpoint) {
    return RoomLayoutMode.theaterWorkspace;
  }

  // A landscape window left of the wide tier still fits the workspace: the
  // chat keeps a full-height column beside the stage instead of being
  // squeezed under the picture, where only a sliver of its panel survives.
  if (width > height && width >= kPlaybackCompactBreakpoint) {
    return RoomLayoutMode.theaterWorkspace;
  }

  // Every portrait-shaped window takes the immersive stage — a portrait
  // frame fills it, a landscape/square frame sits over its ambient art with
  // the same overlay chrome instead of a separate info bar and chat panel.
  if (height >= width) return RoomLayoutMode.portraitImmersive;

  return RoomLayoutMode.compactLandscapeStack;
}

/// Computes the exact vertical allocation for [RoomLayoutMode.compactLandscapeStack]
/// so a landscape/square stream fills its true aspect ratio without dead vertical
/// letterbox bars and never overflows under short windows, keyboards or large text.
CompactLandscapeBudget resolveCompactLandscapeBudget({
  required double width,
  required double height,
  required double mediaAspectRatio,
  required double preferredInfoHeight,
  required bool hasDesktopChrome,
  double safeTop = 0,
  double keyboard = 0,
}) {
  final topChrome = hasDesktopChrome ? kCompactDesktopChromeHeight : 0.0;
  final usable = math.max(0, height - safeTop - topChrome - keyboard).toDouble();
  // The mobile column keeps a dark chrome line even when the info bar is
  // away: the layout renders one whenever the info bar is not there. The
  // budget pays for it in the branches that hide the info bar, or the
  // ultra-short column overflows by exactly this height.
  final mobileChrome = hasDesktopChrome ? 0.0 : kCompactDesktopChromeHeight;
  if (usable <= 0) {
    return (
      topChromeHeight: topChrome,
      stageHeight: 0,
      infoBarHeight: 0,
      chatHeight: 0,
      showInfoBar: false,
      showChatPanel: false,
    );
  }

  final ratio = (mediaAspectRatio.isFinite && mediaAspectRatio >= 1) ? mediaAspectRatio.clamp(1.0, 2.4) : 16 / 9;
  final idealStage = width > 0 ? width / ratio : kCompactStageMinHeight;
  final infoFloor = math.max(48, preferredInfoHeight).toDouble();

  // Full stack: stage + inline info bar + edge-to-edge chat/recording panel.
  if (usable >= kCompactStageMinHeight + infoFloor + kCompactChatMinHeight) {
    final maxStage = math.max(
      kCompactStageMinHeight,
      math.min(usable * 0.56, usable - infoFloor - kCompactChatMinHeight),
    );
    final stage = idealStage.clamp(kCompactStageMinHeight, maxStage);
    final chat = math.max(0, usable - stage - infoFloor).toDouble();
    return (
      topChromeHeight: topChrome,
      stageHeight: stage,
      infoBarHeight: infoFloor,
      chatHeight: chat,
      showInfoBar: true,
      showChatPanel: true,
    );
  }

  // Tight height (e.g. keyboard open on a shorter phone): hide info bar first
  // so the user keeps both the picture and the chat composer/panel.
  if (usable >= kCompactStageMinHeight + kCompactChatMinHeight + mobileChrome) {
    final maxStage = math.max(
      kCompactStageMinHeight,
      math.min(usable * 0.52, usable - kCompactChatMinHeight - mobileChrome),
    );
    final stage = idealStage.clamp(kCompactStageMinHeight, maxStage);
    final chat = math.max(0, usable - stage - mobileChrome).toDouble();
    return (
      topChromeHeight: topChrome,
      stageHeight: stage,
      infoBarHeight: 0,
      chatHeight: chat,
      showInfoBar: false,
      showChatPanel: true,
    );
  }

  // Very short window with no keyboard: keep info bar if stage still has floor.
  if (keyboard <= 0 && usable >= kCompactStageMinHeight + infoFloor) {
    final stage = math.max(kCompactStageMinHeight, usable - infoFloor);
    return (
      topChromeHeight: topChrome,
      stageHeight: stage,
      infoBarHeight: infoFloor,
      chatHeight: 0,
      showInfoBar: true,
      showChatPanel: false,
    );
  }

  // Ultra-short window: stage alone, zero overflow. A mobile column still
  // draws its dark chrome line, so that is the first thing the stage pays.
  return (
    topChromeHeight: topChrome,
    stageHeight: math.max(0, usable - mobileChrome),
    infoBarHeight: 0,
    chatHeight: 0,
    showInfoBar: false,
    showChatPanel: false,
  );
}

/// Exposes the room page's resolved [RoomLayoutMode] and whether its right
/// column is live (not hidden behind a window/system fullscreen takeover) so
/// headers, player tool strips and menus can decide whether room tools dock
/// inline or open a dialog without threading flags down every bar.
final class RoomLayoutScope extends InheritedWidget {
  const RoomLayoutScope({required this.mode, required this.canDockSwitcher, required super.child, super.key});

  final RoomLayoutMode mode;

  /// True when the theater workspace's right column is actually on screen
  /// (`mode == RoomLayoutMode.theaterWorkspace` and not in fullscreen).
  final bool canDockSwitcher;

  static RoomLayoutScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RoomLayoutScope>();

  @override
  bool updateShouldNotify(RoomLayoutScope oldWidget) =>
      mode != oldWidget.mode || canDockSwitcher != oldWidget.canDockSwitcher;
}
