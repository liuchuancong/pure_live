import 'dart:async';
import 'dart:ui';

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:media_core/media_core.dart' show PlayerAudioDevice;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/library/music_library.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart';
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart';
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_eq_quick_sheet.dart';
import 'package:pure_live/modules/music/widgets/music_lyric_quick_settings.dart';
import 'package:pure_live/modules/music/widgets/music_quality_pill.dart';
import 'package:pure_live/modules/music/widgets/music_stage_panels.dart';
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_now_playing_bar.g.dart';

/// The speeds the bar's pill offers, the module's own list.
const List<double> kMusicRates = [0.5, 0.75, 1, 1.25, 1.5, 2];

/// The sleep timer's preset spans, the same list the player menu offers.
const List<int> kMusicSleepMinutes = [15, 30, 45, 60, 90];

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

/// The bar's own width thresholds. The sidebar takes its share of the window
/// first, so the window width says nothing about how much room the bar has.
/// The regular composition holds down to the width the dock keeps beside an
/// expanded sidebar on a small desk window — the seek line shortens before
/// it gives way to the phone strip.
const double _regularBarWidth = 600;

/// Below this the bar keeps play and next only: the previous button is the
/// first verb a phone's bar gives up.
const double _previousButtonWidth = 460;

/// Below this the narrow row's art takes the sleeve's own size and sits
/// closer to the name: a phone's bar leaves the song's name a few characters
/// between the art and the verbs.
const double _compactArtWidth = 400;

/// The list dock's height, and the height of the same bar over the player
/// stage: the dock reads as a strip of its own under list pages, with room
/// for a record you can know by and a seek line the hand can find.
const double _dockHeight = 72;
const double _dockStageHeight = 64;

/// The list dock's cover side — a sleeve, not a thumbnail.
const double kMusicDockArtSide = 48;

/// The regular bar's play disc: the one accent circle the eye lands on
/// first, the movement verbs reading as its satellites.
const double kMusicDockPlaySide = 44;

/// The list dock's middle group — the transport over its seek line — as a
/// share of the bar, held between a floor the verbs and a line the hand can
/// drag need and a ceiling that leaves a wide window's song block its room.
const double _dockMiddleShare = 0.3;
const double _dockMiddleMin = 184;
const double _dockMiddleMax = 560;

/// The bar width from which the dock's two flanks are equal — the transport
/// stands in the bar's exact middle — and from which the volume rides in
/// the middle group beside the movement verbs.
const double _centredDockWidth = 900;
const double _dockVolumeWidth = 760;

/// The bar under every music page while something plays — three groups that
/// keep their places: the song and its verbs at one end, the bare transport
/// in the window's exact middle, and the sound's own controls at the other.
/// The seek is the bar's own bottom line with its clocks at the two ends.
///
/// Every width reaches every control: wide windows draw the sound controls
/// inline, a tablet's bar folds the speed and the output into the overflow
/// menu beside the quick-effect sheet, and a phone keeps the song, the
/// transport, the queue and one menu that carries the rest. The volume's
/// home below the expanded width is the quick sheet's volume row — the one
/// sound panel every width opens from the bar's own waveform button.
final class MusicNowPlayingBar extends ConsumerStatefulWidget {
  /// The bar.
  const MusicNowPlayingBar({super.key, this.publishTray = true, this.onStage = false});

  final bool publishTray;

  /// Whether the bar sits over the blurred-cover player stage, where a soft
  /// frosted surface lets the cover's ambient tint bleed through cleanly.
  final bool onStage;

  @override
  ConsumerState<MusicNowPlayingBar> createState() => MusicNowPlayingBarState();
}

final class MusicNowPlayingBarState extends ConsumerState<MusicNowPlayingBar> {
  /// Sends the sound to [name] and re-reads the devices so the menu's mark
  /// follows the choice.
  Future<void> _selectAudioDevice(String name) async {
    await ref.read(musicPlayerProvider.notifier).selectAudioDevice(name);
    if (!mounted) return;
    ref.invalidate(musicAudioDevicesProvider);
  }

