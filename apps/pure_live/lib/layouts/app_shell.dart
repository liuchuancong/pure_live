import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:dpad/dpad.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/app_switcher.dart';
import 'package:pure_live/layouts/desktop/sidebar_resizer.dart';
import 'package:pure_live/layouts/desktop/title_bar.dart';
import 'package:pure_live/layouts/mobile/liquid_glass.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_inline_search.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/layouts/tv/tv_page_shell.dart' show TvPageShell;
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart' show biliMusicSearchHandoffProvider;
import 'package:pure_live/modules/iptv/library/iptv_controller.dart' show iptvSearchHandoffProvider;
import 'package:pure_live/modules/live/areas/areas/areas_controller.dart' show areasInlineSearchProvider;
import 'package:pure_live/modules/live/favorites/search/favorites_inline_search.dart'
    show favoritesInlineSearchProvider;
import 'package:pure_live/modules/live/history/history.dart' show historySearchHandoffProvider;
import 'package:pure_live/modules/live/multiview/multiview.dart' show multiviewSearchHandoffProvider;
import 'package:pure_live/modules/live/popular/popular_controller.dart' show popularInlineSearchProvider;
import 'package:pure_live/modules/live/recorder/recorder.dart' show recorderSearchHandoffProvider;
import 'package:pure_live/modules/live/toolbox/toolbox_page.dart' show LogsSettingsButton;
import 'package:pure_live/modules/music/browse/search/music_search.dart' show musicSearchHandoffProvider;
import 'package:pure_live/shared/shared.dart';

// No `show` clause: a wrapped import is what the save-time import organizer
// kept breaking apart.

/// The width the navigation drawer opens to.
const double kNavigationDrawerWidth = 320;

/// The head's search field: comfortable at 320 wide, still readable at 160.
/// Below that the head shows the magnifier instead.
const double _kToolbarSearchWidth = 320;
const double _kToolbarSearchMinWidth = 160;

/// What a labelled verb's words add to its square on the head — a short
/// label's width. The budget it feeds gives the search field up first, so
/// the breadcrumb never loses its width to the buttons.
const double _kToolbarVerbLabelWidth = 96;

/// The folded rail's item: a 40px tile with a 24px icon — the header's module
/// mark and the rail's items read at one weight.
const DsSidebarItemStyle _collapsedItem = DsSidebarItemStyle(height: 40, iconSize: 24);

/// How many destinations a phone's bottom bar keeps; the platform guidance and
/// every common client agree on five.
const int _kMaxBottomTabs = 5;

/// The one shell: the width decides the navigation's shape, not the widget.
///
/// Wide, the sidebar holds the menu and the head line carries the breadcrumb;
/// narrow, the bottom bar holds the module's feeds, the drawer holds the rest,
/// and the same head line turns into the app bar with a menu button. The head
/// itself is one row in both shapes — breadcrumb (or the page's title), the
/// page's search, then the page's own verbs — so a page hands its actions to
/// the shell once and the shell puts them wherever it has room.
final class AppShell extends ConsumerStatefulWidget {
  /// The shell around [content].
  const AppShell({
    required this.content,
    required this.module,
    required this.selected,
    required this.onSelected,
    required this.onModuleSelected,
    required this.breadcrumb,
    required this.canBack,
    required this.onBack,
    required this.onForward,
    required this.canForward,
    required this.onBackToApp,
    required this.menuGroups,
    required this.menuValue,
    required this.onMenu,
    required this.expanded,
    required this.sidebarWidth,
    required this.onToggleSidebar,
    required this.onSidebarWidthChanged,
    this.settingsSection,
    this.homeMenuItems = kHomeMenuItems,
    this.badges = const {},
    this.tv = false,
    this.fullscreenContent = false,
    super.key,
  });

  /// Hides shell chrome (title bar, sidebar, breadcrumb, bottom bar) while
  /// keeping [content] mounted inside the exact same widget slot so embedded
  /// players (e.g. IPTV) enter and exit fullscreen without reparenting across
  /// [WindowClassScope]'s [LayoutBuilder].
  final bool fullscreenContent;

  /// The current screen.
  final Widget content;

  /// The module whose navigation the shell shows.
  final AppModule module;

  /// The selected destination.
  final NavigationItem selected;

  /// Fired when the viewer picks a destination from the phone's bars.
  final ValueChanged<NavigationItem> onSelected;

  /// Fired when the app switcher picks a module.
  final ValueChanged<AppModule> onModuleSelected;

  /// The where-am-I path the head shows.
  final Widget breadcrumb;

  /// Whether there is a destination behind the one on screen.
  final bool canBack;

  /// Fired by the title bar's back arrow and the phone's own back button.
  final VoidCallback onBack;

