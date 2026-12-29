part of 'player_surface.dart';

final class _PresentationCluster extends ConsumerWidget {
  const _PresentationCluster({required this.room, required this.onWake, required this.narrow, this.locked = false});

  final RoomState room;

  /// Resets the bars' auto-hide timer after a press.
  final VoidCallback onWake;

  /// Whether the strip has room for the verbs; below it they live in the menu.
  final bool narrow;

  /// Whether the controls are locked: the strip keeps its mark, the stop
  /// waits for the unlock (the picture's own pill says the same).
  final bool locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final detail = room.room;
    final line = room.lines.isEmpty ? null : room.lines[room.lineIndex.clamp(0, room.lines.length - 1)];
    final presentation = ref.watch(roomPresentationProvider);
    final pipAvailable = room.handle != null && ref.read(roomPresentationProvider.notifier).pipAvailable();
    final task = roomRecordingTaskOf(ref.watch(recordingTasksProvider).tasks, detail);
    final recording = task?.state == RecordingTaskState.recording;
    // A take that is not writing is still a fact about this room: a subscription
    // armed and waiting for its streamer, a capture whose segments are still
    // being joined, and a take that ended in failure. None of them had a word on
    // the bar, which showed the plain record button instead — the strip that
    // reads as "nothing is happening here" while a take is queued or unfinished.
    final pending = recording ? null : task;
    final joining = pending?.postProcessing ?? false;
    // The word the strip carries for a take that is not writing — the same
    // mapping the recorder centre shows, so the two surfaces cannot call
    // one task different things. A joining take says how far the join got,
    // the way the reference's badge does (合成中 45%): a join runs minutes,
    // the strip has no progress bar, and a word alone cannot answer "is it
    // moving or stuck".
    final pendingDisplay = pending == null ? null : RecordingDisplayState.of(pending);
    final pendingWord = pendingDisplay == null || !pendingDisplay.showsOnBar
        ? null
        : pendingDisplay.word(
            context,
            joinPercent: pendingDisplay == RecordingDisplayState.joining && pending!.postProcessingProgress >= 0
                ? (pending.postProcessingProgress.clamp(0.0, 1.0) * 100).round()
                : null,
          );
    // What the strip has room for. A narrow tier with nothing running shows no
    // cluster at all — an empty glass pill would be a hole in the strip — and a
    // word is wider than the icon it replaces, so it waits for room.
    final showRecord = !narrow && (recording || line != null || pendingWord != null);
    final showPip = pipAvailable;
    // Casting needs a stream to cast at, and the narrow tier has no room for
    // the verb: the line is what the picker is aimed at.
    final castLine = narrow ? null : line;
    // A capture (or a take finishing) runs on the narrow tier too, where this
    // indicator is the only recording state — and stop control — the surface
    // carries (Android phones have no PiP verb to keep the cluster alive).
    final hasCapture = recording || pendingWord != null;
    if (!showRecord && !showPip && castLine == null && !hasCapture) return const SizedBox.shrink();
    final tv = PlayerBarTier.tvOf(context);
    return PlayerGlassPill(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: tv ? DsSpace.s8 : DsSpace.s4,
        children: [
          if (recording || pendingWord != null)
            RecordingIndicator(
              startedAt: recording ? task?.startedAt : null,
              showTimer: !narrow,
              // The take's size beside its clock: a growing number is the only
              // proof that a capture is still writing, and the engine's own
              // progress write is what makes it move once a second.
              word: pendingWord,
              // The TV tier grows every control on the bar; the indicator is
              // one of them, or it reads as a smudge from the sofa (§10.5).
              tv: tv,
              label: recording ? t.room.stopRecording : t.room.record,
              // A joining take has nothing to press: starting again now would
              // answer a question the viewer did not ask. Locked, the stop is
              // not on offer either — the mark stays, the verb waits.
              onStop: joining || locked
                  ? null
                  : () {
                      onWake();
                      unawaited(toggleRoomRecording(context, ref));
                    },
            )
          else if (showRecord)
            PlayerBarButton(
              icon: DsIcons.disc,
              label: t.room.record,
              onPressed: () {
                onWake();
                unawaited(toggleRoomRecording(context, ref));
              },
            ),
          if (showPip)
            PlayerBarButton(
              icon: presentation == PresentationMode.pip ? DsIcons.pictureInPicture2 : DsIcons.pictureInPicture,
              label: presentation == PresentationMode.pip ? t.player.pipOff : t.player.pipOn,
              selected: presentation == PresentationMode.pip,
              onPressed: () {
                onWake();
                unawaited(toggleRoomPip(context, ref));
              },
            ),
          if (castLine != null)
            PlayerBarButton(
              icon: DsIcons.cast,
              label: t.player.cast,
              onPressed: () {
                onWake();
                unawaited(showCastDialog(context, line: castLine, title: detail?.content.title));
              },
            ),
        ],
      ),
    );
  }
}

