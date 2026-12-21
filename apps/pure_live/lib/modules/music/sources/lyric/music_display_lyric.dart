import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/modules/music/lyric/settings/music_lyric_settings.dart' show MusicLyricsSettings;
import 'package:pure_live/modules/music/sources/source_cache/music_source_cache.dart' show CachedLyricSource;
import 'package:pure_live/modules/music/sources/text/chinese_s2t.dart' show traditionalize;

final RegExp _wordTag = RegExp(r'<\d+,\d+>');
final RegExp _lineTag = RegExp(r'^\s*(?:\[[^\]]*\]\s*)*');

/// What a stamp's words are compared without: the time tag is gone already,
/// and the platforms space and punctuate their slogan differently.
final RegExp _stampNoise = RegExp(r'[\s\p{P}·。，、！!？?…—-]+', unicode: true);

/// The platforms' own stamps, sent as a lyric line ahead of the song — KuGou's
/// slogan is the whole lyric of any track its site never captioned. Compared
/// with the case, spaces and punctuation gone; a song's own line never reads
/// as one of these.
const Set<String> _stamps = {'酷狗音乐就是歌多', '酷狗音乐', '酷我音乐', 'qq音乐', '网易云音乐', '网易云', '咪咕音乐', '千千音乐', '小米音乐', '抖音音乐'};

String _stripStamps(String lyric) {
  // Every stamp says 音乐: a lyric without the word has none to lose.
  if (!lyric.contains('音乐')) return lyric;
  final lines = lyric.split('\n');
  final kept = <String>[];
  for (final line in lines) {
    final bare = line.replaceFirst(_lineTag, '').replaceAll(_wordTag, '').replaceAll(_stampNoise, '').toLowerCase();
    if (_stamps.contains(bare)) continue;
    kept.add(line);
  }
  return kept.length == lines.length ? lyric : kept.join('\n');
}

/// A source whose lyrics are dressed for the screen before they reach the
/// player: lx-music's `player.isS2t` traditionalizes the text and its
/// `player.isPlayLxlrc` decides whether word timing survives. The raw
/// payloads stay cached below, so a flipped preference applies from the next
/// song load onward.
final class DisplayLyricSource extends CachedLyricSource {
  /// Wraps [inner]'s lyrics behind the current display preferences.
  DisplayLyricSource(super.inner, {required this.settingsOf, this.lyricFallback});

  final MusicLyricsSettings Function() settingsOf;

  /// Asked when this platform holds no lyric for the track: the walk the
  /// host builds over the other platforms, so a song its own site never
  /// captioned still sings. The walk resolves on the raw sources and
  /// never re-enters this class.
  final Future<audio.MusicLyricPayload?> Function(audio.MusicTrack track)? lyricFallback;

  @override
  Future<audio.MusicLyricPayload?> resolveLyric(audio.MusicTrack track) async {
    var payload = await super.resolveLyric(track);
    payload ??= await lyricFallback?.call(track);
    if (payload == null) return null;
    return _dress(payload);
  }

  audio.MusicLyricPayload _dress(audio.MusicLyricPayload payload) {
    final settings = settingsOf();
    var lyric = _stripStamps(payload.lyric);
    if (!settings.playWordLyrics) lyric = lyric.replaceAll(_wordTag, '');
    if (settings.traditionalizeLyric) {
      lyric = traditionalize(lyric);
      final translation = payload.translation;
      final romanization = payload.romanization;
      return audio.MusicLyricPayload(
        lyric: lyric,
        translation: translation == null ? null : traditionalize(translation),
        romanization: romanization,
        format: payload.format,
      );
    }
    if (lyric == payload.lyric) return payload;
    return audio.MusicLyricPayload(
      lyric: lyric,
      translation: payload.translation,
      romanization: payload.romanization,
      format: payload.format,
    );
  }
}
