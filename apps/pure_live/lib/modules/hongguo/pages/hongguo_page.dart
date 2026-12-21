import 'dart:async' show Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:pure_live/app/app.dart'
    show RouteNames, browseLayoutProvider, browseSettingsProvider, selectedNavItemProvider;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show platformRuntimeProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/hongguo/account/hongguo_account_state.dart';
import 'package:pure_live/modules/hongguo/feeds/hongguo_feeds.dart';
import 'package:pure_live/modules/hongguo/library/hongguo_library.dart';
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart';
import 'package:pure_live/modules/hongguo/official/hongguo_official.dart'
    show HongguoWebsiteBoard, hongguoDimensionLabel;
import 'package:pure_live/modules/hongguo/widgets/hongguo_card_menu.dart' show HongguoCardMenu, hongguoSeriesOpenable;
import 'package:pure_live/modules/hongguo/widgets/hongguo_drama_feed.dart' show HongguoDramaFeed;
import 'package:pure_live/modules/hongguo/widgets/hongguo_phone_sign_in.dart' show HongguoPhoneSignIn;
import 'package:pure_live/modules/hongguo/widgets/hongguo_widgets.dart';
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/layout/window_breakpoints.dart' show LiveWindow;
import 'package:pure_live/shared/motion/pl_motion.dart';
import 'package:pure_live/shared/shared.dart'
    show
        CardLayout,
        InlineFilterBar,
        ModulePageHead,
        NavigationItem,
        PagedCardGrid,
        SkeletonRows,
        avatarInitials,
        feedGutter,
        inlineFilterKeeps,
        inlineFilterProvider;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/app_panel.dart';
import 'package:pure_live/shared/widgets/search_history_wall.dart' show SearchHistoryWall;

/// The page's own left and right margin, shared with the shell so a folded
/// sidebar does not leave this module on a different gutter.
double _hongguoPageInset(BuildContext context) => PageLayoutScope.insetOf(context);

/// The board's update stamp: the wall clock the snapshot was read at.
String _rankClock(int readAt) {
  final at = DateTime.fromMillisecondsSinceEpoch(readAt);
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(at.hour)}:${two(at.minute)}';
}

/// The head row a view wears on a wide window: the view's name, the facts
/// beside it and the view's own verbs, the huya module's way — the shell's
/// breadcrumb names the module, the head names the view a wide window is
/// sitting in. A narrow page answers nothing: its tool line is the one row
/// it has, and the verbs it owns already ride the shell's head through
/// their own scope.
Widget _viewHead(
  BuildContext context, {
  required String title,
  String? description,
  List<Widget> actions = const <Widget>[],
}) {
  if (PageLayoutScope.isNarrow(context)) return const SizedBox.shrink();
  final inset = _hongguoPageInset(context);
  return Padding(
    padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s4),
    child: ModulePageHead(title: title, description: description, actions: actions),
  );
}

/// The shelf bars' content tabs: one 44-tall row, aligned with the page's own
/// inset, without the bar's hairline cutting across the controls beside them.
const DsTabsStyle _kShelfTabsStyle = DsTabsStyle(height: 44, padding: EdgeInsets.zero, dividerColor: Color(0x00000000));

/// The local shelf's progress, keyed by series: the browse surfaces read it one
/// pass per build, so a hundred tiles do not each scan the history for
/// themselves — and every face of one list says the same thing about a title
/// this device has already opened.
Map<String, HongguoWatchProgress> _hongguoWatchedById(List<HongguoWatchProgress> history) => {
  for (final entry in history) entry.seriesId: entry,
};

/// The station's views, the reference's top row plus the account surfaces:
/// the home feed, find-drama, the boards, the two shelves, the reservations,
/// the account and the search.
enum HongguoView {
  /// The official home feed: cross-genre by default, a shelf's own feed by
  /// chip.
  home,

  /// Find drama: the shelves under their live selector panels.
  find,

  /// The newest arrivals: the browse wall with the time sort pinned, the
  /// audience and the time window its own two conditions.
  latest,

  /// The website's four boards.
  rank,

  /// The viewer's favorites: local and account.
  favorites,

  /// The watch history: local and account.
  history,

  /// The account's reservations: premiered and waiting.
  reservations,

  /// Sign-in and account management.
  account,

  /// The station's search.
  search;

  /// The view's icon, on its empty state.
  DsIconData get icon => switch (this) {
    HongguoView.home => DsIcons.home,
    HongguoView.find => DsIcons.clapperboard,
    HongguoView.latest => DsIcons.sparkles,
    HongguoView.rank => DsIcons.trophy,
    HongguoView.favorites => DsIcons.heart,
    HongguoView.history => DsIcons.history,
    HongguoView.reservations => DsIcons.calendarClock,
    HongguoView.account => DsIcons.circleUser,
    HongguoView.search => DsIcons.search,
  };
}

/// The hongguo module's entry: the reference's whole surface behind one
/// page — the home feed, the shelves, the boards, the viewer's own lists,
/// the account and the search.
final class HongguoPage extends ConsumerStatefulWidget {
  /// The module's entry page, opening on [view]; [initialSearch] names the
  /// query a deep link arrived with, searched as though typed in the search
  /// view.
  const HongguoPage({this.view = HongguoView.home, this.initialSearch, super.key});

  /// The view the page opens on; the module's menu names it.
  final HongguoView view;

  /// The query the route's `?q=` carried; null arrives from the menu.
  final String? initialSearch;

  @override
  ConsumerState<HongguoPage> createState() => _HongguoPageState();
}

final class _HongguoPageState extends ConsumerState<HongguoPage> {
  /// The view the page is showing.
  late HongguoView _view = widget.view;

