// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the station's opening rendition.

@ProviderFor(HongguoSettingsController)
final hongguoSettingsProvider = HongguoSettingsControllerProvider._();

/// Owns the station's opening rendition.
final class HongguoSettingsControllerProvider
    extends $NotifierProvider<HongguoSettingsController, HongguoSettings> {
  /// Owns the station's opening rendition.
  HongguoSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoSettingsControllerHash();

  @$internal
  @override
  HongguoSettingsController create() => HongguoSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoSettings>(value),
    );
  }
}

String _$hongguoSettingsControllerHash() =>
    r'8ba55b77c2468e2e23b4081abddd4fc8162aa8be';

/// Owns the station's opening rendition.

abstract class _$HongguoSettingsController extends $Notifier<HongguoSettings> {
  HongguoSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HongguoSettings, HongguoSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoSettings, HongguoSettings>,
              HongguoSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
