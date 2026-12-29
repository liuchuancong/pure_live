import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/motion/pl_motion.dart' show PlMotion;
import 'package:pure_live/shared/player/overlay/player_rail_head.dart' show kPlayerRailTabsStyle;
import 'package:pure_live/shared/shared.dart' show LiveWindow;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

/// The wide theatre rail width the spec fixes between 340 and 380.
const double kWatchSideRailDefault = 352;
const double kWatchSideRailMin = 340;
const double kWatchSideRailMax = 380;

/// The least width the wide theatre takes: at it and above the stage and
/// the rail stand side by side; below it the stage fills its window, its
/// floors opened from the picture's own edge.
const double kWatchWideMinWidth = 720;

const double kWatchImmersiveMinHeight = 480;
const double kWatchTopBarHeight = 44;

double _minD(double a, double b) => a < b ? a : b;
double _maxD(double a, double b) => a > b ? a : b;

/// One segment of a watch page's rail / narrow document switcher.
/// `builder(context, narrow: true)` is placed inside the narrow document's
/// single scroll view, so it must not open a second scrollable of its own.
/// [count] is the floor's figure after its name, where it has one worth
/// saying — the comments, the parts; null shows none.
final class WatchShellTab<T> {
  const WatchShellTab({
    required this.value,
    required this.label,
    required this.builder,
    this.count,
    this.countSemanticLabel,
  });

  final T value;
  final String label;
  final Widget Function(BuildContext context, {required bool narrow}) builder;
  final int? count;
  final String? countSemanticLabel;
}

/// A labeled door over an immersive or short-landscape stage, opening a
/// right-side [AppPanel] (`width: min(340, 0.46W)`).
final class WatchDetailDoor {
  const WatchDetailDoor({
    required this.label,
    required this.icon,
    required this.title,
    required this.builder,
    this.fill = false,
  });

  final String label;
  final DsIconData icon;
  final String title;
  final Widget Function(BuildContext context) builder;

  /// Whether the builder is a floor that fills the door's whole content
  /// height and scrolls itself — a list — instead of a card the door
  /// scrolls under it.
  final bool fill;
}

/// Opens one watch detail door as a right [AppPanel], avoiding the window
/// caption and a visible Dock, and restoring focus to [trigger] on close.
///
/// The panel's seat follows the window, the live room's drawer's own rule:
/// a wide window gives the panel a fixed column (`min(340, 0.46W)`) beside
/// the page; a small one hands it most of the window — 86%, never narrower
/// than 280 and never wider than 380 — instead of squeezing a sliver the
/// content cannot read in, and never a panel wider than the window itself.
Future<void> openWatchDetailDoor(
  BuildContext context, {
  required WatchDetailDoor door,
  FocusNode? trigger,
  bool avoidCaption = true,
  double bottomClearance = 0,
  bool side = true,
}) async {
  final size = MediaQuery.sizeOf(context);
  final wide = size.width >= kWatchWideMinWidth;
  var width = wide ? _minD(340, size.width * 0.46) : _minD(380, _maxD(280, size.width * 0.86));
  // A panel wider than its window would clip against the edge it hangs
  // from; the floor keeps the smallest window readable too.
  width = _minD(width, _maxD(160, size.width - 8));
  await showAppPanel<void>(
    context: context,
    presentation: side ? DsPanelPresentation.side : DsPanelPresentation.auto,
    builder: (panelContext) => AppPanel(
      title: Text(door.title),
      avoidCaption: avoidCaption,
      bottomClearance: bottomClearance,
      style: DsPanelStyle(width: width),
      scrollable: !door.fill,
      child: Builder(builder: door.builder),
    ),
  );
  if (trigger != null && trigger.canRequestFocus) trigger.requestFocus();
}

