part of 'multiview_page.dart';

/// Unified single-row multiview control bar:
/// - Leading: visual grid-thumbnail layout selector + active pane counter (`N/M`)
/// - Center: integrated focus-pane pill (audible streamer, quality, line, volume)
/// - Trailing: global wall controls (mute all, pause all, more actions, immersive
///   toggle, and the room-picker toggle CTA).
final class _MultiviewToolbar extends ConsumerWidget {
  const _MultiviewToolbar({
    required this.wall,
    required this.playback,
    required this.activeCount,
    required this.audibleName,
    required this.pickerOpen,
    required this.immersive,
    required this.onSelectLayout,
    required this.onPickForSelected,
    required this.onTogglePicker,
    required this.onFillLiveFollows,
    required this.onRetryAll,
    required this.onClearAll,
    required this.onToggleImmersive,
  });

  final MultiviewState wall;
  final MultiviewPlaybackShell playback;
  final int activeCount;
  final String? audibleName;
  final bool pickerOpen;
  final bool immersive;
  final ValueChanged<MultiviewLayout> onSelectLayout;
  final VoidCallback onPickForSelected;
  final VoidCallback onTogglePicker;
  final VoidCallback onFillLiveFollows;
  final VoidCallback onRetryAll;
  final VoidCallback onClearAll;
  final VoidCallback onToggleImmersive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final controls = ref.read(multiviewPlaybackProvider.notifier);
    final selected = playback.selected;
    final hasPanes = activeCount > 0;
    final globallyMuted = ref.watch(playbackSettingsProvider.select((settings) => settings.globalMute));
    final hasPlaying = ref.watch(
      multiviewPlaybackProvider.select(
        (state) => state.panes.values.any((pane) => pane.stage == MultiviewPaneStage.playing),
      ),
    );
    final anyPlaying = ref.watch(
      multiviewPlaybackProvider.select(
        (state) => state.panes.values.any((pane) => pane.stage == MultiviewPaneStage.playing && !pane.paused),
      ),
    );
    // Watched, not read off the notifier: a toggle that only flips this
    // field publishes an otherwise-equal record, and an unread value kept
    // the HD badge and the menu checks stale until a pane moved.
    final autoLowQuality = ref.watch(multiviewPlaybackProvider.select((state) => state.autoLowQuality));
    final wallMuted = playback.allMuted || globallyMuted;
    final capacity = wall.layout.panes;
    final ecoActive = autoLowQuality && activeCount >= 5;

    void toggleMute() {
      if (globallyMuted) {
        unawaited(ref.read(playbackSettingsProvider.notifier).setGlobalMute(value: false));
      } else {
        controls.toggleMuteAll();
      }
    }

    final layoutPicker = _LayoutPickerButton(current: wall.layout, onSelect: onSelectLayout);

    final compactLayoutPicker = _LayoutPickerButton(current: wall.layout, compact: true, onSelect: onSelectLayout);

    final countBadge = Container(
      // minHeight, not a height: the count grows with the user's font scale.
      constraints: const BoxConstraints(minHeight: 26),
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
      decoration: BoxDecoration(
        color: hasPanes ? colors.accentTint : colors.control,
        borderRadius: BorderRadius.circular(DsRadii.pill),
        border: Border.all(color: hasPanes ? colors.accent.withValues(alpha: 0.35) : colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s4,
        children: [
          Text(
            '$activeCount/$capacity',
            style: theme.typography.numeric(
              theme.typography.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: hasPanes ? colors.accentText : colors.textMuted,
              ),
            ),
          ),
          if (ecoActive)
            DsTooltip(
              message: t.multiview.autoLowQualityHint,
              child: DsIcon(DsIcons.hd, size: 12, color: colors.accentText),
            ),
        ],
      ),
    );

    final muteButton = hasPanes
        ? _ToolbarButton(
            icon: wallMuted ? DsIcons.volumeX : DsIcons.volume2,
            semanticLabel: wallMuted ? t.multiview.unmuteAll : t.multiview.muteAll,
            active: wallMuted,
            onPressed: toggleMute,
          )
        : null;

    final pauseButton = hasPlaying
        ? _ToolbarButton(
            icon: anyPlaying ? DsIcons.pause : DsIcons.play,
            semanticLabel: anyPlaying ? t.multiview.pauseAll : t.multiview.resumeAll,
            active: !anyPlaying,
            onPressed: () => unawaited(controls.togglePauseAll()),
          )
        : null;

