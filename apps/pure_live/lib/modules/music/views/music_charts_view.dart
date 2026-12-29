import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/browse/music_lx_browse_providers.dart';
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/sources/registry/music_source.dart'
    show musicSourceListProvider, musicSourceProvider;
import 'package:pure_live/modules/music/views/music_chart_card.dart' show MusicChartWall;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show musicBrowseSourceLabel;
import 'package:pure_live/modules/music/widgets/music_detail_chrome.dart' show musicScrollableCenter;
import 'package:pure_live/shared/network/failure_text.dart' show networkFailureText;
import 'package:pure_live/shared/shared.dart' show CardLayout, FeedWallSkeleton;

/// 排行榜 wall page: source selector, real board-name group capsules, and a
/// responsive wall of board cards whose `onOpen` pushes the board's route
/// detail (no in-place `_catalogId` state that broke on `didUpdateWidget`).
final class MusicChartsView extends ConsumerStatefulWidget {
  const MusicChartsView({this.catalogId, this.onCatalog, super.key});

  /// Legacy optional parameters retained for constructor compatibility;
  /// `MusicPage` passes neither and lets boards open on pushed routes.
  final String? catalogId;
  final ValueChanged<String>? onCatalog;

  @override
  ConsumerState<MusicChartsView> createState() => MusicChartsViewState();
}

final class MusicChartsViewState extends ConsumerState<MusicChartsView> {
  String? _sourceId;
  String _group = '';

  /// Keyword groups shown only when at least one loaded board name matches.
  static const List<String> _groupKeywords = ['飙升', '热歌', '新歌', '流行', '原创', '说唱', '摇滚', '民谣', '电子', '古风'];

  void _openBoard(audio.MusicCatalog board, String fallbackSourceId) {
    final sources = ref.read(musicSourceListProvider);
    final sourceId = musicCatalogSourceIdOf(board.id, sources, fallbackSourceId: fallbackSourceId);
    final callback = widget.onCatalog;
    if (callback != null) {
      callback(board.id);
      return;
    }
    unawaited(
      context.push(RouteNames.musicPlaylistFor(sourceId: sourceId, playlistId: 'chart:${board.id}', title: board.name)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final sources = ref.watch(musicSourceListProvider);
    final defaultSourceId = ref.watch(musicSourceProvider.select((s) => s.id));
    final sourceId = _sourceId ?? defaultSourceId;
    final sourceNames = {for (final s in sources) s.id: musicBrowseSourceLabel(ref, t, s.id)};
    final catalogs = ref.watch(musicSourceCatalogsForProvider(sourceId));

    final sourceMenu = DsMenuAnchor(
      semanticLabel: t.music.searchSourceMenu,
      items: [
        for (final s in sources)
          DsMenuItem(
            label: Text(sourceNames[s.id] ?? s.name),
            trailing: s.id == sourceId ? const DsIcon(DsIcons.check, size: 14) : null,
            onPressed: () => setState(() {
              _sourceId = s.id;
              _group = '';
            }),
          ),
      ],
      builder: (context, menu, _) => DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.music.searchSourceMenu,
        onPressed: menu.toggle,
        trailing: const DsIcon(DsIcons.chevronDown, size: 14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 120),
          child: Text(sourceNames[sourceId] ?? sourceId, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              sourceMenu,
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: DsButton.icon(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    semanticLabel: t.common.refresh,
                    onPressed: () => ref
                      ..invalidate(musicSourceCatalogsForProvider(sourceId))
                      ..invalidate(musicSourceCatalogItemsForProvider),
                    icon: const DsIcon(DsIcons.refreshCw, size: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: catalogs.when(
            skipLoadingOnReload: true,
            // The walls' own waiting face — the grid the answer will fill,
            // shimmering — never a lone spinner over an empty pane.
            loading: () => const FeedWallSkeleton(layout: CardLayout.grid),
            error: (error, _) => musicScrollableCenter(
              DsEmptyState(
                icon: DsIcon(MusicView.toplists.icon),
                title: Text(t.music.chartsFailed),
                description: Text(networkFailureText(error)),
                actions: [
                  DsButton(
                    onPressed: () => ref.invalidate(musicSourceCatalogsForProvider(sourceId)),
                    child: Text(t.common.retry),
                  ),
                ],
              ),
            ),
            data: (boards) {
              if (boards.isEmpty) {
                return musicScrollableCenter(
                  DsEmptyState(
                    icon: DsIcon(MusicView.toplists.icon),
                    title: Text(t.music.chartsEmptyTitle),
                    description: Text(t.music.chartsEmptyDescription),
                  ),
                );
              }
              final groups = [
                for (final keyword in _groupKeywords)
                  if (boards.any((b) => b.name.contains(keyword))) keyword,
              ];
              final effectiveGroup = groups.contains(_group) ? _group : '';
              final shown = effectiveGroup.isEmpty
                  ? boards
                  : [
                      for (final b in boards)
                        if (b.name.contains(effectiveGroup)) b,
                    ];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (groups.length > 1)
                    Padding(
                      padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
                      child: DsChoiceChips<String>(
                        value: effectiveGroup,
                        onChanged: (value) => setState(() => _group = value),
                        semanticLabel: t.music.kindChart,
                        options: [
                          DsChipOption(value: '', label: Text(t.music.filterAll)),
                          for (final group in groups) DsChipOption(value: group, label: Text(group)),
                        ],
                      ),
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      key: PageStorageKey('music-charts-wall-$sourceId'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24),
                      child: MusicChartWall(boards: shown, onOpen: (board) => _openBoard(board, sourceId)),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
