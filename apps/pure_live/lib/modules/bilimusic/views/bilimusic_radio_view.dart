import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart' show BilibiliVodClient, VodVideo;
import 'package:pure_live/app/app.dart' show browseSettingsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/search/bilimusic_search.dart' show kBiliMusicRegionTid;
import 'package:pure_live/modules/bilimusic/views/bilimusic_video_actions.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:pure_live/shared/shared.dart' show CardLayout, browseSettingsExtentForWidth;
import 'package:pure_live/shared/widgets/feed_wall.dart' show FeedWallSkeleton;

/// B站音乐相关电台：以当前播放曲 / 最近一首 / 音乐区种子延伸相关作品卡墙，
/// 播放下一条即自然换种子；网格列宽统一走 `browseSettingsExtentForWidth`。
final class BiliMusicRadioView extends ConsumerStatefulWidget {
  const BiliMusicRadioView({super.key});

  @override
  ConsumerState<BiliMusicRadioView> createState() => _BiliMusicRadioViewState();
}

final class _BiliMusicRadioViewState extends ConsumerState<BiliMusicRadioView> {
  String _seedBvid = '';
  String _seedTitle = '';
  int _seedPage = 1;
  int _seedCursor = 0;
  List<VodVideo> _list = const [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;
  int _requestGen = 0;
  final ScrollController _boardScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_loaded && !_loading) unawaited(_syncSeed(reshuffle: false));
    });
  }

  BilibiliVodClient get _client => ref.read(vodClientProvider);

  @override
  void dispose() {
    _boardScroll.dispose();
    super.dispose();
  }

  Future<void> _syncSeed({required bool reshuffle}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    var seedBvid = '';
    var seedTitle = '';
    if (!reshuffle) {
      final current = ref.read(biliMusicPlaybackProvider).song;
      final recent = ref.read(biliMusicLibraryProvider).records.isEmpty
          ? null
          : ref.read(biliMusicLibraryProvider).records.first.song;
      final seed = current ?? recent;
      if (seed != null && seed.bvid.isNotEmpty) {
        seedBvid = seed.bvid;
        seedTitle = seed.displayTitle;
      }
    } else {
      final candidates = [
        for (final v in _list)
          if ((v.bvid ?? v.id) != _seedBvid) v,
      ];
      if (candidates.isNotEmpty) {
        final pick = candidates[_seedCursor.clamp(0, candidates.length - 1)];
        _seedCursor = (_seedCursor + 1) % candidates.length;
        seedBvid = pick.bvid ?? pick.id;
        seedTitle = pick.title;
      }
    }
    if (seedBvid.isEmpty) {
      final gen = ++_requestGen;
      try {
        final feed = await _client.regionFeed(tid: kBiliMusicRegionTid, page: _seedPage, requestCount: 12);
        if (!mounted || gen != _requestGen) return;
        final head = feed.videos.isEmpty ? null : feed.videos.first;
        if (head != null) {
          seedBvid = head.bvid ?? head.id;
          seedTitle = head.title;
        }
        if (reshuffle) _seedPage = _seedPage >= 10 ? 1 : _seedPage + 1;
      } on Object catch (error) {
        if (!mounted || gen != _requestGen) return;
        setState(() {
          _loading = false;
          _error = vodFailureText(error);
        });
        return;
      }
    }
    if (seedBvid.isEmpty || !mounted) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final landed = await _load(seedBvid, seedTitle);
    if (reshuffle && landed) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_boardScroll.hasClients) return;
      _boardScroll.jumpTo(0);
    }
  }

  Future<bool> _load(String bvid, String title) async {
    final gen = ++_requestGen;
    setState(() {
      _seedBvid = bvid;
      _seedTitle = title;
      _loading = true;
      _loaded = true;
      _error = null;
    });
    try {
      final list = await _client.related(bvid);
      if (!mounted || gen != _requestGen || _seedBvid != bvid) return false;
      setState(() {
        _list = list.take(12).toList();
        _loading = false;
      });
      return true;
    } on Object catch (error) {
      if (!mounted || gen != _requestGen || _seedBvid != bvid) return false;
      setState(() {
        _loading = false;
        _error = vodFailureText(error);
      });
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final inset = PageLayoutScope.insetOf(context);
    final playingBvid = ref.watch(biliMusicPlaybackProvider.select((s) => s.song?.bvid));
    final downloads = ref.watch(biliMusicDownloadsProvider);

    ref.listen<String?>(biliMusicPlaybackProvider.select((s) => s.song?.bvid), (_, bvid) {
      if (bvid != null && bvid.isNotEmpty && bvid != _seedBvid) {
        final title = ref.read(biliMusicPlaybackProvider).song?.displayTitle ?? '';
        unawaited(_load(bvid, title));
      }
    });

    return ListView(
      key: const PageStorageKey('bili-radio'),
      controller: _boardScroll,
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Container(
          padding: const EdgeInsets.all(DsSpace.s12),
          decoration: DsBoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(colors.border)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              Row(
                children: [
                  DsIcon(DsIcons.radio, size: 20, color: colors.accent),
                  const SizedBox(width: DsSpace.s8),
                  Expanded(
                    child: Text(
                      t.bilimusic.discoverRadio,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.title.copyWith(fontSize: 16),
                    ),
                  ),
                ],
              ),
              if (_seedTitle.isNotEmpty)
                Text(
                  t.bilimusic.discoverRadioFrom(title: _seedTitle),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              Wrap(
                spacing: DsSpace.s8,
                runSpacing: DsSpace.s8,
                children: [
                  if (_list.isNotEmpty)
                    DsButton(
                      variant: DsButtonVariant.primary,
                      size: DsSize.sm,
                      leading: const DsIcon(DsIcons.play, size: 14),
                      onPressed: () => unawaited(biliPlayAllVideos(context, ref, _list)),
                      child: Text(t.bilimusic.playAll, maxLines: 1),
                    ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: _loading
                        ? const SizedBox(width: 14, height: 14, child: DsSpinner())
                        : const DsIcon(DsIcons.shuffle, size: 14),
                    onPressed: _loading ? null : () => unawaited(_syncSeed(reshuffle: true)),
                    child: Text(t.bilimusic.discoverRefresh, maxLines: 1),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: DsSpace.s12),
        if (_loading && _list.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: DsSpace.s32, horizontal: DsSpace.s12),
            child: FeedWallSkeleton(layout: CardLayout.grid),
          )
        else if (_error != null && _list.isEmpty)
          DsEmptyState(
            icon: const DsIcon(DsIcons.radio),
            title: Text(t.bilimusic.loadFailed),
            description: Text(_error!),
            actions: [
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(_syncSeed(reshuffle: false)),
                child: Text(t.common.retry),
              ),
            ],
          )
        else if (_list.isEmpty)
          DsEmptyState(icon: const DsIcon(DsIcons.radio), title: Text(t.bilimusic.discoverRadioEmpty))
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final browse = ref.watch(browseSettingsProvider);
              final content = constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
              final extent = browseSettingsExtentForWidth(content, browse, crossSpacing: browse.crossSpacing);
              final columns = (content / (extent + browse.crossSpacing)).ceil().clamp(1, 8);
              final tileWidth = (content - browse.crossSpacing * (columns - 1)) / columns;
              return Wrap(
                spacing: browse.crossSpacing,
                runSpacing: browse.mainSpacing,
                children: [
                  for (final video in _list)
                    SizedBox(
                      width: tileWidth,
                      child: biliVideoCard(
                        context,
                        ref,
                        t,
                        video,
                        playing: playingBvid == (video.bvid ?? video.id),
                        offline: biliVideoOffline(downloads, video),
                        contextList: _list,
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}
