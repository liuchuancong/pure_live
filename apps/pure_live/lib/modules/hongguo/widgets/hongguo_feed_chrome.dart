import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/motion/pl_motion.dart';
import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart' show PlayerBarButton;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/player/overlay/player_overlay.dart' show PlayerGlassPill;

/// One word of the feed's head.
typedef HongguoFeedTab = ({String value, String label});

/// The inks the feed's head reads: the on-video pair over the picture, or the
/// theme's own where the same row stands on a page surface (the wall's
/// toolbar).
final class _FeedInk {
  _FeedInk.of(BuildContext context, {required bool onVideo})
    : text = onVideo ? OnVideoColors.foreground : DsTheme.colorsOf(context).text,
      muted = onVideo ? OnVideoColors.inkMuted : DsTheme.colorsOf(context).textMuted,
      mark = onVideo ? OnVideoColors.foreground : DsTheme.colorsOf(context).accent;

  final Color text;
  final Color muted;
  final Color mark;
}

/// The feed's head, the official app's own: the way into the shell's drawer
/// where one stands, the genres as one centred run of words — the active one
/// white and underlined, the rest at four fifths — and the search. Over the
/// picture it reads in the on-video ink; on the wall's toolbar, in the
/// theme's.
final class HongguoFeedTabs extends StatelessWidget {
  const HongguoFeedTabs({
    required this.tabs,
    required this.value,
    required this.onChanged,
    required this.onSearch,
    this.onMenu,
    this.onVideo = true,
    super.key,
  });

  /// The genres in reading order.
  final List<HongguoFeedTab> tabs;

  /// The chosen genre's value.
  final String value;

  /// Picks a genre.
  final ValueChanged<String> onChanged;

  /// Opens the search.
  final VoidCallback onSearch;

  /// Opens the shell's drawer; null where no drawer stands (a desktop's
  /// sidebar is already in view).
  final VoidCallback? onMenu;

  /// Whether the row sits over the picture.
  final bool onVideo;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final motion = theme.motion;
    final ink = _FeedInk.of(context, onVideo: onVideo);
    // Over the picture the bar's own ghost buttons; on a page surface, the
    // page head's.
    Widget verb(DsIconData icon, String label, VoidCallback onPressed) => onVideo
        ? PlayerBarButton(icon: icon, size: 40, iconSize: 22, label: label, onPressed: onPressed)
        : DsButton.icon(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            icon: DsIcon(icon, size: 16),
            semanticLabel: label,
            onPressed: onPressed,
          );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s4, DsSpace.s8, DsSpace.s8),
      child: Row(
        children: [
          if (onMenu case final onMenu?) verb(DsIcons.menu, t.common.more, onMenu),
          Expanded(
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final tab in tabs)
                    DsPressable(
                      semanticLabel: tab.label,
                      selected: tab.value == value,
                      onPressed: () => onChanged(tab.value),
                      builder: (context, states, _) {
                        final active = tab.value == value;
                        final hot = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: 2),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tab.label,
                                maxLines: 1,
                                style: theme.typography.body.copyWith(
                                  color: active || hot ? ink.text : ink.muted,
                                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: DsSpace.s6),
                              // The active word's short underline; the rest
                              // keep the seat so the row never jumps.
                              AnimatedContainer(
                                duration: motion.moveDuration,
                                curve: motion.moveCurve,
                                width: active ? 20 : 0,
                                height: 3,
                                decoration: BoxDecoration(color: ink.mark, borderRadius: BorderRadius.circular(2)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
          verb(DsIcons.search, t.hongguo.navSearch, onSearch),
        ],
      ),
    );
  }
}

/// The drama's own words at the picture's bottom-left — the official app's
/// block: the danmaku switch as a small chip, the name (the door into the
/// details), the episode over the intro with its 展开, and the AI note where
/// the genre is the AI shelf's.
final class HongguoFeedInfo extends StatefulWidget {
  const HongguoFeedInfo({
    required this.title,
    required this.onOpen,
    required this.danmakuOn,
    required this.onToggleDanmaku,
    this.episodeLabel,
    this.intro = '',
    this.aiGenerated = false,
    super.key,
  });

  final String title;
  final VoidCallback onOpen;
  final bool danmakuOn;
  final VoidCallback onToggleDanmaku;
  final String? episodeLabel;
  final String intro;
  final bool aiGenerated;

  @override
  State<HongguoFeedInfo> createState() => _HongguoFeedInfoState();
}

