import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/app/providers/boot/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/modules/music/controller/lyric/desktop_lyric_skins.dart'
    show DesktopLyricSkins, warmDesktopLyricSkin;
import 'package:pure_live/modules/music/controller/settings/music_settings_store.dart';

/// The desktop lyric overlay's half of the music module's preferences: its
/// on/off state, its look and how it sits on the screen. The player's own
/// lyric panel lives in the lyric group beside this one.
@immutable
final class MusicDesktopLyricsSettings {
  /// Creates the desktop-lyric preferences.
  const MusicDesktopLyricsSettings({
    required this.desktopLyrics,
    required this.desktopLyricLocked,
    required this.desktopLyricFontSize,
    required this.desktopLyricOpacity,
    required this.desktopLyricTextColor,
    required this.desktopLyricStrokeColor,
    required this.desktopLyricStrokeWidth,
    required this.desktopLyricLineGap,
    required this.desktopLyricBoldLine,
    required this.desktopLyricBoldExtended,
    required this.desktopLyricVertical,
    required this.desktopLyricAlignment,
    required this.desktopLyricBubbleSkin,
    required this.desktopLyricBubbleOpacity,
    required this.desktopLyricSingleLine,
    required this.desktopLyricEffect,
  });

  /// The reference's defaults: the overlay off until it is asked for, a 40 px
  /// white line with a hairline outline (the soft shadow carries legibility
  /// now, so the rim stays thin), stacked 15 px apart.
  static const MusicDesktopLyricsSettings standard = MusicDesktopLyricsSettings(
    desktopLyrics: false,
    desktopLyricLocked: false,
    desktopLyricFontSize: 40,
    desktopLyricOpacity: 1,
    desktopLyricTextColor: 0xFFFFFFFF,
    desktopLyricStrokeColor: 0xFF000000,
    desktopLyricStrokeWidth: 1,
    desktopLyricLineGap: 15,
    desktopLyricBoldLine: true,
    desktopLyricBoldExtended: true,
    desktopLyricVertical: false,
    desktopLyricAlignment: audio.DesktopLyricAlignment.center,
    desktopLyricBubbleSkin: '',
    desktopLyricBubbleOpacity: 0.85,
    desktopLyricSingleLine: false,
    desktopLyricEffect: 'auto',
  );

  /// Whether the desktop lyric overlay was left on.
  final bool desktopLyrics;

  /// Whether the overlay ignores pointer input.
  final bool desktopLyricLocked;

  /// The overlay's font size in logical pixels.
  final double desktopLyricFontSize;

  /// The overlay's opacity, 0.0–1.0.
  final double desktopLyricOpacity;

  /// The overlay's text colour as 0xAARRGGBB.
  final int desktopLyricTextColor;

  /// The overlay's outline colour as 0xAARRGGBB.
  final int desktopLyricStrokeColor;

  /// The overlay's outline width in logical pixels; 0 turns it off.
  final double desktopLyricStrokeWidth;

  /// The gap between the overlay's stacked lines, 0–25 — the reference's
  /// `desktopLyric.style.lineGap`.
  final int desktopLyricLineGap;

  /// Whether the overlay's main line draws bold — the reference's
  /// `desktopLyric.style.isFontWeightLine`.
  final bool desktopLyricBoldLine;

  /// Whether the overlay's translation line draws bold — the reference's
  /// `desktopLyric.style.isFontWeightExtended`.
  final bool desktopLyricBoldExtended;

  /// Whether the desktop lyric reads top-to-bottom in right-to-left columns —
  /// the reference's `desktopLyric.direction` = vertical.
  final bool desktopLyricVertical;

  /// The overlay's horizontal anchoring.
  final audio.DesktopLyricAlignment desktopLyricAlignment;

  /// The bubble skin's id — one of [DesktopLyricSkins.ids], or `''` for no
  /// bubble at all (the context menu's 关闭歌词气泡).
  final String desktopLyricBubbleSkin;

  /// The bubble's opacity multiplier, 0.2–1.0 — 气泡透明度.
  final double desktopLyricBubbleOpacity;

  /// Whether the overlay shows only the current line — 切换单行.
  final bool desktopLyricSingleLine;

