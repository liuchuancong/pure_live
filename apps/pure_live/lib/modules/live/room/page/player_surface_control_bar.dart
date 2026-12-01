part of 'player_surface.dart';

/// The bar itself: the transport, the stream pickers, the danmaku cluster and
/// the presentation buttons — icons that say the word on hover, a button per
/// verb.
///
/// The room draws no timeline and no pace, live or replay alike: this page is
/// where a stream is watched as it happens, and a replay worth scrubbing
/// belongs to the vod page, whose bar carries the slider and the rate. What
/// used to sit above these buttons was a seek line that a live stream could
/// not follow and a replay room never asked this page for.
final class _ControlBar extends ConsumerStatefulWidget {
  const _ControlBar({
    required this.handle,
    required this.transport,
    required this.onWake,
    this.streamPickers,
    this.onDanmakuSettings,
    this.danmakuSettingsAnchor,
    this.autofocusPlay = false,
    this.canEnterPortraitFullscreen = false,
    this.portraitFullscreen = false,
    this.onPortraitFullscreen,
    this.onFullscreen,
    this.flyingDanmaku = true,
    super.key,
  });

  final PlayerHandle handle;

  /// The latest transport snapshot, null until the first event.
  final PlayerTransportState? transport;

  /// Resets the bar's auto-hide timer after an interaction.
  final VoidCallback onWake;

  /// The stream's own catalogues (quality, line), placed beside the
  /// transport where a viewer looks for them.
  ///
  /// Built for the catalogues the bar carries at its own width (see
  /// [roomBarPlan]): the box the result has to fit is the bar's, since a
  /// narrow stage inside a wide window — an open chat panel, say — leaves
  /// little room for words there. `labelled` says whether the current
  /// choice's words ride beside the glyph.
  final Widget Function({required bool labelled, required RoomBarCatalogues catalogues})? streamPickers;

  /// Opens the video-area danmaku settings panel; null leaves the gear off
  /// the bar.
  final VoidCallback? onDanmakuSettings;

  /// The gear's box, for the panel host that hangs the settings above it.
  final GlobalKey? danmakuSettingsAnchor;

  /// Focuses the play button when it first builds (the TV room's start).
  final bool autofocusPlay;

  /// Whether a portrait stream offers the entry button.
  final bool canEnterPortraitFullscreen;

  /// Whether the portrait full-screen surface is already showing.
  final bool portraitFullscreen;

  /// Enters portrait full screen.
  final VoidCallback? onPortraitFullscreen;

  /// The page's shape-aware fullscreen toggle (a portrait stream answers
  /// with the portrait surface); null keeps the presentation's own toggle.
  final VoidCallback? onFullscreen;

  /// Whether the flying danmaku cross the picture this bar sits under. Where
  /// they do not — the page shows the talk as pills instead — the gear that
  /// tunes them has nothing to tune and stays off the bar.
  final bool flyingDanmaku;

  @override
  ConsumerState<_ControlBar> createState() => _ControlBarState();
}

