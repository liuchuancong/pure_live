// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_source_swaps.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// lx-music's manual 换源 cache: a replacement the viewer picked is remembered
/// per original track, so the next play of that track goes straight to the
/// swapped one instead of failing on its own platform again.

@ProviderFor(MusicSourceSwapsController)
final musicSourceSwapsProvider = MusicSourceSwapsControllerProvider._();

/// lx-music's manual 换源 cache: a replacement the viewer picked is remembered
/// per original track, so the next play of that track goes straight to the
/// swapped one instead of failing on its own platform again.
final class MusicSourceSwapsControllerProvider
    extends
        $NotifierProvider<
          MusicSourceSwapsController,
          Map<String, audio.MusicTrack>
        > {
  /// lx-music's manual 换源 cache: a replacement the viewer picked is remembered
  /// per original track, so the next play of that track goes straight to the
  /// swapped one instead of failing on its own platform again.
  MusicSourceSwapsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSourceSwapsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSourceSwapsControllerHash();

  @$internal
  @override
  MusicSourceSwapsController create() => MusicSourceSwapsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, audio.MusicTrack> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, audio.MusicTrack>>(
        value,
      ),
    );
  }
}

String _$musicSourceSwapsControllerHash() =>
    r'3be9da813d5851bd2a2539d22b9abf126d2c6638';

/// lx-music's manual 换源 cache: a replacement the viewer picked is remembered
/// per original track, so the next play of that track goes straight to the
/// swapped one instead of failing on its own platform again.

abstract class _$MusicSourceSwapsController
    extends $Notifier<Map<String, audio.MusicTrack>> {
  Map<String, audio.MusicTrack> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              Map<String, audio.MusicTrack>,
              Map<String, audio.MusicTrack>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<String, audio.MusicTrack>,
                Map<String, audio.MusicTrack>
              >,
              Map<String, audio.MusicTrack>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
