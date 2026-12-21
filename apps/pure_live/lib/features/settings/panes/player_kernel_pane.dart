import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/playback/playback/playback_settings_providers.dart'
    show playbackSettingsProvider;
import 'package:pure_live/features/settings/playback/presets/module_player_presets.dart'
    show PlayerModuleScope, availablePresetsForScope, modulePlayerPresetsProvider;
import 'package:pure_live/features/settings/playback/tuning/better_player_tuning.dart'
    show BetterPlayerBuffering, betterPlayerTuningProvider;
import 'package:pure_live/features/settings/playback/tuning/player_tuning.dart';
import 'package:pure_live/features/settings/surface/settings_child_entry.dart' show SettingsChildEntry;
import 'package:pure_live/features/settings/surface/settings_sections.dart' show SettingsSection;
import 'package:pure_live/features/settings/surface/settings_widgets.dart'
    show SettingsChoiceRow, SettingsConfigRow, SettingsSegmentedRow;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/shared.dart' show AppModule, NavigationItem;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode, launchUrl;

/// The player kernel page: the engine in use, its hardware decoding switch,
/// the tuning recipe, and the reset on the section's header. The mpv knob
/// table — outputs, sync, scaling and the engine's own proxy — lives on the
/// advanced subpage so the common rows are not drowned.
final class PlayerKernelPane extends ConsumerStatefulWidget {
  /// The kernel page's content.
  const PlayerKernelPane({super.key});

  @override
  ConsumerState<PlayerKernelPane> createState() => _PlayerKernelPaneState();
}

final class _PlayerKernelPaneState extends ConsumerState<PlayerKernelPane> {
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final settings = ref.watch(playbackSettingsProvider);
    final backends = availablePlayerKernelBackends();
    final selected = ref.watch(playerKernelBackendProvider);
    final tuning = ref.watch(playerTuningProvider);
    final platform = defaultTargetPlatform;
    final mpv = selected == PlayerKernelBackend.mpv;
    final decoders = playerHardwareDecoderOptions(platform);
    final decoder = effectivePlayerHardwareDecoder(tuning.hwdec, platform);
    // The reset sits on the section's own header, beside the name whose
    // rows it restores — the page's top-right corner sat away from them.
    final reset = mpv
        ? DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.rotateCw, size: 16),
            onPressed: () => unawaited(_resetMpvSettings(context, ref)),
            child: Text(t.settings.styleReset),
          )
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          header: Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(child: Text(t.settings.navKernel)),
              ?reset,
            ],
          ),
          children: [
            if (backends.length > 1)
              SettingsSegmentedRow<PlayerKernelBackend>(
                leading: const DsIcon(DsIcons.cpu),
                title: t.settings.engineTitle,
                description: t.settings.engineDesc,
                value: selected,
                options: [for (final backend in backends) (value: backend, label: _engineLabel(t, backend))],
                onChanged: (backend) => unawaited(ref.read(playerKernelBackendProvider.notifier).select(backend)),
              )
            else
              DsListRow(
                leading: const DsIcon(DsIcons.cpu),
                title: Text(t.settings.engineTitle),
                description: Text(t.settings.engineDesc),
                detail: Text(_engineLabel(t, selected)),
              ),
            if (mpv) ...[
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.microchip),
                title: t.settings.hardwareDecoding,
                description: tuning.customOutput
                    ? t.settings.customOutputHardwareTakeover
                    : t.settings.hardwareDecodingDesc,
                control: DsSwitch(
                  value: settings.hardwareDecoding,
                  // Custom output arms the decoder pick and replaces this
                  // switch (reference `custom_output_hwdec`).
                  onChanged: tuning.customOutput
                      ? null
                      : (value) =>
                            unawaited(ref.read(playbackSettingsProvider.notifier).setHardwareDecoding(value: value)),
                ),
              ),
              if (tuning.customOutput)
                SettingsChoiceRow<String>(
                  leading: const DsIcon(DsIcons.circuitBoard),
                  title: t.settings.hardwareDecoder,
                  description: tuning.preset.lockedOutputKeys.contains('hwdec')
                      ? '${t.settings.playerOutputLockedByPreset} · ${t.settings.hardwareDecoderDesc}'
                      : t.settings.hardwareDecoderDesc,
                  value: decoder,
                  options: [
                    for (final value in decoders) DsSelectOption(value: value, label: _hardwareDecoderLabel(t, value)),
                  ],
                  onChanged: (value) => unawaited(ref.read(playerTuningProvider.notifier).setHwdec(value)),
                ),
            ],
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.power),
              title: t.settings.forceDestroy,
              description: t.settings.forceDestroyDesc,
              control: DsSwitch(
                value: tuning.forceDestroy,
                onChanged: (value) => unawaited(ref.read(playerTuningProvider.notifier).setForceDestroy(value: value)),
              ),
            ),
          ],
        ),
        if (mpv)
          const _PlayerPresetSection()
        else
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s20),
            child: Text(
              t.settings.playerAdvancedRequiresMpv,
              style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
            ),
          ),
        DsListSection(
          header: Text(t.settings.settingsMore),
          children: [
            // The advanced entry names what the engine in use offers: the
            // mpv table keeps its own wording, Better Player carries its
            // buffering and cache rows.
            SettingsChildEntry(
              child: SettingsSection.kernelAdvanced,
              description: mpv ? null : t.settings.betterPlayerAdvancedDescription,
            ),
            const SettingsChildEntry(child: SettingsSection.playerGuide),
          ],
        ),
      ],
    );
  }
}

