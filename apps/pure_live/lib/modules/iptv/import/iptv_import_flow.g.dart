// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'iptv_import_flow.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The flow behind one import page: preview first, write on the viewer's
/// word, and say exactly what happened.
///
/// It owns no data: every preview and import read goes through the source
/// and guide controllers (and through them the importer), so the page shows
/// what the library itself would do; the account check and the name-clash
/// probes read the library and network directly (read-only looks, no
/// writes), and closing the page mid-way leaves nothing half-written — a
/// preview is never stored.

@ProviderFor(IptvImportFlow)
final iptvImportFlowProvider = IptvImportFlowProvider._();

/// The flow behind one import page: preview first, write on the viewer's
/// word, and say exactly what happened.
///
/// It owns no data: every preview and import read goes through the source
/// and guide controllers (and through them the importer), so the page shows
/// what the library itself would do; the account check and the name-clash
/// probes read the library and network directly (read-only looks, no
/// writes), and closing the page mid-way leaves nothing half-written — a
/// preview is never stored.
final class IptvImportFlowProvider
    extends $NotifierProvider<IptvImportFlow, IptvImportFlowState> {
  /// The flow behind one import page: preview first, write on the viewer's
  /// word, and say exactly what happened.
  ///
  /// It owns no data: every preview and import read goes through the source
  /// and guide controllers (and through them the importer), so the page shows
  /// what the library itself would do; the account check and the name-clash
  /// probes read the library and network directly (read-only looks, no
  /// writes), and closing the page mid-way leaves nothing half-written — a
  /// preview is never stored.
  IptvImportFlowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvImportFlowProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvImportFlowHash();

  @$internal
  @override
  IptvImportFlow create() => IptvImportFlow();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IptvImportFlowState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IptvImportFlowState>(value),
    );
  }
}

String _$iptvImportFlowHash() => r'419142a4f96b418018a1b305acdac8f648ca353b';

/// The flow behind one import page: preview first, write on the viewer's
/// word, and say exactly what happened.
///
/// It owns no data: every preview and import read goes through the source
/// and guide controllers (and through them the importer), so the page shows
/// what the library itself would do; the account check and the name-clash
/// probes read the library and network directly (read-only looks, no
/// writes), and closing the page mid-way leaves nothing half-written — a
/// preview is never stored.

abstract class _$IptvImportFlow extends $Notifier<IptvImportFlowState> {
  IptvImportFlowState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<IptvImportFlowState, IptvImportFlowState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<IptvImportFlowState, IptvImportFlowState>,
              IptvImportFlowState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
