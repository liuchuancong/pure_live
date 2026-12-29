import 'dart:async' show Completer, Timer, scheduleMicrotask, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:io' show Directory, File, FileMode, FileSystemException, HttpClient, HttpException, IOSink, Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_net/live_net.dart' show ClientProfile;
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:live_vod/live_vod.dart' show LyricLookup, LyricQuery, VodDetail, VodFailure, VodPlayInfo;
import 'package:pure_live/app/app.dart' show networkFactoryProvider;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_detail_cache.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/settings/bilimusic_settings.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bilimusic_downloads.g.dart';

/// The preference the BiliMusic download queue is kept under.
const String kBiliMusicDownloadsKey = 'bilimusic.downloads.v1';

/// The read bound for the resolve and sidecar-lyric asks: the shared vod
/// client applies no transport default, and the download watchdog only
/// arms after `_resolve` returns — a stalled ask would hold the worker
/// lane forever with the row stuck running (the vod downloads' 20s
/// mirror; the throw lands in `_run`'s failure path).
const Duration _kBiliFetchTimeout = Duration(seconds: 20);

/// The restore-only ceiling on the persisted queue: the boot reads at most
/// this many rows (the playback queue's own restore cap is the same rule).
const int kBiliMusicDownloadsRestoreCap = 500;

/// Where a BiliMusic download stands.
enum BiliDownloadPhase {
  /// Waiting its turn.
  queued,

  /// Bytes moving.
  running,

  /// Held by the viewer.
  paused,

  /// The transfer gave up and may be tried again.
  failed,

  /// Stopped by the viewer; only the record remains to remove.
  cancelled,

  /// The audio file landed and plays.
  done;

  bool get isTerminal =>
      this == BiliDownloadPhase.failed || this == BiliDownloadPhase.cancelled || this == BiliDownloadPhase.done;
}

/// One BiliMusic download task: the song it names, the tier it asked for,
/// and where its transfer stands. The shape the download page's rows read.
final class BiliDownloadTask {
  const BiliDownloadTask({
    required this.id,
    required this.song,
    required this.quality,
    required this.phase,
    this.received = 0,
    this.total = 0,
    this.speed = 0,
    this.error,
    this.fileStem,
  });

