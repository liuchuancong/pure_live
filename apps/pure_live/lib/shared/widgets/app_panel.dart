import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/app/windows/windows.dart' show WindowChromeState;
import 'package:pure_live/layouts/desktop/title_bar.dart' show kTitleBarHeight;
import 'package:pure_live/shared/widgets/app_dialog_host.dart' show appDialogHost;

/// The room a sheet's content keeps even when it is a few rows: below it a
/// short sheet reads as a sliver, not a panel.
const double kAppPanelContentFloor = 280;

/// The room above the keyboard under which a panel draws itself compact:
/// the content's floor and a panel's own chrome at full size — its padding,
/// the grabber, the title row and the gaps between them.
const double kAppPanelCompactFrom = 400;

/// The app's panel: the kit's [DsPanel] with a floor under the content. A
/// bottom sheet that hugs its content never drops below [minChildHeight]
/// (pass 0 to keep the kit's hug); content taller than the floor grows the
/// sheet as before, up to the sheet's share of the window. The floor holds
/// for side panels as well — only a [minChildHeight] of 0 drops it.
class AppPanel extends StatelessWidget {
  /// Creates a panel.
  const AppPanel({
    required this.title,
    required this.child,
    super.key,
    this.footer,
    this.showClose,
    this.scrollable = true,
    this.minChildHeight = kAppPanelContentFloor,
    this.semanticLabel,
    this.style,
    this.avoidCaption = true,
    this.bottomClearance = 0,
    this.margin,
  });

  /// The panel's name, shown in the header.
  final Widget title;

  /// The content; scrolls when it does not fit, unless [scrollable] is
  /// false.
  final Widget child;

  /// Actions along the bottom, e.g. a full-width primary button.
  final Widget? footer;

  /// Shows a close button in the header. Defaults to whether the panel can
  /// be dismissed.
  final bool? showClose;

  /// Whether the panel scrolls [child] when it does not fit.
  final bool scrollable;

  /// The least height the content keeps, in pixels; 0 keeps the kit's hug.
  final double minChildHeight;

  /// Names the panel for screen readers. Defaults to the [title]'s text.
  final String? semanticLabel;

  /// Style laid over the theme and defaults.
  final DsPanelStyle? style;

  /// Whether the panel leaves the window caption strip's height above it.
  /// Immersive/fullscreen stages where the strip is hidden pass false.
  final bool avoidCaption;

  /// Extra bottom margin in logical pixels — e.g. a visible player Dock or
  /// mini bar the panel must sit above rather than cover.
  final double bottomClearance;

  /// Explicit outer margin; overrides the default margin when non-null
  /// ([style] still merges last).
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final floored = minChildHeight > 0
        ? ConstrainedBox(
            constraints: BoxConstraints(minHeight: minChildHeight),
            child: child,
          )
        : child;
    // A window that draws its own caption strip keeps the panel below it:
    // the library floats a panel 8px from every edge, and the strip's drag
    // band and window buttons would stand on the panel's top corner. A
    // caller's own style keeps its own margin (its fields win the merge).
    final lifted = margin != null
        ? DsPanelStyle(margin: margin).merge(style)
        : (WindowChromeState.drawsStrip && avoidCaption) || bottomClearance > 0
        ? DsPanelStyle(
            margin: EdgeInsets.fromLTRB(
              DsSpace.s8,
              WindowChromeState.drawsStrip && avoidCaption ? kTitleBarHeight + DsSpace.s8 : DsSpace.s8,
              DsSpace.s8,
              DsSpace.s8 + bottomClearance,
            ),
          ).merge(style)
        : style;
    // Over a keyboard in a short window — a phone held sideways — the room
    // above the keyboard barely holds the panel's own header: the content
    // was squeezed to nothing, and with it the field being typed in. While
    // that lasts the panel draws itself compact, its padding and its gaps
    // halved, and the room it saves goes to the content. The caller's own
    // style keeps its own numbers (its fields win the merge).
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final room = MediaQuery.sizeOf(context).height - keyboard - MediaQuery.paddingOf(context).top;
    final dressed = keyboard > 0 && room < kAppPanelCompactFrom
        ? const DsPanelStyle(
            padding: EdgeInsets.symmetric(horizontal: DsSpace.s20, vertical: DsSpace.s8),
            gap: DsSpace.s8,
          ).merge(lifted)
        : lifted;
    return DsPanel(
      title: title,
      footer: footer,
      showClose: showClose,
      scrollable: scrollable,
      semanticLabel: semanticLabel,
      style: dressed,
      child: floored,
    );
  }
}

/// Shows a panel built by [builder] (usually an [AppPanel]): from the end
/// edge on wide screens and from the bottom on narrow ones. Escape, the
/// close button, a tap on the scrim, system back and dragging a bottom
/// sheet down close it when [dismissible].
Future<T?> showAppPanel<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  DsPanelPresentation presentation = DsPanelPresentation.auto,
  bool dismissible = true,
  List<double>? detents,
  double? initialDetent,
  DsScrim scrim = DsScrim.dim,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
}) {
  // The TV window's host takes the panel first, the dialog seam's own
  // rule; off that shape the plain sheet stands. The presentation rides
  // along: the host must frame the panel as a panel, not as a dialog —
  // a bare DsPanel outside a panel frame is its content only.
  final host = appDialogHost;
  if (host != null) {
    final taken = host<T>(context, builder, dismissible: dismissible, panel: presentation);
    if (taken != null) return taken;
  }
  return showDsPanel<T>(
    context: context,
    builder: builder,
    presentation: presentation,
    dismissible: dismissible,
    detents: detents,
    initialDetent: initialDetent,
    scrim: scrim,
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
  );
}
