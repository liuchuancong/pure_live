import 'dart:async' show Timer, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;

import 'package:pure_live/app/app.dart' show RouteNames, browseLayoutProvider, browseSettingsProvider;
import 'package:pure_live/app/navigation/shell_navigation.dart' show openModuleLanding, popPageOrOpenModule;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart'
    show adaptiveDeviceProvider, platformRuntimeProvider;
import 'package:pure_live/features/settings/settings.dart' show SettingsSection, openSettingsSectionStandalone;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show ModuleRouteChrome;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/hongguo/account/hongguo_account_state.dart';
import 'package:pure_live/modules/hongguo/cards/hongguo_card_settings.dart'
    show HongguoCardElement, hongguoCardSettingsProvider;
import 'package:pure_live/modules/hongguo/feeds/hongguo_feeds.dart';
import 'package:pure_live/modules/hongguo/library/hongguo_library.dart';
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart';
import 'package:pure_live/modules/hongguo/official/hongguo_account.dart'
    show HongguoCloudFavorite, HongguoCloudProgress, HongguoCloudReservation;
import 'package:pure_live/modules/hongguo/official/hongguo_official.dart'
    show HongguoWebsiteBoard, hongguoDimensionLabel;
import 'package:pure_live/modules/hongguo/settings/hongguo_home_prefs.dart'
    show HongguoHomeForm, hongguoHomeFormProvider;
import 'package:pure_live/modules/hongguo/widgets/hongguo_card_menu.dart' show HongguoCardMenu, hongguoSeriesOpenable;
import 'package:pure_live/modules/hongguo/widgets/hongguo_drama_feed.dart' show HongguoDramaFeed;
import 'package:pure_live/modules/hongguo/widgets/hongguo_feed_chrome.dart' show HongguoFeedTab, HongguoFeedTabs;
import 'package:pure_live/modules/hongguo/widgets/hongguo_phone_sign_in.dart' show HongguoPhoneSignIn;
import 'package:pure_live/modules/hongguo/widgets/hongguo_reservation_preview.dart' show showHongguoReservationPreview;
import 'package:pure_live/modules/hongguo/widgets/hongguo_widgets.dart';
import 'package:pure_live/shared/grids/layout_toggle.dart' show LayoutToggle;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/motion/pl_motion.dart';
import 'package:pure_live/shared/player/overlay/player_more_container.dart'
    show PlayerMoreHues, PlayerMoreTile, PlayerMoreTiles;
import 'package:pure_live/shared/shared.dart'
    show
        AppModule,
        CardLayout,
        InlineFilterBar,
        LiveWindow,
        NavigationItem,
        PagedCardGrid,
        avatarInitials,
        feedGutter,
        inlineFilterKeeps,
        inlineFilterProvider;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/app_panel.dart';
import 'package:pure_live/shared/widgets/search_history_wall.dart' show SearchHistoryWall;

const DsTabsStyle _kShelfTabsStyle = DsTabsStyle(height: 44, padding: EdgeInsets.zero);

double _insetOf(BuildContext context) => PageLayoutScope.insetOf(context);

/// Whether one of the station's toolbar rows stacks at this width — the
/// shell's own toolbar rule and the large-text clause, the same two every
/// module's toolbar reads, in place of a number of each view's own.
bool _stacksToolbar(BuildContext context, double width) =>
    LiveWindow.stacksToolbar(width) || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;

String _boardLabel(Translations t, HongguoWebsiteBoard board) => switch (board) {
  HongguoWebsiteBoard.all => t.hongguo.boardAll,
  HongguoWebsiteBoard.real => t.hongguo.boardReal,
  HongguoWebsiteBoard.comic => t.hongguo.boardComic,
  HongguoWebsiteBoard.ai => t.hongguo.boardAi,
};

Map<String, HongguoWatchProgress> _watchedById(List<HongguoWatchProgress> history) => {
  for (final entry in history) entry.seriesId: entry,
};

/// The station's views, kept identical for `module_navigation.dart` and
/// `app_router.dart`.
enum HongguoView {
  home,
  find,
  latest,
  rank,
  favorites,
  history,
  reservations,
  account,
  search;

  /// Icon used by empty states and section headers.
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

/// The module's entry page.
///
/// - `standalone: false` (default, `kModulePages`): renders shell content only
///   — never a `WindowChromeFrame`, `PageSurface` or second page title head
///   (the shell's breadcrumb already says once which view this is).
/// - `standalone: true` (`/hongguo/search?q=`): wraps the search view in
///   `ModuleRouteChrome` with one return bar and auto-searches `initialSearch`.
/// Account shelf entries always switch via `openModuleLanding`, so `_view`
/// never diverges from the shell's `selectedNavItemProvider`.
final class HongguoPage extends ConsumerStatefulWidget {
  const HongguoPage({this.view = HongguoView.home, this.initialSearch, this.standalone = false, super.key});

  final HongguoView view;
  final String? initialSearch;
  final bool standalone;

  @override
  ConsumerState<HongguoPage> createState() => _HongguoPageState();
}

final class _HongguoPageState extends ConsumerState<HongguoPage> {
  late HongguoView _view = widget.view;

  @override
  void didUpdateWidget(HongguoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.view != _view) _view = widget.view;
    if (oldWidget.initialSearch != widget.initialSearch && widget.initialSearch?.trim().isNotEmpty == true) {
      _view = HongguoView.search;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (widget.standalone) {
      return HongguoTvKeyScope(
        child: ModuleRouteChrome(
          module: AppModule.hongguo,
          navItem: NavigationItem.hongguoSearch,
          title: t.hongguo.navSearch,
          onBack: () => popPageOrOpenModule(
            context,
            ref,
            fallbackModule: AppModule.hongguo,
            fallbackItem: NavigationItem.hongguoHome,
          ),
          child: _SearchView(initialSearch: widget.initialSearch),
        ),
      );
    }
    return HongguoTvKeyScope(
      child: AnimatedSwitcher(
        duration: PlMotion.of(context).crossfade,
        switchInCurve: PlMotion.of(context).fadeCurve,
        switchOutCurve: PlMotion.of(context).fadeOutCurve,
        child: KeyedSubtree(
          key: PageStorageKey(_view),
          child: switch (_view) {
            HongguoView.home => const _HomeView(),
            HongguoView.find => ref.watch(adaptiveDeviceProvider).isTv ? const _FindView() : const _TheaterView(),
            HongguoView.latest => const _LatestView(),
            HongguoView.rank => const _RankView(),
            HongguoView.favorites => const _FavoritesView(),
            HongguoView.history => const _HistoryView(),
            HongguoView.reservations => const _ReservationsView(),
            HongguoView.account => ref.watch(adaptiveDeviceProvider).isTv ? const _AccountView() : const _MineView(),
            HongguoView.search => _SearchView(initialSearch: widget.initialSearch),
          },
        ),
      ),
    );
  }
}

/// The real failure line when a refresh behind standing rows failed — shows
/// `error` itself, never a generic network boilerplate sentence.
final class _ServiceHint extends StatelessWidget {
  const _ServiceHint({required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(_insetOf(context), DsSpace.s4, _insetOf(context), DsSpace.s4),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          DsIcon(DsIcons.cloudOff, size: theme.sizes.iconSm, color: colors.textMuted),
          Expanded(
            child: Text(
              error,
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

/// One poster grid factory so every view reads `browseLayoutProvider` with
/// the exact 3:4 cover + fixed info height geometry (G1/G2), scaled-once list
/// extents (G4), `phoneColumns` and hover-preview setting.
final class _PosterGrid extends ConsumerWidget {
  const _PosterGrid({
    required this.items,
    required this.itemBuilder,
    required this.listItemBuilder,
    this.isLoading = false,
    this.hasMore = false,
    this.onLoadMore,
    this.onRefresh,
    this.onRetry,
    this.error,
    this.refreshError,
    this.emptyIcon = DsIcons.video,
    this.emptyTitle,
    this.emptyDescription,
    this.endless = false,
    this.scrollController,
    this.listBaseExtent = kHongguoSeriesRowExtent,
    this.layoutOverride,
    super.key,
  });

  final List<HongguoSeries> items;
  final Widget Function(BuildContext context, HongguoSeries series) itemBuilder;
  final Widget Function(BuildContext context, HongguoSeries series) listItemBuilder;
  final bool isLoading;
  final bool hasMore;
  final Future<void> Function()? onLoadMore;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onRetry;
  final String? error;
  final String? refreshError;
  final DsIconData emptyIcon;
  final String? emptyTitle;
  final String? emptyDescription;
  final bool endless;
  final ScrollController? scrollController;
  final double listBaseExtent;
  final CardLayout? layoutOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final browse = ref.watch(browseSettingsProvider);
    final layout = layoutOverride ?? ref.watch(browseLayoutProvider);
    final phoneCols = ref.watch(adaptiveDeviceProvider.select((d) => d.isPhone)) ? browse.phoneColumns : 0;
    final metaOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.shows(HongguoCardElement.meta)));
    return LayoutBuilder(
      builder: (context, constraints) {
        final gutter = feedGutter(context).horizontal;
        final content = math.max<double>(0, constraints.maxWidth - gutter);
        final spacing = browse.crossSpacing;
        final pinned = browse.gridColumns;
        return PagedCardGrid<HongguoSeries>(
          items: items,
          layout: layout ?? CardLayout.grid,
          cardExtent: hongguoPosterExtentForWidth(content, spacing: spacing, pinned: pinned, phoneColumns: phoneCols),
          crossSpacing: spacing,
          mainSpacing: browse.mainSpacing,
          aspectRatio: hongguoPosterTileAspect(
            context,
            content,
            spacing: spacing,
            pinned: pinned,
            phoneColumns: phoneCols,
            meta: metaOn,
          ),
          infoExtent: hongguoSeriesCardInfoBase(meta: metaOn),
          listMainAxisExtent: listBaseExtent,
          listFullWidth: true,
          scrollController: scrollController,
          isLoading: isLoading,
          endless: endless,
          hasMore: hasMore,
          onLoadMore: onLoadMore ?? () async {},
          onRefresh: onRefresh,
          onRetry: onRetry,
          error: error,
          refreshError: refreshError,
          emptyIcon: emptyIcon,
          emptyTitle: emptyTitle,
          emptyDescription: emptyDescription,
          itemBuilder: itemBuilder,
          listItemBuilder: listItemBuilder,
        );
      },
    );
  }
}

/// Local shelf empty state with real next-step buttons (`PagedCardGrid` has no
/// empty action slot, so dead-end empty text is avoided by rendering this).
final class _ShelfEmpty extends StatelessWidget {
  const _ShelfEmpty({required this.icon, required this.title, required this.description, required this.actions});

  final DsIconData icon;
  final String title;
  final String description;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DsSpace.s24),
        child: DsEmptyState(icon: DsIcon(icon), title: Text(title), description: Text(description), actions: actions),
      ),
    );
  }
}

void _openDetail(BuildContext context, HongguoSeries series) {
  if (!hongguoSeriesOpenable(series)) return;
  unawaited(context.push(RouteNames.hongguoSeriesFor(series.seriesId)));
}

