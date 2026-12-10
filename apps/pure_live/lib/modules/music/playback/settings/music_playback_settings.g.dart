// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_playback_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the music module's playback preferences.

@ProviderFor(MusicPlaybackSettingsController)
final musicPlaybackSettingsProvider =
    MusicPlaybackSettingsControllerProvider._();

/// Owns the music module's playback preferences.
final class MusicPlaybackSettingsControllerProvider
    extends
        $NotifierProvider<
          MusicPlaybackSettingsController,
          MusicPlaybackSettings
        > {
  /// Owns the music module's playback preferences.
  MusicPlaybackSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicPlaybackSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicPlaybackSettingsControllerHash();

  @$internal
  @override
  MusicPlaybackSettingsController create() => MusicPlaybackSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicPlaybackSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicPlaybackSettings>(value),
    );
  }
}

String _$musicPlaybackSettingsControllerHash() =>
    r'ba32d855f5e62eff26984705c6cebd338e00ccc9';

/// Owns the music module's playback preferences.

abstract class _$MusicPlaybackSettingsController
    extends $Notifier<MusicPlaybackSettings> {
  MusicPlaybackSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicPlaybackSettings, MusicPlaybackSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicPlaybackSettings, MusicPlaybackSettings>,
              MusicPlaybackSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
