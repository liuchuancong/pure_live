import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/shield/filter/danmaku_filter_settings.dart';
import 'package:pure_live/modules/live/shield/panel/shield_entry_list.dart';
import 'package:pure_live/modules/live/shield/repository/shield_repository.dart';
import 'package:pure_live/shared/motion/pl_motion.dart';

/// The danmaku filter's settings pane: an overview master card summarizing
/// active rules and lists, followed by segmented rule groups — content &
/// anti-spam filters, blocked keywords, and blocked users. Every rule applies
/// immediately in the live room's danmaku pipeline through the shared providers.
final class ShieldPane extends ConsumerStatefulWidget {
  /// The pane.
  const ShieldPane({super.key});

  @override
  ConsumerState<ShieldPane> createState() => _ShieldPaneState();
}

/// The rule groups the segmented control switches between.
enum _ShieldGroup { content, keywords, users }

final class _ShieldPaneState extends ConsumerState<ShieldPane> {
  _ShieldGroup _group = _ShieldGroup.content;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final rules = ref.watch(shieldRulesProvider);
    final filter = ref.watch(danmakuFilterProvider);
    final repeat = ref.watch(danmakuRepeatProvider);

    final activeRuleCount = [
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
      spacing: DsSpace.s16,
      children: [
        _ShieldOverviewCard(
          enabled: rules.enabled,
          activeRules: activeRuleCount,
          keywordCount: rules.keywords.length,
          userCount: rules.users.length,
          onToggle: (value) => unawaited(ref.read(shieldRulesProvider.notifier).setEnabled(value: value)),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DsSegmentedControl<_ShieldGroup>(
              value: _group,
              semanticLabel: t.shield.title,
              segments: [
                DsSegment(
                  value: _ShieldGroup.content,
                  label: Text(
                    activeRuleCount == 0 ? t.shield.contentTitle : '${t.shield.contentTitle} ($activeRuleCount)',
                  ),
                  icon: const DsIcon(DsIcons.fileText, size: 16),
                ),
                DsSegment(
                  value: _ShieldGroup.keywords,
                  label: Text(
                    rules.keywords.isEmpty
                        ? t.shield.keywordsTitle
                        : '${t.shield.keywordsTitle} (${rules.keywords.length})',
                  ),
                  icon: const DsIcon(DsIcons.filter, size: 16),
                ),
                DsSegment(
                  value: _ShieldGroup.users,
                  label: Text(
                    rules.users.isEmpty ? t.shield.usersTitle : '${t.shield.usersTitle} (${rules.users.length})',
                  ),
                  icon: const DsIcon(DsIcons.users, size: 16),
                ),
              ],
              onChanged: (value) => setState(() => _group = value),
            ),
          ),
        ),
        AnimatedOpacity(
          opacity: rules.enabled ? 1 : 0.62,
          duration: PlMotion.of(context).tone,
          curve: PlMotion.of(context).toneCurve,
          child: switch (_group) {
            _ShieldGroup.content => _content(context),
            _ShieldGroup.keywords => ShieldEntryList(
              icon: DsIcons.filter,
              title: t.shield.keywordsTitle,
              entries: rules.keywords,
              fieldHint: t.shield.keywordFieldHint,
              emptyText: t.shield.keywordsEmpty,
              countLabel: t.shield.entriesCount(count: rules.keywords.length),
              acceptsPatterns: true,
              onAdd: (value) => ref.read(shieldRulesProvider.notifier).addKeyword(value),
              hasRoom: () async => ref.read(shieldRulesProvider.notifier).keywordsHaveRoom(),
              onRemove: (value) => ref.read(shieldRulesProvider.notifier).removeKeyword(value),
              onClear: () => ref.read(shieldRulesProvider.notifier).clearKeywords(),
            ),
            _ShieldGroup.users => ShieldEntryList(
              icon: DsIcons.users,
              title: t.shield.usersTitle,
              entries: rules.users,
              fieldHint: t.shield.userFieldHint,
              emptyText: t.shield.usersEmpty,
              countLabel: t.shield.usersCount(count: rules.users.length),
              onAdd: (value) => ref.read(shieldRulesProvider.notifier).addUser(value),
              hasRoom: () async => ref.read(shieldRulesProvider.notifier).usersHaveRoom(),
              onRemove: (value) => ref.read(shieldRulesProvider.notifier).removeUser(value),
              onClear: () => ref.read(shieldRulesProvider.notifier).clearUsers(),
            ),
          },
        ),
      ],
    );
  }

  /// The rules that judge a line's own words: the similarity filter, the
  /// repeat filter, and the block switches.
  Widget _content(BuildContext context) {
    final t = context.t;
    final filter = ref.watch(danmakuFilterProvider);
    final filterController = ref.read(danmakuFilterProvider.notifier);
    final repeat = ref.watch(danmakuRepeatProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          header: Text(t.shield.similarityTitle),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.scanText),
              title: t.shield.similarityEnabled,
              description: t.shield.similarityEnabledDescription,
              control: DsSwitch(
                value: filter.similarityEnabled,
                onChanged: (value) => unawaited(filterController.setSimilarityEnabled(value: value)),
              ),
            ),
            if (filter.similarityEnabled) ...[
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.percent),
                title: t.shield.similarityThreshold,
                description: t.shield.similarityThresholdDescription,
                detail: Text('${filter.similarityThreshold}%'),
                controlWidth: 220,
                control: DsSlider(
                  value: filter.similarityThreshold.toDouble(),
                  min: DanmakuFilterRange.thresholdMin.toDouble(),
                  max: DanmakuFilterRange.thresholdMax.toDouble(),
                  divisions: DanmakuFilterRange.thresholdMax - DanmakuFilterRange.thresholdMin,
                  onChanged: (value) => unawaited(filterController.setSimilarityThreshold(value.round())),
                  semanticLabel: t.shield.similarityThreshold,
                ),
              ),
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.timer),
                title: t.shield.similarityCacheDuration,
                description: t.shield.similarityCacheDurationDescription,
                detail: Text(t.shield.similaritySeconds(seconds: '${filter.similarityCacheSeconds}')),
                controlWidth: 220,
                control: DsSlider(
                  value: filter.similarityCacheSeconds.toDouble(),
                  min: DanmakuFilterRange.cacheSecondsMin.toDouble(),
                  max: DanmakuFilterRange.cacheSecondsMax.toDouble(),
                  divisions: DanmakuFilterRange.cacheSecondsMax - DanmakuFilterRange.cacheSecondsMin,
                  onChanged: (value) => unawaited(filterController.setSimilarityCacheSeconds(value.round())),
                  semanticLabel: t.shield.similarityCacheDuration,
                ),
              ),
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.database),
                title: t.shield.similarityMaxCacheSize,
                description: t.shield.similarityMaxCacheSizeDescription,
                detail: Text('${filter.similarityMaxCacheSize}'),
                controlWidth: 220,
                control: DsSlider(
                  value: filter.similarityMaxCacheSize.toDouble(),
                  min: DanmakuFilterRange.maxCacheSizeMin.toDouble(),
                  max: DanmakuFilterRange.maxCacheSizeMax.toDouble(),
                  divisions:
                      (DanmakuFilterRange.maxCacheSizeMax - DanmakuFilterRange.maxCacheSizeMin) ~/
                      DanmakuFilterRange.maxCacheSizeStep,
                  onChanged: (value) => unawaited(
                    filterController.setSimilarityMaxCacheSize(
                      (value / DanmakuFilterRange.maxCacheSizeStep).round() * DanmakuFilterRange.maxCacheSizeStep,
                    ),
                  ),
                  semanticLabel: t.shield.similarityMaxCacheSize,
                ),
              ),
            ],
          ],
        ),
        DsListSection(
          header: Text(t.shield.repeatTitle),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.repeat),
              title: t.shield.repeatEnabled,
              description: t.shield.repeatEnabledDescription,
              control: DsSwitch(
                value: repeat.enabled,
                onChanged: (value) => unawaited(ref.read(danmakuRepeatProvider.notifier).setEnabled(value: value)),
              ),
            ),
            if (repeat.enabled)
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.timer),
                title: t.shield.repeatWindow,
                detail: Text(t.shield.similaritySeconds(seconds: '${repeat.windowSeconds}')),
                controlWidth: 220,
                control: DsSlider(
                  value: repeat.windowSeconds.toDouble(),
                  min: kDanmakuRepeatWindowMin.toDouble(),
                  max: kDanmakuRepeatWindowMax.toDouble(),
                  divisions: kDanmakuRepeatWindowMax - kDanmakuRepeatWindowMin,
                  onChanged: (value) =>
                      unawaited(ref.read(danmakuRepeatProvider.notifier).setWindowSeconds(value.round())),
                  semanticLabel: t.shield.repeatWindow,
                ),
              ),
          ],
        ),
        DsListSection(
          header: Text(t.shield.contentTitle),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.smile),
              title: t.shield.blockEmoteOnly,
              description: t.shield.blockEmoteOnlyDescription,
              control: DsSwitch(
                value: filter.blockEmoteOnly,
                onChanged: (value) => unawaited(filterController.setBlockEmoteOnly(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.fileText),
              title: t.shield.blockLong,
              description: t.shield.blockLongDescription,
              control: DsSwitch(
                value: filter.blockLong,
                onChanged: (value) => unawaited(filterController.setBlockLong(value: value)),
              ),
            ),
            if (filter.blockLong)
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.ruler),
                title: t.shield.blockLongLength,
                description: t.shield.blockLongLengthDescription,
                detail: Text(t.shield.blockLongLengthValue(count: filter.blockLongLength)),
                controlWidth: 220,
                control: DsSlider(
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
                  semanticLabel: t.shield.blockLongLength,
                ),
              ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.bot),
              title: t.shield.douyuSuspected,
              description: t.shield.douyuSuspectedDescription,
              control: DsSwitch(
                value: filter.douyuSuspectedAutomated,
                onChanged: (value) => unawaited(filterController.setDouyuSuspectedAutomated(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.palette),
              title: t.shield.coloredOnly,
              description: t.shield.coloredOnlyDescription,
              control: DsSwitch(
                value: filter.coloredOnly,
                onChanged: (value) => unawaited(filterController.setColoredOnly(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.award),
              title: t.shield.minUserLevel,
              description: t.shield.minUserLevelDescription,
              detail: Text(
                filter.minUserLevel == 0 ? t.shield.levelOff : t.shield.levelValue(count: filter.minUserLevel),
              ),
              controlWidth: 220,
              control: DsSlider(
                value: filter.minUserLevel.toDouble(),
                max: DanmakuFilterRange.levelMax.toDouble(),
                divisions: DanmakuFilterRange.levelMax,
                onChanged: (value) => unawaited(filterController.setMinUserLevel(value.round())),
                semanticLabel: t.shield.minUserLevel,
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.heart),
              title: t.shield.minFansLevel,
              description: t.shield.minFansLevelDescription,
              detail: Text(
                filter.minFansLevel == 0 ? t.shield.levelOff : t.shield.levelValue(count: filter.minFansLevel),
              ),
              controlWidth: 220,
              control: DsSlider(
                value: filter.minFansLevel.toDouble(),
                max: DanmakuFilterRange.levelMax.toDouble(),
                divisions: DanmakuFilterRange.levelMax,
                onChanged: (value) => unawaited(filterController.setMinFansLevel(value.round())),
                semanticLabel: t.shield.minFansLevel,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Top overview card combining the master switch with live rule & list counts.
final class _ShieldOverviewCard extends StatelessWidget {
  const _ShieldOverviewCard({
    required this.enabled,
    required this.activeRules,
    required this.keywordCount,
    required this.userCount,
    required this.onToggle,
  });

  final bool enabled;
  final int activeRules;
  final int keywordCount;
  final int userCount;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s12,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: enabled ? (theme.isDark ? colors.control : colors.accentTint) : colors.control,
              borderRadius: BorderRadius.circular(theme.radii.control(38)),
              border: Border.all(
                color: enabled ? colors.accent.withValues(alpha: theme.isDark ? 0.35 : 0.25) : colors.border,
              ),
            ),
            alignment: Alignment.center,
            child: DsIcon(
              enabled ? DsIcons.shield : DsIcons.shieldOff,
              size: 18,
              color: enabled ? colors.accent : colors.textSubtle,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s6,
              children: [
                Text(t.shield.enabled, style: theme.typography.bodyStrong.copyWith(color: colors.text)),
                Text(t.shield.enabledDescription, style: theme.typography.small.copyWith(color: colors.textMuted)),
                Wrap(
                  spacing: DsSpace.s6,
                  runSpacing: DsSpace.s6,
                  children: [
                    if (!enabled)
                      DsBadge(status: DsStatus.warning, label: Text(t.shield.paused))
                    else ...[
                      DsBadge(
                        status: activeRules > 0 ? DsStatus.success : DsStatus.neutral,
                        dot: activeRules > 0,
                        label: Text(t.shield.activeRulesSummary(count: activeRules)),
                      ),
                      DsBadge(
                        dot: false,
                        label: Text('${t.shield.keywordsTitle} ${t.shield.entriesCount(count: keywordCount)}'),
                      ),
                      DsBadge(
                        dot: false,
                        label: Text('${t.shield.usersTitle} ${t.shield.usersCount(count: userCount)}'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          DsSwitch(value: enabled, onChanged: onToggle),
        ],
      ),
    );
  }
}
