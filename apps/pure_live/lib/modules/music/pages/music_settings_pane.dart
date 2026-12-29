import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker;
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart'
    show
        Clipboard,
        ClipboardData,
        FilteringTextInputFormatter,
        HardwareKeyboard,
        KeyDownEvent,
        LogicalKeyboardKey,
        TextInputFormatter;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/providers/network/mirror/github_mirror_provider.dart' show githubMirrorProvider;
import 'package:pure_live/app/providers/settings/storage/storage_folder_provider.dart'
    show storageFolderOverridesProvider;
import 'package:pure_live/app/providers/settings/storage/storage_folder_provider.dart' show StorageFolder;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/features/settings/dialogs/danmaku_color_dialog.dart' show showDanmakuColorPanel;
import 'package:pure_live/features/settings/surface/settings_sections.dart' show SettingsSection, settingsChildrenOf;
import 'package:pure_live/features/settings/surface/settings_widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart';
import 'package:pure_live/modules/music/browse/catalog/music_source_catalog.dart'
    show MusicCatalogEntry, fetchCatalogScript, kMusicSourceCatalog;
import 'package:pure_live/modules/music/browse/search/music_search_settings.dart' show musicSearchSettingsProvider;
import 'package:pure_live/modules/music/browse/swaps/music_source_swaps.dart' show musicSourceSwapsProvider;
import 'package:pure_live/modules/music/library/dislikes/music_dislikes.dart' show musicDislikesProvider;
import 'package:pure_live/modules/music/library/download_settings/music_download_settings.dart'
    show MusicDownloadType, musicDownloadSettingsProvider;
import 'package:pure_live/modules/music/lyric/desktop/desktop_lyric_skins.dart'
    show DesktopLyricSkinPreviewPainter, DesktopLyricSkins;
import 'package:pure_live/modules/music/lyric/desktop/music_desktop_lyric_settings.dart'
    show musicDesktopLyricsSettingsProvider;
import 'package:pure_live/modules/music/lyric/overrides/music_lyric_overrides.dart' show musicLyricOverridesProvider;
import 'package:pure_live/modules/music/lyric/settings/music_lyric_settings.dart'
    show MusicLyricAlignment, MusicLyricStyle, musicLyricsSettingsProvider;
import 'package:pure_live/modules/music/playback/eq/config/music_eq_config.dart'
    show
        MusicEqConfig,
        MusicEqController,
        MusicEqPreset,
        kMusicEqMaxPreamp,
        kMusicEqMinPreamp,
        kMusicEqPresets,
        musicEqApplyFailedProvider,
        musicEqProvider;
import 'package:pure_live/modules/music/playback/eq/dsp/music_eq_dsp.dart' show kMusicFxCosts;
import 'package:pure_live/modules/music/playback/eq/presets/music_eq_custom_presets.dart'
    show kMusicCustomPresetPrefix, musicCustomPresetsProvider;
import 'package:pure_live/modules/music/playback/hotkeys/music_hotkeys.dart'
    show MusicHotkeyAction, MusicHotkeyCombo, musicHotkeysProvider;
import 'package:pure_live/modules/music/playback/open_api/music_open_api.dart'
    show
        musicOpenApiGateProvider,
        musicOpenApiLanProvider,
        musicOpenApiPortProvider,
        musicOpenApiProvider,
        musicOpenApiStartFailedProvider;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart'
    show musicAudioDevicesProvider, musicPlayerProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show MusicQuality, MusicSourceNameType, musicPlaybackSettingsProvider, musicSourceDisplayName;
import 'package:pure_live/modules/music/settings/music_ui_settings.dart'
    show MusicPlayerMode, MusicSpectrumStyle, MusicUiElement, musicPlayerModeProvider, musicUiSettingsProvider;
import 'package:pure_live/modules/music/sources/audio_cache/music_audio_cache.dart' show musicAudioCacheBoxProvider;
import 'package:pure_live/modules/music/sources/custom/music_sources.dart';
import 'package:pure_live/modules/music/sources/lx/lx_script_runtime.dart' show lxScriptRuntimeProvider;
import 'package:pure_live/modules/music/sources/registry/music_source.dart'
    show kLxMusicSourceId, musicAllSourcesProvider, musicSourceListProvider;
import 'package:pure_live/modules/music/sources/registry/music_source_prefs.dart' show musicSourcePrefsProvider;
import 'package:pure_live/modules/music/sources/registry/music_source_probe.dart'
    show MusicSourceProbe, probeMusicSource;
import 'package:pure_live/modules/music/sources/source_cache/music_source_cache.dart'
    show CachedLyricSource, musicLyricCacheCountProvider;
import 'package:pure_live/modules/music/sync/server/music_sync_server.dart'
    show
        musicSyncServerAuthCodeProvider,
        musicSyncServerGateProvider,
        musicSyncServerLanProvider,
        musicSyncServerPortProvider,
        musicSyncServerProvider,
        musicSyncServerStatusProvider;
import 'package:pure_live/modules/music/sync/sync/music_sync.dart'
    show MusicSyncNote, MusicSyncStatus, kMusicSyncModes, musicSyncProvider;
import 'package:pure_live/modules/music/widgets/music_dislikes_panel.dart' show showMusicDislikesPanel;
import 'package:pure_live/modules/music/widgets/music_lyric_preview.dart';
import 'package:pure_live/modules/music/widgets/music_lyric_quick_settings.dart'
    show musicDesktopLyricSupportedProvider;
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart' show kMusicRates;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show musicLyricOffsetLabel;
import 'package:pure_live/shared/motion/pl_motion.dart';
import 'package:pure_live/shared/player/control_bar/player_rate_label.dart' show playerRateLabel;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// The music module's own settings, on the reference's rail: 播放 keeps the
/// source, rendition and playback behaviours; 界面与列表 keeps the player and
/// list looks; 存储与重置 keeps the caches and the reset. The equaliser is a
/// page of its own beside them (the menu no longer carries a second door).
final class MusicSettingsPane extends ConsumerStatefulWidget {
  /// The pane shown under Settings → Music. [initialSection] names the group
  /// the rail row opens (播放, 界面与列表, 存储与重置 or 音效).
  const MusicSettingsPane({this.initialSection = SettingsSection.music, super.key});

  /// The section the page opens on: this page's own body or one it carries.
  final SettingsSection initialSection;

  @override
  ConsumerState<MusicSettingsPane> createState() => _MusicSettingsPaneState();
}

final class _MusicSettingsPaneState extends ConsumerState<MusicSettingsPane> {
  SettingsSection get _section => widget.initialSection;

  @override
  Widget build(BuildContext context) {
    // 音效 keeps its own page; the other three open this pane on one of its
    // groups (播放 / 界面与列表 / 存储与重置), the way the reference splits
    // 基本设置 from the list and storage pages.
    if (_section == SettingsSection.musicEq) return const MusicEqPane();
    return _playbackSection(context, ref);
  }

