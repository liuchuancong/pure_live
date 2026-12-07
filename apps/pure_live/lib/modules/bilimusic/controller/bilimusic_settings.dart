import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:live_vod/live_vod.dart' show VodDashAudio, VodPlayInfo, VodSubtitleTrack;
import 'package:pure_live/app/logging/app_log.dart' show appLog;

/// Preferred subtitle track picking strategy for BiliMusic lyrics.
enum BiliSubtitlePreference {
  /// Prefer human-authored Chinese subtitles, then AI Chinese, then first available.
  humanZhFirst,

  /// Prefer automatic / AI Chinese subtitles when present, then any Chinese, then first.
  autoZhFirst,

  /// Always take the first track returned by Bilibili.
  firstAvailable;

  static BiliSubtitlePreference fromName(String? raw) {
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return BiliSubtitlePreference.humanZhFirst;
  }
}

/// The track [pref] asks for among [tracks] — the module's one picker, so the
/// player's sheet and a download's sidecar `.lrc` read the same words for the
/// same song (the shared musicQualityMenuItems rule: one choice, one reader).
VodSubtitleTrack biliPickSubtitleTrack(List<VodSubtitleTrack> tracks, BiliSubtitlePreference pref) {
  switch (pref) {
    case BiliSubtitlePreference.humanZhFirst:
      for (final track in tracks) {
        if (!track.auto && track.language.startsWith('zh')) return track;
      }
      for (final track in tracks) {
        if (track.language.startsWith('zh')) return track;
      }
      return tracks.first;
    case BiliSubtitlePreference.autoZhFirst:
      for (final track in tracks) {
        if (track.auto && track.language.startsWith('zh')) return track;
      }
      for (final track in tracks) {
        if (track.language.startsWith('zh')) return track;
      }
      return tracks.first;
    case BiliSubtitlePreference.firstAvailable:
      return tracks.first;
  }
}

/// The audio rendition the module asks the play endpoint to serve — and the
/// honest reading of what the endpoint answered, which is a different thing:
/// a session without the entitlement is served the standard ladder whatever
/// it asked for, so the player names the tier it really got beside the one
/// it wanted.
enum BiliAudioQuality {
  /// The best standard track the answer carries (highest bandwidth AAC).
  auto,

  /// The Dolby Atmos track (audio id 30250); a session without it falls
  /// back to [auto] and the player says so.
  dolby,

  /// The Hi-Res FLAC track (30251); same fallback rule.
  flac,

  /// The high AAC track (30280).
  k192,

  /// The medium AAC track (30232).
  k132,

  /// The low AAC track (30216) — the sparing choice on a metered line.
  k64;

  static BiliAudioQuality fromName(String? raw) {
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return BiliAudioQuality.auto;
  }

  /// The audio id the DASH ladder names, where the tier maps to one; null
  /// for [auto] (the caller picks the best standard track).
  int? get dashId => switch (this) {
    BiliAudioQuality.dolby => 30250,
    BiliAudioQuality.flac => 30251,
    BiliAudioQuality.k192 => 30280,
    BiliAudioQuality.k132 => 30232,
    BiliAudioQuality.k64 => 30216,
    BiliAudioQuality.auto => null,
  };
}

/// Reads a DASH answer's track back to the tier it actually carries.
extension BiliDashTierOf on VodDashAudio {
  /// The tier whose id the answer's track carries, or [BiliAudioQuality.auto]
  /// when none names it — the fallback path must never claim a tier the
  /// answer did not hand over.
  BiliAudioQuality tierOfDash() {
    for (final tier in BiliAudioQuality.values) {
      if (tier.dashId != null && tier.dashId == id) return tier;
    }
    return BiliAudioQuality.auto;
  }
}

/// Where a lyric sheet came from — the archive's own subtitles, the public
/// LRCLIB fallback, or nowhere yet.
enum BiliLyricSource {
  /// The archive's subtitle tracks, as before.
  bilibili,

  /// LRCLIB's matched lyric, parsed from its LRC text.
  lrclib,

  /// Nothing loaded.
  none,
}

