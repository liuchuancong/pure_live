part of 'room_page.dart';

// State members hosted by an extension: the receiver is the State, so
// its protected setState is safe to call here.
// ignore_for_file: invalid_use_of_protected_member

extension _RoomPageLayouts on _RoomPageState {
  /// Calculates the right chat panel width for [RoomLayoutMode.theaterWorkspace]
  /// so the header bar and workspace seam align to the exact pixel.
  double _theaterChatWidth(double totalWidth) {
    final maxChatWidth = math.max(
      kChatPanelWidthMin,
      math.min(kChatPanelWidthMax, totalWidth - _RoomPageState._wideStageFloor),
    );
    return kChatPanelWidthFixed.clamp(kChatPanelWidthMin, maxChatWidth);
  }

  /// Edge-to-edge theater workspace for desktop wide & tablet landscape:
  /// the solid topbar sits above the stage inside the left column, the
  /// collapsible right column carries the streamer header and the chat tabs,
  /// and the capture/lock cluster rides the picture's right-middle edge.
  Widget _buildTheaterWorkspace(
    BuildContext context, {
    required Widget player,
    required VoidCallback onLeave,
    required VoidCallback onMore,
  }) {
    final colors = DsTheme.colorsOf(context);
    final device = ref.watch(adaptiveDeviceProvider);
    final facts = AdaptiveLayoutScope.of(context);
    final dockH = roomDockSpec(
      formFactor: device.formFactor,
      windowSize: facts.window.size,
      fullscreen: false,
      tv: false,
    ).height;
    final showTitle = device.isHandheld;
    final collapsed = ref.watch(chatCollapsedProvider);
    final docked = ref.watch(roomSwitcherDockedProvider);
    final current = ref.watch(roomProvider.select((room) => room.room));
    final showSwitcher = docked && current != null;
    final showColumn = !collapsed || showSwitcher;
    const railWidth = 48.0;
    return ColoredBox(
      color: kPlayerStageColor,
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final chatWidth = _theaterChatWidth(constraints.maxWidth);
            return Stack(
              children: [
                Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ListenableBuilder(
                          listenable: _controlsLock,
                          builder: (context, _) {
                            final locked = _controlsLock.value;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Visibility(
                                  visible: !locked,
                                  maintainState: true,
                                  child: RoomTopBar(
                                    showTitle: showTitle,
                                    onBack: onLeave,
                                    onMore: onMore,
                                    onSwitchRoom: current == null
                                        ? null
                                        : () => unawaited(openRoomSwitcher(context, ref, current: current)),
                                    height: dockH,
                                    recordingAction: const RoomRecordingAction(),
                                  ),
                                ),
                                Expanded(
                                  child: ColoredBox(color: kPlayerStageColor, child: player),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      if (showColumn)
                        SizedBox(
                          width: chatWidth,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.surface,
                              border: BorderDirectional(start: BorderSide(color: colors.border)),
                            ),
                            child: showSwitcher
                                ? RoomSwitcherPanel(
                                    current: current,
                                    onClose: ref.read(roomSwitcherDockedProvider.notifier).close,
                                  )
                                : Column(
                                    children: [
                                      RoomChatHeader(
                                        onCollapse: () {
                                          ref.read(roomSwitcherDockedProvider.notifier).close();
                                          unawaited(ref.read(chatCollapsedProvider.notifier).set(value: true));
                                        },
                                      ),
                                      const Expanded(child: RoomChatPanel()),
                                    ],
                                  ),
                          ),
                        )
                      else
                        SizedBox(
                          width: railWidth,
                          child: RoomChatRail(
                            onExpand: () => unawaited(ref.read(chatCollapsedProvider.notifier).set(value: false)),
                          ),
                        ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  end: showColumn ? chatWidth + DsSpace.s8 : railWidth + DsSpace.s8,
                  child: Center(child: _captureLockCluster(context)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Stacked room for phone/tablet portrait (landscape/square media) and
  /// narrow desktop windows: solid topbar, ratio-fitted stage with the dock
  /// in flow under the picture, then the streamer header and chat panel.
  /// Phones keep the picture clean (capture and lock live in the More
  /// sheet); tablets keep the edge cluster at the picture's right-middle.
  Widget _buildCompactLandscapeStack(
    BuildContext context, {
    required Widget Function() buildPlayer,
    required double mediaAspectRatio,
    required VoidCallback onLeave,
    required VoidCallback onMore,
  }) {
    final colors = DsTheme.colorsOf(context);
    final facts = AdaptiveLayoutScope.of(context);
    final safe = facts.area.safeArea;
    final keyboard = facts.window.keyboardHeight;
    final device = ref.watch(adaptiveDeviceProvider);
    final phone = device.formFactor == FormFactor.phone;
    final tablet = device.formFactor == FormFactor.tablet;
    final handheld = device.isHandheld;
    final collapsed = tablet && ref.watch(chatCollapsedProvider);
    final dockSpec = roomDockSpec(
      formFactor: device.formFactor,
      windowSize: facts.window.size,
      fullscreen: false,
      tv: false,
    );
    final dockH = dockSpec.height;
    final ratio = (mediaAspectRatio.isFinite && mediaAspectRatio >= 1) ? mediaAspectRatio.clamp(1.0, 2.4) : 16 / 9;
    return ColoredBox(
      color: kPlayerStageColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite ? constraints.maxWidth : facts.window.size.width;
          final height = constraints.maxHeight.isFinite ? constraints.maxHeight : facts.window.size.height;
          final usable = math.max(0, height - safe.top - dockH - safe.bottom - keyboard).toDouble();
          const chatHeaderFloor = 64.0;
          // Enough for the tabs and an empty state or a few rows: the old 120
          // left RoomChatPanel's tabs trading the panel down to a clipped icon.
          const chatMinHeight = 168.0;
          final showChat = usable >= kCompactStageMinHeight + dockH + chatHeaderFloor + chatMinHeight;
          final idealTotal = width / ratio + dockH;
          final maxStageTotal = showChat ? usable - chatHeaderFloor - chatMinHeight : usable;
          final stageTotal = math.min(idealTotal, math.max(0, maxStageTotal)).toDouble();
          return ListenableBuilder(
            listenable: _controlsLock,
            builder: (context, _) {
              final locked = _controlsLock.value;
              final showEdge = !phone || locked;
              final topbar = RoomTopBar(
                showTitle: handheld,
                onBack: onLeave,
                onMore: onMore,
                onSwitchRoom: () {
                  final current = ref.read(roomProvider).room;
                  if (current != null) unawaited(openRoomSwitcher(context, ref, current: current));
                },
                height: dockH,
                showAudio: !phone,
                showPip: !phone,
                recordingAction: const RoomRecordingAction(),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (safe.top > 0) SizedBox(height: safe.top),
                  Visibility(visible: !locked, maintainState: true, child: topbar),
                  SizedBox(
                    height: stageTotal,
                    child: Stack(
                      children: [
                        Positioned.fill(child: buildPlayer()),
                        if (showEdge)
                          PositionedDirectional(
                            top: 0,
                            bottom: dockH,
                            end: DsSpace.s8,
                            child: Center(child: _captureLockCluster(context)),
                          ),
                      ],
                    ),
                  ),
                  if (showChat && tablet && collapsed)
                    Expanded(
                      child: ColoredBox(
                        color: colors.canvas,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: EdgeInsets.only(bottom: keyboard > 0 ? 0 : safe.bottom),
                            child: _StackedChatDock(
                              onExpand: () => unawaited(ref.read(chatCollapsedProvider.notifier).set(value: false)),
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (showChat)
                    Expanded(
                      child: ColoredBox(
                        color: colors.surface,
                        child: Column(
                          children: [
                            RoomChatHeader(
                              compact: true,
                              showCollapse: tablet,
                              collapseIcon: DsIcons.panelBottomClose,
                              onCollapse: tablet
                                  ? () => unawaited(ref.read(chatCollapsedProvider.notifier).set(value: true))
                                  : null,
                            ),
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(bottom: keyboard > 0 ? 0 : safe.bottom),
                                child: const RoomChatPanel(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    const Expanded(child: ColoredBox(color: kPlayerStageColor)),
                  if (keyboard > 0) SizedBox(height: keyboard),
                ],
              );
            },
          );
        },
      ),
    );
  }

  /// Opens the full tabbed room panel (danmaku, super chat, recording, shield)
  /// as a modal bottom sheet from portrait immersive mode. The official sheet
  /// detents let it rest at the compact height, flick up to its full height
  /// and drag down to close; the panel itself does not scroll — the tab's own
  /// list does — so the sheet gesture is not swallowed on empty tabs.
  Future<void> _openPortraitPanelSheet(BuildContext context) {
    return showAppPanel<void>(
      context: context,
      detents: const [0.68, 1],
      builder: (sheetContext) => AppPanel(
        title: Text(sheetContext.t.room.chatTitle),
        minChildHeight: 0,
        scrollable: false,
        child: const RoomChatPanel(),
      ),
    );
  }

  /// The capture and lock verbs as one white-on-black square cluster at the
  /// picture's right-middle edge; the vertical room adds its chat door above
  /// the screenshot verb.
  Widget _captureLockCluster(BuildContext context, {bool chatDoor = false}) {
    final handle = ref.watch(roomProvider.select((state) => state.handle));
    return ListenableBuilder(
      listenable: _controlsLock,
      builder: (context, _) {
        final locked = _controlsLock.value;
        return Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            if (chatDoor && !locked)
              RoomOverlaySquareButton(
                icon: DsIcons.messageCircle,
                label: context.t.room.chatTitle,
                onPressed: () => unawaited(_openPortraitPanelSheet(context)),
              ),
            if (handle?.canCaptureScreenshot ?? false)
              RoomOverlaySquareButton(
                icon: DsIcons.camera,
                label: context.t.player.screenshot,
                onPressed: () {
                  final capture = ref.read(roomProvider).handle;
                  if (capture != null) unawaited(takeRoomScreenshot(context, ref, capture));
                },
              ),
            RoomOverlaySquareButton(
              icon: locked ? DsIcons.unlock : DsIcons.lock,
              label: locked ? context.t.room.unlockControls : context.t.room.lockControls,
              selected: locked,
              onPressed: _controlsLock.toggle,
            ),
          ],
        );
      },
    );
  }

  /// Full-bleed immersive layout for portrait/narrow viewports (height >=
  /// width) and explicit portrait fullscreen. Portrait frames fill the stage;
  /// landscape/square frames sit over blurred ambient art while the same
  /// solid overlay bars, identity row, edge cluster and chat sheet frame them.
  Widget _buildPortraitImmersive(
    BuildContext context, {
    required Widget Function({
      required EdgeInsetsDirectional danmakuPadding,
      bool controlBarShade,
      double controlBarStartInset,
      double topBandInset,
      Widget? topChrome,
      Widget? edgeChrome,
      Widget? overlay,
    })
    buildPlayer,
    required bool canSwipeRooms,
    required bool ownChrome,
    required VoidCallback onLeave,
    required VoidCallback onMore,
  }) {
    final facts = AdaptiveLayoutScope.of(context);
    final safe = facts.area.safeArea;
    final keyboard = facts.window.keyboardHeight;
    final captionHeight = ownChrome ? 32.0 : 0.0;
    final dockH = roomDockSpec(
      formFactor: ref.watch(adaptiveDeviceProvider).formFactor,
      windowSize: facts.window.size,
      fullscreen: false,
      tv: false,
    ).height;
    final info = _ReferenceRoomInfo(onLeave: onLeave, onMore: onMore, overlay: true, height: dockH);
    final hasChat = ref.watch(roomChatProvider.select((messages) => messages.isNotEmpty));
    final danmakuVisible = ref.watch(playbackSettingsProvider.select((settings) => settings.danmakuVisible));
    final displayMode = ref.watch(playbackSettingsProvider.select((settings) => settings.danmakuDisplayMode));

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = math.max(0, constraints.maxHeight - keyboard).toDouble();
        final stripVisible = !_cleanScreen && hasChat && danmakuVisible && displayMode == DanmakuDisplayMode.bottom;
        final messagesRoom = math.max(0, available - _kControlBarFloor - safe.bottom).toDouble();
        final messagesHeight = stripVisible
            ? math.min(messagesRoom, math.min(220, math.max(56, messagesRoom * 0.26))).toDouble()
            : 0.0;
        final bottomHeight = messagesHeight + _kControlBarFloor + safe.bottom;
        final topSafeBand = safe.top + captionHeight;
        final danmakuPadding = _cleanScreen
            ? EdgeInsetsDirectional.only(top: topSafeBand + DsSpace.s8, bottom: safe.bottom + DsSpace.s8)
            : EdgeInsetsDirectional.only(
                top: topSafeBand + 60,
                bottom: math.min(constraints.maxHeight * 0.55, bottomHeight + keyboard + DsSpace.s8),
              );

        final topChrome = _cleanScreen
            ? null
            : Stack(
                fit: StackFit.expand,
                children: [
                  PositionedDirectional(
                    top: 0,
                    start: 0,
                    end: 0,
                    child: ColoredBox(
                      color: RoomChrome.sidebar,
                      child: Padding(
                        padding: EdgeInsets.only(top: safe.top),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (ownChrome)
                              const SizedBox(
                                height: 32,
                                child: Row(
                                  children: [
                                    Expanded(child: WindowDragArea(child: SizedBox.expand())),
                                    WindowCaptionControls(height: 32, ink: OnVideoColors.foreground),
                                    SizedBox(width: DsSpace.s4),
                                  ],
                                ),
                              ),
                            info,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
        final edgeChrome = _cleanScreen
            ? null
            : Stack(
                fit: StackFit.expand,
                children: [
                  PositionedDirectional(
                    top: 0,
                    bottom: 0,
                    end: DsSpace.s8,
                    child: Center(child: _captureLockCluster(context, chatDoor: true)),
                  ),
                ],
              );
        final strip = stripVisible
            ? PositionedDirectional(
                start: 0,
                end: 0,
                bottom: keyboard,
                height: bottomHeight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Expanded(child: RoomDanmakuStrip(onVideo: true)),
                    const SizedBox(height: _kControlBarFloor),
                    SizedBox(height: safe.bottom),
                  ],
                ),
              )
            : null;
        return ColoredBox(
          color: kPlayerStageColor,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: buildPlayer(
                  danmakuPadding: danmakuPadding,
                  // The floating overlays the surface hangs must clear the info
                  // row below.
                  topBandInset: captionHeight + _kPortraitImmersiveOverlayBand,
                  topChrome: topChrome,
                  edgeChrome: edgeChrome,
                  // The chat strip rides the surface's own overlay layer, under
                  // the dock and its panels: a fit or quality panel opened from
                  // the dock stays above the list and keeps its pointer.
                  overlay: strip,
                ),
              ),
              if (_cleanScreen)
                PositionedDirectional(
                  start: DsSpace.s12,
                  top: safe.top + DsSpace.s8,
                  bottom: safe.bottom,
                  child: Center(
                    child: PlayerGlassPill(
                      child: PlayerBarButton(
                        icon: DsIcons.eye,
                        label: context.t.room.cleanScreenExit,
                        onPressed: () => setState(() => _cleanScreen = false),
                      ),
                    ),
                  ),
                ),
              if (canSwipeRooms && !_cleanScreen)
                PositionedDirectional(
                  start: DsSpace.s12,
                  end: DsSpace.s12,
                  bottom: keyboard + safe.bottom + messagesHeight + _kControlBarFloor + DsSpace.s8,
                  child: const IgnorePointer(child: _PortraitSwipeHint()),
                ),
            ],
          ),
        );
      },
    );
  }

  /// True 100% full-bleed cinema landscape layout for phones/tablets held
  /// sideways: auto-hiding solid dock, the top-left room bar with follow,
  /// the top-right chat door only, the right-middle capture/lock edge and an
  /// optional right chat overlay drawer.
  Widget _buildCinemaLandscape(
    BuildContext context, {
    required Widget Function({
      required double topBarEndInset,
      required double controlBarEndInset,
      required EdgeInsetsDirectional danmakuPadding,
      required Widget topTrailingExtra,
      Widget? overlay,
    })
    buildPlayer,
  }) {
    final facts = AdaptiveLayoutScope.of(context);
    final safe = facts.area.safeArea;
    final device = ref.watch(adaptiveDeviceProvider);
    final dockH = roomDockSpec(
      formFactor: device.formFactor,
      windowSize: facts.window.size,
      fullscreen: false,
      tv: false,
    ).height;
    return ColoredBox(
      color: kPlayerStageColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite ? constraints.maxWidth : facts.window.size.width;
          final chatWidth = (width * 0.42).clamp(280.0, 336.0);
          final drawerOpen = _landscapeChatOpen && width >= 540;
          final chatButton = RoomOverlayChatButton(
            small: true,
            onPressed: () => setState(() => _landscapeChatOpen = !_landscapeChatOpen),
          );
          final drawer = drawerOpen
              ? PositionedDirectional(
                  top: safe.top + 12,
                  bottom: safe.bottom + dockH + 12,
                  end: safe.right + 12,
                  width: chatWidth,
                  child: _RoomChatOverlay(onClose: () => setState(() => _landscapeChatOpen = false)),
                )
              : null;
          final edge = PositionedDirectional(
            top: 0,
            bottom: 0,
            end: safe.right + (drawerOpen ? chatWidth + 20 : 8),
            child: Center(child: _captureLockCluster(context)),
          );
          return buildPlayer(
            topBarEndInset: drawerOpen ? chatWidth + safe.right + 24 : safe.right + 12,
            controlBarEndInset: 0,
            danmakuPadding: EdgeInsetsDirectional.only(
              top: safe.top + DsSpace.s8,
              bottom: safe.bottom + dockH + DsSpace.s8,
              start: safe.left,
              end: drawerOpen ? chatWidth + safe.right + DsSpace.s8 : safe.right + DsSpace.s8,
            ),
            topTrailingExtra: drawerOpen ? const SizedBox.shrink() : chatButton,
            overlay: Stack(fit: StackFit.expand, children: [edge, ?drawer]),
          );
        },
      ),
    );
  }

  /// 10-foot TV theater layout with overscan-aware danmaku safe insets and
  /// collapsible translucent right chat column.
  Widget _buildTvTheater(
    BuildContext context, {
    required bool chatCollapsed,
    required Widget Function({
      required double topBarEndInset,
      required double controlBarEndInset,
      required EdgeInsetsDirectional danmakuPadding,
      Widget? overlay,
    })
    buildPlayer,
  }) {
    final t = context.t;
    return LayoutBuilder(
      builder: (context, constraints) {
        final chatWidth = _theaterChatWidth(constraints.maxWidth);
        void toggleChat() {
          unawaited(ref.read(chatCollapsedProvider.notifier).set(value: !chatCollapsed));
        }

        if (chatCollapsed) {
          return Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(
                  color: kPlayerStageColor,
                  child: buildPlayer(
                    topBarEndInset: DsSpace.s12,
                    controlBarEndInset: 0,
                    danmakuPadding: const EdgeInsetsDirectional.fromSTEB(16, 64, 16, 72),
                  ),
                ),
              ),
              PositionedDirectional(
                // Below the TV strip's own band (the same 64 the danmaku
                // padding above reserves for it), not beside its trailing
                // cluster: the strip keeps the more pill at this corner, and
                // a button on top of it would steal its taps and its focus.
                top: 64,
                end: DsSpace.s8,
                child: DsButton.icon(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: toggleChat,
                  icon: const DsIcon(DsIcons.panelRightOpen),
                  semanticLabel: t.room.expandChat,
                ),
              ),
            ],
          );
        }

        final chatColumn = PositionedDirectional(
          top: 0,
          bottom: 0,
          end: 0,
          child: SizedBox(
            width: chatWidth,
            child: RoomGlassCard(
              child: RoomChatPanel(
                translucent: true,
                trailing: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  onPressed: toggleChat,
                  icon: const DsIcon(DsIcons.panelRightClose),
                  semanticLabel: t.room.collapseChat,
                ),
              ),
            ),
          ),
        );

        return ColoredBox(
          color: kPlayerStageColor,
          child: buildPlayer(
            topBarEndInset: chatWidth + DsSpace.s12,
            controlBarEndInset: chatWidth,
            danmakuPadding: EdgeInsetsDirectional.fromSTEB(16, 64, chatWidth + 16, 72),
            overlay: chatColumn,
          ),
        );
      },
    );
  }

  double _pictureRatio(PlayerHandle? handle, [double mediaAspectRatio = 0]) {
    final detected = mediaAspectRatio > 0 && mediaAspectRatio.isFinite
        ? mediaAspectRatio
        : handle?.combinedSnapshot.geometry.aspectRatio ?? 0;
    final ratio = detected <= 0 || !detected.isFinite ? 16 / 9 : detected;
    return ratio.clamp(kRoomFrameRatioMin, kRoomFrameRatioMax);
  }

  void _switchRoomByStep(int step) {
    if (_switchingPortraitRoom) return;
    final current = ref.read(roomProvider).room;
    if (current == null) return;
    final playlist = ref.read(roomPlaylistProvider);
    final fromSource = playlist != null && playlist.current.ref.identityKey == current.ref.identityKey;
    final target = fromSource ? playlist.neighbour(step) : _switcherSwipeTarget(current, step);
    if (target == null) return;
    _switchingPortraitRoom = true;
    _portraitSwipeTarget = target.ref.identityKey;
    _currentRoomKey = target.ref.identityKey;
    if (fromSource) ref.read(roomPlaylistProvider.notifier).move(step);
    final nick = target.anchor?.name ?? '';
    final title = target.content.title;
    final named = [nick, title].where((part) => part.isNotEmpty).join(' · ');
    if (named.isNotEmpty) ref.read(roomHintProvider.notifier).show(named);
    unawaited(
      ref
          .read(roomProvider.notifier)
          .open(platform: target.ref.platform, roomId: target.ref.roomId, known: target)
          .whenComplete(() {
            if (mounted) _switchingPortraitRoom = false;
          }),
    );
  }

  LiveRoom? _switcherSwipeTarget(LiveRoom current, int step) {
    final rooms = roomSwipeList(
      follows: ref.read(followsProvider).rooms,
      history: [for (final (room, _) in ref.read(historyProvider).records) room],
      current: current,
    );
    if (rooms.isEmpty) return null;
    final index = rooms.indexWhere((room) => room.ref.identityKey == current.ref.identityKey);
    if (index < 0) return step > 0 ? rooms.first : rooms.last;
    return rooms[(index + step) % rooms.length];
  }
}

/// Solid 44 px top bar of the portrait immersive room: back, avatar, streamer
/// over room title, follow, recording (clock while writing), PiP and More.
final class _ReferenceRoomInfo extends ConsumerWidget {
  const _ReferenceRoomInfo({required this.onLeave, required this.onMore, required this.overlay, this.height = 44});

  final VoidCallback onLeave;
  final VoidCallback onMore;
  final bool overlay;
  final double height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final detail = ref.watch(roomProvider.select((room) => room.room));
    final anchor = (detail?.anchor?.name ?? '').trim();
    final roomTitle = (detail?.content.title ?? '').trim();
    final primaryTitle = anchor.isEmpty ? roomTitle : anchor;
    final subtitle = roomTitle.isEmpty || roomTitle == primaryTitle ? null : roomTitle;
    final avatar = (detail?.anchor?.avatarUrl ?? detail?.content.coverUrl ?? '').trim();
    final key = detail?.ref.identityKey ?? '';
    final followed =
        detail != null &&
        ref.watch(followsRoomProvider.select((follows) => follows.any((room) => room.ref.identityKey == key)));
    final presentation = ref.watch(roomPresentationProvider);
    final phone = ref.watch(adaptiveDeviceProvider).formFactor == FormFactor.phone;
    final pipAvailable = detail != null && !phone && ref.read(roomPresentationProvider.notifier).pipAvailable();
    final stageWidth = AdaptiveLayoutScope.of(context).area.size.width;
    final back = overlay
        ? RoomTopActionButton(icon: DsIcons.arrowLeft, label: t.common.back, size: 34, iconSize: 20, onPressed: onLeave)
        : DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            icon: const DsIcon(DsIcons.chevronLeft),
            semanticLabel: t.common.back,
            onPressed: onLeave,
          );
    final worded = stageWidth >= _kFollowWordFloor;
    final followControl = DsPressable(
      semanticLabel: followed ? t.room.unfollow : t.room.follow,
      onPressed: () => unawaited(toggleRoomFollow(context, ref)),
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          height: 30,
          alignment: AlignmentDirectional.center,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8),
          decoration: BoxDecoration(
            color: followed ? OnVideoColors.inkHover : colors.accent,
            borderRadius: BorderRadius.circular(DsRadii.pill),
            border: Border.all(
              color: lit
                  ? OnVideoColors.foreground.withValues(alpha: 0.6)
                  : followed
                  ? OnVideoColors.edge
                  : OnVideoColors.clear,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              DsIcon(
                followed ? DsIcons.heart : DsIcons.heartPlus,
                size: theme.sizes.iconXs,
                color: OnVideoColors.foreground,
              ),
              if (worded)
                Text(
                  followed ? t.room.unfollow : t.room.follow,
                  style: theme.typography.caption.copyWith(
                    color: OnVideoColors.foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        );
      },
    );
    final pipButton = detail != null && pipAvailable
        ? RoomTopActionButton(
            icon: presentation == PresentationMode.pip ? DsIcons.pictureInPicture2 : DsIcons.pictureInPicture,
            label: presentation == PresentationMode.pip ? t.player.pipOff : t.player.pipOn,
            selected: presentation == PresentationMode.pip,
            size: 34,
            iconSize: 20,
            onPressed: () => unawaited(toggleRoomPip(context, ref)),
          )
        : null;
    final moreButton = RoomTopActionButton(
      icon: DsIcons.ellipsis,
      label: t.common.more,
      size: 34,
      iconSize: 20,
      onPressed: onMore,
    );
    final switchButton = detail != null && stageWidth >= 400
        ? RoomTopActionButton(
            icon: DsIcons.arrowLeftRight,
            label: t.room.switchRoom,
            size: 34,
            iconSize: 20,
            onPressed: () => unawaited(openRoomSwitcher(context, ref, current: detail)),
          )
        : null;
    return Container(
      height: height,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: RoomChrome.border)),
      ),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
      child: Row(
        spacing: 4,
        children: [
          back,
          Expanded(
            child: DsPressable(
              onPressed: detail == null ? null : () => unawaited(showRoomDetails(context)),
              builder: (context, _, _) => Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  DsAvatar(
                    initials: avatarInitials(anchor.isEmpty ? primaryTitle : anchor),
                    image: avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
                    size: DsSize.sm,
                    semanticLabel: anchor.isEmpty || anchor == primaryTitle ? null : anchor,
                  ),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 1,
                      children: [
                        Text(
                          primaryTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.bodyStrong.copyWith(color: RoomChrome.ink),
                        ),
                        if (overlay && subtitle != null)
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(color: RoomChrome.inkMuted),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (detail != null && !worded)
            DsTooltip(
              message: followed ? t.room.unfollow : t.room.follow,
              excludeFromSemantics: true,
              child: followControl,
            )
          else if (detail != null)
            followControl,
          const RoomRecordingAction(),
          ?pipButton,
          ?switchButton,
          moreButton,
        ],
      ),
    );
  }
}

const double _kControlBarFloor = 64;

/// How far above the safe area the portrait immersive layout's own top band
/// reaches — the permanent info row (back, identity, follow, tools) plus its
/// margins, the same figure the flying danmaku keeps below. Floating picture
/// overlays (the recording pill, the stats panel) take it as their extra top
/// inset, or they land under that row and its taps.
const double _kPortraitImmersiveOverlayBand = 60;

/// The stage width above which the portrait top bar's follow pill keeps its
/// word (关注 / 已关注) beside the heart — below it the glyph alone.
const double _kFollowWordFloor = 340;

/// The rounded chat overlay used by the cinema landscape drawer and the
/// fullscreen room. The host is the app's themed surface, matching the
/// windowed chat column beside the stage.
final class _RoomChatOverlay extends StatelessWidget {
  const _RoomChatOverlay({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(DsRadii.standard.overlay),
        border: Border.all(color: colors.border),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 8))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(DsRadii.standard.overlay),
        child: Column(
          children: [
            RoomChatHeader(compact: true, showFollow: false, onCollapse: onClose),
            const Expanded(child: RoomChatPanel(translucent: true)),
          ],
        ),
      ),
    );
  }
}