    final moreMenu = DsMenuAnchor(
      semanticLabel: t.common.more,
      align: DsAlign.end,
      items: [
        DsMenuItem(
          leading: const DsIcon(DsIcons.sparkles),
          label: Text(t.multiview.pickerFillLiveFollows),
          onPressed: onFillLiveFollows,
        ),
        if (hasPanes) ...[
          DsMenuItem(
            leading: const DsIcon(DsIcons.refreshCw),
            label: Text(t.multiview.retryAll),
            onPressed: onRetryAll,
          ),
          DsMenuItem(
            leading: DsIcon(immersive ? DsIcons.minimize2 : DsIcons.maximize2),
            label: Text(immersive ? t.multiview.immersiveExit : t.multiview.immersiveEnter),
            onPressed: onToggleImmersive,
          ),
        ],
        DsMenuItem(
          leading: const DsIcon(DsIcons.hd),
          label: Text(t.multiview.autoLowQuality),
          checked: autoLowQuality,
          onPressed: controls.toggleAutoLowQuality,
        ),
        if (hasPanes) ...[
          const DsMenuDivider(),
          DsMenuItem(
            leading: const DsIcon(DsIcons.trash2),
            label: Text(t.multiview.clearAll),
            destructive: true,
            onPressed: onClearAll,
          ),
        ],
      ],
      builder: (context, controller, _) =>
          _ToolbarButton(icon: DsIcons.ellipsis, semanticLabel: t.common.more, onPressed: controller.toggle),
    );

    final addButton = DsButton(
      variant: pickerOpen ? DsButtonVariant.secondary : DsButtonVariant.primary,
      size: DsSize.sm,
      semanticLabel: pickerOpen ? t.multiview.pickerHidePanel : t.multiview.addRoom,
      leading: DsIcon(pickerOpen ? DsIcons.panelRightClose : DsIcons.plus, size: 14),
      onPressed: onTogglePicker,
      child: Text(pickerOpen ? t.multiview.pickerHidePanel : t.multiview.addRoom),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final compact = width < 640;
        final showInlineFocus = selected != null && width >= 880;
        final showVolumeSlider = width >= 1120;

        if (compact) {
          final more = DsMenuAnchor(
            semanticLabel: t.common.more,
            align: DsAlign.end,
            items: [
              for (final arrangement in MultiviewLayout.values)
                DsMenuItem(
                  leading: _LayoutThumbnail(layout: arrangement, active: arrangement == wall.layout),
                  label: Text(_layoutDisplayName(t, arrangement)),
                  checked: arrangement == wall.layout,
                  onPressed: () => onSelectLayout(arrangement),
                ),
              const DsMenuDivider(),
              DsMenuItem(
                leading: const DsIcon(DsIcons.sparkles),
                label: Text(t.multiview.pickerFillLiveFollows),
                onPressed: onFillLiveFollows,
              ),
              if (hasPanes)
                DsMenuItem(
                  leading: DsIcon(wallMuted ? DsIcons.volume2 : DsIcons.volumeX),
                  label: Text(wallMuted ? t.multiview.unmuteAll : t.multiview.muteAll),
                  onPressed: toggleMute,
                ),
              if (hasPlaying)
                DsMenuItem(
                  leading: DsIcon(anyPlaying ? DsIcons.pause : DsIcons.play),
                  label: Text(anyPlaying ? t.multiview.pauseAll : t.multiview.resumeAll),
                  onPressed: () => unawaited(controls.togglePauseAll()),
                ),
              if (hasPanes)
                DsMenuItem(
                  leading: const DsIcon(DsIcons.refreshCw),
                  label: Text(t.multiview.retryAll),
                  onPressed: onRetryAll,
                ),
              // The immersive wall needs an entry the phone can reach: the
              // wide row's button is width-gated (>= 980) and the keyboard
              // shortcut is no answer on a touch screen.
              if (hasPanes)
                DsMenuItem(
                  leading: DsIcon(immersive ? DsIcons.minimize2 : DsIcons.maximize2),
                  label: Text(immersive ? t.multiview.immersiveExit : t.multiview.immersiveEnter),
                  onPressed: onToggleImmersive,
                ),
              DsMenuItem(
                leading: const DsIcon(DsIcons.hd),
                label: Text(t.multiview.autoLowQuality),
                checked: autoLowQuality,
                onPressed: controls.toggleAutoLowQuality,
              ),
              if (hasPanes) ...[
                const DsMenuDivider(),
                DsMenuItem(
                  leading: const DsIcon(DsIcons.trash2),
                  label: Text(t.multiview.clearAll),
                  destructive: true,
                  onPressed: onClearAll,
                ),
              ],
            ],
            builder: (context, controller, _) =>
                _ToolbarButton(icon: DsIcons.ellipsis, semanticLabel: t.common.more, onPressed: controller.toggle),
          );

          final tight = width < 360;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s6,
            children: [
              Row(
                spacing: DsSpace.s6,
                children: [
                  if (tight) compactLayoutPicker else layoutPicker,
                  if (!tight) countBadge,
                  const Spacer(),
                  ?muteButton,
                  more,
                  DsButton.icon(
                    variant: DsButtonVariant.primary,
                    size: DsSize.sm,
                    semanticLabel: t.multiview.addRoom,
                    onPressed: onTogglePicker,
                    icon: const DsIcon(DsIcons.plus, size: 15),
                  ),
                ],
              ),
              if (selected != null) _SelectedPaneControls(slot: selected, compact: true),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s6,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 42),
              child: Row(
                spacing: DsSpace.s8,
                children: [
                  layoutPicker,
                  countBadge,
                  if (showInlineFocus)
                    Expanded(
                      child: _InlineFocusBar(
                        slot: selected,
                        audibleName: audibleName,
                        showVolumeSlider: showVolumeSlider,
                        onPickForSelected: onPickForSelected,
                      ),
                    )
                  else ...[
                    if (selected != null && (audibleName?.isNotEmpty ?? false))
                      Flexible(
                        child: _AudibleFocusButton(
                          name: audibleName!,
                          semanticLabel: t.multiview.audibleFocus,
                          onPressed: onPickForSelected,
                        ),
                      ),
                    const Spacer(),
                  ],
                  ?muteButton,
                  ?pauseButton,
                  if (hasPanes && width >= 980)
                    _ToolbarButton(
                      icon: immersive ? DsIcons.minimize2 : DsIcons.maximize2,
                      semanticLabel: immersive ? t.multiview.immersiveExit : t.multiview.immersiveEnter,
                      active: immersive,
                      onPressed: onToggleImmersive,
                    ),
                  moreMenu,
                  addButton,
                ],
              ),
            ),
            if (selected != null && !showInlineFocus) _SelectedPaneControls(slot: selected, compact: false),
          ],
        );
      },
    );
  }
}

