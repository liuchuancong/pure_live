import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;

import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/shared/shared.dart' show DetailHeroBackdrop, HeroPlayDisc, cachedImage;

/// The module's unified detail head (playlist / chart / album / artist /
/// local collection / similar): one horizontal inset, one outer scroll body,
/// a fixed-ratio cover and full-width Wrapping action row.
///
/// Geometry by inner content width `C` (measured after the single inset):
/// - `C < 520` (including `<420`): 80/92px cover beside title+facts+subtitle,
///   action Wrap and description below at margin-left 0 — never a narrow tower.
/// - `520–759`: 128px cover; `760–959`: 148px; `>=960`: 176px.
final class MusicDetailHero extends StatefulWidget {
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
    this.inset,
    super.key,
  });

  final Uri? coverUri;
  final String fallbackTitle;
  final String title;
  final String? kind;
  final Widget? subtitle;
  final List<String> facts;
  final String? description;
  final VoidCallback? onPlayAll;
  final String? playSemanticLabel;
  final String? playLabel;
  final List<Widget> actions;
  final bool roundCover;
  final DsIconData? fallbackIcon;
  final List<Uri> mosaicUris;

  /// Explicit horizontal inset override; defaults to `PageLayoutScope.insetOf`.
  final double? inset;

  /// Cover side by inner content width `C`, per the responsive spec table.
  static double coverSizeFor(double innerWidth) => innerWidth < 350
      ? 80
      : innerWidth < 520
      ? 92
      : innerWidth < 760
      ? 128
      : innerWidth < 960
      ? 148
      : 176;

  @override
  State<MusicDetailHero> createState() => _MusicDetailHeroState();
}

final class _MusicDetailHeroState extends State<MusicDetailHero> {
  bool _expandedDesc = false;

  @override
  void didUpdateWidget(MusicDetailHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.title != widget.title || oldWidget.description != widget.description) {
      _expandedDesc = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final inset = widget.inset ?? PageLayoutScope.insetOf(context);
    final image = widget.coverUri == null
        ? null
        : cachedImage(widget.coverUri.toString(), policy: ImageCachePolicies.albumCover);
    final mosaicUris = widget.mosaicUris.take(4).toList(growable: false);
    final mosaicImages = [for (final uri in mosaicUris) cachedImage(uri.toString(), policy: ImageCachePolicies.albumCover)];
    final radius = BorderRadius.circular(widget.roundCover ? 999 : theme.radii.card);

    return DetailHeroBackdrop(
      coverImage: image ?? mosaicImages.firstOrNull,
      coverOpacity: 0.7,
      scrimBottom: 1,
      radius: BorderRadius.zero,
      child: Padding(
        padding: EdgeInsets.fromLTRB(inset, DsSpace.s20, inset, DsSpace.s16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final innerW = constraints.maxWidth;
            final size = MusicDetailHero.coverSizeFor(innerW);
            final narrow = innerW < 520;

            final cover = SizedBox.square(
              dimension: size,
              child: ClipRRect(
                borderRadius: radius,
                child: switch ((image, mosaicImages.length)) {
                  (_, 4) => _MosaicTile(images: mosaicImages, side: size, semanticLabel: widget.title),
                  (null, _) => _GlyphTile(icon: widget.fallbackIcon ?? DsIcons.music),
                  (final image?, _) => DsImage(
                    image: image,
                    width: size,
                    height: size,
                    semanticLabel: widget.title,
                    fallback: _GlyphTile(icon: widget.fallbackIcon ?? DsIcons.music),
                  ),
                },
              ),
            );

            final factLine = widget.facts.where((part) => part.trim().isNotEmpty).join(' · ');
            final titleStyle = narrow
                ? theme.typography.title.copyWith(fontSize: 18, color: colors.text, height: 1.25)
                : theme.typography.title.copyWith(color: colors.text);

            final textColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s6,
              children: [
                if (widget.kind case final kind? when kind.isNotEmpty)
                  Text(
                    kind,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.overline.copyWith(color: colors.accentText),
                  ),
                Text(widget.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: titleStyle),
                if (factLine.isNotEmpty)
                  Text(
                    factLine,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.small.copyWith(color: colors.textMuted),
                  ),
                ?widget.subtitle,
              ],
            );

            final description = widget.description;
            final hasDesc = description != null && description.trim().isNotEmpty;
            final descWidget = hasDesc
                ? DsPressable(
                    onPressed: () => setState(() => _expandedDesc = !_expandedDesc),
                    semanticLabel: description,
                    builder: (context, states, _) => Text(
                      description,
                      maxLines: _expandedDesc ? null : 3,
                      overflow: _expandedDesc ? TextOverflow.visible : TextOverflow.ellipsis,
                      style: theme.typography.small.copyWith(
                        color: states.contains(WidgetState.hovered) ? colors.text : colors.textMuted,
                        height: 1.45,
                      ),
                    ),
                  )
                : null;

            final actionChildren = <Widget>[
              if (widget.onPlayAll != null)
                if (widget.playLabel case final label?)
                  DsButton(
                    onPressed: widget.onPlayAll,
                    semanticLabel: widget.playSemanticLabel,
                    variant: DsButtonVariant.primary,
                    size: DsSize.sm,
                    leading: DsIcon(DsIcons.play, size: 16, color: colors.onAccent),
                    style: const DsButtonStyle(borderRadius: BorderRadius.all(Radius.circular(DsRadii.pill))),
                    child: Text(label),
                  )
                else
                  HeroPlayDisc(onPressed: widget.onPlayAll, semanticLabel: widget.playSemanticLabel),
              ...widget.actions,
            ];

            final actionsWrap = actionChildren.isEmpty
                ? null
                : Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: DsSpace.s8,
                    runSpacing: DsSpace.s8,
                    children: actionChildren,
                  );

            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s12,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s12,
                    children: [
                      cover,
                      Expanded(child: textColumn),
                    ],
                  ),
                  ?descWidget,
                  ?actionsWrap,
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s16,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s20,
                  children: [
                    cover,
                    Expanded(child: textColumn),
                  ],
                ),
                ?descWidget,
                ?actionsWrap,
              ],
            );
          },
        ),
      ),
    );
  }
}

final class _MosaicTile extends StatelessWidget {
  const _MosaicTile({required this.images, required this.side, required this.semanticLabel});

  final List<ImageProvider> images;
  final double side;
  final String semanticLabel;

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

final class _GlyphTile extends StatelessWidget {
  const _GlyphTile({required this.icon});

  final DsIconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.maxWidth.isFinite ? constraints.maxWidth : 96;
        final glyph = (side * 0.3).clamp(22, 44).toDouble();
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [colors.accentTint, colors.control],
            ),
          ),
          child: Center(child: DsIcon(icon, size: glyph, color: colors.accentText)),
        );
      },
    );
  }
}
