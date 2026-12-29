import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_net/live_net.dart';
import 'package:live_storage/live_storage.dart';
import 'package:live_vod/live_vod.dart';
import 'package:media_core/media_core.dart';
import 'package:media_core_mpv_audio/media_core_mpv_audio.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/eq/bilimusic_eq.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_detail_cache.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/settings/bilimusic_settings.dart';
import 'package:pure_live/modules/music/playback/eq/config/music_eq_config.dart';
import 'package:pure_live/modules/music/playback/eq/dsp/music_eq_engine_effects.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart'
    show MusicPlayerController, MusicPlayerControllerProvider, musicPlayerProvider;
import 'package:pure_live/modules/vod/browse/vod_controller.dart';
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bilimusic_playback.g.dart';

/// One lyric line the player page highlights: when it starts, when it leaves
/// and the words.
typedef BiliLyricLine = VodSubtitleLine;

/// How far a resume may sit from a take's end before a fresh play starts
/// over rather than resuming a song that was already done.
const Duration _kResumeTail = Duration(seconds: 8);

/// The read bound for every network ask on the open and lyric paths: the
/// shared vod client applies no transport default, so an answer that never
/// comes would hold the open's loading face — and the completed event's
/// auto-next chain — forever (the huya playback ladder's 15s mirror).
const Duration _kBiliFetchTimeout = Duration(seconds: 15);

const String _kPlayModeKey = 'bilimusic.playMode.v1';

/// The stored queue: the songs, where the walk stood, and how far the song
/// had run — the state a restart resumes silently.
const String _kQueueKey = 'bilimusic.queue.v1';

/// The loudness the last run left: the slider's place and the mute, one
/// write per settled gesture — a launch that lost the volume every start
/// was a preference silently dropped on all four platforms (the play mode
/// key's same naming; the music module persists its own the same way).
const String _kVolumeKey = 'bilimusic.volume.v1';

/// The restore-only ceiling on a read-back queue: corruption guards trim, not
/// the session's own queue, which stays uncapped.
const int kBiliQueueRestoreCap = 500;

/// Playback progression mode matching BiliMusic-Desktop's PlaybackModeButton.
enum BiliPlayMode {
  sequential,
  repeatAll,
  repeatOne,
  shuffle;

  BiliPlayMode get next => switch (this) {
    BiliPlayMode.sequential => BiliPlayMode.repeatAll,
    BiliPlayMode.repeatAll => BiliPlayMode.repeatOne,
    BiliPlayMode.repeatOne => BiliPlayMode.shuffle,
    BiliPlayMode.shuffle => BiliPlayMode.sequential,
  };

  static BiliPlayMode fromName(String? raw) {
    for (final mode in values) {
      if (mode.name == raw) return mode;
    }
    return BiliPlayMode.repeatAll;
  }
}

/// One-shot handoff from the shell's inline search bar into BiliMusicPage.
@Riverpod(keepAlive: true, name: 'biliMusicSearchHandoffProvider')
final class BiliMusicSearchHandoffController extends _$BiliMusicSearchHandoffController {
  @override
  String? build() => null;

  void hand(String word) {
    final clean = word.trim();
    if (clean.isEmpty) return;
    state = clean;
  }

  /// Takes the word (null when none was handed) — the search view consumes
  /// it on arrival, when its own listener never saw the change happen.
  String? take() {
    final word = state;
    state = null;
    return word;
  }
}

/// The player's visible state: the song, its queue, the transport's own
/// figures, the tier it asked for against the tier it got, and the lyric
/// sheet the page scrolls — with the sheet's own source, so a LRCLIB fall-
/// back says it is one.
final class BiliMusicPlayback {
  const BiliMusicPlayback({
    this.song,
    this.queue = const [],
    this.index = -1,
    this.mode = BiliPlayMode.repeatAll,
    this.playing = false,
    this.loading = false,
    this.error,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.volume = 1,
    this.muted = false,
    this.rate = 1,
    this.preservesPitch = true,
    this.quality = BiliAudioQuality.auto,
    this.servedQuality,
    this.offline = false,
    this.lyrics = const [],
    this.lyricName = '',
    this.lyricSource = BiliLyricSource.none,
    this.lyricsLoading = false,
    this.subtitleTracks = const [],
    this.selectedSubtitleUrl,
    this.subtitleEnabled = true,
    this.needsLoginForSubtitles = false,
    this.chapters = const [],
    this.availableQualities = const [],
    this.sleepRemaining,
    this.pauseAfterCurrent = false,
  });

  final BiliSong? song;

  /// The queue the current song was played from; auto-next walks it.
  final List<BiliSong> queue;

  /// The current song's place in [queue]; -1 when nothing plays.
  final int index;

  /// Queue progression mode (sequential, repeatAll, repeatOne, shuffle).
  final BiliPlayMode mode;

  final bool playing;
  final bool loading;

  /// What the last open failed with; null is silence, not success.
  final String? error;

  final Duration position;
  final Duration duration;
  final double volume;
  final bool muted;

  /// The speed the transport runs at, 0.5–2.0.
  final double rate;

  /// Whether a changed speed keeps the pitch (mpv's audio-pitch-correction).
  final bool preservesPitch;

  /// The tier the module asks for — the preference, not the promise.
  final BiliAudioQuality quality;

  /// The tier the answer actually served; null until one opens.
  final BiliAudioQuality? servedQuality;

  /// Whether the song on air plays from a downloaded file.
  final bool offline;

  /// The lyric sheet, in time order; empty when no sheet was found.
  final List<BiliLyricLine> lyrics;

  /// The sheet's own name (`AI字幕`, or the lookup's song title).
  final String lyricName;

  /// Where the sheet came from, so the page can say so.
  final BiliLyricSource lyricSource;

  /// True while a subtitle track or LRCLIB lookup is in flight — the stage
  /// shows a spinner rather than flashing "暂无歌词" before the answer lands.
  final bool lyricsLoading;

  /// All subtitle tracks `playerExtra` offered for the part, kept so the
  /// listener can switch tracks by hand after the first automatic pick.
  final List<VodSubtitleTrack> subtitleTracks;

  /// The `url` of the Bilibili subtitle track currently shown, or null when
  /// lyrics came from LRCLIB, are off, or are not loaded yet.
  final String? selectedSubtitleUrl;

  /// Whether Bilibili subtitle tracks may be used (`false` in pure-LRCLIB or
  /// lyrics-off mode).
  final bool subtitleEnabled;

  /// The station's `need_login_subtitle` verdict for a guest.
  final bool needsLoginForSubtitles;

  /// Marked chapters of the current part (`VodPlayerExtra.chapters`).
  final List<VodChapter> chapters;

  /// Audio tiers the current part's play answer actually carried, plus
  /// `auto` at the head. Empty before the first answer lands.
  final List<BiliAudioQuality> availableQualities;

  /// What remains of the armed sleep timer; null when none is armed.
  final Duration? sleepRemaining;

  /// Whether the transport stops after the song on air ends.
  final bool pauseAfterCurrent;

  /// The line [position] is inside, or -1. Lines with an open/zero end
  /// (`end <= start`) close at the next line's start.
  int lyricIndexAt(Duration position) {
    for (var i = 0; i < lyrics.length; i++) {
      final start = lyrics[i].start;
      var end = lyrics[i].end;
      if (end <= start) {
        end = i + 1 < lyrics.length && lyrics[i + 1].start > start
            ? lyrics[i + 1].start
            : (duration > start ? duration : start + const Duration(seconds: 6));
      }
      if (position >= start && position < end) return i;
    }
    return -1;
  }

  /// The currently singing subtitle line, or null when silent / no sheet.
  String? get activeLyricText {
    final i = lyricIndexAt(position);
    if (i < 0) return null;
    final text = lyrics[i].text.trim();
    return text.isEmpty ? null : text;
  }

  /// Whether stepping forward has a target in the current [mode].
  bool get canStepNext {
    if (queue.isEmpty || index < 0) return false;
    // Both repeat modes wrap at any queue length: one song looping under
    // repeatAll must step and repeat through the completed branch's own
    // wrap (the shuffle branch's length guard stays — its tail stands).
    if (mode == BiliPlayMode.repeatOne || mode == BiliPlayMode.repeatAll) return true;
    if (queue.length > 1 && mode != BiliPlayMode.sequential) return true;
    return index + 1 < queue.length;
  }

  /// Whether stepping backward has a target in the current [mode].
  bool get canStepPrevious {
    if (queue.isEmpty || index < 0) return false;
    // The wrap pair of canStepNext: previous()'s tail rule replays the one
    // song under both repeat modes the same way.
    if (mode == BiliPlayMode.repeatOne || mode == BiliPlayMode.repeatAll) return true;
    if (queue.length > 1 && mode != BiliPlayMode.sequential) return true;
    return index > 0;
  }

  BiliMusicPlayback copyWith({
    BiliSong? song,
    List<BiliSong>? queue,
    int? index,
    BiliPlayMode? mode,
    bool? playing,
    bool? loading,
    String? error,
    Duration? position,
    Duration? duration,
    double? volume,
    bool? muted,
    double? rate,
    bool? preservesPitch,
    BiliAudioQuality? quality,
    BiliAudioQuality? servedQuality,
    bool? offline,
    List<BiliLyricLine>? lyrics,
    String? lyricName,
    BiliLyricSource? lyricSource,
    bool? lyricsLoading,
    List<VodSubtitleTrack>? subtitleTracks,
    String? selectedSubtitleUrl,
    bool? subtitleEnabled,
    bool? needsLoginForSubtitles,
    List<VodChapter>? chapters,
    List<BiliAudioQuality>? availableQualities,
    Duration? sleepRemaining,
    bool? pauseAfterCurrent,
    bool clearSong = false,
    bool clearError = false,
    bool clearServed = false,
    bool clearSleep = false,
    bool clearSelectedSubtitle = false,
  }) => BiliMusicPlayback(
    song: clearSong ? null : song ?? this.song,
    queue: queue ?? this.queue,
    index: index ?? this.index,
    mode: mode ?? this.mode,
    playing: playing ?? this.playing,
    loading: loading ?? this.loading,
    error: clearError ? null : error ?? this.error,
    position: position ?? this.position,
    duration: duration ?? this.duration,
    volume: volume ?? this.volume,
    muted: muted ?? this.muted,
    rate: rate ?? this.rate,
    preservesPitch: preservesPitch ?? this.preservesPitch,
    quality: quality ?? this.quality,
    servedQuality: clearServed ? null : servedQuality ?? this.servedQuality,
    offline: offline ?? this.offline,
    lyrics: lyrics ?? this.lyrics,
    lyricName: lyricName ?? this.lyricName,
    lyricSource: lyricSource ?? this.lyricSource,
    lyricsLoading: lyricsLoading ?? this.lyricsLoading,
    subtitleTracks: subtitleTracks ?? this.subtitleTracks,
    selectedSubtitleUrl: clearSelectedSubtitle ? null : selectedSubtitleUrl ?? this.selectedSubtitleUrl,
    subtitleEnabled: subtitleEnabled ?? this.subtitleEnabled,
    needsLoginForSubtitles: needsLoginForSubtitles ?? this.needsLoginForSubtitles,
    chapters: chapters ?? this.chapters,
    availableQualities: availableQualities ?? this.availableQualities,
    sleepRemaining: clearSleep ? null : sleepRemaining ?? this.sleepRemaining,
    pauseAfterCurrent: pauseAfterCurrent ?? this.pauseAfterCurrent,
  );
}

