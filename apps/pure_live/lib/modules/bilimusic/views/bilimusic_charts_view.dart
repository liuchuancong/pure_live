import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart' show BilibiliVodClient, VodVideo;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_video_actions.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:pure_live/shared/widgets/skeletons.dart' show SkeletonRows;

const int _kBiliMusicRankingRid = 3;

/// B站音乐排行榜：一张完整的 1–20 名热歌榜单（不再前三巨幅海报把第 4 名挤出
/// 首屏），1–3 名用奖牌色阶名次，行点击原地播放全榜上下文队列。
final class BiliMusicChartsView extends ConsumerStatefulWidget {
  const BiliMusicChartsView({super.key});

  @override
  ConsumerState<BiliMusicChartsView> createState() => _BiliMusicChartsViewState();
}

final class _BiliMusicChartsViewState extends ConsumerState<BiliMusicChartsView> {
  List<VodVideo> _list = const [];
  bool _loading = false;
  String? _error;
  final ScrollController _boardScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _list.isEmpty && !_loading) unawaited(_load());
    });
  }

  BilibiliVodClient get _client => ref.read(vodClientProvider);

  @override
  void dispose() {
    _boardScroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _client.ranking(rid: _kBiliMusicRankingRid);
      if (!mounted) return;
      setState(() {
        _list = list.take(20).toList();
        _loading = false;
      });
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_boardScroll.hasClients) return;
      _boardScroll.jumpTo(0);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = vodFailureText(error);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final inset = PageLayoutScope.insetOf(context);
    final playingBvid = ref.watch(biliMusicPlaybackProvider.select((s) => s.song?.bvid));
    final library = ref.watch(biliMusicLibraryProvider);
    final downloads = ref.watch(biliMusicDownloadsProvider);

    return ListView.builder(
      key: const PageStorageKey('bili-charts'),
      controller: _boardScroll,
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      itemCount: _list.isEmpty ? 2 : _list.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: DsSpace.s12),
            child: LayoutBuilder(
              builder: (context, box) {
                final roomy = box.maxWidth >= 600;
                return Container(
                  padding: const EdgeInsets.all(DsSpace.s12),
                  decoration: DsBoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(theme.radii.card),
                    shadows: [DsShadow.innerRing(colors.border)],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: colors.accentTint,
                          borderRadius: BorderRadius.circular(theme.radii.control(12)),
                        ),
                        child: Center(child: DsIcon(DsIcons.trophy, size: 20, color: colors.accentText)),
                      ),
                      const SizedBox(width: DsSpace.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          spacing: 2,
                          children: [
                            Text(t.bilimusic.chartsHeading, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.typography.title.copyWith(fontSize: 16)),
                            Text(t.bilimusic.chartsHint, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.typography.caption.copyWith(color: colors.textMuted)),
                          ],
                        ),
                      ),
                      if (_list.isNotEmpty) ...[
                        const SizedBox(width: DsSpace.s8),
                        if (roomy)
                          DsButton(
                            variant: DsButtonVariant.primary,
                            size: DsSize.sm,
                            leading: const DsIcon(DsIcons.play, size: 14),
                            onPressed: () => unawaited(biliPlayAllVideos(context, ref, _list)),
                            child: Text(t.bilimusic.playAll, maxLines: 1),
                          )
                        else
                          SizedBox(
                            width: 40,
                            child: Center(
                              child: DsButton.icon(
                                variant: DsButtonVariant.primary,
                                size: DsSize.sm,
                                semanticLabel: t.bilimusic.playAll,
                                icon: const DsIcon(DsIcons.play, size: 14),
                                onPressed: () => unawaited(biliPlayAllVideos(context, ref, _list)),
                              ),
                            ),
                          ),
                      ],
                      SizedBox(
                        width: 40,
                        child: Center(
                          child: DsButton.icon(
                            variant: DsButtonVariant.ghost,
                            size: DsSize.sm,
                            semanticLabel: t.common.refresh,
                            onPressed: _loading ? null : () => unawaited(_load()),
                            icon: _loading
                                ? const SizedBox(width: 14, height: 14, child: DsSpinner())
                                : const DsIcon(DsIcons.refresh, size: 15),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        }

        if (_loading && _list.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: DsSpace.s24, horizontal: DsSpace.s12),
            child: SkeletonRows(rows: 6),
          );
        }
        if (_error != null && _list.isEmpty) {
          return DsEmptyState(
            icon: const DsIcon(DsIcons.trophy),
            title: Text(t.bilimusic.loadFailed),
            description: Text(_error!),
            actions: [
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(_load()),
                child: Text(t.common.retry),
              ),
            ],
          );
        }
        if (_list.isEmpty) {
          return DsEmptyState(
            icon: const DsIcon(DsIcons.trophy),
            title: Text(t.bilimusic.chartsEmpty),
            actions: [
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(_load()),
                child: Text(t.common.retry),
              ),
            ],
          );
        }

        final video = _list[index - 1];
        final rank = index;
        return Padding(
          padding: const EdgeInsets.only(bottom: DsSpace.s6),
          child: Container(
            decoration: DsBoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(theme.radii.control(12)),
              shadows: [DsShadow.innerRing(rank <= 3 ? colors.accent.withValues(alpha: 0.25) : colors.border)],
            ),
            child: biliVideoRow(
              context,
              ref,
              t,
              video,
              index: rank,
              playingBvid: playingBvid,
              library: library,
              offline: biliVideoOffline(downloads, video),
              contextList: _list,
              rankAccent: true,
            ),
          ),
        );
      },
    );
  }
}
