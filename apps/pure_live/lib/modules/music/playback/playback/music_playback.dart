import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:convert' show Utf8Decoder, jsonDecode, jsonEncode, latin1;
import 'dart:io' show File;
import 'dart:typed_data' show BytesBuilder, Uint8List;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_net/live_net.dart' show ClientProfile, LiveRequest, LiveStreamedResponse;
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:media_core/media_core.dart' show PlayerAudioDevice, PlayerConfig;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:media_core_mpv_audio/media_core_mpv_audio.dart'
    show
        AudioParams,
        Device,
        FftFrame,
        MediaAction,
        MediaSession,
        MediaSessionArtwork,
        MediaSessionCommand,
        MediaSessionCommandNext,
        MediaSessionCommandPrevious,
        MpvAudioPlayerAdapter,
        PcmFrame,
        kMpvAudioBackendId;
import 'package:pure_live/app/app.dart'
    show AudioOwner, AudioOwnerKind, audioArbiterProvider, playerKernelProvider, selectedModuleProvider;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/app/navigation/navigation.dart' show navigationOf;
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/providers/navigation/module/module_providers.dart';
import 'package:pure_live/app/providers/network/network/network_providers.dart' show networkFactoryProvider;
import 'package:pure_live/app/providers/player/kernel/player_providers.dart';
import 'package:pure_live/app/providers/settings/section/settings_section_provider.dart'
    show settingsCategoryProvider, settingsSectionOpenProvider, settingsSectionProvider;
import 'package:pure_live/app/routing/navigation/root_navigator.dart' show rootNavigatorKey;
import 'package:pure_live/app/routing/router/app_router.dart' show SettingsSectionRoute, settingsSectionStandsAlone;
import 'package:pure_live/app/windows/context/app_window_context.dart' show appWindowContextProvider;
import 'package:pure_live/features/settings/playback/playback/playback_settings_providers.dart'
    show playbackSettingsProvider;
import 'package:pure_live/features/settings/surface/settings_sections.dart' show SettingsSection, settingsGroupOf;
import 'package:pure_live/modules/music/library/dislikes/music_dislikes.dart' show musicDislikesProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart'
    show musicRecentProvider, musicTrackFromJson, musicTrackKey, musicTrackToJson;
import 'package:pure_live/modules/music/lyric/desktop/desktop_lyric_skins.dart' show bakedDesktopLyricSkinPath;
import 'package:pure_live/modules/music/lyric/desktop/music_desktop_lyric_settings.dart'
    show MusicDesktopLyricsSettings, musicDesktopLyricsSettingsProvider;
import 'package:pure_live/modules/music/lyric/lockscreen/music_media_activity.dart' show MusicMediaActivityBridge;
import 'package:pure_live/modules/music/lyric/overrides/music_lyric_overrides.dart' show musicLyricOverridesProvider;
import 'package:pure_live/modules/music/lyric/settings/music_lyric_settings.dart' show musicLyricsSettingsProvider;
import 'package:pure_live/modules/music/playback/eq/config/music_eq_config.dart'
    show MusicEqConfig, musicEqApplyFailedProvider, musicEqProvider;
import 'package:pure_live/modules/music/playback/eq/dsp/music_eq_engine_effects.dart'
    show musicEqAudioEffects, musicEqPitchRate;
import 'package:pure_live/modules/music/playback/playback/music_audio_fader.dart' show MusicAudioFader;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show MusicPlaybackSettings, MusicQuality, musicPlaybackSettingsProvider;
import 'package:pure_live/modules/music/settings/music_settings_store.dart' show readMusicPref, writeMusicPref;
import 'package:pure_live/modules/music/sources/audio_cache/music_audio_cache.dart'
    show CachedTrackSource, musicAudioCacheBoxProvider;
import 'package:pure_live/modules/music/sources/models/music_source_failure.dart' show noteMusicSourceSilence;
import 'package:pure_live/modules/music/sources/registry/music_source.dart'
    show musicSourceListProvider, musicSourceProvider;
import 'package:pure_live/shared/shared.dart' show AppModule;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_playback.g.dart';

/// The preference the last queue is kept under, so 打开时继续播放 has
/// something to resume.
const String kMusicQueueKey = 'music.queue';

/// The preference the chosen audio output device is kept under — an mpv
/// `audio-device` name, replayed onto every new engine instance.
const String kMusicAudioDeviceKey = 'music.play.audioDevice';

/// The queue as the last run left it. The mode rides along: a shuffle or
/// single-loop the viewer chose is a playback choice, not a default — a
/// restart that reset it to sequential would silently drop the pick.
typedef MusicQueueSnapshot = ({List<audio.MusicTrack> tracks, int index, audio.PlayMode mode});

/// The queue's own storage, kept out of the player controller: the controller
/// owns the engine and the queue, and a settings refresh that rebuilt it would
/// stop the music the queue describes. Nothing about the player is a setting.
final class MusicQueueStore {
  /// The store.
  const MusicQueueStore();

  /// The stored queue, or null when there is none or it is damaged.
  MusicQueueSnapshot? read() {
    try {
      final raw = StoragePrefs.getString(kMusicQueueKey);
      if (raw == null || raw.isEmpty) return null;
      final json = jsonDecode(raw);
      if (json is! Map) return null;
      final entries = json['tracks'];
      if (entries is! List) return null;
      final tracks = [for (final entry in entries) ?musicTrackFromJson(entry)];
      if (tracks.isEmpty) return null;
      final storedIndex = (json['index'] as num?)?.toInt() ?? 0;
      final currentKey = json['current'] is String ? json['current'] as String : null;
      // The current identity survives a shortened or partly damaged queue. If
      // it was deleted, the first remaining track is the only legal restart.
      final currentIndex = currentKey == null ? -1 : tracks.indexWhere((track) => musicTrackKey(track) == currentKey);
      final index = currentKey != null
          ? (currentIndex >= 0 ? currentIndex : 0)
          : (storedIndex >= 0 && storedIndex < tracks.length ? storedIndex : 0);
      final mode = audio.PlayModeX.fromName(json['mode'] as String?);
      return (tracks: tracks, index: index, mode: mode);
    } on Object {
      return null;
    }
  }

