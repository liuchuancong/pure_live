// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_playback_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the station's playback choices.

@ProviderFor(VodPlaybackSettingsController)
final vodPlaybackSettingsProvider = VodPlaybackSettingsControllerProvider._();

/// Owns the station's playback choices.
final class VodPlaybackSettingsControllerProvider
    extends
        $NotifierProvider<VodPlaybackSettingsController, VodPlaybackSettings> {
  /// Owns the station's playback choices.
  VodPlaybackSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodPlaybackSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodPlaybackSettingsControllerHash();

  @$internal
  @override
  VodPlaybackSettingsController create() => VodPlaybackSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodPlaybackSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodPlaybackSettings>(value),
    );
  }
}

String _$vodPlaybackSettingsControllerHash() =>
    r'4bdef73054e03b31038e2f48a1c3232240003d42';

/// Owns the station's playback choices.

abstract class _$VodPlaybackSettingsController
    extends $Notifier<VodPlaybackSettings> {
  VodPlaybackSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodPlaybackSettings, VodPlaybackSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodPlaybackSettings, VodPlaybackSettings>,
              VodPlaybackSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
