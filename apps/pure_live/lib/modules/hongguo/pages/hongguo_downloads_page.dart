import 'dart:async' show unawaited;
import 'dart:io' show File;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:pure_live/app/app.dart' show selectedNavItemProvider;
import 'package:pure_live/app/navigation/shell_navigation.dart' show openModuleLanding;
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/providers/navigation/navigation/navigation_providers.dart';
import 'package:pure_live/app/providers/settings/storage/storage_folder_provider.dart'
    show storageFolderOverridesProvider;
import 'package:pure_live/app/providers/settings/storage/storage_folder_provider.dart' show StorageFolder;
import 'package:pure_live/features/media_preview/media_preview_item.dart' show MediaPreviewItem;
import 'package:pure_live/features/media_preview/media_preview_page.dart' show openMediaPreview;
import 'package:pure_live/features/settings/pages/wallpaper_download_manager.dart'
    show confirmClearFinished, downloadStampOf, openDownloadedPath;
import 'package:pure_live/features/settings/surface/settings_navigation.dart' show openModuleItem, openSettingsChild;
import 'package:pure_live/features/settings/surface/settings_sections.dart' show SettingsSection;
import 'package:pure_live/features/settings/surface/settings_widgets.dart' show SettingsChoiceRow, SettingsConfigRow;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/hongguo/covers/hongguo_covers.dart' show HongguoCoverCache, hongguoCoverImage;
import 'package:pure_live/modules/hongguo/downloads/hongguo_downloads.dart';
import 'package:pure_live/modules/hongguo/settings/hongguo_settings.dart' show HongguoQualityChoice;
import 'package:pure_live/modules/hongguo/widgets/hongguo_widgets.dart' show HongguoTvKeyScope;
import 'package:pure_live/shared/enums/app_module.dart' show AppModule;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/network/failure_text.dart' show downloadFailureText;
import 'package:pure_live/shared/shared.dart'
    show
        DownloadDetails,
        DownloadQueueAction,
        DownloadQueueHeader,
        DownloadRowPhase,
        DownloadStatusGroup,
        DownloadStatusTab,
        DownloadStatusTabs,
        LiveWindow,
        NavigationItem,
        downloadEtaText,
        downloadFilePresent,
        downloadRowGroupOf,
        downloadStatusTabLabel,
        formatDownloadBytes;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

/// Whether a finished episode's file is still on disk where its row says.
///
/// Only a `done` row can be missing: a queued, paused or failed episode keeps
/// its bytes in the `.part` beside the target and renames into place only when
/// the transfer ends, so marking such a row 文件不在了 would say the opposite
/// of the truth. One stat per row build, never a folder scan.
bool _hongguoFileMissing(HongguoDownloadItem task) =>
    task.phase == HongguoDownloadPhase.done && !downloadFilePresent(task.filePath);

/// Takes one episode's record out of the queue; the file, if it is there, stays.
///
/// The row menu and the wide workspace's facts column both reach it, so a row
/// that only names a file the viewer moved can be cleared from wherever the
/// absence was noticed.
Future<void> _removeRecord(BuildContext context, ProviderContainer container, String id) async {
  final t = context.t;
  final confirmed = await showAppConfirm(
    context: context,
    title: t.settings.downloadRemove,
    description: t.settings.downloadRemoveBody,
    confirmLabel: t.settings.downloadRemove,
    cancelLabel: t.common.cancel,
    destructive: true,
  );
  if (!confirmed) return;
  try {
    await container.read(hongguoDownloadsProvider.notifier).remove(id);
  } on Object {
    // The record failed to leave the queue — the file itself was never
    // touched, so the plain delete-file wording would say the opposite.
    if (context.mounted) {
      showDsToast(context: context, title: t.settings.downloadRecordRemoveFailed, status: DsStatus.danger);
    }
  }
}

String _downloadGroupKey(HongguoDownloadItem task) => task.seriesId.isEmpty ? task.title : task.seriesId;

/// Cover path for the local preview's string-only `cover` slot: HEIC covers
/// run through the exact `HongguoCoverCache` conversion behind
/// `hongguoCoverImage` and pass the resulting local PNG file path (which the
/// preview page draws via `FileImage`), never a raw HEIC URL.
Future<String> _previewCoverPath(String url) async {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return '';
  if (!HongguoCoverCache.isHeic(trimmed)) return trimmed;
  final png = await HongguoCoverCache.instance.pngFor(trimmed);
  return png?.path ?? '';
}

/// Builds the playable episodes of `focus`'s drama group, sorted by episode
/// `index` ascending (never queue insertion order 10 -> 1), with only tasks
/// whose file actually exists on disk.
List<HongguoDownloadItem> _playableGroupTasks(List<HongguoDownloadItem> tasks, String groupKey) {
  final rows = [
    for (final task in tasks)
      if (_downloadGroupKey(task) == groupKey &&
          task.phase == HongguoDownloadPhase.done &&
          downloadFilePresent(task.filePath))
        task,
  ]..sort((a, b) => a.index.compareTo(b.index));
  return rows;
}

/// Opens the app's preview on [task] with its drama's playable episodes in
/// ascending episode order beside it, converting HEIC posters ahead.
Future<void> _openHongguoPreview(
  BuildContext context,
  ProviderContainer container,
  HongguoDownloadItem task,
) async {
  final t = context.t;
  final groupRows = _playableGroupTasks(container.read(hongguoDownloadsProvider), _downloadGroupKey(task));
  final items = <MediaPreviewItem>[];
  for (final row in groupRows) {
    items.add(
      MediaPreviewItem(
        id: row.id,
        title: row.part.isEmpty ? row.title : '${row.title} · ${row.part}',
        path: row.filePath,
        subtitle: [
          row.qualityLabel,
          if (row.total > 0) formatDownloadBytes(row.total),
          downloadStampOf(DateTime.fromMillisecondsSinceEpoch(row.stamp)),
        ].join(' · '),
        cover: await _previewCoverPath(row.cover),
        groupPath: p.dirname(row.filePath),
        groupLabel: row.title,
      ),
    );
  }
  if (!context.mounted) return;
  final index = items.indexWhere((item) => item.id == task.id);
  if (index < 0 || items.isEmpty) {
    showDsToast(context: context, title: t.hongguo.previewUnavailable, status: DsStatus.warning);
    return;
  }
  await openMediaPreview(
    context,
    title: t.hongguo.previewTitle,
    items: items,
    initialIndex: index,
    onDeleted: (item) async {
      try {
        await container.read(hongguoDownloadsProvider.notifier).remove(item.id);
      } on Object {
        if (context.mounted) {
          showDsToast(context: context, title: t.settings.downloadRecordRemoveFailed, status: DsStatus.danger);
        }
      }
    },
  );
}

