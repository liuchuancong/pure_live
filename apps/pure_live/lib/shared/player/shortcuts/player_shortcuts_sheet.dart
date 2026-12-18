import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// One row the shortcuts sheet shows: the keys that fire a verb and the line
/// beside them. The table a page keeps and the sheet it opens read the same
/// shape, so a row the sheet shows is a key the page answers.
final class PlayerShortcutRow {
  /// A sheet row for [keys] doing [label]'s work.
  const PlayerShortcutRow({required this.keys, required this.label});

  /// The keys that fire the verb; several where a layout spells the same key
  /// differently (`?`).
  final List<SingleActivator> keys;

  /// The localized line beside the key caps.
  final String label;
}

/// The legend on a key cap: the key's own letter or glyph, with the two keys
/// whose default legends are blank or a word named in the viewer's language.
String playerShortcutKeyLabel(SingleActivator activator, Translations t) {
  final key = activator.trigger;
  if (key == LogicalKeyboardKey.space) return t.room.keySpace;
  if (key == LogicalKeyboardKey.escape) return t.room.keyEscape;
  if (key == LogicalKeyboardKey.arrowUp) return '↑';
  if (key == LogicalKeyboardKey.arrowDown) return '↓';
  if (key == LogicalKeyboardKey.arrowLeft) return '←';
  if (key == LogicalKeyboardKey.arrowRight) return '→';
  if (key == LogicalKeyboardKey.f11) return 'F11';
  if (key == LogicalKeyboardKey.comma) return ',';
  if (key == LogicalKeyboardKey.period) return '.';
  if (key == LogicalKeyboardKey.question || key == LogicalKeyboardKey.slash) return '?';
  return key.keyLabel;
}

/// The players' keyboard cheat sheet: the keys the screen answers to right
/// now, one row each — the live room's sheet, generalized for every page
/// that plays. Opened by `?` and by the page's own menu; the key that opened
/// the sheet closes it too.
Future<void> showPlayerShortcuts(
  BuildContext context, {
  required String title,
  required String hint,
  required List<PlayerShortcutRow> rows,
}) => showAppDialog<void>(context: context, builder: (_) => _PlayerShortcutsDialog(title: title, hint: hint, rows: rows));

final class _PlayerShortcutsDialog extends StatelessWidget {
  const _PlayerShortcutsDialog({required this.title, required this.hint, required this.rows});

  final String title;
  final String hint;
  final List<PlayerShortcutRow> rows;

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
        title: Text(title),
        description: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Text(hint),
            for (final row in rows) _PlayerShortcutRow(row: row),
          ],
        ),
        actions: [DsButton(onPressed: close, child: Text(t.common.close))],
      ),
    );
  }
}

final class _PlayerShortcutRow extends StatelessWidget {
  const _PlayerShortcutRow({required this.row});

  final PlayerShortcutRow row;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Row(
      children: [
        _KeyCap(label: playerShortcutKeyLabel(row.keys.first, t)),
        const SizedBox(width: DsSpace.s12),
        Expanded(child: Text(row.label)),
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
