import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart' show BilibiliVodClient, VodVideo;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/bilimusic/controller/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_models.dart' show BiliMusicLibrary;
import 'package:pure_live/modules/bilimusic/controller/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_video_actions.dart';
import 'package:pure_live/modules/vod/controller/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:pure_live/shared/player/on_video_colors.dart';
import 'package:pure_live/shared/shared.dart' show MusicSectionHead;
import 'package:pure_live/shared/widgets/skeletons.dart' show SkeletonRows;

const int _kBiliMusicRankingRid = 3;

/// The BiliMusic charts page: the music region's ranking board, a page of
/// its own so browsing never has to share the screen with it. The top three
/// stand on a podium of cover cards with their medal numbers; the rest of
/// the board reads as the one table.
final class BiliMusicChartsView extends ConsumerStatefulWidget {
  const BiliMusicChartsView({super.key});

  @override
  ConsumerState<BiliMusicChartsView> createState() => _BiliMusicChartsViewState();
}

final class _BiliMusicChartsViewState extends ConsumerState<BiliMusicChartsView> {
  List<VodVideo> _list = const [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _list.isEmpty && !_loading) unawaited(_load());
    });
  }

  BilibiliVodClient get _client => ref.read(vodClientProvider);

  /// The board's own scroll: a refresh replaces it under the viewer, and
  /// the jump after it needs a handle (the songlists index's landed gate).
  final ScrollController _boardScroll = ScrollController();

  @override
  void dispose() {
    _boardScroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    // The two retry rows below stay enabled while a load runs; the gate
    // here keeps a double-tap from racing two asks with no generation
    // token to retire the loser (the songlists loader's same entry gate).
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
      // A refresh replaces the board under the viewer: the scroll goes
      // with the new reading (the discover picks' landed gate; a refused
      // ask keeps the old board and moves nothing).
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
    final inset = PageLayoutScope.insetOf(context);
    // The board reads one thing from the playback — the song on air's
    // bvid: a transport tick rewrites nothing else this page needs, and a
    // full watch would rebuild it per tick while a song plays (the
    // playlist page's same select rule).
    final playingBvid = ref.watch(biliMusicPlaybackProvider.select((state) => state.song?.bvid));
    final library = ref.watch(biliMusicLibraryProvider);
    final downloads = ref.watch(biliMusicDownloadsProvider);
    final doneBvids = {
      for (final task in downloads)
        if (task.phase == BiliDownloadPhase.done) task.song.bvid,
    };

    return ListView(
      // The page buckets per view already; the list body needs its own key
      // to ride that bucket instead of resetting on every view swap.
      key: const PageStorageKey('bili-charts'),
      controller: _boardScroll,
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      children: [
        MusicSectionHead(
          title: t.bilimusic.chartsHeading,
          hint: t.bilimusic.chartsHint,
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
              // The skeleton only covers an empty wall; a refresh over the
              // loaded one still has to say it is running (the discover
              // view's same button).
              leading: _loading
                  ? const SizedBox(width: 14, height: 14, child: DsSpinner())
                  : const DsIcon(DsIcons.refresh, size: 14),
              onPressed: _loading ? null : () => unawaited(_load()),
              child: Text(t.common.refresh),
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
          )
        else if (_list.isEmpty)
          // The ranking answered with nothing on it: an empty page with only
          // the heading reads as a broken page, so it says so and offers the
          // way back the refresh button already carries.
          DsEmptyState(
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
          )
        else ...[
          _podium(context, t, playingBvid, downloads),
          const SizedBox(height: DsSpace.s16),
          _boardBody(context, t, playingBvid, library, doneBvids),
        ],
      ],
    );
  }

  /// The top three on their podium: three 16:9 cover cards, the medal
  /// number standing on the cover's corner. Wide windows lay them side by
  /// side; a narrow one stacks them full width.
  Widget _podium(BuildContext context, Translations t, String? playingBvid, Iterable<BiliDownloadTask> downloads) {
    final podium = _list.take(3).toList();
    if (podium.isEmpty) return const SizedBox.shrink();
    final colors = DsTheme.colorsOf(context);
    Widget card(int place) {
      final video = podium[place - 1];
      return biliVideoCard(
        context,
        ref,
        t,
        video,
        playing: playingBvid == (video.bvid ?? video.id),
        offline: biliVideoOffline(downloads, video),
        // The whole board rides along: playing the 1st place with only the
        // podium behind it while the 4th plays with twenty would make one
        // list answer two depths.
        contextList: _list,
        badge: _medalDisc(context, colors, place),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // A degraded board can carry fewer than three entries; the podium
        // holds only the places the list answers for.
        final places = [for (var i = 0; i < podium.length; i++) i + 1];
        if (constraints.maxWidth < 700) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s12,
            children: [for (final place in places) card(place)],
          );
        }
        const spacing = DsSpace.s12;
        final width = (constraints.maxWidth - spacing * 2) / 3;
        return Row(
          spacing: spacing,
          children: [for (final place in places) SizedBox(width: width, child: card(place))],
        );
      },
    );
  }

  /// The board's own body: places four and on as the one table.
  Widget _boardBody(
    BuildContext context,
    Translations t,
    String? playingBvid,
    BiliMusicLibrary library,
    Set<String> doneBvids,
  ) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final rest = _list.length > 3 ? _list.sublist(3) : const <VodVideo>[];
    if (rest.isEmpty) return const SizedBox.shrink();
    // Below the shared 560 mark the four verbs fold behind one overflow
    // button, the recent page's and the playlist page's grammar.
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        return Container(
          padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
          decoration: DsBoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(colors.border)],
          ),
          child: Column(
            children: [
              BiliSongTableHeader(trailingWidth: compact ? 36 : 140),
              for (var i = 0; i < rest.length; i++)
                biliVideoRow(
                  context,
                  ref,
                  t,
                  rest[i],
                  index: i + 4,
                  playingBvid: playingBvid,
                  library: library,
                  doneBvids: doneBvids,
                  contextList: _list,
                  rankAccent: true,
                  compact: compact,
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The medal a podium place wears: a filled disc in the place's own color
/// — red, orange, accent — with the rank in the fill's own ink over the
/// cover, ringed by a bright rim that lifts it off any picture.
Widget _medalDisc(BuildContext context, DsColors colors, int place) {
  final (discColor, onDisc) = switch (place) {
    1 => (colors.danger.fill, colors.danger.onFill),
    2 => (colors.warning.fill, colors.warning.onFill),
    _ => (colors.accent, colors.onAccent),
  };
  return Container(
    width: 28,
    height: 28,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: discColor,
      border: Border.all(color: OnVideoColors.foreground.withValues(alpha: 0.85), width: 1.5),
    ),
    child: Center(
      child: Text(
        '$place',
        // The disc's scale stays; the ink's size only follows the viewer's
        // own text scale, so a scaled-up reader still reads the rank.
        style: TextStyle(
          color: onDisc,
          fontSize: MediaQuery.textScalerOf(context).scale(13),
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    ),
  );
}