/// The episode a row names: the platform's own 第N集, with the title the site
/// gave that episode beside it when it differs from the number — the queue
/// stores the generated label when the site named nothing. The card's title
/// reads this, so one episode has one spelling.
String _hongguoEpisodeLabel(Translations t, HongguoDownloadItem task) {
  final label = t.hongguo.episodeLabel(index: task.index);
  return task.part.isEmpty || task.part == label ? label : '$label · ${task.part}';
}

/// One episode's state as the shared rows draw it: a finished file that
/// wandered off reads as missing.
DownloadRowPhase _hongguoRowPhase(HongguoDownloadPhase phase, {required bool missing}) => switch (phase) {
  HongguoDownloadPhase.running => DownloadRowPhase.running,
  HongguoDownloadPhase.queued => DownloadRowPhase.queued,
  HongguoDownloadPhase.paused => DownloadRowPhase.paused,
  HongguoDownloadPhase.failed => DownloadRowPhase.failed,
  HongguoDownloadPhase.done => missing ? DownloadRowPhase.missing : DownloadRowPhase.done,
};

/// The state tab's word — the shared status words, with 全部 at its head.

final class HongguoDownloadsPane extends ConsumerStatefulWidget {
  /// The pane shown under Settings → 红果短剧 → 下载.
  const HongguoDownloadsPane({super.key});

  @override
  ConsumerState<HongguoDownloadsPane> createState() => _HongguoDownloadsPaneState();
}

final class _HongguoDownloadsPaneState extends ConsumerState<HongguoDownloadsPane> {
  /// The merge's own progress, or null while nothing is moving. The row has to
  /// say which file it is on and offer a way to stop, so the run needs a place
  /// to live that outlives one build.
  ({int done, int total, String name})? _merging;

  bool _mergeCancelRequested = false;

  /// The stranded rows last read, and the queue fingerprint they answer to:
  /// the disk is asked again only when a done row's file name or the folder
  /// moved — a running download rebuilds this pane on every tick, and each
  /// build must not walk the done list checking the disk.
  List<HongguoDownloadItem> _strandedCache = const [];
  String _strandedFingerprint = '';

  Future<void> _pickDirectory(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    try {
      final selected = (await FilePicker.pickDirectory(dialogTitle: t.settings.downloadDirectory))?.toFilePath();
      if (selected == null || selected.trim().isEmpty) return;
      // The system dialog can outlive this pane; a closed pane's ref is gone.
      if (!context.mounted) return;
      final saved = await ref.read(storageFolderOverridesProvider.notifier).set(StorageFolder.shortDramas, selected);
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

  /// Brings the episodes the old shared folder still holds into this one.
  ///
  /// The controller renames on one volume and, across volumes, copies, measures
  /// and only then lets go of the source; this only says how many landed and
  /// which did not, and stops between files when asked. A row that did not move
  /// keeps naming where its file is, so an unfinished merge is a place to come
  /// back to rather than a list of dead paths.
  Future<void> _mergeStranded(List<HongguoDownloadItem> stranded) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.settings.downloadMergeTitle,
      description: t.settings.downloadMergeBody(count: stranded.length),
      confirmLabel: t.settings.downloadMerge,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _merging = (done: 0, total: stranded.length, name: '');
      _mergeCancelRequested = false;
    });
    final ({int moved, int failed})? result;
    try {
      result = await ref
          .read(hongguoDownloadsProvider.notifier)
          .mergeStranded(
            stranded,
            onProgress: (done, total, name) {
              if (mounted) setState(() => _merging = (done: done, total: total, name: name));
            },
            cancelled: () => _mergeCancelRequested,
          );
    } on Object {
      // The walk never started (the destination folder itself could not be
      // created), so nothing moved and every row still names its file.
      if (mounted) setState(() => _merging = null);
      if (!mounted) return;
      showDsToast(context: context, title: t.settings.downloadMergeFailed, status: DsStatus.danger);
      return;
    }
    if (mounted) setState(() => _merging = null);
    if (!mounted) return;
    showDsToast(
      context: context,
      title: result.failed == 0
          ? t.settings.downloadMergeDone(count: result.moved)
          : t.settings.downloadMergePartial(moved: result.moved, failed: result.failed),
      status: result.failed == 0 ? DsStatus.success : DsStatus.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final tasks = ref.watch(hongguoDownloadsProvider);
    final lanes = ref.watch(hongguoDownloadSettingsProvider);
    final quality = ref.watch(hongguoDownloadQualityProvider);
    final retry = ref.watch(hongguoDownloadRetryProvider);
    final retryDelay = ref.watch(hongguoDownloadRetryDelayProvider);
    final directory = ref.watch(appPathsProvider).shortDramas.path;
    // What the shared 视频 folder still holds from before dramas got a folder
    // of their own; read after the queue so a new download lands here too —
    // but only when that queue's done rows actually moved, not per tick.
    final fingerprint =
        '$directory|${[for (final task in tasks)
          if (task.phase == HongguoDownloadPhase.done) '${task.id}:${task.filePath}'].join(',')}';
    if (fingerprint != _strandedFingerprint) {
      _strandedFingerprint = fingerprint;
      _strandedCache = ref.read(hongguoDownloadsProvider.notifier).stranded();
    }
    final stranded = _strandedCache;
    final merging = _merging;
    final active = tasks
        .where((task) => task.phase == HongguoDownloadPhase.queued || task.phase == HongguoDownloadPhase.running)
        .length;
    // The bytes already on disk, the counter's second half.
    final finishedBytes = tasks
        .where((task) => task.phase == HongguoDownloadPhase.done)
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
              onChanged: (value) => ref.read(hongguoDownloadSettingsProvider.notifier).select(value),
            ),
            SettingsChoiceRow<int>(
              leading: const DsIcon(DsIcons.refreshCw),
              title: t.common.downloadRetried,
              description: t.common.downloadRetryDesc,
              value: retry,
              options: [
                for (final count in HongguoDownloadRetryController.choices)
                  DsSelectOption(
                    value: count,
                    label: count == 0 ? t.common.downloadRetryOff : t.common.downloadRetriedTimes(count: count),
                  ),
              ],
              onChanged: (value) => ref.read(hongguoDownloadRetryProvider.notifier).select(value),
            ),
            SettingsChoiceRow<int>(
              leading: const DsIcon(DsIcons.timer),
              title: t.common.downloadRetryDelay,
              description: t.common.downloadRetryDelayDesc,
              value: retryDelay,
              options: [
                for (final seconds in HongguoDownloadRetryDelayController.choices)
                  DsSelectOption(value: seconds, label: '${seconds}s'),
              ],
              // A row without a retry to wait between stays visible, greyed:
              // a missing row reads as a missing feature.
              onChanged: retry == 0
                  ? null
                  : (value) => ref.read(hongguoDownloadRetryDelayProvider.notifier).select(value),
            ),
            SettingsChoiceRow<HongguoQualityChoice>(
              leading: const DsIcon(DsIcons.gauge),
              title: t.hongguo.downloadQuality,
              description: t.hongguo.downloadQualityDesc,
              value: quality,
              options: [
                for (final choice in HongguoQualityChoice.values) DsSelectOption(value: choice, label: choice.label(t)),
              ],
              onChanged: (value) => ref.read(hongguoDownloadQualityProvider.notifier).select(value),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.folderOpen),
              title: Text(t.settings.downloadDirectory),
              description: Text(directory, maxLines: 2, overflow: TextOverflow.ellipsis),
              showChevron: true,
              onPressed: () => unawaited(_pickDirectory(context, ref)),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.rotateCcw),
              title: Text(t.settings.downloadDirectoryDefault),
              description: Text(t.settings.downloadDirectoryDefaultDesc),
              // The row scrolls away from its own description; the toast is
              // how the reset says it landed, the way the picker above does.
              onPressed: () => unawaited(() async {
                await ref.read(storageFolderOverridesProvider.notifier).reset(StorageFolder.shortDramas);
                if (!context.mounted) return;
                showDsToast(context: context, title: t.settings.downloadDirectoryResetDone, status: DsStatus.success);
              }()),
            ),
            // Only a queue that actually holds files elsewhere gets this line:
            // a verb with no object has no place to be pressed, and a greyed
            // one would only say louder that nothing is there.
            if (stranded.isNotEmpty || merging != null)
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.merge),
                title: t.settings.downloadMerge,
                description: merging == null
                    ? t.settings.downloadMergeDesc(count: stranded.length)
                    : t.settings.downloadMergeRunning(done: merging.done + 1, total: merging.total, name: merging.name),
                control: DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  // Running, the same line's one verb turns into the way out;
                  // idle with nothing to move, the row is not drawn at all.
                  onPressed: merging == null
                      ? () => unawaited(_mergeStranded(stranded))
                      : () => setState(() => _mergeCancelRequested = true),
                  child: Text(merging == null ? t.settings.downloadMerge : t.common.cancel),
                ),
              ),
          ],
        ),
        // The queue is one row and one tap away, on the station's own 下载管理
        // page: this pane drew the same episodes a second time, with a weaker
        // summary and no table, so the same tasks read differently depending on
        // which door the viewer came through. Settings keeps the choices, the
        // count and the way out.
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
              onPressed: () => openModuleItem(context, ref, NavigationItem.hongguoDownloads),
            ),
          ],
        ),
      ],
    );
  }
}

