// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_danmaku.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the comment settings.

@ProviderFor(HongguoDanmakuSettingsController)
final hongguoDanmakuSettingsProvider =
    HongguoDanmakuSettingsControllerProvider._();

/// Owns the comment settings.
final class HongguoDanmakuSettingsControllerProvider
    extends
        $NotifierProvider<
          HongguoDanmakuSettingsController,
          HongguoDanmakuSettings
        > {
  /// Owns the comment settings.
  HongguoDanmakuSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoDanmakuSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoDanmakuSettingsControllerHash();

  @$internal
  @override
  HongguoDanmakuSettingsController create() =>
      HongguoDanmakuSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoDanmakuSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoDanmakuSettings>(value),
    );
  }
}

String _$hongguoDanmakuSettingsControllerHash() =>
    r'bd360f597e9298ba3e9ada136b73138952ed2ef3';

/// Owns the comment settings.

abstract class _$HongguoDanmakuSettingsController
    extends $Notifier<HongguoDanmakuSettings> {
  HongguoDanmakuSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<HongguoDanmakuSettings, HongguoDanmakuSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoDanmakuSettings, HongguoDanmakuSettings>,
              HongguoDanmakuSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