/// Visual thumbnail layout picker button + popover menu.
final class _LayoutPickerButton extends StatelessWidget {
  const _LayoutPickerButton({required this.current, required this.onSelect, this.compact = false});

  final MultiviewLayout current;
  final ValueChanged<MultiviewLayout> onSelect;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return DsMenuAnchor(
      semanticLabel: t.multiview.layoutLabel,
      items: [
        for (final layout in MultiviewLayout.values)
          DsMenuItem(
            leading: _LayoutThumbnail(layout: layout, active: layout == current),
            label: Text(_layoutDisplayName(t, layout)),
            checked: layout == current,
            onPressed: () => onSelect(layout),
          ),
      ],
      builder: (context, controller, _) => DsTooltip(
        message: t.multiview.layoutLabel,
        excludeFromSemantics: true,
        child: DsPressable(
          semanticLabel: '${t.multiview.layoutLabel}: ${_layoutDisplayName(t, current)}',
          onPressed: controller.toggle,
          builder: (context, states, _) {
            final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
            return Container(
              height: theme.sizes.sm,
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
              decoration: DsBoxDecoration(
                color: lit ? colors.hover : colors.control,
                borderRadius: theme.radii.controlCorners(null, theme.sizes.sm),
                shadows: [DsShadow.innerRing(colors.border)],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: compact ? DsSpace.s4 : DsSpace.s6,
                children: [
                  _LayoutThumbnail(layout: current, active: true),
                  if (!compact)
                    Text(
                      _layoutShortLabel(t, current),
                      style: theme.typography.caption.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                    ),
                  DsIcon(DsIcons.chevronDown, size: 12, color: colors.textMuted),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Mini custom-painted geometric grid icon depicting each [MultiviewLayout].
final class _LayoutThumbnail extends StatelessWidget {
  const _LayoutThumbnail({required this.layout, this.active = false});

  final MultiviewLayout layout;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final fg = active ? colors.accent : colors.textMuted;
    return SizedBox(
      width: 20,
      height: 14,
      child: CustomPaint(
        painter: _LayoutThumbPainter(layout: layout, color: fg),
      ),
    );
  }
}

final class _LayoutThumbPainter extends CustomPainter {
  const _LayoutThumbPainter({required this.layout, required this.color});

  final MultiviewLayout layout;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final secondary = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;
    const gap = 1.6;
    const radius = Radius.circular(1.5);

    void cell(double x, double y, double w, double h, {bool muted = false}) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), radius), muted ? secondary : paint);
    }

    void grid(int cols, int rows) {
      final cellW = (size.width - gap * (cols - 1)) / cols;
      final cellH = (size.height - gap * (rows - 1)) / rows;
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          cell(c * (cellW + gap), r * (cellH + gap), cellW, cellH, muted: r + c > 0 && layout == MultiviewLayout.auto);
        }
      }
    }

    switch (layout) {
      case MultiviewLayout.auto:
        // Auto icon: 1 primary + 2 smaller tiles hinting adaptive packing.
        final leftW = size.width * 0.54;
        final rightX = leftW + gap;
        final rightW = size.width - rightX;
        final halfH = (size.height - gap) / 2;
        cell(0, 0, leftW, size.height);
        cell(rightX, 0, rightW, halfH, muted: true);
        cell(rightX, halfH + gap, rightW, halfH, muted: true);
      case MultiviewLayout.single:
        cell(0, 0, size.width, size.height);
      case MultiviewLayout.dual:
        grid(2, 1);
      case MultiviewLayout.quad:
        grid(2, 2);
      case MultiviewLayout.focus:
        final mainW = size.width * 0.68;
        final railX = mainW + gap;
        final railW = size.width - railX;
        final railH = (size.height - gap * 2) / 3;
        cell(0, 0, mainW, size.height);
        for (var i = 0; i < 3; i++) {
          cell(railX, i * (railH + gap), railW, railH, muted: true);
        }
      case MultiviewLayout.six:
        grid(3, 2);
      case MultiviewLayout.focusSix:
        final mainW = size.width * 0.62;
        final railX = mainW + gap;
        final railW = size.width - railX;
        final railH = (size.height - gap * 4) / 5;
        cell(0, 0, mainW, size.height);
        for (var i = 0; i < 5; i++) {
          cell(railX, i * (railH + gap), railW, railH, muted: true);
        }
      case MultiviewLayout.nine:
        grid(3, 3);
      case MultiviewLayout.strip:
        grid(4, 1);
    }
  }

