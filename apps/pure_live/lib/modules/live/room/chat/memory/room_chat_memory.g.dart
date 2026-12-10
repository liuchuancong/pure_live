// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_chat_memory.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where the chat list leaves its place between the layout's rebuilds; one
/// per window's scope, like the room and its chat themselves.

@ProviderFor(roomChatListMemory)
final roomChatListMemoryProvider = RoomChatListMemoryProvider._();

/// Where the chat list leaves its place between the layout's rebuilds; one
/// per window's scope, like the room and its chat themselves.

final class RoomChatListMemoryProvider
    extends
        $FunctionalProvider<
          RoomChatListMemory,
          RoomChatListMemory,
          RoomChatListMemory
        >
    with $Provider<RoomChatListMemory> {
  /// Where the chat list leaves its place between the layout's rebuilds; one
  /// per window's scope, like the room and its chat themselves.
  RoomChatListMemoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomChatListMemoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomChatListMemoryHash();

  @$internal
  @override
  $ProviderElement<RoomChatListMemory> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RoomChatListMemory create(Ref ref) {
    return roomChatListMemory(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RoomChatListMemory value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RoomChatListMemory>(value),
    );
  }
}

String _$roomChatListMemoryHash() =>
    r'661b51775d9a6fd4aa4e537d34db8f0778c1481e';
