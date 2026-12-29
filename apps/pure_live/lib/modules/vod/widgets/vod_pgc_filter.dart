/// The 影视 page's index filter — the station's own conditions on a season
/// index: the version, the area, the language, whether finished, the pay,
/// and the order with its direction. On a wide window each condition is its
/// own dropdown and a pick re-reads at once; on a narrow one a single entry
/// opens a panel that collects them behind apply and reset (the search
/// page's own two shapes). The bar owns nothing: the filter belongs to the
/// page, handed in as `filter` and answered through `onChanged`.
library;

import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_vod/live_vod.dart' show VodPgcFilter;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

/// The version codes, the station's own.
const List<int> kVodPgcVersions = [-1, 1, 2, 3];

/// The language codes.
const List<int> kVodPgcLanguages = [-1, 1, 2];

/// The finish codes.
const List<int> kVodPgcFinishes = [-1, 1, 0];

/// The pay codes, as the station spells them.
const List<String> kVodPgcPays = ['-1', '1', '2,6', '4,6'];

/// The order keys in the order a viewer reaches for them: the station's
/// update time first, then plays, follows, score, air dates, danmaku.
const List<int> kVodPgcOrders = [0, 2, 3, 4, 5, 6, 1];

/// The areas the bar offers — the station's own table cut to the ones a
/// viewer browses by, the "other" bucket last; `-1` is all.
const List<int> kVodPgcAreas = [-1, 1, 2, 3, 7, 6, 8, 4, 9, 10, 15, 35, 13, 14, 27, 43, 16];

/// One version's words.
String vodPgcVersionLabel(Translations t, int version) => switch (version) {
  1 => t.vod.pgcVersionFeature,
  2 => t.vod.pgcVersionMovie,
  3 => t.vod.pgcVersionOther,
  _ => t.vod.pgcVersionAny,
};

/// One language's words.
String vodPgcLanguageLabel(Translations t, int language) => switch (language) {
  1 => t.vod.pgcLanguageOriginal,
  2 => t.vod.pgcLanguageChinese,
  _ => t.vod.pgcLanguageAny,
};

/// One finish state's words.
String vodPgcFinishLabel(Translations t, int finish) => switch (finish) {
  1 => t.vod.pgcFinishDone,
  0 => t.vod.pgcFinishAiring,
  _ => t.vod.pgcFinishAny,
};

/// One pay type's words.
String vodPgcPayLabel(Translations t, String pay) => switch (pay) {
  '1' => t.vod.pgcPayFree,
  '2,6' => t.vod.pgcPayPaid,
  '4,6' => t.vod.pgcPayVip,
  _ => t.vod.pgcPayAny,
};

/// One order's words.
String vodPgcOrderLabel(Translations t, int order) => switch (order) {
  1 => t.vod.pgcOrderDanmaku,
  2 => t.vod.pgcOrderPlay,
  3 => t.vod.pgcOrderFollow,
  4 => t.vod.pgcOrderScore,
  5 => t.vod.pgcOrderStart,
  6 => t.vod.pgcOrderRelease,
  _ => t.vod.pgcOrderUpdate,
};

/// One area's words.
String vodPgcAreaLabel(Translations t, int area) => switch (area) {
  1 => t.vod.pgcAreaChinaMainland,
  2 => t.vod.pgcAreaJapan,
  3 => t.vod.pgcAreaUsa,
  4 => t.vod.pgcAreaUk,
  6 => t.vod.pgcAreaHongKong,
  7 => t.vod.pgcAreaTaiwan,
  8 => t.vod.pgcAreaKorea,
  9 => t.vod.pgcAreaFrance,
  10 => t.vod.pgcAreaThailand,
  13 => t.vod.pgcAreaSpain,
  14 => t.vod.pgcAreaRussia,
  15 => t.vod.pgcAreaGermany,
  16 => t.vod.pgcAreaOther,
  27 => t.vod.pgcAreaIndia,
  35 => t.vod.pgcAreaItaly,
  43 => t.vod.pgcAreaAustralia,
  _ => t.vod.pgcAreaAny,
};

/// One option of a condition: its words, whether a filter stands on it,
/// and the filter that takes it.
typedef _Option = ({
  String Function(Translations t) word,
  bool Function(VodPgcFilter filter) taken,
  VodPgcFilter Function(VodPgcFilter filter) take,
});

