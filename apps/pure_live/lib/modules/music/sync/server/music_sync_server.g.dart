// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_sync_server.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The server's on/off switch, persisted like the rest of the module's
/// settings. Changing it restarts the endpoint.

@ProviderFor(MusicSyncServerGate)
final musicSyncServerGateProvider = MusicSyncServerGateProvider._();

/// The server's on/off switch, persisted like the rest of the module's
/// settings. Changing it restarts the endpoint.
final class MusicSyncServerGateProvider
    extends $NotifierProvider<MusicSyncServerGate, bool> {
  /// The server's on/off switch, persisted like the rest of the module's
  /// settings. Changing it restarts the endpoint.
  MusicSyncServerGateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSyncServerGateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSyncServerGateHash();

  @$internal
  @override
  MusicSyncServerGate create() => MusicSyncServerGate();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$musicSyncServerGateHash() =>
    r'fae8882a347739d48f96c33f585fa853fe274ac2';

/// The server's on/off switch, persisted like the rest of the module's
/// settings. Changing it restarts the endpoint.

abstract class _$MusicSyncServerGate extends $Notifier<bool> {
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

/// The server's port, persisted; a change restarts the endpoint.

@ProviderFor(MusicSyncServerPort)
final musicSyncServerPortProvider = MusicSyncServerPortProvider._();

/// The server's port, persisted; a change restarts the endpoint.
final class MusicSyncServerPortProvider
    extends $NotifierProvider<MusicSyncServerPort, int> {
  /// The server's port, persisted; a change restarts the endpoint.
  MusicSyncServerPortProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSyncServerPortProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSyncServerPortHash();

  @$internal
  @override
  MusicSyncServerPort create() => MusicSyncServerPort();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$musicSyncServerPortHash() =>
    r'1428899f7d09ab2f7d450a3981934bf14fdc4c39';

/// The server's port, persisted; a change restarts the endpoint.

abstract class _$MusicSyncServerPort extends $Notifier<int> {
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

/// The server's LAN switch; a change rebinds the endpoint.

@ProviderFor(MusicSyncServerLan)
final musicSyncServerLanProvider = MusicSyncServerLanProvider._();

/// The server's LAN switch; a change rebinds the endpoint.
final class MusicSyncServerLanProvider
    extends $NotifierProvider<MusicSyncServerLan, bool> {
  /// The server's LAN switch; a change rebinds the endpoint.
  MusicSyncServerLanProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSyncServerLanProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSyncServerLanHash();

  @$internal
  @override
  MusicSyncServerLan create() => MusicSyncServerLan();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$musicSyncServerLanHash() =>
    r'5ad7743fa79205ade4d38300fd5aeb761f298d3c';

/// The server's LAN switch; a change rebinds the endpoint.

abstract class _$MusicSyncServerLan extends $Notifier<bool> {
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

/// The server's connection code, generated on first read; clients need it
/// for their first authorization.

@ProviderFor(MusicSyncServerAuthCode)
final musicSyncServerAuthCodeProvider = MusicSyncServerAuthCodeProvider._();

/// The server's connection code, generated on first read; clients need it
/// for their first authorization.
final class MusicSyncServerAuthCodeProvider
    extends $NotifierProvider<MusicSyncServerAuthCode, String> {
  /// The server's connection code, generated on first read; clients need it
  /// for their first authorization.
  MusicSyncServerAuthCodeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSyncServerAuthCodeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSyncServerAuthCodeHash();

  @$internal
  @override
  MusicSyncServerAuthCode create() => MusicSyncServerAuthCode();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$musicSyncServerAuthCodeHash() =>
    r'a132a2302179ae62c59fa9791e24b946094950d8';

/// The server's connection code, generated on first read; clients need it
/// for their first authorization.

abstract class _$MusicSyncServerAuthCode extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The server's live status, pushed by the server object.

@ProviderFor(MusicSyncServerStatusNotifier)
final musicSyncServerStatusProvider = MusicSyncServerStatusNotifierProvider._();

/// The server's live status, pushed by the server object.
final class MusicSyncServerStatusNotifierProvider
    extends
        $NotifierProvider<
          MusicSyncServerStatusNotifier,
          MusicSyncServerStatus
        > {
  /// The server's live status, pushed by the server object.
  MusicSyncServerStatusNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSyncServerStatusProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSyncServerStatusNotifierHash();

  @$internal
  @override
  MusicSyncServerStatusNotifier create() => MusicSyncServerStatusNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicSyncServerStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicSyncServerStatus>(value),
    );
  }
}

String _$musicSyncServerStatusNotifierHash() =>
    r'22625c765a2b94959333853d934594d606306507';

/// The server's live status, pushed by the server object.

abstract class _$MusicSyncServerStatusNotifier
    extends $Notifier<MusicSyncServerStatus> {
  MusicSyncServerStatus build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicSyncServerStatus, MusicSyncServerStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicSyncServerStatus, MusicSyncServerStatus>,
              MusicSyncServerStatus,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The module's sync server, started and stopped by the gate, port and LAN
/// switch; the module's stores feed the syncs and local changes push out.

@ProviderFor(musicSyncServer)
final musicSyncServerProvider = MusicSyncServerProvider._();

/// The module's sync server, started and stopped by the gate, port and LAN
/// switch; the module's stores feed the syncs and local changes push out.

final class MusicSyncServerProvider
    extends
        $FunctionalProvider<MusicSyncServer, MusicSyncServer, MusicSyncServer>
    with $Provider<MusicSyncServer> {
  /// The module's sync server, started and stopped by the gate, port and LAN
  /// switch; the module's stores feed the syncs and local changes push out.
  MusicSyncServerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSyncServerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSyncServerHash();

  @$internal
  @override
  $ProviderElement<MusicSyncServer> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MusicSyncServer create(Ref ref) {
    return musicSyncServer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicSyncServer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicSyncServer>(value),
    );
  }
}

String _$musicSyncServerHash() => r'84610bd07f2db315e9de39b89fc2d43dbb04cc1f';
