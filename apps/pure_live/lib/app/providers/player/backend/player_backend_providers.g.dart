// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'player_backend_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The viewer's engine choice, persisted under `player.backend` and read
/// when a room opens its playback.

@ProviderFor(PlayerKernelBackendController)
final playerKernelBackendProvider = PlayerKernelBackendControllerProvider._();

/// The viewer's engine choice, persisted under `player.backend` and read
/// when a room opens its playback.
final class PlayerKernelBackendControllerProvider
    extends
        $NotifierProvider<PlayerKernelBackendController, PlayerKernelBackend> {
  /// The viewer's engine choice, persisted under `player.backend` and read
  /// when a room opens its playback.
  PlayerKernelBackendControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playerKernelBackendProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[moduleSettingsProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          PlayerKernelBackendControllerProvider.$allTransitiveDependencies0,
          PlayerKernelBackendControllerProvider.$allTransitiveDependencies1,
          PlayerKernelBackendControllerProvider.$allTransitiveDependencies2,
        ],
      );

  static final $allTransitiveDependencies0 = moduleSettingsProvider;
  static final $allTransitiveDependencies1 =
      ModuleSettingsProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 =
      ModuleSettingsProvider.$allTransitiveDependencies1;

  @override
  String debugGetCreateSourceHash() => _$playerKernelBackendControllerHash();

  @$internal
  @override
  PlayerKernelBackendController create() => PlayerKernelBackendController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayerKernelBackend value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayerKernelBackend>(value),
    );
  }
}

String _$playerKernelBackendControllerHash() =>
    r'ec64af590f539d59b652a5eeddf908a4cea41fb7';

/// The viewer's engine choice, persisted under `player.backend` and read
/// when a room opens its playback.

abstract class _$PlayerKernelBackendController
    extends $Notifier<PlayerKernelBackend> {
  PlayerKernelBackend build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PlayerKernelBackend, PlayerKernelBackend>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PlayerKernelBackend, PlayerKernelBackend>,
              PlayerKernelBackend,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
