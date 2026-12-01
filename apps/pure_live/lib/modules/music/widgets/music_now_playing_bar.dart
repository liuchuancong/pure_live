import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouter, GoRouterHelper;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart' show TrayPlaybackBinding;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/controller/library/music_library.dart';
import 'package:pure_live/modules/music/controller/playback/music_playback.dart';
import 'package:pure_live/modules/music/controller/playback/music_playback_settings.dart'
    show musicPlaybackSettingsProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart' show listenPlaybackErrors;
import 'package:pure_live/modules/music/widgets/music_lyric_quick_settings.dart';
import 'package:pure_live/modules/music/widgets/music_quality_pill.dart';
import 'package:pure_live/modules/music/widgets/music_stage_panels.dart' show MusicPanelTab, MusicStagePanels;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/enums/app_module.dart' show AppModule;
import 'package:pure_live/shared/shared.dart' show playerRateLabel;
import 'package:pure_live/shared/widgets/app_panel.dart';

/// The speeds the bar's pill offers, the module's own list.
const List<double> kMusicRates = [0.5, 0.75, 1, 1.25, 1.5, 2];

/// A window-scoped, one-shot request to open the existing queue sheet.
/// The bar clears the request after consuming it.
final class MusicQueueOpenRequestController extends Notifier<int?> {
  @override
  int? build() => null;

  void request() => state = (state ?? 0) + 1;

  void consume(int request) {
    if (state == request) state = null;
  }
}

final musicQueueOpenRequestProvider = NotifierProvider<MusicQueueOpenRequestController, int?>(
  MusicQueueOpenRequestController.new,
);

/// The bar's own width thresholds. The sidebar takes its share of the window
/// first, so the window width says nothing about how much room the bar has.
const double _regularBarWidth = 720;

/// From here the bar draws every control of its own: the speed, the volume
/// slider, the effect centre and the output picker.
const double _expandedBarWidth = 1020;

/// Below this the bar keeps play and next only: the previous button is the
/// first verb a phone's bar gives up.
const double _previousButtonWidth = 460;

/// The bar under every music page while something plays — three groups that
/// keep their places: the song and its verbs at one end, the transport in the
/// window's exact middle, the sound's own controls at the other (the quality,
/// the speed, the lyric settings, the effect centre and the queue), and the
/// seek as the bar's own bottom line with its clocks at the two ends.
///
/// The shell mounts it once for the module, so it stays put while the viewer
/// moves between search, the lists, the local library, downloads and the
/// effects page; the player page sets it under its stage, so the module has
/// one transport, not two. A phone's bar keeps the song, the transport and the
/// queue, and puts the rest behind 更多.
final class MusicNowPlayingBar extends ConsumerStatefulWidget {
  /// The bar.
  const MusicNowPlayingBar({super.key, this.publishTray = true});

  final bool publishTray;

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

