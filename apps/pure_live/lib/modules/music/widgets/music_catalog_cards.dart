import 'dart:typed_data' show Uint8List;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/catalog/music_catalog.dart';
import 'package:pure_live/modules/music/library/local/music_local.dart' show musicLocalCoverProvider;
import 'package:pure_live/shared/shared.dart' show cachedImage;

/// The library's catalog cards and their grid — the shelves the local view's
/// 专辑/艺人/流派/文件夹 tabs fill, and the one square-art card shape they share.
///
/// A shelf card answers for a group of files: its art is the first cover the
/// group's own tracks carry — a streamed favourite's cover URI, else a file's
/// embedded picture — and an empty art falls back to the shelf's own glyph
/// rather than borrowing a cover from elsewhere in the group.

/// One catalog shelf's card: square art, the group's name, its count line.
final class MusicCatalogCard extends ConsumerWidget {
  /// Draws the card.
  const MusicCatalogCard({required this.group, required this.onOpen, super.key});

  /// The shelf the card names.
  final MusicCatalogGroup group;

  /// Opens the shelf's page.
  final VoidCallback onOpen;

  /// The glyph the fallback tile wears, per shelf.
  static DsIconData iconOf(MusicCatalogKind kind) => switch (kind) {
    MusicCatalogKind.album => DsIcons.discAlbum,
    MusicCatalogKind.artist => DsIcons.userRound,
    MusicCatalogKind.genre => DsIcons.audioLines,
    MusicCatalogKind.folder => DsIcons.folderOpen,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final name = group.name.isEmpty
        ? switch (group.kind) {
            MusicCatalogKind.album => t.music.songAlbumUnknown,
            _ => t.music.songArtistUnknown,
          }
        : group.name;
    return DsPressable(
      semanticLabel: name,
      onPressed: onOpen,
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed);
        return Container(
          padding: const EdgeInsets.all(DsSpace.s8),
          decoration: DsBoxDecoration(
            color: hovered ? Color.alphaBlend(colors.hover, colors.surface) : colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(hovered ? colors.accentText.withValues(alpha: 0.45) : colors.border)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              Expanded(child: _CardArt(group: group)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 1,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.label.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      t.music.songsCount(count: group.tracks.length),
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
    );
  }
}

/// The card's art cell: the group's first cover, the first file's embedded
/// picture, or the shelf's glyph on the accent tile.
final class _CardArt extends ConsumerWidget {
  const _CardArt({required this.group});

  final MusicCatalogGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final coverUri = group.tracks.map((track) => track.coverUri).whereType<Uri>().firstOrNull;
    if (coverUri != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(theme.radii.control(12)),
        child: DsImage(
          image: cachedImage(coverUri.toString()),
          aspectRatio: 1,
          semanticLabel: group.name,
        ),
      );
    }
    // The files' own embedded covers: the first local file answers for the
    // shelf, read once per group per session.
    final localTrack = group.tracks.where((track) => track.isLocal).firstOrNull;
    if (localTrack != null) {
      final cover = ref.watch(musicLocalCoverProvider(localTrack)).value;
      if (cover case final Uint8List bytes?) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(theme.radii.control(12)),
          child: DsImage(image: MemoryImage(bytes), aspectRatio: 1, semanticLabel: group.name),
        );
      }
    }
    return Container(
      decoration: BoxDecoration(
        color: colors.accentTint,
        borderRadius: BorderRadius.circular(theme.radii.control(12)),
      ),
      child: Center(child: DsIcon(MusicCatalogCard.iconOf(group.kind), size: 26, color: colors.accentText)),
    );
  }
}

/// The catalog's grid: the shelf cards laid out to the page's width, a fixed
/// count of columns per width class like the discover page's doors.
final class MusicCatalogGrid extends StatelessWidget {
  /// Draws the grid.
  const MusicCatalogGrid({required this.groups, required this.onOpen, this.padding, super.key});

  /// The shelves to draw, in the catalog's own order.
  final List<MusicCatalogGroup> groups;

  /// Opens a shelf's page.
  final void Function(MusicCatalogGroup group) onOpen;

  /// The grid's padding, the page's gutter and tail.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = (width / 176).floor().clamp(2, 8);
        const spacing = DsSpace.s12;
        // One cell's side, so the label's room under the art is a fixed
        // height rather than an aspect guess.
        final cell = (width - spacing * (columns - 1)) / columns;
        return GridView.builder(
          padding: padding ?? const EdgeInsets.all(DsSpace.s16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: spacing,
            crossAxisSpacing: spacing,
            // Grows with the viewer's text like the discover doors do.
            mainAxisExtent: cell + 48,
          ),
          itemCount: groups.length,
          itemBuilder: (context, index) => MusicCatalogCard(group: groups[index], onOpen: () => onOpen(groups[index])),
        );
      },
    );
  }
}
