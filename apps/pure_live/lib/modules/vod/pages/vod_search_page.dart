import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/vod/controller/vod_controller.dart';
import 'package:pure_live/modules/vod/widgets/vod_toolbar.dart' show VodFeedAction, VodFeedToolbar, kVodFeedTabsStyle;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show
        VodSeasonCard,
        VodStatePane,
        VodUserRow,
        VodVideoCard,
        VodVideoRow,
        kVodCardInfoExtent,
        kVodSeasonCardInfoExtent,
        kVodSeasonTileAspect,
        vodUserRowExtent,
        vodVideoRowExtent;
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

/// The kind's tab words, the four search kinds this module carries.
String vodSearchKindLabel(Translations t, VodSearchKind kind) => switch (kind) {
  VodSearchKind.video => t.vod.searchKindVideo,
  VodSearchKind.bangumi => t.vod.searchKindBangumi,
  VodSearchKind.cinema => t.vod.searchKindCinema,
  VodSearchKind.user => t.vod.searchKindUser,
};

/// The archive tab's sorts, in the station's own order.
const List<String> kVodSearchSorts = ['totalrank', 'click', 'pubdate', 'dm', 'stow'];

/// The archive tab's length bands, the station's own zero for any length.
const List<int> kVodSearchDurations = [0, 1, 2, 3, 4];

/// One sort id's words.
String vodSearchSortLabel(Translations t, String sort) => switch (sort) {
  'click' => t.vod.sortClick,
  'pubdate' => t.vod.sortPubdate,
  'dm' => t.vod.sortDm,
  'stow' => t.vod.sortStow,
  _ => t.vod.sortTotalrank,
};

/// One length band's words.
String vodSearchDurationLabel(Translations t, int duration) => switch (duration) {
  1 => t.vod.durationUnder10,
  2 => t.vod.duration10to30,
  3 => t.vod.duration30to60,
  4 => t.vod.durationOver60,
  _ => t.vod.durationAny,
};

/// The search head's column: a wide window reads a field and its verbs in
/// one line, the settings page's own measure — not a field stretched
/// across the window.
const double _kSearchHeadMaxWidth = 960;

/// The station's search page: two head rows over the results — the
/// reference's search screen. The first row is the field, its search verb
/// and the archive tab's condition entry (the panel behind it carries the
/// sort and the length); the second is the four result kinds with the
/// conditions' caption at its end. The results share the browse feeds' grid,
/// so the viewer's spacing, the card/list layout, the wide pager and the
/// narrow append all work here as they do on the feeds.
final class VodSearchPage extends ConsumerStatefulWidget {
  /// The search page; [initialWord] names the query a deep link arrived
  /// with, searched as though typed here.
  const VodSearchPage({this.initialWord, super.key});

  /// The query the route's `?q=` carried; null arrives from the menu.
  final String? initialWord;

  @override
  ConsumerState<VodSearchPage> createState() => _VodSearchPageState();
}

final class _VodSearchPageState extends ConsumerState<VodSearchPage> {
  final TextEditingController _search = TextEditingController();

  /// The results walls' scroll: the toolbar's reload jumps it back over the
  /// replaced first page (the popular head verb's own wiring).
  final ScrollController _results = ScrollController();
  late VodSearchKind _kind;
  late String _order;
  late int _duration;
  late bool _autofocus;

