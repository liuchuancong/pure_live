import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

/// One search condition as its own dropdown: the current choice's words on
/// the trigger in the toolbar's own quiet voice, the station's options
/// inside with the taken one checked, and a pick asking the station again
/// at once — the panel's waits-for-confirm flow is the narrow window's,
/// where these entries do not stand.
///
/// The condition owns nothing: its value and its ask belong to the page
/// (or the search state it reads), handed in as [value] and [onSelected].
final class SearchConditionMenu<T> extends StatelessWidget {
  /// Builds the dropdown over [options]; [filtered] wears the accent on the
  /// trigger once the condition stands away from its default.
  const SearchConditionMenu({
    required this.semanticLabel,
    required this.options,
    required this.value,
    required this.onSelected,
    this.filtered = false,
    super.key,
  });

  /// The menu's name for the screen reader.
  final String semanticLabel;

  /// The station's choices: each a value and its words.
  final List<(T, String)> options;

  /// The condition's current value.
  final T value;

  /// Runs the pick: the menu closes and the ask re-runs. A pick of the
  /// standing value closes the menu without asking again.
  final ValueChanged<T> onSelected;

  /// Whether the condition stands away from its default — the accent on the
  /// trigger's words and chevron alike.
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    final current = options.firstWhere((option) => option.$1 == value, orElse: () => options.first).$2;
    return DsMenuAnchor(
      semanticLabel: semanticLabel,
      items: [
        for (final (optionValue, label) in options)
          DsMenuItem(
            label: Text(label),
            trailing: optionValue == value ? const DsIcon(DsIcons.check, size: 16) : null,
            onPressed: () {
              if (optionValue == value) return;
              onSelected(optionValue);
            },
          ),
      ],
      builder: (context, controller, _) => _trigger(context, current, controller.toggle),
    );
  }

  /// The trigger: the current choice's words in the toolbar's own quiet
  /// voice, a chevron naming the dropdown, the accent wearing on both once
  /// the conditions stand away from their defaults.
  Widget _trigger(BuildContext context, String label, VoidCallback onTap) {
    final colors = DsTheme.colorsOf(context);
    final ink = filtered ? colors.accentText : colors.textMuted;
    return DsButton(
      variant: filtered ? DsButtonVariant.tinted : DsButtonVariant.secondary,
      size: DsSize.sm,
      onPressed: onTap,
      trailing: DsIcon(DsIcons.chevronDown, size: 14, color: ink),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: ink),
      ),
    );
  }
}
