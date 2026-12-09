import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart';
import 'package:pure_live/app/providers/settings/module_settings.dart' show ModuleSettings, moduleSettingsProvider;

/// The player backends this build can choose between.
///
/// mpv (media_kit) is the fallback everywhere and BetterPlayer rides beside
/// it on every native platform (its federated desktop implementations);
/// the IJK (flv_lzc) engine only exists on Android and iOS. The web build
/// honestly has one choice.
enum PlayerKernelBackend {
  mpv('mpv'),
  ijk('ijk'),
  betterPlayer('better_player');

  PlayerKernelBackend(this.id);

  /// The adapter id the kernel registry knows; it is also the `player.backend`
  /// value, so a registry rename has to migrate the stored preference.
  final String id;

  static PlayerKernelBackend fromId(String? id) =>
      PlayerKernelBackend.values.firstWhere((backend) => backend.id == id, orElse: () => PlayerKernelBackend.mpv);
}

/// The engines this platform registers. Desktop pairs mpv with BetterPlayer;
/// Android and iOS add the IJK (flv_lzc) engine on top, and iOS starts on
/// BetterPlayer for the system picture-in-picture window.
List<PlayerKernelBackend> availablePlayerKernelBackends() {
  if (kIsWeb) return const [PlayerKernelBackend.mpv];
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => const [
      PlayerKernelBackend.mpv,
      PlayerKernelBackend.ijk,
      PlayerKernelBackend.betterPlayer,
    ],
    // iOS starts on BetterPlayer: it plays through AVFoundation, and its
    // platform view is the on-screen AVPlayerLayer the system
    // picture-in-picture window lifts. The other two render into a Flutter
    // texture, which the system cannot float.
    TargetPlatform.iOS => const [PlayerKernelBackend.betterPlayer, PlayerKernelBackend.mpv, PlayerKernelBackend.ijk],
    _ => const [PlayerKernelBackend.mpv, PlayerKernelBackend.betterPlayer],
  };
}

/// The viewer's engine choice, persisted under `player.backend` and read
/// when a room opens its playback.
final class PlayerKernelBackendController extends Notifier<PlayerKernelBackend> {
  late ModuleSettings _scope;

  static const String _key = 'player.backend';

  @override
  PlayerKernelBackend build() {
    _scope = ref.watch(moduleSettingsProvider);
    final available = availablePlayerKernelBackends();
    PlayerKernelBackend stored;
    try {
      stored = PlayerKernelBackend.fromId(_scope.getString(_key));
    } on Object {
      stored = PlayerKernelBackend.mpv;
    }
    return available.contains(stored) ? stored : available.first;
  }

  /// Stores the choice; new players use it.
  ///
  /// The engine choice is the app's own, not one module's: it writes the
  /// manifest's bare key — the one the backup, the restore and the LAN
  /// sync carry — and retires a module-scoped copy a pre-sandbox build
  /// may have left, whose first read would otherwise shadow this one
  /// forever.
  Future<void> select(PlayerKernelBackend backend) async {
    if (!availablePlayerKernelBackends().contains(backend) || backend == state) return;
    state = backend;
    try {
      await StoragePrefs.setString(_key, backend.id);
      await StoragePrefs.remove(_scope.storeKey(_key));
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The chosen player backend.
final playerKernelBackendProvider = NotifierProvider<PlayerKernelBackendController, PlayerKernelBackend>(
  PlayerKernelBackendController.new,
  dependencies: [moduleSettingsProvider],
);
