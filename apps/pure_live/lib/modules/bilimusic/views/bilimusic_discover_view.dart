import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart' show BilibiliVodClient, VodVideo;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/bilimusic/controller/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_video_actions.dart';
import 'package:pure_live/modules/vod/controller/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/shared.dart' show MusicHeroBanner, MusicSectionHead;

const int _kBiliMusicRegionTid = 1003;

/// BiliMusic discover: the module's front door — one hero banner carrying
/// the search field and the genre tags, above the music region's picks
/// wall. Charts and radio live on their own pages; this one only browses.
final class BiliMusicDiscoverView extends ConsumerStatefulWidget {
  const BiliMusicDiscoverView({this.initialSearch = '', super.key});

  final String initialSearch;

  @override
  ConsumerState<BiliMusicDiscoverView> createState() => _BiliMusicDiscoverViewState();
}

final class _BiliMusicDiscoverViewState extends ConsumerState<BiliMusicDiscoverView> {
  static final RegExp _bvidPattern = RegExp(r'\b(BV[0-9A-Za-z]{10})\b');

  final TextEditingController _query = TextEditingController();
  final ScrollController _scroll = ScrollController();

  // -- Search state --
  String _committed = '';
  String _order = 'totalrank';
  int _duration = 0;
  final List<VodVideo> _hits = [];
  bool _searching = false;
  bool _hasMore = false;
  String? _searchError;
  int _searchPage = 1;

  // -- Picks state --
  int _feedPage = 1;
  List<VodVideo> _picks = const [];
  bool _picksLoading = false;
  String? _picksError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialSearch.trim().isNotEmpty) {
        _query.text = widget.initialSearch.trim();
        unawaited(_search(widget.initialSearch.trim()));
      } else if (_picks.isEmpty) {
        unawaited(_loadPicks(page: _feedPage));
      }
    });
  }

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  BilibiliVodClient get _client => ref.read(vodClientProvider);

  Future<void> _loadPicks({required int page}) async {
    setState(() {
      _picksLoading = true;
      _picksError = null;
    });
    try {
      final result = await _client.regionFeed(tid: _kBiliMusicRegionTid, page: page, requestCount: 12);
      if (!mounted) return;
      setState(() {
        _feedPage = page;
        _picks = result.videos;
        _picksLoading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _picksError = '$error';
        _picksLoading = false;
      });
    }
  }

  void _resetSearch() {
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
    setState(() {
      _committed = clean;
      _searching = true;
      _searchError = null;
      _searchPage = 1;
      _hits.clear();
    });
    await _loadSearchPage(1, fresh: true);
  }

  Future<void> _lookupBvid(String bvid, {required String raw}) async {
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
      if (!mounted) return;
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
      if (!mounted) return;
      setState(() {
        _searchError = '$error';
        _searching = false;
      });
    }
  }

  Future<void> _loadSearchPage(int page, {required bool fresh}) async {
    // The append is its own wait: the flag turns the footer into a spinner
    // and closes the door on a second ask.
    if (!_searching) setState(() => _searching = true);
    try {
      final answer = await _client.search(_committed, page: page, order: _order, duration: _duration);
      if (!mounted) return;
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
        _searching = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _searchError = '$error';
        _searching = false;
        _hasMore = false;
      });
    }
  }

  /// A row built near the list's tail is the ask for the next page: it
  /// loads under the thumb, and the footer button keeps only the wait.
  /// The ask defers past the frame — a build may not mark itself dirty.
  void _askForNextSearchPage(int hitIndex) {
    if (!_hasMore || _searching || hitIndex < _hits.length - 4) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_hasMore || _searching) return;
      unawaited(_loadSearchPage(_searchPage + 1, fresh: false));
    });
  }

  @override
  Widget build(BuildContext context) {
    // Consume shell inline search handoffs.
    ref.listen<String?>(biliMusicSearchHandoffProvider, (_, word) {
      if (word == null || word.trim().isEmpty) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(biliMusicSearchHandoffProvider.notifier).clear();
        unawaited(_search(word));
      });
    });

    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final playback = ref.watch(biliMusicPlaybackProvider);
    final library = ref.watch(biliMusicLibraryProvider);
    final downloads = ref.watch(biliMusicDownloadsProvider);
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
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.arrowLeft, size: 15),
                  onPressed: _resetSearch,
                  child: Text(t.bilimusic.backToDiscover),
                ),
                Expanded(
                  child: DsSearchField(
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
              ? _buildSearchBody(context, t, inset, playback, library, downloads)
              : _buildDiscoverBody(context, t, inset),
        ),
      ],
    );
  }

  Widget _buildDiscoverBody(BuildContext context, Translations t, double inset) {
    final tags = [
      t.bilimusic.tagPop,
      t.bilimusic.tagAcg,
      t.bilimusic.tagInstrumental,
      t.bilimusic.tagCover,
      t.bilimusic.tagLofi,
      t.bilimusic.tagLive,
    ];

    return ListView(
      controller: _scroll,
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
              leading: const DsIcon(DsIcons.refresh, size: 14),
              onPressed: _picksLoading ? null : () => unawaited(_loadPicks(page: _feedPage >= 10 ? 1 : _feedPage + 1)),
              child: Text(t.bilimusic.discoverRefresh),
            ),
          ],
        ),
        const SizedBox(height: DsSpace.s12),
        if (_picksLoading && _picks.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: DsSpace.s32),
            child: Center(child: DsSpinner()),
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
              final playback = ref.watch(biliMusicPlaybackProvider);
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
                        playing: playback.song?.bvid == (video.bvid ?? video.id),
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
    BiliMusicPlayback playback,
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
              ? const Center(child: DsSpinner())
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
              : ListView.builder(
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
                  itemCount: _hits.length + 1 + (_hasMore ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == 0) return const BiliSongTableHeader(trailingWidth: 140);
                    final hitIndex = i - 1;
                    _askForNextSearchPage(hitIndex);
                    if (hitIndex >= _hits.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: DsSpace.s16),
                        child: Center(
                          child: DsButton(
                            variant: DsButtonVariant.secondary,
                            size: DsSize.sm,
                            onPressed: _searching
                                ? null
                                : () => unawaited(_loadSearchPage(_searchPage + 1, fresh: false)),
                            child: _searching ? const DsSpinner() : Text(t.bilimusic.loadMore),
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
                      playback: playback,
                      library: library,
                      doneBvids: doneBvids,
                      contextList: _hits,
                    );
                  },
                ),
        ),
      ],
    );
  }
}
