// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_deeplink_binding.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The process-wide deeplink binding, started by the app root.

@ProviderFor(musicDeeplinkBinding)
final musicDeeplinkBindingProvider = MusicDeeplinkBindingProvider._();

/// The process-wide deeplink binding, started by the app root.

final class MusicDeeplinkBindingProvider
    extends
        $FunctionalProvider<
          MusicDeeplinkBinding,
          MusicDeeplinkBinding,
          MusicDeeplinkBinding
        >
    with $Provider<MusicDeeplinkBinding> {
  /// The process-wide deeplink binding, started by the app root.
  MusicDeeplinkBindingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicDeeplinkBindingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicDeeplinkBindingHash();

  @$internal
  @override
  $ProviderElement<MusicDeeplinkBinding> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MusicDeeplinkBinding create(Ref ref) {
    return musicDeeplinkBinding(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicDeeplinkBinding value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicDeeplinkBinding>(value),
    );
  }
}

String _$musicDeeplinkBindingHash() =>
    r'2bed3a1c9703171e50bc4f8eb0055e02dc392233';
