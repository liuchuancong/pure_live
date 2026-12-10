// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_ui_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the player's default mode under `music.playerMode`.

@ProviderFor(MusicPlayerModeController)
final musicPlayerModeProvider = MusicPlayerModeControllerProvider._();

/// Owns the player's default mode under `music.playerMode`.
final class MusicPlayerModeControllerProvider
    extends $NotifierProvider<MusicPlayerModeController, MusicPlayerMode> {
  /// Owns the player's default mode under `music.playerMode`.
  MusicPlayerModeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicPlayerModeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicPlayerModeControllerHash();

  @$internal
  @override
  MusicPlayerModeController create() => MusicPlayerModeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicPlayerMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicPlayerMode>(value),
    );
  }
}

String _$musicPlayerModeControllerHash() =>
    r'55c9cac130f00478589448d44ab7d2cb67e7b457';

/// Owns the player's default mode under `music.playerMode`.

abstract class _$MusicPlayerModeController extends $Notifier<MusicPlayerMode> {
  MusicPlayerMode build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicPlayerMode, MusicPlayerMode>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicPlayerMode, MusicPlayerMode>,
              MusicPlayerMode,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The stage chosen on the player page this run, or null while the stored
/// default still decides. The settings row is a default; the page's own
/// switch overrides it without writing it, so a visit never rewrites the
/// preference the viewer set deliberately.

@ProviderFor(MusicStageOverride)
final musicStageOverrideProvider = MusicStageOverrideProvider._();

/// The stage chosen on the player page this run, or null while the stored
/// default still decides. The settings row is a default; the page's own
/// switch overrides it without writing it, so a visit never rewrites the
/// preference the viewer set deliberately.
final class MusicStageOverrideProvider
    extends $NotifierProvider<MusicStageOverride, MusicPlayerMode?> {
  /// The stage chosen on the player page this run, or null while the stored
  /// default still decides. The settings row is a default; the page's own
  /// switch overrides it without writing it, so a visit never rewrites the
  /// preference the viewer set deliberately.
  MusicStageOverrideProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicStageOverrideProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicStageOverrideHash();

  @$internal
  @override
  MusicStageOverride create() => MusicStageOverride();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicPlayerMode? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicPlayerMode?>(value),
    );
  }
}

String _$musicStageOverrideHash() =>
    r'1b29785e04d1f1563c247efcfd295411c2d4b517';

/// The stage chosen on the player page this run, or null while the stored
/// default still decides. The settings row is a default; the page's own
/// switch overrides it without writing it, so a visit never rewrites the
/// preference the viewer set deliberately.

abstract class _$MusicStageOverride extends $Notifier<MusicPlayerMode?> {
  MusicPlayerMode? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicPlayerMode?, MusicPlayerMode?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicPlayerMode?, MusicPlayerMode?>,
              MusicPlayerMode?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Owns the module's element visibility and visualiser style under
/// `interface.musicUi`.

@ProviderFor(MusicUiSettingsController)
final musicUiSettingsProvider = MusicUiSettingsControllerProvider._();

/// Owns the module's element visibility and visualiser style under
/// `interface.musicUi`.
final class MusicUiSettingsControllerProvider
    extends $NotifierProvider<MusicUiSettingsController, MusicUiSettings> {
  /// Owns the module's element visibility and visualiser style under
  /// `interface.musicUi`.
  MusicUiSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicUiSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicUiSettingsControllerHash();

  @$internal
  @override
  MusicUiSettingsController create() => MusicUiSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicUiSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicUiSettings>(value),
    );
  }
}

String _$musicUiSettingsControllerHash() =>
    r'969835a78706ca41e2f3935162be9565d5bb4a17';

/// Owns the module's element visibility and visualiser style under
/// `interface.musicUi`.

abstract class _$MusicUiSettingsController extends $Notifier<MusicUiSettings> {
  MusicUiSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicUiSettings, MusicUiSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicUiSettings, MusicUiSettings>,
              MusicUiSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
