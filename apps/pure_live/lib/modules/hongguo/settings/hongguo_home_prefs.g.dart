// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_home_prefs.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The viewer's choice for the home's shape. Null until they make one, so the
/// page can open on the feed everywhere and on the wall on a TV — the
/// remote's shelf — without writing a default the viewer never picked.

@ProviderFor(HongguoHomeFormController)
final hongguoHomeFormProvider = HongguoHomeFormControllerProvider._();

/// The viewer's choice for the home's shape. Null until they make one, so the
/// page can open on the feed everywhere and on the wall on a TV — the
/// remote's shelf — without writing a default the viewer never picked.
final class HongguoHomeFormControllerProvider
    extends $NotifierProvider<HongguoHomeFormController, HongguoHomeForm?> {
  /// The viewer's choice for the home's shape. Null until they make one, so the
  /// page can open on the feed everywhere and on the wall on a TV — the
  /// remote's shelf — without writing a default the viewer never picked.
  HongguoHomeFormControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoHomeFormProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoHomeFormControllerHash();

  @$internal
  @override
  HongguoHomeFormController create() => HongguoHomeFormController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HongguoHomeForm? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HongguoHomeForm?>(value),
    );
  }
}

String _$hongguoHomeFormControllerHash() =>
    r'3bce900cec0a86f17c252fdfb06257b57c292e09';

/// The viewer's choice for the home's shape. Null until they make one, so the
/// page can open on the feed everywhere and on the wall on a TV — the
/// remote's shelf — without writing a default the viewer never picked.

abstract class _$HongguoHomeFormController extends $Notifier<HongguoHomeForm?> {
  HongguoHomeForm? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HongguoHomeForm?, HongguoHomeForm?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HongguoHomeForm?, HongguoHomeForm?>,
              HongguoHomeForm?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The speed a newly opened episode plays at — the official app's 默认倍速.
/// The session's own pick (`hongguoSessionSpeedProvider`) starts from it
/// every time.

@ProviderFor(HongguoDefaultSpeedController)
final hongguoDefaultSpeedProvider = HongguoDefaultSpeedControllerProvider._();

/// The speed a newly opened episode plays at — the official app's 默认倍速.
/// The session's own pick (`hongguoSessionSpeedProvider`) starts from it
/// every time.
final class HongguoDefaultSpeedControllerProvider
    extends $NotifierProvider<HongguoDefaultSpeedController, double> {
  /// The speed a newly opened episode plays at — the official app's 默认倍速.
  /// The session's own pick (`hongguoSessionSpeedProvider`) starts from it
  /// every time.
  HongguoDefaultSpeedControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoDefaultSpeedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoDefaultSpeedControllerHash();

  @$internal
  @override
  HongguoDefaultSpeedController create() => HongguoDefaultSpeedController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$hongguoDefaultSpeedControllerHash() =>
    r'9fafa02639179b89d6fce64773795e2dfb73a109';

/// The speed a newly opened episode plays at — the official app's 默认倍速.
/// The session's own pick (`hongguoSessionSpeedProvider`) starts from it
/// every time.

abstract class _$HongguoDefaultSpeedController extends $Notifier<double> {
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
