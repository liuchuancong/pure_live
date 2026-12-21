import 'dart:async' show unawaited;
import 'dart:io' show File;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/features/settings/pages/wallpaper_download_manager.dart'
    show confirmClearFinished, downloadStampOf, openDownloadedPath;
import 'package:pure_live/features/settings/settings.dart' show SettingsSection, openSettingsSectionStandalone;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/library/downloads/music_downloads.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart' show musicQualityByScriptName;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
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
        downloadEtaText,
        downloadFilePresent,
        downloadRowGroupOf,
        downloadStatusTabLabel,
        formatDownloadBytes,
        showDownloadDetails;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// A task whose file is on disk and playable.
bool _playableTask(audio.MusicDownloadTask task) =>
    task.status == audio.MusicDownloadStatus.completed || task.status == audio.MusicDownloadStatus.skipped;

/// Whether a finished download's file is still on disk where its row says.
///
/// Only a playable task can be missing: a queued, running or paused one is
/// still writing (the engine keeps its bytes under a scratch name beside the
/// target), so a missing answer there would call a live transfer a lost file.
/// One stat per row build — never a folder scan.
bool _musicFileMissing(audio.MusicDownloadTask task) => _playableTask(task) && !downloadFilePresent(task.outputPath);

Future<void> _removeRecord(BuildContext context, WidgetRef ref, String id) async {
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
    await ref.read(musicDownloadsProvider.notifier).remove(id);
  } on Object {
    if (context.mounted) {
      // A record removal, not a file deletion: the failure names the record,
      // the same wording the vod and huya queues keep.
      showDsToast(context: context, title: t.settings.downloadRecordRemoveFailed, status: DsStatus.danger);
    }
  }
}

/// The song's own facts, as one line: who sang it, off which record, at which
/// rendition. The row card's first description line and the table's second line
/// both read this, so a song is not described two ways on one page.
String _musicFacts(Translations t, audio.MusicDownloadTask task) => [
  if ((task.request.artist ?? '').isNotEmpty) task.request.artist!,
  if ((task.request.album ?? '').isNotEmpty) task.request.album!,
  ?_qualityOf(t, task),
].join(' · ');

final class MusicDownloadsView extends ConsumerStatefulWidget {
  const MusicDownloadsView({super.key});

  @override
  ConsumerState<MusicDownloadsView> createState() => MusicDownloadsViewState();
}

/// The download page: the queue as a table with its search, its conditions and
/// its batch verbs, the files on disk played in the module's own player, and the
/// folder they land in.
///
/// A window too narrow for a table's columns keeps the row cards the page
/// already drew — a song's artwork, its progress bar and its two fact lines say
/// more there than four ellipsised cells would.
class MusicDownloadsViewState extends ConsumerState<MusicDownloadsView> {
  /// What the search box holds, matched against the song, its people and the
  /// file the engine wrote.
  String _query = '';

  /// The state tab the queue is cut to; all reads as every state.
  DownloadStatusGroup _statusGroup = DownloadStatusGroup.all;

  /// Whether a row must still name a file the disk holds.
  bool _playableOnly = false;

  /// Asks the disk again. The queue is a live store rather than a folder read,
  /// so the one thing a refresh can add here is the stat behind 文件不在了:
  /// every finished row is asked once more whether its bytes are where the row
  /// says they are.
  int _recheck = 0;

  /// The missing answers last read, and the queue shape they answer to: the
  /// disk is asked again only when a row's identity, state or path moved —
  /// the queue republishes on every progress tick, and a tick must not stat
  /// a few hundred finished rows per second.
  Map<String, bool> _missingCache = const {};
  String _missingFingerprint = '';

  /// The rows on screen: searched, cut to the ticked states, and to the files
  /// still on disk when that is ticked — in the order the store keeps them, so
  /// the table's own sort is the only thing that reorders the queue.
  List<audio.MusicDownloadTask> _visible(List<audio.MusicDownloadTask> tasks, Map<String, bool> missing) {
    final query = _query.trim().toLowerCase();
    bool isMissing(audio.MusicDownloadTask task) => missing[task.id] ?? false;
    return [
      for (final task in tasks)
        if ((_statusGroup == DownloadStatusGroup.all ||
                downloadRowGroupOf(_musicRowPhase(task.status, missing: isMissing(task))) == _statusGroup) &&
            (!_playableOnly || (_playableTask(task) && !isMissing(task))) &&
            (query.isEmpty ||
                (task.request.title ?? '').toLowerCase().contains(query) ||
                (task.request.artist ?? '').toLowerCase().contains(query) ||
                (task.request.album ?? '').toLowerCase().contains(query) ||
                musicFileNameOf(task.outputPath).toLowerCase().contains(query)))
          task,
    ];
  }

