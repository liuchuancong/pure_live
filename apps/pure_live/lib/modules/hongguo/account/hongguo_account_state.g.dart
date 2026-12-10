// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_account_state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the sign-in: restoring a stored login, settling a fresh QR
/// confirmation, reading the profile, and signing out.
///
/// Base, not final: a test substitutes a memory state, since neither the
/// store nor the transport runs under the widget test's clock.

@ProviderFor(HongguoAccountController)
final hongguoAccountProvider = HongguoAccountControllerProvider._();

/// Owns the sign-in: restoring a stored login, settling a fresh QR
/// confirmation, reading the profile, and signing out.
///
/// Base, not final: a test substitutes a memory state, since neither the
/// store nor the transport runs under the widget test's clock.
final class HongguoAccountControllerProvider
    extends $NotifierProvider<HongguoAccountController, HongguoAccountState> {
  /// Owns the sign-in: restoring a stored login, settling a fresh QR
  /// confirmation, reading the profile, and signing out.
  ///
  /// Base, not final: a test substitutes a memory state, since neither the
  /// store nor the transport runs under the widget test's clock.
  HongguoAccountControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoAccountProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoAccountControllerHash();

  @$internal
  @override
  HongguoAccountController create() => HongguoAccountController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoAccountState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoAccountState>(value),
    );
  }
}

String _$hongguoAccountControllerHash() =>
    r'2c2ba1c8caee80158c09a1ff6482a9caffa24c37';

/// Owns the sign-in: restoring a stored login, settling a fresh QR
/// confirmation, reading the profile, and signing out.
///
/// Base, not final: a test substitutes a memory state, since neither the
/// store nor the transport runs under the widget test's clock.

abstract class _$HongguoAccountController
    extends $Notifier<HongguoAccountState> {
  HongguoAccountState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HongguoAccountState, HongguoAccountState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoAccountState, HongguoAccountState>,
              HongguoAccountState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The account client, over the shared transport.

@ProviderFor(hongguoAccountClient)
final hongguoAccountClientProvider = HongguoAccountClientProvider._();

/// The account client, over the shared transport.

final class HongguoAccountClientProvider
    extends
        $FunctionalProvider<
          HongguoAccountClient,
          HongguoAccountClient,
          HongguoAccountClient
        >
    with $Provider<HongguoAccountClient> {
  /// The account client, over the shared transport.
  HongguoAccountClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoAccountClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoAccountClientHash();

  @$internal
  @override
  $ProviderElement<HongguoAccountClient> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HongguoAccountClient create(Ref ref) {
    return hongguoAccountClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoAccountClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoAccountClient>(value),
    );
  }
}

String _$hongguoAccountClientHash() =>
    r'dd6bbb5eac1aa1b481b2597e82981c3f9b0fd3bc';

/// One QR login session in flight: the code to show, its expiry, and the
/// poll loop's state. The controller lives as long as the container — a
/// plain Notifier is not auto-dispose — so the session's client disposes
/// with it, not when the account view leaves.
///
/// Base, not final: a test scripts the passport's answers, since neither
/// the store nor the transport runs under the widget test's clock.

@ProviderFor(HongguoLoginSessionController)
final hongguoLoginSessionProvider = HongguoLoginSessionControllerProvider._();

/// One QR login session in flight: the code to show, its expiry, and the
/// poll loop's state. The controller lives as long as the container — a
/// plain Notifier is not auto-dispose — so the session's client disposes
/// with it, not when the account view leaves.
///
/// Base, not final: a test scripts the passport's answers, since neither
/// the store nor the transport runs under the widget test's clock.
final class HongguoLoginSessionControllerProvider
    extends
        $NotifierProvider<
          HongguoLoginSessionController,
          ({String? error, bool polling, HongguoQrCode? qr})
        > {
  /// One QR login session in flight: the code to show, its expiry, and the
  /// poll loop's state. The controller lives as long as the container — a
  /// plain Notifier is not auto-dispose — so the session's client disposes
  /// with it, not when the account view leaves.
  ///
  /// Base, not final: a test scripts the passport's answers, since neither
  /// the store nor the transport runs under the widget test's clock.
  HongguoLoginSessionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoLoginSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoLoginSessionControllerHash();

  @$internal
  @override
  HongguoLoginSessionController create() => HongguoLoginSessionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(
    ({String? error, bool polling, HongguoQrCode? qr}) value,
  ) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<
            ({String? error, bool polling, HongguoQrCode? qr})
          >(value),
    );
  }
}

String _$hongguoLoginSessionControllerHash() =>
    r'b7e81d88f221617527604d0cca3ad8cb53a3ba6c';

/// One QR login session in flight: the code to show, its expiry, and the
/// poll loop's state. The controller lives as long as the container — a
/// plain Notifier is not auto-dispose — so the session's client disposes
/// with it, not when the account view leaves.
///
/// Base, not final: a test scripts the passport's answers, since neither
/// the store nor the transport runs under the widget test's clock.

