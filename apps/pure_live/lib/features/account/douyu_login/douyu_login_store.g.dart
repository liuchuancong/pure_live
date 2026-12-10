// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'douyu_login_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The douyu renewal seam handed to the site registry.

@ProviderFor(douyuLoginStore)
final douyuLoginStoreProvider = DouyuLoginStoreProvider._();

/// The douyu renewal seam handed to the site registry.

final class DouyuLoginStoreProvider
    extends
        $FunctionalProvider<DouyuLoginStore, DouyuLoginStore, DouyuLoginStore>
    with $Provider<DouyuLoginStore> {
  /// The douyu renewal seam handed to the site registry.
  DouyuLoginStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'douyuLoginStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$douyuLoginStoreHash();

  @$internal
  @override
  $ProviderElement<DouyuLoginStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DouyuLoginStore create(Ref ref) {
    return douyuLoginStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DouyuLoginStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DouyuLoginStore>(value),
    );
  }
}

String _$douyuLoginStoreHash() => r'0e096632019b6638ec195f99c3c3147cf1fdba6d';

/// What douyu has stored beside its cookie: the renewal pair and the save
/// time, watched so the status card moves when either half changes.
///
/// A pair write fires the vault's change stream (both refs live under
/// `credentials/`), and the account state rebuilds; the save time is its own
/// settings controller. Watching both, then reading the pair off the vault,
/// gives the page one snapshot of the whole login.

@ProviderFor(douyuRenewal)
final douyuRenewalProvider = DouyuRenewalProvider._();

/// What douyu has stored beside its cookie: the renewal pair and the save
/// time, watched so the status card moves when either half changes.
///
/// A pair write fires the vault's change stream (both refs live under
/// `credentials/`), and the account state rebuilds; the save time is its own
/// settings controller. Watching both, then reading the pair off the vault,
/// gives the page one snapshot of the whole login.

final class DouyuRenewalProvider
    extends $FunctionalProvider<DouyuRenewal, DouyuRenewal, DouyuRenewal>
    with $Provider<DouyuRenewal> {
  /// What douyu has stored beside its cookie: the renewal pair and the save
  /// time, watched so the status card moves when either half changes.
  ///
  /// A pair write fires the vault's change stream (both refs live under
  /// `credentials/`), and the account state rebuilds; the save time is its own
  /// settings controller. Watching both, then reading the pair off the vault,
  /// gives the page one snapshot of the whole login.
  DouyuRenewalProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'douyuRenewalProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$douyuRenewalHash();

  @$internal
  @override
  $ProviderElement<DouyuRenewal> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DouyuRenewal create(Ref ref) {
    return douyuRenewal(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DouyuRenewal value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DouyuRenewal>(value),
    );
  }
}

String _$douyuRenewalHash() => r'446612f64169b12dba3857af4c0c7162c11d1322';
