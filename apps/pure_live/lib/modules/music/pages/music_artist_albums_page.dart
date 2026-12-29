import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/navigation/shell_navigation.dart' show pushFromOverlay;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/browse/browse/music_browse.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_browse_links.dart' show openMusicAlbum;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart';
import 'package:pure_live/modules/music/widgets/music_cover_card.dart';
import 'package:pure_live/modules/music/widgets/music_detail_chrome.dart';
import 'package:pure_live/shared/shared.dart' show NavigationItem;

/// One artist's 全部专辑: paged from the platform and grouped by release
/// year, under `ModuleRouteChrome` with the artist's name in the bar title.
final class MusicArtistAlbumsPage extends ConsumerWidget {
  const MusicArtistAlbumsPage({required this.sourceId, required this.name, this.artistId, super.key});

  final String sourceId;
  final String name;
  final String? artistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final sources = ref.watch(musicSourceListProvider);
    final capable = musicArtistSourceIn(sources, sourceId) != null;
    return buildMusicDetailRouteShell(
      title: '$name · ${t.music.allAlbums}',
      navItem: NavigationItem.musicDiscover,
      body: !capable
          ? musicCapabilityUnsupportedState(
              context: context,
              icon: DsIcons.discAlbum,
              title: t.music.artistUnsupported,
              description: t.music.browseUnsupportedHint(source: musicBrowseSourceLabel(ref, t, sourceId)),
              extraActions: [
                DsButton(
                  onPressed: () => pushFromOverlay(
                    context,
                    Uri(path: RouteNames.musicSearch, queryParameters: {'q': name, 'source': sourceId}).toString(),
                  ),
                  child: Text(t.music.artistWorksSearch),
                ),
              ],
            )
          : _DiscographyBody(request: (sourceId: sourceId, name: name, artistId: artistId)),
    );
  }
}

typedef _YearShelf = ({int? year, List<MusicAlbum> albums});

final class _DiscographyBody extends ConsumerStatefulWidget {
  const _DiscographyBody({required this.request});

  final ({String sourceId, String name, String? artistId}) request;

  @override
  ConsumerState<_DiscographyBody> createState() => _DiscographyBodyState();
}

final class _DiscographyBodyState extends ConsumerState<_DiscographyBody> {
  final ScrollController _scroll = ScrollController();
  final List<MusicAlbum> _albums = [];
  final Set<String> _seen = {};

  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    unawaited(_loadMore());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.extentAfter < 600) unawaited(_loadMore());
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final next = await ref.read(musicArtistAlbumsPageProvider(widget.request, page: _page + 1).future);
      if (!mounted) return;
      setState(() {
        _page += 1;
        _hasMore = next.hasMore;
        _loading = false;
        for (final album in next.items) {
          if (_seen.add(album.id)) _albums.add(album);
        }
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  Future<void> _playAlbum(MusicAlbum album) async {
    try {
      final detail = await ref.read(
        musicAlbumProvider((sourceId: widget.request.sourceId, albumId: album.id)).future,
      );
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
    final theme = DsTheme.of(context);
    final inset = PageLayoutScope.insetOf(context);
    if (_page == 0 && _loading) return musicScrollableCenter(const MusicBrowseLoading());
    if (_page == 0 && _error != null) {
      return musicScrollableCenter(
        MusicBrowseFailure(
          title: t.music.albumsLoadFailed,
          error: _error!,
          onRetry: () => unawaited(_loadMore()),
        ),
      );
    }
    if (_albums.isEmpty) {
      return musicScrollableCenter(
        DsEmptyState(
          icon: const DsIcon(DsIcons.discAlbum),
          title: Text(t.music.albumEmptyTitle),
          description: Text(t.music.albumEmptyDescription),
        ),
      );
    }
    final infoExtent = musicCoverCardInfoExtent(context, base: kMusicCoverCardInfoExtent);
    return LayoutBuilder(
      builder: (context, constraints) {
        final contentW = constraints.maxWidth - inset * 2;
        const spacing = DsSpace.s12;
        final columns = math.min<int>(8, math.max<int>(1, (contentW / 164).floor()));
        final cellW = (contentW - spacing * (columns - 1)) / columns;
        return CustomScrollView(
          controller: _scroll,
          slivers: [
            for (final (:year, :albums) in _shelvesOf(_albums)) ...[
              SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(inset, DsSpace.s16, inset, DsSpace.s8),
                      child: Text(
                        year == null ? t.music.yearUnknown : '$year',
                        style: theme.typography.title.copyWith(color: theme.colors.text),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: inset),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: spacing,
                        crossAxisSpacing: spacing,
                        mainAxisExtent: cellW + infoExtent,
                      ),
                      itemCount: albums.length,
                      itemBuilder: (context, index) {
                        final album = albums[index];
                        final facts = [album.artist, if (album.year != null) '${album.year}']
                            .where((part) => part.isNotEmpty)
                            .join(' · ');
                        return MusicCoverCard(
                          title: album.name,
                          imageUrl: album.coverUri?.toString() ?? '',
                          metadata: facts.isEmpty ? t.music.songArtistUnknown : facts,
                          onOpen: () => openMusicAlbum(context, sourceId: widget.request.sourceId, albumId: album.id),
                          onPlay: () => unawaited(_playAlbum(album)),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
            SliverToBoxAdapter(
              child: _Footer(
                loading: _loading,
                error: _error,
                hasMore: _hasMore,
                onLoadMore: () => unawaited(_loadMore()),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: DsSpace.s24)),
          ],
        );
      },
    );
  }

  List<_YearShelf> _shelvesOf(List<MusicAlbum> albums) {
    final byYear = <int?, List<MusicAlbum>>{};
    for (final album in albums) {
      (byYear[album.year] ??= []).add(album);
    }
    final years = byYear.keys.whereType<int>().toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final year in years) (year: year, albums: byYear[year]!),
      if (byYear[null] case final unknown?) (year: null, albums: unknown),
    ];
  }
}

final class _Footer extends StatelessWidget {
  const _Footer({required this.loading, required this.error, required this.hasMore, required this.onLoadMore});

  final bool loading;
  final Object? error;
  final bool hasMore;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, 0),
      child: Center(
        child: switch ((error, hasMore)) {
          (Object _, true) => DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: onLoadMore,
            child: Text(t.music.loadMore),
          ),
          (_, true) => const DsSpinner(),
          (_, false) => const SizedBox.shrink(),
        },
      ),
    );
  }
}
