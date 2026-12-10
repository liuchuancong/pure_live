import 'dart:async' show unawaited;
import 'dart:io' show File;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/features/settings/pages/wallpaper_download_manager.dart'
    show downloadStampOf, openDownloadedPath;
import 'package:pure_live/features/settings/surface/settings_navigation.dart' show openModuleItem;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/huya/downloads/huya_downloads.dart';
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart'
    show
        DownloadDetails,
        DownloadRowActions,
        DownloadRowMenuActions,
        DownloadRowPhase,
        DownloadTaskCard,
        NavigationItem,
        formatDownloadBytes;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;
import 'package:pure_live/shared/widgets/download_details.dart' show showDownloadDetails;

/// 虎牙下载 — the station's downloads under Settings.
///
/// Settings keeps the count, the folder and the way out: the queue itself
/// lives on the station's own 下载管理 page, where the rows wear their verbs
/// and the batch acts. The player page's own progress pill reaches the same
/// tasks; this pane is the door to the manager.
final class HuyaDownloadsPane extends ConsumerWidget {
  /// The pane shown under Settings.
  const HuyaDownloadsPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final tasks = ref.watch(huyaDownloadsProvider);
    final directory = ref.watch(appPathsProvider).videos.path;
    final moving = tasks
        .where((task) => task.phase == HuyaDownloadPhase.running || task.phase == HuyaDownloadPhase.queued)
        .length;
    final finishedBytes = tasks.fold<int>(
      0,
      // A chunked answer's task keeps the -1 sentinel for its unknown total;
      // the row caption guards it, so the sum does too.
      (sum, task) => sum + (task.phase == HuyaDownloadPhase.done && task.total > 0 ? task.total : 0),
    );
    // The queue is one row and one tap away, on the station's own 下载管理
    // page: this pane drew the same videos a second time, with a weaker
    // summary and no batch verbs, so the same tasks read differently depending
    // on which door the viewer came through. Settings keeps the choices, the
    // count and the way out.
    return DsListSection(
      header: Text(t.settings.huyaDownloadTitle),
      children: [
        DsListRow(
          leading: const DsIcon(DsIcons.download),
          title: Text(t.settings.downloadManagerTitle),
          description: Text(
            [
              t.settings.downloadTaskCount(count: tasks.length, active: moving),
              if (finishedBytes > 0) formatDownloadBytes(finishedBytes),
              directory,
            ].join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          showChevron: true,
          onPressed: () => openModuleItem(context, ref, NavigationItem.huyaDownloads),
        ),
        DsListRow(
          leading: const DsIcon(DsIcons.folderOpen),
          title: Text(t.settings.downloadDirectory),
          description: Text(directory, maxLines: 2, overflow: TextOverflow.ellipsis),
          showChevron: true,
          onPressed: () => unawaited(openDownloadedPath(context, directory)),
        ),
      ],
    );
  }
}