/// One condition: its name and its options.
typedef _Condition = ({String Function(Translations t) name, List<_Option> options});

/// The conditions in the bar's order.
List<_Condition> get _conditions => [
  (
    name: (t) => t.vod.pgcVersionTitle,
    options: [
      (word: (t) => t.vod.pgcVersionAny, taken: (f) => f.version == -1, take: (f) => f.copyWith(version: -1)),
      (word: (t) => t.vod.pgcVersionFeature, taken: (f) => f.version == 1, take: (f) => f.copyWith(version: 1)),
      (word: (t) => t.vod.pgcVersionMovie, taken: (f) => f.version == 2, take: (f) => f.copyWith(version: 2)),
      (word: (t) => t.vod.pgcVersionOther, taken: (f) => f.version == 3, take: (f) => f.copyWith(version: 3)),
    ],
  ),
  (
    name: (t) => t.vod.pgcAreaTitle,
    options: [
      (word: (t) => t.vod.pgcAreaAny, taken: (f) => f.area == '-1', take: (f) => f.copyWith(area: '-1')),
      (word: (t) => t.vod.pgcAreaChinaMainland, taken: (f) => f.area == '1', take: (f) => f.copyWith(area: '1')),
      (word: (t) => t.vod.pgcAreaJapan, taken: (f) => f.area == '2', take: (f) => f.copyWith(area: '2')),
      (word: (t) => t.vod.pgcAreaUsa, taken: (f) => f.area == '3', take: (f) => f.copyWith(area: '3')),
      (word: (t) => t.vod.pgcAreaTaiwan, taken: (f) => f.area == '7', take: (f) => f.copyWith(area: '7')),
      (word: (t) => t.vod.pgcAreaHongKong, taken: (f) => f.area == '6', take: (f) => f.copyWith(area: '6')),
      (word: (t) => t.vod.pgcAreaKorea, taken: (f) => f.area == '8', take: (f) => f.copyWith(area: '8')),
      (word: (t) => t.vod.pgcAreaUk, taken: (f) => f.area == '4', take: (f) => f.copyWith(area: '4')),
      (word: (t) => t.vod.pgcAreaFrance, taken: (f) => f.area == '9', take: (f) => f.copyWith(area: '9')),
      (word: (t) => t.vod.pgcAreaThailand, taken: (f) => f.area == '10', take: (f) => f.copyWith(area: '10')),
      (word: (t) => t.vod.pgcAreaGermany, taken: (f) => f.area == '15', take: (f) => f.copyWith(area: '15')),
      (word: (t) => t.vod.pgcAreaItaly, taken: (f) => f.area == '35', take: (f) => f.copyWith(area: '35')),
      (word: (t) => t.vod.pgcAreaSpain, taken: (f) => f.area == '13', take: (f) => f.copyWith(area: '13')),
      (word: (t) => t.vod.pgcAreaRussia, taken: (f) => f.area == '14', take: (f) => f.copyWith(area: '14')),
      (word: (t) => t.vod.pgcAreaIndia, taken: (f) => f.area == '27', take: (f) => f.copyWith(area: '27')),
      (word: (t) => t.vod.pgcAreaAustralia, taken: (f) => f.area == '43', take: (f) => f.copyWith(area: '43')),
      (word: (t) => t.vod.pgcAreaOther, taken: (f) => f.area == '16', take: (f) => f.copyWith(area: '16')),
    ],
  ),
  (
    name: (t) => t.vod.pgcLanguageTitle,
    options: [
      (
        word: (t) => t.vod.pgcLanguageAny,
        taken: (f) => f.spokenLanguage == -1,
        take: (f) => f.copyWith(spokenLanguage: -1),
      ),
      (
        word: (t) => t.vod.pgcLanguageOriginal,
        taken: (f) => f.spokenLanguage == 1,
        take: (f) => f.copyWith(spokenLanguage: 1),
      ),
      (
        word: (t) => t.vod.pgcLanguageChinese,
        taken: (f) => f.spokenLanguage == 2,
        take: (f) => f.copyWith(spokenLanguage: 2),
      ),
    ],
  ),
  (
    name: (t) => t.vod.pgcFinishTitle,
    options: [
      (word: (t) => t.vod.pgcFinishAny, taken: (f) => f.isFinish == -1, take: (f) => f.copyWith(isFinish: -1)),
      (word: (t) => t.vod.pgcFinishDone, taken: (f) => f.isFinish == 1, take: (f) => f.copyWith(isFinish: 1)),
      (word: (t) => t.vod.pgcFinishAiring, taken: (f) => f.isFinish == 0, take: (f) => f.copyWith(isFinish: 0)),
    ],
  ),
  (
    name: (t) => t.vod.pgcPayTitle,
    options: [
      (word: (t) => t.vod.pgcPayAny, taken: (f) => f.status == '-1', take: (f) => f.copyWith(status: '-1')),
      (word: (t) => t.vod.pgcPayFree, taken: (f) => f.status == '1', take: (f) => f.copyWith(status: '1')),
      (word: (t) => t.vod.pgcPayPaid, taken: (f) => f.status == '2,6', take: (f) => f.copyWith(status: '2,6')),
      (word: (t) => t.vod.pgcPayVip, taken: (f) => f.status == '4,6', take: (f) => f.copyWith(status: '4,6')),
    ],
  ),
  (
    name: (t) => t.vod.sort,
    options: [
      (word: (t) => t.vod.pgcOrderUpdate, taken: (f) => f.order == 0, take: (f) => f.copyWith(order: 0)),
      (word: (t) => t.vod.pgcOrderPlay, taken: (f) => f.order == 2, take: (f) => f.copyWith(order: 2)),
      (word: (t) => t.vod.pgcOrderFollow, taken: (f) => f.order == 3, take: (f) => f.copyWith(order: 3)),
      (word: (t) => t.vod.pgcOrderScore, taken: (f) => f.order == 4, take: (f) => f.copyWith(order: 4)),
      (word: (t) => t.vod.pgcOrderStart, taken: (f) => f.order == 5, take: (f) => f.copyWith(order: 5)),
      (word: (t) => t.vod.pgcOrderRelease, taken: (f) => f.order == 6, take: (f) => f.copyWith(order: 6)),
      (word: (t) => t.vod.pgcOrderDanmaku, taken: (f) => f.order == 1, take: (f) => f.copyWith(order: 1)),
    ],
  ),
  (
    name: (t) => t.vod.pgcSortTitle,
    options: [
      (word: (t) => t.vod.pgcSortDesc, taken: (f) => !f.ascending, take: (f) => f.copyWith(ascending: false)),
      (word: (t) => t.vod.pgcSortAsc, taken: (f) => f.ascending, take: (f) => f.copyWith(ascending: true)),
    ],
  ),
];

