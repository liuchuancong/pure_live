// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'nav_visibility_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The home menu's visible entries in the viewer's order: the desktop
/// sidebar, the phone drawer and the phone bottom bar all read this one
/// list. At least one entry always stays.

@ProviderFor(NavMenuController)
final navMenuProvider = NavMenuControllerProvider._();

/// The home menu's visible entries in the viewer's order: the desktop
/// sidebar, the phone drawer and the phone bottom bar all read this one
/// list. At least one entry always stays.
final class NavMenuControllerProvider
    extends $NotifierProvider<NavMenuController, List<NavigationItem>> {
  /// The home menu's visible entries in the viewer's order: the desktop
  /// sidebar, the phone drawer and the phone bottom bar all read this one
  /// list. At least one entry always stays.
  NavMenuControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'navMenuProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$navMenuControllerHash();

  @$internal
  @override
  NavMenuController create() => NavMenuController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<NavigationItem> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<NavigationItem>>(value),
    );
  }
}

String _$navMenuControllerHash() => r'bbf6935debbad8be613fe108b42129e434eb7c55';

/// The home menu's visible entries in the viewer's order: the desktop
/// sidebar, the phone drawer and the phone bottom bar all read this one
/// list. At least one entry always stays.

abstract class _$NavMenuController extends $Notifier<List<NavigationItem>> {
  List<NavigationItem> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<NavigationItem>, List<NavigationItem>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<NavigationItem>, List<NavigationItem>>,
              List<NavigationItem>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The destinations in their order, hidden ones included — the settings
/// page's rows, which no switch ever moves.

@ProviderFor(navMenuOrder)
final navMenuOrderProvider = NavMenuOrderProvider._();

/// The destinations in their order, hidden ones included — the settings
/// page's rows, which no switch ever moves.

final class NavMenuOrderProvider
    extends
        $FunctionalProvider<
          List<NavigationItem>,
          List<NavigationItem>,
          List<NavigationItem>
        >
    with $Provider<List<NavigationItem>> {
  /// The destinations in their order, hidden ones included — the settings
  /// page's rows, which no switch ever moves.
  NavMenuOrderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'navMenuOrderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$navMenuOrderHash();

  @$internal
  @override
  $ProviderElement<List<NavigationItem>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<NavigationItem> create(Ref ref) {
    return navMenuOrder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<NavigationItem> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<NavigationItem>>(value),
    );
  }
}

String _$navMenuOrderHash() => r'db912630a237dd0d30be6349bea220980ab9b413';
