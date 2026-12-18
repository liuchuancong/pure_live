import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/features/settings/settings.dart'
    show
        SettingsSection,
        danmakuRepeatProvider,
        kDanmakuRepeatWindowMax,
        kDanmakuRepeatWindowMin,
        openSettingsSectionStandalone;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/shield/count/room_shield_count.dart';
import 'package:pure_live/modules/live/shield/filter/danmaku_filter_settings.dart';
import 'package:pure_live/modules/live/shield/panel/shield_entry_wall.dart';
import 'package:pure_live/modules/live/shield/repository/shield_repository.dart';
import 'package:pure_live/shared/motion/pl_motion.dart';

/// Sub-panes inside the live room's shield tab: keywords open immediately so
/// adding a word never hides behind a collapsed fold, with blocked users and
/// compact filter rules one tap beside it.
enum _RoomShieldTab { keywords, users, rules }

/// The shield inside the room's chat column: a compact pinned status strip and
/// three direct segments (keywords, users, rules) sized specifically for the
/// narrow chat column and compact dark landscape stack.
///
/// Every edit writes straight to the shared settings providers, so the live
/// room pipeline and the full settings page stay in lockstep.
final class RoomShieldPanel extends ConsumerStatefulWidget {
  /// The panel.
  const RoomShieldPanel({super.key});

  @override
  ConsumerState<RoomShieldPanel> createState() => _RoomShieldPanelState();
}

final class _RoomShieldPanelState extends ConsumerState<RoomShieldPanel> {
  _RoomShieldTab _tab = _RoomShieldTab.keywords;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final rules = ref.watch(shieldRulesProvider);
    final rulesController = ref.read(shieldRulesProvider.notifier);
    final filter = ref.watch(danmakuFilterProvider);
    final filterController = ref.read(danmakuFilterProvider.notifier);
    final repeat = ref.watch(danmakuRepeatProvider);
    final repeatController = ref.read(danmakuRepeatProvider.notifier);
    final hidden = ref.watch(roomShieldCountProvider);
    final masterOn = rules.enabled;