  /// Keeps [tracks], the current [index] and the play [mode] for the next run.
  Future<void> write(List<audio.MusicTrack> tracks, int index, audio.PlayMode mode) async {
    try {
      await StoragePrefs.setString(
        kMusicQueueKey,
        jsonEncode({
          'index': index,
          'mode': mode.name,
          'current': index >= 0 && index < tracks.length ? musicTrackKey(tracks[index]) : null,
          'tracks': [for (final track in tracks) musicTrackToJson(track)],
        }),
      );
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The queue's storage.
@Riverpod(keepAlive: true)
MusicQueueStore musicQueueStore(Ref ref) => const MusicQueueStore();

/// The preference the per-song playback positions are kept under.
const String kMusicProgressKey = 'music.playback.positions';

/// How many songs keep a resume position; the oldest falls off first.
const int kMusicProgressLimit = 200;

/// Where each song stopped, keyed by `sourceId:id` in milliseconds.
final class MusicProgressStore {
  /// The store.
  const MusicProgressStore();

  /// The stored positions; an unreadable store answers empty.
  Map<String, int> read() {
    try {
      final raw = StoragePrefs.getString(kMusicProgressKey);
      if (raw == null || raw.isEmpty) return const <String, int>{};
      final json = jsonDecode(raw);
      if (json is! Map) return const <String, int>{};
      return <String, int>{
        for (final entry in json.entries)
          if (entry.key is String && entry.value is num) entry.key as String: (entry.value as num).toInt(),
      };
    } on Object {
      return const <String, int>{};
    }
  }

  /// Keeps [positions] for the next run.
  Future<void> write(Map<String, int> positions) async {
    try {
      await StoragePrefs.setString(kMusicProgressKey, jsonEncode(positions));
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The resume positions' storage.
@Riverpod(keepAlive: true)
MusicProgressStore musicProgressStore(Ref ref) => const MusicProgressStore();

/// The engine's tier for the module's preference: the source then resolves
/// the platform's closest rendition at or below it.
audio.MusicQuality musicQualityOf(MusicQuality quality) => switch (quality) {
  MusicQuality.standard => audio.MusicQuality.k128,
  MusicQuality.high => audio.MusicQuality.k320,
  MusicQuality.lossless => audio.MusicQuality.flac,
  MusicQuality.hiRes => audio.MusicQuality.flac24bit,
};

/// What a module switch interrupted: the queue comes back from its store, but
/// whether the song was sounding and where it stood are this session's facts,
/// kept in memory for the rebuilt controller to take.
final class MusicSwitchResume {
  /// Whether the song was playing when the module was left.
  bool playing = false;

  /// Where it stood at that moment.
  Duration position = Duration.zero;
}

/// The interrupted song, written by the controller on the way out and taken
/// by its replacement on the way back.
@Riverpod(keepAlive: true)
MusicSwitchResume musicSwitchResume(Ref ref) => MusicSwitchResume();

/// Ties the music player's lifetime to its module: any switch disposes the
/// controller right away — stopping the engine and leaving a resume point —
/// and the module's next read builds its own. Kept alive from the root so an
/// unlistened player (the module's pages are gone) is disposed at the switch
/// instead of lingering until the module comes back.
@Riverpod(keepAlive: true, dependencies: [SelectedModuleController, MusicPlayerController])
void musicModulePlayerGuard(Ref ref) {
  ref.listen<AppModule>(selectedModuleProvider, (previous, next) {
    if (previous == next) return;
    ref.invalidate(musicPlayerProvider);
  });
}

/// The player commands driven by the module's open API.
abstract interface class MusicOpenApiPlayer {
  Future<void> toggle();

  Future<void> playCurrent();

  Future<void> pause();

  Future<void> next();

  Future<void> previous();

  Future<void> seek(Duration position);

  Future<void> setVolume(double volume);

  Future<void> setMuted({required bool muted});
}

/// The module's player: a song queue, the audio engine and the module's own
/// preferences.
///
/// The engine work belongs to `media_core_audio`'s controller; this is the
/// module's seam — one queue for the window that owns it, the recently played
/// list fed from it, and the last queue kept for the next run. `AppWindowRoot`
/// scopes it to the window because it holds a kernel: the controller outlives
/// the pages that watch it, so closing the player page keeps the song playing,
/// and closing the window ends it — as it does for a room.
@Riverpod(keepAlive: true, name: 'musicPlayerProvider', dependencies: [SelectedModuleController, playerKernel])
final class MusicPlayerController extends _$MusicPlayerController implements MusicOpenApiPlayer {
  late audio.AudioPlaybackController _audio;
  late MusicProgressStore _progressStore;
  int _generation = 0;
  StreamSubscription<audio.AudioPlaybackState>? _states;
  audio.DesktopLyricController? _desktopLyric;
  bool _desktopRestoreAttempted = false;
  StreamSubscription<bool>? _desktopVisibleChanges;
  StreamSubscription<bool>? _desktopLockChanges;
  audio.MusicBackgroundBinding? _background;
  MusicMediaActivityBridge? _mediaActivity;
  String? _recentTrack;
  String? _savedTrack;
  int _savedIndex = -1;
  int _savedLength = -1;
  audio.PlayMode? _savedMode;
  Future<void> _queueWrites = Future<void>.value();
  bool _askedNotifications = false;
  Map<String, int> _positions = const <String, int>{};
  String? _progressTrackKey;
  String? _restoredProgressKey;
  int _progressPositionMs = 0;
  DateTime _lastProgressWrite = DateTime.fromMillisecondsSinceEpoch(0);
  String? _dislikedSkipKey;
  int _dislikedSkipIndex = -1;
  int _dislikedSkips = 0;
  String? _erroredSkipKey;
  int _erroredSkipIndex = -1;
  int _erroredSkips = 0;

  // The warning's own dedup, separate from the skip bookkeeping above: with
  // the auto-skip off the skip fields never set, and deduplicating the log
  // on them would repeat the warning every tick.
  String? _erroredLogKey;
  int _erroredLogIndex = -1;
  String? _lyricOverrideKey;
  String? _sessionTrackKey;
  bool _engineSessionBound = false;
  MpvAudioPlayerAdapter? _sessionAdapter;
  bool _localMuted = false;
  double _desiredVolume = 1;
  double _desiredRate = 1;
  int _volumeIntent = 0;
  int _rateIntent = 0;
  bool _volumePending = false;
  bool _ratePending = false;
  String? _pendingSeekKey;
  Duration _pendingSeekPosition = Duration.zero;
  MusicAudioFader? _fader;

  /// The fade bookkeeping a state tick carries: which song the arrival
  /// fade belongs to and whether the end-of-song fade-out is already
  /// running. Both reset with the controller.
  String? _fadeTrackKey;
  String? _fadeInArmedFor;
  bool _fadeEndArmed = false;

  bool get _effectivelyMuted => _localMuted || ref.read(playbackSettingsProvider).globalMute;

  /// The module this controller was built for: only the music module's own
  /// instance records a resume point or restarts the queue; the idle
  /// instance built when another module is on screen must not overwrite it.
  late AppModule _module;

  bool _isCurrent(int generation) => ref.mounted && generation == _generation;

  @override
  audio.AudioPlaybackState build() {
    final generation = ++_generation;
    // The player is the module's: leaving the module disposes this controller
    // (stopping the engine and releasing the kernel handle), and coming back
    // builds a fresh one that resumes where the switch interrupted. The
    // kernel itself is read, not watched: it is rebuilt with the module.
    ref.watch(selectedModuleProvider);
    _module = ref.read(selectedModuleProvider);
    _states = null;
    _desktopLyric = null;
    _desktopRestoreAttempted = false;
    _desktopVisibleChanges = null;
    _desktopLockChanges = null;
    _background = null;
    _recentTrack = null;
    _savedTrack = null;
    _savedIndex = -1;
    _savedLength = -1;
    _savedMode = null;
    _askedNotifications = false;
    _progressTrackKey = null;
    _restoredProgressKey = null;
    _progressPositionMs = 0;
    _lastProgressWrite = DateTime.fromMillisecondsSinceEpoch(0);
    _dislikedSkipKey = null;
    _dislikedSkipIndex = -1;
    _dislikedSkips = 0;
    _erroredSkipKey = null;
    _erroredSkipIndex = -1;
    _erroredSkips = 0;
    _erroredLogKey = null;
    _erroredLogIndex = -1;
    _lyricOverrideKey = null;
    _sessionTrackKey = null;
    _engineSessionBound = false;
    _sessionAdapter = null;
    _localMuted = false;
    _volumePending = false;
    _ratePending = false;
    _pendingSeekKey = null;
    _pendingSeekPosition = Duration.zero;
    _queueEpoch = 0;
    _eqPending = false;
    _pitchPending = false;
    _devicePending = false;
    _compareBypass = false;
    final settings = ref.read(musicPlaybackSettingsProvider);
    _desiredVolume = settings.volume;
    _desiredRate = settings.playbackRate;
    final lyricSettings = ref.read(musicLyricsSettingsProvider);
    _progressStore = ref.read(musicProgressStoreProvider);
    _positions = _progressStore.read();
    final cacheBox = ref.read(musicAudioCacheBoxProvider);
    final wearing = <CachedTrackSource>[
      // Every online source enters through the same window-scoped registry;
      // the box shares one directory+capacity ledger across all of them.
      for (final source in ref.read(musicSourceListProvider))
        cacheBox.register(
          source,
          environment: () {
            final limit = ref.read(musicPlaybackSettingsProvider).audioCacheLimitMb;
            if (limit <= 0) return null;
            return (
              directory: ref.read(appPathsProvider).cacheRoot,
              limitMb: limit,
              http: ref.read(networkFactoryProvider).create(profile: ClientProfile.api),
            );
          },
        ),
    ];
    _audio = audio.AudioPlaybackController(
      ref.read(playerKernelProvider),
      // The local source is registered for its sidecar lyric reader: a local
      // track resolves through its file path, but its `.lrc` is asked here.
      registry: audio.MusicSourceRegistry([
        // The online sources wear the audio cache: a song heard once plays
        // from disk, and the copy rides the app's own transport.
        ...wearing,
        audio.LocalMusicSource(roots: const []),
      ]),
      config: audio.AudioPlaybackConfig(
        initialQuality: musicQualityOf(settings.quality),
        // The music engine is the audio-only mpv_audio backend: its patched
        // libmpv carries the audio filters the stock build lacks, plus the
        // PCM/FFT taps and the typed effects chain the module rides.
        backendId: kMpvAudioBackendId,
      ),
      // Music is the one player that keeps going after the app is backgrounded:
      // the kernel's own policy would pause it with every other player.
      playerConfig: PlayerConfig(pauseWhenBackgrounded: false, volume: settings.volume, muted: _effectivelyMuted),
    );
    // The transition fader rides the engine's volume property; every ramp
    // write goes through the same digest every other engine call takes.
    _fader = MusicAudioFader(apply: _applyFadedVolume);
    _audio.setLyricOffset(Duration(milliseconds: lyricSettings.lyricOffsetMs));
    unawaited(_applyMute());
    ref.listen(playbackSettingsProvider.select((settings) => settings.globalMute), (_, _) {
      unawaited(_applyMute());
    });
    // The app arms the OS surfaces once at boot; a live driver lets the music
    // player publish its queue to the notification, lock screen or MPRIS. A
    // boot that lost that race (or failed once) is retried here, because a
    // song without its notification is a silent loss of the feature.
    final session = audio.MediaSessionBootstrap.current;
    if (session != null) {
      _attachBackground(session);
    } else {
      unawaited(
        audio.MediaSessionBootstrap.enable()
            .then((driver) {
              if (_isCurrent(generation)) _attachBackground(driver);
            })
            .catchError((Object _) {
              // The platform has no surface; playback still works.
            }),
      );
    }
    // A quality choice reaches the source on the next track: the engine notes
    // the tier, resolution asks the source for it.
    ref.listen(musicPlaybackSettingsProvider.select((settings) => settings.quality), (_, quality) {
      _audio.setQuality(musicQualityOf(quality));
    });
    ref.listen(musicLyricsSettingsProvider.select((settings) => settings.lyricOffsetMs), (_, offsetMs) {
      _audio.setLyricOffset(Duration(milliseconds: offsetMs));
    });
    ref.listen(musicPlaybackSettingsProvider.select((settings) => settings.preservesPitch), (_, preservesPitch) {
      _applyPitchCorrection(preservesPitch);
    });
    ref.listen(
      musicLyricsSettingsProvider.select(
        (settings) => (
          settings.showTranslation,
          settings.showRomanization,
          settings.swapLyricSecondary,
          settings.traditionalizeLyric,
        ),
      ),
      (_, display) {
        // The overlay's controller mirrors the check marks it reports to the
        // window: the 繁体 toggle lands as a mutable field plus a forced push.
        final desktop = _desktopLyric;
        if (desktop != null && desktop.showTraditional != display.$4) {
          desktop.showTraditional = display.$4;
          unawaited(desktop.setStyle(desktop.style).catchError((Object _) {}));
        }
        unawaited(_applyDesktopDisplayOptions().catchError((Object _) {}));
      },
    );
    ref.listen(
      musicDesktopLyricsSettingsProvider.select(
        (settings) => (
          settings.desktopLyricFontSize,
          settings.desktopLyricOpacity,
          settings.desktopLyricTextColor,
          settings.desktopLyricAlignment,
          settings.desktopLyricStrokeColor,
          settings.desktopLyricStrokeWidth,
          settings.desktopLyricLocked,
          settings.desktopLyricLineGap,
          settings.desktopLyricBoldLine,
          settings.desktopLyricBoldExtended,
          settings.desktopLyricVertical,
          settings.desktopLyricBubbleSkin,
          settings.desktopLyricBubbleOpacity,
          settings.desktopLyricEffect,
          settings.desktopLyricSingleLine,
        ),
      ),
      (previous, next) {
        final desktop = _desktopLyric;
        if (desktop == null) return;
        // Fields 12–15 are the bubble skin, its opacity, the effect and the
        // single-line flag this listener added on top of the original eleven.
        final restyled =
            previous != null &&
            (previous.$1 != next.$1 ||
                previous.$2 != next.$2 ||
                previous.$3 != next.$3 ||
                previous.$4 != next.$4 ||
                previous.$5 != next.$5 ||
                previous.$6 != next.$6 ||
                previous.$8 != next.$8 ||
                previous.$9 != next.$9 ||
                previous.$10 != next.$10 ||
                previous.$11 != next.$11 ||
                previous.$12 != next.$12 ||
                previous.$13 != next.$13 ||
                previous.$14 != next.$14);
        if (restyled) {
          // The bake for a fresh skin happens inside; the overlay window can
          // be closed out from under these calls (an outside X or a teardown)
          // — same digest as every engine call.
          unawaited(_applyDesktopStyle().catchError((Object _) {}));
        }
        if (previous != null && previous.$15 != next.$15) {
          unawaited(_applyDesktopDisplayOptions().catchError((Object _) {}));
        }
        if (previous == null || previous.$7 != next.$7) {
          unawaited(desktop.setLocked(locked: next.$7).catchError((Object _) {}));
        }
      },
    );
    ref.listen(musicEqProvider, (_, eq) {
      _applyEq(eq);
    });
    // 响度归一 is a playback preference, not part of the curve: a flip
    // rebuilds the chain with the normalizer added or lifted, the way a
    // curve change does.
    ref.listen(musicPlaybackSettingsProvider.select((settings) => settings.loudnessNormalize), (_, _) {
      _applyEq(ref.read(musicEqProvider));
    });
    _states = _audio.stateStream.listen(
      (next) {
        if (!_isCurrent(generation)) return;
        state = next;
        // Queue restoration publishes its first track asynchronously. Waiting
        // for that real state closes the race with the desktop lyric restore.
        if (_module == AppModule.music && next.track != null) unawaited(_restoreDesktopLyric());
        // Every engine path — controls, OS media commands, auto-advance, sleep,
        // errors and arbiter hushes — meets the same sound-ownership lifecycle.
        _holdSound(playing: next.playing);
        _transitionFade(next);
        _follow(next);
        _trackProgress(next);
        _skipDislikedIfNeeded(next);
        _skipErroredIfNeeded(next);
        _recordFailedTrack(next);
        // The lock screen follows the same sound: line boundaries, play
        // flips and seeks — the music module's instance only, and every
        // failure lands as the feature being off, never as an error.
        if (_module == AppModule.music) {
          unawaited(_ensureActivity().onStateChanged(next).catchError((Object _) {}));
        }
        // A rebuilt engine is a new world: the chain, the pitch correction,
        // the device choice and the session commands were bound to the old
        // adapter, and a same-track rebuild would otherwise publish nothing.
        final adapterNow = _engineAdapter;
        if (!identical(adapterNow, _sessionAdapter)) {
          _sessionAdapter = adapterNow;
          // A new engine starts at the listener's full volume; a ramp the
          // old engine was carrying has nothing left to fade.
          _fader?.snap();
          _engineSessionBound = false;
          _sessionTrackKey = null;
          _eqPending = true;
          _pitchPending = true;
          _devicePending = true;
          _volumePending = true;
          _ratePending = true;
        }
        // The engine handle appears with the first track; a sound effect chosen
        // before that waited for exactly this moment.
        if (_eqPending && next.track != null) {
          _eqPending = false;
          _applyEq(ref.read(musicEqProvider));
        }
        if (_pitchPending && next.track != null) {
          _pitchPending = false;
          _applyPitchCorrection(ref.read(musicPlaybackSettingsProvider).preservesPitch);
        }
        if (_devicePending && next.track != null) {
          _devicePending = false;
          _applyAudioDevice();
        }
        if (next.track != null && (_volumePending || _ratePending)) {
          _volumePending = false;
          _ratePending = false;
          unawaited(_applyEnginePrefs());
        }
        final pendingSeekKey = _pendingSeekKey;
        if (next.track != null &&
            pendingSeekKey != null &&
            pendingSeekKey == musicTrackKey(next.track!) &&
            !next.loading &&
            next.playing &&
            next.duration > Duration.zero) {
          _pendingSeekKey = null;
          _restoredProgressKey = pendingSeekKey;
          final position = _pendingSeekPosition;
          _pendingSeekPosition = Duration.zero;
          unawaited(_safeSeek(position));
        }
        _publishEngineSession(next);
        // Android 13+ hides the media notification without this permission; ask
        // when the viewer actually starts a song, not on some unrelated page.
        if (next.playing && !_askedNotifications) {
          _askedNotifications = true;
          unawaited(audio.AudioPermissionService().request(audio.AudioPermission.notifications));
        }
        // A dead engine stream would freeze the bar on its last state — an
        // unhandled error cancels the subscription and the playback state dies
        // quietly for the rest of the run. The log keeps it diagnosable
        // (music.hotkeys 与 open_api 的流订阅同款网).
      },
      onError: (Object error) {
        appLog.forCategory('music.playback').warning('the engine state stream failed', fields: {'error': '$error'});
      },
    );
    final arbiter = ref.read(audioArbiterProvider.notifier);
    final switchResume = _module == AppModule.music ? ref.read(musicSwitchResumeProvider) : null;
    final playbackSettings = ref.read(musicPlaybackSettingsProvider.notifier);
    ref.onDispose(() {
      cacheBox.disarm();
      // Disposal stops the engine without relying on a final state event.
      // Riverpod 3 forbids mutating another provider synchronously inside onDispose.
      unawaited(
        Future.microtask(() {
          try {
            arbiter.release(_soundOwner);
          } on Object {
            // Container already closed.
          }
        }),
      );
      unawaited(_sessionCommands?.cancel() ?? Future<void>.value());
      _sessionCommands = null;
      // Leave the interruption for the controller the module builds on its
      // way back.
      if (switchResume != null) {
        final interrupted = _audio.state;
        switchResume
          ..playing = interrupted.playing
          ..position = interrupted.position;
      }
      _eqDebounce?.cancel();
      // A drag that ended inside the write window still lands.
      final pendingVolume = _volumeSave;
      _volumeSave = null;
      pendingVolume?.cancel();
      if (pendingVolume != null) {
        final volume = _desiredVolume.clamp(0.0, 1.0);
        unawaited(
          Future.microtask(() {
            try {
              unawaited(playbackSettings.setVolume(volume).catchError((Object _) {}));
            } on Object {
              // Container already closed.
            }
          }),
        );
      }
      _flushProgress();
      unawaited(_states?.cancel() ?? Future<void>.value());
      unawaited(_desktopVisibleChanges?.cancel() ?? Future<void>.value());
      unawaited(_desktopLockChanges?.cancel() ?? Future<void>.value());
      _background?.detach();
      unawaited(_desktopLyric?.dispose() ?? Future<void>.value());
      unawaited(_mediaActivity?.dispose() ?? Future<void>.value());
      unawaited(_audio.dispose());
    });
    unawaited(_restorePlaybackPrefs(generation));
    // The chain waits for the first engine handle when boot landed before one;
    // when a handle already exists this applies straight away.
    _applyEq(ref.read(musicEqProvider));
    _applyPitchCorrection(ref.read(musicPlaybackSettingsProvider).preservesPitch);
    _applyAudioDevice();
    // Only the music module's instance resumes. Its first published track
    // also restores the desktop lyric overlay, rather than racing the queue.
    if (_module == AppModule.music) unawaited(_restore(generation));
    return _audio.state;
  }

  /// The engine behind this controller, for consumers that need a raw
  /// stream the state model does not carry (the loudness meter).
  audio.AudioPlaybackController audioEngine() => _audio;

  /// The engine's FFT taps — ~32 frames a second of raw bins and smoothed
  /// log-spaced bands, the spectrum UI's data source. Null before the first
  /// track creates the engine (or on a backend without taps); the stream is
  /// the engine's own broadcast, so a late listener loses nothing but time.
  Stream<FftFrame>? spectrum() => _engineAdapter?.player?.stream.fft;

  /// The engine's live PCM taps, the time-domain counterpart of [spectrum]:
  /// the last audio written to the output, up to 4096 frames per channel.
  /// Null under the same conditions as [spectrum].
  Stream<PcmFrame>? waveform() => _engineAdapter?.player?.stream.pcm;

  /// What the output actually receives, as the engine itself reports it —
  /// codec, sample rate, channel count — the player's format line's source.
  /// Null under the same conditions as [spectrum]; the stream rebroadcasts
  /// once the engine reads the track's own parameters.
  Stream<AudioParams>? audioParams() => _engineAdapter?.player?.stream.audioParams;

  /// Mirrors the player onto the OS surface once a driver exists.
  void _attachBackground(audio.MediaSessionDriver session) {
    _background ??= audio.MusicBackgroundBinding(_audio, session)..attach();
  }

  /// Publishes the playing track onto the engine's own media session.
  ///
  /// The mpv_audio engine carries a first-class session: playback state,
  /// position and the play/pause verdict are the engine's own, so nothing
  /// here can drift from the sound. The queue stays app-side, which is why
  /// autoApplyPlaylistNavigation is off — the OS's next and
  /// previous come back through MediaSessionCommandNext/MediaSessionCommandPrevious
  /// and drive the app's queue.
  ///
  /// The first publish releases the app-wide arbitration binding: two
  /// owners would draw two SMTC cards, and the engine's is the truthful one.
  void _publishEngineSession(audio.AudioPlaybackState next) {
    final engine = _engineAdapter?.player;
    final track = next.track;
    if (engine == null || track == null) return;
    final key = musicTrackKey(track);
    if (key == _sessionTrackKey) return;
    _sessionTrackKey = key;
    // The lock screen announces the same song the engine session publishes —
    // the same once-per-track moment, so both surfaces agree on the session.
    if (_module == AppModule.music) {
      unawaited(_ensureActivity().onTrackChanged(next).catchError((Object _) {}));
    }

    _background?.detach();
    _background = null;
    _bindEngineSessionCommands(_engineAdapter!);

    final coverUri = track.coverUri;
    unawaited(
      // An engine that vanishes mid-swap takes the session call with it — the
      // file's other engine calls all digest that; this one was the last
      // bare one.
      engine
          .setMediaSession(
            MediaSession(
              title: track.title,
              artist: track.artist.isEmpty ? null : track.artist,
              album: track.album.isEmpty ? null : track.album,
              // A network cover is handed to the engine as a URI — it downloads
              // it in Dart (certificates verified) before it reaches the OS; no
              // cover falls back to the file's embedded art.
              artwork: coverUri == null ? MediaSessionArtwork.embedded : MediaSessionArtwork.uri(coverUri),
              duration: next.duration > Duration.zero ? next.duration : null,
              // The queue is the app's, not the engine playlist's: the OS's next
              // and previous only emit on the command stream (nothing to drive
              // with a single loaded track), so they are the queue's to take.
              autoApplyPlaylistNavigation: false,
              // What the SMTC card labels the controls with — the README's app
              // identity step; on Windows the icon itself comes from the exe.
              appName: 'Pure Live',
              actions: const <MediaAction>{
                MediaAction.play,
                MediaAction.pause,
                MediaAction.stop,
                MediaAction.next,
                MediaAction.previous,
                MediaAction.seek,
              },
            ),
          )
          .catchError((Object _) {}),
    );
  }

  /// Routes the OS media commands the engine cannot satisfy itself.
  ///
  /// Per the README the player applies OS commands on its own — play, pause,
  /// seek and stop reach the engine directly and only mirror here. The two
  /// it cannot apply are the queue navigations: with `autoApplyPlaylistNavigation`
  /// off and a single track loaded, next and previous merely emit, and the
  /// app's queue is the only thing that knows what they mean. Once per engine
  /// instance, because the subscription outlives tracks.
  void _bindEngineSessionCommands(MpvAudioPlayerAdapter adapter) {
    if (_engineSessionBound) return;
    _engineSessionBound = true;
    final engine = adapter.player;
    if (engine == null) return;
    // Kept and cancelled with the container: bounded per engine instance,
    // but a subscription nobody holds is not one this controller owns. An
    // engine swap lands here with the old one still subscribed — cancel it
    // before the field is overwritten, or the old adapter's commands keep a
    // listener to the end of its life.
    final generation = _generation;
    unawaited(_sessionCommands?.cancel() ?? Future<void>.value());
    _sessionCommands = engine.stream.mediaSessionCommands.listen(
      (command) {
        if (!_isCurrent(generation)) return;
        if (command is MediaSessionCommandNext) {
          unawaited(next());
        } else if (command is MediaSessionCommandPrevious) {
          unawaited(previous());
        }
        // A dead command stream strands the OS media keys: an unhandled error
        // cancels the subscription and next/previous stop answering. The next
        // engine swap rebuilds this subscription.
        // (state 流的同款网)
      },
      onError: (Object error) {
        appLog.forCategory('music.playback').warning('the media command stream failed', fields: {'error': '$error'});
      },
    );
  }

  StreamSubscription<MediaSessionCommand>? _sessionCommands;

  /// The overlay style the preferences describe; [bubbleSkinPath] is the
  /// baked skin PNG's absolute path (empty for no bubble).
  static audio.DesktopLyricStyle _desktopStyle(MusicDesktopLyricsSettings settings, String bubbleSkinPath) =>
      audio.DesktopLyricStyle(
        fontSize: settings.desktopLyricFontSize,
        opacity: settings.desktopLyricOpacity,
        textColor: settings.desktopLyricTextColor,
        strokeColor: settings.desktopLyricStrokeColor,
        strokeWidth: settings.desktopLyricStrokeWidth,
        lineGap: settings.desktopLyricLineGap.toDouble(),
        boldLine: settings.desktopLyricBoldLine,
        boldExtended: settings.desktopLyricBoldExtended,
        vertical: settings.desktopLyricVertical,
        alignment: settings.desktopLyricAlignment,
        bubbleSkinPath: bubbleSkinPath.isEmpty ? null : bubbleSkinPath,
        bubbleOpacity: settings.desktopLyricBubbleOpacity,
        effectId: settings.desktopLyricEffect,
      );

  /// Pushes the current style to the overlay, baking the chosen bubble skin
  /// first when it has not been baked yet.
  Future<void> _applyDesktopStyle() async {
    final desktop = _desktopLyric;
    if (desktop == null) return;
    final settings = ref.read(musicDesktopLyricsSettingsProvider);
    final bubblePath = await bakedDesktopLyricSkinPath(
      settings.desktopLyricBubbleSkin,
      ref.read(appPathsProvider).cacheRoot,
    );
    await desktop.setStyle(_desktopStyle(settings, bubblePath));
  }

  /// Pushes the current secondary-track and single-line choices to the
  /// overlay — both the lyric group's toggles and the desktop pane's feed it.
  Future<void> _applyDesktopDisplayOptions() async {
    final desktop = _desktopLyric;
    if (desktop == null) return;
    final lyric = ref.read(musicLyricsSettingsProvider);
    final singleLine = ref.read(musicDesktopLyricsSettingsProvider).desktopLyricSingleLine;
    await desktop.setDisplayOptions(
      audio.LyricDisplayOptions(
        showTranslation: lyric.showTranslation,
        showRomanization: lyric.showRomanization,
        swapTranslationAndRomanization: lyric.swapLyricSecondary,
        singleLine: singleLine,
      ),
    );
  }

  /// The overlay context menu's host actions: every item that concerns the
  /// app's own settings. The transport-level verbs (previous / toggle / next
  /// / close / lock / unlock) never reach here — the controller runs them.
  Future<void> _onDesktopHostAction(audio.DesktopLyricAction action) async {
    final desktopSettings = ref.read(musicDesktopLyricsSettingsProvider.notifier);
    final lyricSettings = ref.read(musicLyricsSettingsProvider.notifier);
    final lyric = ref.read(musicLyricsSettingsProvider);
    final desktop = ref.read(musicDesktopLyricsSettingsProvider);

    switch (action) {
      case audio.DesktopLyricAction.fontSmaller:
        await desktopSettings.setDesktopLyricFontSize(desktop.desktopLyricFontSize - 2);
      case audio.DesktopLyricAction.fontLarger:
        await desktopSettings.setDesktopLyricFontSize(desktop.desktopLyricFontSize + 2);
      case audio.DesktopLyricAction.bubbleOff:
        await desktopSettings.setDesktopLyricBubbleSkin('');
      case audio.DesktopLyricAction.bubbleSkinSpace:
        await desktopSettings.setDesktopLyricBubbleSkin('space');
      case audio.DesktopLyricAction.bubbleSkinOcean:
        await desktopSettings.setDesktopLyricBubbleSkin('ocean');
      case audio.DesktopLyricAction.bubbleSkinSnow:
        await desktopSettings.setDesktopLyricBubbleSkin('snow');
      case audio.DesktopLyricAction.bubbleSkinRomance:
        await desktopSettings.setDesktopLyricBubbleSkin('romance');
      case audio.DesktopLyricAction.bubbleSkinForest:
        await desktopSettings.setDesktopLyricBubbleSkin('forest');
      case audio.DesktopLyricAction.seekLyricBack:
        await lyricSettings.setLyricOffsetMs(lyric.lyricOffsetMs - 500);
      case audio.DesktopLyricAction.seekLyricForward:
        await lyricSettings.setLyricOffsetMs(lyric.lyricOffsetMs + 500);
      case audio.DesktopLyricAction.resetLyricOffset:
        await lyricSettings.setLyricOffsetMs(0);
      case audio.DesktopLyricAction.toggleTranslation:
        await lyricSettings.setShowTranslation(value: !lyric.showTranslation);
      case audio.DesktopLyricAction.toggleRomanization:
        await lyricSettings.setShowRomanization(value: !lyric.showRomanization);
      case audio.DesktopLyricAction.toggleTraditional:
        await lyricSettings.setTraditionalizeLyric(value: !lyric.traditionalizeLyric);
      case audio.DesktopLyricAction.toggleSingleLine:
        await desktopSettings.setDesktopLyricSingleLine(value: !desktop.desktopLyricSingleLine);
      case audio.DesktopLyricAction.openSettings:
        unawaited(_openDesktopLyricSettings());
      // Transport-level: the controller handled it before forwarding.
      case audio.DesktopLyricAction.previous:
      case audio.DesktopLyricAction.toggle:
      case audio.DesktopLyricAction.next:
      case audio.DesktopLyricAction.close:
      case audio.DesktopLyricAction.lock:
      case audio.DesktopLyricAction.unlock:
        break;
    }
  }

  /// The overlay's 更多设置: the settings surface lives in the app's main
  /// window, which may be hidden to the tray while only the overlay is up —
  /// surface it first, then push the desktop-lyric pane.
  Future<void> _openDesktopLyricSettings() async {
    final window = ref.read(appWindowContextProvider);
    final context = rootNavigatorKey.currentContext;

    if (window.isMain) {
      try {
        await window.host.restore();
        await window.host.show();
      } on Object {
        // A window backend that refuses the show still gets the pane: the
        // router below works on a visible window too.
      }
    }

    if (context == null || !context.mounted) {
      appLog.forCategory('music.playback').warning('the desktop lyric settings door found no window to open');
      return;
    }

    final groups = navigationOf(ref.read(selectedModuleProvider)).settingsGroups;
    final group = settingsGroupOf(groups, SettingsSection.musicDesktopLyric);
    if (group != null) ref.read(settingsCategoryProvider.notifier).setCategoryKey(group.labelKey);
    ref.read(settingsSectionProvider.notifier).setSection(SettingsSection.musicDesktopLyric);
    ref.read(settingsSectionOpenProvider.notifier).setOpen(true);

    settingsSectionStandsAlone = true;
    unawaited(context.push(SettingsSectionRoute(section: SettingsSection.musicDesktopLyric.name).location));
  }

  /// Sends the sound-effect chain to this instance's engine.
  ///
  /// The chain rides the `af` list option as one `lavfi=[…]` entry — the
  /// adapter replaces the list entry-by-entry, which is the only way a
  /// comma-heavy graph survives. The handle remembers applied options and
  /// replays them if the engine rebuilds, so the effect survives a backend
  /// swap without this controller's help. A chain change never interrupts
  /// the playing song: `af` applies on the live instance.
  bool _eqPending = false;
  Timer? _eqDebounce;

  /// The mpv_audio engine behind the current handle, when there is one.
  /// The handle-layer seams (`applyEngineOptions`, `listAudioDevices`)
  /// speak the generic dialect; the effects chain, the pitch control, the
  /// device picker and the FFT taps are the engine's own, reached here.
  MpvAudioPlayerAdapter? get _engineAdapter {
    final adapter = _audio.handle?.adapter;
    return adapter is MpvAudioPlayerAdapter ? adapter : null;
  }

  void _applyEq(MusicEqConfig eq, {bool immediate = false, bool? loudnessNormalization}) {
    // While the A/B button is held, nothing but the bypass itself writes
    // the chain — a slider drag during the hold must not leak into the
    // comparison.
    if (_compareBypass) return;
    final handle = _audio.handle;
    if (handle == null) {
      // No engine yet; the next track's first state reapplies.
      _eqPending = true;
      return;
    }
    // A slider drag arrives as a burst of states; only the settled value
    // reaches mpv, so the filter chain is not rebuilt per pixel.
    if (!immediate) {
      _eqDebounce?.cancel();
      _eqDebounce = Timer(const Duration(milliseconds: 250), () => _applyEq(eq, immediate: true));
      return;
    }
    final generation = _generation;
    final engine = _engineAdapter?.player;
    if (engine == null) {
      // An engine that is not the mpv_audio backend has no typed chain;
      // the page is told instead of the switch sitting on over plain sound.
      if (ref.mounted) ref.read(musicEqApplyFailedProvider.notifier).failed = true;
      return;
    }
    final normalize =
        loudnessNormalization ?? (ref.mounted && ref.read(musicPlaybackSettingsProvider).loudnessNormalize);
    unawaited(
      engine
          .setAudioEffects(musicEqAudioEffects(eq, loudnessNormalization: normalize))
          .then<void>((_) async {
            if (!_isCurrent(generation)) return;
            // The chain took; the preamp rides the engine's native gain.
            ref.read(musicEqApplyFailedProvider.notifier).failed = false;
            // Zeroed when the chain is off: the A/B bypass must lift the
            // preamp with the chain, or the comparison hears a lifted original.
            await engine.setVolumeGain(eq.enabled ? eq.preampDb : 0);
          })
          .catchError((Object _) {
            if (_isCurrent(generation)) ref.read(musicEqApplyFailedProvider.notifier).failed = true;
          }),
    );
    // The pitch node is the engine's first-class control, not a filter.
    unawaited(engine.setPitch(musicEqPitchRate(eq)).catchError((Object _) {}));
  }

  /// Sends the pitch-compensation choice to this instance's engine — the
  /// reference's `audio.preservesPitch`, which mpv spells
  /// `audio-pitch-correction`: on, a changed speed stretches time and keeps
  /// the pitch; off, it behaves like a tape deck and the pitch follows.
  /// Like the effect chain, the handle replays the option if the engine
  /// rebuilds.
  bool _pitchPending = false;

  /// Re-applies the stored output device onto a new engine instance; a choice
  /// made before the first track waits for the handle like the others.
  bool _devicePending = false;

  void _applyAudioDevice() {
    // The facade, not the bare store: a closed store reads as "no choice",
    // the engine keeps its default instead of throwing through init.
    final stored = readMusicPref(kMusicAudioDeviceKey);
    if (stored == null || stored.isEmpty) return;
    final engine = _engineAdapter?.player;
    if (engine == null) {
      _devicePending = true;
      return;
    }
    unawaited(
      engine.setAudioDevice(Device(name: stored, description: '')).catchError((Object _) {
        // An engine without the device keeps its own default.
      }),
    );
  }

  /// The engine's audio output devices, current one marked; empty when this
  /// backend has no device picker.
  Future<List<PlayerAudioDevice>> audioDevices() async {
    final engine = _engineAdapter?.player;
    if (engine == null) return const <PlayerAudioDevice>[];
    return <PlayerAudioDevice>[
      for (final device in engine.state.output.audioDevices)
        PlayerAudioDevice(
          name: device.name,
          description: device.description,
          selected: device.name == engine.state.output.audioDevice.name,
        ),
    ];
  }

  /// Sends the sound to [name] — an mpv `audio-device` value straight from
  /// [PlayerAudioDevice.name] — and remembers the choice for the next boot.
  Future<void> selectAudioDevice(String name) async {
    final engine = _engineAdapter?.player;
    if (engine == null) return;
    // The module's pref plumbing: a closed store loses the write instead of
    // throwing through the controller (and past the device-menu invalidate
    // below).
    await writeMusicPref(kMusicAudioDeviceKey, name);
    try {
      await engine.setAudioDevice(Device(name: name, description: ''));
    } on Object {
      // The choice is stored; the engine that refused keeps its default.
    }
  }

  void _applyPitchCorrection(bool preservesPitch) {
    final engine = _engineAdapter?.player;
    if (engine == null) {
      _pitchPending = true;
      return;
    }
    unawaited(
      engine.setPitchCorrection(preservesPitch).catchError((Object _) {
        // An engine without the control just keeps its own behaviour.
      }),
    );
  }

  /// While the A/B compare button is held, the whole chain steps aside so
  /// the listener hears the untouched mix; release restores the settled
  /// configuration immediately (no debounce — the ear compares best when
  /// the switch back is instant).
  bool _compareBypass = false;

  void setCompareBypass({required bool bypass}) {
    if (_compareBypass == bypass) return;

    // A held bypass cancels a queued apply, and a queued apply that lands
    // while the button is held must not wipe the bypass. Order matters:
    // the chain is pushed while the flag still lets it through, then the
    // flag swallows everything else until release.
    if (bypass) {
      final eq = ref.read(musicEqProvider);
      // The comparison hears the untouched mix: the normalizer steps aside
      // with the chain, or the A/B would compare against an evened mix.
      _applyEq(eq.copyWith(enabled: false, analysis: false), immediate: true, loudnessNormalization: false);
      _compareBypass = true;
      _eqDebounce?.cancel();
    } else {
      _compareBypass = false;
      _applyEq(ref.read(musicEqProvider), immediate: true);
    }
  }

  /// The lock screen's bridge, created on first use with this controller's
  /// own transport verbs — the same verbs the bar and the hotkeys speak.
  MusicMediaActivityBridge _ensureActivity() {
    final existing = _mediaActivity;
    if (existing != null) return existing;
    return _mediaActivity = MusicMediaActivityBridge(
      audio: _audio,
      enabled: () => ref.read(musicLyricsSettingsProvider).lockScreenLyrics,
      play: playCurrent,
      pause: pause,
      next: next,
      previous: previous,
      seek: seek,
      fetchArtwork: _fetchActivityArtwork,
    );
  }

  /// Fetches a cover for the lock screen's artwork store: the app's own
  /// transport (the same profile the audio cache rides), a 4 MB ceiling —
  /// lock-screen artwork never needs more — and null on any failure. The
  /// package treats a miss as the default artwork, so this never throws
  /// across the seam.
  Future<Uint8List?> _fetchActivityArtwork(Uri uri) async {
    LiveStreamedResponse? response;
    try {
      final http = ref.read(networkFactoryProvider).create(profile: ClientProfile.api);
      response = await http.open(LiveRequest.get(uri, timeout: const Duration(seconds: 20)));
      if (response.statusCode != 200) return null;
      final buffer = BytesBuilder(copy: false);
      await for (final chunk in response.stream) {
        buffer.add(chunk);
        if (buffer.length > 4 * 1024 * 1024) return null;
      }
      return buffer.takeBytes();
    } on Object {
      return null;
    } finally {
      try {
        await response?.close();
      } on Object {
        // A failed close costs nothing — the transport owns the socket.
      }
    }
  }

  /// The overlay controller, created on first use with the current style.
  audio.DesktopLyricController _desktopController() {
    final existing = _desktopLyric;
    if (existing != null) return existing;
    final desktopSettings = ref.read(musicDesktopLyricsSettingsProvider);
    final lyricSettings = ref.read(musicLyricsSettingsProvider);
    final desktop = audio.DesktopLyricController(
      _audio,
      style: _desktopStyle(desktopSettings, ''),
      showTranslation: lyricSettings.showTranslation,
      showRomanization: lyricSettings.showRomanization,
      showTraditional: lyricSettings.traditionalizeLyric,
      onHostAction: (action) {
        // Same digest as every engine call: the overlay window can be closed
        // out from under the handler.
        unawaited(_onDesktopHostAction(action).catchError((Object _) {}));
      },
    );
    _desktopLyric = desktop;
    // The overlay has its own close and lock buttons: following its stream
    // keeps the saved choice (and the menu's check marks) honest when the
    // viewer reaches for the window instead of the settings page.
    final generation = _generation;
    _desktopVisibleChanges = desktop.visibleChanges.listen(
      (visible) {
        if (!_isCurrent(generation)) return;
        unawaited(ref.read(musicDesktopLyricsSettingsProvider.notifier).setDesktopLyrics(visible: visible));
      },
      // A dead stream freezes the overlay's check marks against the window's
      // real state (the engine state stream's same net).
      onError: (Object error) {
        appLog
            .forCategory('music.playback')
            .warning('the desktop lyric visibility stream failed', fields: {'error': '$error'});
      },
    );
    _desktopLockChanges = desktop.lockedChanges.listen(
      (locked) {
        if (!_isCurrent(generation)) return;
        unawaited(ref.read(musicDesktopLyricsSettingsProvider.notifier).setDesktopLyricLocked(locked: locked));
      },
      onError: (Object error) {
        appLog
            .forCategory('music.playback')
            .warning('the desktop lyric lock stream failed', fields: {'error': '$error'});
      },
    );
    if (desktopSettings.desktopLyricLocked) {
      unawaited(desktop.setLocked(locked: true));
    }
    if (lyricSettings.swapLyricSecondary || desktopSettings.desktopLyricSingleLine) {
      unawaited(
        desktop.setDisplayOptions(
          audio.LyricDisplayOptions(
            showTranslation: lyricSettings.showTranslation,
            showRomanization: lyricSettings.showRomanization,
            swapTranslationAndRomanization: lyricSettings.swapLyricSecondary,
            singleLine: desktopSettings.desktopLyricSingleLine,
          ),
        ),
      );
    }
    // The saved skin bakes outside the constructor: the overlay's first push
    // under a warm cache already carries the bubble.
    unawaited(_applyDesktopStyle().catchError((Object _) {}));
    return desktop;
  }

  /// Reopens the overlay on the next run when the viewer left it on. It never
  /// prompts: the permission round trip belongs to [toggleDesktopLyric], and a
  /// restored overlay that cannot draw simply stays hidden.
  Future<void> _restoreDesktopLyric() async {
    if (_desktopRestoreAttempted || _desktopLyric != null || !ref.mounted || _module != AppModule.music) return;
    final generation = _generation;
    if (!ref.read(musicDesktopLyricsSettingsProvider).desktopLyrics) return;
    // A window with no song under it is noise; the lyric overlay follows the
    // first track, and the explicit toggle shows it without one.
    if (_audio.state.track == null) return;
    // State ticks can call here repeatedly while permission is pending. One
    // attempt owns the restore; _desktopController also reuses any controller
    // an explicit toggle created in the meantime.
    _desktopRestoreAttempted = true;
    try {
      final desktop = _desktopController();
      if (!await desktop.hasPermission()) return;
      if (!_isCurrent(generation) || !ref.read(musicDesktopLyricsSettingsProvider).desktopLyrics) return;
      await desktop.show();
    } on Object {
      // No overlay window on this platform.
    }
  }

  /// The queue, in order.
  List<audio.MusicTrack> queue() => _audio.queue.tracks;

  /// The queue positions in the order they will play: list order, or the
  /// materialized shuffle when random. The current song sits at
  /// `playOrder().indexOf(state.index)`.
  List<int> playOrder() => _audio.queue.mode == audio.PlayMode.random
      ? _audio.queue.shuffleOrder
      : List<int>.generate(_audio.queue.length, (index) => index);

  /// The queue's ask counter, bumped by every viewer-intent change —
  /// playAll, play, playTrack-through-queue loads. The boot's restore walk
  /// reads it between its awaits: a pick the viewer made while the restore
  /// was in flight wins, and the restore's remaining steps stand down.
  int _queueEpoch = 0;

  /// Replaces the queue with [tracks], starting on [index] and playing.
  ///
  /// Replaying the list already in the queue keeps the random pool unless the
  /// auto-clean setting asks for a clear — the reference's
  /// `if (isAutoCleanPlayedList || prevListId != listId) clearPlayedList()`.
  Future<void> playAll(Iterable<audio.MusicTrack> tracks, {int index = 0}) async {
    final incoming = List<audio.MusicTrack>.of(tracks);
    // An empty ask has nothing to queue and nothing to clamp an index
    // against — the clamp's upper limit would be -1 and `num.clamp` throws
    // on that. Today's callers all guard; this is the method's own floor.
    if (incoming.isEmpty) return;
    _queueEpoch++;

    if (incoming.isNotEmpty && _sameQueue(incoming)) {
      // Both handoffs clamp alike: a link-carried index (a songlist link
      // hands one straight through) must not run past either engine path.
      await _pick(index.clamp(0, incoming.length - 1));
      return;
    }

    await _safeEngine(() => _audio.setQueue(incoming, startIndex: index.clamp(0, incoming.length - 1)));
    _holdSound();
  }

  /// Plays [track], adding it to the queue when it is not there yet.
  Future<void> play(audio.MusicTrack track) async {
    final existing = _audio.queue.indexOfTrack(track);

    if (existing >= 0) {
      await _pick(existing);
      return;
    }

    _queueEpoch++;
    await _safeEngine(() => _audio.playTrack(track));
    _holdSound();
  }

  /// The engine's hold on the app's sound: a song starting claims it —
  /// hushing a live window or a take the viewer left running — and a pause
  /// lets it go. The pause verb is the engine's own, so a hush lands on
  /// whatever the engine holds when it lands.
  static const AudioOwner _soundOwner = AudioOwner(AudioOwnerKind.music, 'music');

  void _holdSound({bool? playing}) {
    final arbiter = ref.read(audioArbiterProvider.notifier);
    final isPlaying = playing ?? _audio.state.playing;
    if (isPlaying) {
      // The arbiter table is the source of truth: a displaced owner may claim
      // again on resume, while repeated position states never duplicate a hold.
      if (arbiter.state.containsKey(_soundOwner)) return;
      unawaited(arbiter.claim(_soundOwner, () => Future<void>.value(_audio.pause())));
    } else {
      _releaseSound();
    }
  }

  void _releaseSound() {
    ref.read(audioArbiterProvider.notifier).release(_soundOwner);
  }

  /// Plays the queue entry at [index].
  Future<void> playAt(int index) async {
    _queueEpoch++;
    _pendingSeekKey = null;
    await _pick(index);
  }

  /// Picks an in-queue entry, applying the played-list rule: with the
  /// auto-clean setting on, random mode rebuilds the shuffle so every song
  /// re-enters the pool — the reference's clearPlayedList on same-list picks.
  Future<void> _pick(int index) async {
    if (ref.read(musicPlaybackSettingsProvider).autoCleanPlayedList && _audio.queue.mode == audio.PlayMode.random) {
      await _safeEngine(() => _audio.setQueue(_audio.queue.tracks, startIndex: index));
      _holdSound();
      return;
    }

    await _safeEngine(() => _audio.playAt(index));
    _holdSound();
  }

  /// Whether [tracks] is the queue already in place (same songs, same order).
  bool _sameQueue(List<audio.MusicTrack> tracks) {
    final current = _audio.queue.tracks;

    if (current.length != tracks.length) {
      return false;
    }

    for (var i = 0; i < current.length; i++) {
      if (current[i] != tracks[i]) {
        return false;
      }
    }

    return true;
  }

  /// Puts [track] right after the current one.
  Future<void> playNext(audio.MusicTrack track) async {
    _queueEpoch++;
    _pendingSeekKey = null;
    await _safeEngine(() => _audio.playTrack(track, insertNext: true));
  }

  /// Puts [tracks] right after the current one, in their list order — the
  /// batch form of [playNext], one queue edit instead of one resolve per
  /// row. A queue with nothing in it takes the first pick as its opener and
  /// the rest behind it, what the single verb does on an idle player; the
  /// picks are not resolved here, the engine reads each one when its turn
  /// comes.
  Future<void> playNextMany(Iterable<audio.MusicTrack> tracks) async {
    final picked = List<audio.MusicTrack>.of(tracks);
    if (picked.isEmpty) return;
    await _safeEngine(() async {
      if (state.queueLength <= 0) {
        await _audio.playTrack(picked.first);
        if (picked.length > 1) await _audio.enqueueAll(picked.sublist(1), next: true);
        return;
      }
      await _audio.enqueueAll(picked, next: true);
    });
  }

  /// Appends [track] to the end of the queue without interrupting the song
  /// on air; an empty queue starts playing it.
  Future<void> addToQueueEnd(audio.MusicTrack track) => addManyToQueueEnd([track]);

  /// Batch form of [addToQueueEnd]: appends [tracks] in list order to the
  /// queue's tail, never stealing the current song's playback.
  Future<void> addManyToQueueEnd(Iterable<audio.MusicTrack> tracks) async {
    final incoming = List<audio.MusicTrack>.of(tracks);
    if (incoming.isEmpty) return;
    await _safeEngine(() async {
      if (state.queueLength <= 0) {
        await _audio.playTrack(incoming.first);
        if (incoming.length > 1) await _audio.enqueueAll(incoming.sublist(1));
        _holdSound();
      } else {
        await _audio.enqueueAll(incoming);
      }
    });
    if (ref.mounted) await _saveQueue();
  }

  /// The fade lengths this controller works with, read off the settings:
  /// the transition a song change takes, and the fixed breath a pause or a
  /// resume takes whenever any fade is on.
  Duration get _transitionFadeDuration =>
      Duration(seconds: ref.read(musicPlaybackSettingsProvider).transitionFadeSeconds);

  Duration get _pauseFadeDuration => ref.read(musicPlaybackSettingsProvider).transitionFadeSeconds > 0
      ? MusicPlaybackSettings.kMusicPauseFade
      : Duration.zero;

  /// A ramp step's engine write — the same digest every engine call here
  /// takes: a superseded or disposed engine swallows the error.
  Future<void> _applyFadedVolume(double volume) async {
    try {
      await _audio.setVolume(volume);
    } on Object {
      // A ramp's tail can outlive its engine.
    }
  }

  /// The fade bookkeeping a state tick carries: the arrival fade-in when a
  /// song starts sounding, and the end-of-song fade-out timed to land
  /// exactly on an automatic advance.
  ///
  /// The engine loads one file at a time, so this is an edge fade, not the
  /// two-stream crossfade a station mixer runs — the outgoing song falls
  /// silent as it ends and the incoming one rises from silence. The
  /// engine's own weak gapless keeps the output device open across the
  /// file change, so what remains of the seam is what the fade covers.
  void _transitionFade(audio.AudioPlaybackState next) {
    final fader = _fader;
    if (fader == null) return;
    final fade = _transitionFadeDuration;
    final track = next.track;
    final key = track == null ? null : musicTrackKey(track);
    if (key != _fadeTrackKey) {
      // A song change: the old song's ramps stop with it. The arrival fade
      // waits for the new song's first sounding tick — the track flip
      // itself lands while the engine still plays the previous file, the
      // same guard _trackProgress speaks.
      _fadeTrackKey = key;
      _fadeInArmedFor = null;
      _fadeEndArmed = false;
      if (fade <= Duration.zero && fader.isActive) fader.snap();
      return;
    }
    if (fade <= Duration.zero) {
      if (fader.isActive) fader.snap();
      return;
    }
    if (key == null || next.loading) return;
    final durationMs = next.duration.inMilliseconds;
    final positionMs = next.position.inMilliseconds;
    // The end-of-song fade: armed once per song when the advance is close
    // enough that the ramp lands exactly on the song's end, and the
    // engine's own auto-advance (or the pause-after-current verb) takes
    // over from a full-silence hand-off.
    if (next.playing && durationMs > fade.inMilliseconds * 2 && positionMs >= durationMs - fade.inMilliseconds) {
      if (!_fadeEndArmed) {
        _fadeEndArmed = true;
        unawaited(fader.fadeOut(Duration(milliseconds: (durationMs - positionMs).clamp(0, fade.inMilliseconds))));
      }
      return;
    }
    // ...and disarmed when the position walks back out of the window — a
    // seek back, mostly — with the engine volume restored at once.
    if (_fadeEndArmed && durationMs > 0 && positionMs < durationMs - fade.inMilliseconds - 2000) {
      _fadeEndArmed = false;
      fader.snap();
    }
    // The arrival — or a single-loop's restart, which re-enters this tick
    // with the same key and a reset position — rises from silence.
    if (next.playing && positionMs < 300) {
      final restart = _fadeEndArmed;
      _fadeEndArmed = false;
      if (_fadeInArmedFor != key || restart) {
        _fadeInArmedFor = key;
        unawaited(fader.fadeIn(fade));
      }
    }
  }

  /// Pauses the engine, taking the fixed breath the fade setting asks for:
  /// the sound settles to silence first, and the engine stops in quiet —
  /// the listener's volume is back at full the moment the pause lands, so
  /// the resume verb owns the whole rise.
  Future<void> _fadeThenPause() async {
    final breath = _pauseFadeDuration;
    final fader = _fader;
    if (breath <= Duration.zero || fader == null) {
      await _safeEngine(_audio.pause);
      return;
    }
    await fader.fadeOut(breath);
    await _safeEngine(_audio.pause);
    fader.snap();
  }

  /// The resume's rise — the counterpart of [_fadeThenPause]'s breath.
  void _startResumeFade() {
    final breath = _pauseFadeDuration;
    if (breath <= Duration.zero) return;
    unawaited(_fader?.fadeIn(breath) ?? Future<void>.value());
  }

  // Every verb below is fired unawaited from pages, bars and panels: an
  // engine swapping or tearing down under a tap must not become an unhandled
  // zone error — the same rule the hotkey path already speaks at its own door.

  @override
  Future<void> playCurrent() async {
    _queueEpoch++;
    _pendingSeekKey = null;
    await _safeEngine(_audio.play);
    _startResumeFade();
    _holdSound();
  }

  @override
  Future<void> pause() async {
    _queueEpoch++;
    _pendingSeekKey = null;
    await _fadeThenPause();
    _holdSound(playing: false);
  }

  @override
  Future<void> toggle() async {
    _queueEpoch++;
    _pendingSeekKey = null;
    if (_audio.state.playing) {
      await _fadeThenPause();
    } else {
      await _safeEngine(_audio.play);
      _startResumeFade();
    }
    _holdSound();
  }

  @override
  Future<void> next() async {
    _queueEpoch++;
    _pendingSeekKey = null;
    await _safeEngine(_audio.next);
    _holdSound();
  }

  @override
  Future<void> previous() async {
    _queueEpoch++;
    _pendingSeekKey = null;
    await _safeEngine(_audio.previous);
    _holdSound();
  }

  @override
  Future<void> seek(Duration position) async {
    _pendingSeekKey = null;
    await _safeSeek(position);
  }

  /// The volume's preference write trails the drag: the engine hears every
  /// step at once, and the store lands one write when the drag settles —
  /// a slider drag answers once per tick, and one preference write per
  /// pixel is the kind of housekeeping a tick must not carry.
  Timer? _volumeSave;

  @override
  Future<void> setVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    _volumeIntent++;
    _desiredVolume = clamped;
    final fader = _fader;
    if (fader != null && fader.isActive) {
      // A ramp owns the engine's volume property right now; retargeting it
      // keeps the fade while the new volume lands on the very next tick.
      fader.volume = clamped;
    } else {
      await _safeEngine(() => _audio.setVolume(clamped));
    }
    _volumeSave?.cancel();
    _volumeSave = Timer(const Duration(milliseconds: 300), () {
      _volumeSave = null;
      unawaited(ref.read(musicPlaybackSettingsProvider.notifier).setVolume(clamped));
    });
  }

  Future<void> _applyEnginePrefs() async {
    final generation = _generation;
    final controller = _audio;
    // The replay lands the listener's full volume; a ramp the swap
    // interrupted has nothing left to fade.
    _fader?.snap();
    try {
      await controller.setVolume(_desiredVolume);
      if (!_isCurrent(generation)) return;
      await controller.setRate(_desiredRate);
    } on Object {
      // A rebuilt engine may disappear while its preferences are replayed.
    }
  }

  Future<void> _applyMute() async {
    if (!ref.mounted) return;
    final buildGeneration = _generation;
    final controller = _audio;
    final muted = _effectivelyMuted;
    try {
      await controller.setMute(muted: muted);
    } on Object {
      // A refused mute does not make the current song unplayable.
      return;
    }
    // An out-of-order completion can leave the adapter on an older verdict,
    // so the run follows the intent that landed last. Comparing counters
    // re-ran on any overlap, and two asks could keep waking each other in a
    // microtask chain that never converged (the window-close freeze); the
    // value comparison settles as soon as the adapter matches the intent.
    if (_isCurrent(buildGeneration) && _effectivelyMuted != muted) unawaited(_applyMute());
  }

  @override
  Future<void> setMuted({required bool muted}) async {
    _localMuted = muted;
    if (!muted && ref.read(playbackSettingsProvider).globalMute) {
      unawaited(ref.read(playbackSettingsProvider.notifier).setGlobalMute(value: false));
    }
    await _applyMute();
  }

  Future<void> setRate(double rate) async {
    _rateIntent++;
    _desiredRate = rate;
    await _safeEngine(() => _audio.setRate(rate));
    // The engine call above can outlive the controller (hotkeys and the
    // open API fire these unawaited); a disposed Ref cannot be asked again.
    if (!ref.mounted) return;
    await ref.read(musicPlaybackSettingsProvider.notifier).setPlaybackRate(rate);
  }

  /// Starts, replaces or clears the sleep timer.
  void setSleepTimer(Duration? duration) => _audio.setSleepTimer(duration);

  /// Pauses when the current song ends — the reference's
  /// 定时停止「播完当前歌曲」; one-shot, and replaces a timed sleep timer.
  void setPauseAfterCurrentTrack({required bool enabled}) => _audio.setPauseAfterCurrentTrack(enabled: enabled);

  /// Moves the lyric delay; the preference keeps it for the next run.
  Future<void> setLyricOffset(Duration offset) async {
    _audio.setLyricOffset(offset);
    await ref.read(musicLyricsSettingsProvider.notifier).setLyricOffsetMs(offset.inMilliseconds);
  }

  /// Drops the queue entry at [index].
  Future<void> removeAt(int index) async {
    await _audio.removeAt(index);
    if (!ref.mounted) return;
    await _saveQueue();
  }

  /// Drops several queue entries — the queue view's batch cleanups (已播放,
  /// 已失效). Removal runs tail first, so each index stays true against the
  /// list the caller read; the cursor follows the engine's own rule and the
  /// song on air keeps playing through the batch.
  Future<void> removeIndices(Iterable<int> indices) async {
    final ordered = indices.where((index) => index >= 0).toList()..sort((a, b) => b.compareTo(a));
    if (ordered.isEmpty) return;
    for (final index in ordered) {
      await _audio.removeAt(index);
    }
    // removeAt's rule: the awaits above can outlive the controller, and a
    // disposed Ref cannot be asked again.
    if (!ref.mounted) return;
    ref.read(musicQueueRevisionProvider.notifier).bump();
    await _saveQueue();
  }

  /// Promotes the queue entry at [index] to just after the song on air —
  /// the queue row's 下一首播放. The engine's move rebuilds the shuffle with
  /// the playing song at its head, so the promotion holds in random mode too,
  /// where dragging is not offered.
  Future<void> playNextFromQueue(int index) async {
    final playing = _audio.queue.index;
    if (playing < 0 || index == playing) return;
    await moveInQueue(index, playing + 1);
  }

  /// Moves a queue entry; the playing song keeps playing wherever it lands.
  Future<void> moveInQueue(int from, int to) async {
    await _audio.moveInQueue(from, to);
    // A move keeps the track, its index and the length, so the engine's
    // snapshot compares equal to the last one; the revision is what tells a
    // queue view the order changed. The await above can outlive the
    // controller — removeAt's rule applies here too.
    if (!ref.mounted) return;
    ref.read(musicQueueRevisionProvider.notifier).bump();
    await _saveQueue();
  }

  /// Empties the queue and stops.
  Future<void> clearQueue() async {
    await _audio.clearQueue();
    if (!ref.mounted) return;
    await _saveQueue();
  }

  void setMode(audio.PlayMode mode) => _audio.setPlayMode(mode);

  /// The current track's lyric, fetched through its source and parsed; empty
  /// when the song has none.
  Future<audio.LyricDocument> loadLyric({bool force = false}) => _audio.loadCurrentLyric(force: force);

  /// Points [track] at the lyric file at [path], remembering the text so the
  /// association survives a restart; false when the file is unreadable or has
  /// no lyric in it.
  Future<bool> associateLyricFile(audio.MusicTrack track, String path) async {
    try {
      return await _applyLyricText(track, _decodeLyricText(await File(path).readAsBytes()));
    } on Object {
      return false;
    }
  }

  /// Searches every platform for songs matching [keyword], so a viewer can
  /// pick the lyric of the right recording — one platform's index often
  /// misses the very recording another holds. A refusal still counts as an
  /// empty answer (the dialog shows what any surviving platform holds), but
  /// it is noted like a 换源 walk's: a bare `null` is exactly the swallow
  /// that kept two lyric paths broken without a line on disk.
  Future<List<audio.MusicTrack>> searchLyricCandidates(String keyword) async {
    final query = keyword.trim();
    if (query.isEmpty) return const [];
    final sources = ref.read(musicSourceListProvider);
    final pages = await Future.wait([
      for (final source in sources)
        source.search(query, pageSize: 12).then<audio.MusicSourcePage<audio.MusicTrack>?>((page) => page).catchError((
          Object error,
          StackTrace stackTrace,
        ) {
          noteMusicSourceSilence('${source.id} lyric candidates', error, stackTrace);
          return null;
        }),
    ]);
    final seen = <String>{};
    return [
      for (var i = 0; i < pages.length; i++)
        for (final track in pages[i]?.items ?? const <audio.MusicTrack>[])
          if (seen.add('${track.sourceId}:${track.id}')) track,
    ];
  }

  /// Uses [candidate]'s lyric for [track] — the song on screen — remembering
  /// it the way a manually linked file is; false when it has no lyric. The
  /// lyric is asked of [candidate]'s own platform, not the active one: a
  /// candidate found on another source was the whole point of the search.
  Future<bool> useLyricFrom(audio.MusicTrack track, audio.MusicTrack candidate) async {
    try {
      var own = ref.read(musicSourceProvider);
      for (final source in ref.read(musicSourceListProvider)) {
        if (source.id == candidate.sourceId) own = source;
      }
      final payload = await own.resolveLyric(candidate);
      if (payload == null) return false;
      final translation = payload.translation?.trim() ?? '';
      final text = [payload.lyric, if (translation.isNotEmpty) translation].join('\n');
      return await _applyLyricText(track, text);
    } on Object {
      return false;
    }
  }

  /// Stores [text] as [track]'s lyric and hands the parsed document to the
  /// engine; false when the text has no lyric in it.
  Future<bool> _applyLyricText(audio.MusicTrack track, String text) async {
    if (text.trim().isEmpty) return false;
    await ref.read(musicLyricOverridesProvider.notifier).set(track, text);
    _lyricOverrideKey = musicTrackKey(track);
    _audio.setLyricOverride(track, const audio.LrcParser().parse(text));
    return true;
  }

  /// Returns [track] to its source's lyric, dropping the association.
  Future<void> clearLyricOverride(audio.MusicTrack track) async {
    await ref.read(musicLyricOverridesProvider.notifier).remove(track);
    _audio.setLyricOverride(track, null);
  }

  static String _decodeLyricText(List<int> bytes) {
    var start = 0;

    if (bytes.length >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF) {
      start = 3;
    }

    final body = start == 0 ? bytes : bytes.sublist(start);

    try {
      return const Utf8Decoder().convert(body);
    } on FormatException {
      return latin1.decode(body);
    }
  }

  /// Shows or hides the desktop lyric overlay and remembers the choice; false
  /// means the host has no overlay window (or the viewer refused the
  /// permission).
  Future<bool> toggleDesktopLyric() async {
    final desktop = _desktopController();
    try {
      final visible = await desktop.toggle();
      // The native toggle above can outlive the controller; the choice then
      // just stays unremembered for this run.
      if (!ref.mounted) return visible;
      await ref.read(musicDesktopLyricsSettingsProvider.notifier).setDesktopLyrics(visible: visible);
      return visible;
    } on Object {
      // A host without the overlay plugin.
      return false;
    }
  }

  /// Shows or hides the overlay explicitly, so a switch that is out of sync
  /// with the native window still does what its new value says.
  Future<bool> setDesktopLyricVisible({required bool visible}) async {
    final existing = _desktopLyric;
    // Turning off an overlay that was never opened needs no controller; it
    // would only subscribe to the player for nothing.
    if (!visible && existing == null) {
      await ref.read(musicDesktopLyricsSettingsProvider.notifier).setDesktopLyrics(visible: false);
      return false;
    }
    final desktop = existing ?? _desktopController();
    try {
      if (visible) {
        final shown = await desktop.show();
        if (!ref.mounted) return shown;
        await ref.read(musicDesktopLyricsSettingsProvider.notifier).setDesktopLyrics(visible: shown);
        return shown;
      }
      await desktop.hide();
    } on Object {
      // A host without the overlay plugin.
    }
    if (!ref.mounted) return false;
    await ref.read(musicDesktopLyricsSettingsProvider.notifier).setDesktopLyrics(visible: false);
    return false;
  }

  /// Locks the overlay into click-through mode, or unlocks it.
  Future<void> setDesktopLyricLocked({required bool locked}) async {
    await ref.read(musicDesktopLyricsSettingsProvider.notifier).setDesktopLyricLocked(locked: locked);
    await _desktopLyric?.setLocked(locked: locked);
  }

  /// Steps the mode through the reference's four, in its order: one pass,
  /// list loop, single loop, shuffle.
  void cycleMode() => setMode(_nextMode(_audio.queue.mode));

  static audio.PlayMode _nextMode(audio.PlayMode mode) => switch (mode) {
    audio.PlayMode.list => audio.PlayMode.listLoop,
    audio.PlayMode.listLoop => audio.PlayMode.singleLoop,
    audio.PlayMode.singleLoop => audio.PlayMode.random,
    audio.PlayMode.random => audio.PlayMode.list,
  };

  /// Feeds the recently played list and keeps the queue for the next run.
  void _follow(audio.AudioPlaybackState next) {
    final track = next.track;
    // A queue restored for 打开时继续播放 is not something the viewer played:
    // only a track that is being opened or is running counts as listened to.
    final trackKey = track == null ? null : musicTrackKey(track);
    if (track != null && (next.playing || next.loading) && trackKey != _recentTrack) {
      _recentTrack = trackKey;
      unawaited(ref.read(musicRecentProvider.notifier).record(track));
    }
    if (trackKey != _savedTrack ||
        next.index != _savedIndex ||
        next.queueLength != _savedLength ||
        next.mode != _savedMode) {
      _savedTrack = trackKey;
      _savedIndex = next.index;
      _savedLength = next.queueLength;
      _savedMode = next.mode;
      unawaited(_saveQueue());
    }
    if (track != null) _applyLyricOverride(track);
  }

  /// Hands the engine the lyric the viewer associated with [track], once per
  /// track change; the parse is cheap and the engine keeps it by identity.
  void _applyLyricOverride(audio.MusicTrack track) {
    final key = musicTrackKey(track);
    if (key == _lyricOverrideKey) return;
    _lyricOverrideKey = key;
    final text = ref.read(musicLyricOverridesProvider)[key];
    if (text == null) return;
    _audio.setLyricOverride(track, const audio.LrcParser().parse(text));
  }

  Future<void> _saveQueue() {
    final store = ref.read(musicQueueStoreProvider);
    final tracks = List<audio.MusicTrack>.of(_audio.queue.tracks);
    final index = _audio.queue.index;
    final mode = _audio.queue.mode;
    // Capture each mutation now and land writes in that order; an older slow
    // preference write must not overwrite a newer reorder or mode.
    final write = _queueWrites.then((_) => store.write(tracks, index, mode));
    _queueWrites = write;
    return write;
  }

  /// Below this a stop is "the song was just opened", not a place to resume.
  static const int _minResumeMs = 5000;

  /// How close to the end counts as "played through", so the next open starts
  /// at the beginning instead of a second before the fade-out.
  static const int _resumeTailMs = 5000;

  /// How often a running position is written; a seek or pause writes at once.
  static const Duration _progressWriteInterval = Duration(seconds: 10);

  /// Restores a song's last position on first play, and remembers where the
  /// current one stopped. Mirrors the reference's 记住播放进度.
  void _trackProgress(audio.AudioPlaybackState next) {
    final track = next.track;
    if (track == null) return;
    if (!ref.read(musicPlaybackSettingsProvider).rememberProgress) {
      _progressTrackKey = null;
      return;
    }
    final key = musicTrackKey(track);
    if (key != _progressTrackKey) {
      _flushProgress();
      _progressTrackKey = key;
      _progressPositionMs = 0;
    }
    final durationMs = next.duration.inMilliseconds;
    final positionMs = next.position.inMilliseconds;

    // Wait for a real duration and an open source: it is what tells a saved
    // position from a stale one that now points past the end.
    if (key != _restoredProgressKey && !next.loading && next.playing && durationMs > 0) {
      _restoredProgressKey = key;
      final saved = _positions[key];
      if (saved != null && saved >= _minResumeMs && saved <= durationMs - _resumeTailMs) {
        unawaited(_safeSeek(Duration(milliseconds: saved)));
      }
    }

    if (positionMs <= 0) return;

    // While the open is in flight the engine still belongs to the previous
    // song: its ticks are the old position, and writing them here would
    // poison the new song's saved progress. The engine window guard keeps
    // most of these out; this one keeps the rest (a buffering flicker
    // re-arms `loading`) from writing either way.
    if (next.loading) return;

    if (durationMs > 0 && positionMs >= durationMs - _resumeTailMs) {
      // Played through: there is nothing to resume next time.
      if (_positions.containsKey(key)) {
        final positions = Map<String, int>.of(_positions)..remove(key);
        _persistPositions(positions);
      }
      _progressPositionMs = 0;
      return;
    }

    _progressPositionMs = positionMs;

    if (!next.playing || DateTime.now().difference(_lastProgressWrite) >= _progressWriteInterval) {
      _flushProgress();
    }
  }

  /// Writes the current song's position into the map, keeping it bounded and
  /// most-recently-used last.
  void _flushProgress() {
    final key = _progressTrackKey;
    _lastProgressWrite = DateTime.now();
    if (key == null || _progressPositionMs < _minResumeMs) return;
    if (_positions[key] == _progressPositionMs) return;
    final positions = Map<String, int>.of(_positions)
      ..remove(key)
      ..[key] = _progressPositionMs;
    while (positions.length > kMusicProgressLimit) {
      positions.remove(positions.keys.first);
    }
    _persistPositions(positions);
  }

  void _persistPositions(Map<String, int> positions) {
    _positions = positions;
    unawaited(_progressStore.write(positions));
  }

  /// Adds or removes a 不喜欢 rule; a song that just became disliked while it
  /// is on air is skipped at once. A refused write answers null and skips
  /// nothing — the song the viewer meant to keep stays put.
  Future<bool?> toggleDislike(audio.MusicTrack track) async {
    final disliked = await ref.read(musicDislikesProvider.notifier).toggle(track);

    if (disliked == true && state.track == track) {
      await _safeEngine(_audio.next);
    }

    return disliked;
  }

  /// Skips a disliked song the queue reached.
  ///
  /// Bounded by the queue length: a queue holding nothing but rules stops
  /// instead of spinning forever, which is what a "skip everything" loop
  /// would look like from the outside.
  void _skipDislikedIfNeeded(audio.AudioPlaybackState next) {
    final track = next.track;

    if (!next.playing || track == null) {
      _dislikedSkipKey = null;
      _dislikedSkips = 0;

      return;
    }

    if (!ref.read(musicDislikesProvider.notifier).contains(track)) {
      _dislikedSkipKey = null;
      _dislikedSkips = 0;

      return;
    }

    final key = musicTrackKey(track);
    final repeated = _dislikedSkipKey == key && _dislikedSkipIndex == next.index;
    _dislikedSkipKey = key;
    _dislikedSkipIndex = next.index;
    _dislikedSkips++;

    if (next.queueLength > 0 && _dislikedSkips > next.queueLength) {
      _dislikedSkips = 0;
      unawaited(_safeEngine(_audio.stop));

      return;
    }

    if (repeated) return;
    unawaited(_safeEngine(_audio.next));
  }

  /// Moves past a song the engine could not play, when the viewer asked for
  /// it — lx-music's 自动跳过播放失败的歌曲.
  ///
  /// The engine already refreshed the URL once before reporting; a second
  /// failure means the song is unusable this session. Bounded by the queue
  /// length, so a queue where nothing plays stops instead of looping.
  void _skipErroredIfNeeded(audio.AudioPlaybackState next) {
    final track = next.track;

    if (next.error == null || track == null) {
      _erroredSkipKey = null;
      _erroredSkips = 0;
      _erroredLogKey = null;
      _erroredLogIndex = -1;

      return;
    }

    final key = musicTrackKey(track);
    final repeated = _erroredSkipKey == key && _erroredSkipIndex == next.index;

    // The engine's own error is the only record of what died; say it here,
    // once per position visit, before the skip logic moves the queue along.
    // An error state lingers across ticks, and a log outside this guard
    // would repeat it every tick.
    final loggedBefore = _erroredLogKey == key && _erroredLogIndex == next.index;
    if (!loggedBefore) {
      _erroredLogKey = key;
      _erroredLogIndex = next.index;
      appLog
          .forCategory('music.playback')
          .warning('the engine errored on a track', fields: {'track': track.title, 'error': '${next.error}'});
    }

    if (!ref.read(musicPlaybackSettingsProvider).skipOnError) {
      return;
    }

    // A disliked song is already being skipped by its own rule; advancing
    // twice would lose the song after it.
    if (ref.read(musicDislikesProvider.notifier).contains(track)) {
      return;
    }

    _erroredSkipKey = key;
    _erroredSkipIndex = next.index;
    _erroredSkips++;

    if (next.queueLength > 0 && _erroredSkips > next.queueLength) {
      _erroredSkips = 0;
      unawaited(_safeEngine(_audio.stop));

      return;
    }

    if (repeated) return;
    unawaited(_safeEngine(_audio.next));
  }

  /// Remembers a song the engine could not play, and forgets the mark once the
  /// same song loads again: the mark is about this session, not the song.
  void _recordFailedTrack(audio.AudioPlaybackState next) {
    final track = next.track;

    if (track == null) {
      return;
    }

    final key = musicTrackKey(track);
    final failed = ref.read(musicFailedTracksProvider.notifier);

    if (next.error != null) {
      failed.mark(key);
    } else if (next.playing || next.loading) {
      failed.clear(key);
    }
  }

  /// Reopens the last queue when the viewer asked the module to continue;
  /// a session the viewer left mid-song resumes playing, an autoplay setting
  /// keeps its promise, and otherwise the queue waits for a press of play.
  /// Restores the viewer's volume and speed before any queue loads — the
  /// reference persists both across runs (`volume.ts`, `playbackRate.ts`).
  Future<void> _restorePlaybackPrefs(int buildGeneration) async {
    final controller = _audio;
    final settings = ref.read(musicPlaybackSettingsProvider);
    final volumeIntent = _volumeIntent;
    final rateIntent = _rateIntent;
    if (settings.volume != 1) await controller.setVolume(settings.volume);
    if (!_isCurrent(buildGeneration)) return;
    if (volumeIntent != _volumeIntent) await controller.setVolume(_desiredVolume);
    if (!_isCurrent(buildGeneration)) return;
    await _applyMute();
    if (!_isCurrent(buildGeneration) || rateIntent != _rateIntent) return;
    if (settings.playbackRate != 1) await controller.setRate(settings.playbackRate);
  }

  Future<void> _safeSeek(Duration position) async {
    try {
      await _audio.seek(position);
    } on Object {
      // A track switch, cancel or not-yet-open source supersedes a queued seek.
    }
  }

  Future<void> _safeEngine(Future<void> Function() action) async {
    try {
      await action();
    } on Object {
      // A superseded or disposed engine operation should not escape to the root zone.
    }
  }

  Future<void> _restore(int buildGeneration) async {
    try {
      final controller = _audio;
      final resume = ref.read(musicSwitchResumeProvider);
      final interrupted = resume.playing;
      final position = resume.position;
      resume
        ..playing = false
        ..position = Duration.zero;
      final settings = ref.read(musicPlaybackSettingsProvider);
      // A module switch resumes the song that was sounding, as the sandbox rule
      // promises; a cold open follows 打开时继续播放, which restores the last
      // song at its saved position and keeps playing.
      if (!interrupted && !settings.autoplay) return;
      final snapshot = ref.read(musicQueueStoreProvider).read();
      if (snapshot == null || !_isCurrent(buildGeneration)) return;
      final epoch = _queueEpoch;
      final restoreIndex = snapshot.index >= 0 && snapshot.index < snapshot.tracks.length ? snapshot.index : 0;
      await controller.setQueue(snapshot.tracks, startIndex: restoreIndex, autoPlay: false);
      // The viewer picked something while the snapshot was loading: theirs
      // stands, the restore's remaining steps would only talk over it.
      if (epoch != _queueEpoch || !_isCurrent(buildGeneration)) return;
      // The mode is the viewer's own pick, not a default: sequential is
      // what a fresh queue already is, so only the rest needs the word.
      if (snapshot.mode != audio.PlayMode.list) _audio.setPlayMode(snapshot.mode);
      // Persist the legal selection and mode (and the current identity for old
      // snapshots), never a cursor whose item was removed from the new queue.
      await _saveQueue();
      if (epoch != _queueEpoch || !_isCurrent(buildGeneration)) return;
      final trackKey = musicTrackKey(snapshot.tracks[restoreIndex]);
      var seekTo = interrupted ? position : Duration.zero;
      if (!interrupted && settings.rememberProgress) {
        final saved = _positions[trackKey];
        if (saved != null && saved >= _minResumeMs) {
          seekTo = Duration(milliseconds: saved);
        }
      }
      if (seekTo > Duration.zero) {
        _pendingSeekKey = trackKey;
        _pendingSeekPosition = seekTo;
        _restoredProgressKey = trackKey;
      }
      if (epoch != _queueEpoch || !_isCurrent(buildGeneration)) return;
      await controller.play();
      if (epoch != _queueEpoch || !_isCurrent(buildGeneration)) return;
      _holdSound();
    } on Object {
      // A superseded track open, cancel or cold-start failure during restore
      // is already reflected on the engine state stream.
    }
  }
}

/// The songs the engine refused this session, keyed like the dislikes
/// (`sourceId:id`). The queue marks them instead of offering a row that fails
/// again with no stated reason; a later successful load clears the mark.
@Riverpod(keepAlive: true, name: 'musicFailedTracksProvider')
final class MusicFailedTracksController extends _$MusicFailedTracksController {
  @override
  Set<String> build() => const <String>{};

  /// Marks [key] as unplayable.
  void mark(String key) {
    if (state.contains(key)) return;
    state = {...state, key};
  }

  /// Clears [key]'s mark after it played.
  void clear(String key) {
    if (!state.contains(key)) return;
    state = {...state}..remove(key);
  }
}

/// A counter for queue rearrangements the engine reports as no state change:
/// a reorder keeps the track, its index and the length, so a view watching
/// only those would keep drawing the old order.
@Riverpod(keepAlive: true, name: 'musicQueueRevisionProvider')
final class MusicQueueRevisionController extends _$MusicQueueRevisionController {
  @override
  int build() => 0;

  /// Announces that the queue's order changed.
  void bump() => state = state + 1;
}

/// The active engine's audio output devices; invalidate after a selection or
/// a device plug event to re-read.
@Riverpod(keepAlive: true, dependencies: [MusicPlayerController])
Future<List<PlayerAudioDevice>> musicAudioDevices(Ref ref) async {
  final devices = await ref.read(musicPlayerProvider.notifier).audioDevices();
  return devices;
}
