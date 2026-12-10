import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:live_device/live_device.dart' show SystemProxyEndpoint;
import 'package:live_net/live_net.dart' show HttpProxyRoute;
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:media_core/media_core.dart' show EngineOption;

import 'package:pure_live/app/providers/network/network/network_providers.dart'
    show ProxySettings, appProxyRoute, proxySettingsProvider;
import 'package:pure_live/app/providers/network/proxy/system_proxy_provider.dart' show systemProxyProvider;
import 'package:pure_live/features/settings/playback/playback/playback_settings_providers.dart'
    show playbackSettingsProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'player_tuning.g.dart';

/// One-click tuning recipes, the old client's six presets.
enum PlayerPresetId {
  balanced,
  compat,
  rtxVsr,
  lowEnd,
  stableNetwork,
  lowLatency;

  /// Whether the recipe applies on this platform.
  bool get availableHere => switch (this) {
    PlayerPresetId.compat => !kIsWeb && defaultTargetPlatform == TargetPlatform.android,
    PlayerPresetId.rtxVsr => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows,
    _ => true,
  };

  /// The output picks this recipe takes over (null leaves the current
  /// value / engine default).
  ({String? vo, String? hwdec, bool? hardwareDecoding}) get outputOverride => switch (this) {
    PlayerPresetId.compat => (vo: 'mediacodec_embed', hwdec: 'mediacodec', hardwareDecoding: true),
    PlayerPresetId.rtxVsr => (vo: null, hwdec: 'd3d11va', hardwareDecoding: true),
    PlayerPresetId.lowEnd => (vo: null, hwdec: null, hardwareDecoding: false),
    _ => (vo: null, hwdec: null, hardwareDecoding: null),
  };

  /// Output picks this recipe owns, so the advanced page can mark the
  /// matching rows as preset-locked instead of pretending they are free.
  Set<String> get lockedOutputKeys => switch (this) {
    PlayerPresetId.compat => const {'vo', 'hwdec'},
    PlayerPresetId.rtxVsr => const {'hwdec'},
    _ => const {},
  };

  /// mpv properties layered over the base tuning for this recipe.
  Map<String, String> get extraProperties => switch (this) {
    PlayerPresetId.rtxVsr => const {'vf': 'd3d11vpp=scale=2:scaling-mode=nvidia'},
    PlayerPresetId.balanced => const {
      // Bounded memory-only live window matching the reference (32 MiB + 4 MiB)
      // plus automatic FFmpeg HTTP/TCP reconnection so transient upstream drops
      // do not terminate live streams prematurely.
      'cache': 'yes',
      'cache-on-disk': 'no',
      'cache-secs': '6',
      'demuxer-max-bytes': '33554432',
      'demuxer-max-back-bytes': '4194304',
      'demuxer-donate-buffer': 'no',
      'demuxer-readahead-secs': '2',
      'network-timeout': '15',
      'stream-lavf-o': 'reconnect=1,reconnect_streamed=1,reconnect_on_network_error=1,reconnect_on_http_error=4xx,5xx,reconnect_delay_max=5',
    },
    PlayerPresetId.lowEnd => const {
      'vd-lavc-threads': '2',
      'vd-lavc-o': 'lowres=1',
      'vd-lavc-skiploopfilter': 'nonref',
      'audio-buffer': '0.4',
      'demuxer-max-bytes': '41943040',
      'demuxer-readahead-secs': '4',
    },
    PlayerPresetId.stableNetwork => const {
      'cache-secs': '120',
      'demuxer-readahead-secs': '30',
      'stream-lavf-o': 'reconnect=1,reconnect_streamed=1,reconnect_on_network_error=1,reconnect_delay_max=7',
    },
    PlayerPresetId.lowLatency => const {
      // No demuxer cache at all: lowest delay floor and near-zero pane RAM.
      'cache': 'no',
      'demuxer-readahead-secs': '1',
      'cache-pause': 'no',
      // The classic ffplay/ijk live recipe in mpv's keys: skip the format
      // probe buffer and emit decoded frames without reorder delay. The
      // small probe window speeds start-up; exotic sources that need more
      // probing belong on the balanced recipe.
      'demuxer-lavf-o': 'fflags=nobuffer,probesize=32768,analyzeduration=100000',
      'vd-lavc-o': 'flags=low_delay',
      'framedrop': 'decoder+vo',
      'network-timeout': '8',
      // A transient upstream drop must not kill the stream: the engine-level
      // reconnect is cheaper than a full room recovery reopen.
      'stream-lavf-o': 'reconnect=1,reconnect_streamed=1,reconnect_on_network_error=1,reconnect_delay_max=2',
    },
    PlayerPresetId.compat => const {},
  };