Future<void> _removeRecord(BuildContext context, WidgetRef ref, String videoId) async {
  final t = context.t;
  final confirmed = await showAppConfirm(
    context: context,
    title: t.settings.downloadRemove,
    description: t.settings.downloadRemoveBody,
    confirmLabel: t.settings.downloadRemove,
    cancelLabel: t.common.cancel,
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  try {
    await ref.read(huyaDownloadsProvider.notifier).remove(videoId);
  } on Object {
    if (context.mounted) {
      showDsToast(context: context, title: t.settings.downloadRecordRemoveFailed, status: DsStatus.danger);
    }
  }
}

Future<void> _deleteFile(BuildContext context, WidgetRef ref, HuyaDownloadItem task) async {
  final t = context.t;
  final confirmed = await showAppConfirm(
    context: context,
    title: t.settings.downloadDeleteFile,
    description: t.settings.downloadDeleteFileBody,
    confirmLabel: t.common.delete,
    cancelLabel: t.common.cancel,
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  try {
    await ref.read(huyaDownloadsProvider.notifier).remove(task.videoId, deleteFile: true);
  } on Object {
    if (context.mounted) {
      showDsToast(context: context, title: t.settings.downloadDeleteFailed, status: DsStatus.danger);
    }
  }
}

/// Whether a finished video's file is still on disk where its row says: one
/// stat per row, never a folder walk.
bool huyaFileMissing(HuyaDownloadItem task) =>
    task.phase == HuyaDownloadPhase.done && !File(task.filePath).existsSync();

/// One video's state as the shared rows draw it: a finished file that wandered
/// off reads as missing.
DownloadRowPhase huyaRowPhaseOf(HuyaDownloadPhase phase, {required bool missing}) => switch (phase) {
  HuyaDownloadPhase.running => DownloadRowPhase.running,
  HuyaDownloadPhase.queued => DownloadRowPhase.queued,
  HuyaDownloadPhase.paused => DownloadRowPhase.paused,
  HuyaDownloadPhase.failed => DownloadRowPhase.failed,
  HuyaDownloadPhase.done => missing ? DownloadRowPhase.missing : DownloadRowPhase.done,
};

String huyaDownloadError(Translations t, String? error) {
  // The queue's stable codes read as sentences; rows kept from sessions
  // before the codes rode a FormatException carry the class prefix, so the
  // match is a containment rather than an equality.
  final line = error ?? '';
  if (line.contains(kHuyaHlsDownloadUnsupported)) return t.room.replayDownloadUnsupported;
  if (line.contains(kHuyaNoDownloadQuality)) return t.huya.downloadNoQuality;
  final text = downloadFailureText(line);
  return text.isEmpty ? t.settings.downloadStatusFailed : text;
}

/// One video's row, as the shared download row draws it — the state as a
/// badge, the transfer's facts under it, the phase's verb and the menu with
/// the rest, the same shape every manager's queue wears.
Widget huyaTaskCard(BuildContext context, WidgetRef ref, HuyaDownloadItem task, {required bool missing}) {
  final t = context.t;
  final notifier = ref.read(huyaDownloadsProvider.notifier);
  final fraction = task.progress;
  final moving = task.phase == HuyaDownloadPhase.running || task.phase == HuyaDownloadPhase.queued;
  final phase = huyaRowPhaseOf(task.phase, missing: missing);
  // The badge carries the state; the caption carries the transfer's facts —
  // a failed row its error — so one fact is said once.
  final caption = switch (phase) {
    DownloadRowPhase.running => [
      if (fraction != null) '${(fraction * 100).round()}%',
      if (task.speed > 0) t.common.downloadSpeed(speed: '${formatDownloadBytes(task.speed)}/s'),
    ].join(' · '),
    DownloadRowPhase.done => task.total > 0 ? formatDownloadBytes(task.total) : t.settings.downloadStatusDone,
    DownloadRowPhase.failed => huyaDownloadError(t, task.error),
    // A husked row's byte count reads as a healthy size; the missing word
    // is what the badge says, said again where the eye lands first.
    DownloadRowPhase.missing => t.common.previewFileMissing,
    _ => task.received > 0 ? formatDownloadBytes(task.received) : '',
  };
  return DownloadTaskCard(
    key: ValueKey(task.videoId),
    title: task.title,
    phase: phase,
    caption: caption,
    fraction: fraction,
    showProgress: moving && (fraction != null || task.received > 0),
    progressLabel: task.fileName,
    // No `playable` here: with no onPlay the done row's verb would render
    // a disabled play button; the system open below is the row's verb.
    actions: DownloadRowActions(
      onPause: task.phase == HuyaDownloadPhase.running || task.phase == HuyaDownloadPhase.queued
          ? () => unawaited(notifier.pause(task.videoId))
          : null,
      onResume: task.phase == HuyaDownloadPhase.paused ? () => unawaited(notifier.resume(task.videoId)) : null,
      onRetry: task.phase == HuyaDownloadPhase.failed ? () => unawaited(notifier.resume(task.videoId)) : null,
      onOpenFile: task.phase == HuyaDownloadPhase.done && !missing
          ? () => unawaited(openDownloadedPath(context, task.filePath))
          : null,
    ),
    menu: DownloadRowMenuActions(
      onDetails: () => unawaited(showDownloadDetails(context, huyaDetailsOf(context, ref, task, missing: missing))),
      onRemove: () => unawaited(_removeRecord(context, ref, task.videoId)),
      missing: missing,
      // The husk comes back: the queue re-uses the record's own facts and
      // either finds the file where it landed or builds it again. The ask's
      // answer is spoken — a source that now only serves HLS, or a quality
      // that vanished, must not read as a tap that did nothing (the vod
      // manager's own three-way answer, plus this station's HLS verdict).
      onRedownload: missing
          ? () => unawaited(
              notifier
                  .download(videoId: task.videoId, title: task.title, qualityId: task.qualityId, cover: task.cover)
                  .then((result) {
                    if (!context.mounted) return;
                    switch (result.outcome) {
                      case HuyaDownloadEnqueue.queued:
                        showDsToast(context: context, title: t.settings.downloadQueuedNotice, status: DsStatus.success);
                      case HuyaDownloadEnqueue.duplicate:
                        showDsToast(context: context, title: t.player.downloadDuplicate);
                      case HuyaDownloadEnqueue.unsupported:
                        showDsToast(context: context, title: t.room.replayDownloadUnsupported, status: DsStatus.danger);
                      case HuyaDownloadEnqueue.failed:
                        showDsToast(
                          context: context,
                          title: t.settings.downloadStatusFailed,
                          description: huyaDownloadError(t, result.error),
                          status: DsStatus.danger,
                        );
                    }
                  }),
            )
          : null,
      onOpenFile: task.phase == HuyaDownloadPhase.done && !missing
          ? () => unawaited(openDownloadedPath(context, task.filePath))
          : null,
      onOpenFolder: task.phase == HuyaDownloadPhase.done
          ? () => unawaited(openDownloadedPath(context, File(task.filePath).parent.path))
          : null,
      onDeleteFile: task.phase == HuyaDownloadPhase.done && !missing
          ? () => unawaited(_deleteFile(context, ref, task))
          : null,
    ),
  );
}

/// The facts the details sheet shows for one video.
DownloadDetails huyaDetailsOf(BuildContext context, WidgetRef ref, HuyaDownloadItem task, {required bool missing}) {
  final t = context.t;
  return DownloadDetails(
    title: task.title,
    coverUrl: task.cover,
    status: switch (task.phase) {
      HuyaDownloadPhase.queued => t.settings.downloadStatusQueued,
      HuyaDownloadPhase.running =>
        task.progress == null
            ? t.settings.downloadPercentUnknown
            : t.settings.downloadPercent(percent: '${(task.progress! * 100).round()}'),
      HuyaDownloadPhase.paused => t.settings.downloadStatusPaused,
      HuyaDownloadPhase.failed => huyaDownloadError(t, task.error),
      HuyaDownloadPhase.done => missing ? t.common.previewFileMissing : t.settings.downloadStatusDone,
    },
    savePath: task.filePath,
    queuedAt: downloadStampOf(DateTime.fromMillisecondsSinceEpoch(task.stamp)),
    // Only a task that failed has an error to say: the fallback caption is
    // the failed row's words, and handing it to a healthy task would draw
    // the sheet's failure alert over a queue that did nothing wrong.
    error: task.error == null ? '' : huyaDownloadError(t, task.error),
    fileMissing: missing,
    // The sheet carries the row's own verbs: a done download's facts panel
    // opens the file and its folder the way the row's menu does (the vod
    // manager's details mapping passes the same pair).
    onOpenFile: task.phase == HuyaDownloadPhase.done && !missing
        ? () => unawaited(openDownloadedPath(context, task.filePath))
        : null,
    onOpenFolder: () => unawaited(openDownloadedPath(context, File(task.filePath).parent.path)),
    onRemove: () => unawaited(_removeRecord(context, ref, task.videoId)),
  );
}
