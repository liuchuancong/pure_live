part of '../page/multiview_page.dart';

/// The wall's glass reads its roles from the one palette every over-video
/// surface shares ([OnVideoColors]) — the same backing the hover fade on the
/// pane uses, so an island and the gradient above it never disagree.

/// One pane's place in the wall: the slot index, room identity key (null while
/// empty), resolved room metadata, display title, and short platform name.
typedef _Slot = ({int index, String? key, LiveRoom? room, String title, String platform});

/// The multiview grid/focus wall supporting 1–9 panes, adaptive auto-packing,
/// drag-and-drop placement & swap, and an onboarding banner when empty.
final class _MultiviewWall extends ConsumerWidget {
  const _MultiviewWall({
    required this.wall,
    required this.slots,
    required this.playback,
    required this.liveFollowCount,
    required this.swapSource,
    required this.pickingSlot,
    required this.immersive,
    required this.onPickSlot,
    required this.onSelectSlot,
    required this.onPauseSlot,
    required this.onOpenSlot,
    required this.onRetrySlot,
    required this.onClearSlot,
    required this.onSwapStart,
    required this.onSwapTap,
    required this.onSwapDrop,
    required this.onDropRoom,
    required this.onFillLiveFollows,
    required this.onOpenPicker,
  });

  final MultiviewState wall;
  final List<_Slot> slots;
  final MultiviewPlaybackShell playback;
  final int liveFollowCount;
  final int? swapSource;
  final int? pickingSlot;
  final bool immersive;
  final ValueChanged<int> onPickSlot;
  final ValueChanged<int> onSelectSlot;
  final ValueChanged<int> onPauseSlot;
  final void Function(String? key, LiveRoom? room) onOpenSlot;
  final ValueChanged<int> onRetrySlot;
  final ValueChanged<int> onClearSlot;
  final ValueChanged<int> onSwapStart;
  final ValueChanged<int> onSwapTap;
  final void Function(int from, int to) onSwapDrop;
  final void Function(int slot, LiveRoom room) onDropRoom;
  final VoidCallback onFillLiveFollows;
  final VoidCallback onOpenPicker;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeSlots = [
      for (final slot in slots)
        if (slot.key != null) slot,
    ];
    final horizontalInset = immersive ? DsSpace.s6 : PageLayoutScope.insetOf(context);
    // The shell gives this page no bottom safe area (it is not a tab page), so
    // the wall keeps the gesture bar clear of the last row's badges itself.
    final bottomInset = (immersive ? DsSpace.s6 : DsSpace.s16) + MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalInset, DsSpace.s4, horizontalInset, bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          if (!immersive && activeSlots.isEmpty && !wall.layout.isAuto && liveFollowCount > 0)
            _QuickFillBanner(
              liveFollowCount: liveFollowCount,
              onFillLiveFollows: onFillLiveFollows,
              onOpenPicker: onOpenPicker,
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final layoutFacts = PlaybackLayout.fromFacts(
                  facts: AdaptiveLayoutScope.of(context),
                  device: ref.watch(adaptiveDeviceProvider),
                  containerSize: constraints.biggest,
                  barWidth: constraints.maxWidth,
                );
                final gap = layoutFacts.containerSize.width < 560 ? DsSpace.s4 : DsSpace.s8;
                final wide = (layoutFacts.facts?.area.orientation ?? Orientation.landscape) == Orientation.landscape;

                if (wall.layout.isAuto) {
                  return _buildAutoWall(activeSlots, gap, layoutFacts, wide: wide);
                }
                if (wall.layout.isFocus) {
                  return _buildFocusWall(slots, gap, layoutFacts);
                }
                final (columns, rows) = _gridOf(wall.layout, wide: wide);
                return _buildGrid(
                  indices: [for (var i = 0; i < slots.length; i++) i],
                  columns: columns,
                  rows: rows,
                  gap: gap,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAutoWall(List<_Slot> activeSlots, double gap, PlaybackLayout layoutFacts, {required bool wide}) {
    if (activeSlots.isEmpty) {
      return _EmptyAutoWallHero(
        liveFollowCount: liveFollowCount,
        onFillLiveFollows: onFillLiveFollows,
        onOpenPicker: onOpenPicker,
      );
    }
    final count = activeSlots.length;
    if (count == 1) {
      return _pane(activeSlots.first.index);
    }
    if (count == 3) {
      final largeAt = _largeSlot(activeSlots);
      final others = [
        for (final s in activeSlots)
          if (s.index != largeAt) s.index,
      ];
      final large = Expanded(flex: 2, child: _pane(largeAt));
      final rail = Expanded(
        child: wide
            ? Column(
                spacing: gap,
                children: [for (final at in others) Expanded(child: _pane(at))],
              )
            : Row(
                spacing: gap,
                children: [for (final at in others) Expanded(child: _pane(at))],
              ),
      );
      return wide ? Row(spacing: gap, children: [large, rail]) : Column(spacing: gap, children: [large, rail]);
    }
    final (columns, rows) = switch (count) {
      2 => wide ? (2, 1) : (1, 2),
      <= 4 => (2, 2),
      <= 6 => wide ? (3, 2) : (2, 3),
      _ => (3, 3),
    };
    final visibleIndices = [
      for (final s in activeSlots) s.index,
      // Fill trailing empty cells only up to the neat rectangle when slots remain.
      for (final s in slots)
        if (s.key == null) s.index,
    ].take(columns * rows).toList();
    return _buildGrid(indices: visibleIndices, columns: columns, rows: rows, gap: gap);
  }

  Widget _buildFocusWall(List<_Slot> list, double gap, PlaybackLayout layoutFacts) {
    final largeAt = _largeSlot(list);
    final smalls = [
      for (final slot in list)
        if (slot.index != largeAt) slot.index,
    ];
    final side = _focusSideRail(layoutFacts, gap, railCount: smalls.length);
    final large = Expanded(flex: smalls.length >= 5 ? 4 : 3, child: _pane(largeAt));
    final rail = Expanded(
      child: side
          ? Column(
              spacing: gap,
              children: [for (final at in smalls) Expanded(child: _pane(at))],
            )
          : Row(
              spacing: gap,
              children: [for (final at in smalls) Expanded(child: _pane(at))],
            ),
    );
    return side ? Row(spacing: gap, children: [large, rail]) : Column(spacing: gap, children: [large, rail]);
  }

  Widget _buildGrid({required List<int> indices, required int columns, required int rows, required double gap}) {
    return Column(
      spacing: gap,
      children: [
        for (var row = 0; row < rows; row++)
          Expanded(
            child: Row(
              spacing: gap,
              children: [
                for (var column = 0; column < columns; column++)
                  if (row * columns + column < indices.length)
                    Expanded(child: _pane(indices[row * columns + column]))
                  else
                    const Expanded(child: SizedBox.shrink()),
              ],
            ),
          ),
      ],
    );
  }

  int _largeSlot(List<_Slot> candidates) {
    final selected = playback.selected;
    if (selected != null && candidates.any((s) => s.index == selected && s.key != null)) {
      return selected;
    }
    for (final slot in candidates) {
      if (slot.key != null) return slot.index;
    }
    return candidates.first.index;
  }

  static bool _focusSideRail(PlaybackLayout layout, double gap, {required int railCount}) {
    final width = layout.containerSize.width;
    final height = layout.availableHeight;
    if (!width.isFinite || !height.isFinite || railCount <= 0) return true;
    final belowByWidth = (width - gap * (railCount - 1)) / railCount;
    final belowByHeight = ((height - gap) * 16 / 9 - gap * (railCount - 1)) / (railCount + 1);
    final below = math.max(0, math.min(belowByWidth, belowByHeight));
    final belowLarge = below * railCount + gap * (railCount - 1);

    final besideByWidth = ((width - gap) * 9 / 16 - gap * (railCount - 1)) / (railCount + 1);
    final besideByHeight = (height - gap * (railCount - 1)) / railCount;
    final beside = math.max(0, math.min(besideByWidth, besideByHeight));
    final besideLarge = (beside * railCount + gap * (railCount - 1)) * 16 / 9;
    return besideLarge > belowLarge;
  }

  static (int, int) _gridOf(MultiviewLayout layout, {required bool wide}) => switch (layout) {
    MultiviewLayout.single => (1, 1),
    MultiviewLayout.dual => wide ? (2, 1) : (1, 2),
    MultiviewLayout.quad || MultiviewLayout.focus => (2, 2),
    MultiviewLayout.six || MultiviewLayout.focusSix => wide ? (3, 2) : (2, 3),
    MultiviewLayout.nine || MultiviewLayout.auto => (3, 3),
    MultiviewLayout.strip => wide ? (4, 1) : (1, 4),
  };

  Widget _pane(int at) {
    final slot = slots[at];
    return _PaneTile(
      slot: slot,
      selected: playback.selected == slot.index,
      swapSource: swapSource,
      picking: pickingSlot == slot.index,
      onPick: () => onPickSlot(slot.index),
      onSelect: () => onSelectSlot(slot.index),
      onPause: () => onPauseSlot(slot.index),
      onOpen: () => onOpenSlot(slot.key, slot.room),
      onRetry: () => onRetrySlot(slot.index),
      onClear: () => onClearSlot(slot.index),
      onSwapStart: () => onSwapStart(slot.index),
      onSwapWith: () => onSwapTap(slot.index),
      onSwapDrop: (from) => onSwapDrop(from, slot.index),
      onDropRoom: (room) => onDropRoom(slot.index, room),
    );
  }
}

/// Slim banner shown above an empty fixed-layout wall when followed streamers
/// are live, enabling one-click filling of the entire wall.
final class _QuickFillBanner extends StatelessWidget {
  const _QuickFillBanner({required this.liveFollowCount, required this.onFillLiveFollows, required this.onOpenPicker});

  final int liveFollowCount;
  final VoidCallback onFillLiveFollows;
  final VoidCallback onOpenPicker;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(theme.radii.card),
        border: Border.all(color: colors.border),
      ),
      child: Wrap(
        spacing: DsSpace.s12,
        runSpacing: DsSpace.s8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s8,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: colors.success.signal, shape: BoxShape.circle),
              ),
              Text(
                t.multiview.liveFollowsCount(count: liveFollowCount),
                style: theme.typography.caption.copyWith(color: colors.text, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s8,
            children: [
              DsButton(
                variant: DsButtonVariant.primary,
                size: DsSize.xs,
                leading: const DsIcon(DsIcons.sparkles, size: 13),
                onPressed: onFillLiveFollows,
                child: Text(t.multiview.pickerFillLiveFollows),
              ),
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.xs,
                leading: const DsIcon(DsIcons.plus, size: 13),
                onPressed: onOpenPicker,
                child: Text(t.multiview.pickerPanelTitle),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Centered onboarding hero card shown when the `auto` layout has zero rooms.
final class _EmptyAutoWallHero extends StatelessWidget {
  const _EmptyAutoWallHero({
    required this.liveFollowCount,
    required this.onFillLiveFollows,
    required this.onOpenPicker,
  });

  final int liveFollowCount;
  final VoidCallback onFillLiveFollows;
  final VoidCallback onOpenPicker;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Container(
          padding: const EdgeInsets.all(DsSpace.s24),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s12,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: colors.accentTint, shape: BoxShape.circle),
                child: Center(child: DsIcon(DsIcons.layoutGrid, size: 24, color: colors.accent)),
              ),
              Text(
                t.multiview.emptyWallTitle,
                style: theme.typography.heading.copyWith(color: colors.text),
                textAlign: TextAlign.center,
              ),
              Text(
                t.multiview.emptyWallSubtitle,
                style: theme.typography.caption.copyWith(color: colors.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: DsSpace.s4),
              Wrap(
                spacing: DsSpace.s8,
                runSpacing: DsSpace.s8,
                alignment: WrapAlignment.center,
                children: [
                  if (liveFollowCount > 0)
                    DsButton(
                      variant: DsButtonVariant.primary,
                      size: DsSize.sm,
                      leading: const DsIcon(DsIcons.sparkles, size: 14),
                      onPressed: onFillLiveFollows,
                      child: Text(t.multiview.pickerFillLiveFollows),
                    ),
                  DsButton(
                    variant: liveFollowCount > 0 ? DsButtonVariant.secondary : DsButtonVariant.primary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.plus, size: 14),
                    onPressed: onOpenPicker,
                    child: Text(t.multiview.addRoom),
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

/// One pane of the wall: edge-to-edge video stage, drag-and-drop room drop &
/// slot swap, cinema-clean resting look with subtle bottom tag and hover/focus
/// top glass island.
final class _PaneTile extends ConsumerWidget {
  const _PaneTile({
    required this.slot,
    required this.selected,
    required this.swapSource,
    required this.picking,
    required this.onPick,
    required this.onSelect,
    required this.onPause,
    required this.onOpen,
    required this.onRetry,
    required this.onClear,
    required this.onSwapStart,
    required this.onSwapWith,
    required this.onSwapDrop,
    required this.onDropRoom,
  });

  final _Slot slot;
  final bool selected;
  final int? swapSource;
  final bool picking;
  final VoidCallback onPick;
  final VoidCallback onSelect;
  final VoidCallback onPause;
  final VoidCallback onOpen;
  final VoidCallback onRetry;
  final VoidCallback onClear;
  final VoidCallback onSwapStart;
  final VoidCallback onSwapWith;
  final ValueChanged<int> onSwapDrop;
  final ValueChanged<LiveRoom> onDropRoom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final fit = ref.watch(playbackSettingsProvider.select((settings) => settings.fit));
    final assigned = slot.key != null;
    final pane = assigned ? ref.watch(multiviewPanePlaybackProvider(slot.index)) : null;
    final swapping = swapSource != null;
    final isSource = swapSource == slot.index;
    final streamNote = _streamNoteOf(t, pane);

    Widget buildBody({required bool dropHover}) {
      if (!assigned) {
        return DsPressable(
          semanticLabel: swapping ? t.multiview.swapHere : '${t.multiview.addRoom} ${slot.index + 1}',
          onPressed: swapping ? onSwapWith : onPick,
          builder: (context, states, _) {
            final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
            final shadows = dropHover
                ? [DsShadow.innerRing(colors.accent, width: 2.5)]
                : swapping || picking
                ? [DsShadow.innerRing(colors.accent, width: 2)]
                : [DsShadow.innerRing(colors.border)];
            return ClipRRect(
              borderRadius: BorderRadius.circular(theme.radii.card),
              child: Container(
                decoration: DsBoxDecoration(
                  color: lit ? colors.hover : colors.surface,
                  borderRadius: BorderRadius.circular(theme.radii.card),
                  shadows: shadows,
                ),
                child: _emptyContent(
                  context: context,
                  t: t,
                  colors: colors,
                  theme: theme,
                  lit: lit || dropHover,
                  swapping: swapping,
                  dropHover: dropHover,
                ),
              ),
            );
          },
        );
      }

      final ring = dropHover
          ? colors.accent
          : isSource
          ? colors.channel
          : selected
          ? colors.accent
          : colors.border.withValues(alpha: 0.45);
      final ringWidth = dropHover
          ? 2.5
          : isSource || selected
          ? 2.0
          : 1.0;

      return ClipRRect(
        borderRadius: BorderRadius.circular(theme.radii.card),
        child: Container(
          decoration: DsBoxDecoration(
            color: OnVideoColors.ground,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(ring, width: ringWidth)],
          ),
          child: _assignedContent(
            context,
            t: t,
            colors: colors,
            theme: theme,
            fit: fit,
            pane: pane,
            swapping: swapping,
            isSource: isSource,
            streamNote: streamNote,
          ),
        ),
      );
    }

    return DragTarget<Object>(
      onWillAcceptWithDetails: (details) {
        final data = details.data;
        if (data is LiveRoom) return true;
        if (data is int) return data != slot.index;
        return false;
      },
      onAcceptWithDetails: (details) {
        final data = details.data;
        if (data is LiveRoom) {
          onDropRoom(data);
        } else if (data is int && data != slot.index) {
          onSwapDrop(data);
        }
      },
      builder: (context, candidateData, _) {
        final dropHover = candidateData.isNotEmpty;
        final content = buildBody(dropHover: dropHover);
        if (!assigned) return content;
        return Draggable<int>(
          data: slot.index,
          maxSimultaneousDrags: 1,
          dragAnchorStrategy: pointerDragAnchorStrategy,
          feedback: _DragRoomChip(title: slot.title, platform: slot.platform, index: slot.index),
          childWhenDragging: Opacity(opacity: 0.45, child: content),
          child: content,
        );
      },
    );
  }

  Widget _assignedContent(
    BuildContext context, {
    required Translations t,
    required DsColors colors,
    required DsThemeData theme,
    required PlaybackFit fit,
    required MultiviewPanePlayback? pane,
    required bool swapping,
    required bool isSource,
    required String? streamNote,
  }) {
    final audible = pane?.audible ?? false;
    const paneInset = DsSpace.s6;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Background clickable video stage: kept as a sibling beneath the top
        // control island so inner buttons keep independent semantics and focus.
        Positioned.fill(
          child: DsPressable(
            semanticLabel: swapping && !isSource ? '${slot.title} · ${t.multiview.swapHere}' : slot.title,
            onPressed: swapping ? onSwapWith : onSelect,
            builder: (context, states, _) {
              final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
              return Stack(
                fit: StackFit.expand,
                children: [
                  _picture(context, colors, theme, lit, fit: fit, playback: pane),
                  if (lit || selected || isSource || picking)
                    const PositionedDirectional(
                      top: 0,
                      start: 0,
                      end: 0,
                      height: 52,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [OnVideoColors.paneGlass, OnVideoColors.clear],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        PositionedDirectional(
          top: DsSpace.s6,
          start: paneInset,
          end: paneInset,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tap = DsTheme.sizesOf(context).minTapTarget;
              final touch = tap > 26;
              final button = touch ? tap : 26.0;
              final islandGap = touch ? 0.0 : DsSpace.s3;
              const border = 2.0;
              final islandChrome = border + (touch ? 0 : DsSpace.s3 * 2);
              final islandFull = islandChrome + button * 6 + islandGap * 5;
              final islandNarrow = islandChrome + button * 3 + islandGap * 2;
              const rowSpacing = DsSpace.s6;
              final tagFloor = 2.0 + DsSpace.s8 * 2 + 6.0 + DsSpace.s6 + (slot.platform.isNotEmpty ? 42.0 : 0.0) + 32.0;
              final wholeSetFits = constraints.maxWidth >= islandFull + rowSpacing + tagFloor;
              final tagFits = constraints.maxWidth >= islandNarrow + rowSpacing + tagFloor;
              final islandOverflows = !tagFits && constraints.maxWidth < islandNarrow;
              final island = _PaneIsland(
                compact: !wholeSetFits,
                buttons: [
                  _PaneIslandButton(
                    icon: audible ? DsIcons.volume2 : DsIcons.volumeX,
                    semanticLabel: t.multiview.setAudible,
                    active: audible,
                    onPressed: onSelect,
                  ),
                  if (wholeSetFits) ...[
                    _PaneIslandButton(
                      icon: pane?.paused ?? false ? DsIcons.play : DsIcons.pause,
                      semanticLabel: pane?.paused ?? false ? t.multiview.playPane : t.multiview.pausePane,
                      onPressed: onPause,
                    ),
                    _PaneIslandButton(
                      icon: DsIcons.arrowLeftRight,
                      semanticLabel: t.multiview.swapPane,
                      active: isSource,
                      onPressed: isSource ? onSwapWith : onSwapStart,
                    ),
                    _PaneIslandButton(icon: DsIcons.replace, semanticLabel: t.multiview.replacePane, onPressed: onPick),
                    _PaneIslandButton(
                      icon: DsIcons.externalLink,
                      semanticLabel: t.multiview.openRoom,
                      onPressed: onOpen,
                    ),
                  ] else
                    _PaneMoreMenu(
                      roomName: slot.title,
                      paused: pane?.paused ?? false,
                      swapSource: isSource,
                      onPause: onPause,
                      onSwapStart: onSwapStart,
                      onSwapWith: onSwapWith,
                      onReplace: onPick,
                      onOpen: onOpen,
                    ),
                  _PaneIslandButton(icon: DsIcons.x, semanticLabel: t.multiview.clearPane, onPressed: onClear),
                ],
              );
              return Row(
                spacing: tagFits ? rowSpacing : 0,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tagFits)
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.topStart,
                        child: _titleTag(theme, colors, audible: audible),
                      ),
                    )
                  else if (!islandOverflows)
                    const Spacer(),
                  if (islandOverflows)
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.topEnd,
                        child: FittedBox(fit: BoxFit.scaleDown, child: island),
                      ),
                    )
                  else
                    island,
                ],
              );
            },
          ),
        ),
        if (streamNote case final note?)
          PositionedDirectional(
            bottom: DsSpace.s6,
            start: DsSpace.s6,
            child: _PaneStreamBadge(text: note, audible: audible),
          ),
      ],
    );
  }

  Widget _emptyContent({
    required BuildContext context,
    required Translations t,
    required DsColors colors,
    required DsThemeData theme,
    required bool lit,
    required bool swapping,
    required bool dropHover,
  }) {
    final active = swapping || picking || dropHover;
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(DsSpace.s12),
            // Tiny panes are a first-class case here (the control island's
            // scaleDown rule): an add-pane column that cannot fit its pane
            // paints overflow stripes, not an invitation.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s8,
                children: [
                  AnimatedContainer(
                    duration: PlMotion.of(context).tone,
                    curve: PlMotion.of(context).toneCurve,
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: active
                          ? colors.accentTint
                          : lit
                          ? colors.control
                          : colors.control.withValues(alpha: 0.7),
                      shape: BoxShape.circle,
                      border: Border.all(color: active ? colors.accent.withValues(alpha: 0.5) : colors.border),
                    ),
                    child: Center(
                      child: DsIcon(
                        swapping ? DsIcons.arrowLeftRight : DsIcons.plus,
                        size: 18,
                        color: active
                            ? colors.accentText
                            : lit
                            ? colors.text
                            : colors.textMuted,
                      ),
                    ),
                  ),
                  Text(
                    swapping
                        ? t.multiview.swapHere
                        : picking
                        ? t.multiview.panePicking
                        : t.multiview.addRoom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(
                      color: active ? colors.accentText : colors.text,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: DsSpace.s8,
          start: DsSpace.s8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: active ? colors.accentTint : colors.control,
              borderRadius: BorderRadius.circular(DsRadii.pill),
            ),
            child: Text(
              '${slot.index + 1}',
              style: theme.typography.numeric(
                theme.typography.caption.copyWith(
                  color: active ? colors.accentText : colors.textSubtle,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _titleTag(DsThemeData theme, DsColors colors, {required bool audible}) {
    final anchor = slot.room?.anchor?.name.trim() ?? '';
    final label = anchor.isNotEmpty ? anchor : slot.title;
    return Container(
      constraints: const BoxConstraints(minHeight: 26),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8, vertical: 3),
      decoration: BoxDecoration(
        color: OnVideoColors.paneGlass,
        borderRadius: BorderRadius.circular(DsRadii.pill),
        border: Border.all(color: audible ? colors.accent.withValues(alpha: 0.7) : OnVideoColors.edge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s6,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: audible ? colors.accent : colors.success.signal, shape: BoxShape.circle),
          ),
          if (slot.platform.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 52),
              child: Text(
                slot.platform,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted, fontWeight: FontWeight.w600),
              ),
            ),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: OnVideoColors.foreground, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  String? _streamNoteOf(Translations t, MultiviewPanePlayback? pane) {
    if (pane == null || pane.stage != MultiviewPaneStage.playing) return null;
    final parts = <String>[
      if (pane.quality case final q?) q.displayLabel,
      if (pane.lines.length > 1)
        pane.lines[pane.lineIndex.clamp(0, pane.lines.length - 1)].lineLabel ??
            t.player.lineNumber(n: pane.lineIndex + 1),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  Widget _picture(
    BuildContext context,
    DsColors colors,
    DsThemeData theme,
    bool lit, {
    required PlaybackFit fit,
    required MultiviewPanePlayback? playback,
  }) {
    final t = context.t;
    final coverUrl = slot.room?.content.coverUrl.trim() ?? '';
    final cover = coverUrl.isEmpty
        ? ColoredBox(color: colors.control)
        : Image(
            image: cachedImage(coverUrl, policy: ImageCachePolicies.liveRoomCover),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => ColoredBox(color: colors.control),
          );

    if (playback == null || playback.stage == MultiviewPaneStage.opening) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Opacity(opacity: 0.4, child: cover),
          const Center(
            child: DsSpinner(style: DsSpinnerStyle(size: 20, color: OnVideoColors.foreground)),
          ),
        ],
      );
    }
    if (playback.stage == MultiviewPaneStage.failed) {
      return DsTheme(
        // The pane's stage is always black; the verdict's buttons read the
        // ambient theme's ink — a light skin's ghost went dark on black.
        // The stage's own dark scope is the family's answer.
        data: theme.copyWith(brightness: Brightness.dark),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(opacity: 0.25, child: cover),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(DsSpace.s12),
                // The failed verdict shares the island's scaleDown rule: a
                // failed pane in a 3×3 wall on a landscape phone is a routine
                // state, and the verdict must fit the pane it failed in.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s8,
                    children: [
                      const DsIcon(DsIcons.wifiOff, size: 22, color: OnVideoColors.inkMuted),
                      Text(
                        paneFailureText(playback, t),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: theme.typography.caption.copyWith(color: OnVideoColors.foreground),
                      ),
                      Wrap(
                        spacing: DsSpace.s6,
                        runSpacing: DsSpace.s6,
                        alignment: WrapAlignment.center,
                        children: [
                          DsButton(
                            variant: DsButtonVariant.secondary,
                            size: DsSize.xs,
                            onPressed: onRetry,
                            child: Text(t.multiview.retryPane),
                          ),
                          DsButton(
                            variant: DsButtonVariant.ghost,
                            size: DsSize.xs,
                            onPressed: onPick,
                            child: Text(t.multiview.replacePane),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final handle = playback.handle;
    if (handle == null) return cover;
    return Stack(
      fit: StackFit.expand,
      children: [
        MediaPlayerView(handle: handle, fit: fit.boxFit),
        if (playback.paused)
          const ColoredBox(
            color: OnVideoColors.dimLight,
            child: Center(child: DsIcon(DsIcons.pause, size: 28, color: OnVideoColors.foreground)),
          ),
      ],
    );
  }
}

/// Compact floating chip shown under the pointer while dragging a pane or card.
final class _DragRoomChip extends StatelessWidget {
  const _DragRoomChip({required this.title, required this.platform, this.index});

  final String title;
  final String platform;
  final int? index;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(DsRadii.pill),
          border: Border.all(color: colors.accent),
          // The drag chip rides the picture, so its shadow speaks the
          // picture's token vocabulary (the recorder card's identical
          // chip shadow is the precedent).
          boxShadow: const [BoxShadow(color: OnVideoColors.scrimDeep, blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s6,
            children: [
              if (index != null)
                Text(
                  '#${index! + 1}',
                  style: theme.typography.numeric(
                    theme.typography.caption.copyWith(color: colors.accentText, fontWeight: FontWeight.w700),
                  ),
                ),
              if (platform.isNotEmpty)
                Text(platform, style: theme.typography.caption.copyWith(color: colors.textMuted)),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 180),
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Frosted pill holding a pane's top-right action buttons.
final class _PaneIsland extends StatelessWidget {
  const _PaneIsland({required this.buttons, this.compact = false});

  final List<Widget> buttons;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final touch = DsTheme.sizesOf(context).minTapTarget > 26;
    return Container(
      padding: touch ? EdgeInsets.zero : const EdgeInsets.all(DsSpace.s3),
      decoration: BoxDecoration(
        color: OnVideoColors.paneGlass,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: OnVideoColors.edge),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, spacing: touch ? 0 : DsSpace.s3, children: buttons),
    );
  }
}

final class _PaneIslandButton extends StatelessWidget {
  const _PaneIslandButton({
    required this.semanticLabel,
    required this.onPressed,
    required this.icon,
    this.active = false,
  });

  final DsIconData icon;
  final String semanticLabel;
  final VoidCallback onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return DsTooltip(
      message: semanticLabel,
      excludeFromSemantics: true,
      child: DsPressable(
        semanticLabel: semanticLabel,
        onPressed: onPressed,
        builder: (context, states, _) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          final ink = active
              ? colors.accent
              : lit
              ? OnVideoColors.foreground
              : OnVideoColors.inkMuted;
          return DsFocusRing(
            focused: states.contains(WidgetState.focused),
            borderRadius: BorderRadius.circular(7),
            child: Container(
              width: 26,
              height: 26,
              decoration: DsBoxDecoration(
                color: lit ? OnVideoColors.inkHover : null,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Center(child: DsIcon(icon, size: 14, color: ink)),
            ),
          );
        },
      ),
    );
  }
}

final class _PaneMoreMenu extends StatelessWidget {
  const _PaneMoreMenu({
    required this.roomName,
    required this.paused,
    required this.swapSource,
    required this.onPause,
    required this.onSwapStart,
    required this.onSwapWith,
    required this.onReplace,
    required this.onOpen,
  });

  final String roomName;
  final bool paused;
  final bool swapSource;
  final VoidCallback onPause;
  final VoidCallback onSwapStart;
  final VoidCallback onSwapWith;
  final VoidCallback onReplace;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final label = '$roomName · ${t.common.more}';
    return DsMenuAnchor(
      semanticLabel: label,
      align: DsAlign.end,
      items: [
        DsMenuItem(
          leading: DsIcon(paused ? DsIcons.play : DsIcons.pause),
          label: Text(paused ? t.multiview.playPane : t.multiview.pausePane),
          onPressed: onPause,
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.arrowLeftRight),
          label: Text(swapSource ? t.multiview.swapHere : t.multiview.swapPane),
          onPressed: swapSource ? onSwapWith : onSwapStart,
        ),
        DsMenuItem(leading: const DsIcon(DsIcons.replace), label: Text(t.multiview.replacePane), onPressed: onReplace),
        DsMenuItem(leading: const DsIcon(DsIcons.externalLink), label: Text(t.multiview.openRoom), onPressed: onOpen),
      ],
      builder: (context, controller, _) => DsTooltip(
        message: label,
        excludeFromSemantics: true,
        child: DsPressable(
          semanticLabel: label,
          onPressed: controller.toggle,
          builder: (context, states, _) {
            final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
            return DsFocusRing(
              focused: states.contains(WidgetState.focused),
              borderRadius: BorderRadius.circular(7),
              child: Container(
                width: 26,
                height: 26,
                decoration: DsBoxDecoration(
                  color: lit ? OnVideoColors.inkHover : null,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Center(
                  child: DsIcon(
                    DsIcons.ellipsis,
                    size: 14,
                    color: lit ? OnVideoColors.foreground : OnVideoColors.inkMuted,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

final class _PaneStreamBadge extends StatelessWidget {
  const _PaneStreamBadge({required this.text, this.audible = false});

  final String text;
  final bool audible;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 20, maxWidth: 160),
      padding: const EdgeInsetsDirectional.only(start: DsSpace.s6, end: DsSpace.s8),
      alignment: AlignmentDirectional.center,
      decoration: BoxDecoration(
        color: OnVideoColors.paneGlass,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: OnVideoColors.edge),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.typography.caption.copyWith(color: audible ? OnVideoColors.foreground : OnVideoColors.inkMuted),
      ),
    );
  }
}
