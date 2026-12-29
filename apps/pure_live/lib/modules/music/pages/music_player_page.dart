import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker, FileType;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart' show SvgPicture;
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:media_core/media_core.dart' show PlayerAudioDevice, PresentationMode;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:path/path.dart' as p;
import 'package:pure_live/app/background/glass/live_glass.dart' show kLiveGlassHeroFrostSigma;
import 'package:pure_live/app/configuration/env.dart' show Env;
import 'package:pure_live/app/navigation/shell_navigation.dart' show popPageOrOpenModule, pushFromOverlay;
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/providers/window/presentation/presentation_providers.dart'
    show RoomPresentationController, fullscreenDriverProvider, roomPresentationProvider;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/app/windows/chrome/window_chrome.dart' show WindowCaptionButton, WindowChromeState;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show StageTopBar;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/music/browse/browse/music_browse.dart'
    show musicAlbumSourceIn, musicArtistSourceIn;
import 'package:pure_live/modules/music/library/comments/music_comments.dart' show musicCommentsSourceIn;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/lyric/overrides/music_lyric_overrides.dart' show musicLyricOverridesProvider;
import 'package:pure_live/modules/music/lyric/settings/music_lyric_settings.dart' show musicLyricsSettingsProvider;
import 'package:pure_live/modules/music/playback/hotkeys/music_hotkeys.dart' show musicHotkeyBindings;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart';
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show musicPlaybackSettingsProvider;
import 'package:pure_live/modules/music/settings/music_stage_session.dart' show musicStageSessionProvider;
import 'package:pure_live/modules/music/settings/music_ui_settings.dart'
    show MusicPlayerMode, MusicUiElement, musicPlayerModeProvider, musicUiSettingsProvider;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart' show listenPlaybackErrors;
import 'package:pure_live/modules/music/widgets/music_browse_links.dart'
    show musicTrackArtistId, openMusicAlbum, openMusicArtist;
import 'package:pure_live/modules/music/widgets/music_comments_panel.dart' show showMusicCommentsPanel;
import 'package:pure_live/modules/music/widgets/music_eq_quick_sheet.dart' show MusicEqQuickSheet;
import 'package:pure_live/modules/music/widgets/music_format_chip.dart' show MusicAudioFormatLine;
import 'package:pure_live/modules/music/widgets/music_lyric_panel.dart' show MusicLyricsPanel;
import 'package:pure_live/modules/music/widgets/music_lyric_quick_settings.dart' show MusicLyricQuickSettings;
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart'
    show StageVolumeFlyout, kMusicRates, kMusicSleepMinutes;
import 'package:pure_live/modules/music/widgets/music_quality_pill.dart' show MusicQualityPill, musicQualityMenuItems;
import 'package:pure_live/modules/music/widgets/music_spectrum.dart' show MusicSpectrum;
import 'package:pure_live/modules/music/widgets/music_stage_panels.dart' show MusicQueuePanelBody;
import 'package:pure_live/modules/music/widgets/music_track_menu.dart';
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/network/failure_text.dart' show networkFailureText;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/shared.dart' show AppModule, NavigationItem, PlMotion, cachedImage, playerRateLabel;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/app_panel.dart';
import 'package:pure_live/shared/widgets/music_stage_artwork.dart' show MusicStageArtwork;

/// The player's local dark stage: one [StageTopBar], the fixed-slot stage
/// body ([MusicPlayerStageBody]) and its own white-slider stage Dock (never
/// the mini bar). Mode and vinyl choices live in session state, not on disk.
final class MusicPlayerPage extends ConsumerStatefulWidget {
  /// The player page.
  const MusicPlayerPage({super.key});

  @override
  ConsumerState<MusicPlayerPage> createState() => _MusicPlayerPageState();
}

final class _MusicPlayerPageState extends ConsumerState<MusicPlayerPage> {
  late final RoomPresentationController _presentation;

  @override
  void initState() {
    super.initState();
    _presentation = ref.read(roomPresentationProvider.notifier);
  }

  @override
  void dispose() {
    // Cached presentation driver — never read `ref` from dispose.
    unawaited(_presentation.exitBareFullscreen());
    super.dispose();
  }

  /// Back ladder: exit fullscreen first, then pop the pushed page, else land
  /// on the music module's own shelf (never the live module's popular).
  void handleBack() {
    if (ref.read(fullscreenDriverProvider).isAnyFullscreen) {
      unawaited(_presentation.exitBareFullscreen());
      return;
    }
    popPageOrOpenModule(context, ref, fallbackModule: AppModule.music, fallbackItem: NavigationItem.music);
  }

  void _toggleBareFullscreen() {
    unawaited(_presentation.toggleBareFullscreen());
  }

  double get _panelClearance => (MediaQuery.sizeOf(context).height < 460 ? 56.0 : 88.0) + 8;

