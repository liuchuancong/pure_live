import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:live_sites/live_sites.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/modules/live/areas/controllers/areas_controller.dart';
import 'package:pure_live/modules/live/areas/data/area_follow_repository.dart';
import 'package:pure_live/shared/shared.dart';

/// The areas page (the reference's `AreasPage`): the platforms' own
/// catalogues — one tab per platform, each loaded when its tab first
/// shows and kept while the app runs — beside the followed areas, the
/// segmented control switching between the two views.
final class AreasPage extends ConsumerStatefulWidget {
  /// The areas page.
  const AreasPage({super.key});

  @override
  ConsumerState<AreasPage> createState() => _AreasPageState();
}

final class _AreasPageState extends ConsumerState<AreasPage> with WidgetsBindingObserver {
  /// When the viewer last left the app, so a long absence refreshes on return.
  DateTime? _backgroundedAt;

  /// Whether a platform-display fallback is already waiting for the frame:
  /// one move per hidden selection, not one per build.
  bool _platformFallbackScheduled = false;

  static const Duration _resumeRefreshAfter = Duration(seconds: 15);

  /// One scroll controller per platform (the catalogue grid keeps each
  /// platform's place across tab switches); released with the page.
  final Map<String, ScrollController> _scrolls = {};

  /// The chosen parent category per platform — beside the scrolls, not
  /// inside the platform view's own state: the grid's storage bucket is
  /// keyed by platform *and* category, so the restored offset and the
  /// shown category must come back together when the tab does (a category
  /// kept here survives the view's rebuild; one kept there resets while
  /// the bucket hands the old offset to the "all" feed).
  final Map<String, String> _categories = {};

  String _categoryOf(String platform) => _categories[platform] ?? '';

  void _setCategory(String platform, String category) => _categories[platform] = category;

