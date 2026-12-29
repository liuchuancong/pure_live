import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies, ImageCachePolicy;
import 'package:pure_live/app/configuration/env.dart' show Env;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/shared.dart' show cachedImage;

/// Default information-block floor for a two-line square card.
const double kMusicCoverCardInfoExtent = 76;

/// Hover/focus lean of a cover inside its own clipped box.
const double kMusicCoverCardHoverScale = 1.04;

/// Computes the information block's height from the real text styles and
/// the current text scaler, so a 1.3–1.5x font never overflows a grid tile.
/// Both the card and the wall's `mainAxisExtent` call this one function with
/// the same [hasMetadata] slot reservation.
double musicCoverCardInfoExtent(BuildContext context, {required double base, bool hasMetadata = true}) {
  final theme = DsTheme.of(context);
  final scaler = MediaQuery.textScalerOf(context);
  final bodySize = theme.typography.body.fontSize ?? 14;
  final capSize = theme.typography.caption.fontSize ?? 12;
  final titleLines = scaler.scale(bodySize) * 1.35 * 2;
  final metaLines = hasMetadata ? scaler.scale(capSize) * 1.35 + DsSpace.s4 : 0;
  const verticalPad = DsSpace.s6 + DsSpace.s8 + DsSpace.s4;
  final computed = titleLines + metaLines + verticalPad;
  return computed > base ? computed : base;
}

/// The music module's own cover card (replaces the shared card inside this
/// module so its play disc really fires [onPlay] without bubbling into
/// [onOpen], and its corner capsules never overlap).
final class MusicCoverCard extends StatelessWidget {
  const MusicCoverCard({
    required this.title,
    required this.imageUrl,
    this.aspectRatio = 1,
    this.infoExtent = kMusicCoverCardInfoExtent,
    this.metadata,
    this.playing = false,
    this.onOpen,
    this.onPlay,
    this.menuItems = const <DsMenuItem>[],
    this.menuBuilder,
    this.badge,
    this.chips = const <Widget>[],
    this.cover,
    this.cornerChip,
    this.bare = false,
    this.roundCover = false,
    this.centerText = false,
    this.cachePolicy = ImageCachePolicies.albumCover,
    super.key,
  });

  final String title;
  final String imageUrl;
  final double aspectRatio;
  final double infoExtent;
  final String? metadata;
  final bool playing;
  final VoidCallback? onOpen;

  /// Direct-play verb of the cover's play disc. Explicitly bound to the
  /// disc's own pressable and never bubbles to [onOpen].
  final VoidCallback? onPlay;

  /// Convenience direct menu items (or [menuBuilder] for a custom corner).
  final List<DsMenuItem> menuItems;
  final WidgetBuilder? menuBuilder;
  final Widget? badge;
  final List<Widget> chips;
  final Widget? cover;
  final Widget? cornerChip;
  final bool bare;

