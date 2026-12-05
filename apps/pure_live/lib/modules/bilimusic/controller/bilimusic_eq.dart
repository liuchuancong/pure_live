import 'dart:async' show Timer, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;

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

  @override
  MusicEqConfig build() {
    ref.onDispose(() {
      final timer = _saveDebounce;
      _saveDebounce = null;
      timer?.cancel();
      unawaited(_save());
    });
    try {
      final raw = StoragePrefs.getString(kBiliMusicEqKey);
      if (raw == null || raw.isEmpty) return kMusicEqPresets.last.enabledFlat;
      final parsed = MusicEqConfig.fromJson(jsonDecode(raw));
      _lastConfig = parsed ?? kMusicEqPresets.last.enabledFlat;
      return _lastConfig!;
    } on Object {
      _lastConfig = kMusicEqPresets.last.enabledFlat;
      return _lastConfig!;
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

  /// Sets one band's gain; the curve stops being a preset's.
  Future<void> setGain(int band, double gain) async {
    final gains = List<double>.of(state.gains);
    gains[band] = gain.clamp(kMusicEqMinGain, kMusicEqMaxGain);
    await update(state.copyWith(gains: gains, clearPreset: true));
  }

  /// Sets the preamp gain.
  Future<void> setPreamp(double preampDb) async {
    await update(state.copyWith(preampDb: preampDb.clamp(kMusicEqMinPreamp, kMusicEqMaxPreamp)));
  }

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
    try {
      await StoragePrefs.setString(kBiliMusicEqKey, jsonEncode(config.toJson()));
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The BiliMusic module's sound-effect configuration.
final biliMusicEqProvider = NotifierProvider<BiliMusicEqController, MusicEqConfig>(BiliMusicEqController.new);