final class _HongguoFeedInfoState extends State<HongguoFeedInfo> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final motion = PlMotion.of(context);
    final danmaku = widget.danmakuOn;
    final intro = widget.intro.trim();
    final episode = widget.episodeLabel;
    final summary = intro.isEmpty ? (episode ?? '') : (episode == null ? intro : '$episode | $intro');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s6,
      children: [
        // The danmaku switch: the reference's 弹 chip, dimmed when off.
        DsPressable(
          semanticLabel: t.hongguo.danmaku,
          selected: danmaku,
          onPressed: widget.onToggleDanmaku,
          builder: (context, states, _) => Container(
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: 2),
            decoration: BoxDecoration(
              color: danmaku ? OnVideoColors.scrim : OnVideoColors.dimLight,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: danmaku ? OnVideoColors.foreground : OnVideoColors.edge),
            ),
            child: Text(
              t.hongguo.danmaku,
              style: theme.typography.caption.copyWith(
                color: danmaku ? OnVideoColors.foreground : OnVideoColors.inkSubtle,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        // The name is the way into the details.
        DsPressable(
          semanticLabel: widget.title,
          onPressed: widget.onOpen,
          builder: (context, states, _) => Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              Flexible(
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.title.copyWith(color: OnVideoColors.foreground, fontSize: 17),
                ),
              ),
              const DsIcon(DsIcons.chevronRight, size: 18, color: OnVideoColors.foreground),
            ],
          ),
        ),
        if (summary.isNotEmpty)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: AnimatedSize(
                  duration: motion.tone,
                  curve: motion.toneCurve,
                  alignment: AlignmentDirectional.bottomStart,
                  child: Text(
                    summary,
                    maxLines: _expanded ? 3 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted, fontSize: 14, height: 1.35),
                  ),
                ),
              ),
              if (episode != null && intro.isNotEmpty)
                DsPressable(
                  semanticLabel: _expanded ? t.hongguo.collapse : t.hongguo.expand,
                  onPressed: () => setState(() => _expanded = !_expanded),
                  builder: (context, states, _) => Padding(
                    padding: const EdgeInsetsDirectional.only(start: DsSpace.s8),
                    child: Text(
                      _expanded ? t.hongguo.collapse : t.hongguo.expand,
                      style: theme.typography.caption.copyWith(
                        color: OnVideoColors.foreground,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        if (widget.aiGenerated)
          Row(
            spacing: DsSpace.s4,
            children: [
              const DsIcon(DsIcons.info, size: 12, color: OnVideoColors.inkSubtle),
              Text(
                t.hongguo.feedAiNotice,
                style: theme.typography.caption.copyWith(color: OnVideoColors.inkSubtle, fontSize: 12),
              ),
            ],
          ),
      ],
    );
  }
}

/// A progress hairline: the run in [color] over the rest of the track.
final class HongguoFeedProgress extends StatelessWidget {
  const HongguoFeedProgress({required this.value, required this.color, required this.height, super.key});

  /// How far the episode has run, 0 to 1.
  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fraction = value.isFinite ? value.clamp(0.0, 1.0) : 0.0;
    return SizedBox(
      height: height,
      child: ColoredBox(
        color: OnVideoColors.track,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: fraction,
            child: ColoredBox(
              color: color,
              child: SizedBox(height: height),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bar under the picture — the official app's way into the full player:
/// 观看完整短剧 · 全N集, the episode's own progress as a hairline under it.
final class HongguoFeedWatchBar extends StatelessWidget {
  const HongguoFeedWatchBar({required this.label, required this.onPressed, this.progress = 0, super.key});

  final String label;
  final VoidCallback onPressed;

  /// How far the episode has run, 0 to 1.
  final double progress;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: OnVideoColors.solidBar,
        border: Border(top: BorderSide(color: OnVideoColors.edge)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          DsPressable(
            semanticLabel: label,
            onPressed: onPressed,
            builder: (context, states, _) => Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16),
              color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                  ? OnVideoColors.inkHover
                  : null,
              child: Row(
                spacing: DsSpace.s8,
                children: [
                  const DsIcon(DsIcons.play, size: 16, color: OnVideoColors.foreground, fill: true),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.copyWith(
                        color: OnVideoColors.foreground,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const DsIcon(DsIcons.chevronRight, size: 18, color: OnVideoColors.inkMuted),
                ],
              ),
            ),
          ),
          HongguoFeedProgress(value: progress, color: OnVideoColors.foreground, height: 2),
        ],
      ),
    );
  }
}