  /// The lyric effect preset's id: `'auto'`, `'classic'`, or one of the
  /// window's flourishes (shimmer / breathe / starlight / bounce / wave /
  /// neon).
  final String desktopLyricEffect;

  /// A copy with selected fields replaced.
  MusicDesktopLyricsSettings copyWith({
    bool? desktopLyrics,
    bool? desktopLyricLocked,
    double? desktopLyricFontSize,
    double? desktopLyricOpacity,
    int? desktopLyricTextColor,
    int? desktopLyricStrokeColor,
    double? desktopLyricStrokeWidth,
    int? desktopLyricLineGap,
    bool? desktopLyricBoldLine,
    bool? desktopLyricBoldExtended,
    bool? desktopLyricVertical,
    audio.DesktopLyricAlignment? desktopLyricAlignment,
    String? desktopLyricBubbleSkin,
    double? desktopLyricBubbleOpacity,
    bool? desktopLyricSingleLine,
    String? desktopLyricEffect,
  }) => MusicDesktopLyricsSettings(
    desktopLyrics: desktopLyrics ?? this.desktopLyrics,
    desktopLyricLocked: desktopLyricLocked ?? this.desktopLyricLocked,
    desktopLyricFontSize: desktopLyricFontSize ?? this.desktopLyricFontSize,
    desktopLyricOpacity: desktopLyricOpacity ?? this.desktopLyricOpacity,
    desktopLyricTextColor: desktopLyricTextColor ?? this.desktopLyricTextColor,
    desktopLyricStrokeColor: desktopLyricStrokeColor ?? this.desktopLyricStrokeColor,
    desktopLyricStrokeWidth: desktopLyricStrokeWidth ?? this.desktopLyricStrokeWidth,
    desktopLyricLineGap: desktopLyricLineGap ?? this.desktopLyricLineGap,
    desktopLyricBoldLine: desktopLyricBoldLine ?? this.desktopLyricBoldLine,
    desktopLyricBoldExtended: desktopLyricBoldExtended ?? this.desktopLyricBoldExtended,
    desktopLyricVertical: desktopLyricVertical ?? this.desktopLyricVertical,
    desktopLyricAlignment: desktopLyricAlignment ?? this.desktopLyricAlignment,
    desktopLyricBubbleSkin: desktopLyricBubbleSkin ?? this.desktopLyricBubbleSkin,
    desktopLyricBubbleOpacity: desktopLyricBubbleOpacity ?? this.desktopLyricBubbleOpacity,
    desktopLyricSingleLine: desktopLyricSingleLine ?? this.desktopLyricSingleLine,
    desktopLyricEffect: desktopLyricEffect ?? this.desktopLyricEffect,
  );
}

const String _desktopLyricsKey = 'music.lyric.desktop.enabled';
const String _desktopLyricLockedKey = 'music.lyric.desktop.locked';
const String _desktopLyricFontSizeKey = 'music.lyric.desktop.fontSize';
const String _desktopLyricOpacityKey = 'music.lyric.desktop.opacity';
const String _desktopLyricTextColorKey = 'music.lyric.desktop.textColor';
const String _desktopLyricStrokeColorKey = 'music.lyric.desktop.strokeColor';
const String _desktopLyricStrokeWidthKey = 'music.lyric.desktop.strokeWidth';
const String _desktopLyricLineGapKey = 'music.lyric.desktop.lineGap';
const String _desktopLyricBoldLineKey = 'music.lyric.desktop.boldLine';
const String _desktopLyricBoldExtendedKey = 'music.lyric.desktop.boldExtended';
const String _desktopLyricVerticalKey = 'music.lyric.desktop.vertical';
const String _desktopLyricAlignmentKey = 'music.lyric.desktop.alignment';
const String _desktopLyricBubbleSkinKey = 'music.lyric.desktop.bubbleSkin';
const String _desktopLyricBubbleOpacityKey = 'music.lyric.desktop.bubbleOpacity';
const String _desktopLyricSingleLineKey = 'music.lyric.desktop.singleLine';
const String _desktopLyricEffectKey = 'music.lyric.desktop.effect';

