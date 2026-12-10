// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'iptv_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(iptvLibrary)
final iptvLibraryProvider = IptvLibraryProvider._();

final class IptvLibraryProvider
    extends
        $FunctionalProvider<
          AsyncValue<IptvLibrary>,
          IptvLibrary,
          FutureOr<IptvLibrary>
        >
    with $FutureModifier<IptvLibrary>, $FutureProvider<IptvLibrary> {
  IptvLibraryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvLibraryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvLibraryHash();

  @$internal
  @override
  $FutureProviderElement<IptvLibrary> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<IptvLibrary> create(Ref ref) {
    return iptvLibrary(ref);
  }
}

String _$iptvLibraryHash() => r'578f9bd36ef92f3df9050d2a1e6d9822ff5e7148';

/// The importer every playlist and guide write goes through, over the open
/// library.
///
/// Its download seams ride the app's shared transport, so an IPTV download
/// honours the network settings (proxy, cookies) exactly as the rest of the
/// app does, and a GitHub-hosted list goes through the viewer's GitHub
/// accelerator (`iptvDownloadCandidates`). Playlists are read as bytes, so a
/// GBK list or a gzipped one arrives as the text it is. Null while the
/// library is still opening — an import cannot land before the store it
/// writes to exists.

@ProviderFor(iptvImporter)
final iptvImporterProvider = IptvImporterProvider._();

/// The importer every playlist and guide write goes through, over the open
/// library.
///
/// Its download seams ride the app's shared transport, so an IPTV download
/// honours the network settings (proxy, cookies) exactly as the rest of the
/// app does, and a GitHub-hosted list goes through the viewer's GitHub
/// accelerator (`iptvDownloadCandidates`). Playlists are read as bytes, so a
/// GBK list or a gzipped one arrives as the text it is. Null while the
/// library is still opening — an import cannot land before the store it
/// writes to exists.

final class IptvImporterProvider
    extends $FunctionalProvider<IptvImporter?, IptvImporter?, IptvImporter?>
    with $Provider<IptvImporter?> {
  /// The importer every playlist and guide write goes through, over the open
  /// library.
  ///
  /// Its download seams ride the app's shared transport, so an IPTV download
  /// honours the network settings (proxy, cookies) exactly as the rest of the
  /// app does, and a GitHub-hosted list goes through the viewer's GitHub
  /// accelerator (`iptvDownloadCandidates`). Playlists are read as bytes, so a
  /// GBK list or a gzipped one arrives as the text it is. Null while the
  /// library is still opening — an import cannot land before the store it
  /// writes to exists.
  IptvImporterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvImporterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvImporterHash();

  @$internal
  @override
  $ProviderElement<IptvImporter?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  IptvImporter? create(Ref ref) {
    return iptvImporter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IptvImporter? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IptvImporter?>(value),
    );
  }
}

String _$iptvImporterHash() => r'e150b3fedcacfd6760b053ef2ba26ebbb5e3266d';

/// The IPTV module's channel browser: the library's groups as tabs, the
/// open group's channels as a table that reveals a page at a time.
///
/// The channels themselves live in the library; this notifier only mirrors
/// them — it listens to the library's `changes` stream the way the follows
/// notifier listens to its box, so a favourite toggled anywhere, or a
/// playlist re-imported by whatever surface gains that job, arrives here
/// without anyone telling this page. Nothing here knows a site: the
/// library is the source, not `preferredSiteProvider`.

@ProviderFor(IptvChannelsController)
final iptvChannelsProvider = IptvChannelsControllerProvider._();

/// The IPTV module's channel browser: the library's groups as tabs, the
/// open group's channels as a table that reveals a page at a time.
///
/// The channels themselves live in the library; this notifier only mirrors
/// them — it listens to the library's `changes` stream the way the follows
/// notifier listens to its box, so a favourite toggled anywhere, or a
/// playlist re-imported by whatever surface gains that job, arrives here
/// without anyone telling this page. Nothing here knows a site: the
/// library is the source, not `preferredSiteProvider`.
final class IptvChannelsControllerProvider
    extends $NotifierProvider<IptvChannelsController, IptvChannelsState> {
  /// The IPTV module's channel browser: the library's groups as tabs, the
  /// open group's channels as a table that reveals a page at a time.
  ///
  /// The channels themselves live in the library; this notifier only mirrors
  /// them — it listens to the library's `changes` stream the way the follows
  /// notifier listens to its box, so a favourite toggled anywhere, or a
  /// playlist re-imported by whatever surface gains that job, arrives here
  /// without anyone telling this page. Nothing here knows a site: the
  /// library is the source, not `preferredSiteProvider`.
  IptvChannelsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvChannelsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvChannelsControllerHash();

  @$internal
  @override
  IptvChannelsController create() => IptvChannelsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IptvChannelsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IptvChannelsState>(value),
    );
  }
}

String _$iptvChannelsControllerHash() =>
    r'1c4dea95fb36e75eb3662a868deb82d79623b62f';

/// The IPTV module's channel browser: the library's groups as tabs, the
/// open group's channels as a table that reveals a page at a time.
///
/// The channels themselves live in the library; this notifier only mirrors
/// them — it listens to the library's `changes` stream the way the follows
/// notifier listens to its box, so a favourite toggled anywhere, or a
/// playlist re-imported by whatever surface gains that job, arrives here
/// without anyone telling this page. Nothing here knows a site: the
/// library is the source, not `preferredSiteProvider`.

abstract class _$IptvChannelsController extends $Notifier<IptvChannelsState> {
  IptvChannelsState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<IptvChannelsState, IptvChannelsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<IptvChannelsState, IptvChannelsState>,
              IptvChannelsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// A word handed to the module's channel search from outside (the toolbar's
/// field): the page showing it takes it once — into its field and the
/// channels controller — and clears it, so a back-and-forth never replays
/// it.

@ProviderFor(IptvSearchHandoffController)
final iptvSearchHandoffProvider = IptvSearchHandoffControllerProvider._();

/// A word handed to the module's channel search from outside (the toolbar's
/// field): the page showing it takes it once — into its field and the
/// channels controller — and clears it, so a back-and-forth never replays
/// it.
final class IptvSearchHandoffControllerProvider
    extends $NotifierProvider<IptvSearchHandoffController, String?> {
  /// A word handed to the module's channel search from outside (the toolbar's
  /// field): the page showing it takes it once — into its field and the
  /// channels controller — and clears it, so a back-and-forth never replays
  /// it.
  IptvSearchHandoffControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvSearchHandoffProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvSearchHandoffControllerHash();

  @$internal
  @override
  IptvSearchHandoffController create() => IptvSearchHandoffController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$iptvSearchHandoffControllerHash() =>
    r'b270266853d377be4f20bcaf65ff4c743951b797';

/// A word handed to the module's channel search from outside (the toolbar's
/// field): the page showing it takes it once — into its field and the
/// channels controller — and clears it, so a back-and-forth never replays
/// it.

abstract class _$IptvSearchHandoffController extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
