// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'danmaku_hold_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the hold switch.

@ProviderFor(DanmakuHoldController)
final danmakuHoldProvider = DanmakuHoldControllerProvider._();

/// Owns the hold switch.
final class DanmakuHoldControllerProvider
    extends $NotifierProvider<DanmakuHoldController, bool> {
  /// Owns the hold switch.
  DanmakuHoldControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danmakuHoldProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danmakuHoldControllerHash();

  @$internal
  @override
  DanmakuHoldController create() => DanmakuHoldController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$danmakuHoldControllerHash() =>
    r'f5307d856b1c5706dc827bbe0e76725aae8dbda5';

/// Owns the hold switch.

abstract class _$DanmakuHoldController extends $Notifier<bool> {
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
