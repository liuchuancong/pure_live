import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show KeyDownEvent, KeyRepeatEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:media_core/media_core.dart' show PlayerAudioDevice;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/navigation/shell_navigation.dart' show openModuleLanding;
import 'package:pure_live/app/providers/window/tray/tray_playback.dart' show TrayPlaybackAction, TrayPlaybackSnapshot;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/app/windows/context/app_window_context.dart' show appWindowContextProvider;
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/comments/music_comments.dart' show musicCommentsSourceIn;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart';
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show musicPlaybackSettingsProvider;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart' show listenPlaybackErrors;
import 'package:pure_live/modules/music/widgets/music_comments_panel.dart' show showMusicCommentsPanel;
import 'package:pure_live/modules/music/widgets/music_eq_quick_sheet.dart' show MusicEqQuickSheet;
import 'package:pure_live/modules/music/widgets/music_lyric_quick_settings.dart' show MusicLyricQuickSettings;
import 'package:pure_live/modules/music/widgets/music_quality_pill.dart' show MusicQualityPill, musicQualityMenuItems;
import 'package:pure_live/modules/music/widgets/music_stage_panels.dart' show MusicQueuePanelBody;
import 'package:pure_live/modules/music/widgets/music_track_menu.dart';
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/shared.dart' show AppModule, NavigationItem, PlMotion, playerRateLabel;
import 'package:pure_live/shared/widgets/app_panel.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_now_playing_bar.g.dart';

/// The speeds the bar's pill offers, the module's own list.
const List<double> kMusicRates = [0.5, 0.75, 1, 1.25, 1.5, 2];

/// The sleep timer's preset spans, the same list the player menu offers.
const List<int> kMusicSleepMinutes = [15, 30, 45, 60, 90];

/// The bar's total height, always: a 10px independent progress band over a
/// 50px content row. Never reads `MediaQuery.padding.bottom` — the outer
/// layout owns avoiding any system or glass inset.
const double kMusicNowPlayingBarHeight = 60;
const double kMusicNowPlayingProgressHeight = 10;
const double kMusicNowPlayingRowHeight = kMusicNowPlayingBarHeight - kMusicNowPlayingProgressHeight;
const double kMusicDockArtSide = 36;
const double kMusicDockPlaySide = 34;

/// A window-scoped, one-shot request to open the existing queue sheet.
/// The bar clears the request after consuming it.
@Riverpod(keepAlive: true, name: 'musicQueueOpenRequestProvider')
final class MusicQueueOpenRequestController extends _$MusicQueueOpenRequestController {
  @override
  int? build() => null;

  void request() => state = (state ?? 0) + 1;

  void consume(int request) {
    if (state == request) state = null;
  }
}

/// The bottom strip under music pages. Binds providers to the pure
/// [MusicMiniBarView] and keeps the tray session and external queue-open
/// requests alive.
final class MusicNowPlayingBar extends ConsumerStatefulWidget {
  /// The bar. [onStage] is kept for callers that dock it over a dark stage;
  /// the 60px composition is identical everywhere.
  const MusicNowPlayingBar({super.key, this.publishTray = true, this.onStage = false});

  final bool publishTray;

  final bool onStage;

  @override
  ConsumerState<MusicNowPlayingBar> createState() => MusicNowPlayingBarState();
}

final class MusicNowPlayingBarState extends ConsumerState<MusicNowPlayingBar> {
  TrayPlaybackSnapshot? _traySnapshot(WidgetRef ref) {
    final playback = ref.watch(
      musicPlayerProvider.select((state) => (track: state.track, playing: state.playing, muted: state.muted)),
    );
    final track = playback.track;
    if (track == null) return null;
    return TrayPlaybackSnapshot(
      title: track.title,
      playing: playback.playing,
      muted: playback.muted,
      actions: const {
        TrayPlaybackAction.show,
        TrayPlaybackAction.previous,
        TrayPlaybackAction.togglePlay,
        TrayPlaybackAction.next,
        TrayPlaybackAction.mute,
        TrayPlaybackAction.openQueue,
        TrayPlaybackAction.close,
      },
    );
  }