  static PlayerPresetId fromName(Object? name) =>
      PlayerPresetId.values.firstWhere((preset) => preset.name == name, orElse: () => PlayerPresetId.balanced);
}

/// The mpv tuning the kernel page edits. Hardware decoding itself stays in
/// [playbackSettingsProvider] (it is a playback preference too), so this
/// holds only the engine's output/decoder options.
typedef PlayerTuning = ({
  bool customOutput,
  String vo,
  String ao,
  String hwdec,
  String videoSync,
  bool interpolation,
  String scale,
  String deinterlace,
  String hwdecCodecs,
  bool audioExclusive,
  bool forceDestroy,
  PlayerPresetId preset,
});

/// The tuning a viewer who never opened the kernel page plays with.
///
/// `forceDestroy` is off by default: leaving a room parks its playback
/// session in the app's standby (`RoomPlaybackStandby`) for the next one,
/// the reference's own behaviour, instead of tearing the controller down
/// per room. The switch stays for the viewer who would rather pay a fresh
/// engine per room.
const PlayerTuning kDefaultPlayerTuning = (
  customOutput: false,
  vo: 'auto',
  ao: 'auto',
  hwdec: 'auto-safe',
  videoSync: 'audio',
  interpolation: false,
  scale: 'bilinear',
  deinterlace: 'auto',
  hwdecCodecs: 'all',
  audioExclusive: false,
  forceDestroy: false,
  preset: PlayerPresetId.balanced,
);

/// How the player's own streams reach the network.
///
/// mpv opens those streams itself — the app's transport never carries them —
/// so the engine is given the app's network proxy explicitly. There is no
/// player-specific proxy: the network page's choice covers both, credential
/// included, because a player that reached the proxy anonymously would fail
/// exactly where the app's own requests succeeded.
typedef PlayerProxyEndpoint = ({String host, int port, String username, String password});

/// The endpoint form mpv needs, or null when the app is direct.
PlayerProxyEndpoint? playerProxyEndpoint(ProxySettings settings, SystemProxyEndpoint system) {
  final route = appProxyRoute(settings, system);
  if (route is! HttpProxyRoute || route.host.isEmpty) return null;
  return (host: route.host, port: route.port, username: route.username, password: route.password);
}

/// The engine option for [endpoint].
///
/// The key is always sent, with an empty value when the app proxy is off (the
/// reference passes it the same way): an empty mpv `http-proxy` means direct
/// and clears a route left by an earlier value. IPv6 literals are bracketed so
/// the URL stays parseable, and mpv is the one consumer whose documentation
/// says it parses `user:pass@` in the proxy URL — so the credential rides here
/// (FFmpeg does not, and gets it as a header instead).
EngineOption playerProxyEngineOption(PlayerProxyEndpoint? endpoint) {
  if (endpoint == null || endpoint.host.isEmpty) return const EngineOption('http-proxy', '');
  final route = HttpProxyRoute(
    host: endpoint.host,
    port: endpoint.port,
    username: endpoint.username,
    password: endpoint.password,
  );
  return EngineOption('http-proxy', route.url(includeCredentials: true));
}

/// The proxy the player runs with: the app's network proxy, resolved the way
/// the app's own requests resolve it (direct when the network page is off, a
/// system proxy included). Every playback surface reads and listens to this,
/// so a change on the network page reaches a player that is already open.
@Riverpod(keepAlive: true)
PlayerProxyEndpoint? playerProxy(Ref ref) {
  return playerProxyEndpoint(ref.watch(proxySettingsProvider), ref.watch(systemProxyProvider));
}

/// The engines' driver/decoder catalogues, per platform. Values are mpv's
/// own keys; the labels the UI shows are the keys unless a friendlier word
/// exists in the locale bundle.
List<String> playerVideoOutputOptions(TargetPlatform platform) => switch (platform) {
  TargetPlatform.windows => const ['auto', 'libmpv', 'gpu', 'gpu-next', 'direct3d', 'null'],
  TargetPlatform.android => const ['auto', 'gpu', 'gpu-next', 'libmpv', 'mediacodec_embed', 'null'],
  TargetPlatform.iOS => const ['auto', 'libmpv'],
  _ => const ['auto', 'libmpv'],
};

