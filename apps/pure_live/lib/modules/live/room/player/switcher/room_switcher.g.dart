// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_switcher.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the theater workspace's right column shows the switcher panel in
/// the chat column's place. Session state on the room's own scale — the same
/// semantics the chat fold carries, shared by every room window — and the
/// workspace itself decides what the flag means: outside that layout the
/// switch verb keeps the dialog.

@ProviderFor(RoomSwitcherDockedController)
final roomSwitcherDockedProvider = RoomSwitcherDockedControllerProvider._();

/// Whether the theater workspace's right column shows the switcher panel in
/// the chat column's place. Session state on the room's own scale — the same
/// semantics the chat fold carries, shared by every room window — and the
/// workspace itself decides what the flag means: outside that layout the
/// switch verb keeps the dialog.
final class RoomSwitcherDockedControllerProvider
    extends $NotifierProvider<RoomSwitcherDockedController, bool> {
  /// Whether the theater workspace's right column shows the switcher panel in
  /// the chat column's place. Session state on the room's own scale — the same
  /// semantics the chat fold carries, shared by every room window — and the
  /// workspace itself decides what the flag means: outside that layout the
  /// switch verb keeps the dialog.
  RoomSwitcherDockedControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomSwitcherDockedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomSwitcherDockedControllerHash();

  @$internal
  @override
  RoomSwitcherDockedController create() => RoomSwitcherDockedController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$roomSwitcherDockedControllerHash() =>
    r'09fb7538b98d8d6d4ff36c2d96757b7cf9c0145a';

/// Whether the theater workspace's right column shows the switcher panel in
/// the chat column's place. Session state on the room's own scale — the same
/// semantics the chat fold carries, shared by every room window — and the
/// workspace itself decides what the flag means: outside that layout the
/// switch verb keeps the dialog.

abstract class _$RoomSwitcherDockedController extends $Notifier<bool> {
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

@ProviderFor(SwitcherRefreshController)
final switcherRefreshProvider = SwitcherRefreshControllerProvider._();

final class SwitcherRefreshControllerProvider
    extends $NotifierProvider<SwitcherRefreshController, SwitcherRefreshState> {
  SwitcherRefreshControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'switcherRefreshProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$switcherRefreshControllerHash();

  @$internal
  @override
  SwitcherRefreshController create() => SwitcherRefreshController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SwitcherRefreshState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SwitcherRefreshState>(value),
    );
  }
}

String _$switcherRefreshControllerHash() =>
    r'625ba58f9b4bf16c962aa1b0c2556dc66436f317';

abstract class _$SwitcherRefreshController
    extends $Notifier<SwitcherRefreshState> {
  SwitcherRefreshState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SwitcherRefreshState, SwitcherRefreshState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SwitcherRefreshState, SwitcherRefreshState>,
              SwitcherRefreshState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