  /// Raises one stage panel — the queue, the comments, the recent list are
  /// three surfaces, not tabs under one roof. Each carries its own name in
  /// the host's header and the width its rows read well at: the queue's
  /// titles need room to breathe, the other two follow it.
  void _openPanel(BuildContext context, MusicPanelTab tab) {
    final t = context.t;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (context) => AppPanel(
          title: Text(tab.label(t)),
          scrollable: false,
          style: const DsPanelStyle(width: 440),
          child: SizedBox(
            height: (MediaQuery.sizeOf(context).height * 0.62).clamp(320.0, 620.0),
            child: switch (tab) {
              MusicPanelTab.queue => const MusicQueuePanelBody(),
              MusicPanelTab.comments => const MusicCommentsPanelBody(),
              MusicPanelTab.recent => const MusicRecentPanelBody(),
            },
          ),
        ),
      ),
    );
  }

  /// The lyric settings a listener reaches for while the song plays.
  void _openLyricSettings(BuildContext context) {
    final t = context.t;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (context) => AppPanel(title: Text(t.music.lyricDisplay), child: const MusicLyricQuickSettings()),
      ),
    );
  }

  /// The quick effects panel: the bypass, the presets, the two strengths and
  /// the speed — the full centre stays a link at its foot.
  void _openEqQuickSheet(BuildContext context) {
    final t = context.t;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (context) => AppPanel(
          title: Text(t.music.eqQuickTitle),
          child: const SingleChildScrollView(child: MusicEqQuickSheet()),
        ),
      ),
    );
  }

  /// The sleep timer's own menu — reachable from the chip that says it is
  /// armed, not only from the player's overflow list.
  void _openSleepMenu(BuildContext context) {
    final t = context.t;
    final controller = ref.read(musicPlayerProvider.notifier);
    final (remaining, afterCurrent) = (
      ref.read(musicPlayerProvider).sleepTimerRemaining,
      ref.read(musicPlayerProvider).pauseAfterCurrentTrack,
    );
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (context) => AppPanel(
          title: Text(t.music.sleepTimer),
          child: DsListSection(
            children: [
              DsListRow(
                leading: const DsIcon(DsIcons.timerOff),
                title: Text(t.music.sleepOff),
                trailing: remaining == null && !afterCurrent ? const DsIcon(DsIcons.check) : null,
                onPressed: () {
                  controller
                    ..setSleepTimer(null)
                    ..setPauseAfterCurrentTrack(enabled: false);
                  Navigator.of(context).pop();
                },
              ),
              for (final minutes in kMusicSleepMinutes)
                DsListRow(
                  leading: const DsIcon(DsIcons.timer),
                  title: Text(t.music.sleepMinutes(count: minutes)),
                  // The remaining time is a live countdown: by the time the
                  // sheet opens, a 15-minute pick has almost always ticked to
                  // 14:59, and a whole-minutes compare would check nothing.
                  // Rounding up names the row the viewer actually chose.
                  trailing: !afterCurrent && remaining != null && (remaining.inMilliseconds / 60000).ceil() == minutes
                      ? const DsIcon(DsIcons.check)
                      : null,
                  onPressed: () {
                    controller.setSleepTimer(Duration(minutes: minutes));
                    Navigator.of(context).pop();
                  },
                ),
              DsListRow(
                leading: const DsIcon(DsIcons.music),
                title: Text(t.music.sleepAfterCurrent),
                trailing: afterCurrent ? const DsIcon(DsIcons.check) : null,
                onPressed: () {
                  controller.setPauseAfterCurrentTrack(enabled: !afterCurrent);
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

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

  bool get _onPlayerPage => GoRouter.of(context).routerDelegate.currentConfiguration.uri.path == RouteNames.musicPlayer;

  Future<void> _executeTray(TrayPlaybackAction action) async {
    final controller = ref.read(musicPlayerProvider.notifier);
    switch (action) {
      case TrayPlaybackAction.show:
        await ref.read(appWindowContextProvider).host.show();
        if (mounted && !_onPlayerPage) GoRouter.of(context).go(RouteNames.musicPlayer);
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
        // The player can be the router's only entry (the tray's own `show`
        // puts it there); popping then throws, so the walk-out lands on the
        // app's home module instead.
        if (_onPlayerPage) {
          if (GoRouter.of(context).canPop()) {
            GoRouter.of(context).pop();
          } else {
            GoRouter.of(context).go(RouteNames.popular);
          }
        }
        // Closing stops the sound, it does not destroy the queue: the queue
        // is user data (dragged into order, savable as a playlist) and the
        // in-app clear asks first — “关闭播放器” nowhere promises an
        // emptied queue. A pause keeps the restore point for the next run.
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
      // Clear outside the provider notification, then open the same sheet as
      // the visible queue button. A second bar cannot consume it twice.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || ref.read(musicQueueOpenRequestProvider) != next) return;
        ref.read(musicQueueOpenRequestProvider.notifier).consume(next);
        _openPanel(context, MusicPanelTab.queue);
      });
    });
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final state = ref.watch(
      musicPlayerProvider.select(
        (state) => (
          track: state.track,
          playing: state.playing,
          loading: state.loading,
          mode: state.mode,
          volume: state.volume,
          muted: state.muted,
          rate: state.rate,
          queueLength: state.queueLength,
          sleepRemaining: state.sleepTimerRemaining,
          pauseAfterCurrent: state.pauseAfterCurrentTrack,
        ),
      ),
    );
    final controller = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favouriteController = ref.read(musicFavouritesProvider.notifier);
    // A failed song must say so before it skips away — the bar is the one
    // strip alive under every page of the module.
    listenPlaybackErrors(context, ref);
    final track = state.track;
    if (track == null) return const SizedBox.shrink();
    final loved = favourites.contains(track);
    final playback = ref.watch(musicPlaybackSettingsProvider);

    Widget favouriteButton() => DsTooltip(
      excludeFromSemantics: true,
      // A bare glyph reads as noise until a hover names it — the queue
      // panel's tool row's rule; the tooltip speaks the label's words.
      message: loved ? t.music.unfavourite : t.music.favourite,
      child: DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: loved ? t.music.unfavourite : t.music.favourite,
        onPressed: () => unawaited(favouriteController.toggle(track)),
        icon: DsIcon(DsIcons.heart, color: loved ? colors.accent : null),
      ),
    );
    // The song's comments, where its platform has them.
    Widget commentsButton() => DsTooltip(
      excludeFromSemantics: true,
      message: t.music.comments,
      child: DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: t.music.comments,
        onPressed: () => _openPanel(context, MusicPanelTab.comments),
        icon: const DsIcon(DsIcons.messageCircle),
      ),
    );
    // The quick effects sheet first, the full centre one link deeper —
    // tuning "a little less bass" is a five-second errand, not a page push.
    // The name says what opens: the quick sheet, not the centre — the
    // overflow menu's own 音效中心 entry goes to that deeper page.
    Widget effectsButton() => DsTooltip(
      excludeFromSemantics: true,
      message: t.music.eqQuickTitle,
      child: DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: t.music.eqQuickTitle,
        onPressed: () => _openEqQuickSheet(context),
        icon: const DsIcon(DsIcons.audioWaveform),
      ),
    );
    // The queue's door, with its length beside the glyph.
    Widget queueButton() => DsButton(
      variant: DsButtonVariant.ghost,
      size: DsSize.sm,
      semanticLabel: t.music.queueTitle,
      onPressed: () => _openPanel(context, MusicPanelTab.queue),
      leading: const DsIcon(DsIcons.listMusic),
      child: Text('${state.queueLength}', style: theme.typography.caption),
    );
    // The volume's one seat: a popover that carries the slider, the mute
    // toggle and — where the engine sees more than one output — the device
    // list. Every sound choice lives one press from the same button.
    Widget volumeButton() => DsPopover(
      align: DsAlign.end,
      semanticLabel: t.player.volume,
      style: const DsPopoverStyle(width: 232),
      contentBuilder: (context) => _VolumeFlyout(selectDevice: _selectAudioDevice),
      builder: (context, popover, _) => DsTooltip(
        excludeFromSemantics: true,
        message: t.player.volume,
        child: DsButton.icon(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          semanticLabel: t.player.volume,
          onPressed: popover.toggle,
          icon: DsIcon(state.muted ? DsIcons.volumeX : DsIcons.volume2),
        ),
      ),
    );
    // The sleep timer as the chip it shows as while armed — the chip is the
    // button, so reading the countdown and changing it are one press apart.
    Widget sleepChip() => _SleepChip(onTap: () => _openSleepMenu(context));
    // The quality menu's items, drawn by the pill on wide bars and this
    // overflow's submenu on narrow ones from the one shared builder
    // ([musicQualityMenuItems]) — the same steps with the same marks.
    List<Widget> qualityMenuItems() => musicQualityMenuItems(context, ref);
    // The sleep submenu's items, shared by the overflow menu — the same
    // spans, the same marks the chip's own sheet draws.
    List<Widget> sleepMenuItems() => [
      DsMenuItem(
        label: Text(t.music.sleepOff),
        checked: state.sleepRemaining == null && !state.pauseAfterCurrent,
        onPressed: () {
          controller
            ..setSleepTimer(null)
            ..setPauseAfterCurrentTrack(enabled: false);
        },
      ),
      for (final minutes in kMusicSleepMinutes)
        DsMenuItem(
          label: Text(t.music.sleepMinutes(count: minutes)),
          // The chip sheet's ceil rule: a countdown that has ticked past the
          // whole minute still names the row the viewer chose.
          checked:
              !state.pauseAfterCurrent &&
              state.sleepRemaining != null &&
              (state.sleepRemaining!.inMilliseconds / 60000).ceil() == minutes,
          onPressed: () => controller.setSleepTimer(Duration(minutes: minutes)),
        ),
      DsMenuItem(
        label: Text(t.music.sleepAfterCurrent),
        checked: state.pauseAfterCurrent,
        onPressed: () => controller.setPauseAfterCurrentTrack(enabled: !state.pauseAfterCurrent),
      ),
    ];

    // The song: cover, name and credit, and the song's own verbs beside them
    // — one line, the way the mainstream players read. No capsule box around
    // the line: the bar reads as one surface, and the name itself carries the
    // affordance — it turns the accent under the pointer's hand. One
    // pressable over the cover and the line opens the player page; the verbs
    // sit outside it so a stray press never toggles a favourite on the way
    // to the stage. An armed sleep timer rides here, next to the song it
    // will hush, in every width. A phone's bar keeps the line alone.
    final credits = musicTrackCredits(track) ?? t.music.nowPlaying;
    final artist = track.artist.isNotEmpty ? track.artist : credits;
    Widget lead({required bool compact, bool tight = false}) => Row(
      spacing: DsSpace.s4,
      children: [
        Expanded(
          child: DsPressable(
            semanticLabel: t.music.openPlayer,
            onPressed: () => unawaited(context.push(RouteNames.musicPlayer)),
            builder: (context, states, _) {
              final lit =
                  states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.focused) ||
                  states.contains(WidgetState.pressed);
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6, vertical: DsSpace.s4),
                child: Row(
                  spacing: tight ? DsSpace.s8 : DsSpace.s12,
                  children: [
                    // The art draws only when a picture exists (a local
                    // file's is read on demand), and a song without one has
                    // no gap to keep either: its name starts at the edge, not
                    // a tile's width of nothing in.
                    if (track.coverUri != null || track.isLocal)
                      MusicArtwork(track: track, size: tight ? DsSize.sm : DsSize.md),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: DsSpace.s3,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.body.copyWith(
                              fontWeight: FontWeight.w600,
                              color: lit ? colors.accentText : colors.text,
                            ),
                          ),
                          Text(
                            artist,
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
          ),
        ),
        // The song's own verb: the heart. The comments live in the overflow
        // menu — the bar carries transport and sound, not every surface's
        // door — and the sleep chip sits here only while it is armed.
        if (!compact) ...[favouriteButton(), Flexible(child: sleepChip())],
      ],
    );

    // The bare transport: the mode and the movement verbs, nothing else.
    // Volume and the output picker live at the sound end of the bar, where a
    // reader looks for them — inside the middle group they shoved the play
    // pill off-centre.
    Widget transport({required bool regular, required bool withPrevious}) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s8,
      children: [
        // A phone's bar leaves the mode step to its 更多: the mode is the
        // first verb the narrow bar gives up. Each glyph gets a hover name
        // like the rest of the bar's icon-only buttons.
        if (regular)
          DsTooltip(
            excludeFromSemantics: true,
            message: musicPlayModeLabel(t, state.mode),
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: musicPlayModeLabel(t, state.mode),
              onPressed: controller.cycleMode,
              icon: DsIcon(musicPlayModeIcon(state.mode)),
            ),
          ),
        if (withPrevious)
          DsTooltip(
            excludeFromSemantics: true,
            message: t.music.previous,
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.music.previous,
              onPressed: () => unawaited(controller.previous()),
              icon: const DsIcon(DsIcons.skipBack),
            ),
          ),
        _PlayPill(
          playing: state.playing,
          busy: state.loading,
          compact: !regular,
          onPressed: () => unawaited(controller.toggle()),
        ),
        DsTooltip(
          excludeFromSemantics: true,
          message: t.music.next,
          child: DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: t.music.next,
            onPressed: () => unawaited(controller.next()),
            icon: const DsIcon(DsIcons.skipForward),
          ),
        ),
      ],
    );

    // A narrow bar folds the verbs the wide bar draws inline behind one menu
    // — the speed, the quality, the sleep timer, the comments — so nothing a
    // wide window can do goes unreachable on a tablet split or a phone.
    Widget moreButton({
      required bool rateShown,
      required bool qualityShown,
      required bool sleepShown,
      required bool withPrevious,
    }) => DsMenuAnchor(
      semanticLabel: t.common.more,
      align: DsAlign.end,
      items: [
        // The bar gives the previous button up below its own width floor;
        // this menu is the stand-in its contract promises — no width leaves
        // a verb unreachable, and previous is a transport verb, not a sound
        // setting, so it rides beside the mode switch.
        if (!withPrevious)
          DsMenuItem(
            leading: const DsIcon(DsIcons.skipBack),
            label: Text(t.music.previous),
            onPressed: () => unawaited(controller.previous()),
          ),
        if (qualityShown)
          DsMenuItem.submenu(
            leading: const DsIcon(DsIcons.audioWaveform),
            label: Text(t.music.quality),
            submenu: qualityMenuItems(),
          ),
        if (rateShown)
          DsMenuItem.submenu(
            leading: const DsIcon(DsIcons.gauge),
            label: Text('${t.music.playbackRate} · ${playerRateLabel(state.rate)}'),
            submenu: [
              for (final rate in kMusicRates)
                DsMenuItem(
                  label: Text(playerRateLabel(rate)),
                  checked: (state.rate - rate).abs() < 0.001,
                  onPressed: () => unawaited(controller.setRate(rate)),
                ),
              const DsMenuDivider(),
              DsMenuItem(
                label: Text(t.music.preservesPitch),
                checked: playback.preservesPitch,
                checkRole: DsMenuCheckRole.checkbox,
                onPressed: () => unawaited(
                  ref.read(musicPlaybackSettingsProvider.notifier).setPreservesPitch(value: !playback.preservesPitch),
                ),
              ),
            ],
          ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.audioWaveform),
          label: Text(t.music.eqQuickTitle),
          onPressed: () => _openEqQuickSheet(context),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.slidersVertical),
          label: Text(t.music.eqCenter),
          onPressed: () => unawaited(context.push(RouteNames.musicEffects)),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.captions),
          label: Text(t.music.lyricDisplay),
          onPressed: () => _openLyricSettings(context),
        ),
        // The comments' door rides the overflow where the bar's own row has
        // no seat for it — a phone's or a tablet's strip — and stays out of
        // the menu where the row already shows it beside the song.
        if (!track.isLocal)
          DsMenuItem(
            leading: const DsIcon(DsIcons.messageCircle),
            label: Text(t.music.comments),
            onPressed: () => _openPanel(context, MusicPanelTab.comments),
          ),
        DsMenuItem(
          leading: DsIcon(musicPlayModeIcon(state.mode)),
          label: Text(musicPlayModeLabel(t, state.mode)),
          onPressed: controller.cycleMode,
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.volume),
          label: Text(state.muted ? t.player.unmute : t.player.mute),
          onPressed: () => unawaited(controller.setMuted(muted: !state.muted)),
        ),
        if (sleepShown)
          DsMenuItem.submenu(
            leading: const DsIcon(DsIcons.timer),
            label: Text(
              state.pauseAfterCurrent
                  ? '${t.music.sleepTimer} · ${t.music.sleepAfterCurrent}'
                  : state.sleepRemaining == null
                  ? t.music.sleepTimer
                  : '${t.music.sleepTimer} · ${t.music.sleepRemaining(value: musicDurationText(state.sleepRemaining!))}',
            ),
            submenu: sleepMenuItems(),
          ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.heart),
          label: Text(loved ? t.music.unfavourite : t.music.favourite),
          onPressed: () => unawaited(favouriteController.toggle(track)),
        ),
      ],
      builder: (context, menu, _) => DsTooltip(
        excludeFromSemantics: true,
        message: t.common.more,
        child: DsButton.icon(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          semanticLabel: t.common.more,
          onPressed: menu.toggle,
          icon: const DsIcon(DsIcons.ellipsisVertical),
        ),
      ),
    );

    // The dock's song block, the reference's own composition: the cover
    // beside one column — the name and its credit on one line, the song's
    // verbs (the heart, the comments' door, the overflow that carries the
    // speed and the sleep timer) on the line under it. One press on the
    // cover or the name opens the stage; the verbs sit outside it so a
    // stray press never toggles a favourite on the way there.
    Widget leadQQ() => Row(
      spacing: DsSpace.s12,
      children: [
        // The cover's seat only while there is a cover: a song the platform
        // gave no picture has no empty pressable and no gap before its name.
        if (track.coverUri != null || track.isLocal)
          DsPressable(
            semanticLabel: t.music.openPlayer,
            onPressed: () => unawaited(context.push(RouteNames.musicPlayer)),
            builder: (context, states, _) => MusicArtwork(track: track, side: kMusicDockArtSide),
          ),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s3,
            children: [
              DsPressable(
                semanticLabel: t.music.openPlayer,
                onPressed: () => unawaited(context.push(RouteNames.musicPlayer)),
                builder: (context, states, _) => Text(
                  '${track.title} - $artist',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Row(
                spacing: DsSpace.s3,
                children: [
                  favouriteButton(),
                  if (!track.isLocal) commentsButton(),
                  moreButton(rateShown: true, qualityShown: false, sleepShown: true, withPrevious: true),
                  Flexible(child: sleepChip()),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    // The lyrics' own door, the reference's 词 seat at the bar's right end:
    // one press opens the stage, where the words already are.
    Widget lyricButton() => DsTooltip(
      excludeFromSemantics: true,
      message: t.music.openPlayer,
      child: DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: t.music.openPlayer,
        onPressed: () => unawaited(context.push(RouteNames.musicPlayer)),
        icon: DsIcon(DsIcons.captions, color: colors.accent),
      ),
    );

    // The sound end, one quiet row: the quality, the quick effects sheet,
    // the volume's popover, the queue's door and the overflow that carries
    // the rest — the speed, the lyric display, the sleep timer, the mode's
    // narrow fallback, the comments. A fixed row, never a Wrap: a right
    // group that grows a second row mid-drag reads as the bar breaking.
    Widget soundEnd({required bool withPrevious}) {
      final children = <Widget>[
        const MusicQualityPill(),
        effectsButton(),
        volumeButton(),
        queueButton(),
        moreButton(rateShown: true, qualityShown: false, sleepShown: true, withPrevious: withPrevious),
      ];
      return Row(mainAxisSize: MainAxisSize.min, spacing: DsSpace.s4, children: children);
    }

    // The list dock's right group, the reference's own: the quality pill,
    // the effects' sheet, the 词 door and the queue — the volume rides in
    // the middle group and the overflow sits under the song's name.
    Widget soundEndQQ() => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s4,
      children: [const MusicQualityPill(), effectsButton(), lyricButton(), queueButton()],
    );

    final dock = DecoratedBox(
      // The bar is the module's bottom strip, docked flush like every other
      // player dock in the app: translucent frosted glass when sitting over
      // the player stage's blurred cover, opaque surface under list pages.
      decoration: BoxDecoration(
        color: widget.onStage ? colors.surface.withValues(alpha: 0.70) : colors.surface,
        border: Border(top: BorderSide(color: widget.onStage ? colors.border.withValues(alpha: 0.35) : colors.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final regular = width >= _regularBarWidth;
          final withPrevious = width >= _previousButtonWidth;
          // The list dock's middle group — the verbs over their seek line —
          // takes its share of the bar, held between a floor the verbs and a
          // line the hand can drag need and a ceiling that leaves a wide
          // window's song block its room.
          final middle = (width * _dockMiddleShare).clamp(_dockMiddleMin, _dockMiddleMax);
          // Three groups on one line — the song, the transport, the sound's
          // controls — between two equal sides, so the transport stands in
          // the window's middle whatever the song's name or the tools take.
          // The seek is the bar's own bottom edge: a draggable hairline under
          // list pages, the clocks' own line on the stage.
          final stageLeft = Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s6,
            // The sleep chip bends, the verbs don't: a timer running on a
            // phone leaves the group room to give without pushing the row
            // past its edge.
            children: [
              favouriteButton(),
              if (!track.isLocal) commentsButton(),
              Flexible(child: sleepChip()),
            ],
          );
          final row = regular
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: widget.onStage ? _dockStageHeight : _dockHeight),
                    child: widget.onStage
                        ? Row(
                            spacing: DsSpace.s16,
                            children: [
                              Expanded(
                                child: Align(alignment: AlignmentDirectional.centerStart, child: stageLeft),
                              ),
                              transport(regular: true, withPrevious: withPrevious),
                              Expanded(
                                child: Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: soundEnd(withPrevious: withPrevious),
                                ),
                              ),
                            ],
                          )
                        : // The list dock, the reference's own composition: the
                          // song's block on the left, the movement verbs with
                          // the volume in the middle and the seek's clocked
                          // line riding right under them, the sound's doors
                          // at the right end. On a wide bar two equal flanks
                          // keep the middle centred whatever the song's name
                          // takes; on a narrower one — the dock beside an
                          // expanded sidebar — the sound end takes only its own
                          // width and the song block the rest, so the seek
                          // line keeps a hand's length instead of the row
                          // running past its edge.
                          //
                          // The middle group has a width of its own: an
                          // un-flexed child of a row has no width to hand a
                          // flexing seek, and asking the group for its own
                          // measure reaches a LayoutBuilder inside the slider.
                          // So the bar sizes the group itself and the seek
                          // stretches under the verbs.
                          Row(
                            spacing: DsSpace.s16,
                            children: [
                              Expanded(child: leadQQ()),
                              SizedBox(
                                width: middle,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: DsSpace.s3,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Center(
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        spacing: DsSpace.s8,
                                        children: [
                                          transport(regular: true, withPrevious: withPrevious),
                                          if (width >= _dockVolumeWidth) volumeButton(),
                                        ],
                                      ),
                                    ),
                                    const _DockSeekLine(),
                                  ],
                                ),
                              ),
                              if (width >= _centredDockWidth)
                                Expanded(
                                  child: Align(alignment: AlignmentDirectional.centerEnd, child: soundEndQQ()),
                                )
                              else
                                soundEndQQ(),
                            ],
                          ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, 0, DsSpace.s8, 0),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 60),
                    child: Row(
                      spacing: DsSpace.s8,
                      children: [
                        // On the player stage the cover and the name are
                        // already the stage's own; the bar keeps the verbs
                        // instead of drawing the song twice.
                        Expanded(
                          child: widget.onStage
                              ? Align(alignment: AlignmentDirectional.centerStart, child: stageLeft)
                              : lead(compact: true, tight: width < _compactArtWidth),
                        ),
                        transport(regular: false, withPrevious: withPrevious),
                        queueButton(),
                        moreButton(rateShown: true, qualityShown: true, sleepShown: true, withPrevious: withPrevious),
                      ],
                    ),
                  ),
                );
          // The surface paints to the screen's physical edge; the dock's
          // contents keep clear of the system's gesture band — the padding
          // inside the glass so the bar itself still reaches the bottom.
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // A phone's bar keeps the hairline at its top edge — the only
                // seek the narrow strip fits. The list dock's seek is the
                // clocked line under the verbs; the stage keeps its on-video
                // line with the clocks at the ends.
                if (!regular) const _BarProgress(),
                if (regular && widget.onStage)
                  const Padding(
                    padding: EdgeInsets.only(top: DsSpace.s6),
                    child: _BarSeek(onStage: true),
                  ),
                row,
              ],
            ),
          );
        },
      ),
    );
    if (!widget.onStage) return dock;
    final frost = LiveGlassLevel.subtle.blurSigma;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: frost, sigmaY: frost),
        child: dock,
      ),
    );
  }
}

