// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'log_settings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the log configuration. Every write goes through the app's log tree so
/// the running sinks change with the stored preference, and a refresh (another
/// window, a restored backup) re-reads the store and re-applies it here.

@ProviderFor(LogSettingsController)
final logSettingsProvider = LogSettingsControllerProvider._();

/// Owns the log configuration. Every write goes through the app's log tree so
/// the running sinks change with the stored preference, and a refresh (another
/// window, a restored backup) re-reads the store and re-applies it here.
final class LogSettingsControllerProvider
    extends $NotifierProvider<LogSettingsController, LogSettings> {
  /// Owns the log configuration. Every write goes through the app's log tree so
  /// the running sinks change with the stored preference, and a refresh (another
  /// window, a restored backup) re-reads the store and re-applies it here.
  LogSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'logSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$logSettingsControllerHash();

  @$internal
  @override
  LogSettingsController create() => LogSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LogSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LogSettings>(value),
    );
  }
}

String _$logSettingsControllerHash() =>
    r'114d61e1d7c0da9361e7486b804bdc8b0644a17f';

/// Owns the log configuration. Every write goes through the app's log tree so
/// the running sinks change with the stored preference, and a refresh (another
/// window, a restored backup) re-reads the store and re-applies it here.

abstract class _$LogSettingsController extends $Notifier<LogSettings> {
  LogSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LogSettings, LogSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LogSettings, LogSettings>,
              LogSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