  /// Fired by the title bar's forward arrow.
  final VoidCallback onForward;

  /// Whether the trail has a destination ahead of the current one.
  final bool canForward;

  /// Leaves the settings surface for the app: the foot's own entry while the
  /// settings menu is what the sidebar shows.
  final VoidCallback onBackToApp;

  /// The sidebar's menu, one list per block; a divider separates the blocks.
  final List<List<Object>> menuGroups;

  /// The selected entry of the menu, when one is.
  final Object? menuValue;

  /// Fired when the viewer picks an entry.
  final ValueChanged<Object> onMenu;

  /// The section on screen while the settings surface is showing.
  final SettingsSection? settingsSection;

  /// The live home menu's visible entries in the viewer's order.
  final List<NavigationItem> homeMenuItems;

  /// Count badges the menu rows show at their end, keyed by destination.
  final Map<NavigationItem, int> badges;

  /// Whether the sidebar shows its labels (the expanded rail) or folds to
  /// icons with tooltips.
  final bool expanded;

  /// The sidebar's dragged width, when [expanded].
  final double sidebarWidth;

  /// Fired when the toggle button (or Ctrl+B) flips the sidebar.
  final VoidCallback onToggleSidebar;

  /// Fired with the width a drag (or the reset) produced.
  final ValueChanged<double> onSidebarWidthChanged;

  /// A TV build: the sidebar and pages are the same, but the toolbar's field
  /// is left out — a remote's arrows would move its caret instead of the
  /// focus — and the phone's bars never appear.
  final bool tv;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

final class _AppShellState extends ConsumerState<AppShell> {
  /// Whether a width drag is live: while it is, the sidebar's width follows the
  /// pointer at once instead of chasing it on the theme's motion.
  bool _resizing = false;

  /// The toolbar search's field, so Ctrl+K can put the caret in it from
  /// anywhere (the head's own magnifier opens the inline search instead).
  final FocusNode _searchFocus = FocusNode();

  /// The menu rows' focus nodes, one per destination and settings category,
  /// made the first time its row builds. A row keeps its node after it stops
  /// being the selection: a node handed on from row to row leaves every row it
  /// left still holding the focus highlight, so each visited row wore a ring
  /// as soon as the keyboard was used.
  final Map<Object, FocusNode> _rowFocus = {};

  /// The current menu row, the shell's rescue stop. It follows the selection
  /// when a route or dialog hands focus back to the shell with no focused
  /// child; TV opening focus belongs to the page content instead. A browsed
  /// page sitting in no menu row has no stop of its own.
  FocusNode? get _selectedFocus {
    final value = widget.menuValue;
    return value == null ? null : _rowFocusOf(value);
  }