  bool get _onPlayerPage =>
      GoRouter.maybeOf(context)?.routerDelegate.currentConfiguration.uri.path == RouteNames.musicPlayer;

  Future<void> _executeTray(TrayPlaybackAction action) async {
    final controller = ref.read(musicPlayerProvider.notifier);
    switch (action) {
      case TrayPlaybackAction.show:
        await ref.read(appWindowContextProvider).host.show();
        if (mounted && !_onPlayerPage) {
          unawaited(GoRouter.of(context).push(RouteNames.musicPlayer));
        }
      case TrayPlaybackAction.previous:
        await controller.previous();
      case TrayPlaybackAction.togglePlay:
        await controller.toggle();
      case TrayPlaybackAction.next:
        await controller.next();
      case TrayPlaybackAction.mute:
        await controller.setMuted(muted: !ref.read(musicPlayerProvider).muted);
      case TrayPlaybackAction.openQueue:
        ref.read(musicQueueOpenRequestProvider.notifier).request();
      case TrayPlaybackAction.close:
        if (_onPlayerPage) {
          final router = GoRouter.of(context);
          if (router.canPop()) {
            router.pop();
          } else {
            openModuleLanding(context, ref, module: AppModule.music, item: NavigationItem.music);
          }
        }
        await controller.pause();
      case TrayPlaybackAction.screenshot:
      case TrayPlaybackAction.previousPart:
      case TrayPlaybackAction.nextPart:
      case TrayPlaybackAction.previousEpisode:
      case TrayPlaybackAction.nextEpisode:
      case TrayPlaybackAction.rewind:
      case TrayPlaybackAction.forward:
      case TrayPlaybackAction.openGuide:
      case TrayPlaybackAction.openChat:
      case TrayPlaybackAction.startRecording:
      case TrayPlaybackAction.stopRecording:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bar = _buildBar(context);
    if (!widget.publishTray) return bar;
    return TrayPlaybackBinding(
      sessionId: 'music-player',
      module: AppModule.music,
      snapshot: _traySnapshot,
      execute: _executeTray,
      child: bar,
    );
  }

  Widget _buildBar(BuildContext context) {
    ref.listen<int?>(musicQueueOpenRequestProvider, (previous, next) {
      if (next == null || next == previous) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || ref.read(musicQueueOpenRequestProvider) != next) return;
        ref.read(musicQueueOpenRequestProvider.notifier).consume(next);
        final clearance = musicPanelBottomClearance(context, ref);
        final hostContext = context;
        unawaited(
          showAppPanel<void>(
            context: hostContext,
            builder: (_) => AppPanel(
              title: Text(hostContext.t.music.queueTitle),
              scrollable: false,
              minChildHeight: 0,
              bottomClearance: clearance,
              style: DsPanelStyle(width: math.min<double>(440, MediaQuery.sizeOf(hostContext).width * 0.94)),
              child: const MusicQueuePanelBody(),
            ),
          ),
        );
      });
    });
    final track = ref.watch(musicPlayerProvider.select((state) => state.track));
    listenPlaybackErrors(context, ref);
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
    final playback = ref.watch(musicPlaybackSettingsProvider);
    final devices = ref.watch(musicAudioDevicesProvider).value ?? const <PlayerAudioDevice>[];
    final bottomClearance = musicPanelBottomClearance(context, ref);

    return MusicMiniBarView(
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
      preservesPitch: playback.preservesPitch,
      devices: devices,
      onStage: widget.onStage,
      bottomClearance: bottomClearance,
      onOpenPlayer: () {
        final router = GoRouter.maybeOf(context);
        if (router != null) unawaited(router.push(RouteNames.musicPlayer));
      },
      onTogglePlay: controller.toggle,
      onNext: controller.next,
      onPrevious: controller.previous,
      onCycleMode: controller.cycleMode,
      onSeek: controller.seek,
      onToggleFavourite: () => unawaited(ref.read(musicFavouritesProvider.notifier).toggle(track)),
      onSetMuted: (muted) => unawaited(controller.setMuted(muted: muted)),
      onSetVolume: (value) => unawaited(controller.setVolume(value)),
      onSelectDevice: (name) async {
        await controller.selectAudioDevice(name);
        ref.invalidate(musicAudioDevicesProvider);
      },
      onSelectRate: (rate) => unawaited(controller.setRate(rate)),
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
      onOpenComments: () => showMusicCommentsPanel(context, track: track, bottomClearance: bottomClearance),
      onOpenEq: () {
        final hostContext = context;
        unawaited(
          showAppPanel<void>(
            context: hostContext,
            builder: (_) => AppPanel(
              title: Text(hostContext.t.music.eqQuickTitle),
              bottomClearance: bottomClearance,
              child: const MusicEqQuickSheet(),
            ),
          ),
        );
      },
      onOpenLyricSettings: () {
        final hostContext = context;
        unawaited(
          showAppPanel<void>(
            context: hostContext,
            builder: (_) => AppPanel(
              title: Text(hostContext.t.music.lyricDisplay),
              bottomClearance: bottomClearance,
              child: const MusicLyricQuickSettings(),
            ),
          ),
        );
      },
      onOpenEqCenter: () => pushMusicRoute(context, RouteNames.musicEffects),
      qualityMenuBuilder: (ctx) => musicQualityMenuItems(ctx, ref),
      trackMenuBuilder: (ctx) => buildMusicTrackMenuWidgets(
        ctx,
        ref,
        track: track,
        hidePlayNext: true,
        bottomClearance: bottomClearance,
        inlineIds: const {'favourite', 'comments'},
      ),
    );
  }
}

