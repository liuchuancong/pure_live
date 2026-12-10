import 'package:live_sites/live_sites.dart';
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'room_page_follows.g.dart';

/// The follows the room page reads (the follow button's watched list).
@riverpod
List<LiveRoom> followsRoom(Ref ref) {
  ref.watch(followsProvider);
  return ref.read(followsProvider).rooms;
}