/// The kernel's advanced subpage, per engine: mpv's output, sync, scaling
/// and decoder rows, or Better Player's own buffering, cache and rotation.
/// Both engines' streams route through the app's network proxy, so there is
/// no player-specific one.
final class PlayerKernelAdvancedPane extends ConsumerWidget {
  /// The advanced page's content.
  const PlayerKernelAdvancedPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final mpv = ref.watch(playerKernelBackendProvider) == PlayerKernelBackend.mpv;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        if (mpv) const _PlayerAdvancedSection() else const _BetterPlayerAdvancedSection(),
        if (!mpv)
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s20),
            child: Text(
              t.settings.betterPlayerAdvancedNote,
              style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
            ),
          ),
      ],
    );
  }
}

/// The Better Player kernel's own rows: the buffering recipe, the network
/// sources' disk cache and the decoded picture's rotation. Deliberately
/// short — the fit, the background lifecycle, the screen sleep and the
/// fullscreen orientation are the app's own machinery, and the engine's
/// remaining configuration either has no app-facing place or is already
/// managed, so nothing invented is shown here.
final class _BetterPlayerAdvancedSection extends ConsumerWidget {
  const _BetterPlayerAdvancedSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final tuning = ref.watch(betterPlayerTuningProvider);
    return DsListSection(
      header: Text(t.settings.betterPlayerAdvanced),
      children: [
        SettingsChoiceRow<BetterPlayerBuffering>(
          leading: const DsIcon(DsIcons.circleGauge),
          title: t.settings.betterPlayerBuffering,
          description: t.settings.betterPlayerBufferingDesc,
          value: tuning.buffering,
          options: [
            for (final value in BetterPlayerBuffering.values)
              DsSelectOption(
                value: value,
                label: switch (value) {
                  BetterPlayerBuffering.standard => t.settings.betterPlayerBufferingStandard,
                  BetterPlayerBuffering.lowLatency => t.settings.betterPlayerBufferingLowLatency,
                  BetterPlayerBuffering.large => t.settings.betterPlayerBufferingLarge,
                },
              ),
          ],
          onChanged: (value) => unawaited(ref.read(betterPlayerTuningProvider.notifier).setBuffering(value)),
        ),
        SettingsConfigRow(
          leading: const DsIcon(DsIcons.database),
          title: t.settings.betterPlayerCache,
          description: t.settings.betterPlayerCacheDesc,
          control: DsSwitch(
            semanticLabel: t.settings.betterPlayerCache,
            value: tuning.cache,
            onChanged: (value) => unawaited(ref.read(betterPlayerTuningProvider.notifier).setCache(value: value)),
          ),
        ),
        SettingsChoiceRow<int>(
          leading: const DsIcon(DsIcons.rotateCw),
          title: t.settings.betterPlayerRotation,
          description: t.settings.betterPlayerRotationDesc,
          value: tuning.rotation,
          options: const [
            DsSelectOption(value: 0, label: '0°'),
            DsSelectOption(value: 90, label: '90°'),
            DsSelectOption(value: 180, label: '180°'),
            DsSelectOption(value: 270, label: '270°'),
          ],
          onChanged: (value) => unawaited(ref.read(betterPlayerTuningProvider.notifier).setRotation(value)),
        ),
      ],
    );
  }
}

