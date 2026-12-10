// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bilibili_accounts.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The sign-ins bilibili remembers on this device (the reference's
/// `BilibiliAccountsGroup`, docs/K-账号和登录/K01.2): what the vault holds, how
/// one is recognised as the current login, and the list the cookie page shows.
///
/// The current login itself stays the single `credentials/bilibili` document —
/// the roster beside it only makes switching back to a remembered account need
/// no new scan.
/// The remembered bilibili sign-ins, most recently used first; empty while the
/// secret store is still opening.

@ProviderFor(bilibiliAccounts)
final bilibiliAccountsProvider = BilibiliAccountsProvider._();

/// The sign-ins bilibili remembers on this device (the reference's
/// `BilibiliAccountsGroup`, docs/K-账号和登录/K01.2): what the vault holds, how
/// one is recognised as the current login, and the list the cookie page shows.
///
/// The current login itself stays the single `credentials/bilibili` document —
/// the roster beside it only makes switching back to a remembered account need
/// no new scan.
/// The remembered bilibili sign-ins, most recently used first; empty while the
/// secret store is still opening.

final class BilibiliAccountsProvider
    extends
        $FunctionalProvider<
          List<BilibiliAccount>,
          List<BilibiliAccount>,
          List<BilibiliAccount>
        >
    with $Provider<List<BilibiliAccount>> {
  /// The sign-ins bilibili remembers on this device (the reference's
  /// `BilibiliAccountsGroup`, docs/K-账号和登录/K01.2): what the vault holds, how
  /// one is recognised as the current login, and the list the cookie page shows.
  ///
  /// The current login itself stays the single `credentials/bilibili` document —
  /// the roster beside it only makes switching back to a remembered account need
  /// no new scan.
  /// The remembered bilibili sign-ins, most recently used first; empty while the
  /// secret store is still opening.
  BilibiliAccountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bilibiliAccountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bilibiliAccountsHash();

  @$internal
  @override
  $ProviderElement<List<BilibiliAccount>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<BilibiliAccount> create(Ref ref) {
    return bilibiliAccounts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<BilibiliAccount> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<BilibiliAccount>>(value),
    );
  }
}

String _$bilibiliAccountsHash() => r'8cc0810729af88b5413a452bc0a029e412b06e78';
