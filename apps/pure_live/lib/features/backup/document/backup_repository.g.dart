// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'backup_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The process's one restore lock, which [backupRepositoryProvider] hands
/// every repository it builds and the restore entries ask before they
/// start. Its own provider rather than the repository's field: the
/// repository is rebuilt when a store it reads reopens, and a lock that
/// went with it would let a second restore start under the first.

@ProviderFor(backupRestoreLock)
final backupRestoreLockProvider = BackupRestoreLockProvider._();

/// The process's one restore lock, which [backupRepositoryProvider] hands
/// every repository it builds and the restore entries ask before they
/// start. Its own provider rather than the repository's field: the
/// repository is rebuilt when a store it reads reopens, and a lock that
/// went with it would let a second restore start under the first.

final class BackupRestoreLockProvider
    extends
        $FunctionalProvider<
          BackupRestoreLock,
          BackupRestoreLock,
          BackupRestoreLock
        >
    with $Provider<BackupRestoreLock> {
  /// The process's one restore lock, which [backupRepositoryProvider] hands
  /// every repository it builds and the restore entries ask before they
  /// start. Its own provider rather than the repository's field: the
  /// repository is rebuilt when a store it reads reopens, and a lock that
  /// went with it would let a second restore start under the first.
  BackupRestoreLockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupRestoreLockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupRestoreLockHash();

  @$internal
  @override
  $ProviderElement<BackupRestoreLock> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackupRestoreLock create(Ref ref) {
    return backupRestoreLock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackupRestoreLock value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupRestoreLock>(value),
    );
  }
}

String _$backupRestoreLockHash() => r'64fb56004e9da6d0af871e98a6d4a8f1e1a7780a';

/// The backup repository (the four user-data namespaces, the vault when
/// it opens, one process).

@ProviderFor(backupRepository)
final backupRepositoryProvider = BackupRepositoryProvider._();

/// The backup repository (the four user-data namespaces, the vault when
/// it opens, one process).

final class BackupRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<BackupRepository>,
          BackupRepository,
          FutureOr<BackupRepository>
        >
    with $FutureModifier<BackupRepository>, $FutureProvider<BackupRepository> {
  /// The backup repository (the four user-data namespaces, the vault when
  /// it opens, one process).
  BackupRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<BackupRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<BackupRepository> create(Ref ref) {
    return backupRepository(ref);
  }
}

String _$backupRepositoryHash() => r'b0ab98552b222df6f82b3d89a8e6c33be261c274';

/// What the stores, the settings subset and the vault hold right now, per
/// section, for the pane's summary row and the picker's counts.
///
/// Derived, not a `FutureProvider`: once the repository is up, a
/// `FutureProvider` awaiting its `.future` would complete synchronously on
/// its next (re)build — and a rebuild forced by a restore's `invalidate`
/// then lands inside a widget build, which Riverpod refuses ("tried to
/// modify a provider while the widget tree was building").

@ProviderFor(backupSummary)
final backupSummaryProvider = BackupSummaryProvider._();

/// What the stores, the settings subset and the vault hold right now, per
/// section, for the pane's summary row and the picker's counts.
///
/// Derived, not a `FutureProvider`: once the repository is up, a
/// `FutureProvider` awaiting its `.future` would complete synchronously on
/// its next (re)build — and a rebuild forced by a restore's `invalidate`
/// then lands inside a widget build, which Riverpod refuses ("tried to
/// modify a provider while the widget tree was building").

final class BackupSummaryProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<BackupSection, int>>,
          AsyncValue<Map<BackupSection, int>>,
          AsyncValue<Map<BackupSection, int>>
        >
    with $Provider<AsyncValue<Map<BackupSection, int>>> {
  /// What the stores, the settings subset and the vault hold right now, per
  /// section, for the pane's summary row and the picker's counts.
  ///
  /// Derived, not a `FutureProvider`: once the repository is up, a
  /// `FutureProvider` awaiting its `.future` would complete synchronously on
  /// its next (re)build — and a rebuild forced by a restore's `invalidate`
  /// then lands inside a widget build, which Riverpod refuses ("tried to
  /// modify a provider while the widget tree was building").
  BackupSummaryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupSummaryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupSummaryHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<Map<BackupSection, int>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<Map<BackupSection, int>> create(Ref ref) {
    return backupSummary(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<Map<BackupSection, int>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<Map<BackupSection, int>>>(
        value,
      ),
    );
  }
}

String _$backupSummaryHash() => r'3c08274b394678b2ee0756e1975faecf387853c6';
