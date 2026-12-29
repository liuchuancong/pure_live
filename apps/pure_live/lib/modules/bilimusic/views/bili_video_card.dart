import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show VodVideo;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/views/bili_row_menu.dart';
import 'package:pure_live/modules/bilimusic/views/bili_song_menu_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart' show biliFormatClock;
import 'package:pure_live/modules/bilimusic/views/bilimusic_video_actions.dart';
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/shared.dart' show RoomCoverChip, cachedImage;
import 'package:pure_live/shared/utils/audience_format.dart' show AudienceFormat;

/// B站音乐作品 16:9 卡（按规格 02 §4 与 03 §1.2）：
/// - 精确 `16:9` 横封面 `BoxFit.cover`，封面失败用模块低调底色 + 音符图标；
/// - 左上至多 1 枚角标（榜单奖牌或「离线」二选一），右上 `⋮`，右下时长；
/// - 中央播放圆盘是封面上层独立热区，显式绑定 `onPlay`、命中测试天然不冒泡；
/// - 点封面与信息块打开 **作品详情页**（`/bilimusic/video/:bvid`），不再误当播放；
/// - 标题固定 2 行（随 textScale 缩放一次），元信息行 `UP主 · 播放数`；
/// - 右键 / 长按 / `⋮` 共用 `buildBiliSongMenuActions` 一份菜单。
final class BiliMusicVideoCard extends ConsumerWidget {
  const BiliMusicVideoCard({
    required this.video,
    required this.playing,
    required this.offline,
    required this.contextList,
    this.badge,
    super.key,
  });

  final VodVideo video;
  final bool playing;
  final bool offline;
  final List<VodVideo> contextList;
  final Widget? badge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final isTv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    final bvid = video.bvid ?? video.id;
    final coverUrl = (video.coverUrl ?? '').trim();
    final upRaw = (video.uploader ?? '').trim();
    final uploader = upRaw.isEmpty ? 'Bilibili' : upRaw;
    final playCount = video.playCount;
    final metadata = playCount != null && playCount > 0 ? '$uploader · ${AudienceFormat.format(playCount)}' : uploader;

    final quickSong = biliQuickSongOf(video);
    final isFav = ref.watch(biliMusicLibraryProvider.select((lib) => lib.isFavorite(quickSong)));
    final menuActions = buildBiliSongMenuActions(
      context,
      ref,
      song: quickSong,
      favorite: isFav,
      offline: offline,
      includePlayNow: true,
      onPlayNow: () => unawaited(biliPlayVideo(context, ref, video, contextList: contextList)),
      includeFullVideo: true,
    );

    void openDetail() => biliOpenWorkDetail(context, bvid);

    // Compute 2-line title extent from textScale once (no double scaling).
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final baseFont = theme.typography.body.fontSize ?? 14;
    final titleLineHeight = theme.typography.body.height ?? 1.35;
    final twoLineExtent = (baseFont * scale * titleLineHeight * 2) + 2;

    final image = coverUrl.isEmpty ? null : cachedImage(coverUrl, policy: ImageCachePolicies.videoCover);
    final fallback = ColoredBox(
      color: colors.control,
      child: Center(child: DsIcon(DsIcons.music, size: 26, color: colors.textMuted)),
    );
    final playSide = isTv ? 48.0 : 42.0;
    final cornerSide = isTv ? 44.0 : 36.0;

