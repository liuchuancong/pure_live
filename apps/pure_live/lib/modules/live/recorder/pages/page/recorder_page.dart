import 'dart:async' show TimeoutException, Timer, unawaited;
import 'dart:io' show Directory, File;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker, FileType;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:live_sites/live_sites.dart'
    show LiveDanmakuProvider, LivePlayQuality, LivePlaybackProvider, LiveRoom, LiveRoomProvider;
import 'package:path/path.dart' as p;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/media_preview/media_preview_item.dart';
import 'package:pure_live/features/media_preview/media_preview_page.dart';
import 'package:pure_live/features/settings/pages/wallpaper_download_manager.dart' show openDownloadedPath;
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/iptv/library/iptv_controller.dart' show iptvChannelsProvider, iptvLibraryProvider;
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/history/history.dart';
import 'package:pure_live/modules/live/recorder/engine/claim/recording_claim.dart'
    show acquireRecordingClaim, releaseRecordingClaim;
import 'package:pure_live/modules/live/recorder/engine/engine/recorder_engine.dart' show recorderEngineProvider;
import 'package:pure_live/modules/live/recorder/engine/resolver/stream_resolver.dart'
    show NoRecordableStream, resolveRecordableStream;
import 'package:pure_live/modules/live/recorder/library/recording_library.dart';
import 'package:pure_live/modules/live/recorder/library/recording_preview.dart';
import 'package:pure_live/modules/live/recorder/library_filter/recorder_library_filter.dart' show scopeLibraryTakes;
import 'package:pure_live/modules/live/recorder/pages/cards/recorder_card_parts.dart';
import 'package:pure_live/modules/live/recorder/pages/library_pane/recorder_library_pane.dart';
import 'package:pure_live/modules/live/recorder/platform_filter/recorder_platform_filter.dart';
import 'package:pure_live/modules/live/recorder/repository/recording_repository.dart';
import 'package:pure_live/modules/live/recorder/repository/recording_task.dart';
import 'package:pure_live/modules/live/recorder/search_handoff/recorder_search_handoff.dart';
import 'package:pure_live/modules/live/recorder/settings/recording_settings.dart';
import 'package:pure_live/modules/live/search/picker/room_search_picker.dart' show showRoomSearchPicker;
import 'package:pure_live/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'recorder_page.g.dart';

/// The recording centre: live subscriptions and channel recordings share the
/// engine but own separate scoped task lists, status filters and file trees.
///
/// The tasks come from the FFmpeg engine the room page starts
/// (`media_core_recording_ffmpeg`), through the store's own transitions:
/// a running capture updates its bytes and ends into saved or failed, and
/// the menu stops a session without deleting its files.
enum RecordingPageScope { live, iptv }

final class RecorderPage extends ConsumerStatefulWidget {
  /// The recording centre page.
  const RecorderPage({this.scope = RecordingPageScope.live, super.key});

  final RecordingPageScope scope;

  @override
  ConsumerState<RecorderPage> createState() => _RecorderPageState();
}

/// The status a task is filtered by; `saved` is the model's `stopped`
/// state (its file was kept), under the word the page uses.
/// Live keeps waiting and paused subscriptions; IPTV keeps settled channel
/// rows under 已保存 until their files are managed in the scoped library.
enum _RecorderFilter {
  all,
  recording,
  waiting,
  paused,
  saved,
  failed;

  List<_RecorderFilter> forScope(RecordingPageScope scope) =>
      scope == RecordingPageScope.live ? [all, recording, waiting, paused, failed] : [all, recording, saved, failed];

  /// Whether [task] belongs under this filter. `all` takes everything;
  /// a deleted file's row still answers only to `all`, so it never
  /// resurfaces under a status the page can't act on.
  bool matches(RecorderTaskStructure task) =>
      this == all ||
      switch (task.display) {
        RecordingDisplayState.recording || RecordingDisplayState.joining => this == recording,
        RecordingDisplayState.waiting => this == waiting,
        RecordingDisplayState.paused => this == paused,
        RecordingDisplayState.failed => this == failed,
        RecordingDisplayState.saved => this == saved,
        RecordingDisplayState.fileDeleted => false,
      };
}

/// The page's own cut of the recorder's stores, derived once per change
/// instead of once per build: the room snapshots joined from the follows
/// and history stores (the tasks keep only their room's identity), the
/// live rows alone — the IPTV half records through the same engine but
/// shows on its own page — and the rows the platform chip has cut.
@Riverpod(keepAlive: true)
Map<String, LiveRoom> recorderJoinedRooms(Ref ref) {
  String keyOf(LiveRoom room) => '${room.ref.platform}:${room.ref.roomId}';
  final follows = ref.watch(followsProvider);
  final history = ref.watch(historyProvider);
  return <String, LiveRoom>{
    for (final (room, _) in history.records) keyOf(room): room,
    for (final room in follows.rooms) keyOf(room): room,
  };
}

/// The tasks one recording centre owns.
@Riverpod(keepAlive: true)
List<RecordingTask> recorderScopedTasks(Ref ref, RecordingPageScope scope) {
  return [
    for (final task in ref.watch(recordingTasksProvider).tasks)
      if (task.isIptv == (scope == RecordingPageScope.iptv)) task,
  ];
}

/// The task facts the centre's filters, counts and ordering depend on.
///
/// Progress and media statistics stay out so a capture's frequent writes only
/// rebuild the card that displays them.
typedef RecorderTaskStructure = ({
  String id,
  String platform,
  DateTime startedAt,
  RecordingTaskState state,
  bool postProcessing,
  bool enabled,
  bool isIptv,
  RecordingDisplayState display,
});

RecorderTaskStructure _structureOf(RecordingTask task) => (
  id: task.id,
  platform: task.platform,
  startedAt: task.startedAt,
  state: task.state,
  postProcessing: task.postProcessing,
  enabled: task.enabled,
  isIptv: task.isIptv,
  display: RecordingDisplayState.of(task),
);

final _recorderStructureCache = Expando<List<RecorderTaskStructure>>();
final _recorderListedStructureCache = Expando<List<RecorderTaskStructure>>();

/// The structural task rows one recording centre owns.
@Riverpod(keepAlive: true)
List<RecorderTaskStructure> recorderScopedTaskStructures(Ref ref, RecordingPageScope scope) {
  final tasks = ref.watch(recordingTasksProvider).tasks;
  final next = <RecorderTaskStructure>[
    for (final task in tasks)
      if (task.isIptv == (scope == RecordingPageScope.iptv)) _structureOf(task),
  ];
  final previous = _recorderStructureCache[scope];
  if (previous != null && listEquals(previous, next)) return previous;
  _recorderStructureCache[scope] = next;
  return next;
}

/// The structural live rows under the centre's platform filter.
@Riverpod(keepAlive: true)
List<RecorderTaskStructure> recorderScopedListedTaskStructures(Ref ref, RecordingPageScope scope) {
  final tasks = ref.watch(recorderScopedTaskStructuresProvider(scope));
  if (scope == RecordingPageScope.iptv) return tasks;
  final platformFilter = ref.watch(recorderPlatformFilterProvider);
  final next = platformFilter == kAllPlatforms
      ? tasks
      : <RecorderTaskStructure>[
          for (final task in tasks)
            if (task.platform == platformFilter) task,
        ];
  final previous = _recorderListedStructureCache[scope];
  if (previous != null && listEquals(previous, next)) return previous;
  _recorderListedStructureCache[scope] = next;
  return next;
}

final class _RecorderPageState extends ConsumerState<RecorderPage> {
  _RecorderFilter _filter = _RecorderFilter.all;

  /// How many rows one task page holds.
  static const int _taskPageSize = 20;

  /// The task list's shown page; a filter change starts it again.
  int _taskPage = 1;

  List<_RecorderFilter> get _filters => _filter.forScope(widget.scope);

  RecorderCenterTab get _tab => ref.watch(recorderCenterTabProvider(widget.scope.name));