/// Owns the music module's desktop-lyric preferences.
final class MusicDesktopLyricsSettingsController extends Notifier<MusicDesktopLyricsSettings> {
  @override
  MusicDesktopLyricsSettings build() => MusicDesktopLyricsSettings(
    desktopLyrics: readMusicPrefBool(_desktopLyricsKey) ?? false,
    desktopLyricLocked: readMusicPrefBool(_desktopLyricLockedKey) ?? false,
    // Read with the same bounds the setters enforce: a hand-edited store
    // must not smuggle an out-of-range style into the overlay.
    desktopLyricFontSize: (readMusicPrefDouble(_desktopLyricFontSizeKey) ?? 40).clamp(18.0, 72.0),
    desktopLyricOpacity: (readMusicPrefDouble(_desktopLyricOpacityKey) ?? 1).clamp(0.2, 1.0),
    desktopLyricTextColor: readMusicPrefInt(_desktopLyricTextColorKey) ?? 0xFFFFFFFF,
    desktopLyricStrokeColor: readMusicPrefInt(_desktopLyricStrokeColorKey) ?? 0xFF000000,
    desktopLyricStrokeWidth: (readMusicPrefDouble(_desktopLyricStrokeWidthKey) ?? 1).clamp(0.0, 6.0),
    desktopLyricLineGap: (readMusicPrefInt(_desktopLyricLineGapKey) ?? 15).clamp(0, 25),
    desktopLyricBoldLine: readMusicPrefBool(_desktopLyricBoldLineKey) ?? true,
    desktopLyricBoldExtended: readMusicPrefBool(_desktopLyricBoldExtendedKey) ?? true,
    desktopLyricVertical: readMusicPrefBool(_desktopLyricVerticalKey) ?? false,
    desktopLyricAlignment: _readAlignment(),
    // A skin id the registry no longer knows (a renamed preset) reads as
    // "no bubble" — the overlay never sees a dangling path.
    desktopLyricBubbleSkin: _readBubbleSkin(),
    desktopLyricBubbleOpacity: (readMusicPrefDouble(_desktopLyricBubbleOpacityKey) ?? 0.85).clamp(0.2, 1.0),
    desktopLyricSingleLine: readMusicPrefBool(_desktopLyricSingleLineKey) ?? false,
    desktopLyricEffect: readMusicPref(_desktopLyricEffectKey) ?? 'auto',
  );

  static audio.DesktopLyricAlignment _readAlignment() {
    final name = readMusicPref(_desktopLyricAlignmentKey);
    for (final alignment in audio.DesktopLyricAlignment.values) {
      if (alignment.name == name) return alignment;
    }
    return audio.DesktopLyricAlignment.center;
  }

  static String _readBubbleSkin() {
    final id = readMusicPref(_desktopLyricBubbleSkinKey) ?? '';
    return DesktopLyricSkins.ids.contains(id) ? id : '';
  }

  /// Remembers whether the desktop lyric overlay is on.
  Future<void> setDesktopLyrics({required bool visible}) async {
    state = state.copyWith(desktopLyrics: visible);
    await writeMusicPrefBool(_desktopLyricsKey, value: visible);
  }

  /// Locks or unlocks the desktop lyric overlay's click-through mode.
  Future<void> setDesktopLyricLocked({required bool locked}) async {
    state = state.copyWith(desktopLyricLocked: locked);
    await writeMusicPrefBool(_desktopLyricLockedKey, value: locked);
  }

  /// Sets the overlay's font size, within the window's usable range.
  Future<void> setDesktopLyricFontSize(double value) async {
    final clamped = value.clamp(18.0, 72.0);
    state = state.copyWith(desktopLyricFontSize: clamped);
    await writeMusicPrefDouble(_desktopLyricFontSizeKey, clamped);
  }

  /// Sets the overlay's opacity, within the range that stays readable.
  Future<void> setDesktopLyricOpacity(double value) async {
    final clamped = value.clamp(0.2, 1.0);
    state = state.copyWith(desktopLyricOpacity: clamped);
    await writeMusicPrefDouble(_desktopLyricOpacityKey, clamped);
  }

