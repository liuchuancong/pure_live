import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/navigation/shell_navigation.dart' show pushFromOverlay;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/browse/browse/music_browse.dart'
    show musicAlbumProvider, musicAlbumSourceIn, musicArtistSourceIn;
import 'package:pure_live/modules/music/browse/search/music_search.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicPlaylistGrid;
import 'package:pure_live/modules/music/widgets/music_browse_links.dart' show openMusicAlbum, openMusicArtist;
import 'package:pure_live/modules/music/widgets/music_cover_card.dart';
import 'package:pure_live/modules/music/widgets/music_track_menu.dart' show musicTrackSourceLabel;
import 'package:pure_live/shared/utils/utils.dart' show avatarInitials;

/// The 专辑 and 艺人 answer walls of the LX search page, on the module's own
/// fixed-ratio cards (wired play discs, capability-gated artist links).
final class MusicSearchAlbumResults extends StatelessWidget {
  const MusicSearchAlbumResults({
    required this.state,
    required this.onLoadMore,
    required this.onRetry,
    super.key,
  });

  final MusicSearchState state;
  final Future<void> Function() onLoadMore;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final albums = state.albums;
    if (albums.isEmpty && !state.loading) {
      return Center(
        child: DsEmptyState(
          icon: DsIcon(state.error == null ? DsIcons.discAlbum : DsIcons.cloudOff),
          title: Text(state.error == null ? t.music.noResultsAlbumsTitle : t.music.searchFailed),
          description: Text(state.error ?? t.music.noResultsDescription),
          actions: [
            if (state.error != null) DsButton(onPressed: () => unawaited(onRetry()), child: Text(t.common.retry)),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.error case final error?) _WallFailure(message: error, onRetry: onRetry),
        Expanded(
          child: MusicPlaylistGrid<MusicAlbumHit>(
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

final class MusicSearchArtistResults extends StatelessWidget {
  const MusicSearchArtistResults({
    required this.state,
    required this.onLoadMore,
    required this.onRetry,
    this.onSearchArtistWorks,
    super.key,
  });

  final MusicSearchState state;
  final Future<void> Function() onLoadMore;
  final Future<void> Function() onRetry;

  /// Runs when an artist hit's platform has no `MusicArtistSource` page (e.g.
  /// bili's derived uploaders): searches that artist's tracks instead.
  final ValueChanged<String>? onSearchArtistWorks;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final artists = state.artists;
    if (artists.isEmpty && !state.loading) {
      return Center(
        child: DsEmptyState(
          icon: DsIcon(state.error == null ? DsIcons.userRound : DsIcons.cloudOff),
          title: Text(state.error == null ? t.music.noResultsArtistsTitle : t.music.searchFailed),
          description: Text(state.error ?? t.music.noResultsDescription),
          actions: [
            if (state.error != null) DsButton(onPressed: () => unawaited(onRetry()), child: Text(t.common.retry)),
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
            itemBuilder: (context, hit) => _ArtistResultCard(hit: hit, onSearchArtistWorks: onSearchArtistWorks),
          ),
        ),
      ],
    );
  }
}

EdgeInsetsGeometry _wallPadding(BuildContext context) {
  final inset = PageLayoutScope.insetOf(context);
  return EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24);
}

final class _WallFailure extends StatelessWidget {
  const _WallFailure({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final inset = PageLayoutScope.insetOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s4),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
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

final class _AlbumResultCard extends ConsumerWidget {
  const _AlbumResultCard({required this.hit});

  final MusicAlbumHit hit;

  Future<void> _playAlbum(WidgetRef ref) async {
    try {
      final detail = await ref.read(musicAlbumProvider((sourceId: hit.sourceId, albumId: hit.album.id)).future);
      if (detail.tracks.isNotEmpty) {
        await ref.read(musicPlayerProvider.notifier).playAll(detail.tracks);
      }
    } on Object {
      // Album page carries full failure handling; play disc stays quiet on miss.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final album = hit.album;
    final sources = ref.watch(musicSourceListProvider);
    final canOpen = musicAlbumSourceIn(sources, hit.sourceId) != null;
    final subtitle = [
      album.artist,
      if (album.year != null) '${album.year}',
    ].where((part) => part.isNotEmpty).join(' · ');
    return MusicCoverCard(
      title: album.name,
      imageUrl: album.coverUri?.toString() ?? '',
      metadata: subtitle.isEmpty ? t.music.songArtistUnknown : subtitle,
      bare: true,
      onOpen: canOpen ? () => openMusicAlbum(context, sourceId: hit.sourceId, albumId: album.id) : null,
      onPlay: () => unawaited(_playAlbum(ref)),
    );
  }
}

final class _ArtistResultCard extends ConsumerWidget {
  const _ArtistResultCard({required this.hit, this.onSearchArtistWorks});

  final MusicArtistHit hit;
  final ValueChanged<String>? onSearchArtistWorks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final artist = hit.artist;
    final portrait = artist.avatarUri?.toString() ?? '';
    final sources = ref.watch(musicSourceListProvider);
    final canArtistPage = musicArtistSourceIn(sources, hit.sourceId) != null;
    final sourceLabel = musicTrackSourceLabel(ref, t, hit.sourceId);

    void open() {
      if (canArtistPage) {
        openMusicArtist(context, sourceId: hit.sourceId, artist: artist.name, artistId: artist.artistId);
        return;
      }
      // Derived artist (bili uploader, etc.): search their tracks, never push
      // a MusicArtistSource page that cannot answer for them.
      final onSearch = onSearchArtistWorks;
      if (onSearch != null) {
        onSearch(artist.name);
      } else {
        pushFromOverlay(
          context,
          Uri(path: RouteNames.musicSearch, queryParameters: {'q': artist.name, 'source': hit.sourceId}).toString(),
        );
      }
      showDsToast(
        context: context,
        title: t.music.artistWorksSearchHint(source: sourceLabel),
        status: DsStatus.success,
      );
    }

    final initialsCover = portrait.isEmpty
        ? DecoratedBox(
            decoration: BoxDecoration(color: colors.accentTint),
            child: Center(
              child: Text(
                avatarInitials(artist.name),
                style: theme.typography.title.copyWith(color: colors.accentText),
              ),
            ),
          )
        : null;

    return MusicCoverCard(
      title: artist.name,
      imageUrl: portrait,
      metadata: canArtistPage ? sourceLabel : t.music.artistWorksSearch,
      roundCover: true,
      centerText: true,
      bare: true,
      onOpen: open,
      cover: initialsCover,
    );
  }
}
