// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_stage_session.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns [MusicStageSessionState] in memory only — no storage writes.

@ProviderFor(MusicStageSessionController)
final musicStageSessionProvider = MusicStageSessionControllerProvider._();

/// Owns [MusicStageSessionState] in memory only — no storage writes.
final class MusicStageSessionControllerProvider
    extends
        $NotifierProvider<MusicStageSessionController, MusicStageSessionState> {
  /// Owns [MusicStageSessionState] in memory only — no storage writes.
  MusicStageSessionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicStageSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicStageSessionControllerHash();

  @$internal
  @override
  MusicStageSessionController create() => MusicStageSessionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicStageSessionState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicStageSessionState>(value),
    );
  }
}

String _$musicStageSessionControllerHash() =>
    r'fdf61abd94d44307e7e32d5002e0923ed3917a5e';

/// Owns [MusicStageSessionState] in memory only — no storage writes.

abstract class _$MusicStageSessionController
    extends $Notifier<MusicStageSessionState> {
  MusicStageSessionState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<MusicStageSessionState, MusicStageSessionState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicStageSessionState, MusicStageSessionState>,
              MusicStageSessionState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
