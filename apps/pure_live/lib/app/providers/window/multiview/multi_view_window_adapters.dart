import 'package:flutter/painting.dart' show Offset, Rect, Size;
import 'package:media_core_fullscreen/media_core_fullscreen.dart';
import 'package:media_core_pip/media_core_pip.dart';
import 'package:multiview_desktop/multiview_desktop.dart';

/// [FullscreenWindow] over one multiview view.
///
/// The old backend pinned a Win32 HWND because the process-wide lookup could
/// find the primary window. A view id is already the identity, so there is no
/// lookup to get wrong.
final class MultiViewFullscreenWindow implements FullscreenWindow {
  /// Drives the window with [viewId].
  const MultiViewFullscreenWindow(this.viewId);

  /// The plugin's public view id.
  final int viewId;

  MultiViewDesktop get _window => MultiViewDesktop.fromId(viewId);

  @override
  Future<bool> get isFullscreen async => _window.isFullScreen();

  @override
  Future<Rect> captureBounds() async {
    final bounds = _window.getBounds();
    return Rect.fromLTWH(bounds.left, bounds.top, bounds.width, bounds.height);
  }

  @override
  Future<void> setFullscreen({required bool value, Rect? restoreBounds}) async {
    // The plugin's setFullScreen answers nothing (a void Dart call), and its
    // exit posts an SC_RESTORE that Windows processes after the handler has
    // returned. Leaving the captured bounds to race that queued restore is
    // what bent the geometry: whichever landed last won, and the losing
    // combination — a host window back at its old rect carrying a content
    // view still sized to the monitor — is the mis-sized UI after leaving
    // fullscreen. So: fire the plugin's transition, let its queued restore
    // drain, then assert the captured bounds and verify them by reading back.
    _window.setFullScreen(value);
    if (!value && restoreBounds != null) {
      await _enforceBoundsAfterExit(restoreBounds);
    }
  }

  /// Drives the window back to [bounds] after the plugin's own restore has
  /// settled, and keeps re-asserting until a read-back agrees.
  ///
  /// Every pass is two idempotent native moves plus one bounds read; the
  /// loop only spins when the queued restore landed after the last write.
  Future<void> _enforceBoundsAfterExit(Rect bounds) async {
    for (var attempt = 0; attempt < 4; attempt++) {
      // The SC_RESTORE the exit posted processes on the platform thread's
      // next pumps; a short yield crosses it, a bare await would not.
      await Future<void>.delayed(const Duration(milliseconds: 60));
      await _window.setSize(bounds.size);
      await _window.setPosition(bounds.topLeft);
      final actual = _window.getBounds();
      final settled =
          (actual.left - bounds.left).abs() <= 2 &&
          (actual.top - bounds.top).abs() <= 2 &&
          (actual.width - bounds.width).abs() <= 2 &&
          (actual.height - bounds.height).abs() <= 2;
      if (settled) {
        return;
      }
    }
  }
}

/// [PipWindow] over one multiview view.
///
/// Everything the compact window needs is a per-view operation in the plugin:
/// bounds, z-order, resizability, aspect lock, taskbar visibility, title and
/// drag. No native handle is exposed or needed.
final class MultiViewPipWindow implements PipWindow {
  /// Drives the window with [viewId].
  MultiViewPipWindow(this.viewId);

  /// The plugin's public view id.
  final int viewId;

  MultiViewDesktop get _window => MultiViewDesktop.fromId(viewId);

  /// The window's own resize floor, read before the compact policy releases
  /// it.
  ///
  /// The policy only knows the floor its caller passed (a guess); the window
  /// itself knows the one it was created with, and leaving the compact window
  /// must put that back or the normal window can later be dragged smaller
  /// than the app ever allowed.
  Size? _normalMinimum;

  @override
  Future<PipWindowSnapshot> capture() async {
    _normalMinimum ??= _window.getMinimumSize();
    final bounds = _window.getBounds();
    return PipWindowSnapshot(
      bounds: Rect.fromLTWH(bounds.left, bounds.top, bounds.width, bounds.height),
      alwaysOnTop: _window.isAlwaysOnTop(),
      resizable: _window.isResizable(),
      skipTaskbar: _window.isHideAppTabFromTaskbar(),
      visibleOnAllSpaces: _window.macos.isVisibleOnAllWorkspaces(),
      title: _window.getTitle(),
      titleBarStyle: _window.getTitleBarStyle(),
    );
  }

  @override
  Future<void> applySmallWindow({
    required Size size,
    required Offset position,
    required double? aspectRatio,
    required bool alwaysOnTop,
    required bool resizable,
    required bool skipTaskbar,
    required String title,
    required bool visibleOnAllSpaces,
  }) async {
    // The macos facade pins the window across Spaces there; the plugin makes
    // it a no-op on Windows and Linux, where the concept does not exist.
    _window.macos.setVisibleOnAllWorkspaces(visibleOnAllSpaces);
    _window
      ..setAlwaysOnTop(alwaysOnTop)
      ..setResizable(resizable)
      ..hideCurrentAppTabFromTaskbar(skipTaskbar)
      ..setTitle(title)
      ..setTitleBarStyle(
        TitleBarStyle.hidden,
        closeVisibility: false,
        maximizeVisibility: false,
        minimizeVisibility: false,
      );
    await _window.setAspectRatio(aspectRatio ?? 0);
    await _window.setSize(size);
    await _window.setPosition(position);
  }

  @override
  Future<void> restore(PipWindowSnapshot snapshot) async {
    _window.macos.setVisibleOnAllWorkspaces(snapshot.visibleOnAllSpaces);
    _window
      ..setAlwaysOnTop(snapshot.alwaysOnTop)
      ..setResizable(snapshot.resizable)
      ..hideCurrentAppTabFromTaskbar(snapshot.skipTaskbar)
      ..setTitle(snapshot.title)
      ..setTitleBarStyle(TitleBarStyle.hidden);
    await _window.setAspectRatio(0);
    await _window.setSize(snapshot.bounds.size);
    await _window.setPosition(snapshot.bounds.topLeft);
    // The floor the window was born with, not the policy's guess: the policy
    // released the minimum to shrink, and this is the only place that knows
    // what it was before.
    final floor = _normalMinimum;
    _normalMinimum = null;
    if (floor != null && !floor.isEmpty) _window.setMinimumSize(floor);
  }

  @override
  Future<void> setAlwaysOnTop({required bool value}) async => _window.setAlwaysOnTop(value);

  @override
  Future<void> setMinimumSize(Size size) async => _window.setMinimumSize(size);

  @override
  Future<void> setAspectRatio(double aspectRatio) async => await _window.setAspectRatio(aspectRatio);

  @override
  Future<void> startDragging() async => _window.startDragging();
}
