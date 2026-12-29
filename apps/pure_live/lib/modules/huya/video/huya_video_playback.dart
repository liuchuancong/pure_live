import 'dart:async';

import 'package:live_vod/live_vod.dart';
import 'package:media_core/media_core.dart';

import 'package:pure_live/modules/live/archive/playback/archive_playback.dart';
import 'package:pure_live/modules/live/archive/playback/archive_progress.dart';
import 'package:pure_live/shared/network/failure_text.dart';

/// The progress key one video's playback saves and resumes under — the
/// arbiter owner, the float window's close-save and the tray session share
/// the one wording with this controller's own reads, so a rename in either
/// half cannot strand the other's checkpoints.
String huyaVideoProgressKey(String id) => 'huya-video:$id';

/// One video of the Huya station, opened on the page's own kernel handle:
/// every rendition is a progressive mp4 (or its HLS twin) on the station's
/// CDN, so the ladder is the whole state a rendition switch needs. Only the
/// video's own id persists — a signed media address never enters local
/// progress.
final class HuyaVideoPlaybackController extends ArchivePlaybackController {
  /// Owns the walk over [session]: [detail] is the page's first answer,
  /// [api] re-reads the ladder when a rendition is switched or a seek is
  /// recovered, and [progress] keeps where the viewer stopped.
  new({
    required this.api,
    required this.session,
    required this.detail,
    required this.progress,
    this.initialVolume = 1,
    this.maxHeight = HuyaVideoApi.defaultHeight,
    this.ownsSession = false,
  }) {
    _states = session.playbackStream.listen(
      _changed,
      onError: (Object _) {
        // A dead transport stream would strand a standing seek ask on its
        // last acknowledgement window with no word of why — the player
        // page's own transport subscription guards the same way (the
        // engine's errors that matter arrive as adapter events, handled
        // there).
      },
    );
  }

  /// The station's client, for a fresh ladder.
  final HuyaVideoApi api;

  /// The page's native player handle from the kernel.
  @override
  final PlayerHandle session;

  /// The page's first detail answer: the video and the ladder it carried.
  final HuyaVideoDetail detail;

  /// The video being watched.
  @override
  HuyaVideo get video => detail.video;

  /// The local positions.
  final ArchiveProgress progress;

  /// The initial volume, the viewer's own preference.
  final double initialVolume;

  /// The tallest rendition the player opens at: the module's fixed ceiling
  /// ([HuyaVideoApi.defaultHeight]); the opening ladder takes the highest
  /// non-HDR tier at or under it. There is no viewer-facing starting-quality
  /// setting in this module.
  final int maxHeight;

  /// False while another owner disposes the handle.
  final bool ownsSession;

  /// Bounded direct seek before the walk re-enters the video.
  static const Duration _seekTimeout = Duration(seconds: 10);

  /// A ladder read that never answers must not hold the busy lock: open,
  /// seek and rendition switch all refuse while it stands, so a hung read
  /// would leave the player refusing every verb for the page's whole life.
  /// The bound lands in the callers' own failure paths (the seek ask
  /// carries the same shape).
  static const Duration _ladderTimeout = Duration(seconds: 15);

  /// The renditions the video offers now, best first.
  @override
  List<HuyaVideoQuality> qualities = const [];

  /// The selected rendition id.
  @override
  String? qualityId;

  /// Opening, or switching rendition or re-entering after a seek.
  @override
  bool busy = false;

  /// Failure the player translates.
  @override
  Object? error;

  /// Whether the standing failure is an engine load — an open that never
  /// landed. Only this kind can the kernel's own backend recovery answer
  /// (it swaps the engine underneath and the source simply opens); a
  /// refused rendition switch or a stalled seek walk stands over a live
  /// picture, and its tick must not read as recovery.
  bool _engineLoadFailure = false;

  @override
  Duration get position => _pending ?? session.position;

  bool _disposed = false;
  bool _ready = false;
  bool _seeded = false;
  int _generation = 0;
  int _seekSerial = 0;
  Duration? _pending;
  Duration _lastSaved = Duration.zero;
  StreamSubscription<PlayerTransportState>? _states;
  Timer? _seekDeadline;
  Future<void>? _retirement;