List<String> playerAudioOutputOptions(TargetPlatform platform) => switch (platform) {
  TargetPlatform.android => const ['auto', 'audiotrack', 'aaudio', 'opensles', 'null'],
  TargetPlatform.iOS => const ['auto', 'audiounit', 'null'],
  TargetPlatform.windows => const ['auto', 'wasapi', 'win32', 'sdl', 'pcm', 'null'],
  TargetPlatform.macOS => const ['auto', 'audiounit', 'sdl', 'null'],
  TargetPlatform.linux => const ['auto', 'alsa', 'pipewire', 'sdl', 'null'],
  _ => const ['auto', 'null'],
};

/// The hwdec values each platform's mpv build accepts, in display order
/// (auto first, concrete backends next, software decoding last). The
/// reference keeps `no` out of the picker because its hardware-decoding
/// switch covers it; our custom-output mode disables that switch, so `no`
/// stays here as the explicit software route.
List<String> playerHardwareDecoderOptions(TargetPlatform platform) => switch (platform) {
  TargetPlatform.windows => const [
    'auto',
    'auto-safe',
    'auto-copy',
    'd3d11va',
    'd3d11va-copy',
    'nvdec',
    'nvdec-copy',
    'no',
  ],
  TargetPlatform.android => const [
    'auto',
    'auto-safe',
    'auto-unsafe',
    'yes',
    'auto-copy',
    'mediacodec',
    'mediacodec-copy',
    'no',
  ],
  TargetPlatform.iOS ||
  TargetPlatform.macOS => const ['auto', 'auto-safe', 'auto-copy', 'videotoolbox', 'videotoolbox-copy', 'no'],
  TargetPlatform.linux => const [
    'auto',
    'auto-safe',
    'auto-copy',
    'vaapi',
    'vaapi-copy',
    'vdpau',
    'nvdec',
    'nvdec-copy',
    'no',
  ],
  _ => const ['auto', 'auto-safe', 'auto-copy', 'no'],
};

const List<String> playerVideoSyncOptions = [
  'audio',
  'display-resample',
  'display-resample-vdrop',
  'display-resample-drop',
  'display-adrop',
  'display-vdrop',
  'display-desync',
  'desync',
];

/// The video-sync mode in use. The reference migrates the legacy `auto`
/// spelling to `audio` on startup; any other value this build does not offer
/// falls back to that same engine default instead of being sent verbatim.
String normalizePlayerVideoSync(String value) => playerVideoSyncOptions.contains(value) ? value : 'audio';

List<String> playerScaleOptions(TargetPlatform platform) => switch (platform) {
  TargetPlatform.android || TargetPlatform.iOS => const ['lanczos', 'bilinear'],
  _ => const [
    'lanczos',
    'ewa_lanczossharp',
    'ewa_lanczos4sharpest',
    'ewa_lanczos',
    'spline36',
    'spline16',
    'catmull_rom',
    'mitchell',
    'hermite',
    'bicubic_fast',
    'bilinear',
    'nearest',
  ],
};

/// The scaler in use on [platform]. A pick restored from another platform's
/// backup may name a shader this build does not offer (mobile ships only two
/// scalers); the cross-platform default is used instead of sending it.
String effectivePlayerScale(String value, TargetPlatform platform) =>
    playerScaleOptions(platform).contains(value) ? value : 'bilinear';

/// The codec set in use on [platform]. A pick restored from another
/// platform's backup may name a set this build's chooser does not offer
/// (Android ships three sets, the desktop five); `all` is used instead of
/// sending the unreviewed list to mpv and leaving the row reading empty.
String effectivePlayerHwdecCodecs(String value, TargetPlatform platform) =>
    playerHwdecCodecOptions(platform).contains(value) ? value : 'all';

const List<String> playerDeinterlaceOptions = ['auto', 'no', 'yes'];

/// The deinterlace mode in use. The reference keeps only these three values;
/// anything else is sent to mpv verbatim, which can be rejected, so unknown
/// values fall back to the engine default instead.
String normalizePlayerDeinterlace(String value) => playerDeinterlaceOptions.contains(value) ? value : 'auto';

List<String> playerHwdecCodecOptions(TargetPlatform platform) => switch (platform) {
  TargetPlatform.android => const ['h264,hevc', 'h264,hevc,vp9', 'all'],
  _ => const ['all', 'h264,hevc', 'h264,hevc,vp9', 'h264,hevc,vp9,av1'],
};

