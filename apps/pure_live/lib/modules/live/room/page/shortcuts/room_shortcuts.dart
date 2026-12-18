import 'package:flutter/services.dart' show HardwareKeyboard, KeyEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/player/shortcuts/player_shortcuts_sheet.dart'
    show PlayerShortcutRow, showPlayerShortcuts;

/// A room key that stands down while the viewer types. The chat composer
/// sits inside the page's shortcut subtree, and a bare letter the bindings
/// match would otherwise never reach the field — a matched shortcut marks
/// the key handled, and a handled key never turns into a character. The
/// activator refuses while a text field owns the focus, so the letter falls
/// through to the field and the page's verb waits its turn.
final class NotWhileEditingActivator implements ShortcutActivator {
  /// Wraps [activator] (the room table's own key and modifiers).
  const NotWhileEditingActivator(this.activator);

  /// The key this stands in for, matched exactly as the table spells it.
  final ShortcutActivator activator;

  @override
  bool accepts(KeyEvent event, HardwareKeyboard state) {
    // The focus a field holds is the one inside it; the ancestors of that
    // focus carry the EditableText it types into. An IME composition reports
    // a process key, which never matches the table's letters, so composing
    // stays untouched.
    var editing = false;
    FocusManager.instance.primaryFocus?.context?.visitAncestorElements((element) {
      if (element.widget is EditableText) {
        editing = true;
        return false;
      }
      return true;
    });
    if (editing) return false;
    return activator.accepts(event, state);
  }

  @override
  Iterable<LogicalKeyboardKey>? get triggers => activator.triggers;

  @override
  String debugDescribeKeys() => activator.debugDescribeKeys();
}

/// What a room key does. The page maps each one to its own controllers; the
/// table below only names the verb.
enum RoomShortcutAction {
  playPause,
  fullscreen,
  systemFullscreen,
  leave,
  volumeUp,
  volumeDown,
  mute,
  chatColumn,
  screenshot,
  retry,
  help,
}

/// One key the room answers to: the verb, the activators that fire it, and the
/// line the help sheet shows for it.
@immutable
final class RoomShortcutBinding {
  const RoomShortcutBinding({required this.action, required this.keys, required this.label});

  /// What the keys do.
  final RoomShortcutAction action;

  /// The keys that fire the action; several where a layout spells the same
  /// key differently (`?`).
  final List<SingleActivator> keys;

  /// The localized line beside the key caps.
  final String label;
}

/// The room's keys and its help sheet read this one table, so a line the
/// sheet shows is a key the page answers. The conditions are the ones the
/// actions run under: a TV remote keeps the arrows on focus, a narrow window
/// has no chat column to fold, and a backend without a capture route has no
/// frame to save.
List<RoomShortcutBinding> roomShortcutBindings(
  Translations t, {
  required bool tv,
  required bool chatColumn,
  required bool canCaptureScreenshot,
}) => [
  RoomShortcutBinding(
    action: RoomShortcutAction.playPause,
    keys: const [SingleActivator(LogicalKeyboardKey.space)],
    label: t.room.shortcutPlayPause,
  ),
  RoomShortcutBinding(
    action: RoomShortcutAction.fullscreen,
    keys: const [SingleActivator(LogicalKeyboardKey.keyF)],
    label: t.room.shortcutFullscreen,
  ),
  RoomShortcutBinding(
    action: RoomShortcutAction.systemFullscreen,
    keys: const [SingleActivator(LogicalKeyboardKey.f11)],
    label: t.room.shortcutSystemFullscreen,
  ),
  RoomShortcutBinding(
    action: RoomShortcutAction.leave,
    keys: const [SingleActivator(LogicalKeyboardKey.escape)],
    label: t.room.shortcutLeave,
  ),
  if (!tv) ...[
    RoomShortcutBinding(
      action: RoomShortcutAction.volumeUp,
      keys: const [SingleActivator(LogicalKeyboardKey.arrowUp)],
      label: t.room.shortcutVolumeUp,
    ),
    RoomShortcutBinding(
      action: RoomShortcutAction.volumeDown,
      keys: const [SingleActivator(LogicalKeyboardKey.arrowDown)],
      label: t.room.shortcutVolumeDown,
    ),
    RoomShortcutBinding(
      action: RoomShortcutAction.mute,
      // The M every other player in the app answers to.
      keys: const [SingleActivator(LogicalKeyboardKey.keyM)],
      label: t.room.shortcutMute,
    ),
  ],
  if (chatColumn)
    RoomShortcutBinding(
      action: RoomShortcutAction.chatColumn,
      keys: const [SingleActivator(LogicalKeyboardKey.keyT)],
      label: t.room.shortcutChatColumn,
    ),
  if (!tv && canCaptureScreenshot)
    RoomShortcutBinding(
      action: RoomShortcutAction.screenshot,
      keys: const [SingleActivator(LogicalKeyboardKey.keyS)],
      label: t.player.screenshot,
    ),
  RoomShortcutBinding(
    action: RoomShortcutAction.retry,
    keys: const [SingleActivator(LogicalKeyboardKey.keyR)],
    label: t.common.retry,
  ),
  if (!tv)
    RoomShortcutBinding(
      action: RoomShortcutAction.help,
      keys: const [
        // `?` is Shift+slash on the common layouts; a layout with its own
        // question key reports that one instead.
        SingleActivator(LogicalKeyboardKey.question),
        SingleActivator(LogicalKeyboardKey.slash, shift: true),
      ],
      label: t.room.shortcutsHelp,
    ),
];

/// The keyboard cheat sheet: the keys this room answers to right now, one row
/// each. Opened by `?` and by the room menu; the sheet itself is the shared
/// players' one, this table's rows handed to it.
Future<void> showRoomShortcuts(BuildContext context, List<RoomShortcutBinding> bindings) {
  final t = context.t;
  return showPlayerShortcuts(
    context,
    title: t.room.shortcutsHelp,
    hint: t.room.shortcutsHint,
    rows: [for (final binding in bindings) PlayerShortcutRow(keys: binding.keys, label: binding.label)],
  );
}
