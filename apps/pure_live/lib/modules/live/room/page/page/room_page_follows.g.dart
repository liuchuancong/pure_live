// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_page_follows.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The follows the room page reads (the follow button's watched list).

@ProviderFor(followsRoom)
final followsRoomProvider = FollowsRoomProvider._();

/// The follows the room page reads (the follow button's watched list).

final class FollowsRoomProvider
    extends $FunctionalProvider<List<LiveRoom>, List<LiveRoom>, List<LiveRoom>>
    with $Provider<List<LiveRoom>> {
  /// The follows the room page reads (the follow button's watched list).
  FollowsRoomProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'followsRoomProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$followsRoomHash();

  @$internal
  @override
  $ProviderElement<List<LiveRoom>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<LiveRoom> create(Ref ref) {
    return followsRoom(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<LiveRoom> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<LiveRoom>>(value),
    );
  }
}

String _$followsRoomHash() => r'5bbc1d5d0d4def5aef943d2748f028a5ea3025cc';
