import 'dart:async' show Future, unawaited;

import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'window_playback_guard.g.dart';

/// The process's last word on a window's sound.
///
/// Every desktop view registers one stop closure here; the close paths that
/// bypass a page's own teardown — a secondary window's ✕ destroying the view,
/// a native close the widget tree never learns about — call [stopView], and
/// the closure silences and releases that window's players even though its
/// widget tree may already be gone: the engines belong to the process, not to
/// the view.
///
/// The provider lives in the root container on purpose. All windows share one
/// engine and one isolate, so the closure the dying window registered is
/// reachable from the surviving window that ends up running its close path.
final class WindowPlaybackGuard {
  final Map<int, Future<void> Function()> _stops = {};

  /// Whether a view still has its stop registered. A clean scope disposal
  /// unregisters its own; a view the plugin takes without one keeps its
  /// entry — exactly the case the close-time hook and the closed-time
  /// fallback exist for.
  bool contains(int viewId) => _stops.containsKey(viewId);

  /// Installs the view's stop. A re-registration replaces, so a scope that
  /// rebuilds its binding cannot stack closures.
  void register(int viewId, Future<void> Function() stop) => _stops[viewId] = stop;

  /// Forgets the view's stop: its scope disposed cleanly, and the window's
  /// own teardown ran.
  void unregister(int viewId) => _stops.remove(viewId);

  /// Forgets every stop; the root container going away is the process going
  /// away, and nothing is watched from beyond it.
  void clear() => _stops.clear();

  /// Runs and forgets a view's stop. The entry goes first, so a stop racing
  /// the scope's own disposal cannot run twice; a stalled or throwing stop
  /// is capped and swallowed here — a window on its way out cannot hold its
  /// own destruction hostage, and whatever survives it ends at quit.
  Future<void> stopView(int viewId) async {
    final stop = _stops.remove(viewId);
    if (stop == null) return;
    try {
      await stop().timeout(const Duration(milliseconds: 900));
    } on Object {
      // The stop's own budget; nothing left to do for a dying view.
    }
  }

  /// Runs every watched view's stop without waiting — the quit path's last
  /// sweep before the process ends.
  void stopAll() {
    final views = _stops.keys.toList(growable: false);
    for (final viewId in views) {
      unawaited(stopView(viewId));
    }
  }
}

/// The guard instance in the root container; window scopes read it without
/// overriding it.
@Riverpod(keepAlive: true)
WindowPlaybackGuard windowPlaybackGuard(Ref ref) {
  final guard = WindowPlaybackGuard();
  ref.onDispose(guard.clear);
  return guard;
}
