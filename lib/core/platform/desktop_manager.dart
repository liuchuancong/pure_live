import 'dart:io';
import 'dart:ui';
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:pure_live/core/index.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';
import 'package:pure_live/core/storage/hive_pref_util.dart';
import 'package:pure_live/core/platform/platform_utils.dart';
import 'package:pure_live/core/platform/desktop_exit_port.dart';
import 'package:pure_live/core/platform/share_command_codec.dart';
import 'package:pure_live/core/platform/desktop_tray_service.dart';
import 'package:pure_live/core/config/window_size_controller.dart';
import 'package:pure_live/core/platform/share_command_handler.dart';
import 'package:pure_live/core/widgets/share_command_import_dialog.dart';
import 'package:pure_live/domains/live/domain/global_player_service.dart';
import 'package:pure_live/core/player/presentation/windows_pip_driver.dart';

class DesktopTrayMenuCoordinator {
  Future<void>? _activeTransaction;

  Future<void> show({required Future<void> Function() refresh, required Future<void> Function() open}) {
    final activeTransaction = _activeTransaction;
    if (activeTransaction != null) return activeTransaction;

    late final Future<void> transaction;
    transaction = _run(refresh, open).whenComplete(() {
      if (identical(_activeTransaction, transaction)) _activeTransaction = null;
    });
    _activeTransaction = transaction;
    return transaction;
  }

  Future<void> _run(Future<void> Function() refresh, Future<void> Function() open) async {
    await refresh();
    await open();
  }
}

class DesktopManager {
  static State? _currentState;
  static final DesktopTrayMenuCoordinator _trayMenuCoordinator = DesktopTrayMenuCoordinator();

  static Future<void> initialize() async {
    if (!PlatformUtils.isDesktop) return;

    try {
      await windowManager.ensureInitialized();
      await Window.initialize();

      final storedSize = SettingsService.to.window.storedSize;

      final WindowOptions windowOptions = WindowOptions(
        size: storedSize,
        minimumSize: const Size(WindowSizeController.minWindowWidth, WindowSizeController.minWindowHeight),
        center: true,
        backgroundColor: Colors.transparent,
        skipTaskbar: false,
        titleBarStyle: TitleBarStyle.hidden,
      );

      await windowManager.waitUntilReadyToShow(windowOptions, () async {
        await windowManager.setPreventClose(true);

        await windowManager.setBackgroundColor(Colors.transparent);

        if (Platform.isWindows) {
          await windowManager.setResizable(true);
        }

        await windowManager.show();
        await windowManager.focus();

        if (Platform.isWindows) {
          await Window.setEffect(
            effect: WindowEffect.mica,
            dark: PlatformDispatcher.instance.platformBrightness == Brightness.dark,
          );
        }

        if (Platform.isMacOS) {
          await Window.setEffect(
            effect: WindowEffect.hudWindow,
            dark: PlatformDispatcher.instance.platformBrightness == Brightness.dark,
          );

          Window.setBlurViewState(MacOSBlurViewState.active);
        }
      });

      await _initTray();
    } catch (e) {
      debugPrint('桌面端初始化失败: $e');
    }
  }

  static void initializeListeners(State state) {
    if (!PlatformUtils.isDesktop) return;

    _currentState = state;

    if (state is WindowListener) {
      windowManager.addListener(state as WindowListener);
    }
  }

  static void disposeListeners() {
    if (!PlatformUtils.isDesktop || _currentState == null) return;

    if (_currentState is WindowListener) {
      windowManager.removeListener(_currentState as WindowListener);
    }

    _currentState = null;
  }

  static Widget buildWithTitleBar(Widget? child) {
    final content = child ?? const SizedBox.shrink();
    if (!PlatformUtils.isWindows) {
      return content;
    }
    return Overlay(
      initialEntries: [
        OverlayEntry(
          builder: (_) => Obx(() {
            final fullscreen = GlobalPlayerService.instance.player.isSystemFullscreen.value;
            // The window's own shape, not one player's report: the live facade
            // knows only about the live room, so a recording in PiP left the
            // chrome painted over the compact picture.
            final pipMode = windowsPipActive.value;
            if (fullscreen && !pipMode) {
              return Stack(
                children: [
                  Positioned.fill(child: content),
                  const Positioned(top: 0, right: 0, child: FullscreenWindowControls()),
                ],
              );
            }
            return Column(
              children: [
                if (!fullscreen && !pipMode) const CustomTitleBar(),
                Expanded(child: content),
              ],
            );
          }),
        ),
      ],
    );
  }