    final activeRules = [
      filter.blockEmoteOnly,
      filter.blockLong,
      filter.douyuSuspectedAutomated,
      filter.coloredOnly,
      filter.minUserLevel > 0,
      filter.minFansLevel > 0,
      filter.similarityEnabled,
      repeat.enabled,
    ].where((on) => on).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s12, DsSpace.s12, DsSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              _RoomShieldHeader(
                enabled: masterOn,
                hidden: hidden,
                onToggle: (value) => unawaited(rulesController.setEnabled(value: value)),
                onOpenSettings: () => openSettingsSectionStandalone(context, ref, SettingsSection.shield),
              ),
              DsSegmentedControl<_RoomShieldTab>(
                value: _tab,
                semanticLabel: t.shield.title,
                onChanged: (value) => setState(() => _tab = value),
                segments: [
                  DsSegment(
                    value: _RoomShieldTab.keywords,
                    label: Text(
                      rules.keywords.isEmpty
                          ? t.shield.keywordsTitle
                          : '${t.shield.keywordsTitle} ${rules.keywords.length}',
                    ),
                  ),
                  DsSegment(
                    value: _RoomShieldTab.users,
                    label: Text(
                      rules.users.isEmpty ? t.shield.usersTitle : '${t.shield.usersTitle} ${rules.users.length}',
                    ),
                  ),
                  DsSegment(
                    value: _RoomShieldTab.rules,
                    label: Text(activeRules == 0 ? t.shield.rulesTab : '${t.shield.rulesTab} $activeRules'),
                  ),
                ],
              ),
            ],
          ),
        ),
        DsLine(color: colors.border),
        Expanded(
          child: AnimatedOpacity(
            opacity: masterOn ? 1 : 0.56,
            duration: PlMotion.of(context).tone,
            curve: PlMotion.of(context).toneCurve,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s12, DsSpace.s12, DsSpace.s16),
              child: switch (_tab) {
                _RoomShieldTab.keywords => ShieldEntryWall(
                  compact: true,
                  entries: rules.keywords,
                  fieldHint: t.shield.keywordFieldHint,
                  acceptsPatterns: true,
                  leadingIcon: DsIcons.filter,
                  emptyIcon: DsIcons.filter,
                  emptyText: t.shield.keywordsEmpty,
                  countLabel: t.shield.entriesCount(count: rules.keywords.length),
                  onAdd: rulesController.addKeyword,
                  hasRoom: () async => ref.read(shieldRulesProvider.notifier).keywordsHaveRoom(),
                  onRemove: rulesController.removeKeyword,
                  onClear: rulesController.clearKeywords,
                ),
                _RoomShieldTab.users => ShieldEntryWall(
                  compact: true,
                  entries: rules.users,
                  fieldHint: t.shield.userFieldHint,
                  leadingIcon: DsIcons.users,
                  emptyIcon: DsIcons.users,
                  emptyText: t.shield.usersEmpty,
                  countLabel: t.shield.usersCount(count: rules.users.length),
                  onAdd: rulesController.addUser,
                  hasRoom: () async => ref.read(shieldRulesProvider.notifier).usersHaveRoom(),
                  onRemove: rulesController.removeUser,
                  onClear: rulesController.clearUsers,
                ),
                _RoomShieldTab.rules => _CompactRulesBody(
                  filter: filter,
                  filterController: filterController,
                  repeatEnabled: repeat.enabled,
                  repeatWindowSeconds: repeat.windowSeconds,
                  onRepeatEnabled: (value) => unawaited(repeatController.setEnabled(value: value)),
                  onRepeatWindow: (value) => unawaited(repeatController.setWindowSeconds(value)),
                ),
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Compact single-row status header for the room shield panel: master state,
/// live blocked badge, toggle switch, and direct jump to full shield settings.
final class _RoomShieldHeader extends StatelessWidget {
  const _RoomShieldHeader({
    required this.enabled,
    required this.hidden,
    required this.onToggle,
    required this.onOpenSettings,
  });

  final bool enabled;
  final int hidden;
  final ValueChanged<bool> onToggle;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s8, DsSpace.s8),
      decoration: BoxDecoration(
        color: colors.control.withValues(alpha: theme.isDark ? 0.65 : 0.7),
        borderRadius: BorderRadius.circular(theme.radii.card),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          DsIcon(
            enabled ? DsIcons.shield : DsIcons.shieldOff,
            size: 17,
            color: enabled ? colors.accent : colors.textSubtle,
          ),
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: DsSpace.s6,
              runSpacing: DsSpace.s4,
              children: [
                Text(
                  t.shield.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.labelStrong.copyWith(color: colors.text),
                ),
                DsBadge(
                  status: !enabled
                      ? DsStatus.warning
                      : hidden > 0
                      ? DsStatus.success
                      : DsStatus.neutral,
                  label: Text(enabled ? t.shield.blockedCountBadge(count: hidden) : t.shield.paused),
                ),
              ],
            ),
          ),
          DsSwitch(value: enabled, onChanged: onToggle, semanticLabel: t.shield.title),
          DsTooltip(
            message: t.shield.openSettings,
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.xs,
              icon: const DsIcon(DsIcons.settings, size: 15),
              semanticLabel: t.shield.openSettings,
              onPressed: onOpenSettings,
            ),
          ),
        ],
      ),
    );
  }
}

/// Narrow-column rules editor grouped into content filters, level floors, and
/// anti-spam controls without nested desktop row padding.
final class _CompactRulesBody extends StatelessWidget {
  const _CompactRulesBody({
    required this.filter,
    required this.filterController,
    required this.repeatEnabled,
    required this.repeatWindowSeconds,
    required this.onRepeatEnabled,
    required this.onRepeatWindow,
  });