  void _openQueuePanel() {
    final t = context.t;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (_) => AppPanel(
          title: Text(t.music.queueTitle),
          scrollable: false,
          minChildHeight: 0,
          bottomClearance: _panelClearance,
          style: DsPanelStyle(width: math.min<double>(440, MediaQuery.sizeOf(context).width * 0.94)),
          child: const MusicQueuePanelBody(),
        ),
      ),
    );
  }

  void _openLyricSettingsPanel() {
    final t = context.t;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (_) => AppPanel(
          title: Text(t.music.lyricDisplay),
          bottomClearance: _panelClearance,
          child: const MusicLyricQuickSettings(),
        ),
      ),
    );
  }

  void _openEqQuickPanel() {
    final t = context.t;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (_) => AppPanel(
          title: Text(t.music.eqQuickTitle),
          bottomClearance: _panelClearance,
          child: const MusicEqQuickSheet(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final controller = ref.read(musicPlayerProvider.notifier);
    final track = ref.watch(musicPlayerProvider.select((state) => state.track));
    final playing = ref.watch(musicPlayerProvider.select((state) => state.playing));
    final ui = ref.watch(musicUiSettingsProvider);
    final session = ref.watch(musicStageSessionProvider);
    final defaultMode = ref.watch(musicPlayerModeProvider);
    final mode = session.modeOverride ?? defaultMode;
    final fullscreen = ref.watch(
      roomPresentationProvider.select(
        (m) => m == PresentationMode.fullscreen || m == PresentationMode.windowFullscreen,
      ),
    );
    listenPlaybackErrors(context, ref);

    // The stage reads dark whatever the app's theme is.
    final stageTheme = DsTheme.of(context).copyWith(brightness: Brightness.dark);

    return DsTheme(
      data: stageTheme,
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          for (final entry in musicHotkeyBindings(ref).entries)
            MusicNotWhileEditingActivator(entry.key): entry.value,
          const MusicNotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.space)): () =>
              unawaited(controller.toggle()),
          const MusicNotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.keyF)): _toggleBareFullscreen,
          const MusicNotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.f11)): _toggleBareFullscreen,
          const MusicNotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.keyM)): () =>
              unawaited(controller.setMuted(muted: !ref.read(musicPlayerProvider).muted)),
          if (!Env.isTv)
            const MusicNotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowLeft)): () {
              final current = ref.read(musicPlayerProvider).position;
              final target = current - const Duration(seconds: 5);
              unawaited(controller.seek(target.isNegative ? Duration.zero : target));
            },
          if (!Env.isTv)
            const MusicNotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.arrowRight)): () {
              final state = ref.read(musicPlayerProvider);
              final target = state.position + const Duration(seconds: 5);
              final clamped = state.duration > Duration.zero && target > state.duration ? state.duration : target;
              unawaited(controller.seek(clamped));
            },
          const MusicNotWhileEditingActivator(SingleActivator(LogicalKeyboardKey.escape)): handleBack,
        },
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) handleBack();
          },
          child: ColoredBox(
            color: OnVideoColors.ground,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (ui.shows(MusicUiElement.blurredBackdrop))
                  Positioned.fill(
                    child: AnimatedSwitcher(
                      duration: PlMotion.of(context).expressive,
                      switchInCurve: PlMotion.of(context).fadeCurve,
                      switchOutCurve: PlMotion.of(context).fadeOutCurve,
                      child: track?.coverUri == null
                          ? const SizedBox.expand(key: ValueKey('backdrop-none'))
                          : ClipRect(
                              key: ValueKey(track!.coverUri.toString()),
                              child: RepaintBoundary(
                                child: ImageFiltered(
                                  imageFilter: ImageFilter.blur(
                                    sigmaX: kLiveGlassHeroFrostSigma * 1.25,
                                    sigmaY: kLiveGlassHeroFrostSigma * 1.25,
                                  ),
                                  child: Transform.scale(
                                    scale: 1.5,
                                    child: SizedBox.expand(
                                      child: Image(
                                        image: cachedImage(
                                          track.coverUri.toString(),
                                          policy: ImageCachePolicies.albumCover,
                                        ),
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const SizedBox.expand(),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: AlignmentDirectional.topCenter,
                        end: AlignmentDirectional.bottomCenter,
                        colors: [
                          OnVideoColors.ground.withValues(alpha: 0.68),
                          OnVideoColors.ground.withValues(alpha: 0.54),
                          OnVideoColors.ground.withValues(alpha: 0.88),
                        ],
                      ),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _topBar(
                      context,
                      track: track,
                      mode: mode,
                      vinyl: session.vinyl,
                      fullscreen: fullscreen,
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          if (track == null) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(DsSpace.s24),
                                child: DsEmptyState(
                                  icon: const DsIcon(DsIcons.music),
                                  title: Text(t.music.playerIdleTitle),
                                  description: Text(t.music.playerIdleDescription),
                                ),
                              ),
                            );
                          }
                          final inset = math.min<double>(24, constraints.maxWidth * 0.04);
                          return Padding(
                            padding: EdgeInsets.symmetric(horizontal: inset),
                            child: MusicPlayerStageBody(
                              track: track,
                              playing: playing,
                              mode: mode,
                              vinyl: session.vinyl,
                              showSpectrum: ui.shows(MusicUiElement.spectrum),
                              onToggleStyle: () =>
                                  ref.read(musicStageSessionProvider.notifier).setVinyl(value: !session.vinyl),
                            ),
                          );
                        },
                      ),
                    ),
                    if (track != null)
                      SafeArea(
                        top: false,
                        child: MusicPlayerStageDockHost(
                          onOpenQueue: _openQueuePanel,
                          onOpenLyricSettings: _openLyricSettingsPanel,
                          onOpenEq: _openEqQuickPanel,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(
    BuildContext context, {
    required audio.MusicTrack? track,
    required MusicPlayerMode mode,
    required bool vinyl,
    required bool fullscreen,
  }) {
    final t = context.t;
    final windowW = MediaQuery.sizeOf(context).width;
    final windowH = MediaQuery.sizeOf(context).height;
    final sources = ref.watch(musicSourceListProvider);
    final canComments = track != null && !track.isLocal && musicCommentsSourceIn(sources, track.sourceId) != null;

    Widget iconButton(DsIconData icon, String label, VoidCallback onPressed) => WindowCaptionButton(
      semanticLabel: label,
      icon: icon,
      size: 36,
      ink: OnVideoColors.foreground,
      onPressed: onPressed,
    );

    final showModeSegment = windowW >= 600;
    final modeSwitch = DsSegmentedControl<MusicPlayerMode>(
      value: mode,
      semanticLabel: t.music.playerModeSwitch,
      onChanged: (value) => ref.read(musicStageSessionProvider.notifier).chooseMode(value),
      segments: [
        DsSegment(
          value: MusicPlayerMode.standard,
          icon: const DsIcon(DsIcons.image, size: 15),
          label: Text(t.music.playerModeCover),
        ),
        DsSegment(
          value: MusicPlayerMode.lyrics,
          icon: const DsIcon(DsIcons.captions, size: 15),
          label: Text(t.music.playerModeLyrics),
        ),
      ],
    );

    final dockW = windowW - math.min<double>(48, windowW * 0.08);
    final shortStage = windowH < 460;
    final dockInline = stageDockInlineIds(
      dockW: dockW,
      shortStage: shortStage,
      minTapTarget: DsTheme.sizesOf(context).minTapTarget,
      canComments: canComments,
      sleepArmed: ref.watch(musicPlayerProvider.select((s) => s.sleepTimerRemaining != null || s.pauseAfterCurrentTrack)),
    );

    final actions = <Widget>[
      if (windowW >= 440)
        DsPopover(
          align: DsAlign.end,
          semanticLabel: t.music.lyricDisplay,
          style: const DsPopoverStyle(width: 300),
          contentBuilder: (context) => ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: math.max<double>(150, MediaQuery.sizeOf(context).height * 0.62),
            ),
            child: const SingleChildScrollView(child: MusicLyricQuickSettings()),
          ),
          builder: (context, popover, _) => iconButton(DsIcons.captions, t.music.lyricDisplay, popover.toggle),
        ),
      if (windowW >= 560) iconButton(DsIcons.audioWaveform, t.music.eqQuickTitle, _openEqQuickPanel),
      if (canComments && windowW >= 720)
        iconButton(DsIcons.messageCircle, t.music.comments, () {
          final current = ref.read(musicPlayerProvider).track;
          if (current == null) return;
          unawaited(showMusicCommentsPanel(context, track: current, bottomClearance: _panelClearance));
        }),
      _PlayerMenu(
        track: track,
        mode: mode,
        vinyl: vinyl,
        stageModeInline: showModeSegment,
        favouriteInlineOnDock: dockInline.contains('favourite'),
        commentsInline: (canComments && windowW >= 720) || dockInline.contains('comments'),
        bottomClearance: _panelClearance,
        onModeSelected: (value) => ref.read(musicStageSessionProvider.notifier).chooseMode(value),
        onToggleVinyl: () => ref.read(musicStageSessionProvider.notifier).setVinyl(value: !vinyl),
        onOpenLyricSettings: _openLyricSettingsPanel,
      ),
      if (!Env.isTv)
        iconButton(
          fullscreen ? DsIcons.shrink : DsIcons.expand,
          fullscreen ? t.player.fullscreenOff : t.player.fullscreen,
          _toggleBareFullscreen,
        ),
    ];

    final bar = StageTopBar(
      onBack: handleBack,
      fullscreen: fullscreen,
      leading: [
        if (showModeSegment)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: DsSpace.s8),
            child: SizedBox(
              width: windowW >= 900 ? 180 : 136,
              height: 32,
              child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: modeSwitch),
            ),
          ),
      ],
      title: Text(track?.title ?? t.music.nowPlaying),
      actions: [
        for (final action in actions)
          Padding(padding: const EdgeInsetsDirectional.only(end: 2), child: action),
      ],
    );
    return WindowChromeState.drawsStrip ? bar : SafeArea(bottom: false, child: bar);
  }
}

/// Provider bridge for the pure stage Dock — keeps playback reads out of the
/// pure view and supplies deduped menus/panels with Dock bottom clearance.
final class MusicPlayerStageDockHost extends ConsumerWidget {
  const MusicPlayerStageDockHost({
    required this.onOpenQueue,
    required this.onOpenLyricSettings,
    required this.onOpenEq,
    super.key,
  });

