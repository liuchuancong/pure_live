import 'package:live_sites/live_sites.dart';
import 'package:media_core/media_core.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/room/controller/room_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'room_status.g.dart';

/// The creator ids the replay catalogs accept, matched on every picture
/// build: compiled once here because [_offline] runs on the surface's build
/// path for any offline room (the chat filter's one-compile rule).
final _numericCreatorId = RegExp(r'^[1-9][0-9]{0,18}$');
final _soopCreatorId = RegExp(r'^[A-Za-z0-9_-]{1,64}$');
const _soopReservedHandles = {'station', 'vod', 'live', 'main'};

/// The platform's verdict that the streamer is off, the way a play-info read
/// words it for a room the feed still lists as live: the message names
/// `offline`, and it must not read as a failure.
final _offlineWord = RegExp(r'\boffline\b', caseSensitive: false);

/// Why the room's picture is not the stream right now, and what the viewer
/// can do about it — the derivation the overlay draws from.
///
/// The room controller already knows the facts (the room's state, the
/// playback's state, the error); this maps them onto one honest picture
/// state, in the same spirit as the reference's `pictureStateOf`: the
/// kinds a live room actually goes through, the actions worth offering,
/// and how heavily to dim what is behind.
enum RoomPictureKind {
  /// The stream is on screen; no overlay.
  none,

  /// The viewer paused.
  paused,

  /// Frames are coming.
  buffering,

  /// Opening the room.
  entering,

  /// Opening the stream.
  connecting,

  /// The stream has taken too long to show a frame.
  slow,

  /// The platform said the streamer is off.
  offline,

  /// The streamer is banned.
  banned,

  /// The platform plays a carousel for the offline room.
  carousel,

  /// The room cannot be played (a restriction the platform named).
  unplayable,

  /// The room detail failed to load.
  detailFailed,

  /// The room does not exist.
  notFound,

  /// Playback failed mid-stream.
  playbackFailed,

  /// The replay ran to its end.
  replayEnded;

  /// Whether the picture is still on its way to a stream: the opening kinds
  /// are, a room that failed, is off or was refused is not. The surface reads
  /// it to know whether a control bar is still coming.
  bool get opening => switch (this) {
    RoomPictureKind.entering || RoomPictureKind.connecting || RoomPictureKind.buffering || RoomPictureKind.slow => true,
    _ => false,
  };
}

/// What the overlay offers the viewer to do about the state.
enum RoomPictureAction {
  /// Go back to the feed.
  back,

  /// Re-read the room.
  refresh,

  /// Retry the playback.
  retry,

  /// Ask for another line.
  switchLine,

  /// Play the replay or the carousel from its start.
  playAgain,

  /// Open the creator's replay catalog (a platform that keeps one).
  openReplays,
}

/// How heavily the overlay dims what is behind it.
enum RoomPictureDim {
  /// The picture is visible.
  none,

  /// A veil the text reads over.
  light,

  /// The picture gives way to the message.
  heavy,

  /// The room's cover stands in for the picture.
  cover,
}

/// The overlay's state: what is wrong (or fine), what the viewer can do,
/// how dim the picture is. The state names the kind it leads to (the
/// toggle's icon) wherever that matters.
typedef RoomPictureState = ({
  RoomPictureKind kind,
  String title,
  String? reason,
  List<RoomPictureAction> actions,
  RoomPictureDim dim,
  bool busy,
});

/// The overlay when the stream plays: nothing.
RoomPictureState get _playing => (
  kind: RoomPictureKind.none,
  title: '',
  reason: null,
  actions: const <RoomPictureAction>[],
  dim: RoomPictureDim.none,
  busy: false,
);

RoomPictureState _of(
  RoomPictureKind kind,
  String title, {
  String? reason,
  List<RoomPictureAction> actions = const [],
  RoomPictureDim dim = RoomPictureDim.none,
  bool busy = false,
}) => (kind: kind, title: title, reason: reason, actions: actions, dim: dim, busy: busy);

/// How long an opening stream may take before the overlay calls it slow.
const Duration slowAfter = Duration(seconds: 8);

