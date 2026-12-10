// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sites_display_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The platforms the viewer keeps out of the browsing pages (the
/// reference's platform display): the set holds the hidden ids, so an empty
/// set — nothing hidden — shows everything; the choices persist under
/// [hiddenKey].

@ProviderFor(SitesDisplayController)
final sitesDisplayProvider = SitesDisplayControllerProvider._();

/// The platforms the viewer keeps out of the browsing pages (the
/// reference's platform display): the set holds the hidden ids, so an empty
/// set — nothing hidden — shows everything; the choices persist under
/// [hiddenKey].
final class SitesDisplayControllerProvider
    extends $NotifierProvider<SitesDisplayController, Set<String>> {
  /// The platforms the viewer keeps out of the browsing pages (the
  /// reference's platform display): the set holds the hidden ids, so an empty
  /// set — nothing hidden — shows everything; the choices persist under
  /// [hiddenKey].
  SitesDisplayControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sitesDisplayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sitesDisplayControllerHash();

  @$internal
  @override
  SitesDisplayController create() => SitesDisplayController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$sitesDisplayControllerHash() =>
    r'911df6fbe9796a09e5a79a297320e1dd83f1a731';

/// The platforms the viewer keeps out of the browsing pages (the
/// reference's platform display): the set holds the hidden ids, so an empty
/// set — nothing hidden — shows everything; the choices persist under
/// [hiddenKey].

abstract class _$SitesDisplayController extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Owns the platform order and the preferred platform. The order persists
/// under `sites.display.order`, the preference under
/// `sites.display.preferred`; a stored id the registry no longer knows is
/// dropped, and a platform the order has not met yet joins at its
/// registry place, so a new site never goes missing.

@ProviderFor(SitesOrderController)
final sitesOrderProvider = SitesOrderControllerProvider._();

/// Owns the platform order and the preferred platform. The order persists
/// under `sites.display.order`, the preference under
/// `sites.display.preferred`; a stored id the registry no longer knows is
/// dropped, and a platform the order has not met yet joins at its
/// registry place, so a new site never goes missing.
final class SitesOrderControllerProvider
    extends $NotifierProvider<SitesOrderController, SitesOrder> {
  /// Owns the platform order and the preferred platform. The order persists
  /// under `sites.display.order`, the preference under
  /// `sites.display.preferred`; a stored id the registry no longer knows is
  /// dropped, and a platform the order has not met yet joins at its
  /// registry place, so a new site never goes missing.
  SitesOrderControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sitesOrderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sitesOrderControllerHash();

  @$internal
  @override
  SitesOrderController create() => SitesOrderController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SitesOrder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SitesOrder>(value),
    );
  }
}

String _$sitesOrderControllerHash() =>
    r'e3b34111beec226eff7ecceb42a851bf8722876c';

/// Owns the platform order and the preferred platform. The order persists
/// under `sites.display.order`, the preference under
/// `sites.display.preferred`; a stored id the registry no longer knows is
/// dropped, and a platform the order has not met yet joins at its
/// registry place, so a new site never goes missing.

abstract class _$SitesOrderController extends $Notifier<SitesOrder> {
  SitesOrder build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SitesOrder, SitesOrder>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SitesOrder, SitesOrder>,
              SitesOrder,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The site the viewer names as their own: the preferred platform, resolved
/// against the registry so a caller always gets a live site. A registry that
/// has lost the preferred id — a platform removed, or a preference from
/// another build — falls back to the first one, the same way the old
/// per-surface default did.
///
/// A convenience read over [sitesOrderProvider] plus [sitesProvider]; the
/// areas page and the popular grid read the order directly and resolve the
/// id against their own registry access.

@ProviderFor(preferredSite)
final preferredSiteProvider = PreferredSiteProvider._();

/// The site the viewer names as their own: the preferred platform, resolved
/// against the registry so a caller always gets a live site. A registry that
/// has lost the preferred id — a platform removed, or a preference from
/// another build — falls back to the first one, the same way the old
/// per-surface default did.
///
/// A convenience read over [sitesOrderProvider] plus [sitesProvider]; the
/// areas page and the popular grid read the order directly and resolve the
/// id against their own registry access.

final class PreferredSiteProvider
    extends $FunctionalProvider<LiveSite, LiveSite, LiveSite>
    with $Provider<LiveSite> {
  /// The site the viewer names as their own: the preferred platform, resolved
  /// against the registry so a caller always gets a live site. A registry that
  /// has lost the preferred id — a platform removed, or a preference from
  /// another build — falls back to the first one, the same way the old
  /// per-surface default did.
  ///
  /// A convenience read over [sitesOrderProvider] plus [sitesProvider]; the
  /// areas page and the popular grid read the order directly and resolve the
  /// id against their own registry access.
  PreferredSiteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'preferredSiteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$preferredSiteHash();

  @$internal
  @override
  $ProviderElement<LiveSite> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LiveSite create(Ref ref) {
    return preferredSite(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LiveSite value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LiveSite>(value),
    );
  }
}

String _$preferredSiteHash() => r'b1ac3aee23c7f42f92e242fa4d49dd57ec240c1d';