void _resumeHistoryRow(
  BuildContext context, {
  required String seriesId,
  required String vid,
  required int index,
  required int positionMs,
}) {
  if (!RegExp(r'^[0-9]{1,30}$').hasMatch(seriesId)) return;
  unawaited(
    context.push(
      RouteNames.hongguoPlayerFor(
        seriesId,
        vid: vid.isEmpty ? null : vid,
        resumeSeconds: positionMs > 0 ? positionMs / 1000 : null,
        index: index > 0 ? index : null,
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// 首页 Home
// ---------------------------------------------------------------------------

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoHomeProvider.notifier).open(_genre));
    });
  }

  void _selectGenre(HongguoGenre? genre) {
    if (genre == _genre) return;
    setState(() => _genre = genre);
    unawaited(ref.read(hongguoHomeProvider.notifier).open(genre));
  }

  /// The head's words: 推荐, then the three shelves.
  List<HongguoFeedTab> _tabs(Translations t) => [
    (value: '', label: t.hongguo.homeTabAll),
    for (final value in HongguoGenre.values) (value: value.name, label: value.label(t)),
  ];

  void _openSearch() => openModuleLanding(context, ref, module: AppModule.hongguo, item: NavigationItem.hongguoSearch);

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final home = ref.watch(hongguoHomeProvider);
    final homeController = ref.read(hongguoHomeProvider.notifier);
    final watchedById = _watchedById(ref.watch(hongguoLibraryProvider.select((l) => l.history)));
    final previewOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.hoverPreview));
    final inset = _insetOf(context);
    // The official app opens on one drama filling the window; the wall is the
    // other stations' shelf, and the one a TV's remote walks until the viewer
    // says otherwise. Narrow desktop windows under 600 keep the wall too — a
    // window that small never auto-mounts an audible feed.
    final device = ref.watch(adaptiveDeviceProvider);
    final form = ref.watch(hongguoHomeFormProvider);
    final wall =
        form == HongguoHomeForm.wall ||
        (form == null && (device.isTv || AdaptiveLayoutScope.of(context).window.size.width < 600));
    if (!wall) return HongguoDramaFeed(genre: _genre, onGenreChanged: _selectGenre);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The wall's own toolbar: the station's head row and the layout
        // switch at its end.
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: HongguoFeedTabs(
                  tabs: _tabs(t),
                  value: _genre?.name ?? '',
                  onChanged: (name) => _selectGenre(name.isEmpty ? null : HongguoGenre.values.byName(name)),
                  onSearch: _openSearch,
                  onVideo: false,
                ),
              ),
              const LayoutToggle(),
            ],
          ),
        ),
        if (home.error != null && home.items.isNotEmpty) _ServiceHint(error: home.error!),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Poster wall: reads inlineFilter only when a fallback handler
              // populated it (shell search enters online search normally).
              final filter = ref.watch(inlineFilterProvider(NavigationItem.hongguoHome));
              final grid = _PosterGrid(
                key: PageStorageKey('hongguo-home-wall-${_genre?.name ?? 'all'}-${filter ?? ''}'),
                items: home.items,
                itemBuilder: (context, series) => HongguoCardMenu(
                  series: series,
                  onOpen: () => _openDetail(context, series),
                  child: HongguoSeriesCard(
                    series: series,
                    favoritable: true,
                    preview: previewOn,
                    watched: watchedById[series.seriesId],
                    onOpen: () => _openDetail(context, series),
                  ),
                ),
                listItemBuilder: (context, series) => HongguoCardMenu(
                  series: series,
                  onOpen: () => _openDetail(context, series),
                  child: HongguoSeriesRow(
                    series: series,
                    watched: watchedById[series.seriesId],
                    onOpen: () => _openDetail(context, series),
                  ),
                ),
                isLoading: home.loading,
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InlineFilterBar(
                    word: filter,
                    onClear: () => ref.read(inlineFilterProvider(NavigationItem.hongguoHome).notifier).clear(),
                  ),
                  Expanded(
                    child: _PosterGrid(
                      key: ValueKey('hongguo-home-filtered-$filter'),
                      items: [
                        for (final s in home.items)
                          if (inlineFilterKeeps(filter, [s.title, s.category])) s,
                      ],
                      itemBuilder: (context, series) => HongguoCardMenu(
                        series: series,
                        onOpen: () => _openDetail(context, series),
                        child: HongguoSeriesCard(
                          series: series,
                          favoritable: true,
                          preview: previewOn,
                          watched: watchedById[series.seriesId],
                          onOpen: () => _openDetail(context, series),
                        ),
                      ),
                      listItemBuilder: (context, series) => HongguoCardMenu(
                        series: series,
                        onOpen: () => _openDetail(context, series),
                        child: HongguoSeriesRow(
                          series: series,
                          watched: watchedById[series.seriesId],
                          onOpen: () => _openDetail(context, series),
                        ),
                      ),
                      isLoading: home.loading,
                      endless: true,
                      hasMore: true,
                      onLoadMore: homeController.loadMore,
                      error: home.error,
                      onRetry: () => unawaited(homeController.retry()),
                      onRefresh: homeController.retry,
                      emptyTitle: t.common.empty,
                      emptyDescription: t.hongguo.noResultsDescription,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 找剧 Find
// ---------------------------------------------------------------------------

final class _FindView extends ConsumerStatefulWidget {
  const _FindView();

  @override
  ConsumerState<_FindView> createState() => _FindViewState();
}

final class _FindViewState extends ConsumerState<_FindView> {
  HongguoGenre _genre = HongguoGenre.shortPlay;
  List<HongguoFilterRow> _held = const <HongguoFilterRow>[];
  HongguoGenre? _heldGenre;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoBrowseProvider.notifier).open(_genre));
    });
  }

  Future<void> _openFilters(List<HongguoFilterRow> rows) => showAppPanel<void>(
    context: context,
    builder: (context) => _FindFilterPanel(genre: _genre, rows: rows),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final feed = ref.watch(hongguoBrowseProvider.select((feeds) => feeds[_genre.name]));
    final watchedById = _watchedById(ref.watch(hongguoLibraryProvider.select((l) => l.history)));
    final previewOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.hoverPreview));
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
    final picked = <({HongguoFilterRow row, String name})>[
      for (final row in groups)
        if (state.selection[row.type] case final id?)
          for (final option in row.items)
            if (option.id == id) (row: row, name: option.name),
    ];
    final inset = _insetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(
                    child: DsTabs<HongguoGenre>(
                      value: _genre,
                      onChanged: (genre) {
                        if (genre == _genre) return;
                        setState(() => _genre = genre);
                        unawaited(controller.open(genre));
                      },
                      style: _kShelfTabsStyle,
                      tabs: [for (final genre in HongguoGenre.values) DsTab(value: genre, label: Text(genre.label(t)))],
                    ),
                  ),
                  const LayoutToggle(),
                  DsTooltip(
                    message: t.hongguo.filter,
                    excludeFromSemantics: true,
                    child: DsButton(
                      size: DsSize.sm,
                      variant: picked.isEmpty ? DsButtonVariant.secondary : DsButtonVariant.tinted,
                      leading: const DsIcon(DsIcons.listFilter, size: 14),
                      onPressed: groups.isEmpty ? null : () => unawaited(_openFilters(groups)),
                      child: Text(picked.isEmpty ? t.hongguo.filter : '${t.hongguo.filter} · ${picked.length}'),
                    ),
                  ),
                ],
              ),
              // Keep 509f6eed0: each active condition is its own closable chip
              // and one reset button clears them all; never ellipsized into a
              // summary sentence.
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
                        label: Text(
                          '${hongguoDimensionLabel(row.type) ?? row.type} · $name',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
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
        if (state.error != null && state.items.isNotEmpty) _ServiceHint(error: state.error!),
        Expanded(
          child: _PosterGrid(
            key: PageStorageKey('hongguo-find-${_genre.name}'),
            items: state.items,
            itemBuilder: (context, series) => HongguoCardMenu(
              series: series,
              onOpen: () => _openDetail(context, series),
              child: HongguoSeriesCard(
                series: series,
                favoritable: true,
                preview: previewOn,
                watched: watchedById[series.seriesId],
                onOpen: () => _openDetail(context, series),
              ),
            ),
            listItemBuilder: (context, series) => HongguoCardMenu(
              series: series,
              onOpen: () => _openDetail(context, series),
              child: HongguoSeriesRow(
                series: series,
                watched: watchedById[series.seriesId],
                onOpen: () => _openDetail(context, series),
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
          ),
        ),
      ],
    );
  }
}

final class _FindFilterPanel extends ConsumerWidget {
  const _FindFilterPanel({required this.genre, required this.rows});

  final HongguoGenre genre;
  final List<HongguoFilterRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final feed = ref.watch(hongguoBrowseProvider.select((feeds) => feeds[genre.name]));
    final controller = ref.read(hongguoBrowseProvider.notifier);
    final selection = feed?.selection ?? const <String, String>{};
    return AppPanel(
      title: Text(t.hongguo.filterPanelTitle),
      minChildHeight: 0,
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

// ---------------------------------------------------------------------------
// 剧场 Theater
// ---------------------------------------------------------------------------

/// The pages the theater stands on: the shelf, then the sub-pages its entries
/// open, each one step back from returning to the shelf.
enum _TheaterPage { shelf, filter, rank, latest, reservations }

/// The width the theater's head and posters share, so their edges line up on a
/// wide window instead of the four entries spreading across it.
const double _kTheaterWidth = 1100;

/// The official app's 剧场 on every station but a TV's: a search door and the
/// account chip over the genres, the four coloured ways in (筛选 · 排行榜 ·
/// 新剧 · 预约) on 找剧, and the posters under them. A TV keeps the find
/// shelf's remote-first layout (`_FindView`).
final class _TheaterView extends ConsumerStatefulWidget {
  const _TheaterView();

  @override
  ConsumerState<_TheaterView> createState() => _TheaterViewState();
}

final class _TheaterViewState extends ConsumerState<_TheaterView> {
  _TheaterPage _page = _TheaterPage.shelf;

  /// The tab over the shelf: null is 找剧, the browse of [_genre] wearing its
  /// standing conditions and the four ways in.
  HongguoGenre? _tab;
  HongguoGenre _genre = HongguoGenre.shortPlay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoBrowseProvider.notifier).open(_genre));
    });
  }

  void _pickTab(HongguoGenre? tab) {
    if (tab == _tab) return;
    setState(() {
      _tab = tab;
      if (tab != null) _genre = tab;
    });
    if (tab != null) unawaited(ref.read(hongguoBrowseProvider.notifier).open(tab));
  }

  void _leave() => setState(() => _page = _TheaterPage.shelf);

  void _enter(_TheaterPage page) => setState(() => _page = page);

  void _openSearch() => openModuleLanding(context, ref, module: AppModule.hongguo, item: NavigationItem.hongguoSearch);

  @override
  Widget build(BuildContext context) {
    return switch (_page) {
      _TheaterPage.shelf => _shelf(context),
      _TheaterPage.filter => _TheaterFilterPage(genre: _genre, onBack: _leave),
      _TheaterPage.rank => _TheaterRankPage(onBack: _leave),
      _TheaterPage.latest => _TheaterLatestPage(onBack: _leave),
      _TheaterPage.reservations => _TheaterSubPage(
        title: context.t.hongguo.theaterReservations,
        onBack: _leave,
        child: const _ReservationsView(),
      ),
    };
  }

  Widget _shelf(BuildContext context) {
    final t = context.t;
    final feed = ref.watch(hongguoBrowseProvider.select((feeds) => feeds[_genre.name]));
    final controller = ref.read(hongguoBrowseProvider.notifier);
    final groups = feed?.groups ?? const <HongguoFilterRow>[];
    final selection = feed?.selection ?? const <String, String>{};
    final picked = <({HongguoFilterRow row, String name})>[
      for (final row in groups)
        if (selection[row.type] case final id?)
          for (final option in row.items)
            if (option.id == id) (row: row, name: option.name),
    ];
    final inset = _insetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _kTheaterWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s12,
                children: [
                  Row(
                    spacing: DsSpace.s8,
                    children: [
                      Expanded(child: _TheaterSearchEntry(onTap: _openSearch)),
                      const _TheaterAccountChip(),
                    ],
                  ),
                  Row(
                    spacing: DsSpace.s8,
                    children: [
                      Expanded(
                        child: DsTabs<HongguoGenre?>(
                          value: _tab,
                          onChanged: _pickTab,
                          style: _kShelfTabsStyle,
                          tabs: [
                            DsTab<HongguoGenre?>(value: null, label: Text(t.hongguo.theaterTabFind)),
                            for (final genre in HongguoGenre.values)
                              DsTab<HongguoGenre?>(value: genre, label: Text(genre.label(t))),
                          ],
                        ),
                      ),
                      const LayoutToggle(),
                    ],
                  ),
                  if (_tab == null) ...[
                    PlayerMoreTiles(
                      perRow: 4,
                      tiles: [
                        PlayerMoreTile(
                          icon: DsIcons.listFilter,
                          label: t.hongguo.filter,
                          color: PlayerMoreHues.cast,
                          onTap: () => _enter(_TheaterPage.filter),
                        ),
                        PlayerMoreTile(
                          icon: DsIcons.trophy,
                          label: t.hongguo.navRank,
                          color: PlayerMoreHues.openExternal,
                          onTap: () => _enter(_TheaterPage.rank),
                        ),
                        PlayerMoreTile(
                          icon: DsIcons.sparkles,
                          label: t.hongguo.navLatest,
                          color: PlayerMoreHues.guide,
                          onTap: () => _enter(_TheaterPage.latest),
                        ),
                        PlayerMoreTile(
                          icon: DsIcons.calendarClock,
                          label: t.hongguo.theaterReservations,
                          color: PlayerMoreHues.folder,
                          onTap: () => _enter(_TheaterPage.reservations),
                        ),
                      ],
                    ),
                    // Each standing condition is its own closable chip; the
                    // reset clears them all.
                    if (picked.isNotEmpty)
                      Wrap(
                        spacing: DsSpace.s8,
                        runSpacing: DsSpace.s8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final (:row, :name) in picked)
                            DsChip(
                              label: Text(
                                '${hongguoDimensionLabel(row.type) ?? row.type} · $name',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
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
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _kTheaterWidth),
              child: _TheaterBrowseGrid(genre: _genre),
            ),
          ),
        ),
      ],
    );
  }
}

