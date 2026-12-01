part of 'room_page.dart';

// State members hosted by an extension: the receiver is the State, so
// its protected setState is safe to call here.
// ignore_for_file: invalid_use_of_protected_member

extension _RoomPageLayouts on _RoomPageState {
  Widget _buildReferenceRoom(
    BuildContext context, {
    required Widget player,
    required bool portrait,
    required bool canSwipeRooms,
    required VoidCallback onLeave,
    required VoidCallback onMore,
  }) {
    final facts = AdaptiveLayoutScope.of(context);
    final safe = facts.area.safeArea;
    final keyboard = facts.window.keyboardHeight;
    final room = ref.watch(roomProvider);
    final hasComposer = room.chat.status == RoomChatStatus.connected && ref.read(roomProvider.notifier).canSendDanmaku;
    final emoteExtra = _stackedEmotesOpen ? 180 + DsSpace.s8 : 0.0;
    final composerHeight = hasComposer ? _kStackedComposerFloor + emoteExtra : 0.0;
    final info = _ReferenceRoomInfo(onLeave: onLeave, onMore: onMore, overlay: portrait);

    if (!portrait && _cleanScreen) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: player),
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
        ],
      );
    }

    if (!portrait) {
      return Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight >= 0 ? constraints.maxHeight : 0.0;
            final budget = referenceRoomLandscapeBudget(
              height: height,
              safeTop: safe.top,
              safeBottom: safe.bottom,
              hasComposer: hasComposer,
              composerHeight: composerHeight,
            );
            return ColoredBox(
              color: kPlayerStageColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (budget.showInfo)
                    SizedBox(
                      height: budget.topContent + safe.top,
                      child: Padding(
                        padding: EdgeInsets.only(top: safe.top),
                        child: ColoredBox(color: OnVideoColors.ground, child: info),
                      ),
                    ),
                  Expanded(
                    child: ColoredBox(color: kPlayerStageColor, child: player),
                  ),
                  if (!_cleanScreen)
                    SizedBox(
                      height: budget.messagesHeight + safe.bottom,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: OnVideoColors.ground,
                          gradient: OnVideoColors.shade(edge: VerticalDirection.up, strong: OnVideoColors.scrimDeep),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Expanded(child: RoomDanmakuStrip(onVideo: true)),
                            if (budget.showComposer)
                              ConstrainedBox(
                                constraints: BoxConstraints(maxHeight: budget.composerMax),
                                child: RoomChatComposer(
                                  immersive: true,
                                  maxHeight: budget.composerMax,
                                  onEmotesChanged: (open) {
                                    if (mounted && open != _stackedEmotesOpen) {
                                      setState(() => _stackedEmotesOpen = open);
                                    }
                                  },
                                ),
                              ),
                            SizedBox(height: safe.bottom),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = math.max(0, constraints.maxHeight - keyboard);
        final visibleComposerHeight = available >= composerHeight + _kControlBarFloor + safe.bottom + 48
            ? composerHeight
            : 0.0;
        final messagesRoom = math.max(0, available - visibleComposerHeight - _kControlBarFloor - safe.bottom);
        final messagesHeight = math.min(messagesRoom, math.min(300, math.max(48, messagesRoom * .32)));
        final bottomHeight = messagesHeight + visibleComposerHeight + _kControlBarFloor + safe.bottom;
        return ColoredBox(
          color: kPlayerStageColor,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(child: player),
              if (!_cleanScreen)
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: keyboard,
                  height: bottomHeight,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: OnVideoColors.shade(edge: VerticalDirection.up, strong: OnVideoColors.scrimDeep),
                      ),
                    ),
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
                      const SizedBox(height: _kControlBarFloor),
                      SizedBox(height: safe.bottom),
                    ],
                  ),
                ),
              if (!_cleanScreen)
                PositionedDirectional(start: DsSpace.s8, end: DsSpace.s8, top: safe.top + DsSpace.s4, child: info),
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
                  bottom: keyboard + messagesHeight + visibleComposerHeight + 12,
                  child: const IgnorePointer(child: _PortraitSwipeHint()),
                ),
            ],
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

final class _ReferenceRoomInfo extends ConsumerWidget {
  const _ReferenceRoomInfo({required this.onLeave, required this.onMore, required this.overlay});

  final VoidCallback onLeave;
  final VoidCallback onMore;
  final bool overlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final detail = ref.watch(roomProvider.select((room) => room.room));
    final anchor = (detail?.anchor?.name ?? '').trim();
    final name = anchor.isEmpty ? detail?.content.title ?? '' : anchor;
    final avatar = (detail?.anchor?.avatarUrl ?? detail?.content.coverUrl ?? '').trim();
    final narrow = AdaptiveLayoutScope.of(context).area.size.width < kPlaybackCompactBreakpoint;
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
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s4, DsSpace.s8, DsSpace.s4),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          back,
          if (overlay)
            DsAvatar(
              initials: avatarInitials(name),
              image: avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
              size: DsSize.sm,
              semanticLabel: name,
            )
          else
            DsPressable(
              semanticLabel: t.room.detailsHint,
              onPressed: detail == null ? null : () => unawaited(showRoomDetails(context)),
              builder: (context, _, _) => Row(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s8,
                children: [
                  DsAvatar(
                    initials: avatarInitials(name),
                    image: avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
                    size: DsSize.sm,
                    semanticLabel: name,
                  ),
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.bodyStrong.copyWith(color: OnVideoColors.foreground),
                    ),
                  ),
                ],
              ),
            ),
          if (overlay)
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.bodyStrong.copyWith(color: OnVideoColors.foreground),
              ),
            ),
          const Spacer(),
          PlayerTopTools(onMore: onMore, narrow: narrow),
        ],
      ),
    );
  }
}

const double _kControlBarFloor = 64;
const double _kStackedComposerFloor = 76;
