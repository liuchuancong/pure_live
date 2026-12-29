import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pure_live/app/navigation/shell_navigation.dart';
import 'package:pure_live/app/providers/providers.dart';
import 'package:pure_live/app/theme/widgets/theme_mode_toggle.dart' show ThemeModeToggle;
import 'package:pure_live/app/windows/chrome/window_chrome.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/desktop/title_bar.dart' show WindowChromeFrame;
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/shared/shared.dart';

/// The single chrome around a page pushed above the shell (search, uploader,
/// album, artist, series detail, downloads detail).
///
/// Owns one bar — never stacked above another `WindowCaptionBar`: on Windows
/// and Linux the bar's right end holds `RouteCaptionTail` at the exact top
/// edge (`y = 0..height`), on macOS the left end leaves the 78 px traffic-light
/// band, and the middle is the one drag band. Publishes `PageLayoutScope`
/// measured from the body's real laid-out width and supplies `PageSurface`
/// (which is idempotent).
///
/// Pages hosted here must not draw a second back header of their own.
final class ModuleRouteChrome extends ConsumerWidget {
  const ModuleRouteChrome({
    required this.child,
    this.module,
    this.navItem,
    this.title,
    this.breadcrumb,
    this.actions = const [],
    this.onBack,
    this.dark = false,
    this.showBack = true,
    this.height,
    super.key,
  });

  /// The page body below the chrome's bar.
  final Widget child;

  /// Module and menu entry to land on when the route has nothing to pop
  /// (cold-start deep link). Defaults to the selected module.
  final AppModule? module;
  final NavigationItem? navItem;

  /// Plain title when [breadcrumb] is not given.
  final String? title;

  /// Rich breadcrumb (icons per level); wins over [title].
  final Widget? breadcrumb;

  /// Page-level trailing verbs (kept few and compact).
  final List<Widget> actions;

  /// Overrides the default back (`canPop ? pop : openModuleLanding`). Local
  /// back ladders (close panel, exit multi-select) plug in here.
  final VoidCallback? onBack;

  /// Dark stage styling (`#181B1E` bar, white ink) for bars over media.
  final bool dark;

  final bool showBack;

  /// Bar height; defaults to 44 on a desktop strip, 48 on mobile.
  final double? height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final isDesktopStrip = WindowChromeState.drawsStrip;
    final barHeight = height ?? (isDesktopStrip ? 44.0 : 48.0);
    final background = dark ? OnVideoColors.solidBar : colors.surface;
    final ink = dark ? OnVideoColors.foreground : colors.text;

    void back() {
      final local = onBack;
      if (local != null) {
        local();
        return;
      }
      popPageOrOpenModule(
        context,
        ref,
        fallbackModule: module ?? ref.read(selectedModuleProvider),
        fallbackItem: navItem,
      );
    }

    final header = ColoredBox(
      color: background,
      child: SizedBox(
        height: barHeight,
        child: Row(
          children: [
            if (WindowChromeState.insetTrafficLights) const SizedBox(width: WindowChromeState.trafficLightInsetWidth),
            if (showBack) ...[
              Center(
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.common.back,
                  onPressed: back,
                  icon: DsIcon(DsIcons.arrowLeft, size: 18, color: ink),
                ),
              ),
              const SizedBox(width: DsSpace.s4),
            ],
            Expanded(
              child: WindowDragArea(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child:
                      breadcrumb ??
                      Text(
                        title ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.title.copyWith(color: ink, fontSize: 15),
                      ),
                ),
              ),
            ),
            for (final action in actions)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: DsSpace.s8),
                child: action,
              ),
            if (!isDesktopStrip && actions.isNotEmpty) const SizedBox(width: DsSpace.s8),
            if (isDesktopStrip) ...[
              // The theme switch the shell's strip and the caption bar both
              // carry: a page pushed over the shell owns the window's bar
              // here, so the switch rides this bar or it is gone for the
              // whole page.
              ThemeModeToggle(size: barHeight, iconSize: 16),
              RouteCaptionTail(height: barHeight, ink: dark ? OnVideoColors.foreground : null),
            ],
          ],
        ),
      ),
    );

    final body = SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final windowWidth = MediaQuery.sizeOf(context).width;
          final areaWidth = constraints.maxWidth.isFinite ? constraints.maxWidth : windowWidth;
          final layout = PageLayoutFacts.resolve(areaWidth: areaWidth, windowWidth: windowWidth);
          return PageLayoutScope(layout: layout, child: child);
        },
      ),
    );

    final scaffold = Scaffold(
      backgroundColor: dark ? OnVideoColors.ground : (colors.canvas),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isDesktopStrip) header else SafeArea(bottom: false, child: header),
          Expanded(child: body),
        ],
      ),
    );

    final shortcuts = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): back,
        const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): back,
      },
      child: scaffold,
    );

    // On a desktop strip this chrome owns the window's bar, so the outer
    // strip stays fixed and disabled. Mobile has no WindowCaptionBar in the
    // frame and WindowChromeFrame supplies PageSurface once.
    return WindowChromeFrame(enabled: false, child: shortcuts);
  }
}

/// The shared 44 px dark top bar for self-chrome media stages (LX music,
/// BiliMusic, VOD theater, Huya player, Hongguo player).
///
/// Carries the macOS traffic-light inset, a single drag band in the middle,
/// and `RouteCaptionTail` flush at `y = 0..height` when not fullscreen —
/// both [showCaptionControls] to switch off where the app's own caption
/// strip stands above the page and already carries them.
final class StageTopBar extends StatelessWidget {
  const StageTopBar({
    this.onBack,
    this.title,
    this.leading = const [],
    this.actions = const [],
    this.fullscreen = false,
    this.showCaptionControls = true,
    this.height = 44,
    this.backgroundColor = OnVideoColors.solidBar,
    super.key,
  });

  final VoidCallback? onBack;
  final Widget? title;
  final List<Widget> leading;
  final List<Widget> actions;
  final bool fullscreen;

  /// Whether the bar carries the window's caption keys (`RouteCaptionTail`)
  /// and the macOS traffic-light inset. False where the app's own caption
  /// strip stands above the page and already carries both — a page laid out
  /// like the live room's theatre, whose dark bar rides the stage column
  /// alone under the strip.
  final bool showCaptionControls;
  final double height;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return ColoredBox(
      color: backgroundColor,
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            if (showCaptionControls && WindowChromeState.insetTrafficLights)
              const SizedBox(width: WindowChromeState.trafficLightInsetWidth),
            if (onBack != null) ...[
              Center(
                child: WindowCaptionButton(
                  semanticLabel: t.common.back,
                  icon: DsIcons.arrowLeft,
                  size: height,
                  ink: OnVideoColors.foreground,
                  onPressed: onBack!,
                ),
              ),
              const SizedBox(width: DsSpace.s4),
            ],
            ...leading,
            Expanded(
              child: WindowDragArea(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: DsSpace.s8),
                    child: DefaultTextStyle.merge(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: OnVideoColors.foreground,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      child: title ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
            ...actions,
            if (showCaptionControls && !fullscreen) RouteCaptionTail(height: height, ink: OnVideoColors.foreground),
          ],
        ),
      ),
    );
  }
}