  /// The platform the followed shelf is filtered to ([kAllPlatforms] shows
  /// every one). Kept on the page, not in the shelf: flipping between the
  /// platform view and the shelf must not lose the filter.
  String _followedPlatform = kAllPlatforms;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final controller in _scrolls.values) {
      controller.dispose();
    }
    _scrolls.clear();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A desktop window that minimizes or is fully covered never reaches
    // `paused` — that is `hidden` there (and `hidden` precedes `paused` on
    // mobile, so the double stamp is harmless).
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _backgroundedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final away = _backgroundedAt == null ? Duration.zero : DateTime.now().difference(_backgroundedAt!);
      _backgroundedAt = null;
      if (away >= _resumeRefreshAfter) {
        // The lifecycle lands mid-frame at times: the refresh waits for the
        // frame's end, and a torn-down page does not reach the providers.
        unawaited(
          Future.microtask(() {
            // The state's own mounted: the microtask lands after the frame, and a
            // page already gone has nothing left to sync.
            if (!mounted) return;
            unawaited(ref.read(areasCatalogProvider.notifier).refresh(ref.read(areasSiteProvider)));
          }),
        );
      }
    }
  }

  ScrollController _scrollOf(String platform) => _scrolls[platform] ??= ScrollController();

  /// The shown platform was hidden in the settings while another one is
  /// still visible: move to the first visible one and load its catalogue,
  /// rather than leaving the hidden platform's areas behind an absent tab.
  void _schedulePlatformFallback() {
    if (_platformFallbackScheduled) return;
    _platformFallbackScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _platformFallbackScheduled = false;
      if (!mounted) return;
      final current = ref.read(areasSiteProvider);
      final visible = ref.read(areasCatalogProvider.notifier).platformIds();
      if (visible.isEmpty || visible.contains(current)) return;
      final next = visible.first;
      ref.read(areasSiteProvider.notifier).select(next);
      unawaited(ref.read(areasCatalogProvider.notifier).open(next));
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The catalogue never loads from inside its own build; the page asks,
    // and only for the platform the viewer is looking at.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(areasCatalogProvider.notifier).open(ref.read(areasSiteProvider)));
    });
    // A word from the toolbar searches this page's areas, which the
    // platform view carries.
    ref.listenManual(areasInlineSearchProvider, (_, word) {
      if (word != null) ref.read(areasViewProvider.notifier).select(AreasView.platform);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final platform = ref.watch(areasSiteProvider);
    final view = ref.watch(areasViewProvider);
    // The platform list and its order are settings this page follows live:
    // watching the notifier alone would leave the tabs stale until another
    // rebuild.
    ref
      ..watch(sitesDisplayProvider)
      ..watch(sitesOrderProvider);
    final ids = ref.watch(areasCatalogProvider.notifier).platformIds();
    // The platform list can change under an open page (the settings hide
    // the shown platform, or a backup restores another display set): move
    // to a visible one instead of showing areas behind an absent tab.
    if (ids.isNotEmpty && !ids.contains(platform)) _schedulePlatformFallback();
    final query = ref.watch(areasInlineSearchProvider);
    final inset = PageLayoutScope.insetOf(context);
    final views = DsSegmentedControl<AreasView>(
      segments: [
        DsSegment(value: AreasView.platform, label: Text(t.areas.viewPlatform)),
        DsSegment(value: AreasView.followed, label: Text(t.areas.viewFollowed)),
      ],
      value: view,
      onChanged: (picked) => ref.read(areasViewProvider.notifier).select(picked),
    );
    // The catalogue's tile form: the poster with the picture above its
    // name, or the row with the picture beside it. The areas page's own
    // pair of shapes, so the platform row adds no second layout switch.
    final tileLayout = ref.watch(areaLayoutProvider);
    // The tile layout switch in the feed pages' own shape: 16px glyphs
    // under a tooltip, the popular page's LayoutToggle look — the areas
    // pair of layouts bound to the areas preference.
    final layoutSwitch = DsTooltip(
      // The control already speaks its own label; the tip is for the
      // pointer, not a second thing to hear.
      excludeFromSemantics: true,
      message: t.common.layout,
      child: DsSegmentedControl<AreaCardLayout>(
        value: tileLayout,
        onChanged: (layout) => unawaited(ref.read(areaLayoutProvider.notifier).set(layout)),
        semanticLabel: t.common.layout,
        segments: [
          DsSegment(
            value: AreaCardLayout.tile,
            icon: const DsIcon(DsIcons.layoutGrid, size: 16),
            semanticLabel: t.areas.iconTop,
          ),
          DsSegment(
            value: AreaCardLayout.row,
            icon: const DsIcon(DsIcons.layoutList, size: 16),
            semanticLabel: t.areas.iconLeft,
          ),
        ],
      ),
    );
    // The platform tabs; the wide row keeps the platform wall chevron at
    // their end, the narrow toolbar leaves it to the page's menu.
    Widget? platformTabs({required bool withWall}) => view == AreasView.platform && ids.isNotEmpty
        ? PlatformTabRow(
            platforms: ids,
            current: platform,
            nameOf: _platformName,
            semanticLabel: t.areas.allAreas,
            // The catalogue's own layout switch is the page's, so the row
            // keeps its two controls here: the tabs and the platform wall.
            showLayoutToggle: false,
            showPlatformWall: withWall,
            // The panel's way to the hide/reorder setting.
            onManagePlatforms: () => openSettingsSectionStandalone(context, ref, SettingsSection.sitesDisplay),
            onChanged: (id) {
              ref.read(areasSiteProvider.notifier).select(id);
              unawaited(ref.read(areasCatalogProvider.notifier).open(id));
            },
          )
        : null;
    // The catalogue's reload: the shown platform's areas, asked again — the
    // popular page's head button, this page's own.
    final inPlatformView = view == AreasView.platform;
    // The followed view keeps its own empty/loading shapes, so only the
    // platform view's catalogue load greys this button. A missing catalogue
    // entry is not a load in progress: with every platform hidden the
    // selected id is the empty sentinel and no catalogue will ever answer —
    // `!= false` read that null as loading forever and disabled the one
    // button the empty state offers.
    final loadingCatalog =
        inPlatformView &&
        ids.isNotEmpty &&
        ref.watch(areasCatalogProvider.select((catalog) => catalog[platform]?.loading == true));
    void refreshCatalog() => unawaited(ref.read(areasCatalogProvider.notifier).refresh(ref.read(areasSiteProvider)));
    // One refresh verb for both views: the catalogue reloads its platform's
    // areas, the follow shelf re-reads the store.
    final refreshButton = DsTooltip(
      // The button already speaks its own label; the tip is for the
      // pointer, not a second thing to hear.
      excludeFromSemantics: true,
      message: t.common.refresh,
      child: DsButton.icon(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.common.refresh,
        loading: loadingCatalog,
        onPressed: loadingCatalog
            ? null
            : () {
                if (inPlatformView) {
                  refreshCatalog();
                } else {
                  ref.invalidate(followedAreasProvider);
                }
              },
        icon: const DsIcon(DsIcons.refreshCw, size: 16),
      ),
    );
    // The view verb: a square wearing the current view (antenna = platform,
    // heart = followed), a tap flipping to the other one — the head budgets
    // verbs by the square, so the choice dialog's two options live on one
    // button.
    final other = view == AreasView.platform ? t.areas.viewFollowed : t.areas.viewPlatform;
    final viewChoice = HeadVerb(
      // The mark names the destination beside the words that name it too:
      // off the platform view the row leads to the follow shelf's heart, and
      // off the shelf back to the platform's antenna.
      icon: view == AreasView.platform ? DsIcons.heart : DsIcons.antenna,
      label: other,
      onPressed: () => ref.read(areasViewProvider.notifier).select(
        view == AreasView.platform ? AreasView.followed : AreasView.platform,
      ),
    );
    final narrow = PageLayoutScope.isNarrow(context) || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;

    // The narrow followed shelf draws no toolbar of its own: its head verbs
    // sit in the page head, and the platform filter belongs to the shelf. An
    // empty 44px band reserved above it read as a blank strip at the top.
    final toolbarVisible = !narrow || inPlatformView || platformTabs(withWall: false) != null;
    // The head's direct verb is the refresh on every list page, so the
    // heads read the same; the view flip menus with the rest. The platform
    // switch rides the platform tabs' own wall chevron (narrow included),
    // and the layout switch moved into the funnel panels — the head no
    // longer repeats either with a second icon.
    final narrowActions = narrow ? <Widget>[refreshButton, viewChoice] : const <Widget>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (narrow)
          PageHeadActionsScope(owner: NavigationItem.zones, actions: narrowActions, child: const SizedBox.shrink()),
        if (toolbarVisible)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
            child: Builder(
              builder: (context) {
                // The shell decides how the page's width reads (PageLayoutScope):
                // a stacked toolbar hands the verbs to the head line and keeps
                // the tabs alone.
                if (narrow) {
                  final tabs = platformTabs(withWall: true);
                  if (tabs == null) {
                    return ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: inPlatformView ? _viewLabel(context) : const SizedBox.shrink(),
                    );
                  }
                  return ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Row(
                      spacing: DsSpace.s8,
                      children: [
                        Expanded(child: tabs),
                        DsTooltip(
                          excludeFromSemantics: true,
                          message: t.common.filter,
                          child: DsButton.icon(
                            variant: DsButtonVariant.secondary,
                            size: DsSize.sm,
                            semanticLabel: t.common.filter,
                            onPressed: () => unawaited(_openPlatformFilterPanel(context)),
                            icon: const DsIcon(DsIcons.listFilter, size: 16),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                final tabs = platformTabs(withWall: true);
                return ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    spacing: DsSpace.s12,
                    children: [
                      views,
                      if (tabs != null) Expanded(child: tabs) else const Spacer(),
                      layoutSwitch,
                      refreshButton,
                    ],
                  ),
                );
              },
            ),
          ),
        Expanded(
          child: view == AreasView.platform
              ? (ids.isEmpty
                    ? Center(
                        child: DsEmptyState(
                          icon: const DsIcon(DsIcons.antenna),
                          title: Text(t.areas.noPlatforms),
                          actions: [
                            DsButton(
                              variant: DsButtonVariant.secondary,
                              size: DsSize.sm,
                              leading: const DsIcon(DsIcons.antenna, size: 16),
                              onPressed: () =>
                                  openSettingsSectionStandalone(context, ref, SettingsSection.sitesDisplay),
                              child: Text(t.settings.sitesDisplay),
                            ),
                          ],
                        ),
                      )
                    : _PlatformAreas(
                        key: ValueKey('areas-$platform'),
                        platform: platform,
                        scrollController: _scrollOf(platform),
                        query: query,
                        category: _categoryOf(platform),
                        onCategoryChanged: (category) => setState(() => _setCategory(platform, category)),
                      ))
              : _FollowedAreas(
                  platformFilter: _followedPlatform,
                  onPlatformFilter: (id) => setState(() => _followedPlatform = id),
                ),
        ),
      ],
    );
  }

  String _platformName(String id) {
    final site = ref.watch(sitesProvider).getById(id);
    return site == null ? id : localizedSiteName(site);
  }

  /// What the narrow toolbar names when it has no platform tabs to show —
  /// only the platform catalogue reaches here: the followed view names
  /// itself in its own section header.
  Widget _viewLabel(BuildContext context) {
    final t = context.t;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        t.areas.viewPlatform,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: DsTheme.of(context).typography.body.copyWith(color: DsTheme.colorsOf(context).text),
      ),
    );
  }

  /// The platform view's narrow filter panel: the layout switch, the one
  /// filter that is a small closed set — the platform cut is the tab row
  /// behind it.
  Future<void> _openPlatformFilterPanel(BuildContext context) {
    final t = context.t;
    return showAppPanel<void>(
      context: context,
      builder: (_) => AppPanel(
        title: Text(t.common.filter),
        minChildHeight: 0,
        child: const DsListSection(children: [_AreaLayoutFilterRow()]),
      ),
    );
  }
}

