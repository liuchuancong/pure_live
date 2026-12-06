import 'dart:async' show Timer, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart' show LiveRoom;
import 'package:pure_live/app/app.dart' show appLog, sitesProvider;
import 'package:pure_live/features/settings/pages/wallpaper_download_manager.dart' show openDownloadedPath;
import 'package:pure_live/features/settings/settings.dart'
    show SettingsSection, kPreferredResolutionChoices, openSettingsSectionStandalone;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/recorder/recorder.dart';
import 'package:pure_live/modules/live/room/controller/room_controller.dart' show roomProvider;
import 'package:pure_live/modules/live/room/page/player_surface.dart' show toggleRoomRecording;
import 'package:pure_live/shared/player/recording_indicator.dart' show RecordingIndicator;
import 'package:pure_live/shared/record/record_display.dart' show recorderWarningText;
import 'package:pure_live/shared/shared.dart' show AppPanel, localizedSiteName, showAppPanel;
import 'package:pure_live/shared/widgets/action_panel.dart' show showActionsPanel;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;

/// The room's own recording panel: what this room's capture is doing and
/// what it has already written, with the verbs on both — start and stop and
/// play right here, so managing this room's takes never means leaving the
/// room.
///
/// The panel splits into two panes under one segmented switch: 录制 drives
/// the capture (the transport card and the record-when-live card), 录制文件
/// shelves the finished takes as thumbnail rows with their own verbs —
/// play, the take's folder, delete — on each row. The settings page sits in
/// the top row where any amount of content cannot push it away.
///
/// The figures come from the task store, which the engine writes once a second
/// while bytes move. The clock is the exception and ticks on its own: a number
/// that only changes when the file grows reads as frozen on a stream that is
/// merely buffering, and a viewer who thinks a capture stopped will stop it.
final class RoomRecordTab extends ConsumerStatefulWidget {
  /// The panel.
  const RoomRecordTab({super.key});

  @override
  ConsumerState<RoomRecordTab> createState() => _RoomRecordTabState();
}

/// The panel's two panes: the capture the room is driving, and the files it
/// has already written — separate views, because a shelf of takes reads as
/// inventory and a running capture reads as control, and one long scroll
/// made the second wait behind the first.
enum _RoomPane { live, files }

final class _RoomRecordTabState extends ConsumerState<RoomRecordTab> with SingleTickerProviderStateMixin {
  Timer? _tick;
  bool _ticking = false;
  bool _toggling = false;
  String? _pickedQuality;

