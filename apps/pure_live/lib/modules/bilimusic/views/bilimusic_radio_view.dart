import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart' show BilibiliVodClient, VodVideo;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/bilimusic/controller/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_video_actions.dart';
import 'package:pure_live/modules/vod/controller/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/shared.dart' show MusicSectionHead;

const int _kBiliMusicRegionTid = 1003;

/// The BiliMusic radio page: the related-radio rail, a page of its own. The
/// station grows from a seed — the song on air, or the region feed's head
/// when nothing is playing — and the page keeps its own seed, refreshing it
/// from the playing song as the listener moves.
final class BiliMusicRadioView extends ConsumerStatefulWidget {
  const BiliMusicRadioView({super.key});

  @override
  ConsumerState<BiliMusicRadioView> createState() => _BiliMusicRadioViewState();
}

final class _BiliMusicRadioViewState extends ConsumerState<BiliMusicRadioView> {
  String _seedBvid = '';
  String _seedTitle = '';
  int _seedPage = 1;
  List<VodVideo> _list = const [];
  bool _loading = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_loaded && !_loading) unawaited(_syncSeed(reshuffle: false));
    });
  }

  BilibiliVodClient get _client => ref.read(vodClientProvider);

  /// Picks the radio's seed: the song on air, else the last played one,
  /// else the region feed's head (advancing a page each 换一批). Then loads
  /// the seed's related videos.
  Future<void> _syncSeed({required bool reshuffle}) async {
    var seedBvid = '';
    var seedTitle = '';
    if (!reshuffle) {
      final current = ref.read(biliMusicPlaybackProvider).song;
      final recent = ref.read(biliMusicLibraryProvider).records.firstOrNull?.song;
      final seed = current ?? recent;
      if (seed != null && seed.bvid.isNotEmpty) {
        seedBvid = seed.bvid;
        seedTitle = seed.displayTitle;
      }
    }
    if (seedBvid.isEmpty) {
      try {
        final feed = await _client.regionFeed(tid: _kBiliMusicRegionTid, page: _seedPage, requestCount: 12);
        final head = feed.videos.firstOrNull;
        if (head != null) {
          seedBvid = head.bvid ?? head.id;
          seedTitle = head.title;
        }
        if (reshuffle) {
          _seedPage = _seedPage >= 10 ? 1 : _seedPage + 1;
        }
      } on Object {
        if (!mounted) return;
        setState(() => _loading = false);
        return;
      }
    }
    if (seedBvid.isEmpty || !mounted) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    await _load(seedBvid, seedTitle);
  }

  Future<void> _load(String bvid, String title) async {
    setState(() {
      _seedBvid = bvid;
      _seedTitle = title;
      _loading = true;
      _loaded = true;
    });
    try {
      final list = await _client.related(bvid);
      if (!mounted || _seedBvid != bvid) return;
      setState(() {
        _list = list.take(12).toList();
        _loading = false;
      });
    } on Object {
      if (!mounted || _seedBvid != bvid) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final playback = ref.watch(biliMusicPlaybackProvider);
    final downloads = ref.watch(biliMusicDownloadsProvider);

    // Follow the song the listener moves to: the radio re-grows from it.
    ref.listen<String?>(biliMusicPlaybackProvider.select((s) => s.song?.bvid), (_, bvid) {
      if (bvid != null && bvid.isNotEmpty && bvid != _seedBvid) {
        final title = ref.read(biliMusicPlaybackProvider).song?.displayTitle ?? '';
        unawaited(_load(bvid, title));
      }
    });

    return ListView(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24),
      children: [
        MusicSectionHead(
          title: t.bilimusic.discoverRadio,
          hint: _seedTitle.isEmpty ? null : t.bilimusic.discoverRadioFrom(title: _seedTitle),
          trailing: [
            if (_list.isNotEmpty)
              DsButton(
                variant: DsButtonVariant.primary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.play, size: 14),
                onPressed: () => unawaited(biliPlayAllVideos(context, ref, _list)),
                child: Text(t.bilimusic.playAll),
              ),
            DsButton(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.refresh, size: 14),
              onPressed: _loading ? null : () => unawaited(_syncSeed(reshuffle: true)),
              child: Text(t.bilimusic.discoverRefresh),
            ),
          ],
        ),
        const SizedBox(height: DsSpace.s12),
        if (_loading && _list.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: DsSpace.s32),
            child: Center(child: DsSpinner()),
          )
        else if (_list.isEmpty)
          Container(
            padding: const EdgeInsets.all(DsSpace.s16),
            decoration: DsBoxDecoration(
              color: DsTheme.colorsOf(context).surface,
              borderRadius: BorderRadius.circular(DsTheme.of(context).radii.card),
              shadows: [DsShadow.innerRing(DsTheme.colorsOf(context).border)],
            ),
            child: Row(
              spacing: DsSpace.s12,
              children: [
                DsIcon(DsIcons.radio, size: 20, color: DsTheme.colorsOf(context).accent),
                Expanded(
                  child: Text(
                    t.bilimusic.discoverRadioEmpty,
                    style: DsTheme.of(
                      context,
                    ).typography.body.copyWith(color: DsTheme.colorsOf(context).textMuted),
                  ),
                ),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 1080
                  ? 4
                  : constraints.maxWidth >= 740
                  ? 3
                  : 2;
              const spacing = DsSpace.s12;
              final tileWidth = (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final video in _list)
                    SizedBox(
                      width: tileWidth,
                      child: biliVideoCard(
                        context,
                        ref,
                        t,
                        video,
                        playing: playback.song?.bvid == (video.bvid ?? video.id),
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
