import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart' show BuildContext, SingleActivator;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/shared.dart' show PlayerShortcutRow, showPlayerShortcuts;

/// The keys the station's watch page answers to. The page's own bindings and
/// the `?` sheet read this one table, so a line the sheet shows is a key the
/// page answers — the live room's own rule, carried onto this station's
/// player.
///
/// The conditions are the ones the actions run under: a TV remote keeps the
/// arrows on focus, and a narrow phone carries no letter keys at all.
List<PlayerShortcutRow> vodShortcutRows(
  Translations t, {
  required bool tv,
  required bool windowFullscreen,
}) => [
  PlayerShortcutRow(
    keys: const [SingleActivator(LogicalKeyboardKey.space)],
    label: t.room.shortcutPlayPause,
  ),
  PlayerShortcutRow(
    keys: const [SingleActivator(LogicalKeyboardKey.arrowLeft)],
    label: t.vod.shortcutSeekBack,
  ),
  PlayerShortcutRow(
    keys: const [SingleActivator(LogicalKeyboardKey.arrowRight)],
    label: t.vod.shortcutSeekForward,
  ),
  if (!tv) ...[
    PlayerShortcutRow(
      keys: const [SingleActivator(LogicalKeyboardKey.arrowUp)],
      label: t.room.shortcutVolumeUp,
    ),
    PlayerShortcutRow(
      keys: const [SingleActivator(LogicalKeyboardKey.arrowDown)],
      label: t.room.shortcutVolumeDown,
    ),
    PlayerShortcutRow(keys: const [SingleActivator(LogicalKeyboardKey.keyM)], label: t.room.shortcutMute),
    PlayerShortcutRow(keys: const [SingleActivator(LogicalKeyboardKey.comma)], label: t.vod.shortcutSpeedDown),
    PlayerShortcutRow(keys: const [SingleActivator(LogicalKeyboardKey.period)], label: t.vod.shortcutSpeedUp),
    PlayerShortcutRow(keys: const [SingleActivator(LogicalKeyboardKey.keyF)], label: t.room.shortcutFullscreen),
    // The windowed fullscreen is a desktop window's own answer: the picture
    // fills the app window while the window stays a window, the key that
    // fills the screen keeping the shell out of it.
    if (windowFullscreen)
      PlayerShortcutRow(
        keys: const [SingleActivator(LogicalKeyboardKey.f11)],
        label: t.vod.shortcutWindowFullscreen,
      ),
    PlayerShortcutRow(keys: const [SingleActivator(LogicalKeyboardKey.escape)], label: t.room.shortcutLeave),
    PlayerShortcutRow(
      keys: const [
        // `?` is Shift+slash on the common layouts; a layout with its own
        // question key reports that one instead.
        SingleActivator(LogicalKeyboardKey.question),
        SingleActivator(LogicalKeyboardKey.slash, shift: true),
      ],
      label: t.room.shortcutsHelp,
    ),
  ],
];

/// Opens the watch page's cheat sheet — the `?` verb, the shared players'
/// sheet over this station's own table.
Future<void> showVodShortcuts(BuildContext context, {required bool tv, required bool windowFullscreen}) {
  final t = context.t;
  return showPlayerShortcuts(
    context,
    title: t.room.shortcutsHelp,
    hint: t.room.shortcutsHint,
    rows: vodShortcutRows(t, tv: tv, windowFullscreen: windowFullscreen),
  );
}

/// The activators that fire the sheet — the same pair the table names, so
/// the key that opens the sheet is a key the sheet shows.
List<SingleActivator> vodShortcutsHelpActivators() => const [
  SingleActivator(LogicalKeyboardKey.question),
  SingleActivator(LogicalKeyboardKey.slash, shift: true),
];
