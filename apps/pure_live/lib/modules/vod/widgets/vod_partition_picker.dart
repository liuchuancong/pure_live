/// The station's partitions as a picker: the search's 分区 filter (a
/// top-level zone, then one of its sub-zones — or the whole zone) and, for
/// a feed that already stands in one zone, that zone's sub-zones alone.
/// Chips in two groups — the zone and what sits under the chosen one — with
/// reset and confirm at the floor, the app's panel shape on every window.
library;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_vod/live_vod.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/browse/vod_partition_names.dart' show vodPartitionName;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

/// The "any partition" chip stands for this id, the station's own zero.
const int kVodPartitionAny = 0;

/// The word for partition [id] in the viewer's language; the "any" word for
/// the station's zero and for an id the app has no word for.
String vodPartitionLabel(BuildContext context, int id) {
  final word = vodPartitionName(context.t, id);
  return word.isEmpty ? context.t.vod.partitionAny : word;
}

/// Asks for one partition, starting from [value] (0 = any); with [parent]
/// only that zone's sub-zones are offered. Answers the picked id, or null
/// when the panel went away without a confirm.
Future<int?> showVodPartitionPicker(BuildContext context, {required int value, int? parent}) {
  return showAppPanel<int>(
    context: context,
    routeSettings: const RouteSettings(name: '/vod/partition'),
    builder: (sheetContext) => AppPanel(
      title: Text(sheetContext.t.vod.partitionTitle),
      child: _PartitionPicker(value: value, parent: parent),
    ),
  );
}

final class _PartitionPicker extends StatefulWidget {
  const _PartitionPicker({required this.value, required this.parent});

  final int value;

  /// The zone whose sub-zones alone are offered; null offers the whole
  /// taxonomy.
  final int? parent;

  @override
  State<_PartitionPicker> createState() => _PartitionPickerState();
}

final class _PartitionPickerState extends State<_PartitionPicker> {
  late int _picked = widget.value;

  /// The top-level zone whose sub-zones stand open: the picked partition's
  /// own zone to start with.
  late int _zone = () {
    final picked = bilibiliPartitionOf(widget.value);
    if (picked == null) return widget.parent ?? kVodPartitionAny;
    return picked.parent == 0 ? picked.id : picked.parent;
  }();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final zone = bilibiliPartitionOf(_zone);
    final subs = zone == null ? const <VodPartition>[] : bilibiliSubPartitionsOf(zone.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        if (widget.parent case final parent?)
          // A feed inside one zone offers that zone's cuts alone.
          _chips(context, [const VodPartition(id: kVodPartitionAny, parent: 0), ...bilibiliSubPartitionsOf(parent)])
        else ...[
          _chips(context, [const VodPartition(id: kVodPartitionAny, parent: 0), ...kBilibiliTopPartitions]),
          // A chosen zone opens its own sub-zones: the whole zone first,
          // then each of the station's finer cuts under it.
          if (zone case final zone? when subs.isNotEmpty) ...[
            Text(
              t.vod.partitionSubzones(name: vodPartitionName(t, zone.id)),
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            ),
            _chips(context, [zone, ...subs], wholeFirst: true),
          ],
        ],
        Row(
          children: [
            DsButton(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              onPressed: _picked == kVodPartitionAny ? null : () => setState(() => _picked = kVodPartitionAny),
              child: Text(t.vod.pgcFilterReset),
            ),
            const Spacer(),
            DsButton(
              variant: DsButtonVariant.primary,
              size: DsSize.sm,
              onPressed: () => Navigator.of(context).pop(_picked),
              child: Text(t.vod.pgcFilterApply),
            ),
          ],
        ),
      ],
    );
  }

  /// One group of chips over [partitions]; the id 0 is the "any" chip, and
  /// with [wholeFirst] the leading zone reads as the whole zone above its
  /// own sub-zones.
  Widget _chips(BuildContext context, List<VodPartition> partitions, {bool wholeFirst = false}) {
    final t = context.t;
    String word(VodPartition partition) {
      if (partition.id == kVodPartitionAny) return t.vod.partitionAny;
      final name = vodPartitionName(t, partition.id);
      if (wholeFirst && partition.id == _zone) return t.vod.partitionWhole(name: name);
      return name;
    }

    return Wrap(
      spacing: DsSpace.s8,
      runSpacing: DsSpace.s8,
      children: [
        for (final partition in partitions)
          DsChip(
            label: Text(word(partition), maxLines: 1, overflow: TextOverflow.ellipsis),
            selected: _picked == partition.id,
            semanticLabel: word(partition),
            onChanged: (on) => setState(() {
              _picked = on ? partition.id : kVodPartitionAny;
              // A top-level pick is also the zone whose sub-zones open.
              if (on && partition.parent == 0 && partition.id != kVodPartitionAny) _zone = partition.id;
            }),
          ),
      ],
    );
  }
}