List<String> playerAudioExclusiveOptions(TargetPlatform platform) =>
    platform == TargetPlatform.windows ? const ['no', 'yes'] : const [];

/// The output driver in use on [platform]. A pick written on another
/// platform (a preset, or a restored backup) may name a driver this engine
/// does not compile; the automatic value is used instead of sending it.
String effectivePlayerVideoOutput(String value, TargetPlatform platform) {
  final options = playerVideoOutputOptions(platform);
  return options.contains(value) ? value : 'auto';
}

/// The audio driver in use on [platform], repaired the same way.
String effectivePlayerAudioOutput(String value, TargetPlatform platform) {
  final options = playerAudioOutputOptions(platform);
  return options.contains(value) ? value : 'auto';
}

/// The hardware decoder in use on [platform]; an unknown pick falls back to
/// the reference's `auto-safe` instead of silently decoding in software.
String effectivePlayerHardwareDecoder(String value, TargetPlatform platform) {
  final options = playerHardwareDecoderOptions(platform);
  return options.contains(value) ? value : 'auto-safe';
}

/// Whether hardware decoding is actually in force. With custom output on,
/// its decoder pick replaces the hardware-decoding switch, so `no` means
/// software decoding even while the switch still reads on; with it off, the
/// switch alone decides.
bool playerHardwareDecodingActive({required bool hardwareDecoding, required PlayerTuning tuning}) =>
    tuning.customOutput ? tuning.hwdec != 'no' : hardwareDecoding;

/// The `hwdec` write every playback surface sends.
///
/// The reference's custom-output switch arms the three expert picks and
/// replaces the hardware-decoding switch while it is on (3.x
/// `media_kit_live_properties.dart` `_output`, v5
/// `MpvEngineConfig.preferredHardwareDecoder`); with the switch off, the
/// decoder pick is inert and the hardware-decoding preference alone decides
/// between `auto-safe` and `no`.
EngineOption playerHardwareDecodingOption({
  required bool hardwareDecoding,
  required PlayerTuning tuning,
  TargetPlatform? platform,
}) {
  final target = platform ?? defaultTargetPlatform;
  if (tuning.customOutput) {
    return EngineOption('hwdec', effectivePlayerHardwareDecoder(tuning.hwdec, target));
  }
  return EngineOption('hwdec', hardwareDecoding ? 'auto-safe' : 'no');
}

/// The `vo` / `ao` writes: only the custom-output switch arms them, and only
/// a concrete driver is sent — `auto` leaves the engine's own default alone,
/// the same way 3.x passes nothing for it.
List<EngineOption> playerOutputEngineOptions({
  required bool hardwareDecoding,
  required PlayerTuning tuning,
  TargetPlatform? platform,
}) {
  final target = platform ?? defaultTargetPlatform;
  return [
    playerHardwareDecodingOption(hardwareDecoding: hardwareDecoding, tuning: tuning, platform: target),
    if (tuning.customOutput) ...[
      if (effectivePlayerVideoOutput(tuning.vo, target) case final vo when vo != 'auto') EngineOption('vo', vo),
      if (effectivePlayerAudioOutput(tuning.ao, target) case final ao when ao != 'auto') EngineOption('ao', ao),
    ],
  ];
}

/// Whether an output driver changed; the render context is bound to it, so a
/// running engine must be rebuilt rather than just reconfigured.
bool playerOutputChanged(PlayerTuning previous, PlayerTuning next) =>
    previous.customOutput != next.customOutput || previous.vo != next.vo || previous.ao != next.ao;

