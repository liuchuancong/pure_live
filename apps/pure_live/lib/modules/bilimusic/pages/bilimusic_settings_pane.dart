import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart' show SiteIds;

import 'package:pure_live/features/account/account.dart' show AccountPane;
import 'package:pure_live/features/settings/surface/settings_widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_settings.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart'
    show biliOpenEqQuickSheet, biliPlayModeLabel, biliQualityLabel;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// Settings pane dedicated to BiliMusic: Bilibili account sign-in, audio-first
/// quality & playback/queue preferences, subtitle & LRCLIB lyrics, independent
/// vs shared EQ, offline download preferences, and local library maintenance.
final class BiliMusicSettingsPane extends ConsumerWidget {
  const BiliMusicSettingsPane({super.key});

  String _subtitlePrefLabel(Translations t, BiliSubtitlePreference pref) => switch (pref) {
    BiliSubtitlePreference.humanZhFirst => t.bilimusic.subtitlePrefHumanZh,
    BiliSubtitlePreference.autoZhFirst => t.bilimusic.subtitlePrefAutoZh,
    BiliSubtitlePreference.firstAvailable => t.bilimusic.subtitlePrefFirst,
  };

  Future<void> _clearRecent(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.bilimusic.recentClearTitle,
      description: t.bilimusic.recentClearDesc,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    ref.read(biliMusicLibraryProvider.notifier).clearRecords();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final settings = ref.watch(biliMusicSettingsProvider);
    final controller = ref.read(biliMusicSettingsProvider.notifier);
    // The pane reads one field: a full watch would rebuild the whole page —
    // account pane and thirty rows — on every transport tick a background
    // song emits (the playlist page's same select rule).
    final playbackMode = ref.watch(biliMusicPlaybackProvider.select((state) => state.mode));
    final playbackController = ref.read(biliMusicPlaybackProvider.notifier);
    final library = ref.watch(biliMusicLibraryProvider);
    final totalSavedSongs = library.all.fold<int>(0, (sum, list) => sum + list.songs.length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        const AccountPane(siteIds: {SiteIds.bilibili}),
        DsListSection(
          header: Text(t.bilimusic.settingsPlaybackSection),
          children: [
            SettingsChoiceRow<BiliPlayMode>(
              leading: const DsIcon(DsIcons.repeat),
              title: t.bilimusic.settingsDefaultPlayMode,
              description: t.bilimusic.settingsDefaultPlayModeDesc,
              value: playbackMode,
              options: [
                for (final mode in BiliPlayMode.values) DsSelectOption(value: mode, label: biliPlayModeLabel(t, mode)),
              ],
              onChanged: playbackController.setMode,
            ),
            SettingsChoiceRow<BiliAudioQuality>(
              leading: const DsIcon(DsIcons.audioLines),
              title: t.bilimusic.settingsAudioQuality,
              description: t.bilimusic.settingsAudioQualityDesc,
              value: settings.audioQuality,
              options: [
                for (final tier in BiliAudioQuality.values)
                  DsSelectOption(value: tier, label: biliQualityLabel(t, tier)),
              ],
              onChanged: (value) => unawaited(playbackController.setQuality(value)),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.waves),
              title: t.bilimusic.settingsPreferDashAudio,
              description: t.bilimusic.settingsPreferDashAudioDesc,
              control: DsSwitch(
                value: settings.preferDashAudio,
                semanticLabel: t.bilimusic.settingsPreferDashAudio,
                onChanged: (value) => controller.setPreferDashAudio(value: value),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.download),
              title: t.bilimusic.settingsOfflineFirst,
              description: t.bilimusic.settingsOfflineFirstDesc,
              control: DsSwitch(
                value: settings.offlineFirst,
                semanticLabel: t.bilimusic.settingsOfflineFirst,
                onChanged: (value) => controller.setOfflineFirst(value: value),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.listMusic),
              title: t.bilimusic.settingsQueueRestore,
              description: t.bilimusic.settingsQueueRestoreDesc,
              control: DsSwitch(
                value: settings.queueRestore,
                semanticLabel: t.bilimusic.settingsQueueRestore,
                onChanged: (value) => controller.setQueueRestore(value: value),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.history),
              title: t.bilimusic.settingsResumePlayback,
              description: t.bilimusic.settingsResumePlaybackDesc,
              control: DsSwitch(
                value: settings.resumePlayback,
                semanticLabel: t.bilimusic.settingsResumePlayback,
                onChanged: (value) => controller.setResumePlayback(value: value),
              ),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.bilimusic.settingsEffectsSection),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.link2),
              title: t.bilimusic.settingsFollowMusicEq,
              description: t.bilimusic.settingsFollowMusicEqDesc,
              control: DsSwitch(
                value: settings.followMusicEq,
                semanticLabel: t.bilimusic.settingsFollowMusicEq,
                onChanged: (value) => controller.setFollowMusicEq(value: value),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.slidersVertical),
              title: t.bilimusic.effectsTitle,
              description: settings.followMusicEq ? t.bilimusic.effectsFollowingMusic : t.bilimusic.effectsIndependent,
              control: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(biliOpenEqQuickSheet(context)),
                child: Text(t.bilimusic.effectsTitle),
              ),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.bilimusic.settingsLyricsSection),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.captions),
              title: t.bilimusic.settingsAutoLoadLyrics,
              description: t.bilimusic.settingsAutoLoadLyricsDesc,
              control: DsSwitch(
                value: settings.autoLoadLyrics,
                semanticLabel: t.bilimusic.settingsAutoLoadLyrics,
                onChanged: (value) => controller.setAutoLoadLyrics(value: value),
              ),
            ),
            SettingsChoiceRow<BiliSubtitlePreference>(
              leading: const DsIcon(DsIcons.languages),
              title: t.bilimusic.settingsSubtitlePreference,
              description: t.bilimusic.settingsSubtitlePreferenceDesc,
              value: settings.subtitlePreference,
              options: [
                for (final pref in BiliSubtitlePreference.values)
                  DsSelectOption(value: pref, label: _subtitlePrefLabel(t, pref)),
              ],
              onChanged: settings.autoLoadLyrics ? controller.setSubtitlePreference : null,
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.search),
              title: t.bilimusic.settingsLyricFallback,
              description: t.bilimusic.settingsLyricFallbackDesc,
              control: DsSwitch(
                value: settings.lyricFallback,
                semanticLabel: t.bilimusic.settingsLyricFallback,
                onChanged: settings.autoLoadLyrics ? (value) => controller.setLyricFallback(value: value) : null,
              ),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.bilimusic.settingsDownloadSection),
          children: [
            SettingsChoiceRow<BiliAudioQuality>(
              leading: const DsIcon(DsIcons.download),
              title: t.bilimusic.settingsDownloadQuality,
              description: t.bilimusic.settingsDownloadQualityDesc,
              value: settings.downloadQuality,
              options: [
                for (final tier in BiliAudioQuality.values)
                  DsSelectOption(value: tier, label: biliQualityLabel(t, tier)),
              ],
              onChanged: controller.setDownloadQuality,
            ),
            SettingsChoiceRow<int>(
              leading: const DsIcon(DsIcons.layers),
              title: t.bilimusic.settingsDownloadConcurrent,
              description: t.bilimusic.settingsDownloadConcurrentDesc,
              value: settings.downloadConcurrent,
              options: [for (var n = 1; n <= 5; n++) DsSelectOption(value: n, label: '$n')],
              onChanged: controller.setDownloadConcurrent,
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.fileText),
              title: t.bilimusic.settingsDownloadWriteLyric,
              description: t.bilimusic.settingsDownloadWriteLyricDesc,
              control: DsSwitch(
                value: settings.downloadWriteLyric,
                semanticLabel: t.bilimusic.settingsDownloadWriteLyric,
                onChanged: (value) => controller.setDownloadWriteLyric(value: value),
              ),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.bilimusic.settingsLibrarySection),
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.listMusic),
              title: Text(t.bilimusic.settingsLibrarySummary),
              description: Text(
                t.bilimusic.settingsLibrarySummaryDesc(
                  playlists: library.all.length,
                  songs: totalSavedSongs,
                  recent: library.records.length,
                ),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.trash2),
              title: t.bilimusic.recentClear,
              description: t.bilimusic.recentClearDesc,
              control: DsButton(
                variant: DsButtonVariant.dangerSoft,
                size: DsSize.sm,
                onPressed: library.records.isEmpty ? null : () => unawaited(_clearRecent(context, ref)),
                child: Text(t.bilimusic.recentClear),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