  /// Plays [task] inside the list the page is showing, in the module's own
  /// player: 上一首/下一首, the queue panel and the player page all carry the
  /// other finished downloads rather than stopping at the one tapped. A preview
  /// page of its own would be a second, weaker audio surface over the one that
  /// already owns lyrics, the spectrum and the media session.
  void _playFrom(List<audio.MusicDownloadTask> shown, audio.MusicDownloadTask task, Map<String, bool> missing) {
    final queue = [
      for (final item in shown)
        if (_playableTask(item) && !(missing[item.id] ?? false)) item,
    ];
    final index = queue.indexWhere((item) => item.id == task.id);
    if (index < 0) return;
    unawaited(
      ref.read(musicPlayerProvider.notifier).playAll([
        for (final item in queue) _previewTrack(item, local: true),
      ], index: index),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final tasks = ref.watch(musicDownloadsProvider);
    final controller = ref.read(musicDownloadsProvider.notifier);
    final directory = ref.watch(appPathsProvider).music.path;
    // One stat per row per queue shape, not one per tick: the same song answers
    // through its badge, its verb and its menu.
    final fingerprint =
        '$directory|$_recheck|${[for (final task in tasks) '${task.id}:${task.status.index}:${task.outputPath}'].join(',')}';
    if (fingerprint != _missingFingerprint) {
      _missingFingerprint = fingerprint;
      _missingCache = {for (final task in tasks) task.id: _musicFileMissing(task)};
    }
    final missing = _missingCache;
    final shown = _visible(tasks, missing);
    final working = tasks.where((task) => !task.isTerminal).toList();
    final pending = working.length;
    final playableCount = tasks.where(_playableTask).length;
    final failedCount = tasks.where((task) => task.status == audio.MusicDownloadStatus.failed).length;
    // What the queue has already put on disk, the summary's second half: a task
    // still running contributes nothing yet.
    final finishedBytes = tasks
        .where(_playableTask)
        .fold<int>(0, (sum, task) => sum + (task.bytesTotal > 0 ? task.bytesTotal : task.bytesReceived));
    // What it is pulling right now, its third half: the lanes' own total.
    final speed = working.fold<int>(0, (sum, task) => sum + task.bytesPerSecond);
    final filterActive = _statusGroup != DownloadStatusGroup.all || _playableOnly || _query.isNotEmpty;
    final counts = <DownloadStatusGroup, int>{
      for (final group in DownloadStatusGroup.values)
        group: group == DownloadStatusGroup.all
            ? tasks.length
            : tasks
                  .where(
                    (task) =>
                        downloadRowGroupOf(_musicRowPhase(task.status, missing: missing[task.id] ?? false)) == group,
                  )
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
        final playable = DsChip(
          label: Text(t.settings.downloadFilterPlayable),
          selected: _playableOnly,
          onChanged: (on) => setState(() => _playableOnly = on),
        );
        final queue = shown.isEmpty ? _empty(t, tasks, directory, filterActive) : _cards(shown, missing);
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
                      t.settings.downloadSummaryMoving(total: '${tasks.length}', running: '$pending'),
                      if (finishedBytes > 0) formatDownloadBytes(finishedBytes),
                      if (speed > 0) t.common.downloadSpeed(speed: '${formatDownloadBytes(speed)}/s'),
                    ].join(' · '),
                    settingsLabel: t.settings.downloadSettings,
                    onSettings: () => openSettingsSectionStandalone(context, ref, SettingsSection.musicDownload),
                    searchHint: t.settings.downloadSearchPlaceholder,
                    query: _query,
                    onQuery: (value) => setState(() => _query = value),
                    actions: [
                      DownloadQueueAction(
                        label: t.settings.downloadManagerOpenFolder,
                        icon: DsIcons.folderOpen,
                        onPressed: () => unawaited(openDownloadedPath(context, directory)),
                      ),
                      if (pending > 0)
                        DownloadQueueAction(
                          label: t.settings.downloadPauseAll,
                          icon: DsIcons.pause,
                          onPressed: () => unawaited(controller.pauseAll()),
                        ),
                      if (tasks.any((task) => task.isPaused))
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
                      if (playableCount > 0)
                        DownloadQueueAction(
                          label: t.settings.downloadClearFinished,
                          icon: DsIcons.trash2,
                          destructive: true,
                          onPressed: () => unawaited(
                            confirmClearFinished(
                              context,
                              title: t.settings.downloadClearFinished,
                              // This queue's clear takes every ended row — failed
                              // and cancelled included — so the promise says so
                              // instead of the finished-only default.
                              description: t.music.downloadClearEndedBody,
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
                          spacing: DsSpace.s8,
                          children: [
                            statusTabs,
                            Align(alignment: AlignmentDirectional.centerEnd, child: playable),
                          ],
                        )
                      : Row(
                          spacing: DsSpace.s8,
                          children: [
                            Expanded(child: statusTabs),
                            playable,
                          ],
                        ),
                ),
                Expanded(child: queue),
              ],
            ),
          ),
        );
      },
    );
  }

  /// The queue as the row cards: one section of songs, each with its cover,
  /// its state and its own verbs. Every row carries its facts on its own two
  /// lines — the old side facts column only repeated them while taking a
  /// third of the row's width.
  Widget _cards(List<audio.MusicDownloadTask> shown, Map<String, bool> missing) => ListView.builder(
    // The three inline filters ride the key: they re-slice the queue in place
    // without changing it, and a slice that starts at a different row must not
    // inherit the full queue's reading offset (the plaza's own slot form).
    key: PageStorageKey('music-downloads-$_statusGroup-$_playableOnly-$_query'),
    padding: EdgeInsets.only(left: _inset, right: _inset, bottom: DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
    itemCount: shown.length,
    itemBuilder: (context, index) {
      final task = shown[index];
      return _musicTaskCard(
        context,
        ref,
        task,
        missing: missing[task.id] ?? false,
        onPlay: () => _playFrom(shown, task, missing),
      );
    },
  );

  /// Where the page keeps its own margin: the head and the queue read the same
  /// number, so their left edges line up.
  double get _inset => PageLayoutScope.insetOf(context);

  /// Nothing on screen: a filtered queue still holds tasks the viewer has to
  /// un-tick to see, so the empty page says which of the two it is — the same
  /// pair the station's and the drama queue give: the line that names it, and
  /// the verb below that undoes it.
  Widget _empty(Translations t, List<audio.MusicDownloadTask> tasks, String directory, bool filterActive) => Center(
    child: DsEmptyState(
      icon: const DsIcon(DsIcons.download),
      title: Text(tasks.isEmpty ? t.settings.downloadQueueEmpty : t.music.downloadFilterEmpty),
      description: Text(tasks.isEmpty ? t.music.downloadsEmptyDescription : t.music.downloadFilterEmptyDesc),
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
          onPressed: () => unawaited(openDownloadedPath(context, directory)),
          child: Text(t.settings.downloadManagerOpenFolder),
        ),
      ],
    ),
  );
}

