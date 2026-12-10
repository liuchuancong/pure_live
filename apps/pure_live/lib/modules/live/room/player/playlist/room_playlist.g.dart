// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_playlist.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The source list of the room shown in this app, set when a room is opened
/// from a browsable list and cleared when it is opened any other way.

@ProviderFor(RoomPlaylistController)
final roomPlaylistProvider = RoomPlaylistControllerProvider._();

/// The source list of the room shown in this app, set when a room is opened
/// from a browsable list and cleared when it is opened any other way.
final class RoomPlaylistControllerProvider
    extends $NotifierProvider<RoomPlaylistController, RoomPlaylist?> {
  /// The source list of the room shown in this app, set when a room is opened
  /// from a browsable list and cleared when it is opened any other way.
  RoomPlaylistControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomPlaylistProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomPlaylistControllerHash();

  @$internal
  @override
  RoomPlaylistController create() => RoomPlaylistController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RoomPlaylist? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RoomPlaylist?>(value),
    );
  }
}

String _$roomPlaylistControllerHash() =>
    r'e1342d4d53d38f65b6cdbee274b71f69df338735';

/// The source list of the room shown in this app, set when a room is opened
/// from a browsable list and cleared when it is opened any other way.

abstract class _$RoomPlaylistController extends $Notifier<RoomPlaylist?> {
  RoomPlaylist? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RoomPlaylist?, RoomPlaylist?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RoomPlaylist?, RoomPlaylist?>,
              RoomPlaylist?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
