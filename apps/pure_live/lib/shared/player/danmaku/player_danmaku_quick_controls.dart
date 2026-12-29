import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/features/settings/danmaku/style/danmaku_style_providers.dart'
    show DanmakuStyleRange, danmakuStyleProvider;
import 'package:pure_live/features/settings/panes/danmaku_panes.dart' show DanmakuStyleSettings;
import 'package:pure_live/features/settings/settings.dart' show DanmakuDisplayMode, playbackSettingsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/player/overlay/player_overlay.dart' show PlayerPanelSlider;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

/// Opens the full advanced danmaku style settings in-place over the active
/// player (live room, VOD, archive, or recording preview) so the user can tune
/// text, effects, layout, performance, and mini-window knobs live without
/// leaving playback.
Future<void> showDanmakuAdvancedPanel(BuildContext context) {
  return showAppPanel<void>(
    context: context,
    builder: (panelContext) => AppPanel(
      title: Text(panelContext.t.settings.navDanmaku),
      child: const Padding(
        padding: EdgeInsets.only(bottom: DsSpace.s12),
        child: DanmakuStyleSettings(initiallyExpanded: true),
      ),
    ),
  );
}

/// The players' compact danmaku settings: display area, font size, opacity,
/// speed, mass-mode toggle, quick reset, and the entry to full advanced
/// settings ([onAdvanced]). The flying-vs-bottom display mode shows only
/// where [showDisplayMode] asks for it — the live room's own seat, the one
/// place a 贴底 strip exists; every other host's words fly, period.
final class PlayerDanmakuQuickControls extends ConsumerWidget {
  /// The controls; [onAdvanced] opens the full danmaku settings.
  const PlayerDanmakuQuickControls({
    required this.onWake,
    required this.onAdvanced,
    this.dark = true,
    this.showDisplayMode = false,
    super.key,
  });

  /// Runs as the viewer touches a slider: the host's own wake, so the
  /// chrome stays up while the sliders move.
  final VoidCallback onWake;

  /// Opens the full danmaku advanced settings panel.
  final VoidCallback onAdvanced;

  /// Whether the seat is the player's dark plate (over the picture, the
  /// door's plate) — white inks. False reads the app theme's own inks: the
  /// windowed rail's light seat.
  final bool dark;

  /// Whether this seat offers the flying-vs-bottom dial at all. The live
  /// room is the only surface with a bottom strip, so only it asks.
  final bool showDisplayMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final style = ref.watch(danmakuStyleProvider);
    final controller = ref.read(danmakuStyleProvider.notifier);
    final playback = ref.watch(playbackSettingsProvider);
    final playbackController = ref.read(playbackSettingsProvider.notifier);
    // The plate's own inks: white over the picture and the door's plate,
    // the theme's own on the windowed rail's light seat.
    final ink = dark ? OnVideoColors.foreground : colors.text;
    final inkMuted = dark ? OnVideoColors.inkMuted : colors.textMuted;
    final inkHover = dark ? OnVideoColors.inkHover : colors.hover;
    final labelStyle = theme.typography.caption.copyWith(color: inkMuted);