/// Pushes [location] without mixing an imperative modal stack with the
/// declarative stack: menus close themselves before invoking their items.
void pushMusicRoute(BuildContext context, String location) {
  final router = GoRouter.maybeOf(context);
  if (router != null) unawaited(router.push(location));
}

/// Pure-parameter 60px mini bar (10px progress band + 50px content row) so
/// every width tier and every inline/menu dedupe rule is testable with plain
/// data. Cover and title share one `Expanded` lead that opens the stage in
/// its current session mode.
final class MusicMiniBarView extends StatelessWidget {
  /// Creates the pure mini bar view.
  const MusicMiniBarView({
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
    required this.onOpenPlayer,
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
    required this.onOpenComments,
    required this.onOpenEq,
    required this.onOpenLyricSettings,
    required this.onOpenEqCenter,
    this.onSelectDevice,
    this.devices = const [],
    this.onStage = false,
    this.bottomClearance = 0,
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
  final VoidCallback onOpenPlayer;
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
  final VoidCallback onOpenComments;
  final VoidCallback onOpenEq;
  final VoidCallback onOpenLyricSettings;
  final VoidCallback onOpenEqCenter;
  final Future<void> Function(String name)? onSelectDevice;
  final List<PlayerAudioDevice> devices;
  final bool onStage;
  final double bottomClearance;
  final List<Widget> Function(BuildContext context)? qualityMenuBuilder;
  final List<Widget> Function(BuildContext context)? trackMenuBuilder;

  void _openQueuePanel(BuildContext context) {
    final t = context.t;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (_) => AppPanel(
          title: Text(t.music.queueTitle),
          scrollable: false,
          minChildHeight: 0,
          bottomClearance: bottomClearance,
          style: DsPanelStyle(width: math.min<double>(440, MediaQuery.sizeOf(context).width * 0.94)),
          child: const MusicQueuePanelBody(),
        ),
      ),
    );
  }