/// The tuning recipes, per playback scope: the viewer first picks which
/// scene to tune (live room, IPTV, VOD, Hongguo), then the recipe that
/// scope plays with — a scope only lists recipes that fit it, so the VOD
/// scopes never see the seek-hostile low-latency recipe. The one-click
/// actions below still set every fitting scope at once, beside their
/// global output side.
final class _PlayerPresetSection extends ConsumerStatefulWidget {
  const _PlayerPresetSection();

  @override
  ConsumerState<_PlayerPresetSection> createState() => _PlayerPresetSectionState();
}

final class _PlayerPresetSectionState extends ConsumerState<_PlayerPresetSection> {
  PlayerModuleScope _scope = PlayerModuleScope.live;

  @override
  void initState() {
    super.initState();
    // The scope opens on the module the viewer came from: tuning the scene
    // in use, not the live room by default.
    _scope = _presetScopeOf(ref.read(selectedNavItemProvider));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final presets = ref.watch(modulePlayerPresetsProvider);
    final available = availablePresetsForScope(_scope);
    final active = presets[_scope] ?? PlayerPresetId.balanced;
    return DsListSection(
      header: Text(t.settings.playerPresets),
      children: [
        SettingsChoiceRow<PlayerModuleScope>(
          leading: const DsIcon(DsIcons.layers),
          title: t.settings.presetScopeRowTitle,
          description: t.settings.presetScopeRowDesc,
          value: _scope,
          options: [
            for (final scope in PlayerModuleScope.values)
              DsSelectOption(
                value: scope,
                label: switch (scope) {
                  PlayerModuleScope.live => t.settings.presetScopeLive,
                  PlayerModuleScope.iptv => t.settings.presetScopeIptv,
                  PlayerModuleScope.vod => t.settings.presetScopeVod,
                  PlayerModuleScope.hongguo => t.settings.presetScopeHongguo,
                },
              ),
          ],
          onChanged: (scope) => setState(() => _scope = scope),
        ),
        SettingsChoiceRow<PlayerPresetId>(
          leading: DsIcon(_presetIcon(active)),
          title: t.settings.preset,
          // The chosen recipe's own explanation rides on the row, so the
          // picker never hides what applying it would do.
          description: _presetDescription(t, active),
          // A recipe restored from another platform's backup is named but
          // not offered: it stays visible until something available is picked.
          value: available.contains(active) ? active : null,
          placeholder: _presetName(t, active),
          options: [for (final preset in available) DsSelectOption(value: preset, label: _presetName(t, preset))],
          onChanged: (preset) {
            ref.read(modulePlayerPresetsProvider.notifier).setModulePreset(_scope, preset);
            showDsToast(context: context, title: t.settings.playerPresetApplied);
          },
        ),
        DsListRow(
          leading: const DsIcon(DsIcons.rotateCcw),
          title: Text(t.settings.playerOneClick),
          description: Text(t.settings.playerOneClickDesc),
          showChevron: true,
          onPressed: () => unawaited(
            _applyOneClickPreset(context, ref, preset: PlayerPresetId.balanced, icon: DsIcons.wandSparkles),
          ),
        ),
        if (PlayerPresetId.compat.availableHere)
          DsListRow(
            leading: const DsIcon(DsIcons.smartphone),
            title: Text(t.settings.playerCompatFix),
            description: Text(t.settings.playerCompatFixDesc),
            showChevron: true,
            onPressed: () =>
                unawaited(_applyOneClickPreset(context, ref, preset: PlayerPresetId.compat, icon: DsIcons.smartphone)),
          ),
      ],
    );
  }
}

