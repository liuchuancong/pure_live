import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/shared/player/layout/playback_layout.dart' show kPlaybackCompactBreakpoint;
import 'package:pure_live/shared/widgets/app_panel.dart';

/// The width a page's side column takes as a fullscreen drawer — the live
/// room's own reading for its chat drawer: a little over two fifths of the
/// picture, never under 280 nor over 372.
double playerRailDrawerWidth(double viewportWidth) =>
    math.min<double>(372, math.max<double>(280, viewportWidth * 0.42));

/// How the rail stands over a window the fullscreen shapes fill — by the
/// window's shape, not by anything the viewer picks.
enum PlayerRailDrawerForm {
  /// A card at the picture's end edge: the wide window's, beside a picture
  /// that keeps most of its width.
  side,

  /// A card across the window under the picture: the tall window's, where
  /// the picture keeps a band of its own shape above it — nothing cropped,
  /// nothing covered.
  stacked,

  /// A card across the window over the picture: the short window's, where a
  /// picture band and the column cannot both stand. The picture keeps playing
  /// underneath, and closing the card brings it back.
  takeover,
}

/// Where the rail stands over a surface: how it stands (), how wide
/// and tall the surface is, and the band the picture keeps above it (zero
/// unless stacked).
typedef PlayerRailDrawerSeat = ({PlayerRailDrawerForm form, double width, double height, double band});

/// The least room the column stands in under a picture band: its head, its
/// action row, its tab strip and one shelf of cards. A window that cannot
/// spare it gets the takeover instead.
const double kPlayerRailStackedFloor = 220;

/// The room a card spanning the window keeps from the window's edges — the
/// sheet's own margin.
const double kPlayerRailSpanMargin = DsSpace.s8;

/// The rail's seat for a surface [width] wide and [height] tall, whose
/// picture stands [pictureHeight] tall at that width and whose dock is
/// [dock] tall.
///
/// A window at least [kPlaybackCompactBreakpoint] wide keeps the side card.
/// Under it the side card's own floor (280) is most of the picture, so the
/// column spans the window instead: under the picture where the window is
/// tall enough to hold both, over it where it is not.
PlayerRailDrawerSeat playerRailDrawerSeat({
  required double width,
  required double height,
  required double pictureHeight,
  required double dock,
}) {
  if (width >= kPlaybackCompactBreakpoint) {
    return (form: PlayerRailDrawerForm.side, width: width, height: height, band: 0);
  }
  final stacked = height - pictureHeight - dock >= kPlayerRailStackedFloor;
  return (
    form: stacked ? PlayerRailDrawerForm.stacked : PlayerRailDrawerForm.takeover,
    width: width,
    height: height,
    band: stacked ? pictureHeight : 0,
  );
}

/// A page's side column — the rail of tabs a wide window shows beside the
/// picture — drawn over a fullscreen picture: the live room's fullscreen
/// chat drawer, carried to the replay pages, so the related shelf, the parts
/// and the comments stay within reach without leaving fullscreen.
///
/// It is content, not chrome: the host places it under its bars in the same
/// stack, where the dock and the strip draw over its foot and its corner, and
/// it stays while the chrome settles away. The card is the app's themed
/// surface — light, dark or custom — the way the room's drawer is, over the
/// picture's own black.
///
/// [PlayerRailDrawer.at] seats it by a window's shape ([playerRailDrawerSeat]):
/// the side card of a wide window, or a card across a small one.
final class PlayerRailDrawer extends StatelessWidget {
  /// A card between [top] and [bottom], [end] in from the surface's end
  /// edge, holding [child]. It is [width] wide, or — where [start] is given
  /// instead — it spans from there to the end edge.
  const PlayerRailDrawer({
    required this.top,
    required this.bottom,
    required this.end,
    required this.child,
    this.width,
    this.start,
    super.key,
  }) : assert(width != null || start != null, 'a drawer is either so wide or spans to its start edge');

  /// The card for [seat] in a surface: the safe area's [insets] and the
  /// [dock]'s height kept clear, the picture's band left above a stacked
  /// card.
  factory PlayerRailDrawer.at({
    required PlayerRailDrawerSeat seat,
    required EdgeInsets insets,
    required double dock,
    required Widget child,
    Key? key,
  }) {
    final span = seat.form != PlayerRailDrawerForm.side;
    final stacked = seat.form == PlayerRailDrawerForm.stacked;
    return PlayerRailDrawer(
      key: key,
      start: span ? insets.left + kPlayerRailSpanMargin : null,
      width: span ? null : playerRailDrawerWidth(seat.width),
      // A stacked card follows the picture, which takes the surface from its
      // very top edge (the system fullscreen's own rule); the others keep the
      // safe area's top clear.
      top: stacked ? seat.band + kPlayerRailSpanMargin : insets.top + DsSpace.s12,
      bottom: insets.bottom + dock + (span ? kPlayerRailSpanMargin : DsSpace.s12),
      end: insets.right + (span ? kPlayerRailSpanMargin : DsSpace.s12),
      child: child,
    );
  }

  /// The surface's top edge to the card's: the safe area, and on a stacked
  /// card the picture's band, kept clear.
  final double top;

  /// The card's foot to the surface's bottom: the dock's own band kept clear.
  final double bottom;

  /// The surface's end edge to the card's.
  final double end;

  /// The surface's start edge to a card that spans the window; null on the
  /// side card.
  final double? start;

  /// The side card's width — [playerRailDrawerWidth] of the surface; null on
  /// a card that spans the window.
  final double? width;

  /// The column itself — the same panel the wide window shows.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return PositionedDirectional(
      top: top,
      bottom: bottom,
      end: end,
      start: start,
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(DsRadii.standard.overlay),
          border: Border.all(color: colors.border),
          boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 8))],
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(DsRadii.standard.overlay), child: child),
      ),
    );
  }
}

/// The same side column as a bottom sheet on a shape held upright — the live
/// room's portrait chat sheet: the official sheet detents let it rest at the
/// compact height, flick up to its full height and drag down to close. The
/// panel itself does not scroll — the tab's own list does — so the sheet
/// gesture is not swallowed on an empty tab.
///
/// The panel is the page's own build's — its verbs and its provider reads
/// belong to the page — so a page hands the sheet a [PlayerRailSheetHost]
/// and, after each of its own rebuilds while the sheet stands, the host a
/// fresh panel: the sheet stays live the way the column beside the picture
/// does.
Future<void> showPlayerRailSheet(
  BuildContext context, {
  required String title,
  required Widget child,
  RouteSettings? routeSettings,
}) {
  return showAppPanel<void>(
    context: context,
    routeSettings: routeSettings,
    detents: const [0.68, 1],
    builder: (sheetContext) => AppPanel(title: Text(title), minChildHeight: 0, scrollable: false, child: child),
  );
}

/// The sheet's seat for a panel the page keeps building: it shows the last
/// panel handed to its state's `show`. A fresh panel takes the old one's place in the
/// same tree shape, so the tab's own State — its scroll, its focus — carries
/// over.
final class PlayerRailSheetHost extends StatefulWidget {
  const PlayerRailSheetHost({required this.child, super.key});

  /// The first panel the sheet shows.
  final Widget child;

  @override
  State<PlayerRailSheetHost> createState() => PlayerRailSheetHostState();
}

final class PlayerRailSheetHostState extends State<PlayerRailSheetHost> {
  late Widget _panel = widget.child;

  /// Shows [panel] in place of the last one; a host already gone ignores it.
  void show(Widget panel) {
    if (!mounted) return;
    setState(() => _panel = panel);
  }

  @override
  Widget build(BuildContext context) => _panel;
}