/// The option of [condition] a filter stands on.
_Option _standing(_Condition condition, VodPgcFilter filter) =>
    condition.options.firstWhere((option) => option.taken(filter), orElse: () => condition.options.first);

/// Opens the panel that collects every condition, starting from [value];
/// answers the filter to read, or null when the panel went away without
/// apply.
Future<VodPgcFilter?> showVodPgcFilterPanel(BuildContext context, {required VodPgcFilter value}) {
  return showAppPanel<VodPgcFilter>(
    context: context,
    routeSettings: const RouteSettings(name: '/vod/pgc-filter'),
    builder: (sheetContext) => AppPanel(
      title: Text(sheetContext.t.vod.pgcFilterTitle),
      child: _FilterPanel(value: value),
    ),
  );
}

/// How many of the seven conditions stand away from their default.
int vodPgcActiveFilterCount(VodPgcFilter f) =>
    (f.version != -1 ? 1 : 0) +
    (f.area != '-1' ? 1 : 0) +
    (f.spokenLanguage != -1 ? 1 : 0) +
    (f.isFinish != -1 ? 1 : 0) +
    (f.status != '-1' ? 1 : 0) +
    (f.order != 0 ? 1 : 0) +
    (f.ascending ? 1 : 0);

VodPgcFilter _resetCondition(VodPgcFilter filter, int index) {
  const defaults = VodPgcFilter();
  return _standing(_conditions[index], defaults).take(filter);
}

