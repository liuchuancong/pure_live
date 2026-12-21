import 'dart:async' show unawaited;
import 'dart:io' show File;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:path/path.dart' as p;

import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/providers/settings/storage/storage_folder_provider.dart'
    show storageFolderOverridesProvider;
import 'package:pure_live/app/providers/settings/storage/storage_folder_provider.dart' show StorageFolder;
import 'package:pure_live/features/media_preview/media_preview_item.dart' show MediaPreviewItem;
import 'package:pure_live/features/media_preview/media_preview_page.dart' show openMediaPreview;
import 'package:pure_live/features/settings/pages/wallpaper_download_manager.dart'
    show confirmClearFinished, downloadStampOf, openDownloadedPath;
import 'package:pure_live/features/settings/settings.dart'
    show SettingsChoiceRow, SettingsConfigRow, SettingsSection, openModuleItem, openSettingsSectionStandalone;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/vod/downloads/vod_downloads.dart';
import 'package:pure_live/modules/vod/settings/vod_settings.dart' show VodQualityChoice;
import 'package:pure_live/modules/vod/vod.dart' show VodStatePane;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart'
    show
        CoverFallback,
        DownloadDetails,
        DownloadGroupHead,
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
        NavigationItem,
        cachedImage,
        downloadEtaText,
        downloadFilePresent,
        downloadRowGroupOf,
        downloadStatusTabLabel,
        formatDownloadBytes,
        inlineFilterProvider,
        showDownloadDetails;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/inline_filter_bar.dart' show InlineFilterBar;

/// Whether a finished part's file is still on disk where its row says.
///
/// Only a `done` row can be missing: a queued, paused or failed part has no
/// finished file to look for — its bytes are in the `.part` beside the target,
/// and the row is a transfer to carry on, not a file to open. Answering this
/// once per row build (one stat, never a folder scan) is what lets the queue
/// say 文件不在了 instead of offering an 打开文件 that fails.
bool _vodFileMissing(VodDownloadItem task) =>
    task.phase == VodDownloadPhase.done && !downloadFilePresent(task.filePath);

/// Takes one part's record out of the queue; the file, if it is there, stays.
///
/// Reached from the row menu and from the wide workspace's facts column, so a
/// row that only names a file the viewer moved can be cleared from wherever it
/// was noticed. The queue's remove is never silent, because 移除 reads twice —
/// as "off this list" and as "gone" — and only the second would cost bytes.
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
  // The tap can land after the dialog's host is gone (the list rebuilt
  // under it); a dead context must not reach the page's store callback.
  if (!confirmed || !context.mounted) return;
  try {
    await ref.read(vodDownloadsProvider.notifier).remove(id);
  } on Object {
    if (context.mounted) {
      showDsToast(context: context, title: t.settings.downloadRecordRemoveFailed, status: DsStatus.danger);
    }
  }
}

/// Opens the app's own preview on [task], with the queue's other finished parts
/// beside it and the danmaku the download wrote next to the video.
///
/// The row card's play button, its table twin and its menu all come through
/// here, so the run a part joins is one list rather than three that drift.
Future<void> _openVodPreview(BuildContext context, WidgetRef ref, VodDownloadItem task) async {
  final t = context.t;
  final items = _vodPreviewItems(ref.read(vodDownloadsProvider), t);
  final index = items.indexWhere((item) => item.id == task.id);
  if (index < 0) {
    showDsToast(context: context, title: t.vod.previewUnavailable, status: DsStatus.warning);
    return;
  }
  await openMediaPreview(
    context,
    title: t.vod.previewTitle,
    items: items,
    initialIndex: index,
    // A file deleted from the player leaves the row pointing at nothing: the
    // task goes with it (its bytes are already off disk), so the queue cannot
    // offer a part that will only fail to open.
    onDeleted: (item) async {
      try {
        await ref.read(vodDownloadsProvider.notifier).remove(item.id);
      } on Object {
        if (context.mounted) {
          showDsToast(context: context, title: t.settings.downloadRecordRemoveFailed, status: DsStatus.danger);
        }
      }
    },
  );
}

/// The one phase a part speaks, as every manager's row says it: the queue's
/// own phases read onto the shared download row's table — a finished part
/// whose file is gone reads as the missing state, not as done.
DownloadRowPhase _vodRowPhase(VodDownloadPhase phase, {required bool missing}) => switch (phase) {
  VodDownloadPhase.running => DownloadRowPhase.running,
  VodDownloadPhase.queued => DownloadRowPhase.queued,
  VodDownloadPhase.paused => DownloadRowPhase.paused,
  VodDownloadPhase.failed => DownloadRowPhase.failed,
  VodDownloadPhase.done => missing ? DownloadRowPhase.missing : DownloadRowPhase.done,
};

/// The task's cover as the row leads with: the 16:9 thumb the request
/// named. The cover address is a signed CDN one like every other cover's,
/// so a dead answer is the quiet title tile, not an error painted per row.
final class _VodTaskThumb extends StatelessWidget {
  const _VodTaskThumb({required this.cover, required this.title});

  /// The cover address the queue kept.
  final String cover;