/// The remaining time the caption carries when it can be computed at all:
/// a known speed and bytes still owed — otherwise the fact is left out
/// rather than guessed. The spelling is the app's one download eta, so
/// every manager's queue reads the same.
String? _etaOf(Translations t, {required int speed, required int total, required int received}) {
  if (speed <= 0 || received >= total) return null;
  return t.settings.downloadEta(time: downloadEtaText(Duration(seconds: (total - received) ~/ speed), t));
}

/// The station's download manager as its own page: the queue as row cards
/// grouped by their drama, with its search, its states and its batch verbs,
/// the finished episodes opened in the app's own preview, and the folder they
/// land in.
final class HongguoDownloadsPage extends ConsumerStatefulWidget {
  /// The download manager, opening on the whole queue.
  const HongguoDownloadsPage({super.key});

  @override
  ConsumerState<HongguoDownloadsPage> createState() => _HongguoDownloadsPageState();
}

final class _HongguoDownloadsPageState extends ConsumerState<HongguoDownloadsPage> {
  /// What the search box holds, matched against the drama, the episode and the
  /// file the queue wrote.
  String _query = '';

  /// The state tab the queue is cut to; all reads as every state.
  DownloadStatusGroup _statusGroup = DownloadStatusGroup.all;

  /// Whether a row must still name a file the disk holds.
  bool _playableOnly = false;

  /// The missing answers of the done shelf, keyed by row, read only when
  /// the done shelf itself changed — the fingerprint gate above the read.
  String _missingFingerprint = '';
  Map<String, bool> _missingCache = const {};
  final Set<String> _collapsedGroups = {};

