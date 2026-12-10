// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'webdav_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's secrets, cached in memory over the device vault. Every secret the
/// app keeps — a WebDAV password, an account cookie, the app proxy's credential
/// — is read through this one store, never through the prefs; `secretVaultProvider`
/// in the network module is the alias other features reach it by.

@ProviderFor(appSecretStore)
final appSecretStoreProvider = AppSecretStoreProvider._();

/// The app's secrets, cached in memory over the device vault. Every secret the
/// app keeps — a WebDAV password, an account cookie, the app proxy's credential
/// — is read through this one store, never through the prefs; `secretVaultProvider`
/// in the network module is the alias other features reach it by.

final class AppSecretStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<SecretStore>,
          SecretStore,
          FutureOr<SecretStore>
        >
    with $FutureModifier<SecretStore>, $FutureProvider<SecretStore> {
  /// The app's secrets, cached in memory over the device vault. Every secret the
  /// app keeps — a WebDAV password, an account cookie, the app proxy's credential
  /// — is read through this one store, never through the prefs; `secretVaultProvider`
  /// in the network module is the alias other features reach it by.
  AppSecretStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appSecretStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appSecretStoreHash();

  @$internal
  @override
  $FutureProviderElement<SecretStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SecretStore> create(Ref ref) {
    return appSecretStore(ref);
  }
}

String _$appSecretStoreHash() => r'580baf7bc2e55a7fa28bfb365a10ff7dd2bed441';

/// The name the WebDAV module itself uses for the shared store.
/// The app's secret store, under its historical name: every caller in this
/// module already reads it as the WebDAV store, and it is the same object the
/// network module reaches through `secretVaultProvider`.

@ProviderFor(webdavSecretStore)
final webdavSecretStoreProvider = WebdavSecretStoreProvider._();

/// The name the WebDAV module itself uses for the shared store.
/// The app's secret store, under its historical name: every caller in this
/// module already reads it as the WebDAV store, and it is the same object the
/// network module reaches through `secretVaultProvider`.

final class WebdavSecretStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<SecretStore>,
          SecretStore,
          FutureOr<SecretStore>
        >
    with $FutureModifier<SecretStore>, $FutureProvider<SecretStore> {
  /// The name the WebDAV module itself uses for the shared store.
  /// The app's secret store, under its historical name: every caller in this
  /// module already reads it as the WebDAV store, and it is the same object the
  /// network module reaches through `secretVaultProvider`.
  WebdavSecretStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'webdavSecretStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$webdavSecretStoreHash();

  @$internal
  @override
  $FutureProviderElement<SecretStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SecretStore> create(Ref ref) {
    return webdavSecretStore(ref);
  }
}

String _$webdavSecretStoreHash() => r'7108fa2de139c19dc1d4a7f22980dc532827ccf9';