/// Which audio engine BiliMusic's shell bottom bar (`BiliMusicNowPlayingBar`)
/// is currently bound to: this module's Bilibili engine or the LX local-file
/// engine used by the local music page.
enum BiliMusicBackend { bili, lxLocal }

/// Per-window backend arbiter. Both engines use `AudioOwnerKind.music` on the
/// global `audioArbiterProvider`, which therefore never pauses one for the
/// other — this controller explicitly pauses whichever engine did NOT start
/// last and keeps `BiliMusicNowPlayingBar` bound to the live one.
@Riverpod(
  keepAlive: true,
  name: 'biliMusicActiveBackendProvider',
  dependencies: [MusicPlayerController, BiliMusicPlaybackController],
)
final class BiliMusicActiveBackendController extends _$BiliMusicActiveBackendController {
  bool _syncQueued = false;
  bool _switching = false;

  @override
  BiliMusicBackend build() {
    ref.listen(musicPlayerProvider.select((s) => (s.track, s.playing)), (_, _) => _scheduleSync());
    ref.listen(biliMusicPlaybackProvider.select((s) => (s.song?.key, s.playing, s.loading)), (_, _) => _scheduleSync());
    final lx = ref.read(musicPlayerProvider);
    return lx.playing && lx.track != null ? BiliMusicBackend.lxLocal : BiliMusicBackend.bili;
  }

  void _scheduleSync() {
    if (_syncQueued) return;
    _syncQueued = true;
    scheduleMicrotask(() {
      _syncQueued = false;
      if (!ref.mounted || _switching) return;
      final lx = ref.read(musicPlayerProvider);
      final bili = ref.read(biliMusicPlaybackProvider);
      final lxPlaying = lx.playing && lx.track != null;
      if (lxPlaying && !bili.loading && !bili.playing) {
        if (state != BiliMusicBackend.lxLocal) state = BiliMusicBackend.lxLocal;
      } else if (bili.playing) {
        _switching = true;
        try {
          if (state != BiliMusicBackend.bili) state = BiliMusicBackend.bili;
          if (lxPlaying) unawaited(ref.read(musicPlayerProvider.notifier).pause());
        } finally {
          _switching = false;
        }
      } else if (lxPlaying) {
        _switching = true;
        try {
          if (state != BiliMusicBackend.lxLocal) state = BiliMusicBackend.lxLocal;
          if (bili.playing) unawaited(ref.read(biliMusicPlaybackProvider.notifier).pause());
        } finally {
          _switching = false;
        }
      }
    });
  }

  /// A Bilibili song is starting (or resuming): switch the bar to B站 and
  /// pause the LX local engine if it was sounding.
  void useBili() {
    _switching = true;
    try {
      if (state != BiliMusicBackend.bili) state = BiliMusicBackend.bili;
      if (ref.read(musicPlayerProvider).playing) {
        unawaited(ref.read(musicPlayerProvider.notifier).pause());
      }
    } finally {
      _switching = false;
    }
  }

  /// A local file is starting on the LX engine: switch the bar to LX local and
  /// pause B站's engine so only one source makes sound.
  void useLocal() {
    _switching = true;
    try {
      if (state != BiliMusicBackend.lxLocal) state = BiliMusicBackend.lxLocal;
      if (ref.read(biliMusicPlaybackProvider).playing) {
        unawaited(ref.read(biliMusicPlaybackProvider.notifier).pause());
      }
    } finally {
      _switching = false;
    }
  }
}

/// Drives the BiliMusic engine: one kernel handle over an audio stream, a
/// queue that walks itself without repeating in shuffle, the sound-effect
/// chain (this module's own, or the Music module's when 跟随 is on), the
/// quality ladder the settings name, the speed and its pitch rule, the
/// sleep timer, and the lyric sheet — the archive's subtitles, LRCLIB
/// behind them — plus the offline rule: a downloaded file plays before the
/// network is asked.
@Riverpod(keepAlive: true, name: 'biliMusicPlaybackProvider', dependencies: [playerKernel])
final class BiliMusicPlaybackController extends _$BiliMusicPlaybackController {
  PlayerHandle? _handle;
  PlayerId? _playerId;
  StreamSubscription<PlayerTransportState>? _transport;
  StreamSubscription<PlayerAdapterEvent>? _events;
  AudioOwner? _soundOwner;
  int _generation = 0;

  /// The generation the currently open source belongs to. The handle is
  /// reused across songs, so `adapterEvents`' only identity check cannot
  /// tell an outgoing song's `completed` from the current one's — a song
  /// switch bumps `_generation`, and a completion from the old open must
  /// stand down until the new open re-arms this (the vod page's
  /// `_openedGeneration` rule).
  int _openGeneration = -1;
  final Random _random = Random();

  // -- Shuffle: a permutation the walk advances, not dice per step ----------
  /// The queue positions in the order shuffle plays them; empty unless the
  /// mode is shuffle.
  List<int> _shuffle = const <int>[];

  /// Where the walk stands inside [_shuffle]; -1 while it does not apply.
  int _shufflePos = -1;

  // -- Preferences an open that raced the first state left behind -----------
  bool _eqPending = true;
  Timer? _eqDebounce;
  bool _pitchCorrectionPending = false;
  bool _ratePending = false;

  // -- Sleep timer ----------------------------------------------------------
  Timer? _sleepTicker;
  DateTime? _sleepEndsAt;

  // -- Queue persistence ----------------------------------------------------
  Timer? _queueSave;

  // -- Lyric & subtitle session selection -----------------------------------
  String? _manualSubtitleUrl;
  bool _userDisabledSubtitles = false;
  int _lyricGen = 0;

  /// The playback the last scheduled persist saw. The teardown flush writes
  /// this, not `state` — by the time onDispose runs the state getter is
  /// already off-limits (the downloads controller's same mirror), and a bare
  /// cancel of the debounced write would drop the trailing change's whole
  /// persist: a seek or an auto-next inside the 500 ms window would restore
  /// an older place on the next cold start.
  BiliMusicPlayback? _lastQueueSnapshot;

  // -- Volume persistence ---------------------------------------------------
  /// The volume write trails the gesture: the engine hears every step at
  /// once, and the store lands one write when it settles — a slider or a
  /// wheel answers per tick, and a preference write per tick is housekeeping
  /// a tick must not carry (the music module's own 300 ms rule).
  Timer? _volumeSave;

  /// The write the pending timer carries, for the teardown flush — `state`
  /// is off-limits there (the queue snapshot's same mirror).
  ({double volume, bool muted})? _pendingVolume;

  /// The loudness key's cross-window re-hydration: a backup restore or a
  /// second window's slider must land here instead of being stamped back
  /// over by this side's next persist (the settings/eq/library controllers'
  /// same watch layer — dedupe against the last doc this side saw, debounce
  /// the store's echo, and re-read only when the doc is not one's own).
  StreamSubscription<Set<String>>? _volumeWatch;
  Timer? _volumeRehydrate;
  String? _volumeRawSeen;

  /// How far apart the transport's own progress writes sit: a kill mid-song
  /// resumes where listening stopped, not where the queue was last touched.
  /// While playing the store takes a beat at most every ten seconds; a pause
  /// writes at once (the music module's own progress rule).
  static const Duration _progressPersistInterval = Duration(seconds: 10);
  DateTime _lastProgressPersist = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  BiliMusicPlayback build() {
    final arbiter = ref.read(audioArbiterProvider.notifier);
    final kernel = ref.read(playerKernelProvider);
    ref.onDispose(() {
      unawaited(_volumeWatch?.cancel() ?? Future<void>.value());
      _volumeRehydrate?.cancel();
      unawaited(
        _teardown(
          releaseSound: (owner) => unawaited(
            Future.microtask(() {
              try {
                arbiter.release(owner);
              } on Object {
                // Container already closed.
              }
            }),
          ),
          releasePlayer: kernel.release,
        ),
      );
    });
    final settings = ref.read(biliMusicSettingsProvider);
    // Watch both EQ sources; apply whichever the 跟随 setting currently picks.
    ref
      ..listen<MusicEqConfig>(biliMusicEqProvider, (_, eq) {
        if (!ref.read(biliMusicSettingsProvider).followMusicEq) _applyEq(eq);
      })
      ..listen<MusicEqConfig>(musicEqProvider, (_, eq) {
        if (ref.read(biliMusicSettingsProvider).followMusicEq) _applyEq(eq);
      })
      ..listen<bool>(biliMusicSettingsProvider.select((value) => value.followMusicEq), (_, _) => _applyEq(_eqInForce()))
      ..listen<BiliAudioQuality>(biliMusicSettingsProvider.select((value) => value.audioQuality), (_, quality) {
        if (state.quality != quality) state = state.copyWith(quality: quality);
      });
    // The play mode read rides in the same boot contract as the queue's: a
    // store that is not up yet must cost this line, not the provider build
    // the whole module page hangs from (the download queue's closed-store
    // fallback; the mode defaults to repeatAll, fromName's own fallthrough).
    var savedMode = BiliPlayMode.repeatAll;
    try {
      savedMode = BiliPlayMode.fromName(StoragePrefs.getString(_kPlayModeKey));
    } on Object {
      // The default mode stands.
    }
    // The loudness rides the same boot contract: a store that is not up yet
    // costs this line, not the provider build (the play mode read's same
    // guard). A document that does not parse reads as the defaults, and a
    // field past its range clamps back into it.
    var savedVolume = 1.0;
    var savedMuted = false;
    try {
      final raw = StoragePrefs.getString(_kVolumeKey);
      _volumeRawSeen = raw;
      final parsed = _volumeFromDoc(raw);
      if (parsed != null) {
        savedVolume = parsed.volume;
        savedMuted = parsed.muted;
      }
    } on Object {
      // The defaults stand.
    }
    // The loudness key's watch mirror: an external write re-hydrates the
    // bar instead of waiting to be stamped over by the next drag's persist
    // (the settings controller's same shape — key gate, debounced re-read,
    // seen-doc dedupe, closed-store silence).
    try {
      _volumeWatch = StoragePrefs.watch().listen(
        (keys) {
          if (!keys.contains(_kVolumeKey)) return;
          _volumeRehydrate?.cancel();
          _volumeRehydrate = Timer(const Duration(milliseconds: 800), () {
            if (!ref.mounted) return;
            String? raw;
            try {
              raw = StoragePrefs.getString(_kVolumeKey);
            } on Object {
              // A store that closed mid-session keeps the bar where it is;
              // nothing was re-read, so there is nothing to re-apply.
              return;
            }
            if (raw == _volumeRawSeen) return;
            _volumeRawSeen = raw;
            final parsed = _volumeFromDoc(raw);
            if (parsed != null) {
              state = state.copyWith(volume: parsed.volume, muted: parsed.muted);
            }
          });
        },
        onError: (Object _) {
          // A watch stream that dies leaves the bar on its last read; the
          // next drag writes through either way.
        },
      );
    } on Object {
      // No store, no mirror: the boot read above stands.
    }
    if (settings.queueRestore) {
      final restored = _restoredQueue(savedMode);
      if (restored != null) {
        if (savedMode == BiliPlayMode.shuffle) _initShuffleFor(restored.queue.length, restored.index);
        return restored.copyWith(volume: savedVolume, muted: savedMuted);
      }
    }
    return BiliMusicPlayback(mode: savedMode, quality: settings.audioQuality, volume: savedVolume, muted: savedMuted);
  }