/// The options a playback surface stores for its next open: the output
/// drivers (with the custom-output gate and the hardware-decoding switch),
/// the live input's seekable and protocol declarations, the codec mask,
/// the display's sync and deinterlace modes, interpolation, the scale
/// kernel, the Windows exclusive-audio switch, the active preset's engine
/// properties and the app's proxy endpoint. The live room layers its full
/// [playerTuningOptions] over them when the tuning changes.
List<EngineOption> playerStoredEngineOptions({
  required bool hardwareDecoding,
  required PlayerTuning tuning,
  required PlayerProxyEndpoint? proxy,
  PlayerPresetId? preset,
}) => [
  ...playerOutputEngineOptions(hardwareDecoding: hardwareDecoding, tuning: tuning),
  EngineOption('video-sync', tuning.videoSync),
  if (playerHardwareDecodingActive(hardwareDecoding: hardwareDecoding, tuning: tuning) && tuning.hwdecCodecs != 'all')
    EngineOption('hwdec-codecs', tuning.hwdecCodecs),
  EngineOption('interpolation', tuning.interpolation ? 'yes' : 'no'),
  EngineOption('scale', tuning.scale),
  EngineOption('deinterlace', tuning.deinterlace),
  if (playerAudioExclusiveOptions(defaultTargetPlatform).isNotEmpty)
    EngineOption('audio-exclusive', tuning.audioExclusive ? 'yes' : 'no'),
  for (final entry in (preset ?? tuning.preset).extraProperties.entries) EngineOption(entry.key, entry.value),
  playerProxyEngineOption(proxy),
];

/// Compact, low-memory mpv options for hover previews and multi-pane walls:
/// keeps hardware decoding and proxy routing while capping demuxer RAM,
/// disabling disk caching, and using the lightweight `bilinear` scaler.
List<EngineOption> playerLightweightEngineOptions({
  required bool hardwareDecoding,
  required PlayerTuning tuning,
  required PlayerProxyEndpoint? proxy,
  int maxBytes = 12 * 1024 * 1024,
  int maxBackBytes = 2 * 1024 * 1024,
}) => [
  ...playerOutputEngineOptions(hardwareDecoding: hardwareDecoding, tuning: tuning),
  const EngineOption('cache', 'yes'),
  const EngineOption('cache-on-disk', 'no'),
  const EngineOption('cache-secs', '4'),
  EngineOption('demuxer-max-bytes', '$maxBytes'),
  EngineOption('demuxer-max-back-bytes', '$maxBackBytes'),
  const EngineOption('demuxer-donate-buffer', 'no'),
  const EngineOption('demuxer-readahead-secs', '1'),
  const EngineOption('network-timeout', '15'),
  const EngineOption('interpolation', 'no'),
  const EngineOption('scale', 'bilinear'),
  playerProxyEngineOption(proxy),
];

/// Values that undo a preset's engine properties when another recipe takes
/// over. Kept strictly bounded to the reference's 32 MiB + 4 MiB baseline so
/// switching presets never spikes demuxer memory.
const Map<String, String> _presetNeutralProperties = {
  'vf': '',
  'vd-lavc-threads': '0',
  'vd-lavc-o': 'lowres=0',
  'vd-lavc-skiploopfilter': 'default',
  'audio-buffer': '0.2',
  'demuxer-max-bytes': '33554432',
  'demuxer-max-back-bytes': '4194304',
  'demuxer-donate-buffer': 'no',
  'demuxer-readahead-secs': '2',
  'cache-on-disk': 'no',
  'cache-secs': '6',
  'cache': 'yes',
  'cache-pause': 'yes',
  'framedrop': 'decoder+vo',
  'network-timeout': '15',
  'stream-lavf-o': '',
  // An empty key/value list clears FFmpeg demuxer overrides entirely.
  'demuxer-lavf-o': '',
};

/// The options that clear what [previous] installed and [next] does not set
/// again. Applying the next recipe's own properties on top leaves a new
/// preset's values in force; the keys it does not mention return to the
/// engine baseline instead of keeping the old recipe's buffer or filter.
List<EngineOption> playerPresetTransitionOptions(PlayerTuning previous, PlayerTuning next) {
  if (previous.preset == next.preset) return const [];
  final nextKeys = next.preset.extraProperties.keys.toSet();
  return [
    for (final key in previous.preset.extraProperties.keys)
      if (!nextKeys.contains(key))
        if (_presetNeutralProperties[key] case final value?) EngineOption(key, value),
  ];
}