/// The preset scope the module the viewer is in tunes under: the live room
/// and IPTV carry their own recipes, VOD and Hongguo theirs, and the other
/// video modules (the Huya site, the music libraries) share the VOD scope.
PlayerModuleScope _presetScopeOf(NavigationItem item) {
  for (final entry in kModuleNavigation.entries) {
    final navigation = entry.value;
    final belongs =
        navigation.landing == item ||
        navigation.menu.any((row) => row.contains(item)) ||
        navigation.detached.contains(item);
    if (!belongs) continue;
    return switch (entry.key) {
      AppModule.live => PlayerModuleScope.live,
      AppModule.iptv => PlayerModuleScope.iptv,
      AppModule.hongguo => PlayerModuleScope.hongguo,
      AppModule.vod || AppModule.huya || AppModule.music || AppModule.biliMusic => PlayerModuleScope.vod,
    };
  }
  return PlayerModuleScope.live;
}

/// The reference's one-click actions (recommended setup and Android
/// compatibility): name the preset, confirm, then apply it, so a broken
/// picture needs no tour of the six recipes.
Future<void> _applyOneClickPreset(
  BuildContext context,
  WidgetRef ref, {
  required PlayerPresetId preset,
  required DsIconData icon,
}) async {
  final t = context.t;
  // Captured before the dialog, as in [_resetMpvSettings]: the pane can be
  // swapped out while the confirmation is open.
  final tuning = ref.read(playerTuningProvider.notifier);
  final confirmed = await showAppConfirm(
    context: context,
    title: t.settings.playerOneClickConfirmTitle,
    description: t.settings.playerOneClickConfirmBody(preset: _presetName(t, preset)),
    confirmLabel: t.common.confirm,
    cancelLabel: t.common.cancel,
  );
  if (!confirmed) return;
  await tuning.applyPreset(preset);
  // The recipe also lands on every scope that may carry it, so the
  // one-click actions keep meaning "set this up everywhere".
  final modulePresets = ref.read(modulePlayerPresetsProvider.notifier);
  for (final scope in PlayerModuleScope.values) {
    if (availablePresetsForScope(scope).contains(preset)) {
      modulePresets.setModulePreset(scope, preset);
    }
  }
  if (context.mounted) {
    showDsToast(
      context: context,
      title: t.settings.playerOneClickApplied(preset: _presetName(t, preset)),
    );
  }
}

