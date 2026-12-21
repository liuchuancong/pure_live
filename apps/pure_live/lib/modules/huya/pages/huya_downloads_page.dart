import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/features/settings/pages/wallpaper_download_manager.dart'
    show confirmClearFinished, openDownloadedPath;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/huya/downloads/huya_downloads.dart';
import 'package:pure_live/modules/huya/pages/huya_downloads_pane.dart'
    show huyaFileMissing, huyaRowPhaseOf, huyaTaskCard;
import 'package:pure_live/shared/shared.dart'
    show
        DownloadQueueAction,
        DownloadQueueHeader,
        DownloadStatusGroup,
        DownloadStatusTab,
        DownloadStatusTabs,
        LiveWindow,
        NavigationItem,
        downloadRowGroupOf,
        downloadStatusTabLabel,
        formatDownloadBytes,
        inlineFilterKeeps,
        inlineFilterProvider;
import 'package:pure_live/shared/widgets/inline_filter_bar.dart' show InlineFilterBar;

/// 虎牙视频's download queue as its own page — the station's videos on one
/// surface with the manager's own head: how big the queue is, the search, the
/// states, the folder's row and the queue verbs, all over the same
/// shared download cards every manager wears. Reached from the rail, where
/// the other stations keep their download managers.
final class HuyaDownloadsPage extends ConsumerStatefulWidget {
  /// The page.
  const HuyaDownloadsPage({super.key});

  @override
  ConsumerState<HuyaDownloadsPage> createState() => _HuyaDownloadsPageState();
}

final class _HuyaDownloadsPageState extends ConsumerState<HuyaDownloadsPage> {
  String _query = '';

  /// The box's own controller: the header applies the query word only at
  /// field init, so a reset that clears [_query] without this controller
  /// leaves the old word sitting in the box over an unfiltered list.
  final TextEditingController _searchController = TextEditingController();

  /// The state tab the queue is cut to; all reads as every state.
  DownloadStatusGroup _statusGroup = DownloadStatusGroup.all;

  /// File presence by task identity and queue shape. Progress ticks republish
  /// the queue — every row's speed beat — and each build must not stat the
  /// disk for every row three times over; only a state or path change asks
  /// again (the vod manager's own cache).
  Map<String, bool> _missingCache = const {};
  String _missingFingerprint = '';

  double get _inset => PageLayoutScope.insetOf(context);

  bool _matches(HuyaDownloadItem task, Map<String, bool> missing) {
    if (_query.isNotEmpty) {
      final word = _query.toLowerCase();
      final hit = task.title.toLowerCase().contains(word) || task.fileName.toLowerCase().contains(word);
      if (!hit) return false;
    }
    if (_statusGroup == DownloadStatusGroup.all) return true;
    return downloadRowGroupOf(huyaRowPhaseOf(task.phase, missing: missing[task.videoId] ?? false)) == _statusGroup;
  }

