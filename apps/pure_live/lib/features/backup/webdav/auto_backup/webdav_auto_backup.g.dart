// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'webdav_auto_backup.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the automatic backup's settings: read once from the prefs, written
/// through on every change so the scheduler and the pane never disagree.

@ProviderFor(WebDavAutoBackupSettingsController)
final webdavAutoBackupSettingsProvider =
    WebDavAutoBackupSettingsControllerProvider._();

/// Owns the automatic backup's settings: read once from the prefs, written
/// through on every change so the scheduler and the pane never disagree.
final class WebDavAutoBackupSettingsControllerProvider
    extends
        $NotifierProvider<
          WebDavAutoBackupSettingsController,
          WebDavAutoBackupSettings
        > {
  /// Owns the automatic backup's settings: read once from the prefs, written
  /// through on every change so the scheduler and the pane never disagree.
  WebDavAutoBackupSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'webdavAutoBackupSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$webDavAutoBackupSettingsControllerHash();

  @$internal
  @override
  WebDavAutoBackupSettingsController create() =>
      WebDavAutoBackupSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WebDavAutoBackupSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WebDavAutoBackupSettings>(value),
    );
  }
}

String _$webDavAutoBackupSettingsControllerHash() =>
    r'35c4a5541c07c216d80ebc963c4cc9a001f407d5';

/// Owns the automatic backup's settings: read once from the prefs, written
/// through on every change so the scheduler and the pane never disagree.

abstract class _$WebDavAutoBackupSettingsController
    extends $Notifier<WebDavAutoBackupSettings> {
  WebDavAutoBackupSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<WebDavAutoBackupSettings, WebDavAutoBackupSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<WebDavAutoBackupSettings, WebDavAutoBackupSettings>,
              WebDavAutoBackupSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Owns the meta record in memory so the pane's status rows follow a run as
/// it lands; the scheduler writes through here.

@ProviderFor(WebDavAutoBackupMetaController)
final webdavAutoBackupMetaProvider = WebDavAutoBackupMetaControllerProvider._();

/// Owns the meta record in memory so the pane's status rows follow a run as
/// it lands; the scheduler writes through here.
final class WebDavAutoBackupMetaControllerProvider
    extends
        $NotifierProvider<
          WebDavAutoBackupMetaController,
          WebDavAutoBackupMeta
        > {
  /// Owns the meta record in memory so the pane's status rows follow a run as
  /// it lands; the scheduler writes through here.
  WebDavAutoBackupMetaControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'webdavAutoBackupMetaProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$webDavAutoBackupMetaControllerHash();

  @$internal
  @override
  WebDavAutoBackupMetaController create() => WebDavAutoBackupMetaController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WebDavAutoBackupMeta value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WebDavAutoBackupMeta>(value),
    );
  }
}

String _$webDavAutoBackupMetaControllerHash() =>
    r'4563207b190b5012ffc14706d86a116338596c43';

/// Owns the meta record in memory so the pane's status rows follow a run as
/// it lands; the scheduler writes through here.

abstract class _$WebDavAutoBackupMetaController
    extends $Notifier<WebDavAutoBackupMeta> {
  WebDavAutoBackupMeta build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<WebDavAutoBackupMeta, WebDavAutoBackupMeta>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<WebDavAutoBackupMeta, WebDavAutoBackupMeta>,
              WebDavAutoBackupMeta,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
