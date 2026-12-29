import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/navigation/shell_navigation.dart' show pushFromOverlay;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/browse/browse/music_browse.dart';
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicRecentProvider;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart' show showAddTracksToPlaylistDialog;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart';
import 'package:pure_live/modules/music/widgets/music_detail_chrome.dart';
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_detail_tracks_view.dart' show MusicDetailTracksView;
import 'package:pure_live/shared/shared.dart' show NavigationItem;

/// Similar tracks for one seed track (`MusicTrackRelations` — wy only among
/// built-ins). A hand-typed URL onto an incapable source gets an explanatory
/// empty state and a "search this track" door, never a thrown `StateError`.
final class MusicSimilarPage extends ConsumerWidget {
  const MusicSimilarPage({
    required this.sourceId,
    required this.trackId,
    required this.title,
    required this.artist,
    this.artistId,
    super.key,
  });

  final String sourceId;
  final String trackId;
  final String title;
  final String artist;
  final String? artistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final sources = ref.watch(musicSourceListProvider);
    final capable = musicTrackRelationsIn(sources, sourceId) != null;
    final request = (
      sourceId: sourceId,
      trackId: trackId,
      title: title,
      artist: artist,
      artistId: artistId,
    );
    return buildMusicDetailRouteShell(
      title: t.music.similarPageTitle,
      navItem: NavigationItem.musicDiscover,
      body: !capable
          ? musicCapabilityUnsupportedState(
              context: context,
              icon: DsIcons.sparkles,
              title: t.music.similarUnsupportedTitle,
              description: t.music.similarUnsupportedDesc,
              extraActions: [
                DsButton(
                  onPressed: () => pushFromOverlay(
                    context,
                    Uri(
                      path: RouteNames.musicSearch,
                      queryParameters: {'q': title, 'source': sourceId},
                    ).toString(),
                  ),
                  child: Text(t.music.searchThisSong),
                ),
              ],
            )
          : _SimilarBody(request: request),
    );
  }
}

final class _SimilarBody extends ConsumerWidget {
  const _SimilarBody({required this.request});

  final MusicSimilarRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final recent = ref.watch(musicRecentProvider);
    final playingTrack = ref.watch(musicPlayerProvider.select((s) => s.track));
    final originalCandidates = [
      ?playingTrack,
      ...recent,
    ];
    final seed = originalCandidates
        .where((track) => track.id == request.trackId && track.sourceId == request.sourceId && track.coverUri != null)
        .firstOrNull;
    return ref.watch(musicSimilarTracksProvider(request)).when(
      loading: () => musicScrollableCenter(const MusicBrowseLoading()),
      error: (error, _) => musicScrollableCenter(
        MusicBrowseFailure(
          title: t.music.similarLoadFailed,
          error: error,
          onRetry: () => ref.invalidate(musicSimilarTracksProvider(request)),
        ),
      ),
      data: (tracks) {
        final cover = seed?.coverUri ?? tracks.where((s) => s.coverUri != null).firstOrNull?.coverUri;
        final player = ref.read(musicPlayerProvider.notifier);
        return MusicDetailTracksView(
          tracks: tracks,
          listName: t.music.similarPageTitle,
          hero: MusicDetailHero(
            coverUri: cover,
            fallbackTitle: request.title,
            title: request.title.isEmpty ? t.music.similarPageTitle : request.title,
            kind: musicBrowseSourceLabel(ref, t, request.sourceId),
            fallbackIcon: DsIcons.sparkles,
            facts: [
              if (request.artist.isNotEmpty) request.artist,
              t.music.songsCount(count: tracks.length),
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
          ),
          emptyState: DsEmptyState(
            icon: const DsIcon(DsIcons.sparkles),
            title: Text(t.music.similarEmptyTitle),
            description: Text(t.music.similarEmptyDescription),
          ),
        );
      },
    );
  }
}