  @override
  bool shouldRepaint(_LayoutThumbPainter oldDelegate) => oldDelegate.layout != layout || oldDelegate.color != color;
}

String _layoutDisplayName(Translations t, MultiviewLayout layout) => switch (layout) {
  MultiviewLayout.auto => t.multiview.layoutAuto,
  MultiviewLayout.single => t.multiview.layoutSingle,
  MultiviewLayout.dual => t.multiview.layoutDual,
  MultiviewLayout.quad => t.multiview.layoutQuad,
  MultiviewLayout.focus => t.multiview.layoutFocus,
  MultiviewLayout.six => t.multiview.layoutSix,
  MultiviewLayout.focusSix => t.multiview.layoutFocusSix,
  MultiviewLayout.nine => t.multiview.layoutNine,
  MultiviewLayout.strip => t.multiview.layoutStrip,
};

String _layoutShortLabel(Translations t, MultiviewLayout layout) => switch (layout) {
  MultiviewLayout.auto => t.multiview.layoutAuto,
  MultiviewLayout.single => '1×1',
  MultiviewLayout.dual => '1×2',
  MultiviewLayout.quad => '2×2',
  MultiviewLayout.focus => '1+3',
  MultiviewLayout.six => '2×3',
  MultiviewLayout.focusSix => '1+5',
  MultiviewLayout.nine => '3×3',
  MultiviewLayout.strip => '1×4',
};

/// Single-row integrated focus pill in the toolbar: shows audible room name +
/// quality, line, and volume slider without consuming a second toolbar row.
final class _InlineFocusBar extends ConsumerWidget {
  const _InlineFocusBar({
    required this.slot,
    required this.audibleName,
    required this.showVolumeSlider,
    required this.onPickForSelected,
  });

