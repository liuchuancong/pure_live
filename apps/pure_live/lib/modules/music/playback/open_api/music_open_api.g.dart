// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_open_api.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The open API's on/off switch, persisted like the rest of the module's
/// settings. Changing it restarts the endpoint.

@ProviderFor(MusicOpenApiGate)
final musicOpenApiGateProvider = MusicOpenApiGateProvider._();

/// The open API's on/off switch, persisted like the rest of the module's
/// settings. Changing it restarts the endpoint.
final class MusicOpenApiGateProvider
    extends $NotifierProvider<MusicOpenApiGate, bool> {
  /// The open API's on/off switch, persisted like the rest of the module's
  /// settings. Changing it restarts the endpoint.
  MusicOpenApiGateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicOpenApiGateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicOpenApiGateHash();

  @$internal
  @override
  MusicOpenApiGate create() => MusicOpenApiGate();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$musicOpenApiGateHash() => r'fa829460fb240dcd9842505ebb42584ed3c9a43c';

/// The open API's on/off switch, persisted like the rest of the module's
/// settings. Changing it restarts the endpoint.

abstract class _$MusicOpenApiGate extends $Notifier<bool> {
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

/// The open API's port, persisted; a change restarts the endpoint.

@ProviderFor(MusicOpenApiPort)
final musicOpenApiPortProvider = MusicOpenApiPortProvider._();

/// The open API's port, persisted; a change restarts the endpoint.
final class MusicOpenApiPortProvider
    extends $NotifierProvider<MusicOpenApiPort, int> {
  /// The open API's port, persisted; a change restarts the endpoint.
  MusicOpenApiPortProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicOpenApiPortProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicOpenApiPortHash();

  @$internal
  @override
  MusicOpenApiPort create() => MusicOpenApiPort();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$musicOpenApiPortHash() => r'817403836626bb45265365ffe7c63533b928581c';

/// The open API's port, persisted; a change restarts the endpoint.

abstract class _$MusicOpenApiPort extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The open API's LAN switch, the reference's `openAPI.bindLan`; a change
/// rebinds the endpoint through the running gate.

@ProviderFor(MusicOpenApiLan)
final musicOpenApiLanProvider = MusicOpenApiLanProvider._();

/// The open API's LAN switch, the reference's `openAPI.bindLan`; a change
/// rebinds the endpoint through the running gate.
final class MusicOpenApiLanProvider
    extends $NotifierProvider<MusicOpenApiLan, bool> {
  /// The open API's LAN switch, the reference's `openAPI.bindLan`; a change
  /// rebinds the endpoint through the running gate.
  MusicOpenApiLanProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicOpenApiLanProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicOpenApiLanHash();

  @$internal
  @override
  MusicOpenApiLan create() => MusicOpenApiLan();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$musicOpenApiLanHash() => r'c24386fc14d9455d30ac86804a40433dcfebd20d';

/// The open API's LAN switch, the reference's `openAPI.bindLan`; a change
/// rebinds the endpoint through the running gate.

abstract class _$MusicOpenApiLan extends $Notifier<bool> {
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

/// The module's open API, started and stopped by the gate, port and LAN
/// switch; the player and favourites feed the status stream.

@ProviderFor(musicOpenApi)
final musicOpenApiProvider = MusicOpenApiProvider._();

/// The module's open API, started and stopped by the gate, port and LAN
/// switch; the player and favourites feed the status stream.

final class MusicOpenApiProvider
    extends $FunctionalProvider<MusicOpenApi, MusicOpenApi, MusicOpenApi>
    with $Provider<MusicOpenApi> {
  /// The module's open API, started and stopped by the gate, port and LAN
  /// switch; the player and favourites feed the status stream.
  MusicOpenApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicOpenApiProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[musicPlayerProvider],
        $allTransitiveDependencies: <ProviderOrFamily>{
          MusicOpenApiProvider.$allTransitiveDependencies0,
          MusicOpenApiProvider.$allTransitiveDependencies1,
          MusicOpenApiProvider.$allTransitiveDependencies2,
          MusicOpenApiProvider.$allTransitiveDependencies3,
        },
      );

  static final $allTransitiveDependencies0 = musicPlayerProvider;
  static final $allTransitiveDependencies1 =
      MusicPlayerControllerProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 =
      MusicPlayerControllerProvider.$allTransitiveDependencies1;
  static final $allTransitiveDependencies3 =
      MusicPlayerControllerProvider.$allTransitiveDependencies2;

  @override
  String debugGetCreateSourceHash() => _$musicOpenApiHash();

  @$internal
  @override
  $ProviderElement<MusicOpenApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MusicOpenApi create(Ref ref) {
    return musicOpenApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicOpenApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicOpenApi>(value),
    );
  }
}

String _$musicOpenApiHash() => r'ea9da39a106aeab1d94bc7fb6c3e6e34830e7dd8';

/// Whether the last gate-asked start could not bind. The settings page reads
/// it so a dead endpoint stops pretending to be on; every later sync — a
/// gate, port or LAN change — rewrites it.

@ProviderFor(_MusicOpenApiStartFailed)
final musicOpenApiStartFailedProvider = _MusicOpenApiStartFailedProvider._();

/// Whether the last gate-asked start could not bind. The settings page reads
/// it so a dead endpoint stops pretending to be on; every later sync — a
/// gate, port or LAN change — rewrites it.
final class _MusicOpenApiStartFailedProvider
    extends $NotifierProvider<_MusicOpenApiStartFailed, bool> {
  /// Whether the last gate-asked start could not bind. The settings page reads
  /// it so a dead endpoint stops pretending to be on; every later sync — a
  /// gate, port or LAN change — rewrites it.
  _MusicOpenApiStartFailedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicOpenApiStartFailedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$_musicOpenApiStartFailedHash();

  @$internal
  @override
  _MusicOpenApiStartFailed create() => _MusicOpenApiStartFailed();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$_musicOpenApiStartFailedHash() =>
    r'9b181c6917fd0ed44aa184683085293d703087bd';

/// Whether the last gate-asked start could not bind. The settings page reads
/// it so a dead endpoint stops pretending to be on; every later sync — a
/// gate, port or LAN change — rewrites it.

abstract class _$MusicOpenApiStartFailed extends $Notifier<bool> {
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
