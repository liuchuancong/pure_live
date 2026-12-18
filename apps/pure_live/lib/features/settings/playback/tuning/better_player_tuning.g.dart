// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'better_player_tuning.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The viewer's Better Player tuning, persisted under
/// `player.betterPlayerTuning`.

@ProviderFor(BetterPlayerTuningController)
final betterPlayerTuningProvider = BetterPlayerTuningControllerProvider._();

/// The viewer's Better Player tuning, persisted under
/// `player.betterPlayerTuning`.
final class BetterPlayerTuningControllerProvider
    extends
        $NotifierProvider<BetterPlayerTuningController, BetterPlayerTuning> {
  /// The viewer's Better Player tuning, persisted under
  /// `player.betterPlayerTuning`.
  BetterPlayerTuningControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'betterPlayerTuningProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$betterPlayerTuningControllerHash();

  @$internal
  @override
  BetterPlayerTuningController create() => BetterPlayerTuningController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BetterPlayerTuning value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BetterPlayerTuning>(value),
    );
  }
}

String _$betterPlayerTuningControllerHash() =>
    r'91fedaa52f48bf5d43d97dfb18d6ac8437c05ac9';

/// The viewer's Better Player tuning, persisted under
/// `player.betterPlayerTuning`.

abstract class _$BetterPlayerTuningController
    extends $Notifier<BetterPlayerTuning> {
  BetterPlayerTuning build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BetterPlayerTuning, BetterPlayerTuning>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BetterPlayerTuning, BetterPlayerTuning>,
              BetterPlayerTuning,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
