import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;

import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/shared/layout/window_breakpoints.dart' show LiveWindow;
import 'package:pure_live/shared/shared.dart' show DetailHeroBackdrop, HeroPlayDisc, cachedImage;

/// The module's one detail head — playlist, album, artist and chart alike —
/// drawn once instead of four near-copies: the cover blown up and frosted
/// into a band that runs to the page's edges and dissolves into the page
/// under it, the record itself in front, and the kind of thing it is, its
/// name and its facts beside it.
///
/// The reference (网易云) reads as "the record leads": a 72px square on a
/// flat canvas read as a settings row. The band is a tint — the canvas scrim
/// holds every word on it readable, and takes over completely by the band's
/// last row, so the head has no bottom edge to show.
final class MusicDetailHero extends StatelessWidget {
  /// Draws the head.
  const MusicDetailHero({
    required this.coverUri,
    required this.fallbackTitle,
    required this.title,
    this.kind,
    this.subtitle,
    this.facts = const <String>[],
    this.description,
    this.onPlayAll,
    this.playSemanticLabel,
    this.playLabel,
    this.actions = const <Widget>[],
    this.roundCover = false,
    this.fallbackIcon,
    this.mosaicUris = const <Uri>[],
    super.key,
  });

  /// The cover picture, frosted behind and shown large in front.
  final Uri? coverUri;

  /// What the fallback tile names when no cover came.
  final String fallbackTitle;

  /// The head's name.
  final String title;

  /// A word above the name saying what the record is — 歌单, 专辑, 榜单 — the
  /// reference heads' small kind label.
  final String? kind;

  /// A line above the facts — the artist link, a creator row.
  final Widget? subtitle;

  /// The plain figures (N 首 · 时长), joined with the module's separator.
  final List<String> facts;

  /// The record's own words, at most two lines.
  final String? description;

  /// The play verb; without one the head shows no play control.
  final VoidCallback? onPlayAll;

  /// The play control's screen-reader label.
  final String? playSemanticLabel;

  /// The play verb's words, as the reference players write them (`全部播放`).
  /// Named, the head draws the verb as a filled pill that says it; null
  /// keeps the bare play disc the video pages' heads share.
  final String? playLabel;

  /// The verbs beside the play control — random, download, collect.
  final List<Widget> actions;

  /// Draws the cover as a circle (the artist's page) rather than a tile.
  final bool roundCover;

  /// The glyph on the tile that stands in when no cover came; the module's
  /// own mark otherwise.
  final DsIconData? fallbackIcon;

  /// The covers a collected list is made of — the loved songs, the recent
  /// plays. Four or more draw the cover as a 2×2 mosaic of the records inside
  /// the list, the reference's collected lists; fewer keep the single cover,
  /// or the glyph tile when neither came. The first of them frosts the band
  /// when no single cover did.
  final List<Uri> mosaicUris;

  /// How many covers the mosaic shows.
  static const int _mosaicCovers = 4;

  /// The cover's side, by the width the head has: the record at arm's length
  /// on a desk, a hand's width on a phone.
  static double coverSizeFor(double width) => width >= 720
      ? 200
      : width >= 440
      ? 150
      : 110;

  /// The scrim's two stops over the frosted cover. The top leaves the tint
  /// showing through and still holds the words; the bottom is the page
  /// itself, so the band ends without a line.
  static const double _scrimTop = 0.58;
  static const double _scrimBottom = 1;