  Widget _playbackSection(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final settings = ref.watch(musicPlaybackSettingsProvider);
    final controller = ref.read(musicPlaybackSettingsProvider.notifier);
    final dislikes = ref.watch(musicDislikesProvider);
    final ui = ref.watch(musicUiSettingsProvider);
    final uiController = ref.read(musicUiSettingsProvider.notifier);
    final searchPrefs = ref.watch(musicSearchSettingsProvider);
    final searchController = ref.read(musicSearchSettingsProvider.notifier);
    // The output row's own gate: fewer than two devices leaves the row out
    // of the section's children entirely — a zero-height placeholder would
    // still earn a divider pair from the list's row spacing.
    final devices = ref.watch(musicAudioDevicesProvider).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        if (_section != SettingsSection.musicInterface && _section != SettingsSection.musicStorage)
          DsListSection(
            header: Text(t.music.settingsPlayback),
            children: [
              SettingsChoiceRow<String>(
                leading: const DsIcon(DsIcons.disc3),
                title: t.music.defaultSource,
                description: t.music.defaultSourceDesc,
                value: settings.defaultSourceId.isEmpty ? kLxMusicSourceId : settings.defaultSourceId,
                options: [
                  for (final source in ref.watch(musicSourceListProvider))
                    DsSelectOption(
                      value: source.id,
                      label: musicSourceDisplayName(t, settings.sourceNameType, source.id, source.name),
                    ),
                ],
                onChanged: (id) => unawaited(controller.setDefaultSource(id)),
              ),
              SettingsChoiceRow<MusicQuality>(
                leading: const DsIcon(DsIcons.slidersHorizontal),
                title: t.music.quality,
                description: t.music.qualityDesc,
                value: settings.quality,
                options: [
                  for (final quality in MusicQuality.values) DsSelectOption(value: quality, label: quality.label(t)),
                ],
                onChanged: (quality) => unawaited(controller.setQuality(quality)),
              ),
              SettingsChoiceRow<int>(
                leading: const DsIcon(DsIcons.hardDrive),
                title: t.music.audioCacheTitle,
                description: t.music.audioCacheDesc,
                value: settings.audioCacheLimitMb,
                options: [
                  DsSelectOption(value: 0, label: t.music.audioCacheOff),
                  for (final megabytes in const [256, 512, 1024, 2048])
                    DsSelectOption(
                      value: megabytes,
                      label: t.music.audioCacheMb(count: megabytes),
                    ),
                ],
                onChanged: (megabytes) => unawaited(controller.setAudioCacheLimit(megabytes)),
              ),
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.trash2),
                title: t.music.audioCacheClear,
                control: DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () async {
                    // The toast says what actually left the disk: an empty
                    // cache "cleared successfully" reads as a lie.
                    final cacheBox = ref.read(musicAudioCacheBoxProvider);
                    final before = await cacheBox.usageBytes();
                    await cacheBox.clear();
                    if (!context.mounted) return;
                    final megabytes = before == null ? null : before ~/ (1024 * 1024);
                    showDsToast(
                      context: context,
                      title: megabytes == null || megabytes == 0
                          ? t.music.audioCacheNothingToClear
                          : t.music.audioCacheFreed(size: '$megabytes MB'),
                    );
                  },
                  child: Text(t.music.audioCacheClearAction),
                ),
              ),
              // The two the engine is driven by but this page never showed: the
              // player's own menu sets the rate and persists it, and the pitch
              // compensation is what that rate does to the song's key. Both are
              // restored before a queue loads, so the choice outlives the run.
              SettingsChoiceRow<double>(
                leading: const DsIcon(DsIcons.gauge),
                title: t.music.playbackRate,
                value: settings.playbackRate,
                options: [
                  for (final rate in kMusicRates) DsSelectOption(value: rate, label: playerRateLabel(rate)),
                  if (!kMusicRates.contains(settings.playbackRate))
                    DsSelectOption(value: settings.playbackRate, label: playerRateLabel(settings.playbackRate)),
                ],
                onChanged: (rate) => unawaited(controller.setPlaybackRate(rate)),
              ),
              // The volume the next run opens at: the same write the bar's
              // slider makes, applied to the song on air when there is one.
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.volume2),
                title: t.player.volume,
                control: SizedBox(
                  width: 220,
                  child: DsSlider(
                    value: settings.volume,
                    semanticLabel: t.player.volume,
                    semanticFormatter: (value) => '${(value * 100).round()}%',
                    onChanged: (value) => unawaited(ref.read(musicPlayerProvider.notifier).setVolume(value)),
                  ),
                ),
              ),
              // The launch behaviour, the reference's 自动播放: a cold open
              // picks the last queue up at its saved place and keeps playing
              // when this is on — the first row a returning listener looks
              // for, so it sits at the top of the playback section.
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.play),
                title: t.music.autoplay,
                description: t.music.autoplayDesc,
                control: DsSwitch(
                  semanticLabel: t.music.autoplay,
                  value: settings.autoplay,
                  onChanged: (value) => unawaited(controller.setAutoplay(value: value)),
                ),
              ),
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.music),
                title: t.music.preservesPitch,
                control: DsSwitch(
                  semanticLabel: t.music.preservesPitch,
                  value: settings.preservesPitch,
                  onChanged: (value) => unawaited(controller.setPreservesPitch(value: value)),
                ),
              ),
              // The transition's shape: a song change fades over the chosen
              // length and a pause or resume takes its short breath; off
              // cuts hard, as the module always has.
              SettingsChoiceRow<int>(
                leading: const DsIcon(DsIcons.audioWaveform),
                title: t.music.transitionFade,
                description: t.music.transitionFadeDesc,
                value: settings.transitionFadeSeconds,
                options: [
                  DsSelectOption(value: 0, label: t.music.fadeOff),
                  for (final seconds in const [1, 2, 3, 5])
                    DsSelectOption(
                      value: seconds,
                      label: t.music.fadeSeconds(count: seconds),
                    ),
                ],
                onChanged: (seconds) => unawaited(controller.setTransitionFadeSeconds(seconds)),
              ),
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.audioLines),
                title: t.music.loudnessNormalize,
                description: t.music.loudnessNormalizeDesc,
                control: DsSwitch(
                  semanticLabel: t.music.loudnessNormalize,
                  value: settings.loudnessNormalize,
                  onChanged: (value) => unawaited(controller.setLoudnessNormalize(value: value)),
                ),
              ),
              if (devices.length >= 2)
                SettingsChoiceRow<String>(
                  leading: const DsIcon(DsIcons.volume2),
                  title: t.music.audioOutput,
                  description: t.music.audioOutputDesc,
                  value: devices.firstWhere((device) => device.selected, orElse: () => devices.first).name,
                  options: [
                    for (final device in devices)
                      DsSelectOption(
                        value: device.name,
                        label: device.description.isEmpty ? device.name : device.description,
                      ),
                  ],
                  onChanged: (name) => unawaited(_selectAudioDevice(context, ref, name)),
                ),
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.skipForward),
                title: t.music.skipOnError,
                description: t.music.skipOnErrorDesc,
                control: DsSwitch(
                  semanticLabel: t.music.skipOnError,
                  value: settings.skipOnError,
                  onChanged: (value) => unawaited(controller.setSkipOnError(value: value)),
                ),
              ),
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.history),
                title: t.music.rememberProgress,
                description: t.music.rememberProgressDesc,
                control: DsSwitch(
                  semanticLabel: t.music.rememberProgress,
                  value: settings.rememberProgress,
                  onChanged: (value) => unawaited(controller.setRememberProgress(value: value)),
                ),
              ),
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.shuffle),
                title: t.music.autoCleanPlayedList,
                description: t.music.autoCleanPlayedListDesc,
                control: DsSwitch(
                  semanticLabel: t.music.autoCleanPlayedList,
                  value: settings.autoCleanPlayedList,
                  onChanged: (value) => unawaited(controller.setAutoCleanPlayedList(value: value)),
                ),
              ),
            ],
          ),
        if (_section == SettingsSection.musicInterface)
          DsListSection(
            header: Text(t.music.settingsInterface),
            children: [
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.image),
                title: t.music.uiBlurredBackdrop,
                description: t.music.uiBlurredBackdropDesc,
                control: DsSwitch(
                  semanticLabel: t.music.uiBlurredBackdrop,
                  value: ui.shows(MusicUiElement.blurredBackdrop),
                  onChanged: (value) =>
                      unawaited(uiController.setElement(MusicUiElement.blurredBackdrop, visible: value)),
                ),
              ),
              // The stage's shape starts here, the reference's player modes;
              // the player page's own pill switches it for that run without
              // touching this row.
              SettingsChoiceRow<MusicPlayerMode>(
                leading: const DsIcon(DsIcons.disc3),
                title: t.music.playerMode,
                description: t.music.playerModeDesc,
                value: ref.watch(musicPlayerModeProvider),
                options: [for (final mode in MusicPlayerMode.values) DsSelectOption(value: mode, label: mode.label(t))],
                onChanged: (value) => unawaited(ref.read(musicPlayerModeProvider.notifier).set(value)),
              ),
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.audioLines),
                title: t.music.uiSpectrum,
                description: t.music.uiSpectrumDesc,
                control: DsSwitch(
                  semanticLabel: t.music.uiSpectrum,
                  value: ui.shows(MusicUiElement.spectrum),
                  onChanged: (value) => unawaited(uiController.setElement(MusicUiElement.spectrum, visible: value)),
                ),
              ),
              // The style follows the switch: the row stays where it is so the
              // setting never seems to vanish, and only its control goes inert.
              SettingsChoiceRow<MusicSpectrumStyle>(
                leading: const DsIcon(DsIcons.chartColumn),
                title: t.music.uiSpectrumStyle,
                description: ui.shows(MusicUiElement.spectrum)
                    ? t.music.uiSpectrumStyleDesc
                    : t.music.uiSpectrumStyleNeedsOn,
                value: ui.spectrumStyle,
                options: [
                  for (final style in MusicSpectrumStyle.values) DsSelectOption(value: style, label: style.label(t)),
                ],
                onChanged: ui.shows(MusicUiElement.spectrum)
                    ? (style) => unawaited(uiController.setSpectrumStyle(style))
                    : null,
              ),
              DsListRow(
                leading: const DsIcon(DsIcons.rotateCcw),
                title: Text(t.music.uiReset),
                description: Text(t.music.uiResetDesc),
                onPressed: () => unawaited(() async {
                  final confirmed = await showAppConfirm(
                    context: context,
                    title: t.music.uiReset,
                    description: t.music.uiResetDesc,
                    confirmLabel: t.common.confirm,
                    cancelLabel: t.common.cancel,
                    destructive: true,
                  );
                  if (confirmed) await uiController.reset();
                }()),
              ),
            ],
          ),
        if (_section == SettingsSection.musicInterface)
          DsListSection(
            header: Text(t.music.settingsList),
            children: [
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.arrowUpToLine),
                title: t.music.addToTop,
                description: t.music.addToTopDesc,
                control: DsSwitch(
                  semanticLabel: t.music.addToTop,
                  value: settings.addToTop,
                  onChanged: (value) => unawaited(controller.setAddToTop(value: value)),
                ),
              ),
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.tag),
                title: t.music.showSource,
                description: t.music.showSourceDesc,
                control: DsSwitch(
                  semanticLabel: t.music.showSource,
                  value: settings.showSource,
                  onChanged: (value) => unawaited(controller.setShowSource(value: value)),
                ),
              ),
              SettingsChoiceRow<MusicSourceNameType>(
                leading: const DsIcon(DsIcons.fileCode),
                title: t.music.sourceNameType,
                description: t.music.sourceNameTypeDesc,
                value: settings.sourceNameType,
                options: [
                  for (final type in MusicSourceNameType.values) DsSelectOption(value: type, label: type.label(t)),
                ],
                onChanged: (type) => unawaited(controller.setSourceNameType(type)),
              ),
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.search),
                title: t.music.searchHot,
                description: t.music.searchHotDesc,
                control: DsSwitch(
                  semanticLabel: t.music.searchHot,
                  value: settings.showHotSearches,
                  onChanged: (value) => unawaited(controller.setShowHotSearches(value: value)),
                ),
              ),
            ],
          ),
        // The search page's own measures — the reference's history cap and
        // the page rows a slow source wants shorter. `0` closes the history:
        // the wall hides and no new word is remembered.
        if (_section == SettingsSection.musicInterface)
          DsListSection(
            header: Text(t.music.searchSection),
            children: [
              SettingsChoiceRow<int>(
                leading: const DsIcon(DsIcons.history),
                title: t.music.searchHistoryLimit,
                description: t.music.searchHistoryLimitDesc,
                value: searchPrefs.historyLimit,
                options: [
                  for (final limit in const [0, 10, 20, 50])
                    DsSelectOption(value: limit, label: limit == 0 ? t.music.searchHistoryOff : '$limit'),
                ],
                onChanged: (limit) => unawaited(searchController.setHistoryLimit(limit)),
              ),
              SettingsChoiceRow<int>(
                leading: const DsIcon(DsIcons.rows3),
                title: t.music.searchPageSize,
                description: t.music.searchPageSizeDesc,
                value: searchPrefs.pageSize,
                options: [
                  for (final size in const [20, 30, 50]) DsSelectOption(value: size, label: '$size'),
                ],
                onChanged: (size) => unawaited(searchController.setPageSize(size)),
              ),
            ],
          ),
        if (_section == SettingsSection.musicInterface)
          DsListSection(
            header: Text(t.music.dislikeSection),
            children: [
              DsListRow(
                leading: const DsIcon(DsIcons.ban),
                title: Text(t.music.dislikeRules(count: dislikes.length)),
                description: Text(t.music.dislikeRulesDesc),
                trailing: DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: dislikes.isEmpty ? null : () => unawaited(_clearDislikes(context, ref)),
                  child: Text(t.music.dislikeRulesClear),
                ),
              ),
              DsListRow(
                leading: const DsIcon(DsIcons.listChecks),
                title: Text(t.music.dislikesManage),
                showChevron: true,
                onPressed: () => unawaited(showMusicDislikesPanel(context)),
              ),
            ],
          ),
        if (_section == SettingsSection.musicStorage)
          DsListSection(
            header: Text(t.music.cacheClean),
            children: [
              DsListRow(
                leading: const DsIcon(DsIcons.refreshCw),
                title: Text(t.music.cacheSwapsClear),
                description: Text('${t.music.cacheSwapsLabel} ${ref.watch(musicSourceSwapsProvider).length}'),
                trailing: DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: ref.watch(musicSourceSwapsProvider).isEmpty
                      ? null
                      : () => unawaited(_clearSwaps(context, ref)),
                  child: Text(t.music.cacheCleanButton),
                ),
              ),
              DsListRow(
                leading: const DsIcon(DsIcons.captions),
                title: Text(t.music.cacheLyricClear),
                description: Text('${t.music.cacheLyricLabel} ${ref.watch(musicLyricCacheCountProvider).value ?? 0}'),
                trailing: DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: (ref.watch(musicLyricCacheCountProvider).value ?? 0) == 0
                      ? null
                      : () => unawaited(_clearLyricCache(context, ref)),
                  child: Text(t.music.cacheCleanButton),
                ),
              ),
              DsListRow(
                leading: const DsIcon(DsIcons.fileMusic),
                title: Text(t.music.cacheOverrideClear),
                description: Text('${t.music.cacheOverrideLabel} ${ref.watch(musicLyricOverridesProvider).length}'),
                trailing: DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: ref.watch(musicLyricOverridesProvider).isEmpty
                      ? null
                      : () => unawaited(_clearOverrides(context, ref)),
                  child: Text(t.music.cacheCleanButton),
                ),
              ),
            ],
          ),
        // The reset verb closes the page: everything above it is tunable in
        // place, this one throws the tuning away.
        if (_section == SettingsSection.musicStorage)
          DsListSection(
            header: Text(t.music.settingsReset),
            children: [
              DsListRow(
                leading: const DsIcon(DsIcons.rotateCcw),
                title: Text(t.music.playbackReset),
                description: Text(t.music.playbackResetDesc),
                onPressed: () => unawaited(() async {
                  final confirmed = await showAppConfirm(
                    context: context,
                    title: t.music.playbackReset,
                    description: t.music.playbackResetDesc,
                    confirmLabel: t.common.confirm,
                    cancelLabel: t.common.cancel,
                    destructive: true,
                  );
                  if (confirmed) await controller.reset();
                }()),
              ),
            ],
          ),
      ],
    );
  }

  /// Sends the sound to the picked device and refreshes the row's marks.
  Future<void> _selectAudioDevice(BuildContext context, WidgetRef ref, String name) async {
    await ref.read(musicPlayerProvider.notifier).selectAudioDevice(name);
    // The switch may outlive the pane; a defunct ref takes no invalidate.
    if (!context.mounted) return;
    ref.invalidate(musicAudioDevicesProvider);
  }

  Future<void> _clearDislikes(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    // A whole rulebook's wipe asks first, the way every other clear in the
    // pane does — a mis-tap must not silence half the queue for good.
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.dislikeRulesClearTitle,
      description: t.music.dislikeRulesClearBody,
      confirmLabel: t.music.dislikeRulesClear,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    // A wipe that cannot be written must not read as done — the rulebook
    // stays and the viewer gets the reason (the mine view's clear guard);
    // this pane cannot show the shelf emptying, so the success still speaks.
    final cleared = await ref.read(musicDislikesProvider.notifier).clear();
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: cleared ? context.t.music.dislikeRulesCleared : context.t.music.libraryClearFailed,
      status: cleared ? DsStatus.success : DsStatus.danger,
    );
  }

  Future<void> _clearSwaps(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    // Every remembered swap is a hand-picked answer; a mis-tap must not send
    // the whole shelf back to each platform's default without a word, the
    // way the dislikes wipe one section over asks first.
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.cacheSwapsClear,
      description: t.music.cacheSwapsConfirm,
      confirmLabel: t.common.confirm,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(musicSourceSwapsProvider.notifier).clear();
    if (!context.mounted) return;
    showDsToast(context: context, title: context.t.music.cacheCleared, status: DsStatus.success);
  }

  Future<void> _clearLyricCache(BuildContext context, WidgetRef ref) async {
    await CachedLyricSource.clearLyricCache();
    if (!context.mounted) return;
    ref.invalidate(musicLyricCacheCountProvider);
    showDsToast(context: context, title: context.t.music.cacheCleared, status: DsStatus.success);
  }

  Future<void> _clearOverrides(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: Text(t.music.cacheOverrideClear),
        description: Text(t.music.cacheOverrideConfirm),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(t.common.cancel),
          ),
          DsButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text(t.common.confirm)),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(musicLyricOverridesProvider.notifier).clear();
    if (!context.mounted) return;
    showDsToast(context: context, title: t.music.cacheCleared, status: DsStatus.success);
  }
}

/// The built-in platforms: which of the six answer, in what order they
/// try, and whether each one answers right now. A switched-off platform
/// leaves search, discover and the 换源 walk at once — the registry is the
/// one list they all read.
///
/// The probe is the row's own「测试此源」: the two asks a song really
/// makes, a search and a resolve, timed against a keyword every platform
/// is expected to carry.
final class _BuiltinSourcesSection extends ConsumerStatefulWidget {
  const _BuiltinSourcesSection();

  @override
  ConsumerState<_BuiltinSourcesSection> createState() => _BuiltinSourcesSectionState();
}

final class _BuiltinSourcesSectionState extends ConsumerState<_BuiltinSourcesSection> {
  /// The last probe answer per platform id, null while never probed.
  final Map<String, MusicSourceProbe?> _probes = {};

  /// The platforms with a probe in flight.
  final Set<String> _testing = {};

  Future<void> _probe(String id) async {
    if (_testing.contains(id)) return;
    final source = ref.read(musicAllSourcesProvider).where((source) => source.id == id).firstOrNull;
    if (source == null) return;
    setState(() => _testing.add(id));
    final probe = await probeMusicSource(source);
    if (!mounted) return;
    setState(() {
      _testing.remove(id);
      _probes[id] = probe;
    });
  }

