import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show HardwareKeyboard, KeyEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/widgets/app_dialog.dart';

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
  stats,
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
  // The stream's own figures, on the key the media preview shares: one
  // press over the picture, the same panel the more container's tile opens.
  if (!tv)
    RoomShortcutBinding(
      action: RoomShortcutAction.stats,
      keys: const [SingleActivator(LogicalKeyboardKey.keyI)],
      label: t.player.statsToggle,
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

/// The legend on a key cap: the key's own letter or glyph, with the two keys
/// whose default legends are blank or a word named in the viewer's language.
String roomShortcutKeyLabel(SingleActivator activator, Translations t) {
  final key = activator.trigger;
  if (key == LogicalKeyboardKey.space) return t.room.keySpace;
  if (key == LogicalKeyboardKey.escape) return t.room.keyEscape;
  if (key == LogicalKeyboardKey.arrowUp) return '↑';
  if (key == LogicalKeyboardKey.arrowDown) return '↓';
  if (key == LogicalKeyboardKey.f11) return 'F11';
  if (key == LogicalKeyboardKey.question || key == LogicalKeyboardKey.slash) return '?';
  return key.keyLabel;
}

/// The keyboard cheat sheet: the keys this room answers to right now, one row
/// each. Opened by `?` and by the room menu.
Future<void> showRoomShortcuts(BuildContext context, List<RoomShortcutBinding> bindings) => showAppDialog<void>(
  context: context,
  builder: (_) => _RoomShortcutsDialog(bindings: bindings),
);

final class _RoomShortcutsDialog extends StatelessWidget {
  const _RoomShortcutsDialog({required this.bindings});

  final List<RoomShortcutBinding> bindings;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    void close() => Navigator.of(context).pop();
    return CallbackShortcuts(
      // The route handles Escape; the key that opened the sheet closes it too.
      bindings: {
        const SingleActivator(LogicalKeyboardKey.question): close,
        const SingleActivator(LogicalKeyboardKey.slash, shift: true): close,
      },
      child: AppDialog(
        title: Text(t.room.shortcutsHelp),
        description: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Text(t.room.shortcutsHint),
            for (final binding in bindings) _RoomShortcutRow(binding: binding),
          ],
        ),
        actions: [DsButton(onPressed: close, child: Text(t.common.close))],
      ),
    );
  }
}

final class _RoomShortcutRow extends StatelessWidget {
  const _RoomShortcutRow({required this.binding});

  final RoomShortcutBinding binding;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Row(
      children: [
        _KeyCap(label: roomShortcutKeyLabel(binding.keys.first, t)),
        const SizedBox(width: DsSpace.s12),
        Expanded(child: Text(binding.label)),
      ],
    );
  }
}

final class _KeyCap extends StatelessWidget {
  const _KeyCap({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Container(
      constraints: BoxConstraints(minWidth: theme.sizes.xs, minHeight: theme.sizes.xs),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6, vertical: DsSpace.s3),
      decoration: BoxDecoration(
        color: colors.control,
        borderRadius: BorderRadius.circular(theme.radii.control(theme.sizes.xs)),
        border: Border.all(color: colors.borderControl),
      ),
      child: Text(label, style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.text))),
    );
  }
}
