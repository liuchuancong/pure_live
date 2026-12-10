// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'iptv_now_playing.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The channel the module's embedded player is showing right now, by library
/// id — the channel list reads it to keep the on-air row marked and revealed,
/// and clears it when the player closes. Null while nothing plays.

@ProviderFor(IptvNowPlayingController)
final iptvNowPlayingProvider = IptvNowPlayingControllerProvider._();

/// The channel the module's embedded player is showing right now, by library
/// id — the channel list reads it to keep the on-air row marked and revealed,
/// and clears it when the player closes. Null while nothing plays.
final class IptvNowPlayingControllerProvider
    extends $NotifierProvider<IptvNowPlayingController, String?> {
  /// The channel the module's embedded player is showing right now, by library
  /// id — the channel list reads it to keep the on-air row marked and revealed,
  /// and clears it when the player closes. Null while nothing plays.
  IptvNowPlayingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvNowPlayingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvNowPlayingControllerHash();

  @$internal
  @override
  IptvNowPlayingController create() => IptvNowPlayingController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$iptvNowPlayingControllerHash() =>
    r'311f2a356e6451906549b1ff6479932c0128ef99';

/// The channel the module's embedded player is showing right now, by library
/// id — the channel list reads it to keep the on-air row marked and revealed,
/// and clears it when the player closes. Null while nothing plays.

abstract class _$IptvNowPlayingController extends $Notifier<String?> {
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