  @override
  Future<void> get retirement => _retirement ?? Future.value();

  /// The progress key: the station's video id, namespaced away from the
  /// replay archive's own part ids.
  String get _progressKey => huyaVideoProgressKey(video.id);

  bool _current(int generation) => !_disposed && generation == _generation;

  /// Whether the transport's clock says the media ran to its end.
  bool _atEnd(PlayerTransportState state) => state.duration > Duration.zero && state.position >= state.duration;

  /// Opens the video: the ladder the page already read, the viewer's saved
  /// position, and the rendition the app opens at.
  @override
  Future<void> open(String id, {Duration? start, bool autoPlay = true}) async {
    // One walk at a time: a retry tapped twice issues two ladder reads and
    // interleaves stop/open on the engine, the way [selectQuality] and
    // [seek] already refuse.
    if (_disposed || busy) return;
    if (id != video.id) {
      error = const VodFailure(kVodFailureVideoReplaced);
      notifyListeners();
      return;
    }
    final volume = _ready ? session.playbackStream.value.volume : initialVolume;
    await record().catchError((Object _) {});
    if (_disposed) return;
    _seekDeadline?.cancel();
    final generation = ++_generation;
    busy = true;
    error = null;
    _ready = false;
    _pending = null;
    notifyListeners();
    try {
      await session.stop();
      final offered = await _ladder();
      if (!_current(generation)) return;
      final selected = HuyaVideoApi.openingQuality(offered, maxHeight: maxHeight);
      if (selected == null) {
        throw const VodFailure(kVodFailureNoRendition);
      }
      var resume = start ?? progress.position(_progressKey);
      if (!_current(generation)) return;
      if (resume.isNegative || (video.duration > Duration.zero && resume >= video.duration)) resume = Duration.zero;
      qualities = offered;
      qualityId = selected.id;
      _pending = resume > Duration.zero ? resume : null;
      _lastSaved = resume;
      await session.setVolume(volume);
      await session.open(_source(selected), autoPlay: autoPlay);
      if (!_current(generation)) return;
      await session.setVolume(volume);
      // The kernel's open has no start position: the pending ask above is
      // what the seek's acknowledgement clears.
      if (resume > Duration.zero) await session.seek(resume);
      if (!_current(generation)) return;
      await restoreRate();
      _ready = true;
    } on Object catch (failure) {
      if (_current(generation)) {
        // Nothing is loaded: the pending resume ask is the failed open's
        // own, and `selectQuality`'s refusal disarms it the same way — a
        // standing _pending would test the next transport's acks against a
        // target nothing is seeking to, and `record` would stay blocked.
        _pending = null;
        _lastSaved = session.playbackStream.value.position;
        error = failure;
        _engineLoadFailure = true;
      }
    } finally {
      if (_current(generation)) {
        busy = false;
        notifyListeners();
      }
    }
  }

  /// The page's own answer first, then a fresh read: the addresses the page
  /// was built with are the newest the station gave.
  Future<List<HuyaVideoQuality>> _ladder() async {
    if (!_seeded && detail.qualities.isNotEmpty) {
      _seeded = true;
      return detail.qualities;
    }
    return (await api.detail(video.id).timeout(_ladderTimeout)).qualities;
  }

  /// The rendition's address as one video source, wearing the station's
  /// page headers.
  PlayerSource _source(HuyaVideoQuality quality) {
    final uri = Uri.parse(quality.url);
    return PlayerSource.of(
      id: SourceId('huya-video:${video.id}:${quality.id}'),
      uri: uri,
      type: SourceType.remote,
      protocol: SourceProtocol.fromScheme(uri.scheme),
      format: quality.format == 'm3u8' ? SourceFormat.m3u8 : SourceFormat.mp4,
      headers: SourceHeaders(HuyaVideoApi.pageHeaders),
    );
  }

  /// What a TV would be sent: the rendition playing now — its address and the
  /// station's page headers — or null before one is chosen.
  ({String url, Map<String, String> headers})? get castTarget {
    final quality = qualities.where((item) => item.id == qualityId).firstOrNull;
    return quality == null ? null : (url: quality.url, headers: HuyaVideoApi.pageHeaders);
  }

