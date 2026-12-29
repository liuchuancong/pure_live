// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_session_prefs.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(HongguoAutoPlayNextController)
final hongguoAutoPlayNextProvider = HongguoAutoPlayNextControllerProvider._();

final class HongguoAutoPlayNextControllerProvider
    extends $NotifierProvider<HongguoAutoPlayNextController, bool> {
  HongguoAutoPlayNextControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoAutoPlayNextProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoAutoPlayNextControllerHash();

  @$internal
  @override
  HongguoAutoPlayNextController create() => HongguoAutoPlayNextController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$hongguoAutoPlayNextControllerHash() =>
    r'4929cf97dd6d73fde8fe1d0c2817fe65c3fcefb6';

abstract class _$HongguoAutoPlayNextController extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The viewer's playback rate for this run of the app: kept in session memory
/// (not written to disk settings), so reopening the player restores the last
/// speed they picked and the Dock button keeps showing it. It starts from the
/// stored default every time, and follows a new default the moment one is set.

@ProviderFor(HongguoSessionSpeedController)
final hongguoSessionSpeedProvider = HongguoSessionSpeedControllerProvider._();

/// The viewer's playback rate for this run of the app: kept in session memory
/// (not written to disk settings), so reopening the player restores the last
/// speed they picked and the Dock button keeps showing it. It starts from the
/// stored default every time, and follows a new default the moment one is set.
final class HongguoSessionSpeedControllerProvider
    extends $NotifierProvider<HongguoSessionSpeedController, double> {
  /// The viewer's playback rate for this run of the app: kept in session memory
  /// (not written to disk settings), so reopening the player restores the last
  /// speed they picked and the Dock button keeps showing it. It starts from the
  /// stored default every time, and follows a new default the moment one is set.
  HongguoSessionSpeedControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoSessionSpeedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoSessionSpeedControllerHash();

  @$internal
  @override
  HongguoSessionSpeedController create() => HongguoSessionSpeedController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$hongguoSessionSpeedControllerHash() =>
    r'08563867a76b09421e0bb2313a9abf2d3dda6614';

/// The viewer's playback rate for this run of the app: kept in session memory
/// (not written to disk settings), so reopening the player restores the last
/// speed they picked and the Dock button keeps showing it. It starts from the
/// stored default every time, and follows a new default the moment one is set.

abstract class _$HongguoSessionSpeedController extends $Notifier<double> {
  double build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<double, double>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<double, double>,
              double,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Series ids whose `reserve` (`op_type: 1`) write was accepted by the
/// platform but not yet confirmed by a read of the account reservation list.

@ProviderFor(HongguoSubmittedReservationsController)
final hongguoSubmittedReservationsProvider =
    HongguoSubmittedReservationsControllerProvider._();

/// Series ids whose `reserve` (`op_type: 1`) write was accepted by the
/// platform but not yet confirmed by a read of the account reservation list.
final class HongguoSubmittedReservationsControllerProvider
    extends
        $NotifierProvider<HongguoSubmittedReservationsController, Set<String>> {
  /// Series ids whose `reserve` (`op_type: 1`) write was accepted by the
  /// platform but not yet confirmed by a read of the account reservation list.
  HongguoSubmittedReservationsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoSubmittedReservationsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$hongguoSubmittedReservationsControllerHash();

  @$internal
  @override
  HongguoSubmittedReservationsController create() =>
      HongguoSubmittedReservationsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$hongguoSubmittedReservationsControllerHash() =>
    r'06b8d23b5413d2f71a8dbd5d2fa465a2b58e5d48';

/// Series ids whose `reserve` (`op_type: 1`) write was accepted by the
/// platform but not yet confirmed by a read of the account reservation list.

abstract class _$HongguoSubmittedReservationsController
    extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
