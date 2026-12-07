import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart' show BilibiliVodClient, VodVideo;

import 'package:pure_live/app/providers/boot/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/bilimusic/controller/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_video_actions.dart';
import 'package:pure_live/modules/vod/controller/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:pure_live/shared/shared.dart' show MusicHeroBanner, MusicSectionHead;
import 'package:pure_live/shared/widgets/skeletons.dart' show SkeletonRows;

const int _kBiliMusicRegionTid = 1003;

/// BiliMusic discover: the module's front door — one hero banner carrying
/// the search field and the genre tags, above the music region's picks
/// wall. Charts and radio live on their own pages; this one only browses.
final class BiliMusicDiscoverView extends ConsumerStatefulWidget {
  const BiliMusicDiscoverView({super.key});

  @override
  ConsumerState<BiliMusicDiscoverView> createState() => _BiliMusicDiscoverViewState();
}

final class _BiliMusicDiscoverViewState extends ConsumerState<BiliMusicDiscoverView> {
  static final RegExp _bvidPattern = RegExp(r'\b(BV[0-9A-Za-z]{10})\b');

  final TextEditingController _query = TextEditingController();

  // -- Search state --
  String _committed = '';
  String _order = 'totalrank';
  int _duration = 0;
  final List<VodVideo> _hits = [];
  bool _searching = false;
  bool _hasMore = false;
  String? _searchError;
  int _searchPage = 1;

  /// The search ask in charge: a newer word (or chip step) invalidates the
  /// older ask, whose late answer must not repaint the list with stale
  /// results over a newer one. A bvid lookup rides the same counter.
  int _searchGen = 0;

  // -- Picks state --
  int _feedPage = 1;
  List<VodVideo> _picks = const [];
  bool _picksLoading = false;
  String? _picksError;

  /// The picks ask in charge: two page taps racing would let the older
  /// answer land last and desync the page chip from the wall.
  int _picksGen = 0;

