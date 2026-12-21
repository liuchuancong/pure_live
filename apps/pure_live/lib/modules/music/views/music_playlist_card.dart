import 'dart:async' show unawaited;

import 'package:custom_refresh_indicator/custom_refresh_indicator.dart';
import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/app.dart' show browseSettingsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/playlists/music_playlists.dart';
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart';
import 'package:pure_live/shared/shared.dart';

/// The widest a playlist card gets before the grid takes another column, and
/// the narrowest one may get: a record at shelf size, never a thumbnail.
const double kMusicPlaylistCardMaxWidth = 236;
const double kMusicPlaylistCardMinWidth = 150;

/// The information block under a playlist card's cover: the name in two lines
/// and, on a list browsed from the source, its creator under them. The measure
/// the station poster cards use for a name plus one listing line — so the cover
/// keeps the rest of the tile, every card of a wall ends at the same line
/// whatever the column width, and the two lines cannot spill over the block.
const double kMusicPlaylistInfoHeight = 82;

/// The information block's designed height, grown with system text so the
/// cover and the grid agree on how much room the name and creator need.
double musicPlaylistInfoHeight(BuildContext context) {
  final scaled = AdaptiveLayoutScope.textScalerOf(context).scale(kMusicPlaylistInfoHeight);
  return scaled < kMusicPlaylistInfoHeight ? kMusicPlaylistInfoHeight : scaled;
}

/// One playlist as a card: the cover leads — a record set straight on the
/// page, rounded at every corner, the song count in a capsule over its foot
/// and, browsed from the source, its play count in an ear at the other corner
/// — and the name sits beneath it in two lines, the creator's own name under
/// that. A list without a cover of its own draws the module's mark, not its
/// title: the block underneath is where the name lives, and a card is not a
/// place to say it twice.
final class MusicPlaylistCard extends StatelessWidget {
  /// A card for the viewer's own list — its cover is the mosaic of the first
  /// few records it holds, instead of leaving every personal playlist as a
  /// blank placeholder tile.
  MusicPlaylistCard.own({required MusicPlaylist playlist, this.onOpen, this.menuBuilder, super.key})
    : title = playlist.name,
      coverUrl = playlist.tracks.where((track) => track.coverUri != null).firstOrNull?.coverUri?.toString(),
      mosaicUrls = [
        for (final track in playlist.tracks)
          if (track.coverUri != null) track.coverUri.toString(),
      ],
      creator = '',
      plays = 0,
      trackCount = playlist.tracks.length,
      smart = false;

  /// A card for a smart list — a list that is a question rather than a
  /// collection. Its cover is the mosaic of the songs it answers with today,
  /// a wand capsule over the cover's foot says it is a rule and not a
  /// hand-made list, and the capsule beside it carries the live count.
  // A field-initializer body cannot read the parameter's fields, so this
  // constructor is not const.
  MusicPlaylistCard.smart({
    required String name,
    required List<audio.MusicTrack> tracks,
    this.onOpen,
    this.menuBuilder,
    super.key,
  }) : title = name,
       coverUrl = tracks.where((track) => track.coverUri != null).firstOrNull?.coverUri?.toString(),
       mosaicUrls = [
         for (final track in tracks)
           if (track.coverUri != null) track.coverUri.toString(),
       ],
       creator = '',
       plays = 0,
       trackCount = tracks.length,
       smart = true;

  /// A card for a playlist browsed from the source.
  // A field-initializer body cannot read the parameter's fields, so this
  // constructor is not const.
  MusicPlaylistCard.online({required MusicPlaylistInfo info, this.onOpen, this.menuBuilder, super.key})
    : title = info.name,
      coverUrl = info.cover,
      mosaicUrls = const [],
      creator = info.author,
      plays = info.playCount,
      trackCount = info.trackCount,
      smart = false;

  /// The playlist's display name.
  final String title;

  /// The cover's address; null draws the fallback tile.
  final String? coverUrl;

