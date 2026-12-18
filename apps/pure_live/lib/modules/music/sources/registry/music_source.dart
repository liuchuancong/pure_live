import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:live_net/live_net.dart' show ClientProfile;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/providers/network/network/network_providers.dart' show networkFactoryProvider;
import 'package:pure_live/modules/music/browse/swaps/music_source_swaps.dart' show musicSourceSwapsProvider;
import 'package:pure_live/modules/music/lyric/settings/music_lyric_settings.dart' show musicLyricsSettingsProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show musicPlaybackSettingsProvider;
import 'package:pure_live/modules/music/sources/bilibili/music_source_bilibili.dart' show BilibiliMusicSource;
import 'package:pure_live/modules/music/sources/kg/music_source_kg.dart' show KgMusicSource;
import 'package:pure_live/modules/music/sources/kw/music_source_kw.dart' show KwMusicSource;
import 'package:pure_live/modules/music/sources/lx/lx_script_runtime.dart';
import 'package:pure_live/modules/music/sources/lyric/music_display_lyric.dart' show DisplayLyricSource;
import 'package:pure_live/modules/music/sources/mg/music_source_mg.dart' show MgMusicSource;
import 'package:pure_live/modules/music/sources/models/music_source_failure.dart' show noteMusicSourceSilence;
import 'package:pure_live/modules/music/sources/models/music_source_match.dart' show findSameSong, findSameSongLenient;
import 'package:pure_live/modules/music/sources/registry/music_source_prefs.dart' show musicSourcePrefsProvider;
import 'package:pure_live/modules/music/sources/source_cache/music_source_cache.dart' show CachedLyricSource;
import 'package:pure_live/modules/music/sources/tx/music_source_tx.dart' show TxMusicSource;
import 'package:pure_live/modules/music/sources/wy/music_source_wy.dart' show WyMusicSource;
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_source.g.dart';

/// The platform key lx-music uses for Kuwo; the module's default source.
const String kLxMusicSourceId = 'kw';

/// Every built-in platform the module speaks, each a lx-music source with a
/// lyric cache in front of it — the parts bin the answering list is built
/// from, what the settings pane lists and the health probe probes.
@Riverpod(keepAlive: true)
List<audio.MusicSource> musicAllSources(Ref ref) {
  final runtime = ref.watch(lxScriptRuntimeProvider);
  final transport = ref.watch(networkFactoryProvider).create(profile: ClientProfile.api);
  final settings = ValueNotifier(ref.read(musicLyricsSettingsProvider));
  ref
    ..onDispose(settings.dispose)
    ..listen(musicLyricsSettingsProvider, (_, next) => settings.value = next);
  final cached = [
    CachedLyricSource(KwMusicSource(runtime, transport)),
    CachedLyricSource(KgMusicSource(runtime, transport)),
    CachedLyricSource(TxMusicSource(runtime, transport)),
    CachedLyricSource(WyMusicSource(runtime, transport)),
    CachedLyricSource(MgMusicSource(runtime, transport)),
    CachedLyricSource(BilibiliMusicSource(ref.watch(vodClientProvider))),
  ];

  // The lyric walk: when a track's own platform holds no words, the other
  // platforms are searched for the same song (the lenient reading —
  // singer sets in any order, twelve seconds of 重制版 drift) and the first
  // one that captions it wins. The walk resolves on the raw cached sources,
  // so it never re-enters the display wrappers. The walk runs against every
  // built-in platform regardless of the switches: a lyric is not a play,
  // and a platform the viewer stopped searching with can still caption a
  // song it already hosts.
  Future<audio.MusicLyricPayload?> lyricWalk(audio.MusicTrack track) async {
    for (final source in cached) {
      if (source.id == track.sourceId) continue;
      try {
        final page = await source.search('${track.title} ${track.artist}', pageSize: 10);
        final match = findSameSongLenient(track, page.items);
        if (match == null) continue;
        final payload = await source.resolveLyric(match);
        if (payload != null) return payload;
      } on Object catch (error, stackTrace) {
        // One platform refusing leaves the others; the failure says so in
        // the log the same way a 换源 walk's does.
        noteMusicSourceSilence('${source.id} lyric walk', error, stackTrace);
        continue;
      }
    }
    return null;
  }

  return [
    for (final inner in cached) DisplayLyricSource(inner, settingsOf: () => settings.value, lyricFallback: lyricWalk),
  ];
}