  BiliDownloadTask.fromJson(Map<String, Object?> json)
    : this(
        id: json['id'] as String? ?? '',
        song: BiliSong.fromJson(Map<String, Object?>.from(json['song'] as Map? ?? const {})),
        quality: BiliAudioQuality.fromName(json['quality'] as String?),
        phase: switch (json['phase'] as String?) {
          'running' => BiliDownloadPhase.running,
          'paused' => BiliDownloadPhase.paused,
          'failed' => BiliDownloadPhase.failed,
          'cancelled' => BiliDownloadPhase.cancelled,
          'done' => BiliDownloadPhase.done,
          _ => BiliDownloadPhase.queued,
        },
        received: (json['received'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num?)?.toInt() ?? 0,
        // The verdict a failed row carries survives the restart too — the
        // toJson side has always written it.
        error: json['error'] as String?,
        fileStem: json['fileStem'] as String?,
      );

  /// A stable id: the song's own key plus the tier, so re-asking at another
  /// tier is a new task rather than a duplicate.
  final String id;

  final BiliSong song;

  /// The tier the task asks the CDN for.
  final BiliAudioQuality quality;

  final BiliDownloadPhase phase;

  final int received;

  final int total;

  /// Bytes per second, smoothed over the last windows; 0 when unknown.
  final int speed;

  /// What the last attempt failed with; null while it moves or waits.
  final String? error;

  /// The resolved file stem for new tasks; null on legacy rows so files
  /// already downloaded under the old naming rule still match on disk.
  final String? fileStem;

  String get stem => fileStem ?? legacyStem(song);

  /// Where the finished file lives — the module's own folder, one file per
  /// song, named after the song's identity so a re-download replaces it.
  String filePath(String baseDir) =>
      '$baseDir/$stem.${quality == BiliAudioQuality.flac ? 'flac' : 'm4a'}';

  /// Where the sidecar `.lrc` lives — the audio's own stem with the lyric
  /// suffix, the shape the player's local-file lyric lookup asks for.
  String lyricPath(String baseDir) => '$baseDir/$stem.lrc';

  double? get progress => total > 0 ? (received / total).clamp(0.0, 1.0) : null;

  BiliDownloadTask copyWith({
    BiliAudioQuality? quality,
    BiliDownloadPhase? phase,
    int? received,
    int? total,
    int? speed,
    String? error,
    bool clearError = false,
  }) => BiliDownloadTask(
    id: id,
    song: song,
    quality: quality ?? this.quality,
    phase: phase ?? this.phase,
    received: received ?? this.received,
    total: total ?? this.total,
    speed: speed ?? this.speed,
    error: clearError ? null : error ?? this.error,
    fileStem: fileStem,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'song': song.toJson(),
    'quality': quality.name,
    'phase': phase.name,
    'received': received,
    'total': total,
    if (error != null) 'error': error,
    if (fileStem != null) 'fileStem': fileStem,
  };

  static String _clean(String raw, int cap) {
    final cleaned = raw.replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    var capped = cleaned;
    if (capped.length > cap) {
      capped = capped.substring(0, cap);
      final last = capped.codeUnitAt(capped.length - 1);
      if (last >= 0xD800 && last <= 0xDBFF) capped = capped.substring(0, capped.length - 1);
      capped = capped.trim();
    }
    return capped;
  }

  /// The pre-normalization stem format — preserved verbatim so files already
  /// on disk from legacy `cid:0` or old part rows still resolve.
  static String legacyStem(BiliSong song) {
    final base = song.up.trim().isEmpty ? song.title : '${song.up} - ${song.title}';
    final raw = song.partCount > 1 ? '$base P${song.partIndex}' : base;
    final capped = _clean(raw, 120);
    return capped.isEmpty ? song.bvid : capped;
  }

  /// The canonical stem for resolved downloads: the part's own title plus
  /// `bvid` and resolved `cid`, so P1 and P2 never collide and every reader
  /// derives the same stem from the resolved `cid`.
  static String resolvedStem(BiliSong song) {
    final base = song.up.trim().isEmpty ? song.title : '${song.up} - ${song.title}';
    final cleaned = _clean(base, 72);
    final label = cleaned.isEmpty ? 'audio' : cleaned;
    final idPart = song.cid > 0 ? '${song.cid}' : 'p${song.partIndex}';
    return '${label}_${song.bvid}_$idPart';
  }
}

/// The single offline-badge judgment shared by rows, cards, detail and player:
/// a finished task whose normalized song matches [song]. When [song] carries
/// no resolved `cid` yet, only the same part position matches.
bool biliSongOfflineFromTasks(Iterable<BiliDownloadTask> tasks, BiliSong song) {
  for (final task in tasks) {
    if (task.phase != BiliDownloadPhase.done) continue;
    if (biliSongMatches(task.song, song)) return true;
  }
  return false;
}

/// The module's download queue: the transfers, their folder and their
/// persistence, modelled on the vod module's proven streamer — a fresh
/// address per attempt, the part file carried on with a range request, and
/// the row kept in step every quarter second.
///
/// Audio's shape keeps this simpler than video's: one essence per task, no
/// merge, no post-processing — the finished file plays as it is.
@Riverpod(keepAlive: true, name: 'biliMusicDownloadsProvider')
final class BiliMusicDownloadsController extends _$BiliMusicDownloadsController {
  final Map<String, HttpClient> _clients = {};
  final Map<String, Completer<void>> _cancellations = {};
  final Map<String, Future<void>> _workers = {};
  final Map<String, Future<void>> _sinkCloses = {};
  Timer? _persistTimer;

  /// The last list this controller published. The dispose flush writes this,
  /// not `state` — by the time onDispose runs the state getter is already
  /// off-limits, and the write it guarded was swallowing the trailing
  /// change's whole persist.
  List<BiliDownloadTask> _lastSnapshot = const [];

  /// The folder the audio files land in, created on demand.
  String get _baseDir => '${ref.read(appPathsProvider).music.path}${Platform.pathSeparator}bilimusic';

  @override
  List<BiliDownloadTask> build() {
    ref.onDispose(() {
      _persistTimer?.cancel();
      unawaited(_persist());
      _cancellations.keys.toList().forEach(_cancel);
      for (final client in _clients.values) {
        client.close(force: true);
      }
      _clients.clear();
    });
    // A raised concurrency must pull the queued rows it just made room for,
    // not wait for the running worker to finish first.
    ref.listen(biliMusicSettingsProvider.select((s) => s.downloadConcurrent), (_, _) => _pump());
    // Tasks read back as `queued` (a restart restored a `running` row) have
    // no enqueue behind them — without this first kick they would sit there
    // until some unrelated action pumped (the vod pipeline's same rule).
    scheduleMicrotask(_pump);
    return _lastSnapshot = _readTasks();
  }

