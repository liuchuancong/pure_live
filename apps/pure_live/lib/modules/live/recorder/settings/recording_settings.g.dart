// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recording_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the recorder settings the pane in `recorder_page.dart` edits.
///
/// The values live here, not in the widgets, so every setter writes the
/// stored key back at once and any later surface (the engine's own) reads
/// the same truth. The store is watched: another window's or a backup
/// restore's straight writes re-hydrate this snapshot instead of waiting
/// for the next toggle to stamp the old one back over them (the iptv
/// browse controller's rule — this keepAlive notifier would otherwise hold
/// a stale cross-window copy indefinitely).

@ProviderFor(RecordingSettingsController)
final recordingSettingsProvider = RecordingSettingsControllerProvider._();

/// Owns the recorder settings the pane in `recorder_page.dart` edits.
///
/// The values live here, not in the widgets, so every setter writes the
/// stored key back at once and any later surface (the engine's own) reads
/// the same truth. The store is watched: another window's or a backup
/// restore's straight writes re-hydrate this snapshot instead of waiting
/// for the next toggle to stamp the old one back over them (the iptv
/// browse controller's rule — this keepAlive notifier would otherwise hold
/// a stale cross-window copy indefinitely).
final class RecordingSettingsControllerProvider
    extends $NotifierProvider<RecordingSettingsController, RecordingSettings> {
  /// Owns the recorder settings the pane in `recorder_page.dart` edits.
  ///
  /// The values live here, not in the widgets, so every setter writes the
  /// stored key back at once and any later surface (the engine's own) reads
  /// the same truth. The store is watched: another window's or a backup
  /// restore's straight writes re-hydrate this snapshot instead of waiting
  /// for the next toggle to stamp the old one back over them (the iptv
  /// browse controller's rule — this keepAlive notifier would otherwise hold
  /// a stale cross-window copy indefinitely).
  RecordingSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recordingSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recordingSettingsControllerHash();

  @$internal
  @override
  RecordingSettingsController create() => RecordingSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecordingSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecordingSettings>(value),
    );
  }
}

String _$recordingSettingsControllerHash() =>
    r'db8ea3ef63737e161ac51935c006012b99b04f54';

/// Owns the recorder settings the pane in `recorder_page.dart` edits.
///
/// The values live here, not in the widgets, so every setter writes the
/// stored key back at once and any later surface (the engine's own) reads
/// the same truth. The store is watched: another window's or a backup
/// restore's straight writes re-hydrate this snapshot instead of waiting
/// for the next toggle to stamp the old one back over them (the iptv
/// browse controller's rule — this keepAlive notifier would otherwise hold
/// a stale cross-window copy indefinitely).

abstract class _$RecordingSettingsController
    extends $Notifier<RecordingSettings> {
  RecordingSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RecordingSettings, RecordingSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RecordingSettings, RecordingSettings>,
              RecordingSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
