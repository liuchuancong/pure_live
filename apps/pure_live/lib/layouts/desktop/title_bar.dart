import 'dart:async' show unawaited;

// Every import stays on one line with no `show` clause: the save-time
// import organizer used to tear wrapped imports apart, so nothing here
// may wrap. Do not add a wrapped import to this file.
import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/shared.dart';

/// The height of the title bar: the drag band and the caption row. Kept short
/// so the window chrome reads as a slim strip on every page, not a tall band.
const double kTitleBarHeight = 36;

/// The strip above every route: at its left corner the app icon that
/// hovers into the sidebar toggle, the back and forward arrows, then the
/// drag band and the caption controls. The corner tooltips open downward
/// — the window's top edge clips anything above.
final class WindowTitleBar extends ConsumerWidget {
  /// The strip over [onToggleSidebar], [onBack], [onForward] and the
  /// window's own controls.
  const WindowTitleBar({
    required this.expanded,
    required this.onToggleSidebar,
    required this.canBack,
    required this.canForward,
    required this.onBack,
    required this.onForward,
    super.key,
  });

  /// Whether the sidebar is out, for the toggle's hovered icon.
  final bool expanded;

  /// Fired when the toggle is pressed.
  final VoidCallback onToggleSidebar;

  /// Whether the back arrow may move.
  final bool canBack;

  /// Whether the forward arrow may move.
  final bool canForward;

  /// Fired when the back arrow is pressed.
  final VoidCallback onBack;