/// The areas filter panels' layout row: the one filter that is a small
/// closed set, so it is drawn as a segmented choice rather than a picker
/// door. The areas page pairs its own tile/row shapes, not the feeds' pair.
final class _AreaLayoutFilterRow extends ConsumerWidget {
  const _AreaLayoutFilterRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final layout = ref.watch(areaLayoutProvider);
    return DsListRow(
      leading: DsIcon(layout == AreaCardLayout.tile ? DsIcons.layoutGrid : DsIcons.layoutList),
      title: Text(t.common.layoutName),
      trailing: DsSegmentedControl<AreaCardLayout>(
        value: layout,
        onChanged: (value) => unawaited(ref.read(areaLayoutProvider.notifier).set(value)),
        semanticLabel: t.common.layout,
        segments: [
          DsSegment(
            value: AreaCardLayout.tile,
            icon: const DsIcon(DsIcons.layoutGrid, size: 16),
            semanticLabel: t.areas.iconTop,
          ),
          DsSegment(
            value: AreaCardLayout.row,
            icon: const DsIcon(DsIcons.layoutList, size: 16),
            semanticLabel: t.areas.iconLeft,
          ),
        ],
      ),
    );
  }
}

/// How many areas one display page (a wide window's page, a narrow one's
/// block) holds: the tiles are small, so a page is two of the room feeds'.
const int _areaPageSize = 60;