  /// The queue the last run left, read back silently — the song named, its
  /// place kept, nothing sounding. The shuffle walk is rebuilt, not stored:
  /// a restart reshuffles the same queue.
  BiliMusicPlayback? _restoredQueue(BiliPlayMode mode) {
    try {
      final raw = StoragePrefs.getString(_kQueueKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final json = Map<String, Object?>.from(decoded);
      // One corrupt row drops itself, not the whole queue: a mis-typed song
      // field must not read as "no queue", or the next persist would stamp
      // that emptiness over the queue still on disk (the download queue's
      // `_readTasks` rule). The cap is a restore-only ceiling — the queue
      // itself is uncapped in session — so a bloated document cannot pin
      // the player under it.
      final songs = BiliSong.rowsOf(json['songs']).take(kBiliQueueRestoreCap).toList();
      if (songs.isEmpty) return null;
      final storedIndex = json['index'];
      final storedPosition = json['positionMs'];
      final index =
          (storedIndex is int
                  ? storedIndex
                  : storedIndex is num && storedIndex.isFinite
                  ? storedIndex.toInt()
                  : 0)
              .clamp(0, songs.length - 1);
      final positionMs =
          (storedPosition is int
                  ? storedPosition
                  : storedPosition is num && storedPosition.isFinite
                  ? storedPosition.toInt()
                  : 0)
              .clamp(0, 1 << 30);
      return BiliMusicPlayback(
        song: songs[index],
        queue: songs,
        index: index,
        mode: mode,
        quality: ref.read(biliMusicSettingsProvider).audioQuality,
        position: Duration(milliseconds: positionMs),
        // The stored song length rides into the clock and the slider: a bad
        // row value reads as zero-length, not as a negative or astronomically
        // long clock (the position's own restore clamp, same ceiling).
        duration: Duration(milliseconds: songs[index].durationMs.clamp(0, 1 << 30)),
      );
    } on Object {
      return null;
    }
  }

  /// The loudness document's one reader — boot and watch re-hydration share
  /// it, so a field past its range clamps the same way on both paths.
  ({double volume, bool muted})? _volumeFromDoc(String? raw) {
    if (raw == null) return null;
    final separator = raw.indexOf(':');
    if (separator <= 0) return null;
    final volume = double.tryParse(raw.substring(0, separator));
    if (volume == null) return null;
    return (volume: volume.clamp(0.0, 1.0), muted: raw.substring(separator + 1) == '1');
  }

  /// Persists the loudness debounced — a settled gesture lands one write,
  /// and the mute rides beside the slider's place (the queue save's same
  /// shape; the play mode write's same closed-store contract).
  void _persistVolumeSoon() {
    _pendingVolume = (volume: state.volume, muted: state.muted);
    _volumeSave?.cancel();
    _volumeSave = Timer(const Duration(milliseconds: 300), () {
      _volumeSave = null;
      unawaited(_persistVolume());
    });
  }

  Future<void> _persistVolume() async {
    final write = _pendingVolume;
    if (write == null) return;
    final doc = '${write.volume}:${write.muted ? 1 : 0}';
    try {
      await StoragePrefs.setString(_kVolumeKey, doc);
      // The mirror follows the write: this side's own echo must not read
      // back as an external slider (the settings controller's same seen-doc
      // rule).
      _volumeRawSeen = doc;
    } on Object catch (error) {
      // A closed store loses the write, not the session's state — and the
      // loss speaks (the queue persist's same line).
      appLog.forCategory('bilimusic.playback').warning('the volume failed to persist', fields: {'error': '$error'});
    }
  }

  /// Persists the queue debounced — every mutation lands one write, not one
  /// per row.
  void _persistQueueSoon() {
    _lastQueueSnapshot = state;
    _queueSave?.cancel();
    _queueSave = Timer(const Duration(milliseconds: 500), () {
      _queueSave = null;
      unawaited(_persistQueue());
    });
  }

  Future<void> _persistQueue() async {
    try {
      final playback = _lastQueueSnapshot ?? state;
      if (playback.queue.isEmpty) {
        await StoragePrefs.setString(_kQueueKey, '');
        return;
      }
      await StoragePrefs.setString(
        _kQueueKey,
        jsonEncode(<String, Object?>{
          'songs': [for (final song in playback.queue) song.toJson()],
          'index': playback.index,
          'positionMs': playback.position.inMilliseconds,
          // The play mode is NOT here: it persists under its own key and the
          // restore reads that one — a second source in this document would
          // only invite a reader to trust a value nobody maintains.
        }),
      );
    } on Object catch (error) {
      // A closed store loses the write, not the session's state — but the
      // queue is the viewer's listening place, so the loss at least speaks
      // (the download queue's persist keeps the same line).
      appLog.forCategory('bilimusic.playback').warning('the queue failed to persist', fields: {'error': '$error'});
    }
  }

  /// The queue positions in play order: list order, or the shuffle the walk
  /// follows, so a queue view's 已播放/接下来播放 split reads the truth in
  /// both modes.
  List<int> playOrder() {
    final playback = state;
    if (playback.mode != BiliPlayMode.shuffle || _shuffle.isEmpty || _shuffle.length != playback.queue.length) {
      return List<int>.generate(playback.queue.length, (index) => index);
    }
    return List<int>.unmodifiable(_shuffle);
  }

  /// Sets the playback progression mode directly. Entering shuffle rebuilds
  /// the permutation with the song on air at its head — so a mode step never
  /// immediately replays the current song.
  void setMode(BiliPlayMode mode) {
    if (state.mode == mode) return;
    state = state.copyWith(mode: mode);
    _syncShuffle();
    // Same contract as _persistQueue: a closed store loses the write, and
    // the loss speaks the same way.
    unawaited(
      StoragePrefs.setString(_kPlayModeKey, mode.name).catchError((Object error) {
        appLog
            .forCategory('bilimusic.playback')
            .warning('the play mode failed to persist', fields: {'error': '$error'});
        return false;
      }),
    );
    _persistQueueSoon();
  }

  /// Cycles through sequential → repeatAll → repeatOne → shuffle.
  void cycleMode() => setMode(state.mode.next);

  void _initShuffleFor(int length, int currentIndex) {
    if (length <= 0) {
      _shuffle = const <int>[];
      _shufflePos = -1;
      return;
    }
    final order = List<int>.generate(length, (index) => index);
    if (currentIndex >= 0 && currentIndex < length) {
      final rest = [...order]
        ..removeAt(currentIndex)
        ..shuffle(_random);
      _shuffle = [currentIndex, ...rest];
      _shufflePos = 0;
    } else {
      order.shuffle(_random);
      _shuffle = order;
      _shufflePos = -1;
    }
  }

  void _syncShuffle() {
    final playback = state;
    if (playback.mode != BiliPlayMode.shuffle || playback.queue.isEmpty) {
      _shuffle = const <int>[];
      _shufflePos = -1;
      return;
    }
    _initShuffleFor(playback.queue.length, playback.index);
  }

  /// Plays [song], optionally inside [queue] at [index]. A replay of the
  /// song already open on the engine just toggles the transport unless
  /// [forceReload] is true — a restored queue's song has no engine yet, so
  /// its first tap opens instead of pausing. [resumeAt] is where this one
  /// open starts; it travels with the open rather than sitting on the
  /// controller, so a failed open can never hand its point to the next
  /// song.
  Future<void> play(
    BiliSong song, {
    List<BiliSong>? queue,
    int? index,
    bool forceReload = false,
    Duration resumeAt = Duration.zero,
  }) async {
    final current = state.song;
    if (!forceReload &&
        _handle != null &&
        current != null &&
        current.key == song.key &&
        !state.loading &&
        state.error == null) {
      await toggle();
      return;
    }
    ref.read(biliMusicActiveBackendProvider.notifier).useBili();
    final streamChanged = current?.bvid != song.bvid || current?.cid != song.cid;
    if (streamChanged) {
      _manualSubtitleUrl = null;
      _userDisabledSubtitles = false;
      _lyricGen++;
    }
    final baseQueue =
        queue ?? (state.queue.any((entry) => biliSongMatches(entry, song)) ? state.queue : <BiliSong>[song]);
    final playIndex = index ?? baseQueue.indexWhere((entry) => biliSongMatches(entry, song));
    final resolvedIndex = playIndex < 0 ? 0 : playIndex.clamp(0, baseQueue.length - 1);
    final playQueue = [
      for (var i = 0; i < baseQueue.length; i++)
        if (i == resolvedIndex)
          mergeBiliSong(baseQueue[i], song)
        else if (biliSongMatches(baseQueue[i], song))
          mergeBiliSong(baseQueue[i], song)
        else
          baseQueue[i],
    ];
    final effectiveSong = playQueue[resolvedIndex];
    _generation++;
    final generation = _generation;
    final settings = ref.read(biliMusicSettingsProvider);
    state = BiliMusicPlayback(
      song: effectiveSong,
      queue: playQueue,
      index: resolvedIndex,
      mode: state.mode,
      loading: true,
      volume: state.volume,
      muted: state.muted,
      rate: state.rate,
      preservesPitch: state.preservesPitch,
      quality: state.quality,
      lyrics: streamChanged ? const [] : state.lyrics,
      lyricName: streamChanged ? '' : state.lyricName,
      lyricSource: streamChanged ? BiliLyricSource.none : state.lyricSource,
      lyricsLoading: streamChanged && settings.autoLoadLyrics,
      subtitleTracks: streamChanged ? const [] : state.subtitleTracks,
      selectedSubtitleUrl: streamChanged ? null : state.selectedSubtitleUrl,
      subtitleEnabled: streamChanged || state.subtitleEnabled,
      chapters: streamChanged ? const [] : state.chapters,
      availableQualities: streamChanged ? const [] : state.availableQualities,
      sleepRemaining: state.sleepRemaining,
      pauseAfterCurrent: state.pauseAfterCurrent,
    );
    if (state.mode == BiliPlayMode.shuffle) {
      // A step of the walk — next/previous landed here — rides the standing
      // permutation: its cursor just moved to this song, and rebuilding the
      // order would throw the history behind it away (previous would roll a
      // fresh tail instead of backtracking, and no-repeats would unravel).
      // A queue the standing order cannot name — a fresh one, a length
      // change it missed — is what reshuffles.
      if (_shuffle.length == playQueue.length && resolvedIndex >= 0 && resolvedIndex < _shuffle.length) {
        final at = _shuffle.indexOf(resolvedIndex);
        _shufflePos = at < 0 ? 0 : at;
      } else {
        _syncShuffle();
      }
    }
    _persistQueueSoon();
    await _open(effectiveSong, generation, resumeAt: resumeAt, reloadLyrics: streamChanged || state.lyrics.isEmpty);
  }

  /// Plays a whole list from its head — a playlist's or a search page's
  /// 播放全部.
  Future<void> playAll(List<BiliSong> songs) async {
    if (songs.isEmpty) return;
    await play(songs.first, queue: songs, index: 0, forceReload: true);
  }

  /// Plays the queue entry at [index] — a queue row's tap.
  Future<void> playAt(int index) async {
    if (index < 0 || index >= state.queue.length) return;
    await play(state.queue[index], queue: state.queue, index: index, forceReload: true);
  }

  /// Puts [songs] right after the song on air — 下一首播放. When the queue is
  /// empty, plays the first and queues the rest. In shuffle the songs are
  /// spliced right after the walk's cursor, so the promise holds in every
  /// mode: the next step lands on them first.
  Future<void> playNext(List<BiliSong> songs) async {
    if (songs.isEmpty) return;
    if (state.queue.isEmpty) {
      await playAll(songs);
      return;
    }
    final nextQueue = [...state.queue];
    final fresh = <BiliSong>[];
    for (final song in songs) {
      if (nextQueue.any((entry) => biliSongMatches(entry, song))) continue;
      nextQueue.add(song);
      fresh.add(song);
    }
    if (fresh.isEmpty) return;
    final at = (state.index + 1).clamp(0, state.queue.length);
    final queue = [...state.queue]..insertAll(at, fresh);
    if (state.mode == BiliPlayMode.shuffle && _shuffle.isNotEmpty) {
      final spliced = [
        for (final position in _shuffle)
          if (position >= at) position + fresh.length else position,
      ];
      final insertPos = (_shufflePos + 1).clamp(0, spliced.length);
      spliced.insertAll(insertPos, [for (var i = 0; i < fresh.length; i++) at + i]);
      _shuffle = spliced;
    }
    state = state.copyWith(queue: queue);
    _persistQueueSoon();
  }

  /// Moves an existing queue entry at [index] to sit right after the playing
  /// track — the queue row's own 下一首播放 verb. Answers whether the queue
  /// actually changed: a row that already sits next moves nothing, and the
  /// caller's toast must not claim it did. In shuffle the moved slot is
  /// spliced right after the walk's cursor — [move] rebuilds the permutation
  /// from scratch, which would send the next step somewhere random and drop
  /// the promise the verb makes.
  Future<bool> playNextFromQueue(int index) async {
    final playing = state.index;
    if (playing < 0 || index < 0 || index >= state.queue.length || index == playing) return false;
    final target = (index < playing ? playing : playing + 1).clamp(0, state.queue.length - 1);
    if (target == index) return false;
    await move(index, target);
    if (state.mode == BiliPlayMode.shuffle && _shuffle.isNotEmpty) {
      final slot = _shuffle.indexOf(target);
      if (slot >= 0 && slot != _shufflePos + 1) {
        final value = _shuffle.removeAt(slot);
        // The cursor slides with a removal ahead of it; the insert below
        // then lands the song straight after it, like [playNext]'s splice.
        if (slot <= _shufflePos) _shufflePos--;
        _shuffle.insert(_shufflePos + 1, value);
      }
    }
    return true;
  }

  /// Adds [songs] to the queue's tail, answering how many actually joined:
  /// a song the queue already holds is a silent skip, and the caller's toast
  /// counts what landed, not what was asked (the video actions' rule, the
  /// playNextFromQueue bool's plural).
  Future<int> enqueue(List<BiliSong> songs) async {
    if (songs.isEmpty) return 0;
    final seen = <BiliSong>[...state.queue];
    final fresh = <BiliSong>[];
    for (final song in dedupeBiliSongs(songs)) {
      if (seen.any((entry) => biliSongMatches(entry, song))) continue;
      seen.add(song);
      fresh.add(song);
    }
    if (fresh.isEmpty) return 0;
    final oldLen = state.queue.length;
    if (state.mode == BiliPlayMode.shuffle && _shuffle.length == oldLen && oldLen > 0) {
      final added = [for (var i = 0; i < fresh.length; i++) oldLen + i]..shuffle(_random);
      _shuffle = [..._shuffle, ...added];
    }
    state = state.copyWith(queue: [...state.queue, ...fresh]);
    _persistQueueSoon();
    return fresh.length;
  }

  /// Takes the queue entry at [index] out. The song on air keeps playing;
  /// above the cursor the positions shift and at the tail the cursor steps
  /// back — the engine's own removeAt rule.
  Future<void> removeAt(int index) async {
    final queue = state.queue;
    if (index < 0 || index >= queue.length) return;
    final removingCurrent = index == state.index;
    final nextQueue = [...queue]..removeAt(index);
    if (nextQueue.isEmpty) {
      await clearQueue();
      return;
    }
    if (removingCurrent) {
      final nextIndex = index >= nextQueue.length ? nextQueue.length - 1 : index;
      // The row on air left the queue with its deletion: the walk advances
      // to whatever took its place — the shared audio controller's own
      // removeAt rule, what a delete on the current row expects — instead
      // of renaming the state while the old audio keeps running (its end
      // would then report a song that never played, and the next step would
      // skip it unheard).
      state = state.copyWith(queue: nextQueue, index: nextIndex, song: nextQueue[nextIndex]);
      // The walk's permutation must shrink with the queue here too — the
      // other branch does; skipping it drops the no-repeat history on the
      // floor and the next play rolls a fresh table.
      _adjustShuffleForRemove(index);
      _persistQueueSoon();
      await playAt(nextIndex);
      return;
    }
    state = state.copyWith(queue: nextQueue, index: index < state.index ? state.index - 1 : state.index);
    _adjustShuffleForRemove(index);
    _persistQueueSoon();
  }

  /// Removes every entry in [indices] in one pass, highest first so the
  /// positions below stay valid while the walk runs.
  Future<void> removeIndices(Iterable<int> indices) async {
    final ordered = indices.where((i) => i >= 0 && i < state.queue.length).toSet().toList()
      ..sort((a, b) => b.compareTo(a));
    if (ordered.isEmpty) return;
    for (final i in ordered) {
      await removeAt(i);
    }
  }

  void _adjustShuffleForRemove(int index) {
    if (_shuffle.isEmpty) return;
    final spliced = <int>[];
    for (final position in _shuffle) {
      if (position == index) continue;
      spliced.add(position > index ? position - 1 : position);
    }
    _shuffle = spliced;
    _shufflePos = spliced.indexOf(state.index);
  }

  /// Moves a queue entry; the song on air keeps playing wherever it lands.
  Future<void> move(int from, int to) async {
    final queue = state.queue;
    if (from < 0 || to < 0 || from >= queue.length || to >= queue.length || from == to) return;
    final playingKey = state.song?.key;
    final next = [...queue];
    final song = next.removeAt(from);
    next.insert(to, song);
    state = state.copyWith(
      queue: next,
      index: playingKey == null ? -1 : next.indexWhere((entry) => entry.key == playingKey),
    );
    // In shuffle the walk's permutation travels with the rows it names:
    // remapping every entry through the move keeps the visit order — and
    // the played history behind the cursor — intact, where rebuilding the
    // table would declare every already-played song unplayed again (the
    // same throwaway play()'s own note warns about). Without a table —
    // sequential mode, or one already out of step — the rebuild is the
    // no-op or the fresh draw it always was.
    if (_shuffle.isNotEmpty && _shuffle.length == next.length) {
      int moved(int position) {
        if (position == from) return to;
        if (from < to) return position > from && position <= to ? position - 1 : position;
        return position >= to && position < from ? position + 1 : position;
      }

      _shuffle = [for (final position in _shuffle) moved(position)];
      _shufflePos = _shuffle.indexOf(state.index);
    } else {
      _syncShuffle();
    }
    _persistQueueSoon();
  }

  /// Empties the queue and stops.
  Future<void> clearQueue() async {
    _generation++;
    final handle = _handle;
    if (handle != null) await _safeEngine(handle.pause());
    _releaseSound();
    _shuffle = const <int>[];
    _shufflePos = -1;
    state = state.copyWith(
      queue: const [],
      index: -1,
      clearSong: true,
      playing: false,
      loading: false,
      position: Duration.zero,
      duration: Duration.zero,
      clearError: true,
      clearServed: true,
      offline: false,
      lyrics: const [],
      lyricName: '',
      lyricSource: BiliLyricSource.none,
      lyricsLoading: false,
      subtitleTracks: const [],
      chapters: const [],
      needsLoginForSubtitles: false,
      availableQualities: const [],
      subtitleEnabled: true,
      clearSelectedSubtitle: true,
    );
    _lyricGen++;
    _manualSubtitleUrl = null;
    _userDisabledSubtitles = false;
    // The mirror wins the persist — a snapshot taken while the queue still
    // had rows would be written back over the clear and the whole queue
    // would walk in again at the next cold start. The pending debounce is
    // cancelled with it: its own persist would read the same stale mirror.
    _queueSave?.cancel();
    _queueSave = null;
    _lastQueueSnapshot = null;
    unawaited(_persistQueue());
  }

  /// Shelves the queue as a named playlist in the module's own library;
  /// answers how many songs joined, or -1 when the shelf refused the name.
  Future<int> saveQueueAsPlaylist(String name) async {
    final clean = name.trim();
    if (clean.isEmpty || state.queue.isEmpty) return -1;
    final library = ref.read(biliMusicLibraryProvider.notifier);
    final id = library.createPlaylist(clean);
    if (id == null) return -1;
    return library.addSongs(id, state.queue);
  }

  /// Walks to the queue's next song respecting [BiliMusicPlayback.mode]. In
  /// shuffle the walk follows the permutation — a queue some hundreds long
  /// plays without a repeat until it is spent, then reshuffles with the
  /// current song held out of the first draw.
  Future<void> next() async {
    final queue = state.queue;
    if (queue.isEmpty || state.index < 0) return;
    if (state.mode == BiliPlayMode.shuffle && queue.length > 1) {
      if (_shuffle.isEmpty || _shuffle.length != queue.length) _syncShuffle();
      if (_shufflePos + 1 < _shuffle.length) {
        _shufflePos++;
        await playAt(_shuffle[_shufflePos]);
        return;
      }
      final rest = [
        for (var i = 0; i < queue.length; i++)
          if (i != state.index) i,
      ]..shuffle(_random);
      _shuffle = [state.index, ...rest];
      _shufflePos = 1;
      await playAt(_shuffle[_shufflePos]);
      return;
    }
    // A manual step at the tail wraps repeatOne like repeatAll — the step
    // button reads enabled, so it must move — while a track's own end
    // repeats through the completed branch, not here.
    final targetIndex = state.index + 1 < queue.length
        ? state.index + 1
        : state.mode == BiliPlayMode.repeatAll || state.mode == BiliPlayMode.repeatOne
        ? 0
        : -1;
    if (targetIndex < 0) {
      state = state.copyWith(playing: false, position: state.duration);
      return;
    }
    await play(queue[targetIndex], queue: queue, index: targetIndex, forceReload: true);
  }

  /// Walks to the queue's previous song. In shuffle the walk steps back
  /// through the permutation — real history backtracking, not a new roll.
  Future<void> previous() async {
    final queue = state.queue;
    if (queue.isEmpty || state.index < 0) return;
    if (state.mode == BiliPlayMode.shuffle && queue.length > 1) {
      if (_shuffle.isEmpty || _shuffle.length != queue.length) _syncShuffle();
      if (_shufflePos > 0) {
        _shufflePos--;
        await playAt(_shuffle[_shufflePos]);
        return;
      }
      // Wrapping past the permutation's head: the cursor has to ride along,
      // or the next step would walk from the head again and skip the tail
      // this jump just landed on.
      _shufflePos = _shuffle.length - 1;
      await playAt(_shuffle.last);
      return;
    }
    final targetIndex = state.index > 0
        ? state.index - 1
        : state.mode == BiliPlayMode.repeatAll || state.mode == BiliPlayMode.repeatOne
        ? queue.length - 1
        : -1;
    if (targetIndex < 0) {
      // The sequential head stands, like the tail does: `canStepPrevious`
      // keeps the buttons disabled there, and a forced reload of the song
      // already playing — the tray menu's ungated call — must not sneak a
      // replay in under a verb the UI refuses. repeatOne stays out of this
      // stand — its step button reads enabled, so like next()'s tail it
      // wraps instead of stalling on a pause the engine never obeyed.
      state = state.copyWith(playing: false, position: Duration.zero);
      return;
    }
    await play(queue[targetIndex], queue: queue, index: targetIndex, forceReload: true);
  }

  /// Plays the song a recent row names from its own resume point, inside the
  /// recent list as the queue so auto-next walks the history.
  Future<void> playResumed(BiliSong song, {required int positionMs, required List<BiliSong> queue, int? index}) {
    final settings = ref.read(biliMusicSettingsProvider);
    // A song whose length nobody recorded cannot prove it played to its end,
    // so its remembered position is what it resumes from rather than a
    // tail test that always answers "at the end".
    final nearEnd = song.durationMs > 0 && positionMs >= song.durationMs - _kResumeTail.inMilliseconds;
    final resumeAt = !settings.resumePlayback || nearEnd ? Duration.zero : Duration(milliseconds: positionMs);
    return play(song, queue: queue, index: index, forceReload: true, resumeAt: resumeAt);
  }

  /// Toggles the transport. A restored queue's song has no engine behind it
  /// yet — its first tap opens at the remembered position instead. An open
  /// that failed leaves the previous song's engine behind; resuming that
  /// would play the old source under the new song's name, so the tap reopens
  /// the current song — the same answer the facts row's retry gives.
  Future<void> toggle() async {
    final song = state.song;
    if (song == null || state.loading) return;
    final handle = _handle;
    if (handle == null || state.error != null) {
      await play(song, queue: state.queue, index: state.index, forceReload: true, resumeAt: state.position);
      return;
    }
    if (state.playing) {
      await _safeEngine(handle.pause());
    } else {
      ref.read(biliMusicActiveBackendProvider.notifier).useBili();
      await _safeEngine(handle.play());
    }
  }

  /// Stops the sound where it stands, nothing more. Also cancels an open
  /// still in flight so a song paused mid-load never starts sounding seconds
  /// later when its stream lands.
  Future<void> pause() async {
    if (!state.playing && !state.loading) return;
    if (state.loading) {
      _generation++;
      _openGeneration = -1;
      _lyricGen++;
    }
    final handle = _handle;
    if (handle != null) await _safeEngine(handle.pause());
    state = state.copyWith(playing: false, loading: false, lyricsLoading: false);
    _persistQueueSoon();
  }

  /// A transport verb on the live engine. A handle mid-teardown refuses or
  /// throws when the call lands after its release began; the UI calls these
  /// verbs unawaited, so a failure would die in the zone unheard — swallowed
  /// here, the way [setRate]'s own guard and the music module's `_safeEngine`
  /// carry theirs.
  Future<void> _safeEngine(Future<void> verb) async {
    try {
      await verb;
    } on Object {
      // The state keeps the transport's last word; the next tick or the
      // next verb re-syncs it.
    }
  }

  /// Moves the transport to [at].
  Future<void> seek(Duration at) async {
    final clamped = state.duration > Duration.zero
        ? (at < Duration.zero
              ? Duration.zero
              : at > state.duration
              ? state.duration
              : at)
        : (at < Duration.zero ? Duration.zero : at);
    state = state.copyWith(position: clamped);
    final handle = _handle;
    if (handle != null) await _safeEngine(handle.seek(clamped));
    _persistQueueSoon();
  }

  /// Sets the loudness; the open carries it in its config.
  Future<void> setVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    state = state.copyWith(volume: clamped, muted: clamped <= 0 && state.muted);
    _persistVolumeSoon();
    final handle = _handle;
    if (handle != null) await _safeEngine(handle.setVolume(state.muted ? 0 : clamped));
  }

