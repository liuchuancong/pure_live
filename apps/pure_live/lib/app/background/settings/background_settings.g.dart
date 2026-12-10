// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'background_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the background choices and copies picked files into the app's own
/// data area, so a picked file survives its picker's temporary location.

@ProviderFor(BackgroundSettingsController)
final backgroundSettingsProvider = BackgroundSettingsControllerProvider._();

/// Owns the background choices and copies picked files into the app's own
/// data area, so a picked file survives its picker's temporary location.
final class BackgroundSettingsControllerProvider
    extends
        $NotifierProvider<BackgroundSettingsController, BackgroundSettings> {
  /// Owns the background choices and copies picked files into the app's own
  /// data area, so a picked file survives its picker's temporary location.
  BackgroundSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundSettingsControllerHash();

  @$internal
  @override
  BackgroundSettingsController create() => BackgroundSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackgroundSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackgroundSettings>(value),
    );
  }
}

String _$backgroundSettingsControllerHash() =>
    r'41d43e572bc6d20752cb48c21620667eee75cbca';

/// Owns the background choices and copies picked files into the app's own
/// data area, so a picked file survives its picker's temporary location.

abstract class _$BackgroundSettingsController
    extends $Notifier<BackgroundSettings> {
  BackgroundSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BackgroundSettings, BackgroundSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BackgroundSettings, BackgroundSettings>,
              BackgroundSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