  /// Re-reads the ladder; the recovery's fresh read, and the rendition
  /// switch's re-opened source.
  Future<PlayerSource> _refresh(int generation) async {
    if (!_current(generation)) throw const VodFailure(kVodFailureVideoReplaced);
    final offered = (await api.detail(video.id).timeout(_ladderTimeout)).qualities;
    if (!_current(generation)) throw const VodFailure(kVodFailureVideoReplaced);
    final selected =
        offered.where((item) => item.playable && item.id == qualityId).firstOrNull ??
        HuyaVideoApi.openingQuality(offered, maxHeight: maxHeight);
    if (selected == null) {
      throw const VodFailure(kVodFailureRenditionGone);
    }
    qualities = offered;
    qualityId = selected.id;
    notifyListeners();
    return _source(selected);
  }

  /// Switches rendition without losing the position, the volume or the pause
  /// the viewer held.
  @override
  Future<void> selectQuality(String id) async {
    if (busy || _disposed || !_ready || id == qualityId) return;
    if (qualities.every((item) => item.id != id || !item.playable)) return;
    final generation = _generation;
    final previous = qualityId;
    final at = position;
    final transport = session.playbackStream.value;
    final paused = transport.command.isPaused;
    final volume = transport.volume;
    _seekSerial++;
    _seekDeadline?.cancel();
    qualityId = id;
    busy = true;
    error = null;
    _pending = at;
    _ready = false;
    notifyListeners();
    var opened = false;
    try {
      final source = await _refresh(generation);
      if (!_current(generation)) return;
      await session.setVolume(volume);
      await session.open(source, autoPlay: true);
      opened = true;
      if (!_current(generation)) return;
      await session.setVolume(volume);
      if (at > Duration.zero) await session.seek(at);
      if (!_current(generation)) return;
      await restoreRate();
      if (paused) await session.pause();
      _ready = true;
    } on Object catch (failure) {
      if (_current(generation)) {
        // A refusal before the open lands leaves the old rendition live —
        // the chip goes back to it. Once the open landed the new rendition
        // is what plays; the chip stays on it and only the failing step is
        // reported.
        if (!opened) qualityId = previous;
        error = failure;
        _engineLoadFailure = false;
        _pending = null;
        // The clock sits near the new open's start: re-basing the save
        // anchor keeps the five-second drift gate from reading the whole
        // pre-switch position as elapsed and overwriting the viewer's
        // resume point with a fresh zero.
        _lastSaved = session.playbackStream.value.position;
        _ready = true;
      }
    } finally {
      if (_current(generation)) {
        busy = false;
        notifyListeners();
      }
    }
  }

  /// Seeks the media clock; a seek the engine does not acknowledge inside
  /// the window re-enters the video at the ask instead of leaving the viewer
  /// stranded.
  @override
  Future<void> seek(Duration requested) async {
    if (_disposed || busy || !_ready) return;
    var target = requested;
    final end = duration;
    if (target.isNegative) target = Duration.zero;
    if (end > Duration.zero && target > end) target = end;
    final generation = _generation;
    final serial = ++_seekSerial;
    _pending = target;
    error = null;
    _seekDeadline?.cancel();
    _seekDeadline = Timer(_seekTimeout, () {
      if (_current(generation) && serial == _seekSerial && _pending != null) {
        unawaited(_recoverSeek(target, generation, serial));
      }
    });
    notifyListeners();
    try {
      await session.seek(target).timeout(_seekTimeout);
    } on Object {
      if (!_current(generation) || serial != _seekSerial) return;
      // A rejection while the ask still stands walks the recovery; one that
      // arrives after the transport already acknowledged the position (the
      // ack cleared [_pending]) must not paint a landed seek as failed.
      if (_pending == null) {
        _seekDeadline?.cancel();
        return;
      }
      _seekDeadline?.cancel();
      await _recoverSeek(target, generation, serial);
    }
  }