/// The options a media_kit handle receives for the current tuning. The
/// caller adds the super-resolution shader option; an unsupported option is
/// the engine's answer to accept, never a crash.
List<EngineOption> playerTuningOptions({
  required PlayerTuning tuning,
  required bool hardwareDecoding,
  required PlayerProxyEndpoint? proxy,
  PlayerPresetId? preset,
}) {
  final platform = defaultTargetPlatform;
  final options = <EngineOption>[
    ...playerOutputEngineOptions(hardwareDecoding: hardwareDecoding, tuning: tuning, platform: platform),
    EngineOption('video-sync', tuning.videoSync),
    EngineOption('interpolation', tuning.interpolation ? 'yes' : 'no'),
    EngineOption('scale', tuning.scale),
    EngineOption('deinterlace', tuning.deinterlace),
    // Same gate as the stored set: custom output may decode in software, and
    // `all` is the engine's own list rather than a mask to write.
    if (playerHardwareDecodingActive(hardwareDecoding: hardwareDecoding, tuning: tuning) && tuning.hwdecCodecs != 'all')
      EngineOption('hwdec-codecs', tuning.hwdecCodecs),
    if (playerAudioExclusiveOptions(platform).isNotEmpty)
      EngineOption('audio-exclusive', tuning.audioExclusive ? 'yes' : 'no'),
    for (final entry in (preset ?? tuning.preset).extraProperties.entries) EngineOption(entry.key, entry.value),
    playerProxyEngineOption(proxy),
  ];
  return options;
}

/// Scope-preset counterpart of [playerPresetTransitionOptions]: the options
/// that clear what [previous] installed and [next] does not set again.
/// Decoupled from the global tuning so a module scope switching recipes
/// neutralizes only its own keys.
List<EngineOption> presetNeutralizationOptions(PlayerPresetId previous, PlayerPresetId next) {
  if (previous == next) return const [];
  final nextKeys = next.extraProperties.keys.toSet();
  return [
    for (final key in previous.extraProperties.keys)
      if (!nextKeys.contains(key))
        if (_presetNeutralProperties[key] case final value?) EngineOption(key, value),
  ];
}

String _encodeTuning(PlayerTuning tuning) => jsonEncode({
  'customOutput': tuning.customOutput,
  'vo': tuning.vo,
  'ao': tuning.ao,
  'hwdec': tuning.hwdec,
  'videoSync': tuning.videoSync,
  'interpolation': tuning.interpolation,
  'scale': tuning.scale,
  'deinterlace': tuning.deinterlace,
  'hwdecCodecs': tuning.hwdecCodecs,
  'audioExclusive': tuning.audioExclusive,
  'forceDestroy': tuning.forceDestroy,
  'preset': tuning.preset.name,
});

PlayerTuning _decodeTuning(String? raw) {
  if (raw == null || raw.isEmpty) return kDefaultPlayerTuning;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return kDefaultPlayerTuning;
    T? read<T>(String key, T? fallback) => decoded[key] is T ? decoded[key] as T : fallback;
    // Reference segments are stored per engine and platform, so a preset
    // never crosses devices. One shared segment can (a backup or a synced
    // prefs store). An Android-only or Windows-only recipe must not send its
    // filter/decoder keys to an engine that cannot take them, and the default
    // output take-over belongs to that platform only.
    final storedPreset = PlayerPresetId.fromName(decoded['preset']);
    final presetHere = storedPreset.availableHere;
    return (
      customOutput: presetHere && read('customOutput', kDefaultPlayerTuning.customOutput)!,
      vo: presetHere
          ? effectivePlayerVideoOutput(read('vo', kDefaultPlayerTuning.vo)!, defaultTargetPlatform)
          : kDefaultPlayerTuning.vo,
      ao: effectivePlayerAudioOutput(read('ao', kDefaultPlayerTuning.ao)!, defaultTargetPlatform),
      hwdec: presetHere
          ? effectivePlayerHardwareDecoder(read('hwdec', kDefaultPlayerTuning.hwdec)!, defaultTargetPlatform)
          : kDefaultPlayerTuning.hwdec,
      videoSync: normalizePlayerVideoSync(read('videoSync', kDefaultPlayerTuning.videoSync)!),
      interpolation: read('interpolation', kDefaultPlayerTuning.interpolation)!,
      scale: effectivePlayerScale(read('scale', kDefaultPlayerTuning.scale)!, defaultTargetPlatform),
      deinterlace: normalizePlayerDeinterlace(read('deinterlace', kDefaultPlayerTuning.deinterlace)!),
      hwdecCodecs: effectivePlayerHwdecCodecs(
        read('hwdecCodecs', kDefaultPlayerTuning.hwdecCodecs)!,
        defaultTargetPlatform,
      ),
      audioExclusive: read('audioExclusive', kDefaultPlayerTuning.audioExclusive)!,
      forceDestroy: read('forceDestroy', kDefaultPlayerTuning.forceDestroy)!,
      preset: presetHere ? storedPreset : PlayerPresetId.balanced,
    );
  } on Object {
    return kDefaultPlayerTuning;
  }
}