  /// The rows on screen: searched, cut to the ticked phases, and to the files
  /// still on disk when that is ticked — in the order the store keeps them, so
  /// the store's own order is the only thing that reorders a queue. The
  /// missing answers come from the read's own one pass, not a stat per cell.
  List<HongguoDownloadItem> _visible(List<HongguoDownloadItem> tasks, Map<String, bool> missingAll) {
    final query = _query.trim().toLowerCase();
    return [
      for (final task in tasks)
        if ((_statusGroup == DownloadStatusGroup.all ||
                downloadRowGroupOf(_hongguoRowPhase(task.phase, missing: missingAll[task.id] ?? false)) ==
                    _statusGroup) &&
            (!_playableOnly || (task.phase == HongguoDownloadPhase.done && !(missingAll[task.id] ?? false))) &&
            (query.isEmpty ||
                task.title.toLowerCase().contains(query) ||
                task.part.toLowerCase().contains(query) ||
                task.fileName.toLowerCase().contains(query)))
          task,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final tasks = ref.watch(hongguoDownloadsProvider);
    final controller = ref.read(hongguoDownloadsProvider.notifier);
    final directory = ref.watch(appPathsProvider).shortDramas.path;
    // One stat per row per change of the done shelf, not per row per tick:
    // a running download republishes every 250ms, and the pane's stranded
    // read above gates on the same fingerprint for the same reason. A done
    // row that re-downloads, moves or drops off the queue changes the
    // fingerprint and the disk answers again.
    final fingerprint = [
      for (final task in tasks)
        if (task.phase == HongguoDownloadPhase.done) '${task.id}:${task.filePath}',
    ].join(',');
    if (fingerprint != _missingFingerprint) {
      _missingFingerprint = fingerprint;
      _missingCache = {for (final task in tasks) task.id: _hongguoFileMissing(task)};
    }
    final missingAll = _missingCache;
    final shown = _visible(tasks, missingAll);
    final missing = {for (final task in shown) task.id: missingAll[task.id] ?? false};
    final moving = tasks
        .where((task) => task.phase == HongguoDownloadPhase.queued || task.phase == HongguoDownloadPhase.running)
        .length;
    final stopped = tasks.any(
      (task) => task.phase == HongguoDownloadPhase.paused || task.phase == HongguoDownloadPhase.failed,
    );
    final finished = tasks.where((task) => task.phase == HongguoDownloadPhase.done).toList();
    // What the queue has already put on disk, the summary's second half.
    final finishedBytes = finished.fold<int>(0, (sum, task) => sum + (task.total > 0 ? task.total : task.received));
    // What it is pulling right now, its third half: the lanes' own total, so a
    // running row's speed is not asked of every row to be read once.
    final speed = tasks.fold<int>(0, (sum, task) => sum + task.speed);
    final filterActive = _statusGroup != DownloadStatusGroup.all || _playableOnly || _query.isNotEmpty;
    final counts = <DownloadStatusGroup, int>{
      for (final group in DownloadStatusGroup.values)
        group: group == DownloadStatusGroup.all
            ? tasks.length
            : tasks
                  .where(
                    (task) =>
                        downloadRowGroupOf(_hongguoRowPhase(task.phase, missing: missingAll[task.id] ?? false)) ==
                        group,
                  )
                  .length,
    };
    return HongguoTvKeyScope(
      child: LayoutBuilder(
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
        // A head over no rows is not a queue at all, so the empty state stays
        // the card list's own.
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
                      t.settings.downloadTaskCount(count: tasks.length, active: moving),
                      if (finishedBytes > 0) formatDownloadBytes(finishedBytes),
                      if (speed > 0) t.common.downloadSpeed(speed: '${formatDownloadBytes(speed)}/s'),
                    ].join(' · '),
                    settingsLabel: t.settings.downloadSettings,
                    onSettings: () {
                      ref.read(selectedNavItemProvider.notifier).select(NavigationItem.settings);
                      openSettingsChild(context, ref, SettingsSection.hongguoDownload);
                    },
                    searchHint: t.settings.downloadSearchPlaceholder,
                    query: _query,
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
                      DownloadQueueAction(
                        label: t.settings.downloadRecheck,
                        icon: DsIcons.refresh,
                        // The recheck is the rebuild itself — but the read's
                        // fingerprint gate must reopen too: rows whose queue
                        // record did not change keep their old disk answer,
                        // which is exactly the staleness a recheck asks about.
                        onPressed: () {
                          _missingFingerprint = '';
                          setState(() {});
                        },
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
      ),
    );
  }

  /// The queue as the row cards: one block per drama, its head naming the drama
  /// and carrying the verbs for the episodes it holds. Built per drama block,
  /// not all at once, so a long chase across many dramas only builds the ones
  /// on screen. The page is a bare body on this device — no bottom tab hosts
  /// it — so the last row clears the system gestures itself.
  Widget _cards(List<HongguoDownloadItem> shown, Map<String, bool> missing) {
    final groups = _hongguoDownloadGroups(shown);
    // Flatten group heads and expanded tasks into one lazy ListView.builder:
    // `DsListSection(children: [...])` built every child of every group at
    // once (hundreds of rows non-virtualized) — never used here.
    final entries = <Object>[];
    for (final group in groups) {
      entries.add(group);
      if (!_collapsedGroups.contains(group.key)) {
        final ordered = [...group.tasks]..sort((a, b) => a.index.compareTo(b.index));
        entries.addAll(ordered);
      }
    }
    return ListView.builder(
      key: PageStorageKey('hongguo-downloads-$_statusGroup-$_playableOnly-${_query.trim().toLowerCase()}'),
      padding: EdgeInsets.only(left: _inset, right: _inset, bottom: DsSpace.s16 + MediaQuery.paddingOf(context).bottom),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        if (entry is _HongguoDownloadGroup) {
          final collapsed = _collapsedGroups.contains(entry.key);
          return _HongguoGroupHeaderRow(
            group: entry,
            collapsed: collapsed,
            onToggle: () => setState(() {
              if (!_collapsedGroups.remove(entry.key)) _collapsedGroups.add(entry.key);
            }),
            onPlayAll: () {
              final container = ProviderScope.containerOf(context, listen: false);
              final playable = _playableGroupTasks(container.read(hongguoDownloadsProvider), entry.key);
              if (playable.isNotEmpty) unawaited(_openHongguoPreview(context, container, playable.first));
            },
          );
        }
        final task = entry as HongguoDownloadItem;
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: DsSpace.s6),
          child: _HongguoTaskRowCard(task: task, missing: missing[task.id] ?? false),
        );
      },
    );
  }

  /// Where the page keeps its own margin: the head and the queue read the same
  /// number, so their left edges line up.
  double get _inset => PageLayoutScope.insetOf(context);

  /// Nothing on screen: what the queue holds in total answers better than an
  /// empty grid would, because a filtered-out task is still a task the viewer
  /// has to un-tick to see — and the un-ticking is offered here rather than
  /// left for the filter panel, the way the music queue's empty page does it.
  Widget _empty(Translations t, List<HongguoDownloadItem> tasks, String directory, bool filterActive) => Center(
    child: SingleChildScrollView(
      child: DsEmptyState(
        icon: const DsIcon(DsIcons.download),
        title: Text(tasks.isEmpty ? t.hongguo.downloadEmpty : t.settings.downloadFilterEmpty),
        description: Text(tasks.isEmpty ? t.hongguo.downloadEmptyDesc : t.hongguo.downloadFilterEmptyDesc),
        actions: [
          if (filterActive)
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.filter, size: 14),
              onPressed: () => setState(() {
                _statusGroup = DownloadStatusGroup.all;
                _playableOnly = false;
                _query = '';
              }),
              child: Text(t.settings.downloadFilterReset),
            ),
          if (tasks.isEmpty)
            DsButton(
              variant: DsButtonVariant.primary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.compass, size: 14),
              onPressed: () => openModuleLanding(context, ref, module: AppModule.hongguo, item: NavigationItem.hongguoFind),
              child: Text(t.hongguo.goFindDrama),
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
    ),
  );
}

