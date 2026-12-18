// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'route_observer.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The observer a window's router installs and its route-aware pages
/// subscribe to.
///
/// One per window: Flutter forbids attaching the same `NavigatorObserver` to
/// two navigators, and every window has its own navigator. The per-window
/// scope in `AppWindowRoot` overrides this; the root scope serves the
/// single-window (phone/TV) app.

@ProviderFor(routeObserver)
final routeObserverProvider = RouteObserverProvider._();

/// The observer a window's router installs and its route-aware pages
/// subscribe to.
///
/// One per window: Flutter forbids attaching the same `NavigatorObserver` to
/// two navigators, and every window has its own navigator. The per-window
/// scope in `AppWindowRoot` overrides this; the root scope serves the
/// single-window (phone/TV) app.

final class RouteObserverProvider
    extends
        $FunctionalProvider<
          RouteObserver<ModalRoute<void>>,
          RouteObserver<ModalRoute<void>>,
          RouteObserver<ModalRoute<void>>
        >
    with $Provider<RouteObserver<ModalRoute<void>>> {
  /// The observer a window's router installs and its route-aware pages
  /// subscribe to.
  ///
  /// One per window: Flutter forbids attaching the same `NavigatorObserver` to
  /// two navigators, and every window has its own navigator. The per-window
  /// scope in `AppWindowRoot` overrides this; the root scope serves the
  /// single-window (phone/TV) app.
  RouteObserverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'routeObserverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$routeObserverHash();

  @$internal
  @override
  $ProviderElement<RouteObserver<ModalRoute<void>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RouteObserver<ModalRoute<void>> create(Ref ref) {
    return routeObserver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RouteObserver<ModalRoute<void>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RouteObserver<ModalRoute<void>>>(
        value,
      ),
    );
  }
}

String _$routeObserverHash() => r'8a140576712c4c055d4a3133b12a4701081de63b';

/// The bookkeeper behind the shared-element flights (`PlSharedElementSource`
/// stage from it, targets read it, the observer drives it). One per window,
/// for the same reason the route observer is: each window's flights live on
/// its own navigator and overlay.

@ProviderFor(plFlightCoordinator)
final plFlightCoordinatorProvider = PlFlightCoordinatorProvider._();

/// The bookkeeper behind the shared-element flights (`PlSharedElementSource`
/// stage from it, targets read it, the observer drives it). One per window,
/// for the same reason the route observer is: each window's flights live on
/// its own navigator and overlay.

final class PlFlightCoordinatorProvider
    extends
        $FunctionalProvider<
          PlFlightCoordinator,
          PlFlightCoordinator,
          PlFlightCoordinator
        >
    with $Provider<PlFlightCoordinator> {
  /// The bookkeeper behind the shared-element flights (`PlSharedElementSource`
  /// stage from it, targets read it, the observer drives it). One per window,
  /// for the same reason the route observer is: each window's flights live on
  /// its own navigator and overlay.
  PlFlightCoordinatorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plFlightCoordinatorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plFlightCoordinatorHash();

  @$internal
  @override
  $ProviderElement<PlFlightCoordinator> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlFlightCoordinator create(Ref ref) {
    return plFlightCoordinator(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlFlightCoordinator value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlFlightCoordinator>(value),
    );
  }
}

String _$plFlightCoordinatorHash() =>
    r'546a8b28a0fb57b42ed8250618c20c324c52353b';

/// The navigator observer that binds staged handoffs to pushed routes. One
/// per window, next to [routeObserver].

@ProviderFor(plFlightObserver)
final plFlightObserverProvider = PlFlightObserverProvider._();

/// The navigator observer that binds staged handoffs to pushed routes. One
/// per window, next to [routeObserver].

final class PlFlightObserverProvider
    extends
        $FunctionalProvider<
          PlFlightObserver,
          PlFlightObserver,
          PlFlightObserver
        >
    with $Provider<PlFlightObserver> {
  /// The navigator observer that binds staged handoffs to pushed routes. One
  /// per window, next to [routeObserver].
  PlFlightObserverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plFlightObserverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plFlightObserverHash();

  @$internal
  @override
  $ProviderElement<PlFlightObserver> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlFlightObserver create(Ref ref) {
    return plFlightObserver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlFlightObserver value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlFlightObserver>(value),
    );
  }
}

String _$plFlightObserverHash() => r'f65c39ef2bcca27c410829c80df77486169cc377';