  /// The covers of the list's own leading records, in list order — the
  /// mosaic's pieces. Empty for a list browsed from the source, whose cover
  /// is one picture.
  final List<String> mosaicUrls;

  /// The creator's name; empty on the viewer's own lists.
  final String creator;

  /// How many times the list has been played; zero when the platform says no.
  final int plays;

  /// How many tracks the playlist holds; the capsule over the cover.
  final int trackCount;

  /// Whether the list is a smart one — rules, not a hand-made collection;
  /// its card wears the wand capsule.
  final bool smart;

  /// Fired when the card is opened.
  final VoidCallback? onOpen;

  /// Builds the ⋮ in the cover's top-end corner; null leaves the corner to
  /// the capsules.
  final WidgetBuilder? menuBuilder;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    // The play count is the ear on the cover's far corner, the reference
    // players' mark — so the line under the name carries the creator alone.
    final metadata = creator.isEmpty ? null : creator;
    return MusicCoverCard(
      title: title,
      imageUrl: coverUrl ?? '',
      metadata: metadata,
      bare: true,
      onOpen: onOpen,
      menuBuilder: menuBuilder,
      cover: mosaicUrls.length >= 4
          ? MusicMosaicCover(imageUrls: mosaicUrls, fallbackTitle: title)
          // A smart list answering with nothing cover-bearing today still
          // reads as a list of rules, not as an untitled tile.
          : smart && mosaicUrls.isEmpty
          ? const _WandCover()
          : null,
      chips: [
        if (smart) RoomCoverChip(text: t.music.smartBadge, icon: DsIcons.wand, maxWidth: 120, compact: true),
        if (trackCount > 0)
          RoomCoverChip(
            text: t.music.songsCount(count: trackCount),
            icon: DsIcons.listMusic,
            maxWidth: 120,
            compact: true,
          ),
      ],
      cornerChip: plays > 0
          ? RoomCoverChip(text: AudienceFormat.format(plays), icon: DsIcons.play, maxWidth: 120, compact: true)
          : null,
    );
  }
}

/// How many of a list's own records a mosaic cover sets side by side.
const int _kMosaicCovers = 4;

/// The cover of a smart list that has no record art to show: the wand on a
/// tint — the mark its rules give it, in the theme's own colours.
final class _WandCover extends StatelessWidget {
  const _WandCover();

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [colors.accentTint, colors.control],
        ),
      ),
      child: Center(child: DsIcon(DsIcons.wand, size: 40, color: colors.accentText)),
    );
  }
}

/// The cover of a list the viewer made: the first four records' own art as a
/// two-by-two mosaic, the reference players' own-list cover — a list shows
/// what is in it before it is opened. Fewer than four covers leave the first
/// one to fill the tile alone; none fall back to the card's own tile.
final class MusicMosaicCover extends StatelessWidget {
  /// Sets the mosaic of [imageUrls].
  const MusicMosaicCover({required this.imageUrls, required this.fallbackTitle, super.key});

  /// The records' covers, in list order.
  final List<String> imageUrls;

  /// What the fallback tile names when no cover came.
  final String fallbackTitle;

  @override
  Widget build(BuildContext context) {
    final urls = imageUrls.take(_kMosaicCovers).toList();
    if (urls.isEmpty) return CoverFallback(title: fallbackTitle);
    Widget cell(String url) => DsImage(
      image: cachedImage(url, policy: ImageCachePolicies.albumCover),
      aspectRatio: 1,
      semanticLabel: fallbackTitle,
      // A piece that fails leaves its quarter empty rather than a caption
      // printed across the mosaic.
      fallback: const SizedBox.expand(),
    );
    if (urls.length < _kMosaicCovers) return cell(urls.first);
    // Rows and columns rather than a nested grid: two cells by two cells,
    // no delegate naming a column count.
    return Column(
      spacing: DsSpace.s3,
      children: [
        Expanded(
          child: Row(
            spacing: DsSpace.s3,
            children: [
              Expanded(child: cell(urls[0])),
              Expanded(child: cell(urls[1])),
            ],
          ),
        ),
        Expanded(
          child: Row(
            spacing: DsSpace.s3,
            children: [
              Expanded(child: cell(urls[2])),
              Expanded(child: cell(urls[3])),
            ],
          ),
        ),
      ],
    );
  }
}

