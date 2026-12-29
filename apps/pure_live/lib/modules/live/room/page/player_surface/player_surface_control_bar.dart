part of 'player_surface.dart';

/// The bar itself: the unified solid Player Dock — play/pause, volume/mute
/// with the white-ink slider, the danmaku pair, the labelled stream pickers
/// and the presentation verbs, all over the room chrome's dark tokens.
final class _ControlBar extends ConsumerStatefulWidget {
  const _ControlBar({
    required this.handle,
    required this.onWake,
    this.streamPickers,
    this.onDanmakuSettings,
    this.danmakuSettingsAnchor,
    this.danmakuSettingsOpen = false,
    this.autofocusPlay = false,
    this.portraitFullscreen = false,
    this.onFullscreen,
    this.flyingDanmaku = true,
    this.shaded = true,
    this.overlayDock = false,
    this.startInset = 0,
    super.key,
  });

  final PlayerHandle handle;

  /// Resets the bar's auto-hide timer after an interaction.
  final VoidCallback onWake;

  /// The stream's own catalogues (quality, line, fit). The Dock carries
  /// labels only — never a glyph-only picker — and the phone surfaces fold
  /// quality and line into the More sheet.
  final Widget Function({required RoomBarCatalogues catalogues, required RoomDockSpec spec})? streamPickers;

  /// Opens the video-area danmaku settings panel; null leaves the gear off
  /// the bar.
  final VoidCallback? onDanmakuSettings;

  /// The gear's box, for the panel host that hangs the settings above it.
  final GlobalKey? danmakuSettingsAnchor;

  /// Whether that settings panel is open, for the gear's open tint.
  final bool danmakuSettingsOpen;

  /// Focuses the play button when it first builds (the TV room's start).
  final bool autofocusPlay;

  /// Whether the portrait full-screen surface is already showing.
  final bool portraitFullscreen;

  /// The page's shape-aware fullscreen toggle (a portrait stream answers
  /// with the portrait surface); null keeps the presentation's own toggle.
  final VoidCallback? onFullscreen;

  /// Whether the flying danmaku cross the picture this bar sits under. Where
  /// they do not — the page shows the talk as pills instead — the gear that
  /// tunes them has nothing to tune and stays off the bar.
  final bool flyingDanmaku;

  /// Kept for callers that still describe the shade; the Dock paints its own
  /// solid sidebar fill.
  final bool shaded;

  /// Whether the dock floats over the picture (fullscreen/landscape) and
  /// carries the subtle top shadow.
  final bool overlayDock;