/// The mpv output, sync, scaling and decoder options the old kernel page
/// carried, in one advanced card.
final class _PlayerAdvancedSection extends ConsumerWidget {
  const _PlayerAdvancedSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final tuning = ref.watch(playerTuningProvider);
    final settings = ref.watch(playbackSettingsProvider);
    final platform = defaultTargetPlatform;
    final desktop = platform != TargetPlatform.android && platform != TargetPlatform.iOS;
    final videoOutputs = playerVideoOutputOptions(platform);
    final audioOutputs = playerAudioOutputOptions(platform);
    return DsListSection(
      header: Text(t.settings.mpvAdvanced),
      children: [
        SettingsConfigRow(
          leading: const DsIcon(DsIcons.slidersHorizontal),
          title: t.settings.customOutput,
          description: t.settings.customOutputDesc,
          control: DsSwitch(
            value: tuning.customOutput,
            onChanged: (value) => unawaited(ref.read(playerTuningProvider.notifier).setCustomOutput(value: value)),
          ),
        ),
        if (tuning.customOutput)
          SettingsChoiceRow<String>(
            leading: const DsIcon(DsIcons.monitor),
            title: t.settings.videoOutput,
            description: tuning.preset.lockedOutputKeys.contains('vo')
                ? '${t.settings.playerOutputLockedByPreset} · ${t.settings.videoOutputHint}'
                : t.settings.videoOutputHint,
            value: tuning.vo,
            options: [
              for (final value in videoOutputs) DsSelectOption(value: value, label: _videoOutputLabel(t, value)),
            ],
            onChanged: (value) => unawaited(ref.read(playerTuningProvider.notifier).setVo(value)),
          ),
        if (tuning.customOutput)
          SettingsChoiceRow<String>(
            leading: const DsIcon(DsIcons.volume),
            title: t.settings.audioOutput,
            value: tuning.ao,
            options: [
              for (final value in audioOutputs) DsSelectOption(value: value, label: _audioOutputLabel(t, value)),
            ],
            onChanged: (value) => unawaited(ref.read(playerTuningProvider.notifier).setAo(value)),
          ),
        if (desktop)
          SettingsChoiceRow<String>(
            leading: const DsIcon(DsIcons.timer),
            title: t.settings.videoSync,
            description: t.settings.videoSyncDesc,
            value: tuning.videoSync,
            options: [
              for (final value in playerVideoSyncOptions)
                DsSelectOption(value: value, label: _videoSyncLabel(t, value)),
            ],
            onChanged: (value) => unawaited(ref.read(playerTuningProvider.notifier).setVideoSync(value)),
          ),
        if (desktop)
          SettingsConfigRow(
            leading: const DsIcon(DsIcons.activity),
            title: t.settings.interpolation,
            description: t.settings.interpolationDesc,
            control: DsSwitch(
              value: tuning.interpolation,
              onChanged: (value) => unawaited(ref.read(playerTuningProvider.notifier).setInterpolation(value: value)),
            ),
          ),
        SettingsChoiceRow<String>(
          leading: const DsIcon(DsIcons.expand),
          title: t.settings.scaleKernel,
          description: t.settings.scaleKernelDesc,
          value: tuning.scale,
          options: [
            for (final value in playerScaleOptions(platform))
              DsSelectOption(value: value, label: _scaleLabel(t, value)),
          ],
          onChanged: (value) => unawaited(ref.read(playerTuningProvider.notifier).setScale(value)),
        ),
        SettingsChoiceRow<String>(
          leading: const DsIcon(DsIcons.scanLine),
          title: t.settings.deinterlace,
          description: t.settings.deinterlaceDesc,
          value: tuning.deinterlace,
          options: [
            for (final value in playerDeinterlaceOptions)
              DsSelectOption(value: value, label: _deinterlaceLabel(t, value)),
          ],
          onChanged: (value) => unawaited(ref.read(playerTuningProvider.notifier).setDeinterlace(value)),
        ),
        if ((platform == TargetPlatform.android || platform == TargetPlatform.windows) &&
            playerHardwareDecodingActive(hardwareDecoding: settings.hardwareDecoding, tuning: tuning))
          SettingsChoiceRow<String>(
            leading: const DsIcon(DsIcons.fileText),
            title: t.settings.hwdecCodecs,
            description: t.settings.hwdecCodecsDesc,
            value: tuning.hwdecCodecs,
            options: [
              for (final value in playerHwdecCodecOptions(platform))
                DsSelectOption(value: value, label: _hwdecCodecLabel(t, value)),
            ],
            onChanged: (value) => unawaited(ref.read(playerTuningProvider.notifier).setHwdecCodecs(value)),
          ),
        if (playerAudioExclusiveOptions(platform).isNotEmpty)
          SettingsConfigRow(
            leading: const DsIcon(DsIcons.headphones),
            title: t.settings.audioExclusive,
            description: t.settings.audioExclusiveDesc,
            control: DsSwitch(
              value: tuning.audioExclusive,
              onChanged: (value) => unawaited(ref.read(playerTuningProvider.notifier).setAudioExclusive(value: value)),
            ),
          ),
        DsListRow(
          leading: const DsIcon(DsIcons.bookOpen),
          title: Text(t.settings.mpvDocs),
          description: Text(t.settings.mpvDocsDesc),
          showChevron: true,
          onPressed: () => unawaited(_openMpvManual(context)),
        ),
      ],
    );
  }
}

/// mpv's manual, the pane's one external link: a viewer with no browser (a
/// leanback box, a blocked handler) hears about it instead of a row that
/// does nothing (the player guide's open-failed toast rule, same address).
/// A throw from the channel itself (no foreground activity on a TV box)
/// lands on the same toast: the catch turns it into `false`.
Future<void> _openMpvManual(BuildContext context) async {
  bool ok;
  try {
    ok = await launchUrl(Uri.parse('https://mpv.io/manual/'), mode: LaunchMode.externalApplication);
  } on Object {
    ok = false;
  }
  if (ok || !context.mounted) return;
  showDsToast(context: context, title: context.t.settings.externalLinkOpenFailed, status: DsStatus.danger);
}