/// The B站 video page's skeleton, the live room's own theatre carried over:
/// on a wide window the bar rides the stage column's top and the stage fills
/// the rest of the left column — the picture, the room it leaves and its
/// dock, nothing else — while the rail stands the body's whole height beside
/// it on the app theme's own surface, the archive's head (the live room's
/// chat header, a press opening the details) above its tabbed floors. A
/// window below that width, like a landscape too short to share with a rail,
/// fills its body with the stage, its floors opened from the picture's own
/// edge. The page follows the theme; the stage's black — and the
/// bar above it, as in the room — is the one place the theme never reaches.
///
/// `stage` sits at one fixed ancestor path — `Stack -> Row[0] -> Expanded ->
/// Column[1] -> stage` — in every shape alike. Switching shapes only changes
/// `SizedBox` dimensions and `Offstage` flags, so the media render widget is
/// never re-adopted across branches. The shape it settles on is published as
/// a [WatchShape], the one reading the stage's build flags and the bar's
/// rail switch answer to.
///
/// The back ladder is the page's own (its `PopScope` and its bar's verb):
/// the shell registers none — a second `PopScope` under the page's would be
/// told of the same press, and the ladder would step twice.
final class WatchShell<T> extends StatelessWidget {
  const WatchShell({
    required this.topBar,
    required this.stage,
    required this.tabs,
    required this.tab,
    required this.onTabChanged,
    this.railHead,
    this.railActions,
    this.notices = const [],
    this.immersive = false,
    this.hideTopBar = false,
    this.railVisible = true,
    this.railWidth = kWatchSideRailDefault,
    this.topBarHeight = kWatchTopBarHeight,
    super.key,
  });

  final Widget topBar;
  final Widget stage;

  /// The wide rail's fixed head — the live room's chat header carried over:
  /// the archive's name, the maker and the follow, a press opening the
  /// details. It stands above the tab bar on every width the rail takes;
  /// null keeps the tabs at the rail's top.
  final Widget? railHead;

  /// The station's own row under the head — the like, the coin, the save,
  /// the share, the 稍后再看 — the room drawer's own seat between the head
  /// and the tabs. Null leaves the row out.
  final Widget? railActions;

  /// What the page has to say before the wide rail's floors — a failure and
  /// its way back, a notice about the sound or the cut — said once above the
  /// floors rather than on one of them.
  final List<Widget> notices;

  final List<WatchShellTab<T>> tabs;
  final T tab;
  final ValueChanged<T> onTabChanged;

  /// Theatre immersion / window fullscreen: the rail hides and the stage
  /// takes the whole body.
  final bool immersive;
  final bool hideTopBar;

  /// Whether the wide side rail currently stands (folding it keeps the rail
  /// subtree's slot in the Row and gives its width back to the stage).
  final bool railVisible;

  /// The wide side rail's width, held between [kWatchSideRailMin] and
  /// [kWatchSideRailMax].
  final double railWidth;

  final double topBarHeight;

  /// Whether this width is the wide theatre shape for a window body height.
  static bool isWideShape(double width, double height, {bool immersive = false}) =>
      width >= kWatchWideMinWidth && height >= kWatchImmersiveMinHeight && !immersive;

  /// Whether a shape stands the stage alone with its floors behind the
  /// doors: the immersive theatres, a landscape too short to share with a
  /// rail, and a window too narrow for one.
  static bool isShortShape(double width, double height, {bool immersive = false}) =>
      immersive || height < kWatchImmersiveMinHeight || width < kWatchWideMinWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? constraints.maxWidth : 1280.0;
        final h = constraints.maxHeight.isFinite ? constraints.maxHeight : 720.0;
        final isWide = isWideShape(w, h, immersive: immersive);
        final isShort = isShortShape(w, h, immersive: immersive);
        final showRail = isWide && railVisible;
        final barSpace = hideTopBar ? 0.0 : topBarHeight;
        final bodyH = _maxD(0, h - barSpace);
        final sideW = showRail ? _minD(kWatchSideRailMax, _maxD(kWatchSideRailMin, railWidth)) : 0.0;
        // The stage is the whole column under the bar, the live room's
        // theatre: the picture fits itself inside it over its dock, and the
        // room the picture leaves is the stage's own — nothing else stands
        // on that side, on the rail shape and the doors' shape alike.
        final stageH = bodyH;