/// The funnel entry 「筛选 (N)」 opening the filter [AppPanel]: the toolbar
/// tail's own verb, tinted once a condition stands away from the default.
final class VodPgcFilterTrigger extends StatelessWidget {
  /// Draws the entry naming [filter]'s standing count.
  const VodPgcFilterTrigger({required this.filter, required this.onChanged, super.key});

  /// The filter whose standing count the entry names.
  final VodPgcFilter filter;

  /// Receives the panel's answer.
  final ValueChanged<VodPgcFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final count = vodPgcActiveFilterCount(filter);
    return DsButton(
      variant: count > 0 ? DsButtonVariant.tinted : DsButtonVariant.secondary,
      size: DsSize.sm,
      leading: const DsIcon(DsIcons.slidersHorizontal, size: 16),
      onPressed: () => unawaited(_pick(context)),
      child: Text(t.vod.filterWithCount(count: count)),
    );
  }

  Future<void> _pick(BuildContext context) async {
    final picked = await showVodPgcFilterPanel(context, value: filter);
    if (picked != null && context.mounted) onChanged(picked);
  }
}

/// The standing conditions' chips, each removable, with the reset — the row
/// under the toolbar while any condition stands away from its default.
final class VodPgcFilterChips extends StatelessWidget {
  /// Draws the chips standing on [filter].
  const VodPgcFilterChips({required this.filter, required this.onChanged, super.key});

  /// The filter the chips read.
  final VodPgcFilter filter;

  /// Receives a chip's removal or the reset's answer.
  final ValueChanged<VodPgcFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    const defaults = VodPgcFilter();
    bool isDefault(int index) => switch (index) {
      0 => filter.version == defaults.version,
      1 => filter.area == defaults.area,
      2 => filter.spokenLanguage == defaults.spokenLanguage,
      3 => filter.isFinish == defaults.isFinish,
      4 => filter.status == defaults.status,
      5 => filter.order == defaults.order,
      _ => filter.ascending == defaults.ascending,
    };
    final active = <(int, _Condition)>[
      for (final (index, condition) in _conditions.indexed)
        if (!isDefault(index)) (index, condition),
    ];
    return Wrap(
      spacing: DsSpace.s8,
      runSpacing: DsSpace.s6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (index, condition) in active)
          DsChip(
            semanticLabel: '${condition.name(t)}: ${_standing(condition, filter).word(t)}',
            label: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s4,
              children: [
                Text(_standing(condition, filter).word(t), maxLines: 1, overflow: TextOverflow.ellipsis),
                const DsIcon(DsIcons.x, size: 12),
              ],
            ),
            selected: false,
            onChanged: (_) => onChanged(_resetCondition(filter, index)),
          ),
        if (active.isNotEmpty)
          DsButton(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            onPressed: () => onChanged(const VodPgcFilter()),
            child: Text(t.vod.resetFilters),
          ),
      ],
    );
  }
}

/// The filter panel: every condition's options laid out as chips with apply
/// and reset at the floor.
final class _FilterPanel extends StatefulWidget {
  const _FilterPanel({required this.value});

  final VodPgcFilter value;

  @override
  State<_FilterPanel> createState() => _FilterPanelState();
}

final class _FilterPanelState extends State<_FilterPanel> {
  late VodPgcFilter _draft = widget.value;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        for (final condition in _conditions)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s8,
            children: [
              Text(condition.name(t), style: theme.typography.labelStrong.copyWith(color: colors.text)),
              Wrap(
                spacing: DsSpace.s8,
                runSpacing: DsSpace.s8,
                children: [
                  for (final option in condition.options)
                    DsChip(
                      label: Text(option.word(t)),
                      selected: option.taken(_draft),
                      semanticLabel: option.word(t),
                      onChanged: (on) {
                        if (on) setState(() => _draft = option.take(_draft));
                      },
                    ),
                ],
              ),
            ],
          ),
        Row(
          children: [
            DsButton(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              onPressed: _draft.isDefault ? null : () => setState(() => _draft = const VodPgcFilter()),
              child: Text(t.vod.pgcFilterReset),
            ),
            const Spacer(),
            DsButton(
              variant: DsButtonVariant.primary,
              size: DsSize.sm,
              onPressed: () => Navigator.of(context).pop(_draft),
              child: Text(t.vod.pgcFilterApply),
            ),
          ],
        ),
      ],
    );
  }
}