  /// The room the picked quality belongs to, so a room switch (this tab's
  /// state survives it) starts the next room's picker clean.
  String? _qualityRoomKey;
  _RoomPane _pane = _RoomPane.live;
  // The live dot breathes: a fixed red circle reads as a label, a breathing
  // one reads as on air — every recorder's REC dot does this, and the eye
  // has learned to look for the pulse. The breath runs only while a capture
  // is running ([_syncTicker] starts and stops it); an idle tab buys no
  // 60fps ticker any more than it buys the one-second timer.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
    lowerBound: 0.35,
  );

  @override
  void dispose() {
    _tick?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  /// Runs the one-second repaint only while a take is being captured; a waiting
  /// or finished room has nothing to count and buys no timer.
  void _syncTicker({required bool running}) {
    if (running == _ticking) return;
    _ticking = running;
    if (running) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
    }
    _tick?.cancel();
    _tick = null;
    if (!running) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  /// Starts or stops this room's capture — guarded against rapid double-taps
  /// while stream lookup or FFmpeg startup is in flight.
  Future<void> _toggle() async {
    if (_toggling) return;
    setState(() => _toggling = true);
    try {
      await toggleRoomRecording(context, ref, qualityLabel: _pickedQuality);
    } finally {
      if (mounted) setState(() => _toggling = false);
    }
  }

  /// Updates the room's chosen recording quality, persisting onto its
  /// [RecordingTask] when one already exists.
  Future<void> _setQuality(String quality, RecordingTask? task) async {
    setState(() => _pickedQuality = quality);
    if (task == null) return;
    try {
      await ref.read(recordingTasksProvider.notifier).add(task.copyWith(quality: quality));
    } on Object catch (error) {
      // The pick stays on screen, so a write that never landed must say so
      // — the recorder page's own quality edit gives the same word.
      appLog.forCategory('recorder').warning('quality edit failed', fields: {'task': task.id, 'error': '$error'});
      if (mounted) showDsToast(context: context, title: context.t.recorder.saveFailed, status: DsStatus.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final room = ref.watch(roomProvider.select((state) => state.room));
    // A hand-picked quality belongs to the room it was picked on: this tab
    // is const in the layout, so a room switch reuses this state — the old
    // room's pick pre-filled here would be silently dropped by the new
    // room's own ladder.
    final identity = room == null ? null : '${room.ref.platform}:${room.ref.roomId}';
    if (identity != _qualityRoomKey) {
      _qualityRoomKey = identity;
      _pickedQuality = null;
    }
    final task = room == null
        ? null
        : ref
              .watch(recordingTasksProvider)
              .tasks
              .where((candidate) => candidate.id == '${room.ref.platform}:${room.ref.roomId}')
              .firstOrNull;
    final recording = task != null && task.state == RecordingTaskState.recording;
    final armed = task?.enabled ?? false;
    final takesCount = room == null
        ? 0
        : (ref.watch(recordingLibraryProvider).value ?? const <RecordingTake>[])
              .where((take) => take.playable && take.platformId == room.ref.platform && take.roomId == room.ref.roomId)
              .length;
    _syncTicker(running: recording);

    return Column(
      children: [
        // The switch and settings icon share one compact pinned top row so
        // narrow chat columns never squeeze the segment labels.
        Padding(
          padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s12, DsSpace.s12, DsSpace.s8),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: DsSegmentedControl<_RoomPane>(
                  value: _pane,
                  onChanged: (pane) => setState(() => _pane = pane),
                  segments: [
                    DsSegment(value: _RoomPane.live, label: Text(context.t.room.tabRecording)),
                    DsSegment(
                      value: _RoomPane.files,
                      label: Text(
                        takesCount == 0
                            ? context.t.room.recordFilesPane
                            : '${context.t.room.recordFilesPane} $takesCount',
                      ),
                    ),
                  ],
                ),
              ),
              _settingsButton(),
            ],
          ),
        ),
        DsLine(color: colors.border),
        Expanded(
          child: _pane == _RoomPane.live
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s12, DsSpace.s12, DsSpace.s16),
                  children: [
                    // One card tells the whole capture: the transport above,
                    // the record-when-live switch as its foot — an orphan
                    // switch in its own card read as a second, unrelated
                    // thing.
                    _statusCard(task: task, room: room, armed: armed),
                  ],
                )
              : _filesPane(room: room),
        ),
      ],
    );
  }

  /// The recorder's settings page — quality, segments, schedule shape — as a
  /// compact icon verb matching the shield panel's top row.
  Widget _settingsButton() {
    final t = context.t;
    return DsTooltip(
      message: t.recorder.settingsOpen,
      excludeFromSemantics: true,
      child: DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: t.recorder.settingsOpen,
        onPressed: () => openSettingsSectionStandalone(context, ref, SettingsSection.recording),
        icon: const DsIcon(DsIcons.settings, size: 16),
      ),
    );
  }

  /// The capture's own card, built like a recorder's transport: the state
  /// line on top (a breathing dot when on air), the elapsed clock as the
  /// hero figure with its size·rate line under it, the session's facts as
  /// label:value tiles, the start/stop verb as one full-width block, and the
  /// record-when-live switch as the card's foot — the recorder-page pattern
  /// (OBS's own Start Recording block): the verb is a destination, not a
  /// chip at the end of a row.
  Widget _statusCard({required RecordingTask? task, required LiveRoom? room, required bool armed}) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final recording = task != null && task.state == RecordingTaskState.recording;
    // The take's segments are being joined into its file: neither recording
    // nor stopped, and the state words say so where the raw state cannot.
    final joining = task?.postProcessing ?? false;
    final joinPercent = joining && task != null && task.postProcessingProgress >= 0
        ? (task.postProcessingProgress.clamp(0.0, 1.0) * 100).round()
        : null;
    final (word, tone) = task == null
        ? (t.recorder.stateIdle, DsStatus.neutral)
        : joining
        ? (
            joinPercent == null ? t.recorder.stateProcessing : '${t.recorder.stateProcessing} $joinPercent%',
            DsStatus.info,
          )
        : switch (task.state) {
            RecordingTaskState.recording => (t.recorder.stateRecording, DsStatus.danger),
            RecordingTaskState.waiting =>
              armed ? (t.recorder.stateWaiting, DsStatus.warning) : (t.recorder.statePaused, DsStatus.neutral),
            RecordingTaskState.stopped => (t.recorder.stateStopped, DsStatus.success),
            RecordingTaskState.failed => (t.recorder.stateFailed, DsStatus.danger),
          };
    final elapsed = recording ? DateTime.now().difference(task.startedAt) : null;
    final failureMessage = !recording && !joining && task?.state == RecordingTaskState.failed
        ? (task!.errorText.trim().isNotEmpty ? task.errorText.trim() : t.recorder.failureStartFailed)
        : null;
    final warningMessage =
        !recording &&
            !joining &&
            failureMessage == null &&
            (task?.warning ?? '').isNotEmpty &&
            task!.warning != kRecordingFileDeletedWarning
        ? recorderWarningText(t, task.warning)
        : null;
    // The take's own average rather than the stream's instantaneous rate: the
    // store keeps bytes and media time and no live bitrate, which is all a
    // recording can honestly answer with. Media time over the wall clock: a
    // stalled stream writes fewer bytes than the clock says, and the average
    // should say what landed. Zero bytes answers nothing, on a waiting room
    // as on a just-started take.
    final mediaTime = Duration(milliseconds: task?.durationMs ?? 0);
    final bitrate = task == null
        ? ''
        : formatRecordingBitrate(
            task.bytes,
            mediaTime > Duration.zero ? mediaTime : DateTime.now().difference(task.startedAt),
          );
    // What the clock's line already says is not repeated in the tiles: size
    // and rate ride under the hero figure, the tiles hold the per-take facts
    // a viewer checks once — quality, danmaku, resolution, segments. A live
    // danmaku count only while the capture runs; a take recorded without a
    // chat file says nothing about one — "0 条" would read as a capture that
    // lost every line.
    // The live count is null while the chat writer is still opening (and
    // when the take records without one at all): interpolating it would
    // read the literal word "null" — the tile stays out instead, the same
    // contract the engine's own doc states for the room card.
    final entries = recording ? ref.read(recorderEngineProvider).chatEntries(task.id) : null;
    final tiles = <(String, String)>[
      if (task != null) (t.room.recordLabelQuality, task.quality.isEmpty ? t.recorder.qualityBest : task.quality),
      if (entries != null) (t.room.recordLabelDanmaku, '$entries'),
      if (task != null && task.videoWidth > 0 && task.videoHeight > 0)
        (t.room.recordLabelResolution, '${task.videoWidth}×${task.videoHeight}'),
      if (recording) (t.room.recordLabelSegment, t.room.recordSegmentN(index: task.segments < 1 ? 1 : task.segments)),
      if (!recording && task != null && task.bytes > 0) (t.room.recordLabelSize, formatRecordingBytes(task.bytes)),
    ];

    return DsListSection(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s8,
            children: [
              // The state line: dot and word, the word in the status's own
              // color while on air — red is not decoration here, it is the
              // recorder's oldest signal.
              Row(
                spacing: DsSpace.s8,
                children: [
                  _statusDot(tone: tone, recording: recording, colors: colors),
                  Text(
                    word,
                    style: theme.typography.heading.copyWith(color: recording ? colors.status(tone).text : colors.text),
                  ),
                ],
              ),
              if (elapsed != null) ...[
                Text(
                  RecordingIndicator.formatElapsed(elapsed),
                  style: theme.typography.numeric(
                    theme.typography.display.copyWith(color: colors.text, fontWeight: FontWeight.w600, height: 1.1),
                  ),
                ),
                // The clock's companion line: what the take has landed so
                // far, said in the same breath as the time it took.
                if (recording && (task.bytes > 0 || bitrate.isNotEmpty))
                  Text(
                    [
                      if (recording && task.bytes > 0) formatRecordingBytes(task.bytes),
                      if (bitrate.isNotEmpty) bitrate,
                    ].join('  ·  '),
                    style: theme.typography.small.copyWith(color: colors.textMuted),
                  ),
              ],
              if (joining && task != null)
                DsProgressBar(
                  value: task.postProcessingProgress >= 0 ? task.postProcessingProgress.clamp(0.0, 1.0) : null,
                  semanticLabel: t.recorder.stateProcessing,
                  style: const DsProgressBarStyle(height: 6),
                ),
              if (failureMessage != null)
                DsAlert(status: DsStatus.danger, title: Text(failureMessage))
              else if (warningMessage != null)
                DsAlert(status: DsStatus.warning, title: Text(warningMessage)),
              if (armed && !recording && !joining)
                Text(
                  t.room.recordCheckEvery(
                    seconds: task?.checkSeconds ?? ref.read(recordingSettingsProvider).schedule.liveCheckSeconds,
                  ),
                  style: theme.typography.small.copyWith(color: colors.textMuted),
                ),
              if (tiles.isNotEmpty)
                for (final row in _chunk(tiles)) ...[
                  Row(
                    spacing: DsSpace.s8,
                    children: [
                      Expanded(child: _factTile(row.first, theme, colors)),
                      if (row.length > 1) Expanded(child: _factTile(row.last, theme, colors)),
                      if (row.length == 1) const Expanded(child: SizedBox()),
                    ],
                  ),
                ],
              // Inline recording quality picker: lists the live room's real
              // qualities (or standard presets when offline).
              if (room != null) _qualityPickerRow(task: task, disabled: recording || joining),
              const SizedBox(height: DsSpace.s4),
              SizedBox(
                width: double.infinity,
                child: DsButton(
                  variant: recording ? DsButtonVariant.danger : DsButtonVariant.primary,
                  size: DsSize.lg,
                  loading: _toggling,
                  leading: DsIcon(recording ? DsIcons.squareStop : DsIcons.disc, size: 16),
                  onPressed: joining || _toggling ? null : () => unawaited(_toggle()),
                  child: Text(recording ? t.room.stopRecording : t.room.startRecording),
                ),
              ),
              // The card's foot: record when live, bound to `task.enabled` so
              // the switch stays truthful across waiting, recording, and
              // finished takes alike.
              if (room != null) ...[
                Container(height: 1, color: colors.border),
                DsSwitch(
                  value: ref.watch(recordingSettingsProvider.select((s) => s.recordDanmaku)),
                  onChanged: (value) {
                    ref.read(recordingSettingsProvider.notifier).recordDanmaku = value;
                    ref.read(recorderEngineProvider).setChatRecording(enabled: value);
                  },
                  label: Text(t.recorder.recordChatTitle),
                  description: Text(t.recorder.recordChatDescription),
                ),
                DsSwitch(
                  value: armed,
                  onChanged: (_) => unawaited(toggleRoomAutoRecord(context, ref, room, task)),
                  label: Text(t.room.autoRecordOn),
                  description: Text(
                    armed
                        ? t.room.autoRecordArmed(
                            seconds:
                                task?.checkSeconds ?? ref.watch(recordingSettingsProvider).schedule.liveCheckSeconds,
                          )
                        : t.room.autoRecordHint,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// The state dot: the status's own signal color, breathing while the
  /// capture runs — on air is something the eye should catch peripherally.
  Widget _statusDot({required DsStatus tone, required bool recording, required DsColors colors}) {
    final color = colors.status(tone).signal;
    if (!recording) {
      return Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
      );
    }
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: color.withValues(alpha: _pulse.value),
          borderRadius: BorderRadius.circular(4),
          boxShadow: [BoxShadow(color: color.withValues(alpha: _pulse.value * 0.45), blurRadius: 8, spreadRadius: 1)],
        ),
      ),
    );
  }

  /// One fact tile: the label muted and small above the value plain and
  /// strong — a place to look up, not a sentence to read.
  Widget _factTile((String, String) fact, DsThemeData theme, DsColors colors) {
    final (label, value) = fact;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
      decoration: DsBoxDecoration(
        color: colors.control,
        borderRadius: BorderRadius.circular(theme.radii.nested(theme.radii.card, DsSpace.s5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(label, style: theme.typography.caption.copyWith(color: colors.textSubtle)),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.labelStrong.copyWith(color: colors.text),
          ),
        ],
      ),
    );
  }

  /// Inline quality dropdown so viewers can pick the exact stream quality
  /// before starting a live room recording (or for auto-record).
  Widget _qualityPickerRow({required RecordingTask? task, required bool disabled}) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final liveQualities = ref.watch(roomProvider.select((state) => state.qualities));
    final defaultQuality = ref.watch(recordingSettingsProvider.select((s) => s.defaultQuality));
    final choices = <String>[
      for (final q in liveQualities)
        if (q.label.trim().isNotEmpty) q.label.trim(),
      if (liveQualities.isEmpty) ...kPreferredResolutionChoices,
    ];
    final seen = <String>{};
    final uniqueChoices = <String>[
      for (final label in choices)
        if (seen.add(label)) label,
    ];
    final effective = (_pickedQuality ?? task?.quality ?? '').trim();
    if (effective.isNotEmpty && seen.add(effective)) {
      uniqueChoices.insert(0, effective);
    }
    final defaultLabel = '${t.recorder.qualityBest} ($defaultQuality)';
    return Row(
      spacing: DsSpace.s8,
      children: [
        // Flexible: this row lives in the app's narrowest column, and a
        // longer locale's word must not push the select out.
        Flexible(
          child: Text(
            t.room.recordLabelQuality,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.small.copyWith(color: colors.textMuted),
          ),
        ),
        Expanded(
          child: DsSelect<String>(
            value: effective,
            semanticLabel: t.room.recordLabelQuality,
            options: [
              DsSelectOption(value: '', label: defaultLabel),
              for (final label in uniqueChoices) DsSelectOption(value: label, label: label),
            ],
            onChanged: disabled
                ? null
                : (value) {
                    if (value != null) unawaited(_setQuality(value, task));
                  },
          ),
        ),
      ],
    );
  }

  /// Splits the facts into rows of two, order kept.
  Iterable<List<(String, String)>> _chunk(List<(String, String)> facts) sync* {
    for (var i = 0; i < facts.length; i += 2) {
      yield facts.sublist(i, math.min(i + 2, facts.length));
    }
  }

  /// The files pane: this room's finished takes as playlist rows — the
  /// title on the first line, the platform, the weight and the moment on
  /// the second, a duration badge leading them. No covers: a shelf
  /// of one room's takes reads by its words and its lengths, and the rows
  /// stay one glance tall. Tap plays; a right press and a long press open
  /// the verbs the ellipsis does.
  Widget _filesPane({required LiveRoom? room}) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final platform = room?.ref.platform;
    final roomId = room?.ref.roomId;
    final takesAsync = ref.watch(recordingLibraryProvider);
    final takes = [
      for (final take in takesAsync.value ?? const <RecordingTake>[])
        if (take.playable && platform != null && take.platformId == platform && take.roomId == roomId) take,
    ];
    // The shelf's weight: what this room's takes have laid on the disk, so a
    // cleanup decision does not need each row read for it.
    final totalBytes = takes.fold<int>(0, (sum, take) => sum + take.bytes);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s8, DsSpace.s8, DsSpace.s4),
          child: Row(
            spacing: DsSpace.s6,
            children: [
              Expanded(
                child: Text(
                  takes.isEmpty ? t.room.recordFilesPane : t.room.roomRecordTakes(count: takes.length),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ),
              if (takes.isNotEmpty)
                Text(
                  t.room.roomRecordTakesTotalSize(size: formatRecordingBytes(totalBytes)),
                  style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle)),
                ),
              DsTooltip(
                message: t.recorder.refresh,
                excludeFromSemantics: true,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.xs,
                  semanticLabel: t.recorder.refresh,
                  onPressed: takesAsync.isLoading
                      ? null
                      : () {
                          ref.read(recordingCoversProvider.notifier).resetAttempts();
                          unawaited(ref.read(recordingLibraryProvider.notifier).refresh());
                        },
                  icon: const DsIcon(DsIcons.refreshCw, size: 14),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: takes.isEmpty
              ? takesAsync.isLoading
                    ? const Center(child: DsSpinner())
                    : takesAsync.hasError
                    ? Center(
                        child: DsEmptyState(
                          icon: const DsIcon(DsIcons.folderOpen),
                          title: Text(t.recorder.libraryFailedTitle),
                          description: Text(t.recorder.libraryFailedBody(error: '${takesAsync.error}')),
                          actions: [
                            DsButton(
                              onPressed: () => unawaited(ref.read(recordingLibraryProvider.notifier).refresh()),
                              child: Text(t.recorder.refresh),
                            ),
                          ],
                        ),
                      )
                    : Center(
                        child: DsEmptyState(
                          icon: const DsIcon(DsIcons.video),
                          title: Text(t.room.roomRecordTakesEmpty),
                        ),
                      )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(DsSpace.s8, DsSpace.s4, DsSpace.s8, DsSpace.s16),
                  itemCount: takes.length,
                  separatorBuilder: (_, _) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
                    child: DsLine(color: colors.border),
                  ),
                  itemBuilder: (context, index) => _takeCard(takes[index], takes),
                ),
        ),
      ],
    );
  }

  /// One compact file-manager row inside the live room's files tab.
  Widget _takeCard(RecordingTake take, List<RecordingTake> around) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final bytes = take.bytes > 0 ? formatRecordingBytes(take.bytes) : null;
    final duration = take.duration != null ? formatRecordingDuration(take.duration!) : null;
    final ext = take.filePath == null || !take.filePath!.contains('.')
        ? null
        : take.filePath!.split('.').last.toUpperCase();
    final meta = [?duration, ?bytes, ?ext, formatRecordingMoment(take.takenAt)].join(' · ');
    return GestureDetector(
      key: ValueKey(take.filePath ?? take.folder),
      behavior: HitTestBehavior.opaque,
      onSecondaryTapUp: (_) => unawaited(_takeActions(take)),
      onLongPress: () => unawaited(_takeActions(take)),
      child: DsPressable(
        // No label here: a label makes DsPressable exclude the whole subtree
        // (the identity bar's rule), and this row's own actions — folder,
        // delete, more — must stay reachable for a screen reader. The title
        // and meta texts inside merge into the press and speak for it.
        onPressed: () =>
            unawaited(playRecordingTake(context, ref, around: around, take: take, platformName: _platformName)),
        builder: (context, states, _) {
          // Keyboard/remote focus paints like hover: without it a focused take
          // row gives no feedback before Enter plays it (module-wide
          // hovered||focused precedent).
          final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s8),
            decoration: BoxDecoration(color: hovered ? colors.hover : null, borderRadius: BorderRadius.circular(8)),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: RecorderTakeCover(take: take, width: 68, height: 38, showPlayOverlay: hovered),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        take.roomTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.small.copyWith(color: colors.text, fontWeight: FontWeight.w500),
                      ),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
                      ),
                    ],
                  ),
                ),
                if (hovered) ...[
                  DsTooltip(
                    message: t.recorder.openFolder,
                    excludeFromSemantics: true,
                    child: _cardAction(
                      icon: DsIcons.folderOpen,
                      semanticLabel: t.recorder.openFolder,
                      onTap: () => unawaited(openDownloadedPath(context, take.folder)),
                    ),
                  ),
                  DsTooltip(
                    message: t.recorder.delete,
                    excludeFromSemantics: true,
                    child: _cardAction(
                      icon: DsIcons.trash2,
                      semanticLabel: t.recorder.delete,
                      onTap: () => unawaited(_deleteTake(take)),
                    ),
                  ),
                ] else
                  DsTooltip(
                    message: t.common.more,
                    excludeFromSemantics: true,
                    child: _cardAction(
                      icon: DsIcons.ellipsis,
                      semanticLabel: t.common.more,
                      onTap: () => unawaited(_takeActions(take)),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// One card verb: a quiet glyph that stays out of the frame's way.
  Widget _cardAction({required DsIconData icon, required String semanticLabel, required VoidCallback onTap}) {
    return DsButton.icon(
      variant: DsButtonVariant.ghost,
      size: DsSize.sm,
      semanticLabel: semanticLabel,
      onPressed: onTap,
      icon: DsIcon(icon, size: 15, color: DsTheme.colorsOf(context).textSubtle),
    );
  }

  /// One take's verbs as the app's action panel: the file manager and the
  /// delete walk, as list rows — the same surface the room's own more menu
  /// uses, so the panel's verbs read as the app's verbs.
  Future<void> _takeActions(RecordingTake take) {
    final t = context.t;
    return showActionsPanel(
      context,
      title: take.roomTitle,
      children: [
        DsListSection(
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.folder, size: 16),
              title: Text(t.recorder.openFolder),
              onPressed: () {
                Navigator.of(context).pop();
                unawaited(openDownloadedPath(context, take.folder));
              },
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.trash2, size: 16),
              title: Text(t.recorder.delete),
              destructive: true,
              onPressed: () {
                Navigator.of(context).pop();
                unawaited(_deleteTake(take));
              },
            ),
          ],
        ),
      ],
    );
  }

  /// Deletes one take where it is listed: the confirmation the centre uses,
  /// then the same walk — the folder goes, and the task's row says its file
  /// is gone instead of pointing into nothing. A take the engine is still
  /// writing or joining is refused, and the toast says so.
  Future<void> _deleteTake(RecordingTake take) async {
    final t = context.t;
    final ok = await showAppConfirm(
      context: context,
      title: t.recorder.deleteTakeTitle(name: take.name),
      description: t.recorder.deleteTakeBody(count: 1),
      confirmLabel: t.recorder.delete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    final removed = await ref.read(recordingLibraryProvider.notifier).deleteTake(take);
    if (!mounted) return;
    showDsToast(context: context, title: removed ? t.recorder.deletedToast(count: 1) : t.recorder.deleteBlocked);
    if (!removed) return;
    final original = take.task;
    final file = take.filePath;
    if (original != null && file != null) {
      final store = ref.read(recordingTasksProvider.notifier);
      final current = ref.read(recordingTasksProvider).tasks.where((task) => task.id == original.id).firstOrNull;
      if (current != null && current.startedAt.isAtSameMomentAs(original.startedAt) && taskOwnsFile(current, file)) {
        try {
          if (current.state == RecordingTaskState.stopped) {
            await store.setStopped(
              current.id,
              expectedStartedAt: current.startedAt,
              filePath: current.takeDirectory,
              bytes: 0,
              warning: kRecordingFileDeletedWarning,
            );
          } else {
            await store.add(current.copyWith(filePath: current.takeDirectory, bytes: 0));
          }
        } on Object catch (error) {
          // The file itself is gone — the viewer's ask already happened and
          // said so. Only the task row's follow-up write failed; that lands
          // in the log, and the row's next refresh re-reads the disk.
          appLog
              .forCategory('recorder')
              .warning('delete row update failed', fields: {'task': current.id, 'error': '$error'});
        }
      }
    }
  }

  /// A platform id's display name, or the id itself when the registry does
  /// not know it — the preview player's group labels speak the site's name.
  String _platformName(String id) {
    final site = ref.read(sitesProvider).getById(id);
    return site == null ? id : localizedSiteName(site);
  }
}

