/// The app's page transitions: the navigation language that go_router
/// delivers through custom [Page]s.
///
/// `DsApp` boots a `WidgetsApp.router`, which has no Material
/// `pageTransitionsTheme` to hook and whose go_router default is
/// `NoTransitionPage` — without this module every push is an instant swap
/// while dialogs spring. The routes answer with one language:
///
/// - **Shared axis** ([PlSharedAxisPage]) — a drill-in. The new page slides
///   24px along the reading direction while fading in on the tone spring;
///   the page below gives way with a small parallax shift; popping plays
///   the reverse. This is every detail page: a room, a VOD season, a music
///   album, a settings section.
/// - **Fade through** ([PlFadeThroughPage]) — a non-spatial arrival. The
///   page fades in while settling from 96% scale; the page below stays
///   put. This is a utility page: an import, a web search.
/// - **Static** ([PlStaticPage]) — no transition, for routes that must not
///   remount or animate: the IPTV play route keeps its stable key so a zap
///   re-aims one engine in place.
///
/// Everything follows the theme's motion (`DsTheme` above the navigator,
/// where `DsApp` puts it): the slide rides the move spring, the fade the
/// tone spring, and with reduce motion on — or on TV, where focus moves
/// are not spatial gestures — only the fade remains. The route objects
/// read the theme live, like `DsPageRoute` does, so a theme or
/// reduce-motion change reaches already-created routes.
library;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:pure_live/app/configuration/env.dart';

/// How far a shared-axis page travels while it arrives, in pixels.
const double _kPlSlideDistance = 24;

/// How far the page below shifts while a page arrives over it, in pixels.
const double _kPlParallaxDistance = 16;

/// Where a shared-axis page starts its scale, as a fraction. A 24px slide
/// alone reads as a nudge; the slight scale adds the depth.
const double _kPlSlideStartScale = 0.98;

/// The scale a fade-through page settles down from.
const double _kPlFadeThroughStartScale = 0.96;

/// The page base the animated routes draw their content from.
abstract class _PlAnimatedPage<T> extends Page<T> {
  /// Creates the page showing [child].
  const _PlAnimatedPage({required this.child, super.key, super.name, super.restorationId});

  /// The page's widget tree.
  final Widget child;
}

/// A drill-in push: the page slides in along the reading direction while
/// fading, the page below parallaxes away, and pop reverses both.
///
/// Apply to typed routes with [PlSharedAxisRoute]; hand-written routes put
/// one in `pageBuilder`. The theme drives every timing — see the library
/// docs.
final class PlSharedAxisPage<T> extends _PlAnimatedPage<T> {
  /// Creates the page showing [child].
  const PlSharedAxisPage({required super.child, super.key, super.name, super.restorationId});

  @override
  Route<T> createRoute(BuildContext context) => _PlSharedAxisRoute<T>(page: this);
}

/// A non-spatial arrival: the page fades in while settling from 96%
/// scale, and the page below never moves. For utility pages that are not
/// a step deeper — an import, a web search.
final class PlFadeThroughPage<T> extends _PlAnimatedPage<T> {
  /// Creates the page showing [child].
  const PlFadeThroughPage({required super.child, super.key, super.name, super.restorationId});

  @override
  Route<T> createRoute(BuildContext context) => _PlFadeThroughRoute<T>(page: this);
}

/// No transition: the route swaps in place. The named answer for pages
/// whose identity must survive a re-aim — the IPTV play route's stable key
/// keeps one engine across a zap, and a fade would only delay it.
final class PlStaticPage<T> extends NoTransitionPage<T> {
  /// Creates the page showing [child].
  const PlStaticPage({required super.child, super.key, super.name, super.restorationId});
}

/// Gives a typed route the shared-axis push. The generated mixin provides
/// `build`; this overrides `buildPage` to wrap it in [PlSharedAxisPage]:
///
/// ```dart
/// final class RoomRoute extends GoRouteData with $RoomRoute, PlSharedAxisRoute {
///   @override
///   Widget build(BuildContext context, GoRouterState state) => const RoomPage();
/// }
/// ```
mixin PlSharedAxisRoute on GoRouteData {
  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) => PlSharedAxisPage<void>(
    key: state.pageKey,
    name: state.uri.path,
    child: build(context, state),
  );
}

/// The shared-axis push for a hand-written route's `pageBuilder`:
///
/// ```dart
/// GoRoute(
///   path: RouteNames.room,
///   pageBuilder: (context, state) => plSharedAxisPage(const RoomPage(), state),
/// )
/// ```
PlSharedAxisPage<void> plSharedAxisPage(Widget child, GoRouterState state) =>
    PlSharedAxisPage<void>(key: state.pageKey, name: state.uri.path, child: child);

/// The fade-through arrival for a hand-written route's `pageBuilder` —
/// a utility page that is not a step deeper.
PlFadeThroughPage<void> plFadeThroughPage(Widget child, GoRouterState state) =>
    PlFadeThroughPage<void>(key: state.pageKey, name: state.uri.path, child: child);