/// One drama's block of the queue: its name, its poster where the queue kept
/// one, and the episodes this list holds of it.
final class _HongguoDownloadGroup {
  _HongguoDownloadGroup({
    required this.key,
    required this.title,
    required this.cover,
    required this.parts,
    required this.tasks,
  });

  final String key;

  /// The series' name, written once for the block.
  final String title;

  /// The series' poster; the first task in the block that carries one.
  String cover;

  /// How many episodes the series lists — the queue keeps it per task, and a
  /// block reads as a part of a whole only when the whole is more than one.
  final int parts;

  /// The episodes, in the queue's own order.
  final List<HongguoDownloadItem> tasks;
}

/// The queue read by series: one block per drama, in the order the list first
/// names one, the episodes inside a block kept as the list has them. The
/// station's own 我的下载 lists dramas and opens a drama's episodes from there;
/// a flat list of episodes writes the same drama's name once per row — thirty
/// times for one take — and gives no line to read the take from.
List<_HongguoDownloadGroup> _hongguoDownloadGroups(Iterable<HongguoDownloadItem> tasks) {
  final order = <String>[];
  final blocks = <String, _HongguoDownloadGroup>{};
  for (final task in tasks) {
    final key = task.seriesId.isEmpty ? task.title : task.seriesId;
    final block = blocks[key];
    if (block == null) {
      blocks[key] = _HongguoDownloadGroup(key: key, title: task.title, cover: task.cover, parts: task.parts, tasks: [task]);
      order.add(key);
    } else {
      block.tasks.add(task);
      // A task queued before the queue kept posters still names its drama;
      // the first picture the block holds is the block's.
      if (block.cover.isEmpty) block.cover = task.cover;
    }
  }
  return [for (final key in order) blocks[key]!];
}

/// The collapsible head over one drama's block: vertical poster (HEIC-safe),
/// title, progress/count line, visible「播放全部」verb, expand/collapse toggle
/// and a `⋮` menu carrying every block verb (never menu-only).
final class _HongguoGroupHeaderRow extends ConsumerWidget {
  const _HongguoGroupHeaderRow({
    required this.group,
    required this.collapsed,
    required this.onToggle,
    required this.onPlayAll,
  });

  final _HongguoDownloadGroup group;
  final bool collapsed;
  final VoidCallback onToggle;
  final VoidCallback onPlayAll;

  Future<void> _apply(
    ProviderContainer container,
    List<String> ids,
    Future<void> Function(HongguoDownloadsController controller, String id) verb,
  ) async {
    final controller = container.read(hongguoDownloadsProvider.notifier);
    for (final id in ids) {
      await verb(controller, id);
    }
  }

  ({List<String> pausable, List<String> resumable}) _phases() => (
    pausable: [
      for (final task in group.tasks)
        if (task.phase == HongguoDownloadPhase.running || task.phase == HongguoDownloadPhase.queued) task.id,
    ],
    resumable: [
      for (final task in group.tasks)
        if (task.phase == HongguoDownloadPhase.paused || task.phase == HongguoDownloadPhase.failed) task.id,
    ],
  );

  Future<void> _removeBlock(BuildContext context, ProviderContainer container, Translations t) async {
    final ids = [for (final task in group.tasks) task.id];
    final phases = _phases();
    final controller = container.read(hongguoDownloadsProvider.notifier);
    final confirmed = await showAppConfirm(
      context: context,
      title: t.settings.downloadRemove,
      description: '${group.title} · ${t.settings.downloadTaskCount(count: ids.length, active: phases.pausable.length)}',
      confirmLabel: t.settings.downloadRemove,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed) return;
    try {
      for (final id in ids) {
        await controller.remove(id);
      }
    } on Object {
      if (context.mounted) {
        showDsToast(context: context, title: t.settings.downloadRecordRemoveFailed, status: DsStatus.danger);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final textStyle = DefaultTextStyle.of(context).style;
    final container = ProviderScope.containerOf(context, listen: false);
    final phases = _phases();
    final playableCount = group.tasks
        .where((task) => task.phase == HongguoDownloadPhase.done && downloadFilePresent(task.filePath))
        .length;
    final scale = switch ((group.tasks.length, group.parts)) {
      (final _, final total) when total <= 1 => t.hongguo.episodesCount(count: group.tasks.length),
      (final held, final total) when held == total => t.hongguo.allEpisodesCount(count: total),
      (final held, final total) when held < total => t.hongguo.downloadHeldOfTotal(held: held, total: total),
      (final held, final _) => t.hongguo.episodesCount(count: held),
    };

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          group.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textStyle.copyWith(fontWeight: FontWeight.w600, color: colors.text),
        ),
        const SizedBox(height: DsSpace.s4),
        Text(
          scale,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textStyle.copyWith(fontSize: 12, color: colors.textMuted),
        ),
      ],
    );

    final poster = group.cover.isEmpty
        ? null
        : Padding(
            padding: const EdgeInsetsDirectional.only(end: DsSpace.s8),
            child: DsImage(
              image: hongguoCoverImage(group.cover, width: 96, height: 128),
              width: 36,
              height: 48,
              semanticLabel: group.title,
              fallback: ColoredBox(color: colors.control),
            ),
          );