  /// Mutes or unmutes without forgetting the slider's place.
  Future<void> setMuted({required bool muted}) async {
    state = state.copyWith(muted: muted);
    _persistVolumeSoon();
    final handle = _handle;
    if (handle != null) await _safeEngine(handle.setVolume(muted ? 0 : state.volume));
  }

  /// Sets the speed; the handle applies it on the live instance, and the
  /// pitch rule rides along. A choice made before the first open waits for
  /// the handle like the rest.
  Future<void> setRate(double rate) async {
    final clamped = rate.clamp(0.5, 2.0);
    state = state.copyWith(rate: clamped);
    final handle = _handle;
    if (handle == null) {
      _ratePending = true;
      return;
    }
    unawaited(handle.setRate(clamped).catchError((Object _) {}));
  }

  /// Sets whether a changed speed keeps the pitch — mpv's
  /// audio-pitch-correction: on, a changed speed stretches time and keeps
  /// the pitch; off, it behaves like a tape deck.
  Future<void> setPreservesPitch({required bool value}) async {
    state = state.copyWith(preservesPitch: value);
    final engine = _engineAdapter?.player;
    if (engine == null) {
      _pitchCorrectionPending = true;
      return;
    }
    unawaited(engine.setPitchCorrection(value).catchError((Object _) {}));
  }

