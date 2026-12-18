import 'dart:async' show Completer, Timer, unawaited;

/// The transition fader: an envelope on the engine's volume, so a pause, a
/// resume and a song change end or begin in sound instead of in a click.
///
/// The engine is the module's only mouth for loudness, so the fader never
/// touches the listener's choice — [_volume] is always the volume the
/// viewer asked for, and every engine write this class makes is that
/// volume times the envelope. When no ramp runs, the fader writes nothing:
/// the controller's own volume path stays the sole voice, exactly as
/// before this class existed.
///
/// One ramp at a time. A new verb (a pause during the end-of-song fade-out,
/// a play during a pause fade-out) replaces the running ramp, starting from
/// wherever the envelope stood — the ear never hears a jump, only the new
/// ramp. [snap] is the hard exit: cancel the ramp and put the engine back
/// at the full volume at once, which is what a track switch and an engine
/// swap both need before their next step.
final class MusicAudioFader {
  /// Creates the fader. [apply] sends a faded volume to the engine; the
  /// engine can vanish under the call (a superseded or disposed controller),
  /// so the implementation is expected to digest its own errors.
  MusicAudioFader({required this.apply});

  /// The engine write a ramp's every step lands on.
  final Future<void> Function(double volume) apply;

  /// The volume the viewer asked for. Every engine write is
  /// [_volume] × the envelope, so a drag that lands mid-ramp simply
  /// retargets the ramp instead of fighting it.
  double _volume = 1;

  /// Where the envelope stands, 0–1. One while idle.
  double _envelope = 1;

  Timer? _ticker;

  /// Fires when the running ramp reaches its target. Null while idle.
  Completer<void>? _rampDone;

  /// Whether a ramp is running.
  bool get isActive => _ticker != null;

  /// The volume future ramps head for, as the last write left it.
  double get volume => _volume;

  /// Writing this mid-ramp retargets it; writing it while idle only
  /// records the value — the caller's own engine write is the one that
  /// carries a fresh volume to the engine.
  set volume(double value) {
    _volume = value.clamp(0.0, 1.0);
  }

  /// Puts the engine back at the full volume at once: cancels a running
  /// ramp and writes [_volume]. Idle calls only reset the envelope — no
  /// engine write, so a disabled-fade module changes nothing.
  void snap() {
    _ticker?.cancel();
    _ticker = null;
    _rampDone?.complete();
    _rampDone = null;
    if (_envelope == 1) return;
    _envelope = 1;
    unawaited(apply(_volume));
  }

  /// Ramps from silence up to [_volume] over [duration]. Starts the engine
  /// at zero the moment the call lands, so the arrival is silent — the
  /// sound the fade covers (a hard open) never leaks through.
  Future<void> fadeIn(Duration duration) => _ramp(to: 1, duration: duration, startAtZero: true);

  /// Ramps from the current envelope down to silence over [duration].
  Future<void> fadeOut(Duration duration) => _ramp(to: 0, duration: duration, startAtZero: false);

  /// The one ramp. A run replaces any running one from the current
  /// envelope; the replaced run's completer resolves immediately, so its
  /// awaiter (a pause verb, a resume verb) proceeds at once and its own
  /// next step wins the engine.
  Future<void> _ramp({required double to, required Duration duration, required bool startAtZero}) {
    _ticker?.cancel();
    _ticker = null;
    _rampDone?.complete();
    final done = _rampDone = Completer<void>();
    if (duration <= Duration.zero) {
      _envelope = to;
      unawaited(apply(_volume * to));
      done.complete();
      return done.future;
    }
    if (startAtZero) _envelope = 0;
    final from = _envelope;
    // Longer fades take longer steps: a five-second ramp needs no
    // twenty-five writes a second, and the engine's own volume property is
    // the smoothness bottleneck, not the tick rate.
    final step = duration >= const Duration(seconds: 2) ? 60 : 40;
    final deadline = DateTime.now().add(duration);
    _ticker = Timer.periodic(Duration(milliseconds: step), (timer) {
      final elapsed = deadline.difference(DateTime.now());
      if (elapsed <= Duration.zero) {
        timer.cancel();
        _ticker = null;
        _rampDone = null;
        _envelope = to;
        unawaited(apply(_volume * to));
        done.complete();
        return;
      }
      // Remaining-time easing: every step lands the same distance from its
      // target, so the ramp ends exactly on the beat it was timed to —
      // the end-of-song fade's whole contract.
      final remaining = elapsed.inMilliseconds / duration.inMilliseconds;
      final progress = 1 - remaining.clamp(0.0, 1.0);
      _envelope = from + (to - from) * progress;
      unawaited(apply(_volume * _envelope));
    });
    return done.future;
  }
}