    final playAllButton = DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      leading: const DsIcon(DsIcons.play, size: 14),
      onPressed: playableCount > 0 ? onPlayAll : null,
      child: Text(t.hongguo.playAllEpisodesVerb),
    );

    final toggleButton = DsButton.icon(
      variant: DsButtonVariant.ghost,
      size: DsSize.sm,
      icon: DsIcon(collapsed ? DsIcons.chevronDown : DsIcons.chevronUp, size: 18),
      semanticLabel: group.title,
      onPressed: onToggle,
    );

    final menu = DsMenuAnchor(
      align: DsAlign.end,
      semanticLabel: t.common.more,
      items: [
        if (playableCount > 0)
          DsMenuItem(
            leading: const DsIcon(DsIcons.play),
            label: Text(t.hongguo.playAllEpisodesVerb),
            onPressed: onPlayAll,
          ),
        if (phases.pausable.isNotEmpty)
          DsMenuItem(
            leading: const DsIcon(DsIcons.pause),
            label: Text(t.settings.downloadPause),
            onPressed: () => unawaited(_apply(container, phases.pausable, (controller, id) => controller.pause(id))),
          ),
        if (phases.resumable.isNotEmpty)
          DsMenuItem(
            leading: const DsIcon(DsIcons.play),
            label: Text(t.settings.downloadResume),
            onPressed: () => unawaited(_apply(container, phases.resumable, (controller, id) => controller.resume(id))),
          ),
        if (phases.pausable.isNotEmpty || phases.resumable.isNotEmpty || playableCount > 0) const DsMenuDivider(),
        DsMenuItem(
          leading: const DsIcon(DsIcons.trash2),
          label: Text(t.settings.downloadRemove),
          destructive: true,
          onPressed: () => unawaited(_removeBlock(context, container, t)),
        ),
      ],
      builder: (context, menuController, child) => DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        icon: const DsIcon(DsIcons.ellipsisVertical, size: 18),
        semanticLabel: t.common.more,
        onPressed: menuController.toggle,
      ),
    );

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: DsSpace.s12, bottom: DsSpace.s8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 440;
          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ?poster,
                    Expanded(child: titleBlock),
                    toggleButton,
                    menu,
                  ],
                ),
                const SizedBox(height: DsSpace.s8),
                Align(alignment: AlignmentDirectional.centerStart, child: playAllButton),
              ],
            );
          }
          return Row(
            children: [
              ?poster,
              Expanded(child: titleBlock),
              const SizedBox(width: DsSpace.s12),
              playAllButton,
              toggleButton,
              menu,
            ],
          );
        },
      ),
    );
  }
}

/// The facts the right column, the 详情 sheet and the row's own caption show
/// for [task] — one construction, so the three cannot drift. [retryLimit] and
/// [retryDelay] let a failed row say when the queue will come back for it
/// instead of leaving the wait silent.
DownloadDetails _detailsOf(
  BuildContext context,
  HongguoDownloadItem task,
  Translations t, {
  int retryLimit = 0,
  int retryDelay = 0,
  bool retryPending = false,
  VoidCallback? onRemove,

  /// The read's own missing answer, when the caller already carries it —
  /// null asks the disk instead.
  bool? missingKnown,
}) {
  final total = task.total;
  // One stat, and only for a row that claims a finished file and a caller
  // that did not already ask.
  final missing = missingKnown ?? _hongguoFileMissing(task);
  // A failed row says what went wrong and, when the queue still owes it an
  // automatic retry, how long the wait is. The stored verdict reads as a
  // sentence where its shape has one; the details pane keeps the raw line.
  final failedReason = downloadFailureText(task.error);
  final failedBase = failedReason.isEmpty
      ? t.settings.downloadStatusFailed
      : '${t.settings.downloadStatusFailed} · $failedReason';
  final retryWait = retryPending && retryLimit > 0
      ? ' · ${t.common.downloadRetryPending(delay: retryDelay, left: (retryLimit - task.attempts).clamp(0, 1 << 20))}'
      : '';
  final caption = switch (task.phase) {
    HongguoDownloadPhase.queued => t.settings.downloadStatusQueued,
    HongguoDownloadPhase.running when total > 0 => [
      t.settings.downloadPercent(percent: '${task.received * 100 ~/ total}'),
      '${formatDownloadBytes(task.speed)}/s',
      '${formatDownloadBytes(task.received)} / ${formatDownloadBytes(total)}',
      ?_etaOf(t, speed: task.speed, total: total, received: task.received),
    ].join(' · '),
    HongguoDownloadPhase.running => t.settings.downloadPercentUnknown,
    HongguoDownloadPhase.paused when total > 0 =>
      '${t.settings.downloadStatusPaused} · ${task.received * 100 ~/ total}% · ${formatDownloadBytes(task.received)} / ${formatDownloadBytes(total)}',
    HongguoDownloadPhase.paused => t.settings.downloadStatusPaused,
    HongguoDownloadPhase.failed => '$failedBase$retryWait',
    // The record says the transfer finished; only the disk says whether the
    // file is still there. A row whose episode was moved or deleted says so in
    // the same place its 已完成 used to stand alone.
    HongguoDownloadPhase.done =>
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
    onOpenFile: task.phase == HongguoDownloadPhase.done && !missing
        ? () => unawaited(openDownloadedPath(context, task.filePath))
        : null,
    onOpenFolder: () => unawaited(openDownloadedPath(context, File(task.filePath).parent.path)),
    onRemove: onRemove,
  );
}

Future<void> _redownloadHongguoTask(
  BuildContext context,
  ProviderContainer container,
  HongguoDownloadItem task,
) async {
  final t = context.t;
  final result = await container.read(hongguoDownloadsProvider.notifier).redownload(task);
  if (!context.mounted) return;
  switch (result.outcome) {
    case HongguoDownloadEnqueue.queued:
      showDsToast(context: context, title: t.settings.downloadQueuedNotice, status: DsStatus.success);
    case HongguoDownloadEnqueue.duplicate:
      showDsToast(context: context, title: t.hongguo.downloadDuplicate);
    case HongguoDownloadEnqueue.failed:
      showDsToast(
        context: context,
        title: t.settings.downloadStatusFailed,
        description: downloadFailureText(result.error),
        status: DsStatus.danger,
      );
  }
}

Future<void> _deleteHongguoTaskFile(BuildContext context, ProviderContainer container, HongguoDownloadItem task) async {
  final t = context.t;
  final confirmed = await showAppConfirm(
    context: context,
    title: t.settings.downloadDeleteFile,
    description: t.settings.downloadDeleteFileBody,
    confirmLabel: t.common.delete,
    cancelLabel: t.common.cancel,
    destructive: true,
  );
  if (!confirmed) return;
  try {
    await container.read(hongguoDownloadsProvider.notifier).remove(task.id, deleteFile: true);
  } on Object {
    if (context.mounted) {
      showDsToast(context: context, title: t.settings.downloadDeleteFailed, status: DsStatus.danger);
    }
  }
}

