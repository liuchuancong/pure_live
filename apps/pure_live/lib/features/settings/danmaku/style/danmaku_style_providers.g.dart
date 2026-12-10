// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'danmaku_style_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the danmaku style, persisted under `danmaku.style.*`; the player
/// surface rebuilds its barrage config on every change.

@ProviderFor(DanmakuStyleController)
final danmakuStyleProvider = DanmakuStyleControllerProvider._();

/// Owns the danmaku style, persisted under `danmaku.style.*`; the player
/// surface rebuilds its barrage config on every change.
final class DanmakuStyleControllerProvider
    extends $NotifierProvider<DanmakuStyleController, DanmakuStyle> {
  /// Owns the danmaku style, persisted under `danmaku.style.*`; the player
  /// surface rebuilds its barrage config on every change.
  DanmakuStyleControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danmakuStyleProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danmakuStyleControllerHash();

  @$internal
  @override
  DanmakuStyleController create() => DanmakuStyleController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DanmakuStyle value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DanmakuStyle>(value),
    );
  }
}

String _$danmakuStyleControllerHash() =>
    r'4a504bd70f2d45c1e92246835f065e3e18f1c7bd';

/// Owns the danmaku style, persisted under `danmaku.style.*`; the player
/// surface rebuilds its barrage config on every change.

abstract class _$DanmakuStyleController extends $Notifier<DanmakuStyle> {
  DanmakuStyle build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DanmakuStyle, DanmakuStyle>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DanmakuStyle, DanmakuStyle>,
              DanmakuStyle,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Owns the danmaku frame rate, persisted under `danmaku.style.fps` and
/// `danmaku.style.autoFps`.

@ProviderFor(DanmakuFrameRateController)
final danmakuFrameRateProvider = DanmakuFrameRateControllerProvider._();

/// Owns the danmaku frame rate, persisted under `danmaku.style.fps` and
/// `danmaku.style.autoFps`.
final class DanmakuFrameRateControllerProvider
    extends $NotifierProvider<DanmakuFrameRateController, DanmakuFrameRate> {
  /// Owns the danmaku frame rate, persisted under `danmaku.style.fps` and
  /// `danmaku.style.autoFps`.
  DanmakuFrameRateControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danmakuFrameRateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danmakuFrameRateControllerHash();

  @$internal
  @override
  DanmakuFrameRateController create() => DanmakuFrameRateController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DanmakuFrameRate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DanmakuFrameRate>(value),
    );
  }
}

String _$danmakuFrameRateControllerHash() =>
    r'ab150d3d6410eee5c6ced8c562699997d785e91a';

/// Owns the danmaku frame rate, persisted under `danmaku.style.fps` and
/// `danmaku.style.autoFps`.

abstract class _$DanmakuFrameRateController
    extends $Notifier<DanmakuFrameRate> {
  DanmakuFrameRate build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DanmakuFrameRate, DanmakuFrameRate>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DanmakuFrameRate, DanmakuFrameRate>,
              DanmakuFrameRate,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The rate sent to the flame renderer, recomputed when the panel's rate or
/// the general refresh-rate mode changes.

@ProviderFor(danmakuEffectiveFps)
final danmakuEffectiveFpsProvider = DanmakuEffectiveFpsProvider._();

/// The rate sent to the flame renderer, recomputed when the panel's rate or
/// the general refresh-rate mode changes.

final class DanmakuEffectiveFpsProvider
    extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// The rate sent to the flame renderer, recomputed when the panel's rate or
  /// the general refresh-rate mode changes.
  DanmakuEffectiveFpsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danmakuEffectiveFpsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danmakuEffectiveFpsHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return danmakuEffectiveFps(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$danmakuEffectiveFpsHash() =>
    r'a0265ccb51232b57e609c2f5946ba8eb0af499e1';

/// Whether a tap on a flying danmaku opens its actions (the reference's
/// `enableDanmakuTapInteraction`, on by default).

@ProviderFor(DanmakuTapInteractionController)
final danmakuTapInteractionProvider =
    DanmakuTapInteractionControllerProvider._();

/// Whether a tap on a flying danmaku opens its actions (the reference's
/// `enableDanmakuTapInteraction`, on by default).
final class DanmakuTapInteractionControllerProvider
    extends $NotifierProvider<DanmakuTapInteractionController, bool> {
  /// Whether a tap on a flying danmaku opens its actions (the reference's
  /// `enableDanmakuTapInteraction`, on by default).
  DanmakuTapInteractionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danmakuTapInteractionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danmakuTapInteractionControllerHash();

  @$internal
  @override
  DanmakuTapInteractionController create() => DanmakuTapInteractionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$danmakuTapInteractionControllerHash() =>
    r'a0f89c43cef8bd8ced530e3f84eb6c06b8acac3f';

/// Whether a tap on a flying danmaku opens its actions (the reference's
/// `enableDanmakuTapInteraction`, on by default).

abstract class _$DanmakuTapInteractionController extends $Notifier<bool> {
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

/// Whether long-pressing a flying danmaku opens its actions (the reference's
/// `enableDanmakuLongPressInteraction`, on by default).

@ProviderFor(DanmakuLongPressInteractionController)
final danmakuLongPressInteractionProvider =
    DanmakuLongPressInteractionControllerProvider._();

/// Whether long-pressing a flying danmaku opens its actions (the reference's
/// `enableDanmakuLongPressInteraction`, on by default).
final class DanmakuLongPressInteractionControllerProvider
    extends $NotifierProvider<DanmakuLongPressInteractionController, bool> {
  /// Whether long-pressing a flying danmaku opens its actions (the reference's
  /// `enableDanmakuLongPressInteraction`, on by default).
  DanmakuLongPressInteractionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danmakuLongPressInteractionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$danmakuLongPressInteractionControllerHash();

  @$internal
  @override
  DanmakuLongPressInteractionController create() =>
      DanmakuLongPressInteractionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$danmakuLongPressInteractionControllerHash() =>
    r'0283229ba1e78ab9b7b6c8e754d5a07b5f5d7a58';

/// Whether long-pressing a flying danmaku opens its actions (the reference's
/// `enableDanmakuLongPressInteraction`, on by default).

abstract class _$DanmakuLongPressInteractionController extends $Notifier<bool> {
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
