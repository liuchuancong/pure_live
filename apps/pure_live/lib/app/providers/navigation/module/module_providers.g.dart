// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'module_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns which module (live, IPTV, video on demand, music) the shell shows.
///
/// The window, its chrome and the router stay; the sidebar's destinations
/// and the mobile bottom bar follow the module. The choice persists under
/// `browse.module` in the settings store; the default is live. Each window
/// mounts its own controller through its dependency on the window identity.

@ProviderFor(SelectedModuleController)
final selectedModuleProvider = SelectedModuleControllerProvider._();

/// Owns which module (live, IPTV, video on demand, music) the shell shows.
///
/// The window, its chrome and the router stay; the sidebar's destinations
/// and the mobile bottom bar follow the module. The choice persists under
/// `browse.module` in the settings store; the default is live. Each window
/// mounts its own controller through its dependency on the window identity.
final class SelectedModuleControllerProvider
    extends $NotifierProvider<SelectedModuleController, AppModule> {
  /// Owns which module (live, IPTV, video on demand, music) the shell shows.
  ///
  /// The window, its chrome and the router stay; the sidebar's destinations
  /// and the mobile bottom bar follow the module. The choice persists under
  /// `browse.module` in the settings store; the default is live. Each window
  /// mounts its own controller through its dependency on the window identity.
  SelectedModuleControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedModuleProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[windowIdProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          SelectedModuleControllerProvider.$allTransitiveDependencies0,
        ],
      );

  static final $allTransitiveDependencies0 = windowIdProvider;

  @override
  String debugGetCreateSourceHash() => _$selectedModuleControllerHash();

  @$internal
  @override
  SelectedModuleController create() => SelectedModuleController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppModule value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppModule>(value),
    );
  }
}

String _$selectedModuleControllerHash() =>
    r'9333b40ff90e6755d38a7ae95bd1468d7b54bc5a';

/// Owns which module (live, IPTV, video on demand, music) the shell shows.
///
/// The window, its chrome and the router stay; the sidebar's destinations
/// and the mobile bottom bar follow the module. The choice persists under
/// `browse.module` in the settings store; the default is live. Each window
/// mounts its own controller through its dependency on the window identity.

abstract class _$SelectedModuleController extends $Notifier<AppModule> {
  AppModule build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AppModule, AppModule>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppModule, AppModule>,
              AppModule,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