/// The chrome of a window this small: the desktop's compact window and the
/// app's floating one wear the same pieces — the shared small window's chrome
/// ([PlayerPipChrome]) with the room's own verbs inside it, the way every
/// other video page's small window wears it.
///
/// [visible] is the host's answer to "is the pointer here": the chrome rides
/// the pointer on a desktop and a tap's afterglow on a touch screen. One thing
/// does not ride it. A take in flight keeps its red dot on screen whatever the
/// pointer does, since whether the disk is still filling is the one fact a
/// small window must keep saying.
final class CompactRoomChrome extends ConsumerWidget {
  const CompactRoomChrome({
    required this.visible,
    required this.width,
    required this.control,
    required this.onExit,
    required this.onClose,
    required this.onWake,
    this.onTogglePin,
    this.exitLabel,
    this.onDragStart,
    super.key,
  });

  /// Whether the chrome is showing.
  final bool visible;

  /// The window's width.
  final double width;

  /// One top control's footprint: `PlayerBarTier.controlFootprint`, the size
  /// or the platform's tap target where that is larger.
  final double control;

  /// The way back to the room: out of the compact window.
  final VoidCallback onExit;

  /// "I am done watching": the room stops and the window goes.
  final VoidCallback onClose;

  /// Restarts the host's idle timer after a press.
  final VoidCallback onWake;

  /// Starts the host window's own move when the top bar is dragged. The
  /// desktop PiP has no caption to grab, and its picture carries the move
  /// everywhere the bar does not sit — the bar is opaque, so it hands its own
  /// presses here. Null (the in-app overlay, which moves itself) leaves the
  /// bar's empty stretches inert.
  final VoidCallback? onDragStart;

  /// Toggles the window's z-order. Null on a host that has none of its own —
  /// the app's floating window sits above the page whatever — and the pin
  /// stays off the bar.
  final VoidCallback? onTogglePin;

  /// The exit's words for a screen reader and its tooltip. The
  /// picture-in-picture verb where null.
  final String? exitLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = ref.watch(roomProvider);
    final capture = room.handle;
    final task = roomRecordingTaskOf(ref.watch(recordingTasksProvider).tasks, room.room);
    final recording = task?.state == RecordingTaskState.recording;
    // What fits is read off the bar's own width (roomPipBarPlan): the danmaku
    // pair and the pin are reserved first, and the wider level slider yields
    // where it does not fit. Record and the audio mode live in the top-right
    // cluster, off this bar.
    final plan = roomPipBarPlan(
      barWidth: width - 2 * DsSpace.s12,
      canScreenshot: capture != null && capture.canCaptureScreenshot,
      hasPin: onTogglePin != null,
      // The app's floating window puts its resize corner at the bottom-right:
      // keep the bar's verbs clear of it.
      reserveEnd: onTogglePin == null ? 44 : 0,
    );
    return _CompactChrome(
      plan: plan,
      visible: visible,
      width: width,
      control: control,
      onExit: onExit,
      onClose: onClose,
      onWake: onWake,
      onDragStart: onDragStart,
      onTogglePin: onTogglePin,
      exitLabel: exitLabel,
      // The dot alone wherever the bar has no room for the take — and
      // whenever the bar itself is away.
      alert: recording && !visible
          ? (context, ref) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: RoomChrome.scrimControl,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: RoomChrome.controlBorder),
              ),
              child: RecordingIndicator(
                startedAt: task?.startedAt,
                showTimer: false,
                label: context.t.room.stopRecording,
                onStop: () {
                  onWake();
                  unawaited(toggleRoomRecording(context, ref));
                },
              ),
            )
          : null,
    );
  }
}

