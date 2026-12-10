import 'package:live_sites/live_sites.dart';

/// Why a room's stream could not be had for recording.
final class NoRecordableStream implements Exception {
  const NoRecordableStream(this.reason);

  /// The room is not broadcasting; the recorder keeps the task waiting for
  /// the room to go live rather than starting a take.
  const NoRecordableStream.offline() : reason = 'offline';

  /// The room, its qualities or its lines could not be read, or offer
  /// nothing playable.
  const NoRecordableStream.noStream() : reason = 'no-stream';

  /// The stable reason word; callers map it to the viewer's own words.
  final String reason;
}

/// A room that is live and the line a recording takes from it.
final class RecordableStream {
  const RecordableStream({required this.room, required this.line});

  /// The room as the platform just answered it (the chat connection and the
  /// recording session both need it).
  final LiveRoom room;

  /// The line the take opens.
  final LivePlayLine line;
}

/// Picks the best matching quality from [qualities] for [wanted]:
/// exact label match (case-insensitive) -> substring match (e.g. "1080P" in
/// "蓝光1080P") -> first (highest) quality offered by the platform.
LivePlayQuality matchRecordingQuality(List<LivePlayQuality> qualities, String wanted) {
  final needle = wanted.trim().toLowerCase();
  if (needle.isEmpty) return qualities.first;
  for (final item in qualities) {
    if (item.label.trim().toLowerCase() == needle) return item;
  }
  for (final item in qualities) {
    final label = item.label.trim().toLowerCase();
    if (label.contains(needle) || needle.contains(label)) return item;
  }
  return qualities.first;
}

/// Asks [site] for the room's live stream right now and returns the line a
/// recording takes: the quality named by [qualityLabel] when the room offers
/// it, otherwise the platform's first (highest) quality.
Future<RecordableStream> resolveRecordableStream({
  required LiveSite site,
  required String platform,
  required String roomId,
  String qualityLabel = '',
  int lineOffset = 0,
}) async {
  final roomProvider = site.capability<LiveRoomProvider>();
  final playbackProvider = site.capability<LivePlaybackProvider>();
  if (roomProvider == null || playbackProvider == null) throw const NoRecordableStream.noStream();
  // A stream that needs the ingest relay is a playback-only path for now: the
  // recorder would otherwise write the protected bytes and call it a take.
  if (site.runtimeInfo.ingest != null) throw const NoRecordableStream.noStream();
  final roomAnswer = await roomProvider.getRoom(roomId);
  final room = roomAnswer.fold((_) => null, (answer) => answer);
  if (room == null) throw const NoRecordableStream.noStream();
  if (!room.broadcast.isLiveNow) throw const NoRecordableStream.offline();
  final qualitiesAnswer = await playbackProvider.getQualities(room: room);
  final qualities = qualitiesAnswer.fold((_) => const <LivePlayQuality>[], (answer) => answer);
  if (qualities.isEmpty) throw const NoRecordableStream.noStream();
  final quality = matchRecordingQuality(qualities, qualityLabel);
  final linesAnswer = await playbackProvider.getLines(room: room, quality: quality);
  final lines = linesAnswer.fold((_) => const <LivePlayLine>[], (answer) => answer);
  if (lines.isEmpty) throw const NoRecordableStream.noStream();
  return RecordableStream(room: room, line: lines[lineOffset % lines.length]);
}
