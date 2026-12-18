// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'playback_settings_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the playback preferences, persisted under `playback.*`; the room
/// controller applies them when a player handle arrives and the player
/// surface reads them live.

@ProviderFor(PlaybackSettingsController)
final playbackSettingsProvider = PlaybackSettingsControllerProvider._();

/// Owns the playback preferences, persisted under `playback.*`; the room
/// controller applies them when a player handle arrives and the player
/// surface reads them live.
final class PlaybackSettingsControllerProvider
    extends $NotifierProvider<PlaybackSettingsController, PlaybackSettings> {
  /// Owns the playback preferences, persisted under `playback.*`; the room
  /// controller applies them when a player handle arrives and the player
  /// surface reads them live.
  PlaybackSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playbackSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playbackSettingsControllerHash();

  @$internal
  @override
  PlaybackSettingsController create() => PlaybackSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaybackSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaybackSettings>(value),
    );
  }
}

String _$playbackSettingsControllerHash() =>
    r'f782ae73cd085777d45c42b5c887a42dc1c9991e';

/// Owns the playback preferences, persisted under `playback.*`; the room
/// controller applies them when a player handle arrives and the player
/// surface reads them live.

abstract class _$PlaybackSettingsController
    extends $Notifier<PlaybackSettings> {
  PlaybackSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PlaybackSettings, PlaybackSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PlaybackSettings, PlaybackSettings>,
              PlaybackSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
