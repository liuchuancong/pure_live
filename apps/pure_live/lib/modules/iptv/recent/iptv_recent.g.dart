// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'iptv_recent.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The channels the viewer played, newest first.
///
/// The history follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would flatten the
/// restored list on the next played channel.

@ProviderFor(IptvRecentController)
final iptvRecentProvider = IptvRecentControllerProvider._();

/// The channels the viewer played, newest first.
///
/// The history follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would flatten the
/// restored list on the next played channel.
final class IptvRecentControllerProvider
    extends $NotifierProvider<IptvRecentController, List<IptvRecentEntry>> {
  /// The channels the viewer played, newest first.
  ///
  /// The history follows the store's change stream like the vod shelf: a
  /// restored backup writes this key straight into the store, and a
  /// controller still holding its pre-restore snapshot would flatten the
  /// restored list on the next played channel.
  IptvRecentControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvRecentProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvRecentControllerHash();

  @$internal
  @override
  IptvRecentController create() => IptvRecentController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<IptvRecentEntry> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<IptvRecentEntry>>(value),
    );
  }
}

String _$iptvRecentControllerHash() =>
    r'fe93285a4318bc220fcaa71bb7db932a04d348e8';

/// The channels the viewer played, newest first.
///
/// The history follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would flatten the
/// restored list on the next played channel.

abstract class _$IptvRecentController extends $Notifier<List<IptvRecentEntry>> {
  List<IptvRecentEntry> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<IptvRecentEntry>, List<IptvRecentEntry>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<IptvRecentEntry>, List<IptvRecentEntry>>,
              List<IptvRecentEntry>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
