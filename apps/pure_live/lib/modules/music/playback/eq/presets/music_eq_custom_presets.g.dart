// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_eq_custom_presets.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The viewer's saved presets, persisted under [kMusicCustomPresetsKey].

@ProviderFor(MusicCustomPresetController)
final musicCustomPresetsProvider = MusicCustomPresetControllerProvider._();

/// The viewer's saved presets, persisted under [kMusicCustomPresetsKey].
final class MusicCustomPresetControllerProvider
    extends
        $NotifierProvider<
          MusicCustomPresetController,
          List<MusicCustomEqPreset>
        > {
  /// The viewer's saved presets, persisted under [kMusicCustomPresetsKey].
  MusicCustomPresetControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicCustomPresetsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicCustomPresetControllerHash();

  @$internal
  @override
  MusicCustomPresetController create() => MusicCustomPresetController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<MusicCustomEqPreset> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<MusicCustomEqPreset>>(value),
    );
  }
}

String _$musicCustomPresetControllerHash() =>
    r'7fd750259227cfa90281a1512af95ccd99afac0b';

/// The viewer's saved presets, persisted under [kMusicCustomPresetsKey].

abstract class _$MusicCustomPresetController
    extends $Notifier<List<MusicCustomEqPreset>> {
  List<MusicCustomEqPreset> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<List<MusicCustomEqPreset>, List<MusicCustomEqPreset>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<MusicCustomEqPreset>, List<MusicCustomEqPreset>>,
              List<MusicCustomEqPreset>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
