// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'huya_material.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The material library's client over the shared transport.
///
/// The library's pages are server-rendered like the video site's, so they ask
/// as the same desktop browser over the same `api` profile, and the proxy
/// story stays the app shell's business. Nothing there asks for a login.

@ProviderFor(huyaMaterialApi)
final huyaMaterialApiProvider = HuyaMaterialApiProvider._();

/// The material library's client over the shared transport.
///
/// The library's pages are server-rendered like the video site's, so they ask
/// as the same desktop browser over the same `api` profile, and the proxy
/// story stays the app shell's business. Nothing there asks for a login.

final class HuyaMaterialApiProvider
    extends
        $FunctionalProvider<HuyaMaterialApi, HuyaMaterialApi, HuyaMaterialApi>
    with $Provider<HuyaMaterialApi> {
  /// The material library's client over the shared transport.
  ///
  /// The library's pages are server-rendered like the video site's, so they ask
  /// as the same desktop browser over the same `api` profile, and the proxy
  /// story stays the app shell's business. Nothing there asks for a login.
  HuyaMaterialApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaMaterialApiProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaMaterialApiHash();

  @$internal
  @override
  $ProviderElement<HuyaMaterialApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HuyaMaterialApi create(Ref ref) {
    return huyaMaterialApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HuyaMaterialApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HuyaMaterialApi>(value),
    );
  }
}

String _$huyaMaterialApiHash() => r'6d92796d57044593eec53d93b512c02b3661499d';

/// The material library: its landing page, one stand at a time, and its own
/// search. Every shelf is one server-rendered page read whole.

@ProviderFor(HuyaMaterialController)
final huyaMaterialProvider = HuyaMaterialControllerProvider._();

/// The material library: its landing page, one stand at a time, and its own
/// search. Every shelf is one server-rendered page read whole.
final class HuyaMaterialControllerProvider
    extends $NotifierProvider<HuyaMaterialController, HuyaMaterialState> {
  /// The material library: its landing page, one stand at a time, and its own
  /// search. Every shelf is one server-rendered page read whole.
  HuyaMaterialControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaMaterialProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaMaterialControllerHash();

  @$internal
  @override
  HuyaMaterialController create() => HuyaMaterialController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HuyaMaterialState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HuyaMaterialState>(value),
    );
  }
}

String _$huyaMaterialControllerHash() =>
    r'd6f16bbf2761cc06a014f57cd0a3a65351220c3c';

/// The material library: its landing page, one stand at a time, and its own
/// search. Every shelf is one server-rendered page read whole.

abstract class _$HuyaMaterialController extends $Notifier<HuyaMaterialState> {
  HuyaMaterialState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HuyaMaterialState, HuyaMaterialState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HuyaMaterialState, HuyaMaterialState>,
              HuyaMaterialState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