  /// Asks for [quality] AND re-opens the current stream at once so the change
  /// is audible immediately: keeps the current position and play/pause state,
  /// seeks back after open, and keeps the loaded lyric sheet in place. An
  /// offline file on disk has a fixed bitrate, so only the preference moves.
  Future<void> setQuality(BiliAudioQuality quality) async {
    state = state.copyWith(quality: quality);
    ref.read(biliMusicSettingsProvider.notifier).setAudioQuality(quality);
    final song = state.song;
    if (song == null || state.loading || state.offline) return;
    final resumeAt = state.position;
    final wasPlaying = state.playing;
    ref.read(biliMusicActiveBackendProvider.notifier).useBili();
    _generation++;
    final generation = _generation;
    _openGeneration = -1;
    state = state.copyWith(loading: true, playing: false, clearError: true);
    await _open(song, generation, resumeAt: resumeAt, autoPlay: wasPlaying, reloadLyrics: false);
  }

  /// Starts, replaces or clears the sleep timer.
  void setSleepTimer(Duration? duration) {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    _sleepEndsAt = null;
    if (duration == null) {
      state = state.copyWith(clearSleep: true, pauseAfterCurrent: false);
      return;
    }
    _sleepEndsAt = DateTime.now().add(duration);
    state = state.copyWith(sleepRemaining: duration, pauseAfterCurrent: false);
    _sleepTicker = Timer.periodic(const Duration(seconds: 1), (_) => _tickSleep());
  }

