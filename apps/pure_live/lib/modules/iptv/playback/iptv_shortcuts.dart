import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart' show BuildContext, SingleActivator;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/shared.dart' show PlayerShortcutRow, showPlayerShortcuts;

/// The digits a remote or keyboard types a channel number with, in entry
/// order — the one table the play page's bindings and this sheet read.
const List<(LogicalKeyboardKey, int)> iptvDigitKeys = [
  (LogicalKeyboardKey.digit0, 0),
  (LogicalKeyboardKey.digit1, 1),
  (LogicalKeyboardKey.digit2, 2),
  (LogicalKeyboardKey.digit3, 3),
  (LogicalKeyboardKey.digit4, 4),
  (LogicalKeyboardKey.digit5, 5),
  (LogicalKeyboardKey.digit6, 6),
  (LogicalKeyboardKey.digit7, 7),
  (LogicalKeyboardKey.digit8, 8),
  (LogicalKeyboardKey.digit9, 9),
  (LogicalKeyboardKey.numpad0, 0),
  (LogicalKeyboardKey.numpad1, 1),
  (LogicalKeyboardKey.numpad2, 2),
  (LogicalKeyboardKey.numpad3, 3),
  (LogicalKeyboardKey.numpad4, 4),
  (LogicalKeyboardKey.numpad5, 5),
  (LogicalKeyboardKey.numpad6, 6),
  (LogicalKeyboardKey.numpad7, 7),
  (LogicalKeyboardKey.numpad8, 8),
  (LogicalKeyboardKey.numpad9, 9),
];

/// The IPTV play page's keyboard cheat sheet: the keys the picture answers
/// to right now — the shared players' sheet over this module's own table.
/// A live channel keeps its own vocabulary beside the transport's: the
/// arrows zap, a number jumps, the left arrow opens the panel the arrows
/// walk.
///
/// The conditions are the ones the actions run under: the arrows zap only
/// while the control bar is down (a raised bar keeps them for its own focus
/// walk), and the zapper's open panel owns the keys its lists read.
List<PlayerShortcutRow> iptvShortcutRows(Translations t) => [
  PlayerShortcutRow(
    keys: const [SingleActivator(LogicalKeyboardKey.space)],
    label: t.room.shortcutPlayPause,
  ),
  PlayerShortcutRow(
    keys: const [SingleActivator(LogicalKeyboardKey.arrowUp)],
    label: t.iptv.previousChannel,
  ),
  PlayerShortcutRow(
    keys: const [SingleActivator(LogicalKeyboardKey.arrowDown)],
    label: t.iptv.nextChannel,
  ),
  PlayerShortcutRow(
    keys: const [SingleActivator(LogicalKeyboardKey.arrowLeft)],
    label: t.iptv.shortcutOpenZapper,
  ),
  PlayerShortcutRow(
    keys: const [SingleActivator(LogicalKeyboardKey.digit1)],
    label: t.iptv.digitHint,
  ),
  PlayerShortcutRow(
    keys: const [SingleActivator(LogicalKeyboardKey.keyF)],
    label: t.room.shortcutFullscreen,
  ),
  PlayerShortcutRow(
    keys: const [SingleActivator(LogicalKeyboardKey.f11)],
    label: t.room.shortcutFullscreen,
  ),
  PlayerShortcutRow(
    keys: const [SingleActivator(LogicalKeyboardKey.escape)],
    label: t.room.shortcutLeave,
  ),
  PlayerShortcutRow(
    keys: const [
      // `?` is Shift+slash on the common layouts; a layout with its own
      // question key reports that one instead.
      SingleActivator(LogicalKeyboardKey.question),
      SingleActivator(LogicalKeyboardKey.slash, shift: true),
    ],
    label: t.room.shortcutsHelp,
  ),
];

/// Opens the play page's cheat sheet — the `?` verb, the shared players'
/// sheet over this module's own table.
Future<void> showIptvShortcuts(BuildContext context) {
  final t = context.t;
  return showPlayerShortcuts(
    context,
    title: t.room.shortcutsHelp,
    hint: t.room.shortcutsHint,
    rows: iptvShortcutRows(t),
  );
}

/// The activators that fire the sheet — the same pair the table names, so
/// the key that opens the sheet is a key the sheet shows.
List<SingleActivator> iptvShortcutsHelpActivators() => const [
  SingleActivator(LogicalKeyboardKey.question),
  SingleActivator(LogicalKeyboardKey.slash, shift: true),
];
