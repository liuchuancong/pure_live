import 'dart:async' show unawaited;
import 'dart:math' as math;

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
import 'package:pure_live/modules/music/widgets/music_cover_card.dart';
import 'package:pure_live/shared/grids/card_grid.dart';
import 'package:pure_live/shared/grids/room_cover_chip.dart' show RoomCoverChip;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/utils/audience_format.dart';
import 'package:pure_live/shared/widgets/cover_fallback.dart';
import 'package:pure_live/shared/widgets/pull_to_refresh.dart' show buildDsRefreshIndicator;

/// The widest a playlist card gets before the grid takes another column, and
/// the narrowest one may get.
const double kMusicPlaylistCardMaxWidth = 236;
const double kMusicPlaylistCardMinWidth = 150;

/// Base information block height under a square playlist card.
const double kMusicPlaylistInfoHeight = 82;

/// The information block's height grown with system text — one formula shared
/// by the card and the wall's grid extent so neither ever overflows.
double musicPlaylistInfoHeight(BuildContext context) =>
    musicCoverCardInfoExtent(context, base: kMusicPlaylistInfoHeight);

/// One playlist as a square-cover card: 1:1 art (or 2×2 mosaic), at most one
/// top-start badge, the wired play disc (when [onPlay] is given), and a
/// two-line title + one metadata line under it that grows with text scale.
final class MusicPlaylistCard extends StatelessWidget {
  MusicPlaylistCard.own({
    required MusicPlaylist playlist,
    this.onOpen,
    this.onPlay,
    this.menuBuilder,
    super.key,
  }) : title = playlist.name,
       coverUrl = playlist.tracks.where((track) => track.coverUri != null).firstOrNull?.coverUri?.toString(),
       mosaicUrls = [
         for (final track in playlist.tracks)
           if (track.coverUri != null) track.coverUri.toString(),
       ],
       creator = '',
       plays = 0,
       trackCount = playlist.tracks.length,
       smart = false;

  MusicPlaylistCard.smart({
    required String name,
    required List<audio.MusicTrack> tracks,
    this.onOpen,
    this.onPlay,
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

  MusicPlaylistCard.online({
    required MusicPlaylistInfo info,
    this.onOpen,
    this.onPlay,
    this.menuBuilder,
    super.key,
  }) : title = info.name,
       coverUrl = info.cover,
       mosaicUrls = const [],
       creator = info.author,
       plays = info.playCount,
       trackCount = info.trackCount,
       smart = false;

  final String title;
  final String? coverUrl;
  final List<String> mosaicUrls;
  final String creator;
  final int plays;
  final int trackCount;
  final bool smart;
  final VoidCallback? onOpen;

  /// Direct-play verb for the cover's play disc — separate from [onOpen].
  final VoidCallback? onPlay;
  final WidgetBuilder? menuBuilder;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final topBadge = smart
        ? RoomCoverChip(text: t.music.smartBadge, icon: DsIcons.wand, maxWidth: 96, compact: true)
        : trackCount > 0
        ? RoomCoverChip(text: t.music.songsCount(count: trackCount), icon: DsIcons.listMusic, maxWidth: 110, compact: true)
        : null;
    return MusicCoverCard(
      title: title,
      imageUrl: coverUrl ?? '',
      infoExtent: kMusicPlaylistInfoHeight,
      metadata: creator.isEmpty ? null : creator,
      bare: true,
      onOpen: onOpen,
      onPlay: onPlay,
      menuBuilder: menuBuilder,
      badge: topBadge,
      cover: mosaicUrls.length >= 4
          ? MusicMosaicCover(imageUrls: mosaicUrls, fallbackTitle: title)
          : smart && mosaicUrls.isEmpty
          ? const _WandCover()
          : null,
      cornerChip: plays > 0
          ? RoomCoverChip(text: AudienceFormat.format(plays), icon: DsIcons.play, maxWidth: 96, compact: true)
          : null,
    );
  }
}

const int _kMosaicCovers = 4;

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

/// Four covers in a 2×2 mosaic (fewer than four fills with the first).
final class MusicMosaicCover extends StatelessWidget {
  const MusicMosaicCover({required this.imageUrls, required this.fallbackTitle, super.key});

  final List<String> imageUrls;
  final String fallbackTitle;

