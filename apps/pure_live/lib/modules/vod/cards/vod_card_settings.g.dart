// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_card_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the browse cards' visibility under `interface.vodCard`.

@ProviderFor(VodCardSettingsController)
final vodCardSettingsProvider = VodCardSettingsControllerProvider._();

/// Owns the browse cards' visibility under `interface.vodCard`.
final class VodCardSettingsControllerProvider
    extends $NotifierProvider<VodCardSettingsController, VodCardVisibility> {
  /// Owns the browse cards' visibility under `interface.vodCard`.
  VodCardSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodCardSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodCardSettingsControllerHash();

  @$internal
  @override
  VodCardSettingsController create() => VodCardSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodCardVisibility value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodCardVisibility>(value),
    );
  }
}

String _$vodCardSettingsControllerHash() =>
    r'4fc4c74e4e1c4364aed993f597d41bd00295aa76';

/// Owns the browse cards' visibility under `interface.vodCard`.

abstract class _$VodCardSettingsController
    extends $Notifier<VodCardVisibility> {
  VodCardVisibility build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodCardVisibility, VodCardVisibility>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodCardVisibility, VodCardVisibility>,
              VodCardVisibility,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
