// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_lyric_overrides.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The reference's 关联歌词: a song pointed at a lyric the viewer chose,
/// instead of the one its source guessed.
///
/// The text is stored per track (`sourceId:id`), so the association survives a
/// restart; the engine is handed the parsed document when the track plays.

@ProviderFor(MusicLyricOverridesController)
final musicLyricOverridesProvider = MusicLyricOverridesControllerProvider._();

/// The reference's 关联歌词: a song pointed at a lyric the viewer chose,
/// instead of the one its source guessed.
///
/// The text is stored per track (`sourceId:id`), so the association survives a
/// restart; the engine is handed the parsed document when the track plays.
final class MusicLyricOverridesControllerProvider
    extends
        $NotifierProvider<MusicLyricOverridesController, Map<String, String>> {
  /// The reference's 关联歌词: a song pointed at a lyric the viewer chose,
  /// instead of the one its source guessed.
  ///
  /// The text is stored per track (`sourceId:id`), so the association survives a
  /// restart; the engine is handed the parsed document when the track plays.
  MusicLyricOverridesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicLyricOverridesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicLyricOverridesControllerHash();

  @$internal
  @override
  MusicLyricOverridesController create() => MusicLyricOverridesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, String>>(value),
    );
  }
}

String _$musicLyricOverridesControllerHash() =>
    r'0a24a0b3d39fce3c91f85cb442881b9ff476e1a6';

/// The reference's 关联歌词: a song pointed at a lyric the viewer chose,
/// instead of the one its source guessed.
///
/// The text is stored per track (`sourceId:id`), so the association survives a
/// restart; the engine is handed the parsed document when the track plays.

abstract class _$MusicLyricOverridesController
    extends $Notifier<Map<String, String>> {
  Map<String, String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Map<String, String>, Map<String, String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, String>, Map<String, String>>,
              Map<String, String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
