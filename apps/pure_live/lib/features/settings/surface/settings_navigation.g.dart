// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_navigation.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The pane a `SettingsChildEntry` came from when it opens a shared section
/// that has no declared `parentSection` (e.g. hongguo's `picture`/`quality`
/// rows); per container/window.

@ProviderFor(SettingsChildOriginNotifier)
final settingsChildOriginProvider = SettingsChildOriginNotifierProvider._();

/// The pane a `SettingsChildEntry` came from when it opens a shared section
/// that has no declared `parentSection` (e.g. hongguo's `picture`/`quality`
/// rows); per container/window.
final class SettingsChildOriginNotifierProvider
    extends $NotifierProvider<SettingsChildOriginNotifier, SettingsSection?> {
  /// The pane a `SettingsChildEntry` came from when it opens a shared section
  /// that has no declared `parentSection` (e.g. hongguo's `picture`/`quality`
  /// rows); per container/window.
  SettingsChildOriginNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsChildOriginProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsChildOriginNotifierHash();

  @$internal
  @override
  SettingsChildOriginNotifier create() => SettingsChildOriginNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SettingsSection? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SettingsSection?>(value),
    );
  }
}

String _$settingsChildOriginNotifierHash() =>
    r'41e259b3a396d991a4fc500e717d3e13acd9c5c8';

/// The pane a `SettingsChildEntry` came from when it opens a shared section
/// that has no declared `parentSection` (e.g. hongguo's `picture`/`quality`
/// rows); per container/window.

abstract class _$SettingsChildOriginNotifier
    extends $Notifier<SettingsSection?> {
  SettingsSection? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SettingsSection?, SettingsSection?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SettingsSection?, SettingsSection?>,
              SettingsSection?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
