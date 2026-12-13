import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart' show VodVideo;

import 'package:pure_live/app/app.dart' show browseSettingsProvider;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/search/bilimusic_search.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_video_actions.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:pure_live/shared/shared.dart' show MusicHeroBanner, MusicSectionHead, browseSettingsExtentForWidth;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/skeletons.dart' show SkeletonRows;

const int _kBiliMusicRegionTid = 1003;

/// The wide pager's page size — the display page it slices the held rows
/// into, the music library's own answer width.
const int _kSearchPageSize = 30;

/// BiliMusic discover: the module's front door — one hero banner carrying
/// the search field and the genre tags, above the history wall and the
/// music region's picks wall. Charts and radio live on their own pages;
/// this one only browses.
final class BiliMusicDiscoverView extends ConsumerStatefulWidget {
  const BiliMusicDiscoverView({super.key});

  @override
  ConsumerState<BiliMusicDiscoverView> createState() => _BiliMusicDiscoverViewState();
}

final class _BiliMusicDiscoverViewState extends ConsumerState<BiliMusicDiscoverView> {
  final TextEditingController _query = TextEditingController();

  /// The wide pager's displayed page: pages in hand move without a request,
  /// one past the hand asks the source and only moves when it arrived (the
  /// music library's own pager).
  int _asked = 1;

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
      if (_picks.isEmpty && ref.read(biliMusicSearchProvider).query.isEmpty) {
        unawaited(_loadPicks(page: _feedPage));
      }
    });
  }

  /// Consumes the toolbar's handoff, if one is waiting, and runs it.
  void _takeHandoff() {
    final word = ref.read(biliMusicSearchHandoffProvider.notifier).take();
    if (word == null || word.isEmpty) return;
    _query.text = word;
    unawaited(ref.read(biliMusicSearchProvider.notifier).search(word));
  }

  @override
  void dispose() {
    _query.dispose();
    _landingScroll.dispose();
    super.dispose();
  }

  Future<void> _loadPicks({required int page}) async {
    final gen = ++_picksGen;
    setState(() {
      _picksLoading = true;
      _picksError = null;
    });
    try {
      final result = await ref
          .read(vodClientProvider)
          .regionFeed(tid: _kBiliMusicRegionTid, page: page, requestCount: 12);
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

  /// Back to the landing: the search controller drops its ask (an answer in
  /// the air retires with it), the field clears, and an unloaded landing
  /// asks its picks.
  void _resetSearch() {
    ref.read(biliMusicSearchProvider.notifier).reset();
    _query.clear();
    setState(() => _asked = 1);
    if (_picks.isEmpty) unawaited(_loadPicks(page: _feedPage));
  }

  /// A row built near the list's tail is the ask for the next page: it
  /// loads under the thumb, and the footer button keeps only the wait.
  /// A failed append keeps its door open for the footer's manual retry,
  /// but must not re-arm this ask — the tail rows rebuild right after the
  /// failure lands, and an ungated ask would turn one bad page into an
  /// unattended retry loop. The ask defers past the frame — a build may
  /// not mark itself dirty.
  void _askForNextSearchPage(BiliMusicSearchState state, int hitIndex) {
    if (!state.hasMore || state.loading || state.error != null || hitIndex < state.hits.length - 4) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final now = ref.read(biliMusicSearchProvider);
      if (!now.hasMore || now.loading || now.error != null) return;
      unawaited(ref.read(biliMusicSearchProvider.notifier).loadMore());
    });
  }

  /// The wide pager's move: pages in hand are free, one past the hand asks
  /// the source and only moves when the page arrived (the music library's
  /// own walk).
  Future<void> _goToPage(BiliMusicSearchState state, int next) async {
    final hits = state.hits;
    final inHand = (hits.length / _kSearchPageSize).ceil();
    if (next > inHand + 1) return;
    if (next > inHand) {
      final before = hits.length;
      await ref.read(biliMusicSearchProvider.notifier).loadMore();
      if (!mounted) return;
      if (ref.read(biliMusicSearchProvider).hits.length <= before) return;
    }
    if (!mounted) return;
    setState(() => _asked = next);
  }

  /// Asks before the whole wall goes: a full clear cannot be undone.
  Future<void> _clearSearchHistory(BuildContext context) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.common.clearSearchHistoryTitle,
      description: t.common.clearSearchHistoryBody,
      confirmLabel: t.bilimusic.searchHistoryClear,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(biliMusicSearchHistoryProvider.notifier).clear();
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
    final search = ref.watch(biliMusicSearchProvider);
    final searching = search.query.isNotEmpty;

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
                          onSubmitted: (value) => unawaited(ref.read(biliMusicSearchProvider.notifier).search(value)),
                        )
                      : DsSearchField(
                          controller: _query,
                          placeholder: t.bilimusic.searchHint,
                          semanticLabel: t.bilimusic.searchHint,
                          // The clear button empties the field through this
                          // callback, not through submit: the landing's own
                          // field walks back to the banner when the word
                          // empties, and this one went mute instead.
                          onChanged: (value) {
                            if (value.isEmpty) _resetSearch();
                          },
                          onSubmitted: (value) => unawaited(ref.read(biliMusicSearchProvider.notifier).search(value)),
                        ),
                ),
                DsButton(
                  size: DsSize.sm,
                  onPressed: search.loading
                      ? null
                      : () => unawaited(ref.read(biliMusicSearchProvider.notifier).search(_query.text)),
                  child: Text(t.navigation.search),
                ),
              ],
            ),
          ),
        Expanded(
          child: searching
              ? _buildSearchBody(context, t, inset, search, playingBvid, library, downloads)
              : _buildDiscoverBody(context, t, inset),
        ),
      ],
    );
  }

  Widget _buildDiscoverBody(BuildContext context, Translations t, double inset) {
    final tv = ref.watch(adaptiveDeviceProvider).isTv;
    final history = ref.watch(biliMusicSearchHistoryProvider);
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
                  onSubmitted: (value) => unawaited(ref.read(biliMusicSearchProvider.notifier).search(value)),
                  onChanged: (value) {
                    if (value.isEmpty) _resetSearch();
                  },
                )
              else
                DsSearchField(
                  controller: _query,
                  placeholder: t.bilimusic.searchHint,
                  semanticLabel: t.bilimusic.searchHint,
                  onSubmitted: (value) => unawaited(ref.read(biliMusicSearchProvider.notifier).search(value)),
                  onChanged: (value) {
                    if (value.isEmpty) _resetSearch();
                  },
                ),
              Wrap(
                spacing: DsSpace.s6,
                runSpacing: DsSpace.s6,
                children: [
                  for (final tag in tags)
                    DsChip(
                      label: Text(tag),
                      selected: false,
                      onChanged: (_) {
                        _query.text = tag;
                        unawaited(ref.read(biliMusicSearchProvider.notifier).search(tag));
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        // The words this device searched before: a chip wall the viewer can
        // leave or clear whole — the hongguo shelf's wall, one pattern per
        // app. A word lands here the moment its ask went out.
        if (history.isNotEmpty) ...[
          const SizedBox(height: DsSpace.s16),
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: Text(
                  t.bilimusic.searchHistory,
                  style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
                ),
              ),
              DsButton(
                size: DsSize.sm,
                variant: DsButtonVariant.ghost,
                onPressed: () => unawaited(_clearSearchHistory(context)),
                child: Text(t.bilimusic.searchHistoryClear),
              ),
            ],
          ),
          const SizedBox(height: DsSpace.s8),
          Wrap(
            spacing: DsSpace.s6,
            runSpacing: DsSpace.s6,
            children: [
              for (final word in history)
                DsChip(
                  label: Text(word),
                  selected: false,
                  onChanged: (_) {
                    _query.text = word;
                    unawaited(ref.read(biliMusicSearchProvider.notifier).search(word));
                  },
                ),
            ],
          ),
        ],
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
              style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).danger.text),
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
          // The wall is the app's own card measure, not a local guess: the
          // columns follow the browse settings' card width and pinned
          // count, and the gaps are the walls' gaps — the playlist walls'
          // wiring, pointed at videos.
          LayoutBuilder(
            builder: (context, constraints) {
              final browse = ref.watch(browseSettingsProvider);
              final content = math.max(0, constraints.maxWidth).toDouble();
              final extent = browseSettingsExtentForWidth(content, browse, crossSpacing: browse.crossSpacing);
              final columns = math.max(1, (content / (extent + browse.crossSpacing)).ceil());
              final tileWidth = (content - browse.crossSpacing * (columns - 1)) / columns;
              // The picks wall reads one thing from the playback — the
              // song on air's bvid: a select keeps a transport tick from
              // rebuilding the wall (the playlist page's same rule).
              final playingBvid = ref.watch(biliMusicPlaybackProvider.select((state) => state.song?.bvid));
              final downloads = ref.watch(biliMusicDownloadsProvider);
              return Wrap(
                spacing: browse.crossSpacing,
                runSpacing: browse.mainSpacing,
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

  // -- The search body --

  /// The ranking as its own dropdown, the vod search's menu shape: the
  /// choice's words in the toolbar's quiet voice, a chevron naming it.
  Widget _orderMenu(BiliMusicSearchState search) {
    final t = context.t;
    final options = <(String, String)>[
      ('totalrank', t.bilimusic.orderDefault),
      ('click', t.bilimusic.orderHot),
      ('pubdate', t.bilimusic.orderNew),
      ('stow', t.bilimusic.orderFav),
    ];
    return DsMenuAnchor(
      semanticLabel: t.bilimusic.searchFilterTitle,
      items: [
        for (final (value, label) in options)
          DsMenuItem(
            label: Text(label),
            trailing: search.order == value ? const DsIcon(DsIcons.check, size: 16) : null,
            onPressed: () => unawaited(ref.read(biliMusicSearchProvider.notifier).setOrder(value)),
          ),
      ],
      builder: (context, controller, _) =>
          _conditionTrigger(search.order != 'totalrank', _labelOf(options, search.order), controller.toggle),
    );
  }

  /// The length band's own dropdown, the sort's same shape.
  Widget _durationMenu(BiliMusicSearchState search) {
    final t = context.t;
    final options = <(int, String)>[
      (0, t.bilimusic.durAll),
      (1, t.bilimusic.durShort),
      (2, t.bilimusic.durMid),
      (3, t.bilimusic.durLong),
      (4, t.bilimusic.durExtra),
    ];
    return DsMenuAnchor(
      semanticLabel: t.bilimusic.searchFilterTitle,
      items: [
        for (final (value, label) in options)
          DsMenuItem(
            label: Text(label),
            trailing: search.duration == value ? const DsIcon(DsIcons.check, size: 16) : null,
            onPressed: () => unawaited(ref.read(biliMusicSearchProvider.notifier).setDuration(value)),
          ),
      ],
      builder: (context, controller, _) =>
          _conditionTrigger(search.duration != 0, _labelOf(options, search.duration), controller.toggle),
    );
  }

  String _labelOf<L>(List<(L, String)> options, L value) =>
      options.firstWhere((option) => option.$1 == value, orElse: () => options.first).$2;

  /// One condition's trigger: the current choice's words in the toolbar's
  /// own quiet voice, a chevron naming the dropdown, the accent wearing on
  /// both once the conditions stand away from their defaults (the vod
  /// search page's own trigger).
  Widget _conditionTrigger(bool filtered, String label, VoidCallback onTap) {
    final colors = DsTheme.colorsOf(context);
    final ink = filtered ? colors.accentText : colors.textMuted;
    return DsButton(
      variant: DsButtonVariant.ghost,
      size: DsSize.sm,
      onPressed: onTap,
      trailing: DsIcon(DsIcons.chevronDown, size: 14, color: ink),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: ink),
      ),
    );
  }

  Widget _buildSearchBody(
    BuildContext context,
    Translations t,
    double inset,
    BiliMusicSearchState search,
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
    // The wide pane pages; the narrow one appends under the thumb — the
    // split every results table in the app keeps.
    final paging = PageLayoutScope.isPaging(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
          child: Wrap(
            spacing: DsSpace.s6,
            runSpacing: DsSpace.s6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _orderMenu(search),
              _durationMenu(search),
              if (search.hits.isNotEmpty) ...[
                Text(
                  t.bilimusic.searchResultCount(keyword: search.query, count: search.hits.length),
                  style: theme.typography.caption.copyWith(color: colors.danger.text),
                ),
                DsButton(
                  variant: DsButtonVariant.primary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.play, size: 14),
                  onPressed: () => unawaited(biliPlayAllVideos(context, ref, search.hits)),
                  child: Text(t.bilimusic.playAll),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: search.loading && search.hits.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: DsSpace.s32, horizontal: DsSpace.s12),
                  child: SkeletonRows(rows: 6),
                )
              : search.error != null && search.hits.isEmpty
              ? Center(
                  child: DsEmptyState(
                    icon: const DsIcon(DsIcons.search),
                    title: Text(t.bilimusic.searchFailed),
                    description: Text(search.error!),
                    actions: [
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () => unawaited(ref.read(biliMusicSearchProvider.notifier).search(search.query)),
                        child: Text(t.common.retry),
                      ),
                    ],
                  ),
                )
              : search.hits.isEmpty
              ? Center(
                  child: DsEmptyState(
                    icon: const DsIcon(DsIcons.music),
                    title: Text(t.bilimusic.searchEmpty),
                    description: Text(t.bilimusic.searchEmptyDescription),
                  ),
                )
              : paging
              ? _pagedResults(context, t, inset, search, playingBvid, library, doneBvids)
              : _appendedResults(context, t, inset, search, playingBvid, library, doneBvids),
        ),
      ],
    );
  }

  /// The wide pager: the held rows read thirty to a display page — pages in
  /// hand move free, one past the hand asks the source — with the pager at
  /// the pane's foot (the music library's own wide table).
  Widget _pagedResults(
    BuildContext context,
    Translations t,
    double inset,
    BiliMusicSearchState search,
    String? playingBvid,
    BiliMusicLibrary library,
    Set<String> doneBvids,
  ) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    // Below the shared 560 mark the four verbs fold behind one overflow
    // button, the recent page's grammar.
    final compact = MediaQuery.sizeOf(context).width < 560;
    // The clamp keeps a page whose ask failed from showing an empty pane:
    // the pager sits at the last whole page the hand holds.
    final shownPage = search.hits.length <= (_asked - 1) * _kSearchPageSize
        ? math.max(1, (search.hits.length / _kSearchPageSize).ceil())
        : _asked;
    final start = (shownPage - 1) * _kSearchPageSize;
    final pageCount = (search.hits.length / _kSearchPageSize).ceil() + (search.hasMore ? 1 : 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView.builder(
            key: PageStorageKey('bili-search-${search.query}-${search.order}-${search.duration}'),
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
            itemCount: math.min(_kSearchPageSize, search.hits.length - start) + 1,
            itemBuilder: (context, i) {
              if (i == 0) return BiliSongTableHeader(trailingWidth: compact ? 36 : 140);
              return biliVideoRow(
                context,
                ref,
                t,
                search.hits[start + i - 1],
                index: start + i,
                playingBvid: playingBvid,
                library: library,
                doneBvids: doneBvids,
                contextList: search.hits,
                compact: compact,
              );
            },
          ),
        ),
        if (pageCount > 1)
          Padding(
            // The phone's glass bar floats over the list's tail: the pager
            // keeps the same safe inset the lists above it do.
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s12 + MediaQuery.paddingOf(context).bottom),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s8,
                children: [
                  if (search.loading) const SizedBox(width: 16, height: 16, child: DsSpinner()),
                  DsPagination(
                    page: shownPage,
                    pageCount: pageCount,
                    onChanged: (next) => unawaited(_goToPage(search, next)),
                  ),
                ],
              ),
            ),
          ),
        if (!search.loading && search.error != null)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s12),
            child: Text(
              search.error!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.danger.text),
            ),
          ),
      ],
    );
  }

  /// The narrow table: the tail row near the pane's end is the ask for the
  /// next page, and a refused append keeps its rows with the retry where
  /// the next page would have appeared.
  Widget _appendedResults(
    BuildContext context,
    Translations t,
    double inset,
    BiliMusicSearchState search,
    String? playingBvid,
    BiliMusicLibrary library,
    Set<String> doneBvids,
  ) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final compact = MediaQuery.sizeOf(context).width < 560;
    return ListView.builder(
      // The search results' own slot, keyed by the ask: a re-ask under a new
      // word, order or duration clears the list and lands on a fresh slot
      // instead of inheriting the old answer's depth (the vod search page's
      // per-ask slot rule).
      key: PageStorageKey('bili-search-${search.query}-${search.order}-${search.duration}'),
      padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      itemCount: search.hits.length + 1 + (search.hasMore ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == 0) return BiliSongTableHeader(trailingWidth: compact ? 36 : 140);
        final hitIndex = i - 1;
        _askForNextSearchPage(search, hitIndex);
        if (hitIndex >= search.hits.length) {
          // A mid-scroll page that failed says so where the next page would
          // have appeared, with the retry in the same button — the append's
          // door stayed open for it.
          final failed = !search.loading && search.error != null;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: DsSpace.s16),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s8,
                children: [
                  if (failed)
                    Text(
                      search.error!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.typography.caption.copyWith(color: colors.danger.text),
                    ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    onPressed: search.loading
                        ? null
                        : () => unawaited(ref.read(biliMusicSearchProvider.notifier).retryAppend()),
                    child: search.loading ? const DsSpinner() : Text(failed ? t.common.retry : t.bilimusic.loadMore),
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
          search.hits[hitIndex],
          index: hitIndex + 1,
          playingBvid: playingBvid,
          library: library,
          doneBvids: doneBvids,
          contextList: search.hits,
          compact: compact,
        );
      },
    );
  }
}