  /// The room's own control parked on the bar's line at its start (the
  /// portrait chat door): the bar's transport steps this far right of it.
  final double startInset;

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
    final facts = AdaptiveLayoutScope.of(context);
    final controller = ref.read(roomProvider.notifier);
    final presentationController = ref.read(roomPresentationProvider.notifier);
    final player = room.handle?.id;
    final playing = room.playback.playing;
    final failed = room.error != null || room.playback.playback == PlayerPlaybackState.error;
    final tv = PlayerBarTier.tvOf(context);
    final phone = device.formFactor == FormFactor.phone;
    final layoutMode = RoomLayoutScope.maybeOf(context)?.mode;
    final compactLayout = layoutMode == RoomLayoutMode.compactLandscapeStack;
    final portraitLayout = layoutMode == RoomLayoutMode.portraitImmersive;
    final spec = roomDockSpec(
      formFactor: device.formFactor,
      windowSize: facts.window.size,
      fullscreen: presentation == PresentationMode.fullscreen || presentation == PresentationMode.windowFullscreen,
      tv: tv,
    );
    final divider = Padding(
      padding: EdgeInsets.symmetric(horizontal: spec.phone ? 3 : (spec.compact ? 4 : 6)),
      child: Container(width: 1, height: spec.phone ? 16 : (spec.compact ? 18 : 20), color: RoomChrome.border),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final pip = presentation == PresentationMode.pip && presentationController.pipOwnsWindow();
        final layout = PlaybackLayout.fromFacts(
          facts: facts,
          device: device,
          barWidth: constraints.maxWidth,
          mediaAspectRatio: room.mediaAspectRatio > 0
              ? room.mediaAspectRatio
              : room.handle?.combinedSnapshot.geometry.aspectRatio ?? 0,
        );
        final plan = roomBarPlan(
          barWidth: layout.barWidth,
          narrowWindow: layout.windowClass == PlaybackWindowClass.compact,
          control: PlayerBarTier.controlFootprint(context),
          desktop: layout.canUseWindowHost,
        );
        // Small-screen layouts keep only the picture fit in the dock (画质/线路
        // live in More); desktop bars take whatever the bar's own width can
        // hold, the rest already waits in More.
        final catalogues = phone || compactLayout || portraitLayout ? RoomBarCatalogues.fitOnly : plan.catalogues;
        final wide = plan.volumeSlider && spec.showVolumeSlider;

        final play = RoomDockButton(
          size: spec.button,
          iconSize: spec.icon,
          focusRing: tv,
          autofocus: widget.autofocusPlay,
          icon: failed ? DsIcons.refreshCw : null,
          iconAsset: failed ? null : (playing ? 'assets/icons/pause.svg' : 'assets/icons/play.svg'),
          label: failed
              ? t.common.retry
              : playing
              ? t.player.pause
              : t.player.play,
          onPressed: () {
            widget.onWake();
            if (failed) {
              unawaited(controller.retry());
            } else {
              unawaited(controller.togglePlayPause());
            }
          },
        );
        final reload = failed
            ? RoomDockButton(
                size: spec.button,
                iconSize: spec.icon,
                focusRing: tv,
                icon: DsIcons.rotateCw,
                label: t.room.reloadRoom,
                onPressed: room.room == null
                    ? null
                    : () {
                        widget.onWake();
                        final detail = room.room!;
                        unawaited(
                          controller.open(platform: detail.ref.platform, roomId: detail.ref.roomId, known: detail),
                        );
                      },
              )
            : null;
        final muted = room.muted;
        final muteButton = !pip && player != null
            ? RoomDockButton(
                size: spec.button,
                iconSize: spec.icon,
                focusRing: tv,
                // The glyph is the level, not one speaker for every state:
                // silence crossed, then low, mid, high as it climbs.
                icon: roomVolumeGlyph(muted: muted, volume: room.volume),
                label: muted ? t.player.unmute : t.player.mute,
                onPressed: () {
                  widget.onWake();
                  unawaited(controller.setMuted(value: !muted));
                },
              )
            : null;
        final volumeSlider = !pip && player != null && wide
            ? Padding(
                padding: const EdgeInsetsDirectional.only(start: 2, end: 4),
                child: SizedBox(
                  width: 88,
                  child: DsSlider(
                    value: (room.volume * 100).clamp(0.0, 100.0),
                    max: 100,
                    style: const DsSliderStyle(
                      height: 20,
                      trackHeight: 4,
                      trackColor: RoomChrome.track,
                      fillColor: Color(0xFFFFFFFF),
                      thumbColor: Color(0xFFFFFFFF),
                      thumbSize: 10,
                    ),
                    onChanged: (value) {
                      widget.onWake();
                      unawaited(controller.setVolume(value / 100));
                    },
                    semanticLabel: t.player.volume,
                  ),
                ),
              )
            : null;
        final danmaku = !pip
            ? _DanmakuBarCluster(
                spec: spec,
                focusRing: tv,
                open: widget.danmakuSettingsOpen,
                onWake: widget.onWake,
                onSettings: widget.flyingDanmaku ? widget.onDanmakuSettings : null,
                settingsAnchor: widget.danmakuSettingsAnchor,
              )
            : null;
        final pickers = !pip && widget.streamPickers != null
            ? widget.streamPickers!.call(catalogues: catalogues, spec: spec)
            : null;
        final windowButton =
            !pip && player != null && plan.windowFullscreen && presentation != PresentationMode.fullscreen
            ? RoomDockButton(
                size: spec.button,
                iconSize: spec.icon,
                focusRing: tv,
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
            ? RoomDockButton(
                size: spec.button,
                iconSize: spec.icon,
                focusRing: tv,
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
        final left = <Widget>[play, ?reload, ?muteButton, ?volumeSlider, if (danmaku != null) divider, ?danmaku];
        final right = <Widget>[
          ?pickers,
          if (pickers != null && (windowButton != null || fullscreenButton != null)) divider,
          ?windowButton,
          ?fullscreenButton,
        ];

        final content = Padding(
          padding: widget.startInset > 0 ? EdgeInsetsDirectional.only(start: widget.startInset) : EdgeInsets.zero,
          child: Row(
            children: [
              Row(mainAxisSize: MainAxisSize.min, spacing: 2, children: left),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Row(mainAxisSize: MainAxisSize.min, spacing: 2, children: right),
                  ),
                ),
              ),
            ],
          ),
        );
        return RoomDockSurface(spec: spec, overlay: widget.overlayDock, child: content);
      },
    );
  }
}