abstract class _$HongguoLoginSessionController
    extends $Notifier<({String? error, bool polling, HongguoQrCode? qr})> {
  ({String? error, bool polling, HongguoQrCode? qr}) build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              ({String? error, bool polling, HongguoQrCode? qr}),
              ({String? error, bool polling, HongguoQrCode? qr})
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ({String? error, bool polling, HongguoQrCode? qr}),
                ({String? error, bool polling, HongguoQrCode? qr})
              >,
              ({String? error, bool polling, HongguoQrCode? qr}),
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The account favorites shelf.

@ProviderFor(HongguoAccountFavoritesController)
final hongguoAccountFavoritesProvider =
    HongguoAccountFavoritesControllerProvider._();

/// The account favorites shelf.
final class HongguoAccountFavoritesControllerProvider
    extends
        $NotifierProvider<
          HongguoAccountFavoritesController,
          HongguoAccountListState<HongguoCloudFavorite>
        > {
  /// The account favorites shelf.
  HongguoAccountFavoritesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoAccountFavoritesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$hongguoAccountFavoritesControllerHash();

  @$internal
  @override
  HongguoAccountFavoritesController create() =>
      HongguoAccountFavoritesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(
    HongguoAccountListState<HongguoCloudFavorite> value,
  ) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<HongguoAccountListState<HongguoCloudFavorite>>(
            value,
          ),
    );
  }
}

String _$hongguoAccountFavoritesControllerHash() =>
    r'bfb9c3ad2d71cdae4b0f91faa2818bd6e41d8cee';

/// The account favorites shelf.

abstract class _$HongguoAccountFavoritesController
    extends $Notifier<HongguoAccountListState<HongguoCloudFavorite>> {
  HongguoAccountListState<HongguoCloudFavorite> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              HongguoAccountListState<HongguoCloudFavorite>,
              HongguoAccountListState<HongguoCloudFavorite>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                HongguoAccountListState<HongguoCloudFavorite>,
                HongguoAccountListState<HongguoCloudFavorite>
              >,
              HongguoAccountListState<HongguoCloudFavorite>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The cloud watch history.

@ProviderFor(HongguoAccountHistoryController)
final hongguoAccountHistoryProvider =
    HongguoAccountHistoryControllerProvider._();

/// The cloud watch history.
final class HongguoAccountHistoryControllerProvider
    extends
        $NotifierProvider<
          HongguoAccountHistoryController,
          HongguoAccountListState<HongguoCloudProgress>
        > {
  /// The cloud watch history.
  HongguoAccountHistoryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoAccountHistoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoAccountHistoryControllerHash();

  @$internal
  @override
  HongguoAccountHistoryController create() => HongguoAccountHistoryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(
    HongguoAccountListState<HongguoCloudProgress> value,
  ) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<HongguoAccountListState<HongguoCloudProgress>>(
            value,
          ),
    );
  }
}

String _$hongguoAccountHistoryControllerHash() =>
    r'f7a3b01e41053d38c81e96a33a216bb4ba39dcf4';

/// The cloud watch history.

abstract class _$HongguoAccountHistoryController
    extends $Notifier<HongguoAccountListState<HongguoCloudProgress>> {
  HongguoAccountListState<HongguoCloudProgress> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              HongguoAccountListState<HongguoCloudProgress>,
              HongguoAccountListState<HongguoCloudProgress>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                HongguoAccountListState<HongguoCloudProgress>,
                HongguoAccountListState<HongguoCloudProgress>
              >,
              HongguoAccountListState<HongguoCloudProgress>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The account's reservations, premiered and waiting.

@ProviderFor(HongguoReservationsController)
final hongguoReservationsProvider = HongguoReservationsControllerProvider._();

/// The account's reservations, premiered and waiting.
final class HongguoReservationsControllerProvider
    extends
        $NotifierProvider<
          HongguoReservationsController,
          HongguoReservationsState
        > {
  /// The account's reservations, premiered and waiting.
  HongguoReservationsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoReservationsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoReservationsControllerHash();

  @$internal
  @override
  HongguoReservationsController create() => HongguoReservationsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoReservationsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoReservationsState>(value),
    );
  }
}

String _$hongguoReservationsControllerHash() =>
    r'c219c9fecb151010a22b000a3094c6f4aa62e827';

/// The account's reservations, premiered and waiting.

abstract class _$HongguoReservationsController
    extends $Notifier<HongguoReservationsState> {
  HongguoReservationsState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<HongguoReservationsState, HongguoReservationsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoReservationsState, HongguoReservationsState>,
              HongguoReservationsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The 首页 feed: cross-genre by default, one shelf's own feed when a genre
/// is chosen; 换一批 walks the session cursor.

@ProviderFor(HongguoHomeController)
final hongguoHomeProvider = HongguoHomeControllerProvider._();

/// The 首页 feed: cross-genre by default, one shelf's own feed when a genre
/// is chosen; 换一批 walks the session cursor.
final class HongguoHomeControllerProvider
    extends $NotifierProvider<HongguoHomeController, HongguoHomeState> {
  /// The 首页 feed: cross-genre by default, one shelf's own feed when a genre
  /// is chosen; 换一批 walks the session cursor.
  HongguoHomeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoHomeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoHomeControllerHash();

  @$internal
  @override
  HongguoHomeController create() => HongguoHomeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoHomeState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoHomeState>(value),
    );
  }
}

String _$hongguoHomeControllerHash() =>
    r'127f76232cdc9b89e89e1792d14005757e9ace9b';

/// The 首页 feed: cross-genre by default, one shelf's own feed when a genre
/// is chosen; 换一批 walks the session cursor.

abstract class _$HongguoHomeController extends $Notifier<HongguoHomeState> {
  HongguoHomeState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HongguoHomeState, HongguoHomeState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoHomeState, HongguoHomeState>,
              HongguoHomeState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
