import 'package:live_vod/live_vod.dart' show VodDashVideo, VodPlayInfo;
import 'package:media_core/media_core.dart';

/// Whether a Bilibili CDN host is a PCDN / mcdn relay edge node that is more
/// prone to 403s, throttling, or abrupt TCP drops than official `upos` mirrors.
bool _isPcdnHost(String url) {
  final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
  return host.contains('mcdn.bilivideo') || host.contains('szbdyd.com') || host.contains('.pcdn.');
}

/// Orders CDN mirror candidates so reliable `upos` mirrors are tried before
/// flaky `mcdn`/`pcdn` edge nodes while preserving relative order within each tier.
List<String> _rankCdnUrls(Iterable<String> raw) {
  final unique = <String>{
    for (final url in raw)
      if (url.trim().isNotEmpty) url.trim(),
  }.toList(growable: false);
  if (unique.length <= 1) return unique;
  return [
    for (final url in unique)
      if (!_isPcdnHost(url)) url,
    for (final url in unique)
      if (_isPcdnHost(url)) url,
  ];
}

/// The answer's DASH pair as one composite source, or null when it carries no
/// usable pair or the requested definition leaves no picture.
///
/// The picture and the sound arrive as two essences; media_core joins them
/// (mpv through its external-audio channel, ExoPlayer through its native
/// merging). An engine that cannot join them throws `UnsupportedError` from
/// `openMedia`, which is the cue to ask for the muxed answer instead.
bool isVodExternalAudioFailure(String message) {
  final text = message.toLowerCase();
  if (!text.contains('audio')) return false;
  return text.contains('external audio') ||
      text.contains('audio track') ||
      text.contains('audio-track') ||
      text.contains('audio-add') ||
      text.contains('audio trick');
}

String? vodCastUrlOf(VodPlayInfo info) {
  if (info.videos.isNotEmpty || info.audios.isNotEmpty) return null;
  final url = info.url.trim();
  return url.isEmpty ? null : url;
}

/// Ordered video mirror URLs for the selected DASH representation (official
/// `upos` CDNs first, `mcdn`/`pcdn` fallback mirrors last).
List<String> vodDashVideoUrls(VodPlayInfo info, {required int maxQuality}) {
  final video = vodDashVideoOf(info, maxQuality: maxQuality);
  if (video == null) return const [];
  return _rankCdnUrls([video.url, ...video.backupUrls]);
}

/// Ordered audio mirror URLs for the selected DASH audio track (official
/// `upos` CDNs first, `mcdn`/`pcdn` fallback mirrors last).
List<String> vodDashAudioUrls(VodPlayInfo info) {
  final audio = info.bestAudio;
  if (audio == null) return const [];
  return _rankCdnUrls([audio.url, ...audio.backupUrls]);
}

MediaSource? vodDashSourceOf(VodPlayInfo info, {required int maxQuality, String? videoUrl, String? audioUrl}) {
  if (!info.hasDash) return null;
  final video = vodDashVideoOf(info, maxQuality: maxQuality);
  final audio = info.bestAudio;
  if (video == null || audio == null) return null;
  final bestVideoUrl = videoUrl ?? vodDashVideoUrls(info, maxQuality: maxQuality).firstOrNull ?? video.url;
  final bestAudioUrl = audioUrl ?? vodDashAudioUrls(info).firstOrNull ?? audio.url;
  final headers = info.headers.isEmpty ? null : SourceHeaders(info.headers);
  return CompositeMediaSource(
    videoTracks: [
      MediaTrack.of(
        uri: Uri.parse(bestVideoUrl),
        kind: MediaTrackType.video,
        headers: headers,
        mimeType: 'video/mp4',
        codec: video.codec.isEmpty ? null : video.codec,
        bitrate: video.bandwidth,
      ),
    ],
    audioTracks: [
      MediaTrack.of(
        uri: Uri.parse(bestAudioUrl),
        kind: MediaTrackType.audio,
        headers: headers,
        mimeType: 'audio/mp4',
        bitrate: audio.bandwidth,
      ),
    ],
  );
}

/// The answer's own name for [qn]; null when its ladder does not carry that
/// definition, which is the cue to fall back to what the answer called the
/// part rather than to a table of the app's.
String? vodQualityLabel(VodPlayInfo info, int qn) {
  for (final quality in info.qualities) {
    if (quality.qn == qn) return quality.label;
  }
  return null;
}

/// The picture to show for [maxQuality]: the best definition that does not
/// exceed it, AVC preferred, then HEVC, then AV1 — the order the engines can
/// decode, not the order the ladder lists them in. When every rendition
/// exceeds the cap, the closest tier above it (its best decodable codec)
/// stands in — the top rung would invert the ceiling the setting expresses.
VodDashVideo? vodDashVideoOf(VodPlayInfo info, {required int maxQuality}) {
  if (info.videos.isEmpty) return null;
  final fitting = [
    for (final video in info.videos)
      if (video.quality <= maxQuality) video,
  ];
  final pool = fitting.isEmpty
      ? [
          for (final video in info.videos)
            if (video.quality == _closestQuality(info)) video,
        ]
      : fitting;
  int rank(VodDashVideo video) {
    final codec = video.codec.toLowerCase();
    final codecRank = video.codecId == 7 || codec.startsWith('avc')
        ? 3
        : video.codecId == 12 || codec.startsWith('hev') || codec.startsWith('hvc')
        ? 2
        : video.codecId == 13 || codec.startsWith('av01')
        ? 1
        : 0;
    // Each digit group owns its field: the kbps tail is clamped under the
    // quality step (10 000), which the codec head dwarfs — a future tier's
    // raw bitrate can then never silently outrank a better picture.
    return codecRank * 100000000 + video.quality * 10000 + ((video.bandwidth ?? 0) ~/ 1000).clamp(0, 9999);
  }

  pool.sort((a, b) => rank(b).compareTo(rank(a)));
  return pool.first;
}

/// The closest tier above the viewer's cap: the ladder's lowest, for the
/// nothing-fits fallback (the top rung would invert the ceiling).
int _closestQuality(VodPlayInfo info) {
  var lowest = info.videos.first.quality;
  for (final video in info.videos) {
    if (video.quality < lowest) lowest = video.quality;
  }
  return lowest;
}