/// One platform's areas catalogue: the platform's secondary category tabs
/// (the reference's category row) over the card grid. A category the
/// platform does not nest leaves the row away.
final class _PlatformAreas extends ConsumerStatefulWidget {
  const _PlatformAreas({
    required this.platform,
    required this.category,
    required this.onCategoryChanged,
    this.scrollController,
    this.query,
    super.key,
  });

  /// The platform whose areas show.
  final String platform;

  /// The kept controller of this platform's tab.
  final ScrollController? scrollController;

  /// The toolbar's word, when the page is searching its areas; null browses
  /// the catalogue by category.
  final String? query;

  /// The chosen parent category id, '' for every area — held by the page
  /// (one memory per platform), reported back through [onCategoryChanged].
  final String category;

  /// Reports a category the swipe or the chips chose.
  final ValueChanged<String> onCategoryChanged;

  @override
  ConsumerState<_PlatformAreas> createState() => _PlatformAreasState();
}

final class _PlatformAreasState extends ConsumerState<_PlatformAreas> {
  /// Moves the category tab one step, wrapping at both ends; a swipe left
  /// goes forward, a swipe right back.
  void _stepCategory(List<(String, String)> categories, int delta) {
    final order = ['', for (final (id, _) in categories) id];
    // A refresh can retire the stored category: step from '' then, as the
    // build's sanitize does — an unsanitized id indexes as -1 and the wrap
    // lands on an arbitrary chip.
    final current = order.contains(widget.category) ? widget.category : '';
    final index = order.indexOf(current);
    final next = order[(index + delta) % order.length];
    if (next == current) return;
    widget.onCategoryChanged(next);
  }

