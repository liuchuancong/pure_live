// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_lyric_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the music module's lyric-panel preferences.

@ProviderFor(MusicLyricsSettingsController)
final musicLyricsSettingsProvider = MusicLyricsSettingsControllerProvider._();

/// Owns the music module's lyric-panel preferences.
final class MusicLyricsSettingsControllerProvider
    extends
        $NotifierProvider<MusicLyricsSettingsController, MusicLyricsSettings> {
  /// Owns the music module's lyric-panel preferences.
  MusicLyricsSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicLyricsSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicLyricsSettingsControllerHash();

  @$internal
  @override
  MusicLyricsSettingsController create() => MusicLyricsSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicLyricsSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicLyricsSettings>(value),
    );
  }
}

String _$musicLyricsSettingsControllerHash() =>
    r'd29c32c845bbc1911b05f7380013ca6b563fe19b';

/// Owns the music module's lyric-panel preferences.

abstract class _$MusicLyricsSettingsController
    extends $Notifier<MusicLyricsSettings> {
  MusicLyricsSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicLyricsSettings, MusicLyricsSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicLyricsSettings, MusicLyricsSettings>,
              MusicLyricsSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