  /// The task [id] names, or null.
  BiliDownloadTask? taskOf(String id) {
    for (final task in state) {
      if (task.id == id) return task;
    }
    return null;
  }

  /// The finished file [song] plays from, when one is on the disk — matched
  /// first through completed task records by normalized part identity (so a
  /// `cid:0` song finds its resolved part's file), then by canonical and
  /// legacy stems for files whose task records were cleared.
  Future<String?> localPathFor(BiliSong song) async {
    final dir = Directory(_baseDir);
    if (!dir.existsSync()) return null;
    bool usable(String path) {
      try {
        final file = File(path);
        return file.existsSync() && file.lengthSync() > 0;
      } on Object {
        return false;
      }
    }

    for (final task in _lastSnapshot) {
      if (task.phase != BiliDownloadPhase.done) continue;
      final sameBvid = task.song.bvid == song.bvid;
      if (!sameBvid) continue;
      if (!biliSongMatches(task.song, song) && !(song.cid <= 0 && task.song.partIndex == song.partIndex)) {
        continue;
      }
      final path = task.filePath(_baseDir);
      if (usable(path)) return path;
    }

    final stems = <String>{
      if (song.cid > 0) BiliDownloadTask.resolvedStem(song),
      BiliDownloadTask.legacyStem(song),
    };
    for (final stem in stems) {
      for (final suffix in const ['flac', 'm4a']) {
        final path = '${dir.path}${Platform.pathSeparator}$stem.$suffix';
        if (usable(path)) return path;
      }
    }
    return null;
  }

  /// Queues [song] at the settings' download tier; false when the song is
  /// already queued at that tier. Callers holding `cid:0` quick rows should
  /// prefer [enqueueResolved] so stems and keys carry real cids.
  bool enqueue(BiliSong song, {BiliAudioQuality? quality}) {
    final tier = quality ?? ref.read(biliMusicSettingsProvider).downloadQuality;
    final id = '${biliTrackKey(song)}:${tier.name}';
    if (state.any(
      (task) =>
          !task.phase.isTerminal &&
          task.quality == tier &&
          (task.id == id || biliSongMatches(task.song, song)),
    )) {
      return false;
    }
    _publish([
      BiliDownloadTask(
        id: id,
        song: song,
        quality: tier,
        phase: BiliDownloadPhase.queued,
        fileStem: song.cid > 0 ? BiliDownloadTask.resolvedStem(song) : null,
      ),
      ...state.where((task) => task.id != id),
    ]);
    _pump();
    _persistSoon();
    return true;
  }

  /// Queues every song in [songs] that is not queued yet; answers how many
  /// joined. Songs must already carry resolved cids — see [enqueueResolved].
  int enqueueAll(List<BiliSong> songs, {BiliAudioQuality? quality}) {
    var joined = 0;
    for (final song in dedupeBiliSongs(songs)) {
      if (enqueue(song, quality: quality)) joined++;
    }
    return joined;
  }

  /// Resolves every song's archive detail FIRST (real `cid`, part title,
  /// `partCount`, `aid`) and only then enqueues the batch atomically. When
  /// any part cannot be resolved, queues nothing and answers `error` with
  /// the viewer's failure line — never a `cid:0` placeholder, never a fake
  /// success toast.
  Future<({int added, String? error})> enqueueResolved(
    List<BiliSong> songs, {
    BiliAudioQuality? quality,
  }) async {
    if (songs.isEmpty) return (added: 0, error: null);
    final client = ref.read(vodClientProvider);
    final bvids = {for (final song in songs) if (song.bvid.isNotEmpty) song.bvid}.toList();
    final List<VodDetail> details;
    try {
      details = await Future.wait([for (final bvid in bvids) biliLoadDetailCached(client, bvid)]);
    } on Object catch (error) {
      return (added: 0, error: vodFailureText(error));
    }
    if (!ref.mounted) return (added: 0, error: null);
    final byBvid = <String, VodDetail>{for (var i = 0; i < bvids.length; i++) bvids[i]: details[i]};
    final resolved = <BiliSong>[];
    for (final song in songs) {
      final detail = byBvid[song.bvid];
      if (detail == null) continue;
      final canonical = canonicalizeBiliSongWithDetail(song, detail);
      if (canonical.cid <= 0) return (added: 0, error: t.bilimusic.partNoAudioTrack);
      resolved.add(canonical);
    }
    final valid = dedupeBiliSongs(resolved);
    if (valid.isEmpty) return (added: 0, error: t.bilimusic.partNoAudioTrack);
    return (added: enqueueAll(valid, quality: quality), error: null);
  }

