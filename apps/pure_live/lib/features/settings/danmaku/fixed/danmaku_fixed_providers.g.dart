// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'danmaku_fixed_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the top-pinned lane's switch.

@ProviderFor(DanmakuFixedTopController)
final danmakuFixedTopProvider = DanmakuFixedTopControllerProvider._();

/// Owns the top-pinned lane's switch.
final class DanmakuFixedTopControllerProvider
    extends $NotifierProvider<DanmakuFixedTopController, bool> {
  /// Owns the top-pinned lane's switch.
  DanmakuFixedTopControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danmakuFixedTopProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danmakuFixedTopControllerHash();

  @$internal
  @override
  DanmakuFixedTopController create() => DanmakuFixedTopController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$danmakuFixedTopControllerHash() =>
    r'27f81f6057a97e4a57ea405ff05c78d428ca0670';

/// Owns the top-pinned lane's switch.

abstract class _$DanmakuFixedTopController extends $Notifier<bool> {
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

/// Owns the bottom-pinned lane's switch.

@ProviderFor(DanmakuFixedBottomController)
final danmakuFixedBottomProvider = DanmakuFixedBottomControllerProvider._();

/// Owns the bottom-pinned lane's switch.
final class DanmakuFixedBottomControllerProvider
    extends $NotifierProvider<DanmakuFixedBottomController, bool> {
  /// Owns the bottom-pinned lane's switch.
  DanmakuFixedBottomControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danmakuFixedBottomProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danmakuFixedBottomControllerHash();

  @$internal
  @override
  DanmakuFixedBottomController create() => DanmakuFixedBottomController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$danmakuFixedBottomControllerHash() =>
    r'4fbc44e8d5a19fd7647a1c6e190fdf7d3f4500ad';

/// Owns the bottom-pinned lane's switch.

abstract class _$DanmakuFixedBottomController extends $Notifier<bool> {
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

/// Owns how long a pinned message stays.

@ProviderFor(DanmakuFixedDurationController)
final danmakuFixedDurationProvider = DanmakuFixedDurationControllerProvider._();

/// Owns how long a pinned message stays.
final class DanmakuFixedDurationControllerProvider
    extends $NotifierProvider<DanmakuFixedDurationController, double> {
  /// Owns how long a pinned message stays.
  DanmakuFixedDurationControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danmakuFixedDurationProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danmakuFixedDurationControllerHash();

  @$internal
  @override
  DanmakuFixedDurationController create() => DanmakuFixedDurationController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$danmakuFixedDurationControllerHash() =>
    r'8f57a84086837e59b1d526ad8f367b74a1cf7bb9';

/// Owns how long a pinned message stays.

abstract class _$DanmakuFixedDurationController extends $Notifier<double> {
  double build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<double, double>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<double, double>,
              double,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