    return Container(
      decoration: DsBoxDecoration(
        color: playing ? colors.accentTint : colors.surface,
        borderRadius: BorderRadius.circular(theme.radii.card),
        shadows: [DsShadow.innerRing(playing ? colors.accent : colors.border)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(theme.radii.card)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DsPressable(
                    onPressed: openDetail,
                    builder: (context, states, _) {
                      final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                      return AnimatedScale(
                        scale: lit ? 1.03 : 1,
                        duration: DsTheme.motionOf(context).moveDuration,
                        curve: DsTheme.motionOf(context).moveCurve,
                        child: image == null
                            ? fallback
                            : LayoutBuilder(
                                builder: (context, box) => DsImage(
                                  image: image,
                                  width: box.maxWidth,
                                  height: box.maxHeight,
                                  semanticLabel: video.title,
                                  fallback: fallback,
                                ),
                              ),
                      );
                    },
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [OnVideoColors.ground.withValues(alpha: 0), OnVideoColors.ground],
                            stops: const [0.55, 1],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (badge != null)
                    PositionedDirectional(start: DsSpace.s8, top: DsSpace.s8, child: badge!)
                  else if (offline)
                    PositionedDirectional(
                      start: DsSpace.s8,
                      top: DsSpace.s8,
                      child: RoomCoverChip(text: t.bilimusic.downloadedBadge),
                    ),
                  PositionedDirectional(
                    end: DsSpace.s8,
                    top: DsSpace.s8,
                    child: _CardCornerMenuButton(actions: menuActions, semanticLabel: t.common.more, side: cornerSide),
                  ),
                  if (video.duration != null && video.duration! > Duration.zero)
                    PositionedDirectional(
                      end: DsSpace.s8,
                      bottom: DsSpace.s8,
                      child: RoomCoverChip(text: biliFormatClock(video.duration!.inMilliseconds), compact: true),
                    ),
                  Center(
                    child: _CoverPlayButton(
                      side: playSide,
                      playing: playing,
                      bvid: bvid,
                      semanticLabel: t.player.play,
                      onPressed: () => unawaited(biliPlayVideo(context, ref, video, contextList: contextList)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          DsPressable(
            onPressed: openDetail,
            builder: (context, states, _) => Container(
              color: states.contains(WidgetState.hovered) ? colors.hover : null,
              padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s4,
                children: [
                  SizedBox(
                    height: twoLineExtent,
                    child: Text(
                      video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: playing ? colors.accentText : colors.text,
                        height: titleLineHeight,
                      ),
                    ),
                  ),
                  Text(
                    metadata,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _CoverPlayButton extends ConsumerWidget {
  const _CoverPlayButton({
    required this.side,
    required this.playing,
    required this.bvid,
    required this.semanticLabel,
    required this.onPressed,
  });

  final double side;
  final bool playing;
  final String bvid;
  final String semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(biliSongActionBusyProvider.select((set) => set.contains(bvid)));
    return SizedBox(
      width: side,
      height: side,
      child: DsPressable(
        onPressed: busy ? null : onPressed,
        semanticLabel: semanticLabel,
        builder: (context, states, _) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          final motion = DsTheme.motionOf(context);
          return DsFocusRing(
            focused: states.contains(WidgetState.focused),
            borderRadius: BorderRadius.circular(999),
            child: AnimatedScale(
              scale: states.contains(WidgetState.pressed)
                  ? 0.94
                  : lit
                  ? 1.08
                  : 1,
              duration: motion.moveDuration,
              curve: motion.moveCurve,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: lit ? DsTheme.colorsOf(context).accent : OnVideoColors.solidBar.withValues(alpha: 0.86),
                  border: Border.all(color: OnVideoColors.foreground.withValues(alpha: 0.85), width: 1.5),
                ),
                child: Center(
                  child: busy
                      ? const SizedBox(width: 18, height: 18, child: DsSpinner())
                      : DsIcon(
                          playing ? DsIcons.audioLines : DsIcons.play,
                          size: side * 0.44,
                          color: OnVideoColors.foreground,
                        ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

final class _CardCornerMenuButton extends StatelessWidget {
  const _CardCornerMenuButton({required this.actions, required this.semanticLabel, required this.side});

  final List<BiliRowMenuAction> actions;
  final String semanticLabel;
  final double side;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();

    Widget trigger(VoidCallback onTap) => SizedBox(
      width: side,
      height: side,
      child: Center(
        child: DsButton.icon(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          semanticLabel: semanticLabel,
          style: DsButtonStyle(
            height: side,
            padding: EdgeInsets.zero,
            background: OnVideoColors.dimLight,
            foreground: OnVideoColors.foreground,
          ),
          icon: const DsIcon(DsIcons.ellipsisVertical, size: 16, color: OnVideoColors.foreground),
          onPressed: onTap,
        ),
      ),
    );

    if (biliIsTouchPlatform()) {
      return trigger(() => biliShowMenuPanel(context, title: semanticLabel, actions: actions));
    }
    return DsMenuAnchor(
      semanticLabel: semanticLabel,
      align: DsAlign.end,
      items: biliDsMenuItems(actions),
      builder: (context, menu, _) => trigger(menu.toggle),
    );
  }
}
