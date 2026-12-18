import 'dart:async' show StreamSubscription, unawaited;
import 'dart:typed_data' show Uint8List;

import 'package:media_core_audio/media_core_audio.dart' as mcaudio;
import 'package:media_core_media_activity/media_core_media_activity.dart' as activity;

import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicTrackKey;

/// The lock screen's bridge: the module's playback facts, fed to
/// `media_core_media_activity`'s coordinator so iOS's Live Activity (the
/// lock-screen lyric and the Dynamic Island) follows the music.
///
/// The seam keeps the module's own contract: this side computes the current
/// and next lyric line from the engine's position — the same document and
/// offset the in-app panel reads — and pushes them only on line boundaries,
/// which is the activity package's own cadence rule. Nothing here renders and
/// nothing here plays: the native side owns pixels and remote commands, and
/// the commands come back through the command-sink seam into the same
/// controller verbs the in-app transport uses.
///
/// Everything degrades. On a platform the package does not serve (Windows,
/// Android, Linux) the resolved platform is the no-op: every call lands as
/// nothing and playback never notices. The viewer's own switch
/// (`lockScreenLyrics`) reads as "feature off" the same way — one end call,
/// no resurrection until it is asked for again.
final class MusicMediaActivityBridge implements activity.MediaActivityCommandSink {
  /// Creates the bridge over the module's audio controller. The verbs are
  /// the player controller's own, taken as closures so this file never
  /// imports the controller that hosts it.
  MusicMediaActivityBridge({
    required this.audio,
    required this.enabled,
    required this.play,
    required this.pause,
    required this.next,
    required this.previous,
    required this.seek,
    this.fetchArtwork,
  }) {
    _controller = activity.MediaActivityController(platform: activity.PlatformMediaActivity.resolve());
    _controller!.commandSink = this;
    _coordinator = activity.MediaActivityCoordinator(controller: _controller!, playerId: 'music');
    // The system enables every lock-screen command by default; this states
    // the module's own reality once per bridge. Commands still route
    // through the viewer's switch below — a feature turned off in settings
    // answers nothing even though the verbs stay enabled.
    unawaited(
      _controller!
          .configureRemoteCommands(
            playPauseEnabled: true,
            nextTrackEnabled: true,
            previousTrackEnabled: true,
            seekEnabled: true,
          )
          .catchError((Object _) {}),
    );
  }

  /// The module's audio controller — the lyric document and the offset the
  /// panel reads come from here, so the lock screen and the panel agree.
  final mcaudio.AudioPlaybackController audio;

  /// Whether the viewer's own switch wants the feature on.
  final bool Function() enabled;

  /// The transport verbs, as the player controller speaks them.
  final Future<void> Function() play;
  final Future<void> Function() pause;
  final Future<void> Function() next;
  final Future<void> Function() previous;
  final Future<void> Function(Duration position) seek;

  /// Fetches a cover's bytes for the lock screen's artwork store — the
  /// network stays in the app (the controller owns it), the container stays
  /// in the package. Null keeps the default artwork; nullability is the
  /// miss, never a throw.
  final Future<Uint8List?> Function(Uri uri)? fetchArtwork;

  activity.MediaActivityController? _controller;
  activity.MediaActivityCoordinator? _coordinator;
  mcaudio.LyricDocument _document = mcaudio.LyricDocument.empty;
  mcaudio.LyricTimeline? _timeline;
  StreamSubscription<mcaudio.LyricPosition>? _lines;
  mcaudio.AudioPlaybackState? _latest;

  /// The session the lock screen itself threw away: further pushes for it
  /// wait until a different track takes the stage.
  String? _dismissedSession;

  /// The session this side believes is live: non-null only between a
  /// started track and its end, so the disabled and empty branches end the
  /// activity once, not on every state tick.
  String? _liveSession;