/// The list that answers: every platform the viewer has on, in the order
/// they try. Search, discover, the 换源 walk and the downloads all read
/// this one list, so a switched-off platform stops answering everywhere at
/// once — its lyric walk stays alive, since captioning is not playing. A
/// module with every platform off could ask nothing of anyone, so the full
/// list stands in that one case until a switch returns.
@Riverpod(keepAlive: true)
List<audio.MusicSource> musicSourceList(Ref ref) {
  final all = ref.watch(musicAllSourcesProvider);
  final prefs = ref.watch(musicSourcePrefsProvider);
  final ordered = [
    for (final id in prefs.order)
      for (final source in all)
        if (source.id == id && !prefs.disabled.contains(id)) source,
  ];
  return ordered.isEmpty ? all : ordered;
}

/// The module's active source: the viewer's default, or Kuwo when unset.
@Riverpod(keepAlive: true)
audio.MusicSource musicSource(Ref ref) {
  final sources = ref.watch(musicSourceListProvider);
  final preferred = ref.watch(musicPlaybackSettingsProvider).defaultSourceId;
  for (final source in sources) {
    if (source.id == preferred) return source;
  }
  return sources.first;
}

/// The Kuwo source itself; its own endpoints (hot words, comments) hang off
/// the platform rather than the active source.
@riverpod
KwMusicSource kwMusicSource(Ref ref) {
  final runtime = ref.watch(lxScriptRuntimeProvider);
  final transport = ref.watch(networkFactoryProvider).create(profile: ClientProfile.api);
  return KwMusicSource(runtime, transport);
}

/// lx-music's 换源 resolve: the track's own platform is asked first, and when
/// it refuses, the other platforms are searched for the same song and the
/// first one that resolves wins. A manual swap from the viewer rides above
/// every attempt. [allowAutoToggle] gates only the automatic cross-source
/// walk — downloads keep it off unless the viewer asked for it, the
/// reference's `download.isUseOtherSource`.
Future<audio.TrackSource> resolveWithToggle(
  Ref ref,
  audio.MusicTrack track, {
  audio.MusicQuality? quality,
  bool allowAutoToggle = true,
  void Function(audio.MusicSource source, audio.MusicTrack track)? onResolved,
}) async {
  Future<audio.TrackSource> resolve(audio.MusicSource source, audio.MusicTrack candidate) async {
    final resolved = await source.resolveTrackSource(candidate, quality: quality);
    onResolved?.call(source, candidate);
    return resolved;
  }

  final sources = ref.read(musicSourceListProvider);
  final swapped = ref.read(musicSourceSwapsProvider.notifier).swappedOf(track);
  if (swapped != null) {
    for (final source in sources) {
      if (source.id != swapped.sourceId) continue;
      try {
        return await resolve(source, swapped);
      } on Object catch (error, stackTrace) {
        // A swap is something the viewer chose on purpose. When it stops
        // answering, the song falls back to its own source and the queue only
        // says 不可播放 — without this line the swap looks like silence.
        noteMusicSourceSilence('${source.id} swapped resolve', error, stackTrace);
        break;
      }
    }
  }
  var own = ref.read(musicSourceProvider);
  for (final source in sources) {
    if (source.id == track.sourceId) own = source;
  }
  Object? ownFailure;
  try {
    return await resolve(own, track);
  } on Object catch (error, stackTrace) {
    ownFailure = error;
    if (!allowAutoToggle) rethrow;
    noteMusicSourceSilence('${own.id} resolve', error, stackTrace);
  }
  for (final source in sources) {
    if (source.id == track.sourceId) continue;
    try {
      final page = await source.search('${track.title} ${track.artist}', pageSize: 10);
      final match = findSameSong(track, page.items);
      if (match == null) continue;
      return await resolve(source, match);
    } on Object catch (error, stackTrace) {
      // The walk is a search and an ask: either half can refuse, and the
      // reason says which platform is unreachable this session.
      noteMusicSourceSilence('${source.id} toggle resolve', error, stackTrace);
      continue;
    }
  }
  // The queue's line only says nothing answered. The refusal the song's own
  // platform gave first is the part that explains why, so it rides along —
  // the download row prints this, and a missing script and a dead endpoint
  // used to read the same.
  final reason = switch (ownFailure) {
    final StateError error => error.message,
    final Object error => '$error',
  };
  throw StateError('no source could resolve ${track.title}: $reason');
}