/// The transport's anchor: the wide accent pill the music docks carry, so the
/// eye lands on it first and the movement verbs read as its satellites.
final class _PlayPill extends StatelessWidget {
  const _PlayPill({required this.playing, required this.busy, required this.compact, required this.onPressed});

  final bool playing;

  /// The open is in flight, or the engine has stalled on its buffer — the
  /// controller re-arms `loading` for both. The glyph gives way to a
  /// spinner, the B 站音乐 bar's own rule; the circle keeps its side, so
  /// the transport does not shift under the tap.
  final bool busy;

  /// A phone's bar draws it shorter, for the narrower strip.
  final bool compact;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    // A true circle, the transport button every mainstream player draws: the
    // old pill's stadium shape read as a squashed box, and its stroke pause
    // glyph read as two stray rings. The app's own play/pause marks — the
    // ones the small window wears — are drawn for exactly this button.
    final side = compact ? 36.0 : kMusicDockPlaySide;
    final label = playing ? t.player.pause : t.player.play;
    return DsTooltip(
      excludeFromSemantics: true,
      message: label,
      child: DsPressable(
        semanticLabel: label,
        onPressed: onPressed,
        builder: (context, states, _) => AnimatedScale(
          scale: states.contains(WidgetState.pressed) ? 0.93 : 1.0,
          duration: PlMotion.of(context).move,
          curve: PlMotion.of(context).moveCurve,
          child: DsFocusRing(
            // The transport's keyboard/D-pad focus shows as a ring, the stage
            // artwork toggle's same circular rule.
            focused: states.contains(WidgetState.focused),
            borderRadius: BorderRadius.circular(side / 2),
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
                width: side,
                height: side,
                child: Center(
                  // The mark's own box: a stalled open spins in its place,
                  // and the circle never resizes around it.
                  child: busy
                      ? DsSpinner(style: DsSpinnerStyle(size: 18, color: colors.onAccent))
                      : SvgPicture.asset(
                          playing ? 'assets/icons/pause.svg' : 'assets/icons/play.svg',
                          width: 18,
                          height: 18,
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

/// The sleep timer, said once and pressed once: while it is armed the
/// remaining time sits under the song's name — the bar is the one strip
/// alive under every music page — and pressing it opens the same menu the
/// overflow carries. Armed to stop after the song, it names that instead of
/// counting.
final class _SleepChip extends ConsumerWidget {
  const _SleepChip({this.onTap});

  /// Opens the timer's menu; null keeps the chip display-only (the bar's
  /// caller always hands a verb, the player page's own lead included).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final (remaining, afterCurrent) = ref.watch(
      musicPlayerProvider.select((state) => (state.sleepTimerRemaining, state.pauseAfterCurrentTrack)),
    );
    final label = afterCurrent
        ? t.music.sleepAfterCurrent
        : remaining == null
        ? null
        : t.music.sleepRemaining(value: musicDurationText(remaining));
    if (label == null) return const SizedBox.shrink();
    final chip = DecoratedBox(
      decoration: DsBoxDecoration(color: colors.control, borderRadius: BorderRadius.circular(theme.radii.control(20))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6, vertical: DsSpace.s3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s3,
          children: [
            DsIcon(DsIcons.timer, size: 12, color: colors.textMuted),
            // Ellipsis, not a rigid width: the remaining time rides beside the
            // verbs in the bar's narrow left group, and a long word there must
            // give way instead of pushing the row past its edge.
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return chip;
    return DsPressable(
      onPressed: onTap,
      semanticLabel: '${t.music.sleepTimer} · $label',
      builder: (context, states, _) => DsFocusRing(
        focused: states.contains(WidgetState.focused),
        borderRadius: BorderRadius.circular(theme.radii.control(20)),
        child: DecoratedBox(
          decoration: DsBoxDecoration(
            color: states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed) ? colors.hover : null,
            borderRadius: BorderRadius.circular(theme.radii.control(20)),
          ),
          child: chip,
        ),
      ),
    );
  }
}

/// The bar's seek: its own bottom line, the elapsed and the total at the two
/// ends, aligned with the song and the tools above. A drag previews where it
/// stands — the clock under the pointer's hand — and the song jumps when the
/// drag ends, not on every pixel of it.
final class _BarSeek extends ConsumerStatefulWidget {
  /// Whether the seek sits on the player stage: there it draws in the
  /// players' on-video white, the line every stage shares; a dock under
  /// list pages keeps the theme's own accent.
  const _BarSeek({this.onStage = false});

  /// Whether the seek sits on the player stage.
  final bool onStage;

  @override
  ConsumerState<_BarSeek> createState() => _BarSeekState();
}

final class _BarSeekState extends ConsumerState<_BarSeek> {
  /// Where a live drag stands, as a share of the song; null when none is.
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final controller = ref.read(musicPlayerProvider.notifier);
    final (position, duration) = ref.watch(musicPlayerProvider.select((state) => (state.position, state.duration)));
    final total = duration.inMilliseconds;
    final shownPosition = position.inMilliseconds.clamp(0, total < 0 ? 0 : total);
    final progress = total <= 0 ? 0.0 : shownPosition / total;
    final shown = _drag ?? progress;
    final clockStyle = theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted));
    return Padding(
      padding: const EdgeInsets.fromLTRB(DsSpace.s16, 0, DsSpace.s16, DsSpace.s8),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44),
            child: Text(
              musicDurationText(Duration(milliseconds: (shown * total).round())),
              maxLines: 1,
              style: clockStyle,
            ),
          ),
          Expanded(
            child: DsSlider(
              value: shown,
              semanticLabel: t.player.progress,
              // Spoken as a clock position like the neighbours' text is —
              // the raw 0..1 default means nothing against a timeline.
              semanticFormatter: (value) => musicDurationText(Duration(milliseconds: (value * total).round())),
              // The stage's line is the players' on-video white — the same
              // track, fill and thumb the season bar and the small windows
              // draw — so one stage wears one line.
              style: widget.onStage
                  ? const DsSliderStyle(
                      height: 24,
                      trackHeight: 4,
                      trackColor: OnVideoColors.track,
                      fillColor: OnVideoColors.foreground,
                      thumbColor: OnVideoColors.foreground,
                      thumbSize: 12,
                    )
                  : null,
              onChanged: total <= 0 ? null : (value) => setState(() => _drag = value),
              onChangeEnd: total <= 0
                  ? null
                  : (value) {
                      setState(() => _drag = null);
                      unawaited(controller.seek(Duration(milliseconds: (value * total).round())));
                    },
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44),
            child: Text(
              total <= 0 ? '' : musicDurationText(duration),
              maxLines: 1,
              textAlign: TextAlign.end,
              style: clockStyle,
            ),
          ),
        ],
      ),
    );
  }
}

