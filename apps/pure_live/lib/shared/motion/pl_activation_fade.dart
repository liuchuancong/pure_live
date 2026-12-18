import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/shared/motion/pl_motion.dart';

/// The content area's answer to a navigation switch that replaces content
/// in place — a shell branch change, a trail step. The new content fades
/// in from 55% while rising 8px on the quick token, so the swap reads as
/// one surface arriving rather than a hard cut.
///
/// The animation replays whenever [activation] changes; it never plays on
/// the first build, and reduce motion turns it into an instant swap.
/// Content that the navigator pushes as a route is not wrapped in this —
/// routes answer with the page transitions of `PlSharedAxisPage`.
final class PlActivationFade extends StatefulWidget {
  /// Wraps [child], replaying the fade when [activation] changes.
  const PlActivationFade({required this.activation, required this.child, super.key});

  /// The generation of the content; bump it to replay the arrival.
  final int activation;

  /// The content area.
  final Widget child;

  @override
  State<PlActivationFade> createState() => _PlActivationFadeState();
}

class _PlActivationFadeState extends State<PlActivationFade> with SingleTickerProviderStateMixin {
  // The controller starts settled: the first content arrives without a
  // transition, like AnimatedSwitcher's first child.
  late final AnimationController _controller = AnimationController(vsync: this, duration: PlDurations.quick)..value = 1;
  late final CurvedAnimation _curve = CurvedAnimation(parent: _controller, curve: PlCurves.standard);

  /// Whether the theme asked for reduced motion, refreshed on dependency
  /// changes: the replay below runs from [didUpdateWidget], where an
  /// inherited lookup is not allowed to add a dependency.
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = DsTheme.motionOf(context).reduced;
  }

  @override
  void didUpdateWidget(PlActivationFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activation != oldWidget.activation) {
      // Reduce motion: a zero duration completes at once, so the fade
      // never plays.
      _controller.duration = _reduced ? Duration.zero : PlDurations.quick;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.55, end: 1).animate(_curve),
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) => Transform.translate(offset: Offset(0, _kPlRise * (1 - _curve.value)), child: child),
        child: widget.child,
      ),
    );
  }
}

/// How far arriving content rises, in pixels — the same travel DsPageRoute
/// uses.
const double _kPlRise = 8;