  /// The lyric boundary the reader sees: the line on screen and the one
  /// under it, as the timeline reports them.
  void _onLyricPosition(mcaudio.LyricPosition position) {
    final coordinator = _coordinator;
    final state = _latest;
    if (coordinator == null || state == null) return;
    unawaited(
      coordinator
          .onLyricChanged(currentLyric: position.line?.text ?? '', nextLyric: _lineAfter(position.index))
          .catchError((Object _) {}),
    );
  }

  /// The text of the line under [index], or empty when there is none.
  String _lineAfter(int index) {
    final lines = _document.lines;
    final next = index + 1;
    if (index < 0 || next < 0 || next >= lines.length) return '';
    return lines[next].text;
  }

  /// Announces a new track — the module's track-change moment, the same one
  /// that publishes the engine's own media session.
  ///
  /// The lyric document loads here: the activity's first frame carries the
  /// line at the restored position, so a resumed queue opens on the right
  /// words rather than an empty lyric that fills in late.
  Future<void> onTrackChanged(mcaudio.AudioPlaybackState state) async {
    _latest = state;
    final track = state.track;
    final coordinator = _coordinator;
    if (coordinator == null) return;
    if (track == null) {
      await _end();
      return;
    }
    if (!enabled()) {
      await _end();
      return;
    }
    final session = musicTrackKey(track);
    if (session == _dismissedSession) return;
    _dismissedSession = null;
    _liveSession = session;
    // The lyric read and the session open are independent: a lyric read
    // that fails is the no-lyric face, not a broken session — the activity
    // still starts, minus its words. (The session open used to sit inside
    // this try; a lyric miss took the whole lock screen down with it.)
    try {
      final document = await audio.loadCurrentLyric();
      _document = document;
      unawaited(_lines?.cancel() ?? Future<void>.value());
      final timeline = mcaudio.LyricTimeline(document: document);
      _timeline = timeline;
      _lines = timeline.changes.listen(
        (position) {
          if (_latest == null || !identical(_timeline, timeline)) return;
          _onLyricPosition(position);
        },
        onError: (Object error) {
          appLog
              .forCategory('music.playback')
              .warning('the lock-screen lyric stream failed', fields: {'error': '$error'});
        },
      );
      timeline.update(state.position);
    } on Object catch (error, stackTrace) {
      appLog
          .forCategory('music.playback')
          .warning('the lock-screen lyric failed to load', fields: {'error': '$error', 'stack': '$stackTrace'});
    }
    try {
      await coordinator
          .onTrackChanged(
            activity.MediaActivityMetadata(
              sessionId: session,
              title: track.title,
              artist: track.artist,
              album: track.album.isEmpty ? null : track.album,
            ),
            _contentState(of: state),
          )
          .catchError((Object _) {});
    } on Object catch (error, stackTrace) {
      appLog
          .forCategory('music.playback')
          .warning('the lock-screen session failed to open', fields: {'error': '$error', 'stack': '$stackTrace'});
      return;
    }
    // The cover lands after the session is up: a slow fetch must not delay
    // the words, a miss keeps the default artwork, and a session that died
    // mid-fetch takes nothing. The coordinator merges the key and waits for
    // a recreate — this bridge is that recreate (one per track, the same
    // natural cost as the track change itself): without it the artwork
    // reaches Now Playing but never the lock screen, whose artwork rides
    // static attributes.
    final fetch = fetchArtwork;
    final cover = track.coverUri;
    if (fetch != null && cover != null) {
      unawaited(
        fetch(cover)
            .then((bytes) async {
              if (bytes == null || _liveSession != session) return;
              final key = await _controller?.prepareArtwork(bytes);
              if (key == null || _liveSession != session) return;
              await coordinator.onArtworkChanged(key).catchError((Object _) {});
              await coordinator.flushMerged().catchError((Object _) {});
            })
            .catchError((Object _) {}),
      );
    }
  }

