import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/motion/pl_motion.dart';

/// Flagship music player stage artwork shared by both lx-music and BiliMusic:
/// - **Vinyl Turntable mode** (default): rotating matte-obsidian vinyl disc
///   with fine concentric grooves, radial specular sheen, circular album label,
///   metallic center spindle, and an animated pivoting tonearm that lowers onto
///   the disc while playing and lifts gracefully when paused.
/// - **Floating Cover mode**: elevated 24px rounded album artwork with deep
///   soft shadow, specular inner border, and subtle play/pause breathing scale.
///
/// Clicking the artwork smoothly crossfades between Vinyl and Floating Cover.
final class MusicStageArtwork extends StatefulWidget {
  const MusicStageArtwork({
    required this.size,
    required this.playing,
    required this.semanticLabel,
    this.image,
    this.vinyl = true,
    this.onToggleStyle,
    super.key,
  });

  final double size;
  final bool playing;
  final String semanticLabel;
  final ImageProvider? image;
  final bool vinyl;
  final VoidCallback? onToggleStyle;

  /// The record's diameter as a share of [size], in vinyl: the tonearm and
  /// the halo ride in the rest of the box. A stage that measures its record
  /// against the room it has divides by this.
  static const double discShare = 0.90;

  @override
  State<MusicStageArtwork> createState() => _MusicStageArtworkState();
}

