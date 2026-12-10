// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lan_sync_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The settings notifier: persists on every change; the runtime provider
/// watches it and starts or stops the machinery.

@ProviderFor(LanSyncSettingsController)
final lanSyncSettingsProvider = LanSyncSettingsControllerProvider._();

/// The settings notifier: persists on every change; the runtime provider
/// watches it and starts or stops the machinery.
final class LanSyncSettingsControllerProvider
    extends $NotifierProvider<LanSyncSettingsController, LanSyncSettings> {
  /// The settings notifier: persists on every change; the runtime provider
  /// watches it and starts or stops the machinery.
  LanSyncSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lanSyncSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lanSyncSettingsControllerHash();

  @$internal
  @override
  LanSyncSettingsController create() => LanSyncSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LanSyncSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LanSyncSettings>(value),
    );
  }
}

String _$lanSyncSettingsControllerHash() =>
    r'b39a7dd47316bc4b7c03e1904ca82fc08912751f';

/// The settings notifier: persists on every change; the runtime provider
/// watches it and starts or stops the machinery.

abstract class _$LanSyncSettingsController extends $Notifier<LanSyncSettings> {
  LanSyncSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LanSyncSettings, LanSyncSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LanSyncSettings, LanSyncSettings>,
              LanSyncSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The identity, generated on first use and stable afterwards.

@ProviderFor(tlsIdentity)
final tlsIdentityProvider = TlsIdentityProvider._();

/// The identity, generated on first use and stable afterwards.

final class TlsIdentityProvider
    extends
        $FunctionalProvider<
          AsyncValue<TlsIdentity>,
          TlsIdentity,
          FutureOr<TlsIdentity>
        >
    with $FutureModifier<TlsIdentity>, $FutureProvider<TlsIdentity> {
  /// The identity, generated on first use and stable afterwards.
  TlsIdentityProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tlsIdentityProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tlsIdentityHash();

  @$internal
  @override
  $FutureProviderElement<TlsIdentity> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<TlsIdentity> create(Ref ref) {
    return tlsIdentity(ref);
  }
}

String _$tlsIdentityHash() => r'87f7d984e5c7887e1acfd19613c00812bca280e6';

/// The sync store over the app's database namespaces.

@ProviderFor(lanSyncStore)
final lanSyncStoreProvider = LanSyncStoreProvider._();

/// The sync store over the app's database namespaces.

final class LanSyncStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<DriftLanSyncStore>,
          DriftLanSyncStore,
          FutureOr<DriftLanSyncStore>
        >
    with
        $FutureModifier<DriftLanSyncStore>,
        $FutureProvider<DriftLanSyncStore> {
  /// The sync store over the app's database namespaces.
  LanSyncStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lanSyncStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lanSyncStoreHash();

  @$internal
  @override
  $FutureProviderElement<DriftLanSyncStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DriftLanSyncStore> create(Ref ref) {
    return lanSyncStore(ref);
  }
}

String _$lanSyncStoreHash() => r'9f2ed0369c5782f63110745b1f84b4207c9d73f1';

/// The snapshot ledger the change detector and the adapters share.

@ProviderFor(lanSyncLedger)
final lanSyncLedgerProvider = LanSyncLedgerProvider._();

/// The snapshot ledger the change detector and the adapters share.

final class LanSyncLedgerProvider
    extends
        $FunctionalProvider<
          AsyncValue<ScopeSnapshotLedger>,
          ScopeSnapshotLedger,
          FutureOr<ScopeSnapshotLedger>
        >
    with
        $FutureModifier<ScopeSnapshotLedger>,
        $FutureProvider<ScopeSnapshotLedger> {
  /// The snapshot ledger the change detector and the adapters share.
  LanSyncLedgerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lanSyncLedgerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lanSyncLedgerHash();

  @$internal
  @override
  $FutureProviderElement<ScopeSnapshotLedger> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ScopeSnapshotLedger> create(Ref ref) {
    return lanSyncLedger(ref);
  }
}

String _$lanSyncLedgerHash() => r'7b3d6108711383a64dbef71af0f36cc2cf6c3d5b';

/// The runtime, or null while the feature is off. Disposal stops the server
/// and discovery.

@ProviderFor(lanSyncRuntime)
final lanSyncRuntimeProvider = LanSyncRuntimeProvider._();

/// The runtime, or null while the feature is off. Disposal stops the server
/// and discovery.

final class LanSyncRuntimeProvider
    extends
        $FunctionalProvider<
          AsyncValue<LanSyncRuntime?>,
          LanSyncRuntime?,
          FutureOr<LanSyncRuntime?>
        >
    with $FutureModifier<LanSyncRuntime?>, $FutureProvider<LanSyncRuntime?> {
  /// The runtime, or null while the feature is off. Disposal stops the server
  /// and discovery.
  LanSyncRuntimeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lanSyncRuntimeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lanSyncRuntimeHash();

  @$internal
  @override
  $FutureProviderElement<LanSyncRuntime?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<LanSyncRuntime?> create(Ref ref) {
    return lanSyncRuntime(ref);
  }
}

String _$lanSyncRuntimeHash() => r'14ce16d46f6ae580112807124eebe019f8e4c03a';

/// Incoming pairing requests while a window is open; never emits while the
/// feature is off.

@ProviderFor(incomingPairings)
final incomingPairingsProvider = IncomingPairingsProvider._();

/// Incoming pairing requests while a window is open; never emits while the
/// feature is off.

final class IncomingPairingsProvider
    extends
        $FunctionalProvider<
          AsyncValue<IncomingPairing>,
          IncomingPairing,
          Stream<IncomingPairing>
        >
    with $FutureModifier<IncomingPairing>, $StreamProvider<IncomingPairing> {
  /// Incoming pairing requests while a window is open; never emits while the
  /// feature is off.
  IncomingPairingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'incomingPairingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$incomingPairingsHash();

  @$internal
  @override
  $StreamProviderElement<IncomingPairing> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<IncomingPairing> create(Ref ref) {
    return incomingPairings(ref);
  }
}

String _$incomingPairingsHash() => r'8789dcc6aa9cb951279fdfebe1ef1d994f6fd12a';

/// The conflicts waiting for the user, re-read on every engine event.

@ProviderFor(lanSyncConflicts)
final lanSyncConflictsProvider = LanSyncConflictsProvider._();

/// The conflicts waiting for the user, re-read on every engine event.

final class LanSyncConflictsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<SyncConflict>>,
          List<SyncConflict>,
          Stream<List<SyncConflict>>
        >
    with
        $FutureModifier<List<SyncConflict>>,
        $StreamProvider<List<SyncConflict>> {
  /// The conflicts waiting for the user, re-read on every engine event.
  LanSyncConflictsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lanSyncConflictsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lanSyncConflictsHash();

  @$internal
  @override
  $StreamProviderElement<List<SyncConflict>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<SyncConflict>> create(Ref ref) {
    return lanSyncConflicts(ref);
  }
}

String _$lanSyncConflictsHash() => r'3df3351ab636b1bc5672b97027fa7949ca1c35be';
