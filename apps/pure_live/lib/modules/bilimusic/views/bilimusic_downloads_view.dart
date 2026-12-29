import 'dart:async' show unawaited;
import 'dart:io' show Platform;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/features/settings/pages/wallpaper_download_manager.dart'
    show confirmClearFinished, openDownloadedPath;
import 'package:pure_live/features/settings/settings.dart' show SettingsSection, openSettingsSectionStandalone;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bili_song_menu_actions.dart' show biliPlaySongInContext;
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart' show biliQualityLabel, biliQualityShortLabel;
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart' show biliFormatClock;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/network/failure_text.dart' show downloadFailureText;
import 'package:pure_live/shared/shared.dart'
    show
        DownloadDetails,
        DownloadQueueAction,
        DownloadQueueHeader,
        DownloadRowActions,
        DownloadRowMenuActions,
        DownloadRowPhase,
        DownloadStatusGroup,
        DownloadStatusTab,
        DownloadStatusTabs,
        DownloadTaskCard,
        LiveWindow,
        cachedImage,
        downloadEtaText,
        downloadFilePresent,
        downloadRowGroupOf,
        downloadStatusTabLabel,
        formatDownloadBytes,
        showDownloadDetails;
import 'package:pure_live/shared/widgets/app_dialog.dart';

DownloadRowPhase _rowPhaseOf(BiliDownloadTask task, {required bool missing}) => switch (task.phase) {
  BiliDownloadPhase.queued => DownloadRowPhase.queued,
  BiliDownloadPhase.running => DownloadRowPhase.running,
  BiliDownloadPhase.paused => DownloadRowPhase.paused,
  BiliDownloadPhase.failed => DownloadRowPhase.failed,
  BiliDownloadPhase.cancelled => DownloadRowPhase.cancelled,
  BiliDownloadPhase.done => missing ? DownloadRowPhase.missing : DownloadRowPhase.done,
};

String _statusLabel(Translations t, BiliDownloadPhase phase) => switch (phase) {
  BiliDownloadPhase.queued => t.settings.downloadStatusQueued,
  BiliDownloadPhase.running => t.settings.downloadStatusRunning,
  BiliDownloadPhase.paused => t.settings.downloadStatusPaused,
  BiliDownloadPhase.failed => t.settings.downloadStatusFailed,
  BiliDownloadPhase.cancelled => t.settings.downloadStatusCancelled,
  BiliDownloadPhase.done => t.settings.downloadStatusDone,
};

/// BiliMusic download center: status filter tabs, live search, batch pause /
/// resume / retry-failed / clear-finished / open-folder, offline playback,
/// and file-missing recheck — one flat list of rows, each carrying its own
/// facts; the per-task details live in the row's ⋯ menu.
final class BiliMusicDownloadsView extends ConsumerStatefulWidget {
  const BiliMusicDownloadsView({super.key});

  @override
  ConsumerState<BiliMusicDownloadsView> createState() => _BiliMusicDownloadsViewState();
}

final class _BiliMusicDownloadsViewState extends ConsumerState<BiliMusicDownloadsView> {
  String _query = '';
  DownloadStatusGroup _statusGroup = DownloadStatusGroup.all;
  bool _playableOnly = false;
  int _recheck = 0;

  /// The missing flags last asked of the disk, and the queue fingerprint they
  /// answer to: the disk is asked again only when a done row's file name or
  /// the folder moved, or when the viewer presses 重新检查 — a running
  /// download rebuilds this view on every tick, and each build must not walk
  /// the done list checking the disk.
  Map<String, bool> _missingCache = const {};
  String _missingFingerprint = '';
  int _missingRecheck = -1;

  double get _inset => PageLayoutScope.insetOf(context);