  @override
  void initState() {
    super.initState();
    final controller = ref.read(vodProvider.notifier);
    _kind = ref.read(vodProvider).kind;
    _order = controller.order();
    _duration = controller.duration();
    // Only a blank visit lets the field take the first focus: a re-entry
    // opens onto the last search's results and the deep link's word, and
    // the popped-up keyboard would cover them (the huya search's rule).
    _autofocus = ref.read(vodProvider).query.isEmpty && !(widget.initialWord?.isNotEmpty ?? false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Re-entering the page shows the last search's results; the field then
      // names the words they answer to, instead of sitting empty under a
      // full screen of answers.
      if (!mounted || _search.text.isNotEmpty) return;
      final query = ref.read(vodProvider).query;
      if (query.isEmpty) return;
      _search.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    });
    // The deep link's word outranks the last visit's: the field reads it and
    // the search answers it, the take-handoff path's own two steps. The ask
    // waits out the first frame like every sibling page's opening read —
    // a provider state written mid-build dirties the tree behind it.
    if (widget.initialWord case final word? when word.isNotEmpty) {
      _search.value = TextEditingValue(
        text: word,
        selection: TextSelection.collapsed(offset: word.length),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _run();
      });
    }
  }

  @override
  void didUpdateWidget(VodSearchPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final word = widget.initialWord;
    if (word == null || word == oldWidget.initialWord) return;
    _search.value = TextEditingValue(
      text: word,
      selection: TextSelection.collapsed(offset: word.length),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _run();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _results.dispose();
    super.dispose();
  }

  void _run() {
    final word = _search.text.trim();
    if (word.isEmpty) {
      unawaited(ref.read(vodProvider.notifier).search('', kind: _kind, order: _order, duration: _duration));
      return;
    }
    // The words join the history wall before the search answers: a re-ask
    // of the front word is the record's own no-op.
    unawaited(ref.read(vodSearchHistoryProvider.notifier).record(word));
    unawaited(ref.read(vodProvider.notifier).search(word, kind: _kind, order: _order, duration: _duration));
  }

  void _onQueryChanged(String value) {
    if (value.trim().isEmpty && ref.read(vodProvider).query.isNotEmpty) _run();
  }

  /// Puts a history word back in the field and asks it again — the chip's
  /// own path, the same one a typed submit walks.
  void _pickHistory(String word) {
    _search.value = TextEditingValue(
      text: word,
      selection: TextSelection.collapsed(offset: word.length),
    );
    _run();
  }

  void _selectKind(VodSearchKind kind) {
    if (kind == _kind) return;
    setState(() => _kind = kind);
    // The same committed words, the other result kind — the query on screen
    // is the one re-asked, not the field: the field may hold nothing (an
    // empty ask would wipe the results this switch sits above) or a draft
    // the viewer never submitted.
    final query = ref.read(vodProvider).query;
    if (query.isEmpty) return;
    unawaited(ref.read(vodProvider.notifier).search(query, kind: kind, order: _order, duration: _duration));
  }

  /// Asks the station the query on the screen again, with the conditions the
  /// page carries now; the toolbar's reload runs the same path. A landed
  /// re-ask replaces the wall's reading, so the scroll goes with it — a
  /// refused or failed ask moves nothing (the popular head verb's own
  /// wait-and-jump).
  Future<void> _rerun() async {
    final query = ref.read(vodProvider).query;
    if (query.isEmpty) return;
    final landed = await ref.read(vodProvider.notifier).search(query, kind: _kind, order: _order, duration: _duration);
    if (!landed || !mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !_results.hasClients) return;
    _results.jumpTo(0);
  }

  /// Whether the two conditions stand away from their defaults: the entry
  /// then wears the accent, the way the reference marks a filtered search.
  bool get _filtered => _order != kVodSearchSorts.first || _duration != 0;

  /// The two conditions in the panel the field row's entry opens: the picks
  /// wait in the panel until the panel confirms them, so walking the five
  /// sorts is one search rather than five.
  Future<void> _openFilters() => showAppPanel<void>(
    context: context,
    builder: (context) => _SearchFilterPanel(
      order: _order,
      duration: _duration,
      onApply: (order, duration) {
        setState(() {
          _order = order;
          _duration = duration;
        });
        unawaited(_rerun());
      },
    ),
  );

  void _openVideo(VodVideo video) {
    final bvid = video.bvid ?? video.id;
    if (bvid.isEmpty) return;
    unawaited(context.push('/vod/$bvid'));
  }

  void _openSeason(VodSeason season) => unawaited(context.push('/vod/season/${season.seasonId}'));

  void _openUser(VodUser user) {
    if (user.mid <= 0) return;
    unawaited(context.push('/vod/u/${user.mid}'));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final vod = ref.watch(vodProvider);
    final settings = ref.watch(browseSettingsProvider);
    final layout = ref.watch(browseLayoutProvider);
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    // Only the archive tab takes the station's two conditions; the other
    // kinds answer with what they are.
    final filterable = _kind.filterable;
    final searched = vod.query.isNotEmpty;
    final narrow = PageLayoutScope.isNarrow(context);
    // The conditions the results stand under, the reference's caption at the
    // kinds row's end; the archive tab alone has them.
    final conditions = '${vodSearchSortLabel(t, _order)} · ${vodSearchDurationLabel(t, _duration)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The head's first row: the field and its search verb at every width;
        // the archive tab's condition entry follows on a window that holds it.
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _kSearchHeadMaxWidth),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < LiveWindow.toolbar;
                  return Row(
                    children: [
                      Expanded(
                        // A TV build reads the field as text until OK: a live
                        // search field would eat the remote's arrows for
                        // caret moves. The other form factors keep the search
                        // field's own shape (its clear button and search
                        // glyph).
                        child: ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv
                            ? TvInputField(
                                controller: _search,
                                autofocus: _autofocus,
                                placeholder: t.vod.searchHint,
                                onChanged: _onQueryChanged,
                                onSubmitted: (_) => _run(),
                              )
                            : DsSearchField(
                                controller: _search,
                                autofocus: _autofocus,
                                placeholder: t.vod.searchHint,
                                onChanged: _onQueryChanged,
                                onSubmitted: (_) => _run(),
                              ),
                      ),
                      const SizedBox(width: DsSpace.s8),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _search,
                        builder: (context, value, _) {
                          final enabled = value.text.trim().isNotEmpty;
                          return compact
                              ? DsTooltip(
                                  message: t.vod.search,
                                  excludeFromSemantics: true,
                                  child: DsButton.icon(
                                    variant: DsButtonVariant.secondary,
                                    size: DsSize.sm,
                                    semanticLabel: t.vod.search,
                                    onPressed: enabled ? _run : null,
                                    icon: const DsIcon(DsIcons.search, size: 16),
                                  ),
                                )
                              : DsButton(
                                  variant: DsButtonVariant.ghost,
                                  size: DsSize.sm,
                                  onPressed: enabled ? _run : null,
                                  child: Text(t.vod.search),
                                );
                        },
                      ),
                      if (filterable && !narrow) ...[
                        const SizedBox(width: DsSpace.s8),
                        DsTooltip(
                          message: t.vod.searchFilterTitle,
                          excludeFromSemantics: true,
                          child: DsButton.icon(
                            variant: _filtered ? DsButtonVariant.tinted : DsButtonVariant.ghost,
                            size: DsSize.sm,
                            semanticLabel: t.vod.searchFilterTitle,
                            onPressed: () => unawaited(_openFilters()),
                            icon: const DsIcon(DsIcons.listFilter, size: 16),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
          // The head's second row, the same 44 as the three browse pages:
          // the result kinds at its start, and on a wide window the
          // conditions the results stand under at its end — a narrow page
          // keeps the kinds alone. The toolbar's reload rides at its end
          // while a query is on the screen. The page draws its narrow verbs
          // below this bar rather than publishing them to the shell's head
          // line: it also opens as a standalone route, where no shell head
          // exists to host them, and one rendering keeps the two hosts
          // looking the same.
          child: VodFeedToolbar(
            owner: NavigationItem.vodSearch,
            tabs: Row(
              children: [
                Expanded(
                  child: DsTabs<VodSearchKind>(
                    semanticLabel: t.vod.search,
                    value: _kind,
                    onChanged: _selectKind,
                    style: kVodFeedTabsStyle,
                    tabs: [
                      for (final kind in VodSearchKind.values)
                        DsTab(value: kind, label: Text(vodSearchKindLabel(t, kind))),
                    ],
                  ),
                ),
                // The caption rides the entry, not the query: conditions
                // set before the first word would otherwise apply with no
                // word anywhere saying so (the entry's confirm would read
                // as a button that does nothing).
                if (filterable && !narrow) ...[
                  const SizedBox(width: DsSpace.s8),
                  Flexible(
                    child: Text(
                      conditions,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                  ),
                ],
              ],
            ),
            showLayout: false,
            localActions: true,
            actions: [
              if (narrow && filterable)
                VodFeedAction(
                  icon: DsIcons.listFilter,
                  label: t.vod.searchFilterTitle,
                  onPressed: () => unawaited(_openFilters()),
                ),
            ],
            onRefresh: searched ? _rerun : null,
          ),
        ),
        Expanded(
          // No query on the screen yet: the history wall is the page's first
          // face, and the station's empty state stands in while it is bare.
          child: searched
              ? _SearchResults(
                  key: ValueKey((vod.query, vod.kind, _order, _duration)),
                  state: vod,
                  sort: _order,
                  duration: _duration,
                  controller: ref.read(vodProvider.notifier),
                  settings: settings,
                  layout: layout,
                  scrollController: _results,
                  onRefresh: _rerun,
                  onVideo: _openVideo,
                  onSeason: _openSeason,
                  onUser: _openUser,
                )
              : _SearchIdleHistory(onPick: _pickHistory),
        ),
      ],
    );
  }
}

/// The archive tab's conditions in one panel over the results: the sort and
/// the length, each as its own chip row — the head-entry shape the boards and
/// the plaza use. The picks stay in the panel until [onApply] asks the station
/// once, so walking the five sorts is one search rather than five.
final class _SearchFilterPanel extends StatefulWidget {
  const _SearchFilterPanel({required this.order, required this.duration, required this.onApply});

  /// The sort the results are under.
  final String order;

  /// The length band the results are under.
  final int duration;

  /// Runs the search the picks describe.
  final void Function(String order, int duration) onApply;

  @override
  State<_SearchFilterPanel> createState() => _SearchFilterPanelState();
}

final class _SearchFilterPanelState extends State<_SearchFilterPanel> {
  late String _order = widget.order;
  late int _duration = widget.duration;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);

    Widget row(String label, List<Widget> chips) => Padding(
      padding: const EdgeInsets.only(bottom: DsSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s6,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.text),
          ),
          Wrap(spacing: DsSpace.s8, runSpacing: DsSpace.s8, children: chips),
        ],
      ),
    );

    return AppPanel(
      title: Text(t.vod.searchFilterTitle),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          DsButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onApply(_order, _duration);
            },
            child: Text(t.common.confirm),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row(t.vod.sort, [
            for (final sort in kVodSearchSorts)
              DsChip(
                label: Text(vodSearchSortLabel(t, sort)),
                selected: sort == _order,
                onChanged: (on) {
                  if (!on) return;
                  setState(() => _order = sort);
                },
              ),
          ]),
          row(t.vod.duration, [
            for (final duration in kVodSearchDurations)
              DsChip(
                label: Text(vodSearchDurationLabel(t, duration)),
                selected: duration == _duration,
                onChanged: (on) {
                  if (!on) return;
                  setState(() => _duration = duration);
                },
              ),
          ]),
        ],
      ),
    );
  }
}

