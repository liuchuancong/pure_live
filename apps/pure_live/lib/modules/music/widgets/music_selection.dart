import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';

/// One list's multi-select state, keyed by position: a list holding the same
/// song twice picks each copy on its own — the playlist detail's own rule —
/// and value-keyed toggles would make the copies light each other up.
///
/// The state mutates in place; the owning view wraps every verb in its own
/// `setState`, the way the 本地音乐 list has always driven its selection.
/// Positions are clamped wherever they are read, so a list that shrinks
/// under a held selection (a rescan, a page that failed to load) never
/// counts rows that are no longer on screen.
final class MusicRowSelection {
  bool _selecting = false;

  /// Whether a tap picks the span up to it — the reference's 区间 — instead
  /// of toggling one row (单选).
  bool rangeMode = false;

  /// The picked rows by position.
  final Set<int> _picked = <int>{};

  /// The row a span is measured from — the reference's prevSelectIndex.
  int? _anchor;

  /// Whether the list is picking rows.
  bool get selecting => _selecting;

  /// Whether [index] is picked.
  bool isPicked(int index) => _picked.contains(index);

  /// How many picked rows are still on a list of [totalCount] rows.
  int pickedIn(int totalCount) => _picked.where((index) => index >= 0 && index < totalCount).length;

  /// Enters or leaves picking mode; leaving also drops the picks, the span
  /// and the anchor — the state a re-entry should not inherit.
  void setSelecting({required bool selecting}) {
    if (!selecting) {
      reset();
      return;
    }
    _selecting = true;
  }

  /// Clears everything, staying in or out of picking mode as [selecting]
  /// says.
  void reset() {
    _selecting = false;
    rangeMode = false;
    _anchor = null;
    _picked.clear();
  }

  /// Toggles one row and moves the anchor to it.
  void toggleAt(int index) {
    if (!_picked.remove(index)) _picked.add(index);
    _anchor = index;
  }

  /// The reference's 区间 tap: it replaces the selection with the span from
  /// the anchor to [index] on a list of [totalCount] rows; the first tap
  /// just picks one and a tap on the anchor itself clears — and only those
  /// two move the anchor.
  void rangeAt(int totalCount, int index) {
    final anchor = _anchor;
    if (anchor == null || anchor >= totalCount || _picked.isEmpty) {
      _picked
        ..clear()
        ..add(index);
      _anchor = index;
    } else if (anchor == index) {
      _picked.clear();
    } else {
      final start = anchor < index ? anchor : index;
      final end = (anchor < index ? index : anchor).clamp(0, totalCount - 1);
      _picked
        ..clear()
        ..addAll([for (var i = start; i <= end; i++) i]);
    }
  }

  /// The reference's 全选 toggle: with everything on screen picked, the tap
  /// clears. The comparison reads the rows still on screen — a list that
  /// shrank under a held selection must not keep the verb reading 取消全选
  /// while rows it cannot see are already picked.
  void toggleAll(int totalCount) {
    if (pickedIn(totalCount) == totalCount) {
      _picked.clear();
    } else {
      _picked
        ..clear()
        ..addAll([for (var i = 0; i < totalCount; i++) i]);
    }
  }

  /// The picked items of [items], in the list's own order; a position the
  /// list no longer holds is simply not picked any more.
  List<T> pickedOf<T>(List<T> items) => [
    for (final index in _picked)
      if (index >= 0 && index < items.length) items[index],
  ];
}

/// The selection's verb row: the range switch, the live count, the 全选
/// toggle, then the verbs the owning list adds — wrapped, because the
/// window's floor is 300 px and the row's controls never fit it in one
/// line. The count and the verb gates read [pickedCount] — the rows still
/// on screen — never the raw pick set, which can hold positions a list
/// change already took away.
final class MusicSelectionBar extends StatelessWidget {
  const MusicSelectionBar({
    required this.rangeMode,
    required this.pickedCount,
    required this.totalCount,
    required this.onRangeModeChanged,
    required this.onToggleAll,
    required this.verbs,
    super.key,
  });

  /// Whether taps pick spans (区间) instead of single rows (单选).
  final bool rangeMode;

  /// How many on-screen rows are picked.
  final int pickedCount;

  /// How many rows the list shows.
  final int totalCount;

  /// Swaps the tap grammar between 单选 and 区间.
  final ValueChanged<bool> onRangeModeChanged;

  /// The 全选 toggle; the bar words it 取消全选 while every row is picked.
  final VoidCallback onToggleAll;

  /// The list's own batch verbs, already gated on the count they need.
  final List<Widget> verbs;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Wrap(
      spacing: DsSpace.s8,
      runSpacing: DsSpace.s8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DsSegmentedControl<bool>(
          value: rangeMode,
          onChanged: onRangeModeChanged,
          segments: [
            DsSegment(value: false, label: Text(t.music.selectionSingle)),
            DsSegment(value: true, label: Text(t.music.selectionRange)),
          ],
        ),
        Text(
          t.music.selectionCount(count: pickedCount),
          style: theme.typography.caption.copyWith(color: colors.textMuted),
        ),
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          onPressed: onToggleAll,
          child: Text(pickedCount == totalCount ? t.music.selectionClear : t.music.selectionAll),
        ),
        ...verbs,
      ],
    );
  }
}
