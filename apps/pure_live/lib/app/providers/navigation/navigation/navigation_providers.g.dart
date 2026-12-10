// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'navigation_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The destination the shell currently shows. Riverpod mounts one controller
/// per window because the provider depends on that window's identity.

@ProviderFor(SelectedNavItemController)
final selectedNavItemProvider = SelectedNavItemControllerProvider._();

/// The destination the shell currently shows. Riverpod mounts one controller
/// per window because the provider depends on that window's identity.
final class SelectedNavItemControllerProvider
    extends $NotifierProvider<SelectedNavItemController, NavigationItem> {
  /// The destination the shell currently shows. Riverpod mounts one controller
  /// per window because the provider depends on that window's identity.
  SelectedNavItemControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedNavItemProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[windowIdProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          SelectedNavItemControllerProvider.$allTransitiveDependencies0,
        ],
      );

  static final $allTransitiveDependencies0 = windowIdProvider;

  @override
  String debugGetCreateSourceHash() => _$selectedNavItemControllerHash();

  @$internal
  @override
  SelectedNavItemController create() => SelectedNavItemController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NavigationItem value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NavigationItem>(value),
    );
  }
}

String _$selectedNavItemControllerHash() =>
    r'd5b9f83c00a9e51def91cd23d7828cce81b0be6a';

/// The destination the shell currently shows. Riverpod mounts one controller
/// per window because the provider depends on that window's identity.

abstract class _$SelectedNavItemController extends $Notifier<NavigationItem> {
  NavigationItem build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<NavigationItem, NavigationItem>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<NavigationItem, NavigationItem>,
              NavigationItem,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
