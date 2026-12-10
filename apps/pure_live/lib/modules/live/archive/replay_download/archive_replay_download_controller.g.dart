// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'archive_replay_download_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The folder the window's replay download writes into.

@ProviderFor(archiveReplayDownloadDirectory)
final archiveReplayDownloadDirectoryProvider =
    ArchiveReplayDownloadDirectoryProvider._();

/// The folder the window's replay download writes into.

final class ArchiveReplayDownloadDirectoryProvider
    extends $FunctionalProvider<Directory, Directory, Directory>
    with $Provider<Directory> {
  /// The folder the window's replay download writes into.
  ArchiveReplayDownloadDirectoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'archiveReplayDownloadDirectoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$archiveReplayDownloadDirectoryHash();

  @$internal
  @override
  $ProviderElement<Directory> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Directory create(Ref ref) {
    return archiveReplayDownloadDirectory(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Directory value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Directory>(value),
    );
  }
}

String _$archiveReplayDownloadDirectoryHash() =>
    r'd2ee4759cd81043aa072db16c6b312efcf0a3716';

/// Owns a replay transfer for the window rather than the page that started it.

@ProviderFor(ArchiveReplayDownloadController)
final archiveReplayDownloadProvider =
    ArchiveReplayDownloadControllerProvider._();

/// Owns a replay transfer for the window rather than the page that started it.
final class ArchiveReplayDownloadControllerProvider
    extends
        $NotifierProvider<
          ArchiveReplayDownloadController,
          ArchiveReplayDownloadState
        > {
  /// Owns a replay transfer for the window rather than the page that started it.
  ArchiveReplayDownloadControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'archiveReplayDownloadProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$archiveReplayDownloadControllerHash();

  @$internal
  @override
  ArchiveReplayDownloadController create() => ArchiveReplayDownloadController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ArchiveReplayDownloadState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ArchiveReplayDownloadState>(value),
    );
  }
}

String _$archiveReplayDownloadControllerHash() =>
    r'd656e55c28a3306b7cd7b8ea429d7e47b27a3ca4';

/// Owns a replay transfer for the window rather than the page that started it.

abstract class _$ArchiveReplayDownloadController
    extends $Notifier<ArchiveReplayDownloadState> {
  ArchiveReplayDownloadState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<ArchiveReplayDownloadState, ArchiveReplayDownloadState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ArchiveReplayDownloadState,
                ArchiveReplayDownloadState
              >,
              ArchiveReplayDownloadState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