final class _MusicStageArtworkState extends State<MusicStageArtwork> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(vsync: this, duration: PlLoops.vinylSpin);

  /// Whether the theme asked for reduced motion, refreshed on dependency
  /// changes: the sync below runs from [didChangeDependencies], the first
  /// phase where the theme may be read.
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = DsTheme.motionOf(context).reduced;
    _syncSpin();
  }

  @override
  void didUpdateWidget(covariant MusicStageArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSpin();
  }

  /// A running ticker keeps the frame pipeline alive at refresh rate: the
  /// disc turns only while it plays, in vinyl, and motion is allowed — a
  /// paused record, a floating cover or a reduce-motion switch stops it
  /// instead of ticking through a still frame.
  void _syncSpin() {
    final shouldSpin = widget.playing && widget.vinyl && !_reduced;
    if (shouldSpin && !_spin.isAnimating) {
      _spin.repeat();
    } else if (!shouldSpin && _spin.isAnimating) {
      _spin.stop(canceled: false);
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final size = widget.size;

    Widget buildFallback(double iconSize) => DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [colors.accentTint, colors.control],
        ),
      ),
      child: Center(
        child: DsIcon(DsIcons.discMusic, size: iconSize, color: colors.accentText),
      ),
    );

    Widget buildFloatingCover() {
      final radius = BorderRadius.circular((size * 0.08).clamp(16.0, 26.0));
      return AnimatedScale(
        key: const ValueKey('cover'),
        scale: widget.playing ? 1.0 : 0.93,
        duration: PlMotion.of(context).move,
        curve: PlMotion.of(context).moveCurve,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: colors.accent.withValues(alpha: widget.playing ? 0.22 : 0.08),
                blurRadius: 48,
                spreadRadius: 2,
                offset: const Offset(0, 18),
              ),
              BoxShadow(
                color: const Color(0xFF000000).withValues(alpha: 0.32),
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedSwitcher(
                  duration: PlMotion.of(context).crossfade,
                  switchInCurve: PlMotion.of(context).fadeCurve,
                  switchOutCurve: PlMotion.of(context).fadeOutCurve,
                  child: widget.image == null
                      ? SizedBox.expand(key: const ValueKey('none'), child: buildFallback(size * 0.26))
                      : DsImage(
                          key: ValueKey(widget.image),
                          image: widget.image,
                          width: size,
                          height: size,
                          semanticLabel: widget.semanticLabel,
                          fallback: buildFallback(size * 0.26),
                        ),
                ),
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: const Color(0xFFFFFFFF).withValues(alpha: 0.14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget buildVinyl() {
      final discSize = size * MusicStageArtwork.discShare;
      final labelSize = discSize * 0.62;
      final armLength = size * 0.40;
      return SizedBox(
        key: const ValueKey('vinyl'),
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // Soft ambient halo beneath the platter; its size and glow ride
            // the tone spring — a breathing halo, not a bouncing one.
            AnimatedContainer(
              duration: PlMotion.of(context).tone,
              curve: PlMotion.of(context).toneCurve,
              width: discSize * 0.96,
              height: discSize * 0.96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: colors.accent.withValues(alpha: widget.playing ? 0.26 : 0.10),
                    blurRadius: widget.playing ? 52 : 28,
                    spreadRadius: widget.playing ? 4 : 0,
                  ),
                  BoxShadow(
                    color: const Color(0xFF000000).withValues(alpha: 0.42),
                    blurRadius: 34,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
            ),
            // Platter outer glass ring.
            Container(
              width: discSize + 10,
              height: discSize + 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFFFFF).withValues(alpha: 0.08),
                border: Border.all(color: const Color(0xFFFFFFFF).withValues(alpha: 0.14)),
              ),
            ),
            // Rotating vinyl record + circular album center label.
            AnimatedBuilder(
              animation: _spin,
              builder: (context, child) => Transform.rotate(angle: _spin.value * math.pi * 2, child: child),
              child: SizedBox(
                width: discSize,
                height: discSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(size: Size.square(discSize), painter: const _VinylGroovesPainter()),
                    ClipOval(
                      child: SizedBox(
                        width: labelSize,
                        height: labelSize,
                        child: widget.image == null
                            ? buildFallback(labelSize * 0.34)
                            : DsImage(
                                image: widget.image,
                                width: labelSize,
                                height: labelSize,
                                semanticLabel: widget.semanticLabel,
                                fallback: buildFallback(labelSize * 0.34),
                              ),
                      ),
                    ),
                    // Inner metallic spindle ring.
                    Container(
                      width: discSize * 0.10,
                      height: discSize * 0.10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF18181D),
                        border: Border.all(color: const Color(0xFFFFFFFF).withValues(alpha: 0.45), width: 2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Animated pivoting tonearm at top-right.
            Positioned(
              top: -size * 0.04,
              right: size * 0.05,
              child: IgnorePointer(
                child: AnimatedRotation(
                  turns: widget.playing ? 0 : -0.085,
                  duration: PlMotion.of(context).move,
                  curve: PlMotion.of(context).moveCurve,
                  alignment: const Alignment(0, -0.78),
                  child: CustomPaint(
                    size: Size(armLength * 0.46, armLength),
                    painter: _TonearmPainter(accent: colors.accent),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final stage = AnimatedSwitcher(
      // One stage handing over to the other: a scene-level fade.
      duration: PlMotion.of(context).expressive,
      switchInCurve: PlMotion.of(context).fadeCurve,
      switchOutCurve: PlMotion.of(context).fadeOutCurve,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: Tween<double>(begin: 0.94, end: 1).animate(animation), child: child),
      ),
      child: widget.vinyl ? buildVinyl() : buildFloatingCover(),
    );

    if (widget.onToggleStyle == null) return stage;
    // A pressable, not a bare gesture: the flip must be reachable by keyboard
    // and remote too — a GestureDetector never enters the focus tree, so TV
    // viewers had no path to the style at all — and the ring makes the
    // landing visible (the HeroPlayDisc's rule). DsPressable carries the
    // pointer cursor and the screen-reader button semantics itself.
    return DsPressable(
      semanticLabel: context.t.common.stageStyleToggle,
      onPressed: widget.onToggleStyle,
      builder: (context, states, _) => DsFocusRing(
        focused: states.contains(WidgetState.focused),
        borderRadius: widget.vinyl
            ? BorderRadius.circular(size / 2)
            : BorderRadius.circular((size * 0.08).clamp(16.0, 26.0)),
        child: stage,
      ),
    );
  }
}

final class _VinylGroovesPainter extends CustomPainter {
  const _VinylGroovesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    // Matte obsidian base with diagonal light-catching specular sweep.
    final discPaint = Paint()
      ..shader = const SweepGradient(
        colors: [
          Color(0xFF151519),
          Color(0xFF282830),
          Color(0xFF121216),
          Color(0xFF1E1E24),
          Color(0xFF2E2E37),
          Color(0xFF141418),
        ],
        stops: [0.0, 0.18, 0.38, 0.56, 0.74, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, discPaint);

    // Subtle concentric vinyl micro-grooves.
    final groovePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.06);
    for (var factor = 0.68; factor <= 0.95; factor += 0.045) {
      canvas.drawCircle(center, radius * factor, groovePaint);
    }

    // Crisp outer rim highlight.
    canvas.drawCircle(
      center,
      radius - 0.8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.14),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

final class _TonearmPainter extends CustomPainter {
  const _TonearmPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final pivot = Offset(size.width * 0.52, size.height * 0.12);
    final elbow = Offset(size.width * 0.48, size.height * 0.64);
    final tip = Offset(size.width * 0.24, size.height * 0.88);

    // Shadow under the arm.
    final shadowPath = Path()
      ..moveTo(pivot.dx + 2, pivot.dy + 4)
      ..lineTo(elbow.dx + 2, elbow.dy + 4)
      ..lineTo(tip.dx + 2, tip.dy + 4);
    canvas.drawPath(
      shadowPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0x55000000),
    );

    // Brushed metallic arm tube.
    final armPath = Path()
      ..moveTo(pivot.dx, pivot.dy)
      ..lineTo(elbow.dx, elbow.dy)
      ..lineTo(tip.dx, tip.dy);
    canvas
      ..drawPath(
        armPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFFDADCE2),
      )
      ..drawCircle(tip, 5.5, Paint()..color = const Color(0xFF2B2D35))
      ..drawCircle(tip, 2.2, Paint()..color = accent)
      ..drawCircle(pivot, 11, Paint()..color = const Color(0xFF23252C))
      ..drawCircle(
        pivot,
        11,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0x66FFFFFF),
      )
      ..drawCircle(pivot, 4.5, Paint()..color = const Color(0xFFE5E7EE));
  }

  @override
  bool shouldRepaint(covariant _TonearmPainter oldDelegate) => oldDelegate.accent != accent;
}