final class _ControlBarState extends ConsumerState<_ControlBar> {
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final room = ref.watch(roomProvider);
    final presentation = ref.watch(roomPresentationProvider);
    final device = ref.watch(adaptiveDeviceProvider);
    final controller = ref.read(roomProvider.notifier);
    final presentationController = ref.read(roomPresentationProvider.notifier);
    final player = room.handle?.id;
    final playing = room.playback.playing;
    final failed = room.error != null || room.playback.playback == PlayerPlaybackState.error;
    // The state echo of a mute switch rebuilds this bar, so the icon reads
    // fresh without its own stream.
    final tv = PlayerBarTier.tvOf(context);
    return PlayerControlBar(
      padding: EdgeInsets.fromLTRB(
        tv ? DsSpace.s16 : DsSpace.s12,
        tv ? DsSpace.s12 : DsSpace.s8,
        tv ? DsSpace.s16 : DsSpace.s12,
        tv ? DsSpace.s12 : DsSpace.s8,
      ),
      // One line at every width: the room's bar never folds a second row
      // under itself. The plan reads the bar's own width — the volume slider
      // beside the mute pill and the window fullscreen from 720, as before;
      // the stream's catalogues by how many fit beside the fixed verbs, the
      // rest waiting in the more container (roomBarPlan).
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pip = presentation == PresentationMode.pip && presentationController.pipOwnsWindow;
          final layout = PlaybackLayout.fromFacts(
            facts: AdaptiveLayoutScope.of(context),
            device: device,
            barWidth: constraints.maxWidth,
            mediaAspectRatio: room.mediaAspectRatio > 0
                ? room.mediaAspectRatio
                : room.handle?.combinedSnapshot.geometry.aspectRatio ?? 0,
          );
          final plan = roomBarPlan(
            barWidth: layout.barWidth,
            narrowWindow: layout.windowClass == PlaybackWindowClass.compact,
            // A phone's tap target makes every control a little wider.
            control: PlayerBarTier.controlFootprint(context),
            desktop: layout.canUseWindowHost,
          );
          final wide = plan.volumeSlider;
          final play = PlayerBarButton(
            icon: failed
                ? DsIcons.refreshCw
                : playing
                ? DsIcons.pause
                : DsIcons.play,
            label: failed
                ? t.common.retry
                : playing
                ? t.player.pause
                : t.player.play,
            autofocus: widget.autofocusPlay,
            onPressed: () {
              widget.onWake();
              if (failed) {
                unawaited(controller.retry());
              } else {
                unawaited(controller.togglePlayPause());
              }
            },
          );
          final retry = PlayerBarButton(
            icon: DsIcons.refreshCw,
            label: t.room.reloadRoom,
            onPressed: room.room == null
                ? null
                : () {
                    widget.onWake();
                    final detail = room.room!;
                    unawaited(controller.open(platform: detail.ref.platform, roomId: detail.ref.roomId, known: detail));
                  },
          );
          // The mute toggle and its level: the bar's own pair, where the
          // wheel and the arrows have always reached. The slider rides only
          // where the bar has the room for it (the desktop widths); a narrow
          // strip keeps the toggle alone — the picture's vertical drag still
          // moves the level there. Both read the state record: mute is not
          // on the transport stream, so the record's write after a set —
          // here or on any other surface — is what turns the glyph.
          final muted = room.muted;
          final muteButton = !pip && player != null
              ? PlayerBarButton(
                  icon: muted ? DsIcons.volumeX : DsIcons.volume2,
                  label: muted ? t.player.unmute : t.player.mute,
                  onPressed: () {
                    widget.onWake();
                    unawaited(controller.setMuted(value: !muted));
                  },
                )
              : null;
          final volumeSlider = !pip && player != null && wide
              ? SizedBox(
                  width: 96,
                  child: DsSlider(
                    value: (room.volume * 100).clamp(0.0, 100.0),
                    max: 100,
                    style: const DsSliderStyle(
                      height: 24,
                      trackHeight: 4,
                      trackColor: OnVideoColors.track,
                      fillColor: OnVideoColors.foreground,
                      thumbColor: OnVideoColors.foreground,
                      thumbSize: 12,
                    ),
                    onChanged: (value) {
                      widget.onWake();
                      unawaited(controller.setVolume(value / 100));
                    },
                    semanticLabel: t.player.volume,
                  ),
                )
              : null;
          // The danmaku cluster: the switch and the nut-badged glyph that
          // opens its settings, the pair the viewer tunes without leaving the
          // bar.
          final danmaku = !pip
              ? _DanmakuBarCluster(
                  onWake: widget.onWake,
                  onSettings: widget.flyingDanmaku ? widget.onDanmakuSettings : null,
                  settingsAnchor: widget.danmakuSettingsAnchor,
                )
              : null;
          // The bar sits beside the chat column, so its own width can be much
          // smaller than the window: the plan, not the window, says which
          // catalogues it carries, and a bar too narrow for any of them
          // draws the danmaku pair alone.
          final catalogues = plan.catalogues;
          final buildPickers = widget.streamPickers;
          final pickers = !pip && catalogues != RoomBarCatalogues.none
              ? buildPickers?.call(labelled: true, catalogues: catalogues)
              : null;
          final windowButton = !pip && player != null && plan.windowFullscreen
              ? PlayerBarButton(
                  // The window's own shape with the arrows that say which way
                  // it goes — out to the screen's corners, or back into a
                  // window. The frame sets this verb apart from the picture's
                  // own fullscreen beside it, whose maximize/minimize carry no
                  // frame.
                  icon: presentation == PresentationMode.windowFullscreen
                      ? DsIcons.squareShrinkUpLeftDownRight
                      : DsIcons.squareExpandUpRightDownLeft,
                  label: presentation == PresentationMode.windowFullscreen
                      ? t.player.windowFullscreenOff
                      : t.player.windowFullscreenOn,
                  selected: presentation == PresentationMode.windowFullscreen,
                  onPressed: () {
                    widget.onWake();
                    unawaited(presentationController.toggleWindowFullscreen(player));
                  },
                )
              : null;
          final fullscreenActive = widget.portraitFullscreen || presentation == PresentationMode.fullscreen;
          final fullscreenButton = !pip && player != null
              ? PlayerBarButton(
                  icon: fullscreenActive ? DsIcons.minimize : DsIcons.maximize,
                  label: fullscreenActive ? t.room.fullscreenOff : t.room.fullscreenOn,
                  selected: fullscreenActive,
                  onPressed: () {
                    widget.onWake();
                    if (widget.onFullscreen case final onFullscreen?) {
                      onFullscreen();
                      return;
                    }
                    unawaited(presentationController.toggleFullscreen(player));
                  },
                )
              : null;
          // The picture-in-picture verb lives at the picture's top-right tool
          // cluster; the bar keeps the transport, the catalogues and the two
          // fullscreen halves it shares a corner with — the transport with
          // its tail on one line, the catalogues folding below when the
          // strip runs out.
          return PlayerBarRows(
            // Never folds: the catalogues above already fit this line.
            foldWidth: 0,
            gap: tv ? DsSpace.s8 : DsSpace.s4,
            start: Row(
              spacing: tv ? DsSpace.s8 : DsSpace.s4,
              children: [play, if (!failed) retry, ?muteButton, ?volumeSlider],
            ),
            middle: danmaku == null && pickers == null
                ? null
                : Row(
                    spacing: tv ? DsSpace.s8 : DsSpace.s4,
                    children: [
                      ?danmaku,
                      if (pickers != null)
                        Flexible(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: pickers),
                          ),
                        ),
                    ],
                  ),
            end: Row(spacing: tv ? DsSpace.s8 : DsSpace.s4, children: [?windowButton, ?fullscreenButton]),
          );
        },
      ),
    );
  }
}

