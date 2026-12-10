// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_audio_cache.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The window's audio-cache box. Playback arms it with the sources it actually
/// resolves through, and the settings page reads and clears that same cache.

@ProviderFor(musicAudioCacheBox)
final musicAudioCacheBoxProvider = MusicAudioCacheBoxProvider._();

/// The window's audio-cache box. Playback arms it with the sources it actually
/// resolves through, and the settings page reads and clears that same cache.

final class MusicAudioCacheBoxProvider
    extends
        $FunctionalProvider<
          MusicAudioCacheBox,
          MusicAudioCacheBox,
          MusicAudioCacheBox
        >
    with $Provider<MusicAudioCacheBox> {
  /// The window's audio-cache box. Playback arms it with the sources it actually
  /// resolves through, and the settings page reads and clears that same cache.
  MusicAudioCacheBoxProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicAudioCacheBoxProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicAudioCacheBoxHash();

  @$internal
  @override
  $ProviderElement<MusicAudioCacheBox> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MusicAudioCacheBox create(Ref ref) {
    return musicAudioCacheBox(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicAudioCacheBox value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicAudioCacheBox>(value),
    );
  }
}

String _$musicAudioCacheBoxHash() =>
    r'5b3e140dd1acd009c8242d81bfc8e351b43f827e';
