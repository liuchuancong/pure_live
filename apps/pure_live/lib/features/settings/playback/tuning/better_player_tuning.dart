import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:media_core_better_player/media_core_better_player.dart'
    show BufferingConfiguration, CacheConfiguration;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'better_player_tuning.g.dart';

/// The Better Player kernel's buffering recipes. The engine reads its buffer
/// sizes off the data source each open builds, so the recipe maps onto the
/// platform interface's own four millisecond fields — the same knobs the mpv
/// presets reach through the demuxer cache keys.
enum BetterPlayerBuffering {
  /// The engine's own defaults: the balanced read for most networks.
  standard,

  /// Small buffers and an early first frame — the live-room shape, where
  /// seconds of delay matter more than a stall margin.
  lowLatency,

  /// Long read-ahead that rides through network dips without stalling —
  /// the VOD shape, where a bigger wait buys a steadier picture.
  large;

  /// The engine configuration this recipe stands for.
  BufferingConfiguration get configuration => switch (this) {
    BetterPlayerBuffering.standard => const BufferingConfiguration(),
    BetterPlayerBuffering.lowLatency => const BufferingConfiguration(
      minBufferMs: 5000,
      maxBufferMs: 20000,
      bufferForPlaybackMs: 500,
      bufferForPlaybackAfterRebufferMs: 1000,
    ),
    BetterPlayerBuffering.large => const BufferingConfiguration(
      minBufferMs: 60000,
      maxBufferMs: 1200000,
      bufferForPlaybackMs: 8000,
      bufferForPlaybackAfterRebufferMs: 10000,
    ),
  };
}

/// The Better Player kernel's own tunables. Deliberately narrow: the fit,
/// the background lifecycle, the screen sleep and the fullscreen
/// orientation are the app's machinery and stay off this record — only
/// what the engine itself offers and nothing else already manages is here.
typedef BetterPlayerTuning = ({BetterPlayerBuffering buffering, bool cache, int rotation});

/// The tuning a viewer who never opened the advanced page plays with: the
/// engine's own defaults, no disk cache, an upright picture.
const BetterPlayerTuning kDefaultBetterPlayerTuning = (
  buffering: BetterPlayerBuffering.standard,
  cache: false,
  rotation: 0,
);

const List<int> _kBetterPlayerRotations = [0, 90, 180, 270];

String _encodeBetterPlayerTuning(BetterPlayerTuning tuning) => jsonEncode({
  'buffering': tuning.buffering.name,
  'cache': tuning.cache,
  'rotation': tuning.rotation,
});

BetterPlayerTuning _decodeBetterPlayerTuning(String? raw) {
  if (raw == null || raw.isEmpty) return kDefaultBetterPlayerTuning;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return kDefaultBetterPlayerTuning;
    return (
      buffering: BetterPlayerBuffering.values.firstWhere(
        (value) => value.name == decoded['buffering'],
        orElse: () => BetterPlayerBuffering.standard,
      ),
      cache: decoded['cache'] is bool && decoded['cache'] as bool,
      rotation: _kBetterPlayerRotations.contains(decoded['rotation']) ? decoded['rotation'] as int : 0,
    );
  } on Object {
    return kDefaultBetterPlayerTuning;
  }
}

/// The viewer's Better Player tuning, persisted under
/// `player.betterPlayerTuning`.
@Riverpod(keepAlive: true, name: 'betterPlayerTuningProvider')
final class BetterPlayerTuningController extends _$BetterPlayerTuningController {
  static const String _key = 'player.betterPlayerTuning';

  @override
  BetterPlayerTuning build() {
    try {
      return _decodeBetterPlayerTuning(StoragePrefs.getString(_key));
    } on Object {
      return kDefaultBetterPlayerTuning;
    }
  }

  Future<void> _write(BetterPlayerTuning next) async {
    state = next;
    try {
      await StoragePrefs.setString(_key, _encodeBetterPlayerTuning(next));
    } on Object {
      // A preference; a closed store loses it.
    }
  }

  /// Stores the buffering recipe; the data source built for the next open
  /// carries it to the engine.
  Future<void> setBuffering(BetterPlayerBuffering value) =>
      _write((buffering: value, cache: state.cache, rotation: state.rotation));

  /// Turns the network sources' disk cache on or off, the engine's own
  /// [CacheConfiguration.useCache].
  Future<void> setCache({required bool value}) =>
      _write((buffering: state.buffering, cache: value, rotation: state.rotation));

  /// Rotates the decoded picture, in degrees, for sources whose frames
  /// arrive turned.
  Future<void> setRotation(int value) =>
      _write((buffering: state.buffering, cache: state.cache, rotation: value));
}
