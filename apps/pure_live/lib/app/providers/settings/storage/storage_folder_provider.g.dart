// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'storage_folder_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The viewer's chosen folders, keyed by [StorageFolder]. A folder that is
/// absent follows the device default, so a reset is a removal, not a copy of
/// the default path.

@ProviderFor(StorageFolderOverrides)
final storageFolderOverridesProvider = StorageFolderOverridesProvider._();

/// The viewer's chosen folders, keyed by [StorageFolder]. A folder that is
/// absent follows the device default, so a reset is a removal, not a copy of
/// the default path.
final class StorageFolderOverridesProvider
    extends
        $NotifierProvider<StorageFolderOverrides, Map<StorageFolder, String>> {
  /// The viewer's chosen folders, keyed by [StorageFolder]. A folder that is
  /// absent follows the device default, so a reset is a removal, not a copy of
  /// the default path.
  StorageFolderOverridesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storageFolderOverridesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storageFolderOverridesHash();

  @$internal
  @override
  StorageFolderOverrides create() => StorageFolderOverrides();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<StorageFolder, String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<StorageFolder, String>>(value),
    );
  }
}

String _$storageFolderOverridesHash() =>
    r'70bcf92045c5650f1a1fb012691ca1fc546ae407';

/// The viewer's chosen folders, keyed by [StorageFolder]. A folder that is
/// absent follows the device default, so a reset is a removal, not a copy of
/// the default path.

abstract class _$StorageFolderOverrides
    extends $Notifier<Map<StorageFolder, String>> {
  Map<StorageFolder, String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<Map<StorageFolder, String>, Map<StorageFolder, String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<StorageFolder, String>,
                Map<StorageFolder, String>
              >,
              Map<StorageFolder, String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
