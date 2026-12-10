import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/modules/live/shield/panel/shield_entry_wall.dart';

/// One managed list — a keyword list or a blocked-user list — as the settings
/// section shell around [ShieldEntryWall].
///
/// Sharing the wall keeps the room panel and the settings page identical in
/// validation, pattern rendering, search, removal and toasts.
final class ShieldEntryList extends ConsumerWidget {
  /// The list's section.
  const ShieldEntryList({
    required this.icon,
    required this.title,
    required this.entries,
    required this.fieldHint,
    required this.emptyText,
    required this.onAdd,
    required this.onRemove,
    required this.onClear,
    this.countLabel,
    this.hasRoom,
    this.acceptsPatterns = false,
    super.key,
  });

  /// The list's icon (a keyword's funnel, a user's person).
  final DsIconData icon;

  /// The section header's words.
  final String title;

  /// The entries, in stored order.
  final List<String> entries;

  /// The add field's placeholder.
  final String fieldHint;

  /// Whether a word written `/…/` means a regular expression here.
  final bool acceptsPatterns;

  /// What an empty list says.
  final String emptyText;

  /// Optional count label shown in the wall's toolbar.
  final String? countLabel;

  /// Adds an entry; answers false when it is empty or a duplicate.
  final Future<bool> Function(String value) onAdd;

  /// Whether the list still takes an entry, read at the moment of the press;
  /// the field says "full" instead of "already here" when it answers false.
  final Future<bool> Function()? hasRoom;

  /// Removes one entry.
  final Future<void> Function(String value) onRemove;

  /// Drops every entry.
  final Future<void> Function() onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DsListSection(
      header: Text(title),
      children: [
        ShieldEntryWall(
          entries: entries,
          fieldHint: fieldHint,
          acceptsPatterns: acceptsPatterns,
          leadingIcon: icon,
          emptyIcon: icon,
          emptyText: emptyText,
          countLabel: countLabel,
          padding: const EdgeInsets.all(DsSpace.s16),
          onAdd: onAdd,
          hasRoom: hasRoom,
          onRemove: onRemove,
          onClear: onClear,
        ),
      ],
    );
  }
}
