import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:live_vod/live_vod.dart' show BilibiliVodClient, VodVideo;

import 'package:pure_live/app/app.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/bilimusic/controller/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_eq.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_settings.dart';
import 'package:pure_live/modules/music/controller/playback/eq/music_eq_config.dart';
import 'package:pure_live/modules/music/controller/playback/eq/music_eq_custom_presets.dart';
import 'package:pure_live/modules/music/pages/music_settings_pane.dart' show MusicEqPane;
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart' show kMusicRates, kMusicSleepMinutes;
import 'package:pure_live/shared/shared.dart' show playerRateLabel;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/app_panel.dart';

/// Icon for a BiliMusic playback progression mode.
DsIconData biliPlayModeIcon(BiliPlayMode mode) => switch (mode) {
  BiliPlayMode.sequential => DsIcons.arrowRightToLine,
  BiliPlayMode.repeatAll => DsIcons.repeat,
  BiliPlayMode.repeatOne => DsIcons.repeat1,
  BiliPlayMode.shuffle => DsIcons.shuffle,
};

/// Localized label for a BiliMusic playback progression mode.
String biliPlayModeLabel(Translations t, BiliPlayMode mode) => switch (mode) {
  BiliPlayMode.sequential => t.bilimusic.modeSequential,
  BiliPlayMode.repeatAll => t.bilimusic.modeRepeatAll,
  BiliPlayMode.repeatOne => t.bilimusic.modeRepeatOne,
  BiliPlayMode.shuffle => t.bilimusic.modeShuffle,
};

/// Full localized label for a [BiliAudioQuality] tier.
String biliQualityLabel(Translations t, BiliAudioQuality quality) => switch (quality) {
  BiliAudioQuality.auto => t.bilimusic.qualityAuto,
  BiliAudioQuality.dolby => t.bilimusic.qualityDolby,
  BiliAudioQuality.flac => t.bilimusic.qualityFlac,
  BiliAudioQuality.k192 => t.bilimusic.quality192,
  BiliAudioQuality.k132 => t.bilimusic.quality132,
  BiliAudioQuality.k64 => t.bilimusic.quality64,
};

/// Compact badge label for the bottom bar & player stage.
String biliQualityShortLabel(Translations t, BiliAudioQuality quality) => switch (quality) {
  BiliAudioQuality.auto => 'AUTO',
  BiliAudioQuality.dolby => 'DOLBY',
  BiliAudioQuality.flac => 'FLAC',
  BiliAudioQuality.k192 => '192K',
  BiliAudioQuality.k132 => '132K',
  BiliAudioQuality.k64 => '64K',
};

/// Expands a Bilibili [VodVideo] into one or more [BiliSong] parts via detail.
///
/// One read per video at a time: a double-tap on a row (or a play and its
/// queue neighbour asking the same video) shares the running read instead of
/// firing a second detail request behind it.
final Map<String, Future<List<BiliSong>>> _biliExpandsInFlight = {};

Future<List<BiliSong>> biliExpandVideoToSongs(BilibiliVodClient client, VodVideo video) {
  final bvid = video.bvid ?? video.id;
  final running = _biliExpandsInFlight[bvid];
  if (running != null) return running;
  final future = _biliExpandVideoToSongsNow(client, video).whenComplete(() => _biliExpandsInFlight.remove(bvid));
  _biliExpandsInFlight[bvid] = future;
  return future;
}

