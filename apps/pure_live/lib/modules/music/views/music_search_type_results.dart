

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/browse/search/music_search.dart';
import 'package:pure_live/modules/music/widgets/music_browse_links.dart' show openMusicAlbum, openMusicArtist;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/shared.dart' show CardGrid, CoverFallback, avatarInitials;

/// The search page's 专辑 and 艺人 answers, kept apart from the songs' table
/// so the songs' own head, sort and picking stay theirs.
///
/// Both answers wear the same grid contract the module's walls do: the
/// shared [CardGrid] draws the cards, carries the TV focus, asks the next
/// page near the end, and speaks its own loading, failure and empty states.
/// What differs is the card: an album opens its page on the platform that
/// answered it, an artist opens theirs.
///
/// The two kinds show no result head: an album and an artist are
/// containers, not a queue — a play-all across mixed platforms' answers
/// would be a queue no source described.

/// The 专辑 answers: one cover card per hit, opening the album page.
final class MusicSearchAlbumResults extends StatelessWidget {
  /// Draws the answer wall.
  const MusicSearchAlbumResults({required this.state, required this.onLoadMore, required this.onRetry, super.key});

  /// The search state's own slice: the albums in hand and how it stands.
  final MusicSearchState state;

  /// Asks the next page (the shared grid fires it near the wall's end).
  final Future<void> Function() onLoadMore;

  /// Asks the failed page again — the wall keeps what it already has; on an
  /// empty wall the shared grid turns the same verb into the retry button.
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return CardGrid<MusicAlbumHit>(
      items: state.albums,
      isLoading: state.albums.isEmpty && state.loading,
      hasMore: state.hasMore,
      onLoadMore: onLoadMore,
      error: state.error,
      onRetry: onRetry,
      emptyIcon: DsIcons.discAlbum,
      emptyTitle: context.t.music.noResultsTitle,
      padding: EdgeInsets.fromLTRB(
        PageLayoutScope.insetOf(context),
        0,
        PageLayoutScope.insetOf(context),
        DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
      ),
      itemBuilder: (context, hit) => _AlbumResultCard(hit: hit),
    );
  }
}

/// The 艺人 answers: one portrait card per hit, opening the artist page.
final class MusicSearchArtistResults extends StatelessWidget {
  /// Draws the answer wall.
  const MusicSearchArtistResults({required this.state, required this.onLoadMore, required this.onRetry, super.key});

  /// The search state's own slice: the artists in hand and how it stands.
  final MusicSearchState state;

  /// Asks the next page.
  final Future<void> Function() onLoadMore;

  /// Asks the failed page again.
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return CardGrid<MusicArtistHit>(
      items: state.artists,
      isLoading: state.artists.isEmpty && state.loading,
      hasMore: state.hasMore,
      onLoadMore: onLoadMore,
      error: state.error,
      onRetry: onRetry,
      emptyIcon: DsIcons.userRound,
      emptyTitle: context.t.music.noResultsTitle,
      padding: EdgeInsets.fromLTRB(
        PageLayoutScope.insetOf(context),
        0,
        PageLayoutScope.insetOf(context),
        DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
      ),
      itemBuilder: (context, hit) => _ArtistResultCard(hit: hit),
    );
  }
}

/// One album answer: its cover, its name, its credit line and year, opening
/// the album page on the platform that answered.
final class _AlbumResultCard extends StatelessWidget {
  /// Draws the card.
  const _AlbumResultCard({required this.hit});

  /// The answer the card names.
  final MusicAlbumHit hit;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final album = hit.album;
    final subtitle = [
      album.artist,
      if (album.year != null) '${album.year}',
    ].where((part) => part.isNotEmpty).join(' · ');
    final cover = album.coverUri?.toString() ?? '';
    return DsPressable(
      semanticLabel: album.name,
      onPressed: () => openMusicAlbum(context, sourceId: hit.sourceId, albumId: album.id),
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
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(theme.radii.card),
                  child: DsImage(
                    image: cachedImage(cover, policy: ImageCachePolicies.albumCover),
                    aspectRatio: 1,
                    semanticLabel: album.name,
                    fallback: CoverFallback(title: album.name),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 1,
                  children: [
                    Text(
                      album.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.label.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      subtitle.isEmpty ? t.music.songArtistUnknown : subtitle,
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

/// One artist answer: their portrait when the platform carried one (the
/// derived walk often has only the name — the initials card is that
/// answer's own shape, not a broken image), their name, opening the artist
/// page on the platform that answered.
final class _ArtistResultCard extends StatelessWidget {
  /// Draws the card.
  const _ArtistResultCard({required this.hit});

  /// The answer the card names.
  final MusicArtistHit hit;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final artist = hit.artist;
    final portrait = artist.avatarUri?.toString() ?? '';
    return DsPressable(
      semanticLabel: artist.name,
      onPressed: () => openMusicArtist(context, sourceId: hit.sourceId, artist: artist.name, artistId: artist.artistId),
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed);
        return Container(
          padding: const EdgeInsets.all(DsSpace.s12),
          decoration: DsBoxDecoration(
            color: hovered ? Color.alphaBlend(colors.hover, colors.surface) : colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(hovered ? colors.accentText.withValues(alpha: 0.45) : colors.border)],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: DsSpace.s8,
            children: [
              DsAvatar(
                image: portrait.isEmpty ? null : cachedImage(portrait, policy: ImageCachePolicies.avatar),
                initials: avatarInitials(artist.name),
                semanticLabel: artist.name,
              ),
              Text(
                artist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.label.copyWith(color: colors.text, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        );
      },
    );
  }
}
