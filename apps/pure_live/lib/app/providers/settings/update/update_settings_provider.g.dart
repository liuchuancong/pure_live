// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_settings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the app checks the release feed once at start.
///
/// The check is silent: its result lands in `versionCheckProvider`, which the
/// About page already renders. A failed automatic check never interrupts the
/// viewer; the About page keeps the manual check available.

@ProviderFor(UpdateSettingsController)
final updateSettingsProvider = UpdateSettingsControllerProvider._();

/// Whether the app checks the release feed once at start.
///
/// The check is silent: its result lands in `versionCheckProvider`, which the
/// About page already renders. A failed automatic check never interrupts the
/// viewer; the About page keeps the manual check available.
final class UpdateSettingsControllerProvider
    extends $NotifierProvider<UpdateSettingsController, bool> {
  /// Whether the app checks the release feed once at start.
  ///
  /// The check is silent: its result lands in `versionCheckProvider`, which the
  /// About page already renders. A failed automatic check never interrupts the
  /// viewer; the About page keeps the manual check available.
  UpdateSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'updateSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$updateSettingsControllerHash();

  @$internal
  @override
  UpdateSettingsController create() => UpdateSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$updateSettingsControllerHash() =>
    r'fc091b5766617204404ec92456af5593627af0d0';

/// Whether the app checks the release feed once at start.
///
/// The check is silent: its result lands in `versionCheckProvider`, which the
/// About page already renders. A failed automatic check never interrupts the
/// viewer; the About page keeps the manual check available.

abstract class _$UpdateSettingsController extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
