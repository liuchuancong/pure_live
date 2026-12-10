// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bilimusic_eq.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The BiliMusic module's sound-effect configuration.
///
/// The chain speaks the same dialect the Music module's does —
/// [musicEqAudioEffects] builds it, the mpv_audio engine applies it — but
/// the stored key is this module's own, so tuning Bilibili's radio does not
/// silently retune the local library. A viewer who wants the two to move
/// together sets 跟随 Music 音效 in the settings, and the playback
/// controller reads the Music provider instead of this one.

@ProviderFor(BiliMusicEqController)
final biliMusicEqProvider = BiliMusicEqControllerProvider._();

/// The BiliMusic module's sound-effect configuration.
///
/// The chain speaks the same dialect the Music module's does —
/// [musicEqAudioEffects] builds it, the mpv_audio engine applies it — but
/// the stored key is this module's own, so tuning Bilibili's radio does not
/// silently retune the local library. A viewer who wants the two to move
/// together sets 跟随 Music 音效 in the settings, and the playback
/// controller reads the Music provider instead of this one.
final class BiliMusicEqControllerProvider
    extends $NotifierProvider<BiliMusicEqController, MusicEqConfig> {
  /// The BiliMusic module's sound-effect configuration.
  ///
  /// The chain speaks the same dialect the Music module's does —
  /// [musicEqAudioEffects] builds it, the mpv_audio engine applies it — but
  /// the stored key is this module's own, so tuning Bilibili's radio does not
  /// silently retune the local library. A viewer who wants the two to move
  /// together sets 跟随 Music 音效 in the settings, and the playback
  /// controller reads the Music provider instead of this one.
  BiliMusicEqControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biliMusicEqProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biliMusicEqControllerHash();

  @$internal
  @override
  BiliMusicEqController create() => BiliMusicEqController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicEqConfig value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicEqConfig>(value),
    );
  }
}

String _$biliMusicEqControllerHash() =>
    r'3225a006f2fddc7fa68bc12771e402553d0bdcf6';

/// The BiliMusic module's sound-effect configuration.
///
/// The chain speaks the same dialect the Music module's does —
/// [musicEqAudioEffects] builds it, the mpv_audio engine applies it — but
/// the stored key is this module's own, so tuning Bilibili's radio does not
/// silently retune the local library. A viewer who wants the two to move
/// together sets 跟随 Music 音效 in the settings, and the playback
/// controller reads the Music provider instead of this one.

abstract class _$BiliMusicEqController extends $Notifier<MusicEqConfig> {
  MusicEqConfig build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicEqConfig, MusicEqConfig>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicEqConfig, MusicEqConfig>,
              MusicEqConfig,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