/// The dock's danmaku pair (the reference's switch and gear): the on/off
/// glyphs the station draws — the off one wearing the barred circle — and the
/// nut-badged glyph that opens its settings.
final class _DanmakuBarCluster extends ConsumerWidget {
  const _DanmakuBarCluster({
    required this.spec,
    required this.onWake,
    this.focusRing = false,
    this.open = false,
    this.onSettings,
    this.settingsAnchor,
  });

  final RoomDockSpec spec;
  final VoidCallback onWake;
  final bool focusRing;
  final bool open;
  final VoidCallback? onSettings;
  final GlobalKey? settingsAnchor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final settings = ref.watch(playbackSettingsProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        RoomDockButton(
          size: spec.button,
          iconSize: spec.icon,
          focusRing: focusRing,
          iconAsset: settings.danmakuVisible ? 'assets/icons/danmaku-on.svg' : 'assets/icons/danmaku-off.svg',
          label: settings.danmakuVisible ? t.common.danmakuOff : t.common.danmakuOn,
          // No selected wash: visible is the normal state, and the glyph
          // already carries the switch — a wash here read as a mode the
          // viewer had turned on.
          onPressed: () {
            onWake();
            unawaited(ref.read(playbackSettingsProvider.notifier).setDanmakuVisible(value: !settings.danmakuVisible));
          },
        ),
        if (onSettings case final onSettings?)
          RoomDockButton(
            key: settingsAnchor,
            size: spec.button,
            iconSize: spec.icon,
            focusRing: focusRing,
            open: open,
            iconAsset: 'assets/icons/danmaku-settings.svg',
            label: t.settings.navDanmaku,
            onPressed: onSettings,
          ),
      ],
    );
  }
}

/// Whether an upward swipe of [upward] pixels that ended at [velocity] (upwards
/// negative) restores the page's layout from the portrait full screen (the
/// reference's `swipeRestoresPanel`): 64 px of travel, or a flick of 850 px/s
/// once 24 of them are behind it.
bool _swipeRestoresPanel({required double upward, required double velocity}) =>
    upward >= 64 || (velocity <= -850 && upward >= 24);

/// The volume glyph for the player's own level: silence (muted or at zero)
/// is the crossed speaker, then the sound grows — low, mid, high.
DsIconData roomVolumeGlyph({required bool muted, required double volume}) {
  if (muted || volume <= 0) return DsIcons.volumeX;
  if (volume <= 1 / 3) return DsIcons.volume1;
  if (volume <= 2 / 3) return DsIcons.volume;
  return DsIcons.volume2;
}

/// The portrait full screen's bottom bar, or the strip that wakes it, taking
/// the upward swipe back to the page's panel as well (the reference's
/// `_SwipeUpRegion`).
final class _RestoreSwipe extends StatefulWidget {
  const _RestoreSwipe({required this.onRestore, required this.child});

  final VoidCallback? onRestore;
  final Widget child;

  @override
  State<_RestoreSwipe> createState() => _RestoreSwipeState();
}

final class _RestoreSwipeState extends State<_RestoreSwipe> {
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