  Future<void> _setEnabled(String id, {required bool enabled}) async {
    final accepted = ref.read(musicSourcePrefsProvider.notifier).setEnabled(id, enabled: enabled);
    if (!mounted) return;
    if (!accepted) {
      showDsToast(context: context, title: context.t.music.sourceLastEnabled, status: DsStatus.warning);
      return;
    }
    // The default cannot stay on a platform that no longer answers: the
    // module would open every session with a dead source.
    if (!enabled && ref.read(musicPlaybackSettingsProvider).defaultSourceId == id) {
      await ref.read(musicPlaybackSettingsProvider.notifier).setDefaultSource('');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final prefs = ref.watch(musicSourcePrefsProvider);
    final sources = ref.watch(musicAllSourcesProvider);
    String describe(String id) {
      if (_testing.contains(id)) return t.music.sourceProbeTesting;
      final probe = _probes[id];
      if (probe == null) return id;
      return probe.ok
          ? t.music.sourceProbeOk(latency: probe.latencyMs)
          : t.music.sourceProbeFailed(error: probe.detail);
    }

    return DsListSection(
      header: Text(t.music.sourcesBuiltin),
      children: [
        DsReorderableList(
          itemCount: prefs.order.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemBuilder: (context, index) {
            final id = prefs.order[index];
            final enabled = !prefs.disabled.contains(id);
            final name = sources.where((source) => source.id == id).firstOrNull?.name ?? id;
            return DsListRow(
              key: ValueKey('music-source-$id'),
              title: Text(name),
              description: Text(
                describe(id),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: _probes[id] == null ? colors.textSubtle : null),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s4,
                children: [
                  DsTooltip(
                    excludeFromSemantics: true,
                    message: t.music.sourceProbeRun,
                    child: DsButton.icon(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      semanticLabel: t.music.sourceProbeRun,
                      onPressed: () => unawaited(_probe(id)),
                      icon: _testing.contains(id)
                          ? const SizedBox(width: 14, height: 14, child: DsSpinner())
                          : const DsIcon(DsIcons.activity, size: 16),
                    ),
                  ),
                  DsSwitch(
                    value: enabled,
                    onChanged: (value) => unawaited(_setEnabled(id, enabled: value)),
                  ),
                ],
              ),
            );
          },
          onReorder: (from, to) => ref.read(musicSourcePrefsProvider.notifier).move(from, to),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(DsSpace.s20, DsSpace.s4, DsSpace.s20, DsSpace.s12),
          child: Text(t.music.sourcesBuiltinDesc, style: theme.typography.caption.copyWith(color: colors.textSubtle)),
        ),
      ],
    );
  }
}

/// The custom-source page: import a lx-style script by paste or by address,
/// then enable, disable or remove it. The script is validated the way
/// lx-music validates it — a named header plus the request contract — and
/// kept verbatim for the runtime that executes it.
final class MusicSourcesPane extends ConsumerWidget {
  /// The pane shown under Settings → Music → 自定义源.
  const MusicSourcesPane({super.key});

  Future<void> _importText(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final field = TextEditingController();
    final script = await showAppDialog<String>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(t.music.importTitle),
        description: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Text(t.music.sourcesImportTextDesc),
            TvInputField(
              controller: field,
              autofocus: true,
              minLines: 6,
              maxLines: 10,
              placeholder: t.music.importScriptHint,
              semanticLabel: t.music.sourcesImportText,
            ),
          ],
        ),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.common.cancel),
          ),
          DsButton(onPressed: () => Navigator.of(context).pop(field.text), child: Text(t.common.confirm)),
        ],
      ),
    );
    field.dispose();
    if (script == null || !context.mounted) return;
    if (script.trim().isEmpty) {
      showDsToast(context: context, title: t.music.importMissing, status: DsStatus.danger);
      return;
    }
    // A pasted address is fetched, the way lx-music's one import box takes
    // both a script and the page it lives at.
    final pasted = Uri.tryParse(script.trim());
    if (pasted != null && (pasted.isScheme('http') || pasted.isScheme('https')) && pasted.host.isNotEmpty) {
      final body = await _downloadScript(context, ref, pasted);
      if (body == null || !context.mounted) return;
      await _runImport(context, ref, () => ref.read(musicSourcesProvider.notifier).importScript(body));
      return;
    }
    await _runImport(context, ref, () => ref.read(musicSourcesProvider.notifier).importScript(script));
  }

  Future<void> _importUrl(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final field = TextEditingController();
    final address = await showAppDialog<String>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(t.music.sourcesImportUrl),
        description: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Text(t.music.sourcesImportUrlDesc),
            TvInputField(
              controller: field,
              autofocus: true,
              clearable: true,
              placeholder: t.music.importUrlHint,
              semanticLabel: t.music.sourcesImportUrl,
            ),
          ],
        ),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.common.cancel),
          ),
          DsButton(onPressed: () => Navigator.of(context).pop(field.text), child: Text(t.common.confirm)),
        ],
      ),
    );
    field.dispose();
    if (address == null || !context.mounted) return;
    final uri = Uri.tryParse(address.trim());
    if (uri == null || !uri.isScheme('http') && !uri.isScheme('https')) {
      // The field IS filled here — “paste a script or fill in a link”
      // would send the reader back to a box that already holds text.
      showDsToast(context: context, title: t.music.importUrlInvalid, status: DsStatus.danger);
      return;
    }
    final script = await _downloadScript(context, ref, uri);
    if (script == null || !context.mounted) return;
    await _runImport(context, ref, () => ref.read(musicSourcesProvider.notifier).importScript(script));
  }

  /// Fetches a script body over the plugin network profile, wording a
  /// failure; null means the toast already showed.
  Future<String?> _downloadScript(BuildContext context, WidgetRef ref, Uri uri) async {
    final t = context.t;
    String? script;
    String? failure;
    try {
      script = await ref.read(musicSourcesProvider.notifier).fetchScript(uri);
    } on Object catch (error) {
      failure = '$error';
    }
    if (!context.mounted) return null;
    if (script == null) {
      showDsToast(
        context: context,
        title: t.music.importDownloadFailed(error: failure ?? ''),
        status: DsStatus.danger,
      );
    }
    return script;
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, MusicCustomSource source) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.sourceDeleteTitle(name: source.name),
      description: t.music.sourceDeleteDesc,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    // The default check reads before the removal: past that await the pane's
    // ref may already be defunct.
    final wasDefault = ref.read(musicPlaybackSettingsProvider).defaultSourceId == source.id;
    await ref.read(musicSourcesProvider.notifier).remove(source.id);
    if (!context.mounted) return;
    if (wasDefault) {
      await ref.read(musicPlaybackSettingsProvider.notifier).setDefaultSource('');
    }
    if (context.mounted) {
      showDsToast(
        context: context,
        title: t.music.sourceDeleted(name: source.name),
        status: DsStatus.success,
      );
    }
  }

  Future<void> _reload(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final runtime = ref.read(lxScriptRuntimeProvider);
    await runtime.load(ref.read(musicSourcesProvider));
    if (!context.mounted) return;
    final errors = runtime.errors;
    showDsToast(
      context: context,
      title: errors.isEmpty
          ? t.music.sourcesReloaded(count: runtime.instances.length)
          : t.music.sourcesReloadedErrors(count: errors.length),
      status: errors.isEmpty ? DsStatus.success : DsStatus.warning,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final sources = ref.watch(musicSourcesProvider);
    String describe(MusicCustomSource source) {
      if (source.description.isNotEmpty) return source.description;
      final meta = [source.author, source.version].where((part) => part.isNotEmpty).join(' · ');
      return meta.isEmpty ? t.music.sourceNoDescription : meta;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        const _BuiltinSourcesSection(),
        DsListSection(
          header: Text(t.music.sourcesSection),
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.clipboardPaste),
              title: Text(t.music.sourcesImportText),
              description: Text(t.music.sourcesImportTextDesc),
              showChevron: true,
              onPressed: () => unawaited(_importText(context, ref)),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.link),
              title: Text(t.music.sourcesImportUrl),
              description: Text(t.music.sourcesImportUrlDesc),
              showChevron: true,
              onPressed: () => unawaited(_importUrl(context, ref)),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.refreshCw),
              title: Text(t.music.sourcesReload),
              description: Text(t.music.sourcesReloadDesc),
              onPressed: () => unawaited(_reload(context, ref)),
            ),
          ],
        ),
        if (sources.isEmpty)
          DsListSection(
            children: [DsEmptyState(title: Text(t.music.sourcesEmpty), description: Text(t.music.sourcesEmptyDesc))],
          )
        else
          DsListSection(
            header: Text(t.music.sourcesImported),
            children: [
              for (final source in sources)
                DsListRow(
                  leading: const DsIcon(DsIcons.fileCode),
                  title: Text(source.name),
                  description: Text(
                    source.enabled ? describe(source) : '${t.music.sourceDisabled} · ${describe(source)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s4,
                    children: [
                      DsSwitch(
                        value: source.enabled,
                        onChanged: (value) =>
                            unawaited(ref.read(musicSourcesProvider.notifier).setEnabled(source.id, enabled: value)),
                      ),
                      DsTooltip(
                        excludeFromSemantics: true,
                        message: t.music.sourceDelete,
                        child: DsButton.icon(
                          variant: DsButtonVariant.secondary,
                          size: DsSize.sm,
                          semanticLabel: t.music.sourceDelete,
                          onPressed: () => unawaited(_remove(context, ref, source)),
                          icon: const DsIcon(DsIcons.trash2, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(DsSpace.s20, DsSpace.s4, DsSpace.s20, DsSpace.s12),
                child: Text(
                  t.music.sourcesCount(count: sources.length),
                  style: theme.typography.caption.copyWith(color: colors.textSubtle),
                ),
              ),
            ],
          ),
        MusicSourceCatalogSection(sources: sources),
      ],
    );
  }
}

/// Runs an import and words its outcome — the script's own name on
/// success, the reason on rejection.
Future<void> _runImport(BuildContext context, WidgetRef ref, Future<MusicSourceImport> Function() work) async {
  final t = context.t;
  try {
    final result = await work();
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: switch (result.outcome) {
        MusicSourceImportOutcome.added => t.music.importDone(name: result.source.name),
        MusicSourceImportOutcome.updated => t.music.importUpdated(name: result.source.name),
      },
      status: DsStatus.success,
    );
  } on MusicSourceFailure catch (failure) {
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: switch (failure.reason) {
        MusicSourceFailureReason.empty => t.music.importMissing,
        MusicSourceFailureReason.notASource => t.music.importNotASource,
        MusicSourceFailureReason.duplicate => t.music.importDuplicate,
        MusicSourceFailureReason.limit => t.music.importLimit(count: kMusicSourceLimit),
      },
      status: DsStatus.danger,
    );
  }
}

/// The built-in catalog: the community sources the app ships names for, one
/// tap each to download the latest script and import it. An entry whose
/// script (or display) name is already among [sources] shows imported.
final class MusicSourceCatalogSection extends ConsumerStatefulWidget {
  /// The section under the imported-source list.
  const MusicSourceCatalogSection({required this.sources, super.key});

  /// The scripts already imported, matched by name.
  final List<MusicCustomSource> sources;

  @override
  ConsumerState<MusicSourceCatalogSection> createState() => _MusicSourceCatalogSectionState();
}

final class _MusicSourceCatalogSectionState extends ConsumerState<MusicSourceCatalogSection> {
  final Set<String> _inFlight = <String>{};

  Future<void> _import(MusicCatalogEntry entry) async {
    if (_inFlight.contains(entry.id)) return;
    setState(() => _inFlight.add(entry.id));
    // The download's own closures run mid-await — a mirror fallback chain
    // can outlive the pane (the rail swap rebuilds this section) — so the
    // two reads are taken now, while the ref is certainly alive. A defunct
    // read inside them would throw out of the fetch and the import would
    // die silently under the catch below.
    final sources = ref.read(musicSourcesProvider.notifier);
    final mirrors = ref.read(githubMirrorProvider);
    try {
      final script = await fetchCatalogScript(
        entry,
        sources.fetchScript,
        // The app's GitHub-acceleration setting orders the routes — the
        // chosen mirror first, the raw address as the fallback.
        routes: (raw) => [for (final candidate in mirrors.candidates(raw.toString())) Uri.parse(candidate)],
      );
      if (!mounted) return;
      await _runImport(context, ref, () => ref.read(musicSourcesProvider.notifier).importScript(script));
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: context.t.music.catalogFetchFailed, status: DsStatus.danger);
    } finally {
      if (mounted) setState(() => _inFlight.remove(entry.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        DsListSection(
          header: Text(t.music.catalogSection),
          children: [
            for (final entry in kMusicSourceCatalog)
              DsListRow(
                leading: const DsIcon(DsIcons.download),
                title: Text(entry.name),
                description: Text(entry.scriptName),
                trailing: _trailing(context, entry),
              ),
          ],
        ),
      ],
    );
  }

  Widget _trailing(BuildContext context, MusicCatalogEntry entry) {
    final t = context.t;
    if (_inFlight.contains(entry.id)) {
      return const Padding(
        padding: EdgeInsets.all(DsSpace.s8),
        child: SizedBox(width: 16, height: 16, child: DsSpinner()),
      );
    }
    final imported = widget.sources.any((source) => entry.names.contains(source.name));
    return DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      onPressed: imported ? null : () => unawaited(_import(entry)),
      child: Text(imported ? t.music.catalogImported : t.music.catalogImport),
    );
  }
}

/// The download page: where files land, the container, the file name, and the
/// post-processing lx-music offers — cover art, tags, a sidecar lyric and the
/// skip-if-present rule.
final class MusicDownloadPane extends ConsumerWidget {
  /// The pane shown under Settings → Music → 下载.
  const MusicDownloadPane({super.key});

  Future<void> _pickDirectory(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    try {
      final selected = (await FilePicker.pickDirectory(dialogTitle: t.music.downloadDirectory))?.toFilePath();
      if (selected == null || selected.trim().isEmpty) return;
      // Past the picker await the pane's ref may already be defunct (the
      // same rule the panes above this one spell out); a defunct read would
      // throw into the catch below and the picked directory would die with
      // it, unwritten and unannounced.
      if (!context.mounted) return;
      final saved = await ref.read(storageFolderOverridesProvider.notifier).set(StorageFolder.music, selected);
      if (!context.mounted) return;
      showDsToast(
        context: context,
        title: saved ? t.music.downloadDirectoryUpdated : t.music.downloadDirectoryFailed,
        status: saved ? DsStatus.success : DsStatus.danger,
      );
    } on Object {
      if (context.mounted) {
        showDsToast(context: context, title: t.music.downloadDirectoryFailed, status: DsStatus.danger);
      }
    }
  }