  /// How strongly the frosted cover shows through under the scrim.
  static const double _coverOpacity = 0.9;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final inset = PageLayoutScope.insetOf(context);
    final image = coverUri == null ? null : cachedImage(coverUri.toString(), policy: ImageCachePolicies.albumCover);
    final mosaic = [
      for (final uri in mosaicUris.take(_mosaicCovers))
        cachedImage(uri.toString(), policy: ImageCachePolicies.albumCover),
    ];
    return DetailHeroBackdrop(
      coverImage: image ?? mosaic.firstOrNull,
      coverOpacity: _coverOpacity,
      scrimTop: _scrimTop,
      scrimBottom: _scrimBottom,
      radius: BorderRadius.zero,
      child: Padding(
        padding: EdgeInsets.fromLTRB(inset, DsSpace.s24, inset, DsSpace.s24),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = coverSizeFor(constraints.maxWidth);
            // Below the pair's own width the cover centres above the words,
            // the phone's shape; beside them where the window affords both.
            final stacked = constraints.maxWidth < size * 2 + DsSpace.s64;
            final radius = BorderRadius.circular(roundCover ? 999 : theme.radii.card);
            final cover = DecoratedBox(
              // The square tile carries the card shadow its band reads with;
              // the artist's round avatar keeps a flat edge so a shadow never
              // reads as a crescent behind a circle.
              decoration: DsBoxDecoration(
                borderRadius: radius,
                shadows: roundCover
                    ? const []
                    : [DsShadow(color: colors.overlay, blur: DsSpace.s32, offset: const Offset(0, DsSpace.s12))],
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: SizedBox.square(
                  dimension: size,
                  child: switch ((image, mosaic.length)) {
                    // A list of records shows the records; a single record
                    // shows itself; a record with no picture keeps its glyph
                    // rather than printing its name twice — the words beside
                    // it carry it.
                    (_, _mosaicCovers) => _MosaicTile(images: mosaic, side: size, semanticLabel: title),
                    (null, _) => _GlyphTile(icon: fallbackIcon ?? DsIcons.music),
                    (final image?, _) => DsImage(
                      image: image,
                      width: size,
                      height: size,
                      semanticLabel: title,
                      fallback: _GlyphTile(icon: fallbackIcon ?? DsIcons.music),
                    ),
                  },
                ),
              ),
            );
            final words = Column(
              key: const ValueKey('hero-words'),
              crossAxisAlignment: stacked ? CrossAxisAlignment.center : CrossAxisAlignment.start,
              spacing: DsSpace.s8,
              children: [
                if (kind case final kind? when kind.isNotEmpty)
                  Text(
                    kind,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: stacked ? TextAlign.center : TextAlign.start,
                    style: theme.typography.overline.copyWith(color: colors.accentText),
                  ),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: stacked ? TextAlign.center : TextAlign.start,
                  style: theme.typography.title.copyWith(color: colors.text),
                ),
                ?subtitle,
                if (facts.isNotEmpty)
                  Text(
                    facts.where((part) => part.isNotEmpty).join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: stacked ? TextAlign.center : TextAlign.start,
                    style: theme.typography.small.copyWith(color: colors.textMuted),
                  ),
                if (description case final text? when text.isNotEmpty)
                  Text(
                    text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: stacked ? TextAlign.center : TextAlign.start,
                    style: theme.typography.small.copyWith(color: colors.textMuted, height: 1.45),
                  ),
                if (onPlayAll != null || actions.isNotEmpty) ...[
                  const SizedBox(height: DsSpace.s4),
                  Wrap(
                    alignment: stacked ? WrapAlignment.center : WrapAlignment.start,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: DsSpace.s8,
                    runSpacing: DsSpace.s8,
                    children: [
                      if (onPlayAll != null)
                        if (playLabel case final label?)
                          DsButton(
                            onPressed: onPlayAll,
                            semanticLabel: playSemanticLabel,
                            leading: DsIcon(DsIcons.play, size: 16, color: colors.onAccent),
                            // The one filled control on a detail page, in the
                            // accent: everything else on the head is a quiet
                            // secondary — the reference's single 播放 pill.
                            style: const DsButtonStyle(borderRadius: BorderRadius.all(Radius.circular(DsRadii.pill))),
                            child: Text(label),
                          )
                        else
                          HeroPlayDisc(onPressed: onPlayAll, semanticLabel: playSemanticLabel),
                      ...actions,
                    ],
                  ),
                ],
              ],
            );
            if (stacked) {
              return Column(key: const ValueKey('hero-stacked'), spacing: DsSpace.s20, children: [cover, words]);
            }
            // The words keep a reading measure on a wide page: with the cover
            // they hold inside the content width, from the page's own gutter
            // where the rows under the head also start — a description spread
            // over a whole wide window reads as a line a screen long.
            final wordsWidth = LiveWindow.content - size - DsSpace.s28;
            return Row(
              key: const ValueKey('hero-beside'),
              spacing: DsSpace.s28,
              children: [
                cover,
                Expanded(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: wordsWidth),
                    child: words,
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

/// The cover of a list made of records: four of their covers, two over two,
/// in the tile the single cover wears.
final class _MosaicTile extends StatelessWidget {
  const _MosaicTile({required this.images, required this.side, required this.semanticLabel});

  /// The four covers.
  final List<ImageProvider> images;

  /// The tile's side — the single cover's own.
  final double side;

  /// What screen readers call the tile.
  final String semanticLabel;

  /// The seam between the four covers.
  static const double _seam = 2;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final cell = (side - _seam) / 2;
    Widget piece(ImageProvider image) => DsImage(
      image: image,
      width: cell,
      height: cell,
      semanticLabel: semanticLabel,
      // A piece that fails leaves its quarter to the tile's ground rather
      // than printing a caption across the mosaic.
      fallback: SizedBox.square(dimension: cell),
    );
    return ColoredBox(
      color: colors.control,
      child: Column(
        spacing: _seam,
        children: [
          Row(spacing: _seam, children: [piece(images[0]), piece(images[1])]),
          Row(spacing: _seam, children: [piece(images[2]), piece(images[3])]),
        ],
      ),
    );
  }
}

/// The tile that stands in for a record with no picture: the glyph on the
/// theme's tint, in the theme's own colours.
final class _GlyphTile extends StatelessWidget {
  const _GlyphTile({required this.icon});

  final DsIconData icon;

  /// The glyph's share of the tile — it is drawn at any of the head's cover
  /// sizes, so it follows the box rather than naming a size.
  static const double _glyphShare = 0.22;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final glyph = (constraints.maxWidth * _glyphShare).clamp(24, 48).toDouble();
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [colors.accentTint, colors.control],
            ),
          ),
          child: Center(
            child: DsIcon(icon, size: glyph, color: colors.accentText),
          ),
        );
      },
    );
  }
}
