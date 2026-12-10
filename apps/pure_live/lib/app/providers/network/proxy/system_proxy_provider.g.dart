// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'system_proxy_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The proxy the operating system itself is configured to use.
///
/// The reading is a probe of the machine, not of a store: it is taken once when
/// something first asks and re-taken when the network page is opened or the
/// user says so, because a proxy client that starts or stops while the app runs
/// is exactly the case this mode is for. Callers never wait for it — the first
/// answer is [SystemProxyStatus.probing], and anything built on it rebuilds
/// when the real value lands.

@ProviderFor(SystemProxyController)
final systemProxyProvider = SystemProxyControllerProvider._();

/// The proxy the operating system itself is configured to use.
///
/// The reading is a probe of the machine, not of a store: it is taken once when
/// something first asks and re-taken when the network page is opened or the
/// user says so, because a proxy client that starts or stops while the app runs
/// is exactly the case this mode is for. Callers never wait for it — the first
/// answer is [SystemProxyStatus.probing], and anything built on it rebuilds
/// when the real value lands.
final class SystemProxyControllerProvider
    extends $NotifierProvider<SystemProxyController, SystemProxyEndpoint> {
  /// The proxy the operating system itself is configured to use.
  ///
  /// The reading is a probe of the machine, not of a store: it is taken once when
  /// something first asks and re-taken when the network page is opened or the
  /// user says so, because a proxy client that starts or stops while the app runs
  /// is exactly the case this mode is for. Callers never wait for it — the first
  /// answer is [SystemProxyStatus.probing], and anything built on it rebuilds
  /// when the real value lands.
  SystemProxyControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'systemProxyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$systemProxyControllerHash();

  @$internal
  @override
  SystemProxyController create() => SystemProxyController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SystemProxyEndpoint value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SystemProxyEndpoint>(value),
    );
  }
}

String _$systemProxyControllerHash() =>
    r'77fc83484592ba9a9250c7071f7223de796041b5';

/// The proxy the operating system itself is configured to use.
///
/// The reading is a probe of the machine, not of a store: it is taken once when
/// something first asks and re-taken when the network page is opened or the
/// user says so, because a proxy client that starts or stops while the app runs
/// is exactly the case this mode is for. Callers never wait for it — the first
/// answer is [SystemProxyStatus.probing], and anything built on it rebuilds
/// when the real value lands.

abstract class _$SystemProxyController extends $Notifier<SystemProxyEndpoint> {
  SystemProxyEndpoint build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SystemProxyEndpoint, SystemProxyEndpoint>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SystemProxyEndpoint, SystemProxyEndpoint>,
              SystemProxyEndpoint,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