/// A playlist collection drawn as a wall of covers. Its gaps and columns are
/// the browsing settings', not this module's own: the wall breathes the same
/// air the home feed does.
///
/// The wall appends the source's next page as the viewer nears its end, at
/// every width: a shelf of records is browsed by scrolling, and a numbered
/// pager under a wall of covers read as a table of pages.
final class MusicPlaylistGrid<T> extends ConsumerStatefulWidget {
  /// A grid over [items].
  const MusicPlaylistGrid({
    required this.items,
    required this.itemBuilder,
    this.headCount = 0,
    this.headItemBuilder,
    this.isLoading = false,
    this.hasMore = false,
    this.onLoadMore,
    this.onRefresh,
    this.padding,
    super.key,
  });

  /// The items shown.
  final List<T> items;

  /// Builds one card.
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// How many tiles stand before the first card — the page's own doors and
  /// its lists of another kind (the 新建歌单 tile, the smart lists), laid out
  /// as cards of the same wall.
  final int headCount;

  /// Builds one of the tiles before the cards, by its place among the
  /// `headCount`; null leaves the wall to its cards alone.
  final Widget Function(BuildContext context, int index)? headItemBuilder;

  /// Whether a page is in flight: the footer row shows a spinner.
  final bool isLoading;

  /// Whether another page may exist; [onLoadMore] fires near the end.
  final bool hasMore;

  /// Fetches the next page.
  final Future<void> Function()? onLoadMore;

  /// Reloads the first page when the viewer pulls the grid down.
  final Future<void> Function()? onRefresh;

  /// The grid's outer padding; null keeps the window's gutter.
  final EdgeInsetsGeometry? padding;

  @override
  ConsumerState<MusicPlaylistGrid<T>> createState() => _MusicPlaylistGridState<T>();
}

final class _MusicPlaylistGridState<T> extends ConsumerState<MusicPlaylistGrid<T>> {
  /// One ask in flight at a time: the scroll fires per frame while the
  /// viewer moves.
  bool _asking = false;

  /// How far from the wall's end the next page is asked for.
  static const double _loadMoreReach = 600;