  @override
  void didUpdateWidget(_PlatformAreas oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Both feeds start at their head from here, not at the change's site:
    // the jump must land after the grid has swapped to the new feed's
    // storage key, or the synchronous jump of a chips press or a swipe
    // would file its zero under the feed being left and wipe the place
    // that feed remembered (the search word's jump is the same story — a
    // cleared word must not zero the browse feed it covers).
    if (oldWidget.category != widget.category) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (widget.scrollController?.hasClients ?? false)) widget.scrollController!.jumpTo(0);
      });
    } else if (oldWidget.query != widget.query && (widget.query?.isNotEmpty ?? false)) {
      // A new word starts its results at their head, as the room search's
      // feed does; a cleared word hands back to the browse feed, whose
      // own place the restore keeps.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (widget.scrollController?.hasClients ?? false)) widget.scrollController!.jumpTo(0);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final controller = ref.read(areasCatalogProvider.notifier);
    final catalog = ref.watch(areasCatalogProvider.select((map) => map[widget.platform]));
    final settings = ref.watch(browseSettingsProvider);
    final tileLayout = ref.watch(areaLayoutProvider);
    final followed = ref.watch(followedAreasProvider);
    final followedKeys = {for (final area in followed.areas) area.identityKey};
    final state = catalog ?? (areas: const <LiveArea>[], loading: true, error: null);
    // The platform's own nesting: first-seen order, unique parents.
    final categories = <(String, String)>[];
    for (final area in state.areas) {
      final id = area.parentAreaId;
      final name = area.parentAreaName;
      if (id == null || id.isEmpty || name == null || name.isEmpty) continue;
      if (!categories.any((category) => category.$1 == id)) categories.add((id, name));
    }
    final query = widget.query;
    final searching = query != null && query.isNotEmpty;
    final site = ref.watch(sitesProvider).getById(widget.platform);
    final platformName = site == null ? widget.platform : localizedSiteName(site);
    final inset = PageLayoutScope.insetOf(context);
    final category = categories.any((entry) => entry.$1 == widget.category) ? widget.category : '';
    // A search reads the whole platform catalogue, not only the shown
    // category: the word names the area the viewer wants, wherever the
    // platform nests it.
    final items = searching
        ? _matchingAreas(state.areas, query)
        : category.isEmpty
        ? state.areas
        : [
            for (final area in state.areas)
              if (area.parentAreaId == category) area,
          ];
    Widget cardBuilder(BuildContext context, LiveArea area) {
      final followed = followedKeys.contains(area.identityKey);
      void open() => unawaited(
        context.push(
          AreaRoomsRoute(platform: area.platform, areaId: area.areaId).location,
          extra: area,
        ),
      );
      // A store write that refuses says so (the rooms page's heart rule):
      // the heart must not pretend a press did nothing.
      Future<void> toggle() async {
        try {
          await ref.read(followedAreasProvider.notifier).toggle(area);
        } on Object {
          if (!context.mounted) return;
          showDsToast(context: context, title: context.t.areas.followFailed, status: DsStatus.danger);
        }
      }

      return DsContextMenuRegion(
        semanticLabel: context.t.common.more,
        items: _areaMenuItems(context, followed: followed, onOpen: open, onToggle: () => unawaited(toggle())),
        child: AreaCard(
          area: area,
          layout: tileLayout,
          onPressed: open,
          // The heart is the followed state, not an offer — the room card's
          // rule: an area the viewer does not follow says nothing there and
          // is followed from the card's menu instead.
          trailing: followed
              ? DsTooltip(
                  // The heart already speaks its own label; the tip is for
                  // the pointer, not a second thing to hear.
                  excludeFromSemantics: true,
                  message: context.t.areas.unfollow,
                  child: AreaFollowButton(followed: true, onPressed: () => unawaited(toggle())),
                )
              : null,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The page's own bar sits above the category tabs: the platform tabs
        // above belong to the page toolbar, and the feed's built-in bar would
        // otherwise appear below the second tab row. The four pixels stay
        // reserved so a refresh does not push the tabs down.
        Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: SizedBox(
            height: 4,
            child: state.loading && state.areas.isNotEmpty ? const RefreshProgressBar() : null,
          ),
        ),
        if (searching)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            // The toolbar's word as the kit's callout: what is being
            // searched and the way back to the catalogue.
            child: DsAlert(
              title: Text(context.t.areas.searchAt(platform: platformName, query: query)),
              action: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.x, size: 14),
                onPressed: () => ref.read(areasInlineSearchProvider.notifier).clear(),
                child: Text(context.t.areas.backToBrowse),
              ),
            ),
          )
        else if (categories.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            // The category filter as the kit's choice chips — they scroll
            // themselves and fade at the edges — with the count of the shown
            // category at the row's end.
            child: Row(
              spacing: DsSpace.s8,
              children: [
                Expanded(
                  child: DsChoiceChips<String>(
                    value: category,
                    semanticLabel: context.t.areas.categoriesFilter,
                    onChanged: (value) {
                      // The head jump is didUpdateWidget's, after the feed
                      // has swapped to its own storage key — a jump here
                      // would file the zero under the feed being left.
                      widget.onCategoryChanged(value);
                    },
                    options: [
                      DsChipOption(value: '', label: Text(context.t.areas.categoryAll)),
                      for (final (id, name) in categories) DsChipOption(value: id, label: Text(name)),
                    ],
                  ),
                ),
                Text(
                  context.t.areas.areaCount(count: items.length),
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
        Expanded(
          // A horizontal swipe changes the category tab: the reference's
          // category pager, without moving the platform's own tab.
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragEnd: searching || categories.isEmpty
                ? null
                : (details) {
                    final velocity = details.primaryVelocity ?? 0;
                    if (velocity.abs() < 240) return;
                    _stepCategory(categories, velocity < 0 ? 1 : -1);
                  },
            // The catalogue is whole in hand; the feed pages it the popular
            // page's way — a wide window by number, a narrow one appending
            // as the viewer reaches the end. A new category or word is a new
            // feed, starting on its first page. The storage key around the
            // grid is what makes the kept controller honest: keepScrollOffset
            // restores only through a PageStorageKey on the attach path, and
            // without one every platform switch lands back at the top. The
            // category rides in the key, so a feed's offset answers to its
            // own category — a jump the chips or the swipe made cannot
            // overwrite the "all" feed's remembered place. The searched
            // word rides too: a word's head start is its own bucket, and
            // leaving the search hands the browse feed its place back.
            child: KeyedSubtree(
              key: PageStorageKey('areas-${widget.platform}-${searching ? 'search-$query' : category}'),
              child: PagedCardGrid<LiveArea>(
                key: ValueKey('areas-${widget.platform}-$category-${searching ? query : ''}'),
                scrollController: widget.scrollController,
                items: items,
                pageSize: _areaPageSize,
                hasMore: false,
                showRefreshProgress: false,
                isLoading: state.loading,
                onLoadMore: () async {},
                crossSpacing: settings.crossSpacing,
                mainSpacing: settings.mainSpacing,
                aspectRatio: areaCardAspectRatio(tileLayout),
                // Poster tiles are small: their own measure fits several
                // across a window, while the row keeps the feed's card width.
                cardExtent: tileLayout == AreaCardLayout.tile ? kAreaTileDesignWidth : null,
                // A row card's icon and two lines need a phone's whole width;
                // two columns would overflow its own 3.4 ratio.
                oneColumnWhenCompact: tileLayout == AreaCardLayout.row,
                compactMainAxisExtent: tileLayout == AreaCardLayout.row ? kAreaRowDesignHeight : null,
                error: state.error?.message,
                onRetry: () => controller.refresh(widget.platform),
                // A pull reloads the catalogue; a failure keeps the areas and
                // is explained in the bar over them.
                onRefresh: () => controller.refresh(widget.platform),
                refreshError: state.error?.message,
                emptyIcon: searching ? DsIcons.searchX : DsIcons.grid2x2,
                emptyTitle: searching ? context.t.areas.searchEmpty : context.t.areas.noAreas,
                itemBuilder: cardBuilder,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The followed areas: the areas the viewer follows, the platform they
/// belong to named under each one; pressing the heart unfollows. The shelf
/// spans platforms, so its head carries a filter door into the platform wall
/// — the shelf had no platform cut of its own before, and a chip row would
/// not scale to the thirty-odd platforms the app ships.
final class _FollowedAreas extends ConsumerWidget {
  const _FollowedAreas({required this.platformFilter, required this.onPlatformFilter});

  /// The platform the shelf is filtered to; [kAllPlatforms] shows every one.
  final String platformFilter;

  /// Applies a platform pick from the filter panel.
  final ValueChanged<String> onPlatformFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final followed = ref.watch(followedAreasProvider);
    final settings = ref.watch(browseSettingsProvider);
    final tileLayout = ref.watch(areaLayoutProvider);
    if (!followed.ready) {
      return CardGrid<LiveArea>(
        items: const [],
        crossSpacing: settings.crossSpacing,
        mainSpacing: settings.mainSpacing,
        aspectRatio: areaCardAspectRatio(tileLayout),
        cardExtent: tileLayout == AreaCardLayout.tile ? kAreaTileDesignWidth : null,
        oneColumnWhenCompact: tileLayout == AreaCardLayout.row,
        compactMainAxisExtent: tileLayout == AreaCardLayout.row ? kAreaRowDesignHeight : null,
        isLoading: true,
        itemBuilder: (_, _) => const SizedBox.shrink(),
      );
    }
    if (followed.error case final error?) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.cloudOff),
          title: Text(t.common.loadFailed),
          description: Text(error),
          actions: [
            DsButton(
              onPressed: () {
                ref
                  ..invalidate(areaFollowRepositoryProvider)
                  ..invalidate(followedAreasProvider);
              },
              child: Text(t.common.retry),
            ),
          ],
        ),
      );
    }
    if (followed.areas.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.heart),
          title: Text(t.areas.followedEmpty),
          description: Text(t.areas.followedEmptyHint),
        ),
      );
    }
    // The platforms the shelf actually holds, in the order its areas come:
    // the filter offers only doors that lead somewhere.
    final platforms = <String>[];
    for (final area in followed.areas) {
      if (!platforms.contains(area.platform)) platforms.add(area.platform);
    }
    // A filter whose last area left falls back to the whole shelf rather
    // than showing an empty page nobody can explain.
    final filtered = platformFilter != kAllPlatforms && platforms.contains(platformFilter);
    final shown = filtered
        ? [
            for (final area in followed.areas)
              if (area.platform == platformFilter) area,
          ]
        : followed.areas;
    final caption = filtered
        ? '${_siteName(ref, platformFilter)} · ${t.areas.areaCount(count: shown.length)}'
        : t.areas.areaCount(count: shown.length);
    // A store write that refuses says so (the catalogue's heart rule). The
    // shelf is the one view that cannot browse back to the area, so a
    // landed removal hands an undo verb: the heart's press elsewhere is a
    // toggle (the room stays put), the shelf's press makes the card leave.
    Future<void> unfollow(LiveArea area) async {
      try {
        await ref.read(followedAreasProvider.notifier).remove(area.identityKey);
      } on Object {
        if (!context.mounted) return;
        showDsToast(context: context, title: context.t.areas.followFailed, status: DsStatus.danger);
        return;
      }
      if (!context.mounted) return;
      // The undo re-follows whole (add replaces, so a re-follow made from
      // the catalogue in the meantime cannot be undone away). The toast can
      // outlive this pane — the guard keeps a dead ref out of the verb.
      showDsToast(
        context: context,
        title: context.t.areas.unfollowedDone,
        actionLabel: context.t.common.undo,
        onAction: () {
          if (!context.mounted) return;
          unawaited(
            ref.read(followedAreasProvider.notifier).add(area).catchError((Object _) {
              if (context.mounted) {
                showDsToast(context: context, title: context.t.areas.followFailed, status: DsStatus.danger);
              }
            }),
          );
        },
      );
    }

    Widget cardBuilder(BuildContext context, LiveArea area) => _FollowedAreaCard(
      area: area,
      layout: tileLayout,
      onUnfollow: () => unawaited(unfollow(area)),
      onSelect: () => unawaited(
        context.push(
          AreaRoomsRoute(platform: area.platform, areaId: area.areaId).location,
          extra: area,
        ),
      ),
    );
    // The followed areas page like the catalogue: by number on a wide
    // window, appending on a narrow one. The section head names the view
    // and counts the areas the viewer follows.
    final inset = PageLayoutScope.insetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
          child: FeedSectionHeader(
            title: t.areas.viewFollowed,
            caption: caption,
            trailing: platforms.length > 1
                ? DsTooltip(
                    excludeFromSemantics: true,
                    message: t.common.filter,
                    child: DsButton.icon(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      semanticLabel: t.common.filter,
                      onPressed: () => unawaited(_openFilterPanel(context, ref, followed.areas, platforms)),
                      icon: const DsIcon(DsIcons.listFilter, size: 16),
                    ),
                  )
                : null,
          ),
        ),
        Expanded(
          // The same storage key the catalogue grid keeps: flipping to the
          // platform view and back restores the shelf's own place instead
          // of always relanding on page 1.
          child: KeyedSubtree(
            key: const PageStorageKey('areas-followed'),
            child: PagedCardGrid<LiveArea>(
              // The shelf's own slot: the grid files its pager page under it
              // next to the kept scroll offset, so flipping views restores
              // page and place together (the catalogue grid's same rule).
              // The platform cut rides in the key: a new filter starts its
              // own pager, while the storage key above still restores the
              // scroll place across view flips.
              key: ValueKey('areas-followed-${filtered ? platformFilter : 'all'}'),
              items: shown,
              pageSize: _areaPageSize,
              hasMore: false,
              isLoading: false,
              onLoadMore: () async {},
              crossSpacing: settings.crossSpacing,
              mainSpacing: settings.mainSpacing,
              aspectRatio: areaCardAspectRatio(tileLayout),
              cardExtent: tileLayout == AreaCardLayout.tile ? kAreaTileDesignWidth : null,
              oneColumnWhenCompact: tileLayout == AreaCardLayout.row,
              compactMainAxisExtent: tileLayout == AreaCardLayout.row ? kAreaRowDesignHeight : null,
              itemBuilder: cardBuilder,
            ),
          ),
        ),
      ],
    );
  }

  /// The shelf's filter panel: one door, the platform wall. A pick closes the
  /// wall (the wall's own rule) and lands on the page it filters.
  Future<void> _openFilterPanel(BuildContext context, WidgetRef ref, List<LiveArea> areas, List<String> platforms) {
    final t = context.t;
    final current = platforms.contains(platformFilter) ? platformFilter : kAllPlatforms;
    String nameOf(String id) => id == kAllPlatforms ? t.favorites.statusAll : _siteName(ref, id);
    return showAppPanel<void>(
      context: context,
      builder: (panelContext) => AppPanel(
        title: Text(t.common.filter),
        minChildHeight: 0,
        child: DsListSection(
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.earth),
              title: Text(t.common.platformName),
              detail: Text(nameOf(current)),
              showChevron: true,
              onPressed: () {
                // Close this panel before the wall opens: the wall is its own
                // picker, and its pick must land on the page rather than on a
                // row left behind a second sheet.
                Navigator.of(panelContext).pop();
                unawaited(
                  showPlatformPickerPanel(
                    context,
                    platforms: [kAllPlatforms, ...platforms],
                    current: current,
                    nameOf: nameOf,
                    iconOf: (id) =>
                        id == kAllPlatforms ? null : localizedSiteIcon(ref.read(sitesProvider).getById(id), size: 32),
                    onChanged: onPlatformFilter,
                    countOf: (id) =>
                        id == kAllPlatforms ? areas.length : areas.where((area) => area.platform == id).length,
                    onManagePlatforms: () => openSettingsSectionStandalone(context, ref, SettingsSection.sitesDisplay),
                  ),
                );
              },
            ),
            // A narrow shelf has no toolbar of its own, so the layout switch
            // lives here; a wide one keeps it beside the refresh, and this
            // panel then carries the platform cut alone.
            if (PageLayoutScope.isNarrow(context)) const _AreaLayoutFilterRow(),
          ],
        ),
      ),
    );
  }
}