/// One song's row, as the shared download row draws it — the state as a badge
/// beside the song's facts, the transfer's numbers under it, the one verb its
/// state allows and the menu with the rest. The page keeps nothing of its own
/// row shape: the same card the station's and the drama's queues wear is the
/// reason their pages read as one surface.
Widget _musicTaskCard(
  BuildContext context,
  WidgetRef ref,
  audio.MusicDownloadTask task, {
  required bool missing,
  required VoidCallback onPlay,
}) {
  final t = context.t;
  final controller = ref.read(musicDownloadsProvider.notifier);
  final progress = task.progress;
  final playable = _playableTask(task) && !missing;
  final status = task.status;
  final phase = _musicRowPhase(status, missing: missing);
  final moving = status == audio.MusicDownloadStatus.running || status == audio.MusicDownloadStatus.paused;
  // The caption carries the transfer's numbers — a failed row its error — and
  // a landed song adds who sang it and off which record, the facts the table's
  // second line used to say.
  final facts = _musicFacts(t, task);
  final caption = switch (phase) {
    DownloadRowPhase.failed => task.error ?? t.settings.downloadStatusFailed,
    DownloadRowPhase.missing => t.common.previewFileMissing,
    DownloadRowPhase.done => [
      if (task.bytesTotal > 0) formatDownloadBytes(task.bytesTotal) else t.settings.downloadStatusDone,
      if (facts.isNotEmpty) facts,
    ].join(' · '),
    _ => [
      if (!task.isTerminal && progress != null) '${(progress * 100).round()}%',
      if (status == audio.MusicDownloadStatus.running && task.bytesPerSecond > 0)
        '${formatDownloadBytes(task.bytesPerSecond)}/s',
      ?_etaOf(t, task),
    ].join(' · '),
  };
  final title = task.request.title ?? musicFileNameOf(task.outputPath);
  Future<void> deleteFile() async {
    final confirmed = await showAppConfirm(
      context: context,
      title: t.settings.downloadDeleteFile,
      description: t.music.downloadDeleteFileBody,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await controller.remove(task.id, deleteFile: true);
    } on Object {
      if (context.mounted) {
        showDsToast(context: context, title: t.settings.downloadDeleteFailed, status: DsStatus.danger);
      }
    }
  }

  return DownloadTaskCard(
    key: ValueKey(task.id),
    title: title,
    phase: phase,
    // The cover the request named — before the file lands and after — so a
    // finished song reads like the queue row it came from.
    leading: (task.request.coverUrl ?? '').isEmpty
        ? null
        : MusicArtwork(track: _previewTrack(task, local: false), size: DsSize.md),
    badgeLabel: !missing && status == audio.MusicDownloadStatus.skipped ? t.music.downloadStatusSkipped : null,
    caption: caption,
    fraction: progress,
    showProgress: moving && progress != null,
    progressLabel: t.music.downloadProgress,
    playable: playable,
    actions: DownloadRowActions(
      // A waiting row holds its place in the lane — the queue's resume answers
      // only a held row, so the waiting one offers the pause that takes it out
      // of the lane.
      onPause: status == audio.MusicDownloadStatus.running || status == audio.MusicDownloadStatus.queued
          ? () => unawaited(controller.pause(task.id))
          : null,
      onResume: status == audio.MusicDownloadStatus.paused ? () => unawaited(controller.resume(task.id)) : null,
      onRetry: status == audio.MusicDownloadStatus.failed ? () => unawaited(controller.retry(task.id)) : null,
      onPlay: playable ? onPlay : null,
      onCancel: status == audio.MusicDownloadStatus.processing ? () => unawaited(controller.cancel(task.id)) : null,
      onRemove: status == audio.MusicDownloadStatus.cancelled
          ? () => unawaited(_removeRecord(context, ref, task.id))
          : null,
    ),
    menu: DownloadRowMenuActions(
      onDetails: () => unawaited(
        showDownloadDetails(
          context,
          _detailsOf(context, task, t, onRemove: () => unawaited(_removeRecord(context, ref, task.id))),
        ),
      ),
      onRemove: () => unawaited(_removeRecord(context, ref, task.id)),
      missing: missing,
      onMenuCancel: !task.isTerminal && status != audio.MusicDownloadStatus.processing
          ? () => unawaited(controller.cancel(task.id))
          : null,
      onOpenFile: playable && !missing ? () => unawaited(openDownloadedPath(context, task.outputPath)) : null,
      onOpenFolder: playable ? () => unawaited(openDownloadedPath(context, File(task.outputPath).parent.path)) : null,
      onDeleteFile: playable && !missing ? () => unawaited(deleteFile()) : null,
    ),
  );
}