  static Future<void> _initTray() async {
    if (!PlatformUtils.isDesktop) return;

    try {
      DesktopTrayService.initialize(
        onClick: handleTrayIconClick,
        onRightClick: handleTrayRightClick,
        onWindowAction: () async {
          final isVisible = await windowManager.isVisible();
          await handleTrayMenuClick(isVisible ? 'hide_window' : 'show_window');
        },
        onExit: () => handleTrayMenuClick('exit_app'),
      );
    } catch (e) {
      debugPrint('系统托盘初始化失败: $e');
    }
  }

  static Future<void> updateTray() async {
    if (!PlatformUtils.isDesktop) return;

    try {
      final useChineseFallback = PlatformDispatcher.instance.locale.languageCode == 'zh';
      final isVisible = await windowManager.isVisible();
      DesktopTrayService.update(
        tooltip: i18nOr('app_name', useChineseFallback ? '纯粹直播' : 'PureLive'),
        windowLabel: isVisible
            ? i18nOr('hide_window', useChineseFallback ? '隐藏窗口' : 'Hide Window')
            : i18nOr('show_window', useChineseFallback ? '显示窗口' : 'Show Window'),
        exitLabel: i18nOr('exit_app', useChineseFallback ? '退出应用' : 'Exit'),
      );
    } catch (e) {
      debugPrint('${i18n("tray_update_failed")}: $e');
    }
  }

  static Future<void> updateTrayWhenLocalized() async {
    // The first frame can be scheduled while the asset delegate is still
    // decoding JSON. Wait briefly so the first visible tray menu already uses
    // the selected application language.
    for (var attempt = 0; attempt < 40 && !i18nExists('app_name'); attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    await updateTray();
  }

  static Future<void> handleTrayMenuClick(String action) async {
    if (!PlatformUtils.isDesktop) return;

    try {
      switch (action) {
        case 'show_window':
          await showWindow();
          break;

        case 'hide_window':
          await hideWindow();
          break;

        case 'exit_app':
          await DesktopExitPort.requestExit();
          break;
      }
    } catch (e) {
      debugPrint('托盘菜单处理失败: $e');
    }
  }

  static Future<void> handleWindowClose() async {
    if (!PlatformUtils.isDesktop) return;

    await DesktopExitPort.requestExitDialog();
  }

  static Future<void> handleTrayIconClick() async {
    if (!PlatformUtils.isDesktop) return;

    try {
      final isVisible = await windowManager.isVisible();

      if (isVisible) {
        await windowManager.focus();
      } else {
        await windowManager.show();
        await windowManager.focus();
        await windowManager.setSkipTaskbar(false);
      }
    } catch (e) {
      debugPrint('托盘图标点击处理失败: $e');
    }
  }

  static Future<void> handleTrayRightClick() async {
    if (!PlatformUtils.isDesktop) return;

    try {
      await _trayMenuCoordinator.show(refresh: updateTray, open: () async => DesktopTrayService.openContextMenu());
    } catch (e) {
      debugPrint('托盘右键点击处理失败: $e');
    }
  }

  static Future<void> hideWindow() async {
    if (!PlatformUtils.isDesktop) return;

    try {
      await windowManager.hide();
    } catch (e) {
      debugPrint('隐藏窗口失败: $e');
    }
  }

  static Future<void> showWindow() async {
    if (!PlatformUtils.isDesktop) return;

    try {
      await windowManager.show();
      await windowManager.focus();
    } catch (e) {
      debugPrint('显示窗口失败: $e');
    }
  }
}

/// Height of the band macOS keeps for the native close/minimise/zoom buttons.
///
/// The window runs with a hidden title bar, so page content is laid out from
/// the very top edge and nothing else reserves that space: a header or a back
/// button placed at `top: 0` ends up underneath the traffic lights.
const double kMacosTrafficLightInset = 28;

/// Raises the top padding every page sees on macOS so headers clear the native
/// traffic lights. Fullscreen hides the traffic lights, so the inset collapses
/// there instead of leaving a dead band above the picture.
class MacosTrafficLightInset extends StatelessWidget {
  const MacosTrafficLightInset({super.key, required this.child, this.fullscreen});

  final Widget child;

  /// Overrides the fullscreen state the inset keys off. Production reads the
  /// live player, tests pin the state instead of standing up the whole player.
  final bool? fullscreen;