String _hongguoPhaseWord(Translations t, HongguoDownloadPhase phase, bool missing) => switch (phase) {
  HongguoDownloadPhase.queued => t.settings.downloadStatusQueued,
  HongguoDownloadPhase.running => t.settings.downloadStatusRunning,
  HongguoDownloadPhase.paused => t.settings.downloadStatusPaused,
  HongguoDownloadPhase.failed => t.settings.downloadStatusFailed,
  HongguoDownloadPhase.done => missing ? t.hongguo.downloadFileCleaned : t.settings.downloadStatusDone,
};

DsStatus _hongguoPhaseStatus(HongguoDownloadPhase phase, bool missing) => switch (phase) {
  HongguoDownloadPhase.queued => DsStatus.info,
  HongguoDownloadPhase.running => DsStatus.info,
  HongguoDownloadPhase.paused => DsStatus.warning,
  HongguoDownloadPhase.failed => DsStatus.danger,
  HongguoDownloadPhase.done => missing ? DsStatus.warning : DsStatus.success,
};

/// One episode's task row: playable means `done` AND the file exists on disk.
/// A missing file states `文件已清理` and carries a visible「重新下载」verb on
/// the row itself (never hidden in a menu), and `⋮` + details reach every
/// verb without relying on right-click / long-press alone.
final class _HongguoTaskRowCard extends ConsumerWidget {
  const _HongguoTaskRowCard({required this.task, required this.missing});

  final HongguoDownloadItem task;
  final bool missing;

  bool get playable => task.phase == HongguoDownloadPhase.done && !missing;

  void _openDetails(BuildContext context) {
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (panelContext) => _HongguoTaskDetailsPanel(
          pageContext: context,
          taskId: task.id,
          fallback: task,
          missing: missing,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final textStyle = DefaultTextStyle.of(context).style;
    final controller = ref.read(hongguoDownloadsProvider.notifier);
    final retryLimit = ref.watch(hongguoDownloadRetryProvider);
    final retryDelay = ref.watch(hongguoDownloadRetryDelayProvider);
    final retryPending = controller.hasPendingRetry(task.id);
    final container = ProviderScope.containerOf(context, listen: false);
    final total = task.total;
    final fraction = total > 0 ? (task.received / total).clamp(0.0, 1.0) : null;
    final moving = task.phase == HongguoDownloadPhase.running;
    final caption = _detailsOf(
      context,
      task,
      t,
      retryLimit: retryLimit,
      retryDelay: retryDelay,
      retryPending: retryPending,
      missingKnown: missing,
    ).status;
    final label = _hongguoEpisodeLabel(t, task);
    final canPause = task.phase == HongguoDownloadPhase.running || task.phase == HongguoDownloadPhase.queued;
    final canResume = task.phase == HongguoDownloadPhase.paused;
    final canRetry = task.phase == HongguoDownloadPhase.failed;
    final canOpenFile = task.phase == HongguoDownloadPhase.done && !missing;
    final canOpenFolder = task.phase == HongguoDownloadPhase.done;
    final showRedownloadMenu = missing || task.phase == HongguoDownloadPhase.failed || task.phase == HongguoDownloadPhase.done;

    final menu = DsMenuAnchor(
      align: DsAlign.end,
      semanticLabel: t.common.more,
      items: [
        DsMenuItem(
          label: Text(t.common.downloadDetails),
          onPressed: () => _openDetails(context),
        ),
        if (playable)
          DsMenuItem(
            leading: const DsIcon(DsIcons.play),
            label: Text(t.settings.downloadPlay),
            onPressed: () => unawaited(_openHongguoPreview(context, container, task)),
          ),
        if (showRedownloadMenu)
          DsMenuItem(
            leading: const DsIcon(DsIcons.refresh),
            label: Text(t.hongguo.redownloadVerb),
            onPressed: () => unawaited(_redownloadHongguoTask(context, container, task)),
          ),
        if (canOpenFile)
          DsMenuItem(
            label: Text(t.settings.downloadOpenFile),
            onPressed: () => unawaited(openDownloadedPath(context, task.filePath)),
          ),
        if (canOpenFolder)
          DsMenuItem(
            leading: const DsIcon(DsIcons.folderOpen),
            label: Text(t.settings.downloadOpenFolder),
            onPressed: () => unawaited(openDownloadedPath(context, File(task.filePath).parent.path)),
          ),
        if (canOpenFile) const DsMenuDivider(),
        if (canOpenFile)
          DsMenuItem(
            leading: const DsIcon(DsIcons.trash2),
            label: Text(t.settings.downloadDeleteFile),
            destructive: true,
            onPressed: () => unawaited(_deleteHongguoTaskFile(context, container, task)),
          ),
        DsMenuItem(
          label: Text(t.common.downloadRemoveFromList),
          destructive: true,
          onPressed: () => unawaited(_removeRecord(context, container, task.id)),
        ),
      ],
      builder: (context, menuController, child) => DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        icon: const DsIcon(DsIcons.ellipsisVertical, size: 18),
        semanticLabel: t.common.more,
        onPressed: menuController.toggle,
      ),
    );

    final phaseBadge = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: DsBadge(
        status: _hongguoPhaseStatus(task.phase, missing),
        label: Text(_hongguoPhaseWord(t, task.phase, missing)),
      ),
    );

    final actionButtons = Wrap(
      spacing: DsSpace.s8,
      runSpacing: DsSpace.s8,
      children: [
        if (playable)
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.play, size: 14),
            onPressed: () => unawaited(_openHongguoPreview(context, container, task)),
            child: Text(t.settings.downloadPlay),
          ),
        if (missing)
          DsButton(
            variant: DsButtonVariant.primary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.refresh, size: 14),
            onPressed: () => unawaited(_redownloadHongguoTask(context, container, task)),
            child: Text(t.hongguo.redownloadVerb),
          ),
        if (canPause)
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.pause, size: 14),
            onPressed: () => unawaited(controller.pause(task.id)),
            child: Text(t.settings.downloadPause),
          ),
        if (canResume || canRetry)
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.play, size: 14),
            onPressed: () => unawaited(controller.resume(task.id)),
            child: Text(canResume ? t.settings.downloadResume : t.common.retry),
          ),
      ],
    );

    return DsCard(
      key: ValueKey(task.id),
      style: const DsCardStyle(padding: EdgeInsetsDirectional.all(DsSpace.s12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle.copyWith(fontWeight: FontWeight.w500, color: colors.text),
                ),
              ),
              const SizedBox(width: DsSpace.s8),
              Flexible(child: phaseBadge),
              menu,
            ],
          ),
          const SizedBox(height: DsSpace.s6),
          Text(
            '$caption · ${task.qualityLabel}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textStyle.copyWith(fontSize: 12, color: colors.textMuted),
          ),
          if (moving) ...[
            const SizedBox(height: DsSpace.s8),
            DsProgressBar(value: fraction, semanticLabel: label),
          ],
          if (missing) ...[
            const SizedBox(height: DsSpace.s8),
            Text(
              t.common.downloadFileMissingBody,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: textStyle.copyWith(fontSize: 12, color: colors.textMuted),
            ),
          ],
          if (playable || missing || canPause || canResume || canRetry) ...[
            const SizedBox(height: DsSpace.s8),
            actionButtons,
          ],
        ],
      ),
    );
  }
}