Future<void> _resetMpvSettings(BuildContext context, WidgetRef ref) async {
  final t = context.t;
  // The notifiers are captured before the dialog: a pane swapped out while it
  // is open leaves no live ref to read through afterwards.
  final tuning = ref.read(playerTuningProvider.notifier);
  final playback = ref.read(playbackSettingsProvider.notifier);
  final confirmed = await showAppConfirm(
    context: context,
    title: t.settings.mpvReset,
    description: t.settings.mpvResetConfirm,
    confirmLabel: t.settings.styleReset,
    cancelLabel: t.common.cancel,
    destructive: true,
  );
  if (!confirmed) return;
  await tuning.resetKernelDefaults();
  await playback.setHardwareDecoding(value: true);
  if (context.mounted) {
    showDsToast(context: context, title: t.settings.mpvResetDone);
  }
}

String _engineLabel(Translations t, PlayerKernelBackend backend) => switch (backend) {
  PlayerKernelBackend.mpv => t.settings.playerEngineMpv,
  PlayerKernelBackend.ijk => t.settings.playerEngineIjk,
  PlayerKernelBackend.betterPlayer => t.settings.playerEngineBetterPlayer,
};

String _presetName(Translations t, PlayerPresetId preset) => switch (preset) {
  PlayerPresetId.balanced => t.settings.presetBalanced,
  PlayerPresetId.compat => t.settings.presetCompat,
  PlayerPresetId.rtxVsr => t.settings.presetRtxVsr,
  PlayerPresetId.lowEnd => t.settings.presetLowEnd,
  PlayerPresetId.stableNetwork => t.settings.presetStableNetwork,
  PlayerPresetId.lowLatency => t.settings.presetLowLatency,
};

String _presetDescription(Translations t, PlayerPresetId preset) => switch (preset) {
  PlayerPresetId.balanced => t.settings.presetBalancedDesc,
  PlayerPresetId.compat => t.settings.presetCompatDesc,
  PlayerPresetId.rtxVsr => t.settings.presetRtxVsrDesc,
  PlayerPresetId.lowEnd => t.settings.presetLowEndDesc,
  PlayerPresetId.stableNetwork => t.settings.presetStableNetworkDesc,
  PlayerPresetId.lowLatency => t.settings.presetLowLatencyDesc,
};

DsIconData _presetIcon(PlayerPresetId preset) => switch (preset) {
  PlayerPresetId.balanced => DsIcons.slidersHorizontal,
  PlayerPresetId.compat => DsIcons.smartphone,
  PlayerPresetId.rtxVsr => DsIcons.wandSparkles,
  PlayerPresetId.lowEnd => DsIcons.feather,
  PlayerPresetId.stableNetwork => DsIcons.wifi,
  PlayerPresetId.lowLatency => DsIcons.zap,
};

/// A technical mpv value's readable word; unknown values keep their engine
/// spelling, which is what the manual calls them.
String _videoOutputLabel(Translations t, String value) => switch (value) {
  'auto' => t.settings.videoOutputAuto,
  'libmpv' => t.settings.videoOutputLibmpv,
  'gpu' => t.settings.videoOutputGpu,
  'gpu-next' => t.settings.videoOutputGpuNext,
  'direct3d' => t.settings.videoOutputDirect3d,
  'null' => t.settings.videoOutputNull,
  'mediacodec_embed' => t.settings.videoOutputMediacodecEmbed,
  _ => _optionLabel(t, value),
};