  /// Pauses when the current song ends — one-shot, and replaces a timed
  /// sleep timer.
  void setPauseAfterCurrentTrack({required bool enabled}) {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    _sleepEndsAt = null;
    state = state.copyWith(clearSleep: true, pauseAfterCurrent: enabled);
  }

  void _tickSleep() {
    final endsAt = _sleepEndsAt;
    if (endsAt == null) return;
    final remaining = endsAt.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      _sleepTicker?.cancel();
      _sleepTicker = null;
      _sleepEndsAt = null;
      final sleeping = _handle;
      if (sleeping != null) unawaited(_safeEngine(sleeping.pause()));
      state = state.copyWith(playing: false, clearSleep: true);
      return;
    }
    state = state.copyWith(sleepRemaining: remaining);
  }

  /// The mpv_audio engine behind the current handle, when there is one —
  /// the effect chain and the pitch rule are the engine's own.
  MpvAudioPlayerAdapter? get _engineAdapter {
    final adapter = _handle?.adapter;
    return adapter is MpvAudioPlayerAdapter ? adapter : null;
  }

  /// Sends the sound-effect chain to the engine — the module's own stored
  /// configuration, or the Music module's under 跟随. The chain applies on
  /// the live instance; a song never restarts to take it.
  void _applyEq(MusicEqConfig eq) {
    final engine = _engineAdapter?.player;
    if (engine == null) {
      _eqPending = true;
      return;
    }
    // A drag arrives as a burst of states; only the settled one reaches the
    // engine, so the filter chain is not rebuilt per pixel.
    _eqDebounce?.cancel();
    _eqDebounce = Timer(const Duration(milliseconds: 250), () {
      final live = _engineAdapter?.player;
      if (live == null) return;
      unawaited(
        live
            .setAudioEffects(musicEqAudioEffects(eq))
            .then<void>((_) async {
              // The preamp rides the engine's native gain, zeroed when the
              // chain is off — a bypass must lift the lift too.
              await live.setVolumeGain(eq.enabled ? eq.preampDb : 0);
            })
            .catchError((Object _) {}),
      );
      // The pitch node is the engine's first-class control, not a filter.
      unawaited(live.setPitch(musicEqPitchRate(eq)).catchError((Object _) {}));
    });
  }

  /// Opens [song]: a downloaded file first (the offline rule — no traffic,
  /// no expiring address), then a real audio stream (DASH audio track by
  /// default, or a muxed audio-bearing answer when 优先 DASH is off, falling
  /// back to DASH audio rather than ever playing a picture-only m4s).
  Future<void> _open(
    BiliSong song,
    int generation, {
    required Duration resumeAt,
    bool autoPlay = true,
    bool reloadLyrics = true,
  }) async {
    var current = song;
    final settings = ref.read(biliMusicSettingsProvider);
    final client = ref.read(vodClientProvider);

    // Resolve `cid:0` queue neighbours to their real part cid first so the
    // queue, recent record, heart and download stem all share one identity.
    if (current.cid <= 0) {
      try {
        final detail = await biliLoadDetailCached(client, current.bvid).timeout(_kBiliFetchTimeout);
        if (generation != _generation) return;
        final canonical = canonicalizeBiliSongWithDetail(current, detail);
        if (canonical.cid > 0) {
          current = mergeBiliSong(canonical, current);
          final nextQueue = <BiliSong>[];
          for (final entry in state.queue) {
            nextQueue.add(biliSongMatches(entry, current) ? mergeBiliSong(entry, current) : entry);
          }
          state = state.copyWith(song: current, queue: nextQueue);
          _persistQueueSoon();
        }
      } on Object {
        // The play endpoint still tries its own first-cid lookup below and
        // reports its own failure honestly if the archive cannot be read.
      }
    }
    if (generation != _generation) return;

    if (settings.offlineFirst) {
      try {
        final local = await ref.read(biliMusicDownloadsProvider.notifier).localPathFor(current);
        if (local != null && generation == _generation) {
          var offlineTier = local.toLowerCase().endsWith('.flac') ? BiliAudioQuality.flac : settings.downloadQuality;
          for (final task in ref.read(biliMusicDownloadsProvider)) {
            if (task.phase == BiliDownloadPhase.done && biliSongMatches(task.song, current)) {
              offlineTier = task.quality;
              break;
            }
          }
          await _openUri(
            song: current,
            uri: Uri.file(local),
            headers: const {},
            generation: generation,
            served: offlineTier,
            offline: true,
            resumeAt: resumeAt,
            autoPlay: autoPlay,
            reloadLyrics: reloadLyrics,
            availableQualities: [offlineTier],
          );
          return;
        }
      } on Object {
        // The disk said no; the network is next.
      }
    }
    if (generation != _generation) return;

    var url = '';
    var headers = const <String, String>{};
    BiliAudioQuality? served;
    var available = const <BiliAudioQuality>[];

    if (!settings.preferDashAudio) {
      // Muxed mode (preferDashAudio off): ask dash:false so the server answers
      // a muxed file with sound — never a picture-only video stream.
      try {
        final muxed = await client
            .playPart(bvid: current.bvid, cid: current.cid, dash: false)
            .timeout(_kBiliFetchTimeout);
        if (generation != _generation) return;
        final hasMuxedAudio =
            muxed.url.isNotEmpty &&
            !muxed.silent &&
            !(muxed.format == 'm4s' && muxed.audios.isEmpty && muxed.flac == null && muxed.dolby == null);
        if (hasMuxedAudio) {
          url = muxed.url;
          headers = muxed.headers;
          served = settings.audioQuality == BiliAudioQuality.auto ? BiliAudioQuality.k132 : settings.audioQuality;
          available = const [BiliAudioQuality.k192, BiliAudioQuality.k132, BiliAudioQuality.k64];
        }
      } on Object {
        // Muxed door refused: fall through to DASH audio, never to video m4s.
      }
    }

    if (url.isEmpty) {
      try {
        final info = await client.playPart(bvid: current.bvid, cid: current.cid).timeout(_kBiliFetchTimeout);
        if (generation != _generation) return;
        available = _availableTiersOf(info);
        final picked = settings.audioQuality.pickFrom(info);
        final pickedUrl = picked?.url ?? '';
        if (pickedUrl.isEmpty) {
          state = state.copyWith(
            loading: false,
            playing: false,
            error: t.bilimusic.partNoAudioTrack,
            availableQualities: available,
            clearServed: true,
          );
          return;
        }
        url = pickedUrl;
        headers = info.headers;
        served = picked!.tierOfDash();
      } on Object catch (error) {
        if (generation != _generation) return;
        state = state.copyWith(loading: false, playing: false, error: _messageOf(error), clearServed: true);
        return;
      }
    }

    if (generation != _generation) return;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme.isEmpty) {
      state = state.copyWith(loading: false, playing: false, error: t.bilimusic.audioUrlMissing, clearServed: true);
      return;
    }
    await _openUri(
      song: current,
      uri: uri,
      headers: headers,
      generation: generation,
      served: served ?? settings.audioQuality,
      offline: false,
      resumeAt: resumeAt,
      autoPlay: autoPlay,
      reloadLyrics: reloadLyrics,
      availableQualities: available.isEmpty ? const [BiliAudioQuality.auto] : available,
    );
  }

  List<BiliAudioQuality> _availableTiersOf(VodPlayInfo info) {
    final tiers = <BiliAudioQuality>[BiliAudioQuality.auto];
    if (info.dolby != null) tiers.add(BiliAudioQuality.dolby);
    if (info.flac != null) tiers.add(BiliAudioQuality.flac);
    const standardOrder = [BiliAudioQuality.k192, BiliAudioQuality.k132, BiliAudioQuality.k64];
    for (final tier in standardOrder) {
      final id = tier.dashId;
      if (id != null && info.audios.any((audio) => audio.id == id)) tiers.add(tier);
    }
    // Non-standard DASH audio ids still name real tracks: include their read-back tier.
    for (final audio in info.audios) {
      final tier = audio.tierOfDash();
      if (tier != BiliAudioQuality.auto && !tiers.contains(tier)) tiers.add(tier);
    }
    if (tiers.length == 1 && info.bestAudio != null) {
      tiers.add(info.bestAudio!.tierOfDash());
    }
    return tiers;
  }

  /// Names the tier the answer served: the picked track's own audio id read
  /// back through the ladder — the honesty rule the quality pill reads.
  Future<void> _openUri({
    required BiliSong song,
    required Uri uri,
    required Map<String, String> headers,
    required int generation,
    required BiliAudioQuality served,
    required bool offline,
    required Duration resumeAt,
    bool autoPlay = true,
    bool reloadLyrics = true,
    List<BiliAudioQuality>? availableQualities,
  }) async {
    if (uri.scheme.isEmpty) {
      state = state.copyWith(loading: false, error: t.bilimusic.audioUrlMissing);
      return;
    }
    final kernel = ref.read(playerKernelProvider);
    final existing = _handle;
    final PlayerHandle handle;
    try {
      handle =
          existing ??
          await kernel.create(
            config: PlayerConfig(name: 'bilimusic', volume: state.muted ? 0 : state.volume),
            preferredBackend: kMpvAudioBackendId,
          );
    } on Object catch (error) {
      if (generation != _generation) return;
      state = state.copyWith(loading: false, error: _messageOf(error));
      return;
    }
    if (generation != _generation) {
      // The handle this open created belongs to a superseded ask: release it
      // guarded — a kernel dying with its window must not reach the zone as
      // an unhandled async error (the teardown's own release wraps the same
      // call).
      if (existing == null) {
        unawaited(kernel.release(handle.id).catchError((Object _) {}));
      }
      return;
    }
    _playerId = handle.id;
    _handle = handle;
    _bind(handle);
    _holdSound();
    final resume = resumeAt;
    try {
      await handle.open(
        PlayerSource.of(
          id: SourceId('bilimusic:${song.bvid}:${song.cid}:${DateTime.now().microsecondsSinceEpoch}'),
          uri: uri,
          type: uri.scheme == 'file' ? SourceType.file : SourceType.remote,
          protocol: SourceProtocol.fromScheme(uri.scheme),
          format: SourceFormat.fromUri(uri),
          headers: headers.isEmpty ? null : SourceHeaders(headers),
          title: song.displayTitle,
        ),
        autoPlay: autoPlay,
      );
      if (generation != _generation) return;
      // From here the handle's completion events speak for this song; the
      // switch window's stale ones stay silent until the next open re-arms.
      _openGeneration = generation;
      state = state.copyWith(
        loading: false,
        playing: autoPlay,
        clearError: true,
        servedQuality: served,
        offline: offline,
        availableQualities: availableQualities ?? state.availableQualities,
      );
      var stamped = true;
      if (resume > Duration.zero) {
        try {
          await handle.seek(resume);
        } on Object {
          // A failed seek is not a failed open — the source is already on
          // air (or paused at its head), and the error banner stays down.
          stamped = false;
        }
        if (generation != _generation) return;
        if (stamped) state = state.copyWith(position: resume);
      }
      if (!autoPlay) {
        await _safeEngine(handle.pause());
        if (generation != _generation) return;
        state = state.copyWith(playing: false, loading: false);
      }
      ref.read(biliMusicLibraryProvider.notifier).recordPlay(song, positionMs: stamped ? resume.inMilliseconds : 0);
    } on Object catch (error) {
      if (generation != _generation) return;
      state = state.copyWith(loading: false, error: _messageOf(error));
      return;
    }
    // The pending preferences an open that raced the first state left
    // behind — the chain, the speed and the pitch rule ride now that an
    // engine exists.
    if (_eqPending) {
      _eqPending = false;
      _applyEq(_eqInForce());
    }
    if (_ratePending || state.rate != 1) {
      _ratePending = false;
      unawaited(handle.setRate(state.rate).catchError((Object _) {}));
    }
    if (_pitchCorrectionPending || !state.preservesPitch) {
      _pitchCorrectionPending = false;
      final engine = _engineAdapter?.player;
      if (engine != null) {
        unawaited(engine.setPitchCorrection(state.preservesPitch).catchError((Object _) {}));
      }
    }
    if (reloadLyrics) {
      unawaited(_loadLyrics(ref.read(vodClientProvider), song, generation));
    } else if (state.lyricsLoading) {
      state = state.copyWith(lyricsLoading: false);
    }
  }

  /// The configuration the chain should speak: the module's own, or the
  /// Music module's under 跟随.
  MusicEqConfig _eqInForce() =>
      ref.read(biliMusicSettingsProvider).followMusicEq ? ref.read(musicEqProvider) : ref.read(biliMusicEqProvider);

  /// Reads the part's extras (chapters, all subtitle tracks, guest gate) and
  /// then its lyric sheet: a manually chosen B站 track first, else the
  /// preference's B站 track when enabled, then LRCLIB when allowed. Every
  /// exit clears `lyricsLoading` for its own generation, and never touches a
  /// newer song's or newer manual choice's state.
  Future<void> _loadLyrics(BilibiliVodClient client, BiliSong song, int generation, {bool forceLrclib = false}) async {
    final lyricGen = ++_lyricGen;
    bool alive() => ref.mounted && generation == _generation && lyricGen == _lyricGen;
    final settings = ref.read(biliMusicSettingsProvider);
    final off = !forceLrclib && (!settings.autoLoadLyrics || _userDisabledSubtitles);
    state = state.copyWith(lyricsLoading: true, subtitleEnabled: !forceLrclib && !_userDisabledSubtitles);
    if (forceLrclib) {
      state = state.copyWith(
        lyrics: const [],
        lyricName: '',
        lyricSource: BiliLyricSource.none,
        clearSelectedSubtitle: true,
      );
    }

    VodPlayerExtra? extra;
    try {
      var cid = song.cid;
      if (cid <= 0) {
        final detail = await biliLoadDetailCached(client, song.bvid).timeout(_kBiliFetchTimeout);
        if (!alive()) return;
        if (detail.parts.isNotEmpty) {
          final page = song.partIndex;
          var chosen = detail.parts.first.cid;
          for (final part in detail.parts) {
            if (part.page == page) {
              chosen = part.cid;
              break;
            }
          }
          cid = chosen;
        }
      }
      if (cid > 0) {
        extra = await client.playerExtra(bvid: song.bvid, cid: cid).timeout(_kBiliFetchTimeout);
        if (!alive()) return;
      }
    } on Object {
      // Extras failed: still try LRCLIB below so a network hiccup on one
      // endpoint does not hide public lyrics.
    }

    if (!alive()) return;
    final tracks = extra?.subtitles ?? const <VodSubtitleTrack>[];
    state = state.copyWith(
      subtitleTracks: tracks,
      chapters: extra?.chapters ?? state.chapters,
      needsLoginForSubtitles: extra?.needsLoginForSubtitles ?? false,
    );

    if (!off && tracks.isNotEmpty) {
      var track = biliPickSubtitleTrack(tracks, settings.subtitlePreference);
      if (_manualSubtitleUrl != null) {
        for (final candidate in tracks) {
          if (candidate.url == _manualSubtitleUrl) {
            track = candidate;
            break;
          }
        }
      }
      try {
        final rawLines = await client.subtitleLines(track.url).timeout(_kBiliFetchTimeout);
        if (!alive()) return;
        final lines = normalizeBiliLyricLines(rawLines, duration: state.duration);
        if (lines.isNotEmpty) {
          state = state.copyWith(
            lyrics: lines,
            lyricName: track.languageName,
            lyricSource: BiliLyricSource.bilibili,
            selectedSubtitleUrl: track.url,
            lyricsLoading: false,
          );
          return;
        }
      } on Object {
        // Track fetch failed; LRCLIB is next when allowed.
      }
    }

    if (!alive()) return;
    final wantLrclib = forceLrclib || (!off && settings.lyricFallback);
    if (!wantLrclib) {
      state = state.copyWith(
        lyrics: const [],
        lyricName: '',
        lyricSource: BiliLyricSource.none,
        lyricsLoading: false,
        clearSelectedSubtitle: true,
      );
      return;
    }
    await _lookupLrclib(lyricGen, generation);
  }

  Future<void> _lookupLrclib(int lyricGen, int audioGeneration) async {
    bool alive() => ref.mounted && audioGeneration == _generation && lyricGen == _lyricGen;
    final song = state.song;
    if (song == null) {
      if (alive()) state = state.copyWith(lyricsLoading: false);
      return;
    }
    final http = ref.read(networkFactoryProvider).create(profile: ClientProfile.api);
    try {
      final lookup = LyricLookup(http);
      final queryTitle = song.title.trim().isNotEmpty ? song.title : song.displayTitle;
      final query = LyricQuery.fromVideoTitle(queryTitle, uploader: song.up.isEmpty ? null : song.up);
      final lyric = await lookup
          .search(query, duration: song.durationMs > 0 ? Duration(milliseconds: song.durationMs) : null)
          .timeout(_kBiliFetchTimeout);
      if (!alive()) return;
      final lines = normalizeBiliLyricLines(parseBiliLrc(lyric), duration: state.duration);
      state = lines.isEmpty
          ? state.copyWith(
              lyrics: const [],
              lyricName: '',
              lyricSource: BiliLyricSource.none,
              lyricsLoading: false,
              clearSelectedSubtitle: true,
            )
          : state.copyWith(
              lyrics: lines,
              lyricName: query.title,
              lyricSource: BiliLyricSource.lrclib,
              lyricsLoading: false,
              clearSelectedSubtitle: true,
            );
    } on Object {
      if (alive()) {
        state = state.copyWith(
          lyrics: const [],
          lyricName: '',
          lyricSource: BiliLyricSource.none,
          lyricsLoading: false,
          clearSelectedSubtitle: true,
        );
      }
    } finally {
      http.close();
    }
  }

  /// Manually picks one of [BiliMusicPlayback.subtitleTracks] — takes effect immediately
  /// and replaces whatever auto-pick or LRCLIB sheet was showing.
  Future<void> selectSubtitleTrack(VodSubtitleTrack track) async {
    final song = state.song;
    if (song == null) return;
    _manualSubtitleUrl = track.url;
    _userDisabledSubtitles = false;
    state = state.copyWith(subtitleEnabled: true, lyricsLoading: true, clearError: true);
    await _loadLyrics(ref.read(vodClientProvider), song, _generation);
  }

  /// Stops using Bilibili's subtitles for this song: [matchLrclib] true matches
  /// a LRCLIB sheet ("纯歌词"), false turns lyrics display off entirely.
  Future<void> setBilibiliSubtitlesEnabled({required bool enabled, bool matchLrclib = true}) async {
    final song = state.song;
    if (song == null) return;
    if (enabled) {
      _userDisabledSubtitles = false;
      state = state.copyWith(subtitleEnabled: true);
      await _loadLyrics(ref.read(vodClientProvider), song, _generation);
      return;
    }
    _userDisabledSubtitles = true;
    _manualSubtitleUrl = null;
    if (!matchLrclib) {
      _lyricGen++;
      state = state.copyWith(
        subtitleEnabled: false,
        lyrics: const [],
        lyricName: '',
        lyricSource: BiliLyricSource.none,
        lyricsLoading: false,
        clearSelectedSubtitle: true,
      );
      return;
    }
    state = state.copyWith(subtitleEnabled: false, lyricsLoading: true);
    await _loadLyrics(ref.read(vodClientProvider), song, _generation, forceLrclib: true);
  }

  /// Re-runs lyric loading for the song on air (retry button / settings flip).
  Future<void> reloadLyrics({bool forceLrclib = false}) async {
    final song = state.song;
    if (song == null) return;
    if (forceLrclib) {
      _userDisabledSubtitles = true;
      _manualSubtitleUrl = null;
      state = state.copyWith(subtitleEnabled: false);
      await _loadLyrics(ref.read(vodClientProvider), song, _generation, forceLrclib: true);
      return;
    }
    await _loadLyrics(ref.read(vodClientProvider), song, _generation);
  }

  /// Manual LRCLIB match with user-edited [title] and [artist]. Restores the
  /// previous sheet on a miss and answers whether a lyric landed.
  Future<bool> matchLyricsManually({required String title, required String artist}) async {
    final song = state.song;
    final cleanTitle = title.trim();
    final cleanArtist = artist.trim();
    if (song == null || cleanTitle.isEmpty) return false;
    final lyricGen = ++_lyricGen;
    final audioGeneration = _generation;
    final previousLyrics = state.lyrics;
    final previousName = state.lyricName;
    final previousSource = state.lyricSource;
    state = state.copyWith(lyricsLoading: true);
    final http = ref.read(networkFactoryProvider).create(profile: ClientProfile.api);
    try {
      final lyric = await LyricLookup(http)
          .search(
            LyricQuery(title: cleanTitle, artist: cleanArtist),
            duration: song.durationMs > 0 ? Duration(milliseconds: song.durationMs) : null,
          )
          .timeout(_kBiliFetchTimeout);
      if (!ref.mounted || lyricGen != _lyricGen || audioGeneration != _generation) return false;
      final lines = normalizeBiliLyricLines(parseBiliLrc(lyric), duration: state.duration);
      if (lines.isEmpty) {
        state = state.copyWith(
          lyrics: previousLyrics,
          lyricName: previousName,
          lyricSource: previousSource,
          lyricsLoading: false,
        );
        return false;
      }
      _manualSubtitleUrl = null;
      _userDisabledSubtitles = true;
      state = state.copyWith(
        lyrics: lines,
        lyricName: cleanArtist.isEmpty ? cleanTitle : '$cleanTitle - $cleanArtist',
        lyricSource: BiliLyricSource.lrclib,
        subtitleEnabled: false,
        lyricsLoading: false,
        clearSelectedSubtitle: true,
      );
      return true;
    } on Object {
      if (ref.mounted && lyricGen == _lyricGen) {
        state = state.copyWith(
          lyrics: previousLyrics,
          lyricName: previousName,
          lyricSource: previousSource,
          lyricsLoading: false,
        );
      }
      return false;
    } finally {
      http.close();
    }
  }

  void _bind(PlayerHandle handle) {
    unawaited(_transport?.cancel() ?? Future<void>.value());
    unawaited(_events?.cancel() ?? Future<void>.value());
    _transport = handle.playbackStream.listen(
      (transport) {
        if (!identical(_handle, handle)) return;
        // A tick from the open before the one in flight belongs to the
        // outgoing song: on the reused handle the identity check alone cannot
        // tell the sources apart, and the outgoing clock would bleed into the
        // fresh state until the open re-arms this — the completed event's
        // same rule.
        if (_openGeneration != _generation) return;
        final playing = transport.isPlaying;
        final position = transport.position;
        final duration = transport.duration;
        if (playing == state.playing && position == state.position && duration == state.duration && !state.loading) {
          return;
        }
        state = state.copyWith(
          playing: playing,
          loading: !playing && state.loading,
          position: position,
          duration: duration > Duration.zero ? duration : state.duration,
        );
        // The restore point follows the listening: a kill mid-song used to
        // resume from the last seek or queue touch, reading as a fresh start
        // of a song heard halfway through. Pausing lands the place at once;
        // playing persists at most every ten seconds (the music module's own
        // progress rule).
        if (!playing || DateTime.now().difference(_lastProgressPersist) >= _progressPersistInterval) {
          _lastProgressPersist = DateTime.now();
          _persistQueueSoon();
        }
      },
      onError: (Object _) {
        // A dead transport stream would strand the bar on its last tick — the
        // clock and the playing state stop moving with no word of why while
        // the audio may still run (the hongguo player's own transport
        // subscription guards the same way; the engine's errors that matter
        // arrive as adapter events, handled below).
      },
    );
    _events = handle.adapterEvents.listen(
      (event) {
        if (!identical(_handle, handle)) return;
        // An engine failure mid-song used to fall out of this listener
        // unhandled: the transport only says "not playing", so the page read
        // as a mysterious pause with no banner and no retry, the queue stuck.
        // The error is what the facts row's banner and its retry were built
        // for (the vod page's own error-event branch).
        if (event is PlayerAdapterErrorEvent) {
          if (_openGeneration != _generation) return;
          // The banner's line goes through the module's own word rule: the
          // engine's development English is a log line, not a facts row (the
          // open path's `_messageOf` contract).
          state = state.copyWith(playing: false, loading: false, error: _messageOf(event.message));
          return;
        }
        if (event is! PlayerAdapterCompleted) return;
        // A completion from the open before the one in flight belongs to the
        // outgoing song: the state names the new song, and acting here would
        // record it played unheard and walk the queue past it.
        if (_openGeneration != _generation) return;
        final song = state.song;
        if (state.pauseAfterCurrent) {
          setPauseAfterCurrentTrack(enabled: false);
          // The song did play to its end before the pause: the history keeps
          // it the same way the auto-next path below would.
          if (song != null) {
            ref.read(biliMusicLibraryProvider.notifier).recordPlay(song, positionMs: state.duration.inMilliseconds);
          }
          state = state.copyWith(playing: false, position: state.duration);
          return;
        }
        if (song != null) {
          ref.read(biliMusicLibraryProvider.notifier).recordPlay(song, positionMs: state.duration.inMilliseconds);
        }
        if (state.mode == BiliPlayMode.repeatOne && song != null) {
          unawaited(() async {
            await seek(Duration.zero);
            // A refused play here would leave the row saying it is playing
            // over a stopped engine, and the throw would die in the zone —
            // the wrap carries its own guard.
            final replay = _handle;
            if (replay != null) await _safeEngine(replay.play());
          }());
          return;
        }
        if (state.canStepNext) {
          unawaited(next());
        } else {
          state = state.copyWith(playing: false, position: state.duration);
        }
      },
      onError: (Object _) {
        // An error on the event stream itself must not fall into the zone
        // unheard and silently stop this controller's reactions — the in-band
        // engine failures arrive as adapter events, handled above (the
        // hongguo player's own event subscription guards the same way).
      },
    );
  }

  void _holdSound() {
    ref.read(biliMusicActiveBackendProvider.notifier).useBili();
    final arbiter = ref.read(audioArbiterProvider.notifier);
    final previous = _soundOwner;
    final song = state.song;
    final owner = song == null ? null : AudioOwner(AudioOwnerKind.music, 'bilimusic:${song.key}');
    if (previous != null && previous != owner) arbiter.release(previous);
    _soundOwner = owner;
    if (owner != null) {
      unawaited(arbiter.claim(owner, () => Future<void>.value(_handle?.pause())));
    }
  }

  void _releaseSound() {
    final previous = _soundOwner;
    _soundOwner = null;
    if (previous != null) ref.read(audioArbiterProvider.notifier).release(previous);
  }

  Future<void> _teardown({
    required void Function(AudioOwner owner) releaseSound,
    required Future<void> Function(PlayerId id) releasePlayer,
  }) async {
    _generation++;
    _sleepTicker?.cancel();
    _eqDebounce?.cancel();
    // The debounced queue write dies with its timer; the trailing change
    // still lands — through the mirror, since `state` is off-limits here.
    _queueSave?.cancel();
    _queueSave = null;
    if (_lastQueueSnapshot != null) unawaited(_persistQueue());
    // A gesture that settled inside the write window still lands (the queue
    // snapshot's same flush).
    _volumeSave?.cancel();
    _volumeSave = null;
    if (_pendingVolume != null) unawaited(_persistVolume());
    unawaited(_transport?.cancel() ?? Future<void>.value());
    unawaited(_events?.cancel() ?? Future<void>.value());
    _transport = null;
    _events = null;
    final previous = _soundOwner;
    _soundOwner = null;
    if (previous != null) releaseSound(previous);
    final handle = _handle;
    final id = _playerId;
    _handle = null;
    _playerId = null;
    if (handle != null) unawaited(_safeEngine(handle.pause()));
    if (id != null) {
      try {
        await releasePlayer(id);
      } on Object {
        // The kernel may already be gone with the window.
      }
    }
  }

  /// What the state's error line says. The engine's own refusals are
  /// development English (`the video names no cid`, `HttpException: HTTP
  /// 403`) — the line carries the module's own sentence instead, and the
  /// raw words go to the log where a diagnosis can still read them.
  String _messageOf(Object error) {
    appLog.forCategory('bilimusic.playback').warning('open failed', fields: {'error': '$error'});
    final line = vodFailureText(error);
    if (line.trim().isNotEmpty) return line;
    if (error is VodFailure && error.message.isNotEmpty && _moduleWords(error.message)) {
      return error.message;
    }
    return t.bilimusic.errorTitle;
  }

  /// Whether the failure already speaks the module's words: the two shaped
  /// failures the open path raises itself, or any sentence written in the
  /// module's own Chinese. Everything else is the engine's English.
  bool _moduleWords(String message) {
    if (message == t.bilimusic.partNoAudioTrack || message == t.bilimusic.audioUrlMissing) return true;
    return message.contains(RegExp('[一-鿿]'));
  }
}

