// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sleep_timer.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The room's sleep timer: the viewer asks the room to stop in N minutes
/// (3.x's `closeTimes`: 30/60/90, a custom one, or off), the timer fires
/// and the room's playback stops.
///
/// The remaining time is exposed for the countdown chip the room shows.

@ProviderFor(SleepTimerController)
final sleepTimerProvider = SleepTimerControllerProvider._();

/// The room's sleep timer: the viewer asks the room to stop in N minutes
/// (3.x's `closeTimes`: 30/60/90, a custom one, or off), the timer fires
/// and the room's playback stops.
///
/// The remaining time is exposed for the countdown chip the room shows.
final class SleepTimerControllerProvider
    extends $NotifierProvider<SleepTimerController, SleepTimerState> {
  /// The room's sleep timer: the viewer asks the room to stop in N minutes
  /// (3.x's `closeTimes`: 30/60/90, a custom one, or off), the timer fires
  /// and the room's playback stops.
  ///
  /// The remaining time is exposed for the countdown chip the room shows.
  SleepTimerControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sleepTimerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sleepTimerControllerHash();

  @$internal
  @override
  SleepTimerController create() => SleepTimerController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SleepTimerState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SleepTimerState>(value),
    );
  }
}

String _$sleepTimerControllerHash() =>
    r'89f13ea7e407dde2cff41a6f30f43d3fae585253';

/// The room's sleep timer: the viewer asks the room to stop in N minutes
/// (3.x's `closeTimes`: 30/60/90, a custom one, or off), the timer fires
/// and the room's playback stops.
///
/// The remaining time is exposed for the countdown chip the room shows.

abstract class _$SleepTimerController extends $Notifier<SleepTimerState> {
  SleepTimerState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SleepTimerState, SleepTimerState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SleepTimerState, SleepTimerState>,
              SleepTimerState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