/// The theater's search door: the field's look, and a tap opens the search
/// page rather than a keyboard over the shelf.
final class _TheaterSearchEntry extends StatelessWidget {
  const _TheaterSearchEntry({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsPressable(
      semanticLabel: t.hongguo.searchHint,
      onPressed: onTap,
      builder: (context, states, _) => Container(
        height: 38,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12),
        decoration: BoxDecoration(
          color: colors.field,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: states.contains(WidgetState.focused) ? colors.focus : colors.borderField),
        ),
        child: Row(
          spacing: DsSpace.s8,
          children: [
            DsIcon(DsIcons.search, size: 16, color: colors.textMuted),
            Expanded(
              child: Text(
                t.hongguo.searchHint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.copyWith(color: colors.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The account chip at the head's end: the initials disc and name once
/// signed in, the bare user glyph before that; either way a tap opens 我的.
final class _TheaterAccountChip extends ConsumerWidget {
  const _TheaterAccountChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final account = ref.watch(hongguoAccountProvider);
    final profile = account.profile;
    void open() => openModuleLanding(context, ref, module: AppModule.hongguo, item: NavigationItem.hongguoAccount);
    if (!account.signedIn) {
      return DsButton.icon(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        icon: const DsIcon(DsIcons.circleUser, size: 18),
        semanticLabel: t.hongguo.navAccount,
        onPressed: open,
      );
    }
    final name = profile == null
        ? t.hongguo.accountReading
        : profile.nickname.isEmpty
        ? t.hongguo.anonymousUser
        : profile.nickname;
    return DsPressable(
      semanticLabel: t.hongguo.navAccount,
      onPressed: open,
      builder: (context, states, _) => Container(
        height: 38,
        padding: const EdgeInsetsDirectional.only(start: 5, end: DsSpace.s12),
        decoration: BoxDecoration(
          color: states.contains(WidgetState.hovered) ? colors.hover : colors.surface,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s8,
          children: [
            DsAvatar(
              initials: profile == null || profile.nickname.isEmpty ? 'HG' : avatarInitials(profile.nickname),
              size: DsSize.sm,
              toneIndex: DsAvatar.toneFor(profile?.id ?? ''),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.copyWith(color: colors.text, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One genre's browse under the theater: the failure line when rows still
/// stand, then the poster grid every shelf of the station shares.
final class _TheaterBrowseGrid extends ConsumerWidget {
  const _TheaterBrowseGrid({required this.genre});

  final HongguoGenre genre;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final feed = ref.watch(hongguoBrowseProvider.select((feeds) => feeds[genre.name]));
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
    final watchedById = _watchedById(ref.watch(hongguoLibraryProvider.select((l) => l.history)));
    final previewOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.hoverPreview));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.error != null && state.items.isNotEmpty) _ServiceHint(error: state.error!),
        Expanded(
          child: _PosterGrid(
            key: PageStorageKey('hongguo-theater-${genre.name}'),
            items: state.items,
            itemBuilder: (context, series) => HongguoCardMenu(
              series: series,
              onOpen: () => _openDetail(context, series),
              child: HongguoSeriesCard(
                series: series,
                favoritable: true,
                preview: previewOn,
                watched: watchedById[series.seriesId],
                onOpen: () => _openDetail(context, series),
              ),
            ),
            listItemBuilder: (context, series) => HongguoCardMenu(
              series: series,
              onOpen: () => _openDetail(context, series),
              child: HongguoSeriesRow(
                series: series,
                watched: watchedById[series.seriesId],
                onOpen: () => _openDetail(context, series),
              ),
            ),
            isLoading: state.loading,
            hasMore: state.hasMore,
            onLoadMore: () => controller.loadMore(genre),
            error: state.error,
            onRetry: () => controller.retry(genre),
            onRefresh: () => controller.retry(genre),
            refreshError: state.error,
            emptyIcon: HongguoView.find.icon,
            emptyTitle: t.common.empty,
            emptyDescription: t.hongguo.noResultsDescription,
          ),
        ),
      ],
    );
  }
}

/// One of the shelf's sub-pages: a `‹ 标题` return bar over its body.
final class _TheaterSubPage extends StatelessWidget {
  const _TheaterSubPage({required this.title, required this.onBack, required this.child, this.trailing});

  final String title;
  final VoidCallback onBack;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(_insetOf(context), DsSpace.s4, _insetOf(context), DsSpace.s4),
          child: Row(
            children: [
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                icon: const DsIcon(DsIcons.arrowLeft, size: 18),
                semanticLabel: context.t.common.back,
                onPressed: onBack,
              ),
              const SizedBox(width: DsSpace.s4),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsTheme.of(context).typography.title,
                ),
              ),
              ?trailing,
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

/// The 筛选 sub-page: the dimensions and their words, then the browse that
/// answers to them.
final class _TheaterFilterPage extends StatelessWidget {
  const _TheaterFilterPage({required this.genre, required this.onBack});

  final HongguoGenre genre;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final inset = _insetOf(context);
    return _TheaterSubPage(
      title: context.t.hongguo.filter,
      onBack: onBack,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _kTheaterWidth),
                child: _TheaterFilterBody(genre: genre),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _kTheaterWidth),
                child: _TheaterBrowseGrid(genre: genre),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The filter's working area: the dimensions as pills down the left (a row
/// across on a narrow window), the chosen dimension's words to their right,
/// the rest of the dimensions under `展开`, and the standing conditions as
/// closable chips.
final class _TheaterFilterBody extends ConsumerStatefulWidget {
  const _TheaterFilterBody({required this.genre});

  final HongguoGenre genre;

  @override
  ConsumerState<_TheaterFilterBody> createState() => _TheaterFilterBodyState();
}

final class _TheaterFilterBodyState extends ConsumerState<_TheaterFilterBody> {
  List<HongguoFilterRow> _held = const <HongguoFilterRow>[];
  HongguoGenre? _heldGenre;
  int _dimension = 0;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final feed = ref.watch(hongguoBrowseProvider.select((feeds) => feeds[widget.genre.name]));
    final selection = feed?.selection ?? const <String, String>{};
    final controller = ref.read(hongguoBrowseProvider.notifier);
    if (_heldGenre != widget.genre) {
      _heldGenre = widget.genre;
      _held = const <HongguoFilterRow>[];
      _dimension = 0;
    }
    if (feed != null && feed.groups.isNotEmpty) _held = feed.groups;
    // The first dimensions stand always; 时间/状态 and the rest wait under 展开.
    final shown = _expanded ? _held : _held.take(3).toList();
    final at = shown.isEmpty ? -1 : math.min(_dimension, shown.length - 1);
    final active = at < 0 ? null : shown[at];
    final picked = <({HongguoFilterRow row, String name})>[
      for (final row in _held)
        if (selection[row.type] case final id?)
          for (final option in row.items)
            if (option.id == id) (row: row, name: option.name),
    ];
    final pills = <Widget>[
      for (var i = 0; i < shown.length; i++)
        _TheaterDimensionPill(
          label: shown[i].rowName,
          lit: i == at,
          marked: selection.containsKey(shown[i].type),
          onTap: () => setState(() => _dimension = i),
        ),
    ];
    final fold = _held.length > 3
        ? DsButton(
            size: DsSize.sm,
            variant: DsButtonVariant.ghost,
            leading: DsIcon(_expanded ? DsIcons.chevronUp : DsIcons.chevronDown, size: 14),
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(_expanded ? t.common.collapse : t.common.expand),
          )
        : null;
    final words = active == null
        ? const SizedBox.shrink()
        : Wrap(
            spacing: DsSpace.s8,
            runSpacing: DsSpace.s8,
            children: [
              DsChip(
                label: Text(t.hongguo.filterAll),
                selected: selection[active.type] == null,
                onChanged: (_) => unawaited(controller.select(widget.genre, active.type, null)),
              ),
              for (final option in active.items)
                DsChip(
                  label: Text(option.name),
                  selected: selection[active.type] == option.id,
                  onChanged: (value) =>
                      unawaited(controller.select(widget.genre, active.type, value ? option.id : null)),
                ),
            ],
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 720) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s8,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(spacing: DsSpace.s8, children: [...pills, ?fold]),
                  ),
                  words,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s12,
              children: [
                SizedBox(
                  width: 120,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DsSpace.s4,
                    children: [...pills, ?fold],
                  ),
                ),
                Expanded(child: words),
              ],
            );
          },
        ),
        if (picked.isNotEmpty)
          Wrap(
            spacing: DsSpace.s8,
            runSpacing: DsSpace.s8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (:row, :name) in picked)
                DsChip(
                  label: Text(
                    '${hongguoDimensionLabel(row.type) ?? row.type} · $name',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  selected: true,
                  onChanged: (_) => unawaited(controller.select(widget.genre, row.type, null)),
                ),
              DsButton(
                size: DsSize.sm,
                variant: DsButtonVariant.ghost,
                leading: const DsIcon(DsIcons.x, size: 14),
                onPressed: () => unawaited(controller.clear(widget.genre)),
                child: Text(t.hongguo.filterReset),
              ),
            ],
          ),
      ],
    );
  }
}

/// One dimension's name in the filter's left column: the accent while its
/// words show, a dot while it holds a condition.
final class _TheaterDimensionPill extends StatelessWidget {
  const _TheaterDimensionPill({required this.label, required this.lit, required this.marked, required this.onTap});

  final String label;
  final bool lit;
  final bool marked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsPressable(
      semanticLabel: label,
      selected: lit,
      onPressed: onTap,
      builder: (context, states, _) => Container(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
        decoration: BoxDecoration(
          color: lit ? colors.accent : (states.contains(WidgetState.hovered) ? colors.hover : colors.surface),
          borderRadius: BorderRadius.circular(DsSpace.s8),
          border: Border.all(color: lit ? colors.accent : colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s4,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.copyWith(
                  color: lit ? colors.onAccent : colors.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (marked && !lit)
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(shape: BoxShape.circle, color: colors.accent),
              ),
          ],
        ),
      ),
    );
  }
}

/// The 排行榜 sub-page: the chart's banner, the boards, the topic door, and
/// the rows in the board's own order.
final class _TheaterRankPage extends ConsumerStatefulWidget {
  const _TheaterRankPage({required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<_TheaterRankPage> createState() => _TheaterRankPageState();
}

final class _TheaterRankPageState extends ConsumerState<_TheaterRankPage> {
  HongguoWebsiteBoard _board = HongguoWebsiteBoard.all;
  String _topic = '';
  final ScrollController _wall = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoRankProvider.notifier).open(_board));
    });
  }

  @override
  void dispose() {
    _wall.dispose();
    super.dispose();
  }

  Future<void> _openTopics(List<HongguoRankTopic> topics) => showAppPanel<void>(
    context: context,
    builder: (context) =>
        _RankFilterPanel(topics: topics, topic: _topic, onSelect: (topic) => setState(() => _topic = topic ?? '')),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final controller = ref.read(hongguoRankProvider.notifier);
    final feed = ref.watch(hongguoRankProvider.select((boards) => boards[_board.name]));
    final held = feed ?? (items: const <HongguoSeries>[], readAt: 0, loading: true, renewing: false, error: null);
    final topics = controller.topicsOf(_board);
    final rows = controller.rowsOf(_board, _topic);
    final placeOf = {for (var i = 0; i < rows.length; i++) rows[i].seriesId: i + 1};
    final watchedById = _watchedById(ref.watch(hongguoLibraryProvider.select((l) => l.history)));
    final previewOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.hoverPreview));
    final inset = _insetOf(context);
    final stamp = held.readAt > 0 ? _rankClockText(held.readAt) : '';
    final narrow = AdaptiveLayoutScope.of(context).window.size.width < 720;
    final refresh = DsButton.icon(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      icon: const DsIcon(DsIcons.refreshCw, size: 16),
      semanticLabel: t.hongguo.refresh,
      onPressed: held.loading || held.renewing ? null : () => unawaited(controller.refresh(_board)),
    );
    final boards = DsChoiceChips<HongguoWebsiteBoard>(
      options: [
        for (final board in HongguoWebsiteBoard.values) DsChipOption(value: board, label: Text(_boardLabel(t, board))),
      ],
      value: _board,
      semanticLabel: t.hongguo.navRank,
      onChanged: (board) {
        if (board == _board) return;
        setState(() {
          _board = board;
          _topic = '';
        });
        unawaited(controller.open(board));
      },
    );
    final topicDoor = DsButton(
      size: DsSize.sm,
      variant: _topic.isEmpty ? DsButtonVariant.secondary : DsButtonVariant.tinted,
      leading: const DsIcon(DsIcons.chevronDown, size: 14),
      onPressed: topics.isEmpty ? null : () => unawaited(_openTopics(topics)),
      child: Text(_topic.isEmpty ? t.hongguo.rankTopicAll : _topic, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
    return _TheaterSubPage(
      title: t.hongguo.navRank,
      onBack: widget.onBack,
      trailing: refresh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The chart's banner: its name, and when the site's numbers were read.
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s12),
            child: Container(
              padding: const EdgeInsets.all(DsSpace.s16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(DsSpace.s12),
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: [colors.accent, colors.accentHover],
                ),
              ),
              child: Row(
                spacing: DsSpace.s12,
                children: [
                  DsIcon(DsIcons.trophy, size: 28, color: colors.onAccent),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          t.hongguo.theaterRankBannerTitle,
                          style: theme.typography.title.copyWith(color: colors.onAccent),
                        ),
                        Text(
                          stamp.isEmpty ? t.hongguo.rankReading : t.hongguo.rankUpdated(time: stamp),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: colors.onAccent),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    t.hongguo.rankSeriesCount(count: rows.length),
                    style: theme.typography.caption.copyWith(color: colors.onAccent),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: narrow
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DsSpace.s8,
                    children: [boards, topicDoor],
                  )
                : Row(
                    spacing: DsSpace.s8,
                    children: [
                      Expanded(child: boards),
                      topicDoor,
                    ],
                  ),
          ),
          if (held.error != null && held.items.isNotEmpty) _ServiceHint(error: held.error!),
          Expanded(
            child: _PosterGrid(
              key: PageStorageKey('hongguo-theater-rank-${_board.name}-$_topic'),
              scrollController: _wall,
              items: rows,
              layoutOverride: CardLayout.list,
              listBaseExtent: kHongguoRankRowBaseExtent,
              isLoading: held.loading,
              onLoadMore: () async {},
              error: held.items.isEmpty ? held.error : null,
              onRetry: () => unawaited(controller.refresh(_board)),
              onRefresh: () => controller.refresh(_board),
              refreshError: held.error,
              emptyIcon: HongguoView.rank.icon,
              emptyTitle: t.common.empty,
              emptyDescription: _topic.isEmpty ? t.hongguo.noResultsDescription : t.hongguo.rankEmptyTopic,
              itemBuilder: (context, series) => HongguoCardMenu(
                series: series,
                onOpen: () => _openDetail(context, series),
                child: HongguoSeriesCard(
                  series: series,
                  favoritable: true,
                  preview: previewOn,
                  watched: watchedById[series.seriesId],
                  onOpen: () => _openDetail(context, series),
                ),
              ),
              listItemBuilder: (context, series) => HongguoCardMenu(
                series: series,
                onOpen: () => _openDetail(context, series),
                child: Builder(
                  builder: (rowContext) => HongguoRankRow(
                    series: series,
                    position: placeOf[series.seriesId] ?? 1,
                    watched: watchedById[series.seriesId],
                    onOpen: () => _openDetail(context, series),
                    onMenu: () => HongguoCardMenu.openMenu(rowContext),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One condition row of the 新剧 page: the dimension's name, then its words.
final class _TheaterWords extends StatelessWidget {
  const _TheaterWords({required this.row, required this.selection, required this.onSelect});

  final HongguoFilterRow row;
  final Map<String, String> selection;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final chosen = selection[row.type];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s6,
      children: [
        Text(
          row.rowName,
          style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
        ),
        Wrap(
          spacing: DsSpace.s8,
          runSpacing: DsSpace.s8,
          children: [
            DsChip(label: Text(t.hongguo.filterAll), selected: chosen == null, onChanged: (_) => onSelect(null)),
            for (final option in row.items)
              DsChip(
                label: Text(option.name),
                selected: chosen == option.id,
                onChanged: (value) => onSelect(value ? option.id : null),
              ),
          ],
        ),
      ],
    );
  }
}

/// The 新剧 sub-page: the genres, the audience and the time window, and the
/// fresh shelf that answers to them.
final class _TheaterLatestPage extends ConsumerStatefulWidget {
  const _TheaterLatestPage({required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<_TheaterLatestPage> createState() => _TheaterLatestPageState();
}

final class _TheaterLatestPageState extends ConsumerState<_TheaterLatestPage> {
  HongguoGenre _genre = HongguoGenre.shortPlay;
  List<HongguoFilterRow> _held = const <HongguoFilterRow>[];
  HongguoGenre? _heldGenre;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoLatestProvider.notifier).open(_genre));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final feed = ref.watch(hongguoLatestProvider.select((feeds) => feeds[_genre.name]));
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
    final conditions = [
      for (final row in _held)
        if (row.type == 'gender' || row.type == 'online_time') row,
    ];
    final watchedById = _watchedById(ref.watch(hongguoLibraryProvider.select((l) => l.history)));
    final previewOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.hoverPreview));
    final inset = _insetOf(context);
    return _TheaterSubPage(
      title: t.hongguo.navLatest,
      onBack: widget.onBack,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _kTheaterWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s8,
                  children: [
                    DsChoiceChips<HongguoGenre>(
                      options: [
                        for (final genre in HongguoGenre.values)
                          DsChipOption(value: genre, label: Text(genre.label(t))),
                      ],
                      value: _genre,
                      semanticLabel: t.hongguo.navLatest,
                      onChanged: (genre) {
                        if (genre == _genre) return;
                        setState(() => _genre = genre);
                        unawaited(controller.open(genre));
                      },
                    ),
                    for (final row in conditions)
                      _TheaterWords(
                        row: row,
                        selection: state.selection,
                        onSelect: (id) => unawaited(controller.select(_genre, row.type, id)),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (state.error != null && state.items.isNotEmpty) _ServiceHint(error: state.error!),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _kTheaterWidth),
                child: _PosterGrid(
                  key: PageStorageKey('hongguo-theater-latest-${_genre.name}'),
                  items: state.items,
                  itemBuilder: (context, series) => HongguoCardMenu(
                    series: series,
                    onOpen: () => _openDetail(context, series),
                    child: HongguoSeriesCard(
                      series: series,
                      favoritable: true,
                      preview: previewOn,
                      watched: watchedById[series.seriesId],
                      onOpen: () => _openDetail(context, series),
                    ),
                  ),
                  listItemBuilder: (context, series) => HongguoCardMenu(
                    series: series,
                    onOpen: () => _openDetail(context, series),
                    child: HongguoSeriesRow(
                      series: series,
                      watched: watchedById[series.seriesId],
                      onOpen: () => _openDetail(context, series),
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
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 新剧 Latest
// ---------------------------------------------------------------------------

final class _LatestView extends ConsumerStatefulWidget {
  const _LatestView();

  @override
  ConsumerState<_LatestView> createState() => _LatestViewState();
}

final class _LatestViewState extends ConsumerState<_LatestView> {
  HongguoGenre _genre = HongguoGenre.shortPlay;
  List<HongguoFilterRow> _held = const <HongguoFilterRow>[];
  HongguoGenre? _heldGenre;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoLatestProvider.notifier).open(_genre));
    });
  }

  Future<void> _openConditions(List<HongguoFilterRow> rows) => showAppPanel<void>(
    context: context,
    builder: (context) => _LatestConditionPanel(genre: _genre, rows: rows),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final feed = ref.watch(hongguoLatestProvider.select((feeds) => feeds[_genre.name]));
    final watchedById = _watchedById(ref.watch(hongguoLibraryProvider.select((l) => l.history)));
    final previewOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.hoverPreview));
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
    final conditions = [
      for (final row in _held)
        if (row.type == 'gender' || row.type == 'online_time') row,
    ];
    final inset = _insetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow = _stacksToolbar(context, constraints.maxWidth);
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
                    child: Text(
                      () {
                        final dim = hongguoDimensionLabel(row.type) ?? row.type;
                        final pickedId = state.selection[row.type];
                        String? pickedName;
                        for (final option in row.items) {
                          if (option.id == pickedId) pickedName = option.name;
                        }
                        return pickedName == null ? dim : '$dim · $pickedName';
                      }(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ];
              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s8,
                  children: [
                    Row(
                      spacing: DsSpace.s8,
                      children: [
                        Expanded(child: tabs),
                        const LayoutToggle(),
                      ],
                    ),
                    if (chips.isNotEmpty) Wrap(spacing: DsSpace.s8, runSpacing: DsSpace.s8, children: chips),
                  ],
                );
              }
              return Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(child: tabs),
                  ...chips,
                  const LayoutToggle(),
                ],
              );
            },
          ),
        ),
        if (state.error != null && state.items.isNotEmpty) _ServiceHint(error: state.error!),
        Expanded(
          child: _PosterGrid(
            key: PageStorageKey('hongguo-latest-${_genre.name}'),
            items: state.items,
            itemBuilder: (context, series) => HongguoCardMenu(
              series: series,
              onOpen: () => _openDetail(context, series),
              child: HongguoSeriesCard(
                series: series,
                favoritable: true,
                preview: previewOn,
                watched: watchedById[series.seriesId],
                onOpen: () => _openDetail(context, series),
              ),
            ),
            listItemBuilder: (context, series) => HongguoCardMenu(
              series: series,
              onOpen: () => _openDetail(context, series),
              child: HongguoSeriesRow(
                series: series,
                watched: watchedById[series.seriesId],
                onOpen: () => _openDetail(context, series),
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
          ),
        ),
      ],
    );
  }
}

