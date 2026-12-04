part of 'player_surface.dart';

/// The stream's own catalogues: quality and line.
///
/// They live in the bottom bar, beside the transport, because they change what
/// is playing rather than who is playing: the strip above the picture names the
/// room and carries its state, and a viewer looking for "why is this blurry"
/// reaches for the bar they just used to unmute it. The picture's fit sits
/// beside them on the wide bar, its catalogue the same card the
/// quality and the line drop — one popup language for the bar.
/// The picture's fit on the wide bar: the current fit's words and the chevron
/// that points the way its list opens — up, over the bar — drawn like the
/// stream's own pickers beside it, wired to the surface's picker machinery
/// rather than a menu of its own.
/// The inline room's caption, the picture's top-left: the room's title over
/// its figures (viewers, watched). The identity lives in the page's own bar —
/// this strip is the content's, so a folded chat column still leaves the
/// room nameable. It follows the bars' auto-hide: mouse away, it goes with
/// them; a tap opens the room's details.
final class _RoomTitleCaption extends ConsumerWidget {
  const _RoomTitleCaption();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final t = context.t;
    final detail = ref.watch(roomProvider.select((room) => room.room));
    if (detail == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
      child: PlayerGlassPill(
        child: DsPressable(
          semanticLabel: t.room.detailsHint,
          onPressed: () => unawaited(showRoomDetails(context)),
          builder: (context, states, _) => Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s4),
            child: Text(
              detail.content.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: OnVideoColors.foreground, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}

/// Theme-adapted compact chrome tools for narrow desktop rooms: PiP, recording
/// toggle and the room's more sheet.
final class PlayerCompactChromeTools extends ConsumerWidget {
  const PlayerCompactChromeTools({required this.onMore, super.key});

  final VoidCallback onMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final room = ref.watch(roomProvider);
    final task = roomRecordingTaskOf(ref.watch(recordingTasksProvider).tasks, room.room);
    final recording = task?.state == RecordingTaskState.recording;
    final presentation = ref.watch(roomPresentationProvider);
    final pipInWindow = presentation == PresentationMode.pip;
    final pipAvailable = room.handle != null && ref.read(roomPresentationProvider.notifier).pipAvailable;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s3,
      children: [
        if (room.room != null)
          ChromeIconButton(
            icon: DsIcons.arrowLeftRight,
            semanticLabel: t.room.switchRoom,
            tooltip: t.room.switchRoom,
            size: 32,
            onPressed: () => unawaited(openRoomSwitcher(context, ref, current: room.room!)),
          ),
        if (recording)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: DsSpace.s4),
            child: DsButton(
              variant: DsButtonVariant.dangerSoft,
              size: DsSize.xs,
              leading: const DsIcon(DsIcons.squareStop, size: 12),
              onPressed: () => unawaited(toggleRoomRecording(context, ref)),
              child: Text(t.room.stopRecording),
            ),
          )
        else
          ChromeIconButton(
            icon: DsIcons.disc,
            semanticLabel: t.room.record,
            tooltip: t.room.record,
            size: 32,
            onPressed: () => unawaited(toggleRoomRecording(context, ref)),
          ),
        if (pipAvailable)
          ChromeIconButton(
            icon: pipInWindow ? DsIcons.pictureInPicture2 : DsIcons.pictureInPicture,
            semanticLabel: pipInWindow ? t.player.pipOff : t.player.pipOn,
            tooltip: pipInWindow ? t.player.pipOff : t.player.pipOn,
            size: 32,
            onPressed: () => unawaited(toggleRoomPip(context, ref)),
          ),
        ChromeIconButton(
          icon: DsIcons.ellipsis,
          semanticLabel: t.common.more,
          tooltip: t.common.more,
          size: 32,
          onPressed: onMore,
        ),
      ],
    );
  }
}

final class PlayerTopTools extends ConsumerWidget {
  const PlayerTopTools({required this.onMore, this.onWake, this.narrow = false, super.key});

  final VoidCallback onMore;
  final VoidCallback? onWake;
  final bool narrow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = ref.watch(roomProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s8,
      children: [
        _PresentationCluster(room: room, onWake: onWake ?? () {}, narrow: narrow),
        PlayerGlassPill(
          child: PlayerBarButton(icon: DsIcons.ellipsis, label: context.t.common.more, onPressed: onMore),
        ),
      ],
    );
  }
}