/// Persisted user preferences for the BiliMusic module.
@immutable
final class BiliMusicSettings {
  const BiliMusicSettings({
    this.preferDashAudio = true,
    this.resumePlayback = true,
    this.autoLoadLyrics = true,
    this.subtitlePreference = BiliSubtitlePreference.humanZhFirst,
    this.audioQuality = BiliAudioQuality.auto,
    this.downloadQuality = BiliAudioQuality.k192,
    this.downloadConcurrent = 2,
    this.downloadWriteLyric = true,
    this.followMusicEq = false,
    this.offlineFirst = true,
    this.lyricFallback = true,
    this.queueRestore = true,
  });

  BiliMusicSettings.fromJson(Map<String, Object?> json)
    : this(
        preferDashAudio: json['preferDashAudio'] as bool? ?? true,
        resumePlayback: json['resumePlayback'] as bool? ?? true,
        autoLoadLyrics: json['autoLoadLyrics'] as bool? ?? true,
        subtitlePreference: BiliSubtitlePreference.fromName(json['subtitlePreference'] as String?),
        audioQuality: BiliAudioQuality.fromName(json['audioQuality'] as String?),
        downloadQuality: json.containsKey('downloadQuality')
            ? BiliAudioQuality.fromName(json['downloadQuality'] as String?)
            : BiliAudioQuality.k192,
        // num-tolerant, not a bare `as int?`: a stored double would throw
        // past this field and the document-level catch would reset every
        // setting to its default (the queue restore's is-num rule).
        downloadConcurrent:
            (json['downloadConcurrent'] is int
                    ? json['downloadConcurrent']! as int
                    : json['downloadConcurrent'] is num && (json['downloadConcurrent']! as num).isFinite
                    ? (json['downloadConcurrent']! as num).toInt()
                    : 2)
                .clamp(1, 5),
        downloadWriteLyric: json['downloadWriteLyric'] as bool? ?? true,
        followMusicEq: json['followMusicEq'] as bool? ?? false,
        offlineFirst: json['offlineFirst'] as bool? ?? true,
        lyricFallback: json['lyricFallback'] as bool? ?? true,
        queueRestore: json['queueRestore'] as bool? ?? true,
      );

  /// Prefer DASH audio-only stream over muxed video+audio stream.
  final bool preferDashAudio;

  /// Resume from last saved position when playing from Recent Plays.
  final bool resumePlayback;

  /// Automatically fetch Bilibili subtitle tracks as synced lyrics.
  final bool autoLoadLyrics;

  /// Subtitle track priority when multiple tracks exist.
  final BiliSubtitlePreference subtitlePreference;

  /// The audio tier playback asks for.
  final BiliAudioQuality audioQuality;

  /// The audio tier downloads ask for — independent of playback's, so a
  /// viewer can stream standard and archive FLAC without toggling.
  final BiliAudioQuality downloadQuality;

  /// How many transfers run at once (1–5).
  final int downloadConcurrent;

  /// Whether a download also writes a `.lrc` beside the audio file.
  final bool downloadWriteLyric;

  /// Whether the module's sound effects follow the Music module's chain
  /// instead of this module's own stored configuration.
  final bool followMusicEq;

  /// Whether playback prefers an already-downloaded file when one exists.
  final bool offlineFirst;

  /// Whether a track without Bilibili subtitles falls back to a LRCLIB
  /// lookup.
  final bool lyricFallback;

  /// Whether the last queue (song and place) is restored at boot, silent.
  final bool queueRestore;