/// The bar's danmaku pair (the reference's switch and gear): the on/off
/// glyphs the station draws — the off one wearing the barred circle — and the
/// nut-badged glyph that opens its settings. A viewer toggles the lines and
/// tunes them without leaving the bar.
final class _DanmakuBarCluster extends ConsumerWidget {
  const _DanmakuBarCluster({required this.onWake, this.onSettings, this.settingsAnchor});

  /// Resets the bar's auto-hide timer after a press.
  final VoidCallback onWake;

  /// Opens the video-area settings panel; null leaves the gear off — a
  /// picture with no flying layer has nothing for it to tune.
  final VoidCallback? onSettings;

  /// The gear's box, for the panel host that hangs the settings above it.
  final GlobalKey? settingsAnchor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final settings = ref.watch(playbackSettingsProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s4,
      children: [
        PlayerBarButton(
          iconAsset: settings.danmakuVisible ? 'assets/icons/danmaku-on.svg' : 'assets/icons/danmaku-off.svg',
          label: settings.danmakuVisible ? t.common.danmakuOff : t.common.danmakuOn,
          onPressed: () {
            onWake();
            unawaited(ref.read(playbackSettingsProvider.notifier).setDanmakuVisible(value: !settings.danmakuVisible));
          },
        ),
        if (onSettings case final onSettings?)
          PlayerBarButton(
            key: settingsAnchor,
            iconAsset: 'assets/icons/danmaku-settings.svg',
            label: t.settings.navDanmaku,
            onPressed: onSettings,
          ),
      ],
    );
  }
}

/// The strip the live room keeps while its bar is hidden: the same hit height
/// as the shared idle line, with nothing drawn. Hovering or tapping it wakes
/// the controls; a live picture has no progress to show in the meantime.
final class _IdleWakeStrip extends StatelessWidget {
  const _IdleWakeStrip({required this.onWake});

  /// Wakes the bar this strip belongs to.
  final VoidCallback onWake;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    // A wake strip is a pointer's door, not a control: the verbs it
    // reveals are all named on the bar itself.
    child: MouseRegion(
      onEnter: (_) => onWake(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onWake,
        child: const SizedBox(height: 14, width: double.infinity),
      ),
    ),
  );
}

/// Whether an upward swipe of [upward] pixels that ended at [velocity] (upwards
/// negative) restores the page's layout from the portrait full screen (the
/// reference's `swipeRestoresPanel`): 64 px of travel, or a flick of 850 px/s
/// once 24 of them are behind it.
bool _swipeRestoresPanel({required double upward, required double velocity}) =>
    upward >= 64 || (velocity <= -850 && upward >= 24);

/// The portrait full screen's bottom bar, or the strip that wakes it, taking
/// the upward swipe back to the page's panel as well (the reference's
/// `_SwipeUpRegion`).
///
/// Both stand over the picture's gesture layer and keep the pointer from it,
/// yet they are the floor of the band the swipe starts from. The buttons under
/// it keep their taps: a drag only wins once the finger moves. Without
/// [onRestore] it listens for nothing, and the tree keeps its shape either way.
final class _RestoreSwipe extends StatefulWidget {
  const _RestoreSwipe({required this.onRestore, required this.child});

