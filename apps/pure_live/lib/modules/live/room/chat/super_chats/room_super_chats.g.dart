// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_super_chats.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The open room's super chats, oldest first, each for as long as the
/// platform (or the membership card) says. The room controller feeds it;
/// the super chat page reads only this.

@ProviderFor(RoomSuperChatController)
final roomSuperChatsProvider = RoomSuperChatControllerProvider._();

/// The open room's super chats, oldest first, each for as long as the
/// platform (or the membership card) says. The room controller feeds it;
/// the super chat page reads only this.
final class RoomSuperChatControllerProvider
    extends $NotifierProvider<RoomSuperChatController, RoomSuperChatState> {
  /// The open room's super chats, oldest first, each for as long as the
  /// platform (or the membership card) says. The room controller feeds it;
  /// the super chat page reads only this.
  RoomSuperChatControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomSuperChatsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomSuperChatControllerHash();

  @$internal
  @override
  RoomSuperChatController create() => RoomSuperChatController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RoomSuperChatState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RoomSuperChatState>(value),
    );
  }
}

String _$roomSuperChatControllerHash() =>
    r'64cae6a9696876a2bf8c4026b269296d272da81c';

/// The open room's super chats, oldest first, each for as long as the
/// platform (or the membership card) says. The room controller feeds it;
/// the super chat page reads only this.

abstract class _$RoomSuperChatController extends $Notifier<RoomSuperChatState> {
  RoomSuperChatState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RoomSuperChatState, RoomSuperChatState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RoomSuperChatState, RoomSuperChatState>,
              RoomSuperChatState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