/// The shared small window's chrome with the room's verbs: the transport
/// leading its bar, then mute with its level beside it — one sound cluster —
/// then the flying layer's switch with the display-mode switch beside it,
/// and the frame copy, the capture and the audio mode, with the window's pin
/// at the end where the host has one. [RoomPipBarPlan] and the chrome share
/// the same pill measure and try controls in this order.
final class _CompactChrome extends ConsumerWidget {
  const _CompactChrome({
    required this.plan,
    required this.visible,
    required this.width,
    required this.control,
    required this.onExit,
    required this.onClose,
    required this.onWake,
    this.onDragStart,
    this.onTogglePin,
    this.exitLabel,
    this.alert,
  });

  /// What the bar offers, by [roomPipBarPlan].
  final RoomPipBarPlan plan;

  /// Whether the chrome is showing.
  final bool visible;

  /// The window's width.
  final double width;

  /// One top control's footprint: `PlayerBarTier.controlFootprint`.
  final double control;

  /// The way back to the room.
  final VoidCallback onExit;

  /// "I am done watching".
  final VoidCallback onClose;

  /// Restarts the bars' idle timer after a press.
  final VoidCallback onWake;

  /// Starts the host window's own move when the top bar is dragged; null
  /// leaves the bar's empty stretches inert (the in-app overlay moves
  /// itself).
  final VoidCallback? onDragStart;

  /// Toggles the window's z-order; null leaves the pin off.
  final VoidCallback? onTogglePin;

  /// The exit's words; null is the picture-in-picture verb.
  final String? exitLabel;

  /// A mark that stays whatever the pointer does — a take in flight's red dot.
  final Widget Function(BuildContext context, WidgetRef ref)? alert;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final controller = ref.read(roomProvider.notifier);
    final room = ref.watch(roomProvider);
    final muted = room.muted;
    final playing = room.playback.playing;
    final capture = room.handle;
    final task = roomRecordingTaskOf(ref.watch(recordingTasksProvider).tasks, room.room);
    final recording = task?.state == RecordingTaskState.recording;
    final audioOnly = room.audioOnly;
    final dmVisible = ref.watch(playbackSettingsProvider.select((settings) => settings.miniDanmakuVisible));
    final displayMode = ref.watch(playbackSettingsProvider.select((settings) => settings.danmakuDisplayMode));
    final pinTop = ref.watch(playbackSettingsProvider.select((settings) => settings.windowsPipAlwaysOnTop));
    final plan = this.plan;

    // Play and pause: the bar's first control on a desktop's window, the
    // middle of the picture on a phone's.
    Widget transport({double? size, double? glyph}) => PlayerBarButton(
      iconAsset: playing ? 'assets/icons/pause.svg' : 'assets/icons/play.svg',
      label: playing ? t.player.pause : t.player.play,
      size: size,
      iconSize: glyph,
      onPressed: () {
        onWake();
        unawaited(controller.togglePlayPause());
      },
    );

    final topControl = math.min(control, 32).toDouble();
    final audioToggle = PlayerBarButton(
      icon: audioOnly ? DsIcons.video : DsIcons.headphones,
      label: audioOnly ? t.player.restoreVideo : t.player.audioOnlyMode,
      selected: audioOnly,
      size: topControl,
      onPressed: () {
        onWake();
        unawaited(controller.setAudioOnly(value: !audioOnly));
      },
    );
    // Record rides the top-right cluster: the toggle when idle, the take's
    // clock (dot only on a tiny window) while writing. A take that is not
    // writing shows the word the recorder centre shows — a join in flight
    // has nothing to press, and starting over a waiting one says so — the
    // same mapping _PresentationCluster carries, so the window cannot call
    // the room's task something the strip does not. On an ultra-narrow
    // window the record verb stands down so the cluster never overflows, and
    // without room for the word a joining take at least stops inviting the
    // press that would answer "busy".
    final pending = recording ? null : task;
    final pendingDisplay = pending == null ? null : RecordingDisplayState.of(pending);
    final pendingWord = pendingDisplay == null || !pendingDisplay.showsOnBar
        ? null
        : pendingDisplay.word(
            context,
            joinPercent: pendingDisplay == RecordingDisplayState.joining && pending!.postProcessingProgress >= 0
                ? (pending.postProcessingProgress.clamp(0.0, 1.0) * 100).round()
                : null,
          );
    final recordControl = width < 200
        ? null
        : recording
        ? RecordingIndicator(
            startedAt: task?.startedAt,
            showTimer: width >= 220,
            label: t.room.stopRecording,
            onStop: () {
              onWake();
              unawaited(toggleRoomRecording(context, ref));
            },
          )
        : pendingWord != null && width >= 320
        ? RecordingIndicator(
            startedAt: null,
            word: pendingWord,
            label: t.room.record,
            onStop: pending?.postProcessing ?? false
                ? null
                : () {
                    onWake();
                    unawaited(toggleRoomRecording(context, ref));
                  },
          )
        : PlayerBarButton(
            icon: DsIcons.disc,
            label: pendingWord ?? t.room.record,
            size: topControl,
            onPressed: pending?.postProcessing ?? false
                ? null
                : () {
                    onWake();
                    unawaited(toggleRoomRecording(context, ref));
                  },
          );
    // The room switcher joins the top-right cluster where the window can hold
    // it; on the narrowest windows the identity already takes the space.
    final switchControl = width >= 320 && room.room != null
        ? PlayerBarButton(
            icon: DsIcons.arrowLeftRight,
            label: t.room.switchRoom,
            size: topControl,
            onPressed: () {
              onWake();
              unawaited(openRoomSwitcher(context, ref, current: room.room!));
            },
          )
        : null;