  void _openVolumePanel(BuildContext context) {
    final t = context.t;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (_) => AppPanel(
          title: Text(t.player.volume),
          bottomClearance: bottomClearance,
          child: StageVolumeFlyout(
            volume: volume,
            muted: muted,
            devices: devices,
            onVolumeChanged: onSetVolume,
            onMutedChanged: onSetMuted,
            onSelectDevice: onSelectDevice,
          ),
        ),
      ),
    );
  }

  void _openSleepPanel(BuildContext context) {
    final t = context.t;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (panelContext) => AppPanel(
          title: Text(t.music.sleepTimer),
          bottomClearance: bottomClearance,
          child: _SleepChoices(
            remaining: sleepRemaining,
            afterCurrent: pauseAfterCurrent,
            onSleepOff: onSleepOff,
            onSleepMinutes: onSleepMinutes,
            onSleepAfterCurrent: onSleepAfterCurrent,
            onDone: () {
              if (panelContext.mounted) Navigator.of(panelContext).pop();
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final surfaceColor = onStage ? colors.surface.withValues(alpha: 0.88) : colors.surface;
    return ColoredBox(
      color: surfaceColor,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.border.withValues(alpha: onStage ? 0.35 : 1))),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: kMusicNowPlayingProgressHeight,
              child: MiniProgressBand(
                position: position,
                duration: duration,
                onSeek: onSeek,
              ),
            ),
            SizedBox(height: kMusicNowPlayingRowHeight, child: _buildRow(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final sizes = DsTheme.sizesOf(context);

    final sleepArmed = sleepRemaining != null || pauseAfterCurrent;
    final sleepLabel = pauseAfterCurrent
        ? t.music.sleepAfterCurrent
        : sleepRemaining == null
        ? t.music.sleepTimer
        : t.music.sleepRemaining(value: musicDurationText(sleepRemaining!));

    List<Widget> sleepSubmenu() => [
      DsMenuItem(
        label: Text(t.music.sleepOff),
        checked: sleepRemaining == null && !pauseAfterCurrent,
        onPressed: onSleepOff,
      ),
      for (final minutes in kMusicSleepMinutes)
        DsMenuItem(
          label: Text(t.music.sleepMinutes(count: minutes)),
          checked:
              !pauseAfterCurrent && sleepRemaining != null && (sleepRemaining!.inMilliseconds / 60000).ceil() == minutes,
          onPressed: () => onSleepMinutes(minutes),
        ),
      DsMenuItem(
        label: Text(t.music.sleepAfterCurrent),
        checked: pauseAfterCurrent,
        onPressed: onSleepAfterCurrent,
      ),
    ];

    List<Widget> rateSubmenu() => [
      for (final rate in kMusicRates)
        DsMenuItem(
          label: Text(playerRateLabel(rate)),
          checked: (this.rate - rate).abs() < 0.001,
          onPressed: () => onSelectRate(rate),
        ),
      const DsMenuDivider(),
      DsMenuItem(
        label: Text(t.music.preservesPitch),
        checked: preservesPitch,
        checkRole: DsMenuCheckRole.checkbox,
        onPressed: () => onSetPreservesPitch(!preservesPitch),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final barW = constraints.maxWidth;
        // DsButton.icon(size: sm) lays out at max(32, minTapTarget).
        final btnW = math.max<double>(32, sizes.minTapTarget);
        final playW = math.max<double>(40, btnW);
        final horizPad = barW < 420 ? DsSpace.s8 : DsSpace.s12;
        const gap = DsSpace.s4;
        const leadMin = 68.0;

        Widget slot(DsIconData icon, String label, VoidCallback onPressed, {bool active = false}) => SizedBox(
          width: btnW,
          height: btnW,
          child: DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: label,
            onPressed: onPressed,
            icon: DsIcon(icon, color: active ? colors.accent : null),
          ),
        );

        final inlineIds = <String>{};
        final extras = <Widget>[];

        final withPrevious = barW >= 360;
        final transportChildren = <Widget>[
          if (withPrevious)
            SizedBox(
              width: btnW,
              height: btnW,
              child: DsTooltip(
                excludeFromSemantics: true,
                message: t.music.previous,
                child: slot(DsIcons.skipBack, t.music.previous, () => unawaited(onPrevious())),
              ),
            ),
          SizedBox(
            width: playW,
            height: playW,
            child: Center(
              child: _MiniPlayDisc(
                playing: playing,
                busy: loading,
                onPressed: () => unawaited(onTogglePlay()),
              ),
            ),
          ),
          SizedBox(
            width: btnW,
            height: btnW,
            child: DsTooltip(
              excludeFromSemantics: true,
              message: t.music.next,
              child: slot(DsIcons.skipForward, t.music.next, () => unawaited(onNext())),
            ),
          ),
        ];
        if (withPrevious) inlineIds.add('previous');

        final transportW = (withPrevious ? btnW : 0.0) + playW + btnW + gap * (withPrevious ? 2 : 1);
        final moreW = btnW;

        final candidates = <({String id, double width, bool eligible, Widget child})>[
          (
            id: 'favourite',
            width: btnW,
            eligible: true,
            child: slot(
              DsIcons.heart,
              loved ? t.music.unfavourite : t.music.favourite,
              onToggleFavourite,
              active: loved,
            ),
          ),
          (
            id: 'queue',
            width: btnW,
            eligible: true,
            child: slot(DsIcons.listMusic, '${t.music.queueTitle} ($queueLength)', () => _openQueuePanel(context)),
          ),
          (
            id: 'volume',
            width: btnW,
            eligible: barW >= 600,
            child: SizedBox(
              width: btnW,
              height: btnW,
              child: DsPopover(
                align: DsAlign.end,
                semanticLabel: t.player.volume,
                style: const DsPopoverStyle(width: 232),
                contentBuilder: (context) => StageVolumeFlyout(
                  volume: volume,
                  muted: muted,
                  devices: devices,
                  onVolumeChanged: onSetVolume,
                  onMutedChanged: onSetMuted,
                  onSelectDevice: onSelectDevice,
                ),
                builder: (context, popover, _) => DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.player.volume,
                  onPressed: popover.toggle,
                  icon: DsIcon(muted ? DsIcons.volumeX : DsIcons.volume2),
                ),
              ),
            ),
          ),
          (
            id: 'mode',
            width: btnW,
            eligible: true,
            child: slot(musicPlayModeIcon(mode), musicPlayModeLabel(t, mode), onCycleMode),
          ),
          (
            id: 'sleep',
            width: btnW,
            eligible: sleepArmed,
            child: slot(DsIcons.timer, sleepLabel, () => _openSleepPanel(context), active: true),
          ),
          (
            id: 'comments',
            width: btnW,
            eligible: canComments,
            child: slot(DsIcons.messageCircle, t.music.comments, onOpenComments),
          ),
          (
            id: 'effects',
            width: btnW,
            eligible: barW >= 760,
            child: slot(DsIcons.audioWaveform, t.music.eqQuickTitle, onOpenEq),
          ),
          (
            id: 'lyricSettings',
            width: btnW,
            eligible: barW >= 860,
            child: slot(DsIcons.captions, t.music.lyricDisplay, onOpenLyricSettings),
          ),
          (
            id: 'rate',
            width: 56,
            eligible: barW >= 980,
            child: SizedBox(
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
                    child: Text(playerRateLabel(rate), maxLines: 1),
                  ),
                ),
              ),
            ),
          ),
          if (qualityMenuBuilder != null)
            (
              id: 'quality',
              width: 68,
              eligible: barW >= 1080,
              child: const SizedBox(
                width: 68,
                height: 32,
                child: FittedBox(fit: BoxFit.scaleDown, child: MusicQualityPill()),
              ),
            ),
        ];

        // Exact budget: fixed pieces + 2 base gaps, then each extra adds its
        // own width plus one gap. Lead keeps at least [leadMin] and absorbs
        // everything left through its single Expanded.
        var used = horizPad * 2 + leadMin + transportW + moreW + gap * 2;
        for (final c in candidates) {
          if (!c.eligible) continue;
          if (used + c.width + gap > barW) continue;
          used += c.width + gap;
          inlineIds.add(c.id);
          extras.add(c.child);
        }

        final qualityBuilder = qualityMenuBuilder;
        final trackBuilder = trackMenuBuilder;

        Widget moreMenu() => DsMenuAnchor(
          semanticLabel: t.common.more,
          align: DsAlign.end,
          items: [
            if (!inlineIds.contains('previous'))
              DsMenuItem(
                leading: const DsIcon(DsIcons.skipBack),
                label: Text(t.music.previous),
                onPressed: () => unawaited(onPrevious()),
              ),
            if (!inlineIds.contains('mode'))
              DsMenuItem(
                leading: DsIcon(musicPlayModeIcon(mode)),
                label: Text(musicPlayModeLabel(t, mode)),
                onPressed: onCycleMode,
              ),
            if (!inlineIds.contains('favourite'))
              DsMenuItem(
                leading: DsIcon(DsIcons.heart, color: loved ? colors.accent : null),
                label: Text(loved ? t.music.unfavourite : t.music.favourite),
                checked: loved,
                checkRole: DsMenuCheckRole.checkbox,
                onPressed: onToggleFavourite,
              ),
            if (!inlineIds.contains('queue'))
              DsMenuItem(
                leading: const DsIcon(DsIcons.listMusic),
                label: Text('${t.music.queueTitle} · $queueLength'),
                onPressed: () => _openQueuePanel(context),
              ),
            if (!inlineIds.contains('volume')) ...[
              DsMenuItem(
                leading: DsIcon(muted ? DsIcons.volumeX : DsIcons.volume2),
                label: Text(muted ? t.player.unmute : t.player.mute),
                onPressed: () => onSetMuted(!muted),
              ),
              DsMenuItem(
                leading: const DsIcon(DsIcons.volume),
                label: Text(t.player.volume),
                onPressed: () => _openVolumePanel(context),
              ),
            ],
            if (!inlineIds.contains('sleep'))
              DsMenuItem.submenu(
                leading: const DsIcon(DsIcons.timer),
                label: Text(sleepArmed ? '${t.music.sleepTimer} · $sleepLabel' : t.music.sleepTimer),
                submenu: sleepSubmenu(),
              ),
            if (canComments && !inlineIds.contains('comments'))
              DsMenuItem(
                leading: const DsIcon(DsIcons.messageCircle),
                label: Text(t.music.comments),
                onPressed: onOpenComments,
              ),
            if (!inlineIds.contains('effects'))
              DsMenuItem(
                leading: const DsIcon(DsIcons.audioWaveform),
                label: Text(t.music.eqQuickTitle),
                onPressed: onOpenEq,
              ),
            DsMenuItem(
              leading: const DsIcon(DsIcons.slidersVertical),
              label: Text(t.music.eqCenter),
              onPressed: onOpenEqCenter,
            ),
            if (!inlineIds.contains('lyricSettings'))
              DsMenuItem(
                leading: const DsIcon(DsIcons.captions),
                label: Text(t.music.lyricDisplay),
                onPressed: onOpenLyricSettings,
              ),
            if (!inlineIds.contains('rate'))
              DsMenuItem.submenu(
                leading: const DsIcon(DsIcons.gauge),
                label: Text('${t.music.playbackRate} · ${playerRateLabel(rate)}'),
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
            width: btnW,
            height: btnW,
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.common.more,
              onPressed: menu.toggle,
              icon: const DsIcon(DsIcons.ellipsisVertical),
            ),
          ),
        );

        final lead = DsPressable(
          semanticLabel: t.music.openPlayer,
          onPressed: onOpenPlayer,
          builder: (context, states, _) {
            final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
              child: Row(
                spacing: DsSpace.s8,
                children: [
                  MusicArtwork(track: track, side: kMusicDockArtSide, reserveSpace: true),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.body.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: lit ? colors.accentText : colors.text,
                          ),
                        ),
                        Text(
                          track.artist.isNotEmpty ? track.artist : musicTrackCredits(track) ?? t.music.nowPlaying,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: horizPad),
          child: Row(
            spacing: gap,
            children: [
              Expanded(child: lead),
              ...extras,
              Row(mainAxisSize: MainAxisSize.min, spacing: gap, children: transportChildren),
              moreMenu(),
            ],
          ),
        );
      },
    );
  }
}

