// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'browse_settings_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the browsing settings the home feed and its grids read.
///
/// The values live here, not in the widgets, so the settings page writes
/// through `set` and every surface follows at once; the initial value
/// comes from the stored `browse.crossSpacing`/`browse.mainSpacing` and every
/// setter writes it back, and no widget changes.

@ProviderFor(BrowseSettingsController)
final browseSettingsProvider = BrowseSettingsControllerProvider._();

/// Owns the browsing settings the home feed and its grids read.
///
/// The values live here, not in the widgets, so the settings page writes
/// through `set` and every surface follows at once; the initial value
/// comes from the stored `browse.crossSpacing`/`browse.mainSpacing` and every
/// setter writes it back, and no widget changes.
final class BrowseSettingsControllerProvider
    extends $NotifierProvider<BrowseSettingsController, BrowseSettings> {
  /// Owns the browsing settings the home feed and its grids read.
  ///
  /// The values live here, not in the widgets, so the settings page writes
  /// through `set` and every surface follows at once; the initial value
  /// comes from the stored `browse.crossSpacing`/`browse.mainSpacing` and every
  /// setter writes it back, and no widget changes.
  BrowseSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'browseSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$browseSettingsControllerHash();

  @$internal
  @override
  BrowseSettingsController create() => BrowseSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BrowseSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BrowseSettings>(value),
    );
  }
}

String _$browseSettingsControllerHash() =>
    r'ec58308aa294c0fe16d421134e0bf7d73fd4af9d';

/// Owns the browsing settings the home feed and its grids read.
///
/// The values live here, not in the widgets, so the settings page writes
/// through `set` and every surface follows at once; the initial value
/// comes from the stored `browse.crossSpacing`/`browse.mainSpacing` and every
/// setter writes it back, and no widget changes.

abstract class _$BrowseSettingsController extends $Notifier<BrowseSettings> {
  BrowseSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BrowseSettings, BrowseSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BrowseSettings, BrowseSettings>,
              BrowseSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Owns the collection layout (cards or rows), one choice for every feed
/// that uses the shared card grid; persists under `browse.layout`.

@ProviderFor(BrowseLayoutController)
final browseLayoutProvider = BrowseLayoutControllerProvider._();

/// Owns the collection layout (cards or rows), one choice for every feed
/// that uses the shared card grid; persists under `browse.layout`.
final class BrowseLayoutControllerProvider
    extends $NotifierProvider<BrowseLayoutController, CardLayout> {
  /// Owns the collection layout (cards or rows), one choice for every feed
  /// that uses the shared card grid; persists under `browse.layout`.
  BrowseLayoutControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'browseLayoutProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$browseLayoutControllerHash();

  @$internal
  @override
  BrowseLayoutController create() => BrowseLayoutController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CardLayout value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CardLayout>(value),
    );
  }
}

String _$browseLayoutControllerHash() =>
    r'78b5ca07ffa327a80a92f68630519a7974b6fb19';

/// Owns the collection layout (cards or rows), one choice for every feed
/// that uses the shared card grid; persists under `browse.layout`.

abstract class _$BrowseLayoutController extends $Notifier<CardLayout> {
  CardLayout build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CardLayout, CardLayout>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CardLayout, CardLayout>,
              CardLayout,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