  /// The landing's own scroll: a page load replaces the picks wall under
  /// the viewer, and the jump after it needs a handle (the songlists
  /// index's forced refresh runs the same landed gate).
  final ScrollController _landingScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    // The shell's inline search hands its word here: the manual listener
    // catches a word handed while this view is showing, and the post-frame
    // take catches one handed before this view mounted — the page switches
    // to search first, and a listener that registers after the change never
    // sees it.
    ref.listenManual<String?>(biliMusicSearchHandoffProvider, (_, _) => _takeHandoff());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Every word into this view — the toolbar's and the page's launch deep
      // link alike — now rides the same one-shot handoff, so a hand that
      // lands while this state is alive can no longer be clobbered by a
      // replayed launch word.
      _takeHandoff();
      if (_picks.isEmpty && _committed.isEmpty && !_searching) {
        unawaited(_loadPicks(page: _feedPage));
      }
    });
  }

  /// Consumes the toolbar's handoff, if one is waiting, and runs it.
  void _takeHandoff() {
    final word = ref.read(biliMusicSearchHandoffProvider.notifier).take();
    if (word == null || word.isEmpty) return;
    unawaited(_search(word));
  }

  @override
  void dispose() {
    _query.dispose();
    _landingScroll.dispose();
    super.dispose();
  }

  BilibiliVodClient get _client => ref.read(vodClientProvider);

  Future<void> _loadPicks({required int page}) async {
    final gen = ++_picksGen;
    setState(() {
      _picksLoading = true;
      _picksError = null;
    });
    try {
      final result = await _client.regionFeed(tid: _kBiliMusicRegionTid, page: page, requestCount: 12);
      if (!mounted || gen != _picksGen) return;
      setState(() {
        _feedPage = page;
        _picks = result.videos;
        _picksLoading = false;
      });
      // A page load replaces the wall under the viewer: the scroll goes
      // with the new reading, or the offset parked deep in the old page
      // lands inside rows it never chose (the songlists index's forced
      // refresh runs the same wait-and-jump; a refused ask keeps the old
      // wall and moves nothing).
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_landingScroll.hasClients) return;
      _landingScroll.jumpTo(0);
    } on Object catch (error) {
      if (!mounted || gen != _picksGen) return;
      setState(() {
        _picksError = vodFailureText(error);
        _picksLoading = false;
      });
    }
  }

  void _resetSearch() {
    // A page load already in the air must not land after the clear: the
    // generation check in its completion reads this bump and drops the
    // stale answer, the same retirement `_search` and `_lookupBvid` run.
    _searchGen++;
    setState(() {
      _query.clear();
      _committed = '';
      _hits.clear();
      _searchError = null;
      _hasMore = false;
      _searchPage = 1;
    });
    if (_picks.isEmpty) unawaited(_loadPicks(page: _feedPage));
  }

  Future<void> _search(String keyword) async {
    final clean = keyword.trim();
    if (clean.isEmpty) {
      _resetSearch();
      return;
    }
    _query.text = clean;
    final bvidMatch = _bvidPattern.firstMatch(clean);
    if (bvidMatch != null) {
      await _lookupBvid(bvidMatch.group(1)!, raw: clean);
      return;
    }
    final gen = ++_searchGen;
    setState(() {
      _committed = clean;
      _searching = true;
      _searchError = null;
      _searchPage = 1;
      _hits.clear();
    });
    await _loadSearchPage(1, fresh: true, gen: gen);
  }

  Future<void> _lookupBvid(String bvid, {required String raw}) async {
    final gen = ++_searchGen;
    setState(() {
      _committed = raw;
      _searching = true;
      _searchError = null;
      _searchPage = 1;
      _hasMore = false;
      _hits.clear();
    });
    try {
      final detail = await _client.detail(bvid);
      if (!mounted || gen != _searchGen) return;
      setState(() {
        _hits
          ..clear()
          ..add(
            VodVideo(
              id: detail.bvid.isNotEmpty ? detail.bvid : bvid,
              bvid: detail.bvid.isNotEmpty ? detail.bvid : bvid,
              title: detail.title,
              uploader: detail.uploader,
              coverUrl: detail.coverUrl,
              duration: detail.duration,
            ),
          );
        _searching = false;
      });
    } on Object catch (error) {
      // A newer ask took over while this lookup ran: its failure is not this
      // field's anymore — the same rule the success path above obeys.
      if (!mounted || gen != _searchGen) return;
      setState(() {
        _searchError = vodFailureText(error);
        _searching = false;
      });
    }
  }

  Future<void> _loadSearchPage(int page, {required bool fresh, required int gen}) async {
    // The append is its own wait: the flag turns the footer into a spinner
    // and closes the door on a second ask.
    if (!_searching) setState(() => _searching = true);
    try {
      final answer = await _client.search(_committed, page: page, order: _order, duration: _duration);
      // A newer ask took over while this one ran: its answer is not this
      // list's anymore.
      if (!mounted || gen != _searchGen) return;
      setState(() {
        _searchPage = page;
        if (fresh) {
          _hits
            ..clear()
            ..addAll(answer.videos);
        } else {
          _hits.addAll(answer.videos);
        }
        _hasMore = answer.hasMore;
        _searchError = null;
        _searching = false;
      });
    } on Object catch (error) {
      if (!mounted || gen != _searchGen) return;
      setState(() {
        _searchError = vodFailureText(error);
        _searching = false;
        // A first page that failed has nothing to continue from; an append
        // that failed keeps its door open — the footer's retry is how the
        // page comes back, the way the songlists' own pager does it.
        if (_hits.isEmpty) _hasMore = false;
      });
    }
  }

  /// A row built near the list's tail is the ask for the next page: it
  /// loads under the thumb, and the footer button keeps only the wait.
  /// A failed append keeps its door open for the footer's manual retry,
  /// but must not re-arm this ask — the tail rows rebuild right after the
  /// failure lands, and an ungated ask would turn one bad page into an
  /// unattended retry loop (the footer button is how it comes back).
  /// The ask defers past the frame — a build may not mark itself dirty.
  void _askForNextSearchPage(int hitIndex) {
    if (!_hasMore || _searching || _searchError != null || hitIndex < _hits.length - 4) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_hasMore || _searching || _searchError != null) return;
      unawaited(_loadSearchPage(_searchPage + 1, fresh: false, gen: _searchGen));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    // The landing reads one thing from the playback — the song on air's
    // bvid: a transport tick rewrites nothing this page needs, and a full
    // watch would rebuild the whole view per tick while a song plays (the
    // playlist page's same select rule).
    final playingBvid = ref.watch(biliMusicPlaybackProvider.select((state) => state.song?.bvid));
    final library = ref.watch(biliMusicLibraryProvider);
    final downloads = ref.watch(biliMusicDownloadsProvider);
    // A TV build reads the fields as text until OK: a live search field
    // would eat the remote's arrows for caret moves (the huya search's
    // rule); the other form factors keep the field's own shape.
    final tv = ref.watch(adaptiveDeviceProvider).isTv;
    final searching = _committed.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The toolbar only exists in search mode: on the landing the banner
        // below carries the search field itself, so the page opens with one
        // front door instead of two.
        if (searching)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                // The back word can outgrow a narrow pane at scaled text;
                // the button bends and ellipsizes instead of pushing the
                // field out (the queue toolbar's same bend).
                Flexible(
                  child: DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.arrowLeft, size: 15),
                    onPressed: _resetSearch,
                    child: Text(t.bilimusic.backToDiscover, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
                Expanded(
                  child: tv
                      ? TvInputField(
                          controller: _query,
                          placeholder: t.bilimusic.searchHint,
                          semanticLabel: t.bilimusic.searchHint,
                          onSubmitted: (value) => unawaited(_search(value)),
                        )
                      : DsSearchField(
                          controller: _query,
                          placeholder: t.bilimusic.searchHint,
                          semanticLabel: t.bilimusic.searchHint,
                          onSubmitted: (value) => unawaited(_search(value)),
                        ),
                ),
                DsButton(
                  size: DsSize.sm,
                  onPressed: _searching ? null : () => unawaited(_search(_query.text)),
                  child: Text(t.navigation.search),
                ),
              ],
            ),
          ),
        Expanded(
          child: searching
              ? _buildSearchBody(context, t, inset, playingBvid, library, downloads)
              : _buildDiscoverBody(context, t, inset),
        ),
      ],
    );
  }

  Widget _buildDiscoverBody(BuildContext context, Translations t, double inset) {
    final tv = ref.watch(adaptiveDeviceProvider).isTv;
    final tags = [
      t.bilimusic.tagPop,
      t.bilimusic.tagAcg,
      t.bilimusic.tagInstrumental,
      t.bilimusic.tagCover,
      t.bilimusic.tagLofi,
      t.bilimusic.tagLive,
    ];

    return ListView(
      // The landing and the search body below are two scrollables under the
      // page switcher's one bucket key; without their own keys each would
      // read the other's saved offset across a search step (music_discover
      // view's 'music-discovery' stands for the same reason).
      key: const PageStorageKey('bili-discover'),
      controller: _landingScroll,
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      children: [
        // The front door: the accent wash, the page's name, and the search
        // field with the genre tags as the opening move.
        MusicHeroBanner(
          title: t.bilimusic.discoverHeading,
          description: t.bilimusic.description,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s12,
            children: [
              if (tv)
                TvInputField(
                  controller: _query,
                  placeholder: t.bilimusic.searchHint,
                  semanticLabel: t.bilimusic.searchHint,
                  onSubmitted: (value) => unawaited(_search(value)),
                  onChanged: (value) {
                    if (value.isEmpty && _committed.isNotEmpty) _resetSearch();
                  },
                )
              else
                DsSearchField(
                  controller: _query,
                  placeholder: t.bilimusic.searchHint,
                  semanticLabel: t.bilimusic.searchHint,
                  onSubmitted: (value) => unawaited(_search(value)),
                  onChanged: (value) {
                    if (value.isEmpty && _committed.isNotEmpty) _resetSearch();
                  },
                ),
              Wrap(
                spacing: DsSpace.s6,
                runSpacing: DsSpace.s6,
                children: [
                  for (final tag in tags)
                    DsChip(label: Text(tag), selected: false, onChanged: (_) => unawaited(_search(tag))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: DsSpace.s20),

        MusicSectionHead(
          title: t.bilimusic.discoverRecommended,
          trailing: [
            if (_picks.isNotEmpty)
              DsButton(
                variant: DsButtonVariant.primary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.play, size: 14),
                onPressed: () => unawaited(biliPlayAllVideos(context, ref, _picks)),
                child: Text(t.bilimusic.playAll),
              ),
            DsButton(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              // The skeleton only covers an empty wall; a refresh over the
              // loaded one still has to say it is running.
              leading: _picksLoading
                  ? const SizedBox(width: 14, height: 14, child: DsSpinner())
                  : const DsIcon(DsIcons.refresh, size: 14),
              onPressed: _picksLoading ? null : () => unawaited(_loadPicks(page: _feedPage >= 10 ? 1 : _feedPage + 1)),
              child: Text(t.bilimusic.discoverRefresh),
            ),
          ],
        ),
        // A refresh that failed over a loaded wall must not pass for a dead
        // tap: the caption names the failure and the refresh button above
        // doubles as the retry (it re-asks the page that failed).
        if (_picksError != null && _picks.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: DsSpace.s8),
            child: Text(
              _picksError!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
            ),
          ),
        const SizedBox(height: DsSpace.s12),
        if (_picksLoading && _picks.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: DsSpace.s32, horizontal: DsSpace.s12),
            child: SkeletonRows(rows: 6),
          )
        else if (_picksError != null && _picks.isEmpty)
          DsEmptyState(
            icon: const DsIcon(DsIcons.music),
            title: Text(t.bilimusic.loadFailed),
            description: Text(_picksError!),
            actions: [
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(_loadPicks(page: _feedPage)),
                child: Text(t.common.retry),
              ),
            ],
          )
        else if (_picks.isEmpty)
          // A settled ask that answered with nothing: the wall otherwise
          // reads as a blank gap under its own heading (the charts and
          // radio empties stand for the same reason).
          DsEmptyState(
            icon: const DsIcon(DsIcons.music),
            title: Text(t.bilimusic.biliRemoteEmpty),
            actions: [
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: _picksLoading ? null : () => unawaited(_loadPicks(page: _feedPage)),
                child: Text(t.common.retry),
              ),
            ],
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
              // The picks wall reads one thing from the playback — the
              // song on air's bvid: a select keeps a transport tick from
              // rebuilding the wall (the playlist page's same rule).
              final playingBvid = ref.watch(biliMusicPlaybackProvider.select((state) => state.song?.bvid));
              final downloads = ref.watch(biliMusicDownloadsProvider);
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final video in _picks)
                    SizedBox(
                      width: tileWidth,
                      child: biliVideoCard(
                        context,
                        ref,
                        t,
                        video,
                        playing: playingBvid == (video.bvid ?? video.id),
                        offline: biliVideoOffline(downloads, video),
                        contextList: _picks,
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _buildSearchBody(
    BuildContext context,
    Translations t,
    double inset,
    String? playingBvid,
    BiliMusicLibrary library,
    Iterable<BiliDownloadTask> downloads,
  ) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final doneBvids = {
      for (final task in downloads)
        if (task.phase == BiliDownloadPhase.done) task.song.bvid,
    };
    final orderOptions = <(String, String)>[
      ('totalrank', t.bilimusic.orderDefault),
      ('click', t.bilimusic.orderHot),
      ('pubdate', t.bilimusic.orderNew),
      ('stow', t.bilimusic.orderFav),
    ];
    final durationOptions = <(int, String)>[
      (0, t.bilimusic.durAll),
      (1, t.bilimusic.durShort),
      (2, t.bilimusic.durMid),
      (3, t.bilimusic.durLong),
      (4, t.bilimusic.durExtra),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Filter chips (order + duration)
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
          child: Wrap(
            spacing: DsSpace.s6,
            runSpacing: DsSpace.s6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (value, label) in orderOptions)
                DsChip(
                  label: Text(label),
                  selected: _order == value,
                  onChanged: (_) {
                    if (_order == value) return;
                    setState(() => _order = value);
                    unawaited(_search(_committed));
                  },
                ),
              SizedBox(
                width: 128,
                child: DsSelect<int>(
                  value: _duration,
                  options: [for (final (value, label) in durationOptions) DsSelectOption(value: value, label: label)],
                  onChanged: (value) {
                    if (value == null || value == _duration) return;
                    setState(() => _duration = value);
                    unawaited(_search(_committed));
                  },
                ),
              ),
              if (_hits.isNotEmpty) ...[
                Text(
                  t.bilimusic.searchResultCount(keyword: _committed, count: _hits.length),
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
                DsButton(
                  variant: DsButtonVariant.primary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.play, size: 14),
                  onPressed: () => unawaited(biliPlayAllVideos(context, ref, _hits)),
                  child: Text(t.bilimusic.playAll),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: _searching && _hits.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: DsSpace.s32, horizontal: DsSpace.s12),
                  child: SkeletonRows(rows: 6),
                )
              : _searchError != null && _hits.isEmpty
              ? Center(
                  child: DsEmptyState(
                    icon: const DsIcon(DsIcons.search),
                    title: Text(t.bilimusic.searchFailed),
                    description: Text(_searchError!),
                    actions: [
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () => unawaited(_search(_committed)),
                        child: Text(t.common.retry),
                      ),
                    ],
                  ),
                )
              : _hits.isEmpty
              ? Center(
                  child: DsEmptyState(
                    icon: const DsIcon(DsIcons.music),
                    title: Text(t.bilimusic.searchEmpty),
                    description: Text(t.bilimusic.searchEmptyDescription),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    // Below the shared 560 mark the four verbs fold behind
                    // one overflow button, the recent page's grammar.
                    final compact = constraints.maxWidth < 560;
                    return ListView.builder(
                      // The search results' own slot, keyed by the ask: a
                      // re-ask under a new word, order or duration clears the
                      // list and lands on a fresh slot instead of inheriting
                      // the old answer's depth (the vod search page's
                      // per-ask slot rule). The landing's offset above must
                      // not surface here either when the toolbar steps the
                      // page back to discover.
                      key: PageStorageKey('bili-search-$_committed-$_order-$_duration'),
                      padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
                      itemCount: _hits.length + 1 + (_hasMore ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == 0) return BiliSongTableHeader(trailingWidth: compact ? 36 : 140);
                        final hitIndex = i - 1;
                        _askForNextSearchPage(hitIndex);
                        if (hitIndex >= _hits.length) {
                          // A mid-scroll page that failed says so where the next
                          // page would have appeared, with the retry in the same
                          // button — the append's door stayed open for it.
                          final failed = !_searching && _searchError != null;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: DsSpace.s16),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                spacing: DsSpace.s8,
                                children: [
                                  if (failed)
                                    Text(
                                      _searchError!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                                    ),
                                  DsButton(
                                    variant: DsButtonVariant.secondary,
                                    size: DsSize.sm,
                                    onPressed: _searching
                                        ? null
                                        : () => unawaited(
                                            _loadSearchPage(_searchPage + 1, fresh: false, gen: _searchGen),
                                          ),
                                    child: _searching
                                        ? const DsSpinner()
                                        : Text(failed ? t.common.retry : t.bilimusic.loadMore),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        return biliVideoRow(
                          context,
                          ref,
                          t,
                          _hits[hitIndex],
                          index: hitIndex + 1,
                          playingBvid: playingBvid,
                          library: library,
                          doneBvids: doneBvids,
                          contextList: _hits,
                          compact: compact,
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