  /// The bar's one sheet: the queue, the song's comments and the recent list
  /// behind one row of tabs, opened on [tab]. The sheet is the surface, so the
  /// panels come without a card of their own.
  void _openPanels(BuildContext context, MusicPanelTab tab) {
    final t = context.t;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (context) => AppPanel(
          title: Text(tab.label(t)),
          scrollable: false,
          child: SizedBox(
            height: (MediaQuery.sizeOf(context).height * 0.6).clamp(320.0, 560.0),
            child: MusicStagePanels(fill: false, initialTab: tab),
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
        if (_onPlayerPage) GoRouter.of(context).pop();
        await controller.clearQueue();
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
        _openPanels(context, MusicPanelTab.queue);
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
          mode: state.mode,
          volume: state.volume,
          muted: state.muted,
          rate: state.rate,
          queueLength: state.queueLength,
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
    // Read only to decide whether a picker is worth showing: a single output
    // offers no choice, the same rule the settings row follows.
    final devices = ref.watch(musicAudioDevicesProvider).value ?? const [];
    final loved = favourites.contains(track);
    Widget favouriteButton() => DsButton.icon(
      variant: DsButtonVariant.ghost,
      size: DsSize.sm,
      semanticLabel: loved ? t.music.unfavourite : t.music.favourite,
      onPressed: () => unawaited(favouriteController.toggle(track)),
      icon: DsIcon(DsIcons.heart, color: loved ? colors.accent : null),
    );
    // The song's comments, where its platform has them.
    Widget commentsButton() => DsButton.icon(
      variant: DsButtonVariant.ghost,
      size: DsSize.sm,
      semanticLabel: t.music.comments,
      onPressed: () => _openPanels(context, MusicPanelTab.comments),
      icon: const DsIcon(DsIcons.messageCircle),
    );
    // The effect centre as its own screen: the bar opens it above the shell,
    // so the page the viewer browsed keeps its place behind it.
    Widget effectsButton() => DsButton.icon(
      variant: DsButtonVariant.ghost,
      size: DsSize.sm,
      semanticLabel: t.music.eqCenter,
      onPressed: () => unawaited(context.push(RouteNames.musicEffects)),
      icon: const DsIcon(DsIcons.audioLines),
    );
    // Only a real choice is offered; the entry is absent where the engine
    // reports one output or none.
    Widget outputButton() => DsMenuAnchor(
      semanticLabel: t.music.audioOutput,
      items: [
        for (final device in devices)
          DsMenuItem(
            label: Text(device.description.isEmpty ? device.name : device.description),
            checked: device.selected,
            onPressed: () => unawaited(_selectAudioDevice(device.name)),
          ),
      ],
      builder: (context, menu, _) => DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: t.music.audioOutput,
        onPressed: menu.toggle,
        icon: const DsIcon(DsIcons.speaker),
      ),
    );
    // The queue's door, with its length: the sheet also carries the comments
    // and the recent list.
    Widget queueButton() => DsButton(
      variant: DsButtonVariant.ghost,
      size: DsSize.sm,
      semanticLabel: t.music.queueTitle,
      onPressed: () => _openPanels(context, MusicPanelTab.queue),
      leading: const DsIcon(DsIcons.listMusic),
      child: Text('${state.queueLength}', style: theme.typography.caption),
    );
    Widget lyricsButton() => DsButton.icon(
      variant: DsButtonVariant.ghost,
      size: DsSize.sm,
      semanticLabel: t.music.lyricDisplay,
      onPressed: () => _openLyricSettings(context),
      icon: const DsIcon(DsIcons.captions),
    );
    // The speed as the quality's twin pill: the module's steps, and whether
    // the pitch follows a step up or down.
    final playback = ref.watch(musicPlaybackSettingsProvider);
    Widget ratePill() => DsMenuAnchor(
      semanticLabel: t.music.playbackRate,
      align: DsAlign.end,
      items: [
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
      builder: (context, menu, _) => DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.music.playbackRate,
        onPressed: menu.toggle,
        child: Text(playerRateLabel(state.rate), style: theme.typography.caption),
      ),
    );

    // The song: its cover, its name and credit on one line, and under them the
    // verbs that are the song's own. One pressable over the cover and the
    // line opens the player page; a phone's bar keeps the line alone.
    final credits = musicTrackCredits(track) ?? t.music.nowPlaying;
    final artist = track.artist.isNotEmpty ? track.artist : credits;
    Widget lead({required bool compact}) => DsPressable(
      semanticLabel: t.music.openPlayer,
      onPressed: () => unawaited(context.push(RouteNames.musicPlayer)),
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s6),
          decoration: BoxDecoration(
            color: lit ? colors.hover : null,
            borderRadius: BorderRadius.circular(theme.radii.card),
          ),
          child: Row(
            spacing: DsSpace.s12,
            children: [
              MusicArtwork(track: track, size: DsSize.md),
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
                      style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.text),
                    ),
                    Text(
                      artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    if (!compact)
                      SizedBox(
                        height: 28,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [favouriteButton(), if (!track.isLocal) commentsButton(), const _SleepChip()],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );

    Widget transport({required bool regular, required bool expanded, required bool withPrevious}) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s8,
      children: [
        // A phone's bar leaves the mode step to its 更多: the mode is the
        // first verb the narrow bar gives up.
        if (regular)
          DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: musicPlayModeLabel(t, state.mode),
            onPressed: controller.cycleMode,
            icon: DsIcon(musicPlayModeIcon(state.mode)),
          ),
        if (withPrevious)
          DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: t.music.previous,
            onPressed: () => unawaited(controller.previous()),
            icon: const DsIcon(DsIcons.skipBack),
          ),
        _PlayPill(playing: state.playing, compact: !regular, onPressed: () => unawaited(controller.toggle())),
        DsButton.icon(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          semanticLabel: t.music.next,
          onPressed: () => unawaited(controller.next()),
          icon: const DsIcon(DsIcons.skipForward),
        ),
        if (regular) ...[
          DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: state.muted ? t.player.unmute : t.player.mute,
            onPressed: () => unawaited(controller.setMuted(muted: !state.muted)),
            icon: DsIcon(state.muted ? DsIcons.volumeOff : DsIcons.volume),
          ),
          if (expanded)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 96),
              child: SizedBox(
                width: 96,
                child: DsSlider(
                  value: state.muted ? 0 : state.volume,
                  semanticLabel: t.player.volume,
                  onChanged: (value) => unawaited(controller.setVolume(value)),
                ),
              ),
            ),
          if (expanded && devices.length > 1) outputButton(),
        ],
      ],
    );

    // A phone keeps the bar to the song, the clock-free strip, the tier and
    // the transport; the verbs the wide bar draws as its own controls move
    // behind one menu rather than falling off the strip.
    Widget moreButton() => DsMenuAnchor(
      semanticLabel: t.common.more,
      align: DsAlign.end,
      items: [
        DsMenuItem(
          leading: const DsIcon(DsIcons.listMusic),
          label: Text(t.music.queueTitle),
          onPressed: () => _openPanels(context, MusicPanelTab.queue),
        ),
        if (!track.isLocal)
          DsMenuItem(
            leading: const DsIcon(DsIcons.messageCircle),
            label: Text(t.music.comments),
            onPressed: () => _openPanels(context, MusicPanelTab.comments),
          ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.captions),
          label: Text(t.music.lyricDisplay),
          onPressed: () => _openLyricSettings(context),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.audioLines),
          label: Text(t.music.eqCenter),
          onPressed: () => unawaited(context.push(RouteNames.musicEffects)),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.volume),
          label: Text(state.muted ? t.player.unmute : t.player.mute),
          onPressed: () => unawaited(controller.setMuted(muted: !state.muted)),
        ),
        DsMenuItem(
          leading: DsIcon(musicPlayModeIcon(state.mode)),
          label: Text(musicPlayModeLabel(t, state.mode)),
          onPressed: controller.cycleMode,
        ),
      ],
      builder: (context, menu, _) => DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: t.common.more,
        onPressed: menu.toggle,
        icon: const DsIcon(DsIcons.ellipsisVertical),
      ),
    );

    return DecoratedBox(
      // The bar is the module's bottom strip, docked flush like every other
      // player dock in the app: the theme's surface, one hairline above it.
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final regular = width >= _regularBarWidth;
          final expanded = width >= _expandedBarWidth;
          final withPrevious = width >= _previousButtonWidth;
          // Three groups on one line — the song, the transport, the sound's
          // controls — between two equal sides, so the transport stands in
          // the window's middle whatever the song's name or the tools take.
          // The seek is the bar's own bottom line; a phone keeps the hairline
          // along the top edge instead, the system's gesture area being below.
          final row = regular
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 76),
                    child: Row(
                      spacing: DsSpace.s16,
                      children: [
                        Expanded(child: lead(compact: false)),
                        transport(regular: true, expanded: expanded, withPrevious: withPrevious),
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Wrap(
                              alignment: WrapAlignment.end,
                              spacing: DsSpace.s8,
                              runSpacing: DsSpace.s8,
                              children: [
                                const MusicQualityPill(),
                                if (expanded) ratePill(),
                                lyricsButton(),
                                if (expanded) effectsButton(),
                                queueButton(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, 0, DsSpace.s8, 0),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 68),
                    child: Row(
                      spacing: DsSpace.s8,
                      children: [
                        Expanded(child: lead(compact: true)),
                        transport(regular: false, expanded: false, withPrevious: withPrevious),
                        moreButton(),
                      ],
                    ),
                  ),
                );
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The hairline: tap anywhere on it to seek without opening the
              // player page. The position tick's own strip, isolated below so
              // a tick redraws these three pixels, not the bar around them.
              if (!regular) const _BarProgress(),
              row,
              if (regular) const _BarSeek(),
            ],
          );
        },
      ),
    );
  }
}