  @override
  void didUpdateWidget(HongguoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The shell keeps this state while the menu moves between the module's
    // entries, so a new entry has to move the page to its view.
    if (widget.view != _view) setState(() => _view = widget.view);
    // A fresh deep link into a living page moves to the search view; the
    // search view picks the new word up through its own didUpdateWidget.
    if (oldWidget.initialSearch != widget.initialSearch && widget.initialSearch?.trim().isNotEmpty == true) {
      if (_view != HongguoView.search) setState(() => _view = HongguoView.search);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The module's mark and name belong to the shell's head (its breadcrumb);
    // every view starts on its own tool line, the live module's shape.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            // The head line names the view; the view's own row keeps the live
            // module's top measure under it.
            padding: const EdgeInsets.only(top: DsSpace.s12),
            child: AnimatedSwitcher(
              duration: PlMotion.of(context).crossfade,
              switchInCurve: PlMotion.of(context).fadeCurve,
              switchOutCurve: PlMotion.of(context).fadeOutCurve,
              child: KeyedSubtree(
                // PageStorageKey is a ValueKey, so the switcher animates on
                // the same identities — and the kept scroll offset finds its
                // bucket again: a home→find→home round-trip comes back where
                // it left, the way the vod feed and the areas page hold
                // theirs (a genre switch re-asks from an empty feed, whose
                // clamp lands the grid back at its head).
                key: PageStorageKey(_view),
                child: switch (_view) {
                  HongguoView.home => const _HomeView(),
                  HongguoView.find => const _FindView(),
                  HongguoView.latest => const _LatestView(),
                  HongguoView.rank => const _RankView(),
                  HongguoView.favorites => const _FavoritesView(),
                  HongguoView.history => const _HistoryView(),
                  HongguoView.reservations => const _ReservationsView(),
                  HongguoView.account => _AccountView(onGo: (view) => setState(() => _view = view)),
                  HongguoView.search => _SearchView(initialSearch: widget.initialSearch),
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The line the station says when its endpoints did not answer.
final class _ServiceHint extends StatelessWidget {
  const _ServiceHint();

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final t = context.t;
    return Padding(
      padding: EdgeInsets.fromLTRB(_hongguoPageInset(context), DsSpace.s4, _hongguoPageInset(context), 0),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          DsIcon(DsIcons.cloudOff, size: theme.sizes.iconSm, color: colors.textMuted),
          Expanded(
            child: Text(
              t.hongguo.serverHint,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// The 首页: the recommendation feed as one poster wall — the genre bar
/// over a paged grid, the reading every other shelf of this module shares.
final class _HomeView extends ConsumerStatefulWidget {
  const _HomeView();

  @override
  ConsumerState<_HomeView> createState() => _HomeViewState();
}

final class _HomeViewState extends ConsumerState<_HomeView> {
  HongguoGenre? _genre;

  @override
  void initState() {
    super.initState();
    // The feed is asked once per mount and on an explicit genre change —
    // never from `build`, where every state write would ask again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openFeed();
    });
  }

  /// Reads the feed the genre bar names; the controller keeps what it holds.
  void _openFeed() {
    unawaited(ref.read(hongguoHomeProvider.notifier).open(_genre));
  }

  void _selectGenre(HongguoGenre? genre) {
    if (genre == _genre) return;
    setState(() => _genre = genre);
    _openFeed();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final home = ref.watch(hongguoHomeProvider);
    final homeController = ref.read(hongguoHomeProvider.notifier);
    final browse = ref.watch(browseSettingsProvider);
    final watchedById = _hongguoWatchedById(ref.watch(hongguoLibraryProvider.select((library) => library.history)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _viewHead(context, title: t.hongguo.navHome),
        Padding(
          padding: EdgeInsets.fromLTRB(_hongguoPageInset(context), DsSpace.s4, _hongguoPageInset(context), DsSpace.s8),
          child: DsTabs<String>(
            value: _genre?.name ?? '',
            onChanged: (name) => _selectGenre(name.isEmpty ? null : HongguoGenre.values.byName(name)),
            style: _kShelfTabsStyle,
            tabs: [
              DsTab(value: '', label: Text(t.hongguo.homeTabAll)),
              for (final value in HongguoGenre.values) DsTab(value: value.name, label: Text(value.label(t))),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // The station's own phone shape: the compact window reads the
              // stream as the full-screen vertical feed; the wall stays for
              // the wide windows, where the grid is the right reading.
              if (LiveWindow.isCompact(constraints.maxWidth)) return const HongguoDramaFeed();
              final content = constraints.maxWidth - feedGutter(context).horizontal;
              // The toolbar's word narrows each display page after the
              // source's blocks are paged, so an empty filtered page can
              // still advance to the next source block.
              final filter = ref.watch(inlineFilterProvider(NavigationItem.hongguoHome));
              final grid = PagedCardGrid<HongguoSeries>(
                // The key rides the grid itself, not the outer subtree: the
                // pager's seeding and keep-page both read a PageStorageKey
                // off the grid's own `widget.key`, so a key on the wrapper
                // restores the scroll but never the page number — page-3
                // pixels under a page-1 pager (the vod feed's warning).
                // Per genre, the rank board's rule: a genre switch lands in
                // its own bucket instead of inheriting the last genre's
                // deep page.
                // The toolbar's word is part of the slot: it re-slices every
                // display page in place, and a deep offset under one word is
                // not a position under the next (the vod feed's slot rule).
                key: PageStorageKey('hongguo-home-${_genre?.name ?? 'all'}-${filter ?? ''}'),
                // The toolbar's word narrows each display page after the
                // source's blocks are paged, so an empty filtered page can
                // still advance to the next source block.
                itemFilter: (series) => inlineFilterKeeps(filter, [series.title]),
                items: home.items,
                layout: ref.watch(browseLayoutProvider),
                cardExtent: hongguoPosterExtentForWidth(
                  content,
                  spacing: browse.crossSpacing,
                  pinned: browse.gridColumns,
                ),
                crossSpacing: browse.crossSpacing,
                mainSpacing: browse.mainSpacing,
                aspectRatio: kHongguoSeriesTileAspect,
                infoExtent: kHongguoSeriesCardInfoExtent,
                listMainAxisExtent: hongguoSeriesRowExtentOf(context),
                itemBuilder: (context, series) => HongguoCardMenu(
                  series: series,
                  onOpen: () => _open(context, series),
                  child: HongguoSeriesCard(
                    preview: true,
                    series: series,
                    favoritable: true,
                    watched: watchedById[series.seriesId],
                    onOpen: () => _open(context, series),
                  ),
                ),
                listItemBuilder: (context, series) => HongguoCardMenu(
                  series: series,
                  onOpen: () => _open(context, series),
                  child: HongguoSeriesRow(
                    series: series,
                    watched: watchedById[series.seriesId],
                    onOpen: () => _open(context, series),
                  ),
                ),
                isLoading: home.loading,
                // The recommendation feed keeps answering: the next batch
                // arrives as the scroll nears its end, and the first short
                // page fills itself the way the phone's feed does — the
                // station's home is one stream, not a page of posters.
                endless: true,
                hasMore: true,
                onLoadMore: homeController.loadMore,
                error: home.error,
                onRetry: () => unawaited(homeController.retry()),
                onRefresh: homeController.retry,
                refreshError: home.error,
                emptyIcon: HongguoView.home.icon,
                emptyTitle: t.common.empty,
                emptyDescription: t.hongguo.noResultsDescription,
              );
              if (filter == null) return grid;
              return Column(
                children: [
                  InlineFilterBar(
                    word: filter,
                    onClear: () => ref.read(inlineFilterProvider(NavigationItem.hongguoHome).notifier).clear(),
                  ),
                  Expanded(child: grid),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 找剧: one shelf at a time under its live selector panel; a chip changes
/// the shelf, the panel follows the shelf's first page.
final class _FindView extends ConsumerStatefulWidget {
  const _FindView();

  @override
  ConsumerState<_FindView> createState() => _FindViewState();
}

final class _FindViewState extends ConsumerState<_FindView> {
  HongguoGenre _genre = HongguoGenre.shortPlay;

  /// The conditions this shelf last answered with. A reload clears the feed's
  /// `groups` while it is in flight, and a page whose summary line goes quiet
  /// and whose entry greys out mid-read is describing a selection that is
  /// still in force as if it had gone.
  List<HongguoFilterRow> _held = const <HongguoFilterRow>[];

  /// Which shelf [`_held`] belongs to; a switch drops it, since the new
  /// shelf's conditions are not this one's.
  HongguoGenre? _heldGenre;

  @override
  void initState() {
    super.initState();
    // One ask per mount: `open` keeps what a rebuilt page would re-ask.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoBrowseProvider.notifier).open(_genre));
    });
  }

  /// The shelf's conditions live in a panel over the posters, as the app's
  /// other filtered lists do: the page keeps its room for the grid, and the
  /// grid thins as each condition arrives.
  Future<void> _openFilters(List<HongguoFilterRow> rows) => showAppPanel<void>(
    context: context,
    builder: (context) => _FindFilterPanel(genre: _genre, rows: rows),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final browse = ref.watch(browseSettingsProvider);
    final feed = ref.watch(hongguoBrowseProvider.select((feeds) => feeds[_genre.name]));
    final watchedById = _hongguoWatchedById(ref.watch(hongguoLibraryProvider.select((library) => library.history)));
    final state =
        feed ??
        (
          items: const <HongguoSeries>[],
          cursor: null,
          loading: true,
          hasMore: true,
          error: null,
          selection: const <String, String>{},
          groups: const <HongguoFilterRow>[],
          read: false,
        );
    final controller = ref.read(hongguoBrowseProvider.notifier);
    if (_heldGenre != _genre) {
      _heldGenre = _genre;
      _held = const <HongguoFilterRow>[];
    }
    if (state.groups.isNotEmpty) _held = state.groups;
    final groups = _held;
    // The conditions in force, each with the row it narrows and the name
    // its chip wears.
    final picked = <({HongguoFilterRow row, String name})>[
      for (final row in groups)
        if (state.selection[row.type] case final id?)
          for (final option in row.items)
            if (option.id == id) (row: row, name: option.name),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _viewHead(context, title: t.hongguo.navFind),
        // A renewal that failed behind rows still showing says so here; a
        // shelf that never answered is the grid's own failure pane below
        // (the rank bar's same gate).
        if (state.error != null && state.items.isNotEmpty) const _ServiceHint(),
        Padding(
          padding: EdgeInsets.fromLTRB(_hongguoPageInset(context), DsSpace.s4, _hongguoPageInset(context), DsSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              // The shelf bar, the live module's measure: the genres scroll
              // in one row and the conditions open beside them. A shelf the
              // page has not read yet is opened on the pick — the chips it
              // replaced left a new shelf an empty pane.
              Builder(
                builder: (context) {
                  final narrow = PageLayoutScope.isNarrow(context);
                  final tabs = DsTabs<HongguoGenre>(
                    value: _genre,
                    onChanged: (genre) {
                      if (genre == _genre) return;
                      setState(() => _genre = genre);
                      unawaited(controller.open(genre));
                    },
                    style: _kShelfTabsStyle,
                    tabs: [for (final genre in HongguoGenre.values) DsTab(value: genre, label: Text(genre.label(t)))],
                  );
                  final openFilters = groups.isEmpty ? null : () => unawaited(_openFilters(groups));
                  final filter = DsButton(
                    size: DsSize.sm,
                    variant: DsButtonVariant.secondary,
                    leading: const DsIcon(DsIcons.listFilter, size: 14),
                    onPressed: openFilters,
                    child: Text(t.hongguo.filter),
                  );
                  // The official find page's quick entries beside the
                  // conditions: the boards, the newest arrivals and the
                  // reservations are the station's own views, reached by
                  // naming them in the shell; search rides the root
                  // navigator.
                  void pickStation(NavigationItem item) => ref.read(selectedNavItemProvider.notifier).select(item);
                  final rankEntry = DsButton(
                    size: DsSize.sm,
                    variant: DsButtonVariant.secondary,
                    leading: const DsIcon(DsIcons.trophy, size: 14),
                    onPressed: () => pickStation(NavigationItem.hongguoRank),
                    child: Text(t.hongguo.navRank),
                  );
                  final latestEntry = DsButton(
                    size: DsSize.sm,
                    variant: DsButtonVariant.secondary,
                    leading: const DsIcon(DsIcons.sparkles, size: 14),
                    onPressed: () => pickStation(NavigationItem.hongguoLatest),
                    child: Text(t.hongguo.navLatest),
                  );
                  final reserveEntry = DsButton(
                    size: DsSize.sm,
                    variant: DsButtonVariant.secondary,
                    leading: const DsIcon(DsIcons.calendarClock, size: 14),
                    onPressed: () => pickStation(NavigationItem.hongguoReservations),
                    child: Text(t.hongguo.navReservations),
                  );
                  final searchEntry = DsButton(
                    size: DsSize.sm,
                    variant: DsButtonVariant.secondary,
                    leading: const DsIcon(DsIcons.search, size: 14),
                    onPressed: () => unawaited(context.push(RouteNames.hongguoSearch)),
                    child: Text(t.hongguo.navSearch),
                  );
                  final entries = [filter, rankEntry, latestEntry, reserveEntry, searchEntry];
                  // The shelf bar is the narrow page's one line: the
                  // conditions and the station's entries ride the shell's
                  // head, as the live feeds'.
                  final toolbar = Row(
                    spacing: DsSpace.s8,
                    children: [
                      Expanded(child: tabs),
                      if (!narrow) ...entries,
                    ],
                  );
                  if (!narrow) return toolbar;
                  return PageHeadActionsScope(owner: NavigationItem.hongguoFind, actions: entries, child: toolbar);
                },
              ),
              // The conditions in force, each a chip switched off from the
              // page, and the one control that drops them all: a line of
              // names ellipsized past its first few on a phone, and could
              // only be undone inside the panel. The rows wrap, so every
              // condition stays readable.
              if (picked.isEmpty)
                Text(
                  t.hongguo.filterNone,
                  style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
                )
              else
                Wrap(
                  spacing: DsSpace.s8,
                  runSpacing: DsSpace.s8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final (:row, :name) in picked)
                      DsChip(
                        label: Text('${hongguoDimensionLabel(row.type) ?? row.type} · $name'),
                        selected: true,
                        onChanged: (_) => unawaited(controller.select(_genre, row.type, null)),
                      ),
                    DsButton(
                      size: DsSize.sm,
                      variant: DsButtonVariant.ghost,
                      leading: const DsIcon(DsIcons.x, size: 14),
                      onPressed: () => unawaited(controller.clear(_genre)),
                      child: Text(t.hongguo.filterReset),
                    ),
                  ],
                ),
            ],
          ),
        ),
        Expanded(
          // The wall measures itself as a poster wall: the room feed's card
          // width would make one 0.62 tile the height of the pane it is drawn
          // in. The gutter the grid keeps is the window's, so the count of
          // posters is worked out of the width they are actually given.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final content = constraints.maxWidth - feedGutter(context).horizontal;
              // The toolbar's word narrows each display page after the
              // source's blocks are paged, so an empty filtered page can
              // still advance to the next source block.
              final filter = ref.watch(inlineFilterProvider(NavigationItem.hongguoFind));
              final grid = PagedCardGrid<HongguoSeries>(
                // The grid's own key, the home feed's rule: the wrapper key
                // alone never restores the pager's page. Per genre, the rank
                // board's rule: a genre switch lands in its own bucket
                // instead of inheriting the last genre's deep page.
                // The toolbar's word is part of the slot (the vod feed's
                // slot rule): it re-slices every display page in place.
                key: PageStorageKey('hongguo-find-${_genre.name}-${filter ?? ''}'),
                itemFilter: (series) => inlineFilterKeeps(filter, [series.title]),
                items: state.items,
                layout: ref.watch(browseLayoutProvider),
                cardExtent: hongguoPosterExtentForWidth(
                  content,
                  spacing: browse.crossSpacing,
                  pinned: browse.gridColumns,
                ),
                crossSpacing: browse.crossSpacing,
                mainSpacing: browse.mainSpacing,
                aspectRatio: kHongguoSeriesTileAspect,
                infoExtent: kHongguoSeriesCardInfoExtent,
                listMainAxisExtent: hongguoSeriesRowExtentOf(context),
                itemBuilder: (context, series) => HongguoCardMenu(
                  series: series,
                  onOpen: () => _open(context, series),
                  child: HongguoSeriesCard(
                    preview: true,
                    series: series,
                    favoritable: true,
                    watched: watchedById[series.seriesId],
                    onOpen: () => _open(context, series),
                  ),
                ),
                listItemBuilder: (context, series) => HongguoCardMenu(
                  series: series,
                  onOpen: () => _open(context, series),
                  child: HongguoSeriesRow(
                    series: series,
                    watched: watchedById[series.seriesId],
                    onOpen: () => _open(context, series),
                  ),
                ),
                isLoading: state.loading,
                hasMore: state.hasMore,
                onLoadMore: () => controller.loadMore(_genre),
                error: state.error,
                onRetry: () => controller.retry(_genre),
                onRefresh: () => controller.retry(_genre),
                refreshError: state.error,
                emptyIcon: HongguoView.find.icon,
                emptyTitle: t.common.empty,
                emptyDescription: t.hongguo.noResultsDescription,
              );
              if (filter == null) return grid;
              return Column(
                children: [
                  InlineFilterBar(
                    word: filter,
                    onClear: () => ref.read(inlineFilterProvider(NavigationItem.hongguoFind).notifier).clear(),
                  ),
                  Expanded(child: grid),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The find page's conditions, in a panel over the posters: each choice goes
/// straight to the shelf's feed, so the grid behind thins as the viewer picks.
final class _FindFilterPanel extends ConsumerWidget {
  const _FindFilterPanel({required this.genre, required this.rows});

  /// The shelf whose selector panel the rows come from.
  final HongguoGenre genre;

  /// The conditions to offer: the page's own reading of them, so a panel
  /// opened while a reload is in flight is not an empty pane.
  final List<HongguoFilterRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final feed = ref.watch(hongguoBrowseProvider.select((feeds) => feeds[genre.name]));
    final controller = ref.read(hongguoBrowseProvider.notifier);
    final selection = feed?.selection ?? const <String, String>{};
    return AppPanel(
      title: Text(t.hongguo.filterPanelTitle),
      footer: Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: selection.isEmpty ? null : () => unawaited(controller.clear(genre)),
              child: Text(t.hongguo.filterReset),
            ),
          ),
          Expanded(
            child: DsButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.hongguo.filterDone)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          for (final row in rows)
            HongguoFilterRowView(
              row: row,
              selection: selection,
              onSelect: (id) => unawaited(controller.select(genre, row.type, id)),
            ),
        ],
      ),
    );
  }
}

/// 新剧: the newest arrivals, the browse wall with the time sort pinned —
/// the audience and the time window are the shelf's own two conditions,
/// named in the server's rows.
final class _LatestView extends ConsumerStatefulWidget {
  const _LatestView();

  @override
  ConsumerState<_LatestView> createState() => _LatestViewState();
}

final class _LatestViewState extends ConsumerState<_LatestView> {
  HongguoGenre _genre = HongguoGenre.shortPlay;

  /// The rows this shelf last answered with, the find view's held rule: a
  /// panel opened while a reload is in flight is not an empty pane.
  List<HongguoFilterRow> _held = const <HongguoFilterRow>[];

  /// Which shelf [`_held`] belongs to; a switch drops it, since the new
  /// shelf's conditions are not this one's.
  HongguoGenre? _heldGenre;

  @override
  void initState() {
    super.initState();
    // One ask per mount: `open` keeps what a rebuilt page would re-ask.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoLatestProvider.notifier).open(_genre));
    });
  }

  /// The shelf's two conditions, in a panel over the posters: each pick
  /// goes straight to the feed, so the grid behind thins as the viewer
  /// picks.
  Future<void> _openConditions(List<HongguoFilterRow> rows) => showAppPanel<void>(
    context: context,
    builder: (context) => _LatestConditionPanel(genre: _genre, rows: rows),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final browse = ref.watch(browseSettingsProvider);
    final feed = ref.watch(hongguoLatestProvider.select((feeds) => feeds[_genre.name]));
    final watchedById = _hongguoWatchedById(ref.watch(hongguoLibraryProvider.select((library) => library.history)));
    final state =
        feed ??
        (
          items: const <HongguoSeries>[],
          cursor: null,
          loading: true,
          hasMore: true,
          error: null,
          selection: const <String, String>{},
          groups: const <HongguoFilterRow>[],
          read: false,
        );
    final controller = ref.read(hongguoLatestProvider.notifier);
    if (_heldGenre != _genre) {
      _heldGenre = _genre;
      _held = const <HongguoFilterRow>[];
    }
    if (state.groups.isNotEmpty) _held = state.groups;
    // The shelf's two pinned dimensions, in toolbar order — the audience
    // and the time window; the selector's other rows are the find shelf's
    // business, not this view's.
    final conditions = [for (final row in _held) if (row.type == 'gender' || row.type == 'online_time') row];
    String? pickedNameOf(HongguoFilterRow row) {
      final id = state.selection[row.type];
      if (id == null) return null;
      for (final option in row.items) {
        if (option.id == id) return option.name;
      }
      return null;
    }

    // No conditions line under the bar: each condition's own chip above
    // already names its pick.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _viewHead(context, title: t.hongguo.navLatest),
        // A renewal that failed behind rows still showing says so here; a
        // shelf that never answered is the grid's own failure pane below
        // (the find view's same gate).
        if (state.error != null && state.items.isNotEmpty) const _ServiceHint(),
        Padding(
          padding: EdgeInsets.fromLTRB(_hongguoPageInset(context), DsSpace.s4, _hongguoPageInset(context), DsSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              // The shelf bar, the find view's measure: the genres scroll
              // in one row and the two conditions sit beside them, the
              // picked one named on its chip.
              Builder(
                builder: (context) {
                  final narrow = PageLayoutScope.isNarrow(context);
                  final tabs = DsTabs<HongguoGenre>(
                    value: _genre,
                    onChanged: (genre) {
                      if (genre == _genre) return;
                      setState(() => _genre = genre);
                      unawaited(controller.open(genre));
                    },
                    style: _kShelfTabsStyle,
                    tabs: [for (final genre in HongguoGenre.values) DsTab(value: genre, label: Text(genre.label(t)))],
                  );
                  final chips = [
                    for (final row in conditions)
                      DsButton(
                        size: DsSize.sm,
                        variant: DsButtonVariant.secondary,
                        leading: const DsIcon(DsIcons.listFilter, size: 14),
                        onPressed: () => unawaited(_openConditions(conditions)),
                        child: Text(() {
                          final dim = hongguoDimensionLabel(row.type) ?? row.type;
                          final picked = pickedNameOf(row);
                          return picked == null ? dim : '$dim · $picked';
                        }()),
                      ),
                  ];
                  // The shelf bar is the narrow page's one line: the
                  // conditions ride the shell's head, as the find view's.
                  final toolbar = Row(
                    spacing: DsSpace.s8,
                    children: [Expanded(child: tabs), if (!narrow) ...chips],
                  );
                  if (!narrow) return toolbar;
                  return PageHeadActionsScope(owner: NavigationItem.hongguoLatest, actions: chips, child: toolbar);
                },
              ),
            ],
          ),
        ),
        Expanded(
          // The wall measures itself as a poster wall, the find view's
          // rule: the gutter the grid keeps is the window's, so the count
          // of posters is worked out of the width they are actually given.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final content = constraints.maxWidth - feedGutter(context).horizontal;
              final filter = ref.watch(inlineFilterProvider(NavigationItem.hongguoLatest));
              final grid = PagedCardGrid<HongguoSeries>(
                // The grid's own key, the find wall's rule: per genre and
                // per toolbar word, a switch lands in its own bucket.
                key: PageStorageKey('hongguo-latest-${_genre.name}-${filter ?? ''}'),
                itemFilter: (series) => inlineFilterKeeps(filter, [series.title]),
                items: state.items,
                layout: ref.watch(browseLayoutProvider),
                cardExtent: hongguoPosterExtentForWidth(content, spacing: browse.crossSpacing, pinned: browse.gridColumns),
                crossSpacing: browse.crossSpacing,
                mainSpacing: browse.mainSpacing,
                aspectRatio: kHongguoSeriesTileAspect,
                infoExtent: kHongguoSeriesCardInfoExtent,
                listMainAxisExtent: hongguoSeriesRowExtentOf(context),
                itemBuilder: (context, series) => HongguoCardMenu(
                  series: series,
                  onOpen: () => _open(context, series),
                  child: HongguoSeriesCard(
                    preview: true,
                    series: series,
                    favoritable: true,
                    watched: watchedById[series.seriesId],
                    onOpen: () => _open(context, series),
                  ),
                ),
                listItemBuilder: (context, series) => HongguoCardMenu(
                  series: series,
                  onOpen: () => _open(context, series),
                  child: HongguoSeriesRow(
                    series: series,
                    watched: watchedById[series.seriesId],
                    onOpen: () => _open(context, series),
                  ),
                ),
                isLoading: state.loading,
                hasMore: state.hasMore,
                onLoadMore: () => controller.loadMore(_genre),
                error: state.error,
                onRetry: () => controller.retry(_genre),
                onRefresh: () => controller.retry(_genre),
                refreshError: state.error,
                emptyIcon: HongguoView.latest.icon,
                emptyTitle: t.common.empty,
                emptyDescription: t.hongguo.noResultsDescription,
              );
              if (filter == null) return grid;
              return Column(
                children: [
                  InlineFilterBar(
                    word: filter,
                    onClear: () => ref.read(inlineFilterProvider(NavigationItem.hongguoLatest).notifier).clear(),
                  ),
                  Expanded(child: grid),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The newest-arrivals shelf's two conditions, in a panel over the posters:
/// the audience and the time window, named in the server's rows.
final class _LatestConditionPanel extends ConsumerWidget {
  const _LatestConditionPanel({required this.genre, required this.rows});

  /// The shelf whose conditions the panel pins.
  final HongguoGenre genre;

  /// The rows to offer: the page's own reading of them, so a panel opened
  /// while a reload is in flight is not an empty pane.
  final List<HongguoFilterRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final feed = ref.watch(hongguoLatestProvider.select((feeds) => feeds[genre.name]));
    final controller = ref.read(hongguoLatestProvider.notifier);
    final selection = feed?.selection ?? const <String, String>{};
    return AppPanel(
      title: Text(t.hongguo.filterPanelTitle),
      footer: Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: selection.isEmpty ? null : () => unawaited(controller.clear(genre)),
              child: Text(t.hongguo.filterReset),
            ),
          ),
          Expanded(child: DsButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.hongguo.filterDone))),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          for (final row in rows)
            HongguoFilterRowView(
              row: row,
              selection: selection,
              onSelect: (id) => unawaited(controller.select(genre, row.type, id)),
            ),
        ],
      ),
    );
  }
}

/// The boards: one whole board at a time, filtered by the topics its own
/// rows carry — the rows keep the place the board gave them.
final class _RankView extends ConsumerStatefulWidget {
  const _RankView();

  @override
  ConsumerState<_RankView> createState() => _RankViewState();
}

final class _RankViewState extends ConsumerState<_RankView> {
  HongguoWebsiteBoard _board = HongguoWebsiteBoard.all;
  String _topic = '';

  /// The board wall's own scroll position: the head verb's reload replaces
  /// the ranking in front of the viewer, and the scroll goes with it.
  final ScrollController _wall = ScrollController();

  @override
  void dispose() {
    _wall.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // A board is read once per mount; a stale snapshot renews itself inside
    // `open`, and a refusal waits for the refresh button.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoRankProvider.notifier).open(_board));
    });
  }

  /// The board's topics, in a panel over the rows: the board carries fifty of
  /// them at a time and a pick goes straight to the list behind.
  Future<void> _openTopics(HongguoWebsiteBoard board, List<HongguoRankTopic> topics) => showAppPanel<void>(
    context: context,
    builder: (context) =>
        _RankFilterPanel(topics: topics, topic: _topic, onSelect: (topic) => setState(() => _topic = topic ?? '')),
  );

  /// The head verb's reload: a re-read board is a new ranking, so the scroll
  /// goes with it — a viewer parked at place 80 must not find different
  /// titles under them. A refused ask keeps the old rows and moves nothing
  /// (the vod pgc head verb's own wait-and-jump; the grid's pull keeps the
  /// plain precedent that only acts from the top).
  Future<void> _readAgain() async {
    await ref.read(hongguoRankProvider.notifier).refresh(_board);
    if (!mounted) return;
    final after = ref.read(hongguoRankProvider)[_board.name];
    if (after == null || after.error != null) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !_wall.hasClients) return;
    _wall.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final browse = ref.watch(browseSettingsProvider);
    final controller = ref.read(hongguoRankProvider.notifier);
    final feed = ref.watch(hongguoRankProvider.select((boards) => boards[_board.name]));
    // The open lands in a post frame; until it does the board shows the
    // skeleton, not a flash of an empty pane.
    final held = feed ?? (items: const <HongguoSeries>[], readAt: 0, loading: true, renewing: false, error: null);
    final topics = controller.topicsOf(_board);
    final rows = controller.rowsOf(_board, _topic);
    // The rows keep the place the board gave them; a list row's fallback
    // place is a lookup into this one pass, not a scan of the board per row.
    final placeOf = {for (var i = 0; i < rows.length; i++) rows[i].seriesId: i + 1};
    // Where this device left each title, so a hundred-place board reads as
    // 「which of these have I not opened」. One pass over the shelf's history
    // rather than a linear lookup per row.
    final watchedById = _hongguoWatchedById(ref.watch(hongguoLibraryProvider.select((library) => library.history)));
    // The one condition this board keeps, and how many of its hundred rows
    // it leaves — the view's own fact, named beside the view in the head.
    // The snapshot's own freshness, the wall clock it was read at: the
    // official board carries its update stamp in the head.
    final stamp = held.readAt > 0 ? t.hongguo.rankUpdated(time: _rankClock(held.readAt)) : null;
    final rankDescription = [
      ?stamp,
      if (_topic.isEmpty) t.hongguo.rankTopicAll else _topic,
      t.hongguo.rankSeriesCount(count: rows.length),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _viewHead(context, title: t.hongguo.navRank, description: rankDescription),
        // A renewal that failed behind rows still showing says so here; a
        // board that never answered is the grid's own failure pane below.
        if (held.error != null && held.items.isNotEmpty) const _ServiceHint(),
        Padding(
          padding: EdgeInsets.fromLTRB(_hongguoPageInset(context), DsSpace.s4, _hongguoPageInset(context), DsSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              // The boards' bar, the live module's measure; a board the page
              // has not read yet is opened on the pick, as the shelf bars do.
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Builder(
                  builder: (context) {
                    final narrow = PageLayoutScope.isNarrow(context);
                    final tabs = DsTabs<HongguoWebsiteBoard>(
                      value: _board,
                      onChanged: (board) {
                        if (board == _board) return;
                        setState(() {
                          _board = board;
                          _topic = '';
                        });
                        unawaited(controller.open(board));
                      },
                      style: _kShelfTabsStyle,
                      tabs: [
                        for (final board in HongguoWebsiteBoard.values)
                          DsTab(value: board, label: Text(_boardLabel(t, board))),
                      ],
                    );
                    final openTopicsEntry = topics.isEmpty ? null : () => unawaited(_openTopics(_board, topics));
                    final reading = held.loading || held.renewing;
                    void readAgain() => unawaited(_readAgain());
                    final filter = DsButton(
                      size: DsSize.sm,
                      variant: DsButtonVariant.secondary,
                      leading: const DsIcon(DsIcons.listFilter, size: 14),
                      onPressed: openTopicsEntry,
                      child: Text(t.hongguo.filter),
                    );
                    final refresh = DsButton(
                      size: DsSize.sm,
                      variant: DsButtonVariant.secondary,
                      leading: const DsIcon(DsIcons.refreshCw, size: 14),
                      onPressed: reading ? null : readAgain,
                      child: Text(reading ? t.hongguo.rankReading : t.hongguo.refresh),
                    );
                    // A narrow page keeps the boards' bar alone; the reload
                    // and the topic ride the shell's head, as the live feeds'.
                    final toolbar = Row(
                      spacing: DsSpace.s8,
                      children: [
                        Expanded(child: tabs),
                        if (!narrow) ...[filter, refresh],
                      ],
                    );
                    if (!narrow) return toolbar;
                    return PageHeadActionsScope(
                      owner: NavigationItem.hongguoRank,
                      actions: [refresh, filter],
                      child: toolbar,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          // The wall measures itself as a poster wall, the find page's rule:
          // the gutter the grid keeps is the window's, so the count of posters
          // is worked out of the width they are actually given. In the list
          // layout the board reads as the station app's own ranking — a row
          // per title with its place, tags, blurb and heat — and a wide
          // window lays those rows out in several columns, as the reference's
          // board does.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final content = constraints.maxWidth - feedGutter(context).horizontal;
              // The toolbar's word narrows the loaded board in place: the
              // board is a whole-list snapshot with no load-more, so the
              // pager works on the filtered list directly.
              final filter = ref.watch(inlineFilterProvider(NavigationItem.hongguoRank));
              final shown = [
                for (final series in rows)
                  if (inlineFilterKeeps(filter, [series.title])) series,
              ];
              final grid = PagedCardGrid<HongguoSeries>(
                // The grid's own key, per board and topic: a board switch
                // lands in its own bucket instead of inheriting the last
                // board's deep page.
                // The toolbar's word is part of the slot (the vod feed's
                // slot rule): the word thins the board in place, and a deep
                // offset under one word is not a position under the next.
                key: PageStorageKey('hongguo-rank-${_board.name}-$_topic-${filter ?? ''}'),
                scrollController: _wall,
                items: shown,
                layout: ref.watch(browseLayoutProvider),
                cardExtent: hongguoPosterExtentForWidth(
                  content,
                  spacing: browse.crossSpacing,
                  pinned: browse.gridColumns,
                ),
                crossSpacing: browse.crossSpacing,
                mainSpacing: browse.mainSpacing,
                aspectRatio: kHongguoSeriesTileAspect,
                infoExtent: kHongguoSeriesCardInfoExtent,
                // The board's rows carry the marks line; the base measure
                // wraps a full badge row into the overflow (the room list's
                // tags height, same reason).
                listMainAxisExtent: hongguoRankRowExtentOf(context),
                itemBuilder: (context, series) => HongguoCardMenu(
                  series: series,
                  onOpen: () => _open(context, series),
                  child: HongguoSeriesCard(
                    preview: true,
                    series: series,
                    favoritable: true,
                    watched: watchedById[series.seriesId],
                    onOpen: () => _open(context, series),
                  ),
                ),
                listItemBuilder: (context, series) => HongguoCardMenu(
                  series: series,
                  onOpen: () => _open(context, series),
                  child: HongguoRankRow(
                    series: series,
                    position: placeOf[series.seriesId] ?? 1,
                    watched: watchedById[series.seriesId],
                    onOpen: () => _open(context, series),
                  ),
                ),
                // A board is read whole: the pager only slices what is in
                // hand, and nothing pages behind it.
                hasMore: false,
                isLoading: held.loading,
                onLoadMore: () async {},
                error: held.items.isEmpty ? held.error : null,
                onRetry: () => unawaited(controller.refresh(_board)),
                onRefresh: () => controller.refresh(_board),
                refreshError: held.error,
                emptyIcon: HongguoView.rank.icon,
                emptyTitle: t.common.empty,
                emptyDescription: _topic.isEmpty ? t.hongguo.noResultsDescription : t.hongguo.rankEmptyTopic,
              );
              if (filter == null) return grid;
              return Column(
                children: [
                  InlineFilterBar(
                    word: filter,
                    onClear: () => ref.read(inlineFilterProvider(NavigationItem.hongguoRank).notifier).clear(),
                  ),
                  Expanded(child: grid),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The board's topics, in the panel the board's own filter row opens: one
/// dimension, so its single choice goes straight to the board behind the
/// panel and the rows keep the place the board gave them.
final class _RankFilterPanel extends StatefulWidget {
  const _RankFilterPanel({required this.topics, required this.topic, required this.onSelect});

  /// The topics the whole board carries, most frequent first.
  final List<HongguoRankTopic> topics;

  /// The topic the board is thinned to; empty for the board whole.
  final String topic;

  /// Carries the chosen topic, or null for the board whole.
  final ValueChanged<String?> onSelect;

  @override
  State<_RankFilterPanel> createState() => _RankFilterPanelState();
}

/// Holds the selection locally: the sheet is a StatelessWidget otherwise,
/// and a just-tapped chip plus the reset button would both keep answering
/// the value captured at open — the chip never lit, the reset stayed dead.
final class _RankFilterPanelState extends State<_RankFilterPanel> {
  late String _topic = widget.topic;

  @override
  void didUpdateWidget(_RankFilterPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.topic != widget.topic) _topic = widget.topic;
  }

  void _pick(String? topic) {
    setState(() => _topic = topic ?? '');
    widget.onSelect(topic);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return AppPanel(
      title: Text(t.hongguo.rankFilterTitle),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          Text(
            '${t.hongguo.rankSource} · ${t.hongguo.rankKeepsPlaces}',
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          ),
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: DsButton(
                  variant: DsButtonVariant.secondary,
                  onPressed: _topic.isEmpty ? null : () => _pick(null),
                  child: Text(t.hongguo.filterReset),
                ),
              ),
              Expanded(
                child: DsButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.hongguo.filterDone)),
              ),
            ],
          ),
        ],
      ),
      child: HongguoFilterRowView(
        row: HongguoFilterRow(
          type: 'topic',
          rowName: t.hongguo.rankFilterTitle,
          items: [
            for (final entry in widget.topics)
              HongguoFilterOption(id: entry.topic, name: '${entry.topic} · ${entry.count}'),
          ],
        ),
        selection: _topic.isEmpty ? const <String, String>{} : <String, String>{'topic': _topic},
        onSelect: _pick,
      ),
    );
  }
}

/// The favorites: 本机 always there, 账户 behind the sign-in.
final class _FavoritesView extends ConsumerStatefulWidget {
  const _FavoritesView();

  @override
  ConsumerState<_FavoritesView> createState() => _FavoritesViewState();
}

final class _FavoritesViewState extends ConsumerState<_FavoritesView> {
  bool _account = false;

  /// The local shelf's batch mode; the account shelf's rows answer to the
  /// station, so they never join it.
  bool _managing = false;
  final Set<String> _selected = {};

  void _leaveManaging() => setState(() {
    _managing = false;
    _selected.clear();
  });

  void _toggleManaging() {
    if (_managing) {
      _leaveManaging();
      return;
    }
    setState(() => _managing = true);
  }

  /// Deletes the ticked series off the local shelf after their confirmation.
  Future<void> _removeSelected() async {
    final t = context.t;
    if (_selected.isEmpty) return;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.common.deleteSelected(count: _selected.length),
      description: t.hongguo.favoritesRemoveDesc,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    ref.read(hongguoLibraryProvider.notifier).removeFavorites(_selected);
    showDsToast(context: context, title: t.hongguo.favoriteToggleOff);
    _leaveManaging();
  }

  /// The batch foot under the local shelf, the hongguo history page's own.
  Widget _manageBar() {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final inset = _hongguoPageInset(context);
    return Container(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8 + MediaQuery.paddingOf(context).bottom),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth < LiveWindow.toolbar || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
          final count = Text(
            // The count alone names the state; the button beside it repeats
            // the verb (the history bar's two-key shape).
            t.hongguo.favoritesSelectedCount(count: _selected.length),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          );
          final delete = DsButton(
            variant: DsButtonVariant.dangerSoft,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.trash2, size: 14),
            onPressed: _selected.isEmpty ? null : () => unawaited(_removeSelected()),
            child: Text(t.common.deleteSelected(count: _selected.length)),
          );
          final done = DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: _leaveManaging,
            child: Text(t.common.manageDone),
          );
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s8,
              children: [
                count,
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: DsSpace.s8,
                  runSpacing: DsSpace.s8,
                  children: [delete, done],
                ),
              ],
            );
          }
          return Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(child: count),
              delete,
              done,
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final browse = ref.watch(browseSettingsProvider);
    final library = ref.watch(hongguoLibraryProvider);
    final account = ref.watch(hongguoAccountProvider);
    final shelf = ref.watch(hongguoAccountFavoritesProvider);
    // Signing in from the gate swaps the pane for the shelf without a tab
    // round-trip, so the shelf's first look has to ask here — the same ask
    // the tab switch makes; an unread empty shelf would read as the cloud's
    // answer rather than a shelf nobody has asked yet.
    ref.listen(hongguoAccountProvider, (previous, next) {
      if (previous == null || previous.signedIn || !next.signedIn) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final shelf = ref.read(hongguoAccountFavoritesProvider);
        if (shelf.loading || shelf.read) return;
        unawaited(ref.read(hongguoAccountFavoritesProvider.notifier).refresh());
      });
    });
    // Where this device stands on each title the shelf holds, one pass per
    // build — the local tab's cards read it, the account tab's do not.
    final watchedById = _hongguoWatchedById(library.history);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _viewHead(context, title: t.hongguo.navFavorites),
        Padding(
          padding: EdgeInsets.fromLTRB(_hongguoPageInset(context), DsSpace.s4, _hongguoPageInset(context), DsSpace.s8),
          child: Builder(
            builder: (context) {
              final narrow = PageLayoutScope.isNarrow(context);
              final tabs = DsTabs<bool>(
                value: _account,
                onChanged: (account) {
                  setState(() {
                    _account = account;
                    _managing = false;
                    _selected.clear();
                  });
                  // The shelf's first look asks; a read that answered empty
                  // does not ask again on every visit back.
                  if (account && ref.read(hongguoAccountProvider).signedIn && !shelf.read && !shelf.loading) {
                    unawaited(ref.read(hongguoAccountFavoritesProvider.notifier).refresh());
                  }
                },
                style: _kShelfTabsStyle,
                tabs: [
                  DsTab<bool>(value: false, label: Text(t.hongguo.localTab)),
                  DsTab<bool>(value: true, label: Text(t.hongguo.accountTab)),
                ],
              );
              final check = DsButton(
                size: DsSize.sm,
                variant: DsButtonVariant.secondary,
                leading: const DsIcon(DsIcons.refreshCw, size: 14),
                onPressed: library.favorites.isEmpty || library.checking || _managing
                    ? null
                    : () => unawaited(ref.read(hongguoLibraryProvider.notifier).checkUpdates(force: true)),
                child: Text(t.hongguo.favoriteCheck),
              );
              final manage = DsButton(
                size: DsSize.sm,
                variant: _managing ? DsButtonVariant.primary : DsButtonVariant.secondary,
                leading: const DsIcon(DsIcons.listChecks, size: 14),
                onPressed: library.favorites.isEmpty && !_managing ? null : _toggleManaging,
                child: Text(_managing ? t.common.manageDone : t.common.manage),
              );
              // The local shelf's one reading of itself; the account tab has
              // nothing to say until its read answers.
              final status = _account ? null : _favoritesStatus(t, library);
              // The cloud shelf's re-sync, the reservations shelf's same
              // verb: a read that answered once must not be the last word —
              // the grid's pull answers the same ask, but a wide window has
              // no pull to reach.
              final refresh = DsButton(
                size: DsSize.sm,
                variant: DsButtonVariant.secondary,
                leading: const DsIcon(DsIcons.refreshCw, size: 14),
                onPressed: shelf.loading
                    ? null
                    : () => unawaited(ref.read(hongguoAccountFavoritesProvider.notifier).refresh()),
                child: Text(t.hongguo.refresh),
              );
              // The shelf's verbs ride the shell's head on a narrow page,
              // the live module's phone rule; beside the bar on a wide one.
              final headActions = PageHeadActionsScope(
                owner: NavigationItem.hongguoFavorites,
                actions: [if (!_managing) check, manage, if (_account && account.signedIn) refresh],
                active: narrow && (!_account || account.signedIn),
                child: const SizedBox.shrink(),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s8,
                children: [
                  if (narrow && (!_account || account.signedIn)) headActions,
                  // 本机/账户, the shelf bar's own measure: the status and the
                  // verb share the bar's line on a wide window.
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Row(
                      spacing: DsSpace.s8,
                      children: [
                        Expanded(child: tabs),
                        if (!_account && !narrow) ...[
                          Flexible(
                            child: Text(
                              status!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.textMuted),
                            ),
                          ),
                          if (!_managing) check,
                          manage,
                        ],
                        if (_account && account.signedIn && !narrow) refresh,
                      ],
                    ),
                  ),
                  // A narrow window keeps the reading under the bar — the one
                  // line the shell's head cannot carry for it.
                  if (!_account && narrow)
                    Text(
                      status!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                ],
              );
            },
          ),
        ),
        Expanded(
          child: Column(
            children: [
              Expanded(
                child: switch (true) {
                  _ when _account && !account.signedIn => _SignInGate(message: t.hongguo.favoritesAccountOff),
                  _ => LayoutBuilder(
                    builder: (context, constraints) {
                      final content = constraints.maxWidth - feedGutter(context).horizontal;
                      final local = !_account;
                      final rows = local
                          ? [
                              for (final series in library.favorites)
                                series.copyWith(hot: hongguoFavoriteLine(t, library, series)),
                            ]
                          : [for (final favorite in shelf.items) favorite.series];
                      // The toolbar's word narrows the loaded shelf in place.
                      final filter = ref.watch(inlineFilterProvider(NavigationItem.hongguoFavorites));
                      final shown = [
                        for (final series in rows)
                          if (inlineFilterKeeps(filter, [series.title])) series,
                      ];
                      final grid = PagedCardGrid<HongguoSeries>(
                        // The grid's own key, per shelf: the local wall and
                        // the account shelf keep their pages apart. The
                        // toolbar's word is part of the slot (the vod feed's
                        // slot rule): it thins the shelf in place.
                        key: PageStorageKey(
                          local
                              ? 'hongguo-favorites-local-${filter ?? ''}'
                              : 'hongguo-favorites-account-${filter ?? ''}',
                        ),
                        items: shown,
                        // The tick lives on the row's end, so the batch mode draws
                        // the list cut whatever the viewer's wall says.
                        layout: _managing && local ? CardLayout.list : ref.watch(browseLayoutProvider),
                        cardExtent: hongguoPosterExtentForWidth(
                          content,
                          spacing: browse.crossSpacing,
                          pinned: browse.gridColumns,
                        ),
                        crossSpacing: browse.crossSpacing,
                        mainSpacing: browse.mainSpacing,
                        aspectRatio: kHongguoSeriesTileAspect,
                        infoExtent: kHongguoSeriesCardInfoExtent,
                        listMainAxisExtent: hongguoSeriesRowExtentOf(context),
                        itemBuilder: (context, series) => HongguoCardMenu(
                          series: series,
                          onOpen: _managing && local ? null : () => _open(context, series),
                          child: HongguoSeriesCard(
                            preview: true,
                            series: series,
                            // The local shelf's card keeps its corner heart; an
                            // account row's kept state is the account's, and its
                            // row's end — not a local heart — is how it leaves.
                            favoritable: local && !_managing,
                            watched: local ? watchedById[series.seriesId] : null,
                            onOpen: _managing && local ? null : () => _open(context, series),
                          ),
                        ),
                        listItemBuilder: (context, series) => HongguoCardMenu(
                          series: series,
                          onOpen: _managing && local ? null : () => _open(context, series),
                          child: local
                              ? HongguoSeriesRow(
                                  series: series,
                                  watched: watchedById[series.seriesId],
                                  onOpen: _managing ? null : () => _open(context, series),
                                  // That line already reads 「共 80 集（+3）」; the
                                  // count is said by it, not again in front of it.
                                  withEpisodeCount: false,
                                  trailing: _managing
                                      ? DsCheckbox(
                                          value: _selected.contains(series.seriesId),
                                          semanticLabel: series.title,
                                          onChanged: (value) => setState(() {
                                            if (value ?? false) {
                                              _selected.add(series.seriesId);
                                            } else {
                                              _selected.remove(series.seriesId);
                                            }
                                          }),
                                        )
                                      : _IconAction(
                                          icon: DsIcons.heartOff,
                                          semanticLabel: t.hongguo.unfavorite,
                                          onPressed: () {
                                            // The verb answers what the row
                                            // became; the toast follows it
                                            // instead of assuming removal.
                                            final added = ref
                                                .read(hongguoLibraryProvider.notifier)
                                                .toggleFavorite(series);
                                            showDsToast(
                                              context: context,
                                              title: added ? t.hongguo.favoriteToggleOn : t.hongguo.favoriteToggleOff,
                                            );
                                          },
                                        ),
                                )
                              : HongguoSeriesRow(
                                  series: series,
                                  onOpen: () => _open(context, series),
                                  trailing: _IconAction(
                                    icon: DsIcons.heartOff,
                                    semanticLabel: t.hongguo.cloudFavoriteOff,
                                    // The verb answers whether the cloud took
                                    // the write; the toast follows it instead
                                    // of assuming removal (the series head's
                                    // same verb, both ways).
                                    onPressed: () => unawaited(() async {
                                      final ok = await ref
                                          .read(hongguoAccountFavoritesProvider.notifier)
                                          .setFavorite(series, add: false);
                                      if (!context.mounted) return;
                                      showDsToast(
                                        context: context,
                                        title: ok ? t.hongguo.cloudFavoriteOff : t.hongguo.cloudFavoriteSaveFailed,
                                      );
                                    }()),
                                  ),
                                ),
                        ),
                        // Both shelves are whole in hand: the pager slices what is
                        // there, nothing asks for a next block behind it.
                        hasMore: false,
                        isLoading: !local && shelf.loading,
                        onLoadMore: () async {},
                        error: local ? null : shelf.error,
                        onRetry: local
                            ? null
                            : () => unawaited(ref.read(hongguoAccountFavoritesProvider.notifier).refresh()),
                        onRefresh: local ? null : () => ref.read(hongguoAccountFavoritesProvider.notifier).refresh(),
                        refreshError: local ? null : shelf.error,
                        emptyIcon: HongguoView.favorites.icon,
                        // An active toolbar word that zeroes the wall speaks
                        // for the filter, not the shelf — the shelf may hold
                        // rows the word is hiding (rank's topic branch does
                        // the same split).
                        emptyTitle: filter != null
                            ? t.common.empty
                            : (local ? t.hongguo.favoritesLocalEmpty : t.hongguo.favoritesAccountEmpty),
                        emptyDescription: filter != null ? t.hongguo.noResultsDescription : null,
                      );
                      if (filter == null) return grid;
                      return Column(
                        children: [
                          InlineFilterBar(
                            word: filter,
                            onClear: () =>
                                ref.read(inlineFilterProvider(NavigationItem.hongguoFavorites).notifier).clear(),
                          ),
                          Expanded(child: grid),
                        ],
                      );
                    },
                  ),
                },
              ),
              if (_managing && !_account) _manageBar(),
            ],
          ),
        ),
      ],
    );
  }
}