  Future<void> _removeTask(BiliDownloadTask task, {required bool deleteFile}) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: deleteFile ? t.settings.downloadDeleteFile : t.settings.downloadRemove,
      description: deleteFile ? t.music.downloadDeleteFileBody : t.settings.downloadRemoveBody,
      confirmLabel: deleteFile ? t.common.delete : t.settings.downloadRemove,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(biliMusicDownloadsProvider.notifier).remove(task.id, deleteFile: deleteFile);
  }

  DownloadDetails _detailsOf(
    Translations t,
    BiliDownloadTask task,
    String baseDir,
    String filePath, {
    required bool missing,
  }) {
    final playable = task.phase == BiliDownloadPhase.done && !missing;
    final facts = [
      if (task.song.up.isNotEmpty) task.song.up,
      task.song.bvid,
      biliQualityLabel(t, task.quality),
      if (task.song.durationMs > 0) biliFormatClock(task.song.durationMs),
    ];
    return DownloadDetails(
      title: task.song.displayTitle,
      part: facts.join(' · '),
      coverUrl: task.song.cover,
      status: missing
          ? '${t.settings.downloadStatusDone} · ${t.common.previewFileMissing}'
          : _statusLabel(t, task.phase),
      savePath: filePath,
      error: task.error ?? '',
      fileMissing: missing,
      onOpenFile: playable ? () => unawaited(openDownloadedPath(context, filePath)) : null,
      onOpenFolder: () => unawaited(openDownloadedPath(context, baseDir)),
      onRemove: () => unawaited(_removeTask(task, deleteFile: false)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final tasks = ref.watch(biliMusicDownloadsProvider);
    final controller = ref.read(biliMusicDownloadsProvider.notifier);
    final baseDir = '${ref.watch(appPathsProvider).music.path}${Platform.pathSeparator}bilimusic';

    // Read after the queue so a fresh download lands here too — but only when
    // that queue's done rows actually moved, not per tick; 重新检查 forces it.
    final fingerprint =
        '$baseDir|${[for (final task in tasks)
          if (task.phase == BiliDownloadPhase.done) '${task.id}:${task.filePath(baseDir)}'].join(',')}';
    if (fingerprint != _missingFingerprint || _recheck != _missingRecheck) {
      _missingFingerprint = fingerprint;
      _missingRecheck = _recheck;
      _missingCache = {
        for (final task in tasks)
          task.id: task.phase == BiliDownloadPhase.done && !downloadFilePresent(task.filePath(baseDir)),
      };
    }
    final missing = _missingCache;

    final needle = _query.trim().toLowerCase();
    final shown = [
      for (final task in tasks)
        if (_matches(task, missing[task.id] ?? false, needle)) task,
    ];
    final playableSongs = [
      for (final task in shown)
        if (task.phase == BiliDownloadPhase.done && !(missing[task.id] ?? false)) task.song,
    ];

    final working = tasks.where((task) => !task.phase.isTerminal).toList();
    final runningCount = working.length;
    final pausedCount = tasks.where((task) => task.phase == BiliDownloadPhase.paused).length;
    final failedCount = tasks.where((task) => task.phase == BiliDownloadPhase.failed).length;
    final doneCount = tasks.where((task) => task.phase == BiliDownloadPhase.done).length;
    final finishedBytes = tasks
        .where((task) => task.phase == BiliDownloadPhase.done)
        .fold<int>(0, (sum, task) => sum + (task.total > 0 ? task.total : task.received));
    final speed = working.fold<int>(0, (sum, task) => sum + task.speed);
    final filterActive = _statusGroup != DownloadStatusGroup.all || _playableOnly || _query.isNotEmpty;

    final counts = <DownloadStatusGroup, int>{
      for (final group in DownloadStatusGroup.values)
        group: group == DownloadStatusGroup.all
            ? tasks.length
            : tasks
                  .where((task) => downloadRowGroupOf(_rowPhaseOf(task, missing: missing[task.id] ?? false)) == group)
                  .length,
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final stackedFilters =
            width - 2 * _inset < LiveWindow.toolbar || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;

        final statusTabs = DownloadStatusTabs<DownloadStatusGroup>(
          value: _statusGroup,
          semanticLabel: t.settings.downloadFilterLabel,
          onChanged: (group) => setState(() => _statusGroup = group),
          tabs: [
            for (final group in DownloadStatusGroup.values)
              DownloadStatusTab(group, downloadStatusTabLabel(t, group), counts[group] ?? 0),
          ],
        );
        final playableChip = DsChip(
          label: Text(t.settings.downloadFilterPlayable),
          selected: _playableOnly,
          onChanged: (value) => setState(() => _playableOnly = value),
        );

        Widget listBody;
        if (shown.isEmpty) {
          listBody = Center(
            child: DsEmptyState(
              icon: const DsIcon(DsIcons.download),
              title: Text(filterActive ? t.music.downloadFilterEmpty : t.bilimusic.downloadsEmpty),
              description: Text(filterActive ? t.music.downloadFilterEmptyDesc : t.bilimusic.downloadsEmptyDesc),
              actions: [
                if (filterActive)
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.filter, size: 16),
                    onPressed: () => setState(() {
                      _statusGroup = DownloadStatusGroup.all;
                      _playableOnly = false;
                      _query = '';
                    }),
                    child: Text(t.settings.downloadFilterReset),
                  ),
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.folderOpen, size: 16),
                  onPressed: () => unawaited(openDownloadedPath(context, baseDir)),
                  child: Text(t.settings.downloadManagerOpenFolder),
                ),
              ],
            ),
          );
        } else {
          listBody = ListView.builder(
            // The filter is part of the slot: the status group, the
            // playable-only cut and the search word all re-slice the queue in
            // place, and a deep offset under one reading is not a position
            // under the next (the vod/huya download queues' slot rule).
            key: PageStorageKey('bili-downloads-$_statusGroup-$_playableOnly-${_query.trim().toLowerCase()}'),
            padding: EdgeInsets.only(
              left: _inset,
              right: _inset,
              bottom: DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: shown.length,
            itemBuilder: (context, i) {
              final task = shown[i];
              final isMissing = missing[task.id] ?? false;
              final phase = _rowPhaseOf(task, missing: isMissing);
              final playable = task.phase == BiliDownloadPhase.done && !isMissing;
              final moving = task.phase == BiliDownloadPhase.running || task.phase == BiliDownloadPhase.paused;
              final filePath = task.filePath(baseDir);
              final eta = task.phase == BiliDownloadPhase.running && task.total > task.received && task.speed > 0
                  ? downloadEtaText(Duration(seconds: ((task.total - task.received) / task.speed).ceil()), t)
                  : null;
              final facts = [
                if (task.song.up.isNotEmpty) task.song.up,
                biliQualityShortLabel(t, task.quality),
                if (task.song.durationMs > 0) biliFormatClock(task.song.durationMs),
              ].join(' · ');
              final caption = switch (phase) {
                // The row reads the shared sentence a failed task shows
                // everywhere else; the details pane keeps the raw line.
                DownloadRowPhase.failed =>
                  downloadFailureText(task.error).isEmpty
                      ? t.settings.downloadStatusFailed
                      : downloadFailureText(task.error),
                DownloadRowPhase.missing => t.common.previewFileMissing,
                DownloadRowPhase.done => [
                  if (task.total > 0) formatDownloadBytes(task.total) else t.settings.downloadStatusDone,
                  if (facts.isNotEmpty) facts,
                ].join(' · '),
                _ => [
                  if (!task.phase.isTerminal && task.progress != null) '${(task.progress! * 100).round()}%',
                  if (task.phase == BiliDownloadPhase.running && task.speed > 0) '${formatDownloadBytes(task.speed)}/s',
                  // The same "剩余 {time}" sentence music and hongguo caption
                  // the ETA with, not the bare duration.
                  if (eta != null) t.settings.downloadEta(time: eta),
                ].join(' · '),
              };

              return DownloadTaskCard(
                key: ValueKey(task.id),
                title: task.song.displayTitle,
                phase: phase,
                // The archive's cover thumb, so a finished part reads like the
                // song row it came from; parts without one keep the plain row.
                leading: task.song.cover.trim().isEmpty
                    ? null
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(theme.radii.control(8)),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          // The signed CDN URL expires like any other cover's:
                          // a dead answer is a quiet control tile, not an
                          // error every row paints (the song row's fallback).
                          child: DsImage(
                            image: cachedImage(task.song.cover, policy: ImageCachePolicies.videoCover),
                            width: 40,
                            height: 40,
                            fallback: ColoredBox(color: colors.control),
                          ),
                        ),
                      ),
                caption: caption,
                fraction: task.progress,
                showProgress: moving && task.progress != null,
                progressLabel: t.music.downloadProgress,
                playable: playable,
                actions: DownloadRowActions(
                  onPlay: playable
                      ? () => unawaited(biliPlaySongInContext(ref, task.song, queue: playableSongs, index: playableSongs.indexOf(task.song)))
                      : null,
                  onPause: task.phase == BiliDownloadPhase.running || task.phase == BiliDownloadPhase.queued
                      ? () => unawaited(controller.pause(task.id))
                      : null,
                  onResume: task.phase == BiliDownloadPhase.paused ? () => unawaited(controller.resume(task.id)) : null,
                  // The shared row draws a missing phase as its disabled
                  // file icon whatever lands here, so the recovery verb
                  // lives only in the menu below (the vod page's shape).
                  onRetry: task.phase == BiliDownloadPhase.failed ? () => unawaited(controller.retry(task.id)) : null,
                  onRemove: task.phase == BiliDownloadPhase.cancelled
                      ? () => unawaited(_removeTask(task, deleteFile: false))
                      : null,
                ),
                menu: DownloadRowMenuActions(
                  // The husk comes back: retry re-creates the file from the
                  // record's own facts — without it the menu's only way out
                  // is removing the row (the vod page's same verb).
                  onRedownload: isMissing ? () => unawaited(controller.retry(task.id)) : null,
                  onDetails: () => unawaited(
                    showDownloadDetails(context, _detailsOf(t, task, baseDir, filePath, missing: isMissing)),
                  ),
                  onRemove: () => unawaited(_removeTask(task, deleteFile: false)),
                  missing: isMissing,
                  onMenuCancel: !task.phase.isTerminal ? () => controller.cancel(task.id) : null,
                  onOpenFile: playable ? () => unawaited(openDownloadedPath(context, filePath)) : null,
                  onOpenFolder: playable ? () => unawaited(openDownloadedPath(context, baseDir)) : null,
                  onDeleteFile: playable ? () => unawaited(_removeTask(task, deleteFile: true)) : null,
                ),
              );
            },
          );
        }

        // The module's reading pages keep to the content width on a wide
        // window — the queue is one of them, and the room it leaves splits
        // to either side.
        return Align(
          alignment: AlignmentDirectional.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: LiveWindow.content + 2 * _inset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(_inset, DsSpace.s12, _inset, DsSpace.s8),
                  child: DownloadQueueHeader(
                    summary: [
                      t.settings.downloadSummaryMoving(total: '${tasks.length}', running: '$runningCount'),
                      if (finishedBytes > 0) formatDownloadBytes(finishedBytes),
                      if (speed > 0) t.common.downloadSpeed(speed: '${formatDownloadBytes(speed)}/s'),
                    ].join(' · '),
                    settingsLabel: t.settings.downloadSettings,
                    onSettings: () => openSettingsSectionStandalone(context, ref, SettingsSection.biliMusic),
                    searchHint: t.bilimusic.downloadsSearchHint,
                    query: _query,
                    onQuery: (value) => setState(() => _query = value),
                    actions: [
                      if (playableSongs.isNotEmpty)
                        DownloadQueueAction(
                          label: t.bilimusic.playAll,
                          icon: DsIcons.play,
                          onPressed: () => unawaited(
                            ref.read(biliMusicPlaybackProvider.notifier).playAll(playableSongs),
                          ),
                        ),
                      DownloadQueueAction(
                        label: t.settings.downloadManagerOpenFolder,
                        icon: DsIcons.folderOpen,
                        onPressed: () => unawaited(openDownloadedPath(context, baseDir)),
                      ),
                      if (runningCount > 0)
                        DownloadQueueAction(
                          label: t.settings.downloadPauseAll,
                          icon: DsIcons.pause,
                          onPressed: () => unawaited(controller.pauseAll()),
                        ),
                      if (pausedCount > 0)
                        DownloadQueueAction(
                          label: t.settings.downloadResumeAll,
                          icon: DsIcons.play,
                          onPressed: () => unawaited(controller.resumeAll()),
                        ),
                      if (failedCount > 0)
                        DownloadQueueAction(
                          label: t.settings.downloadRetryAllFailed,
                          icon: DsIcons.refresh,
                          onPressed: () => unawaited(controller.retryFailed()),
                        ),
                      if (doneCount > 0)
                        DownloadQueueAction(
                          label: t.settings.downloadClearFinished,
                          icon: DsIcons.trash2,
                          destructive: true,
                          onPressed: () => unawaited(
                            confirmClearFinished(
                              context,
                              title: t.settings.downloadClearFinished,
                              clear: controller.clearFinished,
                            ),
                          ),
                        ),
                      DownloadQueueAction(
                        label: t.settings.downloadRecheck,
                        icon: DsIcons.refresh,
                        onPressed: () => setState(() => _recheck++),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(_inset, 0, _inset, DsSpace.s8),
                  child: stackedFilters
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: DsSpace.s8,
                          children: [statusTabs, playableChip],
                        )
                      : Row(
                          spacing: DsSpace.s12,
                          children: [
                            Expanded(child: statusTabs),
                            playableChip,
                          ],
                        ),
                ),
                Expanded(child: listBody),
              ],
            ),
          ),
        );
      },
    );
  }

  bool _matches(BiliDownloadTask task, bool missing, String needle) {
    final phase = _rowPhaseOf(task, missing: missing);
    if (_statusGroup != DownloadStatusGroup.all && downloadRowGroupOf(phase) != _statusGroup) return false;
    if (_playableOnly && (task.phase != BiliDownloadPhase.done || missing)) return false;
    if (needle.isEmpty) return true;
    return task.song.displayTitle.toLowerCase().contains(needle) ||
        task.song.up.toLowerCase().contains(needle) ||
        task.song.bvid.toLowerCase().contains(needle);
  }
}