/// A platform's display name from the app's site catalogue.
String _siteName(WidgetRef ref, String id) {
  final site = ref.read(sitesProvider).getById(id);
  return site == null ? id : localizedSiteName(site);
}

/// The followed area's card: the area card with an active heart that
/// unfollows on press.
final class _FollowedAreaCard extends StatelessWidget {
  const _FollowedAreaCard({required this.area, required this.layout, required this.onUnfollow, required this.onSelect});

  final LiveArea area;
  final AreaCardLayout layout;
  final VoidCallback onUnfollow;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return DsContextMenuRegion(
      semanticLabel: context.t.common.more,
      items: _areaMenuItems(context, followed: true, onOpen: onSelect, onToggle: onUnfollow),
      child: AreaCard(
        area: area,
        layout: layout,
        onPressed: onSelect,
        trailing: DsTooltip(
          // The heart already speaks its own label; the tip is for the
          // pointer, not a second thing to hear.
          excludeFromSemantics: true,
          message: context.t.areas.unfollow,
          child: AreaFollowButton(followed: true, onPressed: onUnfollow),
        ),
      ),
    );
  }
}

/// Areas of [areas] whose name, short name or parent category matches
/// [query]: every space-separated word must be found, case ignored, and
/// each area appears once.
List<LiveArea> _matchingAreas(Iterable<LiveArea> areas, String query) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
  if (words.isEmpty) return areas.toList();
  final seen = <String>{};
  return [
    for (final area in areas)
      if (words.every(
            (word) =>
                '${area.areaName} ${area.shortName ?? ''} ${area.parentAreaName ?? ''}'.toLowerCase().contains(word),
          ) &&
          seen.add(area.identityKey))
        area,
  ];
}

/// An area card's menu, the room card's in its own words: open the area's
/// rooms, then follow it or let it go.
List<Widget> _areaMenuItems(
  BuildContext context, {
  required bool followed,
  required VoidCallback onOpen,
  required VoidCallback onToggle,
}) {
  final t = context.t;
  return [
    DsMenuItem(leading: const DsIcon(DsIcons.grid2x2), label: Text(t.areas.open), onPressed: onOpen),
    DsMenuItem(
      leading: DsIcon(followed ? DsIcons.heartMinus : DsIcons.heartPlus),
      label: Text(followed ? t.areas.unfollow : t.areas.follow),
      destructive: followed,
      onPressed: onToggle,
    ),
  ];
}
