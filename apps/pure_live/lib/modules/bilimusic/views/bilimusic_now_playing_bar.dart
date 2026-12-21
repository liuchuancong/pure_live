import 'dart:async';

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart';

import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/eq/bilimusic_eq.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/settings/bilimusic_settings.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_queue_panel.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/music/playback/eq/config/music_eq_config.dart';
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart';
import 'package:pure_live/shared/shared.dart';

export 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart' show biliPlayModeIcon, biliPlayModeLabel;

/// Balanced three-zone BiliMusic bottom dock with responsive desktop/tablet/
/// mobile breakpoints, 20px-hit 3px top seek rail (tap + drag), honest quality
/// / offline pill, speed selector, quick EQ sheet trigger, clickable sleep
/// timer chip, volume mute/slider, queue drawer and desktop tray binding.
final class BiliMusicNowPlayingBar extends ConsumerStatefulWidget {
  const BiliMusicNowPlayingBar({this.publishTray = true, super.key});

  final bool publishTray;

  @override
  ConsumerState<BiliMusicNowPlayingBar> createState() => _BiliMusicNowPlayingBarState();
}

final class _BiliMusicNowPlayingBarState extends ConsumerState<BiliMusicNowPlayingBar> {
  /// Seek preview while a drag is moving along the hairline rail; null
  /// whenever no drag is in flight. The drag only moves the drawn line —
  /// the seek itself commits once, on release, the way the music bar does.
  double? _drag;

  /// Whether the rail's own hit strip holds the keyboard focus: the drawn
  /// track brightens with it, the music bar's rail rule.
  bool _railFocused = false;

