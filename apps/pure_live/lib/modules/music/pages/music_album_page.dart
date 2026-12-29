import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/browse/browse/music_browse.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart' show showAddTracksToPlaylistDialog;
import 'package:pure_live/modules/music/widgets/music_browse_links.dart' show openMusicArtist;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart';
import 'package:pure_live/modules/music/widgets/music_detail_chrome.dart';
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_detail_tracks_view.dart' show MusicDetailTracksView;
import 'package:pure_live/shared/shared.dart' show NavigationItem;

/// One online album's detail page on `ModuleRouteChrome` (one bar, one scroll).
final class MusicAlbumPage extends ConsumerWidget {
  const MusicAlbumPage({required this.sourceId, required this.albumId, super.key});

  final String sourceId;
  final String albumId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final sources = ref.watch(musicSourceListProvider);
    final supported = musicAlbumSourceIn(sources, sourceId) != null;
    final request = (sourceId: sourceId, albumId: albumId);
    final loaded = supported ? ref.watch(musicAlbumProvider(request)).value : null;
    return buildMusicDetailRouteShell(
      title: loaded?.album.name.isNotEmpty ?? false ? loaded!.album.name : t.music.albumPageTitle,
      navItem: NavigationItem.musicDiscover,
      body: !supported
          ? musicCapabilityUnsupportedState(
              context: context,
              icon: DsIcons.discAlbum,
              title: t.music.albumUnsupported,
              description: t.music.browseUnsupportedHint(source: musicBrowseSourceLabel(ref, t, sourceId)),
              sourceActions: [
                DsButton(
                  variant: DsButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: Text(t.common.back),
                ),
              ],
            )
          : _AlbumBody(request: request),
    );
  }
}

final class _AlbumBody extends ConsumerWidget {
  const _AlbumBody({required this.request});

  final MusicAlbumRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    return ref.watch(musicAlbumProvider(request)).when(
      loading: () => musicScrollableCenter(const MusicBrowseLoading()),
      error: (error, _) => musicScrollableCenter(
        MusicBrowseFailure(
          title: t.music.albumLoadFailed,
          error: error,
          onRetry: () => ref.invalidate(musicAlbumProvider(request)),
        ),
      ),
      data: (detail) {
        final tracks = detail.tracks;
        return MusicDetailTracksView(
          tracks: tracks,
          listName: detail.album.name,
          hasAlbum: false,
          hero: _AlbumHero(album: detail.album, sourceId: request.sourceId, tracks: tracks),
          emptyState: DsEmptyState(
            icon: const DsIcon(DsIcons.discAlbum),
            title: Text(t.music.albumEmptyTitle),
            description: Text(t.music.albumEmptyDescription),
          ),
        );
      },
    );
  }
}

final class _AlbumHero extends ConsumerWidget {
  const _AlbumHero({required this.album, required this.sourceId, required this.tracks});

  final MusicAlbum album;
  final String sourceId;
  final List<audio.MusicTrack> tracks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final sourceName = musicBrowseSourceLabel(ref, t, sourceId);
    final sources = ref.watch(musicSourceListProvider);
    final canArtist = musicArtistSourceIn(sources, sourceId) != null;
    final knownSeconds = tracks.fold<int>(0, (total, track) {
      final duration = track.duration;
      return total + (duration == null || duration.inMilliseconds <= 0 ? 0 : duration.inSeconds);
    });
    final player = ref.read(musicPlayerProvider.notifier);
    final artistName = album.artist.trim();
    final year = album.year;
    return MusicDetailHero(
      kind: sourceName,
      fallbackIcon: DsIcons.discAlbum,
      coverUri: album.coverUri,
      fallbackTitle: album.name.isEmpty ? t.music.songAlbumUnknown : album.name,
      title: album.name.isEmpty ? t.music.songAlbumUnknown : album.name,
      subtitle: artistName.isEmpty
          ? null
          : canArtist
          ? Align(
              alignment: AlignmentDirectional.centerStart,
              child: DsLink(
                label: artistName,
                inline: true,
                style: DsLinkStyle(
                  foreground: colors.textMuted,
                  textStyle: theme.typography.body,
                  underlineWidth: 0,
                  hovered: DsLinkStyle(foreground: colors.accentText, underlineWidth: 1),
                ),
                onPressed: () => openMusicArtist(context, sourceId: sourceId, artist: artistName, artistId: album.artistId),
              ),
            )
          : Text(artistName, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.typography.body.copyWith(color: colors.textMuted)),
      facts: [
        if (year != null) '$year',
        t.music.songsCount(count: album.trackCount > 0 ? album.trackCount : tracks.length),
        if (knownSeconds > 0) t.music.albumTotalDuration(count: (knownSeconds / 60).ceil()),
      ],
      onPlayAll: tracks.isEmpty ? null : () => unawaited(player.playAll(tracks)),
      playSemanticLabel: t.music.playAll,
      playLabel: t.music.playAll,
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          leading: const DsIcon(DsIcons.listPlus, size: 16),
          onPressed: () => unawaited(showAddTracksToPlaylistDialog(context, ref, tracks)),
          child: Text(t.music.addToPlaylist),
        ),
      ],
    );
  }
}