    return PlayerPipChrome(
      width: width,
      control: control,
      visible: visible,
      solid: true,
      onRestore: onExit,
      onClose: onClose,
      onWake: onWake,
      onDragStart: onDragStart,
      restoreLabel: exitLabel,
      topTrailing: [?recordControl, audioToggle, ?switchControl],
      identity: room.room == null ? null : const _CompactIdentity(),
      leading: transport(),
      // The frame copy floats at the right-middle edge, off the bottom bar.
      sideVerb: plan.screenshot && capture != null
          ? PlayerBarButton(
              icon: DsIcons.camera,
              label: t.player.screenshot,
              size: 34,
              iconSize: 18,
              onPressed: () {
                onWake();
                if (!capture.canCaptureScreenshot) return;
                unawaited(takeRoomScreenshot(context, ref, capture));
              },
            )
          : null,
      playPause: Container(
        padding: const EdgeInsets.all(DsSpace.s8),
        decoration: BoxDecoration(
          color: RoomChrome.scrimControl,
          shape: BoxShape.circle,
          border: Border.all(color: RoomChrome.controlBorder),
        ),
        child: transport(size: DsTheme.of(context).sizes.lg, glyph: DsSpace.s24),
      ),
      verbs: [
        if (plan.mute)
          PlayerPipVerb(
            child: PlayerBarButton(
              // The level's own glyph, the control bar's mapping.
              icon: roomVolumeGlyph(muted: muted, volume: room.volume),
              label: muted ? t.player.unmute : t.player.mute,
              onPressed: () {
                onWake();
                unawaited(controller.setMuted(value: !muted));
              },
            ),
          ),
        // The level rides its mute pill — one sound cluster, the way the
        // room's own bar lays them. It still yields before the danmaku pair
        // when the bar runs narrow (the plan's own order).
        if (plan.volumeSlider && capture != null)
          PlayerPipVerb(
            extent: 88,
            child: SizedBox(
              width: 88,
              child: DsSlider(
                value: (room.volume * 100).clamp(0.0, 100.0),
                max: 100,
                // The control bar's own white: the small window's slider
                // wears the same track and fill the room's does.
                style: const DsSliderStyle(
                  height: 24,
                  trackHeight: 4,
                  trackColor: OnVideoColors.track,
                  fillColor: OnVideoColors.foreground,
                  thumbColor: OnVideoColors.foreground,
                  thumbSize: 12,
                ),
                onChanged: (value) => unawaited(controller.setVolume(value / 100)),
                semanticLabel: t.player.volume,
              ),
            ),
          ),
        if (plan.danmaku)
          PlayerPipVerb(
            child: PlayerBarButton(
              // The station's own danmaku glyphs, the control bar's pair —
              // not a speech bubble.
              iconAsset: dmVisible ? 'assets/icons/danmaku-on.svg' : 'assets/icons/danmaku-off.svg',
              label: dmVisible ? t.room.danmakuChip : t.room.danmakuChipOff,
              onPressed: () {
                onWake();
                unawaited(ref.read(playbackSettingsProvider.notifier).setMiniDanmakuVisible(value: !dmVisible));
              },
            ),
          ),
        // The display mode's switch, beside the layer's own: the glyph names
        // the mode the press brings — the flying lines when the list owns the
        // screen, the list when they fly — which is the same `弹幕显示方式`
        // the settings page owns.
        if (plan.danmakuMode)
          PlayerPipVerb(
            child: PlayerBarButton(
              icon: displayMode == DanmakuDisplayMode.bottom ? DsIcons.captions : DsIcons.list,
              label: displayMode == DanmakuDisplayMode.bottom ? t.room.danmakuToOverlay : t.room.danmakuToBottom,
              onPressed: () {
                onWake();
                unawaited(
                  ref
                      .read(playbackSettingsProvider.notifier)
                      .setDanmakuDisplayMode(
                        displayMode == DanmakuDisplayMode.bottom
                            ? DanmakuDisplayMode.overlay
                            : DanmakuDisplayMode.bottom,
                      ),
                );
              },
            ),
          ),
      ],
      // The window's pin: live on the host, remembered for the next entry.
      onTogglePin: onTogglePin,
      pinned: pinTop,
      alert: alert?.call(context, ref),
    );
  }
}

