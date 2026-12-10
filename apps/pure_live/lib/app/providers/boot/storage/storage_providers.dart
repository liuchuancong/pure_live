import 'package:pure_live/app/providers/settings/storage/storage_folder_provider.dart'
    show AppFolders, storageFolderOverridesProvider;
import 'package:pure_live/infrastructure/infrastructure.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'storage_providers.g.dart';

/// The resolved storage layout (data / config / cache), from the
/// deployment facts; only the bootstrap can produce one, so `main`
/// overrides this.
@Riverpod(keepAlive: true)
StoragePaths storagePaths(Ref ref) => throw UnimplementedError('storagePathsProvider must be overridden at boot');

/// The named folders the app writes: the storage layout's defaults with the
/// viewer's choices on top, so a subsystem asks one vocabulary instead of
/// joining segments — or remembering a preference — itself.
@Riverpod(keepAlive: true)
AppFolders appPaths(Ref ref) =>
    AppFolders(AppPaths(ref.watch(storagePathsProvider)), ref.watch(storageFolderOverridesProvider));
