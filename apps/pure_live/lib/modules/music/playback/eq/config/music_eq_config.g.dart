// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_eq_config.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The viewer's sound-effect configuration, persisted under `music.eq`.

@ProviderFor(MusicEqController)
final musicEqProvider = MusicEqControllerProvider._();

/// The viewer's sound-effect configuration, persisted under `music.eq`.
final class MusicEqControllerProvider
    extends $NotifierProvider<MusicEqController, MusicEqConfig> {
  /// The viewer's sound-effect configuration, persisted under `music.eq`.
  MusicEqControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicEqProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicEqControllerHash();

  @$internal
  @override
  MusicEqController create() => MusicEqController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicEqConfig value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicEqConfig>(value),
    );
  }
}

String _$musicEqControllerHash() => r'54e0bb2f882c87f86236763b389a304d8a174e0e';

/// The viewer's sound-effect configuration, persisted under `music.eq`.

abstract class _$MusicEqController extends $Notifier<MusicEqConfig> {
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

/// Whether the engine refused the last chain this player tried to apply.
///
/// The sound-effect spec's honesty rule: a filter that did not take effect
/// says so, instead of the switch sitting on and the sound staying plain.

@ProviderFor(MusicEqApplyFailed)
final musicEqApplyFailedProvider = MusicEqApplyFailedProvider._();

/// Whether the engine refused the last chain this player tried to apply.
///
/// The sound-effect spec's honesty rule: a filter that did not take effect
/// says so, instead of the switch sitting on and the sound staying plain.
final class MusicEqApplyFailedProvider
    extends $NotifierProvider<MusicEqApplyFailed, bool> {
  /// Whether the engine refused the last chain this player tried to apply.
  ///
  /// The sound-effect spec's honesty rule: a filter that did not take effect
  /// says so, instead of the switch sitting on and the sound staying plain.
  MusicEqApplyFailedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicEqApplyFailedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicEqApplyFailedHash();

  @$internal
  @override
  MusicEqApplyFailed create() => MusicEqApplyFailed();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$musicEqApplyFailedHash() =>
    r'7448aebfd7542f1b605b17b68661e969697182a6';

/// Whether the engine refused the last chain this player tried to apply.
///
/// The sound-effect spec's honesty rule: a filter that did not take effect
/// says so, instead of the switch sitting on and the sound staying plain.

abstract class _$MusicEqApplyFailed extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