/// The viewer's mpv tuning, persisted under `player.tuning`.
@Riverpod(keepAlive: true, name: 'playerTuningProvider')
final class PlayerTuningController extends _$PlayerTuningController {
  static const String _key = 'player.tuning';

  StreamSubscription<Set<String>>? _subscription;
  Timer? _reload;

  @override
  PlayerTuning build() {
    // One key carries the whole tuning as one JSON document, so a second
    // window (or a backup restore) writing it directly must refresh this
    // snapshot instead of being overwritten by it on the next slider rest —
    // the whole-document overwrite would otherwise erase the other window's
    // fields without a trace (the vod card settings' watch keeps the same
    // line).
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (!keys.contains(_key)) return;
        _reload?.cancel();
        _reload = Timer(const Duration(milliseconds: 800), () {
          if (ref.mounted) {
            try {
              state = _decodeTuning(StoragePrefs.getString(_key));
            } on Object {
              state = kDefaultPlayerTuning;
            }
          }
        });
      },
      onError: (Object _) {
        // A watch stream that dies leaves the tuning on its last read; the
        // next write goes through either way.
      },
    );
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
    });
    try {
      return _decodeTuning(StoragePrefs.getString(_key));
    } on Object {
      return kDefaultPlayerTuning;
    }
  }

  Future<void> _write(PlayerTuning next) async {
    state = next;
    try {
      await StoragePrefs.setString(_key, _encodeTuning(next));
    } on Object {
      // A preference; a closed store loses it.
    }
  }

  Future<void> setCustomOutput({required bool value}) => _write((
    customOutput: value,
    vo: state.vo,
    ao: state.ao,
    hwdec: state.hwdec,
    videoSync: state.videoSync,
    interpolation: state.interpolation,
    scale: state.scale,
    deinterlace: state.deinterlace,
    hwdecCodecs: state.hwdecCodecs,
    audioExclusive: state.audioExclusive,
    forceDestroy: state.forceDestroy,
    preset: state.preset,
  ));

  Future<void> setVo(String value) => _write((
    customOutput: state.customOutput,
    vo: value,
    ao: state.ao,
    hwdec: state.hwdec,
    videoSync: state.videoSync,
    interpolation: state.interpolation,
    scale: state.scale,
    deinterlace: state.deinterlace,
    hwdecCodecs: state.hwdecCodecs,
    audioExclusive: state.audioExclusive,
    forceDestroy: state.forceDestroy,
    preset: state.preset,
  ));

  Future<void> setAo(String value) => _write((
    customOutput: state.customOutput,
    vo: state.vo,
    ao: value,
    hwdec: state.hwdec,
    videoSync: state.videoSync,
    interpolation: state.interpolation,
    scale: state.scale,
    deinterlace: state.deinterlace,
    hwdecCodecs: state.hwdecCodecs,
    audioExclusive: state.audioExclusive,
    forceDestroy: state.forceDestroy,
    preset: state.preset,
  ));

  Future<void> setHwdec(String value) => _write((
    customOutput: state.customOutput,
    vo: state.vo,
    ao: state.ao,
    hwdec: value,
    videoSync: state.videoSync,
    interpolation: state.interpolation,
    scale: state.scale,
    deinterlace: state.deinterlace,
    hwdecCodecs: state.hwdecCodecs,
    audioExclusive: state.audioExclusive,
    forceDestroy: state.forceDestroy,
    preset: state.preset,
  ));

  Future<void> setVideoSync(String value) => _write((
    customOutput: state.customOutput,
    vo: state.vo,
    ao: state.ao,
    hwdec: state.hwdec,
    videoSync: value,
    interpolation: state.interpolation,
    scale: state.scale,
    deinterlace: state.deinterlace,
    hwdecCodecs: state.hwdecCodecs,
    audioExclusive: state.audioExclusive,
    forceDestroy: state.forceDestroy,
    preset: state.preset,
  ));

  Future<void> setInterpolation({required bool value}) => _write((
    customOutput: state.customOutput,
    vo: state.vo,
    ao: state.ao,
    hwdec: state.hwdec,
    videoSync: state.videoSync,
    interpolation: value,
    scale: state.scale,
    deinterlace: state.deinterlace,
    hwdecCodecs: state.hwdecCodecs,
    audioExclusive: state.audioExclusive,
    forceDestroy: state.forceDestroy,
    preset: state.preset,
  ));

  Future<void> setScale(String value) => _write((
    customOutput: state.customOutput,
    vo: state.vo,
    ao: state.ao,
    hwdec: state.hwdec,
    videoSync: state.videoSync,
    interpolation: state.interpolation,
    scale: value,
    deinterlace: state.deinterlace,
    hwdecCodecs: state.hwdecCodecs,
    audioExclusive: state.audioExclusive,
    forceDestroy: state.forceDestroy,
    preset: state.preset,
  ));

  Future<void> setDeinterlace(String value) => _write((
    customOutput: state.customOutput,
    vo: state.vo,
    ao: state.ao,
    hwdec: state.hwdec,
    videoSync: state.videoSync,
    interpolation: state.interpolation,
    scale: state.scale,
    deinterlace: value,
    hwdecCodecs: state.hwdecCodecs,
    audioExclusive: state.audioExclusive,
    forceDestroy: state.forceDestroy,
    preset: state.preset,
  ));

  Future<void> setHwdecCodecs(String value) => _write((
    customOutput: state.customOutput,
    vo: state.vo,
    ao: state.ao,
    hwdec: state.hwdec,
    videoSync: state.videoSync,
    interpolation: state.interpolation,
    scale: state.scale,
    deinterlace: state.deinterlace,
    hwdecCodecs: value,
    audioExclusive: state.audioExclusive,
    forceDestroy: state.forceDestroy,
    preset: state.preset,
  ));

  Future<void> setAudioExclusive({required bool value}) => _write((
    customOutput: state.customOutput,
    vo: state.vo,
    ao: state.ao,
    hwdec: state.hwdec,
    videoSync: state.videoSync,
    interpolation: state.interpolation,
    scale: state.scale,
    deinterlace: state.deinterlace,
    hwdecCodecs: state.hwdecCodecs,
    audioExclusive: value,
    forceDestroy: state.forceDestroy,
    preset: state.preset,
  ));

  Future<void> setForceDestroy({required bool value}) => _write((
    customOutput: state.customOutput,
    vo: state.vo,
    ao: state.ao,
    hwdec: state.hwdec,
    videoSync: state.videoSync,
    interpolation: state.interpolation,
    scale: state.scale,
    deinterlace: state.deinterlace,
    hwdecCodecs: state.hwdecCodecs,
    audioExclusive: state.audioExclusive,
    forceDestroy: value,
    preset: state.preset,
  ));

  /// Applies one recipe: its output picks, its hardware-decoding state and
  /// its extra mpv properties (read from [PlayerPresetId.extraProperties] by
  /// the engine-option builder).
  Future<void> applyPreset(PlayerPresetId preset) async {
    if (!preset.availableHere) return;
    final override = preset.outputOverride;
    if (override.hardwareDecoding case final decoding?) {
      await ref.read(playbackSettingsProvider.notifier).setHardwareDecoding(value: decoding);
    }
    await _write((
      customOutput: override.vo != null || override.hwdec != null,
      vo: override.vo ?? 'auto',
      ao: state.ao,
      hwdec: override.hwdec ?? 'auto-safe',
      videoSync: state.videoSync,
      interpolation: state.interpolation,
      scale: state.scale,
      deinterlace: state.deinterlace,
      hwdecCodecs: state.hwdecCodecs,
      audioExclusive: state.audioExclusive,
      forceDestroy: state.forceDestroy,
      preset: preset,
    ));
  }

  /// Restores the kernel page's own fields, matching the reference's
  /// `kernelSettings` reset: hardware decoding, presets, custom output and the
  /// three drivers. Advanced mpv options (sync, scaling, deinterlacing,
  /// codec mask, exclusive audio) and the preferred qualities stay as set.
  Future<void> resetKernelDefaults() => _write((
    customOutput: kDefaultPlayerTuning.customOutput,
    vo: kDefaultPlayerTuning.vo,
    ao: kDefaultPlayerTuning.ao,
    hwdec: kDefaultPlayerTuning.hwdec,
    videoSync: state.videoSync,
    interpolation: state.interpolation,
    scale: state.scale,
    deinterlace: state.deinterlace,
    hwdecCodecs: state.hwdecCodecs,
    audioExclusive: state.audioExclusive,
    forceDestroy: kDefaultPlayerTuning.forceDestroy,
    preset: kDefaultPlayerTuning.preset,
  ));
}