  TrayPlaybackSnapshot? _traySnapshot(WidgetRef ref) {
    final playback = ref.watch(
      biliMusicPlaybackProvider.select((s) => (song: s.song, playing: s.playing, muted: s.muted)),
    );
    final song = playback.song;
    if (song == null) return null;
    return TrayPlaybackSnapshot(
      title: song.displayTitle,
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
      GoRouter.of(context).routerDelegate.currentConfiguration.uri.path == RouteNames.biliMusicPlayer;

  Future<void> _executeTray(TrayPlaybackAction action) async {
    final controller = ref.read(biliMusicPlaybackProvider.notifier);
    switch (action) {
      case TrayPlaybackAction.show:
        await ref.read(appWindowContextProvider).host.show();
        if (mounted && !_onPlayerPage) unawaited(context.push(RouteNames.biliMusicPlayer));
      case TrayPlaybackAction.previous:
        await controller.previous();
      case TrayPlaybackAction.togglePlay:
        await controller.toggle();
      case TrayPlaybackAction.next:
        await controller.next();
      case TrayPlaybackAction.mute:
        await controller.setMuted(muted: !ref.read(biliMusicPlaybackProvider).muted);
      case TrayPlaybackAction.openQueue:
        if (mounted) unawaited(biliOpenQueuePanel(context));
      case TrayPlaybackAction.close:
        // The player can be the router's only entry (the tray's own `show`
        // puts it there); popping then throws, so the walk-out lands on the
        // app's home module instead (music now-playing bar precedent).
        if (mounted && _onPlayerPage) {
          if (GoRouter.of(context).canPop()) {
            GoRouter.of(context).pop();
          } else {
            GoRouter.of(context).go(RouteNames.popular);
          }
        }
        // Closing stops the sound, it does not destroy the queue — the
        // music module's own tray rule: the queue is user data (reordered,
        // savable), and a pause keeps the restore point for the next run.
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
      sessionId: 'bilimusic-player',
      module: AppModule.biliMusic,
      snapshot: _traySnapshot,
      execute: _executeTray,
      child: bar,
    );
  }

  Widget _buildBar(BuildContext context) {
    final playback = ref.watch(biliMusicPlaybackProvider);
    final song = playback.song;
    if (song == null) return const SizedBox.shrink();

    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final library = ref.watch(biliMusicLibraryProvider);
    final followMusic = ref.watch(biliMusicSettingsProvider.select((s) => s.followMusicEq));
    final eqEnabled = ref.watch((followMusic ? musicEqProvider : biliMusicEqProvider).select((e) => e.enabled));
    final isFavorite = library.isFavorite(song);
    final controller = ref.read(biliMusicPlaybackProvider.notifier);
    final totalMs = playback.duration.inMilliseconds;
    final progress = totalMs > 0 ? (playback.position.inMilliseconds / totalMs).clamp(0.0, 1.0) : 0.0;
    // While a drag previews along the rail the drawn line follows the finger,
    // not the decoder (whose position has not caught up yet).
    final shownProgress = _drag ?? progress;
    final cover = song.cover.trim().isEmpty ? null : cachedImage(song.cover, policy: ImageCachePolicies.videoCover);
    final subtitle = playback.activeLyricText ?? (song.up.isEmpty ? 'Bilibili' : song.up);
    final hasLiveLyric = playback.activeLyricText != null;
    final sleepActive = playback.sleepRemaining != null || playback.pauseAfterCurrent;
    final effectiveVolume = playback.muted ? 0.0 : playback.volume;

    final qualityText = playback.offline
        ? t.bilimusic.downloadedBadge
        : biliQualityShortLabel(t, playback.servedQuality ?? playback.quality);
    final downgraded =
        !playback.offline &&
        playback.servedQuality != null &&
        playback.quality != BiliAudioQuality.auto &&
        playback.servedQuality != playback.quality;

    List<DsMenuItem> qualityMenuItems() => [
      for (final tier in BiliAudioQuality.values)
        DsMenuItem(
          checked: tier == playback.quality,
          label: Text(biliQualityLabel(t, tier)),
          onPressed: () => unawaited(controller.setQuality(tier)),
        ),
    ];

    List<DsMenuItem> rateMenuItems() => [
      for (final rate in kMusicRates)
        DsMenuItem(
          checked: (playback.rate - rate).abs() < 0.01,
          label: Text(playerRateLabel(rate)),
          onPressed: () => unawaited(controller.setRate(rate)),
        ),
    ];

    List<DsMenuItem> sleepMenuItems() => [
      DsMenuItem(
        leading: const DsIcon(DsIcons.timerOff),
        label: Text(t.bilimusic.sleepOff),
        checked: playback.sleepRemaining == null && !playback.pauseAfterCurrent,
        onPressed: () => controller.setSleepTimer(null),
      ),
      DsMenuItem(
        leading: const DsIcon(DsIcons.music),
        label: Text(t.bilimusic.sleepAfterCurrent),
        checked: playback.pauseAfterCurrent,
        onPressed: () => controller.setPauseAfterCurrentTrack(enabled: true),
      ),
      for (final minutes in kMusicSleepMinutes)
        DsMenuItem(
          leading: const DsIcon(DsIcons.timer),
          label: Text(t.bilimusic.sleepMinutes(minutes: minutes)),
          // A ceil match, so a wait mid-minute still checks the row it came
          // from (the music menu's rule).
          checked:
              playback.sleepRemaining != null && (playback.sleepRemaining!.inMilliseconds / 60000).ceil() == minutes,
          onPressed: () => controller.setSleepTimer(Duration(minutes: minutes)),
        ),
    ];

    Widget lead({required bool wide}) => DsPressable(
      onPressed: () => unawaited(context.push(RouteNames.biliMusicPlayer)),
      builder: (context, states, _) {
        // A remote has no hover: the keyboard's focus lights the tile the
        // same way (the player page's disc, the song row's two states).
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6, vertical: DsSpace.s4),
          decoration: DsBoxDecoration(
            color: lit ? colors.hover : null,
            borderRadius: BorderRadius.circular(theme.radii.control(8)),
          ),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(theme.radii.control(8)),
                child: SizedBox(
                  width: wide ? 56 : 44,
                  height: wide ? 38 : 30,
                  child: cover == null
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [colors.accentTint, colors.control]),
                          ),
                          child: Center(child: DsIcon(DsIcons.music, size: 16, color: colors.accentText)),
                        )
                      : DsImage(
                          image: cover,
                          aspectRatio: 16 / 9,
                          semanticLabel: song.title,
                          fallback: ColoredBox(color: colors.control),
                        ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    Text(
                      song.displayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(
                        color: hasLiveLyric ? colors.accentText : colors.textMuted,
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

    Widget playButton({required bool wide}) => DsTooltip(
      message: playback.playing ? t.player.pause : t.player.play,
      excludeFromSemantics: true,
      child: DsPressable(
        onPressed: playback.loading ? null : () => unawaited(controller.toggle()),
        semanticLabel: playback.playing ? t.player.pause : t.player.play,
        builder: (context, states, _) => AnimatedScale(
          // The disc lifts under the pointer or the keyboard's focus and
          // dips on the press — the player page's own disc, mini-sized.
          scale: states.contains(WidgetState.pressed)
              ? 0.94
              : states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
              ? 1.06
              : 1.0,
          duration: PlMotion.of(context).move,
          curve: PlMotion.of(context).moveCurve,
          child: Container(
            width: wide ? 38 : 34,
            height: wide ? 38 : 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.accent,
              boxShadow: [BoxShadow(color: colors.accent.withValues(alpha: 0.28), blurRadius: 10)],
            ),
            child: Center(
              child: playback.loading
                  ? const DsSpinner()
                  : DsIcon(
                      playback.playing ? DsIcons.pause : DsIcons.play,
                      size: wide ? 17 : 15,
                      color: colors.onAccent,
                    ),
            ),
          ),
        ),
      ),
    );

    Widget qualityPill() => DsMenuAnchor(
      semanticLabel: t.bilimusic.qualityLabel,
      align: DsAlign.end,
      items: qualityMenuItems(),
      builder: (context, menu, _) => DsTooltip(
        message: downgraded
            ? t.bilimusic.qualityDowngraded(
                requested: biliQualityLabel(t, playback.quality),
                served: biliQualityLabel(t, playback.servedQuality!),
              )
            : biliQualityLabel(t, playback.servedQuality ?? playback.quality),
        excludeFromSemantics: true,
        child: DsPressable(
          onPressed: menu.toggle,
          semanticLabel: t.bilimusic.qualityLabel,
          builder: (context, states, _) {
            // The remote's focus reads as the pointer's hover: the pill
            // lights the same way (the player page's speed pill rule).
            final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: 3),
              decoration: DsBoxDecoration(
                color: playback.offline
                    ? colors.success.tint
                    : lit
                    ? colors.hover
                    : colors.control,
                borderRadius: BorderRadius.circular(theme.radii.control(6)),
                shadows: [
                  DsShadow.innerRing(
                    playback.offline
                        ? colors.success.fill.withValues(alpha: 0.35)
                        : downgraded
                        ? colors.warning.fill.withValues(alpha: 0.55)
                        : colors.border,
                  ),
                ],
              ),
              child: Text(
                qualityText,
                style: theme.typography.caption.copyWith(
                  fontWeight: FontWeight.w700,
                  color: playback.offline ? colors.success.text : colors.text,
                ),
              ),
            );
          },
        ),
      ),
    );

    Widget ratePill() => DsMenuAnchor(
      semanticLabel: t.bilimusic.rateLabel,
      align: DsAlign.end,
      items: rateMenuItems(),
      builder: (context, menu, _) => DsButton(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        onPressed: menu.toggle,
        child: Text(
          playerRateLabel(playback.rate),
          style: theme.typography.numeric(
            theme.typography.caption.copyWith(
              color: (playback.rate - 1).abs() > 0.01 ? colors.accentText : colors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );

    Widget sleepChip() => DsPressable(
      onPressed: () => unawaited(biliOpenSleepMenu(context, ref)),
      semanticLabel: t.bilimusic.sleepTimer,
      // The chip's tint is its standing colour, so hover and focus both
      // read as the ring + the lift, the music bar's armed chip rule.
      builder: (context, states, _) => DsFocusRing(
        focused: states.contains(WidgetState.focused),
        borderRadius: BorderRadius.circular(theme.radii.control(6)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: 3),
          decoration: DsBoxDecoration(
            color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                ? colors.hover
                : colors.accentTint,
            borderRadius: BorderRadius.circular(theme.radii.control(6)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              DsIcon(DsIcons.timer, size: 12, color: colors.accentText),
              Flexible(
                child: Text(
                  playback.pauseAfterCurrent
                      ? t.bilimusic.sleepAfterCurrent
                      : biliFormatSleepRemaining(playback.sleepRemaining!),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.numeric(
                    theme.typography.caption.copyWith(color: colors.accentText, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    Widget queueButton() => DsTooltip(
      message: t.bilimusic.queue,
      excludeFromSemantics: true,
      child: DsButton(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: t.bilimusic.queue,
        onPressed: () => unawaited(biliOpenQueuePanel(context)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s4,
          children: [
            const DsIcon(DsIcons.listMusic, size: 16),
            Text(
              '${playback.queue.length}',
              style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
            ),
          ],
        ),
      ),
    );

    Widget moreButton({required bool includeRate, required bool includeQuality, required bool includeEq}) =>
        DsMenuAnchor(
          semanticLabel: t.common.more,
          align: DsAlign.end,
          items: [
            if (includeQuality)
              DsMenuItem.submenu(
                leading: const DsIcon(DsIcons.audioLines),
                label: Text('${t.bilimusic.qualityLabel} · $qualityText'),
                submenu: qualityMenuItems(),
              ),
            if (includeRate)
              DsMenuItem.submenu(
                leading: const DsIcon(DsIcons.gauge),
                label: Text('${t.bilimusic.rateLabel} · ${playerRateLabel(playback.rate)}'),
                submenu: rateMenuItems(),
              ),
            if (includeEq)
              DsMenuItem(
                leading: const DsIcon(DsIcons.waves),
                label: Text(t.bilimusic.effectsTitle),
                onPressed: () => unawaited(biliOpenEqQuickSheet(context)),
              ),
            DsMenuItem.submenu(
              leading: const DsIcon(DsIcons.timer),
              label: Text(t.bilimusic.sleepTimer),
              submenu: sleepMenuItems(),
            ),
            DsMenuItem(
              leading: const DsIcon(DsIcons.download),
              label: Text(t.bilimusic.download),
              onPressed: () => biliDownloadSongsWithToast(context, ref, [song]),
            ),
            DsMenuItem(
              leading: const DsIcon(DsIcons.listPlus),
              label: Text(t.bilimusic.addToPlaylist),
              onPressed: () => unawaited(biliShowAddToPlaylistDialog(context, ref, [song])),
            ),
          ],
          builder: (context, menu, _) => DsTooltip(
            message: t.common.more,
            excludeFromSemantics: true,
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.common.more,
              icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
              onPressed: menu.toggle,
            ),
          ),
        );

    Widget transport({required bool wide}) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s6,
      children: [
        // Each glyph gets a hover name like the rest of the bar's icon-only
        // buttons (the music bar's same rule).
        DsTooltip(
          message: biliPlayModeLabel(t, playback.mode),
          excludeFromSemantics: true,
          child: DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: biliPlayModeLabel(t, playback.mode),
            icon: DsIcon(biliPlayModeIcon(playback.mode), size: 16),
            onPressed: controller.cycleMode,
          ),
        ),
        DsTooltip(
          message: t.bilimusic.previous,
          excludeFromSemantics: true,
          child: DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: t.bilimusic.previous,
            icon: const DsIcon(DsIcons.skipBack, size: 17),
            onPressed: playback.canStepPrevious ? () => unawaited(controller.previous()) : null,
          ),
        ),
        playButton(wide: wide),
        DsTooltip(
          message: t.bilimusic.next,
          excludeFromSemantics: true,
          child: DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: t.bilimusic.next,
            icon: const DsIcon(DsIcons.skipForward, size: 17),
            onPressed: playback.canStepNext ? () => unawaited(controller.next()) : null,
          ),
        ),
      ],
    );

    Widget soundEnd({required bool expanded}) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s6,
      children: [
        // The chip yields before the row does: with the timer on, a standing
        // seat for it plus the clock and the slider's own seat overflowed the
        // right group at the expanded bar's floor.
        if (sleepActive) Flexible(child: sleepChip()),
        if (expanded)
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                '${biliFormatClock(playback.position.inMilliseconds)} / ${biliFormatClock(totalMs)}',
                style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
              ),
            ),
          ),
        qualityPill(),
        if (expanded) ratePill(),
        DsTooltip(
          message: t.bilimusic.effectsTitle,
          excludeFromSemantics: true,
          child: DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: t.bilimusic.effectsTitle,
            icon: DsIcon(DsIcons.waves, size: 16, color: eqEnabled ? colors.accent : null),
            onPressed: () => unawaited(biliOpenEqQuickSheet(context)),
          ),
        ),
        // The mute stands wherever this group does (the wide bar, from 720):
        // under the expanded bar's floor the whole sound end used to fold
        // away with the slider, and a desktop's narrow window — the bar
        // beside a rail — had no mute at all, the overflow menu included.
        // The slider alone waits for the expanded bar: its seat is what the
        // mid band has no room for.
        DsTooltip(
          message: playback.muted ? t.player.unmute : t.player.mute,
          excludeFromSemantics: true,
          child: DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: playback.muted ? t.player.unmute : t.player.mute,
            icon: DsIcon(
              effectiveVolume <= 0
                  ? DsIcons.volumeX
                  : effectiveVolume < 0.5
                  ? DsIcons.volume1
                  : DsIcons.volume2,
              size: 16,
            ),
            onPressed: () => unawaited(controller.setMuted(muted: !playback.muted)),
          ),
        ),
        if (expanded)
          // The slider yields before the row does: 84 px is only its
          // ceiling, the music bar's own rule.
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 84),
              child: DsSlider(
                value: effectiveVolume,
                semanticLabel: t.player.volume,
                // Spoken as the percentage, and a drag out of a mute unmutes:
                // the engine mutes by sending zero, so the drag would
                // otherwise move the number while nothing gets heard.
                semanticFormatter: (value) => '${(value * 100).round()}%',
                onChanged: (value) async {
                  await controller.setVolume(value);
                  if (playback.muted && value > 0) await controller.setMuted(muted: false);
                },
              ),
            ),
          ),
        queueButton(),
        moreButton(includeRate: !expanded, includeQuality: false, includeEq: false),
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final withPrevious = width >= 460;
            final wide = width >= 720;
            final expanded = width >= 1020;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 3,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ColoredBox(color: colors.border.withValues(alpha: _railFocused ? 1.0 : 0.5)),
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: ColoredBox(
                              color: colors.accent,
                              child: SizedBox(width: width * shownProgress, height: 3),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        wide ? DsSpace.s16 : DsSpace.s12,
                        DsSpace.s6,
                        wide ? DsSpace.s16 : DsSpace.s8,
                        DsSpace.s6,
                      ),
                      child: wide
                          ? Row(
                              spacing: DsSpace.s12,
                              children: [
                                Expanded(
                                  child: Row(
                                    spacing: DsSpace.s4,
                                    children: [
                                      Expanded(child: lead(wide: true)),
                                      DsTooltip(
                                        message: t.bilimusic.collect,
                                        excludeFromSemantics: true,
                                        child: DsButton.icon(
                                          variant: DsButtonVariant.ghost,
                                          size: DsSize.sm,
                                          semanticLabel: t.bilimusic.collect,
                                          icon: DsIcon(
                                            DsIcons.heart,
                                            size: 16,
                                            color: isFavorite ? colors.danger.fill : null,
                                          ),
                                          onPressed: () {
                                            final added = ref
                                                .read(biliMusicLibraryProvider.notifier)
                                                .toggleFavorite(song);
                                            showDsToast(
                                              context: context,
                                              title: added ? t.bilimusic.collected : t.bilimusic.favorited,
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                transport(wide: true),
                                Expanded(
                                  child: Align(
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: soundEnd(expanded: expanded),
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              spacing: DsSpace.s4,
                              children: [
                                Expanded(child: lead(wide: false)),
                                DsTooltip(
                                  message: t.bilimusic.collect,
                                  excludeFromSemantics: true,
                                  child: DsButton.icon(
                                    variant: DsButtonVariant.ghost,
                                    size: DsSize.sm,
                                    semanticLabel: t.bilimusic.collect,
                                    icon: DsIcon(
                                      DsIcons.heart,
                                      size: 16,
                                      color: isFavorite ? colors.danger.fill : null,
                                    ),
                                    onPressed: () {
                                      final added = ref.read(biliMusicLibraryProvider.notifier).toggleFavorite(song);
                                      showDsToast(
                                        context: context,
                                        title: added ? t.bilimusic.collected : t.bilimusic.favorited,
                                      );
                                    },
                                  ),
                                ),
                                if (withPrevious)
                                  DsTooltip(
                                    message: t.bilimusic.previous,
                                    excludeFromSemantics: true,
                                    child: DsButton.icon(
                                      variant: DsButtonVariant.ghost,
                                      size: DsSize.sm,
                                      semanticLabel: t.bilimusic.previous,
                                      icon: const DsIcon(DsIcons.skipBack, size: 16),
                                      onPressed: playback.canStepPrevious
                                          ? () => unawaited(controller.previous())
                                          : null,
                                    ),
                                  ),
                                playButton(wide: false),
                                DsTooltip(
                                  message: t.bilimusic.next,
                                  excludeFromSemantics: true,
                                  child: DsButton.icon(
                                    variant: DsButtonVariant.ghost,
                                    size: DsSize.sm,
                                    semanticLabel: t.bilimusic.next,
                                    icon: const DsIcon(DsIcons.skipForward, size: 16),
                                    onPressed: playback.canStepNext ? () => unawaited(controller.next()) : null,
                                  ),
                                ),
                                queueButton(),
                                moreButton(includeRate: true, includeQuality: true, includeEq: true),
                              ],
                            ),
                    ),
                  ],
                ),
                if (totalMs > 0)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: 20,
                    // The hairline is the mini bar's only seek: a drag previews
                    // with the drawn line and commits exactly one seek on
                    // release (a seek per update tick would restart the audio
                    // pipeline dozens of times per gesture), and a reader walks
                    // the rail as an adjustable — the music bar's grammar.
                    child: Semantics(
                      label: t.player.progress,
                      value: '${biliFormatClock(playback.position.inMilliseconds)} / ${biliFormatClock(totalMs)}',
                      onIncrease: () =>
                          unawaited(controller.seek(Duration(milliseconds: (progress * totalMs).round() + 1000))),
                      onDecrease: () =>
                          unawaited(controller.seek(Duration(milliseconds: (progress * totalMs).round() - 1000))),
                      // What the two actions reach: an adjustable that names
                      // a value and an adjust action names the result too,
                      // or the framework refuses the node each time it moves.
                      increasedValue:
                          '${biliFormatClock(((progress * totalMs).round() + 1000).clamp(0, totalMs))} / ${biliFormatClock(totalMs)}',
                      decreasedValue:
                          '${biliFormatClock(((progress * totalMs).round() - 1000).clamp(0, totalMs))} / ${biliFormatClock(totalMs)}',
                      // The strip is the mini bar's only seek: it must take a
                      // focus, and the arrows step it the way the reader's
                      // nudge does — narrow bars and 1080p TV boxes read as
                      // the same width class (the music bar's own rail).
                      child: Focus(
                        onKeyEvent: (node, event) {
                          if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
                          final step = switch (event.logicalKey) {
                            LogicalKeyboardKey.arrowLeft => -1000,
                            LogicalKeyboardKey.arrowRight => 1000,
                            _ => null,
                          };
                          if (step == null) return KeyEventResult.ignored;
                          unawaited(controller.seek(Duration(milliseconds: (progress * totalMs).round() + step)));
                          return KeyEventResult.handled;
                        },
                        onFocusChange: (focused) => setState(() => _railFocused = focused),
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          // The tap commits on tap-up, after the arena settles:
                          // on tap-down a finger that lands here to fling the
                          // page above would already have moved the song before
                          // the scroll took the gesture away (the music bar's
                          // own rail rule).
                          onTapUp: (details) {
                            final ratio = (details.localPosition.dx / width).clamp(0.0, 1.0);
                            unawaited(controller.seek(Duration(milliseconds: (totalMs * ratio).round())));
                          },
                          onHorizontalDragUpdate: (details) =>
                              setState(() => _drag = (details.localPosition.dx / width).clamp(0.0, 1.0)),
                          onHorizontalDragEnd: (details) {
                            final ratio = _drag;
                            setState(() => _drag = null);
                            if (ratio != null) {
                              unawaited(controller.seek(Duration(milliseconds: (totalMs * ratio).round())));
                            }
                          },
                          onHorizontalDragCancel: () => setState(() => _drag = null),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
