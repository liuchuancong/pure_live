// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'iptv_epg_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The guide half of the IPTV source manager: importing a guide from an
/// address, syncing one, deleting one — with the active guide kept valid —
/// and the per-source automatic update switch.
///
/// A written guide is followed by the matcher's unique-name pass, so the
/// channel cards gain schedules without the viewer mapping anything by
/// hand. Deleting one source removes that source with its channels,
/// programmes and mappings only; the active guide moves to the next source
/// when the deleted one was in use, so the page never points at a guide
/// that no longer exists.

@ProviderFor(IptvEpgController)
final iptvEpgProvider = IptvEpgControllerProvider._();

/// The guide half of the IPTV source manager: importing a guide from an
/// address, syncing one, deleting one — with the active guide kept valid —
/// and the per-source automatic update switch.
///
/// A written guide is followed by the matcher's unique-name pass, so the
/// channel cards gain schedules without the viewer mapping anything by
/// hand. Deleting one source removes that source with its channels,
/// programmes and mappings only; the active guide moves to the next source
/// when the deleted one was in use, so the page never points at a guide
/// that no longer exists.
final class IptvEpgControllerProvider
    extends $NotifierProvider<IptvEpgController, IptvEpgState> {
  /// The guide half of the IPTV source manager: importing a guide from an
  /// address, syncing one, deleting one — with the active guide kept valid —
  /// and the per-source automatic update switch.
  ///
  /// A written guide is followed by the matcher's unique-name pass, so the
  /// channel cards gain schedules without the viewer mapping anything by
  /// hand. Deleting one source removes that source with its channels,
  /// programmes and mappings only; the active guide moves to the next source
  /// when the deleted one was in use, so the page never points at a guide
  /// that no longer exists.
  IptvEpgControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvEpgProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvEpgControllerHash();

  @$internal
  @override
  IptvEpgController create() => IptvEpgController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IptvEpgState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IptvEpgState>(value),
    );
  }
}

String _$iptvEpgControllerHash() => r'a1d7b96b3c7192aad6e783390653cbbebe73a8d7';

/// The guide half of the IPTV source manager: importing a guide from an
/// address, syncing one, deleting one — with the active guide kept valid —
/// and the per-source automatic update switch.
///
/// A written guide is followed by the matcher's unique-name pass, so the
/// channel cards gain schedules without the viewer mapping anything by
/// hand. Deleting one source removes that source with its channels,
/// programmes and mappings only; the active guide moves to the next source
/// when the deleted one was in use, so the page never points at a guide
/// that no longer exists.

abstract class _$IptvEpgController extends $Notifier<IptvEpgState> {
  IptvEpgState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<IptvEpgState, IptvEpgState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<IptvEpgState, IptvEpgState>,
              IptvEpgState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
