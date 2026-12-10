import 'dart:async' show StreamSubscription, unawaited;

import 'package:live_shell/live_shell.dart' show SecondaryWindows, WindowEvent, WindowHost;
import 'package:live_shell_desktop/live_shell_desktop.dart' show DesktopWindowRegistry;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'window_providers.g.dart';

/// The windows this process opened. One instance is shared by every view.
@Riverpod(keepAlive: true)
SecondaryWindows? secondaryWindows(Ref ref) => null;

/// The process's live window table, shared by every view.
@Riverpod(keepAlive: true)
DesktopWindowRegistry desktopWindowRegistry(Ref ref) =>
    throw StateError('desktopWindowRegistryProvider must be overridden at boot');

/// Whether this view is the application's primary window. The primary owns
/// the tray, the close policy and the process lifetime.
@Riverpod(keepAlive: true)
bool isPrimaryWindow(Ref ref) => true;

/// This view's id, for diagnostics. Every window shares the isolate, so the
/// id names a view, never a separate engine.
@Riverpod(keepAlive: true)


String? windowId(Ref ref) => null;

/// The main window's host, or null where the form factor has no window
/// (a phone, a tablet, a TV). The desktop caption and every window verb
/// route through this; only the bootstrap can build one, so `main`
/// overrides this.
@Riverpod(keepAlive: true)


WindowHost? windowHost(Ref _) => null;

/// The host, non-null: only the desktop shell reads this, and a desktop
/// run always boots with one.
@Riverpod(keepAlive: true)


WindowHost desktopWindowHost(Ref ref) {
  final host = ref.watch(windowHostProvider);
  if (host == null) {
    throw StateError('the desktop shell needs a window host');
  }
  return host;
}

/// Tracks the window's maximised state so the caption can swap its glyph.
@Riverpod(keepAlive: true, name: 'maximizedProvider')
final class MaximizedController extends _$MaximizedController {
  @override
  bool build() {
    final host = ref.watch(desktopWindowHostProvider);
    StreamSubscription<WindowEvent>? subscription;
    ref.onDispose(() => subscription?.cancel());
    // The native window registers itself shortly after Dart starts, so the
    // first read can land in the registration gap and answer the default.
    // A short poll re-asks until the answer is the window's own; the event
    // stream keeps it true from there.
    unawaited(_settle(host));
    subscription = host.events.listen((event) {
      if (!ref.mounted) {
        return;
      }
      if (event == WindowEvent.maximised) {
        state = true;
      } else if (event == WindowEvent.restored || event == WindowEvent.unmaximised) {
        state = false;
      }
    });
    return false;
  }

  Future<void> _settle(WindowHost host) async {
    for (var attempt = 0; attempt < 10; attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!ref.mounted) {
        return;
      }
      state = await host.isMaximized();
    }
  }
}
