import 'dart:async' show Timer;

/// The controllers' debounced re-read of a store key: a burst of direct
/// writes — a second window, a backup restore — lands as one read 800ms
/// after the broadcast instead of one per key. The controller calls
/// `schedule()` on each matching broadcast and `cancel()` with its own
/// dispose.
final class VodStorageReload {
  /// A debounced re-read running `reload`.
  VodStorageReload(this._reload);

  final void Function() _reload;

  /// The wait a burst of writes folds into.
  static const Duration _debounce = Duration(milliseconds: 800);

  Timer? _timer;

  /// Schedules (or re-schedules) the re-read.
  void schedule() {
    _timer?.cancel();
    _timer = Timer(_debounce, _reload);
  }

  /// Cancels a pending re-read — the controller's dispose calls this, and
  /// so does a write that must not be answered by a stale read.
  void cancel() {
    _timer?.cancel();
  }
}
