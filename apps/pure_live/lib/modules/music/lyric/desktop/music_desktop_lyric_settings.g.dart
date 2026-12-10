// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_desktop_lyric_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the music module's desktop-lyric preferences.

@ProviderFor(MusicDesktopLyricsSettingsController)
final musicDesktopLyricsSettingsProvider =
    MusicDesktopLyricsSettingsControllerProvider._();

/// Owns the music module's desktop-lyric preferences.
final class MusicDesktopLyricsSettingsControllerProvider
    extends
        $NotifierProvider<
          MusicDesktopLyricsSettingsController,
          MusicDesktopLyricsSettings
        > {
  /// Owns the music module's desktop-lyric preferences.
  MusicDesktopLyricsSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicDesktopLyricsSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$musicDesktopLyricsSettingsControllerHash();

  @$internal
  @override
  MusicDesktopLyricsSettingsController create() =>
      MusicDesktopLyricsSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicDesktopLyricsSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicDesktopLyricsSettings>(value),
    );
  }
}

String _$musicDesktopLyricsSettingsControllerHash() =>
    r'4cbe81aebd2259233b8292c62f7e366f1039d941';

/// Owns the music module's desktop-lyric preferences.

abstract class _$MusicDesktopLyricsSettingsController
    extends $Notifier<MusicDesktopLyricsSettings> {
  MusicDesktopLyricsSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<MusicDesktopLyricsSettings, MusicDesktopLyricsSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                MusicDesktopLyricsSettings,
                MusicDesktopLyricsSettings
              >,
              MusicDesktopLyricsSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