Future<List<BiliSong>> _biliExpandVideoToSongsNow(BilibiliVodClient client, VodVideo video) async {
  final bvid = video.bvid ?? video.id;
  try {
    final detail = await client.detail(bvid);
    final parts = detail.parts;
    if (parts.isEmpty) {
      return [
        BiliSong(
          bvid: bvid,
          cid: 0,
          title: detail.title,
          up: detail.uploader ?? video.uploader ?? '',
          cover: detail.coverUrl ?? video.coverUrl ?? '',
          durationMs: detail.duration?.inMilliseconds ?? (video.duration?.inMilliseconds ?? 0),
        ),
      ];
    }
    return [
      for (final part in parts)
        BiliSong(
          bvid: bvid,
          cid: part.cid,
          partIndex: part.page,
          partCount: parts.length,
          title: parts.length > 1 && part.title.trim().isNotEmpty ? '${detail.title} · ${part.title}' : detail.title,
          up: detail.uploader ?? video.uploader ?? '',
          cover: detail.coverUrl ?? video.coverUrl ?? '',
          durationMs: part.duration?.inMilliseconds ?? detail.duration?.inMilliseconds ?? 0,
        ),
    ];
  } on Object {
    return [
      BiliSong(
        bvid: bvid,
        cid: 0,
        title: video.title,
        up: video.uploader ?? '',
        cover: video.coverUrl ?? '',
        durationMs: video.duration?.inMilliseconds ?? 0,
      ),
    ];
  }
}

/// Enqueues [songs] for download and surfaces a toast.
void biliDownloadSongsWithToast(BuildContext context, WidgetRef ref, List<BiliSong> songs) {
  if (songs.isEmpty) return;
  final t = context.t;
  final count = ref.read(biliMusicDownloadsProvider.notifier).enqueueAll(songs);
  if (!context.mounted) return;
  if (count <= 0) {
    // Every song was already queued: a success toast would claim an enqueue
    // that did not happen, so the toast says so instead.
    showDsToast(context: context, title: t.bilimusic.downloadQueuedNone);
    return;
  }
  showDsToast(
    context: context,
    title: count <= 1 ? t.bilimusic.downloadQueued : t.bilimusic.downloadQueuedMany(count: count),
    status: DsStatus.success,
  );
}

/// Prompts for a single line of text in an [AppDialog].
Future<String?> biliPromptName(
  BuildContext context, {
  required String title,
  required String placeholder,
  String initialValue = '',
}) async {
  final t = context.t;
  final field = TextEditingController(text: initialValue);
  try {
    return await showAppDialog<String>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(title),
        // The TV shape off a remote: the field reads as one run of text
        // until OK, since a live field would eat the remote's arrows for
        // caret moves (the vod jump dialog's rule; the field itself is the
        // plain DsTextField off a TV build).
        description: TvInputField(
          controller: field,
          placeholder: placeholder,
          semanticLabel: placeholder,
          autofocus: true,
          // The playlist rename's field keeps its clear affordance; a name
          // prompt should too (the TV display shape carries no such button —
          // the parameter only dresses the plain field off a TV build).
          clearable: true,
          // A blank submit stays in the dialog: popping empty would close it
          // and the caller's blank guard would read as a silent no-op (the
          // tag editor's empty-name rule).
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) Navigator.of(context).pop(value);
          },
        ),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.common.cancel),
          ),
          // Confirm waits for a name: a blank confirm closes the dialog
          // without doing anything the caller can see (the tag editor's
          // empty-name rule).
          ListenableBuilder(
            listenable: field,
            builder: (context, _) => DsButton(
              onPressed: field.text.trim().isEmpty ? null : () => Navigator.of(context).pop(field.text),
              child: Text(t.common.confirm),
            ),
          ),
        ],
      ),
    );
  } finally {
    field.dispose();
  }
}

