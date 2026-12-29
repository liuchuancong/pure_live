import 'dart:async' show unawaited;
import 'dart:typed_data' show Uint8List;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/catalog/music_catalog.dart';
import 'package:pure_live/modules/music/library/local/music_local.dart' show musicLocalCoverProvider;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_cover_card.dart';
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;

/// The library's catalog card — the shape the local view's 专辑/艺人/流派
/// shelves fill.
///
/// A shelf card answers for a group of files: its art is the first cover the
/// group's own tracks carry — a streamed favourite's cover URI, else a file's
/// embedded picture — and an empty art falls back to the shelf's own glyph
/// rather than borrowing a cover from elsewhere in the group.
///
/// The card is the module's bare cover card, laid out by the module's own
/// wall: a catalog shelf reads as one shelf of covers with the playlists and
/// the boards, not as a grid of bordered boxes.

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
    final name = group.name.isEmpty
        ? switch (group.kind) {
            MusicCatalogKind.album => t.music.songAlbumUnknown,
            _ => t.music.songArtistUnknown,
          }
        : group.name;
    return MusicCoverCard(
      title: name,
      imageUrl: '',
      metadata: t.music.songsCount(count: group.tracks.length),
      bare: true,
      onOpen: onOpen,
      onPlay: group.tracks.isEmpty
          ? null
          : () {
              final player = ref.read(musicPlayerProvider.notifier);
              unawaited(player.playAll(group.tracks));
            },
      cover: _CardArt(group: group),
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
    // The cover card clips its picture to the record's own corners; the
    // cell's clip only keeps a picture that fails on the way in square.
    final corners = BorderRadius.circular(theme.radii.card);
    final coverUri = group.tracks.map((track) => track.coverUri).whereType<Uri>().firstOrNull;
    if (coverUri != null) {
      return ClipRRect(
        borderRadius: corners,
        child: DsImage(image: cachedImage(coverUri.toString()), aspectRatio: 1, semanticLabel: group.name),
      );
    }
    // The files' own embedded covers: the first local file answers for the
    // shelf, read once per group per session.
    final localTrack = group.tracks.where((track) => track.isLocal).firstOrNull;
    if (localTrack != null) {
      final cover = ref.watch(musicLocalCoverProvider(localTrack)).value;
      if (cover case final Uint8List bytes?) {
        return ClipRRect(
          borderRadius: corners,
          child: DsImage(image: MemoryImage(bytes), aspectRatio: 1, semanticLabel: group.name),
        );
      }
    }
    return Container(
      decoration: BoxDecoration(color: colors.accentTint, borderRadius: corners),
      child: Center(child: DsIcon(MusicCatalogCard.iconOf(group.kind), size: 26, color: colors.accentText)),
    );
  }
}