  Future<void> pause(String id) => _setPhase(id, BiliDownloadPhase.paused);

  Future<void> resume(String id) async {
    await _setPhase(id, BiliDownloadPhase.queued);
    _pump();
  }

  Future<void> retry(String id) async {
    final task = taskOf(id);
    if (task == null) return;
    _replace(task.copyWith(phase: BiliDownloadPhase.queued, clearError: true));
    _pump();
    _persistSoon();
  }

  /// Fetches every failed task again.
  Future<void> retryFailed() async {
    for (final task in state.where((task) => task.phase == BiliDownloadPhase.failed).toList()) {
      await retry(task.id);
    }
  }

  Future<void> pauseAll() async {
    for (final task in state.where((task) => task.phase == BiliDownloadPhase.running).toList()) {
      await pause(task.id);
    }
  }

  Future<void> resumeAll() async {
    for (final task in state.where((task) => task.phase == BiliDownloadPhase.paused).toList()) {
      await resume(task.id);
    }
  }

  /// Stops a moving transfer where it stands.
  void cancel(String id) {
    _cancel(id);
    final task = taskOf(id);
    if (task != null && !task.phase.isTerminal) {
      _replace(task.copyWith(phase: BiliDownloadPhase.cancelled));
    }
    _persistSoon();
  }

  /// Takes the record out, deleting the file when [deleteFile] says so.
  Future<void> remove(String id, {bool deleteFile = false}) async {
    // Stop the transfer before the delete: on Windows a file whose writer
    // still holds it open cannot be unlinked, and the delete's own catch
    // would swallow that as "gone all the same" — leaving a removed row
    // whose file `localPathFor` keeps finding. The vod sibling takes the
    // same stop → drain → drop order.
    _cancel(id);
    // The row this removal names, taken before the drains: the same
    // song+tier can be re-enqueued while they run (a terminal row re-joins
    // as a fresh queued one), and the re-read below would then name — and
    // the publish drop — the new generation: its record and freshly-started
    // file deleted under a removal that never targeted them (the hongguo
    // twin's token-before-each-destructive-step rule). A swapped or vanished
    // row leaves the removal with nothing of its own to do.
    final captured = taskOf(id);
    if (deleteFile) {
      // The drain is stored by the winding-down run's finally, so the worker
      // has to be waited out first — removing before that would collect the
      // previous generation's drain and leave the freshly stored one
      // unawaited, deleting a part file the writer still holds open.
      await _workers[id]?.catchError((Object _) {});
      await _sinkCloses.remove(id)?.catchError((Object _) {});
      final task = taskOf(id);
      if (task == null || !identical(task, captured)) {
        return;
      }
      {
        final file = File(task.filePath(_baseDir));
        final scratch = File('${file.path}.part');
        final stem = task.stem;
        // The sidecar lyric has no tier in its name: two landed tiers of one
        // song share the one `.lrc`. Only the last record leaving takes it —
        // a sibling tier still downloaded keeps its pair (the settings pane's
        // write-lyric contract), and a running one rewrites it on landing.
        final sidecarKept = state.any(
          (other) =>
              other.id != task.id &&
              other.phase == BiliDownloadPhase.done &&
              other.stem == stem,
        );
        for (final target in [file, scratch, if (!sidecarKept) File(task.lyricPath(_baseDir))]) {
          try {
            if (target.existsSync()) await target.delete();
          } on Object {
            // A file another hand already took is gone all the same.
          }
        }
        // A tier the task fell back from keeps its own part under the same
        // stem: the row only names the tier it ended at, so the siblings are
        // swept here by that shared prefix or they outlive the record that
        // owned them forever.
        try {
          await for (final entry in Directory(_baseDir).list()) {
            if (entry is! File) continue;
            final name = entry.uri.pathSegments.last;
            if (!name.startsWith('$stem.') || !name.endsWith('.part')) continue;
            if (entry.path == scratch.path) continue;
            try {
              await entry.delete();
            } on Object {
              // The same "gone all the same" rule.
            }
          }
        } on Object {
          // A folder that refuses the listing keeps its orphans; the record
          // is gone either way.
        }
      }
    }
    _publish([
      for (final task in state)
        if (task.id != id) task,
    ]);
    _persistSoon();
  }

