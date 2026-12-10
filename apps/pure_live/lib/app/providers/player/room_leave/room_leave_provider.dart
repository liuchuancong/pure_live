import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'room_leave_provider.g.dart';

/// The room's leave verb, overridable per host: the null default pops the
/// route (or goes home when the room is the stack's root, as in a clone).
/// A host that embeds the room in a window it owns can close that window
/// instead.
@riverpod
Future<void> Function()? roomLeave(Ref ref) => null;
