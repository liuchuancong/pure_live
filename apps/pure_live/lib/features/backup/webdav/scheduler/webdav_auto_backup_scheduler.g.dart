// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'webdav_auto_backup_scheduler.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The process-wide scheduler, started by the primary window's root.
///
/// Reading the provider in a clone window builds a scheduler that never
/// starts: the primary is the one process that uploads.

@ProviderFor(webdavAutoBackupScheduler)
final webdavAutoBackupSchedulerProvider = WebdavAutoBackupSchedulerProvider._();

/// The process-wide scheduler, started by the primary window's root.
///
/// Reading the provider in a clone window builds a scheduler that never
/// starts: the primary is the one process that uploads.

final class WebdavAutoBackupSchedulerProvider
    extends
        $FunctionalProvider<
          WebDavAutoBackupScheduler,
          WebDavAutoBackupScheduler,
          WebDavAutoBackupScheduler
        >
    with $Provider<WebDavAutoBackupScheduler> {
  /// The process-wide scheduler, started by the primary window's root.
  ///
  /// Reading the provider in a clone window builds a scheduler that never
  /// starts: the primary is the one process that uploads.
  WebdavAutoBackupSchedulerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'webdavAutoBackupSchedulerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$webdavAutoBackupSchedulerHash();

  @$internal
  @override
  $ProviderElement<WebDavAutoBackupScheduler> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WebDavAutoBackupScheduler create(Ref ref) {
    return webdavAutoBackupScheduler(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WebDavAutoBackupScheduler value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WebDavAutoBackupScheduler>(value),
    );
  }
}

String _$webdavAutoBackupSchedulerHash() =>
    r'a5179f779388b052de2fb6ffa1551ae11415ce36';

/// The service alone, for the pane's "back up now" and its due reading.

@ProviderFor(webdavAutoBackupService)
final webdavAutoBackupServiceProvider = WebdavAutoBackupServiceProvider._();

/// The service alone, for the pane's "back up now" and its due reading.

final class WebdavAutoBackupServiceProvider
    extends
        $FunctionalProvider<
          WebDavAutoBackupService,
          WebDavAutoBackupService,
          WebDavAutoBackupService
        >
    with $Provider<WebDavAutoBackupService> {
  /// The service alone, for the pane's "back up now" and its due reading.
  WebdavAutoBackupServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'webdavAutoBackupServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$webdavAutoBackupServiceHash();

  @$internal
  @override
  $ProviderElement<WebDavAutoBackupService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WebDavAutoBackupService create(Ref ref) {
    return webdavAutoBackupService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WebDavAutoBackupService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WebDavAutoBackupService>(value),
    );
  }
}

String _$webdavAutoBackupServiceHash() =>
    r'1aa7d7ef4b6cbe2ee7111bb03afbe41914b2547f';
