// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_client.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The official client the station's feeds ask.

@ProviderFor(hongguoClient)
final hongguoClientProvider = HongguoClientProvider._();

/// The official client the station's feeds ask.

final class HongguoClientProvider
    extends
        $FunctionalProvider<
          HongguoOfficialClient,
          HongguoOfficialClient,
          HongguoOfficialClient
        >
    with $Provider<HongguoOfficialClient> {
  /// The official client the station's feeds ask.
  HongguoClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoClientHash();

  @$internal
  @override
  $ProviderElement<HongguoOfficialClient> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HongguoOfficialClient create(Ref ref) {
    return hongguoClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoOfficialClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoOfficialClient>(value),
    );
  }
}

String _$hongguoClientHash() => r'2fab288bcd004b5d8b9c020e21ded980aa1906af';

/// The local decrypting proxy the player's episodes stream through.

@ProviderFor(hongguoStreamProxy)
final hongguoStreamProxyProvider = HongguoStreamProxyProvider._();

/// The local decrypting proxy the player's episodes stream through.

final class HongguoStreamProxyProvider
    extends
        $FunctionalProvider<
          HongguoStreamProxy,
          HongguoStreamProxy,
          HongguoStreamProxy
        >
    with $Provider<HongguoStreamProxy> {
  /// The local decrypting proxy the player's episodes stream through.
  HongguoStreamProxyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoStreamProxyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoStreamProxyHash();

  @$internal
  @override
  $ProviderElement<HongguoStreamProxy> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HongguoStreamProxy create(Ref ref) {
    return hongguoStreamProxy(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoStreamProxy value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoStreamProxy>(value),
    );
  }
}

String _$hongguoStreamProxyHash() =>
    r'e930f14664ab6d06cfaab1ce0fff39c063f319aa';