/// The watch history: 本机 rows carry the resume stripe, 账户 rows the
/// platform's own words.
final class _HistoryView extends ConsumerStatefulWidget {
  const _HistoryView();

  @override
  ConsumerState<_HistoryView> createState() => _HistoryViewState();
}

final class _HistoryViewState extends ConsumerState<_HistoryView> {
  /// The room the head's one line asks for before the filter chips can share
  /// it: tabs, three chips and two verbs at their smallest. Below it the chips
  /// drop under the bar as a second compact row — the tabs and the verbs keep
  /// the 44px line to the window's 300px floor.
  static const double _kHistoryHeadChipsFloor = 640;

  bool _account = false;

  /// The local shelf's own filter: everything, what the viewer finished, and
  /// what is still running — the station's 全部 / 已看完 / 未看完 row.
  int _watched = 0;

  /// Whether the rows show checkboxes for a batch removal, and which rows
  /// are ticked — the reference's 管理本机记录.
  bool _managing = false;
  final Set<String> _selected = {};

  /// Empties this device's watch history after a confirmation; the reference
  ///'s 清空历史 asks before it forgets.
  Future<void> _clearHistory(Translations t) async {
    final confirmed = await showAppConfirm(
      context: context,
      title: t.hongguo.historyClear,
      description: t.hongguo.historyClearDesc,
      confirmLabel: t.common.confirm,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    ref.read(hongguoLibraryProvider.notifier).clearHistory();
    _leaveManaging();
    showDsToast(context: context, title: t.hongguo.historyCleared);
  }

  /// Forgets every ticked row after a confirmation, then leaves the mode.
  Future<void> _removeSelected(Translations t) async {
    if (_selected.isEmpty) return;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.hongguo.historyManageDelete,
      description: t.hongguo.historyRemoveDesc,
      confirmLabel: t.common.confirm,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    ref.read(hongguoLibraryProvider.notifier).removeHistoryRows(_selected);
    _leaveManaging();
    // The one-row delete and the clear-all both answer with a toast; the
    // batch delete staying silent would read as a click that did nothing.
    showDsToast(context: context, title: t.hongguo.historyRemove);
  }

  /// Forgets one row of this device's history, after the same ask the
  /// clear-all and the batch delete make; the shelf's own words say so.
  Future<void> _removeRow(HongguoWatchProgress row) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.hongguo.historyRemove,
      description: t.hongguo.historyRemoveDesc,
      confirmLabel: t.common.confirm,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    ref.read(hongguoLibraryProvider.notifier).removeHistory(row.seriesId);
    showDsToast(context: context, title: t.hongguo.historyRemove);
  }

