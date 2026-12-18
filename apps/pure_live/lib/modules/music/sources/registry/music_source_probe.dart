import 'package:media_core_audio/media_core_audio.dart' as audio;

/// What a health probe said about one platform.
typedef MusicSourceProbe = ({bool ok, int latencyMs, String detail});

/// The keyword every platform is asked when the viewer tests it — a name
/// with songs on every one of the module's platforms, so a miss means the
/// platform, not the query.
const String kMusicSourceProbeKeyword = '周杰伦';

/// Asks [source] for the probe keyword, resolves the first hit, and times
/// the whole walk — the two asks a song really makes, in the order it
/// makes them. The answer words the platform's own refusal when it has
/// one; nothing here throws.
Future<MusicSourceProbe> probeMusicSource(audio.MusicSource source, {String keyword = kMusicSourceProbeKeyword}) async {
  final watch = Stopwatch()..start();
  try {
    final page = await source.search(keyword, pageSize: 5);
    if (page.items.isEmpty) {
      return (ok: false, latencyMs: watch.elapsedMilliseconds, detail: 'no results');
    }
    await source.resolveTrackSource(page.items.first);
    return (ok: true, latencyMs: watch.elapsedMilliseconds, detail: '${page.items.length} results');
  } on Object catch (error) {
    return (ok: false, latencyMs: watch.elapsedMilliseconds, detail: '$error');
  }
}
