/// One collection's archives panel — the space page's collection rail read
/// as a list: the season's or series' recordings, newest first, paged by
/// scroll. Hosted by the app panel like the archive's details sheet is — a
/// side panel where the window is wide, a bottom sheet where it is not.
library;

import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show kVodFetchTimeout, vodClientProvider;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show VodVideoRow, vodDateText;
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart' show AppPanel, SkeletonRows, cachedImage, showAppPanel;

/// Opens one collection's archives panel.
Future<void> showVodCollectionPanel(BuildContext context, {required int mid, required ReplayCollection collection}) {
  return showAppPanel<void>(
    context: context,
    routeSettings: RouteSettings(name: '/vod/collection/${collection.key}'),
    builder: (sheetContext) => AppPanel(
      title: Text(collection.name),
      semanticLabel: collection.name,
      scrollable: false,
      child: VodCollectionArchives(mid: mid, collection: collection),
    ),
  );
}

/// One collection's recordings, paged by scroll — the rows keep their own
/// viewport so the panel holds its height while pages append under it.
final class VodCollectionArchives extends ConsumerStatefulWidget {
  /// Reads [collection] under [mid].
  const VodCollectionArchives({required this.mid, required this.collection, super.key});

  /// The uploader the collection belongs to.
  final int mid;

  /// The collection whose archives the panel lists.
  final ReplayCollection collection;

  @override
  ConsumerState<VodCollectionArchives> createState() => _VodCollectionArchivesState();
}

final class _VodCollectionArchivesState extends ConsumerState<VodCollectionArchives> {
  final ScrollController _scroll = ScrollController();
  final List<VodVideo> _videos = [];
  int _nextPage = 1;
  bool _hasMore = true;
  bool _loading = false;

  /// The first ask's failure: the list keeps none, so the pane's error state
  /// belongs to the head alone — a tail's failure is a footer retry.
  Object? _headError;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    unawaited(_load());
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _loading || _headError != null) return;
    if (_scroll.position.extentAfter < 600) unawaited(_load());
  }

  void _openVideo(VodVideo video) {
    final bvid = video.bvid ?? video.id;
    if (bvid.isEmpty) return;
    unawaited(context.push('/vod/$bvid'));
  }

  Future<void> _load() async {
    if (_loading || !_hasMore) return;
    setState(() => _loading = true);
    try {
      final answer = await ref
          .read(vodClientProvider)
          .replayArchives(widget.mid, widget.collection, page: _nextPage)
          .timeout(kVodFetchTimeout);
      if (!mounted) return;
      // Pages can overlap: an archive the list already holds is not
      // appended a second time (the browse feeds' own merge rule).
      final seen = {for (final video in _videos) video.bvid ?? video.id};
      final incoming = [
        for (final archive in answer.items)
          if (seen.add(archive.bvid))
            VodVideo(
              id: archive.bvid,
              bvid: archive.bvid,
              title: archive.title,
              coverUrl: archive.coverUrl,
              duration: archive.duration,
              playCount: archive.playCount,
            ),
      ];
      setState(() {
        _videos.addAll(incoming);
        _nextPage++;
        _hasMore = answer.hasMore && incoming.isNotEmpty;
        _loading = false;
        _headError = null;
      });
    } on Object catch (failure) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        // The head's failure is the pane's own state; a later page's is the
        // footer's row. Both keep the type they were raised with (the
        // search state's rule — wrapping trades the transport's typed
        // sentence for a diagnostic string).
        if (_videos.isEmpty) _headError = failure;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    if (_headError != null && _videos.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(DsSpace.s16),
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.listMusic),
          title: Text(t.vod.collectionFailed),
          description: Text(vodFailureText(_headError)),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => unawaited(_load()),
              child: Text(t.common.retry),
            ),
          ],
        ),
      );
    }
    if (_videos.isEmpty && _loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: DsSpace.s16),
        child: SkeletonRows(rows: 6),
      );
    }
    if (_videos.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(DsSpace.s16),
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.listMusic),
          title: Text(t.vod.collectionEmptyTitle),
          description: Text(t.vod.collectionEmptyDescription),
        ),
      );
    }
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s16, DsSpace.s4, DsSpace.s16, DsSpace.s12),
      itemCount: 1 + _videos.length + (_hasMore || _headError != null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == 0) return _collectionHead(context);
        final videoIndex = index - 1;
        if (videoIndex >= _videos.length) {
          // The tail's one slot: the next page's spinner, or the failed
          // page's retry — a refusal never eats the rows above it.
          if (_headError != null) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpace.s8),
              child: Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(
                    child: Text(
                      vodFailureText(_headError),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: DsTheme.of(context).typography.caption.copyWith(color: colors.textMuted),
                    ),
                  ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    onPressed: () => unawaited(_load()),
                    child: Text(t.common.retry),
                  ),
                ],
              ),
            );
          }
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: DsSpace.s12),
            child: Center(child: DsSpinner()),
          );
        }
        final video = _videos[videoIndex];
        return VodVideoRow(video: video, onOpen: () => _openVideo(video), flat: true);
      },
    );
  }

  /// The season page's own face above the recordings: the collection's
  /// cover beside its name and its last update — the space list's card,
  /// stood at the head of what it opens.
  Widget _collectionHead(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final cover = widget.collection.cover.trim();
    final updated = widget.collection.updated > 0
        ? t.vod.collectionUpdated(
            date: vodDateText(DateTime.fromMillisecondsSinceEpoch(widget.collection.updated * 1000)),
          )
        : null;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s16, DsSpace.s8, DsSpace.s16, DsSpace.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s12,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(theme.radii.nested(theme.radii.card, DsSpace.s8)),
            child: SizedBox(
              width: 128,
              height: 72,
              child: cover.isEmpty
                  ? ColoredBox(
                      color: colors.field,
                      child: Center(
                        child: DsIcon(DsIcons.listMusic, size: theme.sizes.iconLg, color: colors.textSubtle),
                      ),
                    )
                  : DsImage(
                      image: cachedImage(cover, policy: ImageCachePolicies.topicCover),
                      aspectRatio: 16 / 9,
                      semanticLabel: widget.collection.name,
                    ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s4,
              children: [
                Text(
                  widget.collection.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.title.copyWith(color: colors.text),
                ),
                if (updated != null) Text(updated, style: theme.typography.caption.copyWith(color: colors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
