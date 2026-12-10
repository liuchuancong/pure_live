// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bilimusic_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Reads and persists [BiliMusicSettings].

@ProviderFor(BiliMusicSettingsController)
final biliMusicSettingsProvider = BiliMusicSettingsControllerProvider._();

/// Reads and persists [BiliMusicSettings].
final class BiliMusicSettingsControllerProvider
    extends $NotifierProvider<BiliMusicSettingsController, BiliMusicSettings> {
  /// Reads and persists [BiliMusicSettings].
  BiliMusicSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biliMusicSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biliMusicSettingsControllerHash();

  @$internal
  @override
  BiliMusicSettingsController create() => BiliMusicSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BiliMusicSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BiliMusicSettings>(value),
    );
  }
}

String _$biliMusicSettingsControllerHash() =>
    r'8bbce752c7ed97c575c81eb535c24186def1b9f7';

/// Reads and persists [BiliMusicSettings].

abstract class _$BiliMusicSettingsController
    extends $Notifier<BiliMusicSettings> {
  BiliMusicSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BiliMusicSettings, BiliMusicSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BiliMusicSettings, BiliMusicSettings>,
              BiliMusicSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