final class _HongguoTaskDetailsPanel extends ConsumerWidget {
  const _HongguoTaskDetailsPanel({
    required this.pageContext,
    required this.taskId,
    required this.fallback,
    required this.missing,
  });

  final BuildContext pageContext;
  final String taskId;
  final HongguoDownloadItem fallback;
  final bool missing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final textStyle = DefaultTextStyle.of(context).style;
    final tasks = ref.watch(hongguoDownloadsProvider);
    final live = tasks.where((row) => row.id == taskId).firstOrNull;
    final task = live ?? fallback;
    final controller = ref.read(hongguoDownloadsProvider.notifier);
    final container = ProviderScope.containerOf(context, listen: false);
    final retryLimit = ref.watch(hongguoDownloadRetryProvider);
    final retryDelay = ref.watch(hongguoDownloadRetryDelayProvider);
    final isMissing = live == null ? missing : _hongguoFileMissing(task);
    final details = _detailsOf(
      context,
      task,
      t,
      retryLimit: retryLimit,
      retryDelay: retryDelay,
      retryPending: controller.hasPendingRetry(task.id),
      missingKnown: isMissing,
    );
    final canOpenFile = task.phase == HongguoDownloadPhase.done && !isMissing;

    return AppPanel(
      title: Text(t.common.downloadDetails),
      minChildHeight: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DsImage(
                image: task.cover.isEmpty ? null : hongguoCoverImage(task.cover, width: 128, height: 172),
                width: 56,
                height: 75,
                semanticLabel: task.title,
                fallback: ColoredBox(color: colors.control),
              ),
              const SizedBox(width: DsSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: DsSpace.s4),
                    Text(
                      _hongguoEpisodeLabel(t, task),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle.copyWith(fontSize: 12, color: colors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isMissing) ...[
            const SizedBox(height: DsSpace.s12),
            DsAlert(
              status: DsStatus.warning,
              title: Text(t.hongguo.downloadFileCleaned),
              description: Text(t.common.downloadFileMissingBody),
            ),
          ],
          if (task.phase == HongguoDownloadPhase.failed && details.error.isNotEmpty) ...[
            const SizedBox(height: DsSpace.s12),
            DsAlert(
              status: DsStatus.danger,
              title: Text(t.common.downloadError),
              description: Text(details.error),
            ),
          ],
          const SizedBox(height: DsSpace.s12),
          DsListSection(
            children: [
              DsListRow(
                title: Text(t.common.downloadStatus),
                description: Text(details.status),
              ),
              DsListRow(
                title: Text(t.common.downloadSavePath),
                description: Text(details.savePath),
                trailing: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  icon: const DsIcon(DsIcons.copy, size: 16),
                  semanticLabel: t.settings.logCopyPath,
                  onPressed: () async {
                    try {
                      await Clipboard.setData(ClipboardData(text: details.savePath));
                      if (context.mounted) {
                        showDsToast(context: context, title: t.common.copied, status: DsStatus.success);
                      }
                    } on Object {
                      if (context.mounted) {
                        showDsToast(context: context, title: t.common.copyFailed, status: DsStatus.danger);
                      }
                    }
                  },
                ),
              ),
              DsListRow(
                title: Text(t.common.downloadQueuedAt),
                description: Text(details.queuedAt),
              ),
              DsListRow(
                title: Text(t.common.downloadRetried),
                description: Text(t.common.downloadRetriedTimes(count: details.retries)),
              ),
            ],
          ),
          const SizedBox(height: DsSpace.s12),
          Wrap(
            spacing: DsSpace.s8,
            runSpacing: DsSpace.s8,
            children: [
              if (canOpenFile)
                DsButton(
                  variant: DsButtonVariant.primary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.play, size: 14),
                  onPressed: () {
                    Navigator.maybePop(context);
                    if (pageContext.mounted) {
                      unawaited(_openHongguoPreview(pageContext, container, task));
                    }
                  },
                  child: Text(t.settings.downloadPlay),
                ),
              if (canOpenFile)
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () => unawaited(openDownloadedPath(context, task.filePath)),
                  child: Text(t.settings.downloadOpenFile),
                ),
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.folderOpen, size: 14),
                onPressed: () => unawaited(openDownloadedPath(context, File(task.filePath).parent.path)),
                child: Text(t.settings.downloadOpenFolder),
              ),
              if (isMissing || task.phase == HongguoDownloadPhase.failed)
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.refresh, size: 14),
                  onPressed: () {
                    Navigator.maybePop(context);
                    if (pageContext.mounted) {
                      unawaited(_redownloadHongguoTask(pageContext, container, task));
                    }
                  },
                  child: Text(t.hongguo.redownloadVerb),
                ),
              DsButton(
                variant: DsButtonVariant.dangerSoft,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.trash2, size: 14),
                onPressed: () {
                  Navigator.maybePop(context);
                  if (pageContext.mounted) {
                    unawaited(_removeRecord(pageContext, container, task.id));
                  }
                },
                child: Text(t.common.downloadRemoveFromList),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The tier a row names: the height that actually came down once the run
/// picked one, the requested ceiling until then.
///
/// The two are not the same thing — an anonymous session is served the
/// website's own 360 copy no matter which ceiling the viewer chose, and a
/// finished row that kept printing the ceiling would claim a picture it never
/// downloaded.
extension on HongguoDownloadItem {
  String get qualityLabel => '${servedHeight > 0 ? servedHeight : maxHeight}P';
}