  @override
  void initState() {
    super.initState();
    if (widget.scope != RecordingPageScope.live) return;
    // The toolbar's word opens the room search picker over this page: a
    // room found there becomes a task. The listener catches a word handed
    // while the page is showing; the post-frame take catches one handed as
    // the page arrives.
    ref.listenManual(recorderSearchHandoffProvider, (_, _) => _takeHandoff());
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeHandoff());
  }

  @override
  void didUpdateWidget(RecorderPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scope != widget.scope) {
      _filter = _RecorderFilter.all;
      _taskPage = 1;
    }
  }

  void _takeHandoff() {
    // The post-frame callback still runs when the first frame ended in a
    // dispose; `widget` and `ref` are dead by then, so the gate comes first.
    if (!mounted) return;
    if (widget.scope != RecordingPageScope.live) return;
    final word = ref.read(recorderSearchHandoffProvider.notifier).take();
    if (word == null || word.isEmpty) return;
    unawaited(showRoomSearchPicker(context, query: word, title: context.t.recorder.searchHint, onPick: _addFromSearch));
  }

  /// Adds the picked room as a task: a live room starts recording now, an
  /// offline one joins the waiting list and starts when the live check
  /// sees it on air — each after the viewer confirms what will happen.
  Future<void> _addFromSearch(LiveRoom room) async {
    final t = context.t;
    final live = room.broadcast.isLiveNow;
    final title = room.content.title.trim().isEmpty ? room.anchor?.name ?? room.ref.roomId : room.content.title;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.recorder.addTitle,
      description: live ? t.recorder.addBodyLive(title: title) : t.recorder.addBodyOffline(title: title),
      confirmLabel: live ? t.recorder.addStartNow : t.recorder.addArm,
      cancelLabel: t.common.cancel,
    );
    if (!confirmed || !mounted) return;
    final id = '${room.ref.platform}:${room.ref.roomId}';
    if (ref.read(recorderEngineProvider).isRecording(id)) {
      showDsToast(context: context, title: t.recorder.addAlreadyRecording, status: DsStatus.info);
      return;
    }
    final settings = ref.read(recordingSettingsProvider);
    final existing = ref.read(recordingTasksProvider).tasks.where((task) => task.id == id).firstOrNull;
    final now = DateTime.now().toUtc();
    // The card keeps naming the streamer and pictures the room even after the
    // room leaves both stores: the snapshot rides on the subscription.
    final anchorName = (room.anchor?.name ?? '').trim();
    final avatarUrl = (room.anchor?.avatarUrl ?? '').trim();
    final coverUrl = room.content.coverUrl.trim();
    if (live) {
      final task =
          existing?.copyWith(
            roomTitle: room.content.title,
            quality: settings.defaultQuality,
            anchorName: anchorName,
            anchorAvatarUrl: avatarUrl,
            coverUrl: coverUrl,
            checkSeconds: settings.schedule.liveCheckSeconds,
            checkBackoff: settings.schedule.checkBackoffEnabled,
            maxCheckSeconds: settings.schedule.maxCheckSeconds,
            state: RecordingTaskState.stopped,
            startedAt: now,
          ) ??
          RecordingTask(
            id: id,
            platform: room.ref.platform,
            roomId: room.ref.roomId,
            roomTitle: room.content.title,
            quality: settings.defaultQuality,
            anchorName: anchorName,
            anchorAvatarUrl: avatarUrl,
            coverUrl: coverUrl,
            checkSeconds: settings.schedule.liveCheckSeconds,
            checkBackoff: settings.schedule.checkBackoffEnabled,
            maxCheckSeconds: settings.schedule.maxCheckSeconds,
            state: RecordingTaskState.stopped,
            startedAt: now,
          );
      await _startNow(task, allowCreate: true);
      return;
    }
    // A take still being joined owns this row: overwriting its state here
    // would pin the row at postProcessing forever (the finish only accepts
    // an ended state) and drop the subscription out of the monitor.
    if (ref.read(recorderEngineProvider).isPostProcessing(id)) {
      showDsToast(context: context, title: t.recorder.stateProcessing, status: DsStatus.info);
      return;
    }
    // The store is shared across windows: a row whose persisted state says
    // recording or post-processing is owned elsewhere — the repository's own
    // beginSession guard rejects the same rows, and overwriting it here
    // would strand the other window's take (every later write is keyed on
    // the startedAt this branch would replace).
    if (existing != null && (existing.state == RecordingTaskState.recording || existing.postProcessing)) {
      showDsToast(
        context: context,
        title: existing.postProcessing ? t.recorder.stateProcessing : t.recorder.addAlreadyRecording,
        status: DsStatus.info,
      );
      return;
    }
    final waiting =
        existing?.copyWith(
          roomTitle: room.content.title,
          quality: settings.defaultQuality,
          enabled: true,
          anchorName: anchorName,
          anchorAvatarUrl: avatarUrl,
          coverUrl: coverUrl,
          checkSeconds: settings.schedule.liveCheckSeconds,
          checkBackoff: settings.schedule.checkBackoffEnabled,
          maxCheckSeconds: settings.schedule.maxCheckSeconds,
          state: RecordingTaskState.waiting,
          startedAt: now,
          // copyWith keeps the old warning; a row re-armed from "the saved
          // file is gone" would wear the badge and drop out of the waiting
          // filter while its card says "start now". (The live branch above
          // keeps its warning — the file really is gone — and a successful
          // start rewrites it.)
          warning: '',
        ) ??
        RecordingTask(
          id: id,
          platform: room.ref.platform,
          roomId: room.ref.roomId,
          roomTitle: room.content.title,
          quality: settings.defaultQuality,
          enabled: true,
          anchorName: anchorName,
          anchorAvatarUrl: avatarUrl,
          coverUrl: coverUrl,
          checkSeconds: settings.schedule.liveCheckSeconds,
          checkBackoff: settings.schedule.checkBackoffEnabled,
          maxCheckSeconds: settings.schedule.maxCheckSeconds,
          state: RecordingTaskState.waiting,
          startedAt: now,
        );
    // The settings notifier is captured while the ref is still alive: the
    // arm's write can outlive the page (tray close mid-await), and the
    // post-landed poller flip below must not read through a dead ref (the
    // same pre-capture the task card's delete uses).
    final settingsNotifier = ref.read(recordingSettingsProvider.notifier);
    try {
      await ref.read(recordingTasksProvider.notifier).add(waiting);
    } on Object catch (error) {
      // The arm never landed: it says so instead of vanishing into the
      // zone (the delete path's same word).
      appLog.forCategory('recorder').warning('task arm failed', fields: {'task': waiting.id, 'error': '$error'});
      if (mounted) showDsToast(context: context, title: t.recorder.saveFailed, status: DsStatus.danger);
      return;
    }
    // Nothing begins a take on its own with the live check off. The flip
    // waits until the arm has actually landed: an action the guards above
    // refused (or a write that failed) must not leave the global poller on.
    if (!settings.schedule.pollingEnabled) {
      settingsNotifier.setPollingEnabled(true);
    }
    if (!mounted) return;
    showDsToast(
      context: context,
      title: t.recorder.addArmed(seconds: ref.read(recordingSettingsProvider).schedule.liveCheckSeconds),
      status: DsStatus.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final live = widget.scope == RecordingPageScope.live;
    final centerTab = _tab;
    final rooms = live ? ref.watch(recorderJoinedRoomsProvider) : const <String, LiveRoom>{};
    // Progress writes belong to the task cards. The files tab must not watch
    // the ticking task list: its tree already refreshes on settled changes.
    final scopedTasks = centerTab == RecorderCenterTab.tasks
        ? ref.watch(recorderScopedTaskStructuresProvider(widget.scope))
        : const <RecorderTaskStructure>[];
    final listed = centerTab == RecorderCenterTab.tasks
        ? ref.watch(recorderScopedListedTaskStructuresProvider(widget.scope))
        : const <RecorderTaskStructure>[];
    final taskPlatforms = recorderPlatformsOf(scopedTasks.map((task) => task.platform), _platformName);
    final counts = <_RecorderFilter, int>{for (final filter in _filters) filter: listed.where(filter.matches).length};
    final recording = [
      for (final task in scopedTasks)
        if (task.state == RecordingTaskState.recording) task,
    ];
    // What the page still owns as a task: a capture running, a room waiting to
    // go live, a session that failed, a join still going — and a saved row whose
    // file is gone, which the library cannot show and is the only way back to
    // 重新合并 or to dropping the record.
    final inset = PageLayoutScope.insetOf(context);
    // The shell decides how the page's width reads (see PageLayoutScope).
    final narrow = PageLayoutScope.isNarrow(context) || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
    final attention = [
      for (final task in listed)
        if (_filter.matches(task)) task,
    ]..sort(_subscriptionOrder);
    final statusFilter = DsTabs<_RecorderFilter>(
      value: _filter,
      semanticLabel: t.recorder.filterLabel,
      // The first tab lines up with the rows under it, and the bar's hairline
      // stops with the tabs instead of running to the window's right edge.
      style: const DsTabsStyle(padding: EdgeInsets.zero, dividerColor: Color(0x00000000)),
      onChanged: (value) => setState(() {
        _filter = value;
        _taskPage = 1;
      }),
      tabs: [
        for (final filter in _filters)
          DsTab(value: filter, label: Text(_filterLabel(t, filter)), count: counts[filter] ?? 0),
      ],
    );
    // The files page's toolbar answers for this module's half of the shared
    // tree, so the takes it counts and filters are the same cut the pane under
    // it lists.
    final scopedLibraryTakes = scopeLibraryTakes(
      ref.watch(recordingLibraryProvider).value ?? const <RecordingTake>[],
      platforms: live ? const {} : const {kIptvRecordingPlatform},
      excluded: live ? const {kIptvRecordingPlatform} : const {},
    );
    final filePlatforms = recorderPlatformsOf(scopedLibraryTakes.map((take) => take.platformId), _platformName);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s16, inset, DsSpace.s12),
          // The centre's two pages on the left, the files page's own verbs on
          // the same line: the filter and the refresh narrow what is under
          // them, so they belong to the page switch rather than to a second
          // band below it.
          child: () {
            final tab = _tab;
            final files = tab == RecorderCenterTab.files;
            final switchRow = DsSegmentedControl<RecorderCenterTab>(
              value: tab,
              onChanged: (value) => ref.read(recorderCenterTabProvider(widget.scope.name).notifier).set(value),
              segments: [
                DsSegment(value: RecorderCenterTab.tasks, label: Text(t.recorder.tabTasks)),
                DsSegment(value: RecorderCenterTab.files, label: Text(t.recorder.tabFiles)),
              ],
            );
            Widget toolbar(double maxWidth) => RecorderLibraryToolbar(
              scopeKey: widget.scope.name,
              platforms: filePlatforms,
              nameOf: _platformName,
              showPlatformFilter: live,
              // The row's own width decides the verbs' dress: the toolbar
              // lands in an Expanded+Align gutter whose measure is not this
              // width, and measuring the gutter folded the verbs twice.
              compact: LiveWindow.isCompact(maxWidth),
            );
            final settingsButton = DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.settings, size: 16),
              onPressed: _openSettings,
              child: Text(t.recorder.settingsOpen),
            );
            // A narrow window keeps one control line: the page switch and,
            // on the files page, the three verbs the row can hold — search,
            // refresh and the filter funnel (the platform wall, the order and
            // the folder ride its panel). The head keeps the settings square
            // alone, so it is never handed wide text buttons.
            if (narrow) {
              final libraryLoading = ref.watch(recordingLibraryProvider).isLoading;
              return PageHeadActionsScope(
                owner: NavigationItem.record,
                actions: [
                  DsButton.icon(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    semanticLabel: t.recorder.settingsOpen,
                    onPressed: _openSettings,
                    icon: const DsIcon(DsIcons.settings, size: 16),
                  ),
                ],
                child: Row(
                  spacing: DsSpace.s8,
                  children: [
                    switchRow,
                    const Spacer(),
                    if (files) ...[
                      DsTooltip(
                        excludeFromSemantics: true,
                        message: t.recorder.searchHint,
                        child: DsButton.icon(
                          variant: DsButtonVariant.secondary,
                          size: DsSize.sm,
                          semanticLabel: t.recorder.searchHint,
                          onPressed: () => unawaited(editRecorderLibrarySearch(context, ref, widget.scope.name)),
                          icon: const DsIcon(DsIcons.search, size: 16),
                        ),
                      ),
                      DsTooltip(
                        excludeFromSemantics: true,
                        message: t.recorder.refresh,
                        child: DsButton.icon(
                          variant: DsButtonVariant.secondary,
                          size: DsSize.sm,
                          semanticLabel: t.recorder.refresh,
                          onPressed: libraryLoading ? null : () => refreshRecorderLibrary(ref),
                          icon: const DsIcon(DsIcons.refreshCw, size: 16),
                        ),
                      ),
                      DsTooltip(
                        excludeFromSemantics: true,
                        message: t.common.filter,
                        child: DsButton.icon(
                          variant: DsButtonVariant.secondary,
                          size: DsSize.sm,
                          semanticLabel: t.common.filter,
                          onPressed: () => unawaited(
                            showRecorderLibraryFilterPanel(
                              context,
                              ref,
                              scopeKey: widget.scope.name,
                              platforms: filePlatforms,
                              nameOf: _platformName,
                              showPlatformFilter: live,
                            ),
                          ),
                          icon: const DsIcon(DsIcons.listFilter, size: 16),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }
            return LayoutBuilder(
              builder: (context, constraints) {
                final dressed = toolbar(constraints.maxWidth);
                if (files && constraints.maxWidth < 720) {
                  return Wrap(
                    spacing: DsSpace.s8,
                    runSpacing: DsSpace.s8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [switchRow, dressed, settingsButton],
                  );
                }
                return Row(
                  spacing: DsSpace.s8,
                  children: [
                    switchRow,
                    if (files)
                      Expanded(
                        child: Align(alignment: AlignmentDirectional.centerEnd, child: dressed),
                      )
                    else
                      const Spacer(),
                    settingsButton,
                  ],
                );
              },
            );
          }(),
        ),
        if (_tab == RecorderCenterTab.tasks)
          Expanded(
            child: _tasksBody(
              inset: inset,
              narrow: narrow,
              statusFilter: statusFilter,
              platforms: taskPlatforms,
              nameOf: _platformName,
              attention: attention,
              total: scopedTasks.length,
              onStopAll: recording.isEmpty ? null : () => unawaited(_stopAll(recording)),
              rooms: rooms,
            ),
          )
        else
          Expanded(
            child: RecorderLibraryPane(
              scopeKey: widget.scope.name,
              showHeading: false,
              // Its verbs ride the page switch's own line, above.
              showToolbar: false,
              platforms: live ? const {} : const {kIptvRecordingPlatform},
              excludedPlatforms: live ? const {kIptvRecordingPlatform} : const {},
              filterByPlatform: live,
              emptyDescription: live ? null : t.recorder.iptvEmptyDescription,
              openRoomLabel: live ? null : t.iptv.openChannel,
              onPlay: (around, take) => unawaited(_playLibraryTake(around, take)),
              onOpenRoom: (take) => unawaited(_openRoomOf(take)),
              platformName: _platformName,
            ),
          ),
      ],
    );
  }

  Widget _tasksBody({
    required double inset,
    required bool narrow,
    required Widget statusFilter,
    required List<String> platforms,
    required String Function(String id) nameOf,
    required List<RecorderTaskStructure> attention,
    required int total,
    required VoidCallback? onStopAll,

    required Map<String, LiveRoom> rooms,
  }) {
    final t = context.t;
    // The platform cut is part of the task list's reading (the scoped
    // provider applies it), so the slot below names it alongside the
    // status filter.
    final platformCut = ref.watch(recorderPlatformFilterProvider);
    // The store's own failure is not an empty list: saying so beats an
    // empty state that reads as "nothing recorded".
    final store = ref.watch(recordingRepositoryProvider);
    final pageCount = math.max(1, (attention.length / _taskPageSize).ceil());
    // The clamp writes back: a shrunken list may pin the view to its last
    // page, and without this the state would keep the stale high page and
    // jump back once the list grows again.
    final page = _taskPage.clamp(1, pageCount);
    if (page != _taskPage) _taskPage = page;
    final shown = attention.skip((page - 1) * _taskPageSize).take(_taskPageSize).toList();
    // The rows take the page's whole width: the table spreads its columns
    // across it, and the cards read as rows of one worklist instead of a
    // column stranded in the window's left half.
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
              // The states with their counts lead, the whole-list actions end.
              // Adding a task is the shell's own search above — it opens the
              // room picker — so the toolbar carries no second field.
              child: Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(child: statusFilter),
                  if (widget.scope == RecordingPageScope.live)
                    RecorderPlatformFilterButton(platforms: platforms, nameOf: nameOf, compact: narrow),
                  _BatchMenu(onStopAll: onStopAll),
                ],
              ),
            ),
            // The rows this page still owns, as the file manager's table on a
            // wide window and the cards on a narrow one. This is the whole
            // tasks page now — the library below became its own page.
            Expanded(
              child: store.isLoading
                  ? const Center(child: SkeletonRows(rows: 5, trailing: false))
                  : store.hasError
                  ? Center(
                      child: DsEmptyState(
                        icon: const DsIcon(DsIcons.circleAlert),
                        title: Text(t.recorder.libraryFailedTitle),
                        description: Text(t.recorder.libraryFailedBody(error: '${store.error}')),
                        actions: [
                          DsButton(
                            variant: DsButtonVariant.secondary,
                            onPressed: () => ref.invalidate(recordingRepositoryProvider),
                            child: Text(t.recorder.refresh),
                          ),
                        ],
                      ),
                    )
                  : attention.isEmpty
                  ? Center(
                      child: DsEmptyState(
                        icon: const DsIcon(DsIcons.video),
                        title: Text(
                          total == 0
                              ? (widget.scope == RecordingPageScope.live
                                    ? t.recorder.emptyTitle
                                    : t.recorder.iptvEmptyTitle)
                              : t.recorder.emptyFilterTitle(status: _filterLabel(t, _filter)),
                        ),
                        description: total == 0
                            ? Text(
                                widget.scope == RecordingPageScope.live
                                    ? t.recorder.emptyDescription
                                    : t.recorder.iptvEmptyDescription,
                              )
                            : null,
                        actions: [
                          if (total > 0)
                            DsButton(
                              variant: DsButtonVariant.secondary,
                              leading: const DsIcon(DsIcons.filter, size: 16),
                              onPressed: () {
                                ref.read(recorderPlatformFilterProvider.notifier).select(kAllPlatforms);
                                setState(() {
                                  _filter = _filters.first;
                                  _taskPage = 1;
                                });
                              },
                              child: Text(t.recorder.filterAll),
                            ),
                          if (total == 0 && widget.scope == RecordingPageScope.live)
                            DsButton(
                              variant: DsButtonVariant.primary,
                              leading: const DsIcon(DsIcons.plus, size: 16),
                              onPressed: () => unawaited(
                                showRoomSearchPicker(
                                  context,
                                  query: '',
                                  title: t.recorder.addTitle,
                                  onPick: _addFromSearch,
                                ),
                              ),
                              child: Text(t.recorder.addTitle),
                            ),
                        ],
                      ),
                    )
                  : Padding(
                      // The safe area rides here too: a lone page hides the
                      // pager below (its inset lives there), and the phone's
                      // glass bar would cover the last task's row.
                      padding: EdgeInsets.fromLTRB(
                        inset,
                        DsSpace.s4,
                        inset,
                        DsSpace.s8 + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: _LiveClock(
                        active: attention.any((task) => task.state == RecordingTaskState.recording),
                        child: (_) => LayoutBuilder(
                          builder: (context, constraints) {
                            final theme = DsTheme.of(context);
                            final colors = theme.colors;
                            final tableMode = constraints.maxWidth >= 760;
                            final showPlatform = constraints.maxWidth >= 860;
                            final rows = [
                              for (final task in shown)
                                ..._taskCards(context, task, rooms, tableMode: tableMode, showPlatform: showPlatform),
                            ];
                            return DecoratedBox(
                              decoration: DsBoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(theme.radii.card),
                                shadows: [DsShadow.innerRing(colors.border)],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(theme.radii.card),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    if (tableMode)
                                      _tasksTableHeader(
                                        context,
                                        showPlatform: showPlatform,
                                        liveScope: widget.scope == RecordingPageScope.live,
                                      ),
                                    Expanded(
                                      child: ListView.separated(
                                        // The filter is part of the slot: it
                                        // re-slices the same worklist, so a
                                        // viewer parked deep over one filter
                                        // must not hold an offset into the
                                        // next filter's shorter reading (the
                                        // search results' slot rule). The
                                        // platform cut rides along for the
                                        // same reason.
                                        key: PageStorageKey(
                                          'recorder-tasks-${widget.scope.name}-${_filter.name}-$platformCut',
                                        ),
                                        itemCount: rows.length,
                                        separatorBuilder: (_, _) => DsLine(color: colors.border),
                                        itemBuilder: (context, index) => rows[index],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
            ),
            // One page needs no pager — the library pane hides its own the
            // same way, and a lone "1 / 1" is noise.
            if (attention.isNotEmpty && pageCount > 1)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  inset,
                  DsSpace.s12,
                  inset,
                  DsSpace.s12 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Center(
                  child: DsPagination(
                    page: page,
                    pageCount: pageCount,
                    onChanged: (next) => setState(() => _taskPage = next),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The playability answers, one disk walk per task row: the open verb and
  /// the two preview verbs read the same answer, and the task table's
  /// re-emits (about once a second while a take writes) hit the cache
  /// instead of re-walking the folder on the UI thread. The key is the
  /// row's own identity facts, so a take that changed — a join renamed it,
  /// the preview deleted its file — walks again.
  final Map<String, String?> _playableCache = {};

  String? _playableOf(RecordingTask task) {
    final key = '${task.id}|${task.filePath}|${task.state.name}';
    if (_playableCache.length > 400) _playableCache.clear();
    return _playableCache.putIfAbsent(key, () => playableFileAt(task.filePath));
  }

  Widget _tasksTableHeader(BuildContext context, {required bool showPlatform, required bool liveScope}) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    Widget label(String text, {double? width, TextAlign align = TextAlign.start}) {
      final child = Text(
        text,
        textAlign: align,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.typography.caption.copyWith(color: colors.textMuted, fontWeight: FontWeight.w500),
      );
      if (width != null) return SizedBox(width: width, child: child);
      return Expanded(child: child);
    }

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
      decoration: BoxDecoration(
        color: colors.control,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        spacing: DsSpace.s12,
        children: [
          label(liveScope ? t.recorder.tabTasks : t.iptv.viewRecordings),
          if (showPlatform) label(t.recorder.filterPlatformGroup, width: 92),
          if (liveScope) label(t.room.recordLabelQuality, width: 108),
          label(t.recorder.columnHeaderStatus, width: 148),
          if (liveScope) label(t.recorder.columnHeaderCheck, width: 64, align: TextAlign.center),
          // The actions column: the widest labelled verb (播放录像 beside the
          // two icon verbs) fits whole, so the row's tail never stripes.
          const SizedBox(width: 168),
        ],
      ),
    );
  }

  /// One task as its table or compact row, with actions bound to the store.
  List<Widget> _taskCards(
    BuildContext context,
    RecorderTaskStructure structure,
    Map<String, LiveRoom> rooms, {
    required bool tableMode,
    required bool showPlatform,
  }) {
    // firstOrNull, not a bare firstWhere: the structure list is derived one
    // frame ahead of the task table it maps over, and a task removed in
    // between must drop its row, not throw.
    final task = ref.read(recordingTasksProvider).tasks.where((item) => item.id == structure.id).firstOrNull;
    if (task == null) return const [];
    final live = !task.isIptv;
    return [
      _TaskCard(
        task: task,
        room: rooms[task.id] ?? rooms['${task.platform.toLowerCase()}:${task.roomId.trim()}'],
        platformName: _platformName(task.platform),
        tableMode: tableMode,
        showPlatform: showPlatform,
        canPreview: _canPreview,
        isRecording: (id) => ref.read(recorderEngineProvider).isRecording(id),
        onOpenRoom: (task) => unawaited(_openRecordingSource(task.platform, task.roomId)),
        onDelete: (task) => unawaited(_deleteTask(task)),
        onSchedule: live ? (task) => unawaited(_editSchedule(task)) : null,
        onEditQuality: live ? (task) => unawaited(_editQuality(task)) : null,
        onToggleWatch: live ? (task) => unawaited(_setWatched(task, watched: !task.enabled)) : null,
        onStop: (task) => unawaited(_stop(task.id)),
        onStartNow: live ? (task) => unawaited(_startNow(task)) : null,
        onCancelProcessing: (task) => unawaited(_cancelProcessing(task.id)),
        onRetryJoin: (task) => unawaited(_retryJoin(task)),
        onPreview: (task) => unawaited(_openPreview(task)),
        onPlayExternal: (task) => unawaited(_playExternal(task)),
      ),
    ];
  }

  /// Lets the user choose the recording quality for an individual room task:
  /// fetches live qualities when available, falling back to standard presets.
  Future<void> _editQuality(RecordingTask task) async {
    final t = context.t;
    final defaultQuality = ref.read(recordingSettingsProvider).defaultQuality;
    final choices = <String>[];
    final site = ref.read(sitesProvider).getById(task.platform);
    final roomProvider = site?.capability<LiveRoomProvider>();
    final playbackProvider = site?.capability<LivePlaybackProvider>();
    if (roomProvider != null && playbackProvider != null) {
      try {
        final roomAnswer = await roomProvider.getRoom(task.roomId).timeout(const Duration(seconds: 4));
        final liveRoom = roomAnswer.fold((_) => null, (value) => value);
        if (liveRoom != null && liveRoom.broadcast.isLiveNow) {
          final qAnswer = await playbackProvider.getQualities(room: liveRoom).timeout(const Duration(seconds: 4));
          final liveQualities = qAnswer.fold((_) => const <LivePlayQuality>[], (value) => value);
          for (final q in liveQualities) {
            final label = q.label.trim();
            if (label.isNotEmpty) choices.add(label);
          }
        }
      } on Object {
        // Offline or slow lookup: fall back cleanly to preset choices.
      }
    }
    if (choices.isEmpty) choices.addAll(kPreferredResolutionChoices);
    final current = task.quality.trim();
    final seen = <String>{};
    final unique = <String>[
      if (current.isNotEmpty && seen.add(current)) current,
      for (final label in choices)
        if (seen.add(label)) label,
    ];
    if (!mounted) return;
    final picked = await showChoiceDialog<String>(
      context: context,
      title: t.room.recordLabelQuality,
      value: current,
      options: [
        DsSelectOption(value: '', label: '${t.recorder.qualityBest} ($defaultQuality)'),
        for (final label in unique) DsSelectOption(value: label, label: label),
      ],
    );
    if (picked == null || !mounted) return;
    // The picked quality lands on the row as it is now, not on the snapshot
    // the picker opened with: fetching the choices waits on the network, and
    // a capture the monitor started in between must not be written back over.
    // The session mark tells the two apart — a whole-row save whose snapshot
    // predates the capture's `beginSession` would replace the startedAt every
    // later engine write is keyed on, and the fresh take would tear itself
    // down unwritten (the same refusal _addFromSearch makes).
    final row = ref.read(recordingTasksProvider).tasks.where((item) => item.id == task.id).firstOrNull;
    if (row == null) return;
    if (!row.startedAt.isAtSameMomentAs(task.startedAt)) {
      showDsToast(
        context: context,
        title: row.postProcessing ? t.recorder.stateProcessing : t.recorder.addAlreadyRecording,
        status: DsStatus.info,
      );
      return;
    }
    try {
      await ref.read(recordingTasksProvider.notifier).add(row.copyWith(quality: picked));
    } on Object catch (error) {
      // The pick never landed: it says so instead of vanishing into the
      // zone (the delete path's same word).
      appLog.forCategory('recorder').warning('quality edit failed', fields: {'task': row.id, 'error': '$error'});
      if (mounted) showDsToast(context: context, title: t.recorder.saveFailed, status: DsStatus.danger);
    }
  }

  /// Plays a library take through the entry every recording centre shares.
  Future<void> _playLibraryTake(List<RecordingTake> around, RecordingTake take) =>
      playRecordingTake(context, ref, around: around, take: take, platformName: _platformName);

  /// The room or channel a take was made in. A hand-dropped file the store
  /// never made a row for has no source to open.
  Future<void> _openRoomOf(RecordingTake take) async {
    final row = take.task;
    if (row == null) return;
    await _openRecordingSource(row.platform, row.roomId);
  }

  Future<void> _openRecordingSource(String platform, String roomId) async {
    if (platform != kIptvRecordingPlatform) {
      await openRoom(context, platform: platform, roomId: roomId);
      return;
    }
    final t = context.t;
    try {
      final library = await ref.read(iptvLibraryProvider.future);
      final channel = library.channelById(roomId);
      if (!mounted) return;
      if (channel == null) {
        showDsToast(context: context, title: t.iptv.playerChannelMissing, status: DsStatus.warning);
        return;
      }
      unawaited(context.push(RouteNames.iptvPlay.replaceFirst(':channelId', channel.id)));
    } on Object {
      if (mounted) {
        showDsToast(context: context, title: t.iptv.playerChannelMissing, status: DsStatus.warning);
      }
    }
  }

  /// Turns a room's watch switch on or off. A take already running is left to
  /// its own stop: pausing decides whether the next live check begins one.
  Future<void> _setWatched(RecordingTask task, {required bool watched}) async {
    try {
      await ref.read(recordingTasksProvider.notifier).setEnabled(task.id, enabled: watched);
    } on Object catch (error) {
      // The row keeps its previous switch; a store write failing is rare,
      // but it says so — to the viewer too, the same word every other save
      // on this page uses, not just to the log.
      appLog.forCategory('recorder').warning('watch toggle failed', fields: {'task': task.id, 'error': '$error'});
      if (mounted) showDsToast(context: context, title: context.t.recorder.saveFailed, status: DsStatus.danger);
    }
  }

  /// Deletes a task. A capture this window is running stops first: a row
  /// that goes while its capture lives would leave a recording no surface
  /// can stop, and the library's delete would walk a folder the writer is
  /// still filling.
  Future<void> _deleteTask(RecordingTask task) async {
    final engine = ref.read(recorderEngineProvider);
    // The stop's await runs seconds on a long take; a viewer leaving the
    // page in that window must not turn the delete into a dead ref read.
    final tasks = ref.read(recordingTasksProvider.notifier);
    final claims = ref.read(appPathsProvider).recordingClaims;
    if (engine.isRecording(task.id)) {
      final failure = await engine.stop(task.id);
      if (failure != null) {
        // The writer is still on the air: removing the row now would
        // strand a capture no surface can stop, so say why and keep it.
        if (mounted) {
          showDsToast(context: context, title: recorderFailureText(context.t, failure), status: DsStatus.danger);
        }
        return;
      }
    }
    if (engine.isPostProcessing(task.id)) {
      if (mounted) showDsToast(context: context, title: context.t.recorder.stateProcessing, status: DsStatus.info);
      return;
    }
    // The engine table is this window's truth only: the same claim probe the
    // library's deleteTake uses — a claim that cannot be taken means another
    // window is capturing, and deleting the row would mute every surface
    // here while that writer runs on with nowhere to stop it. Held across
    // the remove, like deleteTake holds it across the folder walk: an
    // engine.start racing the delete in another window meets the claim and
    // refuses, instead of starting a capture the row is losing.
    final probe = await acquireRecordingClaim(claims, task.id);
    if (probe == null) {
      if (mounted) {
        showDsToast(
          context: context,
          title: recorderFailureText(context.t, 'recording-busy'),
          status: DsStatus.warning,
        );
      }
      return;
    }
    try {
      await tasks.remove(task.id);
    } on Object catch (error) {
      appLog.forCategory('recorder').warning('task delete failed', fields: {'task': task.id, 'error': '$error'});
      if (mounted) {
        showDsToast(context: context, title: context.t.recorder.deleteFailed, status: DsStatus.danger);
      }
    } finally {
      await releaseRecordingClaim(probe);
    }
  }

  /// Ends a running capture; its finished segments stay, and the task's
  /// saved state arrives through the store the page already watches.
  Future<void> _stop(String taskId) async {
    final failure = await ref.read(recorderEngineProvider).stop(taskId);
    if (!mounted) return;
    showDsToast(
      context: context,
      title: failure == null ? context.t.recorder.stateSaved : recorderFailureText(context.t, failure),
      status: failure == null ? DsStatus.success : DsStatus.danger,
    );
  }

  /// The recorder's settings live on the settings surface: the header action
  /// opens that page with the recording category chosen, the same page the
  /// sidebar reaches, instead of a dialog over this one.
  void _openSettings() {
    openSettingsSectionStandalone(context, ref, SettingsSection.recording);
  }

  /// Cancels the take's running join/transcode; the files it already has stay.
  Future<void> _cancelProcessing(String taskId) async {
    final cancelled = await ref.read(recorderEngineProvider).cancelFinalize(taskId);
    if (!cancelled || !mounted) return;
    showDsToast(context: context, title: context.t.recorder.cancelProcessingRequested, status: DsStatus.info);
  }

  /// Runs the post-recording steps again on a take the app never finished.
  ///
  /// The engine reads the folder back — its manifest and journals say which
  /// segments are closed — and joins, transcodes and renames it exactly as a
  /// normal stop would, so the card shows the work with its own progress and
  /// the cancel item. Only a refusal needs saying here, and the engine names
  /// the reason.
  Future<void> _retryJoin(RecordingTask task) async {
    final t = context.t;
    String? failure;
    try {
      failure = await ref.read(recorderEngineProvider).retryFinalize(task);
    } on Object catch (error) {
      // The engine's own refusals come back as codes; a thrown one (a
      // closed store under the begin) lands here as the generic line
      // instead of an unhandled zone error.
      appLog.forCategory('recorder').warning('retry join threw', fields: {'task': task.id, 'error': '$error'});
      failure = 'retry-failed';
    }
    if (!mounted) return;
    if (failure == null) {
      showDsToast(context: context, title: t.recorder.retryJoinStarted, status: DsStatus.info);
      return;
    }
    final message = switch (failure) {
      'busy' => t.recorder.retryJoinBusy,
      'gone' => t.recorder.retryJoinGone,
      'nothing' => t.recorder.retryJoinNothing,
      // The engine's own sentences (a closed store, a capture verb's
      // refusal) have words here; an unknown one falls to the generic
      // failure line rather than a raw dump.
      _ => recorderFailureText(t, failure),
    };
    showDsToast(context: context, title: message, status: DsStatus.warning);
  }

  /// Whether the card's take can open in either player: a settled task whose
  /// take still exists. A running capture is a folder of open segments, not
  /// something to watch.
  bool _canPreview(RecordingTask task) {
    if (task.postProcessing || task.state == RecordingTaskState.recording) return false;
    // A folder that only holds the archive (its video deleted from the
    // preview) has nothing to play, however much it still exists.
    return _playableOf(task) != null;
  }

  /// Opens the built-in preview on [task]'s take, with the centre's other
  /// takes listed beside it — the finished picture first, the folder's
  /// segments when the join never ran.
  Future<void> _openPreview(RecordingTask task) async {
    final t = context.t;
    final items = _previewItems();
    final index = items.indexWhere((item) => item.id == task.id);
    // A take whose files disappeared between the card's build and the tap is
    // said so, not silently replaced by a neighbour in the list.
    if (index < 0) {
      showDsToast(context: context, title: t.recorder.previewUnavailable, status: DsStatus.warning);
      return;
    }
    await openMediaPreview(
      context,
      title: t.recorder.previewTitle,
      items: items,
      initialIndex: index,
      // A take whose file the viewer deleted from the preview is no longer
      // a saved recording: the row says so instead of still reading 已保存
      // over a file that is gone. The entry stays — the take's folder may
      // still hold the chat sidecars and the archived segments.
      onDeleted: (item) async {
        // The deletion's writes wait on file work; the preview (or the whole
        // page) can be gone by the time they land, so the notifier is
        // captured while the ref is still alive — the same pre-capture the
        // library pane's delete uses.
        final tasks = ref.read(recordingTasksProvider.notifier);
        final row = ref.read(recordingTasksProvider).tasks.where((task) => task.id == item.id).firstOrNull;
        if (row == null || !taskOwnsFile(row, item.path)) return;
        // The row keeps naming the take's folder, so 打开文件夹 still works
        // on what is left in it. Both writes sit behind the same net: a
        // closed store throws now, and the preview covering the page leaves
        // no toast surface — the log line is the word.
        try {
          if (row.state == RecordingTaskState.stopped) {
            await tasks.setStopped(
              item.id,
              expectedStartedAt: row.startedAt,
              filePath: row.takeDirectory,
              bytes: 0,
              warning: kRecordingFileDeletedWarning,
            );
          } else {
            // A waiting or failed row keeps its own state — only the gone
            // file's record clears. A file-deleted verdict here would read
            // over a subscription that is about to start.
            await tasks.add(row.copyWith(filePath: row.takeDirectory, bytes: 0));
          }
        } on Object catch (error) {
          appLog
              .forCategory('recorder')
              .warning('preview delete record failed', fields: {'task': item.id, 'error': '$error'});
        }
      },
    );
  }

  /// Hands the tapped take to the system's own player, files it cannot name
  /// included (the built-in preview is the other door).
  Future<void> _playExternal(RecordingTask task) async {
    // The cache, not a fresh walk: the task table's re-emits keep it warm,
    // and a per-tap listSync+stat over a many-segment folder is a frame
    // hitch the page's own convention already avoids (the playable rows'
    // rule).
    final file = _playableOf(task);
    if (file == null) {
      showDsToast(context: context, title: context.t.recorder.previewUnavailable, status: DsStatus.warning);
      return;
    }
    await openDownloadedPath(context, file);
  }

  /// Every settled take that holds a file a player can open, in the store's
  /// order — the same construction the IPTV page runs over its own filter of
  /// the shared task library, so the two doors cannot drift.
  List<MediaPreviewItem> _previewItems() => recordingPreviewItems(
    ref.read(recorderScopedTasksProvider(widget.scope)),
    platformName: (task) => _platformName(task.platform),
  );

  /// Stops every capture the engine is writing.
  ///
  /// Each take ends as a user stop, so its segments stay and its join runs the
  /// way the card's own stop would. A row the engine does not hold is skipped
  /// rather than faked: another window owns that session and its files.
  Future<void> _stopAll(List<RecorderTaskStructure> recording) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.recorder.stopAllTitle,
      description: t.recorder.stopAllBody(count: recording.length),
      confirmLabel: t.recorder.stopAll,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final engine = ref.read(recorderEngineProvider);
    var stopped = 0;
    String? failure;
    for (final task in recording) {
      if (!engine.isRecording(task.id)) continue;
      try {
        final error = await engine.stop(task.id);
        if (error == null) {
          stopped++;
        } else {
          failure = error;
        }
      } on Object catch (error) {
        failure = error.toString();
      }
    }
    if (!mounted) return;
    showDsToast(
      context: context,
      title: failure == null
          ? t.recorder.stopAllDone(count: stopped)
          : t.recorder.stopAllPartial(count: stopped, error: recorderFailureText(t, failure)),
      status: failure == null ? DsStatus.success : DsStatus.warning,
    );
  }

  /// Starts a waiting/stopped task now, ignoring its schedule window.
  ///
  /// This is the manual override a viewer uses when they know the room is live:
  /// it resolves the current line exactly as the monitor does and hands it to
  /// the engine.
  Future<void> _startNow(RecordingTask task, {bool allowCreate = false}) async {
    final t = context.t;
    final site = ref.read(sitesProvider).getById(task.platform);
    if (site == null) {
      showDsToast(
        context: context,
        title: t.recorder.startNowFailed(error: task.platform),
        status: DsStatus.danger,
      );
      return;
    }
    try {
      final stream = await resolveRecordableStream(
        site: site,
        platform: task.platform,
        roomId: task.roomId,
        qualityLabel: task.quality,
      ).timeout(const Duration(seconds: 20));
      if (!mounted) return;
      final failure = await ref
          .read(recorderEngineProvider)
          .start(
            task,
            stream.line,
            room: stream.room,
            danmaku: site.capability<LiveDanmakuProvider>(),
            allowCreate: allowCreate,
          );
      if (!mounted) return;
      showDsToast(
        context: context,
        title: failure == null
            ? t.recorder.startNowStarted
            : failure == 'custom-ca'
            ? t.recorder.startNowCaFailed
            : failure == 'recording-busy'
            ? t.recorder.startNowBusyOther
            // The engine's own verbs have words; an unknown one falls to
            // the generic failure line rather than a raw code.
            : recorderFailureText(t, failure),
        status: failure == null ? DsStatus.success : DsStatus.danger,
      );
    } on NoRecordableStream catch (error) {
      if (!mounted) return;
      showDsToast(
        context: context,
        title: error.reason == 'offline' ? t.recorder.startNowOffline : t.recorder.startNowNoStream,
        status: DsStatus.warning,
      );
    } on TimeoutException {
      if (mounted) showDsToast(context: context, title: t.recorder.startNowTimeout, status: DsStatus.warning);
    } on Object catch (error) {
      if (mounted) {
        // A thrown failure's toString carries Exception prefixes and
        // internals; the mapped vocabulary keeps the toast readable.
        showDsToast(context: context, title: recorderFailureText(t, '$error'), status: DsStatus.danger);
      }
    }
  }

  /// Opens the take's schedule editor and saves the window it returns.
  Future<void> _editSchedule(RecordingTask task) async {
    final draft = await showAppPanel<_ScheduleDraft>(
      context: context,
      builder: (context) => _RoomSettingsPanel(task: task),
    );
    if (draft == null || !mounted) return;
    final days = draft.days.toList()..sort();
    // The panel's confirmed window lands on the row as it is now, not on
    // the snapshot the panel opened with: a capture the monitor started in
    // between must not be written back over. The session mark tells the two
    // apart — writing a pre-capture snapshot would replace the startedAt
    // every later engine write keys on, stranding the take (the same
    // refusal _addFromSearch makes). Same-session edits (a window tightened
    // while the capture runs) still land.
    final current = ref.read(recordingTasksProvider).tasks.where((item) => item.id == task.id).firstOrNull;
    if (current == null) return;
    if (!current.startedAt.isAtSameMomentAs(task.startedAt)) {
      showDsToast(
        context: context,
        title: current.postProcessing ? t.recorder.stateProcessing : t.recorder.addAlreadyRecording,
        status: DsStatus.info,
      );
      return;
    }
    try {
      await ref
          .read(recordingTasksProvider.notifier)
          .add(
            current.copyWith(
              enabled: draft.check,
              scheduleEnabled: draft.enabled,
              scheduleDays: days.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : days,
              scheduleStartMinutes: draft.start,
              scheduleEndMinutes: draft.end,
              stopAtWindowEnd: draft.stopAtEnd,
              checkSeconds: draft.checkSeconds,
              checkBackoff: draft.checkBackoff,
              maxCheckSeconds: draft.maxCheckSeconds,
            ),
          );
    } on Object catch (error) {
      // The schedule never landed: it says so instead of vanishing into
      // the zone (the delete path's same word).
      appLog.forCategory('recorder').warning('schedule edit failed', fields: {'task': current.id, 'error': '$error'});
      if (mounted) showDsToast(context: context, title: context.t.recorder.saveFailed, status: DsStatus.danger);
      return;
    }
    if (!mounted) return;
    showDsToast(context: context, title: context.t.recorder.scheduleSaved, status: DsStatus.success);
  }

  /// A platform id's display name, or the id itself when the registry
  /// does not know it (a task from a site since removed).
  String _platformName(String id) {
    if (id == kIptvRecordingPlatform) return context.t.common.moduleIptv;
    final site = ref.read(sitesProvider).getById(id);
    return site == null ? id : localizedSiteName(site);
  }
}

/// Rebuilds its child every second while a take is being written: the clock
/// and the rate move with the wall, not with the ten-second status write.
final class _LiveClock extends StatefulWidget {
  const _LiveClock({required this.active, required this.child});

  final bool active;
  final WidgetBuilder child;

  @override
  State<_LiveClock> createState() => _LiveClockState();
}

final class _LiveClockState extends State<_LiveClock> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_LiveClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  void _sync() {
    _timer?.cancel();
    _timer = widget.active
        ? Timer.periodic(const Duration(seconds: 1), (_) {
            if (mounted) setState(() {});
          })
        : null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child(context);
}

/// The resolution a quality name carries ("1080P", "原画 1080p"), or null when
/// the name says nothing a viewer can measure.
String? resolutionOf(String quality) {
  final match = RegExp(r'(\d{3,4})\s*[pP]').firstMatch(quality);
  return match == null ? null : '${match.group(1)}P';
}

/// Everything the card no longer draws: the take's figures, where its file is
/// and the room's check cadence. A panel on a window, a sheet on a phone.
final class _TaskDetailsPanel extends ConsumerWidget {
  const _TaskDetailsPanel({required this.task, required this.room});

  final RecordingTask task;
  final LiveRoom? room;

  /// The guarded verb the card's switch uses: a store write failing here
  /// says so in the log instead of vanishing into the zone while the
  /// switch reverts — and to the viewer too, the page's own twin of the
  /// verb toasts the same word, not just the log.
  Future<void> _setWatched(BuildContext context, WidgetRef ref, RecordingTask row, {required bool watched}) async {
    try {
      await ref.read(recordingTasksProvider.notifier).setEnabled(row.id, enabled: watched);
    } on Object catch (error) {
      appLog.forCategory('recorder').warning('watch toggle failed', fields: {'task': row.id, 'error': '$error'});
      if (context.mounted) {
        showDsToast(context: context, title: context.t.recorder.saveFailed, status: DsStatus.danger);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    // The switch lives here too, so the panel follows the store instead of
    // the snapshot it opened with: turning the check on outside this panel
    // must not leave this copy reading the old value.
    final task = ref.watch(
      recordingTasksProvider.select(
        (state) => state.tasks.where((item) => item.id == this.task.id).firstOrNull ?? this.task,
      ),
    );
    // Media time over the wall clock: a stalled stream writes fewer bytes
    // than the clock says, and the length and the average should say what
    // landed. The clock stays for the running indicator's own line.
    final mediaTime = task.durationMs > 0 ? Duration(milliseconds: task.durationMs) : null;
    final liveElapsed = mediaTime ?? (task.isRunning ? DateTime.now().difference(task.startedAt) : Duration.zero);
    final size = task.bytes > 0 ? formatRecordingBytes(task.bytes) : t.recorder.statSavedEmpty;
    final bitrate = task.bytes > 0 && liveElapsed.inSeconds > 0 ? formatRecordingBitrate(task.bytes, liveElapsed) : '—';
    final fps = task.frameRate > 0 ? task.frameRate : task.liveFps;
    // One line: the pixel size, then the rate. "1920 × 1080" beside
    // "1080P 60 FPS" repeated the height and wrapped in the middle of a
    // number.
    final spec = task.videoWidth > 0 && task.videoHeight > 0
        ? '${task.videoWidth}×${task.videoHeight}${fps > 0 ? ' · ${fps.round()} FPS' : ''}'
        : (resolutionOf(task.quality) ?? (task.quality.isNotEmpty ? task.quality : t.recorder.qualityBest));
    final codec = [
      if (task.videoCodec.isNotEmpty) task.videoCodec.toUpperCase(),
      if (task.audioCodec.isNotEmpty) task.audioCodec.toUpperCase(),
    ].join(' · ');
    final saved = (task.filePath ?? '').trim();
    final section = recorderPanelSectionStyle(context);
    return _LiveClock(
      active: task.isRunning,
      child: (_) => AppPanel(
        title: Text(t.recorder.detailsTitle),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s16,
          children: [
            DsListSection(
              style: section,
              header: Text(t.recorder.detailsMetrics),
              children: [
                DsListRow(
                  title: Text(t.recorder.columnDuration),
                  detail: Text(liveElapsed > Duration.zero ? formatRecordingDuration(liveElapsed) : '—'),
                ),
                DsListRow(title: Text(t.recorder.columnBitrate), detail: Text(bitrate)),
                DsListRow(title: Text(t.recorder.statProfile), detail: Text(spec)),
                if (codec.isNotEmpty) DsListRow(title: Text(t.recorder.statCodec), detail: Text(codec)),
                DsListRow(
                  title: Text(t.recorder.statSaved),
                  detail: Text(
                    savingNote(
                      task: task,
                      size: size,
                      empty: t.recorder.statSavedEmpty,
                      segments: t.recorder.segmentsCount(count: task.segments),
                    ),
                  ),
                ),
                if (task.droppedFrames > 0)
                  DsListRow(
                    title: Text(t.recorder.stateRecording),
                    detail: Text(t.recorder.droppedFramesNote(count: task.droppedFrames)),
                  ),
              ],
            ),
            DsListSection(
              style: section,
              header: Text(t.recorder.detailsLocation),
              children: [
                DsListRow(
                  title: Text(t.recorder.saveLocation),
                  detail: Text(saved.isEmpty ? t.recorder.saveDirTitle : saved),
                  trailing: saved.isEmpty
                      ? null
                      : DsButton.icon(
                          variant: DsButtonVariant.ghost,
                          size: DsSize.sm,
                          onPressed: () => unawaited(openSavedLocation(context, saved)),
                          icon: const DsIcon(DsIcons.folderOpen, size: 16),
                          semanticLabel: t.recorder.openFolder,
                        ),
                ),
                if (task.endedAt != null || task.bytes > 0)
                  DsListRow(
                    title: Text(t.recorder.statLatest),
                    detail: Text(
                      t.recorder.lastRecordingAt(time: formatRecordingMoment(task.endedAt ?? task.startedAt)),
                    ),
                  ),
              ],
            ),
            if (!task.isIptv)
              DsListSection(
                style: section,
                header: Text(t.recorder.liveCheckGroup),
                children: [
                  DsListRow(
                    title: Text(t.recorder.roomCheckTitle),
                    trailing: DsSwitch(
                      value: task.enabled,
                      onChanged: (value) => unawaited(_setWatched(context, ref, task, watched: value)),
                      semanticLabel: t.recorder.roomCheckTitle,
                    ),
                  ),
                  DsListRow(
                    title: Text(t.recorder.liveCheckSecondsTitle),
                    detail: Text(t.recorder.checkEvery(seconds: task.checkSeconds)),
                  ),
                  DsListRow(
                    title: Text(t.recorder.statProfile),
                    detail: Text(task.quality.isNotEmpty ? task.quality : t.recorder.qualityBest),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Opens the folder a finished take lies in, saying so plainly when the
/// drive no longer holds it — the take was moved or deleted under the
/// sheet, and OpenFile would only guess.
Future<void> openSavedLocation(BuildContext context, String saved) async {
  // The stored path is the take's folder, or the one file the post-recording
  // steps wrote inside it — always `<name>.mp4` (the task's own folder
  // reading tests the extension for the same reason). With "auto merge" off
  // the path names the folder itself, and dirname would open its parent.
  final folder = saved.toLowerCase().endsWith('.mp4') ? p.dirname(saved) : saved;
  if (Directory(folder).existsSync()) {
    await openDownloadedPath(context, folder, failedTitle: context.t.recorder.openFolderFailed);
    return;
  }
  if (context.mounted) {
    showDsToast(context: context, title: context.t.recorder.openFolderFailed, status: DsStatus.danger);
  }
}

/// How the saved file reads in the panel: its size, then the container and the
/// segment count while the take is still being written.
String savingNote({required RecordingTask task, required String size, required String empty, String? segments}) {
  final container = task.container.toUpperCase();
  if (task.bytes <= 0) return empty;
  if (task.isRunning && task.segments > 0 && segments != null) return '$size · $container · $segments';
  return container.isEmpty ? size : '$size · $container';
}

/// The list's order: a room being recorded first, then a room being finished,
/// then the ones waiting for their next live stream, then a failed last take,
/// and the paused rooms last. Ties keep the newest session on top.
int _subscriptionOrder(RecorderTaskStructure a, RecorderTaskStructure b) {
  final byRank = a.display.sortRank.compareTo(b.display.sortRank);
  return byRank != 0 ? byRank : b.startedAt.compareTo(a.startedAt);
}

/// A filter's word, without its count.
String _filterLabel(Translations t, _RecorderFilter filter) => switch (filter) {
  _RecorderFilter.all => t.recorder.filterAll,
  _RecorderFilter.recording => t.recorder.filterRecording,
  _RecorderFilter.waiting => t.recorder.filterWaiting,
  _RecorderFilter.paused => t.recorder.filterPaused,
  _RecorderFilter.saved => t.recorder.stateSaved,
  _RecorderFilter.failed => t.recorder.filterFailed,
};

/// One recording task as a list card: the room's cover (the platform's
/// letter when it has none), the streamer and room title, the platform and
/// audience line, the state's badge with the session's size, and the "⋮"
/// menu.
///
/// The card's room facts come from the follows/history snapshots; a task
/// whose room is stored in neither keeps its title and platform and shows
/// the letter tile.
final class _TaskCard extends ConsumerWidget {
  const _TaskCard({
    required this.task,
    required this.room,
    required this.platformName,
    required this.tableMode,
    required this.showPlatform,
    required this.canPreview,
    required this.isRecording,
    required this.onOpenRoom,
    required this.onDelete,
    required this.onSchedule,
    required this.onEditQuality,
    required this.onToggleWatch,
    this.onStop,
    this.onCancelProcessing,
    this.onStartNow,
    this.onRetryJoin,
    this.onPreview,
    this.onPlayExternal,
  });

  final RecordingTask task;
  final LiveRoom? room;
  final String platformName;
  final bool tableMode;
  final bool showPlatform;
  final bool Function(RecordingTask task) canPreview;
  final bool Function(String taskId) isRecording;

  final void Function(RecordingTask task) onOpenRoom;
  final void Function(RecordingTask task) onDelete;
  final void Function(RecordingTask task)? onSchedule;
  final void Function(RecordingTask task)? onEditQuality;
  final void Function(RecordingTask task)? onToggleWatch;
  final void Function(RecordingTask task)? onStop;
  final void Function(RecordingTask task)? onCancelProcessing;
  final void Function(RecordingTask task)? onStartNow;
  final void Function(RecordingTask task)? onRetryJoin;
  final void Function(RecordingTask task)? onPreview;
  final void Function(RecordingTask task)? onPlayExternal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final task = ref.watch(
      recordingTasksProvider.select(
        (state) => state.tasks.where((item) => item.id == this.task.id).firstOrNull ?? this.task,
      ),
    );
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final platformIcon = localizedSiteIcon(ref.watch(sitesProvider).getById(task.platform), size: 14);
    // The live stores win; the snapshot stored with the subscription answers
    // when the room is in neither of them, so the card always names the
    // streamer and pictures the room.
    final liveAnchor = (room?.anchor?.name ?? '').trim();
    final storedTitle = task.roomTitle.trim();
    final liveTitle = (room?.content.title ?? '').trim();
    final title = storedTitle.isNotEmpty ? storedTitle : (liveTitle.isNotEmpty ? liveTitle : task.roomId);
    final anchor = liveAnchor.isNotEmpty ? liveAnchor : task.anchorName.trim();
    final liveAvatar = (room?.anchor?.avatarUrl ?? '').trim();
    final avatarUrl = liveAvatar.isNotEmpty ? liveAvatar : task.anchorAvatarUrl.trim();
    final liveCover = (room?.content.coverUrl ?? '').trim();
    // An IPTV subscription names a channel, not a room: its tile is the
    // channel's logo as the library holds it today — a logo corrected by a
    // re-import arrives here without touching the subscription — with the
    // snapshot the task kept as the answer when the channel is gone.
    final iptvCover = task.isIptv ? _iptvChannelLogo(ref) : '';
    final cover = liveCover.isNotEmpty
        ? liveCover
        : iptvCover.isNotEmpty
        ? iptvCover
        : task.coverUrl.trim();
    // Media time is what the take captured; a session that has not reported
    // yet falls back to the wall clock, so the length, the size and the rate
    // read while it is still writing.
    final recorded = Duration(milliseconds: task.durationMs);
    final elapsed = task.isRunning && recorded == Duration.zero ? DateTime.now().difference(task.startedAt) : recorded;
    // The card and the details panel tell one story: media time even while
    // running. A stalled stream measured by the wall clock would inflate
    // the length beside a byte count that stopped moving.
    // A room that has already recorded keeps its last take's moment on the
    // card; a fresh subscription has none to name.
    final lastRun = task.isRunning || (task.endedAt == null && task.bytes == 0)
        ? ''
        : t.recorder.lastRecordingAt(time: formatRecordingMoment(task.endedAt ?? task.startedAt));
    final processing = task.postProcessing;
    final fileDeleted = _fileDeleted;
    final recording = task.isRunning && !processing;
    final failed = task.state == RecordingTaskState.failed && !processing;
    final live = !task.isIptv;
    final area = (room?.area?.areaName ?? '').trim();
    final liveElapsed = elapsed;
    final segmentSeconds = ref.watch(recordingSettingsProvider).segmentSeconds;
    final segmentMinutes = segmentSeconds <= 0 ? 0 : (segmentSeconds / 60).ceil();
    final segment = liveElapsed <= Duration.zero || segmentMinutes <= 0
        ? ''
        : t.recorder.segmentProgress(count: liveElapsed.inSeconds ~/ segmentSeconds + 1, minutes: segmentMinutes);
    final display = RecordingDisplayState.of(task);
    final statusText = display.word(
      context,
      joinPercent: processing && task.postProcessingProgress >= 0
          ? (task.postProcessingProgress.clamp(0.0, 1.0) * 100).round()
          : null,
    );
    final statusTone = display.tone;
    final statusNote = recording
        ? [
            if (liveElapsed > Duration.zero) formatRecordingDuration(liveElapsed),
            if (task.bytes > 0) formatRecordingBytes(task.bytes),
            if (segment.isNotEmpty) segment,
          ].join(' · ')
        : (lastRun.isNotEmpty ? lastRun : (fileDeleted ? t.recorder.warningFileDeleted : ''));
    final preview = canPreview(task);
    final stop = recording && isRecording(task.id) ? onStop : null;
    final cancelProcessing = processing ? onCancelProcessing : null;
    final startNow = live && !processing && task.state != RecordingTaskState.recording ? onStartNow : null;
    final retryJoin = !processing && task.state != RecordingTaskState.recording && (task.filePath ?? '').isNotEmpty
        ? onRetryJoin
        : null;
    final openPreview = preview ? onPreview : null;
    final playExternal = preview ? onPlayExternal : null;
    final schedule = onSchedule;
    final editQuality = onEditQuality;
    final qualityLabel = task.quality.trim().isNotEmpty ? task.quality.trim() : t.recorder.qualityBest;
    final Widget? action = processing && cancelProcessing != null
        ? DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.xs,
            leading: const DsIcon(DsIcons.x, size: 13),
            onPressed: () => cancelProcessing(task),
            child: Text(t.recorder.cancelProcessing),
          )
        : recording && stop != null
        ? DsButton(
            variant: DsButtonVariant.danger,
            size: DsSize.xs,
            leading: const DsIcon(DsIcons.squareStop, size: 13),
            onPressed: () => stop(task),
            child: Text(t.recorder.stop),
          )
        : !live && openPreview != null
        ? DsButton(
            variant: DsButtonVariant.primary,
            size: DsSize.xs,
            leading: const DsIcon(DsIcons.play, size: 13),
            onPressed: () => openPreview(task),
            child: Text(t.recorder.playRecording),
          )
        : failed && retryJoin != null
        ? DsButton(
            variant: DsButtonVariant.primary,
            size: DsSize.xs,
            leading: const DsIcon(DsIcons.refreshCw, size: 13),
            onPressed: () => retryJoin(task),
            child: Text(t.recorder.retryJoin),
          )
        : failed && live && startNow != null
        ? DsButton(
            variant: DsButtonVariant.primary,
            size: DsSize.xs,
            leading: const DsIcon(DsIcons.refreshCw, size: 13),
            onPressed: () => startNow(task),
            child: Text(t.common.retry),
          )
        : live && startNow != null
        ? DsButton(
            variant: DsButtonVariant.primary,
            size: DsSize.xs,
            leading: const DsIcon(DsIcons.disc, size: 13),
            onPressed: () => startNow(task),
            child: Text(t.recorder.startRecording),
          )
        : null;
    final saved = (task.filePath ?? '').trim();
    final alertText = task.state == RecordingTaskState.recording && stop == null
        ? t.recorder.stateRecordingElsewhere
        : task.state == RecordingTaskState.failed && task.errorText.trim().isNotEmpty
        ? task.errorText.trim()
        : !processing && task.warning.isNotEmpty && !fileDeleted
        ? recorderWarningText(t, task.warning)
        : '';
    final alertTone = task.state == RecordingTaskState.failed ? DsStatus.danger : DsStatus.warning;
    final subtitleLine = [
      if (anchor.isNotEmpty && anchor != title) anchor,
      if (!showPlatform || !tableMode) platformName,
      if (area.isNotEmpty) area,
    ].join(' · ');

    Widget coverThumb() => ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: SizedBox(
        width: 64,
        height: 36,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DsImage(
              image: cover.isEmpty ? null : cachedImage(cover, policy: ImageCachePolicies.videoCover),
              width: 64,
              height: 36,
              semanticLabel: title,
              fallback: _CoverFallback(letter: platformLetter(task.platform), tv: task.isIptv),
            ),
            if (recording)
              PositionedDirectional(
                top: 3,
                start: 3,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: colors.danger.fill, borderRadius: BorderRadius.circular(3)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    child: Text(
                      // 'REC' is the industry's universal capture mark (the
                      // camera's own), not a sentence to translate.
                      'REC',
                      style: theme.typography.overline.copyWith(
                        color: colors.danger.onFill,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    Widget qualityButton() => DsPressable(
      semanticLabel: '${t.room.recordLabelQuality}: $qualityLabel',
      onPressed: editQuality == null || recording || processing ? null : () => editQuality(task),
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        final editable = editQuality != null && !recording && !processing;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: 4),
          decoration: BoxDecoration(
            color: hovered && editable ? colors.controlHover : colors.control,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: hovered && editable ? colors.borderControl : colors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              Flexible(
                child: Text(
                  qualityLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.text, fontWeight: FontWeight.w500),
                ),
              ),
              if (editable) DsIcon(DsIcons.chevronDown, size: 12, color: colors.textSubtle),
            ],
          ),
        );
      },
    );

    Widget detailsButton() => DsTooltip(
      // The button already speaks its own label; the tip is for the
      // pointer, not a second thing to hear.
      excludeFromSemantics: true,
      message: t.recorder.details,
      child: DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.xs,
        semanticLabel: t.recorder.details,
        icon: const DsIcon(DsIcons.info, size: 14),
        onPressed: () => unawaited(
          showAppPanel<void>(
            context: context,
            builder: (context) => _TaskDetailsPanel(task: task, room: room),
          ),
        ),
      ),
    );

    Widget menuButton() => _TaskMenu(
      task: task,
      hasFile: saved.isNotEmpty,
      onPlay: openPreview == null ? null : () => openPreview(task),
      onPlayExternal: playExternal == null ? null : () => playExternal(task),
      onOpenRoom: () => onOpenRoom(task),
      onDelete: () => onDelete(task),
      onSchedule: schedule == null ? null : () => schedule(task),
      onEditQuality: editQuality == null || recording || processing ? null : () => editQuality(task),
      onStop: stop == null ? null : () => stop(task),
      onCancelProcessing: cancelProcessing == null ? null : () => cancelProcessing(task),
      onRetryJoin: retryJoin == null ? null : () => retryJoin(task),
    );

    // The narrow card's one door: the watch switch, the quality picker and
    // every verb of the ⋮ — in a bottom sheet the small window has room for.
    // A labelled button in the card's own dress, not a bare glyph: the three
    // dots left what the door held to guesswork.
    Widget taskSheetButton() => DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.xs,
      leading: const DsIcon(DsIcons.ellipsis, size: 13),
      semanticLabel: t.recorder.menuMore,
      onPressed: () => unawaited(
        showAppPanel<void>(
          context: context,
          builder: (sheetContext) => AppPanel(
            title: Text(t.recorder.menuMore),
            minChildHeight: 0,
            child: Consumer(
              builder: (sheetRowContext, ref, _) {
                final current =
                    ref.watch(
                      recordingTasksProvider.select(
                        (state) => state.tasks.where((item) => item.id == task.id).firstOrNull,
                      ),
                    ) ??
                    task;
                final currentQuality = current.quality.trim().isNotEmpty
                    ? current.quality.trim()
                    : t.recorder.qualityBest;
                final editableQuality = editQuality != null && !recording && !processing;
                void run(VoidCallback? action) {
                  if (action == null) return;
                  Navigator.of(sheetRowContext).pop();
                  action();
                }

                return DsListSection(
                  children: [
                    if (live)
                      DsListRow(
                        leading: const DsIcon(DsIcons.slidersHorizontal),
                        title: Text(t.room.recordLabelQuality),
                        detail: Text(currentQuality),
                        showChevron: editableQuality,
                        onPressed: editableQuality ? () => run(() => editQuality(task)) : null,
                      ),
                    if (live)
                      DsListRow(
                        leading: const DsIcon(DsIcons.radar),
                        title: Text(t.recorder.roomCheckTitle),
                        trailing: DsSwitch(
                          value: current.enabled,
                          onChanged: (value) => onToggleWatch?.call(task),
                          semanticLabel: t.recorder.roomCheckTitle,
                        ),
                      ),
                    if (openPreview != null)
                      DsListRow(
                        leading: const DsIcon(DsIcons.playCircle),
                        title: Text(t.recorder.playRecording),
                        onPressed: () => run(() => openPreview(task)),
                      ),
                    if (playExternal != null)
                      DsListRow(
                        leading: const DsIcon(DsIcons.externalLink),
                        title: Text(t.recorder.playExternal),
                        onPressed: () => run(() => playExternal(task)),
                      ),
                    DsListRow(
                      leading: const DsIcon(DsIcons.externalLink),
                      title: Text(task.isIptv ? t.iptv.openChannel : t.recorder.openRoom),
                      onPressed: () => run(() => onOpenRoom(task)),
                    ),
                    if (saved.isNotEmpty)
                      DsListRow(
                        leading: const DsIcon(DsIcons.folderOpen),
                        title: Text(t.recorder.openFolder),
                        onPressed: () => run(() {
                          final folder = task.takeDirectory;
                          if (folder.isEmpty) return;
                          unawaited(openDownloadedPath(context, folder, failedTitle: t.recorder.openFolderFailed));
                        }),
                      ),
                    if (schedule != null)
                      DsListRow(
                        leading: const DsIcon(DsIcons.settings),
                        title: Text(t.navigation.settings),
                        onPressed: () => run(() => schedule(task)),
                      ),
                    if (stop != null)
                      DsListRow(
                        leading: const DsIcon(DsIcons.squareStop),
                        title: Text(t.recorder.stop),
                        destructive: true,
                        onPressed: () => run(() => stop(task)),
                      ),
                    if (cancelProcessing != null)
                      DsListRow(
                        leading: const DsIcon(DsIcons.x),
                        title: Text(t.recorder.cancelProcessing),
                        onPressed: () => run(() => cancelProcessing(task)),
                      ),
                    if (retryJoin != null)
                      DsListRow(
                        leading: const DsIcon(DsIcons.merge),
                        title: Text(t.recorder.retryJoin),
                        onPressed: () => run(() => retryJoin(task)),
                      ),
                    DsListRow(
                      leading: const DsIcon(DsIcons.trash2),
                      title: Text(t.recorder.delete),
                      destructive: true,
                      onPressed: () {
                        Navigator.of(sheetRowContext).pop();
                        unawaited(
                          confirmTaskDelete(
                            context,
                            roomTitle: task.roomTitle,
                            roomId: task.roomId,
                            onDelete: () => onDelete(task),
                          ),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      child: Text(t.common.more),
    );

    final badge = DsBadge(label: Text(statusText), status: statusTone);
    final leftAccent = recording
        ? colors.danger.signal
        : processing
        ? colors.info.signal
        : const Color(0x00000000);

    return DsPressable(
      semanticLabel: title,
      onPressed: preview && openPreview != null ? () => openPreview(task) : () => onOpenRoom(task),
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          decoration: BoxDecoration(
            color: hovered ? colors.hover : null,
            border: BorderDirectional(start: BorderSide(color: leftAccent, width: 3)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s6,
            children: [
              if (tableMode)
                Row(
                  spacing: DsSpace.s12,
                  children: [
                    Expanded(
                      child: Row(
                        spacing: DsSpace.s12,
                        children: [
                          coverThumb(),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.small.copyWith(
                                    color: colors.text,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Row(
                                  spacing: DsSpace.s6,
                                  children: [
                                    if (avatarUrl.isNotEmpty)
                                      DsAvatar(
                                        initials: avatarInitials(anchor.isEmpty ? title : anchor),
                                        image: cachedImage(avatarUrl, policy: ImageCachePolicies.avatar),
                                        size: DsSize.xs,
                                        semanticLabel: anchor.isEmpty ? title : anchor,
                                      ),
                                    if (!showPlatform) ?platformIcon,
                                    Expanded(
                                      child: Text(
                                        subtitleLine.isNotEmpty ? subtitleLine : task.roomId,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (showPlatform)
                      SizedBox(
                        width: 92,
                        child: Row(
                          spacing: DsSpace.s6,
                          children: [
                            ?platformIcon,
                            Expanded(
                              child: Text(
                                platformName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.caption.copyWith(color: colors.textMuted),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (live)
                      SizedBox(
                        width: 108,
                        child: Align(alignment: AlignmentDirectional.centerStart, child: qualityButton()),
                      ),
                    SizedBox(
                      width: 148,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          badge,
                          if (statusNote.isNotEmpty)
                            Text(
                              statusNote,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.numeric(
                                theme.typography.caption.copyWith(color: colors.textSubtle),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (live)
                      SizedBox(
                        width: 64,
                        child: Center(
                          child: DsSwitch(
                            value: task.enabled,
                            onChanged: (_) => onToggleWatch?.call(task),
                            semanticLabel: t.recorder.roomCheckTitle,
                          ),
                        ),
                      ),
                    SizedBox(
                      width: 168,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        spacing: DsSpace.s4,
                        children: [
                          // The labelled verb yields first: at a large text
                          // scale it compresses with an ellipsis instead of
                          // striping the row's edge.
                          if (action != null) Flexible(child: action),
                          detailsButton(),
                          menuButton(),
                        ],
                      ),
                    ),
                  ],
                )
              else ...[
                Row(
                  spacing: DsSpace.s12,
                  children: [
                    coverThumb(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 3,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.small.copyWith(color: colors.text, fontWeight: FontWeight.w500),
                          ),
                          Row(
                            spacing: DsSpace.s6,
                            children: [
                              ?platformIcon,
                              Expanded(
                                child: Text(
                                  subtitleLine.isNotEmpty ? subtitleLine : task.roomId,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // The badge keeps its own width at the row's end; the
                    // title yields to it. A Flexible here claimed an equal
                    // share of the free space and left the unspent half as a
                    // dead gap between the text and the badge.
                    badge,
                  ],
                ),
                Row(
                  spacing: DsSpace.s8,
                  children: [
                    // The quality is a control on the card itself: choosing a
                    // stream is the one setting a subscription is mostly
                    // about, and a word only the ⋮ sheet could change read as
                    // a dead label. The watch switch and the rest of the
                    // verbs still ride the bottom sheet.
                    //
                    // The quality and the verb keep their intrinsic widths and
                    // the spacer takes the rest: a Flexible on either claimed
                    // an equal share of the free space, and its unspent half
                    // pushed the verb pair into the middle of the row.
                    if (live) qualityButton(),
                    const Spacer(),
                    ?action,
                    taskSheetButton(),
                  ],
                ),
              ],
              if (processing)
                DsProgressBar(
                  value: task.postProcessingProgress >= 0 ? task.postProcessingProgress.clamp(0.0, 1.0) : null,
                  semanticLabel: t.recorder.stateProcessing,
                  style: const DsProgressBarStyle(height: 4),
                ),
              if (alertText.isNotEmpty) DsAlert(status: alertTone, title: Text(alertText)),
            ],
          ),
        );
      },
    );
  }

  /// Whether the take's file was deleted from the preview: a settled row
  /// whose recording is gone reads as that, not as saved.
  bool get _fileDeleted => task.state == RecordingTaskState.stopped && task.warning == kRecordingFileDeletedWarning;

  /// The channel's logo from the IPTV mirror, matched by the id the
  /// subscription filed itself under; empty when the channel left the
  /// library.
  String _iptvChannelLogo(WidgetRef ref) {
    for (final channel in ref.watch(iptvChannelsProvider).channels) {
      if (channel.id != task.roomId) continue;
      return (channel.entry.tvgLogo ?? '').trim();
    }
    return '';
  }

  /// The tile's letter: the platform id's first rune, uppercased.
  static String platformLetter(String platform) {
    if (platform.isEmpty) return '?';
    return platform[0].toUpperCase();
  }
}

/// The whole-list actions, beside the page title.
///
/// An item appears only when there is something for it to act on — a row that
/// would do nothing is a dead control, and the card menu already follows the
/// same rule. Bulk *starting* is deliberately absent: a waiting room is begun
/// by the live check when it goes on air, and forcing one that is offline is
/// what each card's 「立即开录」 exists for.
final class _BatchMenu extends StatelessWidget {
  const _BatchMenu({this.onStopAll});

  /// Stops the captures now running; null when none are.
  final VoidCallback? onStopAll;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    if (onStopAll == null) return const SizedBox.shrink();
    return DsMenuAnchor(
      semanticLabel: t.recorder.batchMenu,
      align: DsAlign.end,
      builder: (context, controller, child) => DsTooltip(
        // The pressable already speaks its own label; the tip is for the
        // pointer, not a second thing to hear.
        excludeFromSemantics: true,
        message: t.recorder.batchMenu,
        child: DsPressable(
          semanticLabel: t.recorder.batchMenu,
          onPressed: controller.toggle,
          builder: (context, states, _) {
            final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
            return Padding(
              padding: const EdgeInsets.all(DsSpace.s4),
              child: DsIcon(
                DsIcons.listChecks,
                size: theme.sizes.iconSm,
                color: hovered ? colors.text : colors.textSubtle,
              ),
            );
          },
        ),
      ),
      items: [
        if (onStopAll case final stop?)
          DsMenuItem(
            leading: const DsIcon(DsIcons.squareStop),
            label: Text(t.recorder.stopAll),
            destructive: true,
            onPressed: stop,
          ),
      ],
    );
  }
}

/// Asks before dropping the task: the entry goes, the files stay. Shared by
/// the card's ⋮ menu and the narrow card's actions sheet.
Future<void> confirmTaskDelete(
  BuildContext context, {
  required String roomTitle,
  required String roomId,
  required VoidCallback onDelete,
}) async {
  final t = context.t;
  final name = roomTitle.trim().isNotEmpty ? roomTitle.trim() : roomId;
  final confirmed = await showAppConfirm(
    context: context,
    title: t.recorder.deleteTitle(name: name),
    description: t.recorder.deleteBody,
    confirmLabel: t.recorder.delete,
    cancelLabel: t.common.cancel,
    destructive: true,
  );
  // The tap can land after the dialog's host is gone (the list rebuilt
  // under it); a dead context must not reach the page's store callback.
  if (!confirmed || !context.mounted) return;
  onDelete();
}

/// The card's "⋮" menu: the room, the saved file's folder (when the task
/// has one), the room's settings and the confirmed delete, with the running
/// session's own verbs in between.
final class _TaskMenu extends StatelessWidget {
  const _TaskMenu({
    required this.task,
    required this.hasFile,
    required this.onOpenRoom,
    required this.onDelete,
    required this.onSchedule,
    this.onEditQuality,
    this.onPlay,
    this.onPlayExternal,
    this.onStop,
    this.onCancelProcessing,
    this.onRetryJoin,
  });

  final RecordingTask task;
  final bool hasFile;
  final VoidCallback? onPlay;
  final VoidCallback? onPlayExternal;
  final VoidCallback onOpenRoom;
  final VoidCallback onDelete;
  final VoidCallback? onSchedule;
  final VoidCallback? onEditQuality;
  final VoidCallback? onStop;
  final VoidCallback? onCancelProcessing;
  final VoidCallback? onRetryJoin;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return DsMenuAnchor(
      semanticLabel: t.recorder.menuMore,
      align: DsAlign.end,
      builder: (context, controller, child) => DsTooltip(
        // The button already speaks its own label; the tip is for the
        // pointer, not a second thing to hear.
        excludeFromSemantics: true,
        message: t.recorder.menuMore,
        child: DsButton.icon(
          variant: DsButtonVariant.ghost,
          size: DsSize.xs,
          semanticLabel: t.recorder.menuMore,
          onPressed: controller.toggle,
          icon: const DsIcon(DsIcons.ellipsisVertical, size: 14),
        ),
      ),
      items: [
        if (onPlay != null)
          DsMenuItem(
            leading: const DsIcon(DsIcons.playCircle),
            label: Text(t.recorder.playRecording),
            onPressed: onPlay,
          ),
        if (onPlayExternal != null)
          DsMenuItem(
            leading: const DsIcon(DsIcons.externalLink),
            label: Text(t.recorder.playExternal),
            onPressed: onPlayExternal,
          ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.externalLink),
          label: Text(task.isIptv ? t.iptv.openChannel : t.recorder.openRoom),
          onPressed: onOpenRoom,
        ),
        if (hasFile)
          DsMenuItem(
            leading: const DsIcon(DsIcons.folderOpen),
            label: Text(t.recorder.openFolder),
            onPressed: () => unawaited(_openFolder(context)),
          ),
        if (onEditQuality case final editQuality?)
          DsMenuItem(
            leading: const DsIcon(DsIcons.slidersHorizontal),
            label: Text(t.room.recordLabelQuality),
            onPressed: editQuality,
          ),
        if (onSchedule != null)
          DsMenuItem(
            leading: const DsIcon(DsIcons.settings),
            label: Text(t.navigation.settings),
            onPressed: onSchedule,
          ),
        if (onStop case final stop?)
          DsMenuItem(
            leading: const DsIcon(DsIcons.squareStop),
            label: Text(t.recorder.stop),
            destructive: true,
            onPressed: stop,
          ),
        if (onCancelProcessing case final cancel?)
          DsMenuItem(leading: const DsIcon(DsIcons.x), label: Text(t.recorder.cancelProcessing), onPressed: cancel),
        if (onRetryJoin case final retry?)
          DsMenuItem(leading: const DsIcon(DsIcons.merge), label: Text(t.recorder.retryJoin), onPressed: retry),
        const DsMenuDivider(),
        DsMenuItem(
          leading: const DsIcon(DsIcons.trash2),
          label: Text(t.recorder.delete),
          destructive: true,
          onPressed: () => unawaited(_confirmDelete(context)),
        ),
      ],
    );
  }

  /// Opens the folder the last session's file landed in, through the
  /// system's own file manager.
  Future<void> _openFolder(BuildContext context) async {
    final folder = task.takeDirectory;
    if (folder.isEmpty) return;
    await openDownloadedPath(context, folder, failedTitle: context.t.recorder.openFolderFailed);
  }

  /// Asks before dropping the task: the entry goes, the files stay.
  Future<void> _confirmDelete(BuildContext context) =>
      confirmTaskDelete(context, roomTitle: task.roomTitle, roomId: task.roomId, onDelete: onDelete);
}

/// The card's cover stand-in: the platform's letter on the accent tint, so
/// a room whose snapshot has no picture keeps the head's shape. An IPTV row
/// wears the set's glyph instead — a channel has no letter worth showing,
/// and the TV mark says which door the take came through.
final class _CoverFallback extends StatelessWidget {
  const _CoverFallback({required this.letter, this.tv = false});

  final String letter;
  final bool tv;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return ColoredBox(
      color: colors.accentTint,
      child: Center(
        child: tv
            ? DsIcon(DsIcons.tv, size: 16, color: colors.accentText)
            : Text(
                letter,
                style: theme.typography.body.copyWith(fontWeight: FontWeight.w700, color: colors.accentText),
              ),
      ),
    );
  }
}

/// A recording cap in the unit the settings use: whole megabytes below a
/// gigabyte, one decimal above.
String _formatMb(int megabytes) => megabytes >= 1024 ? '${(megabytes / 1024).toStringAsFixed(1)} GB' : '$megabytes MB';

/// A bitrate as the settings show it: whole megabits when the figure divides
/// evenly, one decimal otherwise.
String _formatBitrate(int kbps) =>
    kbps % 1000 == 0 ? '${kbps ~/ 1000} Mbps' : '${(kbps / 1000).toStringAsFixed(1)} Mbps';

/// The bitrate choices, plus the stored value when it came from an older
/// build, so the dropdown never opens on a value it does not list.
List<int> _transcodeBitrateChoices(int current) => ({1500, 2500, 4000, 6000, 8000, current}.toList()..sort());

String _scheduleDayLabel(Translations t, int day) => switch (day) {
  1 => t.recorder.scheduleDayMon,
  2 => t.recorder.scheduleDayTue,
  3 => t.recorder.scheduleDayWed,
  4 => t.recorder.scheduleDayThu,
  5 => t.recorder.scheduleDayFri,
  6 => t.recorder.scheduleDaySat,
  _ => t.recorder.scheduleDaySun,
};

/// One labelled slider of the recorder settings: the row every settings
/// bar uses — the knob and its description on the left, the current value
/// and the bar at the row's end (the bar drops under the row when the pane
/// is too narrow to carry it).
final class _RecordSlider extends StatelessWidget {
  const _RecordSlider({
    required this.icon,
    required this.title,
    required this.description,
    required this.detail,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.semanticLabel,
    this.divisions,
  });

  final DsIconData icon;
  final String title;
  final String description;
  final String detail;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => SettingsConfigRow(
    leading: DsIcon(icon),
    title: title,
    description: description,
    detail: Text(detail),
    controlWidth: 220,
    control: DsSlider(
      value: value.clamp(min, max),
      min: min,
      max: max,
      divisions: divisions,
      onChanged: onChanged,
      semanticLabel: semanticLabel,
      semanticFormatter: (value) => detail,
    ),
  );
}

/// One switch of the recorder settings.
final class _RecordSwitch extends StatelessWidget {
  const _RecordSwitch({
    required this.icon,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final DsIconData icon;
  final String title;
  final String description;
  final bool value;

  /// Null keeps the switch visible but disabled, so a dependent setting
  /// never reads as a missing one.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => SettingsConfigRow(
    leading: DsIcon(icon),
    title: title,
    description: description,
    control: DsSwitch(value: value, onChanged: onChanged, semanticLabel: title),
  );
}

/// The recording settings' categories: where a file lands and how it names
/// itself, how a capture is segmented and recovered, and the background and
/// capacity limits. The live check belongs to each room now.
enum RecordingTab {
  /// Where files land, what they are called and the file's own shape.
  files,

  /// Segmentation, timeouts and the retry walk.
  capture,

  /// Background behaviour, concurrency and the managed cache.
  runtime,
}

/// The recorder's settings pane: one page with its categories on a segmented
/// control, the way the danmaku settings lay their own out — a short tab
/// instead of one long scroll, and one headed card per topic.
final class RecordingSettingsPane extends ConsumerStatefulWidget {
  /// The recorder settings pane.
  const RecordingSettingsPane({super.key});

  @override
  ConsumerState<RecordingSettingsPane> createState() => _RecordingSettingsPaneState();
}

final class _RecordingSettingsPaneState extends ConsumerState<RecordingSettingsPane> {
  RecordingTab _tab = RecordingTab.files;

  /// The pushed page's header end, when this pane is shown as its own page;
  /// null when it sits in a desktop window's settings pane, which has no
  /// header of its own.
  ValueNotifier<Widget?>? _slot;

  /// Whether the reset action was handed to that header.
  bool _published = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _slot = SettingsPageActionScope.maybeOf(context);
    final slot = _slot;
    if (slot == null || _published) return;
    _published = true;
    // A header sits above this body: notifying it mid-build would rebuild an
    // ancestor while the tree is still being laid out.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) slot.value = _resetAction();
    });
  }

  @override
  void dispose() {
    // A header left holding a dead action would press nothing.
    final slot = _slot;
    if (slot != null && _published) slot.value = null;
    super.dispose();
  }

  /// The reset as the page header's end control: an icon the viewer can find
  /// beside the title, not a row the body has to make room for.
  Widget _resetAction() => DsButton.icon(
    variant: DsButtonVariant.ghost,
    semanticLabel: context.t.recorder.resetAll,
    onPressed: () => unawaited(_resetAll()),
    icon: const DsIcon(DsIcons.rotateCw, size: 18),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        // One line: the tabs lead it, and the reset stands at its end — an
        // in-place desktop pane has no header of its own, so it carries the
        // reset here; on its own page the header's end holds it instead. The
        // row's remaining width absorbs a narrow host (the recording centre
        // opens this same pane in a dialog) instead of squeezing the
        // segments.
        Row(
          spacing: DsSpace.s12,
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: DsTabs<RecordingTab>(
                  value: _tab,
                  semanticLabel: t.recorder.settingsTitle,
                  style: const DsTabsStyle(padding: EdgeInsets.zero),
                  onChanged: (value) => setState(() => _tab = value),
                  tabs: [
                    DsTab(value: RecordingTab.files, label: Text(t.recorder.settingsTabFiles)),
                    DsTab(value: RecordingTab.capture, label: Text(t.recorder.settingsTabCapture)),
                    DsTab(value: RecordingTab.runtime, label: Text(t.recorder.settingsTabRuntime)),
                  ],
                ),
              ),
            ),
            if (_slot == null)
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.rotateCw, size: 16),
                onPressed: () => unawaited(_resetAll()),
                child: Text(t.recorder.resetAll),
              ),
          ],
        ),
        switch (_tab) {
          RecordingTab.files => _files(context),
          RecordingTab.capture => _capture(context),
          RecordingTab.runtime => _runtime(context),
        },
      ],
    );
  }

  /// Where a file lands, what it is called, how big it may grow, which
  /// container it uses and whether the chat is written beside it.
  Widget _files(BuildContext context) {
    final t = context.t;
    final settings = ref.watch(recordingSettingsProvider);
    final controller = ref.read(recordingSettingsProvider.notifier);
    final directory = ref.watch(appPathsProvider).recordings;
    final custom = ref.watch(storageFolderOverridesProvider).containsKey(StorageFolder.recordings);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          header: Text(t.recorder.settingsFiles),
          children: [
            SettingsChoiceRow<String>(
              leading: const DsIcon(DsIcons.slidersHorizontal),
              title: t.recorder.defaultQualityTitle,
              value: settings.defaultQuality,
              options: [
                for (final quality in kPreferredResolutionChoices) DsSelectOption(value: quality, label: quality),
              ],
              onChanged: controller.setDefaultQuality,
            ),
            // The folder is chosen right here now, not only on the storage
            // page: this is where a viewer looks when a recording lands
            // somewhere unexpected.
            // The row carries the state words; the raw path is the muted
            // line under the section, where a long path cannot wrap the row
            // apart.
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.folder),
              title: t.recorder.saveDirTitle,
              description: custom ? t.settings.storageFolderCustomLabel : t.settings.storageFolderDefaultLabel,
              controlWidth: 150,
              control: Row(
                spacing: DsSpace.s8,
                mainAxisSize: MainAxisSize.min,
                children: [
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    onPressed: () => unawaited(_pickFolder()),
                    child: Text(t.settings.storageFolderPick),
                  ),
                  DsButton.icon(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    semanticLabel: t.recorder.openFolder,
                    onPressed: () => unawaited(_openFolder(context, directory.path)),
                    icon: const DsIcon(DsIcons.folderOpen, size: 16),
                  ),
                ],
              ),
            ),
            SettingsHint(directory.path),
            if (custom)
              DsListRow(
                leading: const DsIcon(DsIcons.rotateCcw),
                title: Text(t.recorder.saveDirResetTitle),
                description: Text(t.recorder.saveDirResetDesc),
                onPressed: () => unawaited(_resetFolder()),
              ),
            DsListRow(
              leading: const DsIcon(DsIcons.fileText),
              title: Text(t.recorder.namingTitle),
              description: Text(t.recorder.namingDescription),
              detail: Text(settings.namingTemplate),
              onPressed: () => unawaited(_editNaming(context, ref)),
              showChevron: true,
            ),
            // A cap the viewer can lift: off means the take runs until the
            // stream ends or the duration split cuts it.
            _RecordSwitch(
              icon: DsIcons.hardDrive,
              title: t.recorder.maxSizeLimitTitle,
              description: t.recorder.maxSizeLimitDesc,
              value: settings.maxSizeMb > 0,
              onChanged: (value) => controller.setMaxSizeMb(value ? RecordingSettings.defaults.maxSizeMb : 0),
            ),
            // The bar belongs to the cap above it: with the cap off there is
            // no number to set.
            if (settings.maxSizeMb > 0)
              _RecordSlider(
                icon: DsIcons.hardDrive,
                title: t.recorder.maxSizeTitle,
                description: t.recorder.maxSizeDescription,
                detail: _formatMb(settings.maxSizeMb),
                value: settings.maxSizeMb.toDouble(),
                min: 100,
                max: 20480,
                divisions: 203,
                // The slider's 100.4 MB steps land on 401, 502 …; whole
                // hundreds read cleanly in the detail, capped at the max.
                onChanged: (value) => controller.setMaxSizeMb(((value / 100).round() * 100).clamp(100, 20480)),
                semanticLabel: t.recorder.maxSizeTitle,
              ),
            // A dropdown, not a two-way segmented strip: the container is a
            // choice among formats like every other format row, and a
            // third would not fit the segment.
            SettingsChoiceRow<RecordingFileContainer>(
              leading: const DsIcon(DsIcons.fileVideo),
              title: t.recorder.containerTitle,
              description: t.recorder.containerDescription,
              value: settings.container,
              options: [
                DsSelectOption(value: RecordingFileContainer.mpegTs, label: t.recorder.containerTs),
                DsSelectOption(value: RecordingFileContainer.mp4, label: t.recorder.containerMp4),
              ],
              onChanged: controller.setContainer,
            ),
            // The post-recording step the reference runs by default: segments
            // are the crash-safe capture, one MP4 is the file a viewer opens.
            _RecordSwitch(
              icon: DsIcons.film,
              title: t.recorder.combineTitle,
              description: t.recorder.combineDesc,
              value: settings.combineAfterStop,
              onChanged: controller.setCombineAfterStop,
            ),
            if (settings.combineAfterStop)
              _RecordSwitch(
                icon: DsIcons.trash2,
                title: t.recorder.combineDeleteOriginals,
                description: t.recorder.combineDeleteOriginalsDesc,
                value: settings.deleteOriginalsAfterCombine,
                onChanged: controller.setDeleteOriginalsAfterCombine,
              ),
            if (settings.combineAfterStop)
              _RecordSwitch(
                icon: DsIcons.cpu,
                title: t.recorder.transcodeTitle,
                description: t.recorder.transcodeDesc,
                value: settings.transcodeAfterCombine,
                onChanged: controller.setTranscodeAfterCombine,
              ),
            if (settings.combineAfterStop && settings.transcodeAfterCombine)
              SettingsChoiceRow<int>(
                leading: const DsIcon(DsIcons.gauge),
                title: t.recorder.transcodeBitrateTitle,
                description: t.recorder.transcodeBitrateDesc,
                value: settings.transcodeBitrateKbps,
                options: [
                  for (final bitrate in _transcodeBitrateChoices(settings.transcodeBitrateKbps))
                    DsSelectOption(value: bitrate, label: _formatBitrate(bitrate)),
                ],
                onChanged: controller.setTranscodeBitrateKbps,
              ),
            _RecordSwitch(
              icon: DsIcons.messageCircle,
              title: t.recorder.recordChatTitle,
              description: t.recorder.recordChatDescription,
              value: settings.recordDanmaku,
              onChanged: controller.setRecordDanmaku,
            ),
            // A sub-option of the switch above it: with the chat off there is no
            // danmaku file for a gift to join.
            if (settings.recordDanmaku)
              _RecordSwitch(
                icon: DsIcons.gift,
                title: t.recorder.recordChatGiftsTitle,
                description: t.recorder.recordChatGiftsDesc,
                value: settings.recordDanmakuGifts,
                onChanged: controller.setRecordDanmakuGifts,
              ),
          ],
        ),
        // The formats only matter while the chat is recorded; the switch
        // above is the only way in, so they follow it.
        if (settings.recordDanmaku) const DanmakuSaveFormatsSection(),
      ],
    );
  }

  /// How a capture is cut, how long it waits and how it walks its retries.
  Widget _capture(BuildContext context) {
    final t = context.t;
    final settings = ref.watch(recordingSettingsProvider);
    final controller = ref.read(recordingSettingsProvider.notifier);
    // The row says what is in force, which means it has to say so when the
    // picked bundle is no longer where the row found it. The probe memoizes
    // per path: this pane rebuilds on every slider tick, and a slow or
    // network drive would make each rebuild pay a stat for an unchanged
    // path (picking a new path re-probes, which is the flow that matters).
    final customCa = settings.network.customCaPath.trim();
    final customCaName = customCa.isEmpty ? '' : p.basename(customCa);
    final missing = customCa.isNotEmpty && !_caPathExists(customCa);
    return DsListSection(
      header: Text(t.recorder.settingsRecovery),
      children: [
        _RecordSlider(
          icon: DsIcons.timer,
          title: t.recorder.segmentTitle,
          description: t.recorder.segmentDescription,
          detail: t.recorder.segmentMinutes(count: settings.segmentSeconds ~/ 60),
          value: (settings.segmentSeconds / 60).clamp(10, 60),
          min: 10,
          max: 60,
          divisions: 50,
          onChanged: (value) => controller.setSegmentSeconds(value.round() * 60),
          semanticLabel: t.recorder.segmentTitle,
        ),
        _RecordSlider(
          icon: DsIcons.clock,
          title: t.recorder.readTimeoutTitle,
          description: t.recorder.readTimeoutDescription,
          detail: t.recorder.seconds(count: settings.network.readTimeoutSeconds),
          value: settings.network.readTimeoutSeconds.toDouble(),
          min: 5,
          max: 120,
          divisions: 23,
          onChanged: (value) => controller.setReadTimeoutSeconds(value.round()),
          semanticLabel: t.recorder.readTimeoutTitle,
        ),
        _RecordSlider(
          icon: DsIcons.refreshCw,
          title: t.recorder.restartTitle,
          description: t.recorder.restartDescription,
          detail: t.recorder.restartCount(count: settings.restartLimit),
          value: settings.restartLimit.toDouble(),
          min: 0,
          max: 20,
          divisions: 20,
          onChanged: (value) => controller.setRestartLimit(value.round()),
          semanticLabel: t.recorder.restartTitle,
        ),
        _RecordSlider(
          icon: DsIcons.timerReset,
          title: t.recorder.backoffTitle,
          description: t.recorder.backoffDescription,
          detail: t.recorder.seconds(count: settings.restartBackoffSeconds),
          value: settings.restartBackoffSeconds.toDouble(),
          min: 5,
          max: 120,
          divisions: 23,
          onChanged: (value) => controller.setRestartBackoffSeconds(value.round()),
          semanticLabel: t.recorder.backoffTitle,
        ),
        _RecordSlider(
          icon: DsIcons.activity,
          title: t.recorder.stallTitle,
          description: t.recorder.stallDescription,
          detail: t.recorder.seconds(count: settings.stallTimeoutSeconds),
          value: settings.stallTimeoutSeconds.toDouble(),
          min: 10,
          max: 300,
          divisions: 29,
          onChanged: (value) => controller.setStallTimeoutSeconds(value.round()),
          semanticLabel: t.recorder.stallTitle,
        ),
        _RecordSwitch(
          icon: DsIcons.filter,
          title: t.recorder.preferBestTitle,
          description: t.recorder.preferBestDescription,
          value: settings.preferBestStream,
          onChanged: controller.setPreferBestStream,
        ),
        _RecordSwitch(
          icon: DsIcons.circleCheck,
          title: t.recorder.verifyTitle,
          description: t.recorder.verifyDescription,
          value: settings.verifyOutput,
          onChanged: controller.setVerifyOutput,
        ),
        _RecordSwitch(
          icon: DsIcons.lockCheck,
          title: t.recorder.tlsVerifyTitle,
          description: t.recorder.tlsVerifyDesc,
          value: settings.network.tlsVerify,
          onChanged: controller.setTlsVerify,
        ),
        // Trusting one's own root is the honest alternative to switching
        // verification off, so it sits beside that switch rather than hidden
        // three rows away.
        DsListRow(
          leading: const DsIcon(DsIcons.badgeCheck),
          title: Text(t.recorder.caCustomTitle),
          description: Text(
            customCa.isEmpty
                ? t.recorder.caCustomDesc
                : missing
                ? t.recorder.caCustomMissing(name: customCaName)
                : t.recorder.caCustomPicked(name: customCaName),
          ),
          onPressed: () => unawaited(_pickCaFile()),
          showChevron: true,
          trailing: customCa.isEmpty
              ? null
              : DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  onPressed: () => unawaited(_clearCaFile()),
                  child: Text(t.recorder.caCustomClear),
                ),
        ),
      ],
    );
  }

  /// What the app does while capturing in the background, how many takes run
  /// at once, and the managed folder's own cap.
  Widget _runtime(BuildContext context) {
    final t = context.t;
    final settings = ref.watch(recordingSettingsProvider);
    final controller = ref.read(recordingSettingsProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          header: Text(t.recorder.settingsRuntime),
          children: [
            _RecordSwitch(
              icon: DsIcons.moon,
              title: t.recorder.keepAliveTitle,
              description: t.recorder.keepAliveDescription,
              value: settings.keepAlive,
              onChanged: controller.setKeepAlive,
            ),
            SettingsChoiceRow<int>(
              leading: const DsIcon(DsIcons.listOrdered),
              title: t.recorder.queueTitle,
              description: t.recorder.queueDescription,
              value: _queueChoice(settings.queueSize),
              options: [
                for (final size in const [1024, 2048, 4096, 8192]) DsSelectOption(value: size, label: '$size'),
              ],
              onChanged: controller.setQueueSize,
            ),
            // Both caps can be lifted: off means the queue's waiting takes
            // start as they come, and takes are not stopped for low free
            // space.
            _RecordSwitch(
              icon: DsIcons.layers,
              title: t.recorder.maxTasksLimitTitle,
              description: t.recorder.maxTasksLimitDesc,
              value: settings.maxTasks > 0,
              onChanged: (value) => controller.setMaxTasks(value ? RecordingSettings.defaults.maxTasks : 0),
            ),
            if (settings.maxTasks > 0)
              _RecordSlider(
                icon: DsIcons.layers,
                title: t.recorder.maxTasksTitle,
                description: t.recorder.maxTasksDescription,
                detail: t.recorder.maxTasksCount(count: settings.maxTasks),
                value: settings.maxTasks.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                onChanged: (value) => controller.setMaxTasks(value.round()),
                semanticLabel: t.recorder.maxTasksTitle,
              ),
            _RecordSwitch(
              icon: DsIcons.hardDrive,
              title: t.recorder.diskWatermarkLimitTitle,
              description: t.recorder.diskWatermarkLimitDesc,
              value: settings.diskWatermarkMb > 0,
              onChanged: (value) =>
                  controller.setDiskWatermarkMb(value ? RecordingSettings.defaults.diskWatermarkMb : 0),
            ),
            if (settings.diskWatermarkMb > 0)
              _RecordSlider(
                icon: DsIcons.hardDrive,
                title: t.recorder.watermarkTitle,
                description: t.recorder.watermarkDescription,
                detail: _formatMb(settings.diskWatermarkMb),
                value: settings.diskWatermarkMb.toDouble(),
                min: 50,
                max: 2048,
                divisions: 39,
                onChanged: (value) => controller.setDiskWatermarkMb((value / 50).round() * 50),
                semanticLabel: t.recorder.watermarkTitle,
              ),
          ],
        ),
        const _RecordingCacheSection(),
      ],
    );
  }

  /// The stored queue size as one of the four choices; a value from an
  /// older build shows as the nearest choice rather than an empty field.
  static int _queueChoice(int size) {
    const choices = [1024, 2048, 4096, 8192];
    var best = choices.first;
    for (final choice in choices) {
      if ((choice - size).abs() < (best - size).abs()) best = choice;
    }
    return best;
  }

  /// Lets the viewer move the recordings somewhere writable, with the same
  /// probe and toasts the storage page uses.
  Future<void> _pickFolder() async {
    final t = context.t;
    try {
      final selected = (await FilePicker.pickDirectory(dialogTitle: t.settings.storageFolderPick))?.toFilePath();
      if (selected == null || selected.trim().isEmpty) return;
      if (!mounted) return;
      final active = ref.read(recorderEngineProvider).activeRecordingCount;
      if (active > 0) {
        final confirmed = await showAppConfirm(
          context: context,
          title: t.recorder.folderInUseTitle,
          description: t.recorder.folderInUseBody(count: active),
          confirmLabel: t.recorder.folderInUseConfirm,
          cancelLabel: t.common.cancel,
        );
        if (!confirmed || !mounted) return;
      }
      final saved = await ref.read(storageFolderOverridesProvider.notifier).set(StorageFolder.recordings, selected);
      if (!mounted) return;
      if (!saved) {
        showDsToast(context: context, title: t.settings.storageFolderPermissionHint, status: DsStatus.danger);
        return;
      }
      showDsToast(
        context: context,
        title: active > 0
            ? t.recorder.folderChangedActive
            : StorageFolder.recordings.needsRestart
            ? '${t.settings.storageFoldersUpdated} · ${t.settings.storageFolderRestart}'
            : t.settings.storageFoldersUpdated,
      );
    } on Object {
      if (mounted) {
        showDsToast(context: context, title: t.settings.storageFolderPickFailed, status: DsStatus.danger);
      }
    }
  }

  /// Lets the viewer point the recorder at a CA bundle of their own — the way
  /// to trust a corporate or self-signed chain without turning verification
  /// off. The engine stages the bytes itself; this proves the pick.
  /// Whether the CA bundle at [path] is on disk, memoized per path — see
  /// [_capture], whose row this answers.
  bool _caPathExists(String path) {
    if (_caPathProbed != path) {
      _caPathProbed = path;
      _caPathExistsNow = File(path).existsSync();
    }
    return _caPathExistsNow;
  }

  String? _caPathProbed;
  bool _caPathExistsNow = true;

  Future<void> _pickCaFile() async {
    final t = context.t;
    try {
      final picked = await FilePicker.pickFiles(
        dialogTitle: t.recorder.caCustomTitle,
        type: FileType.custom,
        allowedExtensions: const ['pem', 'crt', 'cer', 'ca-bundle'],
      );
      // An empty list is the cancel; a picked file without a path is a content
      // URI this platform will not hand a native reader, so it is treated the
      // same way.
      final path = picked.isEmpty ? '' : picked.first.path ?? '';
      if (path.isEmpty) return;
      final file = File(path);
      // The bulk read stays async — a large bundle on a slow disk must not
      // freeze the frame between pick and verdict. The existence stat is the
      // one sync call (avoid_slow_async_io): a single metadata check on a
      // just-picked path. A vanished file throws into the catch below, which
      // is the pick-failed word anyway.
      if (!file.existsSync() || !(await file.readAsString()).contains('-----BEGIN CERTIFICATE-----')) {
        if (!mounted) return;
        showDsToast(context: context, title: t.recorder.caCustomNotPem, status: DsStatus.danger);
        return;
      }
      ref.read(recordingSettingsProvider.notifier).setCustomCaPath(path);
      if (!mounted) return;
      showDsToast(
        context: context,
        title: t.recorder.caCustomPicked(name: p.basename(path)),
      );
    } on Object {
      if (mounted) {
        showDsToast(context: context, title: t.recorder.caCustomPickFailed, status: DsStatus.danger);
      }
    }
  }

  /// Puts the recorder back on the bundled Mozilla store.
  Future<void> _clearCaFile() async {
    ref.read(recordingSettingsProvider.notifier).setCustomCaPath('');
    if (!mounted) return;
    showDsToast(context: context, title: context.t.recorder.caCustomCleared);
  }

  /// Puts the recordings back under the download folder; existing files
  /// stay where they are.
  Future<void> _resetFolder() async {
    await ref.read(storageFolderOverridesProvider.notifier).reset(StorageFolder.recordings);
    if (!mounted) return;
    showDsToast(context: context, title: context.t.settings.storageFoldersUpdated);
  }

  /// Puts every recording tunable back to its designed defaults, behind a
  /// confirmation. The save folder and the danmaku save formats are not
  /// recorder tunables and stay exactly as they are.
  Future<void> _resetAll() async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.recorder.resetAllConfirmTitle,
      description: t.recorder.resetAllConfirmDesc,
      confirmLabel: t.recorder.resetAll,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(recordingSettingsProvider.notifier).reset();
    if (!mounted) return;
    showDsToast(context: context, title: t.recorder.resetAllDone);
  }

  /// Opens the recordings folder in the system's own file manager.
  Future<void> _openFolder(BuildContext context, String path) async {
    await openDownloadedPath(context, path, failedTitle: context.t.recorder.openFolderFailed);
  }

  Future<void> _editNaming(BuildContext context, WidgetRef ref) {
    final t = context.t;
    return _editText(
      context,
      title: t.recorder.namingTitle,
      hint: t.recorder.namingDialogHint,
      initial: ref.read(recordingSettingsProvider).namingTemplate,
      // The engine fills these in; the dialog says which ones exist and
      // inserts a tapped one, so the template is not guessed from memory.
      fields: [
        (token: '{date}', label: t.recorder.namingFieldDate),
        (token: '{time}', label: t.recorder.namingFieldTime),
        (token: '{platform}', label: t.recorder.namingFieldPlatform),
        (token: '{roomId}', label: t.recorder.namingFieldRoomId),
        (token: '{title}', label: t.recorder.namingFieldTitle),
      ],
      onCommit: (value) => ref.read(recordingSettingsProvider.notifier).setNamingTemplate(value),
    );
  }

  /// The one text edit the pane offers: a dialog with a single field,
  /// committed on confirm (the reference's directory dialog, without the
  /// picker).
  Future<void> _editText(
    BuildContext context, {
    required String title,
    required String hint,
    required String initial,
    required ValueChanged<String> onCommit,
    List<({String token, String label})>? fields,
  }) async {
    final t = context.t;
    final field = TextEditingController(text: initial);
    var value = initial;
    // The dispose rides a finally: an unroutable context throwing out of the
    // dialog must not leak the controller (the try owns only the wait — the
    // commit callback below still runs inside the dialog's own builder).
    try {
      await showAppDialog<void>(
        context: context,
        builder: (context) => AppDialog(
          title: Text(title),
          description: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              Text(hint),
              // The TV branch is the settings dialogs' rule: a live TextField
              // eats the remote's arrow keys and may never raise a soft
              // keyboard (the TvInputField contract).
              Consumer(
                builder: (context, ref, _) {
                  final tv = ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv;
                  return tv
                      ? TvInputField(
                          controller: field,
                          autofocus: true,
                          clearable: true,
                          placeholder: hint,
                          semanticLabel: title,
                          onChanged: (next) => value = next,
                          onSubmitted: (next) {
                            value = next;
                            Navigator.of(context).pop();
                            onCommit(value);
                          },
                        )
                      : DsTextField(
                          controller: field,
                          autofocus: true,
                          clearable: true,
                          placeholder: hint,
                          onChanged: (next) => value = next,
                          // Enter commits, as the app's other dialogs do; a plain pop
                          // would silently drop what was typed.
                          onSubmitted: (next) {
                            value = next;
                            Navigator.of(context).pop();
                            onCommit(value);
                          },
                          semanticLabel: title,
                        );
                },
              ),
              if (fields case final fields?) ...[
                const SizedBox(height: DsSpace.s4),
                Text(t.recorder.namingFieldsCaption),
                Wrap(
                  spacing: DsSpace.s8,
                  runSpacing: DsSpace.s8,
                  children: [
                    for (final entry in fields)
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () {
                          value = '$value${entry.token}';
                          field
                            ..text = value
                            ..selection = TextSelection.collapsed(offset: value.length);
                        },
                        child: Text('${entry.token} · ${entry.label}'),
                      ),
                  ],
                ),
              ],
            ],
          ),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.common.cancel),
            ),
            DsButton(
              onPressed: () {
                Navigator.of(context).pop();
                onCommit(value);
              },
              child: Text(t.common.confirm),
            ),
          ],
        ),
      );
    } finally {
      field.dispose();
    }
  }
}

/// The recorder's cache section: the managed folder's size, the automatic
/// trim switch and cap, and the confirmed clear that skips active takes.
final class _RecordingCacheSection extends ConsumerStatefulWidget {
  const _RecordingCacheSection();

  @override
  ConsumerState<_RecordingCacheSection> createState() => _RecordingCacheSectionState();
}

final class _RecordingCacheSectionState extends ConsumerState<_RecordingCacheSection> {
  int? _bytes;
  bool _busy = false;
  ({int done, int total, String name})? _merging;
  bool _mergeCancelRequested = false;

  @override
  void initState() {
    super.initState();
    unawaited(_measure());
  }

  @override
  void dispose() {
    // The run owns real file moves; dropping this card does not undo them, but
    // it must stop the loop from writing into a widget that is gone.
    _mergeCancelRequested = true;
    super.dispose();
  }

  Future<void> _measure() async {
    try {
      final bytes = await ref.read(recorderEngineProvider).cacheBytes();
      if (mounted) setState(() => _bytes = bytes);
    } on Object {
      // A folder the walk cannot reach is unknown, not empty: writing 0 here
      // dresses the failure up as a clean cache. The row falls back to its
      // placeholder and says so, the same verdict the clean-up path gives.
      if (!mounted) return;
      setState(() => _bytes = null);
      showDsToast(context: context, title: context.t.recorder.cacheFailed, status: DsStatus.danger);
    }
  }

  Future<void> _enforce() async {
    try {
      final bytes = await ref.read(recorderEngineProvider).enforceCacheLimit();
      if (mounted) setState(() => _bytes = bytes);
    } on Object {
      if (mounted) {
        showDsToast(context: context, title: context.t.recorder.cacheFailed, status: DsStatus.danger);
      }
    }
  }

  Future<void> _editLimit() async {
    final value = await showAppDialog<int>(
      context: context,
      builder: (_) => _CacheLimitDialog(initialMb: ref.read(recordingSettingsProvider).cacheLimitMb),
    );
    if (value == null || !mounted) return;
    ref.read(recordingSettingsProvider.notifier).setCacheLimitMb(value);
    await _enforce();
  }

  Future<void> _clear() async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.recorder.cacheClearConfirm,
      description: t.recorder.cacheClearConfirmDesc,
      confirmLabel: t.recorder.cacheClear,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      final bytes = await ref.read(recorderEngineProvider).clearCache();
      if (!mounted) return;
      setState(() => _bytes = bytes);
      showDsToast(context: context, title: t.recorder.cacheCleared);
    } on Object {
      if (mounted) {
        showDsToast(context: context, title: t.recorder.cacheFailed, status: DsStatus.danger);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Brings the takes from other folders into the current one.
  ///
  /// The engine renames on the same volume and copies, measures and only then
  /// deletes across volumes, so a take is never left with one home missing;
  /// this only says how many landed and which did not.
  Future<void> _mergeStranded(List<RecordingTask> stranded) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.recorder.mergeTitle,
      description: t.recorder.mergeBody(count: stranded.length),
      confirmLabel: t.recorder.merge,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _merging = (done: 0, total: stranded.length, name: '');
      _mergeCancelRequested = false;
    });
    final ({int moved, int failed}) result;
    try {
      result = await ref
          .read(recorderEngineProvider)
          .moveStrandedTakes(
            onProgress: (done, total, name) {
              if (mounted) setState(() => _merging = (done: done, total: total, name: name));
            },
            cancelled: () => _mergeCancelRequested,
          )
          .whenComplete(() {
            if (mounted) setState(() => _merging = null);
          });
    } on Object {
      // A store write mid-move throwing leaves takes half moved; the strip
      // must still come down and the viewer must hear that it failed — the
      // call is fired unawaited, so a rethrow would only reach the zone.
      // The merge's own word, not the cache-clearing one this verb used to
      // borrow.
      if (mounted) {
        setState(() => _merging = null);
        showDsToast(context: context, title: t.recorder.mergeFailed, status: DsStatus.danger);
      }
      return;
    }
    if (!mounted) return;
    await _measure();
    if (!mounted) return;
    showDsToast(
      context: context,
      title: result.failed == 0
          ? t.recorder.mergeDone(count: result.moved)
          : t.recorder.mergePartial(moved: result.moved, failed: result.failed),
      status: result.failed == 0 ? DsStatus.success : DsStatus.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final settings = ref.watch(recordingSettingsProvider);
    final controller = ref.read(recordingSettingsProvider.notifier);
    // This section's words turn only when a task settles — its state, the
    // post-processing flag, or the take's saved file — never when a capture
    // ticks its bytes (the files tab's settled rule; the recording signal is
    // the same vocabulary). The list itself is read, not watched: the signal
    // above re-runs this build whenever any of those facts move.
    ref.watch(recordingSettledSignalProvider);
    final tasks = ref.read(recordingTasksProvider).tasks;
    final recording = tasks.any((task) => task.state == RecordingTaskState.recording);
    final processing = tasks.any((task) => task.postProcessing);
    final directory = ref.watch(appPathsProvider).recordings;
    final outside = ref.read(recorderEngineProvider).hasActiveOutside(directory);
    // Settled takes the current folder does not hold, read from the task list
    // this build already watches — the engine owns the moving, the page only
    // counts and names.
    final stranded = strandedTasksOf(tasks, directory.path);
    final running = _merging;
    final blocked = recording || processing || outside;
    return DsListSection(
      header: Text(t.recorder.cacheTitle),
      children: [
        _RecordSwitch(
          icon: DsIcons.database,
          title: t.recorder.cacheLimitEnabled,
          description: t.recorder.cacheLimitEnabledDesc,
          value: settings.cacheLimitEnabled,
          onChanged: (value) {
            controller.setCacheLimitEnabled(value);
            if (value) unawaited(_enforce());
          },
        ),
        if (settings.cacheLimitEnabled)
          DsListRow(
            leading: const DsIcon(DsIcons.hardDrive),
            title: Text(t.recorder.cacheLimit),
            description: Text(t.recorder.cacheLimitDesc),
            detail: Text(_formatMb(settings.cacheLimitMb)),
            onPressed: () => unawaited(_editLimit()),
            showChevron: true,
          ),
        DsListRow(
          leading: const DsIcon(DsIcons.archive),
          title: Text(t.recorder.cacheSize),
          description: Text(
            outside
                ? t.recorder.cacheOtherRoot
                : (recording || processing)
                ? t.recorder.cacheBusy
                : t.recorder.cacheSizeDesc,
          ),
          detail: Text(_bytes == null ? '…' : _formatMb((_bytes! / (1024 * 1024)).round())),
          trailing: DsButton(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.refreshCw, size: 16),
            onPressed: _busy ? null : () => unawaited(_measure()),
            child: Text(t.recorder.cacheRefresh),
          ),
        ),
        // Takes left behind by a folder move are the one thing the figures
        // above cannot reach, so the row that names them also brings them home.
        if (stranded.isNotEmpty || running != null)
          DsListRow(
            leading: const DsIcon(DsIcons.folderVideo),
            title: Text(t.recorder.merge),
            description: Text(
              running == null
                  ? t.recorder.mergeDesc(count: stranded.length)
                  : t.recorder.mergeRunning(done: running.done + 1, total: running.total, name: running.name),
            ),
            trailing: DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: running == null
                  ? () => unawaited(_mergeStranded(stranded))
                  : () => setState(() => _mergeCancelRequested = true),
              child: Text(running == null ? t.recorder.merge : t.common.cancel),
            ),
          ),
        DsListRow(
          leading: const DsIcon(DsIcons.trash2),
          title: Text(t.recorder.cacheClear),
          description: Text(t.recorder.cacheClearDesc),
          destructive: true,
          trailing: DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: _busy || blocked ? null : () => unawaited(_clear()),
            child: Text(t.recorder.cacheClear),
          ),
        ),
      ],
    );
  }
}

/// The window a schedule editor returns; applied to the task on Confirm.
typedef _ScheduleDraft = ({
  bool check,
  bool enabled,
  Set<int> days,
  int start,
  int end,
  bool stopAtEnd,
  int checkSeconds,
  bool checkBackoff,
  int maxCheckSeconds,
});

/// The take's schedule editor: a switch, weekday chips, two time pickers and
/// the window-end policy. A dialog because it is a short form, not a page.
final class _RoomSettingsPanel extends StatefulWidget {
  const _RoomSettingsPanel({required this.task});

  final RecordingTask task;

  @override
  State<_RoomSettingsPanel> createState() => _RoomSettingsPanelState();
}

final class _RoomSettingsPanelState extends State<_RoomSettingsPanel> {
  late bool _enabled = widget.task.scheduleEnabled;
  late Set<int> _days = widget.task.scheduleDays.toSet();
  late int _start = widget.task.scheduleStartMinutes;
  late int _end = widget.task.scheduleEndMinutes;
  late bool _stopAtEnd = widget.task.stopAtWindowEnd;
  late bool _check = widget.task.enabled;
  late int _checkSeconds = widget.task.checkSeconds;
  late bool _checkBackoff = widget.task.checkBackoff;
  late int _maxCheckSeconds = widget.task.maxCheckSeconds;

  static DsTime _timeOf(int minutes) {
    final value = minutes.clamp(0, 1439);
    return DsTime(value ~/ 60, value % 60);
  }

  /// The end field's own read side: the stored end is 0–1440 and 1440 is
  /// 24:00 — a picker shows it as 00:00 and the write side folds a picked
  /// 00:00 back to 1440, so the read side must open the same door or every
  /// default schedule reads 23:59.
  static DsTime _timeOfEnd(int minutes) {
    final value = minutes.clamp(0, 1440);
    return value == 1440 ? const DsTime(0, 0) : DsTime(value ~/ 60, value % 60);
  }

  void _toggleDay(int day, bool selected) {
    final next = {..._days};
    if (selected) {
      next.add(day);
    } else {
      next.remove(day);
    }
    setState(() => _days = next.isEmpty ? {1, 2, 3, 4, 5, 6, 7} : next);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return AppPanel(
      title: Text(t.recorder.roomSettings),
      footer: Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.common.cancel),
            ),
          ),
          Expanded(
            child: DsButton(
              onPressed: () => Navigator.of(context).pop((
                check: _check,
                enabled: _enabled,
                days: _days,
                start: _start,
                end: _end,
                stopAtEnd: _stopAtEnd,
                checkSeconds: _checkSeconds,
                checkBackoff: _checkBackoff,
                maxCheckSeconds: _maxCheckSeconds,
              )),
              child: Text(t.common.confirm),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s16,
        children: [
          SettingsConfigRow(
            leading: const DsIcon(DsIcons.radar),
            title: t.recorder.roomCheckTitle,
            description: t.recorder.roomCheckDesc,
            control: DsSwitch(
              value: _check,
              onChanged: (value) => setState(() => _check = value),
              semanticLabel: t.recorder.roomCheckTitle,
            ),
          ),
          SettingsConfigRow(
            leading: const DsIcon(DsIcons.clock),
            title: t.recorder.scheduleEnableTitle,
            description: t.recorder.scheduleEnableDesc,
            control: DsSwitch(
              value: _enabled,
              onChanged: (value) => setState(() => _enabled = value),
              semanticLabel: t.recorder.scheduleEnableTitle,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s8,
            children: [
              Text(t.recorder.scheduleDaysTitle, style: theme.typography.caption.copyWith(color: colors.textMuted)),
              Wrap(
                spacing: DsSpace.s8,
                runSpacing: DsSpace.s8,
                children: [
                  for (var day = 1; day <= 7; day++)
                    DsChip(
                      label: Text(_scheduleDayLabel(t, day)),
                      selected: _days.contains(day),
                      onChanged: _enabled ? (selected) => _toggleDay(day, selected) : null,
                      semanticLabel: _scheduleDayLabel(t, day),
                    ),
                ],
              ),
              Wrap(
                spacing: DsSpace.s8,
                runSpacing: DsSpace.s8,
                children: [
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    onPressed: _enabled ? () => setState(() => _days = {1, 2, 3, 4, 5, 6, 7}) : null,
                    child: Text(t.recorder.scheduleEveryDay),
                  ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    onPressed: _enabled ? () => setState(() => _days = {1, 2, 3, 4, 5}) : null,
                    child: Text(t.recorder.scheduleWorkdays),
                  ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    onPressed: _enabled ? () => setState(() => _days = {6, 7}) : null,
                    child: Text(t.recorder.scheduleWeekend),
                  ),
                ],
              ),
            ],
          ),
          Row(
            spacing: DsSpace.s12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s4,
                  children: [
                    Text(
                      t.recorder.scheduleStartTitle,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    DsTimePicker(
                      value: _timeOf(_start),
                      onChanged: _enabled ? (time) => setState(() => _start = time?.inMinutes ?? _start) : null,
                      placeholder: 'HH:mm',
                      semanticLabel: t.recorder.scheduleStartTitle,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s4,
                  children: [
                    Text(
                      t.recorder.scheduleEndTitle,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    DsTimePicker(
                      value: _timeOfEnd(_end),
                      onChanged: _enabled
                          ? (time) {
                              if (time == null) return;
                              setState(() => _end = time.inMinutes == 0 ? 1440 : time.inMinutes);
                            }
                          : null,
                      placeholder: 'HH:mm',
                      semanticLabel: t.recorder.scheduleEndTitle,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Text(t.recorder.scheduleOvernightHint, style: theme.typography.caption.copyWith(color: colors.textMuted)),
          SettingsConfigRow(
            leading: const DsIcon(DsIcons.squareStop),
            title: t.recorder.scheduleStopAtEnd,
            description: t.recorder.scheduleStopAtEndDesc,
            control: DsSwitch(
              value: _stopAtEnd,
              onChanged: _enabled ? (value) => setState(() => _stopAtEnd = value) : null,
              semanticLabel: t.recorder.scheduleStopAtEnd,
            ),
          ),
          // The room's own live-check cadence: one weekly show and one
          // all-day room should not share an interval.
          _RecordSlider(
            icon: DsIcons.timer,
            title: t.recorder.liveCheckSecondsTitle,
            description: t.recorder.liveCheckSecondsDesc,
            detail: t.recorder.seconds(count: _checkSeconds),
            value: _checkSeconds.toDouble(),
            min: 10,
            max: 300,
            divisions: 29,
            onChanged: (value) => setState(() => _checkSeconds = value.round()),
            semanticLabel: t.recorder.liveCheckSecondsTitle,
          ),
          SettingsConfigRow(
            leading: const DsIcon(DsIcons.activity),
            title: t.recorder.checkBackoff,
            description: t.recorder.checkBackoffDesc,
            control: DsSwitch(
              value: _checkBackoff,
              onChanged: (value) => setState(() => _checkBackoff = value),
              semanticLabel: t.recorder.checkBackoff,
            ),
          ),
          if (_checkBackoff)
            _RecordSlider(
              icon: DsIcons.hourglass,
              title: t.recorder.maxCheckSecondsTitle,
              description: t.recorder.maxCheckSecondsDesc,
              detail: t.recorder.seconds(count: _maxCheckSeconds),
              value: _maxCheckSeconds.toDouble(),
              min: 60,
              max: 3600,
              divisions: 59,
              onChanged: (value) => setState(() => _maxCheckSeconds = (value / 60).round() * 60),
              semanticLabel: t.recorder.maxCheckSecondsTitle,
            ),
        ],
      ),
    );
  }
}

/// The cap editor: typed freely, committed on Confirm so a half-typed
/// "2048" never trims the folder at "2" MB.
final class _CacheLimitDialog extends StatefulWidget {
  const _CacheLimitDialog({required this.initialMb});

  final int initialMb;

  @override
  State<_CacheLimitDialog> createState() => _CacheLimitDialogState();
}

final class _CacheLimitDialogState extends State<_CacheLimitDialog> {
  late num? _draft = widget.initialMb;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AppDialog(
      title: Text(t.recorder.cacheLimit),
      description: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s12,
        children: [
          Text(t.recorder.cacheLimitDesc),
          DsNumberField(
            value: _draft,
            min: kRecordingCacheLimitMinMb,
            max: kRecordingCacheLimitMaxMb,
            unit: 'MB',
            autofocus: true,
            semanticLabel: t.recorder.cacheLimit,
            onChanged: (value) => setState(() => _draft = value),
          ),
        ],
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
        DsButton(
          onPressed: _draft == null ? null : () => Navigator.of(context).pop(_draft!.round()),
          child: Text(t.common.confirm),
        ),
      ],
    );
  }
}