/// The 10px mini bar progress band's pure inner seek view.
final class MiniProgressBand extends StatefulWidget {
  /// Creates the band. The outer box is 10px tall; the painted line is 2px.
  const MiniProgressBand({
    required this.position,
    required this.duration,
    required this.onSeek,
    this.activeColor,
    super.key,
  });

  final Duration position;
  final Duration duration;
  final Future<void> Function(Duration position) onSeek;
  final Color? activeColor;

  @override
  State<MiniProgressBand> createState() => _MiniProgressBandState();
}

final class _MiniProgressBandState extends State<MiniProgressBand> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final total = widget.duration.inMilliseconds;
    final maxMs = math.max<int>(0, total);
    final shownPosition = widget.position.inMilliseconds.clamp(0, maxMs);
    final progress = total <= 0 ? 0.0 : shownPosition / total;

    void seekTo(double share) =>
        unawaited(widget.onSeek(Duration(milliseconds: (share.clamp(0.0, 1.0) * maxMs).round())));
    int nudged(int ms) => ((progress * maxMs).round() + ms).clamp(0, maxMs);
    void nudge(int ms) => unawaited(widget.onSeek(Duration(milliseconds: nudged(ms))));
    String clock(int ms) => '${musicDurationText(Duration(milliseconds: ms))} / ${musicDurationText(widget.duration)}';

    return Semantics(
      label: t.player.progress,
      value: total <= 0 ? null : clock(shownPosition),
      onIncrease: total <= 0 ? null : () => nudge(1000),
      onDecrease: total <= 0 ? null : () => nudge(-1000),
      increasedValue: total <= 0 ? null : clock(nudged(1000)),
      decreasedValue: total <= 0 ? null : clock(nudged(-1000)),
      child: LayoutBuilder(
        builder: (context, constraints) => Focus(
          onKeyEvent: total <= 0
              ? null
              : (node, event) {
                  if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
                  final step = switch (event.logicalKey) {
                    LogicalKeyboardKey.arrowLeft => -1000,
                    LogicalKeyboardKey.arrowRight => 1000,
                    _ => null,
                  };
                  if (step == null) return KeyEventResult.ignored;
                  nudge(step);
                  return KeyEventResult.handled;
                },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: total <= 0 ? null : (details) => seekTo(details.localPosition.dx / constraints.maxWidth),
            onHorizontalDragUpdate: total <= 0
                ? null
                : (details) =>
                      setState(() => _drag = (details.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0)),
            onHorizontalDragEnd: total <= 0
                ? null
                : (details) {
                    final share = _drag;
                    setState(() => _drag = null);
                    if (share != null) seekTo(share);
                  },
            onHorizontalDragCancel: () => setState(() => _drag = null),
            child: Center(
              child: SizedBox(
                height: 2,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: colors.border),
                    FractionallySizedBox(
                      widthFactor: (_drag ?? progress).clamp(0.0, 1.0),
                      alignment: AlignmentDirectional.centerStart,
                      child: ColoredBox(color: widget.activeColor ?? colors.accent),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _SleepChoices extends StatelessWidget {
  const _SleepChoices({
    required this.remaining,
    required this.afterCurrent,
    required this.onSleepOff,
    required this.onSleepMinutes,
    required this.onSleepAfterCurrent,
    required this.onDone,
  });

  final Duration? remaining;
  final bool afterCurrent;
  final VoidCallback onSleepOff;
  final ValueChanged<int> onSleepMinutes;
  final VoidCallback onSleepAfterCurrent;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return DsListSection(
      children: [
        DsListRow(
          leading: const DsIcon(DsIcons.timerOff),
          title: Text(t.music.sleepOff),
          trailing: remaining == null && !afterCurrent ? const DsIcon(DsIcons.check) : null,
          onPressed: () {
            onSleepOff();
            onDone();
          },
        ),
        for (final minutes in kMusicSleepMinutes)
          DsListRow(
            leading: const DsIcon(DsIcons.timer),
            title: Text(t.music.sleepMinutes(count: minutes)),
            trailing: !afterCurrent && remaining != null && (remaining!.inMilliseconds / 60000).ceil() == minutes
                ? const DsIcon(DsIcons.check)
                : null,
            onPressed: () {
              onSleepMinutes(minutes);
              onDone();
            },
          ),
        DsListRow(
          leading: const DsIcon(DsIcons.music),
          title: Text(t.music.sleepAfterCurrent),
          trailing: afterCurrent ? const DsIcon(DsIcons.check) : null,
          onPressed: () {
            onSleepAfterCurrent();
            onDone();
          },
        ),
      ],
    );
  }
}

/// Round accent play/pause disc for the 50px mini bar row.
final class _MiniPlayDisc extends StatelessWidget {
  const _MiniPlayDisc({required this.playing, required this.busy, required this.onPressed});

  final bool playing;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final label = playing ? t.player.pause : t.player.play;
    return DsTooltip(
      excludeFromSemantics: true,
      message: label,
      child: DsPressable(
        semanticLabel: label,
        onPressed: onPressed,
        builder: (context, states, _) => AnimatedScale(
          scale: states.contains(WidgetState.pressed) ? 0.93 : 1,
          duration: PlMotion.of(context).move,
          curve: PlMotion.of(context).moveCurve,
          child: DsFocusRing(
            focused: states.contains(WidgetState.focused),
            borderRadius: BorderRadius.circular(999),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: states.contains(WidgetState.pressed)
                    ? colors.accentPress
                    : states.contains(WidgetState.hovered)
                    ? colors.accentHover
                    : colors.accent,
                shape: BoxShape.circle,
              ),
              child: SizedBox(
                width: kMusicDockPlaySide,
                height: kMusicDockPlaySide,
                child: Center(
                  child: busy
                      ? DsSpinner(style: DsSpinnerStyle(size: 16, color: colors.onAccent))
                      : SvgPicture.asset(
                          playing ? 'assets/icons/pause.svg' : 'assets/icons/play.svg',
                          width: 16,
                          height: 16,
                          colorFilter: ColorFilter.mode(colors.onAccent, BlendMode.srcIn),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pure volume flyout body shared by popover and bottom sheet: mute + slider +
/// optional output device list.
final class StageVolumeFlyout extends StatelessWidget {
  const StageVolumeFlyout({
    required this.volume,
    required this.muted,
    required this.onVolumeChanged,
    required this.onMutedChanged,
    this.devices = const [],
    this.onSelectDevice,
    super.key,
  });

  final double volume;
  final bool muted;
  final ValueChanged<double> onVolumeChanged;
  final ValueChanged<bool> onMutedChanged;
  final List<PlayerAudioDevice> devices;
  final Future<void> Function(String name)? onSelectDevice;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        Row(
          spacing: DsSpace.s8,
          children: [
            DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: muted ? t.player.unmute : t.player.mute,
              onPressed: () => onMutedChanged(!muted),
              icon: DsIcon(muted ? DsIcons.volumeX : DsIcons.volume2, size: 16),
            ),
            Expanded(
              child: DsSlider(
                value: muted ? 0 : volume,
                semanticLabel: t.player.volume,
                semanticFormatter: (value) => '${(value * 100).round()}%',
                onChanged: (value) {
                  onVolumeChanged(value);
                  if (muted && value > 0) onMutedChanged(false);
                },
              ),
            ),
            SizedBox(
              width: 32,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  '${((muted ? 0 : volume) * 100).round()}',
                  maxLines: 1,
                  style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
                ),
              ),
            ),
          ],
        ),
        if (devices.length > 1) ...[
          DsLine(color: colors.border),
          for (final device in devices)
            DsPressable(
              semanticLabel: device.description.isEmpty ? device.name : device.description,
              onPressed: switch (onSelectDevice) {
              final selectDevice? => () => unawaited(selectDevice(device.name)),
              null => null,
            },
              builder: (context, states, _) {
                final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s4),
                  decoration: DsBoxDecoration(
                    color: lit ? colors.hover : null,
                    borderRadius: BorderRadius.circular(theme.radii.control(6)),
                  ),
                  child: Row(
                    spacing: DsSpace.s8,
                    children: [
                      Expanded(
                        child: Text(
                          device.description.isEmpty ? device.name : device.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(
                            color: device.selected ? colors.accentText : colors.text,
                            fontWeight: device.selected ? FontWeight.w600 : null,
                          ),
                        ),
                      ),
                      if (device.selected) const DsIcon(DsIcons.check, size: 14),
                    ],
                  ),
                );
              },
            ),
        ],
      ],
    );
  }
}
