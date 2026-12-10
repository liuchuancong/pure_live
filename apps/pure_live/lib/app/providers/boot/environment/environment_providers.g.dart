// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'environment_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The boot's platform snapshot; only the bootstrap can produce it, so
/// `main` overrides this and everything downstream reads it as a fact.

@ProviderFor(platformRuntime)
final platformRuntimeProvider = PlatformRuntimeProvider._();

/// The boot's platform snapshot; only the bootstrap can produce it, so
/// `main` overrides this and everything downstream reads it as a fact.

final class PlatformRuntimeProvider
    extends
        $FunctionalProvider<PlatformRuntime, PlatformRuntime, PlatformRuntime>
    with $Provider<PlatformRuntime> {
  /// The boot's platform snapshot; only the bootstrap can produce it, so
  /// `main` overrides this and everything downstream reads it as a fact.
  PlatformRuntimeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'platformRuntimeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$platformRuntimeHash();

  @$internal
  @override
  $ProviderElement<PlatformRuntime> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlatformRuntime create(Ref ref) {
    return platformRuntime(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlatformRuntime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlatformRuntime>(value),
    );
  }
}

String _$platformRuntimeHash() => r'81978604811990e2b436bc1ee2eaa68426c03ca8';

/// The app-boundary injection for device and capability policy. Window and
/// container measurements stay in each view's adaptive layout scope.

@ProviderFor(adaptiveDevice)
final adaptiveDeviceProvider = AdaptiveDeviceProvider._();

/// The app-boundary injection for device and capability policy. Window and
/// container measurements stay in each view's adaptive layout scope.

final class AdaptiveDeviceProvider
    extends
        $FunctionalProvider<
          AdaptiveDeviceFacts,
          AdaptiveDeviceFacts,
          AdaptiveDeviceFacts
        >
    with $Provider<AdaptiveDeviceFacts> {
  /// The app-boundary injection for device and capability policy. Window and
  /// container measurements stay in each view's adaptive layout scope.
  AdaptiveDeviceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adaptiveDeviceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adaptiveDeviceHash();

  @$internal
  @override
  $ProviderElement<AdaptiveDeviceFacts> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AdaptiveDeviceFacts create(Ref ref) {
    return adaptiveDevice(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdaptiveDeviceFacts value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdaptiveDeviceFacts>(value),
    );
  }
}

String _$adaptiveDeviceHash() => r'e8702d0dac80216ba794b5bb2af6b28d30c6e226';

/// The OS family this process runs on, read through the boot snapshot.

@ProviderFor(platformKind)
final platformKindProvider = PlatformKindProvider._();

/// The OS family this process runs on, read through the boot snapshot.

final class PlatformKindProvider
    extends $FunctionalProvider<PlatformKind, PlatformKind, PlatformKind>
    with $Provider<PlatformKind> {
  /// The OS family this process runs on, read through the boot snapshot.
  PlatformKindProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'platformKindProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$platformKindHash();

  @$internal
  @override
  $ProviderElement<PlatformKind> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlatformKind create(Ref ref) {
    return platformKind(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlatformKind value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlatformKind>(value),
    );
  }
}

String _$platformKindHash() => r'dc30b3d15d2f111870c533c2ba27fa15883d501a';

/// The device this process runs on, from the boot snapshot.

@ProviderFor(deviceProfile)
final deviceProfileProvider = DeviceProfileProvider._();

/// The device this process runs on, from the boot snapshot.

final class DeviceProfileProvider
    extends $FunctionalProvider<DeviceProfile, DeviceProfile, DeviceProfile>
    with $Provider<DeviceProfile> {
  /// The device this process runs on, from the boot snapshot.
  DeviceProfileProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceProfileProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceProfileHash();

  @$internal
  @override
  $ProviderElement<DeviceProfile> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DeviceProfile create(Ref ref) {
    return deviceProfile(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceProfile value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceProfile>(value),
    );
  }
}

String _$deviceProfileHash() => r'581e4f23a10b95f719f54a03f6492ba88ad4d538';
