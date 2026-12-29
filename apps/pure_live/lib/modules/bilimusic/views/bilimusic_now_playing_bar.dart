import 'dart:async' show Future, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show KeyDownEvent, KeyRepeatEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/app.dart' show appWindowContextProvider;
import 'package:pure_live/app/navigation/shell_navigation.dart' show openModuleLanding;
import 'package:pure_live/app/providers/window/tray/tray_playback.dart' show TrayPlaybackAction, TrayPlaybackSnapshot;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/settings/bilimusic_settings.dart';
import 'package:pure_live/modules/bilimusic/views/bili_comments_panel.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_queue_panel.dart';
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart' show kMusicRates, kMusicSleepMinutes;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show MusicArtwork;
import 'package:pure_live/shared/enums/app_module.dart' show AppModule;
import 'package:pure_live/shared/shared.dart' show NavigationItem, cachedImage, playerRateLabel;
import 'package:pure_live/shared/widgets/app_panel.dart';

export 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart'
    show biliPlayModeIcon, biliPlayModeLabel;

const double kBiliMiniBarHeight = 60;
const double _kSeekRowHeight = 10;

enum _MiniVerb {
  mode,
  prev,
  play,
  next,
  queue,
  like,
  quality,
  comments,
  eq,
  volume,
  rate,
  sleep,
  download,
  addToPlaylist,
  lyrics,
}

audio.PlayMode _toAudioPlayMode(BiliPlayMode mode) => switch (mode) {
  BiliPlayMode.sequential => audio.PlayMode.list,
  BiliPlayMode.repeatAll => audio.PlayMode.listLoop,
  BiliPlayMode.repeatOne => audio.PlayMode.singleLoop,
  BiliPlayMode.shuffle => audio.PlayMode.random,
};

/// Unified snapshot of whichever engine is currently driving the bar. Built
/// without position so transport ticks only rebuild the seek rail and clock.
final class _MiniVm {
  const _MiniVm({
    required this.localMode,
    required this.title,
    required this.subtitle,
    required this.hasLyricSub,
    required this.playing,
    required this.loading,
    required this.canPrev,
    required this.canNext,
    required this.fav,
    required this.modeIcon,
    required this.modeLabel,
    required this.biliMode,
    required this.lxMode,
    required this.volume,
    required this.muted,
    required this.rate,
    required this.sleepRemaining,
    required this.pauseAfterCurrent,
    required this.queueCount,
    this.biliSong,
    this.lxTrack,
    this.qualityText = '',
    this.quality = BiliAudioQuality.auto,
    this.servedQuality,
    this.downgraded = false,
    this.offline = false,
  });

  final bool localMode;
  final String title;
  final String subtitle;
  final bool hasLyricSub;
  final bool playing;
  final bool loading;
  final bool canPrev;
  final bool canNext;
  final bool fav;
  final DsIconData modeIcon;
  final String modeLabel;
  final BiliPlayMode biliMode;
  final audio.PlayMode lxMode;
  final double volume;
  final bool muted;
  final double rate;
  final Duration? sleepRemaining;
  final bool pauseAfterCurrent;
  final int queueCount;
  final BiliSong? biliSong;
  final audio.MusicTrack? lxTrack;
  final String qualityText;
  final BiliAudioQuality quality;
  final BiliAudioQuality? servedQuality;
  final bool downgraded;
  final bool offline;
}

/// B站音乐壳底播放条（恒 60px：独立 10px 进度行 + 50px 内容行，不读被玻璃改写的
/// `padding.bottom`，进度命中层与封面完全分离）。
///
/// 双引擎仲裁：按 `biliMusicActiveBackendProvider`（配合 `musicPlayerProvider`
/// 是否在响）绑定正在发声的引擎——本地歌显示本地曲名/进度/暂停切歌并控制
/// `musicPlayerProvider`，B站曲绑定 `biliMusicPlaybackProvider`。
final class BiliMusicNowPlayingBar extends ConsumerStatefulWidget {
  const BiliMusicNowPlayingBar({this.publishTray = true, super.key});

  final bool publishTray;

  @override
  ConsumerState<BiliMusicNowPlayingBar> createState() => _BiliMusicNowPlayingBarState();
}

final class _BiliMusicNowPlayingBarState extends ConsumerState<BiliMusicNowPlayingBar> {
  bool get _onBiliPlayerPage =>
      GoRouter.maybeOf(context)?.routerDelegate.currentConfiguration.uri.path == RouteNames.biliMusicPlayer;

  bool _isLocalActive(WidgetRef ref) {
    final backend = ref.read(biliMusicActiveBackendProvider);
    final lx = ref.read(musicPlayerProvider);
    return lx.track != null && (lx.playing || backend == BiliMusicBackend.lxLocal);
  }