  /// The name the fallback tile reads.
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    // The thumb keeps its 16:9 tile at the design size and grows with the
    // viewer's text, so a large-text row's facts beside it keep their air
    // instead of squeezing against a fixed figure.
    final scaler = AdaptiveLayoutScope.textScalerOf(context);
    final double width = math.max(96, scaler.scale(96));
    final double height = math.max(54, scaler.scale(54));
    return ClipRRect(
      borderRadius: BorderRadius.circular(theme.radii.control(8)),
      child: SizedBox(
        width: width,
        height: height,
        child: DsImage(
          image: cachedImage(cover, policy: ImageCachePolicies.videoCover),
          width: width,
          height: height,
          semanticLabel: title,
          fallback: CoverFallback(title: title, padding: const EdgeInsets.all(DsSpace.s4)),
        ),
      ),
    );
  }
}

/// One part's row, as the shared download row draws it — the state as a badge
/// beside the rendition it plays at, the facts under it, the one verb its
/// phase allows and the menu with the rest. Every manager's queue wears this
/// one shape, which is what makes the app's download pages read as one
/// surface; what the station adds is only its part/preview reading.
Widget _vodTaskCard(
  BuildContext context,
  WidgetRef ref,
  VodDownloadItem task, {
  required bool inBlock,
  required bool missing,
}) {
  final t = context.t;
  final controller = ref.read(vodDownloadsProvider.notifier);
  final total = task.total;
  final fraction = total > 0 ? (task.received / total).clamp(0.0, 1.0) : null;
  final retryLimit = ref.watch(vodDownloadRetryProvider);
  final retryDelay = ref.watch(vodDownloadRetryDelayProvider);
  final retryPending = controller.hasPendingRetry(task.id);
  // The row states the same facts the details do, built by the same function
  // — including the wait before a pending automatic retry.
  final caption = _detailsOf(
    context,
    task,
    t,
    missing: missing,
    retryLimit: retryLimit,
    retryDelay: retryDelay,
    retryPending: retryPending,
  ).status;
  final phase = _vodRowPhase(task.phase, missing: missing);
  final moving = task.phase == VodDownloadPhase.running || task.phase == VodDownloadPhase.paused;
  // The row previews the title it downloaded: its own cover where the task
  // kept one, the part it is, and the rendition asked for. Inside a block the
  // archive's name and its cover belong to the header above it, so the row
  // says only which part it is.
  final preview = task.part.isEmpty ? task.title : '${task.title} · ${task.part}';
  final part = task.part.isEmpty ? 'P${task.index}' : 'P${task.index} ${task.part}';
  final quality = VodQualityChoice.values.where((choice) => choice.qn == task.qn).firstOrNull;
  final qualityLabel = quality?.label(t);
  final captionText = qualityLabel == null ? caption : '$caption · $qualityLabel';
  Future<void> deleteFile() async {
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
      await controller.remove(task.id, deleteFile: true);
    } on Object {
      if (context.mounted) {
        showDsToast(context: context, title: t.settings.downloadDeleteFailed, status: DsStatus.danger);
      }
    }
  }

  return DownloadTaskCard(
    key: ValueKey(task.id),
    title: inBlock ? part : preview,
    phase: phase,
    // The part's own cover leads the standalone row, so a finished file
    // reads like the queue row it came from (the music rows' rule). Inside
    // a block the archive's cover belongs to the header above it, and the
    // row stays words-only.
    leading: inBlock || task.cover.isEmpty ? null : _VodTaskThumb(cover: task.cover, title: preview),
    caption: captionText,
    fraction: fraction,
    // The bar says motion: a paused row over a chunked body (no total, so
    // no fraction) keeps its received bytes but shows no bar — a sweeping
    // one would read as still downloading. Every other moving row keeps
    // its bar (determinate when the total is known); settled rows keep none.
    showProgress: moving && (fraction != null || (task.received > 0 && task.phase == VodDownloadPhase.running)),
    progressLabel: task.fileName,
    playable: task.phase == VodDownloadPhase.done && !missing,
    actions: DownloadRowActions(
      onPause: task.phase == VodDownloadPhase.running || task.phase == VodDownloadPhase.queued
          ? () => unawaited(controller.pause(task.id))
          : null,
      onResume: task.phase == VodDownloadPhase.paused ? () => unawaited(controller.resume(task.id)) : null,
      onRetry: task.phase == VodDownloadPhase.failed ? () => unawaited(controller.resume(task.id)) : null,
      onPlay: task.phase == VodDownloadPhase.done && !missing
          ? () => unawaited(_openVodPreview(context, ref, task))
          : null,
    ),
    menu: DownloadRowMenuActions(
      onDetails: () => unawaited(
        showDownloadDetails(
          context,
          _detailsOf(
            context,
            task,
            t,
            missing: missing,
            retryLimit: retryLimit,
            retryDelay: retryDelay,
            retryPending: retryPending,
            onRemove: () => unawaited(_removeRecord(context, ref, task.id)),
          ),
        ),
      ),
      onRemove: () => unawaited(_removeRecord(context, ref, task.id)),
      missing: missing,
      // The husk comes back: the queue re-uses the record's own facts and
      // either finds the file where it landed or builds it again.
      onRedownload: missing
          ? () => unawaited(
              ref
                  .read(vodDownloadsProvider.notifier)
                  .download(
                    cid: task.cid,
                    title: task.title,
                    part: task.part,
                    index: task.index,
                    parts: task.parts,
                    qn: task.qn,
                    bvid: task.bvid,
                    epId: task.epId,
                    cover: task.cover,
                  )
                  .then((result) {
                    if (!context.mounted) return;
                    switch (result.outcome) {
                      case VodDownloadEnqueue.queued:
                        showDsToast(context: context, title: t.settings.downloadQueuedNotice, status: DsStatus.success);
                      case VodDownloadEnqueue.duplicate:
                        showDsToast(context: context, title: t.player.downloadDuplicate);
                      case VodDownloadEnqueue.failed:
                        showDsToast(
                          context: context,
                          title: t.settings.downloadStatusFailed,
                          description: downloadFailureText(result.error),
                          status: DsStatus.danger,
                        );
                    }
                  }),
            )
          : null,
      onOpenFile: task.phase == VodDownloadPhase.done && !missing
          ? () => unawaited(openDownloadedPath(context, task.filePath))
          : null,
      onOpenFolder: task.phase == VodDownloadPhase.done
          ? () => unawaited(openDownloadedPath(context, File(task.filePath).parent.path))
          : null,
      onDeleteFile: task.phase == VodDownloadPhase.done && !missing ? () => unawaited(deleteFile()) : null,
    ),
  );
}