        return WatchShape(
          wide: isWide,
          short: isShort,
          child: ColoredBox(
            // The page's ground is the app theme's own surface, the live
            // room's windowed page: the rail and the narrow document read on
            // it. The stage paints its own black inside its column — the one
            // place the theme's light or dark never reaches.
            color: DsTheme.colorsOf(context).surface,
            child: Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // The bar rides the stage column's top, the live
                          // room's theatre: the rail beside it stands the
                          // body's whole height, and the window's caption
                          // keys live in the app's own strip above the page.
                          // Locked, the bar folds and the stage takes its
                          // room, the room's own rule.
                          SizedBox(
                            width: double.infinity,
                            height: barSpace,
                            child: Offstage(offstage: hideTopBar, child: topBar),
                          ),
                          SizedBox(width: double.infinity, height: stageH, child: stage),
                        ],
                      ),
                    ),
                    Offstage(
                      offstage: !showRail,
                      child: SizedBox(
                        width: sideW,
                        child: showRail
                            ? _WideRail(
                                head: railHead,
                                actions: railActions,
                                tabs: tabs,
                                tab: tab,
                                onTabChanged: onTabChanged,
                                notices: notices,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The shape a [WatchShell] settled on for its window, published to the
/// widgets it hosts: the stage's build flags and the bar's rail switch read
/// it here rather than re-deriving it from the window's raw size, so none of
/// them disagrees with the layout at a threshold. [short] names the doors'
/// shape — the stage alone, its floors behind the doors — and every shape
/// that is neither wide nor short is simply not built.
final class WatchShape extends InheritedWidget {
  const WatchShape({required this.wide, required this.short, required super.child, super.key});

  /// A reading for a context with no shell above it: the narrow document.
  const WatchShape.fallback({super.key}) : wide = false, short = false, super(child: const SizedBox.shrink());

  /// The shape the nearest [WatchShell] settled on.
  factory WatchShape.of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WatchShape>() ?? const WatchShape.fallback();

  /// The wide theatre: the stage alone on the left, the rail on the right.
  final bool wide;

  /// The doors' shape: the stage fills the body, its floors behind doors —
  /// a landscape too short for the rail, or a window too narrow for one.
  final bool short;

  @override
  bool updateShouldNotify(WatchShape oldWidget) => oldWidget.wide != wide || oldWidget.short != short;
}

final class _WideRail<T> extends StatelessWidget {
  const _WideRail({
    required this.tabs,
    required this.tab,
    required this.onTabChanged,
    this.head,
    this.actions,
    this.notices = const [],
  });

  final List<WatchShellTab<T>> tabs;
  final T tab;
  final ValueChanged<T> onTabChanged;

  /// The rail's fixed head, the live room's chat header carried over — null
  /// keeps the tabs at the rail's top.
  final Widget? head;

  /// The station's own row under the head — null leaves it out.
  final Widget? actions;
  final List<Widget> notices;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final active = tabs.where((candidate) => candidate.value == tab).firstOrNull ?? tabs.firstOrNull;
    return DecoratedBox(
      // The rail on the app theme's own surface, a hairline of the theme's
      // border down its start — the live room's chat column, which this rail
      // is for an archive: the same surface, the same edge, the head, the
      // tabs and their floors below.
      decoration: BoxDecoration(
        color: colors.surface,
        border: BorderDirectional(start: BorderSide(color: colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The head carries its own bottom hairline (the room chat header's
          // own edge); without it the tabs lead as before.
          if (head != null) head! else const SizedBox(height: DsSpace.s4),
          // Said once above the switcher, whichever floor stands in front.
          for (final notice in notices)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: DsSpace.s12, end: DsSpace.s12, top: DsSpace.s8),
              child: notice,
            ),
          // The station's own row between the head and the tabs, the room
          // drawer's own seat.
          ?actions,
          _WatchTabs<T>(tabs: tabs, tab: tab, onTabChanged: onTabChanged, style: kPlayerRailTabsStyle),
          Expanded(child: active == null ? const SizedBox.shrink() : _WatchFloor<T>(active: active)),
        ],
      ),
    );
  }
}

/// The switcher's row, the wide rail's and the narrow document's alike: the
/// names in the tab bar's own rhythm, each with its count where it carries
/// one, the first label, the floors' rows and the block above reading from
/// one inset.
final class _WatchTabs<T> extends StatelessWidget {
  const _WatchTabs({required this.tabs, required this.tab, required this.onTabChanged, required this.style});

  final List<WatchShellTab<T>> tabs;
  final T tab;
  final ValueChanged<T> onTabChanged;
  final DsTabsStyle style;

  @override
  Widget build(BuildContext context) {
    final active = tabs.where((candidate) => candidate.value == tab).firstOrNull ?? tabs.firstOrNull;
    if (active == null) return const SizedBox.shrink();
    return DsTabs<T>(
      value: active.value,
      style: style,
      onChanged: onTabChanged,
      tabs: [
        for (final item in tabs)
          DsTab<T>(
            value: item.value,
            label: Text(item.label),
            count: item.count,
            countSemanticLabel: item.countSemanticLabel,
          ),
      ],
    );
  }
}

/// One rail floor fading in over the last — a crossfade and nothing else, no
/// travel, so a TV's swap is the same pure fade as every other transition
/// there. The stack keeps the plain child's tight constraints: a floor that
/// fills the rail still does while the one before it is on its way out.
final class _WatchFloor<T> extends StatelessWidget {
  const _WatchFloor({required this.active});

  final WatchShellTab<T> active;

  @override
  Widget build(BuildContext context) {
    final motion = PlMotion.of(context);
    return AnimatedSwitcher(
      duration: motion.crossfade,
      reverseDuration: motion.exitOf(motion.crossfade),
      switchInCurve: motion.fadeCurve,
      switchOutCurve: motion.fadeOutCurve,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        fit: StackFit.expand,
        alignment: AlignmentDirectional.topCenter,
        children: [...previousChildren, ?currentChild],
      ),
      child: KeyedSubtree(
        key: ValueKey<T>(active.value),
        child: Builder(builder: (context) => active.builder(context, narrow: false)),
      ),
    );
  }
}

/// The two watch pages' shared shell facts — the side rail's geometry the
/// stage and the shelf negotiate, and the recovery point a failed open
/// offers. Both pages carried their own copy of each; one file keeps the
/// two surfaces reading as one station.

/// The watch pages' side rail: the seam's drag limits and the width a
/// fresh rail takes — the room's own column (360 between 280 and 520).
const double kVodRailMin = 280;
const double kVodRailMax = 520;
const double kVodRailDefault = 360;

/// The least width the stage keeps beside the rail.
const double kVodRailStageFloor = 420;

/// A failure's recovery point on a page or over a fullscreen picture: the
/// danger alert with its retry beside the message on a surface wide enough,
/// moving below the message on a narrow one instead of crowding the alert's
/// row.
final class VodRetryAlert extends StatelessWidget {
  /// The failure's line and its way back.
  const VodRetryAlert({
    required this.title,
    required this.description,
    required this.onRetry,
    this.announce = false,
    super.key,
  });

  /// The failure's own sentence.
  final String title;

  /// What refused, in the viewer's words.
  final String description;

  /// The way back; null leaves the alert without its verb (an alert the
  /// page's own chrome already answers).
  final VoidCallback? onRetry;

  /// Whether live regions announce the failure as it lands.
  final bool announce;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final retry = onRetry == null
          ? null
          : DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: onRetry,
              child: Text(context.t.vod.retry),
            );
      final alert = DsAlert(
        status: DsStatus.danger,
        announce: announce,
        title: Text(title),
        description: Text(description),
        action: retry == null || constraints.maxWidth < LiveWindow.table ? null : retry,
      );
      if (retry == null || constraints.maxWidth >= LiveWindow.table) return alert;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          alert,
          Align(alignment: AlignmentDirectional.centerEnd, child: retry),
        ],
      );
    },
  );
}