  BiliMusicSettings copyWith({
    bool? preferDashAudio,
    bool? resumePlayback,
    bool? autoLoadLyrics,
    BiliSubtitlePreference? subtitlePreference,
    BiliAudioQuality? audioQuality,
    BiliAudioQuality? downloadQuality,
    int? downloadConcurrent,
    bool? downloadWriteLyric,
    bool? followMusicEq,
    bool? offlineFirst,
    bool? lyricFallback,
    bool? queueRestore,
  }) => BiliMusicSettings(
    preferDashAudio: preferDashAudio ?? this.preferDashAudio,
    resumePlayback: resumePlayback ?? this.resumePlayback,
    autoLoadLyrics: autoLoadLyrics ?? this.autoLoadLyrics,
    subtitlePreference: subtitlePreference ?? this.subtitlePreference,
    audioQuality: audioQuality ?? this.audioQuality,
    downloadQuality: downloadQuality ?? this.downloadQuality,
    downloadConcurrent: downloadConcurrent ?? this.downloadConcurrent,
    downloadWriteLyric: downloadWriteLyric ?? this.downloadWriteLyric,
    followMusicEq: followMusicEq ?? this.followMusicEq,
    offlineFirst: offlineFirst ?? this.offlineFirst,
    lyricFallback: lyricFallback ?? this.lyricFallback,
    queueRestore: queueRestore ?? this.queueRestore,
  );

  Map<String, Object?> toJson() => {
    'preferDashAudio': preferDashAudio,
    'resumePlayback': resumePlayback,
    'autoLoadLyrics': autoLoadLyrics,
    'subtitlePreference': subtitlePreference.name,
    'audioQuality': audioQuality.name,
    'downloadQuality': downloadQuality.name,
    'downloadConcurrent': downloadConcurrent,
    'downloadWriteLyric': downloadWriteLyric,
    'followMusicEq': followMusicEq,
    'offlineFirst': offlineFirst,
    'lyricFallback': lyricFallback,
    'queueRestore': queueRestore,
  };
}

const String _kBiliMusicSettingsKey = 'bilimusic.settings.v1';

/// Reads and persists [BiliMusicSettings].
final class BiliMusicSettingsController extends Notifier<BiliMusicSettings> {
  StreamSubscription<Set<String>>? _subscription;
  Timer? _reload;

  /// The store text the current state was read from. The watch's reload
  /// answers only when the text differs, so the controller's own writes —
  /// which land the exact JSON it just encoded — never churn the state
  /// (the iptv browse switches' rule).
  String? _rawSeen;

  @override
  BiliMusicSettings build() {
    // The watch re-hydrates the switches when a restored backup or another
    // window writes the store underneath this snapshot. A store that never
    // came up (the boot's best-effort contract) costs the mirror, not the
    // provider build every settings face hangs from (the library
    // controller's same gate).
    try {
      _subscription = StoragePrefs.watch().listen(
        (keys) {
          if (!keys.contains(_kBiliMusicSettingsKey)) return;
          _reload?.cancel();
          _reload = Timer(const Duration(milliseconds: 800), () {
            if (!ref.mounted) return;
            String? raw;
            try {
              raw = StoragePrefs.getString(_kBiliMusicSettingsKey);
            } on Object {
              // A store that closed mid-session keeps the switches on
              // screen; nothing was re-read, so there is nothing to re-parse.
              return;
            }
            if (raw == _rawSeen) return;
            _rawSeen = raw;
            state = _parse(raw);
          });
        },
        onError: (Object _) {
          // A watch stream that dies leaves the switches on their last read;
          // the next toggle writes through either way.
        },
      );
    } on Object {
      // No store, no mirror: the snapshot below reads as the default.
    }
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
    });
    String? raw;
    try {
      raw = StoragePrefs.getString(_kBiliMusicSettingsKey);
    } on Object {
      // The boot read rides the same closed-store fallback `_parse` keeps.
    }
    _rawSeen = raw;
    return _parse(raw);
  }

  static BiliMusicSettings _parse(String? raw) {
    if (raw == null || raw.isEmpty) return const BiliMusicSettings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return BiliMusicSettings.fromJson(Map<String, Object?>.from(decoded));
    } on Object {
      // Corrupt entry falls back to defaults.
    }
    return const BiliMusicSettings();
  }

  void _commit(BiliMusicSettings next) {
    state = next;
    // The session's switches stay the truth; a closed store loses the write
    // and the next change rewrites it — caught, not an unhandled future.
    // The seen text moves with the write, so the watch's reload reads back
    // exactly this JSON and skips instead of churning the state.
    final json = jsonEncode(next.toJson());
    _rawSeen = json;
    unawaited(
      StoragePrefs.setString(_kBiliMusicSettingsKey, json).catchError((Object error) {
        // The session's switches stay the truth; the loss at least speaks
        // (the recorder settings' write keeps the same line).
        appLog.forCategory('bilimusic.settings').warning('settings failed to persist', fields: {'error': '$error'});
        return false;
      }),
    );
  }

  void setPreferDashAudio({required bool value}) => _commit(state.copyWith(preferDashAudio: value));

  void setResumePlayback({required bool value}) => _commit(state.copyWith(resumePlayback: value));

  void setAutoLoadLyrics({required bool value}) => _commit(state.copyWith(autoLoadLyrics: value));

  void setSubtitlePreference(BiliSubtitlePreference value) => _commit(state.copyWith(subtitlePreference: value));

  void setAudioQuality(BiliAudioQuality value) => _commit(state.copyWith(audioQuality: value));

  void setDownloadQuality(BiliAudioQuality value) => _commit(state.copyWith(downloadQuality: value));

  void setDownloadConcurrent(int value) => _commit(state.copyWith(downloadConcurrent: value.clamp(1, 5)));

  void setDownloadWriteLyric({required bool value}) => _commit(state.copyWith(downloadWriteLyric: value));

  void setFollowMusicEq({required bool value}) => _commit(state.copyWith(followMusicEq: value));

  void setOfflineFirst({required bool value}) => _commit(state.copyWith(offlineFirst: value));

  void setLyricFallback({required bool value}) => _commit(state.copyWith(lyricFallback: value));

  void setQueueRestore({required bool value}) => _commit(state.copyWith(queueRestore: value));
}