  final int slot;
  final String? audibleName;
  final bool showVolumeSlider;
  final VoidCallback onPickForSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final pane = ref.watch(multiviewPanePlaybackProvider(slot));
    final controls = ref.read(multiviewPlaybackProvider.notifier);

    final resolvedAudibleName = audibleName;
    final focusPill = resolvedAudibleName == null || resolvedAudibleName.isEmpty
        ? null
        : _AudibleFocusButton(
            name: resolvedAudibleName,
            semanticLabel: t.multiview.audibleFocus,
            onPressed: onPickForSelected,
          );

    if (pane == null || pane.stage != MultiviewPaneStage.playing) {
      return Align(alignment: AlignmentDirectional.centerStart, child: focusPill ?? const SizedBox.shrink());
    }

    final line = pane.lines.isEmpty ? null : pane.lines[pane.lineIndex.clamp(0, pane.lines.length - 1)];
    final quality = _StreamChip(
      icon: DsIcons.hd,
      label: pane.quality?.displayLabel ?? t.multiview.paneQuality,
      semanticLabel: t.multiview.paneQuality,
      enabled: !pane.switching && pane.qualities.isNotEmpty,
      items: [
        for (final q in pane.qualities)
          DsMenuItem(
            label: Text(q.displayLabel),
            checked: q == pane.quality,
            onPressed: () => unawaited(() async {
              final ok = await controls.selectQuality(slot, q);
              if (!ok && context.mounted) {
                showDsToast(context: context, title: context.t.multiview.qualityFailed);
              }
            }()),
          ),
      ],
    );
    final lineChip = pane.lines.length > 1
        ? _StreamChip(
            icon: DsIcons.route,
            label: line?.lineLabel ?? t.player.lineNumber(n: pane.lineIndex + 1),
            semanticLabel: t.player.line,
            enabled: !pane.switching,
            items: [
              for (final (index, option) in pane.lines.indexed)
                DsMenuItem(
                  label: Text(option.lineLabel ?? t.player.lineNumber(n: index + 1)),
                  checked: index == pane.lineIndex,
                  onPressed: () => unawaited(controls.selectLine(slot, index)),
                ),
            ],
          )
        : null;

