import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/browse/browse/music_browse.dart';
import 'package:pure_live/modules/music/widgets/music_browse_links.dart' show openMusicAlbum;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart';
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/shared.dart' show CoverFallback;

/// One artist's 全部专辑 — the discography their rail opens into: every
/// album the platform holds, grouped by release year, paged until the
/// platform says stop.
///
/// A platform with [MusicArtistDiscography] pages its own endpoint; one
/// without falls back to the albums the artist page itself answered, one
/// page deep and without a next page — the same honest answer its rail
/// already gave, only spread out.
final class MusicArtistAlbumsPage extends ConsumerWidget {
  /// The discography of [name] on [sourceId]; [artistId] rides along when
  /// the route knew the platform's own id.
  const MusicArtistAlbumsPage({required this.sourceId, required this.name, this.artistId, super.key});

  /// The platform that serves the discography.
  final String sourceId;

  /// The artist's name, already the first credit of the credit line.
  final String name;

  /// The platform's artist id, when known.
  final String? artistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    // Escape walks back, the way it leaves the player.
    return CallbackShortcuts(
      bindings: <SingleActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(),
      },
      child: Focus(
        autofocus: true,
        child: ColoredBox(
          color: colors.canvas,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MusicBrowseHeader(title: t.music.allAlbums),
                Expanded(child: _DiscographyBody(request: (sourceId: sourceId, name: name, artistId: artistId))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One year's shelf: the albums the platform released that year, in the
/// order it listed them. `year` null is the platform's own "it never said",
/// and its shelf sits last.
typedef _YearShelf = ({int? year, List<MusicAlbum> albums});

/// The wall of albums, paged from the platform and grouped by year.
final class _DiscographyBody extends ConsumerStatefulWidget {
  const _DiscographyBody({required this.request});

  final ({String sourceId, String name, String? artistId}) request;

  @override
  ConsumerState<_DiscographyBody> createState() => _DiscographyBodyState();
}

final class _DiscographyBodyState extends ConsumerState<_DiscographyBody> {
  final ScrollController _scroll = ScrollController();

  /// The albums in hand, in the pages' arrival order.
  final List<MusicAlbum> _albums = [];

  /// The ids already on the wall: a platform whose paging drifts must not
  /// paint the same album twice.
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

  /// Asks the next page when the wall's end comes near — one screen early,
  /// so a page's round trip is usually done before the reader arrives.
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

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final inset = PageLayoutScope.insetOf(context);
    if (_page == 0 && _loading) return const MusicBrowseLoading();
    if (_page == 0 && _error != null) {
      return MusicBrowseFailure(title: t.music.albumsLoadFailed, error: _error!, onRetry: () => unawaited(_loadMore()));
    }
    if (_albums.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.discAlbum),
          title: Text(t.music.albumEmptyTitle),
          description: Text(t.music.albumEmptyDescription),
        ),
      );
    }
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
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 160,
                    mainAxisSpacing: DsSpace.s12,
                    crossAxisSpacing: DsSpace.s12,
                    childAspectRatio: 0.74,
                  ),
                  itemCount: albums.length,
                  itemBuilder: (context, index) =>
                      _DiscographyCard(album: albums[index], sourceId: widget.request.sourceId),
                ),
              ),
            ],
          ),
        ],
        SliverToBoxAdapter(
          child: _Footer(loading: _loading, error: _error, hasMore: _hasMore, onLoadMore: () => unawaited(_loadMore())),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: DsSpace.s16)),
      ],
    );
  }

  /// Buckets the albums by release year — newest shelf first, the platform's
  /// own order kept inside each shelf, the unsaid years last.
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

/// The wall's tail: the spinner while a page is in flight, the retry when
/// one failed with pages still owed (the wall keeps what it already has),
/// a quiet end otherwise.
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

/// One album on the discography wall — the same face the artist page's rail
/// shows, sized by the wall instead of fixed, opening the album's page.
final class _DiscographyCard extends StatelessWidget {
  const _DiscographyCard({required this.album, required this.sourceId});

  final MusicAlbum album;
  final String sourceId;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final year = album.year;
    final facts = [album.artist, if (year != null) '$year'].where((part) => part.isNotEmpty).join(' · ');
    return DsCard(
      onPressed: () => openMusicAlbum(context, sourceId: sourceId, albumId: album.id),
      style: const DsCardStyle(padding: EdgeInsets.zero),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(theme.radii.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Expanded(
              child: DsImage(
                image: album.coverUri == null
                    ? null
                    : cachedImage(album.coverUri.toString(), policy: ImageCachePolicies.albumCover),
                aspectRatio: 1,
                semanticLabel: album.name,
                fallback: CoverFallback(title: album.name),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, DsSpace.s8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s3,
                children: [
                  Text(
                    album.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.label.copyWith(color: theme.colors.text, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    facts.isEmpty ? t.music.songArtistUnknown : facts,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: theme.colors.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
