// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shell_settings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the window settings, persisted under `shell.*`; the bootstrap's
/// close handler reads the choice fresh on every press.

@ProviderFor(ShellWindowSettingsController)
final shellWindowSettingsProvider = ShellWindowSettingsControllerProvider._();

/// Owns the window settings, persisted under `shell.*`; the bootstrap's
/// close handler reads the choice fresh on every press.
final class ShellWindowSettingsControllerProvider
    extends
        $NotifierProvider<ShellWindowSettingsController, ShellWindowSettings> {
  /// Owns the window settings, persisted under `shell.*`; the bootstrap's
  /// close handler reads the choice fresh on every press.
  ShellWindowSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shellWindowSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shellWindowSettingsControllerHash();

  @$internal
  @override
  ShellWindowSettingsController create() => ShellWindowSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShellWindowSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShellWindowSettings>(value),
    );
  }
}

String _$shellWindowSettingsControllerHash() =>
    r'41d2eeabce97cee1ca8f2ea686c81242a0dab58d';

/// Owns the window settings, persisted under `shell.*`; the bootstrap's
/// close handler reads the choice fresh on every press.

abstract class _$ShellWindowSettingsController
    extends $Notifier<ShellWindowSettings> {
  ShellWindowSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ShellWindowSettings, ShellWindowSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ShellWindowSettings, ShellWindowSettings>,
              ShellWindowSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether opening a room puts it in its own window (the desktop's
/// QQ-style rooms) or pushes it in-app. A room window is a second engine
/// with its own player, so the choice stays with the viewer.

@ProviderFor(RoomWindowsController)
final roomWindowsProvider = RoomWindowsControllerProvider._();

/// Whether opening a room puts it in its own window (the desktop's
/// QQ-style rooms) or pushes it in-app. A room window is a second engine
/// with its own player, so the choice stays with the viewer.
final class RoomWindowsControllerProvider
    extends $NotifierProvider<RoomWindowsController, bool> {
  /// Whether opening a room puts it in its own window (the desktop's
  /// QQ-style rooms) or pushes it in-app. A room window is a second engine
  /// with its own player, so the choice stays with the viewer.
  RoomWindowsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomWindowsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomWindowsControllerHash();

  @$internal
  @override
  RoomWindowsController create() => RoomWindowsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$roomWindowsControllerHash() =>
    r'f4d4fb5942607d04b9a05e999fa4860b02f1f1ff';

/// Whether opening a room puts it in its own window (the desktop's
/// QQ-style rooms) or pushes it in-app. A room window is a second engine
/// with its own player, so the choice stays with the viewer.

abstract class _$RoomWindowsController extends $Notifier<bool> {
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
