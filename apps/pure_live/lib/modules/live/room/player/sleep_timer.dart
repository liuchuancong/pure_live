import 'dart:async' show Timer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the sleep timer holds: the remaining whole minutes and the moment
/// it ends (UTC), or a zero state when it is off.
typedef SleepTimerState = ({int? minutes, DateTime? endsAt});

/// The room's sleep timer: the viewer asks the room to stop in N minutes
/// (3.x's `closeTimes`: 30/60/90, a custom one, or off), the timer fires
/// and the room's playback stops.
///
/// The remaining time is exposed for the countdown chip the room shows.
final class SleepTimerController extends Notifier<SleepTimerState> {
  Timer? _ticker;
  DateTime? _endsAt;

  @override
  SleepTimerState build() {
    ref.onDispose(_cancel);
    return (minutes: null, endsAt: null);
  }

  /// Starts (or restarts) the timer for [minutes], or stops it: null or
  /// zero cancels the running one.
  void start(int? minutes) {
    if (!ref.mounted) return;
    _cancel();
    final length = minutes;
    if (length == null || length <= 0) {
      // Off is a state of its own: `_cancel` clears the private fields, but
      // every reader — the countdown row, the more menu's detail, the
      // background-playback gate that lets a sleep session keep the room
      // playing — watches `state`, and a stale end left there kept the
      // countdown (and the unpausable room) alive after the viewer turned
      // the timer off.
      state = (minutes: null, endsAt: null);
      return;
    }
    _endsAt = DateTime.now().toUtc().add(Duration(minutes: length));
    _lastWhole = length;
    state = (minutes: length, endsAt: _endsAt);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  int? _lastWhole;

  void _tick() {
    if (!ref.mounted) return;
    final endsAt = _endsAt;
    if (endsAt == null) return;
    final remaining = endsAt.difference(DateTime.now().toUtc());
    if (remaining <= Duration.zero) {
      final onFire = _onFire;
      _cancel();
      state = (minutes: null, endsAt: null);
      onFire?.call();
      return;
    }
    final whole = remaining.inMinutes;
    if (whole != _lastWhole) {
      _lastWhole = whole;
      state = (minutes: whole, endsAt: endsAt);
    }
  }

  void Function()? _onFire;

  /// Registers [callback] as the room's stop handler (the timer must not
  /// know the player); null disarms.
  // ignore: use_setters_to_change_properties
  void setOnFire(void Function()? callback) => _onFire = callback;

  /// Whether [callback] is the registered stop handler — a page leaving the
  /// room only clears its own registration, never a successor's.
  bool isOnFire(void Function()? callback) => identical(_onFire, callback);

  void _cancel() {
    _ticker?.cancel();
    _ticker = null;
    _endsAt = null;
    _lastWhole = null;
  }
}

/// The open room's sleep timer (one room plays at a time; the route owns
/// the page).
final sleepTimerProvider = NotifierProvider<SleepTimerController, SleepTimerState>(SleepTimerController.new);
