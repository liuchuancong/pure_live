// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'danmaku_repeat_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns those two choices, persisted under `danmaku.repeat.*`.

@ProviderFor(DanmakuRepeatController)
final danmakuRepeatProvider = DanmakuRepeatControllerProvider._();

/// Owns those two choices, persisted under `danmaku.repeat.*`.
final class DanmakuRepeatControllerProvider
    extends $NotifierProvider<DanmakuRepeatController, DanmakuRepeatSettings> {
  /// Owns those two choices, persisted under `danmaku.repeat.*`.
  DanmakuRepeatControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danmakuRepeatProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danmakuRepeatControllerHash();

  @$internal
  @override
  DanmakuRepeatController create() => DanmakuRepeatController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DanmakuRepeatSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DanmakuRepeatSettings>(value),
    );
  }
}

String _$danmakuRepeatControllerHash() =>
    r'b911e7dbde2cd7ce8e81b2ebe567f6d1d16ae4a2';

/// Owns those two choices, persisted under `danmaku.repeat.*`.

abstract class _$DanmakuRepeatController
    extends $Notifier<DanmakuRepeatSettings> {
  DanmakuRepeatSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DanmakuRepeatSettings, DanmakuRepeatSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DanmakuRepeatSettings, DanmakuRepeatSettings>,
              DanmakuRepeatSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
