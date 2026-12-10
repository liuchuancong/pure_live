// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'iptv_user_agent.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns that override. Persists under [kIptvUserAgentKey]; an empty value
/// removes the key so a fresh install and a cleared field are the same.
///
/// The field follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would stamp the old
/// agent back on the next edit.

@ProviderFor(IptvUserAgentController)
final iptvUserAgentProvider = IptvUserAgentControllerProvider._();

/// Owns that override. Persists under [kIptvUserAgentKey]; an empty value
/// removes the key so a fresh install and a cleared field are the same.
///
/// The field follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would stamp the old
/// agent back on the next edit.
final class IptvUserAgentControllerProvider
    extends $NotifierProvider<IptvUserAgentController, String> {
  /// Owns that override. Persists under [kIptvUserAgentKey]; an empty value
  /// removes the key so a fresh install and a cleared field are the same.
  ///
  /// The field follows the store's change stream like the vod shelf: a
  /// restored backup writes this key straight into the store, and a
  /// controller still holding its pre-restore snapshot would stamp the old
  /// agent back on the next edit.
  IptvUserAgentControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvUserAgentProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvUserAgentControllerHash();

  @$internal
  @override
  IptvUserAgentController create() => IptvUserAgentController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$iptvUserAgentControllerHash() =>
    r'a9d72fe709c6d64b76179c80eeeb6eb5dc78ce80';

/// Owns that override. Persists under [kIptvUserAgentKey]; an empty value
/// removes the key so a fresh install and a cleared field are the same.
///
/// The field follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would stamp the old
/// agent back on the next edit.

abstract class _$IptvUserAgentController extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