/// 下载管理 — the station's download settings under Settings → 视频.
///
/// The pane carries the lanes, the download quality, the danmaku sidecar
/// toggle and the folder the files land in, then one line that says how much
/// the queue holds and opens the station's own 下载管理 page ([VodDownloadsPage])
/// for the rest. It used to draw the whole queue here too, which made one
/// thing two entrances: the settings half could not carry the speed, the group
/// verbs or the table, so the same tasks read differently depending on which
/// door the viewer came through.
final class VodDownloadsPane extends ConsumerStatefulWidget {
  /// The pane shown under Settings → Videos → 下载.
  const VodDownloadsPane({super.key});

  @override
  ConsumerState<VodDownloadsPane> createState() => _VodDownloadsPaneState();
}

final class _VodDownloadsPaneState extends ConsumerState<VodDownloadsPane> {
  /// File presence by task identity and queue shape — the page's own rule:
  /// progress ticks republish the queue, but only a state or path change
  /// needs another disk stat, and this pane rebuilds on every tick too.
  Map<String, bool> _missingCache = const {};
  String _missingFingerprint = '';

  bool _fileMissing(VodDownloadItem task) => task.phase == VodDownloadPhase.done && (_missingCache[task.id] ?? false);

  Future<void> _pickDirectory(BuildContext context) async {
    final t = context.t;
    try {
      final selected = (await FilePicker.pickDirectory(dialogTitle: t.settings.downloadDirectory))?.toFilePath();
      // The pane can be gone while the system picker was up (its section
      // closed, the page left): the write belongs to a living tree.
      if (!context.mounted) return;
      if (selected == null || selected.trim().isEmpty) return;
      final saved = await ref.read(storageFolderOverridesProvider.notifier).set(StorageFolder.videos, selected);
      if (!context.mounted) return;
      showDsToast(
        context: context,
        title: saved ? t.settings.downloadDirectoryUpdated : t.settings.downloadDirectoryFailed,
        status: saved ? DsStatus.success : DsStatus.danger,
      );
    } on Object {
      if (context.mounted) {
        showDsToast(context: context, title: t.settings.downloadDirectoryFailed, status: DsStatus.danger);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final tasks = ref.watch(vodDownloadsProvider);
    final lanes = ref.watch(vodDownloadSettingsProvider);
    final quality = ref.watch(vodDownloadQualityProvider);
    final retry = ref.watch(vodDownloadRetryProvider);
    final retryDelay = ref.watch(vodDownloadRetryDelayProvider);
    final danmaku = ref.watch(vodDownloadDanmakuProvider);
    final directory = ref.watch(appPathsProvider).videos.path;
    final active = tasks
        .where((task) => task.phase == VodDownloadPhase.queued || task.phase == VodDownloadPhase.running)
        .length;
    final fingerprint =
        '$directory|${[for (final task in tasks) '${task.id}:${task.phase.index}:${task.filePath}'].join(',')}';
    if (fingerprint != _missingFingerprint) {
      _missingFingerprint = fingerprint;
      _missingCache = {for (final task in tasks) task.id: _vodFileMissing(task)};
    }
    // What the queue has already put on disk — the line's second half, so the
    // pane says how much there is and not only how many rows.
    final finishedBytes = tasks
        .where((task) => task.phase == VodDownloadPhase.done && !_fileMissing(task))
        .fold<int>(0, (sum, task) => sum + (task.total > 0 ? task.total : task.received));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          header: Text(t.settings.downloadSettings),
          children: [
            SettingsChoiceRow<int>(
              leading: const DsIcon(DsIcons.download),
              title: t.settings.downloadMaxConcurrent,
              description: t.settings.downloadMaxConcurrentDesc,
              value: lanes,
              options: [for (var count = 1; count <= 5; count++) DsSelectOption(value: count, label: '$count')],
              onChanged: (value) => ref.read(vodDownloadSettingsProvider.notifier).select(value),
            ),
            SettingsChoiceRow<int>(
              leading: const DsIcon(DsIcons.refreshCw),
              title: t.common.downloadRetried,
              description: t.common.downloadRetryDesc,
              value: retry,
              options: [
                for (final count in VodDownloadRetryController.choices)
                  DsSelectOption(
                    value: count,
                    label: count == 0 ? t.common.downloadRetryOff : t.common.downloadRetriedTimes(count: count),
                  ),
              ],
              onChanged: (value) => ref.read(vodDownloadRetryProvider.notifier).select(value),
            ),
            SettingsChoiceRow<int>(
              leading: const DsIcon(DsIcons.timer),
              title: t.common.downloadRetryDelay,
              description: t.common.downloadRetryDelayDesc,
              value: retryDelay,
              options: [
                // 秒数符号与「REC」「fps」同类：行业通用单位，不入翻译。
                for (final seconds in VodDownloadRetryDelayController.choices)
                  DsSelectOption(value: seconds, label: '${seconds}s'),
              ],
              // A row without a retry to wait between stays visible, greyed:
              // a missing row reads as a missing feature.
              onChanged: retry == 0 ? null : (value) => ref.read(vodDownloadRetryDelayProvider.notifier).select(value),
            ),
            SettingsChoiceRow<VodQualityChoice>(
              leading: const DsIcon(DsIcons.gauge),
              title: t.player.downloadQuality,
              description: t.player.downloadQualityDesc,
              value: quality,
              options: [
                for (final choice in VodQualityChoice.values) DsSelectOption(value: choice, label: choice.label(t)),
              ],
              onChanged: (value) => ref.read(vodDownloadQualityProvider.notifier).select(value),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.captions),
              title: t.player.downloadDanmaku,
              description: t.player.downloadDanmakuDesc,
              control: DsSwitch(
                value: danmaku,
                semanticLabel: t.player.downloadDanmaku,
                onChanged: (value) => ref.read(vodDownloadDanmakuProvider.notifier).set(value: value),
              ),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.folderOpen),
              title: Text(t.settings.downloadDirectory),
              description: Text(directory, maxLines: 2, overflow: TextOverflow.ellipsis),
              showChevron: true,
              onPressed: () => unawaited(_pickDirectory(context)),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.rotateCcw),
              title: Text(t.settings.downloadDirectoryDefault),
              description: Text(t.settings.downloadDirectoryDefaultDesc),
              onPressed: () => unawaited(ref.read(storageFolderOverridesProvider.notifier).reset(StorageFolder.videos)),
            ),
          ],
        ),
        // The queue itself is one row and one tap away, on the station's own
        // 下载管理 page: this pane drew the same tasks a second time, with a
        // weaker summary (no speed, no group verbs) and no room for the table,
        // so the same thing had two entrances that did not agree. Settings keeps
        // the choices and the way out; the list lives in one place.
        DsListSection(
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.download),
              title: Text(t.settings.downloadManagerTitle),
              description: Text(
                [
                  t.settings.downloadTaskCount(count: tasks.length, active: active),
                  if (finishedBytes > 0) formatDownloadBytes(finishedBytes),
                  directory,
                ].join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              showChevron: true,
              onPressed: () => openModuleItem(context, ref, NavigationItem.vodDownloads),
            ),
          ],
        ),
      ],
    );
  }
}

