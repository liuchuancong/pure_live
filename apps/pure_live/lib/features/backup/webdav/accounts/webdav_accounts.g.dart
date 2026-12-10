// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'webdav_accounts.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the saved WebDAV accounts.
///
/// The list is one JSON pref and the selected id another, so a backup carries
/// every server without knowing anything about their shape; the passwords stay
/// in the device vault, one ref per account id.

@ProviderFor(WebDavAccountsController)
final webdavAccountsProvider = WebDavAccountsControllerProvider._();

/// Owns the saved WebDAV accounts.
///
/// The list is one JSON pref and the selected id another, so a backup carries
/// every server without knowing anything about their shape; the passwords stay
/// in the device vault, one ref per account id.
final class WebDavAccountsControllerProvider
    extends $NotifierProvider<WebDavAccountsController, WebDavAccounts> {
  /// Owns the saved WebDAV accounts.
  ///
  /// The list is one JSON pref and the selected id another, so a backup carries
  /// every server without knowing anything about their shape; the passwords stay
  /// in the device vault, one ref per account id.
  WebDavAccountsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'webdavAccountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$webDavAccountsControllerHash();

  @$internal
  @override
  WebDavAccountsController create() => WebDavAccountsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WebDavAccounts value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WebDavAccounts>(value),
    );
  }
}

String _$webDavAccountsControllerHash() =>
    r'cd12d571f6abc57e27bc305ec43f8fa9fb62be1f';

/// Owns the saved WebDAV accounts.
///
/// The list is one JSON pref and the selected id another, so a backup carries
/// every server without knowing anything about their shape; the passwords stay
/// in the device vault, one ref per account id.

abstract class _$WebDavAccountsController extends $Notifier<WebDavAccounts> {
  WebDavAccounts build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<WebDavAccounts, WebDavAccounts>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<WebDavAccounts, WebDavAccounts>,
              WebDavAccounts,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