/// The fullscreen chat drawer anchored at the picture's end edge, above the
/// dock and clear of the edge cluster.
final class _FullscreenChatOverlay extends StatelessWidget {
  const _FullscreenChatOverlay({
    required this.width,
    required this.top,
    required this.bottom,
    required this.end,
    required this.onClose,
  });

  final double width;
  final double top;
  final double bottom;
  final double end;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      top: top,
      bottom: bottom,
      end: end,
      width: width,
      child: _RoomChatOverlay(onClose: onClose),
    );
  }
}

/// The tablet portrait room's collapsed chat dock: the talk's count, the room
/// line and the way to unfold the column again.
final class _StackedChatDock extends ConsumerWidget {
  const _StackedChatDock({required this.onExpand});

  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final detail = ref.watch(roomProvider.select((state) => state.room));
    final count = ref.watch(roomChatProvider.select((messages) => messages.length));
    final anchor = (detail?.anchor?.name ?? '').trim();
    final audience = detail == null
        ? null
        : audienceFigureOf(detail, ref.watch(audienceMetricProvider), policy: ref.watch(audiencePolicyProvider));
    final sub = [if (anchor.isNotEmpty) anchor, if (audience != null) AudienceFormat.format(audience)].join(' · ');
    return Container(
      height: 64,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 12, 0),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        spacing: 10,
        children: [
          DsIcon(DsIcons.messageCircle, size: 20, color: colors.textMuted),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 1,
              children: [
                Text(
                  count > 0 ? '${t.room.chatTitle} · ${t.room.newMessagesCount(count: count)}' : t.room.chatTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.bodyStrong.copyWith(color: colors.text),
                ),
                if (sub.isNotEmpty)
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
              ],
            ),
          ),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.chevronUp, size: 16),
            onPressed: onExpand,
            child: Text(t.room.expandChat),
          ),
        ],
      ),
    );
  }
}
