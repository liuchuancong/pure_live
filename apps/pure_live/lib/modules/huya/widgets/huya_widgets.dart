import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/huya/widgets/huya_video_card.dart';
import 'package:pure_live/shared/shared.dart';

/// One card in a Huya grid, with the stand it holds on a board.
typedef HuyaCard = ({HuyaVideo source, VodVideo video, int rank});

/// The widest a video card gets on the station's pages: denser than the
/// shared browse ceiling, because the station's cards are a 16:9 cover over
/// one title line — at the shared 340 a wide window shows six enormous
/// frames where the station's own home shows eight modest ones.
const double kHuyaVideoCardWidth = 260;

/// The narrowest that card may get before the row takes a column back
/// rather than thinning the covers into slivers.
const double kHuyaVideoCardMinWidth = 200;

/// The card extent the station's grids give themselves over [content]
/// pixels, or null where the shared measure should answer: a window too
/// narrow for two cards is the phone's, whose own column count speaks.
/// The viewer's own column count may only densify this wall — it raises the
/// station's count when it asks for more — never fatten it: a low count on
/// a wide window is exactly the fat-cover wall this station's measure
/// exists to answer, so the station's cap always governs.
double? huyaVideoCardExtent(double content, BrowseSettings browse) {
  if (content < kBrowseCardMinWidth * 2 + browse.crossSpacing) return null;
  double width(int columns) => (content - browse.crossSpacing * (columns - 1)) / columns;
  var columns = math.max(1, ((content + browse.crossSpacing) / (kHuyaVideoCardWidth + browse.crossSpacing)).ceil());
  if (columns > 1 && width(columns) < kHuyaVideoCardMinWidth) columns--;
  return columnExtentForWidth(
    content,
    pinnedColumnsForWidth(
      content,
      spacing: browse.crossSpacing,
      pinned: browse.gridColumns,
      base: columns,
      minWidth: kHuyaVideoCardMinWidth,
    ),
    browse.crossSpacing,
  );
}

/// The module's one in-place state pane: the spinner a first read waits
/// under, or the failure with its way back in. Every surface the grid does
/// not own — a strip that has not arrived, an uploader's page — shows its
/// wait and its failure through this, so the wording and the retry stay one
/// shape module-wide.
final class HuyaLoadPanes extends StatelessWidget {
  /// The pane for [loading] or [error]; [error] wins.
  const HuyaLoadPanes({required this.loading, required this.onRetry, this.error, this.icon = DsIcons.film, super.key});

  /// Whether the first read is in flight. Settled and unanswered is an
  /// empty surface, and it says so — a skeleton that never leaves reads as
  /// a hang (the rank page's empty-board answer wore one for good).
  final bool loading;

  /// The failure's message, when there is one.
  final String? error;

  /// Reads again after a failure.
  final VoidCallback onRetry;

  /// The pane's glyph, the surface's own.
  final DsIconData icon;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    // A blank line is the failure-text layer's "nothing failed" — the pages
    // feed the mapped string straight through, so the no-failure case
    // arrives as an empty message, not a null one.
    final message = error?.trim();
    if (message != null && message.isNotEmpty) {
      return Center(
        child: DsEmptyState(
          icon: DsIcon(icon),
          title: Text(t.huya.errorTitle),
          description: Text(message),
          actions: [DsButton(variant: DsButtonVariant.secondary, onPressed: onRetry, child: Text(t.common.retry))],
        ),
      );
    }
    if (!loading) {
      return Center(
        child: DsEmptyState(icon: DsIcon(icon), title: Text(t.common.empty)),
      );
    }
    // The waiting face is the grid's own skeleton, the panes' siblings'
    // way — a bare spinner left the first paint reading as a hang.
    return const Center(child: SkeletonRows(rows: 6, trailing: false));
  }
}

/// One page of the station's videos as the shared card grid: the viewer's
/// own card/list layout and spacing, the board's stand over the cover when
/// [ranked], and the grid's own skeletons, footer and empty state.
final class HuyaVideoGrid extends ConsumerWidget {
  /// The grid over [videos].
  const HuyaVideoGrid({
    required this.videos,
    required this.loading,
    required this.hasMore,
    required this.onLoadMore,
    required this.onOpen,
    this.scrollController,
    this.storageKey,
    this.error,
    this.onRetry,
    this.onRefresh,
    this.emptyTitle,
    this.emptyDescription,
    this.ranked = false,
    this.preview = false,
    super.key,
  });

  /// The rows the source has answered so far.
  final List<HuyaVideo> videos;

  /// Whether a page is in flight.
  final bool loading;

