import 'package:flutter/widgets.dart' show ModalRoute, Route, RouteObserver;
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
AppRouteObserver routeObserver(Ref ref) => AppRouteObserver();

/// The app's route observer: the stock one's events, and the one fact they
/// leave out — which route covered a page.
///
/// `RouteAware` says a page was covered, not by what, and a panel and a
/// dialog are routes too: a player page that pauses on every cover stops for
/// its own coin panel. [coveringOf] hands a subscriber the route standing
/// over it, so it can tell a modal laid over it (not opaque) from a page
/// that took its place.
final class AppRouteObserver extends RouteObserver<ModalRoute<void>> {
  /// The route that last covered a page, held weakly: the entry goes with
  /// the page it names.
  final Expando<ModalRoute<void>> _covering = Expando('covering');

  /// The route standing over [page] since its last cover.
  ModalRoute<void>? coveringOf(ModalRoute<void> page) => _covering[page];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // Written before the subscribers hear of it: a `didPushNext` reads it.
    if (previousRoute case final ModalRoute<void> page?) {
      if (route case final ModalRoute<void> cover) _covering[page] = cover;
    }
    super.didPush(route, previousRoute);
  }
}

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