/// The strip over the picture: the way out in a glass pill, the room's name
/// in the viewer's own type, the live state and the audience beside it, and —
/// the reference's own arrangement — the stream's choices on the far end: the
/// flying danmaku's switch, the quality, the line and the picture's shape.
///
/// A picker drops its catalogue *under* the strip as a panel: resting the
/// pointer on a picker opens it, a press toggles it, a choice closes it. That
/// keeps one overlay over the picture instead of a menu per control, and lets
/// the button read "线路 2" while the panel says what that line is.
final class _PlayerTopBar extends ConsumerStatefulWidget {
  const _PlayerTopBar({
    required this.room,
    required this.onLeave,
    required this.onWake,
    this.onMore,
    this.endInset = DsSpace.s12,
  });

  final RoomState room;
  final VoidCallback onLeave;

  /// Resets the bars' auto-hide timer after a press.
  final VoidCallback onWake;

  /// Opens the room's more container (the page-level panel/sheet).
  final VoidCallback? onMore;

  /// The room left where the strip's trailing verbs end: the floating chat
  /// drawer (方案B) reserves the picture's end edge, and the strip keeps out
  /// from under it.
  final double endInset;

  @override
  ConsumerState<_PlayerTopBar> createState() => _PlayerTopBarState();
}

/// The strip above the picture in the TV room: who is streaming and whether
/// it is live, plus the verbs that follow the picture there. Nothing here
/// changes what is playing — the transport, the stream's quality and the
/// picture's fit all live on the bar below, where a viewer reaching for "it
/// looks wrong" already is. The right half is the cluster of *how the picture
/// is being shown*: recording, the small window and the cast target all move
/// or copy the stream rather than choosing it, and each has a state worth
/// seeing at a glance — so a running capture breathes up here beside them.
/// The far end carries the room's own menu, so the actions the page header
/// offers do not vanish; under the narrow tier a running take's duration moves
/// under that menu, which keeps the title readable. The other immersive shapes
/// draw the floating capsule and the tool cluster instead of this strip (the
/// redesign's gcap/tcluster), and the inline room uses the cluster alone.
final class _PlayerTopBarState extends ConsumerState<_PlayerTopBar> {
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final detail = widget.room.room;
    final audience = detail?.audience.onlineViewers ?? detail?.audience.popularity ?? detail?.audience.totalViewers;
    final replay = detail?.broadcast.isRecord ?? false;
    final tv = PlayerBarTier.tvOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // The same floor the control bar uses for its medium tier: below it a
        // strip has room for status, not for three more verbs.
        final narrow = constraints.maxWidth < 460;
        final cluster = _PresentationCluster(room: widget.room, onWake: widget.onWake, narrow: narrow);
        final onMore = widget.onMore;
        final menuPill = onMore == null
            ? const SizedBox.shrink()
            : PlayerGlassPill(
                child: PlayerBarButton(
                  icon: DsIcons.ellipsis,
                  label: t.common.more,
                  onPressed: () {
                    widget.onWake();
                    onMore();
                  },
                ),
              );
        // A narrow strip keeps only PiP; a running take moves under the
        // More pill, where its duration does not crowd the picture verbs.
        final menuColumn = narrow
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: DsSpace.s4,
                children: [
                  menuPill,
                  _NarrowRecordingUnderMenu(room: widget.room),
                ],
              )
            : menuPill;
        final audioPill = PlayerGlassPill(
          child: PlayerBarButton(
            icon: widget.room.audioOnly ? DsIcons.video : DsIcons.headphones,
            label: widget.room.audioOnly ? t.player.restoreVideo : t.player.audioOnlyMode,
            selected: widget.room.audioOnly,
            onPressed: () {
              widget.onWake();
              unawaited(ref.read(roomProvider.notifier).setAudioOnly(value: !widget.room.audioOnly));
            },
          ),
        );
        return Container(
          padding: EdgeInsets.fromLTRB(DsSpace.s8, DsSpace.s8, widget.endInset, DsSpace.s12),
          decoration: BoxDecoration(gradient: OnVideoColors.shade(edge: VerticalDirection.up)),
          child: Row(
            spacing: tv ? DsSpace.s12 : DsSpace.s8,
            children: [
              // The TV room's way back: the page's own app bar is gone in the
              // room's full-bleed layout, so the strip carries the arrow.
              PlayerGlassPill(
                child: PlayerBarButton(icon: DsIcons.chevronLeft, label: t.common.close, onPressed: widget.onLeave),
              ),
              // The strip's left is the anchor's identity and the follow verb —
              // a fullscreen room's only follow surface, its column folded away.
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _AnchorFollowChip(room: widget.room, onWake: widget.onWake, dense: narrow),
                ),
              ),
              if (replay)
                PlayerGlassPill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s3),
                    child: Text(
                      t.favorites.statusReplay,
                      style: theme.typography.caption.copyWith(color: _onVideo, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              // The audience pill is a broadcast's number: a replay names
              // itself instead, and its figures stay in the room card and
              // the details panel.
              if (audience != null && !replay && constraints.maxWidth >= 480)
                PlayerGlassPill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: DsSpace.s3,
                      children: [
                        DsIcon(DsIcons.eye, size: theme.sizes.iconXs, color: _onVideoSubtle),
                        Text(
                          AudienceFormat.format(audience),
                          style: theme.typography.numeric(theme.typography.caption.copyWith(color: _onVideo)),
                        ),
                      ],
                    ),
                  ),
                ),
              // The room switcher sits with the picture verbs on a wide strip;
              // a narrow one keeps the menu and PiP only.
              if (!narrow && widget.room.room != null)
                PlayerGlassPill(
                  child: PlayerBarButton(
                    icon: DsIcons.arrowLeftRight,
                    label: t.room.switchRoom,
                    onPressed: () {
                      widget.onWake();
                      unawaited(openRoomSwitcher(context, ref, current: widget.room.room!));
                    },
                  ),
                ),
              if (!narrow) audioPill,
              cluster,
              menuColumn,
            ],
          ),
        );
      },
    );
  }
}