/// Every kind's results over the one shared feed: the browse grid's cards, or
/// its row cards under the viewer's list layout, with the paging, the pull
/// and the empty and failure states the grid owns.
final class _SearchResults extends StatelessWidget {
  const _SearchResults({
    required this.state,
    required this.controller,
    required this.settings,
    required this.sort,
    required this.duration,
    required this.layout,
    required this.scrollController,
    required this.onRefresh,
    required this.onVideo,
    required this.onSeason,
    required this.onUser,
    super.key,
  });

  final VodState state;
  final VodController controller;

  /// The page's own scroll for every kind's wall: the reload-to-top reads
  /// it, the walls only ride it (the browse feeds' same wiring).
  final ScrollController scrollController;
  final BrowseSettings settings;

  /// The sort and duration the results were asked under: both ride the
  /// grids' storage keys, so a changed ask lands on a fresh slot instead of
  /// restoring the old answer's scroll and page.
  final String sort;
  final int duration;

  /// The viewer's card/row layout; the video hits take it, the kinds without
  /// a second form keep their own.
  final CardLayout layout;

  /// Loads the first page again (the pull gesture).
  final Future<void> Function() onRefresh;

  final ValueChanged<VodVideo> onVideo;
  final ValueChanged<VodSeason> onSeason;
  final ValueChanged<VodUser> onUser;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (state.query.isEmpty) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.search),
          title: Text(t.vod.idleTitle),
          description: Text(t.vod.idleDescription),
        ),
      );
    }
    void retry() => unawaited(controller.retry());
    // The kind tabs swap the whole grid out, so its scroll and page ride a
    // PageStorageKey on the grid itself; every discriminator of the outer
    // ValueKey rides along, so a re-ask under a new query, kind or sort
    // lands on a fresh slot instead of the old answer's depth (the pgc
    // page's 'vod-pgc-$type' shape).
    final storage = 'vod-search-${state.kind.name}-${state.query}-$sort-$duration';
    // The failure's viewer line, asked once for the three walls: a typed
    // transport failure reads as the network's sentence, not the diagnostic
    // its toString wears (the uploader page's own mapping).
    final errorLine = state.error == null ? null : vodFailureText(state.error);
    switch (state.kind) {
      case VodSearchKind.video:
        return PagedCardGrid<VodVideo>(
          key: PageStorageKey(storage),
          scrollController: scrollController,
          items: state.videos,
          layout: layout,
          // The row card is a cover beside two text lines, the same fixed
          // height the browse feeds' list layout holds it at.
          listMainAxisExtent: vodVideoRowExtent(context),
          listItemBuilder: (context, video) => VodVideoRow(video: video, onOpen: () => onVideo(video)),
          infoExtent: kVodCardInfoExtent,
          crossSpacing: settings.crossSpacing,
          mainSpacing: settings.mainSpacing,
          isLoading: state.loading,
          hasMore: state.hasMore,
          onLoadMore: controller.loadMore,
          error: errorLine,
          onRetry: retry,
          onRefresh: onRefresh,
          refreshError: errorLine,
          emptyIcon: DsIcons.searchX,
          emptyTitle: t.vod.noResultsTitle,
          emptyDescription: t.vod.noResultsDescription,
          itemBuilder: (context, video) => VodVideoCard(video: video, onOpen: () => onVideo(video), preview: true),
        );
      case VodSearchKind.bangumi:
      case VodSearchKind.cinema:
        // The poster wall has no row form, so the layout choice does not
        // reach this kind; the viewer's spacing and the paging still do.
        return PagedCardGrid<VodSeason>(
          key: PageStorageKey(storage),
          scrollController: scrollController,
          items: state.seasons,
          aspectRatio: kVodSeasonTileAspect,
          infoExtent: kVodSeasonCardInfoExtent,
          crossSpacing: settings.crossSpacing,
          mainSpacing: settings.mainSpacing,
          isLoading: state.loading,
          hasMore: state.hasMore,
          onLoadMore: controller.loadMore,
          error: errorLine,
          onRetry: retry,
          onRefresh: onRefresh,
          refreshError: errorLine,
          emptyIcon: DsIcons.clapperboard,
          emptyTitle: t.vod.noResultsTitle,
          emptyDescription: t.vod.noResultsDescription,
          itemBuilder: (context, season) =>
              VodSeasonCard(season: season, onOpen: () => onSeason(season), preview: true),
        );
      case VodSearchKind.user:
        return PagedCardGrid<VodUser>(
          key: PageStorageKey(storage),
          scrollController: scrollController,
          items: state.users,
          layout: CardLayout.list,
          listMainAxisExtent: vodUserRowExtent(context),
          listItemBuilder: (context, user) => VodUserRow(user: user, onOpen: () => onUser(user)),
          crossSpacing: settings.crossSpacing,
          mainSpacing: settings.mainSpacing,
          isLoading: state.loading,
          hasMore: state.hasMore,
          onLoadMore: controller.loadMore,
          error: errorLine,
          onRetry: retry,
          onRefresh: onRefresh,
          refreshError: errorLine,
          emptyIcon: DsIcons.user,
          emptyTitle: t.vod.noResultsTitle,
          emptyDescription: t.vod.noResultsDescription,
          itemBuilder: (context, user) => VodUserRow(user: user, onOpen: () => onUser(user)),
        );
    }
  }
}

