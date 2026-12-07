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
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:pure_live/shared/shared.dart' show MusicSectionHead;
import 'package:pure_live/shared/widgets/skeletons.dart' show SkeletonRows;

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
  int _seedCursor = 0;
  List<VodVideo> _list = const [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  /// Monotonic token for the seed ask in flight: a song change while the
  /// feed ask runs owns the radio, and the stale answer must not re-seed
  /// over it (`_load`'s own `_seedBvid` gate only judges from its call on).
  int _requestGen = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_loaded && !_loading) unawaited(_syncSeed(reshuffle: false));
    });
  }

  BilibiliVodClient get _client => ref.read(vodClientProvider);

  /// The board's own scroll: a 换一批 replaces it under the viewer, and the
  /// jump after it needs a handle (the charts board's same handle).
  final ScrollController _boardScroll = ScrollController();

  @override
  void dispose() {
    _boardScroll.dispose();
    super.dispose();
  }

  /// Picks the radio's seed: the song on air, else the last played one,
  /// else the region feed's head (advancing a page each 换一批). Then loads
  /// the seed's related videos.
  Future<void> _syncSeed({required bool reshuffle}) async {
    // The seed read is network work too: without the flag the first entry
    // (no playback, no recent song) spends the fetch showing the empty
    // state with its refresh/retry buttons live — and without the gate a
    // tap in that window advances the seed cursor or the feed page twice
    // (the charts loader's same entry rule).
    if (_loading) return;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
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
    } else {
      // 换一批 over a played/recent seed: the related answer for one bvid is
      // the same every time, so re-asking the seed returns the identical
      // board. The next video already on the board steps up as the seed
      // instead — a walk through the radio, not a re-read — and the feed
      // branch below (page advancing) takes over once the board is used up.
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
      // The ask is async: a song the listener starts while it runs calls
      // `_load` and steps the generation — this answer then belongs to a
      // seed nobody asked for, and continuing would re-seed over the song
      // and drop the song's own board when it lands.
      final gen = ++_requestGen;
      try {
        final feed = await _client.regionFeed(tid: _kBiliMusicRegionTid, page: _seedPage, requestCount: 12);
        if (gen != _requestGen) return;
        final head = feed.videos.firstOrNull;
        if (head != null) {
          seedBvid = head.bvid ?? head.id;
          seedTitle = head.title;
        }
        if (reshuffle) {
          _seedPage = _seedPage >= 10 ? 1 : _seedPage + 1;
        }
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
    // 换一批 replaces the whole board with a different seed: the scroll
    // goes with the new board, or the offset parked in the old one lands
    // inside rows it never chose (the songlists index's landed gate). A
    // song-change re-seed keeps the viewer's place — the board re-grows
    // around their listening, not at their request.
    if (reshuffle && landed) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_boardScroll.hasClients) return;
      _boardScroll.jumpTo(0);
    }
  }

  /// Answers whether the board actually landed: the reshuffle caller jumps
  /// only on a landed board — a refused ask keeps the old one and moves
  /// nothing (the songlists rule).
  Future<bool> _load(String bvid, String title) async {
    // The newest ask owns the board: stepping here retires a feed answer
    // still in flight (its continuation re-checks below) and any older
    // load's landing.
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
    final inset = PageLayoutScope.insetOf(context);
    // The board reads one thing from the playback — the song on air's
    // bvid (the live listen below carries the song changes): a transport
    // tick rewrites nothing this page needs, and a full watch would
    // rebuild it per tick while a song plays (the playlist page's same
    // select rule).
    final playingBvid = ref.watch(biliMusicPlaybackProvider.select((state) => state.song?.bvid));
    final downloads = ref.watch(biliMusicDownloadsProvider);

    // Follow the song the listener moves to: the radio re-grows from it.
    ref.listen<String?>(biliMusicPlaybackProvider.select((s) => s.song?.bvid), (_, bvid) {
      if (bvid != null && bvid.isNotEmpty && bvid != _seedBvid) {
        final title = ref.read(biliMusicPlaybackProvider).song?.displayTitle ?? '';
        unawaited(_load(bvid, title));
      }
    });

    return ListView(
      // The switcher unmounts the tab's State, so the scroll offset lives
      // here — the sibling views' own keys keep the same rule.
      key: const PageStorageKey('bili-radio'),
      controller: _boardScroll,
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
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
              // The skeleton only covers an empty wall; a reshuffle over the
              // loaded one still has to say it is running (the discover
              // view's same button).
              leading: _loading
                  ? const SizedBox(width: 14, height: 14, child: DsSpinner())
                  : const DsIcon(DsIcons.refresh, size: 14),
              onPressed: _loading ? null : () => unawaited(_syncSeed(reshuffle: true)),
              child: Text(t.bilimusic.discoverRefresh),
            ),
          ],
        ),
        const SizedBox(height: DsSpace.s12),
        if (_loading && _list.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: DsSpace.s32, horizontal: DsSpace.s12),
            child: SkeletonRows(rows: 6),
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