  @override
  Widget build(BuildContext context) {
    final override = fullscreen;
    if (override != null) {
      return _withInset(context, override);
    }
    return Obx(() => _withInset(context, GlobalPlayerService.instance.player.isSystemFullscreen.value));
  }

  Widget _withInset(BuildContext context, bool fullscreen) {
    final inset = fullscreen ? 0.0 : kMacosTrafficLightInset;
    final padding = MediaQuery.paddingOf(context);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(padding: padding.copyWith(top: padding.top < inset ? inset : padding.top)),
      child: child,
    );
  }
}

class CustomTitleBar extends StatelessWidget {
  const CustomTitleBar({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final LinearGradient bgGradient = isDark
        ? const LinearGradient(
            colors: [Color(0xFF0D1B2A), Color(0xFF1B263B), Color(0xFF141E27)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : const LinearGradient(
            colors: [Color(0xFFE8FAFC), Color(0xFFC8F1F5), Color(0xFF9BE7F0)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

    return Obx(() {
      final isFullscreen = GlobalPlayerService.instance.player.isWindowFullscreen.value;
      // With a wallpaper behind it, the title bar keeps a translucent wash of
      // the colour it would otherwise paint: the picture reaches the top edge of
      // the window while the app name and the window controls stay readable over
      // any artwork.
      final Color titleBarColor = isFullscreen || isDark ? Colors.black : theme.scaffoldBackgroundColor;
      final bool wallpaperBehind = !isFullscreen && AppCanvasScope.ownedByBackgroundOf(context);
      final bgColor = wallpaperBehind ? titleBarColor.withValues(alpha: kWallpaperSurfaceOpacity) : titleBarColor;
      final iconColor = isFullscreen || isDark ? Colors.white.withValues(alpha: 0.75) : Colors.black;
      final currentRoute = RouteObserverController.to.currentRoute.value;
      final currentRouteIskSplash = currentRoute == RoutePath.kSplash;
      final currentSize = SettingsService.to.window.windowSize.value;
      final showSizeText = SettingsService.to.window.isTracking.value;
      // Styles come from the theme captured above, not from `AppTextStyles`:
      // that resolves through the app-wide context, which is momentarily
      // inactive while a route is replaced - and this Obx rebuilds from a
      // microtask, so it can land in exactly that window.
      final appNameStyle = (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
        fontSize: SettingsService.to.font.fontSizeBodyMedium.v,
        fontWeight: FontWeight.w600,
        color: iconColor,
        decoration: TextDecoration.none,
      );
      final sizeTextStyle = (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
        fontSize: SettingsService.to.font.fontSizeBodySmall.v,
        color: iconColor.withValues(alpha: 0.6),
      );

      return Container(
        height: 32,
        decoration: BoxDecoration(
          gradient: currentRouteIskSplash ? bgGradient : null,
          color: currentRouteIskSplash ? null : bgColor,
        ),
        child: Row(
          children: [
            Expanded(
              child: DragToMoveArea(
                child: Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.only(left: 12),
                  child: isFullscreen
                      ? null
                      : TitleBarProjectLink(
                          semanticLabel: i18nOr('project_page', 'Project Homepage'),
                          failureMessage: i18nOr(
                            'external_browser_not_opened',
                            'The system browser did not open. Check the default browser settings.',
                          ),
                          appName: i18nOr('app_name', 'PureLive'),
                          appNameStyle: appNameStyle,
                          sizeTextStyle: sizeTextStyle,
                          projectUri: Uri.parse(VersionUtil.projectUrl),
                          iconColor: iconColor,
                          hoverColor: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : theme.colorScheme.primary.withValues(alpha: 0.08),
                          currentSize: currentSize,
                          showSizeText: showSizeText,
                        ),
                ),
              ),
            ),

            /// Window Buttons
            Row(
              children: [
                WindowControlButton(
                  semanticLabel: i18nOr('window_minimize', 'Minimize window'),
                  failureMessage: i18nOr('window_close_action_failed', 'The window action failed. Try again.'),
                  icon: Icons.remove,
                  iconColor: iconColor,
                  hoverColor: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : theme.colorScheme.primary.withValues(alpha: 0.08),
                  onPressed: () async {
                    await windowManager.minimize();
                  },
                ),
                WindowControlButton(
                  semanticLabel: i18nOr('window_maximize_restore', 'Maximize or restore window'),
                  failureMessage: i18nOr('window_close_action_failed', 'The window action failed. Try again.'),
                  icon: Icons.crop_square,
                  iconColor: iconColor,
                  hoverColor: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : theme.colorScheme.primary.withValues(alpha: 0.08),
                  onPressed: () async {
                    if (await windowManager.isMaximized()) {
                      await windowManager.restore();
                    } else {
                      await windowManager.maximize();
                    }
                  },
                ),
                WindowControlButton(
                  semanticLabel: i18nOr('window_close', 'Close window'),
                  failureMessage: i18nOr('window_close_action_failed', 'The window action failed. Try again.'),
                  icon: Icons.close,
                  iconColor: iconColor,
                  hoverIconColor: Colors.white,
                  hoverColor: const Color(0xFFE81123),
                  isClose: true,
                  onPressed: () async {
                    await DesktopManager.handleWindowClose();
                  },
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

class FullscreenWindowControls extends StatelessWidget {
  const FullscreenWindowControls({super.key});

  @override
  Widget build(BuildContext context) {
    const iconColor = Colors.white;
    return Container(
      color: Colors.black.withValues(alpha: 0.35),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          WindowControlButton(
            semanticLabel: i18nOr('window_minimize', 'Minimize window'),
            failureMessage: i18nOr('window_close_action_failed', 'The window action failed. Try again.'),
            icon: Icons.remove,
            iconColor: iconColor,
            hoverColor: Colors.white.withValues(alpha: 0.12),
            onPressed: () async {
              await windowManager.minimize();
            },
          ),
          WindowControlButton(
            semanticLabel: i18nOr('window_close', 'Close window'),
            failureMessage: i18nOr('window_close_action_failed', 'The window action failed. Try again.'),
            icon: Icons.close,
            iconColor: iconColor,
            hoverIconColor: Colors.white,
            hoverColor: const Color(0xFFE81123),
            isClose: true,
            onPressed: () async {
              await DesktopManager.handleWindowClose();
            },
          ),
        ],
      ),
    );
  }
}

class TitleBarProjectLink extends StatefulWidget {
  final String semanticLabel;
  final String failureMessage;
  final String appName;
  final TextStyle appNameStyle;
  final TextStyle sizeTextStyle;
  final Uri projectUri;
  final Color iconColor;
  final Color hoverColor;
  final Size currentSize;
  final bool showSizeText;
  final Future<bool> Function(Uri uri)? openExternalUrl;

  const TitleBarProjectLink({
    super.key,
    required this.semanticLabel,
    required this.failureMessage,
    required this.appName,
    required this.appNameStyle,
    required this.sizeTextStyle,
    required this.projectUri,
    required this.iconColor,
    required this.hoverColor,
    required this.currentSize,
    required this.showSizeText,
    this.openExternalUrl,
  });

  @override
  State<TitleBarProjectLink> createState() => _TitleBarProjectLinkState();
}

class _TitleBarProjectLinkState extends State<TitleBarProjectLink> {
  bool _busy = false;
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  Future<void> _openProject() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final opened =
          await (widget.openExternalUrl?.call(widget.projectUri) ??
              launchUrl(widget.projectUri, mode: LaunchMode.externalApplication));
      if (!opened) {
        debugPrint('Desktop project link was not accepted by the external browser.');
        _showFailure();
      }
    } catch (error, stackTrace) {
      debugPrint('Desktop project link failed: $error\n$stackTrace');
      _showFailure();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showFailure() {
    if (mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(widget.failureMessage)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _hovered || _pressed || _focused;
    return Semantics(
      link: true,
      enabled: !_busy,
      label: widget.semanticLabel,
      excludeSemantics: true,
      // MaterialApp.builder places the custom title bar beside the Navigator,
      // outside its Overlay. Tooltip requires an Overlay at build time and
      // otherwise raises a visible Flutter exception before any hover.
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          excludeFromSemantics: true,
          onTap: _busy ? null : () => unawaited(_openProject()),
          onHover: (value) => setState(() => _hovered = value),
          onHighlightChanged: (value) => setState(() => _pressed = value),
          onFocusChange: (value) => setState(() => _focused = value),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          child: AnimatedContainer(
            height: 32,
            duration: const Duration(milliseconds: 80),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: active ? widget.hoverColor : Colors.transparent,
              border: _focused ? Border.all(color: widget.iconColor.withValues(alpha: 0.8)) : null,
            ),
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/icons/icon.png', width: 16, height: 16),
                  const SizedBox(width: 6),
                  Text(widget.appName, maxLines: 1, style: widget.appNameStyle),
                  if (widget.showSizeText) ...[
                    const SizedBox(width: 6),
                    Text(
                      '[${widget.currentSize.width.toInt()} × ${widget.currentSize.height.toInt()}]',
                      maxLines: 1,
                      style: widget.sizeTextStyle,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WindowControlButton extends StatefulWidget {
  final Future<void> Function() onPressed;
  final String semanticLabel;
  final String failureMessage;
  final IconData icon;

  final Color hoverColor;
  final Color iconColor;

  final Color? hoverIconColor;

  final bool isClose;

  const WindowControlButton({
    super.key,
    required this.onPressed,
    required this.semanticLabel,
    required this.failureMessage,
    required this.icon,
    required this.hoverColor,
    required this.iconColor,
    this.hoverIconColor,
    this.isClose = false,
  });

  @override
  State<WindowControlButton> createState() => _WindowControlButtonState();
}

class _WindowControlButtonState extends State<WindowControlButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;
  bool _busy = false;

  Future<void> _runAction() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onPressed();
    } catch (error, stackTrace) {
      debugPrint('Desktop window control failed (${widget.semanticLabel}): $error\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(widget.failureMessage)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _hovered || _pressed || _focused;
    final activeIconColor = widget.hoverIconColor ?? widget.iconColor;
    return Semantics(
      button: true,
      enabled: !_busy,
      label: widget.semanticLabel,
      excludeSemantics: true,
      // The title bar is built outside Navigator's Overlay; keep the
      // accessible action label and hover/focus affordance without Tooltip.
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          excludeFromSemantics: true,
          onTap: _busy ? null : () => unawaited(_runAction()),
          onHover: (value) => setState(() => _hovered = value),
          onHighlightChanged: (value) => setState(() => _pressed = value),
          onFocusChange: (value) => setState(() => _focused = value),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          child: AnimatedContainer(
            width: 46,
            height: 32,
            duration: const Duration(milliseconds: 80),
            decoration: BoxDecoration(
              color: active ? widget.hoverColor : Colors.transparent,
              border: _focused ? Border.all(color: activeIconColor.withValues(alpha: 0.8)) : null,
            ),
            alignment: Alignment.center,
            child: Icon(widget.icon, size: 16, color: active ? activeIconColor : widget.iconColor),
          ),
        ),
      ),
    );
  }
}

mixin DesktopWindowMixin<T extends StatefulWidget> on State<T> implements WindowListener, WidgetsBindingObserver {
  final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'Pure Live navigator');
  bool _isDialogOpen = false;
  Timer? _windowGeometryTimer;
  Timer? _shareCommandResumeTimer;
  final _sizeController = SettingsService.to.window;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkShareCommand();
    });
  }

  @override
  void dispose() {
    _windowGeometryTimer?.cancel();
    _shareCommandResumeTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _shareCommandResumeTimer?.cancel();
      _shareCommandResumeTimer = Timer(const Duration(seconds: 1), () {
        if (mounted) _checkShareCommand();
      });
    }
  }

  void _checkShareCommand() {
    if (!mounted) return;

    unawaited(ShareCommandHandler.instance.checkClipboard(_presentShareCommand));
  }

  Future<bool> handleIncomingShareCommand(String fullText) {
    return ShareCommandHandler.instance.acceptCommandText(fullText, _presentShareCommand);
  }

  Future<void> _presentShareCommand(String fullText) async {
    final navigatorContext = await _waitForShareCommandNavigator();
    if (!mounted || !navigatorContext.mounted) {
      throw StateError('Share command route owner is no longer mounted.');
    }
    if (_isDialogOpen) throw StateError('A share command dialog is already active.');

    final roomMap = ShareCommandCodec.decodeShort(fullText);
    if (roomMap == null) throw const FormatException('Share command payload disappeared after validation.');

    final room = LiveRoom.fromJson(roomMap).normalizedIdentityCopy();
    _isDialogOpen = true;
    try {
      final enterRoom = await ShareCommandImportDialog.show(context: navigatorContext, liveroom: room);
      if (enterRoom == true && mounted) {
        AppNavigator.toLiveRoomDetail(liveRoom: room);
      }
    } finally {
      _isDialogOpen = false;
    }
  }

  /// Resolves once the app navigator is past the splash route. A share that
  /// cold-starts the app arrives before routes exist.
  Future<void> waitForShareNavigator() => _waitForShareCommandNavigator();

  Future<BuildContext> _waitForShareCommandNavigator() async {
    final deadline = DateTime.now().add(const Duration(seconds: 8));
    while (mounted && DateTime.now().isBefore(deadline)) {
      final navigatorContext = appNavigatorKey.currentContext;
      final currentRoute = Get.isRegistered<RouteObserverController>()
          ? RouteObserverController.to.currentRoute.value
          : '';
      if (navigatorContext != null && currentRoute.isNotEmpty && currentRoute != RoutePath.kSplash) {
        return navigatorContext;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    throw StateError('Share command navigator did not become ready.');
  }

  @override
  void onWindowClose() {
    unawaited(
      DesktopManager.handleWindowClose().catchError((e, _) {
        debugPrint('处理窗口关闭失败: $e');
      }),
    );
  }

  @override
  void onWindowFocus() {}

  @override
  void onWindowBlur() {}

  @override
  void onWindowMaximize() {}

  @override
  void onWindowUnmaximize() {}

  @override
  void onWindowMinimize() {}

  @override
  void onWindowRestore() {}

  @override
  void onWindowResize() {
    _sizeController.setTracking(true);
    _scheduleWindowSizeUpdate();
  }

  @override
  void onWindowResized() {
    _windowGeometryTimer?.cancel();
    _updateWindowSizeToController();
    _sizeController.setTracking(false);
  }

  @override
  void onWindowMove() {
    _sizeController.setTracking(true);
  }

  @override
  void onWindowMoved() {
    _scheduleWindowSizeUpdate();
    _sizeController.setTracking(false);
  }

  @override
  void onWindowEnterFullScreen() {
    _sizeController.setTracking(false);
  }

  @override
  void onWindowLeaveFullScreen() {}

  @override
  void onWindowDocked() {}

  @override
  void onWindowUndocked() {}

  @override
  void onWindowEvent(String eventName) {}

  @override
  void didChangeAccessibilityFeatures() {}

  @override
  void didChangeLocales(List<Locale>? locales) {}

  @override
  void didChangeMetrics() {}

  @override
  void didChangePlatformBrightness() {}

  @override
  void didChangeTextScaleFactor() {}

  @override
  Future<bool> didPopRoute() async => false;

  @override
  Future<bool> didPushRoute(String route) async => false;

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) async => false;

  @override
  Future<AppExitResponse> didRequestAppExit() async {
    await HivePrefUtil.flush();
    return AppExitResponse.exit;
  }

  @override
  void didChangeViewFocus(ViewFocusEvent event) {}

  @override
  void didHaveMemoryPressure() {
    // Android/iOS emit this callback before the process reaches a hard memory
    // limit. Windows may also deliver it through the engine. Decoded images
    // are reproducible resources, so release both pending and live entries;
    // visible widgets resolve them again on demand.
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
  }

  @override
  void handleCancelBackGesture() {}

  @override
  void handleCommitBackGesture() {}

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) => false;

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {}

  @override
  void handleStatusBarTap() {}

  void _updateWindowSizeToController() {
    unawaited(
      _captureWindowGeometry().catchError((Object error, StackTrace stackTrace) {
        debugPrint('Desktop window geometry capture failed: $error\n$stackTrace');
      }),
    );
  }

  Future<void> _captureWindowGeometry() async {
    if (Platform.isWindows) {
      await captureWindowsWindowGeometry(_sizeController.updateSize);
      return;
    }
    _sizeController.updateSize(await windowManager.getSize());
  }

  void _scheduleWindowSizeUpdate() {
    _windowGeometryTimer?.cancel();
    _windowGeometryTimer = Timer(const Duration(milliseconds: 80), _updateWindowSizeToController);
  }
}

class MyCustomScrollBehavior extends MaterialScrollBehavior {
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const PureLiveScrollPhysics();

  @override
  ScrollViewKeyboardDismissBehavior getKeyboardDismissBehavior(BuildContext context) =>
      ScrollViewKeyboardDismissBehavior.onDrag;

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.unknown,

    // Do not include mouse here.
    // Enabling mouse drag makes left-button dragging participate in the
    // Scrollable's drag gesture system. This conflicts with
    // PureLiveScrollPhysics at the scroll boundaries and prevents the
    // expected overscroll/bounce-back behavior on desktop.
    //
    // Mouse wheel scrolling is not affected by this setting because
    // wheel events are handled separately from dragDevices.
    //
    // PointerDeviceKind.mouse,
  };
}