  /// Restores the page's layout; null where the swipe means nothing.
  final VoidCallback? onRestore;

  /// The bar or the strip.
  final Widget child;

  @override
  State<_RestoreSwipe> createState() => _RestoreSwipeState();
}

final class _RestoreSwipeState extends State<_RestoreSwipe> {
  /// The swipe's travel up the bar, never below zero.
  double _upward = 0;

  @override
  Widget build(BuildContext context) {
    final restore = widget.onRestore;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragStart: restore == null ? null : (_) => _upward = 0,
      onVerticalDragUpdate: restore == null
          ? null
          : (details) => _upward = (_upward - details.delta.dy).clamp(0.0, double.infinity),
      onVerticalDragEnd: restore == null
          ? null
          : (details) {
              final upward = _upward;
              _upward = 0;
              if (_swipeRestoresPanel(upward: upward, velocity: details.primaryVelocity ?? 0)) restore();
            },
      onVerticalDragCancel: restore == null ? null : () => _upward = 0,
      child: widget.child,
    );
  }
}

/// The compact danmaku settings: display area, font size, opacity and speed.
/// Everything else waits behind [onAdvanced].
final class _DanmakuSettingsControls extends ConsumerWidget {
  const _DanmakuSettingsControls({required this.onWake, required this.onAdvanced});

  final VoidCallback onWake;
  final VoidCallback onAdvanced;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final style = ref.watch(danmakuStyleProvider);
    final controller = ref.read(danmakuStyleProvider.notifier);
    final labelStyle = theme.typography.caption.copyWith(color: _onVideoMuted);
    final valueStyle = theme.typography.caption.copyWith(color: _onVideo);
    final sliderStyle = DsSliderStyle(
      trackColor: OnVideoColors.inkHover,
      fillColor: colors.accent,
      thumbColor: colors.accent,
      tickColor: OnVideoColors.inkMuted,
      tickFilledColor: colors.accent,
    );
    Widget sliderRow({
      required String label,
      required String value,
      required double current,
      required double min,
      required double max,
      required ValueChanged<double> onChanged,
      int? divisions,
      String Function(double)? formatter,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s4,
      children: [
        Row(
          spacing: DsSpace.s8,
          children: [
            Flexible(
              child: Text(label, style: labelStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            Flexible(
              child: Text(
                value,
                style: valueStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
        DsSlider(
          value: current,
          min: min,
          max: max,
          divisions: divisions,
          semanticLabel: label,
          semanticFormatter: formatter,
          style: sliderStyle,
          onChanged: (next) {
            onWake();
            onChanged(next);
          },
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        sliderRow(
          label: t.settings.styleArea,
          value: '${(style.area * 100).round()}%',
          current: style.area,
          min: DanmakuStyleRange.areaMin,
          max: DanmakuStyleRange.areaMax,
          divisions: DanmakuStyleRange.areaDivisions,
          onChanged: (value) => unawaited(controller.setArea(value)),
        ),
        sliderRow(
          label: t.settings.styleFontSize,
          value: '${style.fontSize.toStringAsFixed(0)} px',
          current: style.fontSize,
          min: DanmakuStyleRange.fontSizeMin,
          max: DanmakuStyleRange.fontSizeMax,
          onChanged: (value) => unawaited(controller.setFontSize(value)),
        ),
        sliderRow(
          label: t.settings.styleOpacity,
          value: '${(style.opacity * 100).round()}%',
          current: style.opacity,
          min: DanmakuStyleRange.opacityMin,
          max: DanmakuStyleRange.opacityMax,
          onChanged: (value) => unawaited(controller.setOpacity(value)),
        ),
        sliderRow(
          label: t.settings.styleSpeed,
          value: '${style.baseSpeed.round()} px/s',
          current: style.baseSpeed,
          min: DanmakuStyleRange.speedMin,
          max: DanmakuStyleRange.speedMax,
          onChanged: (value) => unawaited(controller.setBaseSpeed(value)),
        ),
        Container(height: 1, color: OnVideoColors.inkHover),
        DsPressable(
          semanticLabel: t.settings.styleAdvanced,
          onPressed: onAdvanced,
          builder: (context, states, _) => Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s4),
            decoration: DsBoxDecoration(
              color: states.contains(WidgetState.hovered) ? OnVideoColors.inkHover : null,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                const DsIcon(DsIcons.settings2, size: 15, color: _onVideoMuted),
                Text(t.settings.styleAdvanced, style: theme.typography.caption.copyWith(color: _onVideo)),
                const Spacer(),
                const DsIcon(DsIcons.chevronRight, size: 14, color: _onVideoMuted),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