  void _leaveManaging() => setState(() {
    _managing = false;
    _selected.clear();
  });

  /// Applies the watched filter; a batch left holding rows the filter now
  /// hides would delete what the viewer cannot see — the tab switch's same
  /// rule, so the ticks go with the filter.
  void _setWatched(int value) => setState(() {
    _watched = value;
    _selected.clear();
  });

  /// The row's own snapshot of the series, enough to render and open it.
  HongguoSeries _rowSeries(HongguoWatchProgress row) =>
      HongguoSeries(seriesId: row.seriesId, title: row.title, cover: row.cover, episodeCount: row.episodeCount);

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final browse = ref.watch(browseSettingsProvider);
    final library = ref.watch(hongguoLibraryProvider);
    final account = ref.watch(hongguoAccountProvider);
    final cloud = ref.watch(hongguoAccountHistoryProvider);
    // Signing in from the gate swaps the pane for the shelf without a tab
    // round-trip, so the shelf's first look has to ask here — the same ask
    // the tab switch makes.
    ref.listen(hongguoAccountProvider, (previous, next) {
      if (previous == null || previous.signedIn || !next.signedIn) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final cloud = ref.read(hongguoAccountHistoryProvider);
        if (cloud.loading || cloud.read) return;
        unawaited(ref.read(hongguoAccountHistoryProvider.notifier).refresh());
      });
    });
    final rows = [
      for (final row in library.history)
        if (_watched == 0 || (_watched == 1) == row.completed) row,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _viewHead(context, title: t.hongguo.navHistory),
        Padding(
          padding: EdgeInsets.fromLTRB(_hongguoPageInset(context), DsSpace.s4, _hongguoPageInset(context), DsSpace.s8),
          child: Builder(
            builder: (context) {
              final narrow = PageLayoutScope.isNarrow(context);
              // The shelf's verbs: 管理/清空, and a lone 完成 while the mode
              // runs — the batch's own destructive verb lives on the bar at
              // the pane's bottom. The account tab trades them for the cloud
              // shelf's re-sync, the reservations shelf's same verb: the
              // list body has no pull to reach, so the bar is the one way
              // back to the cloud after a read has answered.
              final refresh = DsButton(
                size: DsSize.sm,
                variant: DsButtonVariant.secondary,
                leading: const DsIcon(DsIcons.refreshCw, size: 14),
                onPressed: cloud.loading
                    ? null
                    : () => unawaited(ref.read(hongguoAccountHistoryProvider.notifier).refresh()),
                child: Text(t.hongguo.refresh),
              );
              final actions = <Widget>[
                if (!_account && library.history.isNotEmpty) ...[
                  if (_managing)
                    DsButton(
                      size: DsSize.sm,
                      variant: DsButtonVariant.ghost,
                      onPressed: _leaveManaging,
                      child: Text(t.hongguo.historyManageDone),
                    )
                  else ...[
                    DsButton(
                      size: DsSize.sm,
                      variant: DsButtonVariant.ghost,
                      leading: const DsIcon(DsIcons.listChecks, size: 14),
                      onPressed: () => setState(() => _managing = true),
                      child: Text(t.hongguo.historyManage),
                    ),
                    DsButton(
                      size: DsSize.sm,
                      variant: DsButtonVariant.ghost,
                      leading: const DsIcon(DsIcons.trash2, size: 14),
                      onPressed: () => unawaited(_clearHistory(t)),
                      child: Text(t.hongguo.historyClear),
                    ),
                  ],
                ],
                if (_account && account.signedIn) refresh,
              ];
              // The chips stay content (they thin the list); the shelf's verbs
              // ride the shell's head on a narrow page.
              final tabs = PageHeadActionsScope(
                owner: NavigationItem.hongguoHistory,
                actions: actions,
                active: narrow && (!_account || account.signedIn),
                child: DsTabs<bool>(
                  value: _account,
                  onChanged: (account) {
                    setState(() {
                      _account = account;
                      // The other tab's mode is not this one's; a batch left
                      // behind would tick rows the viewer cannot see.
                      _managing = false;
                      _selected.clear();
                    });
                    // A read that answered empty does not ask again on every
                    // visit back — the favorites tab's same gate, via the
                    // shelf's own read flag.
                    if (account && ref.read(hongguoAccountProvider).signedIn && !cloud.read && !cloud.loading) {
                      unawaited(ref.read(hongguoAccountHistoryProvider.notifier).refresh());
                    }
                  },
                  style: _kShelfTabsStyle,
                  tabs: [
                    DsTab<bool>(value: false, label: Text(t.hongguo.localTab)),
                    DsTab<bool>(value: true, label: Text(t.hongguo.accountTab)),
                  ],
                ),
              );
              return LayoutBuilder(
                builder: (context, constraints) {
                  // Scaled-up chip words widen the group past the floor's
                  // guess; past the same 1.5x mark the favorites manage bar
                  // uses, they take their own wrapped row.
                  final chipsOnLine =
                      constraints.maxWidth >= _kHistoryHeadChipsFloor &&
                      AdaptiveLayoutScope.textScalerOf(context).scale(14) <= 21;
                  final chips = [
                    DsChip(label: Text(t.hongguo.filterAll), selected: _watched == 0, onChanged: (_) => _setWatched(0)),
                    DsChip(
                      label: Text(t.hongguo.historyFilterWatched),
                      selected: _watched == 1,
                      onChanged: (_) => _setWatched(1),
                    ),
                    DsChip(
                      label: Text(t.hongguo.historyFilterUnwatched),
                      selected: _watched == 2,
                      onChanged: (_) => _setWatched(2),
                    ),
                  ];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DsSpace.s8,
                    children: [
                      // The shelf bar, the live module's measure: tabs, the
                      // filter chips and the verbs on one 44px line where the
                      // window can hold them.
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Row(
                          spacing: DsSpace.s8,
                          children: [
                            Expanded(child: tabs),
                            if (!_account && chipsOnLine) ...chips,
                            if (!narrow) ...actions,
                          ],
                        ),
                      ),
                      // The chips' second row, where the line cannot hold
                      // them; the bar keeps the tabs and the verbs.
                      if (!_account && !chipsOnLine) Wrap(spacing: DsSpace.s8, runSpacing: DsSpace.s8, children: chips),
                    ],
                  );
                },
              );
            },
          ),
        ),
        Expanded(
          child: switch (true) {
            _ when _account && !account.signedIn => _SignInGate(message: t.hongguo.historyAccountOff),
            _ when _account => _SeriesList(
              rows: [
                for (final row in cloud.items)
                  row.series.copyWith(hot: row.durationMs > 0 ? '${t.hongguo.resumeAt} ${_clock(row.positionMs)}' : ''),
              ],
              loading: cloud.loading,
              error: cloud.error,
              emptyText: t.hongguo.historyAccountEmpty,
              // build() is idle — invalidate resets the shelf without
              // asking again; refresh() is the verb the two sibling
              // shelves retry through.
              onRetry: () => unawaited(ref.read(hongguoAccountHistoryProvider.notifier).refresh()),
            ),
            _ => LayoutBuilder(
              builder: (context, constraints) {
                final content = constraints.maxWidth - feedGutter(context).horizontal;
                // The toolbar's word narrows the loaded shelf in place.
                final filter = ref.watch(inlineFilterProvider(NavigationItem.hongguoHistory));
                final shown = [
                  for (final row in rows)
                    if (inlineFilterKeeps(filter, [row.title])) row,
                ];
                final grid = PagedCardGrid<HongguoWatchProgress>(
                  // The grid's own key, per shelf: local and cloud history
                  // keep their pages apart. The toolbar's word is part of the
                  // slot (the vod feed's slot rule): it thins the shelf in
                  // place, as the `_watched` cut already is.
                  key: PageStorageKey(
                    _account
                        ? 'hongguo-history-account-${filter ?? ''}'
                        : 'hongguo-history-local-$_watched-${filter ?? ''}',
                  ),
                  items: shown,
                  // The tick lives on the row's end, so the batch mode draws the
                  // list cut whatever the viewer's wall says — the favorites
                  // shelf's rule; the grid card has nowhere to put the tick and
                  // a managing wall would have nothing to tick.
                  layout: _managing ? CardLayout.list : ref.watch(browseLayoutProvider),
                  cardExtent: hongguoPosterExtentForWidth(
                    content,
                    spacing: browse.crossSpacing,
                    pinned: browse.gridColumns,
                  ),
                  crossSpacing: browse.crossSpacing,
                  mainSpacing: browse.mainSpacing,
                  aspectRatio: kHongguoSeriesTileAspect,
                  infoExtent: kHongguoSeriesCardInfoExtent,
                  listMainAxisExtent: hongguoSeriesRowExtentOf(context),
                  itemBuilder: (context, row) {
                    final series = _rowSeries(row);
                    return HongguoCardMenu(
                      series: series,
                      onOpen: _managing ? null : () => _open(context, series),
                      items: [
                        if (!_managing)
                          DsMenuItem(
                            leading: const DsIcon(DsIcons.trash2),
                            label: Text(t.hongguo.historyRemove),
                            destructive: true,
                            onPressed: () => _removeRow(row),
                          ),
                      ],
                      child: HongguoSeriesCard(
                        preview: true,
                        series: series,
                        watched: row,
                        onOpen: _managing ? null : () => _open(context, series),
                      ),
                    );
                  },
                  listItemBuilder: (context, row) {
                    final series = _rowSeries(row);
                    return HongguoCardMenu(
                      series: series,
                      onOpen: _managing ? null : () => _open(context, series),
                      items: [
                        if (!_managing)
                          DsMenuItem(
                            leading: const DsIcon(DsIcons.trash2),
                            label: Text(t.hongguo.historyRemove),
                            destructive: true,
                            onPressed: () => _removeRow(row),
                          ),
                      ],
                      child: HongguoSeriesRow(
                        series: series,
                        onOpen: _managing ? null : () => _open(context, series),
                        // The shelf's own row says where this device stands,
                        // in the words every other face of the title uses,
                        // and the page adds only the clock playback stood on.
                        watched: row,
                        note: row.completed ? null : _clock(row.positionMs),
                        // The stripe draws inside the row card's bottom edge,
                        // not as a detached bar under it.
                        progress: row.completed ? 1.0 : row.fraction,
                        trailing: _managing
                            ? DsCheckbox(
                                value: _selected.contains(row.seriesId),
                                semanticLabel: row.title,
                                onChanged: (_) => setState(() {
                                  if (!_selected.remove(row.seriesId)) _selected.add(row.seriesId);
                                }),
                              )
                            : _IconAction(
                                icon: DsIcons.trash2,
                                semanticLabel: t.hongguo.historyRemove,
                                onPressed: () => _removeRow(row),
                              ),
                      ),
                    );
                  },
                  // The history is whole in hand: the pager slices, nothing
                  // asks for a next block behind it.
                  hasMore: false,
                  isLoading: false,
                  onLoadMore: () async {},
                  emptyIcon: HongguoView.history.icon,
                  // The watched chip or the toolbar's word hiding every row
                  // speaks for the filter, not for the shelf itself.
                  emptyTitle: filter != null || _watched != 0 ? t.common.empty : t.hongguo.historyLocalEmpty,
                  emptyDescription: filter != null || _watched != 0 ? t.hongguo.noResultsDescription : null,
                );
                if (filter == null) return grid;
                return Column(
                  children: [
                    InlineFilterBar(
                      word: filter,
                      onClear: () => ref.read(inlineFilterProvider(NavigationItem.hongguoHistory).notifier).clear(),
                    ),
                    Expanded(child: grid),
                  ],
                );
              },
            ),
          },
        ),
        // The batch's own verbs, on the bar at the pane's bottom while the
        // mode runs — the recorder library's shape: what is ticked, the
        // destructive bulk verb, and the way out of the mode.
        if (_managing && !_account)
          Container(
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(top: BorderSide(color: colors.border)),
            ),
            padding: EdgeInsets.fromLTRB(
              _hongguoPageInset(context),
              DsSpace.s8,
              _hongguoPageInset(context),
              DsSpace.s8 + MediaQuery.paddingOf(context).bottom,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact =
                    constraints.maxWidth < LiveWindow.toolbar ||
                    AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
                final count = Text(
                  t.hongguo.historySelectedCount(count: _selected.length),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.small.copyWith(color: colors.textMuted),
                );
                final delete = DsButton(
                  variant: DsButtonVariant.dangerSoft,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.trash2, size: 14),
                  onPressed: _selected.isEmpty ? null : () => unawaited(_removeSelected(t)),
                  child: Text(t.hongguo.historyManageDeleteCount(count: _selected.length)),
                );
                final done = DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: _leaveManaging,
                  child: Text(t.hongguo.historyManageDone),
                );
                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DsSpace.s8,
                    children: [
                      count,
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: DsSpace.s8,
                        runSpacing: DsSpace.s8,
                        children: [delete, done],
                      ),
                    ],
                  );
                }
                return Row(
                  spacing: DsSpace.s8,
                  children: [
                    Expanded(child: count),
                    delete,
                    done,
                  ],
                );
              },
            ),
          ),
      ],
    );
  }
}