String _hardwareDecoderLabel(Translations t, String value) => switch (value) {
  'auto' => t.settings.hardwareDecoderAuto,
  'auto-safe' => t.settings.hardwareDecoderAutoSafe,
  'auto-unsafe' => t.settings.hardwareDecoderAutoUnsafe,
  'yes' => t.settings.hardwareDecoderYes,
  'auto-copy' => t.settings.hardwareDecoderAutoCopy,
  'd3d11va' => t.settings.hardwareDecoderD3d11va,
  'd3d11va-copy' => t.settings.hardwareDecoderD3d11vaCopy,
  'nvdec' => t.settings.hardwareDecoderNvdec,
  'nvdec-copy' => t.settings.hardwareDecoderNvdecCopy,
  'videotoolbox' => t.settings.hardwareDecoderVideotoolbox,
  'videotoolbox-copy' => t.settings.hardwareDecoderVideotoolboxCopy,
  'vaapi' => t.settings.hardwareDecoderVaapi,
  'vaapi-copy' => t.settings.hardwareDecoderVaapiCopy,
  'vdpau' => t.settings.hardwareDecoderVdpau,
  'vdpau-copy' => t.settings.hardwareDecoderVdpauCopy,
  'mediacodec' => t.settings.hardwareDecoderMediacodec,
  'mediacodec-copy' => t.settings.hardwareDecoderMediacodecCopy,
  'no' => t.settings.hardwareDecoderSoftware,
  _ => _optionLabel(t, value),
};

String _audioOutputLabel(Translations t, String value) => switch (value) {
  'auto' => t.settings.audioOutputAuto,
  'audiotrack' => t.settings.audioOutputAudiotrack,
  'aaudio' => t.settings.audioOutputAaudio,
  'opensles' => t.settings.audioOutputOpensles,
  'audiounit' => t.settings.audioOutputAudiounit,
  'wasapi' => t.settings.audioOutputWasapi,
  'win32' => t.settings.audioOutputWin32,
  'sdl' => t.settings.audioOutputSdl,
  'pcm' => t.settings.audioOutputPcm,
  'alsa' => t.settings.audioOutputAlsa,
  'pipewire' => t.settings.audioOutputPipewire,
  'null' => t.settings.audioOutputNull,
  _ => _optionLabel(t, value),
};

String _videoSyncLabel(Translations t, String value) => switch (value) {
  'audio' => t.settings.videoSyncAudio,
  'display-resample' => t.settings.videoSyncDisplayResample,
  'display-resample-vdrop' => t.settings.videoSyncDisplayResampleVdrop,
  'display-resample-drop' => t.settings.videoSyncDisplayResampleDrop,
  'display-adrop' => t.settings.videoSyncDisplayAdrop,
  'display-vdrop' => t.settings.videoSyncDisplayVdrop,
  'display-desync' => t.settings.videoSyncDisplayDesync,
  'desync' => t.settings.videoSyncDesync,
  _ => value,
};

String _scaleLabel(Translations t, String value) => switch (value) {
  'lanczos' => t.settings.scaleLanczos,
  'ewa_lanczossharp' => t.settings.scaleEwaLanczosSharp,
  'ewa_lanczos4sharpest' => t.settings.scaleEwaLanczos4Sharpest,
  'ewa_lanczos' => t.settings.scaleEwaLanczos,
  'spline36' => t.settings.scaleSpline36,
  'spline16' => t.settings.scaleSpline16,
  'catmull_rom' => t.settings.scaleCatmullRom,
  'mitchell' => t.settings.scaleMitchell,
  'hermite' => t.settings.scaleHermite,
  'bicubic_fast' => t.settings.scaleBicubicFast,
  'bilinear' => t.settings.scaleBilinear,
  'nearest' => t.settings.scaleNearest,
  _ => value,
};

String _deinterlaceLabel(Translations t, String value) => switch (value) {
  'auto' => t.settings.deinterlaceAuto,
  'no' => t.settings.deinterlaceOff,
  'yes' => t.settings.deinterlaceOn,
  _ => value,
};

String _hwdecCodecLabel(Translations t, String value) => switch (value) {
  'all' => t.settings.hwdecCodecsAll,
  'h264,hevc' => t.settings.hwdecCodecsH264Hevc,
  'h264,hevc,vp9' => t.settings.hwdecCodecsH264HevcVp9,
  'h264,hevc,vp9,av1' => t.settings.hwdecCodecsH264HevcVp9Av1,
  _ => value,
};

String _optionLabel(Translations t, String value) => switch (value) {
  'auto' => t.settings.optionAuto,
  'no' => t.settings.optionOff,
  'yes' => t.settings.optionOn,
  'null' => t.settings.optionNoOutput,
  _ => value,
};
