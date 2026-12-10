// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'player_tuning.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The proxy the player runs with: the app's network proxy, resolved the way
/// the app's own requests resolve it (direct when the network page is off, a
/// system proxy included). Every playback surface reads and listens to this,
/// so a change on the network page reaches a player that is already open.

@ProviderFor(playerProxy)
final playerProxyProvider = PlayerProxyProvider._();

/// The proxy the player runs with: the app's network proxy, resolved the way
/// the app's own requests resolve it (direct when the network page is off, a
/// system proxy included). Every playback surface reads and listens to this,
/// so a change on the network page reaches a player that is already open.

final class PlayerProxyProvider
    extends
        $FunctionalProvider<
          PlayerProxyEndpoint?,
          PlayerProxyEndpoint?,
          PlayerProxyEndpoint?
        >
    with $Provider<PlayerProxyEndpoint?> {
  /// The proxy the player runs with: the app's network proxy, resolved the way
  /// the app's own requests resolve it (direct when the network page is off, a
  /// system proxy included). Every playback surface reads and listens to this,
  /// so a change on the network page reaches a player that is already open.
  PlayerProxyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playerProxyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playerProxyHash();

  @$internal
  @override
  $ProviderElement<PlayerProxyEndpoint?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlayerProxyEndpoint? create(Ref ref) {
    return playerProxy(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayerProxyEndpoint? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayerProxyEndpoint?>(value),
    );
  }
}

String _$playerProxyHash() => r'2dc1d794668bca3a852316e137ef2889a5c1636b';

/// The viewer's mpv tuning, persisted under `player.tuning`.

@ProviderFor(PlayerTuningController)
final playerTuningProvider = PlayerTuningControllerProvider._();

/// The viewer's mpv tuning, persisted under `player.tuning`.
final class PlayerTuningControllerProvider
    extends $NotifierProvider<PlayerTuningController, PlayerTuning> {
  /// The viewer's mpv tuning, persisted under `player.tuning`.
  PlayerTuningControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playerTuningProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playerTuningControllerHash();

  @$internal
  @override
  PlayerTuningController create() => PlayerTuningController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayerTuning value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayerTuning>(value),
    );
  }
}

String _$playerTuningControllerHash() =>
    r'c4312395c555f45ac1525e72e90cb6e50fbd6095';

/// The viewer's mpv tuning, persisted under `player.tuning`.

abstract class _$PlayerTuningController extends $Notifier<PlayerTuning> {
  PlayerTuning build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PlayerTuning, PlayerTuning>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PlayerTuning, PlayerTuning>,
              PlayerTuning,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
