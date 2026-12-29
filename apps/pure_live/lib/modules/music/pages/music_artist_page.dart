import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/navigation/shell_navigation.dart' show pushFromOverlay;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/browse/browse/music_browse.dart';
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_browse_links.dart'
    show openMusicAlbum, openMusicArtist, openMusicArtistAlbums;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart';
import 'package:pure_live/modules/music/widgets/music_cover_card.dart';
import 'package:pure_live/modules/music/widgets/music_detail_chrome.dart';
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_table_band.dart' show MusicTableBand;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/shared.dart' show NavigationItem;

/// How many songs the artist page opens with.
const int kMusicArtistHotCount = 10;

/// One online artist's page: round avatar Hero, one non-duplicating hot-songs
/// section with a single expand button in its band, responsive album grid and
/// related-artists rail (wy only). Sources without `MusicArtistSource` get a
/// "search this artist's tracks" door instead of a dead page.
final class MusicArtistPage extends ConsumerWidget {
  const MusicArtistPage({required this.sourceId, required this.name, this.artistId, super.key});

  final String sourceId;
  final String name;
  final String? artistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final sources = ref.watch(musicSourceListProvider);
    final capable = musicArtistSourceIn(sources, sourceId) != null;
    final request = (sourceId: sourceId, name: name, artistId: artistId);
    return buildMusicDetailRouteShell(
      title: t.music.artistPageTitle,
      navItem: NavigationItem.musicDiscover,
      body: !capable
          ? musicCapabilityUnsupportedState(
              context: context,
              icon: DsIcons.userRound,
              title: t.music.artistUnsupported,
              description: t.music.browseUnsupportedHint(source: musicBrowseSourceLabel(ref, t, sourceId)),
              extraActions: [
                DsButton(
                  onPressed: () => pushFromOverlay(
                    context,
                    Uri(
                      path: RouteNames.musicSearch,
                      queryParameters: {
                        'q': name,
                        if (sourceId != 'local') 'source': sourceId,
                      },
                    ).toString(),
                  ),
                  child: Text(t.music.artistWorksSearch),
                ),
              ],
            )
          : _ArtistBody(request: request),
    );
  }
}

final class _ArtistBody extends ConsumerStatefulWidget {
  const _ArtistBody({required this.request});

  final MusicArtistRequest request;

  @override
  ConsumerState<_ArtistBody> createState() => _ArtistBodyState();
}

final class _ArtistBodyState extends ConsumerState<_ArtistBody> {
  bool _showAllSongs = false;

  Future<void> _playAlbum(String albumId) async {
    try {
      final detail = await ref.read(musicAlbumProvider((sourceId: widget.request.sourceId, albumId: albumId)).future);
      if (!mounted) return;
      if (detail.tracks.isNotEmpty) {
        await ref.read(musicPlayerProvider.notifier).playAll(detail.tracks);
      }
    } on Object {
      if (mounted) {
        showDsToast(context: context, title: context.t.music.albumLoadFailed, status: DsStatus.danger);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final request = widget.request;
    final sources = ref.watch(musicSourceListProvider);
    return ref.watch(musicArtistProvider(request)).when(
      loading: () => musicScrollableCenter(const MusicBrowseLoading()),
      error: (error, _) => MusicBrowseFailure(
        title: t.music.artistLoadFailed,
        error: error,
        onRetry: () => ref.invalidate(musicArtistProvider(request)),
      ),
      data: (detail) {
        if (detail.songs.isEmpty && detail.albums.isEmpty) {
          return musicScrollableCenter(
            DsEmptyState(
              icon: const DsIcon(DsIcons.userRound),
              title: Text(t.music.artistEmptyTitle),
              description: Text(t.music.artistEmptyDescription),
              actions: [
                DsButton(
                  variant: DsButtonVariant.secondary,
                  onPressed: () => pushFromOverlay(
                    context,
                    Uri(path: RouteNames.musicSearch, queryParameters: {'q': detail.name, 'source': request.sourceId})
                        .toString(),
                  ),
                  child: Text(t.music.artistWorksSearch),
                ),
              ],
            ),
          );
        }
        final shown = _showAllSongs ? detail.songs : detail.songs.take(kMusicArtistHotCount).toList(growable: false);
        final canExpand = detail.songs.length > kMusicArtistHotCount;
        final albums = detail.albums.take(12).toList(growable: false);
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _ArtistHero(
                name: detail.name,
                avatarUri: detail.avatarUri,
                songs: detail.songs,
                albumCount: detail.albums.length,
                sourceId: request.sourceId,
              ),
            ),
            if (detail.songs.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: inset, vertical: DsSpace.s16),
                  child: Text(t.music.artistSongsEmpty, style: DsTheme.of(context).typography.body),
                ),
              )
            else ...[
              // One band, ONE 显示全部 N 首 / 收起 button on its right; nothing below.
              SliverToBoxAdapter(
                child: MusicTableBand(
                  hasAlbum: false,
                  leading: Text(
                    t.music.hotSongs,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsTheme.of(context).typography.heading.copyWith(color: DsTheme.colorsOf(context).text),
                  ),
                  tools: [
                    if (canExpand)
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () => setState(() => _showAllSongs = !_showAllSongs),
                        child: Text(
                          _showAllSongs
                              ? t.music.artistHotLess
                              : t.music.artistHotMore(count: detail.songs.length),
                        ),
                      ),
                  ],
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
                sliver: SliverList.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, index) => _ArtistSongRow(
                    song: shown[index],
                    indexInContext: index,
                    contextTracks: detail.songs,
                  ),
                ),
              ),
            ],
            if (albums.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: MusicBrowseSection(
                  title: t.music.albumPageTitle,
                  trailing: DsLink(
                    label: t.music.allAlbums,
                    onPressed: () => openMusicArtistAlbums(
                      context,
                      sourceId: request.sourceId,
                      artist: detail.name,
                      artistId: detail.artistId,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final contentW = constraints.maxWidth - inset * 2;
                    const spacing = DsSpace.s12;
                    final columns = math.min<int>(8, math.max<int>(2, (contentW / 156).floor()));
                    final infoH = musicCoverCardInfoExtent(context, base: kMusicCoverCardInfoExtent);
                    final cellW = (contentW - spacing * (columns - 1)) / columns;
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: inset),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: spacing,
                          crossAxisSpacing: spacing,
                          mainAxisExtent: cellW + infoH,
                        ),
                        itemCount: albums.length,
                        itemBuilder: (context, index) {
                          final album = albums[index];
                          final year = album.year;
                          return MusicCoverCard(
                            title: album.name,
                            imageUrl: album.coverUri?.toString() ?? '',
                            metadata: [if (year != null) '$year', if (album.trackCount > 0) t.music.songsCount(count: album.trackCount)].join(' · '),
                            onOpen: () => openMusicAlbum(context, sourceId: request.sourceId, albumId: album.id),
                            onPlay: () => unawaited(_playAlbum(album.id)),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
            if (musicArtistRelationsIn(sources, request.sourceId) != null)
              SliverToBoxAdapter(child: _RelatedArtistsRail(request: request)),
            const SliverToBoxAdapter(child: SizedBox(height: DsSpace.s24)),
          ],
        );
      },
    );
  }
}

