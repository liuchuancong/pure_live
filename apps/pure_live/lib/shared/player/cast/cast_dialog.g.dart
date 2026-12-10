// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cast_dialog.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's one DLNA casting controller: SSDP discovery and the AVTransport
/// commands behind media_core's [CastController]. Discovery starts on first
/// use and stops with the provider.

@ProviderFor(castController)
final castControllerProvider = CastControllerProvider._();

/// The app's one DLNA casting controller: SSDP discovery and the AVTransport
/// commands behind media_core's [CastController]. Discovery starts on first
/// use and stops with the provider.

final class CastControllerProvider
    extends $FunctionalProvider<CastController, CastController, CastController>
    with $Provider<CastController> {
  /// The app's one DLNA casting controller: SSDP discovery and the AVTransport
  /// commands behind media_core's [CastController]. Discovery starts on first
  /// use and stops with the provider.
  CastControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'castControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$castControllerHash();

  @$internal
  @override
  $ProviderElement<CastController> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CastController create(Ref ref) {
    return castController(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CastController value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CastController>(value),
    );
  }
}

String _$castControllerHash() => r'996cf4dd850add0e3a9aa11bdac444d0ddaeb68b';