/// The name beside the way back: the avatar and the room's title in the width
/// the top strip has left. The title is the line — the anchor keeps the
/// second line on the room's own bars; a window this small has one — and it
/// ellipsizes inside the strip instead of fighting the verbs for the edge. A
/// slot too narrow to read keeps nothing rather than painting stripes.
final class _CompactIdentity extends ConsumerWidget {
  const _CompactIdentity();

  /// The narrowest slot that still reads: the avatar and a character or two.
  static const double _floor = 60;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(roomProvider.select((room) => room.room));
    if (detail == null) return const SizedBox.shrink();
    final anchor = (detail.anchor?.name ?? '').trim();
    final title = detail.content.title.trim();
    final name = title.isEmpty ? anchor : title;
    if (name.isEmpty) return const SizedBox.shrink();
    final avatar = (detail.anchor?.avatarUrl ?? detail.content.coverUrl).trim();
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _floor) return const SizedBox.shrink();
        return Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s6,
          children: [
            DsAvatar(
              initials: avatarInitials(anchor.isEmpty ? name : anchor),
              image: avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
              size: DsSize.xs,
              // The title text speaks itself; the streamer's own name only
              // rides the label when it is a different word.
              semanticLabel: anchor.isEmpty || anchor == name ? null : anchor,
            ),
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsTheme.of(context).typography.labelStrong.copyWith(color: OnVideoColors.foreground),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The capture task that belongs to [detail], or null.
///
/// The task store is the truth both the strip's indicator and the page menu's
/// row follow, so a capture started in an earlier visit or by the schedule
/// reads the same in every one of them.
RecordingTask? roomRecordingTaskOf(Iterable<RecordingTask> tasks, LiveRoom? detail) {
  if (detail == null) return null;
  final id = '${detail.ref.platform}:${detail.ref.roomId}';
  return tasks.where((task) => task.id == id).firstOrNull;
}

/// Starts or stops this room's capture and answers which happened.
Future<void> toggleRoomRecording(BuildContext context, WidgetRef ref, {String? qualityLabel}) async {
  final t = context.t;
  final recording =
      roomRecordingTaskOf(ref.read(recordingTasksProvider).tasks, ref.read(roomProvider).room)?.state ==
      RecordingTaskState.recording;
  // The toast is this verb's only answer, so a throw must land in it too —
  // an uncaught error here would leave the viewer pressing a dead button.
  String? failure;
  try {
    failure = await ref.read(roomProvider.notifier).toggleRecording(qualityLabel: qualityLabel);
  } on Object catch (error) {
    appLog.forCategory('recorder').warning('recording toggle threw', fields: {'error': '$error'});
    failure = 'cannot start: $error';
  }
  if (!context.mounted) return;
  showDsToast(
    context: context,
    title: failure == null
        ? (recording ? t.room.recordStopped : t.room.recordStarted)
        : recorderFailureText(t, failure),
    status: failure == null ? DsStatus.success : DsStatus.danger,
  );
}

/// Enters or leaves the small window. A phone's system window can refuse (no
/// on-screen player layer, a device that cannot present it): saying so beats a
/// button that did nothing.
Future<void> toggleRoomPip(BuildContext context, WidgetRef ref) async {
  final t = context.t;
  final player = ref.read(roomProvider).handle?.id;
  if (player == null) return;
  final accepted = await ref.read(roomPresentationProvider.notifier).togglePip(player);
  if (accepted || !context.mounted) return;
  showDsToast(context: context, title: t.common.pipUnavailable);
}
