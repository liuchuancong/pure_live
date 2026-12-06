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
  /// full-bleed dark stage on the left, separated by a crisp 1px hairline from
  /// the collapsible right chat/recording panel. Zero outer gutters or nested
  /// card chrome.
  Widget _buildTheaterWorkspace(BuildContext context, {required Widget player}) {
    final colors = DsTheme.colorsOf(context);
    final collapsed = ref.watch(chatCollapsedProvider);
    final docked = ref.watch(roomSwitcherDockedProvider);
    final current = ref.watch(roomProvider.select((room) => room.room));
    final showSwitcher = docked && current != null;
    final showColumn = !collapsed || showSwitcher;
    return ColoredBox(
      color: kPlayerStageColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final chatWidth = _theaterChatWidth(constraints.maxWidth);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ColoredBox(color: kPlayerStageColor, child: player),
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
                        : const RoomChatPanel(),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Theme-adapted compact landscape stack for narrow desktop windows (<840)
  /// and phone/tablet portrait watching landscape/square streams (R >= 1):
  /// - Top: theme-adapted header (title, streamer, platform/area, follow;
  ///   desktop adds a compact window chrome strip above it, mobile folds back
  ///   into the header).
  /// - Middle: ratio-fitted edge-to-edge video stage over black with top-right
  ///   tool cluster (switch room, PiP, record, more) and right-mid capture/lock
  ///   cluster.
  /// - Bottom: theme-adapted [RoomChatPanel] taking all remaining height.
  Widget _buildCompactLandscapeStack(
    BuildContext context, {
    required Widget player,
    required double mediaAspectRatio,
    required bool hasDesktopChrome,
    required bool ownChrome,
    required VoidCallback onLeave,
  }) {
    final colors = DsTheme.colorsOf(context);
    final facts = AdaptiveLayoutScope.of(context);
    final safe = facts.area.safeArea;
    final keyboard = facts.window.keyboardHeight;
    final preferredInfoHeight = _inlineInfoBarHeight(context);

    return ColoredBox(
      color: colors.surface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite ? constraints.maxWidth : facts.window.size.width;
          final height = constraints.maxHeight.isFinite ? constraints.maxHeight : facts.window.size.height;
          final budget = resolveCompactLandscapeBudget(
            width: width,
            height: height,
            mediaAspectRatio: mediaAspectRatio,
            preferredInfoHeight: preferredInfoHeight,
            hasDesktopChrome: hasDesktopChrome,
            safeTop: hasDesktopChrome ? 0 : safe.top,
            keyboard: keyboard,
          );
          final stage = Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(color: kPlayerStageColor, child: player),
              ),
              PositionedDirectional(
                top: 0,
                bottom: 0,
                end: DsSpace.s8,
                child: Center(child: _captureLockCluster(context)),
              ),
            ],
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!hasDesktopChrome && safe.top > 0) SizedBox(height: safe.top),
              if (hasDesktopChrome)
                _CompactDarkChrome(onLeave: onLeave, ownChrome: ownChrome, showTitle: !budget.showInfoBar),
              if (budget.showInfoBar)
                _RoomInlineInfoBar(width: width, onLeave: hasDesktopChrome ? null : onLeave)
              else if (!hasDesktopChrome)
                _CompactDarkChrome(onLeave: onLeave, ownChrome: false, showTitle: true),
              if (budget.showChatPanel) ...[
                SizedBox(height: budget.stageHeight, child: stage),
                Expanded(
                  child: ColoredBox(
                    color: colors.surface,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: keyboard > 0 ? 0 : safe.bottom),
                      child: const RoomChatPanel(),
                    ),
                  ),
                ),
              ] else
                Expanded(child: stage),
              if (keyboard > 0) SizedBox(height: keyboard),
            ],
          );
        },
      ),
    );
  }

  /// Opens the full tabbed room panel (danmaku, super chat, recording, shield)
  /// as a modal bottom sheet from portrait immersive mode without creating a
  /// second chat composer.
  Future<void> _openPortraitPanelSheet(BuildContext context) {
    return showAppPanel<void>(
      context: context,
      detents: const [0.68],
      builder: (sheetContext) {
        final height = math.min(540, MediaQuery.sizeOf(sheetContext).height * 0.62).toDouble();
        return AppPanel(
          title: Text(sheetContext.t.room.chatTitle),
          child: SizedBox(height: height, child: const RoomChatPanel(showComposer: false)),
        );
      },
    );
  }

  /// The two verbs the more container used to bury — the frame copy and the
  /// controls lock — as one cluster floating at the picture's right-middle
  /// edge, where the pointer reaches them without visiting any bar or sheet.
  /// The lock's own state turns its glyph, so the pill answers without
  /// reopening anything. The portrait room and the compact landscape stack
  /// both carry it; their more container lists neither row again.
  Widget _captureLockCluster(BuildContext context) {
    final handle = ref.watch(roomProvider.select((state) => state.handle));
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s4,
      children: [
        if (handle?.canCaptureScreenshot ?? false)
          PlayerGlassPill(
            child: PlayerBarButton(
              icon: DsIcons.camera,
              label: context.t.player.screenshot,
              onPressed: () {
                final capture = ref.read(roomProvider).handle;
                if (capture != null) unawaited(takeRoomScreenshot(context, ref, capture));
              },
            ),
          ),
        ListenableBuilder(
          listenable: _controlsLock,
          builder: (context, _) {
            final locked = _controlsLock.value;
            return PlayerGlassPill(
              child: PlayerBarButton(
                icon: locked ? DsIcons.unlock : DsIcons.lock,
                label: locked ? context.t.room.unlockControls : context.t.room.lockControls,
                selected: locked,
                onPressed: _controlsLock.toggle,
              ),
            );
          },
        ),
      ],
    );
  }

  /// Full-bleed portrait immersive layout for true portrait streams (R < 1)
  /// and explicit portrait fullscreen.
  Widget _buildPortraitImmersive(
    BuildContext context, {
    required Widget Function({
      required EdgeInsetsDirectional danmakuPadding,
      bool controlBarShade,
      double controlBarStartInset,
      double topBandInset,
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
    final chatConnected = ref.watch(roomProvider.select((state) => state.chat.status == RoomChatStatus.connected));
    final hasComposer = chatConnected && ref.read(roomProvider.notifier).canSendDanmaku;
    final emoteExtra = _stackedEmotesOpen ? 180 + DsSpace.s8 : 0.0;
    // Without a send bar the chat door parks on the control bar's own line,
    // at the very bottom-left — no band of its own above the bar, so the
    // flying talk keeps every pixel the band used to hold.
    final composerHeight = hasComposer ? _kStackedComposerFloor + emoteExtra : 0.0;
    final chatDoorAtBar = !hasComposer;
    final captionHeight = ownChrome ? 32.0 : 0.0;
    final info = _ReferenceRoomInfo(onLeave: onLeave, onMore: onMore, overlay: true);

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = math.max(0, constraints.maxHeight - keyboard).toDouble();
        final showComposerRow = available >= composerHeight + _kControlBarFloor + safe.bottom + 48;
        final visibleComposerHeight = showComposerRow ? composerHeight : 0.0;
        final messagesRoom = math
            .max(0, available - visibleComposerHeight - _kControlBarFloor - safe.bottom)
            .toDouble();
        final messagesHeight = math.min(messagesRoom, math.min(220, math.max(56, messagesRoom * 0.26))).toDouble();
        final bottomHeight = messagesHeight + visibleComposerHeight + _kControlBarFloor + safe.bottom;
        final topSafeBand = safe.top + captionHeight;
        final danmakuPadding = _cleanScreen
            ? EdgeInsetsDirectional.only(top: topSafeBand + DsSpace.s8, bottom: safe.bottom + DsSpace.s8)
            : EdgeInsetsDirectional.only(
                top: topSafeBand + 60,
                bottom: math.min(constraints.maxHeight * 0.55, bottomHeight + keyboard + DsSpace.s8),
              );

        return ColoredBox(
          color: kPlayerStageColor,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: buildPlayer(
                  danmakuPadding: danmakuPadding,
                  controlBarStartInset: chatDoorAtBar ? _kChatDoorBarSlot : 0,
                  // The floating overlays the surface hangs (the recording
                  // pill, the stats panel) must clear the info row below.
                  topBandInset: captionHeight + _kPortraitImmersiveOverlayBand,
                ),
              ),
              if (!_cleanScreen)
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: keyboard,
                  height: bottomHeight,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Expanded(child: RoomDanmakuStrip(onVideo: true)),
                      if (visibleComposerHeight > 0)
                        ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: visibleComposerHeight),
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(start: DsSpace.s8, end: DsSpace.s8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                // The chat's door leads the band at the
                                // viewer's bottom-left corner (the reference's
                                // own placement): a thumb reaches it from
                                // below, and the right edge above the bar
                                // stays clear for the capture and lock verbs
                                // floating there.
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(bottom: DsSpace.s6, end: DsSpace.s8),
                                  child: PlayerGlassPill(
                                    child: PlayerBarButton(
                                      icon: DsIcons.messageSquare,
                                      label: context.t.room.chatTitle,
                                      onPressed: () => unawaited(_openPortraitPanelSheet(context)),
                                    ),
                                  ),
                                ),
                                if (hasComposer)
                                  Expanded(
                                    child: RoomChatComposer(
                                      immersive: true,
                                      maxHeight: visibleComposerHeight,
                                      onEmotesChanged: (open) {
                                        if (mounted && open != _stackedEmotesOpen) {
                                          setState(() => _stackedEmotesOpen = open);
                                        }
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: _kControlBarFloor),
                      SizedBox(height: safe.bottom),
                    ],
                  ),
                ),
              // The chat door on the bar's own line, at the very
              // bottom-left: the button a thumb lands on without leaving the
              // window's foot, the transport having stepped right of it.
              if (!_cleanScreen && chatDoorAtBar)
                PositionedDirectional(
                  bottom: safe.bottom + DsSpace.s6,
                  start: DsSpace.s8,
                  child: PlayerGlassPill(
                    child: PlayerBarButton(
                      icon: DsIcons.messageSquare,
                      label: context.t.room.chatTitle,
                      onPressed: () => unawaited(_openPortraitPanelSheet(context)),
                    ),
                  ),
                ),
              // The capture and lock verbs float at the picture's
              // right-middle edge (see [_captureLockCluster]).
              if (!_cleanScreen)
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  end: DsSpace.s8,
                  child: Center(child: _captureLockCluster(context)),
                ),
              if (!_cleanScreen)
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  top: 0,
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
                  bottom: keyboard + messagesHeight + visibleComposerHeight + _kControlBarFloor + DsSpace.s8,
                  child: const IgnorePointer(child: _PortraitSwipeHint()),
                ),
            ],
          ),
        );
      },
    );
  }

  /// True 100% full-bleed cinema landscape layout for phones/tablets held
  /// sideways (height < 480, width > height): zero permanent top or bottom
  /// black bars squeezing the stream, auto-hiding gradient bars, and an
  /// optional collapsible translucent right chat/recording drawer with full
  /// top-bar, control-bar and danmaku end-inset synchronization.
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
    final t = context.t;
    final facts = AdaptiveLayoutScope.of(context);
    final safe = facts.area.safeArea;
    return ColoredBox(
      color: kPlayerStageColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite ? constraints.maxWidth : facts.window.size.width;
          final chatWidth = (width * 0.36).clamp(240.0, 320.0);
          final drawerOpen = _landscapeChatOpen && width >= 540;
          final chatToggle = PlayerGlassPill(
            child: PlayerBarButton(
              icon: drawerOpen ? DsIcons.panelRightClose : DsIcons.panelRightOpen,
              label: drawerOpen ? t.room.collapseChat : t.room.expandChat,
              selected: drawerOpen,
              onPressed: () => setState(() => _landscapeChatOpen = !_landscapeChatOpen),
            ),
          );
          final drawer = drawerOpen
              ? PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  end: 0,
                  child: SizedBox(
                    width: chatWidth,
                    child: RoomGlassCard(
                      child: Padding(
                        padding: EdgeInsets.only(top: safe.top, bottom: safe.bottom, right: safe.right),
                        child: RoomChatPanel(
                          translucent: true,
                          trailing: DsButton.icon(
                            variant: DsButtonVariant.ghost,
                            size: DsSize.sm,
                            onPressed: () => setState(() => _landscapeChatOpen = false),
                            icon: const DsIcon(DsIcons.panelRightClose),
                            semanticLabel: t.room.collapseChat,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : null;

          return buildPlayer(
            topBarEndInset: drawerOpen ? chatWidth + DsSpace.s12 : safe.right + DsSpace.s12,
            controlBarEndInset: drawerOpen ? chatWidth : safe.right,
            danmakuPadding: EdgeInsetsDirectional.only(
              top: safe.top + DsSpace.s8,
              bottom: safe.bottom + DsSpace.s8,
              start: safe.left,
              end: drawerOpen ? chatWidth + DsSpace.s8 : safe.right,
            ),
            topTrailingExtra: chatToggle,
            overlay: drawer,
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

/// Top room identity overlay for portrait immersive rooms: back button,
/// avatar, room title (primary) over streamer name (secondary), compact follow
/// action, and presentation tools.
final class _ReferenceRoomInfo extends ConsumerWidget {
  const _ReferenceRoomInfo({required this.onLeave, required this.onMore, required this.overlay});

  final VoidCallback onLeave;
  final VoidCallback onMore;
  final bool overlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final detail = ref.watch(roomProvider.select((room) => room.room));
    final anchor = (detail?.anchor?.name ?? '').trim();
    final roomTitle = (detail?.content.title ?? '').trim();
    final primaryTitle = roomTitle.isEmpty ? anchor : roomTitle;
    final subtitle = anchor.isEmpty || anchor == primaryTitle ? null : anchor;
    final avatar = (detail?.anchor?.avatarUrl ?? detail?.content.coverUrl ?? '').trim();
    final key = detail?.ref.identityKey ?? '';
    final followed =
        detail != null &&
        ref.watch(followsRoomProvider.select((follows) => follows.any((room) => room.ref.identityKey == key)));
    final stageWidth = AdaptiveLayoutScope.of(context).area.size.width;
    final narrow = stageWidth < kPlaybackCompactBreakpoint;
    final back = overlay
        ? PlayerGlassPill(
            child: PlayerBarButton(icon: DsIcons.chevronLeft, label: t.common.back, onPressed: onLeave),
          )
        : DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            icon: const DsIcon(DsIcons.chevronLeft),
            semanticLabel: t.common.back,
            onPressed: onLeave,
          );
    // The word is the invitation: a bare heart reads as a bookmark whether
    // it is kept or not, and the two characters cost less room than the
    // confusion. Only a truly tiny stage folds back to the glyph alone —
    // and the fold is where the pointer needs the tip.
    final worded = stageWidth >= _kFollowWordFloor;
    final followControl = DsPressable(
      semanticLabel: followed ? t.room.unfollow : t.room.follow,
      onPressed: () => unawaited(toggleRoomFollow(context, ref)),
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          height: theme.sizes.sm,
          alignment: AlignmentDirectional.center,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8),
          decoration: BoxDecoration(
            // An open invitation wears the accent; a kept one steps
            // back onto the glass the other tools share, a hairline
            // holding its shape on a bright frame.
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
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s4, DsSpace.s8, DsSpace.s6),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          back,
          Expanded(
            child: DsPressable(
              // No label here: a label makes DsPressable exclude the whole
              // subtree (the identity bar's rule), and the anchor name and
              // title are exactly what this caption is for — they merge
              // into the press and speak for it.
              onPressed: detail == null ? null : () => unawaited(showRoomDetails(context)),
              builder: (context, _, _) => Row(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s8,
                children: [
                  DsAvatar(
                    initials: avatarInitials(anchor.isEmpty ? primaryTitle : anchor),
                    image: avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
                    size: DsSize.sm,
                    // The title text beside the avatar speaks for itself;
                    // the anchor name only rides the label when it is a
                    // different word.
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
                          style: theme.typography.bodyStrong.copyWith(color: OnVideoColors.foreground),
                        ),
                        if (overlay && subtitle != null)
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (detail != null && !worded)
            // The folded glyph's only name is its semantic label; the tip is
            // for the pointer beside the other hovered tools.
            DsTooltip(
              message: followed ? t.room.unfollow : t.room.follow,
              excludeFromSemantics: true,
              child: followControl,
            )
          else if (detail != null)
            followControl,
          PlayerTopTools(onMore: onMore, narrow: narrow),
        ],
      ),
    );
  }
}

const double _kControlBarFloor = 64;
const double _kStackedComposerFloor = 76;

/// How far above the safe area the portrait immersive layout's own top band
/// reaches — the permanent info row (back, identity, follow, tools) plus its
/// margins, the same figure the flying danmaku keeps below. Floating picture
/// overlays (the recording pill, the stats panel) take it as their extra top
/// inset, or they land under that row and its taps.
const double _kPortraitImmersiveOverlayBand = 60;

/// The stage width above which the portrait top bar's follow pill keeps its
/// word (关注 / 已关注) beside the heart — below it the glyph alone.
const double _kFollowWordFloor = 340;

/// The width of the bar line the portrait chat door occupies at the very
/// bottom-left: the pill's own extent, which the control bar's transport
/// steps right of.
const double _kChatDoorBarSlot = 52;
