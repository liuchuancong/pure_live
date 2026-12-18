import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/shared/motion/pl_motion.dart';

/// The on-air tally: three bars dancing, the mark for the row whose media
/// is playing right now — the live module's rows, the IPTV channel list and
/// the music lists share it, one period ([PlLoops.onAirPulse]), one wave.
///
/// The bars are fixed pixels measured off the pulse, never fractions of the
/// incoming constraints — a row's trailing slot can hand down an unbounded
/// width, and a factor of infinity is how a past version brought the whole
/// list's layout down.
///
/// A paused tally settles to a still mark: bars dancing to no sound would
/// be a picture of a playback that is not happening. Reduce motion keeps
/// the still mark too — the tally marks the row without dancing for a
/// viewer who asked it not to.
final class PlOnAirEqualizer extends StatefulWidget {
  /// A tally for the media on air.
  const PlOnAirEqualizer({this.size = 16, this.color, this.paused = false, super.key});

  /// The dance box's edge.
  final double size;

  /// The bars' ink; the theme's accent by default.
  final Color? color;

  /// Whether the on-air media is paused: the bars hold a still mark then.
  final bool paused;

  @override
  State<PlOnAirEqualizer> createState() => _PlOnAirEqualizerState();
}

class _PlOnAirEqualizerState extends State<PlOnAirEqualizer> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: PlLoops.onAirPulse);

  /// Whether the theme asked for reduced motion, refreshed on dependency
  /// changes: the sync below runs from [initState]-adjacent phases where
  /// an inherited lookup is not allowed to add a dependency.
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = DsTheme.motionOf(context).reduced;
    _syncPulse();
  }

  @override
  void didUpdateWidget(PlOnAirEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paused != widget.paused) _syncPulse();
  }

  /// A running ticker keeps the frame pipeline alive at refresh rate; a
  /// paused tally — or one under reduce motion — stops it instead of
  /// ticking through an unchanged frame.
  void _syncPulse() {
    if (widget.paused || _reduced) {
      _pulse.stop();
    } else {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? DsTheme.colorsOf(context).accent;
    final bar = widget.size / 5.0;
    return ExcludeSemantics(
      // A decoration, not a control: the dancing bars carry no meaning for
      // a screen reader beyond the row they mark, and the pulse must not
      // read as a focusable something.
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) {
          // Zero while still: the middle bar reads tall, the pair beside it
          // mid — a tally that marks the row without pretending anything is
          // sounding.
          final t = _pulse.isAnimating ? _pulse.value : 0.0;
          return SizedBox(
            width: widget.size,
            height: widget.size,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final phase in const [0, 0.25, 0.5])
                  Container(
                    width: bar,
                    height: math.max(2, widget.size * (0.35 + 0.6 * (0.5 + 0.5 * math.sin((t + phase) * math.pi * 2)))),
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(1)),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