/// Shows a dialog letting the user pick a local playlist (or create a new one)
/// and adds [songs] into it.
Future<void> biliShowAddToPlaylistDialog(BuildContext context, WidgetRef ref, List<BiliSong> songs) async {
  if (songs.isEmpty) return;
  final t = context.t;
  final library = ref.read(biliMusicLibraryProvider);
  final selectedId = await showAppDialog<String>(
    context: context,
    builder: (context) => AppDialog(
      title: Text(t.bilimusic.addToPlaylist),
      description: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s6,
        children: [
          // An empty shelf reads as one line of where, not as a silent gap
          // under the title (the music module's own choose-playlist dialog
          // keeps the same line).
          if (library.all.isEmpty)
            Text(t.bilimusic.playlistsEmptyTitle, style: DsTheme.of(context).typography.body)
          else
            for (final list in library.all)
              DsListRow(
                leading: DsIcon(list.id == BiliMusicLibrary.kFavoritePlaylistId ? DsIcons.heart : DsIcons.listMusic),
                title: Text(list.name.isEmpty ? t.bilimusic.favorite : list.name),
                description: Text(t.bilimusic.songCount(count: list.songs.length)),
                onPressed: () => Navigator.of(context).pop(list.id),
              ),
        ],
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop('__create__'),
          child: Text(t.bilimusic.createPlaylist),
        ),
        DsButton(
          variant: DsButtonVariant.ghost,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
      ],
    ),
  );
  if (!context.mounted || selectedId == null) return;
  String? targetId = selectedId;
  if (selectedId == '__create__') {
    final name = await biliPromptName(
      context,
      title: t.bilimusic.createPlaylist,
      placeholder: t.bilimusic.playlistName,
    );
    if (!context.mounted || name == null || name.trim().isEmpty) return;
    targetId = ref.read(biliMusicLibraryProvider.notifier).createPlaylist(name.trim());
    if (targetId == null) {
      showDsToast(context: context, title: t.bilimusic.playlistExists, status: DsStatus.warning);
      return;
    }
  }
  final added = ref.read(biliMusicLibraryProvider.notifier).addSongs(targetId, songs);
  if (!context.mounted) return;
  showDsToast(
    context: context,
    title: added > 0 ? t.bilimusic.addedTo(count: added) : t.bilimusic.alreadyInList,
    status: added > 0 ? DsStatus.success : DsStatus.neutral,
  );
}

/// Prompts for a name and saves the current play queue as a local playlist.
Future<void> biliSaveQueueAsPlaylistDialog(BuildContext context, WidgetRef ref) async {
  final t = context.t;
  final name = await biliPromptName(
    context,
    title: t.bilimusic.saveQueueAsPlaylist,
    placeholder: t.bilimusic.playlistName,
  );
  if (!context.mounted || name == null || name.trim().isEmpty) return;
  final clean = name.trim();
  final added = await ref.read(biliMusicPlaybackProvider.notifier).saveQueueAsPlaylist(clean);
  if (!context.mounted) return;
  if (added < 0) {
    showDsToast(context: context, title: t.bilimusic.playlistExists, status: DsStatus.warning);
    return;
  }
  showDsToast(
    context: context,
    title: t.bilimusic.queueSaved(count: added, name: clean),
    status: DsStatus.success,
  );
}

/// Formats a remaining sleep countdown as `mm:ss` or `h:mm:ss`.
String biliFormatSleepRemaining(Duration value) {
  final total = value.inSeconds.clamp(0, 86400);
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:${two(minutes)}:${two(seconds)}' : '${two(minutes)}:${two(seconds)}';
}

/// Opens the sleep timer picker sheet for BiliMusic.
Future<void> biliOpenSleepMenu(BuildContext context, WidgetRef ref) {
  final t = context.t;
  return showAppPanel<void>(
    context: context,
    builder: (context) => AppPanel(
      title: Text(t.bilimusic.sleepTimer),
      child: Consumer(
        builder: (context, ref, _) {
          final state = ref.watch(
            biliMusicPlaybackProvider.select((s) => (remaining: s.sleepRemaining, afterCurrent: s.pauseAfterCurrent)),
          );
          final controller = ref.read(biliMusicPlaybackProvider.notifier);
          final colors = DsTheme.colorsOf(context);
          final active = state.remaining != null || state.afterCurrent;
          return DsListSection(
            children: [
              DsListRow(
                leading: const DsIcon(DsIcons.timerOff),
                title: Text(t.bilimusic.sleepOff),
                trailing: !active ? DsIcon(DsIcons.check, size: 16, color: colors.accent) : null,
                onPressed: () {
                  controller.setSleepTimer(null);
                  Navigator.of(context).pop();
                },
              ),
              DsListRow(
                leading: const DsIcon(DsIcons.music),
                title: Text(t.bilimusic.sleepAfterCurrent),
                trailing: state.afterCurrent ? DsIcon(DsIcons.check, size: 16, color: colors.accent) : null,
                onPressed: () {
                  controller.setPauseAfterCurrentTrack(enabled: true);
                  Navigator.of(context).pop();
                },
              ),
              for (final minutes in kMusicSleepMinutes)
                DsListRow(
                  leading: const DsIcon(DsIcons.timer),
                  title: Text(t.bilimusic.sleepMinutes(minutes: minutes)),
                  // The running wait's own minute speaks: a ceil match, so a
                  // wait mid-minute still lights the row it came from (the
                  // music sheet's rule).
                  trailing:
                      !state.afterCurrent &&
                          state.remaining != null &&
                          (state.remaining!.inMilliseconds / 60000).ceil() == minutes
                      ? DsIcon(DsIcons.check, size: 16, color: colors.accent)
                      : null,
                  onPressed: () {
                    controller.setSleepTimer(Duration(minutes: minutes));
                    Navigator.of(context).pop();
                  },
                ),
            ],
          );
        },
      ),
    ),
  );
}

