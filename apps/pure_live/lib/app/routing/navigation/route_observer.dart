import 'package:flutter/widgets.dart' show ModalRoute, RouteObserver;
import 'package:pure_live/shared/motion/pl_shared_element.dart' show PlFlightCoordinator, PlFlightObserver;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'route_observer.g.dart';

/// The observer a window's router installs and its route-aware pages
/// subscribe to.
///
/// One per window: Flutter forbids attaching the same `NavigatorObserver` to
/// two navigators, and every window has its own navigator. The per-window
/// scope in `AppWindowRoot` overrides this; the root scope serves the
/// single-window (phone/TV) app.
@Riverpod(keepAlive: true)
RouteObserver<ModalRoute<void>> routeObserver(Ref ref) => RouteObserver<ModalRoute<void>>();

/// The bookkeeper behind the shared-element flights (`PlSharedElementSource`
/// stage from it, targets read it, the observer drives it). One per window,
/// for the same reason the route observer is: each window's flights live on
/// its own navigator and overlay.
@Riverpod(keepAlive: true)
PlFlightCoordinator plFlightCoordinator(Ref ref) {
  final coordinator = PlFlightCoordinator();
  ref.onDispose(coordinator.dispose);
  return coordinator;
}

/// The navigator observer that binds staged handoffs to pushed routes. One
/// per window, next to [routeObserver].
@Riverpod(keepAlive: true)
PlFlightObserver plFlightObserver(Ref ref) => PlFlightObserver(ref.watch(plFlightCoordinatorProvider));