  /// Fired when the forward arrow is pressed.
  final VoidCallback onForward;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final host = ref.watch(desktopWindowHostProvider);
    final mac = DsTheme.of(context).platform == TargetPlatform.macOS;
    final wallpaper = BackgroundActiveScope.isActiveOf(context);
    return ColoredBox(
      color: wallpaper ? colors.surface.withValues(alpha: 0.86) : colors.surface,
      child: SizedBox(
        height: kTitleBarHeight,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // A narrow window keeps its drag band: the trail arrows give way
            // first, the toggle and the caption never do.
            final trail = constraints.maxWidth >= LiveWindow.form;
            return Row(
              children: [
                if (WindowChromeState.insetTrafficLights)
                  const SizedBox(width: WindowChromeState.trafficLightInsetWidth),
                _SidebarToggleButton(expanded: expanded, onPressed: onToggleSidebar),
                if (trail) ...[
                  DsTooltip(
                    excludeFromSemantics: true,
                    message: t.common.back,
                    side: DsSide.bottom,
                    child: WindowCaptionButton(
                      semanticLabel: t.common.back,
                      icon: DsIcons.arrowLeft,
                      size: kTitleBarHeight,
                      enabled: canBack,
                      onPressed: onBack,
                    ),
                  ),
                  DsTooltip(
                    excludeFromSemantics: true,
                    message: t.common.forward,
                    side: DsSide.bottom,
                    child: WindowCaptionButton(
                      semanticLabel: t.common.forward,
                      icon: DsIcons.arrowRight,
                      size: kTitleBarHeight,
                      enabled: canForward,
                      onPressed: onForward,
                    ),
                  ),
                ],
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (_) => host.startDragging(),
                    onDoubleTap: host.toggleMaximize,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 8),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          t.common.appTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DsTheme.of(context).typography.small
                              .copyWith(color: colors.text, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
                ChromeIconButton(
                  icon: DsIcons.appWindow,
                  semanticLabel: t.common.newWindow,
                  tooltip: t.common.newWindow,
                  shortcut: mac ? '⌘N' : 'Ctrl+N',
                  size: kTitleBarHeight,
                  onPressed: () => unawaited(openAppWindow(context)),
                ),
                const ThemeModeToggle(size: kTitleBarHeight),
                if (WindowChromeState.drawsCaptionControls) ...[
                  Container(
                    width: 1,
                    height: 20,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    color: colors.border,
                  ),
                  const WindowCaptionControls(height: kTitleBarHeight),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The window strip above a page that sits outside the shell — a settings
/// subpage, a room, a pushed screen. Those routes replace the shell, so no
/// layout draws the window's own chrome; without this strip a self-drawn
/// window would lose its drag band and its caption controls. The decision
/// is the window's, not the layout's: a narrow desktop window gets the same
/// strip as a wide one, and the OS caption keeps its place everywhere else.
final class WindowChromeFrame extends StatelessWidget {
  /// Wraps a route's [child] in the window strip when the app draws it.
  const WindowChromeFrame({required this.child, this.enabled = true, this.title, super.key});

  /// The route's screen.
  final Widget child;

  /// Whether this route wants the strip. Immersive player modes that fill
  /// the window hide it; every ordinary route keeps it.
  final bool enabled;

  /// The page's own title beside the app name (a room's title in its caption).
  final String? title;

  @override
  Widget build(BuildContext context) {
    if (!WindowChromeState.drawsStrip) return PageSurface(child: child);
    // The strip swaps for an empty slot rather than going away: keeping the
    // Column shape steady means a player route moving in or out of an
    // immersive mode keeps its element depth (and, with the player's own
    // key, its video texture) instead of remounting mid-transition. An
    // immersive room still fills the whole window — the slot is zero high.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (enabled) WindowCaptionBar(title: title) else const SizedBox.shrink(),
        Expanded(child: PageSurface(child: child)),
      ],
    );
  }
}

/// The minimal caption strip for a route outside the shell: the drag band,
/// the app's name, the theme switch and the window's own controls. The
/// route's app bar already carries its back and its title, so this strip
/// does not repeat the sidebar toggle, the trail or the search.
final class WindowCaptionBar extends ConsumerWidget {
  /// A caption strip.
  const WindowCaptionBar({this.title, super.key});

  /// The page's own title beside the app name; null keeps the app name alone.
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final host = ref.watch(desktopWindowHostProvider);
    final wallpaper = BackgroundActiveScope.isActiveOf(context);
    final pageTitle = title?.trim() ?? '';
    final caption = pageTitle.isEmpty
        ? t.common.appTitle
        : t.common.windowCaption(name: pageTitle, app: t.common.appTitle);
    return ColoredBox(
      color: wallpaper ? colors.surface.withValues(alpha: 0.86) : colors.surface,
      child: SizedBox(
        height: kTitleBarHeight,
        child: Row(
          children: [
            if (WindowChromeState.insetTrafficLights)
              const SizedBox(width: WindowChromeState.trafficLightInsetWidth),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (_) => host.startDragging(),
                onDoubleTap: host.toggleMaximize,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DsTheme.of(context).typography.small
                          .copyWith(color: colors.text, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ),
            const ThemeModeToggle(size: kTitleBarHeight),
            if (WindowChromeState.drawsCaptionControls) ...[
              Container(width: 1, height: 20, margin: const EdgeInsets.symmetric(horizontal: 4), color: colors.border),
              const WindowCaptionControls(height: kTitleBarHeight),
            ],
          ],
        ),
      ),
    );
  }
}

/// The title bar's left corner: the app icon at rest, the sidebar toggle's
/// icon on hover — the state it leads to, collapsed or expanded — with the
/// localized tooltip and the shortcut under the pointer.
final class _SidebarToggleButton extends ConsumerWidget {
  const _SidebarToggleButton({required this.expanded, required this.onPressed});

  final bool expanded;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final mac = DsTheme.of(context).platform == TargetPlatform.macOS;
    return DsTooltip(
      excludeFromSemantics: true,
      message: t.common.toggleSidebar,
      shortcut: mac ? '⌘B' : 'Ctrl+B',
      side: DsSide.bottom,
      child: SizedBox(
        width: kTitleBarHeight,
        height: kTitleBarHeight,
        child: DsPressable(
          semanticLabel: t.common.toggleSidebar,
          onPressed: onPressed,
          builder: (context, states, _) {
            final hovered = states.contains(WidgetState.hovered);
            final pressed = states.contains(WidgetState.pressed);
            // Keyboard/TV focus lights like hover: the pressable draws nothing
            // itself, so focus would otherwise be invisible on this corner.
            final lit = hovered || states.contains(WidgetState.focused);
            final background = pressed
                ? colors.press
                : lit
                ? colors.hover
                : null;
            return Padding(
              padding: const EdgeInsets.all(DsSpace.s4),
              child: DecoratedBox(
                decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(6)),
                child: Center(
                  child: DsIcon(
                    hovered ? (expanded ? DsIcons.panelLeftClose : DsIcons.panelLeftOpen) : DsIcons.tv,
                    size: 16,
                    color: colors.text,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