DownloadDetails _detailsOf(
  BuildContext context,
  audio.MusicDownloadTask task,
  Translations t, {
  VoidCallback? onRemove,
}) {
  final request = task.request;
  final missing = _musicFileMissing(task);
  final facts = [
    if ((request.artist ?? '').isNotEmpty) request.artist!,
    if ((request.album ?? '').isNotEmpty) request.album!,
  ];
  return DownloadDetails(
    title: request.title ?? musicFileNameOf(task.outputPath),
    part: facts.join(' · '),
    coverUrl: request.coverUrl ?? '',
    status: missing ? '${t.settings.downloadStatusDone} · ${t.common.previewFileMissing}' : _statusLabel(t, task),
    savePath: task.outputPath,
    queuedAt: task.startedAt == null ? '' : downloadStampOf(task.startedAt!),
    // The task's attempt is 1-based; a first run is no retry.
    retries: (task.attempt - 1).clamp(0, 1 << 20),
    error: task.error ?? '',
    fileMissing: missing,
    onOpenFile: _playableTask(task) && !missing ? () => unawaited(openDownloadedPath(context, task.outputPath)) : null,
    onOpenFolder: () => unawaited(openDownloadedPath(context, File(task.outputPath).parent.path)),
    onRemove: onRemove,
  );
}

