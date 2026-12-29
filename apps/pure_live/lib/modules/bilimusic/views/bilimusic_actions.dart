import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart' show BilibiliVodClient, VodVideo;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_detail_cache.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/settings/bilimusic_settings.dart';
import 'package:pure_live/modules/bilimusic/views/bili_eq_panel.dart';
import 'package:pure_live/modules/bilimusic/views/bili_row_menu.dart';
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart' show kMusicSleepMinutes;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/app_panel.dart';

export 'package:pure_live/modules/bilimusic/views/bili_eq_panel.dart'
    show BiliMusicEqPanel, showBiliMusicEqPanel;
export 'package:pure_live/modules/bilimusic/views/bili_login_prompt.dart'
    show biliMusicCanWrite, showBiliMusicLoginPrompt;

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

BiliPlayMode biliModeOfAudioPlayMode(audio.PlayMode mode) => switch (mode) {
  audio.PlayMode.list => BiliPlayMode.sequential,
  audio.PlayMode.listLoop => BiliPlayMode.repeatAll,
  audio.PlayMode.singleLoop => BiliPlayMode.repeatOne,
  audio.PlayMode.random => BiliPlayMode.shuffle,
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

/// Audio tiers offered in a quality menu: real tiers present in the part's
/// play answer (`availableQualities` from `BiliMusicPlayback`), or the full
/// preference ladder before an answer landed.
List<BiliAudioQuality> biliQualityMenuTiers(BiliMusicPlayback playback) {
  final fromStream = playback.availableQualities.where((q) => q != BiliAudioQuality.auto).toList();
  if (fromStream.isEmpty) {
    return BiliAudioQuality.values;
  }
  return [BiliAudioQuality.auto, ...fromStream];
}

/// Expands a Bilibili [VodVideo] into canonical [BiliSong] parts via cached
/// `detail(bvid)`. One in-flight read per bvid; `detail` answers carry real
/// `cid`s, pure part titles and `aid`/`upMid`.
///
/// When [allowFallback] is false (downloads, playlists, queue inserts), a
/// failed detail read rethrows instead of returning a fake `cid:0` single
/// song — callers surface the real error and never toast success.
Future<List<BiliSong>> biliExpandVideoToSongs(
  BilibiliVodClient client,
  VodVideo video, {
  bool allowFallback = true,
}) async {
  final bvid = video.bvid ?? video.id;
  try {
    final detail = await biliLoadDetailCached(client, bvid);
    return biliSongsFromDetail(detail);
  } on Object {
    if (!allowFallback) rethrow;
    return [biliQuickSongFromVideo(video)];
  }
}

/// Resolves [songs]' `cid:0` entries through `detail` first and enqueues only
/// resolved tracks, surfacing an honest toast for every outcome (added,
/// already queued, or detail failure). Never reports a fake download.
Future<void> biliDownloadSongsWithToast(BuildContext context, WidgetRef ref, List<BiliSong> songs) async {
  final list = dedupeBiliSongs(songs);
  if (list.isEmpty) return;
  final t = context.t;
  final busyKey = 'download:${list.map(biliTrackKey).join(',')}';
  await biliWithBusy(ref, busyKey, () async {
    final result = await ref.read(biliMusicDownloadsProvider.notifier).enqueueResolved(list);
    if (!context.mounted) return;
    final error = result.error;
    if (error != null) {
      showDsToast(
        context: context,
        title: t.bilimusic.downloadFailedDetail,
        description: error,
        status: DsStatus.danger,
      );
      return;
    }
    if (result.added <= 0) {
      showDsToast(context: context, title: t.bilimusic.downloadQueuedNone);
      return;
    }
    showDsToast(
      context: context,
      title: result.added <= 1
          ? t.bilimusic.downloadQueued
          : t.bilimusic.downloadQueuedMany(count: result.added),
      status: DsStatus.success,
    );
  });
}

/// Prompts for a single line of text in an [AppDialog] (取消在前，确认在后).
Future<String?> biliPromptName(
  BuildContext context, {
  required String title,
  required String placeholder,
  String initialValue = '',
}) {
  return showAppDialog<String>(
    context: context,
    builder: (context) => _PromptNameDialogBody(
      title: title,
      placeholder: placeholder,
      initialValue: initialValue,
    ),
  );
}

final class _PromptNameDialogBody extends StatefulWidget {
  const _PromptNameDialogBody({
    required this.title,
    required this.placeholder,
    required this.initialValue,
  });

  final String title;
  final String placeholder;
  final String initialValue;

  @override
  State<_PromptNameDialogBody> createState() => _PromptNameDialogBodyState();
}

final class _PromptNameDialogBodyState extends State<_PromptNameDialogBody> {
  late final TextEditingController _field = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AppDialog(
      title: Text(widget.title),
      description: TvInputField(
        controller: _field,
        placeholder: widget.placeholder,
        semanticLabel: widget.placeholder,
        autofocus: true,
        clearable: true,
        onSubmitted: (value) {
          if (value.trim().isNotEmpty) Navigator.of(context).pop(value.trim());
        },
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
        ListenableBuilder(
          listenable: _field,
          builder: (context, _) => DsButton(
            onPressed: _field.text.trim().isEmpty ? null : () => Navigator.of(context).pop(_field.text.trim()),
            child: Text(t.common.confirm),
          ),
        ),
      ],
    );
  }
}

