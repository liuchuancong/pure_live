// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_hotkeys.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The shortcut provider; writes go through storage then state so a
/// rebuilt app reads the same table.

@ProviderFor(MusicHotkeysController)
final musicHotkeysProvider = MusicHotkeysControllerProvider._();

/// The shortcut provider; writes go through storage then state so a
/// rebuilt app reads the same table.
final class MusicHotkeysControllerProvider
    extends $NotifierProvider<MusicHotkeysController, MusicHotkeyConfig> {
  /// The shortcut provider; writes go through storage then state so a
  /// rebuilt app reads the same table.
  MusicHotkeysControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicHotkeysProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicHotkeysControllerHash();

  @$internal
  @override
  MusicHotkeysController create() => MusicHotkeysController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicHotkeyConfig value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicHotkeyConfig>(value),
    );
  }
}

String _$musicHotkeysControllerHash() =>
    r'84d3eb3399d02825ee70884ee37f8396fe5ee108';

/// The shortcut provider; writes go through storage then state so a
/// rebuilt app reads the same table.

abstract class _$MusicHotkeysController extends $Notifier<MusicHotkeyConfig> {
  MusicHotkeyConfig build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicHotkeyConfig, MusicHotkeyConfig>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicHotkeyConfig, MusicHotkeyConfig>,
              MusicHotkeyConfig,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
