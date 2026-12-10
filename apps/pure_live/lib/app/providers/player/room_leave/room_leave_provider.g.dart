// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_leave_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The room's leave verb, overridable per host: the null default pops the
/// route (or goes home when the room is the stack's root, as in a clone).
/// A host that embeds the room in a window it owns can close that window
/// instead.

@ProviderFor(roomLeave)
final roomLeaveProvider = RoomLeaveProvider._();

/// The room's leave verb, overridable per host: the null default pops the
/// route (or goes home when the room is the stack's root, as in a clone).
/// A host that embeds the room in a window it owns can close that window
/// instead.

final class RoomLeaveProvider
    extends
        $FunctionalProvider<
          Future<void> Function()?,
          Future<void> Function()?,
          Future<void> Function()?
        >
    with $Provider<Future<void> Function()?> {
  /// The room's leave verb, overridable per host: the null default pops the
  /// route (or goes home when the room is the stack's root, as in a clone).
  /// A host that embeds the room in a window it owns can close that window
  /// instead.
  RoomLeaveProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomLeaveProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomLeaveHash();

  @$internal
  @override
  $ProviderElement<Future<void> Function()?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<void> Function()? create(Ref ref) {
    return roomLeave(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<void> Function()? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<void> Function()?>(value),
    );
  }
}

String _$roomLeaveHash() => r'd5bb6dbb3b9d5752246ea86c2dba63338498be9f';
