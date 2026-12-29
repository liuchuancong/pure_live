import 'package:pure_live/modules/live/room/player/sleep_timer/sleep_timer.dart' show SleepTimerController;

/// Keeps the app-wide sleep timer running across VOD/Huya page transitions.
///
/// Pages only attach their pause callback here; they never call `start(null)`
/// in init/dispose and never clear another page's callback. The shared timer's
/// single `onFire` slot is bound once to [_fire], which notifies the players
/// that are currently mounted (most recently attached first).
abstract final class VodSleepGuard {
  static final List<void Function()> _listeners = <void Function()>[];
  static SleepTimerController? _boundTimer;

  static void attach(SleepTimerController timer, void Function() onFire) {
    if (_boundTimer != timer || !timer.isOnFire(_fire)) {
      // Bind once — or re-bind if another consumer borrowed the slot while
      // our listeners were away — so an armed timer reaches this player.
      _boundTimer = timer;
      timer.setOnFire(_fire);
    }
    _listeners..remove(onFire)..add(onFire);
  }

  static void detach(void Function() onFire) {
    _listeners.remove(onFire);
  }

  static void _fire() {
    for (final listener in List<void Function()>.of(_listeners.reversed)) {
      listener();
    }
  }
}