  /// Asks for the next page, once: the notification must be this wall's own
  /// scroll (depth zero), and the viewer must be near its end.
  void _onScroll(ScrollNotification notification) {
    final onLoadMore = widget.onLoadMore;
    if (_asking || onLoadMore == null || !widget.hasMore || widget.isLoading) return;
    if (notification.depth != 0) return;
    if (notification.metrics.pixels < notification.metrics.maxScrollExtent - _loadMoreReach) return;
    _asking = true;
    unawaited(
      onLoadMore().whenComplete(() {
        if (mounted) setState(() => _asking = false);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final refresh = widget.onRefresh;
    final head = widget.headItemBuilder;
    final headCount = head == null ? 0 : widget.headCount;
    final collection = NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        _onScroll(notification);
        return false;
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final browse = ref.watch(browseSettingsProvider);
          final padding = feedGutter(context, custom: widget.padding, top: DsSpace.s8, bottom: DsSpace.s16);
          final content = (constraints.maxWidth - padding.horizontal).clamp(0.0, double.infinity);
          // The viewer's gaps, not this module's own: every feed that follows
          // the browsing settings keeps its cards the same distance apart.
          final spacing = browse.crossSpacing;
          // One card's share of the row at [columns] columns.
          double width(int columns) => (content - spacing * (columns - 1)) / columns;
          // The count the wall has always taken on width alone: the fewest
          // columns that keep a card within the wide measure, less one when
          // that would leave a card narrower than the narrow one.
          int columnsOfWidth() {
            var columns = 1;
            while (width(columns) > kMusicPlaylistCardMaxWidth) {
              columns++;
            }
            if (columns > 1 && width(columns) < kMusicPlaylistCardMinWidth) columns--;
            return columns;
          }

          // The columns the wall takes under the viewer's settings: a phone —
          // a row too narrow for two cards at the narrow measure — keeps the
          // mobile column count directly, cards a little narrower for it;
          // elsewhere the viewer's pin raises the width-derived count when it
          // asks for more, and none leaves that count to say.
          var columns = columnsOfWidth();
          if (content <= 0) {
            columns = 1;
          } else if (content < kMusicPlaylistCardMinWidth * 2 + spacing) {
            columns = browse.phoneColumns;
          } else {
            columns = pinnedColumnsForWidth(
              content,
              spacing: spacing,
              pinned: browse.gridColumns,
              base: columns,
              minWidth: kMusicPlaylistCardMinWidth,
            );
          }
          final delegate = SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: columnExtentForWidth(content, columns, spacing),
            mainAxisSpacing: browse.mainSpacing,
            crossAxisSpacing: spacing,
            mainAxisExtent: width(columns) + musicPlaylistInfoHeight(context),
          );
          // The wall's own silhouette before the covers arrive: cover blocks,
          // not a lone spinner in the first cell.
          if (widget.items.isEmpty && widget.isLoading && headCount == 0) {
            return GridView.builder(
              padding: padding,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: delegate,
              itemCount: columns * 3,
              itemBuilder: (context, index) => const DsSkeleton.block(width: double.infinity),
            );
          }
          return GridView.builder(
            padding: padding,
            // With the gesture on, a short grid still scrolls far enough to
            // pull (the home feed's always-scrollable cards).
            physics: refresh == null ? null : const AlwaysScrollableScrollPhysics(),
            gridDelegate: delegate,
            itemCount: headCount + widget.items.length + (widget.isLoading && widget.hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              // The wall's last cell: a spinner while a page is in flight.
              // The cell is a cover's own box, so the spinner sits in a
              // short row at its foot rather than floating mid-tile.
              if (index == headCount + widget.items.length) {
                return const Padding(
                  padding: EdgeInsets.only(top: DsSpace.s24),
                  child: DsSpinner(style: DsSpinnerStyle(size: 20)),
                );
              }
              // The wall's head tiles stand before the cards, as cards.
              if (index < headCount) return head!(context, index);
              return widget.itemBuilder(context, widget.items[index - headCount]);
            },
          );
        },
      ),
    );
    // The house pull-to-refresh wraps the collection from outside, so the
    // scroll notifications still reach the listener at depth zero.
    return refresh == null
        ? collection
        : CustomRefreshIndicator(onRefresh: refresh, builder: buildDsRefreshIndicator, child: collection);
  }
}

/// The ⋮ a page's own lists carry in the cover's corner: the room card's
/// dark glass circle around a menu anchor.
final class MusicCardMenuButton extends StatelessWidget {
  /// Opens the page's menu for one card.
  const MusicCardMenuButton({required this.semanticLabel, required this.items, super.key});

  /// The button's accessible name.
  final String semanticLabel;

  /// The menu's entries.
  final List<DsMenuItem> items;

  @override
  Widget build(BuildContext context) {
    return DsMenuAnchor(
      semanticLabel: semanticLabel,
      items: items,
      builder: (context, controller, _) => DsTooltip(
        excludeFromSemantics: true,
        message: semanticLabel,
        child: DsButton.icon(
          onPressed: controller.toggle,
          semanticLabel: semanticLabel,
          size: DsSize.xs,
          variant: DsButtonVariant.ghost,
          icon: const DsIcon(DsIcons.ellipsisVertical),
          style: const DsButtonStyle(
            height: 28,
            padding: EdgeInsets.zero,
            background: OnVideoColors.dimLight,
            foreground: OnVideoColors.foreground,
            borderColor: OnVideoColors.edge,
            borderWidth: 1,
          ),
        ),
      ),
    );
  }
}
