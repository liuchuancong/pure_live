// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cache_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The process's one cache manager.
///
/// The folder is read once: moving the cache folder is a restart-time choice
/// (the settings row says so), so a running manager never swaps trees. The
/// transport comes from the app's own factory, so every image follows the
/// proxy in force and lands in the network log like any other request.

@ProviderFor(liveCacheManager)
final liveCacheManagerProvider = LiveCacheManagerProvider._();

/// The process's one cache manager.
///
/// The folder is read once: moving the cache folder is a restart-time choice
/// (the settings row says so), so a running manager never swaps trees. The
/// transport comes from the app's own factory, so every image follows the
/// proxy in force and lands in the network log like any other request.

final class LiveCacheManagerProvider
    extends
        $FunctionalProvider<
          LiveCacheManager,
          LiveCacheManager,
          LiveCacheManager
        >
    with $Provider<LiveCacheManager> {
  /// The process's one cache manager.
  ///
  /// The folder is read once: moving the cache folder is a restart-time choice
  /// (the settings row says so), so a running manager never swaps trees. The
  /// transport comes from the app's own factory, so every image follows the
  /// proxy in force and lands in the network log like any other request.
  LiveCacheManagerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'liveCacheManagerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$liveCacheManagerHash();

  @$internal
  @override
  $ProviderElement<LiveCacheManager> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LiveCacheManager create(Ref ref) {
    return liveCacheManager(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LiveCacheManager value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LiveCacheManager>(value),
    );
  }
}

String _$liveCacheManagerHash() => r'4e2af7f3a5886de07171ac6b45886dfef54633a3';

/// Owns the stored cache choices; a write lands in the store and the running
/// manager reads the new limits on its next request.

@ProviderFor(LiveCacheSettingsController)
final liveCacheSettingsProvider = LiveCacheSettingsControllerProvider._();

/// Owns the stored cache choices; a write lands in the store and the running
/// manager reads the new limits on its next request.
final class LiveCacheSettingsControllerProvider
    extends $NotifierProvider<LiveCacheSettingsController, LiveCacheSettings> {
  /// Owns the stored cache choices; a write lands in the store and the running
  /// manager reads the new limits on its next request.
  LiveCacheSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'liveCacheSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$liveCacheSettingsControllerHash();

  @$internal
  @override
  LiveCacheSettingsController create() => LiveCacheSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LiveCacheSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LiveCacheSettings>(value),
    );
  }
}

String _$liveCacheSettingsControllerHash() =>
    r'8d0b4f871af9cd7ef3388fb55aae6183133214f4';

/// Owns the stored cache choices; a write lands in the store and the running
/// manager reads the new limits on its next request.

abstract class _$LiveCacheSettingsController
    extends $Notifier<LiveCacheSettings> {
  LiveCacheSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LiveCacheSettings, LiveCacheSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LiveCacheSettings, LiveCacheSettings>,
              LiveCacheSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Keeps the running manager in step with the stored choices.
///
/// The root reads this once, and `refreshSettings` invalidates the settings
/// provider after a restore, which rebuilds this one and applies the restored
/// limits without a restart.

@ProviderFor(liveCacheConfigSync)
final liveCacheConfigSyncProvider = LiveCacheConfigSyncProvider._();

/// Keeps the running manager in step with the stored choices.
///
/// The root reads this once, and `refreshSettings` invalidates the settings
/// provider after a restore, which rebuilds this one and applies the restored
/// limits without a restart.

final class LiveCacheConfigSyncProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Keeps the running manager in step with the stored choices.
  ///
  /// The root reads this once, and `refreshSettings` invalidates the settings
  /// provider after a restore, which rebuilds this one and applies the restored
  /// limits without a restart.
  LiveCacheConfigSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'liveCacheConfigSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$liveCacheConfigSyncHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return liveCacheConfigSync(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$liveCacheConfigSyncHash() =>
    r'9002eb5039714005e80390785f55711383777347';

/// A snapshot of the cache's counters for the settings pane.
///
/// Invalidate it after a cleanup; it never scans the folder on its own beyond
/// the index the manager already keeps.

@ProviderFor(cacheStatistics)
final cacheStatisticsProvider = CacheStatisticsProvider._();

/// A snapshot of the cache's counters for the settings pane.
///
/// Invalidate it after a cleanup; it never scans the folder on its own beyond
/// the index the manager already keeps.

final class CacheStatisticsProvider
    extends
        $FunctionalProvider<
          AsyncValue<CacheStatistics>,
          CacheStatistics,
          FutureOr<CacheStatistics>
        >
    with $FutureModifier<CacheStatistics>, $FutureProvider<CacheStatistics> {
  /// A snapshot of the cache's counters for the settings pane.
  ///
  /// Invalidate it after a cleanup; it never scans the folder on its own beyond
  /// the index the manager already keeps.
  CacheStatisticsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cacheStatisticsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cacheStatisticsHash();

  @$internal
  @override
  $FutureProviderElement<CacheStatistics> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CacheStatistics> create(Ref ref) {
    return cacheStatistics(ref);
  }
}

String _$cacheStatisticsHash() => r'71dbf9d39074a0a4f5ea6a43821a7606c1d0f572';
