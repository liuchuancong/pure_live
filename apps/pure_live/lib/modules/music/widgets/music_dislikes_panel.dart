import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/dislikes/music_dislikes.dart';
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show musicBrowseSourceLabel;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;
import 'package:pure_live/shared/widgets/app_panel.dart';

/// Opens the dislike rulebook manager: every local and synced rule with its
/// own single-remove verb and a confirmed clear-all. Lives behind existing
/// pages' menus (never a new rail item).
Future<void> showMusicDislikesPanel(BuildContext context, {double bottomClearance = 0}) {
  final t = context.t;
  return showAppPanel<void>(
    context: context,
    builder: (_) => AppPanel(
      title: Text(t.music.dislikesManage),
      scrollable: false,
      minChildHeight: 0,
      bottomClearance: bottomClearance,
      child: const MusicDislikesPanel(),
    ),
  );
}

final class MusicDislikesPanel extends ConsumerWidget {
  const MusicDislikesPanel({super.key});

  static String _ruleKey(String rule) {
    final parts = rule.split('@');
    if (parts.length < 2) return '';
    final title = parts.first.replaceAll('@', '#').trim().toLowerCase();
    final artist = parts.skip(1).join('@').replaceAll('@', '#').trim().toLowerCase();
    if (title.isEmpty || artist.isEmpty) return '';
    return '$title#$artist';
  }

  Future<void> _clearAll(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.dislikeRulesClearTitle,
      description: t.music.dislikeRulesClearBody,
      confirmLabel: t.music.dislikeRulesClear,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final cleared = await ref.read(musicDislikesProvider.notifier).clear();
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: cleared ? t.music.dislikeRulesCleared : t.music.libraryClearFailed,
      status: cleared ? DsStatus.success : DsStatus.danger,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final keys = ref.watch(musicDislikesProvider).toList(growable: false);
    final controller = ref.read(musicDislikesProvider.notifier);
    final known = controller.knownTracksByKey();
    final localRuleKeys = <String>{for (final track in known.values) ?_ruleKeyOf(track)};
    final remoteOnly = [
      for (final rule in controller.remoteRulesList())
        if (!localRuleKeys.contains(_ruleKey(rule))) rule,
    ]..sort();
    final sortedKeys = [...keys]..sort();
    final total = sortedKeys.length + remoteOnly.length;

    if (total == 0) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.ban),
          title: Text(t.music.dislikesListEmpty),
          description: Text(t.music.dislikesListEmptyDesc),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.music.dislikeRules(count: total),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: colors.textMuted),
              ),
            ),
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: () => unawaited(_clearAll(context, ref)),
              child: Text(t.music.dislikeRulesClear),
            ),
          ],
        ),
        Expanded(
          child: ListView.builder(
            itemCount: sortedKeys.length + remoteOnly.length,
            itemBuilder: (context, index) {
              if (index < sortedKeys.length) {
                final key = sortedKeys[index];
                final track = known[key];
                return DsListRow(
                  leading: const DsIcon(DsIcons.music, size: 18),
                  title: Text(
                    track?.title ?? t.music.dislikesLegacyRule(key: key),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  description: track == null
                      ? null
                      : Text(
                          [
                            if (track.artist.isNotEmpty) track.artist,
                            musicBrowseSourceLabel(ref, t, track.sourceId),
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  trailing: DsButton(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    onPressed: () => unawaited(_removeLocal(context, ref, key)),
                    child: Text(t.music.dedupeRemove),
                  ),
                );
              }
              final rule = remoteOnly[index - sortedKeys.length];
              return DsListRow(
                leading: const DsIcon(DsIcons.ban, size: 18),
                title: Text(rule, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  onPressed: () => unawaited(_removeRemote(context, ref, rule)),
                  child: Text(t.music.dedupeRemove),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  static String? _ruleKeyOf(audio.MusicTrack track) {
    final title = track.title.trim();
    final artist = track.artist.trim();
    if (title.isEmpty || artist.isEmpty) return null;
    return _ruleKey('${title.replaceAll('@', '#')}@${artist.replaceAll('@', '#')}');
  }

  Future<void> _removeLocal(BuildContext context, WidgetRef ref, String key) async {
    final removed = await ref.read(musicDislikesProvider.notifier).removeLocalKey(key);
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: removed ? context.t.music.undisliked : context.t.music.libraryToggleFailed,
      status: removed ? DsStatus.success : DsStatus.danger,
    );
  }

  Future<void> _removeRemote(BuildContext context, WidgetRef ref, String rule) async {
    final removed = await ref.read(musicDislikesProvider.notifier).removeRemoteRule(rule);
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: removed ? context.t.music.undisliked : context.t.music.libraryToggleFailed,
      status: removed ? DsStatus.success : DsStatus.danger,
    );
  }
}
