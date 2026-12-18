// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auto_room_switch_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns 「当前房间不可看时自动换到下一个关注」: when the room page or a
/// multi-view pane's playback fails with a failure the platform itself
/// stated (a broadcast that ended, content it refuses to serve), the surface
/// walks the follows for the next live room. Off is the default — a viewer
/// who picked a room picked that room.
///
/// The preference is read per evaluation and watched by the surfaces, so a
/// flip in the settings page bites the very next failure without a reopen.

@ProviderFor(AutoRoomSwitchController)
final autoRoomSwitchProvider = AutoRoomSwitchControllerProvider._();

/// Owns 「当前房间不可看时自动换到下一个关注」: when the room page or a
/// multi-view pane's playback fails with a failure the platform itself
/// stated (a broadcast that ended, content it refuses to serve), the surface
/// walks the follows for the next live room. Off is the default — a viewer
/// who picked a room picked that room.
///
/// The preference is read per evaluation and watched by the surfaces, so a
/// flip in the settings page bites the very next failure without a reopen.
final class AutoRoomSwitchControllerProvider
    extends $NotifierProvider<AutoRoomSwitchController, bool> {
  /// Owns 「当前房间不可看时自动换到下一个关注」: when the room page or a
  /// multi-view pane's playback fails with a failure the platform itself
  /// stated (a broadcast that ended, content it refuses to serve), the surface
  /// walks the follows for the next live room. Off is the default — a viewer
  /// who picked a room picked that room.
  ///
  /// The preference is read per evaluation and watched by the surfaces, so a
  /// flip in the settings page bites the very next failure without a reopen.
  AutoRoomSwitchControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'autoRoomSwitchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$autoRoomSwitchControllerHash();

  @$internal
  @override
  AutoRoomSwitchController create() => AutoRoomSwitchController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$autoRoomSwitchControllerHash() =>
    r'62df28d91077c9cc2fded99c4d39b81e5789edcd';

/// Owns 「当前房间不可看时自动换到下一个关注」: when the room page or a
/// multi-view pane's playback fails with a failure the platform itself
/// stated (a broadcast that ended, content it refuses to serve), the surface
/// walks the follows for the next live room. Off is the default — a viewer
/// who picked a room picked that room.
///
/// The preference is read per evaluation and watched by the surfaces, so a
/// flip in the settings page bites the very next failure without a reopen.

abstract class _$AutoRoomSwitchController extends $Notifier<bool> {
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