  /// Forgets every finished record, keeping the files.
  Future<void> clearFinished() async {
    _publish([
      for (final task in state)
        if (task.phase != BiliDownloadPhase.done) task,
    ]);
    _persistSoon();
  }

  Future<void> _setPhase(String id, BiliDownloadPhase phase) async {
    final task = taskOf(id);
    if (task == null) return;
    // The view gates its verbs, but the controller holds the rule: a
    // `paused` stamped on a done row would read as a resumable transfer at
    // full progress, and a `resume` on it would queue a whole re-download
    // over the finished file (the vod sibling's terminal-phase break).
    if (task.phase.isTerminal) return;
    if (phase == BiliDownloadPhase.paused) _cancel(id);
    // A stopped row keeps its last 250 ms window's speed unless it is
    // cleared here — the header's aggregate folds every non-terminal row,
    // so a paused queue would keep quoting the speed it stopped at (the
    // run's own done/failed arms zero it the same way).
    _replace(task.copyWith(phase: phase, speed: 0));
    _persistSoon();
  }

  void _cancel(String id) {
    _cancellations[id]?.complete();
    _cancellations.remove(id);
    _clients.remove(id)?.close(force: true);
    // `_workers[id]` stays: the winding-down run owns its entry until the
    // pump's whenComplete takes it by identity, so a resume cannot start a
    // second worker whose finally would tear the first one's bookkeeping
    // down and strand the row at running (vod_downloads' shape).
  }

  /// Fills the free lanes with queued tasks, oldest first.
  void _pump() {
    if (!ref.mounted) return;
    final lanes = ref.read(biliMusicSettingsProvider).downloadConcurrent;
    final running = state.where((task) => task.phase == BiliDownloadPhase.running).length;
    var free = lanes - running;
    for (final task in state) {
      if (free <= 0) break;
      if (task.phase != BiliDownloadPhase.queued || _workers.containsKey(task.id)) continue;
      free--;
      final worker = _run(task.id);
      _workers[task.id] = worker;
      unawaited(
        worker.catchError((Object _) {}).whenComplete(() {
          if (identical(_workers[task.id], worker)) unawaited(_workers.remove(task.id));
          _pump();
        }),
      );
    }
  }

