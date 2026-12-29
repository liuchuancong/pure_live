import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show KeyDownEvent, KeyRepeatEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/navigation/shell_navigation.dart' show pushFromOverlay;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/eq/bilimusic_eq.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/settings/bilimusic_settings.dart';
import 'package:pure_live/modules/music/pages/music_settings_pane.dart' show MusicEqPane;
import 'package:pure_live/modules/music/playback/eq/config/music_eq_config.dart';
import 'package:pure_live/modules/music/playback/eq/presets/music_eq_custom_presets.dart';
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart' show kMusicRates;
import 'package:pure_live/shared/shared.dart' show playerRateLabel;
import 'package:pure_live/shared/widgets/app_panel.dart';

const double kBiliEqBandGainMin = kMusicEqMinGain;
const double kBiliEqBandGainMax = kMusicEqMaxGain;

String _bandAxisLabel(double frequency) =>
    frequency >= 1000 ? '${(frequency / 1000).toStringAsFixed(0)}k' : frequency.toStringAsFixed(0);

/// Opens BiliMusic's own complete EQ editor in an `AppPanel` (above a player
/// Dock or mini bar when [bottomClearance] is passed). Never pushes the LX
/// Music EQ centre while `followMusicEq` is off — edits apply to the chain
/// BiliMusic's engine actually runs and are audible immediately.
Future<void> showBiliMusicEqPanel(BuildContext context, {double bottomClearance = 0, bool avoidCaption = true}) {
  final t = context.t;
  return showAppPanel<void>(
    context: context,
    builder: (panelContext) => AppPanel(
      title: Text(t.bilimusic.eqFullCurve),
      minChildHeight: 0,
      bottomClearance: bottomClearance,
      avoidCaption: avoidCaption,
      child: const BiliMusicEqPanel(),
    ),
  );
}

/// Complete B站音乐 sound-effects editor: master switch, `followMusicEq`
/// switch (choosing which chain is live and edited), built-in & custom presets,
/// 10-band graphic EQ (5+5 two-page split below 480px inner width so each band
/// stays ≥52px wide), preamp, enhancement chain, playback rate & pitch rule.
final class BiliMusicEqPanel extends ConsumerStatefulWidget {
  const BiliMusicEqPanel({this.showSpeedSection = true, super.key});

  final bool showSpeedSection;

  @override
  ConsumerState<BiliMusicEqPanel> createState() => _BiliMusicEqPanelState();
}

final class _BiliMusicEqPanelState extends ConsumerState<BiliMusicEqPanel> {
  bool _highBandPage = false;
  int _selectedBand = 2;

  Future<void> _update(MusicEqConfig next) async {
    if (ref.read(biliMusicSettingsProvider).followMusicEq) {
      await ref.read(musicEqProvider.notifier).update(next);
    } else {
      await ref.read(biliMusicEqProvider.notifier).update(next);
    }
  }

  Future<void> _preset(MusicEqPreset preset) async {
    if (ref.read(biliMusicSettingsProvider).followMusicEq) {
      await ref.read(musicEqProvider.notifier).applyPreset(preset);
    } else {
      await ref.read(biliMusicEqProvider.notifier).applyPreset(preset);
    }
  }

  Future<void> _customPreset(MusicCustomEqPreset preset) async {
    if (ref.read(biliMusicSettingsProvider).followMusicEq) {
      await ref.read(musicEqProvider.notifier).applyCustomPreset(preset);
    } else {
      await ref.read(biliMusicEqProvider.notifier).applyCustomPreset(preset);
    }
  }

  Future<void> _effect(String id, {bool? enabled, double? amount}) async {
    if (ref.read(biliMusicSettingsProvider).followMusicEq) {
      await ref.read(musicEqProvider.notifier).setEffect(id, enabled: enabled, amount: amount);
    } else {
      await ref.read(biliMusicEqProvider.notifier).setEffect(id, enabled: enabled, amount: amount);
    }
  }

  Future<void> _reset() async {
    if (ref.read(biliMusicSettingsProvider).followMusicEq) {
      await ref.read(musicEqProvider.notifier).reset();
    } else {
      await ref.read(biliMusicEqProvider.notifier).reset();
    }
  }

  void _setBandGain(int band, double gain) {
    final eq = ref.read(biliMusicSettingsProvider).followMusicEq
        ? ref.read(musicEqProvider)
        : ref.read(biliMusicEqProvider);
    final gains = List<double>.of(eq.gains);
    gains[band] = gain.clamp(kMusicEqMinGain, kMusicEqMaxGain);
    unawaited(_update(eq.copyWith(gains: gains, clearPreset: true)));
  }

