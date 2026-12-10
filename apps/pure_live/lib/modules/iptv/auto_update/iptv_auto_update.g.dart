// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'iptv_auto_update.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The chosen update interval: a preference read once at boot, written on
/// every change, so the updater and the settings card never disagree.
///
/// The choice follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would ignore the
/// restored interval (the updater reads this provider every tick).

@ProviderFor(IptvUpdateIntervalController)
final iptvUpdateIntervalProvider = IptvUpdateIntervalControllerProvider._();

/// The chosen update interval: a preference read once at boot, written on
/// every change, so the updater and the settings card never disagree.
///
/// The choice follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would ignore the
/// restored interval (the updater reads this provider every tick).
final class IptvUpdateIntervalControllerProvider
    extends
        $NotifierProvider<IptvUpdateIntervalController, IptvUpdateInterval> {
  /// The chosen update interval: a preference read once at boot, written on
  /// every change, so the updater and the settings card never disagree.
  ///
  /// The choice follows the store's change stream like the vod shelf: a
  /// restored backup writes this key straight into the store, and a
  /// controller still holding its pre-restore snapshot would ignore the
  /// restored interval (the updater reads this provider every tick).
  IptvUpdateIntervalControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvUpdateIntervalProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvUpdateIntervalControllerHash();

  @$internal
  @override
  IptvUpdateIntervalController create() => IptvUpdateIntervalController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IptvUpdateInterval value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IptvUpdateInterval>(value),
    );
  }
}

String _$iptvUpdateIntervalControllerHash() =>
    r'150e243dd78f5a4d6c1c9dfc9c01bc05292e0767';

/// The chosen update interval: a preference read once at boot, written on
/// every change, so the updater and the settings card never disagree.
///
/// The choice follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would ignore the
/// restored interval (the updater reads this provider every tick).

abstract class _$IptvUpdateIntervalController
    extends $Notifier<IptvUpdateInterval> {
  IptvUpdateInterval build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<IptvUpdateInterval, IptvUpdateInterval>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<IptvUpdateInterval, IptvUpdateInterval>,
              IptvUpdateInterval,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Owns that switch. Follows the store's change stream like the interval
/// above: a restored backup writes the key straight into the store, and a
/// controller on its pre-restore snapshot would flip it back on the next
/// toggle.

@ProviderFor(IptvAutoSyncController)
final iptvAutoSyncProvider = IptvAutoSyncControllerProvider._();

/// Owns that switch. Follows the store's change stream like the interval
/// above: a restored backup writes the key straight into the store, and a
/// controller on its pre-restore snapshot would flip it back on the next
/// toggle.
final class IptvAutoSyncControllerProvider
    extends $NotifierProvider<IptvAutoSyncController, bool> {
  /// Owns that switch. Follows the store's change stream like the interval
  /// above: a restored backup writes the key straight into the store, and a
  /// controller on its pre-restore snapshot would flip it back on the next
  /// toggle.
  IptvAutoSyncControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvAutoSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvAutoSyncControllerHash();

  @$internal
  @override
  IptvAutoSyncController create() => IptvAutoSyncController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$iptvAutoSyncControllerHash() =>
    r'539ab5c43618579e180c03859ef0f3267521654f';

/// Owns that switch. Follows the store's change stream like the interval
/// above: a restored backup writes the key straight into the store, and a
/// controller on its pre-restore snapshot would flip it back on the next
/// toggle.

abstract class _$IptvAutoSyncController extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The process-wide guide updater, started by the app root.

@ProviderFor(iptvAutoUpdater)
final iptvAutoUpdaterProvider = IptvAutoUpdaterProvider._();

/// The process-wide guide updater, started by the app root.

final class IptvAutoUpdaterProvider
    extends
        $FunctionalProvider<IptvAutoUpdater, IptvAutoUpdater, IptvAutoUpdater>
    with $Provider<IptvAutoUpdater> {
  /// The process-wide guide updater, started by the app root.
  IptvAutoUpdaterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvAutoUpdaterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvAutoUpdaterHash();

  @$internal
  @override
  $ProviderElement<IptvAutoUpdater> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  IptvAutoUpdater create(Ref ref) {
    return iptvAutoUpdater(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IptvAutoUpdater value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IptvAutoUpdater>(value),
    );
  }
}

String _$iptvAutoUpdaterHash() => r'dddc97722746b841f4ee81d733237c92422fef32';