/// The shared part of the two animated routes: theme-driven durations
/// (movement on the move spring's settle, a fade under reduce motion),
/// the tone fade inside the movement window, and the flipped tone curve on
/// the way out — the same math `DsPageRoute` draws its rise with.
abstract class _PlAnimatedRoute<T> extends PageRoute<T> {
  _PlAnimatedRoute({required _PlAnimatedPage<T> page}) : super(settings: page);

  /// The page this route was created from.
  _PlAnimatedPage<T> get _page => settings as _PlAnimatedPage<T>;

  /// The theme's motion, read from the navigator the way `DsPageRoute`
  /// reads it: the route outlives theme changes, so the timings and curves
  /// are fetched per use rather than cached at construction.
  DsMotion get _motion =>
      navigator?.context.getInheritedWidgetOfExactType<DsTheme>()?.data.motion ?? const DsMotion();

  @override
  bool get opaque => true;

  @override
  bool get maintainState => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => _motion.reduced ? _motion.toneDuration : _motion.moveDuration;

  @override
  Duration get reverseTransitionDuration => _motion.toneDuration;

  /// Whether this route's arrival carries movement. Reduce motion and TV
  /// both strip it: the first because the platform asked, the second
  /// because a remote's navigation is not a spatial gesture.
  bool get _travels => !_motion.reduced && !Env.isTv;

  // The curved animations live as long as the route: they listen to the
  // route's animation and must be disposed (the same shape DsPageRoute
  // keeps).
  Animation<double>? _parent;
  Animation<double>? _secondaryParent;
  DsMotion? _curvesMotion;
  CurvedAnimation? _fade;
  CurvedAnimation? _move;
  CurvedAnimation? _parallax;

  void _curves(Animation<double> parent, Animation<double> secondary, DsMotion motion) {
    if (identical(parent, _parent) && identical(secondary, _secondaryParent) && motion == _curvesMotion) return;
    _disposeCurves();
    _parent = parent;
    _secondaryParent = secondary;
    _curvesMotion = motion;
    final total = transitionDuration.inMicroseconds;
    // The fade settles on the tone spring's own time, inside the longer
    // movement — the same interval DsPageRoute fades its rise with.
    final fadeEnd = total == 0 ? 1.0 : (motion.toneDuration.inMicroseconds / total).clamp(0.0, 1.0);
    final leave = motion.toneCurve.flipped;
    _fade = CurvedAnimation(parent: parent, curve: Interval(0, fadeEnd, curve: motion.toneCurve), reverseCurve: leave);
    _move = CurvedAnimation(parent: parent, curve: motion.moveCurve, reverseCurve: leave);
    // The parallax of this route while another page arrives over it: the
    // page gives way on the move spring, and comes back as the page above
    // pops.
    _parallax = CurvedAnimation(parent: secondary, curve: motion.moveCurve, reverseCurve: leave);
  }

  void _disposeCurves() {
    _fade?.dispose();
    _move?.dispose();
    _parallax?.dispose();
    _fade = _move = _parallax = null;
  }

  @override
  void dispose() {
    _disposeCurves();
    super.dispose();
  }

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      Semantics(scopesRoute: true, explicitChildNodes: true, child: _page.child);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final motion = DsTheme.motionOf(context);
    _curves(animation, secondaryAnimation, motion);
    // The parallax: under reduce motion or on TV the page below stays put.
    var wrapped = child;
    if (_travels) {
      wrapped = AnimatedBuilder(
        animation: _parallax!,
        builder: (context, child) {
          final dir = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
          return Transform.translate(offset: Offset(-_kPlParallaxDistance * dir * _parallax!.value, 0), child: child);
        },
        child: child,
      );
    }
    return animate(context, animation, secondaryAnimation, wrapped);
  }

  /// The route's own arrival and departure, over whatever
  /// [buildTransitions] already wrapped [child] in.
  Widget animate(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child);
}

/// The shared-axis arrival: slide [_kPlSlideDistance] along the reading
/// direction from [_kPlSlideStartScale] while the tone fade plays; pop
/// reverses with the flipped tone curve.
final class _PlSharedAxisRoute<T> extends _PlAnimatedRoute<T> {
  _PlSharedAxisRoute({required super.page});

  @override
  Widget animate(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (!_travels) {
      // Only the fade remains.
      return FadeTransition(opacity: _fade!, child: child);
    }
    final dir = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final move = _move!.value;
        final travel = _kPlSlideDistance * (1 - move) * dir;
        final scale = _kPlSlideStartScale + (1 - _kPlSlideStartScale) * move;
        return Transform.translate(
          offset: Offset(travel, 0),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(scale, scale, 1),
            child: Opacity(opacity: _fade!.value, child: child),
          ),
        );
      },
      child: child,
    );
  }
}

/// The fade-through arrival: fade in while settling from
/// [_kPlFadeThroughStartScale]; under reduce motion the fade is all there
/// is, which this transition already is.
final class _PlFadeThroughRoute<T> extends _PlAnimatedRoute<T> {
  _PlFadeThroughRoute({required super.page});

  @override
  Widget animate(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final settle = _travels ? _move!.value : 1.0;
        final scale = _kPlFadeThroughStartScale + (1 - _kPlFadeThroughStartScale) * settle;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(scale, scale, 1),
          child: Opacity(opacity: _fade!.value, child: child),
        );
      },
      child: child,
    );
  }
}
