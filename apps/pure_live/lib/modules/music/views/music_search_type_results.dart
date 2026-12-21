import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/browse/search/music_search.dart';
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicPlaylistGrid;
import 'package:pure_live/modules/music/widgets/music_browse_links.dart' show openMusicAlbum, openMusicArtist;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/motion/pl_motion.dart' show PlMotion;
import 'package:pure_live/shared/music/music_cover_card.dart' show MusicCoverCard, kMusicCoverCardHoverScale;
import 'package:pure_live/shared/shared.dart' show avatarInitials;

/// The search page's 专辑 and 艺人 answers, kept apart from the songs' table
/// so the songs' own head, sort and picking stay theirs.
///
/// Both answers are cover walls — the module's own wall, its gaps and columns
/// the browsing settings' — of bare cards: an album's cover over its name, an
/// artist's portrait over theirs. An album opens its page on the platform that
/// answered it, an artist opens theirs. The next page is asked for near the
/// wall's end; a failure over an empty wall is the wall's own state with the
/// retry, and over a filled one a line above the covers.
///
/// Neither wall shows a result head: an album and an artist are containers,
/// not a queue — a play-all across mixed platforms' answers would be a queue
/// no source described.

/// The 专辑 answers: one cover card per hit, opening the album page.
final class MusicSearchAlbumResults extends StatelessWidget {
  /// Draws the answer wall.
  const MusicSearchAlbumResults({required this.state, required this.onLoadMore, required this.onRetry, super.key});

  /// The search state's own slice: the albums in hand and how it stands.
  final MusicSearchState state;

  /// Asks the next page (the wall fires it near its end).
  final Future<void> Function() onLoadMore;

  /// Asks the failed page again — the wall keeps what it already has; on an
  /// empty wall the same verb is the retry button.
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final albums = state.albums;
    if (albums.isEmpty && !state.loading) {
      return Center(
        child: DsEmptyState(
          icon: DsIcon(state.error == null ? DsIcons.discAlbum : DsIcons.cloudOff),
          title: Text(state.error == null ? context.t.music.noResultsAlbumsTitle : context.t.music.searchFailed),
          description: Text(state.error ?? context.t.music.noResultsDescription),
          actions: [
            if (state.error != null)
              DsButton(onPressed: () => unawaited(onRetry()), child: Text(context.t.common.retry)),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A page that failed over covers already in hand: the covers stay,
        // and the line says which page to ask again.
        if (state.error case final error?) _WallFailure(message: error, onRetry: onRetry),
        Expanded(
          child: MusicPlaylistGrid<MusicAlbumHit>(
            // A new word opens on its first row, never on the last word's walk.
            key: ValueKey('music-search-albums-${state.query}'),
            items: albums,
            isLoading: state.loading,
            hasMore: state.hasMore,
            onLoadMore: onLoadMore,
            padding: _wallPadding(context),
            itemBuilder: (context, hit) => _AlbumResultCard(hit: hit),
          ),
        ),
      ],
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
    final artists = state.artists;
    if (artists.isEmpty && !state.loading) {
      return Center(
        child: DsEmptyState(
          icon: DsIcon(state.error == null ? DsIcons.userRound : DsIcons.cloudOff),
          title: Text(state.error == null ? context.t.music.noResultsArtistsTitle : context.t.music.searchFailed),
          description: Text(state.error ?? context.t.music.noResultsDescription),
          actions: [
            if (state.error != null)
              DsButton(onPressed: () => unawaited(onRetry()), child: Text(context.t.common.retry)),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.error case final error?) _WallFailure(message: error, onRetry: onRetry),
        Expanded(
          child: MusicPlaylistGrid<MusicArtistHit>(
            key: ValueKey('music-search-artists-${state.query}'),
            items: artists,
            isLoading: state.loading,
            hasMore: state.hasMore,
            onLoadMore: onLoadMore,
            padding: _wallPadding(context),
            itemBuilder: (context, hit) => _ArtistResultCard(hit: hit),
          ),
        ),
      ],
    );
  }
}

/// The wall's gutter and the room under its last row — the song lists' own.
EdgeInsetsGeometry _wallPadding(BuildContext context) => EdgeInsets.fromLTRB(
  PageLayoutScope.insetOf(context),
  0,
  PageLayoutScope.insetOf(context),
  DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
);

/// A page that failed over a wall already on screen: what the search said,
/// and the way to ask that page again.
final class _WallFailure extends StatelessWidget {
  const _WallFailure({required this.message, required this.onRetry});

  /// The failure the search reported.
  final String message;

  /// Asks the failed page again; the pages in hand stay.
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        PageLayoutScope.insetOf(context),
        DsSpace.s4,
        PageLayoutScope.insetOf(context),
        DsSpace.s4,
      ),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            ),
          ),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: () => unawaited(onRetry()),
            child: Text(context.t.common.retry),
          ),
        ],
      ),
    );
  }
}

/// One album answer: its cover, its name and its credit line and year — a
/// bare cover card, the walls' own — opening the album page on the platform
/// that answered.
final class _AlbumResultCard extends StatelessWidget {
  /// Draws the card.
  const _AlbumResultCard({required this.hit});

  /// The answer the card names.
  final MusicAlbumHit hit;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final album = hit.album;
    final subtitle = [
      album.artist,
      if (album.year != null) '${album.year}',
    ].where((part) => part.isNotEmpty).join(' · ');
    return MusicCoverCard(
      title: album.name,
      imageUrl: album.coverUri?.toString() ?? '',
      metadata: subtitle.isEmpty ? t.music.songArtistUnknown : subtitle,
      bare: true,
      onOpen: () => openMusicAlbum(context, sourceId: hit.sourceId, albumId: album.id),
    );
  }
}

/// One artist answer: their portrait when the platform carried one (the
/// derived walk often has only the name — the initials disc is that answer's
/// own shape, not a broken image), their name under it, opening the artist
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
    final motion = PlMotion.of(context);
    final artist = hit.artist;
    final portrait = artist.avatarUri?.toString() ?? '';
    return DsPressable(
      semanticLabel: artist.name,
      onPressed: () => openMusicArtist(context, sourceId: hit.sourceId, artist: artist.name, artistId: artist.artistId),
      builder: (context, states, child) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        // The cover's own hover: the portrait leans forward a step, the way
        // a cover does on every wall of the module.
        return AnimatedScale(
          scale: lit ? kMusicCoverCardHoverScale : 1,
          duration: motion.move,
          curve: motion.moveCurve,
          child: child,
        );
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s12,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final side = constraints.maxWidth;
                Widget initials() => Container(
                  width: side,
                  height: side,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: colors.accentTint),
                  child: Text(
                    avatarInitials(artist.name),
                    style: theme.typography.title.copyWith(color: colors.accentText),
                  ),
                );
                if (portrait.isEmpty) return initials();
                return ClipOval(
                  child: DsImage(
                    image: cachedImage(portrait, policy: ImageCachePolicies.avatar),
                    width: side,
                    height: side,
                    semanticLabel: artist.name,
                    fallback: initials(),
                  ),
                );
              },
            ),
          ),
          Text(
            artist.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.typography.bodyStrong.copyWith(color: colors.text),
          ),
        ],
      ),
    );
  }
}