final biliMusicSettingsProvider = NotifierProvider<BiliMusicSettingsController, BiliMusicSettings>(
  BiliMusicSettingsController.new,
);

/// The DASH audio the play answer carries at this tier, or the nearest tier
/// down — the one picker the player and the downloader share, so a playback
/// at FLAC and a download at FLAC fall back the same way and neither ever
/// claims a tier the answer did not hand over. A standard tier the answer
/// dropped walks the ladder down first (the metered line's own promise),
/// then up, before the best-track last resort.
extension BiliAudioQualityPick on BiliAudioQuality {
  VodDashAudio? pickFrom(VodPlayInfo info) => switch (this) {
    BiliAudioQuality.dolby => info.dolby ?? info.flac ?? _bestStandard(info),
    BiliAudioQuality.flac => info.flac ?? _bestStandard(info),
    BiliAudioQuality.k192 => _pickStandard(info, const [
      BiliAudioQuality.k192,
      BiliAudioQuality.k132,
      BiliAudioQuality.k64,
    ]),
    BiliAudioQuality.k132 => _pickStandard(info, const [
      BiliAudioQuality.k132,
      BiliAudioQuality.k64,
      BiliAudioQuality.k192,
    ]),
    BiliAudioQuality.k64 => _pickStandard(info, const [
      BiliAudioQuality.k64,
      BiliAudioQuality.k132,
      BiliAudioQuality.k192,
    ]),
    BiliAudioQuality.auto => _bestStandard(info),
  };

  /// Walks the ladder the ask names — down first, then up — taking the
  /// first tier whose track the answer carries.
  static VodDashAudio? _pickStandard(VodPlayInfo info, List<BiliAudioQuality> ladder) {
    for (final tier in ladder) {
      for (final audio in info.audios) {
        if (audio.id == tier.dashId) return audio;
      }
    }
    return _bestStandard(info);
  }

  /// The last resort when no ladder tier survives: the highest-bandwidth
  /// track the answer carries (the honesty layer names what was served).
  static VodDashAudio? _bestStandard(VodPlayInfo info) {
    if (info.audios.isEmpty) return info.flac ?? info.dolby;
    final sorted = [...info.audios]..sort((a, b) => (b.bandwidth ?? 0).compareTo(a.bandwidth ?? 0));
    return sorted.first;
  }
}