  FocusNode _rowFocusOf(Object value) => _rowFocus.putIfAbsent(value, () => FocusNode(debugLabel: 'menu row $value'));

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_rescueFocus);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_rescueFocus);
    for (final node in _rowFocus.values) {
      node.dispose();
    }
    _searchFocus.dispose();
    super.dispose();
  }

  /// A TV build draws the rail and the page as two dpad regions — each keeps
  /// its own focus memory, and the beam walk crosses between them when an
  /// edge presses outward. The pointer builds pass the child through.
  Widget _tvRegion(String memoryKey, Widget child) =>
      widget.tv ? DpadRegion(memoryKey: memoryKey, child: child) : child;

  @override
  void didUpdateWidget(AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The toolbar search is the browsed page's own: leaving the page drops its
    // word, so a filter never waits behind another page or module. The drop
    // waits for the frame — a provider must not move while the tree builds.
    if (oldWidget.menuValue != widget.menuValue || oldWidget.module != widget.module) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _clearInlineSearches();
      });
    }
    if (oldWidget.menuValue != widget.menuValue) {
      // After the frame: the new row's node is attached by then.
      final from = oldWidget.menuValue;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _followSelection(from);
      });
    }
    // A drag that collapsed the sidebar took the strip with it, so its
    // end-of-drag report never arrives; the layout stops resizing here.
    if (!widget.expanded && oldWidget.expanded && _resizing) {
      _resizing = false;
    }
  }

  void _setResizing(bool resizing) {
    if (_resizing != resizing) setState(() => _resizing = resizing);
  }

  void _focusSearch() {
    // A head without a field (the phone's, or a desktop row too tight for it)
    // asks for the page's word in a panel rather than focusing nothing.
    if (_searchFocus.context == null) {
      final search = _pageSearch(context.t);
      if (search != null) unawaited(showPageInlineSearch(context, search: search));
      return;
    }
    _searchFocus.requestFocus();
  }

  /// Keeps the focus stop on the selection. A row picked by the pointer takes
  /// no focus of its own, so the stop would stay on the row selected before
  /// and the keyboard would resume from a page nobody is looking at. Only the
  /// row that just lost the selection hands its focus on: a stop elsewhere —
  /// a field, a control of the page — stays where the user put it.
  void _followSelection(Object? from) {
    final to = _selectedFocus;
    final previous = from == null ? null : _rowFocus[from];
    if (to == null || to.context == null || previous == null) return;
    if (!identical(FocusManager.instance.primaryFocus, previous)) return;
    to.requestFocus();
  }

  /// Puts the focus back on the current menu row when the shell's own focus
  /// scope is left without a stop (a room page popped, a dialog closed with
  /// nothing to restore). It never fights a real stop, another route's scope or
  /// a popup's.
  void _rescueFocus() {
    // TvPageShell owns the TV opening claim and reclaims content focus after a
    // route or empty-state change. Rescuing to the rail here would give the
    // same initial focus two owners; the rail remains reachable by D-pad.
    if (!mounted || widget.tv) return;
    final scope = FocusScope.of(context, createDependency: false);
    if (!identical(FocusManager.instance.primaryFocus, scope)) return;
    if (ModalRoute.isCurrentOf(context) != true) return;
    final selected = _selectedFocus;
    if (selected == null || selected.context == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
      final current = FocusManager.instance.primaryFocus;
      final now = FocusScope.of(context, createDependency: false);
      if (identical(current, now) && selected.context != null) {
        selected.requestFocus();
      }
    });
  }

  /// Drops every page's inline word: the three live slots' filters, the
  /// vod/huya/hongguo list filters, and any handoff word still waiting for
  /// a page that never came.
  void _clearInlineSearches() {
    ref.read(popularInlineSearchProvider.notifier).clear();
    ref.read(areasInlineSearchProvider.notifier).clear();
    ref.read(favoritesInlineSearchProvider.notifier).clear();
    for (final page in const [
      NavigationItem.vod,
      NavigationItem.vodRegions,
      NavigationItem.vodRankings,
      NavigationItem.vodPgc,
      NavigationItem.vodPersonal,
      NavigationItem.vodDownloads,
      NavigationItem.vodLocal,
      NavigationItem.huyaHome,
      NavigationItem.huyaDownloads,
      NavigationItem.hongguoHome,
      NavigationItem.hongguoFind,
      NavigationItem.hongguoRank,
      NavigationItem.hongguoFavorites,
      NavigationItem.hongguoHistory,
    ]) {
      ref.read(inlineFilterProvider(page).notifier).clear();
    }
    ref.read(historySearchHandoffProvider.notifier).take();
    ref.read(recorderSearchHandoffProvider.notifier).take();
    ref.read(multiviewSearchHandoffProvider.notifier).take();
    ref.read(iptvSearchHandoffProvider.notifier).take();
    ref.read(musicSearchHandoffProvider.notifier).take();
    ref.read(biliMusicSearchHandoffProvider.notifier).take();
  }

  /// The toolbar search of the page being browsed — its hint and where the word
  /// goes — or null when the page has no list of its own to search.
  ({String hint, void Function(String word) take})? _pageSearch(Translations t) {
    // The menu's value can also be a settings category; only a page has a list
    // to narrow.
    final page = widget.menuValue;
    if (page is! NavigationItem) return null;
    return pageInlineSearch(ref, t, widget.module, page, openPage: widget.onMenu);
  }

  /// One entry of either menu as the same sidebar row: a module destination or
  /// a settings category.
  Widget _menuItem(Translations t, Object value) {
    final row = switch (value) {
      final NavigationItem item => DsSidebarItem<Object>(
        key: ValueKey(item),
        value: item,
        // The collapsed rail turns a count into a dot - the kit's own
        // reading of a number in a slot one icon wide. The number is the
        // point, so the folded rail wears the bubble on the icon instead,
        // and the count slot stays for the expanded rail's own figures.
        leading: widget.expanded ? DsIcon(item.icon) : _badgeIcon(item),
        label: Text(item.label(t)),
        count: widget.expanded ? widget.badges[item] : null,
        countSemanticLabel: widget.expanded ? _badgeLabel(t, item) : null,
        style: widget.expanded ? null : _collapsedItem,
        focusNode: _rowFocusOf(item),
        autofocus: !widget.tv && item == widget.menuValue,
      ),
      // A settings category: the rail lists these first, and the content area
      // shows the chosen one's page.
      final String category => DsSidebarItem<Object>(
        key: ValueKey(category),
        value: category,
        leading: DsIcon(settingsGroupIcon(category)),
        label: Text(settingsGroupLabel(t, category)),
        style: widget.expanded ? null : _collapsedItem,
        focusNode: _rowFocusOf(category),
        autofocus: !widget.tv && category == widget.menuValue,
      ),
      _ => const SizedBox.shrink(),
    };
    return row;
  }

  /// The lead above a menu block: the plain divider between blocks, nothing
  /// above the first one.
  Widget? _groupLead(int index) => index > 0 ? const SidebarDivider() : null;

  void _footerChanged(Object value) {
    if (widget.settingsSection == null) {
      widget.onMenu(value);
    } else {
      widget.onBackToApp();
    }
  }

  /// The phone's bar carries the module's feeds. A page below them — a tool,
  /// history, settings — is not a tab. The order is the rail's own: the
  /// station's surfaces lead and the search follows — search first read as
  /// a different app on the same phone as the desktop's rail.
  List<NavigationItem> _bottomTabs() => switch (widget.module) {
    AppModule.live =>
      (widget.homeMenuItems.isEmpty ? kHomeMenuItems : widget.homeMenuItems).take(_kMaxBottomTabs).toList(),
    AppModule.iptv => const [NavigationItem.channels, NavigationItem.iptvSources, NavigationItem.iptvRecent],
    AppModule.vod => const [
      NavigationItem.vod,
      NavigationItem.vodRankings,
      NavigationItem.vodRegions,
      NavigationItem.vodPgc,
      NavigationItem.vodSearch,
    ],
    AppModule.huya => const [
      NavigationItem.huyaHome,
      NavigationItem.huyaChannels,
      NavigationItem.huyaRank,
      NavigationItem.huyaSearch,
    ],
    // The music module's feeds lead the phone's bar — the day's shelves, the
    // plaza, the charts — and the two shelves the viewer plays from most
    // close it; the device's files, the downloads and the console stay in
    // the drawer.
    AppModule.music => const [
      NavigationItem.musicDiscover,
      NavigationItem.musicSonglist,
      NavigationItem.musicToplist,
      NavigationItem.musicFavourite,
      NavigationItem.musicRecent,
    ],
    AppModule.biliMusic => const [
      NavigationItem.biliMusicHome,
      NavigationItem.biliMusicSonglists,
      NavigationItem.biliMusicRecent,
      NavigationItem.biliMusicDownloads,
      NavigationItem.biliMusicLocal,
    ],
    AppModule.hongguo => const [
      NavigationItem.hongguoHome,
      NavigationItem.hongguoFind,
      NavigationItem.hongguoRank,
      NavigationItem.hongguoFavorites,
      NavigationItem.hongguoSearch,
    ],
  };

  /// The icon with the destination's badge riding its shoulder — the
  /// favorites count where a slot cannot name it: the phone bar's tab and
  /// the folded rail. The bubble sits inside the icon's own box: the chrome
  /// around these slots clips its children, and a bubble pushed past the
  /// icon's edge was cut down to the sliver that overlapped, reading as a
  /// bare dot.
  Widget _badgeIcon(NavigationItem item) {
    final count = widget.badges[item];
    if (count == null || count <= 0) return DsIcon(item.icon);
    return SizedBox(
      width: 28,
      height: 28,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          DsIcon(item.icon),
          PositionedDirectional(
            top: 0,
            end: 0,
            // The count's context rides along here too: the kit's own
            // Semantics would read a bare number where the folded rail has
            // no label beside it to carry the meaning.
            child: DsCount(
              count,
              style: const DsCountStyle(minSize: 15, padding: EdgeInsets.symmetric(horizontal: DsSpace.s4)),
              semanticLabel: _badgeLabel(context.t, item),
            ),
          ),
        ],
      ),
    );
  }

  /// What the badge's number counts, for screen readers — the follows' own
  /// rooms, the shelf's new episodes.
  String? _badgeLabel(Translations t, NavigationItem item) => switch (widget.badges[item]) {
    final count? when item == NavigationItem.favorites => t.favorites.followCount(count: count),
    final count? => t.hongguo.favoriteAdded(count: count),
    null => null,
  };

  /// One menu block as the drawer shows it: the live home block is the
  /// navigation setting's list, a block made entirely of tools follows the
  /// tool-order setting, and every other block keeps the registry's order.
  List<NavigationItem> _menuItems(List<NavigationItem> block, List<NavigationItem> toolOrder) {
    if (widget.module == AppModule.live && block.every(kHomeMenuItems.contains)) {
      return widget.homeMenuItems.isEmpty ? kHomeMenuItems : widget.homeMenuItems;
    }
    if (block.isNotEmpty && block.every(toolOrder.contains)) {
      return [
        for (final item in toolOrder)
          if (block.contains(item)) item,
      ];
    }
    return block;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final size = MediaQuery.sizeOf(context);
    final device = ref.watch(adaptiveDeviceProvider);
    final shellLayout = ShellLayoutFacts.resolve(
      window: size,
      device: device,
      tv: widget.tv,
      sidebarExpanded: widget.expanded,
      requestedSidebarWidth: widget.sidebarWidth,
    );
    final narrow = shellLayout.narrow;
    // The resizer lives in the wide build only: a narrow frame cannot have a
    // live drag, and a drag that died with the wide branch never reported its
    // end — drop the flag here so the next wide frame does not come back with
    // the sidebar stuck on reduced motion.
    if (narrow && _resizing) _resizing = false;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final wallpaper = BackgroundActiveScope.isActiveOf(context);
    final chrome = wallpaper ? colors.surface.withValues(alpha: 0.82) : colors.surface;
    final rail = wallpaper ? colors.sidebar.withValues(alpha: 0.86) : colors.sidebar;
    final sidebarStyle = DsSidebarStyle(
      width: shellLayout.sidebarWidth,
      collapsedWidth: 64,
      background: wallpaper ? colors.sidebar.withValues(alpha: 0.78) : null,
    );
    final sidebarWidth = sidebarStyle.width!;
    final headWidth = shellLayout.headWidth;
    final pageSearch = _pageSearch(t);
    final pageInset = shellLayout.page.inset;
    final pageNarrow = shellLayout.page.toolbarStacked;
    // A page instance hands its verbs up instead of drawing them (see
    // PageHeadActionsScope); the shell only budgets and places them.
    ref.watch(pageHeadActionsProvider);
    final verbs = pageNarrow
        ? ref.read(pageHeadActionsProvider.notifier).actionsFor(widget.selected)
        : const <Widget>[];
    final logsGear = widget.module == AppModule.live && widget.selected == NavigationItem.logs;
    final themeToggle = !WindowChromeState.drawsStrip;
    // The head shows its first verb as a square and folds the rest into the
    // ⋮ menu — four squares in a row read as clutter, and the menu's rows
    // carry the words the squares cannot.
    final maxDirectVerbs = narrow ? 1 : 2;
    final directVerbCount = math.min(maxDirectVerbs, verbs.length);
    final hasOverflow = verbs.length > directVerbCount;
    // A verb the page hands as a button with words on it — not a HeadVerb
    // square — is as wide as its label: the words are budgeted too, or a head
    // that fits on paper squeezes the breadcrumb under the labelled buttons.
    final labeledVerbs = verbs.take(directVerbCount).where((verb) => verb is! HeadVerb).length;
    final reserve =
        directVerbCount * 48.0 +
        labeledVerbs * _kToolbarVerbLabelWidth +
        (hasOverflow ? 48.0 : 0.0) +
        // The gear sits only in the live module's logs page; other modules
        // render their own logs page without it, and the budget matches
        // what the head actually draws (logsGear above).
        (logsGear ? 44.0 : 0.0) +
        (WindowChromeState.drawsStrip ? 0.0 : 48.0);
    final searchFieldWidth = math.min(_kToolbarSearchWidth, headWidth - 32 - 180 - reserve);
    final showField =
        !narrow &&
        !widget.tv &&
        widget.settingsSection == null &&
        pageSearch != null &&
        searchFieldWidth >= _kToolbarSearchMinWidth;

    Widget searchButton() => DsTooltip(
      excludeFromSemantics: true,
      message: t.navigation.search,
      child: DsButton.icon(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.navigation.search,
        onPressed: () => unawaited(showPageInlineSearch(context, search: pageSearch!)),
        icon: const DsIcon(DsIcons.search, size: 16),
      ),
    );
    final searchButtonShown = !widget.tv && widget.settingsSection == null && pageSearch != null && !showField;
    Widget withPageLayout(Widget child) => PageLayoutScope(layout: shellLayout.page, child: child);

    final shortcuts = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.keyB, control: true): widget.onToggleSidebar,
      const SingleActivator(LogicalKeyboardKey.keyB, meta: true): widget.onToggleSidebar,
      const SingleActivator(LogicalKeyboardKey.keyK, control: true): _focusSearch,
      const SingleActivator(LogicalKeyboardKey.keyK, meta: true): _focusSearch,
      const SingleActivator(LogicalKeyboardKey.comma, control: true): () => widget.onMenu(NavigationItem.settings),
      const SingleActivator(LogicalKeyboardKey.comma, meta: true): () => widget.onMenu(NavigationItem.settings),
      // The trail the title bar's arrows walk, from the keyboard: the
      // back/forward chord desktop viewers already carry.
      if (widget.canBack) const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): widget.onBack,
      if (widget.canForward) const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): widget.onForward,
    };

    if (narrow) {
      final tabs = _bottomTabs();
      final atTab = tabs.contains(widget.selected);
      final glassPolicy = ref.watch(liveGlassPolicyProvider);
      final glass = glassPolicy.enabled;
      final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
      final navBar = DsBottomNav<NavigationItem?>(
        variant: DsBottomNavVariant.bar,
        style: glass ? const DsBottomNavStyle(background: Color(0x00000000)) : null,
        value: atTab ? widget.selected : null,
        onChanged: (item) {
          if (item != null) widget.onSelected(item);
        },
        items: [
          for (final item in tabs)
            DsBottomNavItem<NavigationItem?>(
              value: item,
              icon: _badgeIcon(item),
              label: Text(item.label(t)),
              semanticLabel: item.label(t),
            ),
        ],
      );
      final scaffold = Scaffold(
        extendBody: glass && !widget.fullscreenContent,
        // Full-screen video sits on the stage's own black — the same token
        // the player chrome wears, not a theme colour.
        backgroundColor: widget.fullscreenContent
            ? OnVideoColors.ground
            : wallpaper
            ? const Color(0x00000000)
            : colors.canvas,
        appBar: widget.fullscreenContent
            ? null
            : AppBar(
                automaticallyImplyLeading: false,
                backgroundColor: chrome,
                surfaceTintColor: const Color(0x00000000),
                elevation: 0,
                leading: atTab
                    ? Builder(
                        builder: (context) => IconButton(
                          tooltip: t.common.openNavigation,
                          onPressed: () => Scaffold.of(context).openDrawer(),
                          icon: DsIcon(DsIcons.menu, size: 20, color: colors.text),
                        ),
                      )
                    : IconButton(
                        // Without trail history (a cold start deep-linked
                        // straight onto this page) the verb is really "go to
                        // the first tab", so the label names that tab instead
                        // of a back that does not exist.
                        tooltip: widget.canBack ? t.common.back : tabs.first.label(t),
                        onPressed: widget.canBack ? widget.onBack : () => widget.onSelected(tabs.first),
                        icon: DsIcon(DsIcons.arrowLeft, size: 20, color: colors.text),
                      ),
                title: atTab
                    ? Text(
                        widget.selected.label(t),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.title.copyWith(color: colors.text),
                      )
                    : withPageLayout(widget.breadcrumb),
                centerTitle: false,
                actions: [
                  if (searchButtonShown) ...[searchButton(), const SizedBox(width: DsSpace.s8)],
                  if (verbs.isNotEmpty) ...[
                    PageHeadActionsOverflow(actions: verbs, maxDirect: maxDirectVerbs),
                    const SizedBox(width: DsSpace.s8),
                  ],
                  if (logsGear) ...[const LogsSettingsButton(), const SizedBox(width: DsSpace.s8)],
                  if (themeToggle) const ThemeModeToggle(size: 48, iconSize: 20),
                  const SizedBox(width: DsSpace.s4),
                ],
              ),
        bottomNavigationBar: !atTab || widget.fullscreenContent
            ? null
            : glass
            ? Padding(
                key: const ValueKey('home-glass-bar'),
                padding: EdgeInsets.fromLTRB(
                  LiquidGlassMetrics.barMargin,
                  0,
                  LiquidGlassMetrics.barMargin,
                  safeBottom + LiquidGlassMetrics.barMargin,
                ),
                child: LiquidGlassPane(
                  child: MediaQuery.removePadding(context: context, removeTop: true, removeBottom: true, child: navBar),
                ),
              )
            : navBar,
        drawer: _drawer(context, t, tabs, rail, wallpaper, showTabs: !atTab || widget.fullscreenContent),
        body: withPageLayout(
          WindowClassScope(
            child: glass && atTab && !widget.fullscreenContent
                // Scoped aspect read: the whole-MediaQuery subscription lives
                // on a one-off Builder, not on the shell build — the soft
                // keyboard's open/close alone must not rebuild the drawer,
                // the bars and every menu item (liquid_glass's own rule).
                ? Builder(
                    builder: (inner) => MediaQuery(
                      data: MediaQuery.of(inner).copyWith(
                        padding: MediaQuery.paddingOf(inner)
                            .copyWith(bottom: safeBottom + LiquidGlassMetrics.barOverlap),
                      ),
                      child: widget.content,
                    ),
                  )
                : widget.content,
          ),
        ),
      );
      return CallbackShortcuts(
        bindings: shortcuts,
        child: Focus(
          skipTraversal: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (WindowChromeState.drawsStrip && !widget.fullscreenContent) const WindowCaptionBar(),
              Expanded(child: scaffold),
            ],
          ),
        ),
      );
    }

    final items = <Widget>[
      for (final (index, group) in widget.menuGroups.indexed) ...[
        ?_groupLead(index),
        for (final entry in group) _menuItem(t, entry),
      ],
    ];
    return CallbackShortcuts(
      bindings: shortcuts,
      child: Focus(
        skipTraversal: true,
        child: ColoredBox(
          // The scaffold's black above wears the stage token; so does this.
          color: widget.fullscreenContent
              ? OnVideoColors.ground
              : wallpaper
              ? const Color(0x00000000)
              : colors.canvas,
          child: Column(
            children: [
              if (WindowChromeState.drawsStrip && !widget.fullscreenContent)
                WindowTitleBar(
                  expanded: widget.expanded,
                  onToggleSidebar: widget.onToggleSidebar,
                  canBack: widget.canBack,
                  canForward: widget.canForward,
                  onBack: widget.onBack,
                  onForward: widget.onForward,
                ),
              Expanded(
                child: Row(
                  children: [
                    if (!widget.fullscreenContent)
                      DsTheme(
                        // A live drag moves the width itself; the spring is for
                        // the toggle, not for the pointer's hand.
                        data: _resizing ? theme.copyWith(motion: theme.motion.copyWith(reduced: true)) : theme,
                        // The rail is the remote's first stop: its own region
                        // remembers the row the viewer left, and the beam walk
                        // crosses into the page when the viewer presses right.
                        child: _tvRegion(
                          'tv.shell.rail',
                          Column(
                            children: [
                              Expanded(
                                child: DsSidebar(
                                  collapsed: !widget.expanded,
                                  header: widget.settingsSection == null
                                      ? AppSwitcher(
                                          collapsed: !widget.expanded,
                                          module: widget.module,
                                          onModule: widget.onModuleSelected,
                                        )
                                      : null,
                                  value: widget.menuValue,
                                  onChanged: widget.onMenu,
                                  style: sidebarStyle,
                                  children: items,
                                ),
                              ),
                              DsSidebar<Object>(
                                collapsed: !widget.expanded,
                                onChanged: _footerChanged,
                                style: sidebarStyle,
                                children: [
                                  if (widget.settingsSection == null)
                                    DsSidebarItem<Object>(
                                      value: NavigationItem.settings,
                                      leading: const DsIcon(DsIcons.settings),
                                      label: Text(t.navigation.settings),
                                      style: widget.expanded ? null : _collapsedItem,
                                    )
                                  else
                                    DsSidebarItem<Object>(
                                      value: NavigationItem.settings,
                                      leading: const DsIcon(DsIcons.arrowLeft),
                                      label: Text(t.settings.backHome),
                                      style: widget.expanded ? null : _collapsedItem,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (!widget.fullscreenContent)
                      // The resizer is a pointer's verb: on the TV the rail
                      // folds by preference alone, and the strip would sit
                      // between the two dpad regions as a focus stop whose
                      // arrow-key resize eats the remote's left/right.
                      if (widget.expanded && !widget.tv)
                        SidebarResizer(
                          width: sidebarWidth,
                          onWidthChanged: widget.onSidebarWidthChanged,
                          onCollapse: widget.onToggleSidebar,
                          onReset: () => widget.onSidebarWidthChanged(kSidebarDefaultWidth),
                          onDragging: _setResizing,
                        )
                      else
                        ColoredBox(
                          color: colors.border,
                          child: const SizedBox(width: 1, height: double.infinity),
                        ),
                    Expanded(
                      // The page's region: it remembers where the viewer was
                      // in each page's own columns, so coming back from the
                      // rail or a room lands on the row they left.
                      child: _tvRegion(
                        'tv.shell.content',
                        Column(
                          children: [
                            if (!widget.fullscreenContent)
                              Padding(
                                // The head rides the content's own gutter: a
                                // fixed 16 left it 4px proud of the pages on a
                                // wide window.
                                padding: EdgeInsets.fromLTRB(pageInset, DsSpace.s12, pageInset, 0),
                                child: Row(
                                  children: [
                                    Expanded(child: withPageLayout(widget.breadcrumb)),
                                    if (showField) ...[
                                      const SizedBox(width: DsSpace.s16),
                                      SizedBox(
                                        width: searchFieldWidth,
                                        child: _ToolbarSearch(
                                          key: ValueKey((widget.module, widget.menuValue)),
                                          hint: pageSearch.hint,
                                          focusNode: _searchFocus,
                                          shortcut: theme.platform == TargetPlatform.macOS ? '⌘K' : 'Ctrl+K',
                                          onSubmitted: (word) {
                                            _clearInlineSearches();
                                            pageSearch.take(word);
                                          },
                                        ),
                                      ),
                                    ],
                                    if (searchButtonShown) ...[const SizedBox(width: DsSpace.s8), searchButton()],
                                    if (verbs.isNotEmpty) ...[
                                      const SizedBox(width: DsSpace.s8),
                                      PageHeadActionsOverflow(actions: verbs, maxDirect: maxDirectVerbs),
                                    ],
                                    // Leading-spaced like every other block:
                                    // a trailing gap next to the toggle's own
                                    // leading gap doubled the seam to 16.
                                    if (logsGear) ...[const SizedBox(width: DsSpace.s8), const LogsSettingsButton()],
                                    if (themeToggle) ...[
                                      const SizedBox(width: DsSpace.s8),
                                      // The control's own default (44): the
                                      // head's reserve already budgets 48 per
                                      // verb, and a 36 toggle read smaller than
                                      // its neighbours.
                                      const ThemeModeToggle(),
                                    ],
                                  ],
                                ),
                              ),
                            Expanded(
                              child: withPageLayout(
                                // A TV build hangs the page shell here, so the
                                // route-stable content keeps its own focus
                                // plumbing: covered pages leave the tree, the
                                // highlight claims the page's first row, and a
                                // branch switch re-claims because the key
                                // moves.
                                WindowClassScope(
                                  child: widget.tv
                                      ? TvPageShell(
                                          reclaimKey: (widget.module, widget.menuValue),
                                          child: widget.content,
                                        )
                                      : widget.content,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The phone's drawer: the same navigation the sidebar shows — the app
  /// switcher, the module's menu in its blocks, settings last.
  Widget _drawer(
    BuildContext context,
    Translations t,
    List<NavigationItem> tabs,
    Color rail,
    bool wallpaper, {
    required bool showTabs,
  }) {
    return Builder(
      builder: (context) {
        void pick(NavigationItem item) {
          Scaffold.of(context).closeDrawer();
          widget.onSelected(item);
        }

        void pickModule(AppModule next) {
          Scaffold.of(context).closeDrawer();
          widget.onModuleSelected(next);
        }

        // The tabs step aside on a tab page — the bottom bar already names
        // them — and return when the bar is away: a non-tab page's drawer is
        // the only road back to the primary destinations.
        final groups = [
          for (final group in navigationOf(widget.module).menu)
            [
              for (final item in _menuItems(group, ref.watch(toolOrderProvider)))
                if (showTabs || !tabs.contains(item)) item,
            ],
        ].where((group) => group.isNotEmpty).toList();
        return Drawer(
          width: kNavigationDrawerWidth,
          backgroundColor: rail,
          surfaceTintColor: const Color(0x00000000),
          elevation: 0,
          shape: const RoundedRectangleBorder(),
          child: SafeArea(
            child: DsSidebar(
              header: AppSwitcher(module: widget.module, onModule: pickModule),
              value: widget.selected,
              onChanged: pick,
              style: DsSidebarStyle(
                width: kNavigationDrawerWidth,
                background: wallpaper ? const Color(0x00000000) : null,
              ),
              children: [
                for (final (index, group) in groups.indexed) ...[
                  if (index > 0) const SidebarDivider(),
                  for (final item in group)
                    DsSidebarItem(
                      value: item,
                      leading: DsIcon(item.icon),
                      label: Text(item.label(t)),
                      count: widget.badges[item],
                      countSemanticLabel: switch (widget.badges[item]) {
                        final count? when item == NavigationItem.favorites => t.favorites.followCount(count: count),
                        final count? => t.hongguo.favoriteAdded(count: count),
                        null => null,
                      },
                    ),
                ],
                if (groups.isNotEmpty) const SidebarDivider(),
                DsSidebarItem(
                  value: NavigationItem.settings,
                  leading: const DsIcon(DsIcons.settings),
                  label: Text(t.navigation.settings),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The toolbar's search field: typing is real, and submitting hands the word to
/// the page being browsed.
final class _ToolbarSearch extends StatefulWidget {
  const _ToolbarSearch({required this.hint, required this.onSubmitted, this.focusNode, this.shortcut, super.key});

  final String hint;
  final ValueChanged<String> onSubmitted;

  /// The shell's field, so Ctrl+K and the title bar's magnifier can reach it;
  /// null lets the field own one.
  final FocusNode? focusNode;

  /// The keys shown in the empty field, e.g. "Ctrl K".
  final String? shortcut;

  @override
  State<_ToolbarSearch> createState() => _ToolbarSearchState();
}

final class _ToolbarSearchState extends State<_ToolbarSearch> {
  final TextEditingController _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DsSearchField(
      controller: _field,
      focusNode: widget.focusNode,
      shortcut: widget.shortcut,
      placeholder: widget.hint,
      semanticLabel: widget.hint,
      onSubmitted: (word) {
        if (word.trim().isEmpty) return;
        widget.onSubmitted(word.trim());
        _field.clear();
      },
    );
  }
}
