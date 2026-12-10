// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'archive_catalog_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The creator's replay catalog, opened by a room: the collections the
/// platform labels as broadcast recordings, and the selected one's
/// recordings. Bilibili reads the video station's client (one sign-in
/// serves both modes); SOOP reads its own review list on the shared
/// transport.

@ProviderFor(ArchiveCatalogController)
final archiveCatalogProvider = ArchiveCatalogControllerProvider._();

/// The creator's replay catalog, opened by a room: the collections the
/// platform labels as broadcast recordings, and the selected one's
/// recordings. Bilibili reads the video station's client (one sign-in
/// serves both modes); SOOP reads its own review list on the shared
/// transport.
final class ArchiveCatalogControllerProvider
    extends $NotifierProvider<ArchiveCatalogController, ArchiveCatalogState> {
  /// The creator's replay catalog, opened by a room: the collections the
  /// platform labels as broadcast recordings, and the selected one's
  /// recordings. Bilibili reads the video station's client (one sign-in
  /// serves both modes); SOOP reads its own review list on the shared
  /// transport.
  ArchiveCatalogControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'archiveCatalogProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$archiveCatalogControllerHash();

  @$internal
  @override
  ArchiveCatalogController create() => ArchiveCatalogController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ArchiveCatalogState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ArchiveCatalogState>(value),
    );
  }
}

String _$archiveCatalogControllerHash() =>
    r'333b8b3d37cbf4135cfb5b5aa7ff491f5056c9d6';

/// The creator's replay catalog, opened by a room: the collections the
/// platform labels as broadcast recordings, and the selected one's
/// recordings. Bilibili reads the video station's client (one sign-in
/// serves both modes); SOOP reads its own review list on the shared
/// transport.

abstract class _$ArchiveCatalogController
    extends $Notifier<ArchiveCatalogState> {
  ArchiveCatalogState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ArchiveCatalogState, ArchiveCatalogState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ArchiveCatalogState, ArchiveCatalogState>,
              ArchiveCatalogState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
