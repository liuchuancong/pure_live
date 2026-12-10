// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'audio_arbiter.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Who may make sound, and who to hush when someone new asks.
///
/// The app plays in several independent surfaces — a live room window, a
/// recording's preview, the music engine — and nothing stopped two of them
/// talking at once: a take opened from the recorder played over the live
/// stream the viewer had left running. Each surface claims the sound when it
/// starts playing, handing the arbiter its own pause verb; a claim from a
/// *different* kind pauses the holders it displaces. The same kind never
/// does: two live windows are watching, not competing.
///
/// The hushed surface is not resumed automatically — what paused it was the
/// viewer opening something else, and whether to go back to it is their
/// call. The room's own walk to a replay keeps its explicit resume, because
/// that walk answers for the whole round trip.

@ProviderFor(AudioArbiterController)
final audioArbiterProvider = AudioArbiterControllerProvider._();

/// Who may make sound, and who to hush when someone new asks.
///
/// The app plays in several independent surfaces — a live room window, a
/// recording's preview, the music engine — and nothing stopped two of them
/// talking at once: a take opened from the recorder played over the live
/// stream the viewer had left running. Each surface claims the sound when it
/// starts playing, handing the arbiter its own pause verb; a claim from a
/// *different* kind pauses the holders it displaces. The same kind never
/// does: two live windows are watching, not competing.
///
/// The hushed surface is not resumed automatically — what paused it was the
/// viewer opening something else, and whether to go back to it is their
/// call. The room's own walk to a replay keeps its explicit resume, because
/// that walk answers for the whole round trip.
final class AudioArbiterControllerProvider
    extends
        $NotifierProvider<
          AudioArbiterController,
          Map<AudioOwner, Future<void> Function()>
        > {
  /// Who may make sound, and who to hush when someone new asks.
  ///
  /// The app plays in several independent surfaces — a live room window, a
  /// recording's preview, the music engine — and nothing stopped two of them
  /// talking at once: a take opened from the recorder played over the live
  /// stream the viewer had left running. Each surface claims the sound when it
  /// starts playing, handing the arbiter its own pause verb; a claim from a
  /// *different* kind pauses the holders it displaces. The same kind never
  /// does: two live windows are watching, not competing.
  ///
  /// The hushed surface is not resumed automatically — what paused it was the
  /// viewer opening something else, and whether to go back to it is their
  /// call. The room's own walk to a replay keeps its explicit resume, because
  /// that walk answers for the whole round trip.
  AudioArbiterControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'audioArbiterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$audioArbiterControllerHash();

  @$internal
  @override
  AudioArbiterController create() => AudioArbiterController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<AudioOwner, Future<void> Function()> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<Map<AudioOwner, Future<void> Function()>>(value),
    );
  }
}

String _$audioArbiterControllerHash() =>
    r'202b921d79fea9ae922193c3a8451168d028f9d2';

/// Who may make sound, and who to hush when someone new asks.
///
/// The app plays in several independent surfaces — a live room window, a
/// recording's preview, the music engine — and nothing stopped two of them
/// talking at once: a take opened from the recorder played over the live
/// stream the viewer had left running. Each surface claims the sound when it
/// starts playing, handing the arbiter its own pause verb; a claim from a
/// *different* kind pauses the holders it displaces. The same kind never
/// does: two live windows are watching, not competing.
///
/// The hushed surface is not resumed automatically — what paused it was the
/// viewer opening something else, and whether to go back to it is their
/// call. The room's own walk to a replay keeps its explicit resume, because
/// that walk answers for the whole round trip.

abstract class _$AudioArbiterController
    extends $Notifier<Map<AudioOwner, Future<void> Function()>> {
  Map<AudioOwner, Future<void> Function()> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              Map<AudioOwner, Future<void> Function()>,
              Map<AudioOwner, Future<void> Function()>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<AudioOwner, Future<void> Function()>,
                Map<AudioOwner, Future<void> Function()>
              >,
              Map<AudioOwner, Future<void> Function()>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
