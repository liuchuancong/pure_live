// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'module_playback_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// One module's stored playback settings, persisted under
/// `playback.<module>.*`; the same keys the shared provider uses, namespaced
/// by the module, so the modules drift apart by choice and never by accident.

@ProviderFor(ModulePlaybackSettingsController)
final modulePlaybackSettingsProvider =
    ModulePlaybackSettingsControllerFamily._();

/// One module's stored playback settings, persisted under
/// `playback.<module>.*`; the same keys the shared provider uses, namespaced
/// by the module, so the modules drift apart by choice and never by accident.
final class ModulePlaybackSettingsControllerProvider
    extends
        $NotifierProvider<
          ModulePlaybackSettingsController,
          ModulePlaybackSettings
        > {
  /// One module's stored playback settings, persisted under
  /// `playback.<module>.*`; the same keys the shared provider uses, namespaced
  /// by the module, so the modules drift apart by choice and never by accident.
  ModulePlaybackSettingsControllerProvider._({
    required ModulePlaybackSettingsControllerFamily super.from,
    required PlayerModule super.argument,
  }) : super(
         retry: null,
         name: r'modulePlaybackSettingsProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$modulePlaybackSettingsControllerHash();

  @override
  String toString() {
    return r'modulePlaybackSettingsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ModulePlaybackSettingsController create() =>
      ModulePlaybackSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ModulePlaybackSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ModulePlaybackSettings>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ModulePlaybackSettingsControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$modulePlaybackSettingsControllerHash() =>
    r'05f1d873d787dcad4bc83d118b302953b426c305';

/// One module's stored playback settings, persisted under
/// `playback.<module>.*`; the same keys the shared provider uses, namespaced
/// by the module, so the modules drift apart by choice and never by accident.

final class ModulePlaybackSettingsControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          ModulePlaybackSettingsController,
          ModulePlaybackSettings,
          ModulePlaybackSettings,
          ModulePlaybackSettings,
          PlayerModule
        > {
  ModulePlaybackSettingsControllerFamily._()
    : super(
        retry: null,
        name: r'modulePlaybackSettingsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// One module's stored playback settings, persisted under
  /// `playback.<module>.*`; the same keys the shared provider uses, namespaced
  /// by the module, so the modules drift apart by choice and never by accident.

  ModulePlaybackSettingsControllerProvider call(PlayerModule module) =>
      ModulePlaybackSettingsControllerProvider._(argument: module, from: this);

  @override
  String toString() => r'modulePlaybackSettingsProvider';
}

/// One module's stored playback settings, persisted under
/// `playback.<module>.*`; the same keys the shared provider uses, namespaced
/// by the module, so the modules drift apart by choice and never by accident.

abstract class _$ModulePlaybackSettingsController
    extends $Notifier<ModulePlaybackSettings> {
  late final _$args = ref.$arg as PlayerModule;
  PlayerModule get module => _$args;

  ModulePlaybackSettings build(PlayerModule module);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<ModulePlaybackSettings, ModulePlaybackSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ModulePlaybackSettings, ModulePlaybackSettings>,
              ModulePlaybackSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
