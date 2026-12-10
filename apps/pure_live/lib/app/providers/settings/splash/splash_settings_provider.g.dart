// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'splash_settings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the app shows its startup mark before the shell.
///
/// The choice is read at boot, so changing it applies on the next start; the
/// splash overlay is owned by the root and never delays the first frame.

@ProviderFor(SplashSettingsController)
final splashSettingsProvider = SplashSettingsControllerProvider._();

/// Whether the app shows its startup mark before the shell.
///
/// The choice is read at boot, so changing it applies on the next start; the
/// splash overlay is owned by the root and never delays the first frame.
final class SplashSettingsControllerProvider
    extends $NotifierProvider<SplashSettingsController, bool> {
  /// Whether the app shows its startup mark before the shell.
  ///
  /// The choice is read at boot, so changing it applies on the next start; the
  /// splash overlay is owned by the root and never delays the first frame.
  SplashSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'splashSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$splashSettingsControllerHash();

  @$internal
  @override
  SplashSettingsController create() => SplashSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$splashSettingsControllerHash() =>
    r'e6aab4439a62e02d98835daa2a9d24ddaa216c0b';

/// Whether the app shows its startup mark before the shell.
///
/// The choice is read at boot, so changing it applies on the next start; the
/// splash overlay is owned by the root and never delays the first frame.

abstract class _$SplashSettingsController extends $Notifier<bool> {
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
