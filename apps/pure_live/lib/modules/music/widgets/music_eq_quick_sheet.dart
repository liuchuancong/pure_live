import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;

import 'package:pure_live/app/app.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/controller/playback/eq/music_eq_config.dart';
import 'package:pure_live/modules/music/controller/playback/eq/music_eq_custom_presets.dart';
import 'package:pure_live/modules/music/controller/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/controller/playback/music_playback_settings.dart'
    show musicPlaybackSettingsProvider;
import 'package:pure_live/modules/music/pages/music_settings_pane.dart' show MusicEqPane;
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart' show kMusicRates;
import 'package:pure_live/shared/shared.dart' show playerRateLabel;

/// The sound quick panel: the things a listener tweaks while a song plays —
/// the volume, the EQ master bypass and the presets, the low/presence pair
/// and the speed — all without leaving the page under it.
///
/// The bar's waveform button raises this instead of pushing the whole effect
/// centre: tuning a chain lives on its own page, but "a little less bass,
/// then back to 平直" is a five-second errand and a pushed page buries the
/// page the viewer was reading. The full centre stays one link away at the
/// panel's foot. The volume rides here too because the bar only fits its
/// slider at the expanded width — below it this panel is the one place
/// every width can still reach the loudness.
final class MusicEqQuickSheet extends ConsumerWidget {
  /// The quick panel.
  const MusicEqQuickSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final eq = ref.watch(musicEqProvider);
    final controller = ref.read(musicEqProvider.notifier);
    final custom = ref.watch(musicCustomPresetsProvider);
    final applyFailed = ref.watch(musicEqApplyFailedProvider);
    final rate = ref.watch(musicPlayerProvider.select((state) => state.rate));
    final playback = ref.watch(musicPlaybackSettingsProvider);
    final volume = ref.watch(musicPlayerProvider.select((state) => state.volume));
    final muted = ref.watch(musicPlayerProvider.select((state) => state.muted));
    final player = ref.read(musicPlayerProvider.notifier);

