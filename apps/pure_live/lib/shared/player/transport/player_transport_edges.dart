import 'package:media_core/media_core.dart' show PlayerTransportState;

/// Whether the transport said anything new between two readings, besides
/// where it stands and what it has buffered: the command, the length, the
/// sound, the speed, the buffer's state or the engine's readiness moved.
///
/// A playing engine speaks on every position change, and a page that
/// rebuilds on each of those beats builds its whole tree several times a
/// second for the sake of a clock it may not even be showing. The pages keep
/// every reading and rebuild where a beat can be seen, or where it is an
/// edge: a stalled open's spinner, an end's notice and a paused badge turn
/// on these fields and never on the clock.
bool playerTransportEdgeBetween(PlayerTransportState? previous, PlayerTransportState next) =>
    previous == null ||
    previous.command != next.command ||
    previous.duration != next.duration ||
    previous.volume != next.volume ||
    previous.rate != next.rate ||
    previous.buffering != next.buffering ||
    previous.initialized != next.initialized;
