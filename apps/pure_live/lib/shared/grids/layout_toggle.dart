import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/grids/card_grid.dart' show CardLayout;
import 'package:pure_live/shared/widgets/choice_dialog.dart' show showChoiceDialog;

/// The card/list switch on the feed pages: two icon segments, the current
/// layout filled. The choice is one preference, so every feed the viewer
/// opens next agrees with the one they just set.
final class LayoutToggle extends ConsumerWidget {
  /// The layout switch.
  const LayoutToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final layout = ref.watch(browseLayoutProvider);
    return DsTooltip(
      message: t.common.layout,
      child: DsSegmentedControl<CardLayout>(
        value: layout,
        onChanged: (value) => unawaited(ref.read(browseLayoutProvider.notifier).set(value)),
        semanticLabel: t.common.layout,
        segments: [
          DsSegment(
            value: CardLayout.grid,
            icon: const DsIcon(DsIcons.layoutGrid, size: 16),
            semanticLabel: t.common.layoutGrid,
          ),
          DsSegment(
            value: CardLayout.list,
            icon: const DsIcon(DsIcons.layoutList, size: 16),
            semanticLabel: t.common.layoutList,
          ),
        ],
      ),
    );
  }
}

/// The compact head's layout verb: a labelled button opens one choice dialog,
/// never a menu nested inside the shell's overflow panel.
final class LayoutChoiceButton extends ConsumerWidget {
  /// The layout choice button.
  const LayoutChoiceButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final layout = ref.watch(browseLayoutProvider);
    return DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      semanticLabel: t.common.layout,
      leading: const DsIcon(DsIcons.layoutGrid, size: 16),
      onPressed: () async {
        final picked = await showChoiceDialog<CardLayout>(
          context: context,
          title: t.common.layout,
          value: layout,
          options: [
            DsSelectOption(value: CardLayout.grid, label: t.common.layoutGrid),
            DsSelectOption(value: CardLayout.list, label: t.common.layoutList),
          ],
        );
        if (picked != null && context.mounted) await ref.read(browseLayoutProvider.notifier).set(picked);
      },
      child: Text(t.common.layout),
    );
  }
}