  final DanmakuFilterRules filter;
  final DanmakuFilterController filterController;
  final bool repeatEnabled;
  final int repeatWindowSeconds;
  final ValueChanged<bool> onRepeatEnabled;
  final ValueChanged<int> onRepeatWindow;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        _CompactRuleGroup(
          title: t.shield.contentTitle,
          children: [
            _CompactSwitchRow(
              icon: DsIcons.smile,
              title: t.shield.blockEmoteOnly,
              description: t.shield.blockEmoteOnlyDescription,
              value: filter.blockEmoteOnly,
              onChanged: (value) => unawaited(filterController.setBlockEmoteOnly(value: value)),
            ),
            _CompactSwitchRow(
              icon: DsIcons.fileText,
              title: t.shield.blockLong,
              description: t.shield.blockLongDescription,
              value: filter.blockLong,
              onChanged: (value) => unawaited(filterController.setBlockLong(value: value)),
            ),
            if (filter.blockLong)
              _CompactSliderRow(
                icon: DsIcons.ruler,
                title: t.shield.blockLongLength,
                valueLabel: t.shield.blockLongLengthValue(count: filter.blockLongLength),
                active: true,
                value: filter.blockLongLength.toDouble(),
                min: DanmakuFilterRange.blockLongLengthMin.toDouble(),
                max: DanmakuFilterRange.blockLongLengthMax.toDouble(),
                divisions:
                    (DanmakuFilterRange.blockLongLengthMax - DanmakuFilterRange.blockLongLengthMin) ~/
                    DanmakuFilterRange.blockLongLengthStep,
                onChanged: (value) => unawaited(
                  filterController.setBlockLongLength(
                    (value / DanmakuFilterRange.blockLongLengthStep).round() * DanmakuFilterRange.blockLongLengthStep,
                  ),
                ),
              ),
            _CompactSwitchRow(
              icon: DsIcons.bot,
              title: t.shield.douyuSuspected,
              description: t.shield.douyuSuspectedDescription,
              value: filter.douyuSuspectedAutomated,
              onChanged: (value) => unawaited(filterController.setDouyuSuspectedAutomated(value: value)),
            ),
            _CompactSwitchRow(
              icon: DsIcons.palette,
              title: t.shield.coloredOnly,
              description: t.shield.coloredOnlyDescription,
              value: filter.coloredOnly,
              onChanged: (value) => unawaited(filterController.setColoredOnly(value: value)),
            ),
          ],
        ),
        _CompactRuleGroup(
          title: t.shield.levelTitle,
          children: [
            _CompactSliderRow(
              icon: DsIcons.award,
              title: t.shield.minUserLevel,
              description: t.shield.minUserLevelDescription,
              valueLabel: filter.minUserLevel == 0
                  ? t.shield.levelOff
                  : t.shield.levelValue(count: filter.minUserLevel),
              active: filter.minUserLevel > 0,
              value: filter.minUserLevel.toDouble(),
              min: 0,
              max: DanmakuFilterRange.levelMax.toDouble(),
              divisions: DanmakuFilterRange.levelMax,
              onChanged: (value) => unawaited(filterController.setMinUserLevel(value.round())),
            ),
            _CompactSliderRow(
              icon: DsIcons.heart,
              title: t.shield.minFansLevel,
              description: t.shield.minFansLevelDescription,
              valueLabel: filter.minFansLevel == 0
                  ? t.shield.levelOff
                  : t.shield.levelValue(count: filter.minFansLevel),
              active: filter.minFansLevel > 0,
              value: filter.minFansLevel.toDouble(),
              min: 0,
              max: DanmakuFilterRange.levelMax.toDouble(),
              divisions: DanmakuFilterRange.levelMax,
              onChanged: (value) => unawaited(filterController.setMinFansLevel(value.round())),
            ),
          ],
        ),
        _CompactRuleGroup(
          title: t.shield.antiSpamTitle,
          children: [
            _CompactSwitchRow(
              icon: DsIcons.scanText,
              title: t.shield.similarityEnabled,
              description: t.shield.similarityEnabledDescription,
              value: filter.similarityEnabled,
              onChanged: (value) => unawaited(filterController.setSimilarityEnabled(value: value)),
            ),
            if (filter.similarityEnabled) ...[
              _CompactSliderRow(
                icon: DsIcons.percent,
                title: t.shield.similarityThreshold,
                valueLabel: '${filter.similarityThreshold}%',
                active: true,
                value: filter.similarityThreshold.toDouble(),
                min: DanmakuFilterRange.thresholdMin.toDouble(),
                max: DanmakuFilterRange.thresholdMax.toDouble(),
                divisions: DanmakuFilterRange.thresholdMax - DanmakuFilterRange.thresholdMin,
                onChanged: (value) => unawaited(filterController.setSimilarityThreshold(value.round())),
              ),
              _CompactSliderRow(
                icon: DsIcons.timer,
                title: t.shield.similarityCacheDuration,
                valueLabel: t.shield.similaritySeconds(seconds: '${filter.similarityCacheSeconds}'),
                active: true,
                value: filter.similarityCacheSeconds.toDouble(),
                min: DanmakuFilterRange.cacheSecondsMin.toDouble(),
                max: DanmakuFilterRange.cacheSecondsMax.toDouble(),
                divisions: DanmakuFilterRange.cacheSecondsMax - DanmakuFilterRange.cacheSecondsMin,
                onChanged: (value) => unawaited(filterController.setSimilarityCacheSeconds(value.round())),
              ),
            ],
            _CompactSwitchRow(
              icon: DsIcons.repeat,
              title: t.shield.repeatEnabled,
              description: t.shield.repeatEnabledDescription,
              value: repeatEnabled,
              onChanged: onRepeatEnabled,
            ),
            if (repeatEnabled)
              _CompactSliderRow(
                icon: DsIcons.timer,
                title: t.shield.repeatWindow,
                valueLabel: t.shield.similaritySeconds(seconds: '$repeatWindowSeconds'),
                active: true,
                value: repeatWindowSeconds.toDouble(),
                min: kDanmakuRepeatWindowMin.toDouble(),
                max: kDanmakuRepeatWindowMax.toDouble(),
                divisions: kDanmakuRepeatWindowMax - kDanmakuRepeatWindowMin,
                onChanged: (value) => onRepeatWindow(value.round()),
              ),
          ],
        ),
      ],
    );
  }
}