  final VoidCallback onOpenQueue;
  final VoidCallback onOpenLyricSettings;
  final VoidCallback onOpenEq;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(musicPlayerProvider.select((s) => s.track));
    if (track == null) return const SizedBox.shrink();
    final controller = ref.read(musicPlayerProvider.notifier);
    final state = ref.watch(
      musicPlayerProvider.select(
        (s) => (
          position: s.position,
          duration: s.duration,
          playing: s.playing,
          loading: s.loading,
          mode: s.mode,
          volume: s.volume,
          muted: s.muted,
          rate: s.rate,
          queueLength: s.queueLength,
          sleepRemaining: s.sleepTimerRemaining,
          pauseAfterCurrent: s.pauseAfterCurrentTrack,
        ),
      ),
    );
    final sources = ref.watch(musicSourceListProvider);
    final canComments = !track.isLocal && musicCommentsSourceIn(sources, track.sourceId) != null;
    final loved = ref.watch(musicFavouritesProvider).contains(track);
    final preservesPitch = ref.watch(musicPlaybackSettingsProvider.select((s) => s.preservesPitch));
    final devices = ref.watch(musicAudioDevicesProvider).value ?? const <PlayerAudioDevice>[];
    final clearance = (MediaQuery.sizeOf(context).height < 460 ? 56.0 : 88.0) + 8;

    return MusicPlayerStageDock(
      track: track,
      position: state.position,
      duration: state.duration,
      playing: state.playing,
      loading: state.loading,
      mode: state.mode,
      volume: state.volume,
      muted: state.muted,
      rate: state.rate,
      queueLength: state.queueLength,
      sleepRemaining: state.sleepRemaining,
      pauseAfterCurrent: state.pauseAfterCurrent,
      loved: loved,
      canComments: canComments,
      preservesPitch: preservesPitch,
      shortStage: MediaQuery.sizeOf(context).height < 460,
      devices: devices,
      onTogglePlay: controller.toggle,
      onNext: controller.next,
      onPrevious: controller.previous,
      onCycleMode: controller.cycleMode,
      onSeek: controller.seek,
      onToggleFavourite: () => unawaited(ref.read(musicFavouritesProvider.notifier).toggle(track)),
      onSetMuted: (value) => unawaited(controller.setMuted(muted: value)),
      onSetVolume: (value) => unawaited(controller.setVolume(value)),
      onSelectDevice: (name) async {
        await controller.selectAudioDevice(name);
        ref.invalidate(musicAudioDevicesProvider);
      },
      onSelectRate: (value) => unawaited(controller.setRate(value)),
      onSetPreservesPitch: (value) =>
          unawaited(ref.read(musicPlaybackSettingsProvider.notifier).setPreservesPitch(value: value)),
      onSleepOff: () {
        controller
          ..setSleepTimer(null)
          ..setPauseAfterCurrentTrack(enabled: false);
      },
      onSleepMinutes: (minutes) => controller.setSleepTimer(Duration(minutes: minutes)),
      onSleepAfterCurrent: () =>
          controller.setPauseAfterCurrentTrack(enabled: !ref.read(musicPlayerProvider).pauseAfterCurrentTrack),
      onOpenQueue: onOpenQueue,
      onOpenComments: () => unawaited(showMusicCommentsPanel(context, track: track, bottomClearance: clearance)),
      onOpenEq: onOpenEq,
      onOpenLyricSettings: onOpenLyricSettings,
      onOpenEqCenter: () => pushFromOverlay(context, RouteNames.musicEffects),
      qualityMenuBuilder: (ctx) => musicQualityMenuItems(ctx, ref),
      trackMenuBuilder: (ctx) => buildMusicTrackMenuWidgets(
        ctx,
        ref,
        track: track,
        hidePlayNext: true,
        bottomClearance: clearance,
        inlineIds: const {'favourite', 'comments'},
      ),
    );
  }
}

/// Pure stage Dock: white slider (`OnVideoColors`), landscape compact
/// single-row or wide two-tier composition, `<600` five-equal transport row,
/// and one `⋮` overflow excluding every verb already inline.
final class MusicPlayerStageDock extends StatefulWidget {
  const MusicPlayerStageDock({
    required this.track,
    required this.position,
    required this.duration,
    required this.playing,
    required this.loading,
    required this.mode,
    required this.volume,
    required this.muted,
    required this.rate,
    required this.queueLength,
    required this.sleepRemaining,
    required this.pauseAfterCurrent,
    required this.loved,
    required this.canComments,
    required this.preservesPitch,
    required this.shortStage,
    required this.onTogglePlay,
    required this.onNext,
    required this.onPrevious,
    required this.onCycleMode,
    required this.onSeek,
    required this.onToggleFavourite,
    required this.onSetMuted,
    required this.onSetVolume,
    required this.onSelectRate,
    required this.onSetPreservesPitch,
    required this.onSleepOff,
    required this.onSleepMinutes,
    required this.onSleepAfterCurrent,
    required this.onOpenQueue,
    required this.onOpenComments,
    required this.onOpenEq,
    required this.onOpenLyricSettings,
    required this.onOpenEqCenter,
    this.devices = const [],
    this.onSelectDevice,
    this.qualityMenuBuilder,
    this.trackMenuBuilder,
    super.key,
  });

  final audio.MusicTrack track;
  final Duration position;
  final Duration duration;
  final bool playing;
  final bool loading;
  final audio.PlayMode mode;
  final double volume;
  final bool muted;
  final double rate;
  final int queueLength;
  final Duration? sleepRemaining;
  final bool pauseAfterCurrent;
  final bool loved;
  final bool canComments;
  final bool preservesPitch;
  final bool shortStage;
  final Future<void> Function() onTogglePlay;
  final Future<void> Function() onNext;
  final Future<void> Function() onPrevious;
  final VoidCallback onCycleMode;
  final Future<void> Function(Duration position) onSeek;
  final VoidCallback onToggleFavourite;
  final ValueChanged<bool> onSetMuted;
  final ValueChanged<double> onSetVolume;
  final ValueChanged<double> onSelectRate;
  final ValueChanged<bool> onSetPreservesPitch;
  final VoidCallback onSleepOff;
  final ValueChanged<int> onSleepMinutes;
  final VoidCallback onSleepAfterCurrent;
  final VoidCallback onOpenQueue;
  final VoidCallback onOpenComments;
  final VoidCallback onOpenEq;
  final VoidCallback onOpenLyricSettings;
  final VoidCallback onOpenEqCenter;
  final List<PlayerAudioDevice> devices;
  final Future<void> Function(String name)? onSelectDevice;
  final List<Widget> Function(BuildContext context)? qualityMenuBuilder;
  final List<Widget> Function(BuildContext context)? trackMenuBuilder;

  @override
  State<MusicPlayerStageDock> createState() => _MusicPlayerStageDockState();
}

final class _MusicPlayerStageDockState extends State<MusicPlayerStageDock> {
  double? _drag;

  double get _clearance => (widget.shortStage ? 64.0 : 96.0) + 8;