  /// Round avatar cover (artist cards); text centres beneath it too.
  final bool roundCover;
  final bool centerText;
  final ImageCachePolicy cachePolicy;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final hasPicture = imageUrl.trim().isNotEmpty;
    final radius = BorderRadius.circular(theme.radii.card);
    // Every card reserves the same two-title + one-meta floor so a wall's
    // baselines align and text scale 1.3–1.5x never overflows its grid tile.
    final effectiveFloor = musicCoverCardInfoExtent(context, base: infoExtent);

    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [colors.accentTint, colors.control],
        ),
      ),
      child: Center(
        child: DsIcon(DsIcons.music, size: aspectRatio > 1.2 ? 22 : 30, color: colors.accentText),
      ),
    );

    final info = ConstrainedBox(
      constraints: BoxConstraints(minHeight: effectiveFloor),
      child: Padding(
        padding: bare
            ? const EdgeInsets.fromLTRB(DsSpace.s4, DsSpace.s8, DsSpace.s4, DsSpace.s8)
            : const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s6, DsSpace.s12, DsSpace.s8),
        child: Column(
          crossAxisAlignment: centerText || roundCover ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: DsSpace.s4,
          children: [
            Text(
              title,
              maxLines: roundCover ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              textAlign: centerText || roundCover ? TextAlign.center : TextAlign.start,
              style: theme.typography.body.copyWith(
                fontWeight: FontWeight.w600,
                color: playing ? colors.accentText : colors.text,
              ),
            ),
            if (metadata case final metadata? when metadata.isNotEmpty)
              Text(
                metadata,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: centerText || roundCover ? TextAlign.center : TextAlign.start,
                style: theme.typography.caption.copyWith(color: colors.textMuted),
              ),
          ],
        ),
      ),
    );

    return DsPressable(
      onPressed: onOpen,
      semanticLabel: title,
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        final showDisc = onPlay != null && (lit || playing || DsTheme.sizesOf(context).minTapTarget > 24 || Env.isTv);
        final motion = theme.motion;
        final coverBox = AspectRatio(
          aspectRatio: aspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: roundCover ? BorderRadius.circular(10000) : radius,
                child: AnimatedScale(
                  scale: lit ? kMusicCoverCardHoverScale : 1,
                  duration: motion.moveDuration,
                  curve: motion.moveCurve,
                  child:
                      cover ??
                      (hasPicture
                          ? DsImage(
                              image: cachedImage(imageUrl, policy: cachePolicy),
                              aspectRatio: aspectRatio,
                              semanticLabel: title,
                              fallback: fallback,
                            )
                          : fallback),
                ),
              ),
              if (chips.isNotEmpty || cornerChip != null)
                const PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.topCenter,
                          end: AlignmentDirectional.bottomCenter,
                          colors: [Color(0x00000000), Color(0x8C000000)],
                        ),
                      ),
                      child: SizedBox(height: 48),
                    ),
                  ),
                ),
              if (badge case final badgeWidget?)
                PositionedDirectional(
                  top: DsSpace.s8,
                  start: DsSpace.s8,
                  end: (menuBuilder != null || menuItems.isNotEmpty) ? 52 : DsSpace.s8,
                  child: Align(alignment: AlignmentDirectional.centerStart, child: badgeWidget),
                ),
              if (menuBuilder case final builder?)
                PositionedDirectional(
                  top: DsSpace.s8,
                  end: DsSpace.s8,
                  child: Builder(builder: builder),
                )
              else if (menuItems.isNotEmpty)
                PositionedDirectional(
                  top: DsSpace.s8,
                  end: DsSpace.s8,
                  child: MusicCoverCardMenu(semanticLabel: t.music.moreActions, items: menuItems),
                ),
              // The play disc is its own button above the card's pressable:
              // tapping it plays and never opens the card.
              if (onPlay != null)
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: !showDisc,
                    child: AnimatedOpacity(
                      duration: motion.toneDuration,
                      curve: motion.toneCurve,
                      opacity: showDisc ? 1 : 0,
                      child: Center(
                        child: Focus(
                          canRequestFocus: showDisc,
                          child: DsButton.icon(
                            onPressed: onPlay,
                            semanticLabel: playing ? t.music.nowPlaying : t.player.play,
                            size: DsSize.md,
                            variant: DsButtonVariant.primary,
                            icon: DsIcon(playing ? DsIcons.audioLines : DsIcons.play, size: 18, color: colors.onAccent),
                            style: DsButtonStyle(
                              background: colors.accent,
                              foreground: colors.onAccent,
                              borderColor: OnVideoColors.edge,
                              borderWidth: 1,
                              borderRadius: const BorderRadius.all(Radius.circular(999)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (chips.isNotEmpty || cornerChip != null)
                PositionedDirectional(
                  start: DsSpace.s8,
                  end: DsSpace.s8,
                  bottom: DsSpace.s8,
                  child: Row(
                    children: [
                      if (chips.isNotEmpty)
                        Expanded(
                          child: Wrap(spacing: DsSpace.s4, runSpacing: DsSpace.s4, children: chips),
                        )
                      else
                        const Spacer(),
                      if (cornerChip != null) ...[if (chips.isNotEmpty) const SizedBox(width: DsSpace.s4), cornerChip!],
                    ],
                  ),
                ),
            ],
          ),
        );

        final body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [coverBox, info],
        );
        if (bare) {
          return DecoratedBox(
            decoration: BoxDecoration(
              color: playing ? colors.accentTint : const Color(0x00000000),
              borderRadius: radius,
            ),
            child: body,
          );
        }
        return DecoratedBox(
          decoration: DsBoxDecoration(
            color: playing ? colors.accentTint : colors.surface,
            borderRadius: radius,
            shadows: [DsShadow.innerRing(lit ? colors.accent.withValues(alpha: 0.45) : colors.border)],
          ),
          child: body,
        );
      },
    );
  }
}

/// The dark glass `⋮` trigger on a cover's top-end corner.
final class MusicCoverCardMenu extends StatelessWidget {
  const MusicCoverCardMenu({required this.semanticLabel, required this.items, super.key});

  final String semanticLabel;
  final List<DsMenuItem> items;

  @override
  Widget build(BuildContext context) {
    return DsMenuAnchor(
      semanticLabel: semanticLabel,
      items: items,
      align: DsAlign.end,
      builder: (context, controller, _) => DsButton.icon(
        onPressed: controller.toggle,
        semanticLabel: semanticLabel,
        size: DsSize.xs,
        variant: DsButtonVariant.ghost,
        icon: const DsIcon(DsIcons.ellipsisVertical),
        style: const DsButtonStyle(
          height: 28,
          padding: EdgeInsets.zero,
          background: OnVideoColors.dimLight,
          foreground: OnVideoColors.foreground,
          borderColor: OnVideoColors.edge,
          borderWidth: 1,
        ),
      ),
    );
  }
}
