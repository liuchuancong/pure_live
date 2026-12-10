// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'platform_preferences_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the YouTube chat scope.

@ProviderFor(YoutubeAllChatController)
final youtubeAllChatProvider = YoutubeAllChatControllerProvider._();

/// Owns the YouTube chat scope.
final class YoutubeAllChatControllerProvider
    extends $NotifierProvider<YoutubeAllChatController, bool> {
  /// Owns the YouTube chat scope.
  YoutubeAllChatControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'youtubeAllChatProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$youtubeAllChatControllerHash();

  @$internal
  @override
  YoutubeAllChatController create() => YoutubeAllChatController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$youtubeAllChatControllerHash() =>
    r'dc342fa748d4154b617f017376250ff78c0960e3';

/// Owns the YouTube chat scope.

abstract class _$YoutubeAllChatController extends $Notifier<bool> {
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

/// Owns Huya's H.264 preference.

@ProviderFor(PreferH264Controller)
final preferH264Provider = PreferH264ControllerProvider._();

/// Owns Huya's H.264 preference.
final class PreferH264ControllerProvider
    extends $NotifierProvider<PreferH264Controller, bool> {
  /// Owns Huya's H.264 preference.
  PreferH264ControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'preferH264Provider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$preferH264ControllerHash();

  @$internal
  @override
  PreferH264Controller create() => PreferH264Controller();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$preferH264ControllerHash() =>
    r'd00d69cd412cb3d740ad89f0c59f36fa85f48172';

/// Owns Huya's H.264 preference.

abstract class _$PreferH264Controller extends $Notifier<bool> {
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

/// Owns the forced renewal switch.

@ProviderFor(DouyuForceRenewController)
final douyuForceRenewProvider = DouyuForceRenewControllerProvider._();

/// Owns the forced renewal switch.
final class DouyuForceRenewControllerProvider
    extends $NotifierProvider<DouyuForceRenewController, bool> {
  /// Owns the forced renewal switch.
  DouyuForceRenewControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'douyuForceRenewProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$douyuForceRenewControllerHash();

  @$internal
  @override
  DouyuForceRenewController create() => DouyuForceRenewController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$douyuForceRenewControllerHash() =>
    r'c0102b698d8706798f1c00ad6ba95dd84a3826b7';

/// Owns the forced renewal switch.

abstract class _$DouyuForceRenewController extends $Notifier<bool> {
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