  Widget _iconBtn(DsIconData icon, String label, VoidCallback onPressed, {required double btnW, bool active = false}) {
    return SizedBox(
      width: btnW,
      height: btnW,
      child: DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: label,
        onPressed: onPressed,
        icon: DsIcon(
          icon,
          size: 20,
          color: active ? DsTheme.colorsOf(context).accent : OnVideoColors.foreground,
        ),
      ),
    );
  }

  Widget _playButton() {
    final label = widget.playing ? context.t.player.pause : context.t.player.play;
    return DsTooltip(
      excludeFromSemantics: true,
      message: label,
      child: DsPressable(
        semanticLabel: label,
        onPressed: () => unawaited(widget.onTogglePlay()),
        builder: (context, states, _) => DsFocusRing(
          focused: states.contains(WidgetState.focused),
          borderRadius: BorderRadius.circular(999),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: states.contains(WidgetState.pressed) ? OnVideoColors.inkMuted : OnVideoColors.foreground,
              shape: BoxShape.circle,
            ),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: widget.loading
                    ? const DsSpinner(style: DsSpinnerStyle(size: 18, color: OnVideoColors.ground))
                    : SvgPicture.asset(
                        widget.playing ? 'assets/icons/pause.svg' : 'assets/icons/play.svg',
                        width: 20,
                        height: 20,
                        colorFilter: const ColorFilter.mode(OnVideoColors.ground, BlendMode.srcIn),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _seekBar({required double clockW, required bool tight}) {
    final t = context.t;
    final (position, duration) = (widget.position, widget.duration);
    final total = duration.inMilliseconds;
    final maxMs = math.max<int>(0, total);
    final shown = position.inMilliseconds.clamp(0, maxMs);
    final progress = total <= 0 ? 0.0 : shown / total;
    final drag = _drag ?? progress;

    Widget clock(Duration value, {bool end = false}) => SizedBox(
      width: clockW,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: end ? Alignment.centerRight : Alignment.centerLeft,
        child: Text(
          musicDurationText(value),
          maxLines: 1,
          style: const TextStyle(color: OnVideoColors.inkMuted, fontSize: 11),
        ),
      ),
    );

    return Row(
      spacing: DsSpace.s8,
      children: [
        clock(Duration(milliseconds: (drag * maxMs).round())),
        Expanded(
          child: DsSlider(
            value: drag,
            semanticLabel: t.player.progress,
            semanticFormatter: (value) => musicDurationText(Duration(milliseconds: (value * maxMs).round())),
            style: DsSliderStyle(
              height: tight ? 24 : 26,
              trackHeight: 3,
              trackColor: OnVideoColors.track,
              fillColor: OnVideoColors.foreground,
              thumbColor: OnVideoColors.foreground,
              thumbSize: 10,
            ),
            onChanged: total <= 0 ? null : (value) => setState(() => _drag = value),
            onChangeEnd: total <= 0
                ? null
                : (value) {
                    setState(() => _drag = null);
                    unawaited(widget.onSeek(Duration(milliseconds: (value * maxMs).round())));
                  },
          ),
        ),
        clock(duration, end: true),
      ],
    );
  }

  void _openVolumeSheet(BuildContext context) {
    final t = context.t;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (_) => AppPanel(
          title: Text(t.player.volume),
          bottomClearance: _clearance,
          child: StageVolumeFlyout(
            volume: widget.volume,
            muted: widget.muted,
            devices: widget.devices,
            onVolumeChanged: widget.onSetVolume,
            onMutedChanged: widget.onSetMuted,
            onSelectDevice: widget.onSelectDevice,
          ),
        ),
      ),
    );
  }

  void _openSleepSheet(BuildContext context) {
    final t = context.t;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (panelContext) => AppPanel(
          title: Text(t.music.sleepTimer),
          bottomClearance: _clearance,
          child: DsListSection(
            children: [
              DsListRow(
                leading: const DsIcon(DsIcons.timerOff),
                title: Text(t.music.sleepOff),
                trailing: widget.sleepRemaining == null && !widget.pauseAfterCurrent
                    ? const DsIcon(DsIcons.check)
                    : null,
                onPressed: () {
                  widget.onSleepOff();
                  if (panelContext.mounted) Navigator.of(panelContext).pop();
                },
              ),
              for (final minutes in kMusicSleepMinutes)
                DsListRow(
                  leading: const DsIcon(DsIcons.timer),
                  title: Text(t.music.sleepMinutes(count: minutes)),
                  trailing:
                      !widget.pauseAfterCurrent &&
                          widget.sleepRemaining != null &&
                          (widget.sleepRemaining!.inMilliseconds / 60000).ceil() == minutes
                      ? const DsIcon(DsIcons.check)
                      : null,
                  onPressed: () {
                    widget.onSleepMinutes(minutes);
                    if (panelContext.mounted) Navigator.of(panelContext).pop();
                  },
                ),
              DsListRow(
                leading: const DsIcon(DsIcons.music),
                title: Text(t.music.sleepAfterCurrent),
                trailing: widget.pauseAfterCurrent ? const DsIcon(DsIcons.check) : null,
                onPressed: () {
                  widget.onSleepAfterCurrent();
                  if (panelContext.mounted) Navigator.of(panelContext).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final canQuality = widget.qualityMenuBuilder != null;
    return ColoredBox(
      color: OnVideoColors.solidBar,
      child: DecoratedBox(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: OnVideoColors.edge))),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final dockW = constraints.maxWidth;
            final btnW = math.max<double>(36, DsTheme.sizesOf(context).minTapTarget);
            final playSlotW = math.max<double>(52, btnW);
            final horizPad = dockW < 480 ? DsSpace.s8 : DsSpace.s12;
            final short = widget.shortStage;

            List<Widget> rateSubmenu() => [
              for (final r in kMusicRates)
                DsMenuItem(
                  label: Text(playerRateLabel(r)),
                  checked: (widget.rate - r).abs() < 0.001,
                  onPressed: () => widget.onSelectRate(r),
                ),
              const DsMenuDivider(),
              DsMenuItem(
                label: Text(t.music.preservesPitch),
                checked: widget.preservesPitch,
                checkRole: DsMenuCheckRole.checkbox,
                onPressed: () => widget.onSetPreservesPitch(!widget.preservesPitch),
              ),
            ];

            List<Widget> sleepSubmenu() => [
              DsMenuItem(
                label: Text(t.music.sleepOff),
                checked: widget.sleepRemaining == null && !widget.pauseAfterCurrent,
                onPressed: widget.onSleepOff,
              ),
              for (final minutes in kMusicSleepMinutes)
                DsMenuItem(
                  label: Text(t.music.sleepMinutes(count: minutes)),
                  checked:
                      !widget.pauseAfterCurrent &&
                      widget.sleepRemaining != null &&
                      (widget.sleepRemaining!.inMilliseconds / 60000).ceil() == minutes,
                  onPressed: () => widget.onSleepMinutes(minutes),
                ),
              DsMenuItem(
                label: Text(t.music.sleepAfterCurrent),
                checked: widget.pauseAfterCurrent,
                onPressed: widget.onSleepAfterCurrent,
              ),
            ];

            final qualityBuilder = widget.qualityMenuBuilder;
            final trackBuilder = widget.trackMenuBuilder;

            Widget moreButton(Set<String> inlineIds, double width) => DsMenuAnchor(
              semanticLabel: t.common.more,
              align: DsAlign.end,
              items: [
                if (!inlineIds.contains('mode'))
                  DsMenuItem(
                    leading: DsIcon(musicPlayModeIcon(widget.mode)),
                    label: Text(musicPlayModeLabel(t, widget.mode)),
                    onPressed: widget.onCycleMode,
                  ),
                if (!inlineIds.contains('previous'))
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.skipBack),
                    label: Text(t.music.previous),
                    onPressed: () => unawaited(widget.onPrevious()),
                  ),
                if (!inlineIds.contains('favourite'))
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.heart),
                    label: Text(widget.loved ? t.music.unfavourite : t.music.favourite),
                    checked: widget.loved,
                    checkRole: DsMenuCheckRole.checkbox,
                    onPressed: widget.onToggleFavourite,
                  ),
                if (!inlineIds.contains('queue'))
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.listMusic),
                    label: Text('${t.music.queueTitle} · ${widget.queueLength}'),
                    onPressed: widget.onOpenQueue,
                  ),
                if (!inlineIds.contains('volume')) ...[
                  DsMenuItem(
                    leading: DsIcon(widget.muted ? DsIcons.volumeX : DsIcons.volume2),
                    label: Text(widget.muted ? t.player.unmute : t.player.mute),
                    onPressed: () => widget.onSetMuted(!widget.muted),
                  ),
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.volume),
                    label: Text(t.player.volume),
                    onPressed: () => _openVolumeSheet(context),
                  ),
                ],
                if (!inlineIds.contains('sleep'))
                  DsMenuItem.submenu(
                    leading: const DsIcon(DsIcons.timer),
                    label: Text(t.music.sleepTimer),
                    submenu: sleepSubmenu(),
                  ),
                if (widget.canComments && !inlineIds.contains('comments'))
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.messageCircle),
                    label: Text(t.music.comments),
                    onPressed: widget.onOpenComments,
                  ),
                if (!inlineIds.contains('effects'))
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.audioWaveform),
                    label: Text(t.music.eqQuickTitle),
                    onPressed: widget.onOpenEq,
                  ),
                DsMenuItem(
                  leading: const DsIcon(DsIcons.slidersVertical),
                  label: Text(t.music.eqCenter),
                  onPressed: widget.onOpenEqCenter,
                ),
                if (!inlineIds.contains('lyricSettings'))
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.captions),
                    label: Text(t.music.lyricDisplay),
                    onPressed: widget.onOpenLyricSettings,
                  ),
                if (!inlineIds.contains('rate'))
                  DsMenuItem.submenu(
                    leading: const DsIcon(DsIcons.gauge),
                    label: Text('${t.music.playbackRate} · ${playerRateLabel(widget.rate)}'),
                    submenu: rateSubmenu(),
                  ),
                if (!inlineIds.contains('quality') && qualityBuilder != null)
                  DsMenuItem.submenu(
                    leading: const DsIcon(DsIcons.audioLines),
                    label: Text(t.music.quality),
                    submenu: qualityBuilder(context),
                  ),
                if (trackBuilder != null) ...trackBuilder(context),
              ],
              builder: (context, menu, _) => SizedBox(
                width: width,
                height: width,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.common.more,
                  onPressed: menu.toggle,
                  icon: const DsIcon(DsIcons.ellipsisVertical, size: 20, color: OnVideoColors.foreground),
                ),
              ),
            );

            final prevBtn = _iconBtn(DsIcons.skipBack, t.music.previous, () => unawaited(widget.onPrevious()), btnW: btnW);
            final nextBtn = _iconBtn(DsIcons.skipForward, t.music.next, () => unawaited(widget.onNext()), btnW: btnW);
            final transport = Row(
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s4,
              children: [
                prevBtn,
                SizedBox(width: playSlotW, height: btnW, child: Center(child: _playButton())),
                nextBtn,
              ],
            );

            // Narrow portrait: five equal transport slots over one white seek.
            if (!short && dockW < 600) {
              return Padding(
                padding: EdgeInsets.fromLTRB(horizPad, 2, horizPad, DsSpace.s6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(height: 28, child: _seekBar(clockW: 38, tight: true)),
                    SizedBox(
                      height: math.max<double>(48, btnW + 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Center(
                              child: _iconBtn(
                                musicPlayModeIcon(widget.mode),
                                musicPlayModeLabel(t, widget.mode),
                                widget.onCycleMode,
                                btnW: btnW,
                              ),
                            ),
                          ),
                          Expanded(child: Center(child: prevBtn)),
                          Expanded(child: Center(child: _playButton())),
                          Expanded(child: Center(child: nextBtn)),
                          Expanded(child: Center(child: moreButton(const {'mode', 'previous'}, btnW))),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            final candidates = stageDockCandidates(
              dockW: dockW,
              btnW: btnW,
              canComments: widget.canComments,
              sleepArmed: widget.sleepRemaining != null || widget.pauseAfterCurrent,
              hasQuality: canQuality,
            );
            final inlineIds = stageDockInlineIds(
              dockW: dockW,
              shortStage: short,
              minTapTarget: DsTheme.sizesOf(context).minTapTarget,
              canComments: widget.canComments,
              sleepArmed: widget.sleepRemaining != null || widget.pauseAfterCurrent,
              hasQuality: canQuality,
            );

            Widget candidateWidget(String id) => switch (id) {
              'favourite' => _iconBtn(
                DsIcons.heart,
                widget.loved ? t.music.unfavourite : t.music.favourite,
                widget.onToggleFavourite,
                btnW: btnW,
                active: widget.loved,
              ),
              'mode' => _iconBtn(
                musicPlayModeIcon(widget.mode),
                musicPlayModeLabel(t, widget.mode),
                widget.onCycleMode,
                btnW: btnW,
              ),
              'queue' => _iconBtn(
                DsIcons.listMusic,
                '${t.music.queueTitle} (${widget.queueLength})',
                widget.onOpenQueue,
                btnW: btnW,
              ),
              'volume' => SizedBox(
                width: btnW,
                height: btnW,
                child: DsPopover(
                  align: DsAlign.end,
                  semanticLabel: t.player.volume,
                  style: const DsPopoverStyle(width: 232),
                  contentBuilder: (context) => StageVolumeFlyout(
                    volume: widget.volume,
                    muted: widget.muted,
                    devices: widget.devices,
                    onVolumeChanged: widget.onSetVolume,
                    onMutedChanged: widget.onSetMuted,
                    onSelectDevice: widget.onSelectDevice,
                  ),
                  builder: (context, popover, _) => DsButton.icon(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    semanticLabel: t.player.volume,
                    onPressed: popover.toggle,
                    icon: DsIcon(
                      widget.muted ? DsIcons.volumeX : DsIcons.volume2,
                      size: 20,
                      color: OnVideoColors.foreground,
                    ),
                  ),
                ),
              ),
              'comments' => _iconBtn(DsIcons.messageCircle, t.music.comments, widget.onOpenComments, btnW: btnW),
              'sleep' => _iconBtn(DsIcons.timer, t.music.sleepTimer, () => _openSleepSheet(context), btnW: btnW, active: true),
              'effects' => _iconBtn(DsIcons.audioWaveform, t.music.eqQuickTitle, widget.onOpenEq, btnW: btnW),
              'lyricSettings' => _iconBtn(DsIcons.captions, t.music.lyricDisplay, widget.onOpenLyricSettings, btnW: btnW),
              'rate' => SizedBox(
                width: 56,
                height: btnW,
                child: DsMenuAnchor(
                  semanticLabel: t.music.playbackRate,
                  align: DsAlign.end,
                  items: rateSubmenu(),
                  builder: (context, menu, _) => DsButton(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    semanticLabel: t.music.playbackRate,
                    onPressed: menu.toggle,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        playerRateLabel(widget.rate),
                        maxLines: 1,
                        style: const TextStyle(color: OnVideoColors.foreground),
                      ),
                    ),
                  ),
                ),
              ),
              _ => const SizedBox(
                width: 68,
                height: 32,
                child: FittedBox(fit: BoxFit.scaleDown, child: MusicQualityPill()),
              ),
            };

            final orderedExtras = [
              for (final c in candidates)
                if (inlineIds.contains(c.id)) candidateWidget(c.id),
            ];

            if (short) {
              // Landscape compact single-row dock: transport + white seek +
              // budgeted inline extras + one More.
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: horizPad, vertical: DsSpace.s4),
                child: SizedBox(
                  height: math.max<double>(48, btnW),
                  child: Row(
                    spacing: DsSpace.s6,
                    children: [
                      transport,
                      Expanded(child: _seekBar(clockW: 36, tight: true)),
                      ...orderedExtras,
                      moreButton(inlineIds, btnW),
                    ],
                  ),
                ),
              );
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(horizPad, 2, horizPad, DsSpace.s6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 28, child: _seekBar(clockW: 44, tight: false)),
                  SizedBox(
                    height: math.max<double>(48, btnW),
                    child: Row(
                      spacing: DsSpace.s4,
                      children: [
                        transport,
                        const Spacer(),
                        ...orderedExtras,
                        moreButton(inlineIds, btnW),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Candidate optional inline items for the stage Dock.
typedef StageDockCandidate = ({String id, double width, bool eligible});

List<StageDockCandidate> stageDockCandidates({
  required double dockW,
  required double btnW,
  required bool canComments,
  required bool sleepArmed,
  bool hasQuality = true,
}) {
  return [
    (id: 'favourite', width: btnW, eligible: true),
    (id: 'mode', width: btnW, eligible: true),
    (id: 'queue', width: btnW, eligible: true),
    (id: 'volume', width: btnW, eligible: dockW >= 600),
    (id: 'comments', width: btnW, eligible: canComments),
    (id: 'sleep', width: btnW, eligible: sleepArmed),
    (id: 'effects', width: btnW, eligible: dockW >= 780),
    (id: 'lyricSettings', width: btnW, eligible: dockW >= 880),
    (id: 'rate', width: 56, eligible: dockW >= 980),
    (id: 'quality', width: 68, eligible: hasQuality && dockW >= 1080),
  ];
}

/// The single pure budget decision shared by the Dock and More menus so a
/// verb inline in the Dock never reappears in a More menu on the same stage.
Set<String> stageDockInlineIds({
  required double dockW,
  required bool shortStage,
  required double minTapTarget,
  required bool canComments,
  required bool sleepArmed,
  bool hasQuality = true,
}) {
  if (!shortStage && dockW < 600) return const {'mode', 'previous'};
  final btnW = math.max<double>(36, minTapTarget);
  final playW = math.max<double>(52, btnW);
  final transportW = btnW + playW + btnW + 8;
  final horizPad = dockW < 480 ? DsSpace.s8 : DsSpace.s12;
  // Base children: [transport, seek-or-Spacer, more] → 2 outer gaps; each
  // extra inserts before More and adds one more outer gap.
  final outerGap = shortStage ? DsSpace.s6 : DsSpace.s4;
  final reserveSeek = shortStage ? 96.0 : 0.0;
  var used = horizPad * 2 + transportW + btnW + reserveSeek + outerGap * 2;
  final ids = <String>{};
  for (final c in stageDockCandidates(
    dockW: dockW,
    btnW: btnW,
    canComments: canComments,
    sleepArmed: sleepArmed,
    hasQuality: hasQuality,
  )) {
    if (!c.eligible) continue;
    if (used + c.width + outerGap > dockW) continue;
    used += c.width + outerGap;
    ids.add(c.id);
  }
  return ids;
}

/// Fixed-slot stage body: the artwork and lyrics widgets sit at invariant
/// `Stack -> Positioned -> Offstage` slots (artwork always index 0, lyrics
/// always index 1, spectrum always index 2; lyrics column always 2 children:
/// fixed-height head slot + `Expanded` lyric slot). Switching 封面/歌词,
/// portrait/landscape, short landscape and fullscreen changes ONLY numeric
/// rects and `offstage` flags — never widget depth, keys or slot positions.
final class MusicPlayerStageBody extends StatelessWidget {
  const MusicPlayerStageBody({
    required this.track,
    required this.playing,
    required this.mode,
    required this.vinyl,
    required this.showSpectrum,
    required this.onToggleStyle,
    this.artworkBuilder,
    this.lyricsBuilder,
    super.key,
  });

  final audio.MusicTrack track;
  final bool playing;
  final MusicPlayerMode mode;
  final bool vinyl;
  final bool showSpectrum;
  final VoidCallback onToggleStyle;

  /// Optional override builder for the artwork at its computed side.
  final Widget Function(BuildContext context, double side)? artworkBuilder;

  /// Optional override builder for the lyrics panel.
  final Widget Function(BuildContext context)? lyricsBuilder;

  static const String artworkSlotKey = 'music-stage-artwork-slot';
  static const String lyricsSlotKey = 'music-stage-lyrics-slot';
  static const String spectrumSlotKey = 'music-stage-spectrum-slot';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? math.max<double>(1, constraints.maxWidth) : 400.0;
        final h = constraints.maxHeight.isFinite ? math.max<double>(1, constraints.maxHeight) : 300.0;

        ({double left, double top, double width, double height}) rect(
          double left,
          double top,
          double width,
          double height,
        ) {
          final l = math.max<double>(0, left.isFinite ? math.min<double>(w, left) : 0);
          final t = math.max<double>(0, top.isFinite ? math.min<double>(h, top) : 0);
          final rw = math.max<double>(1, width.isFinite ? math.min<double>(w - l, width) : 1);
          final rh = math.max<double>(1, height.isFinite ? math.min<double>(h - t, height) : 1);
          return (left: l, top: t, width: rw, height: rh);
        }

        final lyricsOnly = mode == MusicPlayerMode.lyrics;
        final shortStage = h < 420 || w > h * 1.25;
        final sideBySide = shortStage && w >= 260;

        late final ({double left, double top, double width, double height}) artR;
        late final ({double left, double top, double width, double height}) lyrR;
        late final ({double left, double top, double width, double height}) specR;
        late final bool artOffstage;
        late final double headH;
        late final bool headCentered;

        final scale = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 2.0);
        final naturalHead = 56 * scale;

        if (lyricsOnly) {
          artOffstage = true;
          artR = rect(0, 0, math.max<double>(1, math.min<double>(w, h) * 0.5), math.max<double>(1, math.min<double>(w, h) * 0.5));
          final padX = math.min<double>(DsSpace.s24, w * 0.06);
          lyrR = rect(padX, DsSpace.s4, math.max<double>(1, w - padX * 2), math.max<double>(1, h - DsSpace.s12));
          headH = h >= 200 ? math.min<double>(naturalHead + DsSpace.s8, h * 0.3) : 0;
          headCentered = true;
          specR = rect(w * 0.15, h - DsSpace.s4 - 40, w * 0.7, 44);
        } else if (sideBySide) {
          artOffstage = false;
          final padH = math.min<double>(DsSpace.s16, w * 0.04);
          final gap = math.min<double>(DsSpace.s24, w * 0.04);
          final iw = math.max<double>(1, w - padH * 2);
          final artColW = math.min<double>(iw * 0.44, math.min<double>(320, h * 0.94));
          final side = math.max<double>(48, math.min<double>(artColW, h * 0.86));
          artR = rect(padH + (artColW - side) / 2, (h - side) / 2, side, side);
          final left = padH + artColW + gap;
          lyrR = rect(left, DsSpace.s8, math.max<double>(1, w - left - padH), math.max<double>(1, h - DsSpace.s16));
          headH = math.min<double>(naturalHead, lyrR.height * 0.36);
          headCentered = false;
          specR = rect(artR.left, artR.top, artR.width, 40);
        } else {
          artOffstage = false;
          final side = math.max<double>(64, math.min<double>(math.min<double>(w * 0.56, h * 0.42), 280));
          artR = rect((w - side) / 2, DsSpace.s8, side, side);
          final top = artR.top + artR.height + DsSpace.s8;
          lyrR = rect(DsSpace.s12, top, math.max<double>(1, w - DsSpace.s24), math.max<double>(1, h - top - DsSpace.s8));
          headH = math.min<double>(naturalHead, lyrR.height * 0.3);
          headCentered = true;
          specR = rect(artR.left, artR.top, artR.width, 40);
        }

        final innerArtSide = math.max<double>(1, math.min<double>(artR.width, artR.height));
        final coverImage = track.coverUri == null
            ? null
            : cachedImage(track.coverUri.toString(), policy: ImageCachePolicies.albumCover);

        final artworkChild = artworkBuilder != null
            ? artworkBuilder!(context, innerArtSide)
            : MusicStageArtwork(
                size: innerArtSide,
                playing: playing && !artOffstage,
                semanticLabel: track.title,
                image: coverImage,
                vinyl: vinyl,
                onToggleStyle: onToggleStyle,
              );
        final lyricsChild = lyricsBuilder != null
            ? lyricsBuilder!(context)
            : const MusicLyricsPanel(transparent: true);

        final head = _SongHead(track: track, centered: headCentered, compact: true);
        final showSpectrumSlot = showSpectrum && !lyricsOnly;

        return Stack(
          fit: StackFit.expand,
          children: [
            // Slot 0 — artwork. Ancestor chain never changes.
            Positioned(
              key: const ValueKey('music-stage-artwork-positioned'),
              left: artR.left,
              top: artR.top,
              width: artR.width,
              height: artR.height,
              child: Offstage(
                offstage: artOffstage,
                child: Center(
                  child: SizedBox(
                    key: const ValueKey(artworkSlotKey),
                    width: innerArtSide,
                    height: innerArtSide,
                    child: artworkChild,
                  ),
                ),
              ),
            ),
            // Slot 1 — lyrics. Ancestor chain never changes.
            Positioned(
              key: const ValueKey('music-stage-lyrics-positioned'),
              left: lyrR.left,
              top: lyrR.top,
              width: lyrR.width,
              height: lyrR.height,
              child: Offstage(
                offstage: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: headH,
                      child: Offstage(
                        offstage: headH <= 0.5,
                        child: ClipRect(
                          child: OverflowBox(
                            minHeight: 0,
                            maxHeight: math.max<double>(160, headH * 2),
                            alignment: headCentered ? Alignment.topCenter : Alignment.topLeft,
                            child: SizedBox(
                              width: lyrR.width,
                              child: head,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: KeyedSubtree(
                        key: const ValueKey(lyricsSlotKey),
                        child: lyricsChild,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Slot 2 — spectrum. Ancestor chain never changes.
            Positioned(
              key: const ValueKey('music-stage-spectrum-positioned'),
              left: specR.left,
              top: specR.top,
              width: specR.width,
              height: specR.height,
              child: IgnorePointer(
                child: Offstage(
                  offstage: !showSpectrumSlot,
                  child: OverflowBox(
                    minHeight: 0,
                    maxHeight: 64,
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      key: const ValueKey(spectrumSlotKey),
                      width: math.max<double>(1, math.min<double>(specR.width, 320)),
                      height: 44,
                      child: const MusicSpectrum(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The song's name and credit over the stage's dark ground. Links render
/// only where the track's own platform supports artist/album pages.
final class _SongHead extends ConsumerWidget {
  const _SongHead({required this.track, required this.centered, this.compact = false});

  final audio.MusicTrack track;
  final bool centered;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final sources = ref.watch(musicSourceListProvider);
    final source = musicTrackSourceLabel(ref, t, track.sourceId);
    final album = track.album;
    final canArtist =
        !track.isLocal && track.artist.trim().isNotEmpty && musicArtistSourceIn(sources, track.sourceId) != null;
    final canAlbum =
        !track.isLocal && (track.albumId ?? '').trim().isNotEmpty && musicAlbumSourceIn(sources, track.sourceId) != null;
    final named = track.artist.isNotEmpty;
    final align = centered ? WrapAlignment.center : WrapAlignment.start;

    final bodyTextStyle = theme.typography.body.copyWith(color: OnVideoColors.inkMuted);
    final artistChip = canArtist
        ? DsLink(
            label: track.artist,
            inline: true,
            semanticLabel: t.music.viewArtist,
            style: DsLinkStyle(foreground: OnVideoColors.inkMuted, textStyle: theme.typography.body, underlineWidth: 0),
            onPressed: () => openMusicArtist(
              context,
              sourceId: track.sourceId,
              artist: track.artist,
              artistId: musicTrackArtistId(track),
            ),
          )
        : Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: bodyTextStyle);
    final albumChip = canAlbum
        ? DsLink(
            label: album,
            inline: true,
            semanticLabel: t.music.viewAlbum,
            style: DsLinkStyle(foreground: OnVideoColors.inkMuted, textStyle: theme.typography.body, underlineWidth: 0),
            onPressed: () => openMusicAlbum(context, sourceId: track.sourceId, albumId: track.albumId!),
          )
        : Text(album, maxLines: 1, overflow: TextOverflow.ellipsis, style: bodyTextStyle);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      spacing: compact ? DsSpace.s4 : DsSpace.s8,
      children: [
        Text(
          track.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: theme.typography.title.copyWith(color: OnVideoColors.foreground, fontSize: compact ? 18 : 24),
        ),
        Wrap(
          alignment: align,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: DsSpace.s8,
          runSpacing: DsSpace.s4,
          children: [
            if (named) artistChip,
            if (album.isNotEmpty) ...[
              if (named) const Text('·', style: TextStyle(color: OnVideoColors.inkSubtle)),
              albumChip,
            ],
          ],
        ),
        if (!compact)
          Wrap(
            alignment: align,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: DsSpace.s8,
            runSpacing: DsSpace.s4,
            children: [
              Text(source, style: theme.typography.caption.copyWith(color: OnVideoColors.inkSubtle)),
              const MusicAudioFormatLine(),
            ],
          )
        else
          Text(source, maxLines: 1, style: theme.typography.caption.copyWith(color: OnVideoColors.inkSubtle)),
      ],
    );
  }
}

/// The stage's More menu: unified track actions (deduped by `inlineIds`),
/// lyric file/source actions (export / associate / online search / clear
/// override), and stage-only mode/style items. Lyric reading settings live
/// ONLY in `MusicLyricQuickSettings` — never duplicated here.
final class _PlayerMenu extends ConsumerStatefulWidget {
  const _PlayerMenu({
    required this.track,
    required this.mode,
    required this.vinyl,
    required this.stageModeInline,
    required this.favouriteInlineOnDock,
    required this.commentsInline,
    required this.bottomClearance,
    required this.onModeSelected,
    required this.onToggleVinyl,
    required this.onOpenLyricSettings,
  });

  final audio.MusicTrack? track;
  final MusicPlayerMode mode;
  final bool vinyl;
  final bool stageModeInline;
  final bool favouriteInlineOnDock;
  final bool commentsInline;
  final double bottomClearance;
  final ValueChanged<MusicPlayerMode> onModeSelected;
  final VoidCallback onToggleVinyl;
  final VoidCallback onOpenLyricSettings;

  @override
  ConsumerState<_PlayerMenu> createState() => _PlayerMenuState();
}

final class _PlayerMenuState extends ConsumerState<_PlayerMenu> {
  Future<void> _exportLyric(audio.MusicTrack track) async {
    final t = context.t;
    try {
      final document = await ref.read(musicPlayerProvider.notifier).loadLyric(force: true);
      if (!mounted) return;
      if (document.isEmpty) {
        showDsToast(context: context, title: t.music.lyricsEmpty, status: DsStatus.warning);
        return;
      }
      final settings = ref.read(musicLyricsSettingsProvider);
      final text = const audio.LyricExporter().build(
        document,
        options: audio.LyricExportOptions(
          includeTranslation: settings.showTranslation,
          includeRomanization: settings.showRomanization,
        ),
      );
      final name = audio.MusicDownloadRequest.sanitizeFileName(
        [track.artist, track.title].where((part) => part.isNotEmpty).join(' - '),
      );
      final directory = ref.read(appPathsProvider).lyrics.path;
      final path = await const audio.LyricFileWriter().write(
        p.join(directory, '${name.isEmpty ? track.id : name}.lrc'),
        text,
      );
      if (!mounted) return;
      showDsToast(context: context, title: t.music.exportLyricDone(path: path), status: DsStatus.success);
    } on Object catch (failure) {
      if (!mounted) return;
      showDsToast(
        context: context,
        title: t.music.exportLyricFailed(error: networkFailureText(failure)),
        status: DsStatus.danger,
      );
    }
  }

  Future<void> _associateLyric(audio.MusicTrack track) async {
    final t = context.t;
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: t.music.associateLyric,
        type: FileType.custom,
        allowedExtensions: const ['lrc', 'txt'],
      );
      if (!mounted) return;
      final path = file?.path;
      if (path == null) return;
      final ok = await ref.read(musicPlayerProvider.notifier).associateLyricFile(track, path);
      if (!mounted) return;
      showDsToast(
        context: context,
        title: ok ? t.music.associateLyricDone : t.music.associateLyricFailed,
        status: ok ? DsStatus.success : DsStatus.danger,
      );
    } on Object {
      if (mounted) {
        showDsToast(context: context, title: t.music.associateLyricFailed, status: DsStatus.danger);
      }
    }
  }

  Future<void> _searchLyric(audio.MusicTrack track) async {
    final candidate = await showAppDialog<audio.MusicTrack>(
      context: context,
      builder: (context) => _LyricSearchDialog(track: track),
    );
    if (!mounted || candidate == null) return;
    final ok = await ref.read(musicPlayerProvider.notifier).useLyricFrom(track, candidate);
    if (!mounted) return;
    final t = context.t;
    showDsToast(
      context: context,
      title: ok ? t.music.lyricSearchApplied(title: candidate.title) : t.music.lyricSearchNoLyric,
      status: ok ? DsStatus.success : DsStatus.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final track = widget.track ?? ref.watch(musicPlayerProvider.select((s) => s.track));
    final controller = ref.read(musicPlayerProvider.notifier);
    final hasLyricOverride =
        track != null && ref.watch(musicLyricOverridesProvider).containsKey(musicTrackKey(track));
    final menuInlineIds = <String>{
      if (widget.favouriteInlineOnDock) 'favourite',
      if (widget.commentsInline) 'comments',
    };

    final trackWidgets = track == null
        ? const <Widget>[]
        : buildMusicTrackMenuWidgets(
            context,
            ref,
            track: track,
            hidePlayNext: true,
            bottomClearance: widget.bottomClearance,
            inlineIds: menuInlineIds,
          );

    return DsMenuAnchor(
      semanticLabel: t.music.moreActions,
      align: DsAlign.end,
      items: [
        if (!widget.stageModeInline)
          DsMenuItem.submenu(
            leading: const DsIcon(DsIcons.image),
            label: Text(t.music.playerModeSwitch),
            submenu: [
              for (final value in MusicPlayerMode.values)
                DsMenuItem(
                  label: Text(value == MusicPlayerMode.standard ? t.music.playerModeCover : t.music.playerModeLyrics),
                  checked: widget.mode == value,
                  onPressed: () => widget.onModeSelected(value),
                ),
            ],
          ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.discAlbum),
          label: Text(t.music.vinylStyleName),
          checked: widget.vinyl,
          checkRole: DsMenuCheckRole.checkbox,
          onPressed: widget.onToggleVinyl,
        ),
        if (!widget.stageModeInline)
          DsMenuItem(
            leading: const DsIcon(DsIcons.captions),
            label: Text(t.music.lyricDisplay),
            onPressed: widget.onOpenLyricSettings,
          ),
        if (track != null) ...[
          const DsMenuDivider(),
          ...trackWidgets,
          const DsMenuDivider(),
          DsMenuItem(
            leading: const DsIcon(DsIcons.fileText),
            label: Text(t.music.exportLyric),
            onPressed: () => unawaited(_exportLyric(track)),
          ),
          DsMenuItem(
            leading: const DsIcon(DsIcons.fileMusic),
            label: Text(t.music.associateLyric),
            onPressed: () => unawaited(_associateLyric(track)),
          ),
          DsMenuItem(
            leading: const DsIcon(DsIcons.search),
            label: Text(t.music.lyricSearch),
            onPressed: () => unawaited(_searchLyric(track)),
          ),
          if (hasLyricOverride)
            DsMenuItem(
              leading: const DsIcon(DsIcons.x),
              label: Text(t.music.lyricOverrideRemove),
              onPressed: () => unawaited(controller.clearLyricOverride(track)),
            ),
        ],
      ],
      builder: (context, menu, _) => WindowCaptionButton(
        semanticLabel: t.music.moreActions,
        icon: DsIcons.ellipsisVertical,
        size: 36,
        ink: OnVideoColors.foreground,
        onPressed: menu.toggle,
      ),
    );
  }
}

/// The lyric search dialog: a keyword, the source's matches, and the one the
/// viewer picks — lx-music's way of fixing a song whose lyric came from the
/// wrong recording.
final class _LyricSearchDialog extends ConsumerStatefulWidget {
  const _LyricSearchDialog({required this.track});

  final audio.MusicTrack track;

  @override
  ConsumerState<_LyricSearchDialog> createState() => _LyricSearchDialogState();
}

final class _LyricSearchDialogState extends ConsumerState<_LyricSearchDialog> {
  late final TextEditingController _field = TextEditingController(
    text: [widget.track.artist, widget.track.title].where((part) => part.isNotEmpty).join(' '),
  );
  List<audio.MusicTrack>? _results;
  String? _failure;
  bool _searching = false;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _field.text.trim();
    if (query.isEmpty || _searching) return;
    setState(() {
      _searching = true;
      _failure = null;
    });
    try {
      final results = await ref.read(musicPlayerProvider.notifier).searchLyricCandidates(query);
      if (!mounted) return;
      setState(() {
        _results = results;
        _searching = false;
      });
    } on Object catch (failure) {
      if (!mounted) return;
      setState(() {
        _failure = networkFailureText(failure);
        _searching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final results = _results;
    final failure = _failure;
    final listHeight = math.max<double>(120, math.min<double>(280, MediaQuery.sizeOf(context).height * 0.36));
    return AppDialog(
      title: Text(t.music.lyricSearch),
      description: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s12,
        children: [
          Text(t.music.lyricSearchFor(title: widget.track.title)),
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: TvInputField(
                  controller: _field,
                  autofocus: true,
                  clearable: true,
                  placeholder: t.music.lyricSearchHint,
                  semanticLabel: t.music.lyricSearch,
                  onSubmitted: (_) => unawaited(_search()),
                ),
              ),
              DsButton(
                onPressed: _searching ? null : () => unawaited(_search()),
                child: Text(t.music.lyricSearchAction),
              ),
            ],
          ),
          SizedBox(
            height: listHeight,
            child: _searching
                ? const Center(child: DsSpinner())
                : failure != null
                ? Center(
                    child: Text(
                      t.music.lyricSearchFailed(error: failure),
                      textAlign: TextAlign.center,
                      style: theme.typography.caption.copyWith(color: colors.danger.text),
                    ),
                  )
                : results == null
                ? Center(
                    child: Text(
                      t.music.lyricSearchHint,
                      textAlign: TextAlign.center,
                      style: theme.typography.caption.copyWith(color: colors.textSubtle),
                    ),
                  )
                : results.isEmpty
                ? Center(
                    child: Text(
                      t.music.lyricSearchEmpty,
                      textAlign: TextAlign.center,
                      style: theme.typography.caption.copyWith(color: colors.textSubtle),
                    ),
                  )
                : ListView(
                    children: [
                      DsListSection(
                        children: [
                          for (final song in results)
                            DsListRow(
                              leading: const DsIcon(DsIcons.fileMusic),
                              title: Text(song.title),
                              description: Text(
                                [
                                  song.artist,
                                  song.album,
                                  musicTrackSourceLabel(ref, t, song.sourceId),
                                ].where((part) => part.isNotEmpty).join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              showChevron: true,
                              onPressed: () => Navigator.of(context).pop(song),
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
      ],
    );
  }
}