  /// Runs one task to an end: a fresh address per attempt, the part file
  /// carried on with a range request, the row kept in step every quarter
  /// second. The write mirrors the vod module's streamer, speech and all —
  /// the transfer's failure modes are the CDN's, not audio's.
  Future<void> _run(String id) async {
    final found = taskOf(id);
    if (found == null || found.phase != BiliDownloadPhase.queued) return;
    final cancellation = Completer<void>();
    _cancellations[id] = cancellation;
    var task = found.copyWith(phase: BiliDownloadPhase.running, clearError: true);
    _replace(task);

    HttpClient? client;
    IOSink? sink;
    Timer? watchdog;
    try {
      final (info, served) = await _resolve(found);
      // The row speaks the tier the answer handed over: a fallback download
      // names its file — and its badge — by what it got, not what it asked
      // for, so offline playback's extension inference stays truthful.
      if (served != task.quality) {
        task = task.copyWith(quality: served);
        _replace(task);
      }
      final file = File(task.filePath(_baseDir));
      await Directory(file.parent.path).create(recursive: true);
      final scratch = File('${file.path}.part');
      // A paused run's sink may still be draining its last buffered bytes;
      // measuring or appending before they land interleaves byte ranges and
      // quietly corrupts the part file.
      await _sinkCloses.remove(id)?.catchError((Object _) {});
      final written = scratch.existsSync() ? scratch.lengthSync() : 0;
      // A row kept from the last session can already be as long as the file
      // itself: the close-to-rename seam leaves a whole file behind as the
      // part when a run dies exactly there, and asking past its end is
      // answered 416 for as long as it stays — the row would fail on every
      // retry. The length match is the best verdict a pre-flight check can
      // give, so rename straight to done instead of exchanging any request.
      if (task.total > 0 && written >= task.total) {
        await _delete(file);
        if (_isStopped(id, cancellation)) return;
        await scratch.rename(file.path);
        _replace(task.copyWith(phase: BiliDownloadPhase.done, speed: 0));
        _persistSoon();
        unawaited(_writeSidecarLyric(task));
        return;
      }
      if (_isStopped(id, cancellation)) return;
      client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
      _clients[id] = client;
      // connectionTimeout only covers the dial: a source that accepts the
      // connection and then goes quiet would hold this lane forever, the
      // row stuck running with no error and no retry. The watchdog closes
      // the socket when no byte has moved for a while; the dead body reads
      // as a failure here and the queue's retry takes it from there. This
      // also covers a server that never finishes sending the headers.
      var lastByte = DateTime.now();
      watchdog = Timer.periodic(const Duration(seconds: 15), (_) {
        if (DateTime.now().difference(lastByte) > const Duration(seconds: 60)) {
          client?.close(force: true);
        }
      });
      final request = await client.getUrl(Uri.parse(info.url));
      for (final entry in info.headers.entries) {
        request.headers.set(entry.key, entry.value);
      }
      if (written > 0) request.headers.set('range', 'bytes=$written-');
      final response = await request.close();
      var resume = false;
      if (written > 0 && response.statusCode == 206) {
        resume = true;
      } else if (written > 0 && response.statusCode == 200) {
        await _delete(scratch);
      } else if (written > 0 && response.statusCode == 416) {
        // The part on disk begins past the end of the file this url serves
        // now: the source re-serves under a different length, and every
        // retry would hear 416 while the scratch stays. It carries no body,
        // so the run cannot write from here either — drop the scratch and
        // fail this attempt once, leaving the next one to start from the
        // front (the vod streamer's own turn).
        await response.drain<void>();
        await _delete(scratch);
        throw const HttpException('HTTP 416');
      } else if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      final received = resume ? written : 0;
      // A chunked body reports -1: on a resume that must not read as
      // "written - 1" — a caption over 100 % and a truncation guard that
      // can never fire. Unknown means the early-end check stands down.
      final contentLength = response.contentLength;
      final total = contentLength < 0 ? -1 : (resume ? written + contentLength : contentLength);
      task = task.copyWith(received: received, total: total);
      // The close (and the discarded part above) can outlast a pause or a
      // cancel; republishing `running` here would resurrect a row the
      // viewer already stopped, with no worker left to move it.
      if (_isStopped(id, cancellation)) return;
      _replace(task);

      sink = scratch.openWrite(mode: resume ? FileMode.append : FileMode.write);
      unawaited(sink.done.catchError((Object _) {}));
      var windowBytes = 0;
      var windowStarted = DateTime.now();
      var speed = 0;
      var lastTick = DateTime.now().millisecondsSinceEpoch;
      await for (final chunk in response) {
        if (_isStopped(id, cancellation)) return;
        lastByte = DateTime.now();
        sink.add(chunk);
        task = task.copyWith(received: task.received + chunk.length);
        windowBytes += chunk.length;
        final now = DateTime.now().millisecondsSinceEpoch;
        if (now - lastTick < 250) continue;
        lastTick = now;
        final elapsed = DateTime.now().difference(windowStarted).inMilliseconds;
        if (elapsed > 0) {
          final instant = windowBytes * 1000 ~/ elapsed;
          speed = speed == 0 ? instant : (speed * 2 + instant) ~/ 3;
        }
        windowBytes = 0;
        windowStarted = DateTime.now();
        _replace(task.copyWith(speed: speed));
      }
      await sink.flush();
      await sink.close();
      sink = null;
      if (_isStopped(id, cancellation)) return;
      if (task.total > 0 && task.received < task.total) {
        throw HttpException('transfer ended at ${task.received} of ${task.total} bytes');
      }
      final target = File(task.filePath(_baseDir));
      await _delete(target);
      if (_isStopped(id, cancellation)) return;
      await scratch.rename(target.path);
      _replace(task.copyWith(phase: BiliDownloadPhase.done, speed: 0));
      _persistSoon();
      unawaited(_writeSidecarLyric(task));
    } on Object catch (error) {
      if (_isStopped(id, cancellation)) return;
      final message = error is VodFailure ? error.message : '$error';
      appLog.forCategory('bilimusic.download').warning('download failed', fields: {'id': id, 'error': message});
      _replace(task.copyWith(phase: BiliDownloadPhase.failed, speed: 0, error: message));
      _persistSoon();
    } finally {
      watchdog?.cancel();
      // A local: the field-capture below must not observe the null the
      // finished run assigns after it.
      final open = sink;
      if (open != null) {
        final draining = open.flush().then<void>((_) => open.close()).catchError((Object _) {});
        _sinkCloses[id] = draining;
        unawaited(draining);
      } else {
        // The run finished its own flush; the stored drain needs no wait.
        unawaited(_sinkCloses.remove(id));
      }
      // Identity-guarded: a pause followed by a resume installs the next
      // run's canceller and client while this run is still unwinding, and
      // an unguarded removal here would tear the new run's bookkeeping down
      // and strand its row at running with no worker left. `_workers`
      // belongs to the pump's whenComplete, which removes by identity too.
      if (identical(_cancellations[id], cancellation)) _cancellations.remove(id);
      if (identical(_clients[id], client)) _clients.remove(id)?.close(force: true);
    }
  }