/// Opens the BiliMusic quick sound-effects & speed panel.
Future<void> biliOpenEqQuickSheet(BuildContext context) {
  final t = context.t;
  return showAppPanel<void>(
    context: context,
    builder: (context) => AppPanel(title: Text(t.bilimusic.effectsTitle), child: const BiliMusicEqQuickSheet()),
  );
}

/// Quick sound-effects & speed panel for BiliMusic: switches between
/// independent BiliMusic EQ and following Music EQ, toggles master bypass,
/// picks presets, adjusts bass/vocal & playback speed + pitch preservation.
final class BiliMusicEqQuickSheet extends ConsumerWidget {
  const BiliMusicEqQuickSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final settings = ref.watch(biliMusicSettingsProvider);
    final followMusic = settings.followMusicEq;
    final eq = ref.watch(followMusic ? musicEqProvider : biliMusicEqProvider);
    final custom = ref.watch(musicCustomPresetsProvider);
    final playback = ref.watch(
      biliMusicPlaybackProvider.select((s) => (rate: s.rate, preservesPitch: s.preservesPitch)),
    );
    final playbackController = ref.read(biliMusicPlaybackProvider.notifier);

    Future<void> updateEq(MusicEqConfig next) => followMusic
        ? ref.read(musicEqProvider.notifier).update(next)
        : ref.read(biliMusicEqProvider.notifier).update(next);

    Future<void> applyPreset(MusicEqPreset preset) => followMusic
        ? ref.read(musicEqProvider.notifier).applyPreset(preset)
        : ref.read(biliMusicEqProvider.notifier).applyPreset(preset);

    Future<void> applyCustom(MusicCustomEqPreset preset) => followMusic
        ? ref.read(musicEqProvider.notifier).applyCustomPreset(preset)
        : ref.read(biliMusicEqProvider.notifier).applyCustomPreset(preset);

    Future<void> setEffect(String id, {bool? enabled, double? amount}) => followMusic
        ? ref.read(musicEqProvider.notifier).setEffect(id, enabled: enabled, amount: amount)
        : ref.read(biliMusicEqProvider.notifier).setEffect(id, enabled: enabled, amount: amount);