final class _ArtistSongRow extends ConsumerWidget {
  const _ArtistSongRow({required this.song, required this.indexInContext, required this.contextTracks});

  final audio.MusicTrack song;
  final int indexInContext;
  final List<audio.MusicTrack> contextTracks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    final favourites = ref.watch(musicFavouritesProvider);
    final player = ref.read(musicPlayerProvider.notifier);
    return MusicSongRow(
      track: song,
      number: indexInContext + 1,
      playing: playingKey == musicTrackKey(song),
      favourite: favourites.contains(song),
      subtitle: song.album.isNotEmpty ? song.album : null,
      onPlay: () => unawaited(player.playAll(contextTracks, index: indexInContext)),
      onFavourite: () => unawaited(ref.read(musicFavouritesProvider.notifier).toggle(song)),
      onPlayNext: () => unawaited(player.playNext(song)),
      onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
      hasAlbum: false,
      onDownload: song.isLocal ? null : () => unawaited(downloadTrackWithToast(context, ref, song)),
      allowDownload: !song.isLocal,
      onToggleSource: song.isLocal ? null : () => unawaited(showToggleSourceDialog(context, ref, song)),
    );
  }
}

final class _ArtistHero extends ConsumerWidget {
  const _ArtistHero({
    required this.name,
    required this.avatarUri,
    required this.songs,
    required this.albumCount,
    required this.sourceId,
  });

  final String name;
  final Uri? avatarUri;
  final List<audio.MusicTrack> songs;
  final int albumCount;
  final String sourceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final facts = [
      if (albumCount > 0) t.music.albumsCount(count: albumCount),
      if (songs.isNotEmpty) t.music.songsCount(count: songs.length),
    ];
    final player = ref.read(musicPlayerProvider.notifier);
    return MusicDetailHero(
      kind: musicBrowseSourceLabel(ref, t, sourceId),
      fallbackIcon: DsIcons.userRound,
      coverUri: avatarUri,
      fallbackTitle: name,
      title: name,
      facts: facts,
      roundCover: true,
      onPlayAll: songs.isEmpty ? null : () => unawaited(player.playAll(songs)),
      playSemanticLabel: t.music.playHotSongs,
      playLabel: t.music.playHotSongs,
      actions: [
        if (songs.isNotEmpty)
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.listPlus, size: 16),
            onPressed: () => unawaited(showAddTracksToPlaylistDialog(context, ref, songs)),
            child: Text(t.music.addToPlaylist),
          ),
      ],
    );
  }
}

final class _RelatedArtistsRail extends ConsumerWidget {
  const _RelatedArtistsRail({required this.request});

  final MusicArtistRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    return ref.watch(musicRelatedArtistsProvider(request)).when(
      loading: () => const SizedBox.shrink(),
      error: (error, _) => const SizedBox.shrink(),
      data: (artists) {
        if (artists.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MusicBrowseSection(title: t.music.relatedArtists),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: inset),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s16,
                children: [
                  for (final artist in artists)
                    MusicArtistCard(
                      name: artist.name,
                      sourceLabel: musicBrowseSourceLabel(ref, t, request.sourceId),
                      avatarUri: artist.avatarUri?.toString(),
                      onPressed: () => openMusicArtist(
                        context,
                        sourceId: request.sourceId,
                        artist: artist.name,
                        artistId: artist.artistId,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: DsSpace.s8),
          ],
        );
      },
    );
  }
}