    return Container(
      height: theme.sizes.sm + 4,
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(DsRadii.pill),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        spacing: DsSpace.s6,
        children: [
          if (focusPill != null) Flexible(child: focusPill),
          // The two catalogues flex too: at the band's narrow end a long
          // quality or line label plus the fixed slider would overflow the
          // fixed-height bar (the chips already ellipsize their labels).
          Flexible(child: quality),
          if (lineChip != null) Flexible(child: lineChip),
          if (showVolumeSlider)
            SizedBox(
              width: 112,
              child: Row(
                spacing: DsSpace.s4,
                children: [
                  DsIcon(DsIcons.volume2, size: 13, color: colors.textMuted),
                  Expanded(
                    child: _PaneVolume(
                      value: pane.volume,
                      semanticLabel: t.player.volume,
                      onChanged: (value) => unawaited(controls.setVolume(slot, value, commit: false)),
                      onCommitted: (value) => unawaited(controls.setVolume(slot, value)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Floating exit pill shown in the top-right corner when the user enters
/// immersive full-wall mode (toolbar hidden).
final class _ImmersiveWallBar extends StatelessWidget {
  const _ImmersiveWallBar({
    required this.wallMuted,
    required this.onToggleMute,
    required this.onTogglePicker,
    required this.onExitImmersive,
  });

  final bool wallMuted;
  final VoidCallback onToggleMute;
  final VoidCallback onTogglePicker;
  final VoidCallback onExitImmersive;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.all(DsSpace.s4),
      decoration: BoxDecoration(
        color: _paneGlass,
        borderRadius: BorderRadius.circular(DsRadii.pill),
        border: Border.all(color: _paneGlassEdge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s4,
        children: [
          _PaneIslandButton(
            icon: wallMuted ? DsIcons.volumeX : DsIcons.volume2,
            semanticLabel: wallMuted ? t.multiview.unmuteAll : t.multiview.muteAll,
            active: wallMuted,
            onPressed: onToggleMute,
          ),
          _PaneIslandButton(icon: DsIcons.plus, semanticLabel: t.multiview.addRoom, onPressed: onTogglePicker),
          _PaneIslandButton(
            icon: DsIcons.minimize2,
            semanticLabel: t.multiview.immersiveExit,
            onPressed: onExitImmersive,
          ),
        ],
      ),
    );
  }
}

/// The toolbar's sound-focus pill: an accent outline naming the pane that
/// owns the sound; pressing it opens the picker on that pane.
final class _AudibleFocusButton extends StatelessWidget {
  const _AudibleFocusButton({required this.name, required this.semanticLabel, required this.onPressed});

  final String name;
  final String semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return DsTooltip(
      message: semanticLabel,
      excludeFromSemantics: true,
      child: DsPressable(
        semanticLabel: semanticLabel,
        onPressed: onPressed,
        builder: (context, states, _) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return Container(
            constraints: BoxConstraints(minHeight: theme.sizes.sm - 2, maxWidth: 200),
            padding: const EdgeInsetsDirectional.only(start: DsSpace.s8, end: DsSpace.s12),
            decoration: DsBoxDecoration(
              color: lit ? colors.accentTint : colors.accentTint.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(theme.sizes.sm / 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s6,
              children: [
                DsIcon(DsIcons.volume2, size: 13, color: colors.accent),
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(fontWeight: FontWeight.w600, color: colors.accentText),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A toolbar switch: an icon alone in the header, filled while its state is on.
final class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.semanticLabel,
    required this.onPressed,
    this.icon,
    this.iconAsset,
    this.active = false,
  }) : assert((icon == null) != (iconAsset == null), 'give exactly one glyph source: icon or iconAsset');

  final DsIconData? icon;
  final String? iconAsset;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return DsTooltip(
      message: semanticLabel,
      excludeFromSemantics: true,
      child: DsPressable(
        semanticLabel: semanticLabel,
        onPressed: onPressed,
        builder: (context, states, _) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return Container(
            width: theme.sizes.sm,
            height: theme.sizes.sm,
            decoration: DsBoxDecoration(
              color: active
                  ? colors.accentTint
                  : lit
                  ? colors.hover
                  : null,
              borderRadius: theme.radii.controlCorners(null, theme.sizes.sm),
            ),
            child: Center(
              child: switch (iconAsset) {
                final String asset => SvgPicture.asset(
                  asset,
                  width: theme.sizes.iconSm,
                  height: theme.sizes.iconSm,
                  colorFilter: ColorFilter.mode(active ? colors.accentText : colors.textMuted, BlendMode.srcIn),
                ),
                _ => DsIcon(icon!, size: theme.sizes.iconSm, color: active ? colors.accentText : colors.textMuted),
              },
            ),
          );
        },
      ),
    );
  }
}

/// Subscribes only the selected pane's controls when shown on a second line
/// (compact/medium widths where the inline bar does not fit).
final class _SelectedPaneControls extends ConsumerWidget {
  const _SelectedPaneControls({required this.slot, required this.compact});

  final int slot;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pane = ref.watch(multiviewPanePlaybackProvider(slot));
    if (pane == null || pane.stage != MultiviewPaneStage.playing) return const SizedBox.shrink();
    final controls = ref.read(multiviewPlaybackProvider.notifier);
    return _PaneControls(
      pane: pane,
      onPause: () => unawaited(controls.togglePause(slot)),
      onQuality: (quality) => unawaited(() async {
        final opened = await controls.selectQuality(slot, quality);
        if (!opened && context.mounted) {
          showDsToast(context: context, title: context.t.multiview.qualityFailed);
        }
      }()),
      onLine: (index) => unawaited(controls.selectLine(slot, index)),
      onVolume: (value) => unawaited(controls.setVolume(slot, value, commit: false)),
      onVolumeCommit: (value) => unawaited(controls.setVolume(slot, value)),
    );
  }
}

/// Secondary-row controls for narrow/medium viewports.
final class _PaneControls extends StatelessWidget {
  const _PaneControls({
    required this.pane,
    required this.onPause,
    required this.onQuality,
    required this.onLine,
    required this.onVolume,
    required this.onVolumeCommit,
  });

  final MultiviewPanePlayback pane;
  final VoidCallback onPause;
  final ValueChanged<LivePlayQuality> onQuality;
  final ValueChanged<int> onLine;
  final ValueChanged<double> onVolume;
  final ValueChanged<double> onVolumeCommit;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final line = pane.lines.isEmpty ? null : pane.lines[pane.lineIndex.clamp(0, pane.lines.length - 1)];
    final pause = _ToolbarButton(
      icon: pane.paused ? DsIcons.play : DsIcons.pause,
      semanticLabel: pane.paused ? t.multiview.playPane : t.multiview.pausePane,
      onPressed: onPause,
    );
    final quality = _StreamChip(
      icon: DsIcons.hd,
      label: pane.quality?.displayLabel ?? t.multiview.paneQuality,
      semanticLabel: t.multiview.paneQuality,
      enabled: !pane.switching && pane.qualities.isNotEmpty,
      items: [
        for (final quality in pane.qualities)
          DsMenuItem(
            label: Text(quality.displayLabel),
            checked: quality == pane.quality,
            onPressed: () => onQuality(quality),
          ),
      ],
    );
    final lineChip = pane.lines.length > 1
        ? _StreamChip(
            icon: DsIcons.route,
            label: line?.lineLabel ?? t.player.lineNumber(n: pane.lineIndex + 1),
            semanticLabel: t.player.line,
            enabled: !pane.switching,
            items: [
              for (final (index, option) in pane.lines.indexed)
                DsMenuItem(
                  label: Text(option.lineLabel ?? t.player.lineNumber(n: index + 1)),
                  checked: index == pane.lineIndex,
                  onPressed: () => onLine(index),
                ),
            ],
          )
        : null;
    final volume = Row(
      spacing: DsSpace.s8,
      children: [
        DsTooltip(
          message: t.player.volume,
          excludeFromSemantics: true,
          child: DsIcon(DsIcons.volume, size: theme.sizes.iconSm, color: colors.textMuted),
        ),
        Expanded(
          child: _PaneVolume(
            value: pane.volume,
            semanticLabel: t.player.volume,
            onChanged: onVolume,
            onCommitted: onVolumeCommit,
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 440) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s6,
            children: [
              Wrap(
                spacing: DsSpace.s6,
                runSpacing: DsSpace.s6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [pause, quality, ?lineChip],
              ),
              volume,
            ],
          );
        }
        return Row(
          spacing: DsSpace.s8,
          children: [
            pause,
            quality,
            ?lineChip,
            const SizedBox(width: DsSpace.s4),
            Expanded(child: volume),
          ],
        );
      },
    );
  }
}

/// Compact dropdown chip for quality or line selection.
final class _StreamChip extends StatelessWidget {
  const _StreamChip({
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.items,
    this.enabled = true,
  });

  final DsIconData icon;
  final String label;
  final String semanticLabel;
  final List<Widget> items;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    Widget chip({required bool lit}) => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 160),
      child: Container(
        height: theme.sizes.sm - 2,
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
        decoration: DsBoxDecoration(
          color: lit ? colors.hover : null,
          borderRadius: theme.radii.controlCorners(null, theme.sizes.sm),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s4,
          children: [
            DsIcon(icon, size: 13, color: enabled ? colors.textMuted : colors.textSubtle),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: enabled ? colors.text : colors.textSubtle),
              ),
            ),
            if (enabled) DsIcon(DsIcons.chevronDown, size: 11, color: colors.textMuted),
          ],
        ),
      ),
    );
    if (!enabled) return chip(lit: false);
    return DsMenuAnchor(
      semanticLabel: semanticLabel,
      items: items,
      builder: (context, controller, _) => DsPressable(
        semanticLabel: semanticLabel,
        onPressed: controller.toggle,
        builder: (context, states, _) =>
            chip(lit: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)),
      ),
    );
  }
}

/// Volume slider that drives the engine live and commits on pointer release.
final class _PaneVolume extends StatefulWidget {
  const _PaneVolume({
    required this.value,
    required this.semanticLabel,
    required this.onChanged,
    required this.onCommitted,
  });

  final double value;
  final String semanticLabel;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onCommitted;

  @override
  State<_PaneVolume> createState() => _PaneVolumeState();
}

final class _PaneVolumeState extends State<_PaneVolume> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final value = (_dragging ?? widget.value).clamp(0.0, 1.0);
    return DsSlider(
      value: value,
      semanticLabel: widget.semanticLabel,
      onChanged: (next) {
        setState(() => _dragging = next);
        widget.onChanged(next);
      },
      onChangeEnd: (next) {
        setState(() => _dragging = null);
        widget.onCommitted(next);
      },
    );
  }
}