    PlayerPanelSlider slider({
      required String label,
      required String value,
      required double current,
      required double min,
      required double max,
      required ValueChanged<double> set,
      int? divisions,
      String Function(double)? formatter,
    }) => PlayerPanelSlider(
      label: label,
      value: value,
      current: current,
      min: min,
      max: max,
      divisions: divisions,
      formatter: formatter,
      dark: dark,
      onChanged: (next) {
        onWake();
        set(next);
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        if (showDisplayMode) ...[
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s6,
            children: [
              Text(t.settings.danmakuDisplayMode, style: labelStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
              DsSegmentedControl<DanmakuDisplayMode>(
                value: playback.danmakuDisplayMode,
                semanticLabel: t.settings.danmakuDisplayMode,
                style: dark
                    ? DsSegmentedControlStyle(
                        height: 30,
                        trackColor: OnVideoColors.inkHover,
                        thumbColor: OnVideoColors.foreground.withValues(alpha: 0.22),
                        foreground: OnVideoColors.inkMuted,
                        selected: DsSegmentedControlStyle(
                          foreground: OnVideoColors.foreground,
                          thumbColor: OnVideoColors.foreground.withValues(alpha: 0.34),
                        ),
                        hovered: const DsSegmentedControlStyle(foreground: OnVideoColors.foreground),
                      )
                    : const DsSegmentedControlStyle(height: 30),
                segments: [
                  DsSegment(value: DanmakuDisplayMode.overlay, label: Text(t.settings.danmakuDisplayModeOverlay)),
                  DsSegment(value: DanmakuDisplayMode.bottom, label: Text(t.settings.danmakuDisplayModeBottom)),
                ],
                onChanged: (value) {
                  onWake();
                  unawaited(playbackController.setDanmakuDisplayMode(value));
                },
              ),
            ],
          ),
        ],
        slider(
          label: t.settings.styleArea,
          value: '${(style.area * 100).round()}%',
          current: style.area,
          min: DanmakuStyleRange.areaMin,
          max: DanmakuStyleRange.areaMax,
          divisions: DanmakuStyleRange.areaDivisions,
          // The readout's own words, not a bare 0..1 number, for the reader.
          formatter: (value) => '${(value * 100).round()}%',
          set: (value) => unawaited(controller.setArea(value)),
        ),
        slider(
          label: t.settings.styleFontSize,
          value: '${style.fontSize.toStringAsFixed(0)} px',
          current: style.fontSize,
          min: DanmakuStyleRange.fontSizeMin,
          max: DanmakuStyleRange.fontSizeMax,
          formatter: (value) => '${value.toStringAsFixed(0)} px',
          set: (value) => unawaited(controller.setFontSize(value)),
        ),
        slider(
          label: t.settings.styleOpacity,
          value: '${(style.opacity * 100).round()}%',
          current: style.opacity,
          min: DanmakuStyleRange.opacityMin,
          max: DanmakuStyleRange.opacityMax,
          formatter: (value) => '${(value * 100).round()}%',
          set: (value) => unawaited(controller.setOpacity(value)),
        ),
        slider(
          label: t.settings.styleSpeed,
          value: '${style.baseSpeed.round()} px/s',
          current: style.baseSpeed,
          min: DanmakuStyleRange.speedMin,
          max: DanmakuStyleRange.speedMax,
          formatter: (value) => '${value.round()} px/s',
          set: (value) => unawaited(controller.setBaseSpeed(value)),
        ),
        Row(
          spacing: DsSpace.s8,
          children: [
            Expanded(
              child: Text(t.settings.styleMassMode, style: labelStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            DsSwitch(
              value: style.massMode,
              onChanged: (value) {
                onWake();
                unawaited(controller.setMassMode(value: value));
              },
            ),
          ],
        ),
        Container(height: 1, color: inkHover),
        Row(
          spacing: DsSpace.s8,
          children: [
            DsPressable(
              semanticLabel: t.settings.styleReset,
              onPressed: () {
                onWake();
                unawaited(controller.reset());
              },
              builder: (context, states, _) {
                final hovered = states.contains(WidgetState.hovered);
                final focused = states.contains(WidgetState.focused);
                return Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
                  decoration: BoxDecoration(color: hovered ? inkHover : null, borderRadius: BorderRadius.circular(6)),
                  // The keyboard's place, the panels' own ring: the pressed
                  // chip and the hovered one must not read as each other.
                  foregroundDecoration: focused ? BoxDecoration(border: Border.all(color: ink, width: 2)) : null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s4,
                    children: [
                      DsIcon(DsIcons.rotateCw, size: 13, color: inkMuted),
                      Text(t.settings.styleReset, style: labelStyle),
                    ],
                  ),
                );
              },
            ),
            const Spacer(),
            DsPressable(
              semanticLabel: t.settings.styleAdvanced,
              onPressed: onAdvanced,
              builder: (context, states, _) {
                final hovered = states.contains(WidgetState.hovered);
                final focused = states.contains(WidgetState.focused);
                return Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
                  decoration: BoxDecoration(color: hovered ? inkHover : null, borderRadius: BorderRadius.circular(6)),
                  foregroundDecoration: focused ? BoxDecoration(border: Border.all(color: ink, width: 2)) : null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s4,
                    children: [
                      Text(
                        t.settings.styleAdvanced,
                        style: theme.typography.caption.copyWith(color: ink, fontWeight: FontWeight.w500),
                      ),
                      DsIcon(DsIcons.chevronRight, size: 14, color: inkMuted),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}
