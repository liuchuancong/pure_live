import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/shared/motion/pl_motion.dart';

/// A content crossfade in the house language: the old content fades out
/// quickly while the new one fades in over [PlDurations.normal] and rises
/// 8px — the same arrival a page push draws, kept for in-place swaps that
/// are not route pushes (a shell module change).
///
/// The child must carry a [Key] so the switcher can see it change. The
/// layout keeps the tight constraints of a plain child (a full-size
/// stack), so it can sit anywhere the content itself would. Reduce motion
/// turns the swap instant.
///
/// Never wrap a child whose subtree can be reparented by a [GlobalKey]
/// while the switcher could still be animating the old child out — the
/// key would live in two places at once. The shell's IPTV module is
/// unwrapped for exactly that reason.
final class PlCrossfadeSwitcher extends StatefulWidget {
  /// Crossfades whenever a differently-keyed [child] arrives.
  const PlCrossfadeSwitcher({required this.child, super.key});

  /// The content; keyed — see the class docs.
  final Widget child;

  @override
  State<PlCrossfadeSwitcher> createState() => _PlCrossfadeSwitcherState();
}

class _PlCrossfadeSwitcherState extends State<PlCrossfadeSwitcher> {
  @override
  Widget build(BuildContext context) {
    final motion = DsTheme.motionOf(context);
    return AnimatedSwitcher(
      duration: motion.reduced ? Duration.zero : PlDurations.normal,
      // The old content leaves at the theme's exit factor.
      reverseDuration: motion.exit(PlDurations.normal),
      switchInCurve: PlCurves.standard,
      switchOutCurve: PlCurves.accelerate,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) =>
              Transform.translate(offset: Offset(0, _kPlRise * (1 - animation.value)), child: child),
          child: child,
        ),
      ),
      // The default layout stacks loosely around a centre; the shell's
      // content wants the plain child's tight constraints, so the stack
      // expands instead.
      layoutBuilder: (currentChild, previousChildren) => Stack(
        fit: StackFit.expand,
        alignment: Alignment.center,
        children: [...previousChildren, ?currentChild],
      ),
      child: widget.child,
    );
  }
}

/// How far arriving content rises, in pixels — the same travel DsPageRoute
/// uses.
const double _kPlRise = 8;