/// The remaining time the caption carries when it can be computed at all:
/// a known speed and bytes still owed — otherwise the fact is left out
/// rather than guessed.
String? _etaOf(Translations t, {required int speed, required int total, required int received}) {
  if (speed <= 0 || received >= total) return null;
  return t.settings.downloadEta(time: downloadEtaText(Duration(seconds: (total - received) ~/ speed), t));
}

/// The station's download manager as its own page: the queue as one shelf of
/// row cards at every width — a part's cover and its progress bar say more
/// than four ellipsised cells would — with its search, its states and its
/// batch verbs, the finished parts opened in the app's own preview, and the
/// folder they land in.
final class VodDownloadsPage extends ConsumerStatefulWidget {
  /// The download manager, opening on the whole queue.
  const VodDownloadsPage({super.key});

  @override
  ConsumerState<VodDownloadsPage> createState() => _VodDownloadsPageState();
}

final class _VodDownloadsPageState extends ConsumerState<VodDownloadsPage> {
  /// What the search box holds, matched against the archive, its part and the
  /// file the queue wrote.
  String _query = '';
  final TextEditingController _searchController = TextEditingController();

  /// The state tab the queue is cut to; all reads as every state.
  DownloadStatusGroup _statusGroup = DownloadStatusGroup.all;

  /// Whether a row must still name a file the disk holds.
  bool _playableOnly = false;

  /// Asks the disk again when the viewer explicitly rechecks the queue.
  int _recheck = 0;