/// Framed group of compact rule rows with subtle hairline dividers.
final class _CompactRuleGroup extends StatelessWidget {
  const _CompactRuleGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s6,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: DsSpace.s4),
          child: Text(title, style: theme.typography.fieldLabel.copyWith(color: colors.textMuted)),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.control.withValues(alpha: theme.isDark ? 0.52 : 0.55),
            borderRadius: BorderRadius.circular(theme.radii.card),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[if (i > 0) DsLine(color: colors.border), children[i]],
            ],
          ),
        ),
      ],
    );
  }
}

/// Single-row toggle sized for narrow panels without heavy desktop margins.
final class _CompactSwitchRow extends StatelessWidget {
  const _CompactSwitchRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.description,
  });

  final DsIconData icon;
  final String title;
  final String? description;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          DsIcon(icon, size: 16, color: value ? colors.accent : colors.textSubtle),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [
                Text(
                  title,
                  style: theme.typography.small.copyWith(color: colors.text, fontWeight: FontWeight.w500),
                ),
                if (description case final desc?)
                  Text(desc, style: theme.typography.caption.copyWith(color: colors.textMuted)),
              ],
            ),
          ),
          DsSwitch(value: value, onChanged: onChanged, semanticLabel: title),
        ],
      ),
    );
  }
}

/// Compact two-line slider row: label + value pill on top, full-width slider
/// underneath so narrow panes never squeeze the track.
final class _CompactSliderRow extends StatelessWidget {
  const _CompactSliderRow({
    required this.icon,
    required this.title,
    required this.valueLabel,
    required this.active,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
    this.description,
  });

  final DsIconData icon;
  final String title;
  final String? description;
  final String valueLabel;
  final bool active;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s4,
        children: [
          Row(
            spacing: DsSpace.s8,
            children: [
              DsIcon(icon, size: 15, color: active ? colors.accent : colors.textSubtle),
              Expanded(
                child: Text(
                  title,
                  style: theme.typography.small.copyWith(color: colors.text, fontWeight: FontWeight.w500),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: 2),
                decoration: BoxDecoration(
                  color: active ? (theme.isDark ? colors.surface : colors.accentTint) : colors.surface,
                  borderRadius: BorderRadius.circular(DsRadii.pill),
                  border: Border.all(
                    color: active ? colors.accent.withValues(alpha: theme.isDark ? 0.35 : 0.25) : colors.border,
                  ),
                ),
                child: Text(
                  valueLabel,
                  style: theme.typography.numeric(
                    theme.typography.caption.copyWith(color: active ? colors.accentText : colors.textMuted),
                  ),
                ),
              ),
            ],
          ),
          if (description case final desc?)
            Text(desc, style: theme.typography.caption.copyWith(color: colors.textMuted)),
          DsSlider(value: value, min: min, max: max, divisions: divisions, onChanged: onChanged, semanticLabel: title),
        ],
      ),
    );
  }
}