/// Parses an LRC text into timed lines — the LRCLIB sheet's shape. A plain
/// (untimed) text comes back as one zero-length line the page shows still.
List<VodSubtitleLine> parseBiliLrc(VodLyric? lyric) {
  final text = lyric?.lyric.trim() ?? '';
  if (text.isEmpty) return const [];
  final stamp = RegExp(r'\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]');
  final lines = <(Duration, String)>[];
  for (final raw in text.split('\n')) {
    final matches = stamp.allMatches(raw);
    if (matches.isEmpty) continue;
    final words = raw.replaceAll(stamp, '').trim();
    if (words.isEmpty) continue;
    for (final match in matches) {
      final minutes = int.parse(match.group(1)!);
      final seconds = int.parse(match.group(2)!);
      final fractionRaw = match.group(3) ?? '0';
      final fraction = int.parse(fractionRaw.padRight(3, '0').substring(0, 3));
      lines.add((Duration(minutes: minutes, seconds: seconds, milliseconds: fraction), words));
    }
  }
  if (lines.isEmpty) {
    // An untimed sheet still reads: one line, the whole text.
    return [VodSubtitleLine(start: Duration.zero, end: Duration.zero, text: text)];
  }
  lines.sort((a, b) => a.$1.compareTo(b.$1));
  return [
    for (var i = 0; i < lines.length; i++)
      VodSubtitleLine(
        start: lines[i].$1,
        end: i + 1 < lines.length ? lines[i + 1].$1 : lines[i].$1 + const Duration(seconds: 6),
        text: lines[i].$2,
      ),
  ];
}

/// Closes open-ended lyric lines (`end <= start`) at the next line's start —
/// or a sensible window on the last line — so both `lyricIndexAt` (mini bar
/// subtitle) and `flutter_lyric` highlight the same line.
List<VodSubtitleLine> normalizeBiliLyricLines(List<VodSubtitleLine> lines, {Duration duration = Duration.zero}) {
  if (lines.isEmpty) return const [];
  return [
    for (var i = 0; i < lines.length; i++)
      VodSubtitleLine(
        start: lines[i].start,
        end: lines[i].end > lines[i].start
            ? lines[i].end
            : (i + 1 < lines.length && lines[i + 1].start > lines[i].start
                  ? lines[i + 1].start
                  : (lines.length == 1 && duration > lines[i].start
                        ? duration
                        : lines[i].start + const Duration(seconds: 6))),
        text: lines[i].text,
      ),
  ];
}