  @override
  Widget build(BuildContext context) {
    final urls = imageUrls.take(_kMosaicCovers).toList();
    if (urls.isEmpty) return CoverFallback(title: fallbackTitle);
    Widget cell(String url) => DsImage(
      image: cachedImage(url, policy: ImageCachePolicies.albumCover),
      aspectRatio: 1,
      semanticLabel: fallbackTitle,
      fallback: const ColoredBox(color: Color(0x14000000)),
    );
    if (urls.length < _kMosaicCovers) return cell(urls.first);
    return Column(
      spacing: DsSpace.s3,
      children: [
        Expanded(
          child: Row(
            spacing: DsSpace.s3,
            children: [Expanded(child: cell(urls[0])), Expanded(child: cell(urls[1]))],
          ),
        ),
        Expanded(
          child: Row(
            spacing: DsSpace.s3,
            children: [Expanded(child: cell(urls[2])), Expanded(child: cell(urls[3]))],
          ),
        ),
      ],
    );
  }
}

/// A responsive square-cover wall with lazy tiles and paged append. Its
/// `mainAxisExtent` equals `coverWidth + musicCoverCardInfoExtent(...)` — the
/// exact height the card computes — so textScale 1.3–1.5 never overflows.
final class MusicPlaylistGrid<T> extends ConsumerStatefulWidget {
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

  final List<T> items;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final int headCount;
  final Widget Function(BuildContext context, int index)? headItemBuilder;
  final bool isLoading;
  final bool hasMore;
  final Future<void> Function()? onLoadMore;
  final Future<void> Function()? onRefresh;
  final EdgeInsetsGeometry? padding;

  @override
  ConsumerState<MusicPlaylistGrid<T>> createState() => _MusicPlaylistGridState<T>();
}

final class _MusicPlaylistGridState<T> extends ConsumerState<MusicPlaylistGrid<T>> {
  bool _asking = false;
  static const double _loadMoreReach = 600;

  void _onScroll(ScrollNotification notification) {
    final onLoadMore = widget.onLoadMore;
    if (_asking || onLoadMore == null || !widget.hasMore || widget.isLoading) return;
    if (notification.depth != 0) return;
    if (notification.metrics.pixels < notification.metrics.maxScrollExtent - _loadMoreReach) return;
    _asking = true;
    unawaited(onLoadMore().whenComplete(() {
      if (mounted) setState(() => _asking = false);
    }));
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
          final content = math.max<double>(0, constraints.maxWidth - padding.horizontal);
          final spacing = browse.crossSpacing;
          double width(int columns) => columns <= 0 ? content : (content - spacing * (columns - 1)) / columns;

          int columnsOfWidth() {
            var columns = 1;
            while (columns < 12 && width(columns + 1) >= kMusicPlaylistCardMinWidth && width(columns) > kMusicPlaylistCardMaxWidth) {
              columns++;
            }
            return columns < 1 ? 1 : columns;
          }

          var columns = columnsOfWidth();
          if (content <= 0) {
            columns = 1;
          } else {
            columns = pinnedColumnsForWidth(
              content,
              spacing: spacing,
              pinned: browse.gridColumns,
              base: columns,
              minWidth: kMusicPlaylistCardMinWidth,
            );
            if (content < 600) {
              final maxByMin = math.max(1, ((content + spacing) / (136 + spacing)).floor());
              final phoneBase = browse.phoneColumns.clamp(1, 4);
              columns = math.min(phoneBase, maxByMin);
            }
          }
          columns = math.max(1, columns);
          final infoExtent = musicPlaylistInfoHeight(context);
          final delegate = SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: columnExtentForWidth(content, columns, spacing),
            mainAxisSpacing: browse.mainSpacing,
            crossAxisSpacing: spacing,
            mainAxisExtent: math.max(0, width(columns)) + infoExtent,
          );
          if (widget.items.isEmpty && widget.isLoading && headCount == 0) {
            return GridView.builder(
              padding: padding,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: delegate,
              itemCount: columns * 3,
              itemBuilder: (context, index) => const DsSkeleton.block(width: double.infinity, height: double.infinity),
            );
          }
          return GridView.builder(
            padding: padding,
            physics: refresh == null ? null : const AlwaysScrollableScrollPhysics(),
            gridDelegate: delegate,
            itemCount: headCount + widget.items.length + (widget.isLoading && widget.hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == headCount + widget.items.length) {
                return const Center(child: DsSpinner(style: DsSpinnerStyle(size: 20)));
              }
              if (index < headCount) return head!(context, index);
              return widget.itemBuilder(context, widget.items[index - headCount]);
            },
          );
        },
      ),
    );
    return refresh == null
        ? collection
        : CustomRefreshIndicator(onRefresh: refresh, builder: buildDsRefreshIndicator, child: collection);
  }
}

/// The dark glass `⋮` trigger in a cover's top-end corner.
final class MusicCardMenuButton extends StatelessWidget {
  const MusicCardMenuButton({required this.semanticLabel, required this.items, super.key});

  final String semanticLabel;
  final List<DsMenuItem> items;

  @override
  Widget build(BuildContext context) {
    return DsMenuAnchor(
      semanticLabel: semanticLabel,
      align: DsAlign.end,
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
