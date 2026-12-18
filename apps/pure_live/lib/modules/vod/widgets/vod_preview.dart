import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart';
import 'package:media_core/media_core.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show kVodFetchTimeout, vodClientProvider;
import 'package:pure_live/shared/shared.dart' show CoverPreviewPlayer, CoverPreviewSource;

/// A VOD archive's hover preview: the video itself, played on the cover at
/// the lowest definition the archive serves — the glance, not the viewing.
/// The DASH answer's picture alone is enough for a muted preview, so the
/// sound's track is never asked for.
final class VodVideoPreview extends ConsumerStatefulWidget {
  /// Previews [video]'s first part.
  const VodVideoPreview({required this.video, super.key});

  /// The archive shown.
  final VodVideo video;

  @override
  ConsumerState<VodVideoPreview> createState() => _VodVideoPreviewState();
}

final class _VodVideoPreviewState extends ConsumerState<VodVideoPreview> {
  @override
  Widget build(BuildContext context) {
    return CoverPreviewPlayer(key: ValueKey('vod-preview:${widget.video.bvid ?? widget.video.id}'), resolve: _resolve);
  }

  Future<CoverPreviewSource?> _resolve() async {
    final client = ref.read(vodClientProvider);
    final video = widget.video;
    // The dwell's patience is the module's fetch timeout: a slow or dead
    // answer ends the glance quietly, never the page it hovered over.
    final VodPlayInfo info;
    try {
      info = await client.play(video).timeout(kVodFetchTimeout);
    } on Object {
      return null;
    }
    return vodPreviewSource(info, video.title, 'vod-preview:${video.bvid ?? video.id}');
  }
}

/// A PGC season's hover preview: the episode the card opens on — or, when
/// the listing named none, the season's first — at its lowest definition.
final class VodSeasonPreview extends ConsumerStatefulWidget {
  /// Previews [season].
  const VodSeasonPreview({required this.season, super.key});

  /// The season shown.
  final VodSeason season;

  @override
  ConsumerState<VodSeasonPreview> createState() => _VodSeasonPreviewState();
}

final class _VodSeasonPreviewState extends ConsumerState<VodSeasonPreview> {
  @override
  Widget build(BuildContext context) {
    return CoverPreviewPlayer(
      key: ValueKey('vod-preview:pgc:${widget.season.seasonId}:${widget.season.episodeId}'),
      resolve: _resolve,
    );
  }

  Future<CoverPreviewSource?> _resolve() async {
    final client = ref.read(vodClientProvider);
    final season = widget.season;
    // The dwell's patience is the module's fetch timeout: a slow or dead
    // answer ends the glance quietly, never the page it hovered over.
    try {
      final detail = season.episodeId == null
          ? await client.seasonDetail(seasonId: season.seasonId).timeout(kVodFetchTimeout)
          : null;
      final episodeId = season.episodeId
          ?? (detail == null || detail.episodes.isEmpty ? null : detail.episodes.first.id);
      if (episodeId == null) return null;
      final info = await client.pgcPlay(episodeId: episodeId).timeout(kVodFetchTimeout);
      return vodPreviewSource(info, season.title, 'vod-preview:pgc:$episodeId');
    } on Object {
      return null;
    }
  }
}

/// The preview source a play answer carries: its lowest picture at the
/// archive's own headers.
CoverPreviewSource? vodPreviewSource(VodPlayInfo info, String title, String id) {
  final picture = _lowestPreviewPicture(info.videos);
  if (picture == null) return null;
  final uri = Uri.parse(picture.url);
  return (
    source: PlayerSource.of(
      id: SourceId(id),
      uri: uri,
      type: SourceType.remote,
      protocol: SourceProtocol.fromScheme(uri.scheme),
      format: SourceFormat.fromUri(uri),
      headers: info.headers.isEmpty ? null : SourceHeaders(info.headers),
      title: title,
    ),
    onDone: null,
  );
}

/// The lowest picture track an archive serves, with AVC winning only a tie
/// because it is the cheaper picture for a muted hover preview to decode.
VodDashVideo? _lowestPreviewPicture(List<VodDashVideo> videos) {
  if (videos.isEmpty) return null;
  int compare(VodDashVideo a, VodDashVideo b) {
    final quality = a.quality.compareTo(b.quality);
    if (quality != 0) return quality;
    final aAvc = a.codecId == 7 || a.codec.toLowerCase().startsWith('avc');
    final bAvc = b.codecId == 7 || b.codec.toLowerCase().startsWith('avc');
    return (aAvc ? 0 : 1).compareTo(bAvc ? 0 : 1);
  }

  final sorted = [...videos]..sort(compare);
  return sorted.first;
}
