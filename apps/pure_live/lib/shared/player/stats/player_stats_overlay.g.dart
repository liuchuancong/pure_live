// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'player_stats_overlay.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns [playerStatsVisibleProvider].

@ProviderFor(PlayerStatsVisibleController)
final playerStatsVisibleProvider = PlayerStatsVisibleControllerProvider._();

/// Owns [playerStatsVisibleProvider].
final class PlayerStatsVisibleControllerProvider
    extends $NotifierProvider<PlayerStatsVisibleController, bool> {
  /// Owns [playerStatsVisibleProvider].
  PlayerStatsVisibleControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playerStatsVisibleProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playerStatsVisibleControllerHash();

  @$internal
  @override
  PlayerStatsVisibleController create() => PlayerStatsVisibleController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$playerStatsVisibleControllerHash() =>
    r'a8e417245ff510e3e4697626625d902091982ee9';

/// Owns [playerStatsVisibleProvider].

abstract class _$PlayerStatsVisibleController extends $Notifier<bool> {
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