/// The list dock's seek, the reference's own composition: the two clocks
/// hugging a thin line's ends, the whole thing riding directly under the
/// movement verbs. Two pixels of track, an eight-point thumb — quieter than
/// the stage's line, because the bar's song and verbs share its row.
final class _DockSeekLine extends ConsumerStatefulWidget {
  const _DockSeekLine();

  @override
  ConsumerState<_DockSeekLine> createState() => _DockSeekLineState();
}

final class _DockSeekLineState extends ConsumerState<_DockSeekLine> {
  /// Where a live drag stands, as a share of the song; null hands the line
  /// back to the engine.
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final controller = ref.read(musicPlayerProvider.notifier);
    final (position, duration) = ref.watch(musicPlayerProvider.select((state) => (state.position, state.duration)));
    final total = duration.inMilliseconds;
    final shownPosition = position.inMilliseconds.clamp(0, total < 0 ? 0 : total);
    final progress = total <= 0 ? 0.0 : shownPosition / total;
    final shown = _drag ?? progress;
    final clockStyle = theme.typography.numeric(
      theme.typography.caption.copyWith(color: colors.textMuted, fontSize: 11),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpace.s4),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 36),
            child: Text(
              musicDurationText(Duration(milliseconds: (shown * total).round())),
              maxLines: 1,
              style: clockStyle,
            ),
          ),
          Expanded(
            child: DsSlider(
              value: shown,
              semanticLabel: t.player.progress,
              semanticFormatter: (value) => musicDurationText(Duration(milliseconds: (value * total).round())),
              style: const DsSliderStyle(height: 20, trackHeight: 2, thumbSize: 8),
              onChanged: total <= 0 ? null : (value) => setState(() => _drag = value),
              onChangeEnd: total <= 0
                  ? null
                  : (value) {
                      setState(() => _drag = null);
                      unawaited(controller.seek(Duration(milliseconds: (value * total).round())));
                    },
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 36),
            child: Text(
              total <= 0 ? '' : musicDurationText(duration),
              maxLines: 1,
              textAlign: TextAlign.end,
              style: clockStyle,
            ),
          ),
        ],
      ),
    );
  }
}

