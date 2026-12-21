import 'package:flutter_test/flutter_test.dart';
import 'package:media_core/media_core.dart' show PlaybackCommand, PlayerTransportState;
import 'package:pure_live/shared/player/transport/player_transport_edges.dart';

/// The verdict a player page reads before rebuilding on a transport beat:
/// only what the clock cannot explain.
void main() {
  PlayerTransportState at({
    Duration position = Duration.zero,
    PlaybackCommand command = const PlaybackCommand.play(),
    Duration duration = const Duration(minutes: 10),
    double volume = 1,
    double rate = 1,
    bool initialized = true,
    bool buffering = false,
  }) => PlayerTransportState(
    command: command,
    position: position,
    duration: duration,
    volume: volume,
    rate: rate,
    initialized: initialized,
    updatedAt: null,
    buffering: buffering,
  );

  group('playerTransportEdgeBetween', () {
    test('the first reading is always an edge', () {
      expect(playerTransportEdgeBetween(null, at()), isTrue);
    });

    test('a beat that only moved the clock is no edge', () {
      expect(
        playerTransportEdgeBetween(at(position: const Duration(seconds: 3)), at(position: const Duration(seconds: 4))),
        isFalse,
      );
    });

    test('a standing transport says nothing new', () {
      expect(playerTransportEdgeBetween(at(), at()), isFalse);
    });

    test('the command turning is an edge, whichever way', () {
      const paused = PlaybackCommand.pause();
      const stopped = PlaybackCommand.stop();
      expect(playerTransportEdgeBetween(at(), at(command: paused)), isTrue);
      expect(playerTransportEdgeBetween(at(command: paused), at()), isTrue);
      expect(playerTransportEdgeBetween(at(), at(command: stopped)), isTrue);
    });

    test('the length, the sound and the speed are edges', () {
      expect(playerTransportEdgeBetween(at(), at(duration: const Duration(minutes: 11))), isTrue);
      expect(playerTransportEdgeBetween(at(), at(volume: 0.5)), isTrue);
      expect(playerTransportEdgeBetween(at(), at(rate: 1.5)), isTrue);
    });

    test("a stall and the engine's readiness are edges", () {
      expect(playerTransportEdgeBetween(at(), at(buffering: true)), isTrue);
      expect(playerTransportEdgeBetween(at(buffering: true), at()), isTrue);
      expect(playerTransportEdgeBetween(at(), at(initialized: false)), isTrue);
    });

    test('an edge stands even when the clock moved with it', () {
      expect(playerTransportEdgeBetween(at(), at(position: const Duration(seconds: 9), buffering: true)), isTrue);
    });
  });
}
