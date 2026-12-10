// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sites_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The registry of every built-in site, built once per process.
///
/// The sites own no credentials or settings yet; the composition root of
/// `live_sites` (its `createBuiltInLiveSites`) wires what it can by itself
/// and its seams (douyu login renewal, the twitch language filter, huya's
/// H.264 preference) are handed in when the settings store learns to keep
/// them.

@ProviderFor(sites)
final sitesProvider = SitesProvider._();

/// The registry of every built-in site, built once per process.
///
/// The sites own no credentials or settings yet; the composition root of
/// `live_sites` (its `createBuiltInLiveSites`) wires what it can by itself
/// and its seams (douyu login renewal, the twitch language filter, huya's
/// H.264 preference) are handed in when the settings store learns to keep
/// them.

final class SitesProvider
    extends
        $FunctionalProvider<
          LiveSiteRegistry,
          LiveSiteRegistry,
          LiveSiteRegistry
        >
    with $Provider<LiveSiteRegistry> {
  /// The registry of every built-in site, built once per process.
  ///
  /// The sites own no credentials or settings yet; the composition root of
  /// `live_sites` (its `createBuiltInLiveSites`) wires what it can by itself
  /// and its seams (douyu login renewal, the twitch language filter, huya's
  /// H.264 preference) are handed in when the settings store learns to keep
  /// them.
  SitesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sitesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sitesHash();

  @$internal
  @override
  $ProviderElement<LiveSiteRegistry> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LiveSiteRegistry create(Ref ref) {
    return sites(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LiveSiteRegistry value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LiveSiteRegistry>(value),
    );
  }
}

String _$sitesHash() => r'a11991b7f74bd5798681065d6403ec73d084e863';
