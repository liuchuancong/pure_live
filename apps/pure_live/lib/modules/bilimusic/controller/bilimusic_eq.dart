import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:pure_live/app/logging/app_log.dart' show appLog;

import 'package:pure_live/modules/music/controller/playback/eq/music_eq_config.dart';
import 'package:pure_live/modules/music/controller/playback/eq/music_eq_custom_presets.dart';
import 'package:pure_live/modules/music/controller/playback/eq/music_eq_engine_effects.dart';

/// The preference the BiliMusic sound-effect configuration is kept under —
/// the Music module's model, the module's own store.
const String kBiliMusicEqKey = 'bilimusic.eq';

/// The BiliMusic module's sound-effect configuration.
///
/// The chain speaks the same dialect the Music module's does —
/// [musicEqAudioEffects] builds it, the mpv_audio engine applies it — but
/// the stored key is this module's own, so tuning Bilibili's radio does not
/// silently retune the local library. A viewer who wants the two to move
/// together sets 跟随 Music 音效 in the settings, and the playback
/// controller reads the Music provider instead of this one.
final class BiliMusicEqController extends Notifier<MusicEqConfig> {
  /// The last configuration this controller published. The dispose flush
  /// writes this, not `state` — by the time onDispose runs the state getter
  /// is already off-limits, and the write it guarded was silently dropping
  /// the trailing drag's whole save.
  MusicEqConfig? _lastConfig;

  StreamSubscription<Set<String>>? _subscription;
  Timer? _reload;

  /// The store text the current state was read from. The watch's reload
  /// answers only when the text differs, so the controller's own trailing
  /// save — which lands the exact JSON it encoded — never churns the state
  /// (the iptv browse switches' rule).
  String? _rawSeen;

  @override
  MusicEqConfig build() {
    // A store that never came up (the boot's best-effort contract) costs
    // the mirror, not the provider build the EQ sheet and the player bar
    // hang from (the library controller's same gate).
    try {
      _subscription = StoragePrefs.watch().listen(
        (keys) {
          if (!keys.contains(kBiliMusicEqKey)) return;
          _reload?.cancel();
          _reload = Timer(const Duration(milliseconds: 800), () {
            if (!ref.mounted) return;
            String? raw;
            try {
              raw = StoragePrefs.getString(kBiliMusicEqKey);
            } on Object {
              // A store that closed mid-session keeps the curve on screen;
              // nothing was re-read, so there is nothing to re-decode.
              return;
            }
            if (raw == _rawSeen) return;
            _rawSeen = raw;
            // The reload re-hydrates the flush anchor too: a restored curve
            // must not be stamped back over by this controller's dispose save.
            final parsed = _decode(raw);
            _lastConfig = parsed;
            state = parsed;
          });
        },
        onError: (Object _) {
          // A watch stream that dies leaves the curve on its last read; the
          // next drag writes through either way.
        },
      );
    } on Object {
      // No store, no mirror: the snapshot below reads as the default.
    }
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
      final timer = _saveDebounce;
      _saveDebounce = null;
      timer?.cancel();
      unawaited(_save());
    });
    // The boot read rides the same contract as the music module's EQ
    // controller: a store that is not up yet costs this line the flat
    // default, not the provider build the EQ sheet and the player bar hang
    // from (music_eq_config's closed-store fallback).
    String? raw;
    try {
      raw = StoragePrefs.getString(kBiliMusicEqKey);
    } on Object {
      // The default flat curve stands.
    }
    _rawSeen = raw;
    final parsed = _decode(raw);
    _lastConfig = parsed;
    return parsed;
  }

  /// The stored text as a configuration; an absent or unreadable entry is
  /// the default flat curve.
  static MusicEqConfig _decode(String? raw) {
    if (raw == null || raw.isEmpty) return kMusicEqPresets.last.enabledFlat;
    try {
      return MusicEqConfig.fromJson(jsonDecode(raw)) ?? kMusicEqPresets.last.enabledFlat;
    } on Object {
      return kMusicEqPresets.last.enabledFlat;
    }
  }

  /// Replaces the whole configuration and persists it, trailing the write
  /// the way the Music controller does: a drag lands one write, not one per
  /// frame.
  Future<void> update(MusicEqConfig next) async {
    _lastConfig = next;
    state = next;
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 300), () {
      _saveDebounce = null;
      unawaited(_save());
    });
  }

  Timer? _saveDebounce;

  /// Applies a built-in preset, remembering which one the curve came from.
  Future<void> applyPreset(MusicEqPreset preset) async {
    await update(state.copyWith(gains: List<double>.of(preset.gains), presetId: preset.id));
  }

  /// Applies a saved preset — the shelf the Music module keeps; the chain is
  /// the same shape, so the saved curve transfers directly.
  Future<void> applyCustomPreset(MusicCustomEqPreset preset) async {
    await update(
      state.copyWith(
        gains: List<double>.of(preset.gains),
        preampDb: preset.preampDb,
        effects: Map.of(preset.effects),
        nodes: List.of(preset.nodes),
        presetId: '$kMusicCustomPresetPrefix${preset.id}',
      ),
    );
  }

  Future<void> setEffect(String id, {bool? enabled, double? amount, double? detail}) async {
    final next = state.effectOf(id).copyWith(enabled: enabled, amount: amount, detail: detail);
    await update(state.copyWith(effects: {...state.effects, id: next}));
  }

  /// Zeroes every band and the preamp.
  Future<void> reset() async {
    await update(kMusicEqPresets.last.enabledFlat.copyWith(enabled: state.enabled));
  }

  Future<void> _save() async {
    final config = _lastConfig;
    if (config == null) return;
    final json = jsonEncode(config.toJson());
    try {
      await StoragePrefs.setString(kBiliMusicEqKey, json);
      _rawSeen = json;
    } on Object catch (error) {
      // A preference; a closed store loses it — and the loss at least
      // speaks (the settings snapshot's write keeps the same line).
      appLog.forCategory('bilimusic.eq').warning('the EQ config failed to persist', fields: {'error': '$error'});
    }
  }
}

/// The BiliMusic module's sound-effect configuration.
final biliMusicEqProvider = NotifierProvider<BiliMusicEqController, MusicEqConfig>(BiliMusicEqController.new);