/// The account's reservations, premiered and waiting, behind the sign-in.
final class _ReservationsView extends ConsumerStatefulWidget {
  const _ReservationsView();

  @override
  ConsumerState<_ReservationsView> createState() => _ReservationsViewState();
}

final class _ReservationsViewState extends ConsumerState<_ReservationsView> {
  bool _online = true;

  /// The shelf wall's own scroll position: the head verb's reload replaces
  /// the rows in front of the viewer, and the scroll goes with it.
  final ScrollController _wall = ScrollController();

  @override
  void initState() {
    super.initState();
    // The account's reservations are asked once per visit: an empty shelf
    // fills itself rather than wait for a walk through the profile first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _readIfNeeded();
    });
  }

  @override
  void dispose() {
    _wall.dispose();
    super.dispose();
  }

  /// Reads the account's reservations when no read has answered and none is
  /// running; the provider keeps what a rebuilt page would re-ask, and a
  /// read that answered empty does not ask again (the shelves' read flag).
  void _readIfNeeded() {
    if (!ref.read(hongguoAccountProvider).signedIn) return;
    final state = ref.read(hongguoReservationsProvider);
    if (state.loading || state.read) return;
    unawaited(ref.read(hongguoReservationsProvider.notifier).refresh());
  }

  /// The head verb's reload: a re-read shelf is a new listing — premieres
  /// roll between the two halves and watched titles drop out — so the
  /// scroll goes with it, and a viewer parked deep must not find different
  /// titles under them. A refused ask keeps the old rows and moves nothing
  /// (the rank board's own wait-and-jump; the grid's pull keeps the plain
  /// precedent that only acts from the top).
  Future<void> _readAgain() async {
    await ref.read(hongguoReservationsProvider.notifier).refresh();
    if (!mounted) return;
    if (ref.read(hongguoReservationsProvider).error != null) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !_wall.hasClients) return;
    _wall.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final browse = ref.watch(browseSettingsProvider);
    final account = ref.watch(hongguoAccountProvider);
    final state = ref.watch(hongguoReservationsProvider);
    // Signing in from the gate swaps the pane for the shelves without a tab
    // round-trip, so the shelves' first look has to ask here — the same ask
    // `_readIfNeeded` makes on the visit and the tab switch.
    ref.listen(hongguoAccountProvider, (previous, next) {
      if (previous == null || previous.signedIn || !next.signedIn) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _readIfNeeded();
      });
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The two halves' counts are the view's own fact: said once beside
        // the view's name, not repeated in the tab row under it.
        _viewHead(
          context,
          title: t.hongguo.navReservations,
          description:
              '${t.hongguo.reservationsOnlineCount(count: state.online.length)} · '
              '${t.hongguo.reservationsUpcomingCount(count: state.upcoming.length)}',
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(_hongguoPageInset(context), DsSpace.s4, _hongguoPageInset(context), DsSpace.s8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Builder(
              builder: (context) {
                final narrow = PageLayoutScope.isNarrow(context);
                final tabs = DsTabs<bool>(
                  value: _online,
                  onChanged: (online) {
                    setState(() => _online = online);
                    _readIfNeeded();
                  },
                  style: _kShelfTabsStyle,
                  tabs: [
                    DsTab<bool>(value: true, label: Text(t.hongguo.reservationsOnline)),
                    DsTab<bool>(value: false, label: Text(t.hongguo.reservationsUpcoming)),
                  ],
                );
                final refresh = DsButton(
                  size: DsSize.sm,
                  variant: DsButtonVariant.secondary,
                  leading: const DsIcon(DsIcons.refreshCw, size: 14),
                  onPressed: state.loading ? null : () => unawaited(_readAgain()),
                  child: Text(t.hongguo.refresh),
                );
                // A narrow page keeps the bar alone; the reload rides the
                // shell's head, as the other shelves' verbs do.
                final toolbar = Row(
                  spacing: DsSpace.s8,
                  children: [
                    Expanded(child: tabs),
                    if (!narrow) refresh,
                  ],
                );
                if (!narrow) return toolbar;
                return PageHeadActionsScope(
                  owner: NavigationItem.hongguoReservations,
                  actions: [refresh],
                  child: toolbar,
                );
              },
            ),
          ),
        ),
        Expanded(
          child: !account.signedIn
              ? _SignInGate(message: t.hongguo.reservationsOff)
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final content = constraints.maxWidth - feedGutter(context).horizontal;
                    final rows = [
                      for (final row in _online ? state.online : state.upcoming)
                        // A waiting title speaks with its premiere date, as the
                        // station app prints it under the name.
                        row.series.copyWith(hot: row.series.hot.isNotEmpty ? row.series.hot : row.series.premiere),
                    ];
                    return PagedCardGrid<HongguoSeries>(
                      // The grid's own key, per tab: the online and waiting
                      // shelves keep their pages apart.
                      key: PageStorageKey(_online ? 'hongguo-reservations-online' : 'hongguo-reservations-upcoming'),
                      scrollController: _wall,
                      items: rows,
                      layout: ref.watch(browseLayoutProvider),
                      cardExtent: hongguoPosterExtentForWidth(
                        content,
                        spacing: browse.crossSpacing,
                        pinned: browse.gridColumns,
                      ),
                      crossSpacing: browse.crossSpacing,
                      mainSpacing: browse.mainSpacing,
                      aspectRatio: kHongguoSeriesTileAspect,
                      infoExtent: kHongguoSeriesCardInfoExtent,
                      listMainAxisExtent: hongguoSeriesRowExtentOf(context),
                      // The listing's own semantics: a title the station has
                      // not published yet — whose id is the reservation's —
                      // is a card that says itself and opens nowhere.
                      itemBuilder: (context, series) => HongguoCardMenu(
                        series: series,
                        onOpen: hongguoSeriesOpenable(series) ? () => _open(context, series) : null,
                        child: HongguoSeriesCard(
                          preview: true,
                          series: series,
                          onOpen: hongguoSeriesOpenable(series) ? () => _open(context, series) : null,
                        ),
                      ),
                      listItemBuilder: (context, series) => HongguoCardMenu(
                        series: series,
                        onOpen: hongguoSeriesOpenable(series) ? () => _open(context, series) : null,
                        child: HongguoSeriesRow(
                          series: series,
                          onOpen: hongguoSeriesOpenable(series) ? () => _open(context, series) : null,
                        ),
                      ),
                      // Both halves are whole in hand once read.
                      hasMore: false,
                      isLoading: state.loading,
                      onLoadMore: () async {},
                      error: state.error,
                      onRetry: () => ref.read(hongguoReservationsProvider.notifier).refresh(),
                      onRefresh: () => ref.read(hongguoReservationsProvider.notifier).refresh(),
                      refreshError: state.error,
                      emptyIcon: HongguoView.reservations.icon,
                      emptyTitle: _online ? t.hongguo.reservationsOnlineEmpty : t.hongguo.reservationsUpcomingEmpty,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// The account itself: the QR sign-in when signed out, the profile and the
/// levers when signed in.
final class _AccountView extends ConsumerStatefulWidget {
  const _AccountView({required this.onGo});

  /// Moves the module's page to one of the viewer's shelves.
  final void Function(HongguoView view) onGo;

  @override
  ConsumerState<_AccountView> createState() => _AccountViewState();
}

final class _AccountViewState extends ConsumerState<_AccountView> {
  /// Whether the sign-in sheet shows the phone form rather than the QR code.
  bool _phone = false;

  @override
  void initState() {
    super.initState();
    // The profile is asked once per visit: a refused read keeps its words on
    // screen until the viewer asks again. The QR's own ask and poll loop live
    // on the shared card (this gate's code and the shelves' expanded card are
    // one widget), and the phone form settles through its own asks — no
    // view-level poll left to collide with the QR code's status loop.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final held = ref.read(hongguoAccountProvider);
      if (held.credentials != null && held.profile == null && !held.loading && held.error == null) {
        unawaited(ref.read(hongguoAccountProvider.notifier).refreshProfile());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _viewHead(context, title: context.t.hongguo.navAccount),
        Expanded(child: _body(context)),
      ],
    );
  }

  Widget _body(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final account = ref.watch(hongguoAccountProvider);
    if (account.signedIn) {
      final favorites = ref.watch(hongguoAccountFavoritesProvider);
      final cloud = ref.watch(hongguoAccountHistoryProvider);
      final reservations = ref.watch(hongguoReservationsProvider);
      final library = ref.watch(hongguoLibraryProvider);
      final profile = account.profile;
      return SingleChildScrollView(
        // The signed-in column owns its slot: the signed-out gate below swaps
        // into the same view-level bucket on a login flip, and one bucket for
        // two faces reads one face's depth into the other (the search head's
        // one-path-one-slot rule).
        key: const PageStorageKey('hongguo-account-profile'),
        padding: EdgeInsets.fromLTRB(
          _hongguoPageInset(context),
          DsSpace.s4,
          _hongguoPageInset(context),
          DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s16,
          children: [
            DsCard(
              style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
              child: Row(
                spacing: DsSpace.s12,
                children: [
                  DsAvatar(
                    initials: profile == null || profile.nickname.isEmpty ? 'HG' : avatarInitials(profile.nickname),
                    size: DsSize.lg,
                    toneIndex: DsAvatar.toneFor(profile?.id ?? ''),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: DsSpace.s3,
                      children: [
                        Text(
                          profile == null
                              ? t.hongguo.accountSignedInAs
                              : profile.nickname.isEmpty
                              ? t.hongguo.anonymousUser
                              : profile.nickname,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.title.copyWith(color: colors.text),
                        ),
                        Text(
                          profile == null ? t.hongguo.accountReading : t.hongguo.accountIdValue(id: profile.id),
                          style: theme.typography.caption.copyWith(color: colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  if (profile != null)
                    DsButton(
                      size: DsSize.sm,
                      variant: DsButtonVariant.ghost,
                      leading: const DsIcon(DsIcons.copy, size: 14),
                      onPressed: () async {
                        try {
                          await Clipboard.setData(ClipboardData(text: profile.id));
                        } on Object {
                          if (context.mounted) {
                            showDsToast(context: context, title: t.common.copyFailed, status: DsStatus.danger);
                          }
                          return;
                        }
                        if (context.mounted) showDsToast(context: context, title: t.hongguo.copied);
                      },
                      child: Text(t.hongguo.copyAccountId),
                    ),
                ],
              ),
            ),
            // The app's own profile page leads with the viewer's shelves:
            // one tile each, holding the count and the way in. The tiles sit
            // at the card walls' gutter, not closer, so the page reads at the
            // same rhythm as the shelves it opens.
            Row(
              spacing: DsSpace.s16,
              children: [
                Expanded(
                  child: _LibraryTile(
                    icon: DsIcons.heart,
                    label: t.hongguo.navFavorites,
                    // The local count stands in only until the shelf's own
                    // read has answered; after it, an empty cloud shelf says
                    // zero — otherwise the tile contradicts the tab it opens.
                    count: !favorites.read && favorites.items.isEmpty
                        ? library.favorites.length
                        : favorites.items.length,
                    onPressed: () => widget.onGo(HongguoView.favorites),
                  ),
                ),
                Expanded(
                  child: _LibraryTile(
                    icon: DsIcons.history,
                    label: t.hongguo.navHistory,
                    count: !cloud.read && cloud.items.isEmpty ? library.history.length : cloud.items.length,
                    onPressed: () => widget.onGo(HongguoView.history),
                  ),
                ),
                Expanded(
                  child: _LibraryTile(
                    icon: DsIcons.calendarClock,
                    label: t.hongguo.navReservations,
                    count: reservations.online.length + reservations.upcoming.length,
                    onPressed: () => widget.onGo(HongguoView.reservations),
                  ),
                ),
              ],
            ),
            DsListSection(
              children: [
                DsListRow(
                  leading: const DsIcon(DsIcons.heart),
                  title: Text(t.hongguo.accountFavoritesRefresh),
                  description: Text(_readCount(t, favorites.items.length, favorites.loading, favorites.error)),
                  onPressed: favorites.loading
                      ? null
                      : () => unawaited(ref.read(hongguoAccountFavoritesProvider.notifier).refresh()),
                ),
                DsListRow(
                  leading: const DsIcon(DsIcons.history),
                  title: Text(t.hongguo.accountHistoryRefresh),
                  description: Text(_readCount(t, cloud.items.length, cloud.loading, cloud.error)),
                  onPressed: cloud.loading
                      ? null
                      : () => unawaited(ref.read(hongguoAccountHistoryProvider.notifier).refresh()),
                ),
                DsListRow(
                  leading: const DsIcon(DsIcons.calendarClock),
                  title: Text(t.hongguo.reservationsRefresh),
                  description: Text(
                    _readCount(
                      t,
                      reservations.online.length + reservations.upcoming.length,
                      reservations.loading,
                      reservations.error,
                    ),
                  ),
                  onPressed: reservations.loading
                      ? null
                      : () => unawaited(ref.read(hongguoReservationsProvider.notifier).refresh()),
                ),
                DsListRow(
                  leading: const DsIcon(DsIcons.logOut),
                  title: Text(t.hongguo.accountSignOut),
                  description: Text(t.hongguo.accountSignOutDesc),
                  onPressed: () => unawaited(() async {
                    final confirmed = await showAppConfirm(
                      context: context,
                      title: t.hongguo.accountSignOut,
                      description: t.hongguo.accountSignOutDesc,
                      confirmLabel: t.common.confirm,
                      cancelLabel: t.common.cancel,
                      destructive: true,
                    );
                    if (!confirmed || !mounted) return;
                    await ref.read(hongguoAccountProvider.notifier).signOut();
                  }()),
                ),
              ],
            ),
            if (account.error != null)
              Text(account.error!, style: theme.typography.caption.copyWith(color: colors.danger.text)),
          ],
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        // The signed-out gate sits on the page canvas like the signed-in
        // column does: the page's own gutter, not the screen's edge.
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: _hongguoPageInset(context)),
          child: SingleChildScrollView(
            // The gate's own slot: the signed-in column above swaps into the
            // same view-level bucket on a login flip (the search head's
            // one-path-one-slot rule).
            key: const PageStorageKey('hongguo-account-gate'),
            // A short window scrolls the gate to its own bottom edge; the
            // refresh row clears the system gestures the way the signed-in
            // column does.
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s12,
              children: [
                Text(t.hongguo.accountSignInTitle, style: theme.typography.title.copyWith(color: colors.text)),
                Text(
                  t.hongguo.accountSignInDesc,
                  textAlign: TextAlign.center,
                  style: theme.typography.body.copyWith(color: colors.textMuted),
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: DsSpace.s8,
                  children: [
                    DsChip(
                      label: Text(t.hongguo.accountQrToggle),
                      selected: !_phone,
                      // Coming back to the code: the card's own ask covers a
                      // session that never got one (or lost one) — it loads
                      // and polls on mount.
                      onChanged: (_) => setState(() => _phone = false),
                    ),
                    DsChip(
                      label: Text(t.hongguo.accountPhoneToggle),
                      selected: _phone,
                      onChanged: (_) => setState(() => _phone = true),
                    ),
                  ],
                ),
                if (_phone) const HongguoPhoneSignIn() else const _QrLoginCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The station's search: the field above the grid; the grid's end continues
/// the query by the cursor the last page carried.
final class _SearchView extends ConsumerStatefulWidget {
  const _SearchView({this.initialSearch});

  /// The query the route's `?q=` carried; null arrives from the menu.
  final String? initialSearch;

  @override
  ConsumerState<_SearchView> createState() => _SearchViewState();
}

final class _SearchViewState extends ConsumerState<_SearchView> {
  final TextEditingController _query = TextEditingController();

  /// The shelf the query is asked of: the app's own search answers one
  /// shelf at a time, so comics need asking as comics.
  HongguoGenre _genre = HongguoGenre.shortPlay;

  @override
  void initState() {
    super.initState();
    // A deep link's word outranks the last visit's: the field reads it and
    // the search answers it, as though typed here. The blank gate reads the
    // word the way didUpdateWidget does — a whitespace-only link is no word.
    if (widget.initialSearch case final word? when word.trim().isNotEmpty) {
      _query.value = TextEditingValue(
        text: word,
        selection: TextSelection.collapsed(offset: word.length),
      );
      unawaited(ref.read(hongguoSearchProvider.notifier).search(word, genre: _genre));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Re-entering the view shows the last search's results; the field then
      // names the words they answer to, instead of sitting empty under them.
      if (!mounted || _query.text.isNotEmpty) return;
      final query = ref.read(hongguoSearchProvider).query;
      if (query.isEmpty) return;
      _query.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    });
  }

  @override
  void didUpdateWidget(_SearchView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The page's state outlives this view, so a second deep link arrives
    // here as a widget update, not a fresh state: a word that is new runs
    // the same way a first one would have.
    if (oldWidget.initialSearch == widget.initialSearch) return;
    if (widget.initialSearch case final word? when word.trim().isNotEmpty) {
      _query.value = TextEditingValue(
        text: word,
        selection: TextSelection.collapsed(offset: word.length),
      );
      unawaited(ref.read(hongguoSearchProvider.notifier).search(word, genre: _genre));
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final browse = ref.watch(browseSettingsProvider);
    final state = ref.watch(hongguoSearchProvider);
    final controller = ref.read(hongguoSearchProvider.notifier);
    final watchedById = _hongguoWatchedById(ref.watch(hongguoLibraryProvider.select((library) => library.history)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _viewHead(context, title: t.hongguo.navSearch),
        // A search that failed behind hits still showing says so here; one
        // that never answered is the grid's own failure pane below (the rank
        // bar's same gate).
        if (state.error != null && state.items.isNotEmpty) const _ServiceHint(),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: SingleChildScrollView(
              // Own storage slot: the view's page-level key would otherwise
              // answer for both this scrollable and the results grid below —
              // one path, one bucket slot, last writer wins (the bilimusic
              // discover/search split's rule).
              key: const PageStorageKey('hongguo-search-head'),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  _hongguoPageInset(context),
                  DsSpace.s4,
                  _hongguoPageInset(context),
                  DsSpace.s8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s8,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: DsTabs<HongguoGenre>(
                        value: _genre,
                        onChanged: (genre) {
                          if (genre == _genre) return;
                          setState(() => _genre = genre);
                          if (state.query.isNotEmpty) unawaited(controller.search(state.query, genre: genre));
                        },
                        style: _kShelfTabsStyle,
                        tabs: [
                          for (final genre in HongguoGenre.values) DsTab(value: genre, label: Text(genre.label(t))),
                        ],
                      ),
                    ),
                    // The other stations' search field: submit asks, the
                    // magnifier names the box — a button beside it was one more
                    // place to look before the words went out.
                    // A TV build swaps in the remote-friendly field: the
                    // search field would eat the remote's arrows for caret
                    // moves (the vod search page's rule).
                    if (ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv)
                      TvInputField(
                        controller: _query,
                        placeholder: t.hongguo.searchHint,
                        onChanged: controller.suggest,
                        onSubmitted: (value) => unawaited(controller.search(value, genre: _genre)),
                      )
                    else
                      DsSearchField(
                        controller: _query,
                        placeholder: t.hongguo.searchHint,
                        semanticLabel: t.hongguo.searchHint,
                        onChanged: controller.suggest,
                        onSubmitted: (value) => unawaited(controller.search(value, genre: _genre)),
                      ),
                    // The two chip walls name themselves, or they read as one: the
                    // words the field is asking for, and the words this device
                    // searched before.
                    if (state.suggestions.isNotEmpty) ...[
                      Text(
                        t.hongguo.searchSuggestions,
                        style: DsTheme.of(context).typography.caption
                            .copyWith(color: DsTheme.colorsOf(context).textMuted),
                      ),
                      Wrap(
                        spacing: DsSpace.s8,
                        runSpacing: DsSpace.s8,
                        children: [
                          for (final word in state.suggestions)
                            DsChip(
                              label: Text(word),
                              selected: false,
                              onChanged: (_) {
                                _query.text = word;
                                // The shelf this view names, not the last ask's:
                                // the tab may have moved since.
                                unawaited(controller.search(word, genre: _genre));
                              },
                            ),
                        ],
                      ),
                    ]
                    // The ask behind the suggestions did not answer; the page says
                    // the suggestions are off and leaves the wire's own words out.
                    else if (state.suggestionError != null)
                      Text(
                        t.hongguo.suggestOff,
                        style: DsTheme.of(context).typography.caption
                            .copyWith(color: DsTheme.colorsOf(context).textMuted),
                      ),
                    if (state.query.isEmpty && state.history.isNotEmpty)
                      SearchHistoryWall(
                        title: t.hongguo.searchHistory,
                        clearLabel: t.hongguo.searchHistoryClear,
                        removeLabel: (word) => t.hongguo.searchHistoryRemove(word: word),
                        words: state.history,
                        onPick: (word) {
                          _query.text = word;
                          // The shelf this view names, not the last ask's:
                          // the tab may have moved since.
                          unawaited(controller.search(word, genre: _genre));
                        },
                        onRemove: controller.removeHistory,
                        onClear: controller.clearHistory,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Expanded(
          // The hits are the same posters as the find wall, at the same
          // measure: one query seen through two pages cannot be two grids.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final content = constraints.maxWidth - feedGutter(context).horizontal;
              return PagedCardGrid<HongguoSeries>(
                // The grid's own key, per query and category: a new question
                // or a category switch lands in a new bucket instead of
                // inheriting the last answer's depth, the vod search grid's
                // shape (the head bar above already takes its own slot).
                key: PageStorageKey('hongguo-search-${_genre.name}-${state.query}'),
                items: state.items,
                layout: ref.watch(browseLayoutProvider),
                cardExtent: hongguoPosterExtentForWidth(
                  content,
                  spacing: browse.crossSpacing,
                  pinned: browse.gridColumns,
                ),
                crossSpacing: browse.crossSpacing,
                mainSpacing: browse.mainSpacing,
                aspectRatio: kHongguoSeriesTileAspect,
                infoExtent: kHongguoSeriesCardInfoExtent,
                listMainAxisExtent: hongguoSeriesRowExtentOf(context),
                itemBuilder: (context, series) => HongguoCardMenu(
                  series: series,
                  onOpen: () => _open(context, series),
                  child: HongguoSeriesCard(
                    preview: true,
                    series: series,
                    favoritable: true,
                    watched: watchedById[series.seriesId],
                    onOpen: () => _open(context, series),
                  ),
                ),
                listItemBuilder: (context, series) => HongguoCardMenu(
                  series: series,
                  onOpen: () => _open(context, series),
                  child: HongguoSeriesRow(
                    series: series,
                    watched: watchedById[series.seriesId],
                    onOpen: () => _open(context, series),
                  ),
                ),
                isLoading: state.loading,
                hasMore: state.hasMore,
                onLoadMore: controller.loadMore,
                error: state.error,
                onRetry: controller.retry,
                onRefresh: controller.retry,
                refreshError: state.error,
                emptyIcon: HongguoView.search.icon,
                emptyTitle: state.query.isEmpty ? t.hongguo.searchIdleTitle : t.common.empty,
                emptyDescription: state.query.isEmpty
                    ? t.hongguo.searchIdleDescription
                    : t.hongguo.noResultsDescription,
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The account shelf's rows, one design the grid mode's rows already speak:
/// the platform's words under each name, its clock beside them, and an empty
/// pane that says which half never answered.
final class _SeriesList extends StatelessWidget {
  const _SeriesList({required this.rows, required this.loading, required this.error, this.emptyText, this.onRetry});

  final List<HongguoSeries> rows;
  final bool loading;
  final String? error;
  final String? emptyText;

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (error != null && rows.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.cloudOff),
          title: Text(t.hongguo.loadFailed),
          description: Text(error!),
          actions: [if (onRetry != null) DsButton(onPressed: onRetry, child: Text(t.common.retry))],
        ),
      );
    }
    if (loading && rows.isEmpty) {
      // The waiting face is the grid's own skeleton, the sibling views'
      // way — a bare spinner read as a hang.
      return const Center(child: SkeletonRows(rows: 6));
    }
    if (rows.isEmpty) {
      return Center(
        child: DsEmptyState(icon: const DsIcon(DsIcons.history), title: Text(emptyText ?? t.common.empty)),
      );
    }
    final list = ListView.separated(
      // The rows' own slot: the hosting view's bucket is shared with the
      // other faces this page swaps in, and one face's depth must not
      // surface on another (the search head's one-path-one-slot rule).
      key: const PageStorageKey('hongguo-history-list'),
      padding: EdgeInsets.fromLTRB(
        _hongguoPageInset(context),
        DsSpace.s4,
        _hongguoPageInset(context),
        DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: DsSpace.s8),
      itemBuilder: (context, index) {
        final series = rows[index];
        return HongguoCardMenu(
          series: series,
          onOpen: () => _open(context, series),
          child: HongguoSeriesRow(series: series, onOpen: () => _open(context, series)),
        );
      },
    );
    // A failed re-read keeps its rows: the failure still says so above them,
    // or the head refresh button would re-enable with no sign anything
    // failed (the rank wall's same hint behind held rows).
    if (error != null) {
      return Column(
        children: [
          const _ServiceHint(),
          Expanded(child: list),
        ],
      );
    }
    return list;
  }
}

/// The sign-in gate an account tab shows when no login is held; its action
/// expands the QR card in place, and a confirmed sign-in swaps the gate for
/// the shelf as the host rebuilds on its own account state.
final class _SignInGate extends ConsumerStatefulWidget {
  const _SignInGate({required this.message});

  final String message;

  @override
  ConsumerState<_SignInGate> createState() => _SignInGateState();
}

final class _SignInGateState extends ConsumerState<_SignInGate> {
  bool _showQr = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (_showQr) {
      // The expanded code card can scroll past the window's own bottom; the
      // last row clears the system gestures like the account gate does.
      return Center(
        child: SingleChildScrollView(
          // The same gutter the module's shelves answer (`_hongguoPageInset`):
          // the sign-in card sits on one page and the shelves on another, and
          // two left edges at the same window is the mismatch the helper
          // exists to prevent. Only the sides follow it; the top/bottom keep
          // the card's breathing room.
          padding: EdgeInsets.fromLTRB(
            _hongguoPageInset(context),
            DsSpace.s24,
            _hongguoPageInset(context),
            DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
          ),
          child: const _QrLoginCard(),
        ),
      );
    }
    return Center(
      child: DsEmptyState(
        icon: const DsIcon(DsIcons.circleUser),
        title: Text(t.hongguo.accountSignInTitle),
        description: Text(widget.message),
        actions: [
          DsButton(
            variant: DsButtonVariant.primary,
            onPressed: () => setState(() => _showQr = true),
            child: Text(t.hongguo.accountSignInTitle),
          ),
        ],
      ),
    );
  }
}

/// The QR card the account view and the gates share: the code, its status
/// line, and the poll that settles it.
final class _QrLoginCard extends ConsumerStatefulWidget {
  const _QrLoginCard();

  @override
  ConsumerState<_QrLoginCard> createState() => _QrLoginCardState();
}

final class _QrLoginCardState extends ConsumerState<_QrLoginCard> {
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(hongguoLoginSessionProvider).qr == null) {
        unawaited(ref.read(hongguoLoginSessionProvider.notifier).load());
      }
      _startPolling();
    });
  }

  /// Settling the poll — a confirmed sign-in or the code failing out — only
  /// stops the loop: `poll()` answers stop for both, so popping here would
  /// leave the page (or the app, the gate is inline, not a dialog) on a mere
  /// expired code. The card stays and names the failure; a fresh code from
  /// the refresh button brings the loop back.
  void _startPolling() {
    _poll ??= Timer.periodic(const Duration(seconds: 2), (timer) async {
      final done = await ref.read(hongguoLoginSessionProvider.notifier).poll();
      if (done && mounted) {
        timer.cancel();
        _poll = null;
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final session = ref.watch(hongguoLoginSessionProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        if (session.qr != null)
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(theme.radii.card),
              child: Image(
                image: MemoryImage(session.qr!.image),
                width: 240,
                height: 240,
                fit: BoxFit.contain,
                semanticLabel: t.hongguo.accountQrLabel,
                // The QR pane's own malformed-bytes line, same rule.
                errorBuilder: (context, _, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(DsSpace.s6),
                    child: Text(t.hongguo.qrDataMalformed, textAlign: TextAlign.center),
                  ),
                ),
              ),
            ),
          )
        else
          const DsSkeleton.block(width: 240, height: 240),
        if (session.error != null)
          Text(session.error!, style: theme.typography.caption.copyWith(color: colors.danger.text)),
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () {
            unawaited(ref.read(hongguoLoginSessionProvider.notifier).load());
            // A fresh code also needs its poll loop back: the last one
            // stopped when the old code settled, failed or was left behind.
            _startPolling();
          },
          child: Text(t.hongguo.accountQrRefresh),
        ),
      ],
    );
  }
}

/// One shelf's count on the account page: the glyph, how much it holds and
/// its name, the way into the shelf — the station app's own profile tiles.
final class _LibraryTile extends StatelessWidget {
  const _LibraryTile({required this.icon, required this.label, required this.count, required this.onPressed});

  final DsIconData icon;
  final String label;
  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return DsCard(
      onPressed: onPressed,
      semanticLabel: label,
      style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s12)),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          DsIcon(icon, size: theme.sizes.iconMd, color: colors.accentText),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s3,
              children: [
                Text('$count', style: theme.typography.numeric(theme.typography.title.copyWith(color: colors.text))),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A small icon action on a row's end.
final class _IconAction extends StatelessWidget {
  const _IconAction({required this.icon, required this.semanticLabel, this.onPressed});

  final DsIconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return DsTooltip(
      message: semanticLabel,
      excludeFromSemantics: true,
      child: DsPressable(
        semanticLabel: semanticLabel,
        onPressed: onPressed,
        builder: (context, states, _) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: DsBoxDecoration(
              color: lit ? DsTheme.colorsOf(context).hover : null,
              borderRadius: BorderRadius.circular(theme.radii.control(36)),
            ),
            child: DsIcon(icon, size: 18, color: DsTheme.colorsOf(context).textMuted),
          );
        },
      ),
    );
  }
}

String _boardLabel(Translations t, HongguoWebsiteBoard board) => switch (board) {
  HongguoWebsiteBoard.all => t.hongguo.boardAll,
  HongguoWebsiteBoard.real => t.hongguo.boardReal,
  HongguoWebsiteBoard.comic => t.hongguo.boardComic,
  HongguoWebsiteBoard.ai => t.hongguo.boardAi,
};

String _clock(int milliseconds) => hongguoDurationText(Duration(milliseconds: milliseconds));

/// What one account shelf says about itself: the read in flight, the count
/// it holds, or the reason it holds nothing.
String _readCount(Translations t, int count, bool loading, String? error) {
  if (loading) return t.hongguo.accountReading;
  if (count == 0) return error ?? t.hongguo.accountNotRead;
  return t.hongguo.accountReadCount(count: count);
}

/// What the local shelf says about its last walk over the favorites.
String _favoritesStatus(Translations t, HongguoLibraryState library) {
  if (library.checking) {
    return t.hongguo.favoriteChecking(done: library.checksDone, total: library.checksTotal);
  }
  if (library.favorites.isEmpty) return t.hongguo.favoriteNoFavorites;
  if (library.checksTotal > 0) {
    final walked = t.hongguo.favoriteChecked(done: library.checksDone, total: library.checksTotal);
    if (library.checkFailures == 0) return walked;
    final some = t.hongguo.favoriteCheckedSome(
      done: library.checksDone,
      total: library.checksTotal,
      failures: library.checkFailures,
    );
    return library.checkError == null ? some : '$some · ${library.checkError}';
  }
  final grown = library.updates.values.where((update) => update.added > 0).length;
  return grown == 0 ? t.hongguo.favoriteRecentCheck : t.hongguo.favoriteBadge(count: grown);
}

void _open(BuildContext context, HongguoSeries series) {
  if (series.seriesId.isEmpty) return;
  unawaited(context.push(RouteNames.hongguoSeries.replaceFirst(':seriesId', series.seriesId)));
}