  /// File presence by task identity and queue shape. Progress ticks republish
  /// the queue, but only a state or path change needs another disk stat.
  Map<String, bool> _missingCache = const {};
  String _missingFingerprint = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    ref.read(inlineFilterProvider(NavigationItem.vodDownloads).notifier).clear();
    _searchController.clear();
    setState(() {
      _query = '';
      _statusGroup = DownloadStatusGroup.all;
      _playableOnly = false;
    });
  }

  /// The rows on screen: searched, cut to the ticked phases, and to the files
  /// still on disk when that is ticked — in the order the store keeps them, so
  /// the table's own sort is the only thing that reorders a queue.
  List<VodDownloadItem> _visible(List<VodDownloadItem> tasks, Map<String, bool> missing) {
    final query = _query.trim().toLowerCase();
    bool isMissing(VodDownloadItem task) => missing[task.id] ?? false;
    // The toolbar's word narrows the queue in place, beside the page's own
    // search box.
    final inlineWord = ref.watch(inlineFilterProvider(NavigationItem.vodDownloads));
    final inline = inlineWord?.trim().toLowerCase();
    return [
      for (final task in tasks)
        if ((_statusGroup == DownloadStatusGroup.all ||
                downloadRowGroupOf(_vodRowPhase(task.phase, missing: isMissing(task))) == _statusGroup) &&
            (!_playableOnly || (task.phase == VodDownloadPhase.done && !isMissing(task))) &&
            (query.isEmpty ||
                task.title.toLowerCase().contains(query) ||
                task.part.toLowerCase().contains(query) ||
                task.fileName.toLowerCase().contains(query)) &&
            (inline == null ||
                inline.isEmpty ||
                task.title.toLowerCase().contains(inline) ||
                task.part.toLowerCase().contains(inline) ||
                task.fileName.toLowerCase().contains(inline)))
          task,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final tasks = ref.watch(vodDownloadsProvider);
    final controller = ref.read(vodDownloadsProvider.notifier);
    final directory = ref.watch(appPathsProvider).videos.path;
    final inlineWord = ref.watch(inlineFilterProvider(NavigationItem.vodDownloads));
    final fingerprint =
        '$directory|$_recheck|${[for (final task in tasks) '${task.id}:${task.phase.index}:${task.filePath}'].join(',')}';
    if (fingerprint != _missingFingerprint) {
      _missingFingerprint = fingerprint;
      _missingCache = {for (final task in tasks) task.id: _vodFileMissing(task)};
    }
    final missing = _missingCache;
    final shown = _visible(tasks, missing);
    final moving = tasks
        .where((task) => task.phase == VodDownloadPhase.queued || task.phase == VodDownloadPhase.running)
        .length;
    final stopped = tasks.any((task) => task.phase == VodDownloadPhase.paused || task.phase == VodDownloadPhase.failed);
    final finished = tasks.where((task) => task.phase == VodDownloadPhase.done).toList();
    // What the queue has already put on disk, the summary's second half.
    final finishedBytes = finished
        .where((task) => missing[task.id] != true)
        .fold<int>(0, (sum, task) => sum + (task.total > 0 ? task.total : task.received));
    // What it is pulling right now, its third half: the lanes' own total, so a
    // running row's speed is not asked of every row to be read once.
    final speed = tasks.fold<int>(0, (sum, task) => sum + task.speed);
    final filterActive =
        _query.trim().isNotEmpty ||
        (inlineWord?.trim().isNotEmpty ?? false) ||
        _statusGroup != DownloadStatusGroup.all ||
        _playableOnly;
    final counts = <DownloadStatusGroup, int>{
      for (final group in DownloadStatusGroup.values)
        group: group == DownloadStatusGroup.all
            ? tasks.length
            : tasks
                  .where(
                    (task) => downloadRowGroupOf(_vodRowPhase(task.phase, missing: missing[task.id] ?? false)) == group,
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
        // One shelf at every width — the queue reads as cards, the way the
        // recording centre's task list does; a table of columns is the one
        // form this page never grew back.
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
                if (inlineWord != null)
                  Padding(
                    padding: const EdgeInsets.only(top: DsSpace.s12),
                    child: InlineFilterBar(
                      word: inlineWord,
                      onClear: () => ref.read(inlineFilterProvider(NavigationItem.vodDownloads).notifier).clear(),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(_inset, DsSpace.s12, _inset, DsSpace.s8),
                  child: DownloadQueueHeader(
                    summary: [
                      t.settings.downloadTaskCount(count: tasks.length, active: moving),
                      if (finishedBytes > 0) formatDownloadBytes(finishedBytes),
                      if (speed > 0) t.common.downloadSpeed(speed: '${formatDownloadBytes(speed)}/s'),
                    ].join(' · '),
                    searchHint: t.settings.downloadSearchPlaceholder,
                    query: _query,
                    searchController: _searchController,
                    onQuery: (value) => setState(() => _query = value),
                    actions: [
                      DownloadQueueAction(
                        label: t.settings.downloadManagerOpenFolder,
                        icon: DsIcons.folderOpen,
                        onPressed: () => unawaited(openDownloadedPath(context, directory)),
                      ),
                      if (moving > 0)
                        DownloadQueueAction(
                          label: t.settings.downloadPauseAll,
                          icon: DsIcons.pause,
                          onPressed: () => unawaited(controller.pauseAll()),
                        ),
                      if (stopped)
                        DownloadQueueAction(
                          label: t.settings.downloadResumeAll,
                          icon: DsIcons.play,
                          onPressed: () => unawaited(controller.resumeAll()),
                        ),
                      if (finished.isNotEmpty)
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
                      // The recheck re-stats the done rows' files: a queue with
                      // none has nothing to answer for, and a verb the queue
                      // cannot answer is left out rather than greyed.
                      if (finished.isNotEmpty)
                        DownloadQueueAction(
                          label: t.settings.downloadRecheck,
                          icon: DsIcons.refresh,
                          // The recheck invalidates the cached file-presence answers;
                          // progress ticks keep using the same queue shape. The word
                          // after it says the run happened: a recheck that flips no
                          // row must not read as a button that does nothing.
                          onPressed: () {
                            setState(() => _recheck++);
                            showDsToast(
                              context: context,
                              title: t.settings.downloadRecheckDone,
                              status: DsStatus.success,
                            );
                          },
                        ),
                    ],
                    settingsLabel: t.settings.downloadSettings,
                    onSettings: () => openSettingsSectionStandalone(context, ref, SettingsSection.vodDownload),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(_inset, 0, _inset, DsSpace.s8),
                  child: stackedFilters
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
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

  /// The queue as the row cards: one block per archive, its head carrying the
  /// verbs for the parts it holds.
  Widget _cards(List<VodDownloadItem> shown, Map<String, bool> missing) => ListView(
    // The sibling download pages file their scroll under a key (the music
    // and hongguo queues' rule); this one was the only keyless body. The
    // filter is part of the slot: status group, playable-only, the search
    // word and the toolbar's word all re-slice the queue in place, and a
    // deep offset under one reading is not a position under the next (the
    // search results' slot rule; the recorder tasks' table carries its own
    // filter inputs for the same reason).
    key: PageStorageKey(
      'vod-downloads-$_statusGroup-$_playableOnly-${_query.trim().toLowerCase()}-'
      '${(ref.watch(inlineFilterProvider(NavigationItem.vodDownloads)) ?? '').trim().toLowerCase()}',
    ),
    padding: EdgeInsets.only(left: _inset, right: _inset, bottom: DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
    children: _vodQueueBlocks(
      shown,
      rowOf: (task, {required inBlock}) =>
          _vodTaskCard(context, ref, task, inBlock: inBlock, missing: missing[task.id] ?? false),
    ),
  );

  /// Where the page keeps its own margin: the head and the queue read the same
  /// number, so their left edges line up.
  double get _inset => PageLayoutScope.insetOf(context);

  /// Nothing on screen: what the queue holds in total answers better than an
  /// empty table would, because a filtered-out task is still a task the viewer
  /// has to un-tick to see — and the un-ticking is offered here rather than
  /// left for the filter panel, the way the music queue's empty page does it.
  Widget _empty(Translations t, List<VodDownloadItem> tasks, String directory, bool filterActive) => VodStatePane(
    child: DsEmptyState(
      icon: const DsIcon(DsIcons.download),
      title: Text(tasks.isEmpty ? t.vod.downloadEmpty : t.settings.downloadFilterEmpty),
      description: Text(tasks.isEmpty ? t.vod.downloadEmptyDesc : t.vod.downloadFilterEmptyDesc),
      actions: [
        if (filterActive)
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.filter, size: 14),
            onPressed: _clearFilters,
            child: Text(t.settings.downloadFilterReset),
          ),
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          leading: const DsIcon(DsIcons.folderOpen, size: 14),
          onPressed: () => unawaited(openDownloadedPath(context, directory)),
          child: Text(t.settings.downloadManagerOpenFolder),
        ),
      ],
    ),
  );
}

/// The preview page's list for the station's queue: every part that finished,
/// in the queue's own order. A part whose file was cleaned out of the folder
/// stays in the list — the page greys it and says the file is gone, which is
/// what a viewer who just deleted it needs to hear — while a part that never
/// finished has nothing to show and stays out.
List<MediaPreviewItem> _vodPreviewItems(List<VodDownloadItem> tasks, Translations t) {
  final items = <MediaPreviewItem>[];
  for (final task in tasks) {
    if (task.phase != VodDownloadPhase.done) continue;
    final quality = VodQualityChoice.values.where((choice) => choice.qn == task.qn).firstOrNull;
    items.add(
      MediaPreviewItem(
        id: task.id,
        title: task.part.isEmpty ? task.title : '${task.title} · ${task.part}',
        path: task.filePath,
        subtitle: [
          if (quality != null) quality.label(t),
          if (task.total > 0) formatDownloadBytes(task.total),
          downloadStampOf(DateTime.fromMillisecondsSinceEpoch(task.stamp)),
        ].join(' · '),
        cover: task.cover,
        // The list groups by the show this part belongs to, so thirty episodes
        // of two series read as two blocks with their own folder action rather
        // than as one numbered run the viewer has to count by hand.
        groupPath: p.dirname(task.filePath),
        groupLabel: task.title,
      ),
    );
  }
  return items;
}

/// One archive's block of the queue: its name, its cover where the queue kept
/// one, how many parts it has, and the parts this list holds of it.
final class _VodDownloadGroup {
  _VodDownloadGroup({required this.title, required this.cover, required this.parts, required this.tasks});

  /// The archive's title, written once for the block.
  final String title;

  /// The archive's cover; the first task in the block that carries one.
  String cover;

  /// How many parts the archive lists.
  final int parts;

  /// The parts, in the queue's own order.
  final List<VodDownloadItem> tasks;
}

/// The queue read by archive: one block per title, in the order the list first
/// names one, the parts inside a block kept as the list has them. A viewer who
/// queued a whole multi-P upload got one row per part, each repeating the same
/// archive title and pasting the same cover thirty times — the file's part is
/// what differs between them, so that is what the row says.
List<_VodDownloadGroup> _vodDownloadGroups(Iterable<VodDownloadItem> tasks) {
  final order = <String>[];
  final blocks = <String, _VodDownloadGroup>{};
  for (final task in tasks) {
    // The episode's own id groups a cinema queue: two shows sharing a name
    // (remakes, series) must stay two blocks — the block's 移除 speaks for
    // every task under it.
    final key = task.bvid.isNotEmpty ? 'bvid:${task.bvid}' : 'pgc:${task.epId}';
    final block = blocks[key];
    if (block == null) {
      blocks[key] = _VodDownloadGroup(title: task.title, cover: task.cover, parts: task.parts, tasks: [task]);
      order.add(key);
    } else {
      block.tasks.add(task);
      // A task queued before the queue kept covers still names its archive;
      // the first picture the block holds is the block's.
      if (block.cover.isEmpty) block.cover = task.cover;
    }
  }
  return [for (final key in order) blocks[key]!];
}

/// The line over one archive's parts: its cover where the queue has one, its
/// name once for the block, how many parts the archive runs to, and the verbs
/// that act on the whole block. A ten-part upload whose every action sits on
/// the row is ten taps, and a queue that counts tasks for the whole list and
/// for none of its blocks is a flat list wearing group headers.
final class _VodArchiveHead extends ConsumerWidget {
  const _VodArchiveHead({required this.group});

  /// The block being introduced.
  final _VodDownloadGroup group;

  /// Runs [verb] over every id it was handed. The store writes per task, so
  /// the ids go one after another rather than all at once — and one id's
  /// failure (a part file the system would not remove) must not strand the
  /// rest: the ids after it still get their turn, and the count comes back
  /// so the caller can say how much went wrong instead of reading the batch
  /// as one.
  Future<int> _apply(
    WidgetRef ref,
    List<String> ids,
    Future<void> Function(VodDownloadsController controller, String id) verb,
  ) async {
    final controller = ref.read(vodDownloadsProvider.notifier);
    var failed = 0;
    for (final id in ids) {
      try {
        await verb(controller, id);
      } on Object {
        failed++;
      }
    }
    return failed;
  }

  /// The painted snapshot's phases: this reads the group's tasks the block
  /// was built with, so a task that changed phase after paint is counted by
  /// its painted state. Harmless for the verbs — every controller verb
  /// re-checks the row's phase before acting — and the counts are captions,
  /// not gates.
  ({List<String> pausable, List<String> resumable}) _phases() => (
    pausable: [
      for (final task in group.tasks)
        if (task.phase == VodDownloadPhase.running || task.phase == VodDownloadPhase.queued) task.id,
    ],
    resumable: [
      for (final task in group.tasks)
        if (task.phase == VodDownloadPhase.paused || task.phase == VodDownloadPhase.failed) task.id,
    ],
  );

  Future<void> _removeBlock(BuildContext context, WidgetRef ref, Translations t) async {
    final ids = [for (final task in group.tasks) task.id];
    final confirmed = await showAppConfirm(
      context: context,
      title: t.settings.downloadRemove,
      // Which upload, and how many of its parts: the row's own body says 这条
      // 记录, and a block would be answering for ten of them.
      description:
          '${group.title} · ${t.settings.downloadTaskCount(count: ids.length, active: _phases().pausable.length)}',
      confirmLabel: t.settings.downloadRemove,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    // The tap can land after the dialog's host is gone (the queue rebuilt
    // under it); a dead context must not reach the page's store.
    if (!confirmed || !context.mounted) return;
    final failed = await _apply(ref, ids, (controller, id) => controller.remove(id));
    if (failed == 0) return;
    if (context.mounted) {
      showDsToast(
        context: context,
        // A batch where some rows landed is a different answer from a batch
        // where none did: the partial line says which, the all-failed line
        // keeps its own word.
        title: failed == ids.length
            ? t.settings.downloadRecordRemoveFailed
            : t.settings.downloadRecordRemovePartial(removed: ids.length - failed, failed: failed),
        status: DsStatus.danger,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final phases = _phases();
    // The head's cover tile grows with the viewer's text the way the task
    // thumb does.
    final scaler = AdaptiveLayoutScope.textScalerOf(context);
    final double coverWidth = math.max(72, scaler.scale(72));
    final double coverHeight = math.max(40, scaler.scale(40));
    // The row is the shared block head; the page keeps only the verbs and
    // the archive's own reading of how much it holds.
    return DownloadGroupHead(
      title: group.title,
      countLine: '${t.vod.parts} · ${group.parts}',
      menuSemanticLabel: '${group.title} · ${t.common.more}',
      // The archive's own cover, wide enough to actually read — a 28 px
      // square names no film. A dead CDN answer is the quiet control tile,
      // not an error painted per head (the song row's fallback).
      cover: group.cover.isEmpty
          ? null
          : ClipRRect(
              borderRadius: BorderRadius.circular(theme.radii.control(8)),
              child: SizedBox(
                width: coverWidth,
                height: coverHeight,
                child: DsImage(
                  image: cachedImage(group.cover, policy: ImageCachePolicies.videoCover),
                  width: coverWidth,
                  height: coverHeight,
                  semanticLabel: group.title,
                  fallback: ColoredBox(color: colors.control),
                ),
              ),
            ),
      menuItems: [
        if (phases.pausable.isNotEmpty)
          DsMenuItem(
            leading: const DsIcon(DsIcons.pause),
            label: Text(t.settings.downloadPause),
            onPressed: () => unawaited(_apply(ref, phases.pausable, (controller, id) => controller.pause(id))),
          ),
        if (phases.resumable.isNotEmpty)
          DsMenuItem(
            leading: const DsIcon(DsIcons.play),
            label: Text(t.settings.downloadResume),
            onPressed: () => unawaited(_apply(ref, phases.resumable, (controller, id) => controller.resume(id))),
          ),
        if (phases.pausable.isNotEmpty || phases.resumable.isNotEmpty) const DsMenuDivider(),
        DsMenuItem(
          leading: const DsIcon(DsIcons.trash2),
          label: Text(t.settings.downloadRemove),
          destructive: true,
          onPressed: () => unawaited(_removeBlock(context, ref, t)),
        ),
      ],
    );
  }
}

/// The queue as blocks of the same archive: an archive whose several parts are
/// all here gets one head and its parts under it; a task standing alone keeps
/// the row it already was, because a layer naming one file names nothing.
/// [rowOf] builds the row so a page can hand its own selection through.
List<Widget> _vodQueueBlocks(
  List<VodDownloadItem> tasks, {
  required Widget Function(VodDownloadItem task, {required bool inBlock}) rowOf,
}) {
  final blocks = <Widget>[];
  for (final group in _vodDownloadGroups(tasks)) {
    final grouped = group.tasks.length > 1;
    if (grouped) blocks.add(_VodArchiveHead(group: group));
    blocks.add(
      Padding(
        padding: const EdgeInsets.only(bottom: DsSpace.s8),
        child: DsListSection(children: [for (final task in group.tasks) rowOf(task, inBlock: grouped)]),
      ),
    );
  }
  return blocks;
}

/// The facts the right column, the 详情 sheet and the row's own caption show
/// for [task] — one construction, so the three cannot drift. [retryLimit] and
/// [retryDelay] let a failed row say when the queue will come back for it
/// instead of leaving the wait silent.
DownloadDetails _detailsOf(
  BuildContext context,
  VodDownloadItem task,
  Translations t, {
  required bool missing,
  int retryLimit = 0,
  int retryDelay = 0,
  bool retryPending = false,
  VoidCallback? onRemove,
}) {
  final total = task.total;
  // A failed row says what went wrong and, when the queue still owes it an
  // automatic retry, how long the wait is.
  final failedLine = downloadFailureText(task.error);
  final failedBase = failedLine.isEmpty
      ? t.settings.downloadStatusFailed
      : '${t.settings.downloadStatusFailed} · $failedLine';
  final retryWait = retryPending && retryLimit > 0
      ? ' · ${t.common.downloadRetryPending(delay: retryDelay, left: (retryLimit - task.attempts).clamp(0, 1 << 20))}'
      : '';
  final caption = switch (task.phase) {
    VodDownloadPhase.queued => t.settings.downloadStatusQueued,
    VodDownloadPhase.running when total > 0 => [
      t.settings.downloadPercent(percent: '${task.received * 100 ~/ total}'),
      '${formatDownloadBytes(task.speed)}/s',
      '${formatDownloadBytes(task.received)} / ${formatDownloadBytes(total)}',
      ?_etaOf(t, speed: task.speed, total: total, received: task.received),
    ].join(' · '),
    VodDownloadPhase.running => t.settings.downloadPercentUnknown,
    VodDownloadPhase.paused when total > 0 =>
      '${t.settings.downloadStatusPaused} · ${task.received * 100 ~/ total}% · ${formatDownloadBytes(task.received)} / ${formatDownloadBytes(total)}',
    VodDownloadPhase.paused => t.settings.downloadStatusPaused,
    VodDownloadPhase.failed => '$failedBase$retryWait',
    // A finished row whose file the viewer moved or deleted says so here: the
    // record is true of the transfer, not of the disk, and the queue must not
    // go on offering 打开文件 over a path that answers nothing.
    VodDownloadPhase.done =>
      '${missing ? t.common.previewFileMissing : t.settings.downloadStatusDone} · '
          '${formatDownloadBytes(total > 0 ? total : task.received)}'
          ' · ${downloadStampOf(DateTime.fromMillisecondsSinceEpoch(task.stamp))}',
  };
  return DownloadDetails(
    title: task.title,
    part: task.part,
    coverUrl: task.cover,
    status: caption,
    savePath: task.filePath,
    queuedAt: downloadStampOf(DateTime.fromMillisecondsSinceEpoch(task.stamp)),
    retries: task.attempts,
    error: task.error ?? '',
    fileMissing: missing,
    onOpenFile: task.phase == VodDownloadPhase.done && !missing
        ? () => unawaited(openDownloadedPath(context, task.filePath))
        : null,
    onOpenFolder: () => unawaited(openDownloadedPath(context, File(task.filePath).parent.path)),
    onRemove: onRemove,
  );
}
