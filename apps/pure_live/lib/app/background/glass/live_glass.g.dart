// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'live_glass.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The policy for the whole app: saved choices against the device's cost.

@ProviderFor(liveGlassPolicy)
final liveGlassPolicyProvider = LiveGlassPolicyProvider._();

/// The policy for the whole app: saved choices against the device's cost.

final class LiveGlassPolicyProvider
    extends
        $FunctionalProvider<LiveGlassPolicy, LiveGlassPolicy, LiveGlassPolicy>
    with $Provider<LiveGlassPolicy> {
  /// The policy for the whole app: saved choices against the device's cost.
  LiveGlassPolicyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'liveGlassPolicyProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$liveGlassPolicyHash();

  @$internal
  @override
  $ProviderElement<LiveGlassPolicy> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LiveGlassPolicy create(Ref ref) {
    return liveGlassPolicy(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LiveGlassPolicy value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LiveGlassPolicy>(value),
    );
  }
}

String _$liveGlassPolicyHash() => r'8cee56e287c285a50a916606e58d44d542266414';

/// The device's physical memory for the frost decision; null where the
/// platform reports none or the read fails.

@ProviderFor(deviceMemoryMegabytes)
final deviceMemoryMegabytesProvider = DeviceMemoryMegabytesProvider._();

/// The device's physical memory for the frost decision; null where the
/// platform reports none or the read fails.

final class DeviceMemoryMegabytesProvider
    extends $FunctionalProvider<AsyncValue<int?>, int?, FutureOr<int?>>
    with $FutureModifier<int?>, $FutureProvider<int?> {
  /// The device's physical memory for the frost decision; null where the
  /// platform reports none or the read fails.
  DeviceMemoryMegabytesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceMemoryMegabytesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceMemoryMegabytesHash();

  @$internal
  @override
  $FutureProviderElement<int?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int?> create(Ref ref) {
    return deviceMemoryMegabytes(ref);
  }
}

String _$deviceMemoryMegabytesHash() =>
    r'512a7ffc753283e24992d339960659be571ac9fd';
