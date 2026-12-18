import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_mpv_audio/media_core_mpv_audio.dart' show AudioParams;

import 'package:pure_live/modules/music/library/library/music_library.dart' show musicTrackKey;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;

/// The song's own format line, as the engine itself hears it — sample rate,
/// channel count, codec — the caption that joins the song head's facts.
///
/// The engine only reports its parameters once a track is actually decoded,
/// so the line arrives a moment after the song does and stays out of the way
/// until it has something true to say. A backend without the property shows
/// nothing: no engine means no figures, and a placeholder would claim them.
final class MusicAudioFormatLine extends ConsumerWidget {
  /// Draws the line.
  const MusicAudioFormatLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(musicPlayerProvider.select((state) => state.track));
    if (track == null) return const SizedBox.shrink();
    final params = ref.read(musicPlayerProvider.notifier).audioParams();
    if (params == null) return const SizedBox.shrink();
    // Keyed per track: a song change hands the builder a fresh stream, the
    // engine's own rebroadcast — the old parameters cannot leak onto the new
    // song's line while the engine reads the new file.
    return KeyedSubtree(
      key: ValueKey<String>('audio-format-${musicTrackKey(track)}'),
      child: StreamBuilder<AudioParams>(
        stream: params,
        builder: (context, snapshot) {
          final params = snapshot.data;
          final rate = params?.sampleRate;
          if (params == null || rate == null || rate <= 0) return const SizedBox.shrink();
          final colors = DsTheme.colorsOf(context);
          final theme = DsTheme.of(context);
          final khz = rate / 1000;
          final rateText = khz == khz.roundToDouble() ? '${khz.round()}' : khz.toStringAsFixed(1);
          final codec = (params.codecName ?? params.codec ?? '').trim();
          return Text(
            [
              '$rateText kHz',
              if (params.channelCount case final channels? when channels > 0) '$channels ch',
              if (codec.isNotEmpty) codec,
            ].join(' · '),
            style: theme.typography.caption.copyWith(color: colors.textSubtle),
          );
        },
      ),
    );
  }
}
