// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'douyu_cookie_saved_at.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the douyu cookie's save time.
///
/// The value is the epoch seconds; 0 means unset. It is the reactive mirror
/// of [kDouyuCookieSavedAtKey]: the account page watches it so the status card
/// moves the moment a save or a renewal stamps a new time, and a restore or
/// another window's write rebuilds it through the settings refresh list.

@ProviderFor(DouyuCookieSavedAtController)
final douyuCookieSavedAtProvider = DouyuCookieSavedAtControllerProvider._();

/// Owns the douyu cookie's save time.
///
/// The value is the epoch seconds; 0 means unset. It is the reactive mirror
/// of [kDouyuCookieSavedAtKey]: the account page watches it so the status card
/// moves the moment a save or a renewal stamps a new time, and a restore or
/// another window's write rebuilds it through the settings refresh list.
final class DouyuCookieSavedAtControllerProvider
    extends $NotifierProvider<DouyuCookieSavedAtController, int> {
  /// Owns the douyu cookie's save time.
  ///
  /// The value is the epoch seconds; 0 means unset. It is the reactive mirror
  /// of [kDouyuCookieSavedAtKey]: the account page watches it so the status card
  /// moves the moment a save or a renewal stamps a new time, and a restore or
  /// another window's write rebuilds it through the settings refresh list.
  DouyuCookieSavedAtControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'douyuCookieSavedAtProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$douyuCookieSavedAtControllerHash();

  @$internal
  @override
  DouyuCookieSavedAtController create() => DouyuCookieSavedAtController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$douyuCookieSavedAtControllerHash() =>
    r'805acadf9bad106499519ce30a582cf3b719a983';

/// Owns the douyu cookie's save time.
///
/// The value is the epoch seconds; 0 means unset. It is the reactive mirror
/// of [kDouyuCookieSavedAtKey]: the account page watches it so the status card
/// moves the moment a save or a renewal stamps a new time, and a restore or
/// another window's write rebuilds it through the settings refresh list.

abstract class _$DouyuCookieSavedAtController extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
