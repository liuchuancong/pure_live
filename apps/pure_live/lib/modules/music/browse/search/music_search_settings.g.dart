// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_search_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The search preferences' store.

@ProviderFor(MusicSearchSettingsController)
final musicSearchSettingsProvider = MusicSearchSettingsControllerProvider._();

/// The search preferences' store.
final class MusicSearchSettingsControllerProvider
    extends
        $NotifierProvider<MusicSearchSettingsController, MusicSearchSettings> {
  /// The search preferences' store.
  MusicSearchSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSearchSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSearchSettingsControllerHash();

  @$internal
  @override
  MusicSearchSettingsController create() => MusicSearchSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicSearchSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicSearchSettings>(value),
    );
  }
}

String _$musicSearchSettingsControllerHash() =>
    r'a2ce707be35974ff8cfcec7d91f93ffee9ac39cd';

/// The search preferences' store.

abstract class _$MusicSearchSettingsController
    extends $Notifier<MusicSearchSettings> {
  MusicSearchSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicSearchSettings, MusicSearchSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicSearchSettings, MusicSearchSettings>,
              MusicSearchSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