  /// Sets the overlay's text colour as 0xAARRGGBB.
  Future<void> setDesktopLyricTextColor(int value) async {
    state = state.copyWith(desktopLyricTextColor: value);
    await writeMusicPrefInt(_desktopLyricTextColorKey, value);
  }

  /// Sets the overlay's outline colour as 0xAARRGGBB.
  Future<void> setDesktopLyricStrokeColor(int value) async {
    state = state.copyWith(desktopLyricStrokeColor: value);
    await writeMusicPrefInt(_desktopLyricStrokeColorKey, value);
  }

  /// Sets the overlay's outline width; 0 turns the outline off.
  Future<void> setDesktopLyricStrokeWidth(double value) async {
    final clamped = value.clamp(0.0, 6.0);
    state = state.copyWith(desktopLyricStrokeWidth: clamped);
    await writeMusicPrefDouble(_desktopLyricStrokeWidthKey, clamped);
  }

  /// Sets the overlay's line gap, 0–25 — the reference steps it by one
  /// between those bounds.
  Future<void> setDesktopLyricLineGap(int value) async {
    final clamped = value.clamp(0, 25);
    state = state.copyWith(desktopLyricLineGap: clamped);
    await writeMusicPrefInt(_desktopLyricLineGapKey, clamped);
  }

  /// Switches the overlay's bold main line.
  Future<void> setDesktopLyricBoldLine({required bool value}) async {
    state = state.copyWith(desktopLyricBoldLine: value);
    await writeMusicPrefBool(_desktopLyricBoldLineKey, value: value);
  }

  /// Switches the overlay's bold translation line.
  Future<void> setDesktopLyricBoldExtended({required bool value}) async {
    state = state.copyWith(desktopLyricBoldExtended: value);
    await writeMusicPrefBool(_desktopLyricBoldExtendedKey, value: value);
  }

  /// Toggles the vertical reading direction.
  Future<void> setDesktopLyricVertical({required bool value}) async {
    state = state.copyWith(desktopLyricVertical: value);
    await writeMusicPrefBool(_desktopLyricVerticalKey, value: value);
  }

  /// Sets the overlay's horizontal anchoring.
  Future<void> setDesktopLyricAlignment(audio.DesktopLyricAlignment value) async {
    state = state.copyWith(desktopLyricAlignment: value);
    await writeMusicPref(_desktopLyricAlignmentKey, value.name);
  }

  /// Picks the bubble skin; `''` turns the bubble off. The skin's PNG bakes
  /// here rather than in the style read, so the first line under a new skin
  /// already carries it.
  Future<void> setDesktopLyricBubbleSkin(String id) async {
    final known = DesktopLyricSkins.ids.contains(id) ? id : '';
    state = state.copyWith(desktopLyricBubbleSkin: known);
    await writeMusicPref(_desktopLyricBubbleSkinKey, known);
    try {
      warmDesktopLyricSkin(known, ref.read(appPathsProvider).cacheRoot);
    } on Object {
      // No storage layout yet (a bare container, boot still resolving): the
      // bake happens on the first real style read instead.
    }
  }

  /// Sets the bubble's opacity multiplier.
  Future<void> setDesktopLyricBubbleOpacity(double value) async {
    final clamped = value.clamp(0.2, 1.0);
    state = state.copyWith(desktopLyricBubbleOpacity: clamped);
    await writeMusicPrefDouble(_desktopLyricBubbleOpacityKey, clamped);
  }

  /// Switches single-line mode (the upcoming line hidden).
  Future<void> setDesktopLyricSingleLine({required bool value}) async {
    state = state.copyWith(desktopLyricSingleLine: value);
    await writeMusicPrefBool(_desktopLyricSingleLineKey, value: value);
  }

  /// Picks the lyric effect preset (`auto` / `classic` / a flourish id).
  Future<void> setDesktopLyricEffect(String id) async {
    state = state.copyWith(desktopLyricEffect: id);
    await writeMusicPref(_desktopLyricEffectKey, id);
  }
}

/// The music module's desktop-lyric preferences.
final musicDesktopLyricsSettingsProvider =
    NotifierProvider<MusicDesktopLyricsSettingsController, MusicDesktopLyricsSettings>(
      MusicDesktopLyricsSettingsController.new,
    );
