part of 'player_surface.dart';

/// The inline room's caption, the picture's top-left: the room's title over
/// its figures (viewers, watched). The identity lives in the page's own bar —
/// this strip is the content's, so a folded chat column still leaves the
/// room nameable. It follows the bars' auto-hide: mouse away, it goes with
/// them; a tap opens the room's details. The stream's own catalogues (the
/// quality, the line, the picture's fit) live on the bar below the picture,
/// beside the transport — see the control bar's own doc in player_surface.
final class _RoomTitleCaption extends ConsumerWidget {
  const _RoomTitleCaption();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final detail = ref.watch(roomProvider.select((room) => room.room));
    if (detail == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
      child: PlayerGlassPill(
        child: DsPressable(
          // No label: the title text is the caption's whole point and merges
          // into the press (the identity bar's rule about card labels).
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
/// in the viewer's own type, the live state and the audience beside it, the
/// flying danmaku's switch and the session verbs on the far end.
///
/// The stream's own choices — quality, line, the picture's fit — live in the
/// bottom bar beside the transport (see _ControlBar): they change what is
/// playing rather than who is playing, and the bar is where a viewer asking
/// "why is this blurry" already is. No picker hangs off this strip.
final class _PlayerTopBar extends ConsumerStatefulWidget {
  const _PlayerTopBar({
    required this.room,
    required this.onLeave,
    required this.onWake,
    this.onMore,
    this.endInset = DsSpace.s12,
    this.locked = false,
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

  /// Whether the controls are locked. The strip stays readable while locked,
  /// but a running take's stop is not on offer there — the picture's own
  /// pill is the mark, and the verb is back the moment the lock is off.
  final bool locked;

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
        final cluster = _PresentationCluster(
          room: widget.room,
          onWake: widget.onWake,
          narrow: narrow,
          locked: widget.locked,
        );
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
                  _NarrowRecordingUnderMenu(room: widget.room, locked: widget.locked),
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
              // room's full-bleed layout, so the strip carries the arrow —
              // named "back" like every other exit control with this glyph
              // (the immersive capsule, the top pill, the app bars), since
              // on this surface the spoken name is the only channel.
              PlayerGlassPill(
                child: PlayerBarButton(icon: DsIcons.chevronLeft, label: t.common.back, onPressed: widget.onLeave),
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
            // The identity side yields before the strip does: a slot too
            // narrow for the whole chip squeezes the name (its cap is a
            // ceiling, not a floor, and the text already ellipsizes) instead
            // of painting stripes — the room cards' Flexible rule.
            Flexible(
              child: DsPressable(
                // No label here: a label makes DsPressable exclude the whole
                // subtree (the identity bar's rule), and the anchor name this
                // chip shows is the very thing a screen reader should say.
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
                          // The name text beside the avatar speaks the name; a
                          // label here would read the same word twice
                          // (room_user_card's rule).
                        ),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            // The dense tier folds the name on the TV band
                            // exactly as it does off it: the tv ceiling alone
                            // would keep the wide name on a strip that has no
                            // room for it.
                            maxWidth: dense
                                ? 96
                                : tv
                                ? 220
                                : 140,
                          ),
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: (tv ? theme.typography.title : theme.typography.bodyStrong).copyWith(
                              color: _onVideo,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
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
                    // a faint white wash with the heart-plus; a kept one steps
                    // back
                    // onto the glass, a hairline holding its shape on a
                    // bright frame.
                    color: followed ? OnVideoColors.inkHover : OnVideoColors.foreground.withValues(alpha: 0.24),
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
/// for one adjustment finds both there. The cluster draws icons at every
/// width (the [narrow] measure only gates the capture timer's digits); the
/// small window stays whenever the platform offers one. The verbs ride the
/// bars' auto-hide with everything else, and a running capture turns its
/// chip the recorder's red.
final class _TopToolCluster extends ConsumerWidget {
  const _TopToolCluster({
    required this.room,
    required this.onWake,
    this.onMore,
    this.narrow = false,
    this.locked = false,
  });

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

  /// Whether the controls are locked: a running take keeps its mark here,
  /// and its stop waits for the unlock.
  final bool locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final tv = PlayerBarTier.tvOf(context);
    final task = roomRecordingTaskOf(ref.watch(recordingTasksProvider).tasks, room.room);
    final recording = task?.state == RecordingTaskState.recording;
    // A take that is queued or finishing is not "nothing running": the word
    // the recorder centre shows travels here too, and a joining take takes
    // the press away — starting again now would answer a question the
    // viewer did not ask (the mini window's same rule, so no form of the
    // chrome invites a second take mid-join).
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
    final presentation = ref.watch(roomPresentationProvider);
    final pipInWindow = presentation == PresentationMode.pip;
    final pipAvailable = room.handle != null && ref.read(roomPresentationProvider.notifier).pipAvailable();
    final danger = colors.danger.text;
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
      // The pressable already speaks its own label; the tip is for the
      // pointer, not a second thing to hear.
      return DsTooltip(excludeFromSemantics: true, message: label, child: pressable);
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
              showTimer: !narrow,
              label: context.t.room.stopRecording,
              // Locked, the mark is all this chip is: the stop lives behind
              // the unlock, the same word the picture's own pill keeps.
              onStop: locked ? null : () => unawaited(toggleRoomRecording(context, ref)),
            )
          else if (pendingWord != null)
            RecordingIndicator(
              startedAt: null,
              showTimer: !narrow,
              word: pendingWord,
              label: context.t.room.record,
              // A take mid-join has nothing to press (the mini window's
              // rule): no stop verb is passed, so the word alone shows.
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
/// to know it is still moving, and a press still stops it — unless the
/// controls are locked, when it is a mark like the picture's own pill.
final class _NarrowRecordingUnderMenu extends ConsumerWidget {
  const _NarrowRecordingUnderMenu({required this.room, this.locked = false});

  final RoomState room;

  /// Whether the controls are locked: the stop waits for the unlock.
  final bool locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final task = roomRecordingTaskOf(ref.watch(recordingTasksProvider).tasks, room.room);
    if (task?.state != RecordingTaskState.recording) return const SizedBox.shrink();
    return PlayerGlassPill(
      child: RecordingIndicator(
        startedAt: task!.startedAt,
        label: context.t.room.stopRecording,
        onStop: locked ? null : () => unawaited(toggleRoomRecording(context, ref)),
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
          // The title text beside the avatar speaks for itself; the anchor
          // name only rides the label when it is a different word.
          semanticLabel: anchor.isEmpty || anchor == title ? null : anchor,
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
                    DsTooltip(
                      message: t.common.back,
                      excludeFromSemantics: true,
                      child: DsPressable(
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
                  // Dense folds the word away, and the fold is where the
                  // pointer needs the tip.
                  DsTooltip(
                    message: followed ? t.room.unfollow : t.room.follow,
                    excludeFromSemantics: true,
                    child: DsPressable(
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
                            // The shared follow language: a faint white wash
                            // and the heart-plus for the invitation, glass and
                            // a hairline once kept.
                            color: followed ? OnVideoColors.inkHover : OnVideoColors.foreground.withValues(alpha: 0.24),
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
                                color: ink,
                              ),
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
                  ),
                  // The facts' door: one press opens the room's details
                  // sheet outright — the viewer asked for the room, not for
                  // a second layer to read first.
                  if (!widget.dense)
                    DsTooltip(
                      message: t.room.detailsHint,
                      excludeFromSemantics: true,
                      child: DsPressable(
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
