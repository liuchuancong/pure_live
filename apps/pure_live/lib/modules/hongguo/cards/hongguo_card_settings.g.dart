// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_card_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the series card's visibility under `interface.hongguoCard`.
///
/// Base, not final: a test substitutes the store write for an in-memory one,
/// since a write never lands under the widget test's clock.

@ProviderFor(HongguoCardSettingsController)
final hongguoCardSettingsProvider = HongguoCardSettingsControllerProvider._();

/// Owns the series card's visibility under `interface.hongguoCard`.
///
/// Base, not final: a test substitutes the store write for an in-memory one,
/// since a write never lands under the widget test's clock.
final class HongguoCardSettingsControllerProvider
    extends
        $NotifierProvider<
          HongguoCardSettingsController,
          HongguoCardVisibility
        > {
  /// Owns the series card's visibility under `interface.hongguoCard`.
  ///
  /// Base, not final: a test substitutes the store write for an in-memory one,
  /// since a write never lands under the widget test's clock.
  HongguoCardSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoCardSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoCardSettingsControllerHash();

  @$internal
  @override
  HongguoCardSettingsController create() => HongguoCardSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoCardVisibility value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoCardVisibility>(value),
    );
  }
}

String _$hongguoCardSettingsControllerHash() =>
    r'6add92a63b4c84413a5a19be92b0f8f3e792cbce';

/// Owns the series card's visibility under `interface.hongguoCard`.
///
/// Base, not final: a test substitutes the store write for an in-memory one,
/// since a write never lands under the widget test's clock.

abstract class _$HongguoCardSettingsController
    extends $Notifier<HongguoCardVisibility> {
  HongguoCardVisibility build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HongguoCardVisibility, HongguoCardVisibility>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoCardVisibility, HongguoCardVisibility>,
              HongguoCardVisibility,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
