// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The accounts repository: one process, one secret store — the app's shared
/// one, the same instance the backups, the WebDAV pane and the proxy read.
/// Two stores would mean two caches and two change streams: a sign-in the
/// account pane makes could stay invisible to a backup taken after it, and
/// a credential a restore writes would never reach the sites.

@ProviderFor(accountRepository)
final accountRepositoryProvider = AccountRepositoryProvider._();

/// The accounts repository: one process, one secret store — the app's shared
/// one, the same instance the backups, the WebDAV pane and the proxy read.
/// Two stores would mean two caches and two change streams: a sign-in the
/// account pane makes could stay invisible to a backup taken after it, and
/// a credential a restore writes would never reach the sites.

final class AccountRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<AccountRepository>,
          AccountRepository,
          FutureOr<AccountRepository>
        >
    with
        $FutureModifier<AccountRepository>,
        $FutureProvider<AccountRepository> {
  /// The accounts repository: one process, one secret store — the app's shared
  /// one, the same instance the backups, the WebDAV pane and the proxy read.
  /// Two stores would mean two caches and two change streams: a sign-in the
  /// account pane makes could stay invisible to a backup taken after it, and
  /// a credential a restore writes would never reach the sites.
  AccountRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<AccountRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AccountRepository> create(Ref ref) {
    return accountRepository(ref);
  }
}

String _$accountRepositoryHash() => r'd542a86c2e9d02b4eb3845ddab4ea8685b890355';

/// Mirrors the accounts repository into the widget tree, like the
/// recorder's task list: it lists once the repository opens and follows
/// the store's change stream. Sign-ins and sign-outs go through here so
/// the pane, the site adapters and the secret store move together.

@ProviderFor(AccountsController)
final accountsProvider = AccountsControllerProvider._();

/// Mirrors the accounts repository into the widget tree, like the
/// recorder's task list: it lists once the repository opens and follows
/// the store's change stream. Sign-ins and sign-outs go through here so
/// the pane, the site adapters and the secret store move together.
final class AccountsControllerProvider
    extends $NotifierProvider<AccountsController, AccountsState> {
  /// Mirrors the accounts repository into the widget tree, like the
  /// recorder's task list: it lists once the repository opens and follows
  /// the store's change stream. Sign-ins and sign-outs go through here so
  /// the pane, the site adapters and the secret store move together.
  AccountsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountsControllerHash();

  @$internal
  @override
  AccountsController create() => AccountsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountsState>(value),
    );
  }
}

String _$accountsControllerHash() =>
    r'36cc08364a6a25dcd548daaf0026be6d6e51339c';

/// Mirrors the accounts repository into the widget tree, like the
/// recorder's task list: it lists once the repository opens and follows
/// the store's change stream. Sign-ins and sign-outs go through here so
/// the pane, the site adapters and the secret store move together.

abstract class _$AccountsController extends $Notifier<AccountsState> {
  AccountsState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AccountsState, AccountsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AccountsState, AccountsState>,
              AccountsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