/// The anchor's identity and the follow verb over the picture's top-left: a
/// glass pill the control bar's own show/hide carries, so a room whose column
/// is folded away — fullscreen above all — still offers follow and unfollow.
/// The name opens the details where the strip stands in for the room card.
final class _AnchorFollowChip extends ConsumerWidget {
  const _AnchorFollowChip({required this.room, required this.onWake, this.dense = false});

  final RoomState room;

  /// Resets the bar's auto-hide timer after a press.
  final VoidCallback onWake;
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final detail = room.room;
    if (detail == null) return const SizedBox.shrink();
    final anchor = (detail.anchor?.name ?? '').trim();
    final name = anchor.isEmpty ? detail.content.title : anchor;
    final avatar = (detail.anchor?.avatarUrl ?? detail.content.coverUrl).trim();
    final key = detail.ref.identityKey;
    final followed = ref.watch(
      followsProvider.select((follows) => follows.rooms.any((room) => room.ref.identityKey == key)),
    );
    final tv = PlayerBarTier.tvOf(context);
    return PlayerGlassPill(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s3, DsSpace.s4, DsSpace.s3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s6,
          children: [
            DsPressable(
              semanticLabel: t.room.detailsHint,
              onPressed: () {
                onWake();
                unawaited(showRoomDetails(context));
              },
              builder: (context, states, _) {
                final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s4, vertical: DsSpace.s3),
                  decoration: DsBoxDecoration(
                    color: lit ? _onVideoHover : null,
                    borderRadius: BorderRadius.circular(DsRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s6,
                    children: [
                      DsAvatar(
                        initials: avatarInitials(name),
                        image: avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
                        size: tv ? DsSize.md : DsSize.sm,
                        semanticLabel: name,
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: tv
                              ? 220
                              : dense
                              ? 96
                              : 140,
                        ),
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: (tv ? theme.typography.title : theme.typography.bodyStrong).copyWith(color: _onVideo),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            DsPressable(
              semanticLabel: followed ? t.room.unfollow : t.room.follow,
              onPressed: () {
                onWake();
                unawaited(toggleRoomFollow(context, ref));
              },
              builder: (context, states, _) {
                final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                const ink = OnVideoColors.foreground;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s4),
                  decoration: BoxDecoration(
                    // The shared follow language: an open invitation wears
                    // the accent with the heart-plus; a kept one steps back
                    // onto the glass, a hairline holding its shape on a
                    // bright frame.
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
                      DsIcon(followed ? DsIcons.heart : DsIcons.heartPlus, size: theme.sizes.iconXs, color: ink),
                      if (!dense)
                        Text(
                          followed ? t.room.unfollow : t.room.follow,
                          style: theme.typography.caption.copyWith(color: ink, fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// The picture's own tool cluster, floating at its top-right corner: the
/// session verbs — the small window, the recorder and the room's more
/// container — in one glass pill (the redesign's tcluster). The frame copy
/// lives on the picture's right edge above the lock now, so a viewer reaching
/// for one adjustment finds both there. A wide
/// picture draws icons; a narrow one (under 460 px, the strip's own narrow
/// measure) switches to text chips and drops the small window, which has no
/// room for a fourth word. The verbs ride the bars' auto-hide with everything
/// else, and a running capture turns its chip the recorder's red.
final class _TopToolCluster extends ConsumerWidget {
  const _TopToolCluster({required this.room, required this.onWake, this.onMore, this.narrow = false});

  final RoomState room;

  /// Resets the bars' auto-hide timer after a press.
  final VoidCallback onWake;

  /// Opens the room's more container (the page-level panel/sheet); null
  /// leaves the more chip off.
  final VoidCallback? onMore;

  /// Whether the stage is under 460 px wide. The cluster is laid out in the
  /// top band's row, which hands it no width of its own, so the band reads the
  /// stage and says.
  final bool narrow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final tv = PlayerBarTier.tvOf(context);
    final task = roomRecordingTaskOf(ref.watch(recordingTasksProvider).tasks, room.room);
    final recording = task?.state == RecordingTaskState.recording;
    final presentation = ref.watch(roomPresentationProvider);
    final pipInWindow = presentation == PresentationMode.pip;
    final pipAvailable = room.handle != null && ref.read(roomPresentationProvider.notifier).pipAvailable;
    final danger = colors.danger.text;
    {
      final compact = narrow;
      final side = tv ? theme.sizes.lg : theme.sizes.sm;

      Widget chip({
        required String label,
        required VoidCallback? onPressed,
        required DsIconData icon,
        bool alert = false,
        bool selected = false,
      }) {
        final corners = theme.radii.controlCorners(null, side);
        final child = DsIcon(
          icon,
          size: tv ? theme.sizes.iconLg : theme.sizes.iconSm,
          color: alert
              ? danger
              : selected
              ? _onVideo
              : _onVideoMuted,
        );
        final pressable = DsPressable(
          semanticLabel: label,
          onPressed: onPressed == null
              ? null
              : () {
                  onWake();
                  onPressed();
                },
          builder: (context, states, _) {
            final focused = states.contains(WidgetState.focused);
            final hot = states.contains(WidgetState.hovered) || focused;
            return Container(
              height: side,
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6),
              alignment: Alignment.center,
              decoration: DsBoxDecoration(color: hot ? _onVideoHover : null, borderRadius: corners),
              foregroundDecoration: tv && focused
                  ? BoxDecoration(
                      border: Border.all(color: OnVideoColors.foreground, width: 2),
                      borderRadius: corners,
                    )
                  : null,
              child: child,
            );
          },
        );
        return DsTooltip(message: label, child: pressable);
      }

      return PlayerGlassPill(
        // The session verbs' glass rounds like the chips it holds, not
        // the capsule: a slight corner on the cluster's own tier.
        radius: theme.radii.control(side),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s4,
          children: [
            if (room.room != null)
              chip(
                icon: DsIcons.arrowLeftRight,
                label: context.t.room.switchRoom,
                onPressed: () => unawaited(openRoomSwitcher(context, ref, current: room.room!)),
              ),
            if (pipAvailable)
              chip(
                icon: pipInWindow ? DsIcons.pictureInPicture2 : DsIcons.pictureInPicture,
                label: pipInWindow ? context.t.player.pipOff : context.t.player.pipOn,
                selected: pipInWindow,
                onPressed: () => unawaited(toggleRoomPip(context, ref)),
              ),
            if (recording)
              RecordingIndicator(
                startedAt: task?.startedAt,
                showTimer: !compact,
                label: context.t.room.stopRecording,
                onStop: () => unawaited(toggleRoomRecording(context, ref)),
              )
            else
              chip(
                icon: DsIcons.disc,
                label: context.t.room.record,
                onPressed: () => unawaited(toggleRoomRecording(context, ref)),
              ),
            if (onMore != null) chip(icon: DsIcons.ellipsis, label: context.t.common.more, onPressed: onMore),
          ],
        ),
      );
    }
  }
}

/// A band that moves the window from a press-and-move — and from nothing else.
///
/// The shell's own [WindowDragArea] also takes a double press for the
/// maximize, and a single tap inside a double-tap area waits that press out
/// before it lands. The identity capsule is a row of buttons — the way out,
/// the follow, the facts' door — and none of them can answer a beat late, so
/// the band over the picture takes the pan alone.
final class _WindowDragBand extends ConsumerWidget {
  const _WindowDragBand({required this.child});

  /// The band's content.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final host = ref.watch(desktopWindowHostProvider);
    return GestureDetector(behavior: HitTestBehavior.opaque, onPanStart: (_) => host.startDragging(), child: child);
  }
}

/// The duration of a narrow strip's running take, under its More pill.
///
/// The take no longer says its byte count on the picture; the time is enough
/// to know it is still moving, and a press still stops it.
final class _NarrowRecordingUnderMenu extends ConsumerWidget {
  const _NarrowRecordingUnderMenu({required this.room});

  final RoomState room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final task = roomRecordingTaskOf(ref.watch(recordingTasksProvider).tasks, room.room);
    if (task?.state != RecordingTaskState.recording) return const SizedBox.shrink();
    return PlayerGlassPill(
      child: RecordingIndicator(
        startedAt: task!.startedAt,
        label: context.t.room.stopRecording,
        onStop: () => unawaited(toggleRoomRecording(context, ref)),
      ),
    );
  }
}

/// The immersive shapes' identity capsule: the room title over the anchor and
/// location, with follow and an expandable facts row in one glass card.
final class _ImmersiveCapsule extends ConsumerStatefulWidget {
  const _ImmersiveCapsule({
    required this.room,
    required this.onWake,
    required this.onBack,
    this.showBack = true,
    this.dense = false,
  });

  final RoomState room;

  /// Resets the bars' auto-hide timer after a press.
  final VoidCallback onWake;

  /// The capsule's back arrow: the way out of the shape it rides (the page's
  /// own leave — the portrait full screen unwinds first, then the room).
  final VoidCallback onBack;

  /// Whether the back arrow leads the capsule. The window fullscreen leaves
  /// it off: the caption strip above already carries the way out, and a
  /// second one two lines down read as two doors to two places.
  final bool showBack;

  /// The dense form for a stage too narrow for the full capsule beside the
  /// tool cluster (see [roomCapsulePlan]): the follow verb keeps its glyph
  /// alone and the facts' chevron is off — the details and the share are rows
  /// of the more container — which hands the name the width they took.
  final bool dense;

  @override
  ConsumerState<_ImmersiveCapsule> createState() => _ImmersiveCapsuleState();
}

final class _ImmersiveCapsuleState extends ConsumerState<_ImmersiveCapsule> {
  /// The identity half: the room title over the anchor and location, so a
  /// streamer's nickname cannot be mistaken for the title of what is playing.
  Widget _capsuleIdentity({
    required String title,
    required String anchor,
    required String avatar,
    required String where,
  }) {
    final theme = DsTheme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s6,
      children: [
        DsAvatar(
          initials: avatarInitials(anchor.isEmpty ? title : anchor),
          image: avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
          size: DsSize.sm,
          semanticLabel: anchor.isEmpty ? title : anchor,
        ),
        // The one part that yields: the capsule is laid out in the top band's
        // row beside the tool cluster, and a name longer than its share is cut
        // here rather than pushed under the cluster.
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.bodyStrong.copyWith(color: _onVideo),
              ),
              if (where.isNotEmpty)
                Text(
                  where,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: OnVideoColors.inkSubtle),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final detail = widget.room.room;
    if (detail == null) return const SizedBox.shrink();
    final anchor = (detail.anchor?.name ?? '').trim();
    final roomTitle = detail.content.title.trim();
    final title = roomTitle.isEmpty ? anchor : roomTitle;
    final avatar = (detail.anchor?.avatarUrl ?? detail.content.coverUrl).trim();
    final area = (detail.area?.areaName ?? '').trim();
    final site = ref.watch(sitesProvider).all.where((site) => site.manifest.id == detail.ref.platform).firstOrNull;
    final platform = site == null ? detail.ref.platform : localizedSiteName(site);
    final where = [if (anchor.isNotEmpty && anchor != title) anchor, platform, if (area.isNotEmpty) area].join(' · ');
    final key = detail.ref.identityKey;
    final followed = ref.watch(
      followsProvider.select((follows) => follows.rooms.any((room) => room.ref.identityKey == key)),
    );
    // A fixed ceiling keeps a long title from stretching the pill across a
    // wide stage; a narrow stage's ceiling is lower still, and is the top
    // band's to set (it lays this capsule and the tool cluster in one row).
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: PlayerGlassPill(
        // A moderate corner, not the capsule: the unfolded facts row runs
        // wide under it, and the pill's own arc used to cut its first and
        // last words.
        radius: 10,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s3, DsSpace.s4, DsSpace.s3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s6,
                children: [
                  // The back arrow leads the capsule (the reference's own):
                  // the immersive shapes and the portrait full screen have no
                  // other way back — the exit chip is gone, the strip is gone.
                  // The window fullscreen keeps none: its caption above is
                  // the door.
                  if (widget.showBack)
                    DsPressable(
                      semanticLabel: t.common.back,
                      onPressed: () {
                        widget.onWake();
                        widget.onBack();
                      },
                      builder: (context, states, _) {
                        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                        return Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: DsBoxDecoration(
                            color: lit ? _onVideoHover : null,
                            borderRadius: BorderRadius.circular(DsRadii.pill),
                          ),
                          child: const DsIcon(DsIcons.arrowLeft, size: 16, color: _onVideo),
                        );
                      },
                    ),
                  // The identity half is a label, not a door: no tap, no
                  // details sheet — the anchor's facts stay where they are.
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s4, vertical: DsSpace.s3),
                      child: _capsuleIdentity(title: title, anchor: anchor, avatar: avatar, where: where),
                    ),
                  ),
                  // The follow verb rides the capsule: in the immersive shapes
                  // it is the only follow surface, the column being gone.
                  DsPressable(
                    semanticLabel: followed ? t.room.unfollow : t.room.follow,
                    onPressed: () {
                      widget.onWake();
                      unawaited(toggleRoomFollow(context, ref));
                    },
                    builder: (context, states, _) {
                      final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                      const ink = OnVideoColors.foreground;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s4),
                        decoration: BoxDecoration(
                          // The shared follow language: accent and the
                          // heart-plus for the invitation, glass and a
                          // hairline once kept.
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
                            DsIcon(followed ? DsIcons.heart : DsIcons.heartPlus, size: theme.sizes.iconXs, color: ink),
                            if (!widget.dense)
                              Text(
                                followed ? t.room.unfollow : t.room.follow,
                                style: theme.typography.caption.copyWith(color: ink, fontWeight: FontWeight.w600),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                  // The facts' door: one press opens the room's details
                  // sheet outright — the viewer asked for the room, not for
                  // a second layer to read first.
                  if (!widget.dense)
                    DsPressable(
                      semanticLabel: t.room.detailsHint,
                      onPressed: () {
                        widget.onWake();
                        unawaited(showRoomDetails(context));
                      },
                      builder: (context, states, _) {
                        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                        return Container(
                          width: theme.sizes.sm,
                          height: theme.sizes.sm,
                          alignment: Alignment.center,
                          decoration: DsBoxDecoration(
                            color: lit ? _onVideoHover : null,
                            borderRadius: theme.radii.controlCorners(null, theme.sizes.sm),
                          ),
                          child: const DsIcon(DsIcons.info, size: 14, color: _onVideoMuted),
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
