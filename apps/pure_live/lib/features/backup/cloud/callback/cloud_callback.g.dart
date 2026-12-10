// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cloud_callback.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The callback binding.

@ProviderFor(cloudCallbackBinding)
final cloudCallbackBindingProvider = CloudCallbackBindingProvider._();

/// The callback binding.

final class CloudCallbackBindingProvider
    extends
        $FunctionalProvider<
          CloudCallbackBinding,
          CloudCallbackBinding,
          CloudCallbackBinding
        >
    with $Provider<CloudCallbackBinding> {
  /// The callback binding.
  CloudCallbackBindingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cloudCallbackBindingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cloudCallbackBindingHash();

  @$internal
  @override
  $ProviderElement<CloudCallbackBinding> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CloudCallbackBinding create(Ref ref) {
    return cloudCallbackBinding(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CloudCallbackBinding value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CloudCallbackBinding>(value),
    );
  }
}

String _$cloudCallbackBindingHash() =>
    r'fb1acd6eca36ee51dba3093f96cc254d9b0a246f';
