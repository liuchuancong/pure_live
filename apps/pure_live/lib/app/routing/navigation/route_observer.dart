import 'package:flutter/widgets.dart' show ModalRoute, RouteObserver;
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
