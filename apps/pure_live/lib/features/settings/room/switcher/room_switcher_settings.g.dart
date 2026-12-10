// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_switcher_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the switcher's layout choice.

@ProviderFor(RoomSwitcherLayoutController)
final roomSwitcherLayoutProvider = RoomSwitcherLayoutControllerProvider._();

/// Owns the switcher's layout choice.
final class RoomSwitcherLayoutControllerProvider
    extends
        $NotifierProvider<RoomSwitcherLayoutController, RoomSwitcherLayout> {
  /// Owns the switcher's layout choice.
  RoomSwitcherLayoutControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomSwitcherLayoutProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomSwitcherLayoutControllerHash();

  @$internal
  @override
  RoomSwitcherLayoutController create() => RoomSwitcherLayoutController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RoomSwitcherLayout value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RoomSwitcherLayout>(value),
    );
  }
}

String _$roomSwitcherLayoutControllerHash() =>
    r'25652cf6d7f2edc7edc238153c15d5635a5100df';

/// Owns the switcher's layout choice.

abstract class _$RoomSwitcherLayoutController
    extends $Notifier<RoomSwitcherLayout> {
  RoomSwitcherLayout build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RoomSwitcherLayout, RoomSwitcherLayout>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RoomSwitcherLayout, RoomSwitcherLayout>,
              RoomSwitcherLayout,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Owns the portrait-fullscreen swipe switch (the reference's
/// `portraitFullscreenSwipeSwitch`, off by default).

@ProviderFor(PortraitSwipeSwitchController)
final portraitSwipeSwitchProvider = PortraitSwipeSwitchControllerProvider._();

/// Owns the portrait-fullscreen swipe switch (the reference's
/// `portraitFullscreenSwipeSwitch`, off by default).
final class PortraitSwipeSwitchControllerProvider
    extends $NotifierProvider<PortraitSwipeSwitchController, bool> {
  /// Owns the portrait-fullscreen swipe switch (the reference's
  /// `portraitFullscreenSwipeSwitch`, off by default).
  PortraitSwipeSwitchControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'portraitSwipeSwitchProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$portraitSwipeSwitchControllerHash();

  @$internal
  @override
  PortraitSwipeSwitchController create() => PortraitSwipeSwitchController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$portraitSwipeSwitchControllerHash() =>
    r'b97756f1cb2de78146af265d3e04835519b6019c';

/// Owns the portrait-fullscreen swipe switch (the reference's
/// `portraitFullscreenSwipeSwitch`, off by default).

abstract class _$PortraitSwipeSwitchController extends $Notifier<bool> {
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