/// The overlay state of the room as it stands — the mapping from the
/// controller's facts onto what the viewer sees. An error field wins over
/// the playback's states (it is the more specific answer); a room with
/// nothing to play answers from its broadcast state; a live room and a
/// replay read the playback.
RoomPictureState pictureStateOf(Translations t, RoomState state, {bool slow = false}) {
  // A play-info read that answered "offline" is the platform saying the
  // streamer is off — a room the feed still listed as live. That read lands
  // in the error field, and read as a failure it would put the platform's own
  // sentence on the picture where the offline picture's words belong.
  final known = state.room;
  final error = state.error;
  if (error != null && known != null && !known.broadcast.isRecord && _offlineWord.hasMatch(error)) {
    return _offline(t, known);
  }
  // The failure wins over the missing detail: a room that never loaded
  // would otherwise stay on the "opening" spinner forever.
  if (error != null) {
    final opening = state.room == null;
    return _of(
      opening ? RoomPictureKind.detailFailed : RoomPictureKind.playbackFailed,
      opening ? t.room.detailFailed : t.room.playbackFailed,
      reason: state.error,
      actions: const [RoomPictureAction.retry, RoomPictureAction.back],
      dim: RoomPictureDim.heavy,
    );
  }
  if (state.room == null) {
    return _of(RoomPictureKind.entering, t.room.openingRoom, busy: true);
  }
  final room = state.room!;
  // A replay plays its recording like a broadcast: the playback reads below
  // judge it (the reference's `isPlayableNow`, which a replay passes — their
  // plan even marks it on-demand so it seeks and ends). Only a room the app
  // has nothing to start answers from its broadcast state. A carousel keeps
  // its own card here too: the app offers no carousel verb yet, so its
  // lines are not asked for.
  if (!room.broadcast.isLiveNow && !room.broadcast.isRecord) {
    return _offline(t, room);
  }
  // Playback reads: the handle is the room's proof of a stream.
  final playback = state.playback;
  final lines = state.lines.length > 1
      ? const <RoomPictureAction>[RoomPictureAction.switchLine]
      : const <RoomPictureAction>[];
  if (playback.playback == PlayerPlaybackState.error) {
    // No reason line: this branch is only reachable with the error field
    // clear (the failure above wins), and the engine's own verdict never
    // made it into the room's state.
    return _of(
      RoomPictureKind.playbackFailed,
      t.room.playbackFailed,
      actions: [RoomPictureAction.retry, ...lines],
      dim: RoomPictureDim.heavy,
    );
  }
  if (playback.playback == PlayerPlaybackState.buffering) {
    return _of(RoomPictureKind.buffering, t.room.buffering, busy: true);
  }
  // A staged player can already be painting while the sweep verifies its
  // position. Once a frame has arrived, a connecting card over that picture
  // describes the controller's bookkeeping rather than what the viewer sees.
  if (state.pictureReady && playback.playback == PlayerPlaybackState.opening) {
    return _playing;
  }
  return switch (playback.playback) {
    PlayerPlaybackState.idle || PlayerPlaybackState.opening =>
      slow
          ? _of(
              RoomPictureKind.slow,
              t.room.connecting,
              reason: t.room.slowReason,
              actions: [...lines, RoomPictureAction.retry],
              busy: true,
            )
          : _of(RoomPictureKind.connecting, t.room.connecting, busy: true),
    PlayerPlaybackState.paused => _of(RoomPictureKind.paused, t.room.paused),
    PlayerPlaybackState.completed => _of(
      RoomPictureKind.replayEnded,
      t.room.replayEnded,
      actions: const [RoomPictureAction.playAgain, RoomPictureAction.back],
      dim: RoomPictureDim.heavy,
    ),
    PlayerPlaybackState.buffering ||
    PlayerPlaybackState.playing ||
    PlayerPlaybackState.seeking ||
    PlayerPlaybackState.stopping ||
    PlayerPlaybackState.stopped ||
    PlayerPlaybackState.error => _playing,
  };
}

/// The offline room's picture, named by what the platform said. A replay
/// never lands here — it plays, so the playback reads above decide its
/// state (`replayEnded` names its end).
RoomPictureState _offline(Translations t, LiveRoom room) {
  // A creator whose platform keeps a replay catalog gets the way into it:
  // the platform is one the catalog reads, and the room's anchor carries
  // the creator id the catalog asks for (Bilibili and Huya the numeric
  // presenter uid, SOOP the broadcaster's own handle, and Douyu the room
  // number, which the catalog resolves to the presenter's encoded id).
  final creator = (room.anchor?.anchorId ?? '').trim();
  final replays =
      ((room.ref.platform == SiteIds.bilibili || room.ref.platform == SiteIds.huya) &&
          _numericCreatorId.hasMatch(creator)) ||
      (room.ref.platform == SiteIds.soop &&
          _soopCreatorId.hasMatch(creator) &&
          !_soopReservedHandles.contains(creator)) ||
      (room.ref.platform == SiteIds.douyu && _numericCreatorId.hasMatch(creator));
  final walk = [RoomPictureAction.refresh, if (replays) RoomPictureAction.openReplays, RoomPictureAction.back];
  final state = switch (room.broadcast.effectiveLiveStatus) {
    LiveStatus.banned => _of(
      RoomPictureKind.banned,
      t.room.banned,
      actions: const [RoomPictureAction.refresh, RoomPictureAction.back],
      dim: RoomPictureDim.cover,
    ),
    LiveStatus.carousel => _of(
      RoomPictureKind.carousel,
      t.room.carousel,
      reason: t.room.carouselReason,
      actions: const [RoomPictureAction.refresh, RoomPictureAction.back],
      dim: RoomPictureDim.cover,
    ),
    LiveStatus.offline || LiveStatus.unknown => _of(
      RoomPictureKind.offline,
      t.room.offlineTitle,
      reason: t.room.offlineReason,
      actions: walk,
      dim: RoomPictureDim.cover,
    ),
    _ => _of(RoomPictureKind.offline, t.room.offlineTitle, actions: walk, dim: RoomPictureDim.cover),
  };
  return state;
}

/// The room page's slow-open flag, timed by the page and read by the
/// overlay's derivation.
@Riverpod(keepAlive: true, name: 'roomSlowProvider')



final class RoomSlowController extends _$RoomSlowController {
  @override
  bool build() => false;

  /// The stream is taking the overlay's patience.
  // ignore: use_setters_to_change_properties
  void setSlow(bool value) => state = value;
}