  TrayPlaybackSnapshot? _traySnapshot(WidgetRef ref) {
    final backend = ref.watch(biliMusicActiveBackendProvider);
    final lx = ref.watch(musicPlayerProvider.select((s) => (track: s.track, playing: s.playing, muted: s.muted)));
    final bili = ref.watch(
      biliMusicPlaybackProvider.select((s) => (song: s.song, playing: s.playing, muted: s.muted)),
    );
    final local = lx.track != null && (lx.playing || backend == BiliMusicBackend.lxLocal);
    if (local) {
      final track = lx.track!;
      return TrayPlaybackSnapshot(
        title: track.title,
        playing: lx.playing,
        muted: lx.muted,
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
    final song = bili.song;
    if (song == null) return null;
    return TrayPlaybackSnapshot(
      title: song.displayTitle,
      playing: bili.playing,
      muted: bili.muted,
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

  Future<void> _executeTray(TrayPlaybackAction action) async {
    final local = _isLocalActive(ref);
    final lx = ref.read(musicPlayerProvider.notifier);
    final bili = ref.read(biliMusicPlaybackProvider.notifier);
    switch (action) {
      case TrayPlaybackAction.show:
        await ref.read(appWindowContextProvider).host.show();
        if (mounted) {
          final target = local ? RouteNames.musicPlayer : RouteNames.biliMusicPlayer;
          unawaited(context.push(target));
        }
      case TrayPlaybackAction.previous:
        if (local) {
          await lx.previous();
        } else {
          await bili.previous();
        }
      case TrayPlaybackAction.togglePlay:
        if (local) {
          await lx.toggle();
        } else {
          await bili.toggle();
        }
      case TrayPlaybackAction.next:
        if (local) {
          await lx.next();
        } else {
          await bili.next();
        }
      case TrayPlaybackAction.mute:
        if (local) {
          await lx.setMuted(muted: !ref.read(musicPlayerProvider).muted);
        } else {
          await bili.setMuted(muted: !ref.read(biliMusicPlaybackProvider).muted);
        }
      case TrayPlaybackAction.openQueue:
        if (mounted) unawaited(biliOpenQueuePanel(context, bottomClearance: kBiliMiniBarHeight));
      case TrayPlaybackAction.close:
        if (mounted && _onBiliPlayerPage) {
          if (context.canPop()) {
            context.pop();
          } else {
            openModuleLanding(context, ref, module: AppModule.biliMusic, item: NavigationItem.biliMusicHome);
          }
        }
        if (local) {
          await lx.pause();
        } else {
          await bili.pause();
        }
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

  void _openPlayerStage(_MiniVm vm) {
    if (_onBiliPlayerPage && !vm.localMode) return;
    unawaited(context.push(vm.localMode ? RouteNames.musicPlayer : RouteNames.biliMusicPlayer));
  }

  void _seekActive(_MiniVm vm, Duration at) {
    if (vm.localMode) {
      unawaited(ref.read(musicPlayerProvider.notifier).seek(at));
    } else {
      unawaited(ref.read(biliMusicPlaybackProvider.notifier).seek(at));
    }
  }

  @override
  Widget build(BuildContext context) {
    final backend = ref.watch(biliMusicActiveBackendProvider);
    final bili = ref.watch(
      biliMusicPlaybackProvider.select(
        (s) => (
          song: s.song,
          canPrev: s.canStepPrevious,
          canNext: s.canStepNext,
          playing: s.playing,
          loading: s.loading,
          mode: s.mode,
          queueLen: s.queue.length,
          volume: s.volume,
          muted: s.muted,
          rate: s.rate,
          quality: s.quality,
          served: s.servedQuality,
          offline: s.offline,
          sleep: s.sleepRemaining,
          afterCurrent: s.pauseAfterCurrent,
          lyric: s.activeLyricText,
        ),
      ),
    );
    final lx = ref.watch(
      musicPlayerProvider.select(
        (s) => (
          track: s.track,
          playing: s.playing,
          loading: s.loading || s.buffering,
          mode: s.mode,
          queueLength: s.queueLength,
          volume: s.volume,
          muted: s.muted,
          rate: s.rate,
          sleepEndsAt: s.sleepTimerEndsAt,
          afterCurrent: s.pauseAfterCurrentTrack,
        ),
      ),
    );

    final lxTrack = lx.track;
    final showLocal = lxTrack != null && (lx.playing || backend == BiliMusicBackend.lxLocal || bili.song == null);

    final biliCanPrev = bili.canPrev;
    final biliCanNext = bili.canNext;
    final _MiniVm vm;
    if (showLocal) {
      final track = lxTrack;
      final fav = ref.watch(
        musicFavouritesProvider.select((list) => list.any((e) => musicTrackKey(e) == musicTrackKey(track))),
      );
      final lxBiliMode = biliModeOfAudioPlayMode(lx.mode);
      final remaining = lx.sleepEndsAt?.difference(DateTime.now());
      vm = _MiniVm(
        localMode: true,
        title: track.title,
        subtitle: track.artist.trim().isNotEmpty ? track.artist : context.t.bilimusic.localEngineBadge,
        hasLyricSub: false,
        playing: lx.playing,
        loading: lx.loading && !lx.playing,
        canPrev: lx.queueLength > 1 || lx.mode != audio.PlayMode.list,
        canNext: lx.queueLength > 1 || lx.mode != audio.PlayMode.list,
        fav: fav,
        modeIcon: biliPlayModeIcon(lxBiliMode),
        modeLabel: biliPlayModeLabel(context.t, lxBiliMode),
        biliMode: lxBiliMode,
        lxMode: lx.mode,
        volume: lx.volume,
        muted: lx.muted,
        rate: lx.rate,
        sleepRemaining: remaining != null && remaining > Duration.zero ? remaining : null,
        pauseAfterCurrent: lx.afterCurrent,
        queueCount: lx.queueLength,
        lxTrack: track,
      );
    } else {
      final song = bili.song;
      if (song == null) return const SizedBox.shrink();
      final fav = ref.watch(biliMusicLibraryProvider.select((lib) => lib.isFavorite(song)));
      final served = bili.served;
      final qualityText = bili.offline
          ? context.t.bilimusic.downloadedBadge
          : biliQualityShortLabel(context.t, served ?? bili.quality);
      vm = _MiniVm(
        localMode: false,
        title: song.displayTitle,
        subtitle: bili.lyric ?? (song.up.isEmpty ? 'Bilibili' : song.up),
        hasLyricSub: bili.lyric != null,
        playing: bili.playing,
        loading: bili.loading,
        canPrev: biliCanPrev,
        canNext: biliCanNext,
        fav: fav,
        modeIcon: biliPlayModeIcon(bili.mode),
        modeLabel: biliPlayModeLabel(context.t, bili.mode),
        biliMode: bili.mode,
        lxMode: audio.PlayMode.list,
        volume: bili.volume,
        muted: bili.muted,
        rate: bili.rate,
        sleepRemaining: bili.sleep,
        pauseAfterCurrent: bili.afterCurrent,
        queueCount: bili.queueLen,
        biliSong: song,
        qualityText: qualityText,
        quality: bili.quality,
        servedQuality: served,
        offline: bili.offline,
        downgraded: !bili.offline &&
            served != null &&
            bili.quality != BiliAudioQuality.auto &&
            served != bili.quality,
      );
    }

    final bar = _buildBar(context, vm);
    if (!widget.publishTray) return bar;
    return TrayPlaybackBinding(
      sessionId: 'bilimusic-player',
      module: AppModule.biliMusic,
      snapshot: _traySnapshot,
      execute: _executeTray,
      child: bar,
    );
  }

  Widget _buildBar(BuildContext context, _MiniVm vm) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);

    void doToggle() {
      if (vm.localMode) {
        unawaited(ref.read(musicPlayerProvider.notifier).toggle());
      } else {
        unawaited(ref.read(biliMusicPlaybackProvider.notifier).toggle());
      }
    }

    void doPrev() {
      if (vm.localMode) {
        unawaited(ref.read(musicPlayerProvider.notifier).previous());
      } else {
        unawaited(ref.read(biliMusicPlaybackProvider.notifier).previous());
      }
    }

    void doNext() {
      if (vm.localMode) {
        unawaited(ref.read(musicPlayerProvider.notifier).next());
      } else {
        unawaited(ref.read(biliMusicPlaybackProvider.notifier).next());
      }
    }

    void doCycleMode() {
      if (vm.localMode) {
        ref.read(musicPlayerProvider.notifier).cycleMode();
      } else {
        ref.read(biliMusicPlaybackProvider.notifier).cycleMode();
      }
    }

    void doToggleFav() {
      if (vm.localMode && vm.lxTrack != null) {
        unawaited(ref.read(musicFavouritesProvider.notifier).toggle(vm.lxTrack!));
      } else if (vm.biliSong != null) {
        final added = ref.read(biliMusicLibraryProvider.notifier).toggleFavorite(vm.biliSong!);
        showDsToast(
          context: context,
          title: added ? t.bilimusic.likeLocalAdded : t.bilimusic.likeLocalRemoved,
          status: added ? DsStatus.success : DsStatus.neutral,
        );
      }
    }

    Future<void> doSetVolume(double value) async {
      if (vm.localMode) {
        await ref.read(musicPlayerProvider.notifier).setVolume(value);
        if (vm.muted && value > 0) await ref.read(musicPlayerProvider.notifier).setMuted(muted: false);
      } else {
        await ref.read(biliMusicPlaybackProvider.notifier).setVolume(value);
        if (vm.muted && value > 0) await ref.read(biliMusicPlaybackProvider.notifier).setMuted(muted: false);
      }
    }

    void doToggleMute() {
      if (vm.localMode) {
        unawaited(ref.read(musicPlayerProvider.notifier).setMuted(muted: !vm.muted));
      } else {
        unawaited(ref.read(biliMusicPlaybackProvider.notifier).setMuted(muted: !vm.muted));
      }
    }

    Future<void> doSetRate(double rate) async {
      if (vm.localMode) {
        await ref.read(musicPlayerProvider.notifier).setRate(rate);
      } else {
        await ref.read(biliMusicPlaybackProvider.notifier).setRate(rate);
      }
    }

    void doSetMode(BiliPlayMode mode) {
      if (vm.localMode) {
        ref.read(musicPlayerProvider.notifier).setMode(_toAudioPlayMode(mode));
      } else {
        ref.read(biliMusicPlaybackProvider.notifier).setMode(mode);
      }
    }

    void doSetSleepMinutes(int minutes) {
      final duration = minutes == 0 ? null : Duration(minutes: minutes);
      if (vm.localMode) {
        ref.read(musicPlayerProvider.notifier).setSleepTimer(duration);
        if (minutes == 0) ref.read(musicPlayerProvider.notifier).setPauseAfterCurrentTrack(enabled: false);
      } else {
        ref.read(biliMusicPlaybackProvider.notifier).setSleepTimer(duration);
      }
    }

    void doSetPauseAfterCurrent(bool enabled) {
      if (vm.localMode) {
        ref.read(musicPlayerProvider.notifier).setPauseAfterCurrentTrack(enabled: enabled);
      } else {
        ref.read(biliMusicPlaybackProvider.notifier).setPauseAfterCurrentTrack(enabled: enabled);
      }
    }

    Widget playDisc() {
      return SizedBox(
        width: 42,
        height: 44,
        child: Center(
          child: DsPressable(
            onPressed: vm.loading ? null : doToggle,
            semanticLabel: vm.playing ? t.player.pause : t.player.play,
            builder: (context, states, _) {
              final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
              final motion = DsTheme.motionOf(context);
              return DsFocusRing(
                focused: states.contains(WidgetState.focused),
                borderRadius: BorderRadius.circular(999),
                child: AnimatedScale(
                  scale: states.contains(WidgetState.pressed) ? 0.94 : lit ? 1.06 : 1,
                  duration: motion.moveDuration,
                  curve: motion.moveCurve,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: colors.accent),
                    child: Center(
                      child: vm.loading
                          ? const DsSpinner()
                          : DsIcon(
                              vm.playing ? DsIcons.pause : DsIcons.play,
                              size: 17,
                              color: colors.onAccent,
                            ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    Widget iconVerb(DsIconData icon, String label, VoidCallback? onPressed, {Color? tint, bool selected = false}) {
      return SizedBox(
        width: 40,
        height: 44,
        child: Center(
          child: DsTooltip(
            message: label,
            excludeFromSemantics: true,
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: label,
              onPressed: onPressed,
              icon: DsIcon(icon, size: 16, color: tint),
            ),
          ),
        ),
      );
    }

    Widget qualityPill() {
      if (vm.offline) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6, vertical: 3),
          decoration: DsBoxDecoration(
            color: colors.success.tint,
            borderRadius: BorderRadius.circular(theme.radii.control(6)),
          ),
          child: Text(t.bilimusic.downloadedBadge, style: theme.typography.caption.copyWith(color: colors.success.text)),
        );
      }
      final playback = ref.read(biliMusicPlaybackProvider);
      final tiers = biliQualityMenuTiers(playback);
      return DsMenuAnchor(
        semanticLabel: t.bilimusic.qualityLabel,
        align: DsAlign.end,
        items: [
          for (final tier in tiers)
            DsMenuItem(
              checked: tier == vm.quality,
              label: Text(biliQualityLabel(t, tier)),
              onPressed: () => unawaited(ref.read(biliMusicPlaybackProvider.notifier).setQuality(tier)),
            ),
        ],
        builder: (context, menu, _) => DsTooltip(
          message: vm.downgraded && vm.servedQuality != null
              ? t.bilimusic.qualityDowngraded(
                  requested: biliQualityLabel(t, vm.quality),
                  served: biliQualityLabel(t, vm.servedQuality!),
                )
              : biliQualityLabel(t, vm.servedQuality ?? vm.quality),
          excludeFromSemantics: true,
          child: DsPressable(
            onPressed: menu.toggle,
            semanticLabel: t.bilimusic.qualityLabel,
            builder: (context, states, _) => Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: 3),
              decoration: DsBoxDecoration(
                color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                    ? colors.hover
                    : colors.control,
                borderRadius: BorderRadius.circular(theme.radii.control(6)),
              ),
              child: Text(
                vm.qualityText,
                maxLines: 1,
                style: theme.typography.caption.copyWith(fontWeight: FontWeight.w700, color: colors.text),
              ),
            ),
          ),
        ),
      );
    }

    Widget volumeInline(double sliderWidth) {
      final effective = vm.muted ? 0.0 : vm.volume;
      return SizedBox(
        width: 36 + 4 + sliderWidth,
        height: 44,
        child: Row(
          children: [
            SizedBox(
              width: 36,
              child: DsTooltip(
                message: vm.muted ? t.player.unmute : t.player.mute,
                excludeFromSemantics: true,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: vm.muted ? t.player.unmute : t.player.mute,
                  onPressed: doToggleMute,
                  icon: DsIcon(
                    effective <= 0.001 ? DsIcons.volumeX : effective < 0.5 ? DsIcons.volume1 : DsIcons.volume2,
                    size: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            SizedBox(
              width: sliderWidth,
              child: DsSlider(
                value: effective.clamp(0.0, 1.0),
                semanticLabel: t.player.volume,
                semanticFormatter: (value) => '${(value * 100).round()}%',
                onChanged: (value) => unawaited(doSetVolume(value)),
              ),
            ),
          ],
        ),
      );
    }

    Widget inlineWidgetFor(_MiniVerb verb) => switch (verb) {
      _MiniVerb.play => playDisc(),
      _MiniVerb.prev => iconVerb(DsIcons.skipBack, t.bilimusic.previous, vm.canPrev ? doPrev : null),
      _MiniVerb.next => iconVerb(DsIcons.skipForward, t.bilimusic.next, vm.canNext ? doNext : null),
      _MiniVerb.mode => iconVerb(vm.modeIcon, vm.modeLabel, doCycleMode),
      _MiniVerb.queue => iconVerb(
        DsIcons.listMusic,
        '${t.bilimusic.queue} (${vm.queueCount})',
        () => unawaited(biliOpenQueuePanel(context, bottomClearance: kBiliMiniBarHeight)),
      ),
      _MiniVerb.like => iconVerb(
        DsIcons.heart,
        vm.fav ? t.bilimusic.unlikeLocal : t.bilimusic.likeLocal,
        doToggleFav,
        tint: vm.fav ? colors.danger.fill : null,
      ),
      _MiniVerb.quality => qualityPill(),
      _MiniVerb.comments => iconVerb(
        DsIcons.messageCircle,
        t.vod.comments,
        vm.biliSong == null ? null : () => unawaited(_openBiliCommentsForSong(vm.biliSong!)),
      ),
      _MiniVerb.eq => iconVerb(
        DsIcons.waves,
        t.bilimusic.effectsTitle,
        () => unawaited(biliOpenEqQuickSheet(context, bottomClearance: kBiliMiniBarHeight)),
      ),
      _MiniVerb.volume => volumeInline(64),
      _MiniVerb.rate => const SizedBox.shrink(),
      _MiniVerb.sleep => const SizedBox.shrink(),
      _MiniVerb.download => const SizedBox.shrink(),
      _MiniVerb.addToPlaylist => const SizedBox.shrink(),
      _MiniVerb.lyrics => iconVerb(
        DsIcons.captions,
        t.bilimusic.stageLyrics,
        () => unawaited(context.push(RouteNames.biliMusicPlayer)),
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SizedBox(
        height: kBiliMiniBarHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _MiniSeekRail(
              localMode: vm.localMode,
              onSeek: (at) => _seekActive(vm, at),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final barW = box.maxWidth;
                  final pad = barW < 720 ? 10.0 : 16.0;

                  final transport = <_MiniVerb>[
                    if (barW < 460) ...[
                      _MiniVerb.play,
                      if (barW >= 360) _MiniVerb.next,
                    ] else if (barW < 600) ...[
                      _MiniVerb.prev,
                      _MiniVerb.play,
                      _MiniVerb.next,
                    ] else if (barW < 720) ...[
                      _MiniVerb.prev,
                      _MiniVerb.play,
                      _MiniVerb.next,
                    ] else ...[
                      _MiniVerb.mode,
                      _MiniVerb.prev,
                      _MiniVerb.play,
                      _MiniVerb.next,
                      _MiniVerb.queue,
                    ],
                  ];

                  final right = <_MiniVerb>[
                    if (barW >= 600 && barW < 720) ...[
                      if (barW >= 640) _MiniVerb.queue,
                    ] else if (barW >= 720 && barW < 840) ...[
                      _MiniVerb.like,
                      if (!vm.localMode && !vm.offline) _MiniVerb.quality,
                      _MiniVerb.eq,
                    ] else if (barW >= 840 && barW < 960) ...[
                      _MiniVerb.like,
                      if (!vm.localMode && !vm.offline) _MiniVerb.quality,
                      _MiniVerb.eq,
                      _MiniVerb.volume,
                    ] else if (barW >= 960) ...[
                      _MiniVerb.like,
                      if (!vm.localMode && !vm.offline) _MiniVerb.quality,
                      if (!vm.localMode) _MiniVerb.comments,
                      _MiniVerb.eq,
                      _MiniVerb.volume,
                    ],
                  ];

                  final inlineSet = {...transport, ...right};
                  final allMoreCandidates = <_MiniVerb>[
                    _MiniVerb.like,
                    _MiniVerb.queue,
                    if (!vm.localMode && !vm.offline) _MiniVerb.quality,
                    _MiniVerb.volume,
                    _MiniVerb.mode,
                    _MiniVerb.rate,
                    _MiniVerb.eq,
                    _MiniVerb.sleep,
                    if (!vm.localMode) ...[
                      _MiniVerb.comments,
                      _MiniVerb.lyrics,
                      _MiniVerb.download,
                      _MiniVerb.addToPlaylist,
                    ],
                    _MiniVerb.prev,
                  ];
                  final moreIds = <_MiniVerb>[
                    for (final id in allMoreCandidates)
                      if (!inlineSet.contains(id)) id,
                  ];

                  // Only one `volume` slider row inside More even when inline elsewhere.
                  final moreRows = <_MiniVerb>[
                    for (final id in moreIds)
                      if (id != _MiniVerb.play) id,
                  ];

                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: pad),
                    child: Row(
                      children: [
                        Expanded(
                          child: _MiniLead(
                            vm: vm,
                            onOpenStage: () => _openPlayerStage(vm),
                          ),
                        ),
                        if (transport.isNotEmpty || right.isNotEmpty) const SizedBox(width: DsSpace.s8),
                        for (final verb in transport) inlineWidgetFor(verb),
                        for (final verb in right)
                          if (verb == _MiniVerb.volume && barW >= 960) volumeInline(88) else inlineWidgetFor(verb),
                        if (moreRows.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          SizedBox(
                            width: 40,
                            height: 44,
                            child: Center(
                              child: DsButton.icon(
                                variant: DsButtonVariant.ghost,
                                size: DsSize.sm,
                                semanticLabel: t.common.more,
                                icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
                                onPressed: () => unawaited(_showMoreSheet(
                                  moreRows,
                                  callbacks: _MiniMoreCallbacks(
                                    setVolume: doSetVolume,
                                    toggleMute: doToggleMute,
                                    setRate: doSetRate,
                                    setMode: doSetMode,
                                    setSleepMinutes: doSetSleepMinutes,
                                    setPauseAfterCurrent: doSetPauseAfterCurrent,
                                    prev: doPrev,
                                  ),
                                )),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openBiliCommentsForSong(BiliSong song) async {
    final t = context.t;
    await showAppPanel<void>(
      context: context,
      builder: (panelContext) => AppPanel(
        title: Text(t.vod.comments),
        bottomClearance: kBiliMiniBarHeight,
        scrollable: false,
        minChildHeight: 0,
        child: BiliSongCommentsPanel(bvid: song.bvid, initialAid: song.aid, upMid: song.upMid),
      ),
    );
  }

  Future<void> _showMoreSheet(List<_MiniVerb> moreIds, {required _MiniMoreCallbacks callbacks}) {
    return showAppPanel<void>(
      context: context,
      builder: (panelContext) => AppPanel(
        title: Text(context.t.common.more),
        minChildHeight: 0,
        bottomClearance: kBiliMiniBarHeight,
        child: _MiniMoreBody(
          ids: moreIds,
          hostContext: context,
          hostRef: ref,
          onCloseSheet: () {
            if (panelContext.mounted) Navigator.of(panelContext).pop();
          },
          callbacks: callbacks,
        ),
      ),
    );
  }
}

final class _MiniMoreCallbacks {
  const _MiniMoreCallbacks({
    required this.setVolume,
    required this.toggleMute,
    required this.setRate,
    required this.setMode,
    required this.setSleepMinutes,
    required this.setPauseAfterCurrent,
    required this.prev,
  });

  final Future<void> Function(double) setVolume;
  final VoidCallback toggleMute;
  final Future<void> Function(double) setRate;
  final void Function(BiliPlayMode) setMode;
  final void Function(int minutes) setSleepMinutes;
  final void Function(bool) setPauseAfterCurrent;
  final VoidCallback prev;
}

final class _MiniLead extends StatelessWidget {
  const _MiniLead({required this.vm, required this.onOpenStage});

  final _MiniVm vm;
  final VoidCallback onOpenStage;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final biliCover = vm.biliSong?.cover ?? '';
    final cover = vm.localMode && vm.lxTrack != null
        ? SizedBox(
            width: 52,
            height: 36,
            child: Center(child: MusicArtwork(track: vm.lxTrack!, side: 34)),
          )
        : SizedBox(
            width: 52,
            height: 36,
            child: Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: SizedBox(
                  width: 48,
                  height: 27,
                  child: biliCover.trim().isNotEmpty
                      ? DsImage(
                          image: cachedImage(biliCover, policy: ImageCachePolicies.videoCover),
                          width: 48,
                          height: 27,
                          semanticLabel: vm.title,
                          fallback: ColoredBox(color: colors.control),
                        )
                      : ColoredBox(
                          color: colors.control,
                          child: Center(child: DsIcon(DsIcons.music, size: 14, color: colors.textMuted)),
                        ),
                ),
              ),
            ),
          );

    return DsPressable(
      onPressed: onOpenStage,
      semanticLabel: vm.title,
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return DsFocusRing(
          focused: states.contains(WidgetState.focused),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 46,
            decoration: DsBoxDecoration(
              color: lit ? colors.hover : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                cover,
                const SizedBox(width: DsSpace.s8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 1,
                    children: [
                      Text(
                        vm.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.body.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        vm.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(
                          color: vm.hasLyricSub ? colors.accentText : colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Independent 10px seek row at the bar's top edge. Its hit target never
/// extends below y=10, so covers and buttons below are never overlapped.
final class _MiniSeekRail extends ConsumerStatefulWidget {
  const _MiniSeekRail({required this.localMode, required this.onSeek});

  final bool localMode;
  final void Function(Duration) onSeek;

  @override
  ConsumerState<_MiniSeekRail> createState() => _MiniSeekRailState();
}

final class _MiniSeekRailState extends ConsumerState<_MiniSeekRail> {
  double? _drag;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final Duration pos;
    final Duration dur;
    if (widget.localMode) {
      final s = ref.watch(musicPlayerProvider.select((s) => (pos: s.position, dur: s.duration)));
      pos = s.pos;
      dur = s.dur;
    } else {
      final s = ref.watch(biliMusicPlaybackProvider.select((s) => (pos: s.position, dur: s.duration)));
      pos = s.pos;
      dur = s.dur;
    }
    final totalMs = dur.inMilliseconds;
    final progress = totalMs > 0 ? (pos.inMilliseconds / totalMs).clamp(0.0, 1.0) : 0.0;
    final shown = _drag ?? progress;

    void commitRatio(double ratio) {
      if (totalMs <= 0) return;
      widget.onSeek(Duration(milliseconds: (totalMs * ratio.clamp(0.0, 1.0)).round()));
    }

    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        return Semantics(
          label: context.t.player.progress,
          value: pos.toString(),
          onIncrease: totalMs > 0 ? () => widget.onSeek(pos + const Duration(seconds: 2)) : null,
          onDecrease: totalMs > 0 ? () => widget.onSeek(pos - const Duration(seconds: 2)) : null,
          child: Focus(
            canRequestFocus: totalMs > 0,
            onFocusChange: (focused) => setState(() => _focused = focused),
            onKeyEvent: (node, event) {
              if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
              final key = event.logicalKey;
              if (key == LogicalKeyboardKey.arrowLeft && totalMs > 0) {
                widget.onSeek(pos - const Duration(seconds: 2));
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.arrowRight && totalMs > 0) {
                widget.onSeek(pos + const Duration(seconds: 2));
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) {
                if (w <= 0) return;
                commitRatio(details.localPosition.dx / w);
              },
              onHorizontalDragUpdate: (details) {
                if (w <= 0) return;
                setState(() => _drag = (details.localPosition.dx / w).clamp(0.0, 1.0));
              },
              onHorizontalDragEnd: (details) {
                final ratio = _drag;
                setState(() => _drag = null);
                if (ratio != null) commitRatio(ratio);
              },
              onHorizontalDragCancel: () => setState(() => _drag = null),
              child: SizedBox(
                height: _kSeekRowHeight,
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        height: 3,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColoredBox(color: colors.border.withValues(alpha: _focused ? 1 : 0.55)),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: shown.clamp(0.0, 1.0),
                                child: ColoredBox(color: colors.accent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

final class _MiniMoreBody extends ConsumerWidget {
  const _MiniMoreBody({
    required this.ids,
    required this.hostContext,
    required this.hostRef,
    required this.onCloseSheet,
    required this.callbacks,
  });

  final List<_MiniVerb> ids;

  /// Mini bar page context / ref — outlive the More sheet, so actions that
  /// close the sheet run safely afterwards.
  final BuildContext hostContext;
  final WidgetRef hostRef;
  final VoidCallback onCloseSheet;
  final _MiniMoreCallbacks callbacks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final backend = ref.watch(biliMusicActiveBackendProvider);
    final bili = ref.watch(biliMusicPlaybackProvider);
    final lx = ref.watch(musicPlayerProvider);
    final local = lx.track != null && (lx.playing || backend == BiliMusicBackend.lxLocal);
    final song = local ? null : bili.song;
    final localFavList = ref.watch(musicFavouritesProvider);
    final library = ref.watch(biliMusicLibraryProvider);

    void closeThen(VoidCallback verb) {
      onCloseSheet();
      unawaited(Future<void>.microtask(() {
        if (hostContext.mounted) verb();
      }));
    }

    Widget? volumeRow;
    final rows = <Widget>[];
    for (final id in ids) {
      switch (id) {
        case _MiniVerb.volume:
          final effective = local ? (lx.muted ? 0.0 : lx.volume) : (bili.muted ? 0.0 : bili.volume);
          final muted = local ? lx.muted : bili.muted;
          volumeRow = Padding(
            padding: const EdgeInsets.symmetric(vertical: DsSpace.s6),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: muted ? t.player.unmute : t.player.mute,
                  onPressed: callbacks.toggleMute,
                  icon: DsIcon(muted ? DsIcons.volumeX : DsIcons.volume2, size: 16),
                ),
                Expanded(
                  child: DsSlider(
                    value: effective.clamp(0.0, 1.0),
                    semanticLabel: t.player.volume,
                    semanticFormatter: (value) => '${(value * 100).round()}%',
                    onChanged: (value) => unawaited(callbacks.setVolume(value)),
                  ),
                ),
                SizedBox(
                  width: 38,
                  child: Text(
                    '${(effective * 100).round()}%',
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
                  ),
                ),
              ],
            ),
          );
        case _MiniVerb.like:
          final track = lx.track;
          final liked = local
              ? track != null && localFavList.any((e) => musicTrackKey(e) == musicTrackKey(track))
              : song != null && library.isFavorite(song);
          rows.add(
            DsListRow(
              leading: const DsIcon(DsIcons.heart),
              title: Text(t.bilimusic.likeLocal),
              trailing: liked ? DsIcon(DsIcons.check, size: 16, color: colors.accentText) : null,
              onPressed: () {
                if (local && track != null) {
                  unawaited(ref.read(musicFavouritesProvider.notifier).toggle(track));
                } else if (song != null) {
                  ref.read(biliMusicLibraryProvider.notifier).toggleFavorite(song);
                }
              },
            ),
          );
        case _MiniVerb.queue:
          rows.add(
            DsListRow(
              leading: const DsIcon(DsIcons.listMusic),
              title: Text('${t.bilimusic.queue} (${local ? lx.queueLength : bili.queue.length})'),
              onPressed: () => closeThen(() => unawaited(biliOpenQueuePanel(hostContext, bottomClearance: kBiliMiniBarHeight))),
            ),
          );
        case _MiniVerb.quality:
          if (local || bili.offline) break;
          final tiers = biliQualityMenuTiers(bili);
          rows.add(
            DsListRow(
              leading: const DsIcon(DsIcons.audioLines),
              title: Text(t.bilimusic.qualityLabel),
              trailing: SizedBox(
                width: 136,
                child: DsSelect<BiliAudioQuality>(
                  value: tiers.contains(bili.quality) ? bili.quality : tiers.first,
                  options: [for (final tier in tiers) DsSelectOption(value: tier, label: biliQualityLabel(t, tier))],
                  onChanged: (value) {
                    if (value != null) unawaited(ref.read(biliMusicPlaybackProvider.notifier).setQuality(value));
                  },
                ),
              ),
            ),
          );
        case _MiniVerb.mode:
          final currentMode = local ? biliModeOfAudioPlayMode(lx.mode) : bili.mode;
          rows.add(
            DsListRow(
              leading: DsIcon(biliPlayModeIcon(currentMode)),
              title: Text(t.bilimusic.settingsDefaultPlayMode),
              trailing: SizedBox(
                width: 126,
                child: DsSelect<BiliPlayMode>(
                  value: currentMode,
                  options: [
                    for (final mode in BiliPlayMode.values)
                      DsSelectOption(value: mode, label: biliPlayModeLabel(t, mode)),
                  ],
                  onChanged: (value) {
                    if (value != null) callbacks.setMode(value);
                  },
                ),
              ),
            ),
          );
        case _MiniVerb.rate:
          final rate = local ? lx.rate : bili.rate;
          rows.add(
            DsListRow(
              leading: const DsIcon(DsIcons.gauge),
              title: Text(t.bilimusic.rateLabel),
              trailing: SizedBox(
                width: 108,
                child: DsSelect<double>(
                  value: kMusicRates.contains(rate) ? rate : 1,
                  options: [for (final r in kMusicRates) DsSelectOption(value: r, label: playerRateLabel(r))],
                  onChanged: (value) {
                    if (value != null) unawaited(callbacks.setRate(value));
                  },
                ),
              ),
            ),
          );
        case _MiniVerb.eq:
          rows.add(
            DsListRow(
              leading: const DsIcon(DsIcons.waves),
              title: Text(t.bilimusic.effectsTitle),
              onPressed: () => closeThen(() => unawaited(biliOpenEqQuickSheet(hostContext, bottomClearance: kBiliMiniBarHeight))),
            ),
          );
        case _MiniVerb.sleep:
          final remaining = local ? lx.sleepTimerEndsAt?.difference(DateTime.now()) : bili.sleepRemaining;
          final after = local ? lx.pauseAfterCurrentTrack : bili.pauseAfterCurrent;
          final currentVal = after
              ? -1
              : remaining == null || remaining <= Duration.zero
              ? 0
              : (remaining.inMilliseconds / 60000).ceil();
          rows.add(
            DsListRow(
              leading: const DsIcon(DsIcons.timer),
              title: Text(t.bilimusic.sleepTimer),
              trailing: SizedBox(
                width: 136,
                child: DsSelect<int>(
                  value: {0, -1, ...kMusicSleepMinutes}.contains(currentVal) ? currentVal : 0,
                  options: [
                    DsSelectOption(value: 0, label: t.bilimusic.sleepOff),
                    DsSelectOption(value: -1, label: t.bilimusic.sleepAfterCurrent),
                    for (final m in kMusicSleepMinutes)
                      DsSelectOption(value: m, label: t.bilimusic.sleepMinutes(minutes: m)),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    if (value == -1) {
                      callbacks.setPauseAfterCurrent(true);
                    } else {
                      callbacks.setSleepMinutes(value);
                    }
                  },
                ),
              ),
            ),
          );
        case _MiniVerb.comments:
          if (song == null) break;
          final bSong = song;
          rows.add(
            DsListRow(
              leading: const DsIcon(DsIcons.messageCircle),
              title: Text(t.vod.comments),
              onPressed: () => closeThen(() => unawaited(_openSongComments(hostContext, bSong))),
            ),
          );
        case _MiniVerb.lyrics:
          rows.add(
            DsListRow(
              leading: const DsIcon(DsIcons.captions),
              title: Text(t.bilimusic.stageLyrics),
              onPressed: () => closeThen(() => unawaited(hostContext.push(RouteNames.biliMusicPlayer))),
            ),
          );
        case _MiniVerb.download:
          if (song == null) break;
          final bSong = song;
          rows.add(
            DsListRow(
              leading: const DsIcon(DsIcons.download),
              title: Text(t.bilimusic.download),
              onPressed: () => closeThen(() => unawaited(biliDownloadSongsWithToast(hostContext, hostRef, [bSong]))),
            ),
          );
        case _MiniVerb.addToPlaylist:
          if (song == null) break;
          final bSong = song;
          rows.add(
            DsListRow(
              leading: const DsIcon(DsIcons.listPlus),
              title: Text(t.bilimusic.addToPlaylist),
              onPressed: () => closeThen(() => unawaited(biliShowAddToPlaylistDialog(hostContext, hostRef, [bSong]))),
            ),
          );
        case _MiniVerb.prev:
          rows.add(
            DsListRow(
              leading: const DsIcon(DsIcons.skipBack),
              title: Text(t.bilimusic.previous),
              onPressed: callbacks.prev,
            ),
          );
        case _MiniVerb.play:
        case _MiniVerb.next:
          break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        ?volumeRow,
        if (rows.isNotEmpty) DsListSection(children: rows),
      ],
    );
  }

  Future<void> _openSongComments(BuildContext context, BiliSong song) async {
    await showAppPanel<void>(
      context: context,
      builder: (panelContext) => AppPanel(
        title: Text(context.t.vod.comments),
        bottomClearance: kBiliMiniBarHeight,
        scrollable: false,
        minChildHeight: 0,
        child: BiliSongCommentsPanel(bvid: song.bvid, initialAid: song.aid, upMid: song.upMid),
      ),
    );
  }
}
