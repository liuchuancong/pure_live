import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/vod/library/vod_library.dart'
    show VodHistoryEntry, vodHistoryProvider;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show VodVideoRow, kVodCardListDesignHeight;
import 'package:pure_live/shared/shared.dart' show AdaptiveLayoutScope, FeedSectionHeader;

/// The video home's continue-watching band: the archives this device stopped
/// in, the player's own checkpoints read back as one rail — the cinema page's
/// resume card carried onto the station's home and across as many entries as
/// the band holds. Finished archives stand down (a finished watch is not a
/// place to continue from, the resume point's own rule), and an empty hand
/// draws nothing at all: a home whose wall is the whole page keeps its full
/// height.
///
/// The band sits above the wall, the cinema page's resume card's own place —
/// the feed grid owns its scroll and its pager, so a band that scrolled away
/// would have to rebuild the wall as slivers for one row of convenience.
final class VodContinueRail extends ConsumerWidget {
  /// The rail over [onOpen]; at most [limit] entries stand in it.
  const VodContinueRail({required this.onOpen, this.limit = 12, super.key});

  /// Opens the archive the entry points at.
  final ValueChanged<VodVideo> onOpen;

  /// How many entries the rail holds at most — the newest wins.
  final int limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = [
      for (final entry in ref.watch(vodHistoryProvider))
        if (!entry.completed) entry,
    ].take(limit).toList(growable: false);
    if (entries.isEmpty) return const SizedBox.shrink();
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          // The count rides beside the name: a band of checkpoints is a
          // queue the viewer reads by size as much as by its rows.
          FeedSectionHeader(title: t.vod.continueWatching, caption: t.vod.personalCount(count: entries.length)),
          SizedBox(
            height: _tileHeight(context, _tileWidth(context)),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: entries.length,
              separatorBuilder: (context, _) => const SizedBox(width: DsSpace.s8),
              itemBuilder: (context, index) => _ContinueCard(entry: entries[index], onOpen: onOpen),
            ),
          ),
        ],
      ),
    );
  }

  /// The rail row's tile height: the compact row's own budget, scaled with
  /// the viewer's text the way the card walls scale theirs — the cover is a
  /// fixed-width figure, so large text grows the words past it and the tile
  /// follows the words instead of clipping them.
  static double _tileHeight(BuildContext context, double tileWidth) {
    final theme = DsTheme.of(context);
    final scaler = AdaptiveLayoutScope.textScalerOf(context);
    double line(TextStyle style) => scaler.scale((style.fontSize ?? 12) * (style.height ?? 1.2));
    // The row's cover inside the card's s8 padding, the compact cut's own
    // widths (a narrower tile takes the 116 sliver, a wider one the 132
    // rail cover); the words are two title lines, one meta line and the
    // gap between them.
    final contentWidth = tileWidth - DsSpace.s8 * 2;
    final cover = (contentWidth < 360 ? 116 : 132) * 9 / 16;
    final words = line(theme.typography.body) * 2 + line(theme.typography.caption) + DsSpace.s4;
    return math.max(math.max(cover, words) + DsSpace.s8 * 2, kVodCardListDesignHeight);
  }

  /// The rail row's tile width: the 340 design the compact row cut was
  /// drawn for — the cover near half the row, the words beside it readable
  /// — grown with the viewer's text, and on a window narrower than the
  /// design capped to a card plus a peek of the next one, the way a
  /// carousel promises its continuation instead of ending at the edge.
  static double _tileWidth(BuildContext context) {
    final scaler = AdaptiveLayoutScope.textScalerOf(context);
    final content = PageLayoutScope.contentWidthOf(context);
    final double peek = math.max(260, content * 0.88);
    return math.min(scaler.scale(_kDesignTileWidth), peek);
  }

  /// The rail row's tile width at the design scale.
  static const double _kDesignTileWidth = 340;
}

/// One continue-watching tile: the compact row with the watched stripe along
/// the cover's foot, opening onto the page that resumes where the stripe
/// ends.
final class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.entry, required this.onOpen});

  final VodHistoryEntry entry;

  final ValueChanged<VodVideo> onOpen;

  @override
  Widget build(BuildContext context) {
    // The checkpoint's own record is the shelf's row shape; its [VodVideo]
    // face is the shape the row draws.
    final video = entry.video.video;
    final seconds = entry.video.durationSeconds;
    final progress = seconds == null || seconds <= 0
        ? null
        : (entry.positionSeconds / seconds).clamp(0.0, 1.0);
    final width = VodContinueRail._tileWidth(context);
    return SizedBox(
      width: width,
      height: VodContinueRail._tileHeight(context, width),
      child: VodVideoRow(
        video: video,
        compact: true,
        progress: progress,
        onOpen: () => onOpen(video),
      ),
    );
  }
}
