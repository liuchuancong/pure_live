import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies, ImageCachePolicy;

import 'package:pure_live/shared/grids/room_cover_chip.dart' show kRoomCoverScrim;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart' show AdaptiveLayoutScope;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

/// The information block's designed height under a square cover card: the
/// name in two lines plus one metadata line. The measure grid tiles count
/// on — see `ratioCardTileHeight` — so every card of a wall ends at the
/// same line whatever the column width.
const double kMusicCoverCardInfoExtent = 76;

/// The tighter information block of a 16:9 video card: the one-line title
/// over its one listing line.
const double kMusicCoverCardVideoInfoExtent = 58;

/// How far a cover leans in under the pointer or the focus — a crop inside
/// the cover's own box, never a change of its footprint.
const double kMusicCoverCardHoverScale = 1.04;

/// The information block's designed height, grown with the viewer's text
/// size so large type never has to fit inside a normal-size block. The
/// card's own block grows the same way — the two agree on the room the
/// words need.
double musicCoverCardInfoExtent(BuildContext context, {required double base}) {
  final scaled = AdaptiveLayoutScope.textScalerOf(context).scale(base);
  return scaled < base ? base : scaled;
}

/// One piece of music as a cover-first card: the picture leads, a scrim
/// keeps the corner chips legible, and the name sits beneath in the card's
/// own voice. Hovering (or playing) wakes the card — an accent ring and a
/// round play disc — so a wall of cards reads quiet until the pointer asks
/// one of them to sing.
///
/// This is the one card both music modules' walls are built from: the
/// square shape for playlists and albums, the 16:9 shape for videos and
/// radio. A wall lays it out with the shared grid measures
/// (`browseCardColumnsForWidth` and friends).
///
/// Note: the card's container must never clip (DsBoxDecoration cannot
/// produce a clip path) — the cover clips itself to the card's top corners
/// instead.
final class MusicCoverCard extends StatelessWidget {
  /// A cover card for [title] whose picture lives at [imageUrl].
  ///
  /// [aspectRatio] picks the shape: `1` (the default) for album art and
  /// playlists, `16 / 9` for videos. [infoExtent] is the information
  /// block's designed height — pick the matching constant so the card's
  /// grid math agrees with its build.
  const MusicCoverCard({
    required this.title,
    required this.imageUrl,
    this.aspectRatio = 1,
    this.infoExtent = kMusicCoverCardInfoExtent,
    this.metadata,
    this.playing = false,
    this.onOpen,
    this.onPlay,
    this.menuBuilder,
    this.badge,
    this.chips = const <Widget>[],
    this.cover,
    this.cornerChip,
    this.bare = false,
    this.cachePolicy = ImageCachePolicies.albumCover,
    super.key,
  });

  /// The card's display name, written under the cover and read to screen
  /// readers.
  final String title;

  /// The cover's address; an empty string draws the fallback tile.
  final String imageUrl;

  /// The cover's width over height: `1` for album art, `16 / 9` for video.
  final double aspectRatio;

  /// The information block's designed height; keep it in step with the
  /// wall's tile math.
  final double infoExtent;

  /// One quiet line under the name — the creator, the play count, the
  /// uploader. Null leaves the name alone.
  final String? metadata;

  /// Whether the song this card leads is on air: the card wears an accent
  /// ring, its title the accent ink, and its disc an equalizer mark.
  final bool playing;

  /// Fired when the card itself is opened (a playlist's page, a video's
  /// play). Null leaves the card inert.
  final VoidCallback? onOpen;

  /// The hover disc's verb — a direct play, distinct from opening the
  /// card's page. Null draws no disc.
  final VoidCallback? onPlay;

  /// Builds the ⋮ in the cover's top-end corner; null leaves the corner to
  /// the badge.
  final WidgetBuilder? menuBuilder;

  /// One mark over the cover's top-start corner (a download badge).
  final Widget? badge;

  /// The capsules over the cover's bottom edge — a track count, a
  /// duration. Laid out start-aligned; the caller keeps them few.
  final List<Widget> chips;

  /// A cover drawn in place of [imageUrl] — a mosaic of several records, a
  /// file's own embedded picture. Null reads the address.
  final Widget? cover;

  /// One capsule over the cover's bottom-end corner — a play count's ear.
  final Widget? cornerChip;

  /// Whether the card sits straight on the page: no surface behind it, no
  /// hairline ring, its words flush with the cover's own edge and every
  /// corner of the cover rounded. A wall of bare covers reads as one shelf
  /// of records; the boxed form reads as a grid of tiles.
  final bool bare;

