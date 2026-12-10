// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The device vault every app secret is read through — a WebDAV account's
/// password, an account cookie, the app proxy's credential. The store itself is
/// built once, in `webdav_settings.dart`, which is where the plugin lives; this
/// is the name the rest of the app reaches it by.
///
/// A vault that never opens — an unsupported platform, a locked keychain — reads
/// as null, and every caller treats that as "no secret stored here" rather than
/// hanging on a future that never lands.

@ProviderFor(secretVault)
final secretVaultProvider = SecretVaultProvider._();

/// The device vault every app secret is read through — a WebDAV account's
/// password, an account cookie, the app proxy's credential. The store itself is
/// built once, in `webdav_settings.dart`, which is where the plugin lives; this
/// is the name the rest of the app reaches it by.
///
/// A vault that never opens — an unsupported platform, a locked keychain — reads
/// as null, and every caller treats that as "no secret stored here" rather than
/// hanging on a future that never lands.

final class SecretVaultProvider
    extends
        $FunctionalProvider<
          AsyncValue<SecretStore?>,
          SecretStore?,
          FutureOr<SecretStore?>
        >
    with $FutureModifier<SecretStore?>, $FutureProvider<SecretStore?> {
  /// The device vault every app secret is read through — a WebDAV account's
  /// password, an account cookie, the app proxy's credential. The store itself is
  /// built once, in `webdav_settings.dart`, which is where the plugin lives; this
  /// is the name the rest of the app reaches it by.
  ///
  /// A vault that never opens — an unsupported platform, a locked keychain — reads
  /// as null, and every caller treats that as "no secret stored here" rather than
  /// hanging on a future that never lands.
  SecretVaultProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'secretVaultProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$secretVaultHash();

  @$internal
  @override
  $FutureProviderElement<SecretStore?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SecretStore?> create(Ref ref) {
    return secretVault(ref);
  }
}

String _$secretVaultHash() => r'6278c2c9c87573c9fe3309833499d85585b5cc6c';

/// Owns the proxy choice: the endpoint and its mode in the preferences, its
/// password in the device vault.

@ProviderFor(ProxySettingsController)
final proxySettingsProvider = ProxySettingsControllerProvider._();

/// Owns the proxy choice: the endpoint and its mode in the preferences, its
/// password in the device vault.
final class ProxySettingsControllerProvider
    extends $NotifierProvider<ProxySettingsController, ProxySettings> {
  /// Owns the proxy choice: the endpoint and its mode in the preferences, its
  /// password in the device vault.
  ProxySettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'proxySettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$proxySettingsControllerHash();

  @$internal
  @override
  ProxySettingsController create() => ProxySettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProxySettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProxySettings>(value),
    );
  }
}

String _$proxySettingsControllerHash() =>
    r'4ca1fad20d3b98d1c95c120ad7dce2ec4f8ccf12';

/// Owns the proxy choice: the endpoint and its mode in the preferences, its
/// password in the device vault.

abstract class _$ProxySettingsController extends $Notifier<ProxySettings> {
  ProxySettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ProxySettings, ProxySettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ProxySettings, ProxySettings>,
              ProxySettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The route the app's requests take right now: the setting and the system
/// reading, composed.
///
/// Anything that cannot consult the controller reads this instead — the
/// process-wide HTTP override, for one, which is asked while a connection is
/// being opened.

@ProviderFor(appProxyRouteFn)
final appProxyRouteProvider = AppProxyRouteFnProvider._();

/// The route the app's requests take right now: the setting and the system
/// reading, composed.
///
/// Anything that cannot consult the controller reads this instead — the
/// process-wide HTTP override, for one, which is asked while a connection is
/// being opened.

final class AppProxyRouteFnProvider
    extends $FunctionalProvider<ProxyRoute, ProxyRoute, ProxyRoute>
    with $Provider<ProxyRoute> {
  /// The route the app's requests take right now: the setting and the system
  /// reading, composed.
  ///
  /// Anything that cannot consult the controller reads this instead — the
  /// process-wide HTTP override, for one, which is asked while a connection is
  /// being opened.
  AppProxyRouteFnProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appProxyRouteProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appProxyRouteFnHash();

  @$internal
  @override
  $ProviderElement<ProxyRoute> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ProxyRoute create(Ref ref) {
    return appProxyRouteFn(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProxyRoute value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProxyRoute>(value),
    );
  }
}

String _$appProxyRouteFnHash() => r'ebdd6f2619067e0c219a7c2ff8f99b2acf0c65c5';

/// The platforms whose Cloudflare-blocked API this host can reach through a
/// native TLS channel: Windows now has one (WinHTTP/Schannel), the other
/// hosts have none yet, so their lists leave Kick out.

@ProviderFor(nativeTlsPlatforms)
final nativeTlsPlatformsProvider = NativeTlsPlatformsProvider._();

/// The platforms whose Cloudflare-blocked API this host can reach through a
/// native TLS channel: Windows now has one (WinHTTP/Schannel), the other
/// hosts have none yet, so their lists leave Kick out.

final class NativeTlsPlatformsProvider
    extends $FunctionalProvider<Set<String>, Set<String>, Set<String>>
    with $Provider<Set<String>> {
  /// The platforms whose Cloudflare-blocked API this host can reach through a
  /// native TLS channel: Windows now has one (WinHTTP/Schannel), the other
  /// hosts have none yet, so their lists leave Kick out.
  NativeTlsPlatformsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nativeTlsPlatformsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nativeTlsPlatformsHash();

  @$internal
  @override
  $ProviderElement<Set<String>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Set<String> create(Ref ref) {
    return nativeTlsPlatforms(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$nativeTlsPlatformsHash() =>
    r'638077d31fae7bb0c49a40c05c075c199fdb69ed';

/// The app's shared transport factory: one place wires the proxy policy,
/// so the player-adjacent modules (vod, iptv, backups) all honour the
/// same network settings.

@ProviderFor(networkFactory)
final networkFactoryProvider = NetworkFactoryProvider._();

/// The app's shared transport factory: one place wires the proxy policy,
/// so the player-adjacent modules (vod, iptv, backups) all honour the
/// same network settings.

final class NetworkFactoryProvider
    extends $FunctionalProvider<DioFactory, DioFactory, DioFactory>
    with $Provider<DioFactory> {
  /// The app's shared transport factory: one place wires the proxy policy,
  /// so the player-adjacent modules (vod, iptv, backups) all honour the
  /// same network settings.
  NetworkFactoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'networkFactoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$networkFactoryHash();

  @$internal
  @override
  $ProviderElement<DioFactory> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DioFactory create(Ref ref) {
    return networkFactory(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DioFactory value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DioFactory>(value),
    );
  }
}

String _$networkFactoryHash() => r'68ce4c5a2bd465840a77b09b75e12120b8522efb';