  /// Whether the source may still have more.
  final bool hasMore;

  /// Asks for the next page.
  final Future<void> Function() onLoadMore;

  /// Opens one video by its station id.
  final ValueChanged<String> onOpen;

  /// The grid's scroll controller, when the page keeps one.
  final ScrollController? scrollController;

  /// What one feed's grid is, as a storage key: keepScrollOffset restores
  /// only through a PageStorageKey on the attach path (the areas page's own
  /// rule), and a feed switch is a new grid — the key both recreates the
  /// pager and lets the kept controller put the viewer back where the list
  /// was. Null keeps the old shape: re-attach at the top.
  final String? storageKey;

  /// The failure to show in place of rows.
  final String? error;

  /// Reads again after a failure.
  final VoidCallback? onRetry;

  /// Reloads the whole page.
  final Future<void> Function()? onRefresh;

  /// What an empty page says as its title.
  final String? emptyTitle;

  /// What an empty page says under that title.
  final String? emptyDescription;

  /// Whether the cards wear their 1-based stand on the board.
  final bool ranked;

  /// Whether the cards play their cover on a pointer's dwell — the walls'
  /// affordance; the card's own pointer-platform judgment keeps a TV or a
  /// touch surface out of it, and the coverless list rows never carry one.
  final bool preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final browse = ref.watch(browseSettingsProvider);
    final cards = <HuyaCard>[
      for (final (index, video) in videos.indexed)
        (source: video, video: video.asVideo(), rank: ranked ? index + 1 : 0),
    ];
    Widget huyaMenu(BuildContext context, HuyaVideo source, VoidCallback open) {
      final t = context.t;
      final link = 'https://www.huya.com/video/play/${Uri.encodeComponent(source.id)}.html';
      return MusicCoverCardMenu(
        semanticLabel: t.common.more,
        items: [
          DsMenuItem(leading: const DsIcon(DsIcons.play), label: Text(t.player.play), onPressed: open),
          if (source.uploaderId.isNotEmpty)
            DsMenuItem(
              leading: const DsIcon(DsIcons.user),
              label: Text(t.huya.upHome),
              onPressed: () => pushFromOverlay(context, '/huya/u/${Uri.encodeComponent(source.uploaderId)}'),
            ),
          DsMenuItem(
            leading: const DsIcon(DsIcons.link2),
            label: Text(t.huya.copyLink),
            onPressed: () => unawaited(
              Clipboard.setData(ClipboardData(text: link)).then((_) {
                if (!context.mounted) return;
                showDsToast(context: context, title: t.huya.linkCopied, status: DsStatus.success);
              }),
            ),
          ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // The station's own measure, over the content the page really has;
        // the shared answer stands where the viewer's cap or a phone speaks.
        final content = constraints.maxWidth - feedGutter(context).horizontal;
        final grid = PagedCardGrid<HuyaCard>(
          scrollController: scrollController,
          items: cards,
          layout: ref.watch(browseLayoutProvider),
          cardExtent: huyaVideoCardExtent(content, browse),
          // The rows take the walls' card width: switching layouts never
          // resizes the tiles (the live channel lists' own rule).
          listMatchesGridWidth: true,
          // The list row is the room card's: avatar-led, coverless, its own
          // design height.
          listMainAxisExtent: kHuyaCardListDesignHeight,
          listItemBuilder: (context, card) => HuyaVideoCard(
            video: card.video,
            onOpen: () => onOpen(card.video.id),
            listRow: true,
            menuBuilder: (menuContext) => huyaMenu(menuContext, card.source, () => onOpen(card.video.id)),
          ),
          infoExtent: kHuyaCardInfoExtent,
          crossSpacing: browse.crossSpacing,
          mainSpacing: browse.mainSpacing,
          isLoading: loading,
          hasMore: hasMore,
          onLoadMore: onLoadMore,
          error: error,
          onRetry: onRetry,
          onRefresh: onRefresh,
          refreshError: error,
          emptyIcon: DsIcons.film,
          emptyTitle: emptyTitle ?? t.common.empty,
          emptyDescription: emptyDescription,
          itemBuilder: (context, card) => HuyaVideoCard(
            video: card.video,
            rank: card.rank == 0 ? null : card.rank,
            onOpen: () => onOpen(card.video.id),
            menuBuilder: (menuContext) => huyaMenu(menuContext, card.source, () => onOpen(card.video.id)),
          ),
        );
        if (storageKey == null) return grid;
        return KeyedSubtree(key: PageStorageKey(storageKey), child: grid);
      },
    );
  }
}