/// The chrome's head once the picture is tapped — the official app's: the way
/// back over the episode's name, the pace and the more door.
final class HongguoFeedChromeTop extends StatelessWidget {
  const HongguoFeedChromeTop({
    required this.episodeLabel,
    required this.speedLabel,
    required this.onBack,
    required this.onSpeed,
    required this.onMore,
    this.onSpeedLongPress,
    this.onSpeedLongPressEnd,
    this.speedHolding = false,
    super.key,
  });

  final String episodeLabel;
  final String speedLabel;
  final VoidCallback onBack;
  final VoidCallback onSpeed;
  final VoidCallback onMore;
  final VoidCallback? onSpeedLongPress;
  final VoidCallback? onSpeedLongPressEnd;

  /// Whether a thumb is holding the pace down (the 2x hold).
  final bool speedHolding;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s4, DsSpace.s4, DsSpace.s8),
      child: Row(
        children: [
          PlayerBarButton(icon: DsIcons.arrowLeft, size: 40, iconSize: 24, label: t.common.back, onPressed: onBack),
          Expanded(
            child: Text(
              episodeLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.title.copyWith(color: OnVideoColors.foreground, fontSize: 17),
            ),
          ),
          // The pace chip: a tap opens the list, a hold runs at 2x while the
          // finger stays down — the pressable says when the hold starts, the
          // pointer lifting is heard by the listener around it.
          Listener(
            onPointerUp: (_) => onSpeedLongPressEnd?.call(),
            onPointerCancel: (_) => onSpeedLongPressEnd?.call(),
            child: DsPressable(
              semanticLabel: '${t.player.speed} $speedLabel',
              selected: speedHolding,
              onPressed: onSpeed,
              onLongPress: onSpeedLongPress,
              builder: (context, states, _) => Container(
                padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
                decoration: BoxDecoration(
                  color: speedHolding
                      ? OnVideoColors.inkPressed
                      : states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                      ? OnVideoColors.inkHover
                      : OnVideoColors.clear,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  spacing: DsSpace.s6,
                  children: [
                    const DsIcon(DsIcons.timer, size: 18, color: OnVideoColors.foreground),
                    Text(
                      speedLabel,
                      style: theme.typography.body.copyWith(
                        color: OnVideoColors.foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          PlayerBarButton(icon: DsIcons.ellipsis, size: 40, iconSize: 24, label: t.common.more, onPressed: onMore),
        ],
      ),
    );
  }
}

/// The chrome's foot — the official app's: the episode's progress in the
/// accent, the 选集 door and the way into the full window.
final class HongguoFeedChromeBottom extends StatelessWidget {
  const HongguoFeedChromeBottom({
    required this.label,
    required this.onEpisodes,
    required this.onFullscreen,
    this.progress = 0,
    super.key,
  });

  /// The 选集 door's words: 选集 · 已完结 · 全N集.
  final String label;
  final VoidCallback onEpisodes;
  final VoidCallback onFullscreen;

  /// How far the episode has run, 0 to 1.
  final double progress;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        HongguoFeedProgress(value: progress, color: colors.accent, height: 3),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s16, DsSpace.s12, DsSpace.s12, DsSpace.s12),
          child: Row(
            children: [
              Flexible(
                child: DsPressable(
                  semanticLabel: label,
                  onPressed: onEpisodes,
                  builder: (context, states, _) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
                    decoration: BoxDecoration(
                      color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                          ? OnVideoColors.inkPressed
                          : OnVideoColors.menuPlate,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: DsSpace.s8,
                      children: [
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.body.copyWith(color: OnVideoColors.foreground, fontSize: 14),
                          ),
                        ),
                        const DsIcon(DsIcons.chevronUp, size: 16, color: OnVideoColors.foreground),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              PlayerGlassPill(
                child: PlayerBarButton(
                  icon: DsIcons.maximize,
                  label: t.hongguo.feedWatchFullscreen,
                  onPressed: onFullscreen,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A shade behind a chrome row so its words read over any frame.
final class HongguoFeedScrim extends StatelessWidget {
  const HongguoFeedScrim({required this.edge, required this.child, super.key});

  /// Which edge of the picture the shade melts out of.
  final VerticalDirection edge;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: OnVideoColors.shade(edge: edge, strong: OnVideoColors.scrimDeep),
      ),
      child: child,
    );
  }
}