    Widget presetChip(
      String label, {
      required bool selected,
      VoidCallback? onPressed,
      DsIconData icon = DsIcons.waves,
    }) => DsChip(
      // The icon rides `leading`, so the chip's own foreground ink colours
      // it and the selected state's check takes its place — a hand-picked
      // accent beside the check read as two competing marks.
      leading: DsIcon(icon, size: 13),
      // A saved custom name can be long (the save dialog does not cap
      // it); the chip shrinks the text, it never overflows.
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      selected: selected,
      onChanged: eq.enabled && onPressed != null ? (_) => onPressed() : null,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        // The volume first: the loudness is not an effect — it never dims
        // with the bypass, and the bar only carries the slider at the
        // expanded width, so this row is what keeps the promise that no
        // width leaves a control unreachable. Dragging out of a mute says
        // "I want to hear it" — the drag unmutes past zero, exactly as the
        // bar's own slider does.
        DsListSection(
          children: [
            _quickSliderRow(
              context,
              icon: muted ? DsIcons.volumeOff : DsIcons.volume1,
              title: t.player.volume,
              value: muted ? 0 : volume,
              readout: muted ? t.player.mute : '${(volume * 100).round()}%',
              // The visible figure is a percentage, so the spoken one is too —
              // the bar's own slider speaks the same words.
              semanticFormatter: (value) => '${(value * 100).round()}%',
              live: true,
              onChanged: (value) async {
                await player.setVolume(value);
                if (muted && value > 0) await player.setMuted(muted: false);
              },
            ),
          ],
        ),

        // The master bypass first among the effects: everything below is
        // dead when it is off, and the honesty rule says so the moment the
        // engine refused.
        DsListSection(
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.audioLines),
              title: Text(t.music.eqEnabled),
              description: Text(t.music.eqEnabledDesc),
              trailing: DsSwitch(
                value: eq.enabled,
                semanticLabel: t.music.eqEnabled,
                onChanged: (value) => unawaited(controller.update(eq.copyWith(enabled: value))),
              ),
            ),
          ],
        ),
        if (applyFailed)
          Text(t.music.eqApplyFailed, style: theme.typography.caption.copyWith(color: colors.danger.text)),

        // The presets as one wrapping row of chips: the curve a listener
        // wants is usually a named one, not a hand-tuned board.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Text(t.music.eqCenterRecommended, style: theme.typography.label.copyWith(color: colors.textMuted)),
            Wrap(
              spacing: DsSpace.s6,
              runSpacing: DsSpace.s6,
              children: [
                for (final preset in kMusicEqPresets)
                  presetChip(
                    MusicEqPane.presetLabel(t, preset),
                    selected: eq.presetId == preset.id,
                    onPressed: () => unawaited(controller.applyPreset(preset)),
                  ),
                for (final mine in custom)
                  presetChip(
                    mine.name,
                    icon: DsIcons.star,
                    selected: eq.presetId == '$kMusicCustomPresetPrefix${mine.id}',
                    onPressed: () => unawaited(controller.applyCustomPreset(mine)),
                  ),
              ],
            ),
          ],
        ),

        // The two strengths the ear reaches for mid-song, with their figures.
        // The master bypass dims and deadens them along with everything else
        // (`live: eq.enabled` gates the drag, and the engine ignores effect
        // writes while it is off); the effect's own switch is not an extra
        // gate — once the bypass is on, the drag re-enables the effect itself
        // (`setEffect(enabled: true)`), no detour through the effects centre.
        DsListSection(
          children: [
            _quickSliderRow(
              context,
              icon: DsIcons.volume1,
              title: t.music.eqFxBass,
              value: eq.effectOf('bass').amount,
              // Zero reads bare — the ten-band board's rule for its figures.
              readout:
                  '${eq.effectOf('bass').amount * 8 > 0 ? '+' : ''}${(eq.effectOf('bass').amount * 8).toStringAsFixed(1)} dB',
              // The visible figure is dB, so the spoken figure must be too —
              // the default reads the raw 0..1 as a percentage.
              semanticFormatter: (value) => '${value * 8 > 0 ? '+' : ''}${(value * 8).toStringAsFixed(1)} dB',
              live: eq.enabled,
              onChanged: (value) => unawaited(controller.setEffect('bass', enabled: true, amount: value)),
            ),
            _quickSliderRow(
              context,
              icon: DsIcons.mic,
              title: t.music.eqFxVocal,
              value: eq.effectOf('vocal').amount,
              readout:
                  '${eq.effectOf('vocal').amount * 4 > 0 ? '+' : ''}${(eq.effectOf('vocal').amount * 4).toStringAsFixed(1)} dB',
              semanticFormatter: (value) => '${value * 4 > 0 ? '+' : ''}${(value * 4).toStringAsFixed(1)} dB',
              live: eq.enabled,
              onChanged: (value) => unawaited(controller.setEffect('vocal', enabled: true, amount: value)),
            ),
          ],
        ),

        // The speed, the playback preference — in the same menu steps the
        // bar's pill offers, so the two never disagree.
        DsListSection(
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.gauge),
              title: Text(t.music.playbackRate),
              trailing: DsSelect<double>(
                value: rate,
                semanticLabel: t.music.playbackRate,
                options: [for (final step in kMusicRates) DsSelectOption(value: step, label: playerRateLabel(step))],
                onChanged: (value) {
                  if (value != null) unawaited(ref.read(musicPlayerProvider.notifier).setRate(value));
                },
              ),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.music),
              title: Text(t.music.preservesPitch),
              trailing: DsSwitch(
                value: playback.preservesPitch,
                semanticLabel: t.music.preservesPitch,
                onChanged: (value) =>
                    unawaited(ref.read(musicPlaybackSettingsProvider.notifier).setPreservesPitch(value: value)),
              ),
            ),
          ],
        ),

        // The whole room, one link away.
        DsButton(
          variant: DsButtonVariant.secondary,
          leading: const DsIcon(DsIcons.slidersVertical, size: 16),
          onPressed: () {
            Navigator.of(context).pop();
            unawaited(context.push(RouteNames.musicEffects));
          },
          child: Text(t.music.eqCenter),
        ),
      ],
    );
  }

  Widget _quickSliderRow(
    BuildContext context, {
    required DsIconData icon,
    required String title,
    required double value,
    required String readout,
    required bool live,
    required ValueChanged<double> onChanged,
    String Function(double value)? semanticFormatter,
  }) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsListRow(
      leading: DsIcon(icon, color: live ? colors.accent : colors.textMuted),
      title: Text(title),
      description: Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: DsSlider(
              value: value,
              semanticLabel: title,
              semanticFormatter: semanticFormatter,
              onChanged: live ? onChanged : null,
            ),
          ),
          SizedBox(
            width: 68,
            // ScaleDown like the effects centre's readouts: the figure must
            // shrink rather than wrap, or a magnified font folds the dB value
            // onto a second line inside the fixed-width slot.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                readout,
                maxLines: 1,
                textAlign: TextAlign.end,
                style: theme.typography.numeric(
                  theme.typography.caption.copyWith(color: live ? colors.text : colors.textSubtle),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