/// The hairline of a phone's bar: the position tick's own strip, isolated so
/// a tick redraws these three pixels, not the bar around them. The strip
/// carries its own gesture layer — tap to jump, drag to scrub — twenty
/// pixels tall, so the seek is reachable without the dead band a full tap
/// target used to stack above the song.
final class _BarProgress extends ConsumerStatefulWidget {
  const _BarProgress();

  @override
  ConsumerState<_BarProgress> createState() => _BarProgressState();
}

final class _BarProgressState extends ConsumerState<_BarProgress> {
  /// The dragged share while a scrub lasts; null hands the line back to the
  /// engine. A drag previews only — each update seeking would fire a seek a
  /// frame, and a stream re-buffers for every one of them.
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final controller = ref.read(musicPlayerProvider.notifier);
    final state = ref.watch(
      musicPlayerProvider.select((state) => (position: state.position, duration: state.duration)),
    );
    final total = state.duration.inMilliseconds;
    final shownPosition = state.position.inMilliseconds.clamp(0, total < 0 ? 0 : total);
    final progress = total <= 0 ? 0.0 : shownPosition / total;
    void seekTo(double share) =>
        unawaited(controller.seek(Duration(milliseconds: (share.clamp(0.0, 1.0) * total).round())));
    // A keyboard/D-pad nudge, the same second the reader's increase and
    // decrease speak.
    int nudged(int milliseconds) => ((progress * total).round() + milliseconds).clamp(0, total);
    void nudge(int milliseconds) => unawaited(controller.seek(Duration(milliseconds: nudged(milliseconds))));
    // The reader's value: where the line stands over the track's length.
    String clock(int milliseconds) =>
        '${musicDurationText(Duration(milliseconds: milliseconds))} / '
        '${musicDurationText(state.duration)}';
    return Semantics(
      // The hairline is the mini bar's only seek: a reader walks it as an
      // adjustable, a nudge a second either way. The value names where the
      // line stands, the seek bar's own reader value.
      label: t.player.progress,
      value: total <= 0 ? null : clock(shownPosition),
      onIncrease: total <= 0 ? null : () => nudge(1000),
      onDecrease: total <= 0 ? null : () => nudge(-1000),
      // What the two actions reach — an adjustable that names a value and
      // an adjust action names the action's result too, or the framework
      // refuses the node on every frame the value moved.
      increasedValue: total <= 0 ? null : clock(nudged(1000)),
      decreasedValue: total <= 0 ? null : clock(nudged(-1000)),
      child: LayoutBuilder(
        builder: (context, constraints) => Focus(
          // Narrow bars and 1080p TV boxes read as the same width class, so
          // the strip is the only seek there — it must take a focus, and the
          // arrows step it the way the wide bar's slider does.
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
          child: Builder(
            builder: (context) {
              final focused = Focus.of(context).hasFocus;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                // The tap commits on tap-up, after the arena settles: on tap-down
                // a finger that lands here to fling the stage above would already
                // have moved the song before the scroll took the gesture away.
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
                child: SizedBox(
                  // The twenty the class doc names: at twelve the strip was
                  // a third of the touch floor, and the only seek a phone's
                  // bar has (the B站 bar's twin already stood at twenty).
                  height: 20,
                  child: Align(
                    alignment: AlignmentDirectional.topCenter,
                    child: SizedBox(
                      height: 3,
                      child: Stack(
                        children: [
                          // The track's own ink, one step off the surface: the
                          // old strip painted its unfilled share in the dock's
                          // exact fill, and an invisible track read as a
                          // floating line. Focused, it brightens instead — the
                          // strip's own word for “the keyboard holds the seek”.
                          ColoredBox(color: focused ? colors.textMuted : colors.border),
                          FractionallySizedBox(
                            widthFactor: _drag ?? progress,
                            alignment: AlignmentDirectional.centerStart,
                            child: ColoredBox(color: colors.accent),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The volume's popover body: the slider and the mute toggle on one line,
/// then — where the engine sees more than one output — the device list. A
/// small consumer island so the slider moves with the drag itself, not on
/// some later engine tick.
final class _VolumeFlyout extends ConsumerStatefulWidget {
  const _VolumeFlyout({required this.selectDevice});

  /// Sends the sound to a device and re-reads the list so the check follows
  /// the choice.
  final Future<void> Function(String name) selectDevice;

  @override
  ConsumerState<_VolumeFlyout> createState() => _VolumeFlyoutState();
}

final class _VolumeFlyoutState extends ConsumerState<_VolumeFlyout> {
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final controller = ref.read(musicPlayerProvider.notifier);
    final (volume, muted) = ref.watch(musicPlayerProvider.select((state) => (state.volume, state.muted)));
    final devices = ref.watch(musicAudioDevicesProvider).value ?? const <PlayerAudioDevice>[];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        Row(
          spacing: DsSpace.s8,
          children: [
            DsTooltip(
              excludeFromSemantics: true,
              message: muted ? t.player.unmute : t.player.mute,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: muted ? t.player.unmute : t.player.mute,
                onPressed: () => unawaited(controller.setMuted(muted: !muted)),
                icon: DsIcon(muted ? DsIcons.volumeX : DsIcons.volume2, size: 16),
              ),
            ),
            Expanded(
              child: DsSlider(
                value: muted ? 0 : volume,
                semanticLabel: t.player.volume,
                semanticFormatter: (value) => '${(value * 100).round()}%',
                onChanged: (value) async {
                  await controller.setVolume(value);
                  // Dragging out of a mute says "I want to hear it": the
                  // drag unmutes past zero, the quick sheet's row agrees.
                  if (muted && value > 0) await controller.setMuted(muted: false);
                },
              ),
            ),
            SizedBox(
              width: 32,
              child: Text(
                '${((muted ? 0 : volume) * 100).round()}',
                textAlign: TextAlign.end,
                style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
              ),
            ),
          ],
        ),
        // Only a real choice is offered; the entry is absent where the
        // engine reports one output or none.
        if (devices.length > 1) ...[
          DsLine(color: colors.border),
          for (final device in devices)
            DsPressable(
              semanticLabel: device.description.isEmpty ? device.name : device.description,
              onPressed: () => unawaited(widget.selectDevice(device.name)),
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
