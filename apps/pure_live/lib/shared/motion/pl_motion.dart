/// PureLive's motion design system: the five design durations, the shared
/// curves, the loop periods and the resolved motion a widget animates with.
///
/// The rulebook rides on desen_ui's [DsMotion] — the theme's two-spring
/// model — instead of replacing it. Every dialog, panel, toast, popover and
/// tooltip already springs through it; this module extends the same voice to
/// the timings desen_ui does not name:
///
/// - **Fade family** ([PlMotion.instant] … [PlMotion.expressive]): color,
///   opacity and crossfade timings. They survive reduce-motion, exactly as
///   [DsMotion.toneDuration] does — a fade is how the interface stays legible
///   when movement is turned off.
/// - **Move family** ([PlMotion.move] / [PlMotion.moveCurve]): position,
///   size and scale. They read the theme's move spring and collapse to zero
///   under reduce-motion, exactly as [DsMotion.moveDuration] does.
/// - **Loops** ([PlLoops]): the named periods of the app's repeating
///   animations, so two modules never redefine the same pulse twice.
///
/// Principles, in the order they outweigh each other:
/// 1. Purpose — an animation answers "what moved, what changed, where did it
///    go". Nothing animates for decoration alone.
/// 2. Consistency — the same kind of event uses the same token everywhere:
///    every hover is [DsMotion.toneDuration], every content crossfade is
///    [PlDurations.emphasized], every page push is the shared-axis language
///    of `PlSharedAxisPage`.
/// 3. Performance — nothing loops invisibly, nothing filters per frame over
///    video, and the player's own reveal stays on the cheap tone tokens.
///
/// See `docs/ai/MOTION_STANDARD.md` for the full standard.
library;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

/// The fade-family design durations, from the standard: an answer to an
/// input lands in [instant]..[quick], a state change reads in [normal] or
/// [emphasized], and a scene-level change settles in [expressive].
///
/// These are design values, not the runtime answer: read them through
/// [PlMotion] so the resolved duration follows the theme. Treat them as
/// defaults the standard can refine, not as hard limits.
abstract final class PlDurations {
  /// 100ms. Acknowledgements that must feel immediate: a scroll nudge, a
  /// pressed tint. Anything slower starts to read as a transition; anything
  /// faster reads as a flicker.
  static const instant = Duration(milliseconds: 100);

  /// 150ms. Small entrances and reveals: a gesture chip, a tag appearing.
  static const quick = Duration(milliseconds: 150);

  /// 200ms. The default state change — [DsMotion]'s tone duration is the
  /// same value, so a hardcoded `normal` and a token hover agree.
  static const normal = Duration(milliseconds: 200);

  /// 280ms. Content crossfades and switchers: the old state hands over to
  /// the new one inside one perceptible beat.
  static const emphasized = Duration(milliseconds: 280);

  /// 400ms. Scene-level fades: artwork and backdrop swaps, a player stage
  /// changing its scenery. Long enough to feel deliberate, short enough to
  /// never block the next action.
  static const expressive = Duration(milliseconds: 400);
}

/// The curves of the fade family. Movement does not live here: it reads the
/// theme's move spring ([PlMotion.moveCurve]) so it can carry velocity and
/// collapse under reduce-motion.
abstract final class PlCurves {
  /// The standard answer: fast out of the gate, gentle landing. The curve
  /// most of the app already drew with, kept as the token so existing
  /// motion does not change feel as it loses its literals.
  static const Curve standard = Curves.easeOutCubic;

  /// The exit side of a pair: accelerating away. Pair with [standard] the
  /// way every `AnimatedSwitcher` in the app pairs easeOut/easeIn.
  static const Curve accelerate = Curves.easeInCubic;

  /// Symmetric ease for the few animations that run through their middle —
  /// loops, breaths, sweeps.
  static const Curve emphasized = Curves.easeInOut;
}

/// The periods of the app's repeating animations. A loop is named here so
/// two modules cannot drift apart, and every looping controller reads its
/// period from this class.
abstract final class PlLoops {
  /// One bar of an "on air" equalizer (live, IPTV, music).
  static const onAirPulse = Duration(milliseconds: 900);

  /// One breath of the recording indicator — the player's REC pill and the
  /// room record tab's REC dot share it. The tab's dot once breathed slower
  /// (1200ms) on the theory that a panel dot reads at arm's length; the
  /// split is retired — one recording, one breath.
  static const recordBreath = Duration(milliseconds: 800);

  /// One revolution of the music stage's vinyl.
  static const vinylSpin = Duration(seconds: 24);

  /// How long one slide of a rotating banner holds before the next arrives
  /// — the music landing page's opening picture.
  static const bannerDwell = Duration(seconds: 5);
}

/// The motion a widget animates with, resolved for the current theme: the
/// fade durations of [PlDurations] plus the theme's own tone and move
/// springs, with reduce-motion already applied where it applies.
///
/// Read it once per build: `final motion = PlMotion.of(context);`
final class PlMotion {
  const PlMotion._(this.ds);

  /// The current theme's resolved motion.
  factory PlMotion.of(BuildContext context) => PlMotion._(DsTheme.motionOf(context));

  /// The theme's motion rules — press scales, overlay geometry, the springs
  /// themselves. Everything this facade does not name lives there.
  final DsMotion ds;

  /// Whether the platform asked to reduce motion.
  bool get reduced => ds.reduced;

  // ---------------------------------------------------------------------------
  // Tone: color, opacity and shadow — the theme's no-bounce spring.
  // ---------------------------------------------------------------------------

  /// Hover, selection and focus color changes; the duration every tone
  /// transition in the app shares.
  Duration get tone => ds.toneDuration;

  /// The curve of [tone].
  Curve get toneCurve => ds.toneCurve;

  // ---------------------------------------------------------------------------
  // Fade family: the design durations. They survive reduce-motion.
  // ---------------------------------------------------------------------------

  /// [PlDurations.instant].
  Duration get instant => PlDurations.instant;

  /// [PlDurations.quick] — a small reveal.
  Duration get quick => PlDurations.quick;

  /// [PlDurations.normal].
  Duration get normal => PlDurations.normal;

  /// [PlDurations.emphasized] — a content crossfade.
  Duration get crossfade => PlDurations.emphasized;

  /// [PlDurations.expressive] — a scene-level fade.
  Duration get expressive => PlDurations.expressive;

  /// The standard fade curve.
  Curve get fadeCurve => PlCurves.standard;

  /// The exit curve of a fade pair.
  Curve get fadeOutCurve => PlCurves.accelerate;

  /// [d] shortened for an exit, by the theme's exit factor.
  Duration exitOf(Duration d) => ds.exit(d);

  // ---------------------------------------------------------------------------
  // Move family: position, size and scale — the theme's move spring, zero
  // under reduce-motion. Every movement reads these, never a fade duration.
  // ---------------------------------------------------------------------------

  /// A move's implicit-animation duration: zero when motion is reduced.
  Duration get move => ds.moveDuration;

  /// The curve of [move] — the move spring as a curve.
  Curve get moveCurve => ds.moveCurve;

  /// The move spring for velocity-preserving controllers, or null under
  /// reduce-motion (the value then jumps).
  DsSpring? get moveSpringOrNull => ds.moveSpringOrNull;
}