  Future<void> _editPattern(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final settings = ref.read(musicDownloadSettingsProvider);
    final field = TextEditingController(text: settings.downloadPattern);
    var filled = field.text.trim().isNotEmpty;
    final pattern = await showAppDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AppDialog(
          title: Text(t.music.downloadPattern),
          description: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              Text(t.music.downloadPatternHint),
              TvInputField(
                controller: field,
                autofocus: true,
                clearable: true,
                semanticLabel: t.music.downloadPattern,
                onChanged: (_) => setDialogState(() => filled = field.text.trim().isNotEmpty),
              ),
            ],
          ),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.common.cancel),
            ),
            // Confirm waits for a pattern: a blank confirm quietly reset the
            // template to the default — a dialog that saved not-what-was-on-
            // screen (the `_editField` empty-value rule).
            DsButton(
              onPressed: filled ? () => Navigator.of(context).pop(field.text) : null,
              child: Text(t.common.confirm),
            ),
          ],
        ),
      ),
    );
    field.dispose();
    if (pattern == null || !context.mounted) return;
    await ref.read(musicDownloadSettingsProvider.notifier).setDownloadPattern(pattern);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final settings = ref.watch(musicDownloadSettingsProvider);
    final controller = ref.read(musicDownloadSettingsProvider.notifier);
    final directory = ref.watch(appPathsProvider).music.path;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          header: Text(t.music.downloadDirectory),
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.folderOpen),
              title: Text(t.music.downloadDirectory),
              description: Text(directory, maxLines: 2, overflow: TextOverflow.ellipsis),
              showChevron: true,
              onPressed: () => unawaited(_pickDirectory(context, ref)),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.rotateCcw),
              title: Text(t.music.downloadDirectoryDefault),
              description: Text(t.music.downloadDirectoryDefaultDesc),
              onPressed: () => unawaited(ref.read(storageFolderOverridesProvider.notifier).reset(StorageFolder.music)),
            ),
          ],
        ),
        // The download pipeline in three passes, lx-music's own grouping:
        // how the fetch runs, what the file is called, and what gets
        // written inside it.
        DsListSection(
          header: Text(t.music.downloadBehaviour),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.refreshCw),
              title: t.music.downloadUseOtherSource,
              description: t.music.downloadUseOtherSourceDesc,
              control: DsSwitch(
                semanticLabel: t.music.downloadUseOtherSource,
                value: settings.downloadUseOtherSource,
                onChanged: (value) => unawaited(controller.setDownloadUseOtherSource(value: value)),
              ),
            ),
            SettingsChoiceRow<int>(
              leading: const DsIcon(DsIcons.download),
              title: t.settings.downloadMaxConcurrent,
              description: t.music.downloadMaxConcurrentDesc,
              value: settings.downloadMaxConcurrent,
              options: [for (var count = 1; count <= 5; count++) DsSelectOption(value: count, label: '$count')],
              onChanged: (value) => unawaited(controller.setDownloadMaxConcurrent(value)),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.fileCheck),
              title: t.music.downloadSkipExisting,
              description: t.music.downloadSkipExistingDesc,
              control: DsSwitch(
                semanticLabel: t.music.downloadSkipExisting,
                value: settings.downloadSkipExisting,
                onChanged: (value) => unawaited(controller.setDownloadSkipExisting(value: value)),
              ),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.music.downloadNaming),
          children: [
            SettingsChoiceRow<MusicDownloadType>(
              leading: const DsIcon(DsIcons.fileCog),
              title: t.music.downloadType,
              description: t.music.downloadTypeDesc,
              value: settings.downloadType,
              options: [for (final type in MusicDownloadType.values) DsSelectOption(value: type, label: type.label(t))],
              onChanged: (type) => unawaited(controller.setDownloadType(type)),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.fileCode),
              title: t.music.downloadPattern,
              description: settings.downloadPattern,
              control: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(_editPattern(context, ref)),
                child: Text(t.music.downloadPatternEdit),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.folderTree),
              title: t.music.downloadGroupByList,
              description: t.music.downloadGroupByListDesc,
              control: DsSwitch(
                semanticLabel: t.music.downloadGroupByList,
                value: settings.downloadGroupByList,
                onChanged: (value) => unawaited(controller.setDownloadGroupByList(value: value)),
              ),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.music.downloadTags),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.image),
              title: t.music.downloadEmbedCover,
              description: t.music.downloadEmbedCoverDesc,
              control: DsSwitch(
                semanticLabel: t.music.downloadEmbedCover,
                value: settings.downloadEmbedCover,
                onChanged: (value) => unawaited(controller.setDownloadEmbedCover(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.tag),
              title: t.music.downloadEmbedLyric,
              description: t.music.downloadEmbedLyricDesc,
              control: DsSwitch(
                semanticLabel: t.music.downloadEmbedLyric,
                value: settings.downloadEmbedLyric,
                onChanged: (value) => unawaited(controller.setDownloadEmbedLyric(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.languages),
              title: t.music.downloadIncludeTranslation,
              description: t.music.downloadIncludeTranslationDesc,
              control: DsSwitch(
                semanticLabel: t.music.downloadIncludeTranslation,
                value: settings.downloadIncludeTranslation,
                onChanged: (value) => unawaited(controller.setDownloadIncludeTranslation(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.audioLines),
              title: t.music.downloadIncludeRomanization,
              description: t.music.downloadIncludeRomanizationDesc,
              control: DsSwitch(
                semanticLabel: t.music.downloadIncludeRomanization,
                value: settings.downloadIncludeRomanization,
                onChanged: (value) => unawaited(controller.setDownloadIncludeRomanization(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.fileText),
              title: t.music.downloadWriteLyric,
              description: t.music.downloadWriteLyricDesc,
              control: DsSwitch(
                semanticLabel: t.music.downloadWriteLyric,
                value: settings.downloadWriteLyric,
                onChanged: (value) => unawaited(controller.setDownloadWriteLyric(value: value)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The lyric page: which secondary tracks a line shows, and the viewer's
/// delay — lx-music's 歌词设置 — with the floating desktop window's own half
/// behind a second segment, the way the live module's danmaku page carries
/// its four.
final class MusicLyricPane extends ConsumerStatefulWidget {
  /// The pane shown under Settings → Music → 歌词. [initialSection] is how a
  /// search hit or a stored deep link opens the page on its other half.
  const MusicLyricPane({this.initialSection = SettingsSection.musicLyric, super.key});

  /// The section the page opens on: the player's line or the desktop window.
  final SettingsSection initialSection;

  @override
  ConsumerState<MusicLyricPane> createState() => _MusicLyricPaneState();
}

final class _MusicLyricPaneState extends ConsumerState<MusicLyricPane> {
  late SettingsSection _section = widget.initialSection;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final desktopSupported = ref.watch(musicDesktopLyricSupportedProvider).value ?? false;
    final sections = [
      for (final section in [SettingsSection.musicLyric, ...settingsChildrenOf(SettingsSection.musicLyric)])
        if (section != SettingsSection.musicDesktopLyric || desktopSupported) section,
    ];
    final effectiveSection = desktopSupported ? _section : SettingsSection.musicLyric;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        // Two names do not always fit a narrow pane: the control scrolls
        // sideways instead of squeezing its own segments.
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DsSegmentedControl<SettingsSection>(
              value: effectiveSection,
              semanticLabel: t.settings.navMusicLyric,
              segments: [for (final section in sections) DsSegment(value: section, label: Text(section.label(t)))],
              onChanged: (value) => setState(() => _section = value),
            ),
          ),
        ),
        if (effectiveSection == SettingsSection.musicDesktopLyric)
          const _DesktopLyricSection()
        else
          _playerSection(context, ref),
      ],
    );
  }

  Widget _playerSection(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final settings = ref.watch(musicLyricsSettingsProvider);
    final controller = ref.read(musicLyricsSettingsProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        // The sample the switches below repaint: a lyric setting is
        // seen here rather than only in the player.
        const MusicLyricPreview(),
        // What a line carries, how it paints, and where its clock sits —
        // three concerns the reference keeps apart.
        DsListSection(
          header: Text(t.music.lyricContent),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.languages),
              title: t.music.lyricTranslation,
              description: t.music.lyricTranslationDesc,
              control: DsSwitch(
                semanticLabel: t.music.lyricTranslation,
                value: settings.showTranslation,
                onChanged: (value) => unawaited(controller.setShowTranslation(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.audioLines),
              title: t.music.lyricRomanization,
              description: t.music.lyricRomanizationDesc,
              control: DsSwitch(
                semanticLabel: t.music.lyricRomanization,
                value: settings.showRomanization,
                onChanged: (value) => unawaited(controller.setShowRomanization(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.arrowUpDown),
              title: t.music.lyricSwapSecondary,
              description: t.music.lyricSwapSecondaryDesc,
              control: DsSwitch(
                semanticLabel: t.music.lyricSwapSecondary,
                value: settings.swapLyricSecondary,
                onChanged: (value) => unawaited(controller.setSwapLyricSecondary(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.circleLanguage),
              title: t.music.lyricTraditionalize,
              description: t.music.lyricTraditionalizeDesc,
              control: DsSwitch(
                semanticLabel: t.music.lyricTraditionalize,
                value: settings.traditionalizeLyric,
                onChanged: (value) => unawaited(controller.setTraditionalizeLyric(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.audioLines),
              title: t.music.lyricWordTimed,
              description: t.music.lyricWordTimedDesc,
              control: DsSwitch(
                semanticLabel: t.music.lyricWordTimed,
                value: settings.playWordLyrics,
                onChanged: (value) => unawaited(controller.setPlayWordLyrics(value: value)),
              ),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.music.lyricDisplay),
          children: [
            SettingsChoiceRow<MusicLyricStyle>(
              leading: const DsIcon(DsIcons.sparkles),
              title: t.music.lyricStyle,
              description: t.music.lyricStyleDesc,
              value: settings.lyricStyle,
              options: [
                for (final style in MusicLyricStyle.values) DsSelectOption(value: style, label: style.label(t)),
              ],
              onChanged: (value) => unawaited(controller.setLyricStyle(value)),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.eye),
              title: t.music.lyricBlur,
              description: t.music.lyricBlurDesc,
              control: DsSwitch(
                semanticLabel: t.music.lyricBlur,
                value: settings.lyricBlur,
                onChanged: (value) => unawaited(controller.setLyricBlur(value: value)),
              ),
            ),
            // One continuous slider instead of six presets; the ten-percent
            // steps match the quick panel's +/- buttons.
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.fontSize),
              title: t.music.lyricFontScale,
              description: t.music.lyricFontScaleDesc,
              detail: Text('${settings.lyricFontScale}%'),
              controlWidth: 220,
              control: DsSlider(
                value: settings.lyricFontScale.toDouble(),
                min: 100,
                max: 200,
                divisions: 10,
                semanticLabel: t.music.lyricFontScale,
                semanticFormatter: (value) => '${value.round()}%',
                onChanged: (value) => unawaited(controller.setLyricFontScale(value.round())),
              ),
            ),
            SettingsChoiceRow<MusicLyricAlignment>(
              leading: const DsIcon(DsIcons.alignLeft),
              title: t.music.lyricAlignment,
              description: t.music.lyricAlignmentDesc,
              value: settings.lyricAlignment,
              options: [
                for (final alignment in MusicLyricAlignment.values)
                  DsSelectOption(value: alignment, label: alignment.label(t)),
              ],
              onChanged: (value) => unawaited(controller.setLyricAlignment(value)),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.maximize2),
              title: t.music.lyricZoomActive,
              description: t.music.lyricZoomActiveDesc,
              control: DsSwitch(
                semanticLabel: t.music.lyricZoomActive,
                value: settings.lyricZoomActive,
                onChanged: (value) => unawaited(controller.setLyricZoomActive(value: value)),
              ),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.music.lyricTiming),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.percent),
              title: t.music.lyricProgress,
              description: t.music.lyricProgressDesc,
              control: DsSwitch(
                semanticLabel: t.music.lyricProgress,
                value: settings.lyricProgress,
                onChanged: (value) => unawaited(controller.setLyricProgress(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.arrowUpDown),
              title: t.music.lyricDragSeek,
              description: t.music.lyricDragSeekDesc,
              control: DsSwitch(
                semanticLabel: t.music.lyricDragSeek,
                value: settings.lyricDragSeek,
                onChanged: (value) => unawaited(controller.setLyricDragSeek(value: value)),
              ),
            ),
            // Fine 100 ms steps with the value and the reset beside the
            // slider: nine far-apart presets never landed on the real delay.
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.clock),
              title: t.music.lyricOffset,
              description: t.music.lyricOffsetDesc,
              detail: Text(musicLyricOffsetLabel(t, settings.lyricOffsetMs)),
              controlWidth: 260,
              control: Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(
                    child: DsSlider(
                      // The stored offset clamps wider (±60000, hand-edited
                      // prefs included) than this slider speaks (±2000);
                      // feeding the raw value trips the slider's range
                      // assertion — the desktop-lyric sliders above clamp at
                      // the feed the same way.
                      value: settings.lyricOffsetMs.toDouble().clamp(-2000.0, 2000.0),
                      min: -2000,
                      max: 2000,
                      divisions: 40,
                      semanticLabel: t.music.lyricOffset,
                      semanticFormatter: (value) => musicLyricOffsetLabel(t, value.round()),
                      onChanged: (value) => unawaited(controller.setLyricOffsetMs(value.round())),
                    ),
                  ),
                  DsTooltip(
                    excludeFromSemantics: true,
                    message: t.music.lyricOffsetReset,
                    child: DsButton.icon(
                      variant: DsButtonVariant.ghost,
                      size: DsSize.sm,
                      semanticLabel: t.music.lyricOffsetReset,
                      onPressed: settings.lyricOffsetMs == 0 ? null : () => unawaited(controller.setLyricOffsetMs(0)),
                      icon: const DsIcon(DsIcons.rotateCcw, size: 14),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        // The lock screen's own switch, where the platform can actually
        // carry one: iOS's Live Activity. Elsewhere the bridge degrades to a
        // no-op, and a switch that turns nothing would sit here reading as a
        // broken knob — so the row stays off those platforms entirely.
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
          DsListSection(
            header: Text(t.music.lockScreenSection),
            children: [
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.smartphone),
                title: t.music.lockScreenLyrics,
                description: t.music.lockScreenLyricsDesc,
                control: DsSwitch(
                  semanticLabel: t.music.lockScreenLyrics,
                  value: settings.lockScreenLyrics,
                  onChanged: (value) => unawaited(controller.setLockScreenLyrics(value: value)),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// The lyric page's desktop half: show/lock the native overlay and its type —
/// direct sliders, one-tap colour swatches (plus custom colour dialog), and
/// segmented controls paired with a live preview of the floating overlay.
final class _DesktopLyricSection extends ConsumerWidget {
  /// The desktop half of the lyric page.
  const _DesktopLyricSection();

  static const List<int> _colors = [0xFFFFFFFF, 0xFFFFE066, 0xFF67E8F9, 0xFFF9A8D4, 0xFF86EFAC, 0xFFFDBA74];
  static const List<int> _strokeColors = [0xFF000000, 0xFF1E293B, 0xFFFFFFFF, 0xFF9CA3AF];

  String _alignmentLabel(Translations t, audio.DesktopLyricAlignment alignment) => switch (alignment) {
    audio.DesktopLyricAlignment.left => t.music.desktopLyricAlignLeft,
    audio.DesktopLyricAlignment.center => t.music.desktopLyricAlignCenter,
    audio.DesktopLyricAlignment.right => t.music.desktopLyricAlignRight,
  };

  String _colorLabel(Translations t, int color) => switch (color) {
    0xFFFFFFFF => t.music.desktopLyricColorWhite,
    0xFFFFE066 => t.music.desktopLyricColorYellow,
    0xFF67E8F9 => t.music.desktopLyricColorCyan,
    0xFFF9A8D4 => t.music.desktopLyricColorPink,
    0xFF86EFAC => t.music.desktopLyricColorGreen,
    0xFF000000 => t.music.desktopLyricColorBlack,
    0xFF1E293B => t.music.desktopLyricColorSlate,
    0xFF9CA3AF => t.music.desktopLyricColorGray,
    _ => t.music.desktopLyricColorOrange,
  };

  String _skinLabel(Translations t, String id) => switch (id) {
    DesktopLyricSkins.space => t.music.desktopLyricBubbleSkinSpace,
    DesktopLyricSkins.ocean => t.music.desktopLyricBubbleSkinOcean,
    DesktopLyricSkins.snow => t.music.desktopLyricBubbleSkinSnow,
    DesktopLyricSkins.romance => t.music.desktopLyricBubbleSkinRomance,
    DesktopLyricSkins.forest => t.music.desktopLyricBubbleSkinForest,
    _ => id,
  };

  String _effectLabel(Translations t, String id) => switch (id) {
    'auto' => t.music.desktopLyricEffectAuto,
    'classic' => t.music.desktopLyricEffectClassic,
    'shimmer' => t.music.desktopLyricEffectShimmer,
    'breathe' => t.music.desktopLyricEffectBreathe,
    'starlight' => t.music.desktopLyricEffectStarlight,
    'bounce' => t.music.desktopLyricEffectBounce,
    'wave' => t.music.desktopLyricEffectWave,
    'neon' => t.music.desktopLyricEffectNeon,
    _ => id,
  };

  Future<void> _setEnabled(BuildContext context, WidgetRef ref, bool value) async {
    final t = context.t;
    final ok = await ref.read(musicPlayerProvider.notifier).setDesktopLyricVisible(visible: value);
    if (!context.mounted) return;
    if (value && !ok) {
      showDsToast(context: context, title: t.music.desktopLyricsUnavailable, status: DsStatus.warning);
    }
  }

  Future<void> _pickCustomColor(BuildContext context, int current, Future<void> Function(int) onPicked) async {
    final picked = await showDanmakuColorPanel(context, initial: current);
    if (picked != null) {
      await onPicked(picked);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final settings = ref.watch(musicDesktopLyricsSettingsProvider);
    final controller = ref.read(musicDesktopLyricsSettingsProvider.notifier);
    final fontSize = settings.desktopLyricFontSize.clamp(20.0, 64.0);
    final opacity = settings.desktopLyricOpacity.clamp(0.3, 1.0);
    final strokeWidth = settings.desktopLyricStrokeWidth.clamp(0.0, 4.0);
    final lineGap = settings.desktopLyricLineGap.clamp(0, 25);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        const MusicDesktopLyricPreview(),
        DsListSection(
          header: Text(t.music.desktopLyricShow),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.monitor),
              title: t.music.desktopLyrics,
              description: t.music.desktopLyricEnableDesc,
              control: DsSwitch(
                semanticLabel: t.music.desktopLyrics,
                value: settings.desktopLyrics,
                onChanged: (value) => unawaited(_setEnabled(context, ref, value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.lock),
              title: t.music.desktopLyricLock,
              description: t.music.desktopLyricLockDesc,
              control: DsSwitch(
                semanticLabel: t.music.desktopLyricLock,
                value: settings.desktopLyricLocked,
                onChanged: (value) =>
                    unawaited(ref.read(musicPlayerProvider.notifier).setDesktopLyricLocked(locked: value)),
              ),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.music.desktopLyricStyleSection),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.palette),
              title: t.music.desktopLyricTextColor,
              description: t.music.desktopLyricTextColorDesc,
              controlWidth: 260,
              control: _DesktopColorSwatchStrip(
                presets: _colors,
                value: settings.desktopLyricTextColor,
                labelOf: (color) => _colorLabel(t, color),
                customLabel: t.settings.themeColorCustom,
                onSelect: (value) => unawaited(controller.setDesktopLyricTextColor(value)),
                onCustom: () => unawaited(
                  _pickCustomColor(context, settings.desktopLyricTextColor, controller.setDesktopLyricTextColor),
                ),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.type),
              title: t.music.desktopLyricFontSize,
              description: t.music.desktopLyricFontSizeDesc,
              detail: Text('${fontSize.round()} px'),
              controlWidth: 220,
              control: DsSlider(
                value: fontSize,
                min: 20,
                max: 64,
                divisions: 22,
                semanticLabel: t.music.desktopLyricFontSize,
                semanticFormatter: (value) => '${value.round()} px',
                onChanged: (value) => unawaited(controller.setDesktopLyricFontSize(value.roundToDouble())),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.droplet),
              title: t.music.desktopLyricOpacity,
              description: t.music.desktopLyricOpacityDesc,
              detail: Text('${(opacity * 100).round()}%'),
              controlWidth: 220,
              control: DsSlider(
                value: opacity,
                min: 0.3,
                divisions: 14,
                semanticLabel: t.music.desktopLyricOpacity,
                semanticFormatter: (value) => '${(value * 100).round()}%',
                onChanged: (value) => unawaited(controller.setDesktopLyricOpacity((value * 20).round() / 20)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.contrast),
              title: t.music.desktopLyricStrokeWidth,
              description: t.music.desktopLyricStrokeWidthDesc,
              detail: Text(strokeWidth <= 0 ? t.music.desktopLyricStrokeNone : '${strokeWidth.toStringAsFixed(1)} px'),
              controlWidth: 220,
              control: DsSlider(
                value: strokeWidth,
                max: 4,
                divisions: 8,
                semanticLabel: t.music.desktopLyricStrokeWidth,
                semanticFormatter: (value) =>
                    value <= 0 ? t.music.desktopLyricStrokeNone : '${value.toStringAsFixed(1)} px',
                onChanged: (value) => unawaited(controller.setDesktopLyricStrokeWidth((value * 2).round() / 2)),
              ),
            ),
            Opacity(
              opacity: strokeWidth <= 0 ? 0.52 : 1.0,
              child: SettingsConfigRow(
                leading: const DsIcon(DsIcons.palette),
                title: t.music.desktopLyricStrokeColor,
                description: t.music.desktopLyricStrokeColorDesc,
                controlWidth: 220,
                control: _DesktopColorSwatchStrip(
                  presets: _strokeColors,
                  value: settings.desktopLyricStrokeColor,
                  labelOf: (color) => _colorLabel(t, color),
                  customLabel: t.settings.themeColorCustom,
                  onSelect: strokeWidth <= 0
                      ? null
                      : (value) => unawaited(controller.setDesktopLyricStrokeColor(value)),
                  onCustom: strokeWidth <= 0
                      ? null
                      : () => unawaited(
                          _pickCustomColor(
                            context,
                            settings.desktopLyricStrokeColor,
                            controller.setDesktopLyricStrokeColor,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
        // How the lines sit, as against how they paint above.
        DsListSection(
          header: Text(t.music.desktopLyricLayoutSection),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.arrowUpDown),
              title: t.music.desktopLyricLineGap,
              description: t.music.desktopLyricLineGapDesc,
              detail: Text('$lineGap px'),
              controlWidth: 220,
              control: DsSlider(
                value: lineGap.toDouble(),
                max: 25,
                divisions: 25,
                semanticLabel: t.music.desktopLyricLineGap,
                semanticFormatter: (value) => '${value.round()} px',
                onChanged: (value) => unawaited(controller.setDesktopLyricLineGap(value.round())),
              ),
            ),
            SettingsSegmentedRow<bool>(
              leading: const DsIcon(DsIcons.alignVerticalJustifyCenter),
              title: t.music.desktopLyricDirection,
              description: t.music.desktopLyricDirectionDesc,
              value: settings.desktopLyricVertical,
              controlWidth: 200,
              options: [
                (value: false, label: t.music.desktopLyricDirectionHorizontal),
                (value: true, label: t.music.desktopLyricDirectionVertical),
              ],
              onChanged: (vertical) => unawaited(controller.setDesktopLyricVertical(value: vertical)),
            ),
            SettingsSegmentedRow<audio.DesktopLyricAlignment>(
              leading: const DsIcon(DsIcons.alignLeft),
              title: t.music.desktopLyricAlignment,
              description: t.music.desktopLyricAlignmentDesc,
              value: settings.desktopLyricAlignment,
              controlWidth: 220,
              options: [
                for (final alignment in audio.DesktopLyricAlignment.values)
                  (value: alignment, label: _alignmentLabel(t, alignment)),
              ],
              onChanged: (value) => unawaited(controller.setDesktopLyricAlignment(value)),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.bold),
              title: t.music.desktopLyricBoldLine,
              description: t.music.desktopLyricBoldLineDesc,
              control: DsSwitch(
                semanticLabel: t.music.desktopLyricBoldLine,
                value: settings.desktopLyricBoldLine,
                onChanged: (value) => unawaited(controller.setDesktopLyricBoldLine(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.languages),
              title: t.music.desktopLyricBoldExtended,
              description: t.music.desktopLyricBoldExtendedDesc,
              control: DsSwitch(
                semanticLabel: t.music.desktopLyricBoldExtended,
                value: settings.desktopLyricBoldExtended,
                onChanged: (value) => unawaited(controller.setDesktopLyricBoldExtended(value: value)),
              ),
            ),
          ],
        ),
        // The bubble: which skin sits behind the words (live-painted
        // previews, so a tile never lies about its window), how opaque it is,
        // and whether the upcoming line shows at all.
        DsListSection(
          header: Text(t.music.desktopLyricBubbleSection),
          children: [
            _DesktopSkinGallery(
              value: settings.desktopLyricBubbleSkin,
              offLabel: t.music.desktopLyricBubbleOff,
              labelOf: (id) => _skinLabel(t, id),
              onSelect: (id) => unawaited(controller.setDesktopLyricBubbleSkin(id)),
            ),
            Opacity(
              opacity: settings.desktopLyricBubbleSkin.isEmpty ? 0.52 : 1.0,
              child: SettingsConfigRow(
                leading: const DsIcon(DsIcons.droplet),
                title: t.music.desktopLyricBubbleOpacity,
                description: t.music.desktopLyricBubbleOpacityDesc,
                detail: Text('${(settings.desktopLyricBubbleOpacity * 100).round()}%'),
                controlWidth: 220,
                control: DsSlider(
                  value: settings.desktopLyricBubbleOpacity.clamp(0.2, 1.0),
                  min: 0.2,
                  divisions: 8,
                  semanticLabel: t.music.desktopLyricBubbleOpacity,
                  semanticFormatter: (value) => '${(value * 100).round()}%',
                  onChanged: settings.desktopLyricBubbleSkin.isEmpty
                      ? null
                      : (value) => unawaited(controller.setDesktopLyricBubbleOpacity((value * 20).round() / 20)),
                ),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.layoutList),
              title: t.music.desktopLyricSingleLine,
              description: t.music.desktopLyricSingleLineDesc,
              control: DsSwitch(
                semanticLabel: t.music.desktopLyricSingleLine,
                value: settings.desktopLyricSingleLine,
                onChanged: (value) => unawaited(controller.setDesktopLyricSingleLine(value: value)),
              ),
            ),
          ],
        ),
        // The main line's flourish — 智能推荐 lets the window pick per song.
        DsListSection(
          header: Text(t.music.desktopLyricEffectSection),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.sparkles),
              title: t.music.desktopLyricEffectSection,
              description: t.music.desktopLyricEffectDesc,
              controlWidth: 300,
              control: DsChoiceChips<String>(
                value: settings.desktopLyricEffect,
                semanticLabel: t.music.desktopLyricEffectSection,
                onChanged: (value) => unawaited(controller.setDesktopLyricEffect(value)),
                options: [
                  for (final id in const [
                    'auto',
                    'classic',
                    'shimmer',
                    'breathe',
                    'starlight',
                    'bounce',
                    'wave',
                    'neon',
                  ])
                    DsChipOption(value: id, label: Text(_effectLabel(t, id))),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The bubble-skin picker: an off tile plus the five scenes, each painted
/// live by the same painter the window's PNG bakes from.
final class _DesktopSkinGallery extends StatelessWidget {
  const _DesktopSkinGallery({
    required this.value,
    required this.offLabel,
    required this.labelOf,
    required this.onSelect,
  });

  /// The selected skin id ('' for off).
  final String value;

  /// The off tile's label.
  final String offLabel;

  final String Function(String id) labelOf;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = theme.colors;

    Widget tile(String id, String label) {
      final selected = value == id;
      return DsPressable(
        semanticLabel: label,
        selected: selected,
        onPressed: () => onSelect(id),
        builder: (context, states, _) {
          final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return AnimatedContainer(
            duration: PlMotion.of(context).tone,
            curve: PlMotion.of(context).toneCurve,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? colors.accent : (hovered ? colors.textSubtle : colors.border),
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s6,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 118,
                    height: 40,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (id.isEmpty)
                          ColoredBox(color: colors.control)
                        else
                          CustomPaint(painter: DesktopLyricSkinPreviewPainter(id)),
                        if (id.isEmpty)
                          Center(
                            child: Text(label, style: theme.typography.caption.copyWith(color: colors.textMuted)),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 2, bottom: 2),
                  child: Text(
                    id.isEmpty ? offLabel : label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(
                      color: selected ? colors.accent : colors.textMuted,
                      fontWeight: selected ? FontWeight.w600 : null,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    }

    return Wrap(
      spacing: DsSpace.s12,
      runSpacing: DsSpace.s12,
      children: [tile('', offLabel), for (final id in DesktopLyricSkins.ids) tile(id, labelOf(id))],
    );
  }
}

/// Inline row of circular colour swatches plus a custom-colour picker button.
final class _DesktopColorSwatchStrip extends StatelessWidget {
  const _DesktopColorSwatchStrip({
    required this.presets,
    required this.value,
    required this.labelOf,
    required this.customLabel,
    required this.onSelect,
    required this.onCustom,
  });

  final List<int> presets;
  final int value;
  final String Function(int color) labelOf;
  final String customLabel;

  /// Null while the stroke is off: the row's half opacity says the swatches
  /// are asleep, so they answer nothing rather than quietly setting a colour
  /// nothing uses.
  final ValueChanged<int>? onSelect;
  final VoidCallback? onCustom;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final isCustom = !presets.contains(value);

    Widget dot({
      required Color fill,
      required bool selected,
      required String semanticLabel,
      required VoidCallback? onPressed,
      DsIconData? glyph,
    }) {
      final light = fill.computeLuminance() > 0.55;
      final iconColor = light ? const Color(0xFF111827) : const Color(0xFFFFFFFF);
      return DsPressable(
        semanticLabel: semanticLabel,
        selected: selected,
        onPressed: onPressed,
        builder: (context, states, _) {
          final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return AnimatedContainer(
            duration: PlMotion.of(context).tone,
            curve: PlMotion.of(context).toneCurve,
            width: 28,
            height: 28,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected
                    ? colors.accent
                    : hovered
                    ? colors.textSubtle
                    : colors.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                border: Border.all(color: colors.border.withValues(alpha: 0.45), width: 0.5),
              ),
              child: glyph != null
                  ? Center(child: DsIcon(glyph, size: 12, color: iconColor))
                  : selected
                  ? Center(child: DsIcon(DsIcons.check, size: 12, color: iconColor))
                  : null,
            ),
          );
        },
      );
    }

    return Wrap(
      alignment: WrapAlignment.end,
      spacing: DsSpace.s6,
      runSpacing: DsSpace.s6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final preset in presets)
          dot(
            fill: Color(preset),
            selected: value == preset,
            semanticLabel: labelOf(preset),
            onPressed: onSelect == null ? null : () => onSelect!(preset),
          ),
        dot(
          fill: isCustom ? Color(value) : colors.control,
          selected: isCustom,
          semanticLabel: customLabel,
          glyph: DsIcons.palette,
          onPressed: onCustom,
        ),
      ],
    );
  }
}

/// The preset id the dropdown reads as the configuration in force: a
/// built-in's own id, a saved preset's `custom:<id>`, `custom` for a
/// hand-tuned curve, `flat` for all-zero bands. A `custom:<id>` whose shelf
/// entry is gone reads as the hand-tuned state it now is — the centre
/// page's own fallback — so the value never renders against an option that
/// no longer exists.
String _presetValueOf(MusicEqConfig eq, Set<String> presetIds) {
  final presetId = eq.presetId;
  if (presetId == null) return eq.isFlat ? 'flat' : 'custom';
  return presetIds.contains(presetId) ? presetId : 'custom';
}

/// The sound-effect page: the master bypass, the built-in presets, the
/// preamp and the ten-band graphic equalizer with its predicted response.
///
/// The page edits the stored configuration; the player controller watches it
/// and speaks the derived `af` chain to this instance's engine, so nothing
/// here knows what mpv spells the filters as.
final class MusicEqPane extends ConsumerWidget {
  /// The pane shown under Settings → Music → 音效.
  const MusicEqPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final eq = ref.watch(musicEqProvider);
    final applyFailed = ref.watch(musicEqApplyFailedProvider);
    final controller = ref.read(musicEqProvider.notifier);
    final customPresetIds = {
      for (final mine in ref.watch(musicCustomPresetsProvider)) '$kMusicCustomPresetPrefix${mine.id}',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          header: Text(t.music.eqSection),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.audioLines),
              title: t.music.eqEnabled,
              description: t.music.eqEnabledDesc,
              control: DsSwitch(
                semanticLabel: t.music.eqEnabled,
                value: eq.enabled,
                onChanged: (value) => unawaited(controller.update(eq.copyWith(enabled: value))),
              ),
            ),
            SettingsChoiceRow<String>(
              leading: const DsIcon(DsIcons.waves),
              title: t.music.eqPreset,
              description: t.music.eqPresetDesc,
              value: _presetValueOf(eq, customPresetIds),
              options: [
                for (final preset in kMusicEqPresets) DsSelectOption(value: preset.id, label: presetLabel(t, preset)),
                // 「自定义」是手工调出的状态而非可选目标：只在当前值确为自定义时
                // 作为回显项出现，选它才有意义，否则是一个点了没反应的死选项。
                if (_presetValueOf(eq, customPresetIds) == 'custom')
                  DsSelectOption(value: 'custom', label: t.music.eqPresetCustom),
                for (final mine in ref.watch(musicCustomPresetsProvider))
                  DsSelectOption(value: '$kMusicCustomPresetPrefix${mine.id}', label: mine.name),
              ],
              onChanged: (id) {
                for (final preset in kMusicEqPresets) {
                  if (preset.id == id) {
                    unawaited(controller.applyPreset(preset));
                    return;
                  }
                }
                for (final mine in ref.read(musicCustomPresetsProvider)) {
                  if ('$kMusicCustomPresetPrefix${mine.id}' == id) {
                    unawaited(controller.applyCustomPreset(mine));
                    return;
                  }
                }
              },
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.slidersVertical),
              title: t.music.eqPreamp,
              description: t.music.eqPreampDesc,
              control: _PreampField(eq: eq, controller: controller),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.rotateCcw),
              title: Text(t.music.eqReset),
              description: Text(t.music.eqResetDesc),
              onPressed: () => unawaited(_resetEq(context, ref)),
            ),
          ],
        ),
        if (applyFailed)
          Padding(
            padding: const EdgeInsets.fromLTRB(DsSpace.s20, 0, DsSpace.s20, 0),
            // The text role of danger, not the fill: the fill is a surface
            // paint and its contrast as body ink falls short of the floor.
            child: Text(t.music.eqApplyFailed, style: theme.typography.caption.copyWith(color: colors.danger.text)),
          ),
        // The work itself — the bands, the enhancement chain, the nodes, the
        // loudness meter and the curve editor — lives on the module's own
        // 音效中心 page, which the transport bar opens too. Saying it twice in
        // settings was the second door the viewer reads as a mess; this row is
        // the way in, and the switch and preset above stay because they are the
        // two things worth setting without leaving the settings surface.
        DsListSection(
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.audioLines),
              title: Text(t.music.eqCenter),
              description: Text(t.music.eqCenterSubtitle),
              showChevron: true,
              onPressed: () => unawaited(context.push(RouteNames.musicEffects)),
            ),
          ],
        ),
      ],
    );
  }

  /// The pane's reset asks first, the way this pane's clears and the sound
  /// centre's own reset do — a hand-tuned curve that never became a preset
  /// cannot be brought back.
  Future<void> _resetEq(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.eqReset,
      description: t.music.eqResetConfirm,
      confirmLabel: t.music.eqReset,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(musicEqProvider.notifier).reset();
  }

  /// The preset's display name; the ids are the model's, the words are the
  /// listener's.
  static String presetLabel(Translations t, MusicEqPreset preset) => switch (preset.id) {
    'pop' => t.music.eqPresetPop,
    'rock' => t.music.eqPresetRock,
    'classical' => t.music.eqPresetClassical,
    'jazz' => t.music.eqPresetJazz,
    'electronic' => t.music.eqPresetElectronic,
    'bass' => t.music.eqPresetBass,
    'vocal' => t.music.eqPresetVocal,
    'live' => t.music.eqPresetLive,
    _ => t.music.eqPresetFlat,
  };
}

/// The preamp control: a slider plus the exact dB figure beside it, dragging
/// throttled by the controller's own persistence round-trip.
final class _PreampField extends ConsumerWidget {
  const _PreampField({required this.eq, required this.controller});

  final MusicEqConfig eq;
  final MusicEqController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    const span = kMusicEqMaxPreamp - kMusicEqMinPreamp;
    return Row(
      spacing: DsSpace.s8,
      children: [
        Expanded(
          child: DsSlider(
            value: (eq.preampDb - kMusicEqMinPreamp) / span,
            semanticLabel: t.music.eqPreamp,
            semanticFormatter: (value) => '${(kMusicEqMinPreamp + value * span).toStringAsFixed(1)} dB',
            onChanged: eq.enabled ? (value) => unawaited(controller.setPreamp(kMusicEqMinPreamp + value * span)) : null,
          ),
        ),
        Text(
          // Zero reads bare (the ten-band board's rule), and a bypassed
          // slider's figure dims with it — the FxRow's dead-readout rule.
          '${eq.preampDb > 0 ? '+' : ''}${eq.preampDb.toStringAsFixed(1)} dB',
          style: theme.typography.numeric(theme.typography.body.copyWith(color: eq.enabled ? null : colors.textSubtle)),
        ),
      ],
    );
  }
}

/// One enhancement effect's row: its switch, its strength slider with the
/// exact figure it stands at, and the declared cost — the spec's honesty
/// rule, in words the listener reads before enabling, not after.
///
/// Two effects carry no amount: 响度均衡 and 环境声场 ride fixed filter
/// parameters in the engine, so their rows draw the switch alone — a slider
/// that changed nothing would be the one dishonest control on the page.
/// With the master bypass off the whole row dims: nothing is applied, so
/// nothing looks adjustable.
final class MusicFxRow extends ConsumerWidget {
  const MusicFxRow({required this.id, required this.eq, required this.controller, super.key});

  final String id;
  final MusicEqConfig eq;
  final MusicEqController controller;

  /// The effects whose engine chain ignores the node's amount: the switch
  /// is the whole control.
  static const Set<String> _kFixedAmount = <String>{'loudness', 'surround'};

  /// The strength slider's readout, in the units the engine spells: a share
  /// of the effect's own scale, one decimal. Where the engine clamps (the
  /// panner's depth stops at 2.0) the label clamps with it — the honesty
  /// rule is that the spoken figure is the heard one.
  static String _amountLabel(String id, double amount) => switch (id) {
    // The rate pill's mark: a multiplier reads “×”, not a bare letter x.
    // Zero reads bare — the ten-band board's rule.
    'pitch' => '${(0.5 + amount).toStringAsFixed(2)}×',
    'bass' => '${amount * 8 > 0 ? '+' : ''}${(amount * 8).toStringAsFixed(1)} dB',
    'vocal' => '${amount * 4 > 0 ? '+' : ''}${(amount * 4).toStringAsFixed(1)} dB',
    'width' => '${(1 + amount * 1.5).toStringAsFixed(2)}×',
    'dynamics' => '${(2 + amount * 2).toStringAsFixed(1)}:1',
    'reverb' => '${(amount * 100).round()}%',
    'panner' => (amount * 3).clamp(0.1, 2).toStringAsFixed(1),
    _ => '${(amount * 100).round()}%',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final node = eq.effectOf(id);
    // The row's own switch decides visibility, not `effectOn` (which folds
    // the amount in): a slider dragged to zero would otherwise delete
    // itself, and with the switch still reading on there is no way back
    // from this row. Switching the effect off removes its slider (the
    // switch stays to bring it back); only the master bypass keeps a
    // slider in view — dead, and its figure dimmed with it.
    final on = node.enabled;
    final live = eq.enabled && node.enabled;
    final hasAmount = !_kFixedAmount.contains(id);

    final title = switch (id) {
      'loudness' => t.music.eqFxLoudness,
      'bass' => t.music.eqFxBass,
      'vocal' => t.music.eqFxVocal,
      'width' => t.music.eqFxWidth,
      'surround' => t.music.eqFxSurround,
      'reverb' => t.music.eqFxReverb,
      'panner' => t.music.eqFxPanner,
      'pitch' => t.music.eqFxPitch,
      _ => t.music.eqFxDynamics,
    };
    final description = switch (id) {
      'loudness' => t.music.eqFxLoudnessDesc,
      'bass' => t.music.eqFxBassDesc,
      'vocal' => t.music.eqFxVocalDesc,
      'width' => t.music.eqFxWidthDesc,
      'surround' => t.music.eqFxSurroundDesc,
      'reverb' => t.music.eqFxReverbDesc,
      'panner' => t.music.eqFxPannerDesc,
      'pitch' => t.music.eqFxPitchDesc,
      _ => t.music.eqFxDynamicsDesc,
    };

    Widget? amountControl;
    if (on && hasAmount) {
      amountControl = Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: DsSlider(
              value: node.amount,
              semanticLabel: title,
              semanticFormatter: (value) => _amountLabel(id, value),
              onChanged: live ? (value) => unawaited(controller.setEffect(id, amount: value)) : null,
            ),
          ),
          // ScaleDown like the EQ page's loudness reading: the readouts must
          // shrink rather than wrap, or a magnified font makes each row's
          // figures sit at a different height.
          SizedBox(
            width: 72,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                _amountLabel(id, node.amount),
                textAlign: TextAlign.end,
                style: theme.typography.numeric(
                  theme.typography.caption.copyWith(color: live ? colors.text : colors.textSubtle),
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (on && id == 'panner') {
      amountControl = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s4,
        children: [
          amountControl!,
          Text(t.music.eqFxPannerSpeed, style: theme.typography.caption.copyWith(color: colors.textMuted)),
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: DsSlider(
                  value: node.detail,
                  semanticLabel: t.music.eqFxPannerSpeed,
                  semanticFormatter: (value) => t.music.eqFxPannerSpeedValue(value: (1 + value * 49).round()),
                  onChanged: live ? (value) => unawaited(controller.setEffect(id, detail: value)) : null,
                ),
              ),
              SizedBox(
                width: 72,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    t.music.eqFxPannerSpeedValue(value: (1 + node.detail * 49).round()),
                    textAlign: TextAlign.end,
                    style: theme.typography.numeric(
                      theme.typography.caption.copyWith(color: live ? colors.text : colors.textSubtle),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Opacity(
      opacity: eq.enabled ? 1 : 0.45,
      child: DsListRow(
        leading: const DsIcon(DsIcons.audioLines),
        title: Text(title),
        description: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsSpace.s4,
          children: [
            Text(description),
            ?amountControl,
            if (on && kMusicFxCosts[id] != null)
              Text(
                '${t.music.eqFxCostPrefix}${MusicFxRow.costText(t, kMusicFxCosts[id]!)}',
                style: theme.typography.caption.copyWith(color: colors.textMuted),
              ),
          ],
        ),
        trailing: DsSwitch(
          semanticLabel: title,
          value: node.enabled,
          // Null while the whole chain is off: the row's half opacity says
          // asleep, so the switch answers nothing instead of toggling a
          // number nothing plays.
          onChanged: eq.enabled ? (value) => unawaited(controller.setEffect(id, enabled: value)) : null,
        ),
      ),
    );
  }

  /// The declared cost's words: which effects mention latency, and which
  /// only make sense on stereo output. `lookahead` is the latency cost's own
  /// spelling for the loudness and dynamics stages — leaving it unmatched
  /// would render a dangling prefix (“Note:”) with nothing after it.
  static String costText(Translations t, String cost) {
    final parts = <String>[];
    if (cost.contains('lookahead') || cost.contains('latency')) parts.add(t.music.eqFxCostLatency);
    if (cost.contains('stereoOnly')) parts.add(t.music.eqFxCostStereo);
    return parts.join(' · ');
  }
}

/// The pane shown under Settings → Music → 快捷键: the module's shortcut
/// table, captured straight from the keyboard the way the reference's
/// setting records them.
final class MusicHotkeysPane extends ConsumerWidget {
  const MusicHotkeysPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final config = ref.watch(musicHotkeysProvider);
    final controller = ref.read(musicHotkeysProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          header: Text(t.settings.navMusicHotkeys),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.keyboard),
              title: t.music.hkEnable,
              description: t.music.hkEnableDesc,
              control: DsSwitch(
                semanticLabel: t.music.hkEnable,
                value: config.enabled,
                onChanged: (value) => unawaited(controller.setEnabled(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.monitor),
              title: t.music.hkGlobal,
              description: t.music.hkGlobalDesc,
              control: DsSwitch(
                semanticLabel: t.music.hkGlobal,
                value: config.globalEnabled,
                onChanged: (value) => unawaited(controller.setGlobalEnabled(value: value)),
              ),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.music.hkAssignments),
          children: [
            for (final action in MusicHotkeyAction.values)
              SettingsConfigRow(
                title: musicHotkeyActionLabel(t, action),
                control: _HotkeyCaptureButton(action: action),
                controlWidth: 260,
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s4),
          child: Text(
            t.music.hkNote,
            style: DsTheme.typographyOf(context).caption.copyWith(color: DsTheme.colorsOf(context).textSubtle),
          ),
        ),
        DsListSection(
          header: Text(t.music.settingsReset),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.rotateCcw),
              title: t.music.hkReset,
              description: t.music.hkResetDesc,
              control: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(() async {
                  final confirmed = await showAppConfirm(
                    context: context,
                    title: t.music.hkReset,
                    description: t.music.hkResetDesc,
                    confirmLabel: t.common.confirm,
                    cancelLabel: t.common.cancel,
                    destructive: true,
                  );
                  if (confirmed) await controller.reset();
                }()),
                child: Text(t.music.hkReset),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One action's name in words.
String musicHotkeyActionLabel(Translations t, MusicHotkeyAction action) => switch (action) {
  MusicHotkeyAction.togglePlay => t.music.hkTogglePlay,
  MusicHotkeyAction.next => t.music.hkNext,
  MusicHotkeyAction.prev => t.music.hkPrev,
  MusicHotkeyAction.seekBackward => t.music.hkSeekBackward,
  MusicHotkeyAction.seekForward => t.music.hkSeekForward,
  MusicHotkeyAction.volumeUp => t.music.hkVolumeUp,
  MusicHotkeyAction.volumeDown => t.music.hkVolumeDown,
  MusicHotkeyAction.volumeMute => t.music.hkVolumeMute,
  MusicHotkeyAction.musicLove => t.music.hkMusicLove,
  MusicHotkeyAction.musicUnlove => t.music.hkMusicUnlove,
  MusicHotkeyAction.musicDislike => t.music.hkMusicDislike,
};

/// The combo button: idle it names the stored combination, focused it
/// captures the next key press — Esc cancels, modifiers alone wait.
final class _HotkeyCaptureButton extends ConsumerStatefulWidget {
  const _HotkeyCaptureButton({required this.action});

  final MusicHotkeyAction action;

  @override
  ConsumerState<_HotkeyCaptureButton> createState() => _HotkeyCaptureButtonState();
}

final class _HotkeyCaptureButtonState extends ConsumerState<_HotkeyCaptureButton> {
  // The armed look rides the focus state, and a Focus widget never rebuilds
  // its parent on focus changes — without this listener the button would sit
  // on its idle face while capturing (and the tap-out-to-cancel would be an
  // invisible operation), the way eq_center's compare button listens too.
  late final FocusNode _focus = FocusNode(debugLabel: 'musicHotkeyCapture')..addListener(_onFocusChange);

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _focus.unfocus();
      return KeyEventResult.handled;
    }
    final name = _hotkeyKeyName(event.logicalKey);
    if (name == null) return KeyEventResult.handled; // a bare modifier; keep waiting
    final keyboard = HardwareKeyboard.instance;
    final modifiers = <String>{
      if (keyboard.isControlPressed || keyboard.isMetaPressed) 'mod',
      if (keyboard.isAltPressed) 'alt',
      if (keyboard.isShiftPressed) 'shift',
    };
    final combo = MusicHotkeyCombo(modifiers: modifiers, key: name);
    unawaited(ref.read(musicHotkeysProvider.notifier).assign(widget.action, combo));
    _focus.unfocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final config = ref.watch(musicHotkeysProvider);
    final captured = config.assignments[widget.action];
    final capturing = _focus.hasFocus;
    return Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      child: DsButton(
        variant: capturing ? DsButtonVariant.primary : DsButtonVariant.secondary,
        size: DsSize.sm,
        onPressed: () => capturing ? _focus.unfocus() : _focus.requestFocus(),
        child: Text(
          capturing
              ? t.music.hkPressNew
              : captured == null
              ? t.music.hkUnset
              : captured.display(),
          style: capturing
              ? null
              : captured == null
              ? TextStyle(color: colors.textSubtle)
              : null,
        ),
      ),
    );
  }
}

/// The pressed key's LX-style name, or null for a bare modifier.
String? _hotkeyKeyName(LogicalKeyboardKey key) {
  // identity keys, so not const
  final special = <LogicalKeyboardKey, String>{
    LogicalKeyboardKey.arrowLeft: 'arrowleft',
    LogicalKeyboardKey.arrowRight: 'arrowright',
    LogicalKeyboardKey.arrowUp: 'arrowup',
    LogicalKeyboardKey.arrowDown: 'arrowdown',
    LogicalKeyboardKey.space: 'space',
    LogicalKeyboardKey.enter: 'enter',
    LogicalKeyboardKey.escape: 'escape',
    LogicalKeyboardKey.tab: 'tab',
    LogicalKeyboardKey.backspace: 'backspace',
    LogicalKeyboardKey.delete: 'delete',
    LogicalKeyboardKey.home: 'home',
    LogicalKeyboardKey.end: 'end',
    LogicalKeyboardKey.pageUp: 'pageup',
    LogicalKeyboardKey.pageDown: 'pagedown',
  };
  if (special[key] case final name?) return name;
  final fIndex = key.keyId - LogicalKeyboardKey.f1.keyId;
  if (fIndex >= 0 && fIndex < 19) return 'f${fIndex + 1}';
  final letterIndex = key.keyId - LogicalKeyboardKey.keyA.keyId;
  if (letterIndex >= 0 && letterIndex < 26) return String.fromCharCode(0x61 + letterIndex);
  final digitIndex = key.keyId - LogicalKeyboardKey.digit0.keyId;
  if (digitIndex >= 0 && digitIndex < 10) return '$digitIndex';
  final label = key.keyLabel;
  return label.length == 1 ? label.toLowerCase() : null;
}

/// The 同步 pane: a lx-music desktop sync server's address and auth code,
/// the sync-mode answer the server merges with, and the connection itself.
final class MusicSyncPane extends ConsumerWidget {
  const MusicSyncPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final state = ref.watch(musicSyncProvider);
    final controller = ref.read(musicSyncProvider.notifier);
    final api = ref.watch(musicOpenApiProvider);
    final apiPort = ref.watch(musicOpenApiPortProvider);
    final server = ref.watch(musicSyncServerProvider);
    final serverPort = ref.watch(musicSyncServerPortProvider);
    final serverAuthCode = ref.watch(musicSyncServerAuthCodeProvider);
    final serverStatus = ref.watch(musicSyncServerStatusProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          header: Text(t.music.syncClient),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.link),
              title: t.music.syncHost,
              description: state.host.isEmpty ? t.music.syncHostHint : state.host,
              control: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(_editHost(context, ref)),
                child: Text(t.music.syncEdit),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.history),
              title: t.music.syncHistory,
              description: state.hostHistory.isEmpty ? t.music.syncHistoryEmpty : t.music.syncHistoryDesc,
              control: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(_pickHistory(context, ref)),
                child: Text(t.music.syncChoose),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.lock),
              title: t.music.syncAuthCode,
              description: state.authCode.isEmpty ? t.music.syncAuthCodeHint : '••••••',
              control: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(_editAuthCode(context, ref)),
                child: Text(t.music.syncEdit),
              ),
            ),
            SettingsChoiceRow<String>(
              leading: const DsIcon(DsIcons.gitMerge),
              title: t.music.syncMode,
              description: musicSyncModeLabel(t, state.syncMode),
              value: state.syncMode,
              options: [
                for (final mode in kMusicSyncModes) DsSelectOption(value: mode, label: musicSyncModeLabel(t, mode)),
              ],
              onChanged: (mode) => unawaited(controller.setSyncMode(mode)),
              semanticLabel: t.music.syncMode,
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.cable),
              title: switch (state.status) {
                MusicSyncStatus.connected => t.music.syncStatusConnected,
                MusicSyncStatus.connecting || MusicSyncStatus.authing => t.music.syncStatusConnecting,
                MusicSyncStatus.failed => t.music.syncStatusFailed,
                MusicSyncStatus.idle => t.music.syncStatusIdle,
              },
              description: switch (state.note) {
                MusicSyncNote.forgotKey => t.music.syncForgetCleared,
                MusicSyncNote.invalidAddress => t.music.syncInvalidAddress,
                null => state.message ?? state.serverName ?? t.music.syncStatusHint,
              },
              control: DsButton(
                variant: state.status == MusicSyncStatus.connected
                    ? DsButtonVariant.secondary
                    : DsButtonVariant.primary,
                size: DsSize.sm,
                onPressed: () => unawaited(
                  state.status == MusicSyncStatus.connected ? controller.disconnect() : controller.connect(),
                ),
                child: Text(state.status == MusicSyncStatus.connected ? t.music.syncDisconnect : t.music.syncConnect),
              ),
            ),
            if (state.serverName != null)
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.keyRound),
                title: t.music.syncForgetKey,
                description: t.music.syncForgetKeyDesc,
                control: DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () => unawaited(controller.forgetKey()),
                  child: Text(t.music.syncForgetKey),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(DsSpace.s16, DsSpace.s4, DsSpace.s16, DsSpace.s8),
              child: Text(t.music.syncNote, style: theme.typography.caption.copyWith(color: colors.textSubtle)),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.music.syncServer),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.server),
              title: t.music.syncServerEnable,
              description: t.music.syncServerTip,
              control: DsSwitch(
                semanticLabel: t.music.syncServerEnable,
                value: ref.watch(musicSyncServerGateProvider),
                onChanged: (value) => unawaited(ref.read(musicSyncServerGateProvider.notifier).set(enabled: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.plug),
              title: t.music.syncServerPort,
              description: !serverStatus.running && serverStatus.error != null
                  ? t.music.syncServerErrorPort
                  : '$serverPort',
              control: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(_editServerPort(context, ref)),
                child: Text(t.music.syncEdit),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.wifi),
              title: t.music.syncServerLan,
              control: DsSwitch(
                semanticLabel: t.music.syncServerLan,
                value: ref.watch(musicSyncServerLanProvider),
                onChanged: (value) => unawaited(ref.read(musicSyncServerLanProvider.notifier).set(lan: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.keyRound),
              title: t.music.syncServerAuthCode,
              description: serverAuthCode,
              control: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(_editServerAuthCode(context, ref)),
                child: Text(t.music.syncEdit),
              ),
            ),
            if (serverStatus.running)
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.monitor),
                title: t.music.syncServerAddress,
                description: server.address(serverPort),
                control: DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () => unawaited(_copyAddress(context, server.address(serverPort))),
                  child: Text(t.music.syncServerCopy),
                ),
              ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.smartphone),
              title: t.music.syncServerDevices,
              description: serverStatus.devices.isEmpty
                  ? t.music.syncServerDevicesEmpty
                  : serverStatus.devices.map((device) => device.deviceName).join(' · '),
              control: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: serverStatus.devices.isEmpty ? null : () => unawaited(_showServerDevices(context, ref)),
                child: Text(t.music.syncServerDevicesView),
              ),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.music.openApi),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.globe),
              title: t.music.openApiEnable,
              control: DsSwitch(
                semanticLabel: t.music.openApiEnable,
                value: ref.watch(musicOpenApiGateProvider),
                onChanged: (value) => unawaited(ref.read(musicOpenApiGateProvider.notifier).set(enabled: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.plug),
              title: t.music.openApiPort,
              description: '$apiPort',
              control: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(_editPort(context, ref)),
                child: Text(t.music.syncEdit),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.wifi),
              title: t.music.openApiLan,
              control: DsSwitch(
                semanticLabel: t.music.openApiLan,
                value: ref.watch(musicOpenApiLanProvider),
                onChanged: (value) => unawaited(ref.read(musicOpenApiLanProvider.notifier).set(lan: value)),
              ),
            ),
            if (api.running)
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.monitor),
                title: t.music.openApiAddress,
                description: api.address(apiPort),
                control: DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () => unawaited(_copyAddress(context, api.address(apiPort))),
                  child: Text(t.music.openApiCopy),
                ),
              ),
            // The switch above can be on while nothing answers — the bind can
            // refuse (a taken port) and sync keeps the gate's word. Saying so
            // here beats a status line that quietly vanished.
            if (ref.watch(musicOpenApiStartFailedProvider))
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.plug),
                title: t.music.openApiStartFailed,
                description: t.music.openApiStartFailedDesc,
                control: DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () => ref.read(musicOpenApiProvider).resync?.call(),
                  child: Text(t.common.retry),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _editHost(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final current = ref.read(musicSyncProvider).host;
    final value = await _editField(context, t.music.syncHost, t.music.syncHostHint, current);
    if (value == null || !context.mounted) return;
    await ref.read(musicSyncProvider.notifier).setHost(value);
  }

  /// Puts the address on the clipboard and says so — the pane's other
  /// success verbs toast, and a silent copy leaves the viewer guessing
  /// whether the tap landed.
  Future<void> _copyAddress(BuildContext context, String address) async {
    try {
      await Clipboard.setData(ClipboardData(text: address));
    } on Object {
      if (context.mounted) {
        showDsToast(context: context, title: context.t.common.copyFailed, status: DsStatus.danger);
      }
      return;
    }
    if (!context.mounted) return;
    showDsToast(context: context, title: context.t.common.copied, status: DsStatus.success);
  }

  /// The reference's port input: a number field saved through the port
  /// provider; an unusable value leaves the previous port.
  Future<void> _editPort(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final current = '${ref.read(musicOpenApiPortProvider)}';
    final port = await _askPort(context, t.music.openApiPort, t.music.openApiPortHint, current);
    if (port == null || !context.mounted) return;
    await ref.read(musicOpenApiPortProvider.notifier).set(port);
  }

  Future<void> _editServerPort(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final current = '${ref.read(musicSyncServerPortProvider)}';
    final port = await _askPort(context, t.music.syncServerPort, t.music.syncServerPortHint, current);
    if (port == null || !context.mounted) return;
    await ref.read(musicSyncServerPortProvider.notifier).set(port);
  }

  /// Asks for a port and reads it back: an empty field reads as cancel, and
  /// a number the providers would silently refuse (they keep the old port
  /// for `1 > port > 65535`) says so here instead — a confirmed dialog that
  /// quietly changed nothing would read as saved.
  Future<int?> _askPort(BuildContext context, String title, String hint, String current) async {
    final t = context.t;
    final value = await _editField(
      context,
      title,
      hint,
      current,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    );
    if (value == null || !context.mounted) return null;
    final port = int.tryParse(value.trim());
    if (port == null) return null;
    if (port < 1 || port > 65535) {
      showDsToast(context: context, title: t.music.portInvalid, status: DsStatus.warning);
      return null;
    }
    return port;
  }

  /// The connection code dialog: an extra action refreshes the code, the
  /// reference's `刷新连接码`.
  Future<void> _editServerAuthCode(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final provider = ref.read(musicSyncServerAuthCodeProvider.notifier);
    final field = TextEditingController(text: ref.read(musicSyncServerAuthCodeProvider));
    // The field's own lifetime, checked by the refresh callback below.
    var fieldLive = true;
    var filled = field.text.trim().isNotEmpty;
    final edited = await showAppDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AppDialog(
          title: Text(t.music.syncServerAuthCode),
          description: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              Text(t.music.syncServerAuthCodeHint),
              TvInputField(
                controller: field,
                autofocus: true,
                semanticLabel: t.music.syncServerAuthCode,
                onChanged: (_) => setDialogState(() => filled = field.text.trim().isNotEmpty),
              ),
            ],
          ),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              // The refresh may land after the dialog is gone — a dead field.
              // `dialogContext.mounted` stays true through the pop's exit
              // animation, so the field's own lifetime flag is the real gate:
              // `dispose` runs synchronously when the future returns, and any
              // then-callback after it sees the closed flag.
              onPressed: () => unawaited(
                provider.refresh().then((code) {
                  if (!fieldLive || !dialogContext.mounted) return;
                  // A programmatic write does not fire the field's onChanged.
                  setDialogState(() {
                    field.text = code;
                    filled = field.text.trim().isNotEmpty;
                  });
                }),
              ),
              child: Text(t.music.syncServerRefreshCode),
            ),
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(t.common.cancel),
            ),
            // Confirm waits for a value: a confirmed dialog that quietly
            // changed nothing would read as saved.
            DsButton(
              onPressed: filled ? () => Navigator.of(dialogContext).pop(field.text) : null,
              child: Text(t.common.confirm),
            ),
          ],
        ),
      ),
    );
    fieldLive = false;
    field.dispose();
    if (edited != null && edited.trim().isNotEmpty) await provider.set(edited);
  }

  /// The reference's certified-device list: one row per device with its
  /// last connection time, the trailing button revokes the key.
  Future<void> _showServerDevices(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final server = ref.read(musicSyncServerProvider);
    var devices = server.deviceView();
    await showAppDialog<Object?>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: Text(t.music.syncServerDevices),
        description: StatefulBuilder(
          builder: (listContext, setState) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s8,
            children: [
              if (devices.isEmpty)
                Text(t.music.syncServerDevicesEmpty)
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: devices.length,
                    itemBuilder: (context, index) {
                      final device = devices[index];
                      final connected = DateTime.fromMillisecondsSinceEpoch(device.lastConnectDate);
                      String two(int value) => value.toString().padLeft(2, '0');
                      final time =
                          '${connected.year}-${two(connected.month)}-${two(connected.day)} ${two(connected.hour)}:${two(connected.minute)}';
                      return Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  device.deviceName.isEmpty
                                      ? (device.isMobile ? t.music.syncServerMobile : t.music.syncServerDesktop)
                                      : device.deviceName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${t.music.syncServerLastConnect} $time',
                                  style: DsTheme.of(context).typography.caption
                                      .copyWith(color: DsTheme.colorsOf(context).textSubtle),
                                ),
                              ],
                            ),
                          ),
                          DsTooltip(
                            excludeFromSemantics: true,
                            message: t.music.syncRemoveDevice,
                            child: DsButton.icon(
                              variant: DsButtonVariant.ghost,
                              size: DsSize.sm,
                              semanticLabel: t.music.syncRemoveDevice,
                              // Revoking a device's auth is destructive — the
                              // other machine loses its access and must pair
                              // again — so the verb asks first, like every
                              // clear/reset on this pane.
                              onPressed: () async {
                                final confirmed = await showAppConfirm(
                                  context: context,
                                  title: t.music.syncRemoveDevice,
                                  description: t.music.syncRemoveDeviceDesc,
                                  confirmLabel: t.music.syncRemoveDevice,
                                  cancelLabel: t.common.cancel,
                                  destructive: true,
                                );
                                if (!confirmed || !context.mounted) return;
                                await server.removeDevice(device.clientId);
                                // The dialog may close over the removal; the list
                                // has nowhere to repaint then.
                                if (listContext.mounted) setState(() => devices = server.deviceView());
                              },
                              icon: const DsIcon(DsIcons.trash2, size: 16),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              Text(t.music.syncServerDevicesTip, style: DsTheme.of(listContext).typography.caption),
            ],
          ),
        ),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(t.common.cancel),
          ),
        ],
      ),
    );
  }

  /// The reference's History popup: tap an address to fill the host field,
  /// the trailing button removes the row; the list edits in place while the
  /// dialog is open.
  Future<void> _pickHistory(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final controller = ref.read(musicSyncProvider.notifier);
    var hosts = ref.read(musicSyncProvider).hostHistory;
    final selected = await showAppDialog<String>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: Text(t.music.syncHistoryTitle),
        description: StatefulBuilder(
          builder: (context, setState) => hosts.isEmpty
              ? Text(t.music.syncHistoryEmpty)
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: hosts.length,
                    itemBuilder: (context, index) {
                      final host = hosts[index];
                      return Row(
                        children: [
                          Expanded(
                            child: DsPressable(
                              semanticLabel: host,
                              onPressed: () => Navigator.of(dialogContext).pop(host),
                              builder: (context, states, _) => ColoredBox(
                                // The row is the only way to pick a host back
                                // out of the history; it answered nothing to
                                // the pointer or the D-pad until its states were
                                // read here.
                                color:
                                    states.contains(WidgetState.hovered) ||
                                        states.contains(WidgetState.pressed) ||
                                        states.contains(WidgetState.focused)
                                    ? DsTheme.colorsOf(context).hover
                                    : const Color(0x00000000),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: DsSpace.s8, horizontal: DsSpace.s4),
                                  child: Text(host, maxLines: 1, overflow: TextOverflow.ellipsis),
                                ),
                              ),
                            ),
                          ),
                          DsTooltip(
                            excludeFromSemantics: true,
                            message: t.music.syncRemoveHost,
                            child: DsButton.icon(
                              variant: DsButtonVariant.ghost,
                              size: DsSize.sm,
                              semanticLabel: t.music.syncRemoveHost,
                              onPressed: () {
                                setState(() => hosts = [...hosts]..removeAt(index));
                                unawaited(controller.removeHostHistory(index));
                              },
                              icon: const DsIcon(DsIcons.trash2, size: 16),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
        ),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(t.common.cancel),
          ),
        ],
      ),
    );
    if (selected != null && hosts.contains(selected)) {
      await controller.setHost(selected);
    }
  }

  Future<void> _editAuthCode(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final value = await _editField(context, t.music.syncAuthCode, t.music.syncAuthCodeHint, '');
    if (value == null || value.isEmpty || !context.mounted) return;
    await ref.read(musicSyncProvider.notifier).setAuthCode(value);
  }

  Future<String?> _editField(
    BuildContext context,
    String title,
    String hint,
    String initial, {
    List<TextInputFormatter>? inputFormatters,
  }) async {
    final t = context.t;
    final field = TextEditingController(text: initial);
    var filled = field.text.trim().isNotEmpty;
    final value = await showAppDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AppDialog(
          title: Text(title),
          description: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              Text(hint),
              TvInputField(
                controller: field,
                autofocus: true,
                // The clear button exists for a field that already holds a
                // value to throw away — `initial.isEmpty` gave empty fields
                // the button and filled ones none, backwards.
                clearable: true,
                semanticLabel: title,
                inputFormatters: inputFormatters,
                onChanged: (_) => setDialogState(() => filled = field.text.trim().isNotEmpty),
              ),
            ],
          ),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.common.cancel),
            ),
            // Confirm waits for a value: a confirmed dialog that quietly
            // changed nothing would read as saved (the tag editor's empty-name
            // rule, and `_askPort`'s refusal to read as done).
            DsButton(
              onPressed: filled ? () => Navigator.of(context).pop(field.text) : null,
              child: Text(t.common.confirm),
            ),
          ],
        ),
      ),
    );
    field.dispose();
    return value;
  }
}

/// The sync mode in words.
String musicSyncModeLabel(Translations t, String mode) => switch (mode) {
  'merge_local_remote' => t.music.syncModeMergeLocalRemote,
  'merge_remote_local' => t.music.syncModeMergeRemoteLocal,
  'overwrite_local_remote' => t.music.syncModeOverwriteLocalRemote,
  'overwrite_remote_local' => t.music.syncModeOverwriteRemoteLocal,
  'overwrite_local_remote_full' => t.music.syncModeOverwriteLocalRemoteFull,
  'overwrite_remote_local_full' => t.music.syncModeOverwriteRemoteLocalFull,
  _ => mode,
};