/// Shows a dialog letting the user pick a local playlist (or create a new one)
/// and adds [songs] into it. Cancel sits first; 新建歌单 is always reachable
/// regardless of how many playlists exist.
Future<void> biliShowAddToPlaylistDialog(BuildContext context, WidgetRef ref, List<BiliSong> songs) async {
  final list = dedupeBiliSongs(songs);
  if (list.isEmpty) return;
  final t = context.t;
  final selectedId = await showAppDialog<String>(
    context: context,
    builder: (context) => const _AddToPlaylistDialogBody(),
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
  final added = ref.read(biliMusicLibraryProvider.notifier).addSongs(targetId, list);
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

/// Opens the sleep timer picker sheet for BiliMusic (binds B站's own engine).
Future<void> biliOpenSleepMenu(BuildContext context, WidgetRef ref, {double bottomClearance = 0}) {
  final t = context.t;
  return showAppPanel<void>(
    context: context,
    builder: (panelContext) => AppPanel(
      title: Text(t.bilimusic.sleepTimer),
      minChildHeight: 0,
      bottomClearance: bottomClearance,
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
                  Navigator.of(panelContext).pop();
                },
              ),
              DsListRow(
                leading: const DsIcon(DsIcons.music),
                title: Text(t.bilimusic.sleepAfterCurrent),
                trailing: state.afterCurrent ? DsIcon(DsIcons.check, size: 16, color: colors.accent) : null,
                onPressed: () {
                  controller.setPauseAfterCurrentTrack(enabled: true);
                  Navigator.of(panelContext).pop();
                },
              ),
              for (final minutes in kMusicSleepMinutes)
                DsListRow(
                  leading: const DsIcon(DsIcons.timer),
                  title: Text(t.bilimusic.sleepMinutes(minutes: minutes)),
                  trailing:
                      !state.afterCurrent &&
                          state.remaining != null &&
                          (state.remaining!.inMilliseconds / 60000).ceil() == minutes
                      ? DsIcon(DsIcons.check, size: 16, color: colors.accent)
                      : null,
                  onPressed: () {
                    controller.setSleepTimer(Duration(minutes: minutes));
                    Navigator.of(panelContext).pop();
                  },
                ),
            ],
          );
        },
      ),
    ),
  );
}

/// Opens B站音乐's own complete EQ panel (reads and writes the active B站 EQ
/// chain, or Music's chain when 跟随 Music 音效 is explicitly on).
Future<void> biliOpenEqQuickSheet(BuildContext context, {double bottomClearance = 0, bool avoidCaption = true}) =>
    showBiliMusicEqPanel(context, bottomClearance: bottomClearance, avoidCaption: avoidCaption);

final class _AddToPlaylistDialogBody extends ConsumerStatefulWidget {
  const _AddToPlaylistDialogBody();

  @override
  ConsumerState<_AddToPlaylistDialogBody> createState() => _AddToPlaylistDialogBodyState();
}

final class _AddToPlaylistDialogBodyState extends ConsumerState<_AddToPlaylistDialogBody> {
  final TextEditingController _filter = TextEditingController();
  String _needle = '';

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final library = ref.watch(biliMusicLibraryProvider);
    final needle = _needle.trim().toLowerCase();
    final lists = [
      for (final playlist in library.all)
        if (needle.isEmpty ||
            playlist.name.toLowerCase().contains(needle) ||
            (playlist.id == BiliMusicLibrary.kFavoritePlaylistId && t.bilimusic.favorite.contains(needle)))
          playlist,
    ];
    return AppDialog(
      title: Text(t.bilimusic.addToPlaylist),
      description: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            if (library.all.length > 6)
              DsSearchField(
                controller: _filter,
                placeholder: t.bilimusic.queueSearchHint,
                semanticLabel: t.bilimusic.searchFilterTitle,
                onChanged: (value) => setState(() => _needle = value),
              ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.42),
              child: lists.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: DsSpace.s16),
                      child: Text(t.bilimusic.playlistsEmptyTitle, style: DsTheme.of(context).typography.body),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: lists.length,
                      itemBuilder: (context, index) {
                        final playlist = lists[index];
                        final builtIn = playlist.id == BiliMusicLibrary.kFavoritePlaylistId;
                        return DsListRow(
                          leading: DsIcon(builtIn ? DsIcons.heart : DsIcons.listMusic),
                          title: Text(builtIn ? t.bilimusic.favorite : playlist.name),
                          description: Text(t.bilimusic.songCount(count: playlist.songs.length)),
                          onPressed: () => Navigator.of(context).pop(playlist.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.ghost,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
        DsButton(
          variant: DsButtonVariant.primary,
          leading: const DsIcon(DsIcons.plus, size: 16),
          onPressed: () => Navigator.of(context).pop('__create__'),
          child: Text(t.bilimusic.createPlaylist),
        ),
      ],
    );
  }
}
