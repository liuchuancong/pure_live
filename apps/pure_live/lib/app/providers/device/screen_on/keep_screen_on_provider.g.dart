// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'keep_screen_on_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether a playing room or channel keeps the display awake.
///
/// The reference defaults this on: a live stream is watched, not read, so the
/// OS should not dim during it. The wakelock itself comes from live_device's
/// `ScreenAwakeService`; this controller only owns the preference.

@ProviderFor(KeepScreenOnController)
final keepScreenOnProvider = KeepScreenOnControllerProvider._();

/// Whether a playing room or channel keeps the display awake.
///
/// The reference defaults this on: a live stream is watched, not read, so the
/// OS should not dim during it. The wakelock itself comes from live_device's
/// `ScreenAwakeService`; this controller only owns the preference.
final class KeepScreenOnControllerProvider
    extends $NotifierProvider<KeepScreenOnController, bool> {
  /// Whether a playing room or channel keeps the display awake.
  ///
  /// The reference defaults this on: a live stream is watched, not read, so the
  /// OS should not dim during it. The wakelock itself comes from live_device's
  /// `ScreenAwakeService`; this controller only owns the preference.
  KeepScreenOnControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'keepScreenOnProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$keepScreenOnControllerHash();

  @$internal
  @override
  KeepScreenOnController create() => KeepScreenOnController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$keepScreenOnControllerHash() =>
    r'85f6f94baa96ce2258ba9abfca1d0d76b4f72846';

/// Whether a playing room or channel keeps the display awake.
///
/// The reference defaults this on: a live stream is watched, not read, so the
/// OS should not dim during it. The wakelock itself comes from live_device's
/// `ScreenAwakeService`; this controller only owns the preference.

abstract class _$KeepScreenOnController extends $Notifier<bool> {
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
