// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'storage_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The resolved storage layout (data / config / cache), from the
/// deployment facts; only the bootstrap can produce one, so `main`
/// overrides this.

@ProviderFor(storagePaths)
final storagePathsProvider = StoragePathsProvider._();

/// The resolved storage layout (data / config / cache), from the
/// deployment facts; only the bootstrap can produce one, so `main`
/// overrides this.

final class StoragePathsProvider
    extends $FunctionalProvider<StoragePaths, StoragePaths, StoragePaths>
    with $Provider<StoragePaths> {
  /// The resolved storage layout (data / config / cache), from the
  /// deployment facts; only the bootstrap can produce one, so `main`
  /// overrides this.
  StoragePathsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storagePathsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storagePathsHash();

  @$internal
  @override
  $ProviderElement<StoragePaths> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StoragePaths create(Ref ref) {
    return storagePaths(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoragePaths value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoragePaths>(value),
    );
  }
}

String _$storagePathsHash() => r'5918a782660c4c41174a1c06e3334c9b00f07b8e';

/// The named folders the app writes: the storage layout's defaults with the
/// viewer's choices on top, so a subsystem asks one vocabulary instead of
/// joining segments — or remembering a preference — itself.

@ProviderFor(appPaths)
final appPathsProvider = AppPathsProvider._();

/// The named folders the app writes: the storage layout's defaults with the
/// viewer's choices on top, so a subsystem asks one vocabulary instead of
/// joining segments — or remembering a preference — itself.

final class AppPathsProvider
    extends $FunctionalProvider<AppFolders, AppFolders, AppFolders>
    with $Provider<AppFolders> {
  /// The named folders the app writes: the storage layout's defaults with the
  /// viewer's choices on top, so a subsystem asks one vocabulary instead of
  /// joining segments — or remembering a preference — itself.
  AppPathsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appPathsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appPathsHash();

  @$internal
  @override
  $ProviderElement<AppFolders> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppFolders create(Ref ref) {
    return appPaths(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppFolders value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppFolders>(value),
    );
  }
}

String _$appPathsHash() => r'c239e4097bf1077e02dbcd7625f6195ffb97de39';