  Future<void> _clearFinished() => confirmClearFinished(
    context,
    title: context.t.settings.downloadClearFinished,
    clear: () => ref.read(huyaDownloadsProvider.notifier).clearFinished(),
  );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final tasks = ref.watch(huyaDownloadsProvider);
    final directory = ref.watch(appPathsProvider).videos.path;
    final inlineWord = ref.watch(inlineFilterProvider(NavigationItem.huyaDownloads));
    final fingerprint = [for (final task in tasks) '${task.videoId}:${task.phase.index}:${task.filePath}'].join(',');
    if (fingerprint != _missingFingerprint) {
      _missingFingerprint = fingerprint;
      _missingCache = {for (final task in tasks) task.videoId: huyaFileMissing(task)};
    }
    final missing = _missingCache;
    final shown = tasks
        .where((task) => _matches(task, missing))
        .where((task) => inlineFilterKeeps(inlineWord, [task.title, task.fileName]))
        .toList();
    final moving = tasks
        .where((task) => task.phase == HuyaDownloadPhase.running || task.phase == HuyaDownloadPhase.queued)
        .length;
    final finishedBytes = tasks.fold<int>(
      0,
      // A chunked answer's task keeps the -1 sentinel for its unknown total;
      // the row caption guards it, so the sum does too.
      (sum, task) => sum + (task.phase == HuyaDownloadPhase.done && task.total > 0 ? task.total : 0),
    );
    final speed = tasks.fold<int>(0, (sum, task) => sum + task.speed);
    final finishedCount = tasks.where((task) => task.phase == HuyaDownloadPhase.done).length;
    final counts = <DownloadStatusGroup, int>{
      for (final group in DownloadStatusGroup.values)
        group: group == DownloadStatusGroup.all
            ? tasks.length
            : tasks
                  .where(
                    (task) =>
                        downloadRowGroupOf(huyaRowPhaseOf(task.phase, missing: missing[task.videoId] ?? false)) ==
                        group,
                  )
                  .length,
    };
    final queue = shown.isEmpty
        ? Expanded(
            child: Center(
              child: DsEmptyState(
                icon: const DsIcon(DsIcons.download),
                title: Text(tasks.isEmpty ? t.settings.downloadQueueEmpty : t.settings.downloadFilterEmpty),
                description: Text(tasks.isEmpty ? t.huya.downloadQueueEmptyDesc : t.settings.downloadFilterEmptyDesc),
                actions: [
                  if (_statusGroup != DownloadStatusGroup.all || _query.isNotEmpty || inlineWord != null)
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      leading: const DsIcon(DsIcons.filter, size: 14),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _statusGroup = DownloadStatusGroup.all;
                          _query = '';
                        });
                        ref.read(inlineFilterProvider(NavigationItem.huyaDownloads).notifier).clear();
                      },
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
            ),
          )
        : Expanded(
            child: ListView(
              // The queue files its scroll under a key like every sibling
              // download page's list (the vod queue's same-shaped body).
              // The filter is part of the slot: a viewer parked deep over
              // one reading must not hold an offset into the next filter's
              // shorter one (the search results' slot rule; the recorder
              // tasks' table carries its status filter and platform cut
              // for the same reason).
              key: PageStorageKey('huya-downloads-$_statusGroup-$_query-${inlineWord ?? ''}'),
              padding: EdgeInsets.only(
                left: _inset,
                right: _inset,
                bottom: DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                DsListSection(
                  children: [
                    for (final task in shown) huyaTaskCard(context, ref, task, missing: missing[task.videoId] ?? false),
                  ],
                ),
              ],
            ),
          );
    return ColoredBox(
      color: colors.canvas,
      // The module's reading pages keep to the content width on a wide
      // window — the queue is one of them — and the room it leaves splits to
      // either side over the page's own ink.
      child: Align(
        alignment: AlignmentDirectional.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: LiveWindow.content + 2 * _inset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (inlineWord != null)
                InlineFilterBar(
                  word: inlineWord,
                  onClear: () => ref.read(inlineFilterProvider(NavigationItem.huyaDownloads).notifier).clear(),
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
                  searchController: _searchController,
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
                        onPressed: () => unawaited(ref.read(huyaDownloadsProvider.notifier).pauseAll()),
                      ),
                    if (tasks.any(
                      (task) => task.phase == HuyaDownloadPhase.paused || task.phase == HuyaDownloadPhase.failed,
                    ))
                      DownloadQueueAction(
                        label: t.settings.downloadResumeAll,
                        icon: DsIcons.play,
                        onPressed: () => unawaited(ref.read(huyaDownloadsProvider.notifier).resumeAll()),
                      ),
                    if (finishedCount > 0)
                      DownloadQueueAction(
                        label: t.settings.downloadClearFinished,
                        icon: DsIcons.trash2,
                        destructive: true,
                        onPressed: () => unawaited(_clearFinished()),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(_inset, 0, _inset, DsSpace.s8),
                child: Row(
                  spacing: DsSpace.s8,
                  children: [
                    Expanded(
                      child: DownloadStatusTabs<DownloadStatusGroup>(
                        value: _statusGroup,
                        semanticLabel: t.settings.downloadFilterLabel,
                        onChanged: (group) => setState(() => _statusGroup = group),
                        tabs: [
                          for (final group in DownloadStatusGroup.values)
                            DownloadStatusTab(group, downloadStatusTabLabel(t, group), counts[group] ?? 0),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: queue),
            ],
          ),
        ),
      ),
    );
  }
}
