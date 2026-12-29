import 'package:pure_live/modules/music/settings/music_ui_settings.dart' show MusicPlayerMode;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_stage_session.g.dart';

/// Session-only player stage choices: the run's 封面/歌词 mode override and the
/// artwork's vinyl / square cover style. Kept alive for the session so opening
/// the player from the mini bar or returning from a pushed page never resets
/// the view; restarting the app falls back to the designed defaults (stored
/// default mode from `music.playerMode` and the turntable).
final class MusicStageSessionState {
  /// Creates the session snapshot.
  const MusicStageSessionState({this.modeOverride, this.vinyl = true});

  /// This run's explicit mode choice, or null while the stored default rules.
  final MusicPlayerMode? modeOverride;

  /// Whether the artwork draws the turntable (true) or the square cover.
  final bool vinyl;
}

/// Owns [MusicStageSessionState] in memory only — no storage writes.
@Riverpod(keepAlive: true, name: 'musicStageSessionProvider')
final class MusicStageSessionController extends _$MusicStageSessionController {
  @override
  MusicStageSessionState build() => const MusicStageSessionState();

  /// Chooses this run's 封面/歌词 mode without touching the stored default.
  void chooseMode(MusicPlayerMode mode) {
    if (state.modeOverride == mode) return;
    state = MusicStageSessionState(modeOverride: mode, vinyl: state.vinyl);
  }

  /// Switches between the vinyl turntable and the square cover.
  void setVinyl({required bool value}) {
    if (state.vinyl == value) return;
    state = MusicStageSessionState(modeOverride: state.modeOverride, vinyl: value);
  }
}