/// The transport's anchor: the wide accent pill the music docks carry, so the
/// eye lands on it first and the movement verbs read as its satellites.
final class _PlayPill extends StatelessWidget {
  const _PlayPill({required this.playing, required this.compact, required this.onPressed});

  final bool playing;

  /// A phone's bar draws it shorter, for the narrower strip.
  final bool compact;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final height = compact ? 40.0 : 44.0;
    final label = playing ? t.player.pause : t.player.play;
    return DsTooltip(
      message: label,
      child: DsPressable(
        semanticLabel: label,
        onPressed: onPressed,
        builder: (context, states, _) => DecoratedBox(
          decoration: DsBoxDecoration(
            color: states.contains(WidgetState.pressed)
                ? colors.accentPress
                : states.contains(WidgetState.hovered)
                ? colors.accentHover
                : colors.accent,
            borderRadius: BorderRadius.circular(height / 2),
          ),
          child: SizedBox(
            width: compact ? 44 : 56,
            height: height,
            child: Center(child: DsIcon(playing ? DsIcons.pause : DsIcons.play, size: 22, color: colors.onAccent)),
          ),
        ),
      ),
    );
  }
}

/// The sleep timer, said once: while it is armed the remaining time sits under
/// the song's name — the bar is the one strip alive under every music page.
/// Armed to stop after the song, it names that instead of counting.
final class _SleepChip extends ConsumerWidget {
  const _SleepChip();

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
    return DecoratedBox(
      decoration: DsBoxDecoration(color: colors.control, borderRadius: BorderRadius.circular(theme.radii.control(20))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6, vertical: DsSpace.s3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s3,
          children: [
            DsIcon(DsIcons.timer, size: 12, color: colors.textMuted),
            Text(label, maxLines: 1, style: theme.typography.caption.copyWith(color: colors.textMuted)),
          ],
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
  const _BarSeek();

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

/// The hairline of a phone's bar: the position tick's own strip, isolated so
/// a tick redraws these three pixels, not the bar around them.
final class _BarProgress extends ConsumerWidget {
  const _BarProgress();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final controller = ref.read(musicPlayerProvider.notifier);
    final state = ref.watch(
      musicPlayerProvider.select((state) => (position: state.position, duration: state.duration)),
    );
    final total = state.duration.inMilliseconds;
    final shownPosition = state.position.inMilliseconds.clamp(0, total < 0 ? 0 : total);
    final progress = total <= 0 ? 0.0 : shownPosition / total;
    return LayoutBuilder(
      builder: (context, constraints) => Semantics(
        // The hairline is the mini bar's only seek: a reader walks it as an
        // adjustable, a nudge a second either way.
        label: t.player.progress,
        onIncrease: total <= 0
            ? null
            : () => unawaited(controller.seek(Duration(milliseconds: (progress * total).round() + 1000))),
        onDecrease: total <= 0
            ? null
            : () => unawaited(controller.seek(Duration(milliseconds: (progress * total).round() - 1000))),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: total <= 0
              ? null
              : (details) => unawaited(
                  controller.seek(
                    Duration(milliseconds: (details.localPosition.dx / constraints.maxWidth * total).round()),
                  ),
                ),
          child: SizedBox(
            height: DsTheme.sizesOf(context).minTapTarget,
            child: Center(
              child: SizedBox(
                height: 3,
                child: Stack(
                  children: [
                    Container(color: colors.surface),
                    FractionallySizedBox(
                      widthFactor: progress,
                      alignment: Alignment.centerLeft,
                      child: Container(color: colors.accent),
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
