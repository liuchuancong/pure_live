import 'dart:async' show unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:media_core/media_core.dart' show EngineOption;

import 'package:pure_live/features/settings/playback/player_tuning.dart' show PlayerPresetId, playerTuningProvider, presetNeutralizationOptions;

/// The playback scopes a viewer tunes separately.
///
/// Each shell module resolves to one scope: the live room and IPTV play
/// with their own recipe, the VOD and Hongguo pages with theirs. Output
/// options (drivers, decoders, scalers) stay global — only the
/// network/cache/latency recipe differs per scope.
enum PlayerModuleScope {
  live('player.preset.live'),
  iptv('player.preset.iptv'),
  vod('player.preset.vod'),
  hongguo('player.preset.hongguo');

  PlayerModuleScope(this.storageKey);

  /// The `StoragePrefs` key this scope's recipe is stored under.
  final String storageKey;
}

/// The recipes a scope may pick.
///
/// `lowLatency` never appears on playback-with-a-timeline scopes: its
/// disabled cache turns seeking into a network round trip and its
/// `low_delay` decoder flag mis-orders B-frame sources, so the VOD scopes
/// are offered the stable recipes only.
List<PlayerPresetId> presetsForScope(PlayerModuleScope scope) => switch (scope) {
  PlayerModuleScope.live || PlayerModuleScope.iptv => const [
    PlayerPresetId.balanced,
    PlayerPresetId.lowLatency,
    PlayerPresetId.stableNetwork,
    PlayerPresetId.lowEnd,
    PlayerPresetId.compat,
    PlayerPresetId.rtxVsr,
  ],
  PlayerModuleScope.vod || PlayerModuleScope.hongguo => const [
    PlayerPresetId.balanced,
    PlayerPresetId.stableNetwork,
    PlayerPresetId.lowEnd,
    PlayerPresetId.compat,
    PlayerPresetId.rtxVsr,
  ],
};

/// The recipes of [scope] that exist on this platform.
List<PlayerPresetId> availablePresetsForScope(PlayerModuleScope scope) => [
  for (final preset in presetsForScope(scope))
    if (preset.availableHere) preset,
];

/// The recipe in force for [scope]: the stored pick, else the legacy global
/// tuning's recipe when it fits the scope, else balanced.
PlayerPresetId modulePresetOfScope(
  PlayerModuleScope scope,
  Map<PlayerModuleScope, PlayerPresetId> presets,
) => presets[scope] ?? PlayerPresetId.balanced;

/// One scope's stored recipe, decoded from its `StoragePrefs` document.
PlayerPresetId? _decodeScopePreset(String? raw, List<PlayerPresetId> available) {
  if (raw == null || raw.isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    final name = decoded is Map ? decoded['preset'] : decoded;
    if (name is! String) return null;
    final preset = PlayerPresetId.fromName(name);
    return available.contains(preset) ? preset : null;
  } on Object {
    return null;
  }
}

String _encodeScopePreset(PlayerPresetId preset) => jsonEncode({'preset': preset.name});

/// The recipe each playback scope plays with, persisted per scope.
///
/// First boot seeds every scope from the legacy global tuning's recipe (the
/// value the old kernel page wrote), so an upgrade keeps one behaviour
/// everywhere; from then on the scopes drift independently. A scope without
/// a stored pick reads as balanced.
final class ModulePlayerPresetsController extends Notifier<Map<PlayerModuleScope, PlayerPresetId>> {
  @override
  Map<PlayerModuleScope, PlayerPresetId> build() {
    final legacy = ref.watch(playerTuningProvider).preset;
    return <PlayerModuleScope, PlayerPresetId>{
      for (final scope in PlayerModuleScope.values)
        scope:
            _decodeScopePreset(StoragePrefs.getString(scope.storageKey), availablePresetsForScope(scope)) ??
            (availablePresetsForScope(scope).contains(legacy) ? legacy : PlayerPresetId.balanced),
    };
  }

  /// Stores [preset] for [scope] and returns the options that clear the
  /// previous recipe's keys on a live engine (null when nothing changed).
  List<EngineOption>? setModulePreset(PlayerModuleScope scope, PlayerPresetId preset) {
    final available = availablePresetsForScope(scope);
    if (!available.contains(preset) || state[scope] == preset) return null;
    final previous = state[scope] ?? PlayerPresetId.balanced;
    state = <PlayerModuleScope, PlayerPresetId>{...state, scope: preset};
    try {
      unawaited(StoragePrefs.setString(scope.storageKey, _encodeScopePreset(preset)));
    } on Object {
      // A preference; a closed store loses it.
    }
    return presetNeutralizationOptions(previous, preset);
  }
}

/// The recipes of every playback scope.
final modulePlayerPresetsProvider =
    NotifierProvider<ModulePlayerPresetsController, Map<PlayerModuleScope, PlayerPresetId>>(
      ModulePlayerPresetsController.new,
    );