final class _LatestConditionPanel extends ConsumerWidget {
  const _LatestConditionPanel({required this.genre, required this.rows});

  final HongguoGenre genre;
  final List<HongguoFilterRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final feed = ref.watch(hongguoLatestProvider.select((feeds) => feeds[genre.name]));
    final controller = ref.read(hongguoLatestProvider.notifier);
    final selection = feed?.selection ?? const <String, String>{};
    return AppPanel(
      title: Text(t.hongguo.filterPanelTitle),
      minChildHeight: 0,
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

// ---------------------------------------------------------------------------
// 榜单 Rank
// ---------------------------------------------------------------------------

final class _RankView extends ConsumerStatefulWidget {
  const _RankView();

  @override
  ConsumerState<_RankView> createState() => _RankViewState();
}

final class _RankViewState extends ConsumerState<_RankView> {
  HongguoWebsiteBoard _board = HongguoWebsiteBoard.all;
  String _topic = '';
  final ScrollController _wall = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(hongguoRankProvider.notifier).open(_board));
    });
  }

  @override
  void dispose() {
    _wall.dispose();
    super.dispose();
  }

  Future<void> _openTopics(List<HongguoRankTopic> topics) => showAppPanel<void>(
    context: context,
    builder: (context) =>
        _RankFilterPanel(topics: topics, topic: _topic, onSelect: (topic) => setState(() => _topic = topic ?? '')),
  );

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
    final controller = ref.read(hongguoRankProvider.notifier);
    final feed = ref.watch(hongguoRankProvider.select((boards) => boards[_board.name]));
    final held = feed ?? (items: const <HongguoSeries>[], readAt: 0, loading: true, renewing: false, error: null);
    final topics = controller.topicsOf(_board);
    final rows = controller.rowsOf(_board, _topic);
    final placeOf = {for (var i = 0; i < rows.length; i++) rows[i].seriesId: i + 1};
    final watchedById = _watchedById(ref.watch(hongguoLibraryProvider.select((l) => l.history)));
    final previewOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.hoverPreview));
    final inset = _insetOf(context);
    final stamp = held.readAt > 0 ? _rankClockText(held.readAt) : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow = _stacksToolbar(context, constraints.maxWidth);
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
              final filterBtn = DsButton(
                size: DsSize.sm,
                variant: _topic.isEmpty ? DsButtonVariant.secondary : DsButtonVariant.tinted,
                leading: const DsIcon(DsIcons.listFilter, size: 14),
                onPressed: topics.isEmpty ? null : () => unawaited(_openTopics(topics)),
                child: Text(_topic.isEmpty ? t.hongguo.filter : _topic, maxLines: 1, overflow: TextOverflow.ellipsis),
              );
              // The head's reload is the station's own verb — the bordered
              // icon button every other page's head wears, never a label.
              final refreshBtn = DsButton.icon(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                icon: const DsIcon(DsIcons.refreshCw, size: 16),
                semanticLabel: t.hongguo.refresh,
                onPressed: held.loading || held.renewing ? null : () => unawaited(_readAgain()),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s6,
                children: [
                  if (narrow)
                    Row(
                      spacing: DsSpace.s8,
                      children: [
                        Expanded(child: tabs),
                        const LayoutToggle(),
                      ],
                    )
                  else
                    Row(
                      spacing: DsSpace.s8,
                      children: [
                        Expanded(child: tabs),
                        filterBtn,
                        refreshBtn,
                        const LayoutToggle(),
                      ],
                    ),
                  if (narrow) Wrap(spacing: DsSpace.s8, runSpacing: DsSpace.s8, children: [filterBtn, refreshBtn]),
                  Text(
                    [
                      t.hongguo.rankSeriesCount(count: rows.length),
                      if (_topic.isNotEmpty) _topic,
                      if (stamp.isNotEmpty) t.hongguo.rankUpdated(time: stamp),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
                  ),
                ],
              );
            },
          ),
        ),
        if (held.error != null && held.items.isNotEmpty) _ServiceHint(error: held.error!),
        Expanded(
          child: _PosterGrid(
            key: PageStorageKey('hongguo-rank-${_board.name}-$_topic'),
            scrollController: _wall,
            items: rows,
            listBaseExtent: kHongguoRankRowBaseExtent,
            itemBuilder: (context, series) => HongguoCardMenu(
              series: series,
              onOpen: () => _openDetail(context, series),
              child: HongguoSeriesCard(
                series: series,
                favoritable: true,
                preview: previewOn,
                watched: watchedById[series.seriesId],
                onOpen: () => _openDetail(context, series),
              ),
            ),
            listItemBuilder: (context, series) => HongguoCardMenu(
              series: series,
              onOpen: () => _openDetail(context, series),
              child: Builder(
                builder: (rowContext) => HongguoRankRow(
                  series: series,
                  position: placeOf[series.seriesId] ?? 1,
                  watched: watchedById[series.seriesId],
                  onOpen: () => _openDetail(context, series),
                  onMenu: () => HongguoCardMenu.openMenu(rowContext),
                ),
              ),
            ),
            isLoading: held.loading,
            onLoadMore: () async {},
            error: held.items.isEmpty ? held.error : null,
            onRetry: () => unawaited(controller.refresh(_board)),
            onRefresh: () => controller.refresh(_board),
            refreshError: held.error,
            emptyIcon: HongguoView.rank.icon,
            emptyTitle: t.common.empty,
            emptyDescription: _topic.isEmpty ? t.hongguo.noResultsDescription : t.hongguo.rankEmptyTopic,
          ),
        ),
      ],
    );
  }
}

String _rankClockText(int readAt) {
  final at = DateTime.fromMillisecondsSinceEpoch(readAt);
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(at.hour)}:${two(at.minute)}';
}

final class _RankFilterPanel extends StatefulWidget {
  const _RankFilterPanel({required this.topics, required this.topic, required this.onSelect});

  final List<HongguoRankTopic> topics;
  final String topic;
  final ValueChanged<String?> onSelect;

  @override
  State<_RankFilterPanel> createState() => _RankFilterPanelState();
}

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
      minChildHeight: 0,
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

// ---------------------------------------------------------------------------
// 收藏 Favorites
// ---------------------------------------------------------------------------

final class _FavoritesView extends ConsumerStatefulWidget {
  const _FavoritesView();

  @override
  ConsumerState<_FavoritesView> createState() => _FavoritesViewState();
}

final class _FavoritesViewState extends ConsumerState<_FavoritesView> {
  bool _account = false;
  bool _managing = false;
  final Set<String> _selected = {};
  final Set<String> _cloudBusy = {};

  void _leaveManaging() => setState(() {
    _managing = false;
    _selected.clear();
  });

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

  Future<void> _cloudRemove(HongguoSeries series) async {
    if (_cloudBusy.contains(series.seriesId)) return;
    setState(() => _cloudBusy.add(series.seriesId));
    final ok = await ref.read(hongguoAccountFavoritesProvider.notifier).setFavorite(series, add: false);
    if (!mounted) return;
    setState(() => _cloudBusy.remove(series.seriesId));
    final t = context.t;
    if (ok) {
      showDsToast(context: context, title: t.hongguo.cloudFavoriteRemovedDone, status: DsStatus.success);
    } else {
      showDsToast(
        context: context,
        title: t.hongguo.cloudFavoriteRemoveFailed,
        description: ref.read(hongguoAccountFavoritesProvider).error,
        status: DsStatus.danger,
      );
    }
  }