/// One song's state as the shared rows draw it: a finished file that wandered
/// off reads as missing.
DownloadRowPhase _musicRowPhase(audio.MusicDownloadStatus status, {required bool missing}) => switch (status) {
  audio.MusicDownloadStatus.running => DownloadRowPhase.running,
  audio.MusicDownloadStatus.queued => DownloadRowPhase.queued,
  audio.MusicDownloadStatus.paused => DownloadRowPhase.paused,
  audio.MusicDownloadStatus.processing => DownloadRowPhase.processing,
  audio.MusicDownloadStatus.failed => DownloadRowPhase.failed,
  audio.MusicDownloadStatus.cancelled => DownloadRowPhase.cancelled,
  audio.MusicDownloadStatus.completed ||
  audio.MusicDownloadStatus.skipped => missing ? DownloadRowPhase.missing : DownloadRowPhase.done,
};

/// The track a download row previews: the platform's cover and names before
/// the file exists, the file itself (path, embedded art, tags) once it does —
/// the shape the player already takes for a device file.
audio.MusicTrack _previewTrack(audio.MusicDownloadTask task, {required bool local}) {
  final request = task.request;
  final cover = request.coverUrl;
  return audio.MusicTrack(
    id: local ? task.outputPath : (request.trackId ?? task.outputPath),
    title: request.title ?? musicFileNameOf(task.outputPath),
    artist: request.artist ?? '',
    album: request.album ?? '',
    duration: request.expectedDuration,
    coverUri: cover == null || cover.isEmpty ? null : Uri.tryParse(cover),
    localPath: local ? task.outputPath : null,
    sourceId: local ? audio.MusicTrack.localSourceId : (request.sourceId ?? ''),
  );
}

/// The rendition a download asks for, in the module's own words; null when the
/// request never named one.
String? _qualityOf(Translations t, audio.MusicDownloadTask task) {
  final id = task.request.qualityId;
  if (id == null || id.isEmpty) return null;
  return musicQualityByScriptName(id)?.label(t) ?? id;
}

/// The remaining time while the engine can compute one — bytes owed over a
/// known speed; left out of the row rather than guessed.
String? _etaOf(Translations t, audio.MusicDownloadTask task) {
  if (task.status != audio.MusicDownloadStatus.running) return null;
  final left = task.remaining;
  if (left == null) return null;
  return t.settings.downloadEta(time: downloadEtaText(left, t));
}

/// One state's word. The row's caption, the table's badge and the filter panel's
/// tick list all read this, so one state is not named three ways on one page.
String _musicStatusLabel(Translations t, audio.MusicDownloadStatus status) => switch (status) {
  audio.MusicDownloadStatus.queued => t.music.downloadStatusQueued,
  audio.MusicDownloadStatus.running => t.settings.downloadStatusRunning,
  audio.MusicDownloadStatus.paused => t.settings.downloadStatusPaused,
  audio.MusicDownloadStatus.processing => t.music.downloadStatusProcessing,
  audio.MusicDownloadStatus.completed => t.settings.downloadStatusDone,
  audio.MusicDownloadStatus.skipped => t.music.downloadStatusSkipped,
  audio.MusicDownloadStatus.failed => t.settings.downloadStatusFailed,
  audio.MusicDownloadStatus.cancelled => t.settings.downloadStatusCancelled,
};

/// The task's state in words.
String _statusLabel(Translations t, audio.MusicDownloadTask task) => _musicStatusLabel(t, task.status);
