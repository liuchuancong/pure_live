import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/modules/live/room/controller/room_controller.dart' show RoomController, RoomControllerProvider, RoomState, roomProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'room_refresh_rate.g.dart';

/// What the room contributes: whether a video plays, and its declared rate.
typedef _RoomPlaybackFacts = ({bool playing, double? frameRate});

/// Feeds the playing room's frame rate into `DisplayRefreshRateController`.
@Riverpod(keepAlive: true, name: 'roomRefreshRateProvider', dependencies: [RoomController])
final class RoomRefreshRateController extends _$RoomRefreshRateController {
  @override
  void build() {
    ref.listen(roomProvider.select(_factsOf), (_, _) => _update());
    ref.listen(matchVideoFrameRateProvider, (_, _) => _update());
    final displayRefreshRate = ref.read(displayRefreshRateProvider.notifier);
    ref.onDispose(() {
      unawaited(
        Future.microtask(() {
          try {
            unawaited(displayRefreshRate.setPlaybackFrameRate(null));
          } on Object {
            // The container is already gone (app shutdown); there is no display
            // left to release.
          }
        }),
      );
    });
    _update();
  }

  static _RoomPlaybackFacts _factsOf(RoomState room) {
    final line = room.lines.isEmpty ? null : room.lines[room.lineIndex.clamp(0, room.lines.length - 1)];
    return (
      playing: room.handle != null && (room.playback.playing || room.playback.buffering) && !room.audioOnly,
      frameRate: line?.geometry.frameRate?.toDouble(),
    );
  }

  void _update() {
    final facts = _factsOf(ref.read(roomProvider));
    final frameRate = ref.read(matchVideoFrameRateProvider) && facts.playing ? facts.frameRate : null;
    unawaited(ref.read(displayRefreshRateProvider.notifier).setPlaybackFrameRate(frameRate));
  }
}