  Widget _manageBar() {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final inset = _insetOf(context);
    // 「完成」lives ONLY in the top tool row; bottom bar holds count + delete.
    return Container(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8 + MediaQuery.paddingOf(context).bottom),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: Text(
              t.hongguo.favoritesSelectedCount(count: _selected.length),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            ),
          ),
          DsButton(
            variant: DsButtonVariant.dangerSoft,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.trash2, size: 14),
            onPressed: _selected.isEmpty ? null : () => unawaited(_removeSelected()),
            child: Text(t.common.deleteSelected(count: _selected.length)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final library = ref.watch(hongguoLibraryProvider);
    final account = ref.watch(hongguoAccountProvider);
    final shelf = ref.watch(hongguoAccountFavoritesProvider);
    final previewOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.hoverPreview));
    final inset = _insetOf(context);
    final filter = ref.watch(inlineFilterProvider(NavigationItem.hongguoFavorites));

    return PopScope(
      canPop: !_managing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _managing) _leaveManaging();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s6,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final narrow = _stacksToolbar(context, constraints.maxWidth);
                    final tabs = DsTabs<bool>(
                      value: _account,
                      onChanged: (account) => setState(() {
                        _account = account;
                        _managing = false;
                        _selected.clear();
                      }),
                      style: _kShelfTabsStyle,
                      tabs: [
                        DsTab<bool>(value: false, label: Text(t.hongguo.localTab)),
                        DsTab<bool>(value: true, label: Text(t.hongguo.accountTab)),
                      ],
                    );
                    final verbs = <Widget>[
                      if (!_account) ...[
                        DsButton(
                          size: DsSize.sm,
                          variant: DsButtonVariant.secondary,
                          leading: const DsIcon(DsIcons.refreshCw, size: 14),
                          onPressed: library.favorites.isEmpty || library.checking || _managing
                              ? null
                              : () => unawaited(ref.read(hongguoLibraryProvider.notifier).checkUpdates(force: true)),
                          child: Text(t.hongguo.favoriteCheck),
                        ),
                        if (library.favorites.isNotEmpty || _managing)
                          DsButton(
                            size: DsSize.sm,
                            variant: _managing ? DsButtonVariant.primary : DsButtonVariant.secondary,
                            leading: const DsIcon(DsIcons.listChecks, size: 14),
                            onPressed: () => _managing ? _leaveManaging() : setState(() => _managing = true),
                            child: Text(_managing ? t.common.manageDone : t.common.manage),
                          ),
                      ] else if (account.signedIn)
                        DsButton.icon(
                          variant: DsButtonVariant.secondary,
                          size: DsSize.sm,
                          icon: const DsIcon(DsIcons.refreshCw, size: 16),
                          semanticLabel: t.hongguo.refresh,
                          onPressed: shelf.loading
                              ? null
                              : () => unawaited(ref.read(hongguoAccountFavoritesProvider.notifier).refresh()),
                        ),
                      const LayoutToggle(),
                    ];
                    if (narrow) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: DsSpace.s6,
                        children: [
                          tabs,
                          Wrap(spacing: DsSpace.s6, runSpacing: DsSpace.s6, children: verbs),
                        ],
                      );
                    }
                    return Row(
                      spacing: DsSpace.s8,
                      children: [
                        Expanded(child: tabs),
                        ...verbs,
                      ],
                    );
                  },
                ),
                if (!_account)
                  Text(
                    _favoritesStatus(t, library),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
                  )
                else if (account.signedIn)
                  Text(
                    '${t.hongguo.cloudSourceLabel} · ${shelf.read ? shelf.items.length : '…'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _account && !account.signedIn
                ? const _SignInGate(message: '')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (filter != null)
                        InlineFilterBar(
                          word: filter,
                          onClear: () =>
                              ref.read(inlineFilterProvider(NavigationItem.hongguoFavorites).notifier).clear(),
                        ),
                      Expanded(child: _bodyGrid(context, library, shelf, previewOn, filter)),
                    ],
                  ),
          ),
          if (_managing && !_account) _manageBar(),
        ],
      ),
    );
  }

  Widget _bodyGrid(
    BuildContext context,
    HongguoLibraryState library,
    HongguoAccountListState<HongguoCloudFavorite> shelf,
    bool previewOn,
    String? filter,
  ) {
    final t = context.t;
    final local = !_account;
    final rawRows = local ? library.favorites : [for (final favorite in shelf.items) favorite.series];
    final shown = [
      for (final series in rawRows)
        if (inlineFilterKeeps(filter, [series.title, series.category])) series,
    ];
    final loading = !local && shelf.loading && shelf.items.isEmpty;
    final error = !local ? shelf.error : null;
    if (!loading && error == null && shown.isEmpty) {
      final hasFilter = filter != null && filter.isNotEmpty;
      return _ShelfEmpty(
        icon: hasFilter ? DsIcons.search : HongguoView.favorites.icon,
        title: hasFilter
            ? t.common.empty
            : (local ? t.hongguo.emptyFavoritesTitle : t.hongguo.accountFavoritesEmptyCloud),
        description: hasFilter
            ? t.hongguo.noResultsDescription
            : local
            ? t.hongguo.favoritesLocalEmpty
            : t.hongguo.accountFavoritesEmptyCloud,
        actions: [
          if (hasFilter)
            DsButton(
              variant: DsButtonVariant.primary,
              onPressed: () => ref.read(inlineFilterProvider(NavigationItem.hongguoFavorites).notifier).clear(),
              child: Text(t.hongguo.clearFilterAction),
            )
          else
            DsButton(
              variant: DsButtonVariant.primary,
              onPressed: () =>
                  openModuleLanding(context, ref, module: AppModule.hongguo, item: NavigationItem.hongguoFind),
              child: Text(t.hongguo.goFindDrama),
            ),
          if (!local)
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => unawaited(ref.read(hongguoAccountFavoritesProvider.notifier).refresh()),
              child: Text(t.hongguo.refresh),
            ),
        ],
      );
    }
    final watchedById = _watchedById(library.history);
    return _PosterGrid(
      key: PageStorageKey('hongguo-favorites-${local ? 'local' : 'cloud'}-$filter-${_managing ? 'm' : 'n'}'),
      items: shown,
      layoutOverride: _managing && local ? CardLayout.list : null,
      isLoading: loading,
      onLoadMore: () async {},
      error: shown.isEmpty ? error : null,
      onRetry: local ? null : () => unawaited(ref.read(hongguoAccountFavoritesProvider.notifier).refresh()),
      onRefresh: local ? null : () => ref.read(hongguoAccountFavoritesProvider.notifier).refresh(),
      refreshError: local ? null : shelf.error,
      emptyIcon: HongguoView.favorites.icon,
      emptyTitle: t.common.empty,
      itemBuilder: (context, series) {
        if (local && _managing) {
          return HongguoSeriesRow(
            series: series,
            trailing: DsCheckbox(
              value: _selected.contains(series.seriesId),
              semanticLabel: series.title,
              onChanged: (value) => setState(() {
                if (value ?? false) {
                  _selected.add(series.seriesId);
                } else {
                  _selected.remove(series.seriesId);
                }
              }),
            ),
          );
        }
        return HongguoCardMenu(
          series: series,
          onOpen: () => _openDetail(context, series),
          localFavorite: local,
          items: local
              ? const []
              : [
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.heart, fill: true),
                    label: Text(t.hongguo.cloudFavoriteRemove),
                    destructive: true,
                    onPressed: _cloudBusy.contains(series.seriesId) ? null : () => unawaited(_cloudRemove(series)),
                  ),
                ],
          child: local
              ? HongguoSeriesCard(
                  series: series,
                  favoritable: true,
                  preview: previewOn,
                  watched: watchedById[series.seriesId],
                  onOpen: () => _openDetail(context, series),
                )
              : HongguoSeriesCard(series: series, preview: previewOn, onOpen: () => _openDetail(context, series)),
        );
      },
      listItemBuilder: (context, series) {
        if (local) {
          return HongguoCardMenu(
            series: series,
            onOpen: _managing ? null : () => _openDetail(context, series),
            showOverlayMenuButton: false,
            child: Builder(
              builder: (rowContext) => HongguoSeriesRow(
                series: series,
                watched: watchedById[series.seriesId],
                note: hongguoFavoriteLine(t, library, series),
                withEpisodeCount: false,
                onOpen: _managing ? null : () => _openDetail(context, series),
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
                    : null,
                onMenu: _managing ? null : () => HongguoCardMenu.openMenu(rowContext),
              ),
            ),
          );
        }
        return HongguoCardMenu(
          series: series,
          onOpen: () => _openDetail(context, series),
          localFavorite: false,
          showOverlayMenuButton: false,
          items: [
            DsMenuItem(
              leading: const DsIcon(DsIcons.heart, fill: true),
              label: Text(t.hongguo.cloudFavoriteRemove),
              destructive: true,
              onPressed: _cloudBusy.contains(series.seriesId) ? null : () => unawaited(_cloudRemove(series)),
            ),
          ],
          child: Builder(
            builder: (rowContext) => HongguoSeriesRow(
              series: series,
              note:
                  shelf.items
                      .where((f) => f.series.seriesId == series.seriesId)
                      .map((f) => f.series.category)
                      .firstOrNull ??
                  series.category,
              onOpen: () => _openDetail(context, series),
              trailing: DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                icon: const DsIcon(DsIcons.x, size: 16),
                semanticLabel: t.hongguo.cloudFavoriteRemove,
                onPressed: _cloudBusy.contains(series.seriesId) ? null : () => unawaited(_cloudRemove(series)),
              ),
              onMenu: () => HongguoCardMenu.openMenu(rowContext),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 观看历史 History
// ---------------------------------------------------------------------------

final class _HistoryView extends ConsumerStatefulWidget {
  const _HistoryView();

  @override
  ConsumerState<_HistoryView> createState() => _HistoryViewState();
}

final class _HistoryViewState extends ConsumerState<_HistoryView> {
  bool _cloud = false;
  int _status = 0; // 0 all, 1 finished whole series, 2 watching
  bool _managing = false;
  final Set<String> _selected = {};

  void _leaveManaging() => setState(() {
    _managing = false;
    _selected.clear();
  });

  Future<void> _clearHistory() async {
    final t = context.t;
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

  Future<void> _removeSelected() async {
    if (_selected.isEmpty) return;
    final t = context.t;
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
    showDsToast(context: context, title: t.hongguo.historyRemove);
  }

  Future<void> _removeRow(String seriesId) async {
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
    ref.read(hongguoLibraryProvider.notifier).removeHistory(seriesId);
    showDsToast(context: context, title: t.hongguo.historyRemove);
  }

  List<Widget> _historyMenuItems(HongguoSeries series) {
    final t = context.t;
    return [
      DsMenuItem(
        leading: const DsIcon(DsIcons.trash2),
        label: Text(t.hongguo.historyRemove),
        destructive: true,
        onPressed: () => unawaited(_removeRow(series.seriesId)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final library = ref.watch(hongguoLibraryProvider);
    final account = ref.watch(hongguoAccountProvider);
    final cloud = ref.watch(hongguoAccountHistoryProvider);
    final previewOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.hoverPreview));
    final inset = _insetOf(context);
    final filter = ref.watch(inlineFilterProvider(NavigationItem.hongguoHistory));

    final localFiltered = [
      for (final row in library.history)
        if (_status == 0 || (_status == 1 ? row.completed : !row.completed))
          if (inlineFilterKeeps(filter, [row.title])) row,
    ];
    final cloudFiltered = [
      for (final row in cloud.items)
        if (inlineFilterKeeps(filter, [row.series.title, row.series.category])) row,
    ];

    return PopScope(
      canPop: !_managing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _managing) _leaveManaging();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s6,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final narrow = _stacksToolbar(context, constraints.maxWidth);
                    final tabs = DsTabs<bool>(
                      value: _cloud,
                      onChanged: (value) => setState(() {
                        _cloud = value;
                        _managing = false;
                        _selected.clear();
                      }),
                      style: _kShelfTabsStyle,
                      tabs: [
                        DsTab<bool>(value: false, label: Text(t.hongguo.localTab)),
                        DsTab<bool>(value: true, label: Text(t.hongguo.cloudSourceLabel)),
                      ],
                    );
                    final verbs = <Widget>[
                      if (!_cloud && library.history.isNotEmpty) ...[
                        if (_managing)
                          DsButton(
                            size: DsSize.sm,
                            variant: DsButtonVariant.primary,
                            onPressed: _leaveManaging,
                            child: Text(t.hongguo.historyManageDone),
                          )
                        else ...[
                          DsButton(
                            size: DsSize.sm,
                            variant: DsButtonVariant.secondary,
                            leading: const DsIcon(DsIcons.listChecks, size: 14),
                            onPressed: () => setState(() => _managing = true),
                            child: Text(t.hongguo.historyManage),
                          ),
                          DsButton(
                            size: DsSize.sm,
                            // A destructive verb wears the station's soft red,
                            // the clear-history rows of the other stations.
                            variant: DsButtonVariant.dangerSoft,
                            leading: const DsIcon(DsIcons.trash2, size: 14),
                            onPressed: () => unawaited(_clearHistory()),
                            child: Text(t.hongguo.historyClear),
                          ),
                        ],
                      ],
                      if (_cloud && account.signedIn)
                        DsButton.icon(
                          variant: DsButtonVariant.secondary,
                          size: DsSize.sm,
                          icon: const DsIcon(DsIcons.refreshCw, size: 16),
                          semanticLabel: t.hongguo.refresh,
                          onPressed: cloud.loading
                              ? null
                              : () => unawaited(ref.read(hongguoAccountHistoryProvider.notifier).refresh()),
                        ),
                      const LayoutToggle(),
                    ];
                    if (narrow) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: DsSpace.s6,
                        children: [
                          tabs,
                          Wrap(spacing: DsSpace.s6, runSpacing: DsSpace.s6, children: verbs),
                        ],
                      );
                    }
                    return Row(
                      spacing: DsSpace.s8,
                      children: [
                        Expanded(child: tabs),
                        ...verbs,
                      ],
                    );
                  },
                ),
                // The status filter as the station's choice strip — the video
                // station's history shelves, the regions' sub-partition row.
                if (!_cloud)
                  DsChoiceChips<int>(
                    value: _status,
                    semanticLabel: t.hongguo.filter,
                    onChanged: (status) => setState(() => _status = status),
                    options: [
                      DsChipOption(value: 0, label: Text(t.hongguo.filterAll)),
                      DsChipOption(value: 2, label: Text(t.hongguo.historyFilterWatching)),
                      DsChipOption(value: 1, label: Text(t.hongguo.historyFilterSeriesDone)),
                    ],
                  ),
              ],
            ),
          ),
          if (filter != null)
            InlineFilterBar(
              word: filter,
              onClear: () => ref.read(inlineFilterProvider(NavigationItem.hongguoHistory).notifier).clear(),
            ),
          Expanded(
            child: _cloud
                ? (!account.signedIn
                      ? const _SignInGate(message: '')
                      : _cloudBody(cloud, cloudFiltered, previewOn, filter))
                : _localBody(library, localFiltered, previewOn, filter),
          ),
          if (_managing && !_cloud)
            Container(
              decoration: BoxDecoration(
                color: DsTheme.colorsOf(context).surface,
                border: Border(top: BorderSide(color: DsTheme.colorsOf(context).border)),
              ),
              padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8 + MediaQuery.paddingOf(context).bottom),
              child: Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(
                    child: Text(
                      t.hongguo.historySelectedCount(count: _selected.length),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DsTheme.of(context).typography.caption
                          .copyWith(color: DsTheme.colorsOf(context).textMuted),
                    ),
                  ),
                  DsButton(
                    variant: DsButtonVariant.dangerSoft,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.trash2, size: 14),
                    onPressed: _selected.isEmpty ? null : () => unawaited(_removeSelected()),
                    child: Text(t.hongguo.historyManageDeleteCount(count: _selected.length)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _localBody(HongguoLibraryState library, List<HongguoWatchProgress> shown, bool previewOn, String? filter) {
    final t = context.t;
    if (shown.isEmpty) {
      final hasFilter = (filter != null && filter.isNotEmpty) || _status != 0;
      return _ShelfEmpty(
        icon: hasFilter ? DsIcons.search : HongguoView.history.icon,
        title: hasFilter ? t.common.empty : t.hongguo.emptyHistoryTitle,
        description: hasFilter ? t.hongguo.noResultsDescription : t.hongguo.historyLocalEmpty,
        actions: [
          if (hasFilter)
            DsButton(
              variant: DsButtonVariant.primary,
              onPressed: () {
                ref.read(inlineFilterProvider(NavigationItem.hongguoHistory).notifier).clear();
                setState(() => _status = 0);
              },
              child: Text(t.hongguo.clearFilterAction),
            )
          else
            DsButton(
              variant: DsButtonVariant.primary,
              onPressed: () =>
                  openModuleLanding(context, ref, module: AppModule.hongguo, item: NavigationItem.hongguoFind),
              child: Text(t.hongguo.goFindDrama),
            ),
        ],
      );
    }
    final seriesOf = {
      for (final row in shown)
        row.seriesId: HongguoSeries(
          seriesId: row.seriesId,
          title: row.title,
          cover: row.cover,
          episodeCount: row.episodeCount,
        ),
    };

    return _PosterGrid(
      key: PageStorageKey('hongguo-history-local-$_status-${filter ?? ''}-${_managing ? 'm' : 'n'}'),
      items: [for (final row in shown) seriesOf[row.seriesId]!],
      layoutOverride: _managing ? CardLayout.list : null,
      listBaseExtent: HongguoHistoryRow.baseExtent,
      onLoadMore: () async {},
      itemBuilder: (context, series) {
        final row = library.progressOf(series.seriesId)!;
        if (_managing) {
          return HongguoHistoryRow(
            series: series,
            episodeIndex: row.episodeIndex,
            positionMs: row.positionMs,
            fraction: row.completed ? 1.0 : row.fraction,
            completed: row.completed,
            trailing: DsCheckbox(
              value: _selected.contains(row.seriesId),
              semanticLabel: row.title,
              onChanged: (_) => setState(() {
                if (!_selected.remove(row.seriesId)) _selected.add(row.seriesId);
              }),
            ),
          );
        }
        return HongguoCardMenu(
          series: series,
          onOpen: () => _openDetail(context, series),
          items: _historyMenuItems(series),
          child: HongguoSeriesCard(
            series: series,
            preview: previewOn,
            watched: row,
            onOpen: () => _openDetail(context, series),
          ),
        );
      },
      listItemBuilder: (context, series) {
        final row = library.progressOf(series.seriesId)!;
        return HongguoCardMenu(
          series: series,
          onOpen: _managing ? null : () => _openDetail(context, series),
          showOverlayMenuButton: false,
          items: _historyMenuItems(series),
          child: Builder(
            builder: (rowContext) => HongguoHistoryRow(
              series: series,
              episodeIndex: row.episodeIndex,
              positionMs: row.positionMs,
              fraction: row.completed ? 1.0 : row.fraction,
              completed: row.completed,
              onOpen: _managing ? null : () => _openDetail(context, series),
              onResume: _managing
                  ? null
                  : () => _resumeHistoryRow(
                      context,
                      seriesId: row.seriesId,
                      vid: row.episodeVid,
                      index: row.episodeIndex,
                      positionMs: row.completed ? 0 : row.positionMs,
                    ),
              trailing: _managing
                  ? DsCheckbox(
                      value: _selected.contains(row.seriesId),
                      semanticLabel: row.title,
                      onChanged: (_) => setState(() {
                        if (!_selected.remove(row.seriesId)) _selected.add(row.seriesId);
                      }),
                    )
                  : null,
              onMenu: _managing ? null : () => HongguoCardMenu.openMenu(rowContext),
            ),
          ),
        );
      },
    );
  }

  Widget _cloudBody(
    HongguoAccountListState<HongguoCloudProgress> cloud,
    List<HongguoCloudProgress> shown,
    bool previewOn,
    String? filter,
  ) {
    final t = context.t;
    if (shown.isEmpty) {
      final hasFilter = filter != null && filter.isNotEmpty;
      return _ShelfEmpty(
        icon: hasFilter ? DsIcons.search : HongguoView.history.icon,
        title: hasFilter ? t.common.empty : t.hongguo.accountHistoryEmptyCloud,
        description: hasFilter ? t.hongguo.noResultsDescription : t.hongguo.accountHistoryEmptyCloud,
        actions: [
          if (hasFilter)
            DsButton(
              variant: DsButtonVariant.primary,
              onPressed: () => ref.read(inlineFilterProvider(NavigationItem.hongguoHistory).notifier).clear(),
              child: Text(t.hongguo.clearFilterAction),
            )
          else
            DsButton(
              variant: DsButtonVariant.primary,
              onPressed: () =>
                  openModuleLanding(context, ref, module: AppModule.hongguo, item: NavigationItem.hongguoFind),
              child: Text(t.hongguo.goFindDrama),
            ),
        ],
      );
    }
    final seriesByProgress = <HongguoCloudProgress, HongguoSeries>{for (final item in shown) item: item.series};
    return _PosterGrid(
      key: PageStorageKey('hongguo-history-cloud-${filter ?? ''}'),
      items: [for (final item in shown) seriesByProgress[item]!],
      listBaseExtent: HongguoHistoryRow.baseExtent,
      isLoading: cloud.loading && cloud.items.isEmpty,
      onLoadMore: () async {},
      itemBuilder: (context, series) {
        final item = _findCloud(shown, series.seriesId)!;
        final progress = HongguoWatchProgress(
          seriesId: series.seriesId,
          title: series.title,
          cover: series.cover,
          episodeIndex: item.episodeIndex + 1,
          episodeVid: item.episodeVid,
          positionMs: item.positionMs,
          durationMs: item.durationMs,
          completed: false,
          updatedAt: item.updatedAt,
          episodeCount: series.episodeCount,
        );
        return HongguoCardMenu(
          series: series,
          onOpen: () => _openDetail(context, series),
          items: [
            DsMenuItem(
              leading: const DsIcon(DsIcons.play),
              label: Text(t.hongguo.resumePlayVerb),
              onPressed: () => _resumeHistoryRow(
                context,
                seriesId: series.seriesId,
                vid: item.episodeVid,
                index: item.episodeIndex + 1,
                positionMs: item.positionMs,
              ),
            ),
          ],
          child: HongguoSeriesCard(
            series: series,
            watched: progress,
            preview: previewOn,
            onOpen: () => _openDetail(context, series),
          ),
        );
      },
      listItemBuilder: (context, series) {
        final item = _findCloud(shown, series.seriesId)!;
        return HongguoCardMenu(
          series: series,
          onOpen: () => _openDetail(context, series),
          showOverlayMenuButton: false,
          child: Builder(
            builder: (rowContext) => HongguoHistoryRow(
              series: series,
              episodeIndex: item.episodeIndex + 1,
              positionMs: item.positionMs,
              fraction: item.durationMs > 0 ? (item.positionMs / item.durationMs).clamp(0.0, 1.0) : null,
              onOpen: () => _openDetail(context, series),
              onResume: () => _resumeHistoryRow(
                context,
                seriesId: series.seriesId,
                vid: item.episodeVid,
                index: item.episodeIndex + 1,
                positionMs: item.positionMs,
              ),
              onMenu: () => HongguoCardMenu.openMenu(rowContext),
            ),
          ),
        );
      },
    );
  }

  HongguoCloudProgress? _findCloud(List<HongguoCloudProgress> items, String seriesId) {
    for (final item in items) {
      if (item.series.seriesId == seriesId) return item;
    }
    return null;
  }
}