  /// Writes the sidecar `.lrc` the settings pane promises beside a landed
  /// audio file. The download's completion is never this method's to report:
  /// every failure here is a log line, an existing sheet stands, and a song
  /// the sources say nothing about simply lands without one.
  Future<void> _writeSidecarLyric(BiliDownloadTask task) async {
    try {
      if (!ref.mounted) return;
      // The settings pane's switch is this write's contract: off means no
      // sheet, so the ask never leaves (a landed sheet from an earlier on
      // run stays — remove() takes it down with the audio).
      if (!ref.read(biliMusicSettingsProvider).downloadWriteLyric) return;
      final sidecar = File(task.lyricPath(_baseDir));
      if (sidecar.existsSync()) return;
      final text = await _sidecarLyricText(task);
      if (text == null || text.isEmpty) return;
      if (!ref.mounted) return;
      // A re-download of the same song may have raced its own sidecar; the
      // first sheet on disk stands.
      if (sidecar.existsSync()) return;
      await sidecar.writeAsString('$text\n');
    } on Object catch (error) {
      // The audio is done and named done; a lyric that could not be asked
      // for or written speaks here and nowhere else.
      appLog
          .forCategory('bilimusic.download')
          .warning('the sidecar lyric failed', fields: {'id': task.id, 'error': '$error'});
    }
  }

  /// The lyric text for [task]: the archive's own subtitle sheet first — the
  /// same picker and the same asks the player's sheet runs, down to the part
  /// resolution a list-born song needs — and the LRCLIB sheet second, taken
  /// as the platform wrote it.
  Future<String?> _sidecarLyricText(BiliDownloadTask task) async {
    final client = ref.read(vodClientProvider);
    try {
      var cid = task.song.cid;
      if (cid <= 0) {
        final detail = await client.detail(task.song.bvid).timeout(_kBiliFetchTimeout);
        cid = detail.parts.isEmpty ? 0 : detail.parts.first.cid;
      }
      if (cid > 0) {
        final extra = await client.playerExtra(bvid: task.song.bvid, cid: cid).timeout(_kBiliFetchTimeout);
        final tracks = extra.subtitles;
        if (tracks.isNotEmpty) {
          final track = biliPickSubtitleTrack(tracks, ref.read(biliMusicSettingsProvider).subtitlePreference);
          final lines = await client.subtitleLines(track.url).timeout(_kBiliFetchTimeout);
          final sheet = StringBuffer();
          for (final line in lines) {
            final words = line.text.trim();
            if (words.isEmpty) continue;
            sheet.writeln('${_lrcStamp(line.start)}$words');
          }
          final written = sheet.toString().trim();
          if (written.isNotEmpty) return written;
        }
      }
    } on Object {
      // The archive said nothing usable; the lookup is next.
    }
    final http = ref.read(networkFactoryProvider).create(profile: ClientProfile.api);
    try {
      final lookup = LyricLookup(http);
      final query = LyricQuery.fromVideoTitle(task.song.title, uploader: task.song.up.isEmpty ? null : task.song.up);
      final lyric = await lookup
          .search(query, duration: task.song.durationMs > 0 ? Duration(milliseconds: task.song.durationMs) : null)
          .timeout(_kBiliFetchTimeout);
      final raw = lyric?.lyric.trim() ?? '';
      return raw.isEmpty ? null : raw;
    } finally {
      // The lookup is one ask and done; its transport is nobody's to keep
      // (every finished download here leaked a client before this — the
      // playback lookup's same close).
      http.close();
    }
  }

