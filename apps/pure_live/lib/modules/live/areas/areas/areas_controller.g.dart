// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'areas_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The areas page's catalogues: one per platform (the reference's
/// `AreaCatalog`), each loaded when its tab is first shown and kept while
/// the app runs — switching tabs never refetches.
///
/// The page asks; a notifier never loads from inside its own build.

@ProviderFor(AreasCatalogController)
final areasCatalogProvider = AreasCatalogControllerProvider._();

/// The areas page's catalogues: one per platform (the reference's
/// `AreaCatalog`), each loaded when its tab is first shown and kept while
/// the app runs — switching tabs never refetches.
///
/// The page asks; a notifier never loads from inside its own build.
final class AreasCatalogControllerProvider
    extends
        $NotifierProvider<
          AreasCatalogController,
          Map<String, PlatformAreasState>
        > {
  /// The areas page's catalogues: one per platform (the reference's
  /// `AreaCatalog`), each loaded when its tab is first shown and kept while
  /// the app runs — switching tabs never refetches.
  ///
  /// The page asks; a notifier never loads from inside its own build.
  AreasCatalogControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'areasCatalogProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$areasCatalogControllerHash();

  @$internal
  @override
  AreasCatalogController create() => AreasCatalogController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, PlatformAreasState> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, PlatformAreasState>>(
        value,
      ),
    );
  }
}

String _$areasCatalogControllerHash() =>
    r'1eb4ce3fce1374dfa8e706d7a236ff434ea426fd';

/// The areas page's catalogues: one per platform (the reference's
/// `AreaCatalog`), each loaded when its tab is first shown and kept while
/// the app runs — switching tabs never refetches.
///
/// The page asks; a notifier never loads from inside its own build.

abstract class _$AreasCatalogController
    extends $Notifier<Map<String, PlatformAreasState>> {
  Map<String, PlatformAreasState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              Map<String, PlatformAreasState>,
              Map<String, PlatformAreasState>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<String, PlatformAreasState>,
                Map<String, PlatformAreasState>
              >,
              Map<String, PlatformAreasState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The areas page's tile form, stored under `areas.layout`: the icon above
/// the name (the catalogue's posters) unless the viewer chose the row.

@ProviderFor(AreaLayoutController)
final areaLayoutProvider = AreaLayoutControllerProvider._();

/// The areas page's tile form, stored under `areas.layout`: the icon above
/// the name (the catalogue's posters) unless the viewer chose the row.
final class AreaLayoutControllerProvider
    extends $NotifierProvider<AreaLayoutController, AreaCardLayout> {
  /// The areas page's tile form, stored under `areas.layout`: the icon above
  /// the name (the catalogue's posters) unless the viewer chose the row.
  AreaLayoutControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'areaLayoutProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$areaLayoutControllerHash();

  @$internal
  @override
  AreaLayoutController create() => AreaLayoutController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AreaCardLayout value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AreaCardLayout>(value),
    );
  }
}

String _$areaLayoutControllerHash() =>
    r'62938f0e17d1bff65b2d1db613787df7e0bb85e4';

/// The areas page's tile form, stored under `areas.layout`: the icon above
/// the name (the catalogue's posters) unless the viewer chose the row.

abstract class _$AreaLayoutController extends $Notifier<AreaCardLayout> {
  AreaCardLayout build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AreaCardLayout, AreaCardLayout>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AreaCardLayout, AreaCardLayout>,
              AreaCardLayout,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The areas page's shown platform, remembered under `browse.areas.site`.

@ProviderFor(AreasSiteController)
final areasSiteProvider = AreasSiteControllerProvider._();

/// The areas page's shown platform, remembered under `browse.areas.site`.
final class AreasSiteControllerProvider
    extends $NotifierProvider<AreasSiteController, String> {
  /// The areas page's shown platform, remembered under `browse.areas.site`.
  AreasSiteControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'areasSiteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$areasSiteControllerHash();

  @$internal
  @override
  AreasSiteController create() => AreasSiteController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$areasSiteControllerHash() =>
    r'7586339bdaae6ac3b9470219d0619a3b39caf819';

/// The areas page's shown platform, remembered under `browse.areas.site`.

abstract class _$AreasSiteController extends $Notifier<String> {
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

/// The areas page's inline search word. The toolbar's word filters the area
/// catalogue the page is showing — this page browses areas, so its search
/// stays on areas instead of being handed to the room search.

@ProviderFor(AreasInlineSearchController)
final areasInlineSearchProvider = AreasInlineSearchControllerProvider._();

/// The areas page's inline search word. The toolbar's word filters the area
/// catalogue the page is showing — this page browses areas, so its search
/// stays on areas instead of being handed to the room search.
final class AreasInlineSearchControllerProvider
    extends $NotifierProvider<AreasInlineSearchController, String?> {
  /// The areas page's inline search word. The toolbar's word filters the area
  /// catalogue the page is showing — this page browses areas, so its search
  /// stays on areas instead of being handed to the room search.
  AreasInlineSearchControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'areasInlineSearchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$areasInlineSearchControllerHash();

  @$internal
  @override
  AreasInlineSearchController create() => AreasInlineSearchController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$areasInlineSearchControllerHash() =>
    r'0808249d9aec7252d1fd6aeb9b07bfacd5e51ae3';

/// The areas page's inline search word. The toolbar's word filters the area
/// catalogue the page is showing — this page browses areas, so its search
/// stays on areas instead of being handed to the room search.

abstract class _$AreasInlineSearchController extends $Notifier<String?> {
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

/// The areas view, readable above the page: a phone's top bar offers the more
/// menu, and the menu's view switch has to reach the page.

@ProviderFor(AreasViewController)
final areasViewProvider = AreasViewControllerProvider._();

/// The areas view, readable above the page: a phone's top bar offers the more
/// menu, and the menu's view switch has to reach the page.
final class AreasViewControllerProvider
    extends $NotifierProvider<AreasViewController, AreasView> {
  /// The areas view, readable above the page: a phone's top bar offers the more
  /// menu, and the menu's view switch has to reach the page.
  AreasViewControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'areasViewProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$areasViewControllerHash();

  @$internal
  @override
  AreasViewController create() => AreasViewController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AreasView value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AreasView>(value),
    );
  }
}

String _$areasViewControllerHash() =>
    r'114f29c308e05aad0b01feb8aae7a0f7305e7946';

/// The areas view, readable above the page: a phone's top bar offers the more
/// menu, and the menu's view switch has to reach the page.

abstract class _$AreasViewController extends $Notifier<AreasView> {
  AreasView build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AreasView, AreasView>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AreasView, AreasView>,
              AreasView,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