  String _fxTitle(Translations t, String id) => switch (id) {
    'loudness' => t.music.eqFxLoudness,
    'bass' => t.music.eqFxBass,
    'vocal' => t.music.eqFxVocal,
    'width' => t.music.eqFxWidth,
    'surround' => t.music.eqFxSurround,
    _ => t.music.eqFxDynamics,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final follow = ref.watch(biliMusicSettingsProvider.select((s) => s.followMusicEq));
    final eq = ref.watch(follow ? musicEqProvider : biliMusicEqProvider);
    final custom = ref.watch(musicCustomPresetsProvider);
    final rateState = ref.watch(
      biliMusicPlaybackProvider.select((s) => (rate: s.rate, preservesPitch: s.preservesPitch)),
    );
    final playback = ref.read(biliMusicPlaybackProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.audioLines),
              title: Text(t.music.eqEnabled),
              description: Text(t.music.eqEnabledDesc),
              trailing: DsSwitch(
                value: eq.enabled,
                semanticLabel: t.music.eqEnabled,
                onChanged: (value) => unawaited(_update(eq.copyWith(enabled: value))),
              ),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.link2),
              title: Text(t.bilimusic.settingsFollowMusicEq),
              description: Text(follow ? t.bilimusic.effectsFollowingMusic : t.bilimusic.effectsIndependent),
              trailing: DsSwitch(
                value: follow,
                semanticLabel: t.bilimusic.settingsFollowMusicEq,
                onChanged: (value) => ref.read(biliMusicSettingsProvider.notifier).setFollowMusicEq(value: value),
              ),
            ),
          ],
        ),
        if (follow)
          Text(
            t.bilimusic.settingsFollowMusicEqDesc,
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          ),

        // Presets
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    t.music.eqPreset,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.labelStrong.copyWith(color: colors.text),
                  ),
                ),
                DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.music.eqReset,
                  onPressed: eq.enabled ? () => unawaited(_reset()) : null,
                  child: Text(t.music.eqReset),
                ),
              ],
            ),
            Wrap(
              spacing: DsSpace.s6,
              runSpacing: DsSpace.s6,
              children: [
                for (final preset in kMusicEqPresets)
                  DsChip(
                    label: Text(MusicEqPane.presetLabel(t, preset)),
                    selected: eq.presetId == preset.id,
                    onChanged: eq.enabled ? (_) => unawaited(_preset(preset)) : null,
                  ),
                for (final mine in custom)
                  DsChip(
                    label: Text(mine.name),
                    selected: eq.presetId == '$kMusicCustomPresetPrefix${mine.id}',
                    onChanged: eq.enabled ? (_) => unawaited(_customPreset(mine)) : null,
                  ),
              ],
            ),
          ],
        ),

        // 10-band EQ curve: 10 columns >= 480, two 5-band pages below 480.
        LayoutBuilder(
          builder: (context, constraints) {
            final split = constraints.maxWidth < 480;
            final firstBand = split && _highBandPage ? 5 : 0;
            final bandCount = split ? 5 : 10;
            final indices = [for (var i = 0; i < bandCount; i++) firstBand + i];
            final selectedBand = _selectedBand >= firstBand && _selectedBand < firstBand + bandCount
                ? _selectedBand
                : firstBand;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s8,
              children: [
                if (split)
                  DsSegmentedControl<bool>(
                    value: _highBandPage,
                    onChanged: eq.enabled
                        ? (high) => setState(() {
                            _highBandPage = high;
                            _selectedBand = high ? 5 : 0;
                          })
                        : null,
                    segments: [
                      DsSegment(
                        value: false,
                        label: Text(t.bilimusic.eqBandLow, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      DsSegment(
                        value: true,
                        label: Text(t.bilimusic.eqBandHigh, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  )
                else
                  Text(
                    t.bilimusic.eqFullCurve,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.labelStrong.copyWith(color: colors.text),
                  ),
                Opacity(
                  opacity: eq.enabled ? 1 : 0.45,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final band in indices) ...[
                        if (band != indices.first) const SizedBox(width: DsSpace.s4),
                        Expanded(
                          child: _EqBandColumn(
                            frequency: kMusicEqFrequencies[band],
                            gain: eq.gains[band].clamp(kBiliEqBandGainMin, kBiliEqBandGainMax),
                            enabled: eq.enabled,
                            selected: _selectedBand == band,
                            onSelected: () => setState(() => _selectedBand = band),
                            onChanged: (gain) => _setBandGain(band, gain),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (eq.enabled)
                  Text(
                    t.bilimusic.eqBandAdjustHint,
                    style: theme.typography.caption.copyWith(color: colors.textSubtle),
                  ),
                // Selected band's precise horizontal slider (also works with TV arrows).
                Row(
                  spacing: DsSpace.s8,
                  children: [
                    SizedBox(
                      width: 44,
                      child: Text(
                        '${_bandAxisLabel(kMusicEqFrequencies[selectedBand])}Hz',
                        maxLines: 1,
                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                      ),
                    ),
                    Expanded(
                      child: DsSlider(
                        value: eq.gains[selectedBand].clamp(kBiliEqBandGainMin, kBiliEqBandGainMax),
                        min: kBiliEqBandGainMin,
                        max: kBiliEqBandGainMax,
                        semanticLabel:
                            '${t.music.eqCenterBands} ${_bandAxisLabel(kMusicEqFrequencies[selectedBand])}Hz',
                        semanticFormatter: (value) => '${value.toStringAsFixed(1)} dB',
                        onChanged: eq.enabled ? (value) => _setBandGain(selectedBand, value) : null,
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '${eq.gains[selectedBand] >= 0 ? '+' : ''}${eq.gains[selectedBand].toStringAsFixed(1)}',
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.text)),
                      ),
                    ),
                  ],
                ),
                Row(
                  spacing: DsSpace.s8,
                  children: [
                    SizedBox(
                      width: 56,
                      child: Text(
                        t.music.eqPreamp,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                      ),
                    ),
                    Expanded(
                      child: DsSlider(
                        value: eq.preampDb.clamp(kMusicEqMinPreamp, kMusicEqMaxPreamp),
                        min: kMusicEqMinPreamp,
                        max: kMusicEqMaxPreamp,
                        semanticLabel: t.music.eqPreamp,
                        semanticFormatter: (value) => '${value.toStringAsFixed(1)} dB',
                        onChanged: eq.enabled ? (value) => unawaited(_update(eq.copyWith(preampDb: value))) : null,
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '${eq.preampDb >= 0 ? '+' : ''}${eq.preampDb.toStringAsFixed(1)}',
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.text)),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),

        // Enhancement effects
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Text(t.music.eqFxSection, style: theme.typography.labelStrong.copyWith(color: colors.text)),
            for (final id in kMusicFxOrder)
              _EffectRow(
                title: _fxTitle(t, id),
                enabled: eq.effectOf(id).enabled,
                masterOn: eq.enabled,
                amount: eq.effectOf(id).amount,
                showAmount: id != 'loudness' && id != 'surround',
                onToggle: (on) => unawaited(_effect(id, enabled: on)),
                onAmount: (value) => unawaited(_effect(id, amount: value)),
              ),
          ],
        ),

        if (widget.showSpeedSection)
          DsListSection(
            children: [
              DsListRow(
                leading: const DsIcon(DsIcons.gauge),
                title: Text(t.bilimusic.rateLabel),
                trailing: SizedBox(
                  width: 108,
                  child: DsSelect<double>(
                    value: kMusicRates.contains(rateState.rate) ? rateState.rate : 1,
                    options: [
                      for (final rate in kMusicRates) DsSelectOption(value: rate, label: playerRateLabel(rate)),
                    ],
                    onChanged: (value) {
                      if (value != null) unawaited(playback.setRate(value));
                    },
                  ),
                ),
              ),
              DsListRow(
                leading: const DsIcon(DsIcons.music),
                title: Text(t.bilimusic.preservesPitch),
                trailing: DsSwitch(
                  value: rateState.preservesPitch,
                  semanticLabel: t.bilimusic.preservesPitch,
                  onChanged: (value) => unawaited(playback.setPreservesPitch(value: value)),
                ),
              ),
            ],
          ),

        // Global EQ centre is only linked when followMusicEq is on — then
        // /music/effects edits musicEqProvider, the exact chain B站 runs.
        if (follow)
          Row(
            children: [
              Expanded(
                child: Text(
                  t.bilimusic.eqOpenGlobalCenter,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ),
              const SizedBox(width: DsSpace.s8),
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                // pushFromOverlay closes the open panel modals itself and
                // pushes once after they finish popping (no manual double pop).
                onPressed: () => pushFromOverlay(context, RouteNames.musicEffects),
                child: Text(t.bilimusic.openEqCenter),
              ),
            ],
          ),
      ],
    );
  }
}

/// One vertical band: drag up/down anywhere on its column (never a tap-to-jump
/// slider), double-tap to zero, arrow keys / TV remote up/down step 0.5 dB,
/// with a visible focus ring and dB readout.
final class _EqBandColumn extends StatefulWidget {
  const _EqBandColumn({
    required this.frequency,
    required this.gain,
    required this.enabled,
    required this.selected,
    required this.onSelected,
    required this.onChanged,
  });

  final double frequency;
  final double gain;
  final bool enabled;
  final bool selected;
  final VoidCallback onSelected;
  final ValueChanged<double> onChanged;

  @override
  State<_EqBandColumn> createState() => _EqBandColumnState();
}

final class _EqBandColumnState extends State<_EqBandColumn> {
  bool _focused = false;

  String get _freqText => widget.frequency >= 1000
      ? '${(widget.frequency / 1000).toStringAsFixed(0)}k'
      : widget.frequency.toStringAsFixed(0);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!widget.enabled) return KeyEventResult.ignored;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    // Only vertical arrows step gain; Left/Right stay with D-pad focus travel.
    if (key == LogicalKeyboardKey.arrowUp) {
      widget.onChanged((widget.gain + 0.5).clamp(kBiliEqBandGainMin, kBiliEqBandGainMax));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      widget.onChanged((widget.gain - 0.5).clamp(kBiliEqBandGainMin, kBiliEqBandGainMax));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final ratio = ((widget.gain - kBiliEqBandGainMin) / (kBiliEqBandGainMax - kBiliEqBandGainMin)).clamp(0.0, 1.0);

    return Focus(
      canRequestFocus: widget.enabled,
      onFocusChange: (focused) => setState(() => _focused = focused),
      onKeyEvent: _onKey,
      child: DsFocusRing(
        focused: _focused,
        borderRadius: BorderRadius.circular(theme.radii.control(8)),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? widget.onSelected : null,
          onVerticalDragUpdate: widget.enabled
              ? (details) {
                  widget.onSelected();
                  widget.onChanged((widget.gain - details.delta.dy / 4).clamp(kBiliEqBandGainMin, kBiliEqBandGainMax));
                }
              : null,
          onDoubleTap: widget.enabled
              ? () {
                  widget.onSelected();
                  widget.onChanged(0);
                }
              : null,
          child: Container(
            decoration: DsBoxDecoration(
              color: widget.selected ? colors.accentTint : colors.surface,
              borderRadius: BorderRadius.circular(theme.radii.control(8)),
            ),
            padding: const EdgeInsets.symmetric(vertical: DsSpace.s6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${widget.gain >= 0 ? '+' : ''}${widget.gain.toStringAsFixed(1)}',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.numeric(
                    theme.typography.caption.copyWith(color: widget.selected ? colors.accentText : colors.textMuted),
                  ),
                ),
                const SizedBox(height: DsSpace.s4),
                SizedBox(
                  height: 92,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final h = box.maxHeight;
                      final centerY = h / 2;
                      final knobY = (1 - ratio) * h;
                      final top = knobY < centerY ? knobY : centerY;
                      final barH = (knobY - centerY).abs().clamp(1.0, h);
                      return Stack(
                        children: [
                          Positioned(
                            left: 12,
                            right: 12,
                            top: centerY - 0.5,
                            height: 1,
                            child: ColoredBox(color: colors.border),
                          ),
                          Positioned(
                            left: (box.maxWidth - 4) / 2,
                            top: top,
                            width: 4,
                            height: barH,
                            child: ColoredBox(color: widget.enabled ? colors.accent : colors.textSubtle),
                          ),
                          Positioned(
                            left: 6,
                            right: 6,
                            top: (knobY - 8).clamp(0.0, h - 16),
                            height: 16,
                            child: DecoratedBox(
                              decoration: DsBoxDecoration(
                                color: widget.enabled ? colors.accent : colors.textSubtle,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: DsSpace.s4),
                Text(
                  _freqText,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _EffectRow extends StatelessWidget {
  const _EffectRow({
    required this.title,
    required this.enabled,
    required this.masterOn,
    required this.amount,
    required this.showAmount,
    required this.onToggle,
    required this.onAmount,
  });

  final String title;
  final bool enabled;
  final bool masterOn;
  final double amount;
  final bool showAmount;
  final ValueChanged<bool> onToggle;
  final ValueChanged<double> onAmount;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final live = masterOn && enabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s4,
      children: [
        Row(
          spacing: DsSpace.s8,
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.copyWith(color: colors.text),
              ),
            ),
            DsSwitch(value: enabled, semanticLabel: title, onChanged: masterOn ? onToggle : null),
          ],
        ),
        if (showAmount && enabled)
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: DsSlider(
                  value: amount.clamp(0.0, 1.0),
                  semanticLabel: title,
                  semanticFormatter: (value) => '${(value * 100).round()}%',
                  onChanged: live ? onAmount : null,
                ),
              ),
              SizedBox(
                width: 40,
                child: Text(
                  '${(amount * 100).round()}%',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