  /// Resolves the task's audio address: the DASH ladder at the task's tier,
  /// falling back down the ladder when the session lacks the tier it asked
  /// for — the shared picker, so the player and the downloads agree. The
  /// second answer is the tier the track actually carries, which names the
  /// file: AAC bytes under a `.flac` name would read as FLAC offline too.
  Future<(VodPlayInfo, BiliAudioQuality)> _resolve(BiliDownloadTask task) async {
    final client = ref.read(vodClientProvider);
    final info = await client.playPart(bvid: task.song.bvid, cid: task.song.cid).timeout(_kBiliFetchTimeout);
    final audio = task.quality.pickFrom(info);
    if (audio == null) {
      // The same words the player shows for the same answer (playback's
      // resolve), so a failed row and a failed play speak alike.
      throw VodFailure(t.bilimusic.partNoAudioTrack);
    }
    return (
      VodPlayInfo(
        url: audio.url,
        headers: info.headers,
        format: audio.id == BiliAudioQuality.flac.dashId ? 'flac' : 'm4s',
      ),
      audio.tierOfDash(),
    );
  }

  bool _isStopped(String id, Completer<void> cancellation) =>
      !identical(_cancellations[id], cancellation) || cancellation.isCompleted;

  void _replace(BiliDownloadTask next) {
    _publish([
      for (final task in _lastSnapshot)
        if (task.id == next.id) next else task,
    ]);
  }

  /// Publishes through the snapshot mirror so every write stays visible to
  /// the dispose flush even after the container is gone.
  void _publish(List<BiliDownloadTask> tasks) {
    _lastSnapshot = tasks;
    if (!ref.mounted) return;
    state = tasks;
  }

  void _persistSoon() {
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 500), () => unawaited(_persist()));
  }

  Future<void> _persist() async {
    try {
      await StoragePrefs.setString(
        kBiliMusicDownloadsKey,
        jsonEncode([for (final task in _lastSnapshot) task.toJson()]),
      );
    } on Object catch (error) {
      // A preference; a closed store loses it — but the queue is the
      // viewer's download history, so the loss at least speaks (the vod
      // queue's persist keeps the same line).
      appLog
          .forCategory('bilimusic.downloads')
          .warning('the download queue failed to persist', fields: {'error': '$error'});
    }
  }

  List<BiliDownloadTask> _readTasks() {
    final String? raw;
    try {
      raw = StoragePrefs.getString(kBiliMusicDownloadsKey);
    } on Object {
      // A store that never came up (the boot's best-effort contract) reads
      // as an empty queue, not a dead provider build (the settings
      // controller's same gate).
      return const [];
    }
    if (raw == null || raw.isEmpty) return const [];
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on Object {
      return const [];
    }
    if (decoded is! List) return const [];
    // One corrupt record drops itself, not the whole queue: rows here carry
    // finished files' records, so a single mis-typed field must not read as
    // a wiped library.
    final tasks = <BiliDownloadTask>[];
    for (final entry in decoded) {
      if (entry is! Map) continue;
      try {
        final task = BiliDownloadTask.fromJson(Map<String, Object?>.from(entry));
        // A restart puts the moving work back in the waiting line: the part
        // files are still there, and the retry's fresh address carries on.
        tasks.add(
          task.copyWith(
            phase: task.phase == BiliDownloadPhase.running ? BiliDownloadPhase.queued : task.phase,
            speed: 0,
          ),
        );
      } on Object {
        // The row is skipped.
      }
    }
    // A restore cannot outgrow the queue the module can actually serve: a
    // bloated document (an older writer, a hand-edited backup) must not pin
    // the list and memory under it (the playback queue's restore cap is the
    // same rule). The session's own list stays uncapped.
    return tasks.take(kBiliMusicDownloadsRestoreCap).toList(growable: false);
  }
}

/// Deletes [file], answering whether it went.
Future<bool> _delete(File file) async {
  try {
    if (file.existsSync()) await file.delete();
    return true;
  } on FileSystemException {
    return false;
  }
}

/// The `[mm:ss.cs]` stamp an LRC line opens with — hundredths, the shape
/// LRCLIB's own sheets carry.
String _lrcStamp(Duration at) {
  final total = at.inMilliseconds.clamp(0, 359999999);
  final minutes = total ~/ 60000;
  final seconds = (total % 60000) ~/ 1000;
  final hundredths = (total % 1000) ~/ 10;
  return '[${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}.${hundredths.toString().padLeft(2, '0')}]';
}
