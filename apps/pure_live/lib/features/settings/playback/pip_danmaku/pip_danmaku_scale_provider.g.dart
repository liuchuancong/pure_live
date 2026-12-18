// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pip_danmaku_scale_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the two choices, persisted under `danmaku.pip.*`.

@ProviderFor(PipDanmakuScaleController)
final pipDanmakuScaleProvider = PipDanmakuScaleControllerProvider._();

/// Owns the two choices, persisted under `danmaku.pip.*`.
final class PipDanmakuScaleControllerProvider
    extends $NotifierProvider<PipDanmakuScaleController, PipDanmakuScale> {
  /// Owns the two choices, persisted under `danmaku.pip.*`.
  PipDanmakuScaleControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pipDanmakuScaleProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pipDanmakuScaleControllerHash();

  @$internal
  @override
  PipDanmakuScaleController create() => PipDanmakuScaleController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PipDanmakuScale value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PipDanmakuScale>(value),
    );
  }
}

String _$pipDanmakuScaleControllerHash() =>
    r'e14b74356a572b85564d288b25dc5626b49fdebc';

/// Owns the two choices, persisted under `danmaku.pip.*`.

abstract class _$PipDanmakuScaleController extends $Notifier<PipDanmakuScale> {
  PipDanmakuScale build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PipDanmakuScale, PipDanmakuScale>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PipDanmakuScale, PipDanmakuScale>,
              PipDanmakuScale,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