  /// Feeds every engine state: the position the timeline follows, the
  /// play/pause verdict and the seeks the lock screen's clock must absorb.
  ///
  /// Only deltas act — the state stream ticks several times a second, and
  /// the activity package's own policy does the cadence, so this stays a
  /// cheap switch read per tick.
  Future<void> onStateChanged(mcaudio.AudioPlaybackState next) async {
    final previous = _latest;
    _latest = next;
    final coordinator = _coordinator;
    if (coordinator == null) return;
    if (next.track == null || !enabled()) {
      // The end runs once per session: the latch keeps a disabled or emptied
      // queue from re-closing an already-closed activity on every tick.
      if (_liveSession != null) await _end();
      return;
    }
    final timeline = _timeline;
    if (timeline != null) timeline.update(next.position);
    final flipped = previous == null || previous.playing != next.playing;
    final sought = previous != null && (next.position - previous.position).abs() > const Duration(milliseconds: 1500);
    if (flipped) {
      await coordinator
          .onPlaybackChanged(
            isPlaying: next.playing,
            positionMs: next.position.inMilliseconds,
            playbackRate: next.playing ? next.rate : 0,
          )
          .catchError((Object _) {});
    } else if (sought) {
      await coordinator.onSeekCompleted(positionMs: next.position.inMilliseconds).catchError((Object _) {});
    }
  }

  /// The dynamic snapshot as the engine now hears it — the timeline's own
  /// reading, which the position feed just walked to the state's position.
  activity.MediaActivityContentState _contentState({required mcaudio.AudioPlaybackState of}) {
    final position = _timeline?.current ?? mcaudio.LyricPosition.none;
    return activity.MediaActivityContentState(
      currentLyric: position.line?.text ?? '',
      nextLyric: _lineAfter(position.index),
      isPlaying: of.playing,
      positionMs: of.position.inMilliseconds,
      playbackRate: of.playing ? of.rate : 0,
    );
  }

  /// Closes the activity — the viewer's switch turned it off, the queue
  /// emptied, or the module is being torn down.
  Future<void> _end() async {
    _liveSession = null;
    unawaited(_lines?.cancel() ?? Future<void>.value());
    _lines = null;
    _timeline = null;
    _document = mcaudio.LyricDocument.empty;
    await _coordinator?.onSessionEnded().catchError((Object _) {});
  }

  /// Tears the bridge down with the module's container: the native activity
  /// closes and every later event lands as nothing.
  Future<void> dispose() async {
    unawaited(_lines?.cancel() ?? Future<void>.value());
    _lines = null;
    _timeline = null;
    _latest = null;
    await _controller?.dispose();
    _controller = null;
    _coordinator = null;
  }

  @override
  void onActivityDismissed(String sessionId) {
    // The lock screen itself threw the activity away; keep playing, but stop
    // pushing for this session until a different track takes the stage.
    _dismissedSession = sessionId;
  }

  /// Runs one lock-screen command only while the viewer's switch wants the
  /// feature: the verbs stay enabled at the system layer, but a feature
  /// turned off in settings answers nothing — the constructor's contract.
  /// Dismissal is not a command, so it never takes this gate.
  void _runIfEnabled(Future<void> Function() action) {
    if (!enabled()) return;
    unawaited(action().catchError((Object _) {}));
  }

  @override
  void onPlay(String playerId) => _runIfEnabled(play);

  @override
  void onPause(String playerId) => _runIfEnabled(pause);

  @override
  void onTogglePlayPause(String playerId) {
    final playing = _latest?.playing ?? false;
    _runIfEnabled(playing ? pause : play);
  }

  @override
  void onNextTrack(String playerId) => _runIfEnabled(next);

  @override
  void onPreviousTrack(String playerId) => _runIfEnabled(previous);

  @override
  void onSeek(String playerId, int positionMs) => _runIfEnabled(() => seek(Duration(milliseconds: positionMs)));
}