/// The search page's first face: the words this device searched, each
/// one a chip that asks again, with the wall's own way out beside it —
/// the reference's 搜索历史, one wall, one verb.
final class _SearchIdleHistory extends ConsumerWidget {
  const _SearchIdleHistory({required this.onPick});

  final ValueChanged<String> onPick;

  /// Asks before the whole wall goes: a full clear cannot be undone, and
  /// the button sits beside chips a slip of the finger can reach.
  Future<void> _clearHistory(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.common.clearSearchHistoryTitle,
      description: t.common.clearSearchHistoryBody,
      confirmLabel: t.vod.searchHistoryClear,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    unawaited(ref.read(vodSearchHistoryProvider.notifier).clear());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final history = ref.watch(vodSearchHistoryProvider);
    if (history.isEmpty) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.search),
          title: Text(t.vod.idleTitle),
          description: Text(t.vod.idleDescription),
        ),
      );
    }
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final title = Text(
      t.vod.searchHistory,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.caption.copyWith(color: colors.textMuted),
    );
    final clear = DsButton(
      size: DsSize.sm,
      variant: DsButtonVariant.ghost,
      onPressed: () => unawaited(_clearHistory(context, ref)),
      child: Text(t.vod.searchHistoryClear, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
    return ListView(
      // The results grid beside this view keeps its own bucket, so the idle
      // wall keeps one too: picking a word unmounts this list, and clearing
      // the field remounts it — without a key the wall always reopens at the
      // top (the huya search idle wall keeps the same shape).
      key: const PageStorageKey('vod-search-history'),
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      children: [
        // The wall reads as one column on a wide window — the clear verb
        // stays beside the words it clears, not at the window's far edge.
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _kSearchHeadMaxWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final roomy =
                        constraints.maxWidth >= 520 && AdaptiveLayoutScope.textScalerOf(context).scale(14) <= 21;
                    if (roomy) {
                      return Row(
                        spacing: DsSpace.s8,
                        children: [
                          Expanded(child: title),
                          clear,
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: DsSpace.s4,
                      children: [
                        title,
                        Align(alignment: AlignmentDirectional.centerEnd, child: clear),
                      ],
                    );
                  },
                ),
                const SizedBox(height: DsSpace.s8),
                Wrap(
                  spacing: DsSpace.s8,
                  runSpacing: DsSpace.s8,
                  children: [
                    for (final word in history)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: DsSpace.s4,
                          children: [
                            Flexible(
                              child: DsChip(
                                label: Text(word, maxLines: 1, overflow: TextOverflow.ellipsis),
                                selected: false,
                                onChanged: (_) => onPick(word),
                              ),
                            ),
                            DsTooltip(
                              message: t.vod.searchHistoryRemove(word: word),
                              excludeFromSemantics: true,
                              child: DsButton.icon(
                                variant: DsButtonVariant.ghost,
                                size: DsSize.sm,
                                semanticLabel: t.vod.searchHistoryRemove(word: word),
                                onPressed: () => ref.read(vodSearchHistoryProvider.notifier).remove(word),
                                icon: const DsIcon(DsIcons.x, size: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
