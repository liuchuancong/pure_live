// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'refresh_settings_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the follows page's auto-refresh choice.

@ProviderFor(FollowsAutoRefreshController)
final followsAutoRefreshProvider = FollowsAutoRefreshControllerProvider._();

/// Owns the follows page's auto-refresh choice.
final class FollowsAutoRefreshControllerProvider
    extends
        $NotifierProvider<FollowsAutoRefreshController, FollowsAutoRefresh> {
  /// Owns the follows page's auto-refresh choice.
  FollowsAutoRefreshControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'followsAutoRefreshProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$followsAutoRefreshControllerHash();

  @$internal
  @override
  FollowsAutoRefreshController create() => FollowsAutoRefreshController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FollowsAutoRefresh value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FollowsAutoRefresh>(value),
    );
  }
}

String _$followsAutoRefreshControllerHash() =>
    r'88e11936d6db574fa427ec82e899add25ab2794a';

/// Owns the follows page's auto-refresh choice.

abstract class _$FollowsAutoRefreshController
    extends $Notifier<FollowsAutoRefresh> {
  FollowsAutoRefresh build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FollowsAutoRefresh, FollowsAutoRefresh>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FollowsAutoRefresh, FollowsAutoRefresh>,
              FollowsAutoRefresh,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Owns how many followed rooms are refreshed at once. Persists under
/// `refresh.maxConcurrent`; every refresh pass reads it when it starts.

@ProviderFor(MaxConcurrentRefreshController)
final maxConcurrentRefreshProvider = MaxConcurrentRefreshControllerProvider._();

/// Owns how many followed rooms are refreshed at once. Persists under
/// `refresh.maxConcurrent`; every refresh pass reads it when it starts.
final class MaxConcurrentRefreshControllerProvider
    extends $NotifierProvider<MaxConcurrentRefreshController, int> {
  /// Owns how many followed rooms are refreshed at once. Persists under
  /// `refresh.maxConcurrent`; every refresh pass reads it when it starts.
  MaxConcurrentRefreshControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'maxConcurrentRefreshProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$maxConcurrentRefreshControllerHash();

  @$internal
  @override
  MaxConcurrentRefreshController create() => MaxConcurrentRefreshController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$maxConcurrentRefreshControllerHash() =>
    r'd3b37b4a473285904330329cd9eed8cfeef40893';

/// Owns how many followed rooms are refreshed at once. Persists under
/// `refresh.maxConcurrent`; every refresh pass reads it when it starts.

abstract class _$MaxConcurrentRefreshController extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The watch history's cap; the oldest records past it leave on every
/// write. Persists under `history.limit`.

@ProviderFor(HistoryLimitController)
final historyLimitProvider = HistoryLimitControllerProvider._();

/// The watch history's cap; the oldest records past it leave on every
/// write. Persists under `history.limit`.
final class HistoryLimitControllerProvider
    extends $NotifierProvider<HistoryLimitController, int> {
  /// The watch history's cap; the oldest records past it leave on every
  /// write. Persists under `history.limit`.
  HistoryLimitControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historyLimitProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historyLimitControllerHash();

  @$internal
  @override
  HistoryLimitController create() => HistoryLimitController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$historyLimitControllerHash() =>
    r'bca9581383a1046899bbffdb44ef2eeaad3945cc';

/// The watch history's cap; the oldest records past it leave on every
/// write. Persists under `history.limit`.

abstract class _$HistoryLimitController extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