  /// How the cover image is cached.
  final ImageCachePolicy cachePolicy;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final hasPicture = imageUrl.trim().isNotEmpty;
    final radius = BorderRadius.circular(theme.radii.card);
    final iconSize = aspectRatio > 1.2 ? 22.0 : 32.0;

    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [colors.accentTint, colors.control],
        ),
      ),
      child: Center(
        child: DsIcon(DsIcons.music, size: iconSize, color: colors.accentText),
      ),
    );

    return DsPressable(
      onPressed: onOpen,
      semanticLabel: title,
      builder: (context, states, _) {
        // Keyboard or remote focus lights the ring like hover does: the
        // card draws nothing of its own for focus, and a landing here
        // would otherwise be invisible.
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        final motion = DsTheme.motionOf(context);
        final showDisc = (lit || playing) && onPlay != null;
        final Widget picture;
        if (cover != null) {
          picture = cover!;
        } else if (!hasPicture) {
          picture = fallback;
        } else {
          picture = DsImage(
            image: cachedImage(imageUrl, policy: cachePolicy),
            aspectRatio: aspectRatio,
            semanticLabel: title,
            fallback: fallback,
          );
        }
        return Container(
          decoration: bare
              ? null
              : DsBoxDecoration(
                  color: playing ? colors.accentTint : colors.surface,
                  borderRadius: radius,
                  shadows: [
                    DsShadow.innerRing(
                      playing
                          ? colors.accent.withValues(alpha: 0.45)
                          : lit
                          ? colors.accent.withValues(alpha: 0.40)
                          : colors.border,
                    ),
                  ],
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                // A bare card's cover is a record set on the page — all four
                // corners; a boxed card's cover runs down into its text block.
                borderRadius: bare ? radius : BorderRadius.vertical(top: Radius.circular(theme.radii.card)),
                child: AspectRatio(
                  aspectRatio: aspectRatio,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // The picture leans in under the pointer — a crop, not
                      // a lift: the cover keeps its box and its corners, so a
                      // wall of cards never jitters under a moving pointer.
                      AnimatedScale(
                        scale: lit ? kMusicCoverCardHoverScale : 1,
                        duration: motion.moveDuration,
                        curve: motion.moveCurve,
                        child: picture,
                      ),
                      // The scrim earns its band only while something is
                      // written over the cover; a bare cover with nothing on
                      // it stays the picture the record gave.
                      if (!bare || chips.isNotEmpty || cornerChip != null)
                        const Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(decoration: BoxDecoration(gradient: kRoomCoverScrim)),
                          ),
                        ),
                      // The hover disc animates out as well as in, so a
                      // pointer leaving never snaps the card shut.
                      if (onPlay != null)
                        Positioned.fill(
                          child: IgnorePointer(
                            ignoring: !showDisc,
                            child: AnimatedOpacity(
                              opacity: showDisc ? 1 : 0,
                              duration: motion.toneDuration,
                              curve: motion.toneCurve,
                              child: ColoredBox(
                                color: OnVideoColors.dimLight,
                                child: Center(
                                  child: AnimatedScale(
                                    scale: showDisc ? 1 : 0.5,
                                    duration: motion.moveDuration,
                                    curve: motion.moveCurve,
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: colors.accent,
                                        boxShadow: [
                                          BoxShadow(
                                            color: colors.accent.withValues(alpha: 0.35),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: DsIcon(
                                          playing ? DsIcons.audioLines : DsIcons.play,
                                          size: 16,
                                          color: colors.onAccent,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (badge != null) PositionedDirectional(top: DsSpace.s8, start: DsSpace.s8, child: badge!),
                      if (chips.isNotEmpty)
                        PositionedDirectional(
                          start: DsSpace.s8,
                          end: DsSpace.s8,
                          bottom: DsSpace.s8,
                          child: Row(spacing: DsSpace.s4, children: chips),
                        ),
                      if (cornerChip != null)
                        PositionedDirectional(end: DsSpace.s8, bottom: DsSpace.s8, child: cornerChip!),
                      if (menuBuilder != null)
                        PositionedDirectional(
                          top: DsSpace.s8,
                          end: DsSpace.s8,
                          child: Builder(builder: menuBuilder!),
                        ),
                    ],
                  ),
                ),
              ),
              // The block grows with its words: the designed height is a
              // floor, not a ceiling — a wall built on Wrap lets the tallest
              // card set its row, and no text size can overflow it.
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: musicCoverCardInfoExtent(context, base: infoExtent)),
                child: Padding(
                  // A bare card's words sit flush under the cover's own
                  // edge — a hair of inset keeps them off the corner's curve.
                  padding: bare
                      ? const EdgeInsets.fromLTRB(DsSpace.s4, DsSpace.s8, DsSpace.s4, DsSpace.s8)
                      : const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s6, DsSpace.s12, DsSpace.s8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: DsSpace.s4,
                    children: [
                      Text(
                        title,
                        // A 16:9 card speaks in one line — the video-title
                        // idiom — while a square card keeps two for the
                        // longer playlist and album names.
                        maxLines: aspectRatio > 1.2 ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.body.copyWith(
                          fontWeight: bare ? FontWeight.w500 : FontWeight.w600,
                          color: playing ? colors.accentText : colors.text,
                        ),
                      ),
                      if (metadata case final metadata?)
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
      },
    );
  }
}

/// The ⋮ a cover card carries in its top-end corner: the dark glass circle
/// around a menu anchor, legible on bright and dark covers alike.
final class MusicCoverCardMenu extends StatelessWidget {
  /// Opens the card's menu with [items].
  const MusicCoverCardMenu({required this.semanticLabel, required this.items, super.key});

  /// The button's accessible name.
  final String semanticLabel;

  /// The menu's entries.
  final List<DsMenuItem> items;

  @override
  Widget build(BuildContext context) {
    return DsMenuAnchor(
      semanticLabel: semanticLabel,
      items: items,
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
