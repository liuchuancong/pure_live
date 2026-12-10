// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'iptv_sources_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The playlist half of the IPTV source manager: previewing and importing a
/// playlist (address, local file or pasted text), syncing one from its
/// address, deleting one, and the "sync all" round that walks every network
/// source.
///
/// Every write goes through [IptvImporter], so a name clash is asked about
/// rather than silently overwritten and channels keep their ids (and the
/// viewer's favourites and order) across a sync. The guide sources have
/// their own controller, [IptvEpgController]; "sync all" runs both halves
/// so one button refreshes the whole module.

@ProviderFor(IptvSourcesController)
final iptvSourcesProvider = IptvSourcesControllerProvider._();

/// The playlist half of the IPTV source manager: previewing and importing a
/// playlist (address, local file or pasted text), syncing one from its
/// address, deleting one, and the "sync all" round that walks every network
/// source.
///
/// Every write goes through [IptvImporter], so a name clash is asked about
/// rather than silently overwritten and channels keep their ids (and the
/// viewer's favourites and order) across a sync. The guide sources have
/// their own controller, [IptvEpgController]; "sync all" runs both halves
/// so one button refreshes the whole module.
final class IptvSourcesControllerProvider
    extends $NotifierProvider<IptvSourcesController, IptvSourcesState> {
  /// The playlist half of the IPTV source manager: previewing and importing a
  /// playlist (address, local file or pasted text), syncing one from its
  /// address, deleting one, and the "sync all" round that walks every network
  /// source.
  ///
  /// Every write goes through [IptvImporter], so a name clash is asked about
  /// rather than silently overwritten and channels keep their ids (and the
  /// viewer's favourites and order) across a sync. The guide sources have
  /// their own controller, [IptvEpgController]; "sync all" runs both halves
  /// so one button refreshes the whole module.
  IptvSourcesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvSourcesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvSourcesControllerHash();

  @$internal
  @override
  IptvSourcesController create() => IptvSourcesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IptvSourcesState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IptvSourcesState>(value),
    );
  }
}

String _$iptvSourcesControllerHash() =>
    r'ee42c45fce4d278660f1f5e2c8789920b27cd3a9';

/// The playlist half of the IPTV source manager: previewing and importing a
/// playlist (address, local file or pasted text), syncing one from its
/// address, deleting one, and the "sync all" round that walks every network
/// source.
///
/// Every write goes through [IptvImporter], so a name clash is asked about
/// rather than silently overwritten and channels keep their ids (and the
/// viewer's favourites and order) across a sync. The guide sources have
/// their own controller, [IptvEpgController]; "sync all" runs both halves
/// so one button refreshes the whole module.

abstract class _$IptvSourcesController extends $Notifier<IptvSourcesState> {
  IptvSourcesState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<IptvSourcesState, IptvSourcesState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<IptvSourcesState, IptvSourcesState>,
              IptvSourcesState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