/// Arms or disarms live-check auto-recording for [detail].
///
/// Enabling sets `enabled: true` (preserving any active session or saved
/// schedule) and triggers an immediate live check. Disabling preserves rows
/// that already have recorded files, a schedule, or an active capture, only
/// removing bare waiting stubs with no history.
Future<void> toggleRoomAutoRecord(BuildContext context, WidgetRef ref, LiveRoom detail, RecordingTask? task) async {
  final t = context.t;
  final tasks = ref.read(recordingTasksProvider.notifier);
  try {
    if (task != null && task.enabled) {
      final bareWaiting =
          task.state == RecordingTaskState.waiting &&
          !task.scheduleEnabled &&
          (task.filePath ?? '').trim().isEmpty &&
          task.bytes == 0;
      if (bareWaiting) {
        await tasks.remove(task.id);
      } else {
        await tasks.setEnabled(task.id, enabled: false);
      }
      if (!context.mounted) return;
      showDsToast(context: context, title: t.room.autoRecordRemoved, status: DsStatus.success);
      return;
    }
    if (!ref.read(recordingTasksProvider).ready) {
      showDsToast(context: context, title: t.room.autoRecordFailed, status: DsStatus.danger);
      return;
    }
    final settings = ref.read(recordingSettingsProvider);
    final anchorName = (detail.anchor?.name ?? '').trim();
    final avatarUrl = (detail.anchor?.avatarUrl ?? '').trim();
    final coverUrl = detail.content.coverUrl.trim();
    if (task != null && task.state == RecordingTaskState.recording) {
      await tasks.setEnabled(task.id, enabled: true);
    } else {
      final now = DateTime.now().toUtc();
      final armed = task == null
          ? RecordingTask(
              id: '${detail.ref.platform}:${detail.ref.roomId}',
              platform: detail.ref.platform,
              roomId: detail.ref.roomId,
              roomTitle: detail.content.title,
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
            )
          : task.copyWith(
              roomTitle: detail.content.title,
              quality: task.quality.isEmpty ? settings.defaultQuality : task.quality,
              enabled: true,
              anchorName: anchorName.isEmpty ? task.anchorName : anchorName,
              anchorAvatarUrl: avatarUrl.isEmpty ? task.anchorAvatarUrl : avatarUrl,
              coverUrl: coverUrl.isEmpty ? task.coverUrl : coverUrl,
              state: RecordingTaskState.waiting,
            );
      // Read before the await: this panel can be torn down while the task
      // row is being written, and a disposed WidgetRef must not be reached
      // for the immediate checks below (the settings notifier rides the
      // same capture — the flip after the write is one of them).
      final monitor = ref.read(recordingLiveMonitorProvider);
      final settingsNotifier = ref.read(recordingSettingsProvider.notifier);
      await tasks.add(armed);
      // Nothing begins a take on its own with the live check off. The flip
      // waits until the arm has landed: a refused write must not leave the
      // global poller on (the recorder page's arm says the same).
      if (!settings.schedule.pollingEnabled) {
        settingsNotifier.pollingEnabled = true;
      }
      // Ask for a check right away so a room already on air starts recording
      // immediately rather than waiting out the first poll interval.
      unawaited(monitor.checkNow());
      if (!context.mounted) return;
      showDsToast(
        context: context,
        title: t.room.autoRecordArmed(seconds: task?.checkSeconds ?? settings.schedule.liveCheckSeconds),
        status: DsStatus.success,
      );
    }
  } on Object catch (error) {
    appLog
        .forCategory('recorder')
        .warning('auto record toggle failed', fields: {'room': detail.ref.roomId, 'error': '$error'});
    if (!context.mounted) return;
    showDsToast(context: context, title: t.room.autoRecordFailed, status: DsStatus.danger);
  }
}

/// Opens the room's recording management as its own panel: the same surface
/// the chat side's 录制 tab carries — this room's capture, its facts and its
/// finished takes — reached straight from the more menu, no chat drawer in
/// between. The content keeps its tab body's height so its list scrolls in
/// place; the sheet's own width rule stands.
Future<void> showRoomRecordManager(BuildContext context) => showAppPanel<void>(
  context: context,
  builder: (sheetContext) => AppPanel(
    title: Text(sheetContext.t.room.tabRecording),
    minChildHeight: 0,
    child: const SizedBox(height: 480, child: RoomRecordTab()),
  ),
);
