import 'dart:async';

/// The idle timer that folds a player's chrome away.
///
/// Every playback surface shares one choreography: a poke at the surface
/// (or a state change) calls [schedule], which arms the timer unless the
/// surface asks to hold — a TV's chrome never hides on idle, and neither
/// does one under keyboard focus, an error, an open panel, a paused
/// stream or an always-on setting — and the fire re-checks [holds] before
/// calling [onHide], because a state the schedule read can be stale by
/// the time the delay ends.
///
/// The pages own the predicate and the delay — each module reads its own
/// auto-hide setting, and a zero (常显) armors the chrome by never arming
/// the timer. This class owns only the timer's life: one armed timer at a
/// time, cancelled on [cancel] and on [dispose], and a [schedule] after
/// [dispose] is a no-op rather than a leak.
///
/// The hide itself animates through the tone tokens of
/// `PlayerOverlayVisibility` — this is timing, not animation, so it reads
/// no motion token — and it exists so the surfaces stop hand-rolling the
/// same `Timer` six times: `docs/ai/MOTION_STANDARD.md` §3, one event,
/// one token, one shape.
final class ChromeAutoHide {
  /// Creates the controller. The closures are read per use, never cached:
  /// a page's holds answer and its idle delay may change between
  /// schedules.
  ChromeAutoHide({required this.holds, required this.delay, required this.onHide});

  /// Whether the chrome must stay up right now. Read when [schedule]
  /// decides whether to arm and again when the timer fires.
  final bool Function() holds;

  /// The idle delay, re-read on every [schedule]. Zero means never hide.
  final Duration Function() delay;

  /// Folds the chrome away; called only through a passed fire-time check.
  final void Function() onHide;

  Timer? _timer;
  bool _disposed = false;

  /// Arms the idle timer unless the chrome is held or the delay is zero.
  /// Rearming cancels the pending timer first, so a burst of pokes leaves
  /// exactly one timer — the last one.
  void schedule() {
    if (_disposed) return;
    cancel();
    if (holds()) return;
    final d = delay();
    if (d <= Duration.zero) return;
    _timer = Timer(d, _fire);
  }

  /// Disarms a pending timer without disposing the controller.
  void cancel() {
    _timer?.cancel();
    _timer = null;
  }

  void _fire() {
    _timer = null;
    if (_disposed || holds()) return;
    onHide();
  }

  /// Stops the timer for good. Called from the owning state's dispose; a
  /// later [schedule] does nothing.
  void dispose() {
    _disposed = true;
    cancel();
  }
}