  /// Re-enters the video at [target]: a fresh ladder read, a fresh open, the
  /// ask on the clock again.
  Future<void> _recoverSeek(Duration target, int generation, int serial) async {
    bool current() => _current(generation) && serial == _seekSerial;
    if (!current() || busy) return;
    final transport = session.playbackStream.value;
    final paused = transport.command.isPaused;
    final volume = transport.volume;
    busy = true;
    error = null;
    _ready = false;
    notifyListeners();
    var opened = false;
    try {
      final source = await _refresh(generation);
      if (!current()) return;
      await session.setVolume(volume);
      await session.open(source, autoPlay: true);
      opened = true;
      if (!current()) return;
      await session.setVolume(volume);
      if (target > Duration.zero) await session.seek(target);
      if (!current()) return;
      await restoreRate();
      if (paused) await session.pause();
      _ready = true;
      if (_pending != null) {
        _seekDeadline = Timer(_seekTimeout, () {
          if (!current() || _pending == null) return;
          _pending = null;
          error = TimeoutException(kVodSeekRecoveryStuck);
          _engineLoadFailure = false;
          notifyListeners();
        });
      }
    } on Object catch (failure) {
      if (current()) {
        _pending = null;
        error = failure;
        _engineLoadFailure = false;
        // The same asymmetry selectQuality guards above: once the open
        // landed the fresh source is what plays, so the controls come back
        // and the save anchor re-bases on the new open's start — a recovery
        // that died after the open must not strand the viewer with a seek
        // bar that silently refuses every ask.
        if (opened) {
          _lastSaved = session.playbackStream.value.position;
          _ready = true;
        }
      }
    } finally {
      if (current()) {
        busy = false;
        notifyListeners();
      }
    }
  }

  void _changed(PlayerTransportState state) {
    if (_disposed) return;
    // The acknowledgement window widens with the speed.
    final tolerance = Duration(milliseconds: 1000 + (rate * 1000).round());
    var settled = false;
    if (_pending case final target?) {
      // The end-of-stream position acknowledges only a target that itself
      // sits at the end: a retreat from the end the engine has not applied
      // yet must keep its ask standing, or a seek the engine drops would
      // never reach the recovery walk.
      final acked =
          (state.position - target).abs() <= tolerance || (_atEnd(state) && target >= state.duration - tolerance);
      if (acked) {
        _pending = null;
        _seekDeadline?.cancel();
        error = null;
        settled = true;
      }
    }
    if (_ready && _pending == null && error == null) {
      if ((position - _lastSaved).abs().inSeconds >= 5 || _atEnd(state)) {
        _lastSaved = position;
        unawaited(record().catchError((Object _) {}));
      }
    }
    // The kernel's own recovery can answer an engine load failure this
    // controller recorded: the engine swaps the backend underneath and the
    // source simply opens on the next one. The transport's word of life
    // outranks that standing failure — a picture that opened again is not
    // a failure the retry sheet should keep holding over it. Only load
    // failures clear this way: a refused rendition switch or a stalled
    // seek walk stands over a live picture of its own.
    if (_engineLoadFailure &&
        error != null &&
        !busy &&
        !session.state.hasError &&
        !state.command.isLoading &&
        !state.command.isIdle &&
        !state.command.isStopped) {
      error = null;
      _engineLoadFailure = false;
      settled = true;
    }
    // The tick itself is no news: the clock reaches the bar through the
    // page's own transport setState, and every control field notifies on
    // its own change — the surface rebuilds here only when a standing ask
    // settles or a standing failure clears.
    if (settled) notifyListeners();
  }

  /// Saves the video's own id and position only; transient transport states
  /// must not overwrite a walk with zero, and a standing failure's clock
  /// (a failed switch leaves the fresh open near zero) must not overwrite
  /// the resume point the viewer already holds.
  @override
  Future<void> record() async {
    if (!_ready || _pending != null || error != null) return;
    final state = session.playbackStream.value;
    if (state.command.isLoading || state.command.isIdle || state.command.isStopped) return;
    await progress.save(_progressKey, _atEnd(state) ? Duration.zero : position);
  }

  @override
  void dispose() {
    if (_disposed) return;
    final saved = record().catchError((Object _) {});
    _seekDeadline?.cancel();
    _disposed = true;
    _generation++;
    unawaited(_states?.cancel());
    _retirement = Future.wait<void>([saved, if (ownsSession) session.dispose()]).then((_) {});
    unawaited(_retirement);
    super.dispose();
  }
}