// ---------------------------------------------------------------------------
// 账户预约 Reservations
// ---------------------------------------------------------------------------

final class _ReservationsView extends ConsumerStatefulWidget {
  const _ReservationsView();

  @override
  ConsumerState<_ReservationsView> createState() => _ReservationsViewState();
}

final class _ReservationsViewState extends ConsumerState<_ReservationsView> {
  bool _online = true;
  final ScrollController _wall = ScrollController();

  @override
  void dispose() {
    _wall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final account = ref.watch(hongguoAccountProvider);
    final state = ref.watch(hongguoReservationsProvider);
    final previewOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.hoverPreview));
    final inset = _insetOf(context);
    final sourceRows = _online ? state.online : state.upcoming;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow = _stacksToolbar(context, constraints.maxWidth);
              final tabs = DsTabs<bool>(
                value: _online,
                onChanged: (value) => setState(() => _online = value),
                style: _kShelfTabsStyle,
                tabs: [
                  DsTab<bool>(value: true, label: Text(t.hongguo.reservationsOnline), count: state.online.length),
                  DsTab<bool>(value: false, label: Text(t.hongguo.reservationsUpcoming), count: state.upcoming.length),
                ],
              );
              final refresh = DsButton.icon(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                icon: const DsIcon(DsIcons.refreshCw, size: 16),
                semanticLabel: t.hongguo.refresh,
                onPressed: state.loading
                    ? null
                    : () => unawaited(ref.read(hongguoReservationsProvider.notifier).refresh()),
              );
              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s8,
                  children: [
                    tabs,
                    Wrap(spacing: DsSpace.s8, children: [refresh, const LayoutToggle()]),
                  ],
                );
              }
              return Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(child: tabs),
                  refresh,
                  const LayoutToggle(),
                ],
              );
            },
          ),
        ),
        Expanded(
          child: !account.signedIn
              ? const _SignInGate(message: '')
              : sourceRows.isEmpty && !state.loading && state.error == null
              ? _ShelfEmpty(
                  icon: HongguoView.reservations.icon,
                  title: t.common.empty,
                  description: _online ? t.hongguo.reservationsOnlineEmpty : t.hongguo.reservationsUpcomingEmpty,
                  actions: [
                    DsButton(
                      variant: DsButtonVariant.primary,
                      onPressed: () => unawaited(ref.read(hongguoReservationsProvider.notifier).refresh()),
                      child: Text(t.hongguo.refresh),
                    ),
                  ],
                )
              : _PosterGrid(
                  key: PageStorageKey(_online ? 'hongguo-res-online' : 'hongguo-res-upcoming'),
                  scrollController: _wall,
                  items: [for (final row in sourceRows) row.series],
                  isLoading: state.loading && sourceRows.isEmpty,
                  onLoadMore: () async {},
                  error: state.error,
                  onRetry: () => ref.read(hongguoReservationsProvider.notifier).refresh(),
                  onRefresh: () => ref.read(hongguoReservationsProvider.notifier).refresh(),
                  refreshError: state.error,
                  emptyIcon: HongguoView.reservations.icon,
                  emptyTitle: t.common.empty,
                  itemBuilder: (context, series) {
                    final row = _findReservation(sourceRows, series.seriesId)!;
                    void openPreview() => unawaited(_openPreview(context, row));
                    return HongguoCardMenu(
                      series: series,
                      onOpen: openPreview,
                      openMenuLabel: t.hongguo.reservationPreviewOpen,
                      playable: row.online,
                      localFavorite: false,
                      child: HongguoSeriesCard(
                        series: series.copyWith(hot: row.publishText.isNotEmpty ? row.publishText : series.hot),
                        preview: previewOn,
                        onOpen: openPreview,
                      ),
                    );
                  },
                  listItemBuilder: (context, series) {
                    final row = _findReservation(sourceRows, series.seriesId)!;
                    void openPreview() => unawaited(_openPreview(context, row));
                    return HongguoCardMenu(
                      series: series,
                      onOpen: openPreview,
                      openMenuLabel: t.hongguo.reservationPreviewOpen,
                      playable: row.online,
                      localFavorite: false,
                      showOverlayMenuButton: false,
                      child: Builder(
                        builder: (rowContext) => HongguoSeriesRow(
                          series: series.copyWith(hot: row.publishText.isNotEmpty ? row.publishText : series.hot),
                          note: row.publishText.isNotEmpty
                              ? row.publishText
                              : (row.online ? t.hongguo.reservationsOnline : t.hongguo.reservationsUpcoming),
                          withEpisodeCount: row.series.episodeCount > 0,
                          onOpen: openPreview,
                          onMenu: () => HongguoCardMenu.openMenu(rowContext),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  HongguoCloudReservation? _findReservation(List<HongguoCloudReservation> rows, String id) {
    for (final row in rows) {
      if (row.series.seriesId == id) return row;
    }
    return null;
  }

  Future<void> _openPreview(BuildContext context, HongguoCloudReservation row) {
    return showHongguoReservationPreview(
      context,
      title: row.series.title,
      cover: row.series.cover,
      intro: row.series.intro,
      publishText: row.publishText,
      episodeCount: row.series.episodeCount,
      online: row.online,
      seriesId: row.series.seriesId,
    );
  }
}

// ---------------------------------------------------------------------------
// 我的 / 账户 Account
// ---------------------------------------------------------------------------

final class _AccountView extends ConsumerStatefulWidget {
  const _AccountView();

  @override
  ConsumerState<_AccountView> createState() => _AccountViewState();
}

final class _AccountViewState extends ConsumerState<_AccountView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final held = ref.read(hongguoAccountProvider);
      if (held.credentials != null && held.profile == null && !held.loading && held.error == null) {
        unawaited(ref.read(hongguoAccountProvider.notifier).refreshProfile());
      }
      if (held.signedIn) _ensureCloudShelvesRead();
    });
  }

  void _ensureCloudShelvesRead() {
    if (!mounted) return;
    final fav = ref.read(hongguoAccountFavoritesProvider);
    if (!fav.read && !fav.loading) unawaited(ref.read(hongguoAccountFavoritesProvider.notifier).refresh());
    final history = ref.read(hongguoAccountHistoryProvider);
    if (!history.read && !history.loading) unawaited(ref.read(hongguoAccountHistoryProvider.notifier).refresh());
    final res = ref.read(hongguoReservationsProvider);
    if (!res.read && !res.loading) unawaited(ref.read(hongguoReservationsProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(hongguoAccountProvider);
    ref.listen(hongguoAccountProvider.select<bool>((s) => s.signedIn), (previous, next) {
      if (previous != true && next) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _ensureCloudShelvesRead());
      }
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [Expanded(child: account.signedIn ? _signedInBody(context) : const Center(child: _LoginPanel()))],
    );
  }

  Widget _signedInBody(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final account = ref.watch(hongguoAccountProvider);
    final favorites = ref.watch(hongguoAccountFavoritesProvider);
    final cloud = ref.watch(hongguoAccountHistoryProvider);
    final reservations = ref.watch(hongguoReservationsProvider);
    final library = ref.watch(hongguoLibraryProvider);
    final profile = account.profile;
    final inset = _insetOf(context);

    String cloudCountText(int count, {required bool loading, required bool read}) =>
        loading || !read ? '${t.hongguo.cloudSourceLabel} …' : t.hongguo.sourceCloudCount(count: count);

    return SingleChildScrollView(
      key: const PageStorageKey('hongguo-account-profile'),
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s16,
            children: [
              DsCard(
                style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
                child: Row(
                  spacing: DsSpace.s12,
                  children: [
                    // profile has only id/nickname: initial color block avatar,
                    // never a fabricated avatar network URL.
                    DsAvatar(
                      initials: profile == null || profile.nickname.isEmpty ? 'HG' : avatarInitials(profile.nickname),
                      size: DsSize.lg,
                      toneIndex: DsAvatar.toneFor(profile?.id ?? ''),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: DsSpace.s4,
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(color: colors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    if (profile != null)
                      DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        icon: const DsIcon(DsIcons.copy, size: 16),
                        semanticLabel: t.hongguo.copyAccountId,
                        onPressed: () => unawaited(_copyId(context, profile.id)),
                      ),
                  ],
                ),
              ),
              // Vertical DsListSection of three DsListRow entries (G6): never
              // three narrow tiles truncating to "账…", and every entry goes
              // through openModuleLanding so shell sidebar/breadcrumb/bottom
              // bar/owner all stay in sync (A4).
              DsListSection(
                children: [
                  DsListRow(
                    leading: const DsIcon(DsIcons.heart),
                    title: Text(t.hongguo.localFavoritesLabel),
                    trailing: Text(
                      t.hongguo.sourceLocalCount(count: library.favorites.length),
                      maxLines: 1,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    showChevron: true,
                    onPressed: () => openModuleLanding(
                      context,
                      ref,
                      module: AppModule.hongguo,
                      item: NavigationItem.hongguoFavorites,
                    ),
                  ),
                  DsListRow(
                    leading: const DsIcon(DsIcons.history),
                    title: Text(t.hongguo.navHistory),
                    trailing: Text(
                      t.hongguo.sourceLocalCount(count: library.history.length),
                      maxLines: 1,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    showChevron: true,
                    onPressed: () =>
                        openModuleLanding(context, ref, module: AppModule.hongguo, item: NavigationItem.hongguoHistory),
                  ),
                  DsListRow(
                    leading: const DsIcon(DsIcons.calendarClock),
                    title: Text(t.hongguo.navReservations),
                    description: Text(
                      t.hongguo.cloudSourceLabel,
                      maxLines: 1,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    trailing: Text(
                      cloudCountText(
                        reservations.online.length + reservations.upcoming.length,
                        loading: reservations.loading,
                        read: reservations.read,
                      ),
                      maxLines: 1,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    showChevron: true,
                    onPressed: () => openModuleLanding(
                      context,
                      ref,
                      module: AppModule.hongguo,
                      item: NavigationItem.hongguoReservations,
                    ),
                  ),
                ],
              ),
              DsListSection(
                header: Text(t.hongguo.cloudSourceLabel),
                children: [
                  DsListRow(
                    leading: const DsIcon(DsIcons.heart),
                    title: Text(t.hongguo.accountFavoritesRefresh),
                    trailing: Text(
                      cloudCountText(favorites.items.length, loading: favorites.loading, read: favorites.read),
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    onPressed: favorites.loading
                        ? null
                        : () => unawaited(ref.read(hongguoAccountFavoritesProvider.notifier).refresh()),
                  ),
                  DsListRow(
                    leading: const DsIcon(DsIcons.history),
                    title: Text(t.hongguo.accountHistoryRefresh),
                    trailing: Text(
                      cloudCountText(cloud.items.length, loading: cloud.loading, read: cloud.read),
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    onPressed: cloud.loading
                        ? null
                        : () => unawaited(ref.read(hongguoAccountHistoryProvider.notifier).refresh()),
                  ),
                  DsListRow(
                    leading: const DsIcon(DsIcons.calendarClock),
                    title: Text(t.hongguo.reservationsRefresh),
                    trailing: Text(
                      cloudCountText(
                        reservations.online.length + reservations.upcoming.length,
                        loading: reservations.loading,
                        read: reservations.read,
                      ),
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    onPressed: reservations.loading
                        ? null
                        : () => unawaited(ref.read(hongguoReservationsProvider.notifier).refresh()),
                  ),
                  DsListRow(
                    leading: const DsIcon(DsIcons.logOut),
                    title: Text(t.hongguo.accountSignOut),
                    description: Text(t.hongguo.accountSignOutDesc),
                    destructive: true,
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
        ),
      ),
    );
  }

  Future<void> _copyId(BuildContext context, String id) async {
    final t = context.t;
    try {
      await Clipboard.setData(ClipboardData(text: id));
    } on Object {
      if (context.mounted) showDsToast(context: context, title: t.common.copyFailed, status: DsStatus.danger);
      return;
    }
    if (context.mounted) showDsToast(context: context, title: t.hongguo.copied);
  }
}

// ---------------------------------------------------------------------------
// 我的 Mine
// ---------------------------------------------------------------------------

enum _MineTab { history, favorites, reservations }

/// The official app's 我的 on every station but a TV's: the profile over the
/// three counts, the doors to downloads, the favorites check and the settings,
/// and 历史 · 收藏 · 预约 under one tab row — the three shelves' own bodies,
/// their chips and 管理 verbs intact. A TV keeps the account page's list.
final class _MineView extends ConsumerStatefulWidget {
  const _MineView();

  @override
  ConsumerState<_MineView> createState() => _MineViewState();
}

final class _MineViewState extends ConsumerState<_MineView> {
  _MineTab _tab = _MineTab.history;
  bool _loginOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final held = ref.read(hongguoAccountProvider);
      if (held.credentials != null && held.profile == null && !held.loading && held.error == null) {
        unawaited(ref.read(hongguoAccountProvider.notifier).refreshProfile());
      }
      if (held.signedIn) _ensureCloudShelvesRead();
    });
  }

  void _ensureCloudShelvesRead() {
    if (!mounted) return;
    final fav = ref.read(hongguoAccountFavoritesProvider);
    if (!fav.read && !fav.loading) unawaited(ref.read(hongguoAccountFavoritesProvider.notifier).refresh());
    final history = ref.read(hongguoAccountHistoryProvider);
    if (!history.read && !history.loading) unawaited(ref.read(hongguoAccountHistoryProvider.notifier).refresh());
    final res = ref.read(hongguoReservationsProvider);
    if (!res.read && !res.loading) unawaited(ref.read(hongguoReservationsProvider.notifier).refresh());
  }

  void _pick(_MineTab tab) => setState(() => _tab = tab);

  void _refreshCloud() {
    unawaited(ref.read(hongguoAccountFavoritesProvider.notifier).refresh());
    unawaited(ref.read(hongguoAccountHistoryProvider.notifier).refresh());
    unawaited(ref.read(hongguoReservationsProvider.notifier).refresh());
  }

  Future<void> _signOut() async {
    final t = context.t;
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
  }

  Future<void> _copyId(String id) async {
    final t = context.t;
    try {
      await Clipboard.setData(ClipboardData(text: id));
    } on Object {
      if (mounted) showDsToast(context: context, title: t.common.copyFailed, status: DsStatus.danger);
      return;
    }
    if (mounted) showDsToast(context: context, title: t.hongguo.copied);
  }

  void _openAppearance() => openSettingsSectionStandalone(context, ref, SettingsSection.theme);

  void _openSettings() => openSettingsSectionStandalone(context, ref, SettingsSection.hongguo);

  void _openDownloads() =>
      openModuleLanding(context, ref, module: AppModule.hongguo, item: NavigationItem.hongguoDownloads);

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final account = ref.watch(hongguoAccountProvider);
    ref.listen(hongguoAccountProvider.select<bool>((s) => s.signedIn), (previous, next) {
      if (previous != true && next) {
        // The login card folds itself away once it has done its work.
        if (_loginOpen) setState(() => _loginOpen = false);
        WidgetsBinding.instance.addPostFrameCallback((_) => _ensureCloudShelvesRead());
      }
    });
    final library = ref.watch(hongguoLibraryProvider);
    final reservations = ref.watch(hongguoReservationsProvider);
    final inset = _insetOf(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _kTheaterWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _head(context),
            Padding(
              padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, 0),
              child: DsTabs<_MineTab>(
                value: _tab,
                onChanged: _pick,
                style: _kShelfTabsStyle,
                tabs: [
                  DsTab<_MineTab>(
                    value: _MineTab.history,
                    label: Text(t.hongguo.mineHistory),
                    count: library.history.length,
                  ),
                  DsTab<_MineTab>(
                    value: _MineTab.favorites,
                    label: Text(t.hongguo.navFavorites),
                    count: library.favorites.length,
                  ),
                  DsTab<_MineTab>(
                    value: _MineTab.reservations,
                    label: Text(t.hongguo.theaterReservations),
                    count: account.signedIn ? reservations.online.length + reservations.upcoming.length : null,
                  ),
                ],
              ),
            ),
            Expanded(
              child: switch (_tab) {
                _MineTab.history => const _HistoryView(),
                _MineTab.favorites => const _FavoritesView(),
                _MineTab.reservations => const _ReservationsView(),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _head(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final account = ref.watch(hongguoAccountProvider);
    final library = ref.watch(hongguoLibraryProvider);
    final reservations = ref.watch(hongguoReservationsProvider);
    final profile = account.profile;
    final signedIn = account.signedIn;
    final reserved = reservations.online.length + reservations.upcoming.length;
    return Padding(
      padding: EdgeInsets.fromLTRB(_insetOf(context), DsSpace.s16, _insetOf(context), DsSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s12,
        children: [
          Row(
            spacing: DsSpace.s8,
            children: [
              // The profile carries only id and nickname: an initials disc,
              // never a fabricated avatar address.
              if (signedIn)
                DsAvatar(
                  initials: profile == null || profile.nickname.isEmpty ? 'HG' : avatarInitials(profile.nickname),
                  size: DsSize.lg,
                  toneIndex: DsAvatar.toneFor(profile?.id ?? ''),
                )
              else
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: colors.control),
                  child: DsIcon(DsIcons.circleUser, size: 24, color: colors.textMuted),
                ),
              Expanded(
                child: signedIn
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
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
                          if (profile != null)
                            DsPressable(
                              semanticLabel: t.hongguo.copyAccountId,
                              onPressed: () => unawaited(_copyId(profile.id)),
                              builder: (context, states, _) => Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: DsSpace.s4,
                                children: [
                                  Text(
                                    t.hongguo.accountIdValue(id: profile.id),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.typography.caption.copyWith(
                                      color: states.contains(WidgetState.hovered) ? colors.text : colors.textMuted,
                                    ),
                                  ),
                                  DsIcon(DsIcons.copy, size: 12, color: colors.textMuted),
                                ],
                              ),
                            )
                          else
                            Text(
                              t.hongguo.accountReading,
                              style: theme.typography.caption.copyWith(color: colors.textMuted),
                            ),
                        ],
                      )
                    : DsPressable(
                        semanticLabel: t.hongguo.mineTapToSignIn,
                        onPressed: () => setState(() => _loginOpen = !_loginOpen),
                        builder: (context, states, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              t.hongguo.mineTapToSignIn,
                              style: theme.typography.title.copyWith(
                                color: states.contains(WidgetState.hovered) ? colors.accentText : colors.text,
                              ),
                            ),
                            Text(
                              t.hongguo.mineSignInHint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.textMuted),
                            ),
                          ],
                        ),
                      ),
              ),
              if (signedIn) _MineMenu(onRefresh: _refreshCloud, onSignOut: () => unawaited(_signOut())),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                icon: const DsIcon(DsIcons.moon, size: 16),
                semanticLabel: t.hongguo.mineAppearance,
                onPressed: _openAppearance,
              ),
            ],
          ),
          if (!signedIn && _loginOpen)
            const _LoginPanel()
          else ...[
            Row(
              spacing: DsSpace.s8,
              children: [
                Expanded(
                  child: _MineStat(
                    count: library.favorites.length,
                    label: t.hongguo.navFavorites,
                    onTap: () => _pick(_MineTab.favorites),
                  ),
                ),
                Expanded(
                  child: _MineStat(
                    count: library.history.length,
                    label: t.hongguo.mineHistory,
                    onTap: () => _pick(_MineTab.history),
                  ),
                ),
                Expanded(
                  child: _MineStat(
                    count: signedIn ? reserved : null,
                    label: t.hongguo.theaterReservations,
                    onTap: () => _pick(_MineTab.reservations),
                  ),
                ),
              ],
            ),
            PlayerMoreTiles(
              tiles: [
                PlayerMoreTile(
                  icon: DsIcons.download,
                  label: t.navigation.hongguoDownloads,
                  color: PlayerMoreHues.download,
                  onTap: _openDownloads,
                ),
                PlayerMoreTile(
                  icon: DsIcons.refreshCw,
                  label: t.hongguo.mineCheckFavorites,
                  color: PlayerMoreHues.stats,
                  onTap: library.favorites.isEmpty || library.checking
                      ? null
                      : () => unawaited(ref.read(hongguoLibraryProvider.notifier).checkUpdates(force: true)),
                ),
                PlayerMoreTile(
                  icon: DsIcons.settings,
                  label: t.hongguo.mineSettings,
                  color: PlayerMoreHues.info,
                  onTap: _openSettings,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One count under the profile: the number over its shelf's name, and a tap
/// the same as that shelf's tab. A null count is not signed in — a dash, never
/// a zero that lies.
final class _MineStat extends StatelessWidget {
  const _MineStat({required this.count, required this.label, required this.onTap});

  final int? count;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsPressable(
      semanticLabel: '$label ${count?.toString() ?? '—'}',
      onPressed: onTap,
      builder: (context, states, _) => Container(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
        decoration: BoxDecoration(
          color: states.contains(WidgetState.hovered) ? colors.hover : colors.surface,
          borderRadius: BorderRadius.circular(DsSpace.s8),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            Text(count?.toString() ?? '—', style: theme.typography.title.copyWith(color: colors.accentText)),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// The profile row's `≡`: the cloud shelves' refresh, and the way out.
final class _MineMenu extends StatefulWidget {
  const _MineMenu({required this.onRefresh, required this.onSignOut});

  final VoidCallback onRefresh;
  final VoidCallback onSignOut;

  @override
  State<_MineMenu> createState() => _MineMenuState();
}

final class _MineMenuState extends State<_MineMenu> {
  final DsOverlayController _anchor = DsOverlayController();

  @override
  void dispose() {
    _anchor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return DsMenuAnchor(
      controller: _anchor,
      align: DsAlign.end,
      semanticLabel: t.common.more,
      items: [
        DsMenuItem(
          leading: const DsIcon(DsIcons.refreshCw, size: 16),
          label: Text(t.hongguo.mineCloudRefresh),
          onPressed: widget.onRefresh,
        ),
        const DsMenuDivider(),
        DsMenuItem(
          leading: const DsIcon(DsIcons.logOut, size: 16),
          label: Text(t.hongguo.accountSignOut),
          destructive: true,
          onPressed: widget.onSignOut,
        ),
      ],
      child: DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        icon: const DsIcon(DsIcons.ellipsis, size: 16),
        semanticLabel: t.common.more,
        onPressed: _anchor.toggle,
      ),
    );
  }
}

/// The sign-in gate on 收藏 / 历史 / 预约: title and button text differ, and
/// expanding reveals the width-capped login card with QR + phone tabs.
final class _SignInGate extends ConsumerStatefulWidget {
  const _SignInGate({required this.message});

  final String message;

  @override
  ConsumerState<_SignInGate> createState() => _SignInGateState();
}

final class _SignInGateState extends ConsumerState<_SignInGate> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (_open) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: DsSpace.s16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s8,
            children: [
              const _LoginPanel(),
              DsButton(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                onPressed: () => setState(() => _open = false),
                child: Text(t.hongguo.collapse),
              ),
            ],
          ),
        ),
      );
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DsSpace.s24),
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.circleUser),
          title: Text(t.hongguo.loginGateTitle),
          description: widget.message.isEmpty ? Text(t.hongguo.accountSignInDesc) : Text(widget.message),
          actions: [
            DsButton(
              variant: DsButtonVariant.primary,
              onPressed: () => setState(() => _open = true),
              child: Text(t.hongguo.signInNow),
            ),
          ],
        ),
      ),
    );
  }
}

/// The width-capped (max 420) login card shared by Account and `_SignInGate`:
/// QR tab and phone tab (phone API exists in the module: `HongguoPhoneSignIn`),
/// intrinsic-width refresh button and title distinct from button text.
final class _LoginPanel extends ConsumerWidget {
  const _LoginPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inset = _insetOf(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: inset),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: const _LoginCardInner()),
    );
  }
}

final class _LoginCardInner extends ConsumerStatefulWidget {
  const _LoginCardInner();

  @override
  ConsumerState<_LoginCardInner> createState() => _LoginCardInnerState();
}

final class _LoginCardInnerState extends ConsumerState<_LoginCardInner> {
  bool _phone = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsCard(
      style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s20)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s12,
        children: [
          Text(t.hongguo.loginGateTitle, style: theme.typography.title.copyWith(color: colors.text)),
          Text(
            _phone ? t.hongguo.accountPhoneToggle : t.hongguo.accountSignInDesc,
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          ),
          DsSegmentedControl<bool>(
            value: _phone,
            onChanged: (value) => setState(() => _phone = value),
            semanticLabel: t.hongguo.loginGateTitle,
            segments: [
              DsSegment(value: false, label: Text(t.hongguo.accountQrToggle)),
              DsSegment(value: true, label: Text(t.hongguo.accountPhoneToggle)),
            ],
          ),
          if (_phone) const HongguoPhoneSignIn() else const _QrLoginCard(),
        ],
      ),
    );
  }
}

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

  void _startPolling() {
    _poll ??= Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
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
        Center(
          child: session.qr != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(theme.radii.card),
                  child: Image(
                    image: MemoryImage(session.qr!.image),
                    width: 220,
                    height: 220,
                    fit: BoxFit.contain,
                    semanticLabel: t.hongguo.accountQrLabel,
                    errorBuilder: (context, _, _) => SizedBox(
                      width: 220,
                      height: 220,
                      child: Center(child: Text(t.hongguo.qrDataMalformed, textAlign: TextAlign.center)),
                    ),
                  ),
                )
              : const DsSkeleton.block(width: 220, height: 220),
        ),
        if (session.error != null)
          Text(
            session.error!,
            textAlign: TextAlign.center,
            style: theme.typography.caption.copyWith(color: colors.danger.text),
          )
        else
          Text(
            t.hongguo.accountQrLabel,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          ),
        // Intrinsic button width — never stretched to 1000px.
        Align(
          child: DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () {
              unawaited(ref.read(hongguoLoginSessionProvider.notifier).load());
              _startPolling();
            },
            child: Text(t.hongguo.accountQrRefresh),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 搜索 Search
// ---------------------------------------------------------------------------

final class _SearchView extends ConsumerStatefulWidget {
  const _SearchView({this.initialSearch});

  final String? initialSearch;

  @override
  ConsumerState<_SearchView> createState() => _SearchViewState();
}

final class _SearchViewState extends ConsumerState<_SearchView> {
  final TextEditingController _query = TextEditingController();
  HongguoGenre _genre = HongguoGenre.shortPlay;

  @override
  void initState() {
    super.initState();
    if (widget.initialSearch case final word? when word.trim().isNotEmpty) {
      _query.value = TextEditingValue(
        text: word,
        selection: TextSelection.collapsed(offset: word.length),
      );
      unawaited(ref.read(hongguoSearchProvider.notifier).search(word, genre: _genre));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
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

  void _searchWord(String word) {
    _query.text = word;
    _query.selection = TextSelection.collapsed(offset: word.length);
    unawaited(ref.read(hongguoSearchProvider.notifier).search(word, genre: _genre));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final state = ref.watch(hongguoSearchProvider);
    final controller = ref.read(hongguoSearchProvider.notifier);
    final watchedById = _watchedById(ref.watch(hongguoLibraryProvider.select((l) => l.history)));
    final previewOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.hoverPreview));
    final tv = ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv;
    final inset = _insetOf(context);

    final searchField = tv
        ? TvInputField(
            controller: _query,
            placeholder: t.hongguo.searchHint,
            semanticLabel: t.hongguo.searchHint,
            onChanged: controller.suggest,
            onSubmitted: (value) => unawaited(controller.search(value, genre: _genre)),
          )
        : DsSearchField(
            controller: _query,
            placeholder: t.hongguo.searchHint,
            semanticLabel: t.hongguo.searchHint,
            onChanged: controller.suggest,
            onSubmitted: (value) => unawaited(controller.search(value, genre: _genre)),
          );

    final genreTabs = DsTabs<HongguoGenre>(
      value: _genre,
      onChanged: (genre) {
        if (genre == _genre) return;
        setState(() => _genre = genre);
        if (state.query.isNotEmpty) unawaited(controller.search(state.query, genre: genre));
      },
      style: _kShelfTabsStyle,
      tabs: [for (final genre in HongguoGenre.values) DsTab(value: genre, label: Text(genre.label(t)))],
    );

    Widget resultsGrid() {
      return _PosterGrid(
        key: PageStorageKey('hongguo-search-${_genre.name}-${state.query}'),
        items: state.items,
        isLoading: state.loading,
        hasMore: state.hasMore,
        onLoadMore: controller.loadMore,
        error: state.error,
        onRetry: controller.retry,
        onRefresh: controller.retry,
        refreshError: state.error,
        emptyIcon: HongguoView.search.icon,
        emptyTitle: state.query.isEmpty ? t.hongguo.searchIdleTitle : t.common.empty,
        emptyDescription: state.query.isEmpty ? t.hongguo.searchIdleDescription : t.hongguo.noResultsDescription,
        itemBuilder: (context, series) => HongguoCardMenu(
          series: series,
          onOpen: () => _openDetail(context, series),
          child: HongguoSeriesCard(
            series: series,
            favoritable: true,
            preview: previewOn,
            watched: watchedById[series.seriesId],
            onOpen: () => _openDetail(context, series),
          ),
        ),
        listItemBuilder: (context, series) => HongguoCardMenu(
          series: series,
          onOpen: () => _openDetail(context, series),
          child: HongguoSeriesRow(
            series: series,
            watched: watchedById[series.seriesId],
            onOpen: () => _openDetail(context, series),
          ),
        ),
      );
    }

    Widget suggestionsBlock({required bool horizontal}) {
      if (state.suggestions.isEmpty) {
        if (state.suggestionError != null && horizontal) {
          return Text(
            t.hongguo.suggestOff,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
          );
        }
        return const SizedBox.shrink();
      }
      final chips = [
        for (final word in state.suggestions)
          DsChip(label: Text(word), selected: false, onChanged: (_) => _searchWord(word)),
      ];
      if (horizontal) {
        return SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: chips.length,
            separatorBuilder: (_, _) => const SizedBox(width: DsSpace.s8),
            itemBuilder: (context, index) => chips[index],
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          Text(
            t.hongguo.searchSuggestions,
            style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
          ),
          Wrap(spacing: DsSpace.s8, runSpacing: DsSpace.s8, children: chips),
        ],
      );
    }

    Widget historyWall({int? limit}) {
      final words = limit == null ? state.history : state.history.take(limit).toList();
      if (words.isEmpty) return const SizedBox.shrink();
      return SearchHistoryWall(
        title: t.hongguo.searchHistory,
        clearLabel: t.hongguo.searchHistoryClear,
        removeLabel: (word) => t.hongguo.searchHistoryRemove(word: word),
        words: words,
        onPick: _searchWord,
        onRemove: controller.removeHistory,
        onClear: controller.clearHistory,
      );
    }

    if (tv) {
      // TV two-pane workbench: left 290px TvInputField + genre + suggestions +
      // recent 8 history (naturally scrolling, never a 240px capped scrollbox),
      // right full result grid with a real LayoutToggle.
      return Padding(
        padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s16,
          children: [
            SizedBox(
              width: 290,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s12,
                  children: [searchField, genreTabs, suggestionsBlock(horizontal: false), historyWall(limit: 8)],
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s8,
                children: [
                  const Align(alignment: AlignmentDirectional.centerEnd, child: LayoutToggle()),
                  Expanded(child: resultsGrid()),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              // The field keeps the search pages' own measure — centred
              // under the 960 cap, not stretched edge to edge.
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: LiveWindow.content),
                  child: searchField,
                ),
              ),
              Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(child: genreTabs),
                  const LayoutToggle(),
                ],
              ),
              if (state.query.isNotEmpty) suggestionsBlock(horizontal: true),
            ],
          ),
        ),
        if (state.error != null && state.items.isNotEmpty) _ServiceHint(error: state.error!),
        Expanded(
          child: state.query.isEmpty
              ? SingleChildScrollView(
                  key: const PageStorageKey('hongguo-search-idle'),
                  padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DsSpace.s16,
                    children: [
                      suggestionsBlock(horizontal: false),
                      historyWall(),
                      Center(
                        child: Text(
                          t.hongguo.searchIdleDescription,
                          textAlign: TextAlign.center,
                          style: DsTheme.of(context).typography.caption
                              .copyWith(color: DsTheme.colorsOf(context).textSubtle),
                        ),
                      ),
                    ],
                  ),
                )
              : resultsGrid(),
        ),
      ],
    );
  }
}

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
