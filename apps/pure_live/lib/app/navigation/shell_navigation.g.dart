// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shell_navigation.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The bridge, one per container (per window).

@ProviderFor(shellSelectionBridge)
final shellSelectionBridgeProvider = ShellSelectionBridgeProvider._();

/// The bridge, one per container (per window).

final class ShellSelectionBridgeProvider
    extends
        $FunctionalProvider<
          ShellSelectionBridge,
          ShellSelectionBridge,
          ShellSelectionBridge
        >
    with $Provider<ShellSelectionBridge> {
  /// The bridge, one per container (per window).
  ShellSelectionBridgeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shellSelectionBridgeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shellSelectionBridgeHash();

  @$internal
  @override
  $ProviderElement<ShellSelectionBridge> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ShellSelectionBridge create(Ref ref) {
    return shellSelectionBridge(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShellSelectionBridge value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShellSelectionBridge>(value),
    );
  }
}

String _$shellSelectionBridgeHash() =>
    r'a223e9094fbd9d432922e482bebc12fd5e6cb15f';
