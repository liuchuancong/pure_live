// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sidebar_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the desktop sidebar's expanded state and width. The window width
/// is not this controller's business: the desktop layout's caller folds
/// the window's size in — a narrow window folds the sidebar once, on the
/// crossing; the toggle always gets it back.

@ProviderFor(SidebarController)
final sidebarProvider = SidebarControllerProvider._();

/// Owns the desktop sidebar's expanded state and width. The window width
/// is not this controller's business: the desktop layout's caller folds
/// the window's size in — a narrow window folds the sidebar once, on the
/// crossing; the toggle always gets it back.
final class SidebarControllerProvider
    extends $NotifierProvider<SidebarController, DesktopSidebarState> {
  /// Owns the desktop sidebar's expanded state and width. The window width
  /// is not this controller's business: the desktop layout's caller folds
  /// the window's size in — a narrow window folds the sidebar once, on the
  /// crossing; the toggle always gets it back.
  SidebarControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sidebarProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sidebarControllerHash();

  @$internal
  @override
  SidebarController create() => SidebarController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DesktopSidebarState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DesktopSidebarState>(value),
    );
  }
}

String _$sidebarControllerHash() => r'07b13daa9f5ba019f92fd60e40ce4d56c23b046c';

/// Owns the desktop sidebar's expanded state and width. The window width
/// is not this controller's business: the desktop layout's caller folds
/// the window's size in — a narrow window folds the sidebar once, on the
/// crossing; the toggle always gets it back.

abstract class _$SidebarController extends $Notifier<DesktopSidebarState> {
  DesktopSidebarState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DesktopSidebarState, DesktopSidebarState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DesktopSidebarState, DesktopSidebarState>,
              DesktopSidebarState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
