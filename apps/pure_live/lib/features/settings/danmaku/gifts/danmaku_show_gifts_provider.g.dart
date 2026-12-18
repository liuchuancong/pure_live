// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'danmaku_show_gifts_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the flying-gift switch.

@ProviderFor(DanmakuShowGiftsController)
final danmakuShowGiftsProvider = DanmakuShowGiftsControllerProvider._();

/// Owns the flying-gift switch.
final class DanmakuShowGiftsControllerProvider
    extends $NotifierProvider<DanmakuShowGiftsController, bool> {
  /// Owns the flying-gift switch.
  DanmakuShowGiftsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danmakuShowGiftsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danmakuShowGiftsControllerHash();

  @$internal
  @override
  DanmakuShowGiftsController create() => DanmakuShowGiftsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$danmakuShowGiftsControllerHash() =>
    r'bc1bfada95638dcaf0efd30327795ac08d4af106';

/// Owns the flying-gift switch.

abstract class _$DanmakuShowGiftsController extends $Notifier<bool> {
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
