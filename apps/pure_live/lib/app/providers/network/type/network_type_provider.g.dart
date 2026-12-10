// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_type_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the last reading says the device has a usable connection.

@ProviderFor(isOnline)
final isOnlineProvider = IsOnlineProvider._();

/// Whether the last reading says the device has a usable connection.

final class IsOnlineProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the last reading says the device has a usable connection.
  IsOnlineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isOnlineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isOnlineHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isOnline(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isOnlineHash() => r'107b88dd915857786b8bba8aa4b718e3ca00f05d';

/// Keeps a live reading of the device's network interfaces for the quality
/// policy and the settings capability gate.
///
/// All platform work stays in live_device; this controller only remembers the
/// latest normalized reading. The reference asks the same question when a
/// room opens: is the device on a cellular interface right now?

@ProviderFor(NetworkTypeController)
final networkTypeProvider = NetworkTypeControllerProvider._();

/// Keeps a live reading of the device's network interfaces for the quality
/// policy and the settings capability gate.
///
/// All platform work stays in live_device; this controller only remembers the
/// latest normalized reading. The reference asks the same question when a
/// room opens: is the device on a cellular interface right now?
final class NetworkTypeControllerProvider
    extends $NotifierProvider<NetworkTypeController, NetworkTypeState> {
  /// Keeps a live reading of the device's network interfaces for the quality
  /// policy and the settings capability gate.
  ///
  /// All platform work stays in live_device; this controller only remembers the
  /// latest normalized reading. The reference asks the same question when a
  /// room opens: is the device on a cellular interface right now?
  NetworkTypeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'networkTypeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$networkTypeControllerHash();

  @$internal
  @override
  NetworkTypeController create() => NetworkTypeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NetworkTypeState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NetworkTypeState>(value),
    );
  }
}

String _$networkTypeControllerHash() =>
    r'b10b9fcc7fe887a3b68d4faa649e68133e06a08d';

/// Keeps a live reading of the device's network interfaces for the quality
/// policy and the settings capability gate.
///
/// All platform work stays in live_device; this controller only remembers the
/// latest normalized reading. The reference asks the same question when a
/// room opens: is the device on a cellular interface right now?

abstract class _$NetworkTypeController extends $Notifier<NetworkTypeState> {
  NetworkTypeState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<NetworkTypeState, NetworkTypeState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<NetworkTypeState, NetworkTypeState>,
              NetworkTypeState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