    Widget presetChip(
      String label, {
      required bool selected,
      VoidCallback? onPressed,
      DsIconData icon = DsIcons.waves,
    }) => DsChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s4,
        children: [
          DsIcon(icon, size: 13, color: selected ? colors.accentText : colors.textMuted),
          Text(label),
        ],
      ),
      selected: selected,
      onChanged: eq.enabled && onPressed != null ? (_) => onPressed() : null,
    );

    final bass = eq.effectOf('bass');
    final vocal = eq.effectOf('vocal');

    Widget quickSliderRow({
      required String label,
      required DsIconData icon,
      required bool enabled,
      required double amount,
      required ValueChanged<bool> onToggle,
      required ValueChanged<double> onAmount,
    }) {
      final gainDb = (amount * 6).toStringAsFixed(1);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s4,
        children: [
          Row(
            spacing: DsSpace.s8,
            children: [
              DsIcon(icon, size: 15, color: eq.enabled && enabled ? colors.accent : colors.textMuted),
              Expanded(
                child: Text(label, style: theme.typography.label.copyWith(color: colors.text)),
              ),
              Text(
                '+$gainDb dB',
                style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
              ),
              // The plain Row does not merge semantics (a DsListRow would),
              // so the switch names itself or a reader hears a bare toggled.
              DsSwitch(value: enabled, semanticLabel: label, onChanged: eq.enabled ? onToggle : null),
            ],
          ),
          DsSlider(
            value: amount.clamp(0.0, 1.0),
            semanticLabel: label,
            // The readout beside the row speaks dB; so must the slider —
            // without it a reader hears a bare 0..1 fraction (music EQ's
            // semanticFormatter convention).
            semanticFormatter: (value) => '+${(value * 6).toStringAsFixed(1)} dB',
            onChanged: eq.enabled && enabled ? onAmount : null,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        DsListSection(
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.audioLines),
              title: Text(t.music.eqEnabled),
              description: Text(followMusic ? t.bilimusic.effectsFollowingMusic : t.bilimusic.effectsIndependent),
              trailing: DsSwitch(
                value: eq.enabled,
                onChanged: (value) => unawaited(updateEq(eq.copyWith(enabled: value))),
              ),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.link2),
              title: Text(t.bilimusic.settingsFollowMusicEq),
              description: Text(t.bilimusic.settingsFollowMusicEqDesc),
              trailing: DsSwitch(
                value: followMusic,
                onChanged: (value) => ref.read(biliMusicSettingsProvider.notifier).setFollowMusicEq(value: value),
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Text(t.music.eqCenterRecommended, style: theme.typography.label.copyWith(color: colors.textMuted)),
            Wrap(
              spacing: DsSpace.s6,
              runSpacing: DsSpace.s6,
              children: [
                for (final preset in kMusicEqPresets)
                  presetChip(
                    MusicEqPane.presetLabel(t, preset),
                    selected: eq.presetId == preset.id,
                    onPressed: () => unawaited(applyPreset(preset)),
                  ),
                for (final mine in custom)
                  presetChip(
                    mine.name,
                    icon: DsIcons.star,
                    selected: eq.presetId == '$kMusicCustomPresetPrefix${mine.id}',
                    onPressed: () => unawaited(applyCustom(mine)),
                  ),
              ],
            ),
          ],
        ),
        Opacity(
          opacity: eq.enabled ? 1 : 0.45,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              quickSliderRow(
                label: t.music.eqFxBass,
                icon: DsIcons.waves,
                enabled: bass.enabled,
                amount: bass.amount,
                onToggle: (value) => unawaited(setEffect('bass', enabled: value)),
                onAmount: (value) => unawaited(setEffect('bass', amount: value)),
              ),
              quickSliderRow(
                label: t.music.eqFxVocal,
                icon: DsIcons.mic,
                enabled: vocal.enabled,
                amount: vocal.amount,
                onToggle: (value) => unawaited(setEffect('vocal', enabled: value)),
                onAmount: (value) => unawaited(setEffect('vocal', amount: value)),
              ),
            ],
          ),
        ),
        DsListSection(
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.gauge),
              title: Text(t.bilimusic.rateLabel),
              trailing: SizedBox(
                width: 112,
                child: DsSelect<double>(
                  value: kMusicRates.contains(playback.rate) ? playback.rate : 1,
                  options: [for (final rate in kMusicRates) DsSelectOption(value: rate, label: playerRateLabel(rate))],
                  onChanged: (value) {
                    if (value != null) unawaited(playbackController.setRate(value));
                  },
                ),
              ),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.music),
              title: Text(t.bilimusic.preservesPitch),
              trailing: DsSwitch(
                value: playback.preservesPitch,
                onChanged: (value) => unawaited(playbackController.setPreservesPitch(value: value)),
              ),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: () {
                Navigator.of(context).pop();
                unawaited(context.push(RouteNames.musicEffects));
              },
              child: Text(t.bilimusic.openEqCenter),
            ),
          ],
        ),
      ],
    );
  }
}
