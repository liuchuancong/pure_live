// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_download_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the music module's download preferences.

@ProviderFor(MusicDownloadSettingsController)
final musicDownloadSettingsProvider =
    MusicDownloadSettingsControllerProvider._();

/// Owns the music module's download preferences.
final class MusicDownloadSettingsControllerProvider
    extends
        $NotifierProvider<
          MusicDownloadSettingsController,
          MusicDownloadSettings
        > {
  /// Owns the music module's download preferences.
  MusicDownloadSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicDownloadSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicDownloadSettingsControllerHash();

  @$internal
  @override
  MusicDownloadSettingsController create() => MusicDownloadSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicDownloadSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicDownloadSettings>(value),
    );
  }
}

String _$musicDownloadSettingsControllerHash() =>
    r'2ec98e27b6ad2c20168045092e653cfd3f88f3ec';

/// Owns the music module's download preferences.

abstract class _$MusicDownloadSettingsController
    extends $Notifier<MusicDownloadSettings> {
  MusicDownloadSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicDownloadSettings, MusicDownloadSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicDownloadSettings, MusicDownloadSettings>,
              MusicDownloadSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
