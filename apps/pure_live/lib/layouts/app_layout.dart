import 'dart:async' show unawaited;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show StatefulNavigationShell;
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:media_core/media_core.dart' show PresentationMode;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/layouts/app_shell.dart';
import 'package:pure_live/layouts/location_breadcrumb.dart';
// No `show` clause on this one either: the save-time organizer wraps it.
import 'package:pure_live/layouts/tv/tv_exit_confirm.dart';
import 'package:pure_live/modules/bilimusic/bilimusic.dart' show BiliMusicNowPlayingBar;
import 'package:pure_live/modules/hongguo/hongguo.dart' show hongguoLibraryProvider;
import 'package:pure_live/modules/live/favorites/repository/follow_repository.dart' show followsProvider;
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart' show MusicNowPlayingBar;
import 'package:pure_live/shared/shared.dart';

// No `show` clause: a wrapped import is what the save-time import
// organizer kept breaking apart.

/// The branches the router built, in branch order — the index a
/// destination maps to when its page exists.
const List<NavigationItem> _kBranchOrder = [
  NavigationItem.hot,
  NavigationItem.zones,
  NavigationItem.live,
  NavigationItem.favorites,
  NavigationItem.history,
  NavigationItem.search,
  NavigationItem.multiview,
  NavigationItem.record,
  NavigationItem.toolbox,
  NavigationItem.logs,
  NavigationItem.settings,
];

int? _branchIndexOf(NavigationItem item) {
  final index = _kBranchOrder.indexOf(item);
  return index < 0 ? null : index;
}

/// The shell every branch renders inside: the device profile and the
/// window width pick the layout — desktop expanded, desktop compact, or
/// the mobile bottom bar — and the content area is the router's indexed
/// stack, one navigator per branch.
///
/// A TV runs the desktop shell too: every page is already reachable by a
/// D-pad (the sidebar takes the first focus, the card grids walk by index
/// and scroll their target into view), so there is no second UI to keep in
/// step.
///
/// The desktop title bar's back and forward arrows walk the trail of
/// destinations the viewer visited, this widget's own record: go_router's
/// typed `go` navigation has no forward history of its own.
///
/// Destinations whose pages have not arrived yet sit in the sidebar but
/// do not navigate; a selection only moves when the destination has a
/// branch, so the highlight never lies about what is on screen.
final class AppLayout extends ConsumerStatefulWidget {
  /// The app's layout shell around the router's [shell].
  const AppLayout({required this.shell, super.key});

  /// The indexed-stack shell the router built.
  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppLayout> createState() => _AppLayoutState();
}

final class _AppLayoutState extends ConsumerState<AppLayout> {
  /// The destinations the viewer visited, in visit order; the one at
  /// [_cursor] is on screen, and back and forward move along them.
  final List<NavigationItem> _trail = [NavigationItem.hot];

  int _cursor = 0;

  /// The last destination shown outside settings: "Back to app" goes back here.
  NavigationItem? _lastAppItem;

  /// The window width the last dependency pass saw, null on the first;
  /// the sidebar's fold watches this for the crossing under its threshold.
  double? _lastWidth;

  /// Whether the viewer folded the sidebar away while in the music module
  /// this run. That module opens with its labels showing on any window the
  /// phone's bar has left the stage to, and a fold there is the viewer's own
  /// word until they leave the module.
  bool _musicSidebarFolded = false;

  /// Whether a selection that does not belong on screen is already waiting
  /// to move off it.
  bool _selectionFallbackScheduled = false;

  /// Guards the branch reconciliation below the same way: one queued sync,
  /// not one per rebuild while the router and the provider disagree.
  bool _branchSyncScheduled = false;

  /// Invalidates a fallback queued for an earlier module identity.
  int _moduleGeneration = 0;

  // Fullscreen replaces the shell root, so the IPTV browser and its keyed
  // player must be retakable globally rather than matched as local children.
  GlobalKey _iptvContentKey = GlobalKey(debugLabel: 'iptv-content');

  /// Bumped every time the visible branch changes: the content area's
  /// activation fade ([PlActivationFade]) replays its arrival on it. A
  /// branch switch replaces content in place — no route is pushed — so
  /// this is the only signal the swap happened.
  int _activation = 0;

  @override
  void didUpdateWidget(covariant AppLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shell.currentIndex != oldWidget.shell.currentIndex) {
      _activation++;
    }
  }

  /// Moves the selection to [target] after this frame. The fallback is a
  /// microtask because a provider write during build is rejected; the build
  /// calls it when the selection is hidden by the navigation setting or
  /// belongs to another module's menu.
  void _scheduleSelectionFallback(NavigationItem target) {
    if (_selectionFallbackScheduled) return;
    _selectionFallbackScheduled = true;
    final generation = _moduleGeneration;
    unawaited(
      Future<void>.microtask(() {
        _selectionFallbackScheduled = false;
        if (!mounted || generation != _moduleGeneration) return;
        _lastAppItem = target;
        ref.read(selectedNavItemProvider.notifier).select(target);
        final branch = _branchIndexOf(target);
        if (branch != null) {
          widget.shell.goBranch(branch, initialLocation: branch == widget.shell.currentIndex);
        }
        setState(() {
          _trail
            ..clear()
            ..add(target);
          _cursor = 0;
        });
      }),
    );
  }

  /// Brings the selection to the branch the shell is really showing, after
  /// this frame (a provider write during build is rejected). A route can
  /// land on a branch without the menu's write — a deep link, the favorites
  /// empty state's search verb, the recording toast — and the branch is the
  /// truth on screen: without this, the highlight, the breadcrumb and the
  /// head search keep serving the page that was left.
  void _scheduleBranchSync() {
    if (_branchSyncScheduled || _selectionFallbackScheduled) return;
    _branchSyncScheduled = true;
    final generation = _moduleGeneration;
    unawaited(
      Future<void>.microtask(() {
        _branchSyncScheduled = false;
        if (!mounted || generation != _moduleGeneration) return;
        if (widget.shell.currentIndex >= _kBranchOrder.length) return;
        final current = _kBranchOrder[widget.shell.currentIndex];
        // The fallback or the viewer may have moved on since the frame that
        // scheduled this: only a branch still disagreeing with the
        // selection names a route entry this frame did not make.
        if (ref.read(selectedNavItemProvider) == current) return;
        ref.read(selectedNavItemProvider.notifier).select(current);
        setState(() {
          _trail.removeRange(_cursor + 1, _trail.length);
          if (_trail[_cursor] != current) {
            _trail.add(current);
            _cursor = _trail.length - 1;
          }
        });
        if (current != NavigationItem.settings) _lastAppItem = current;
      }),
    );
  }

  late final ShellSelectionBridge _shellBridge = ref.read(shellSelectionBridgeProvider);
  late final ShellItemSelector _bridgeSelector = _selectFromBridge;

  static bool _belongsToModule(AppModule module, NavigationItem item) {
    final nav = navigationOf(module);
    return item == NavigationItem.settings ||
        item == nav.landing ||
        nav.detached.contains(item) ||
        nav.menu.any((block) => block.contains(item));
  }

  @override
  void initState() {
    super.initState();
    final module = ref.read(selectedModuleProvider);
    final landing = defaultNavigationItemFor(module);
    final selected = ref.read(selectedNavItemProvider);
    final initial = _belongsToModule(module, selected) ? selected : landing;
    _trail
      ..clear()
      ..add(initial);
    _cursor = 0;
    _lastAppItem = initial;
    _shellBridge.attach(_bridgeSelector);
  }

  @override
  void dispose() {
    _shellBridge.detach(_bridgeSelector);
    super.dispose();
  }

  /// One entry point for external callers (`openModuleLanding`, module deep
  /// links, search handoffs) so the module, selection, settings state,
  /// sidebar fold and destination trail all move together.
  void _selectFromBridge(AppModule targetModule, NavigationItem requested) {
    final target = resolveModuleNavItem(targetModule, requested);
    final previousModule = ref.read(selectedModuleProvider);
    if (targetModule == AppModule.iptv && previousModule != AppModule.iptv) {
      _iptvContentKey = GlobalKey();
    } else if (previousModule == AppModule.iptv && targetModule != AppModule.iptv) {
      _iptvContentKey = GlobalKey();
    }
    final nav = navigationOf(targetModule);
    ref.read(selectedModuleProvider.notifier).select(targetModule);
    ref.read(selectedNavItemProvider.notifier).select(target);
    ref.read(settingsCategoryProvider.notifier).ensureWithin(nav.settingsGroups);
    ref.read(settingsSectionProvider.notifier).ensureWithin(nav.settingsSections);
    if (target != NavigationItem.settings) {
      ref.read(settingsSectionOpenProvider.notifier).setOpen(false);
    }
    final homeMenu = ref.read(navMenuProvider);
    final visible = targetModule == AppModule.live &&
            kHomeMenuItems.contains(target) &&
            !homeMenu.contains(target) &&
            homeMenu.isNotEmpty
        ? homeMenu.first
        : target;
    setState(() {
      _moduleGeneration++;
      _trail
        ..clear()
        ..add(visible);
      _cursor = 0;
      _lastAppItem = visible;
      _activation++;
    });
    _sidebarForModule(targetModule);
    if (targetModule == AppModule.live) {
      final branch = _branchIndexOf(visible);
      if (branch != null) {
        widget.shell.goBranch(branch, initialLocation: branch == widget.shell.currentIndex);
      }
    }
  }

  /// A module owns its destination trail: crossing modules drops the previous
  /// module's back/forward history instead of carrying its last page into the
  /// new menu. The module provider's own change invalidates queued fallbacks.
  void _resetTrailForModule(AppModule module) {
    _moduleGeneration++;
    final landing = defaultNavigationItemFor(module);
    _trail
      ..clear()
      ..add(landing);
    _cursor = 0;
    _lastAppItem = landing;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final width = MediaQuery.sizeOf(context).width;
    final previous = _lastWidth;
    _lastWidth = width;
    final under = _foldWidthFor(ref.read(selectedModuleProvider));
    final crossed = previous != null && previous >= under && width < under;
    final returned = previous != null && previous < under && width >= under;
    if (crossed || (previous == null && width < under)) {
      // Riverpod rejects a provider write inside the build phase; the
      // fold lands a microtask later, before the frame paints.
      unawaited(
        Future<void>.microtask(() {
          if (!mounted) return;
          ref.read(sidebarProvider.notifier).collapse();
        }),
      );
      return;
    }
    // The phone's bar leaving the stage hands the music module its labels
    // back: the fold under it was the window's, not the viewer's. The other
    // modules keep their fold, and the TV's rail reads another state.
    final module = ref.read(selectedModuleProvider);
    final tv = ref.read(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv;
    if (returned && !tv && module == AppModule.music && !_musicSidebarFolded) {
      unawaited(
        Future<void>.microtask(() {
          if (!mounted) return;
          ref.read(sidebarProvider.notifier).expand();
        }),
      );
    }
  }

  /// The width under which a module's sidebar folds. Every module keeps the
  /// shell's own threshold; the music module keeps its labels down to the
  /// width the phone's bar takes over at — its pages are all in that rail,
  /// and an icon alone did not say which page was which.
  static double _foldWidthFor(AppModule module) =>
      module == AppModule.music ? kBottomBarBreakpoint.breakpoint : kExpandedSidebarBreakpoint.breakpoint;

  /// The sidebar's state as the viewer enters [module]: the music module
  /// opens its labels on a window the phone's bar has left the stage to,
  /// unless the viewer folded them away there this run; every other module
  /// folds them under the shell's own threshold.
  void _sidebarForModule(AppModule module) {
    final sidebar = ref.read(sidebarProvider.notifier);
    final width = _lastWidth;
    if (module == AppModule.music) {
      if (width != null && width >= _foldWidthFor(module) && !_musicSidebarFolded) sidebar.expand();
      return;
    }
    _musicSidebarFolded = false;
    if (width != null && width < kExpandedSidebarBreakpoint.breakpoint) sidebar.collapse();
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(selectedNavItemProvider);
    final formFactor = ref.watch(platformRuntimeProvider).environment.runtime.formFactor;
    final tv = formFactor == FormFactor.tv;
    final sidebar = ref.watch(sidebarProvider);
    final module = ref.watch(selectedModuleProvider);
    ref.listen(selectedModuleProvider, (previous, next) {
      if (previous != next) _resetTrailForModule(next);
    });
    final presentation = ref.watch(roomPresentationProvider);
    // A compact window is a player window too: the shell's strip, head and
    // bars leave so the picture's own chrome is the whole surface (the IPTV
    // page enters it from the channel browser, whose list also steps aside).
    final playerOwnsWindow =
        presentation == PresentationMode.fullscreen ||
        presentation == PresentationMode.windowFullscreen ||
        presentation == PresentationMode.pip;
    final homeMenu = ref.watch(navMenuProvider);
    // One registry row per module decides both menus: the settings menu
    // shows the module's settings groups (alone — no app entries mixed in),
    // the app's menu its blocks, a divider between them.
    final navigation = navigationOf(module);

    /// A home entry the navigation setting hides falls back to the first
    /// one still shown: no page may sit behind an absent menu row.
    NavigationItem visibleHomeItem(NavigationItem item) =>
        module == AppModule.live && kHomeMenuItems.contains(item) && !homeMenu.contains(item) ? homeMenu.first : item;

    /// Shows [item]: the live module's entries are router branches (state
    /// and deep links live there), every other module renders the entry's
    /// page in place from [kModulePages].
    void showItem(NavigationItem item) {
      final target = visibleHomeItem(item);
      ref.read(selectedNavItemProvider.notifier).select(target);
      if (module != AppModule.live) {
        setState(() {});
        return;
      }
      final branch = _branchIndexOf(target);
      if (branch != null) {
        widget.shell.goBranch(branch, initialLocation: branch == widget.shell.currentIndex);
      }
    }

    void handleSelected(NavigationItem item) {
      final target = visibleHomeItem(item);
      if (module == AppModule.live) {
        if (_branchIndexOf(target) == null) {
          return; // the page has not arrived yet.
        }
      } else if (target != NavigationItem.settings && !kModulePages.containsKey(target)) {
        return;
      }
      setState(() {
        // A fresh selection cuts the trail's future: forward is gone
        // until back has run.
        _trail.removeRange(_cursor + 1, _trail.length);
        if (_trail[_cursor] != target) {
          _trail.add(target);
          _cursor = _trail.length - 1;
        }
      });
      if (target != NavigationItem.settings) {
        _lastAppItem = target;
        // Settings opens on its categories again next time.
        ref.read(settingsSectionOpenProvider.notifier).setOpen(false);
      }
      showItem(target);
    }

    // The selection must belong to the module on screen. A destination from
    // another module's menu — a hot reload can reset the selection while the
    // chosen module's state survives — would otherwise render that module's
    // page under this module's labels; a home entry the navigation setting
    // hid (startup with a restored menu list) has no row to sit on either.
    // Both land on an entry this module really shows, after this frame. The
    // module's detached pages count as its own: the search results are this
    // module's page on screen, with no row to highlight for them.
    final moduleItems = {for (final block in navigation.menu) ...block, ...navigation.detached};
    ref.listen(selectedNavItemProvider, (previous, next) {
      if (module == AppModule.live || next == NavigationItem.settings || previous == next) return;
      if (!moduleItems.contains(next) || _trail[_cursor] == next) return;
      setState(() {
        _trail.removeRange(_cursor + 1, _trail.length);
        _trail.add(next);
        _cursor = _trail.length - 1;
      });
      _lastAppItem = next;
    });
    final hiddenHome = module == AppModule.live && kHomeMenuItems.contains(selected) && !homeMenu.contains(selected);
    if (selected != NavigationItem.settings && (!moduleItems.contains(selected) || hiddenHome)) {
      final landing = navigation.landing;
      _scheduleSelectionFallback(
        module == AppModule.live && !homeMenu.contains(landing) && homeMenu.isNotEmpty ? homeMenu.first : landing,
      );
    } else if (module == AppModule.live && widget.shell.currentIndex < _kBranchOrder.length) {
      // A selection the menu really shows only needs reconciling when the
      // shell's branch disagrees — the sign of a route entry that skipped
      // the menu (the fallback above owns the other mismatches).
      final branchItem = _kBranchOrder[widget.shell.currentIndex];
      if (branchItem != selected) _scheduleBranchSync();
    }

    // Settings is a destination of the same shell: while it is selected the
    // sidebar lists the settings categories instead of the module's menu
    // blocks — one menu, not a menu inside a menu. The category and the
    // section page inside it live in providers, because the sidebar picks
    // the category and the page shows it across the shell.
    final inSettings = selected == NavigationItem.settings;
    final settingsSection = ref.watch(settingsSectionProvider);
    final settingsCategory = ref.watch(settingsCategoryProvider);
    final sectionOpen = ref.watch(settingsSectionOpenProvider);
    // A shell without the settings sidebar (the phone shell, and a desktop
    // window shrunk under the bottom bar) navigates settings as pushed
    // pages, so the shell's breadcrumb names only the surface and the pane
    // state stays behind the routes.
    final settingsStacked =
        inSettings &&
        settingsStacksRoutes(
          context,
          formFactor: formFactor,
          desktopProfile: ref.watch(deviceProfileProvider).isDesktop,
        );
    // The shelf's new episodes ride on the hongguo menu's favorites row,
    // the reference's badge: the number each favorite gained since the
    // series was last opened. The live rail's favorites row carries its own
    // count the same way — the rooms the follow store holds — and it is
    // subscribed in every module, so the number is fresh wherever a switch
    // lands, not one module behind. The hongguo shelf keeps its lazy boot:
    // its store is heavier than one open database.
    final newEpisodes = module == AppModule.hongguo ? ref.watch(hongguoLibraryProvider).addedCount : 0;
    final followCount = ref.watch(followsProvider.select((state) => state.rooms.length));
    final badges = <NavigationItem, int>{
      if (newEpisodes > 0) NavigationItem.hongguoFavorites: newEpisodes,
      if (followCount > 0) NavigationItem.favorites: followCount,
    };
    // The tools block follows the order the settings pane edits, not the
    // registry's fixed list; a stored order never drops a tool the
    // registry added later.
    final toolOrder = ref.watch(toolOrderProvider);
    final toolSet = toolOrder.toSet();
    final appMenu = [
      for (final block in navigation.menu)
        _orderedMenuBlock(
          block,
          toolSet: toolSet,
          toolOrder: toolOrder,
          homeMenuOrder: module == AppModule.live ? homeMenu : null,
        ),
    ]..removeWhere((block) => block.isEmpty);
    final menuGroups = <List<Object>>[];
    if (inSettings) {
      // One rail row per first-level category; the category's own page in
      // the content area lists the section pages under it.
      menuGroups.add([for (final group in navigation.settingsGroups) group.labelKey]);
    } else {
      menuGroups.addAll(appMenu);
    }
    // A section page keeps its category row lit.
    final menuValue = inSettings ? settingsCategory : selected;

    void handleMenu(Object value) {
      switch (value) {
        case final NavigationItem item:
          handleSelected(item);
        case final String category:
          // A category carrying one page opens it instead of listing it.
          SettingsGroup? group;
          for (final candidate in navigation.settingsGroups) {
            if (candidate.labelKey == category) group = candidate;
          }
          final sole = group == null ? null : settingsSolePageOf(group);
          if (sole == null) {
            openSettingsCategory(ref, category);
          } else {
            openSettingsSection(ref, sole);
          }
      }
    }

    void goBackToTrail() {
      if (_cursor == 0) return;
      setState(() => _cursor--);
      showItem(_trail[_cursor]);
    }

    void goBack() {
      // Settings is a stack of its own: a nested section steps up to its
      // parent, a section closes to its category page, and only the
      // category level leaves the surface for the app trail.
      if (inSettings && sectionOpen) {
        final parent = settingsSection.canonical.parentSection;
        if (parent != null) {
          openSettingsSection(ref, parent);
        } else {
          closeSettingsSection(ref);
        }
        return;
      }
      goBackToTrail();
    }

    void goForward() {
      if (_cursor >= _trail.length - 1) return;
      setState(() => _cursor++);
      showItem(_trail[_cursor]);
    }

    /// The app switcher's choice: the module's own landing page comes with
    /// it — live opens on the hot feed's branch (its content is the routed
    /// shell), the others mark their landing destination while the module's
    /// page takes the content area. The window and its chrome stay; only
    /// the business menu and the content area swap.
    void selectModule(AppModule next) {
      if (module == AppModule.iptv && next != AppModule.iptv) {
        _iptvContentKey = GlobalKey();
      }
      ref.read(selectedModuleProvider.notifier).select(next);
      final landing = defaultNavigationItemFor(next);
      ref.read(selectedNavItemProvider.notifier).select(landing);
      // The module's settings menu may not carry the category or section
      // the last module was on; land on ones it does and show the category
      // page, not a stale section.
      final groups = navigationOf(next).settingsGroups;
      ref.read(settingsCategoryProvider.notifier).ensureWithin(groups);
      ref.read(settingsSectionProvider.notifier).ensureWithin(navigationOf(next).settingsSections);
      ref.read(settingsSectionOpenProvider.notifier).setOpen(false);
      _lastAppItem = landing;
      // The sidebar takes the arriving module's width's word: music opens its
      // labels wherever the phone's bar has left the stage to it.
      _sidebarForModule(next);
      if (next == AppModule.live) {
        // The build closure still names the previous module, so routing the
        // new live landing through handleSelected would reject it against the
        // old module's pages. Move the branch and selection together here.
        final branch = _branchIndexOf(landing);
        if (branch != null) {
          widget.shell.goBranch(branch, initialLocation: branch == widget.shell.currentIndex);
        }
      } else {
        setState(() {});
      }
    }

    // The module's entry surface: live keeps the router's branch shell —
    // its destinations are routes — while each other module renders its
    // own entry page; a module whose page has not arrived yet falls back
    // to the placeholder rather than failing to build.
    // The live module keeps its routed branch shell; the others resolve
    // the selected entry through the registry (settings is a page there
    // too, which is what makes one settings surface work in every module).
    final Widget moduleContent;
    if (module == AppModule.live) {
      moduleContent = widget.shell;
    } else if (selected == NavigationItem.settings) {
      moduleContent = const SettingsPage();
    } else {
      // An entry the module does not carry renders the module's landing
      // page, never another module's: the fallback above moves the
      // selection off it, this keeps the frame between free of the wrong
      // page.
      final page =
          (moduleItems.contains(selected) ? kModulePages[selected] : null) ?? kModulePages[navigation.landing]!;
      moduleContent = page();
    }
    // A module switch builds a new tree; IPTV alone keeps a global key so
    // entering fullscreen can reparent its browser without losing selection
    // or disposing the embedded player. Leaving the module retires that key.
    final page = KeyedSubtree(key: module == AppModule.iptv ? _iptvContentKey : ValueKey(module), child: moduleContent);
    // A module change is an in-place swap, not a route push, so the new
    // module arrives on the house crossfade. The IPTV module stays
    // unwrapped: its subtree reparents by a GlobalKey, and a key may not
    // live in two places while an old child animates out.
    final swapped = module == AppModule.iptv ? page : PlCrossfadeSwitcher(child: page);
    // The music module keeps its now-playing bar under every page — search,
    // the lists, the local library, downloads, the effects page — the way the
    // reference's bar follows the viewer; the bar itself is empty until a
    // song is on air, and it takes the module's settings pages too.
    // The shell's glass bar raises MediaQuery.padding.bottom for scrollables;
    // fixed-height mini bars must read the device's real viewPadding instead
    // or they draw an 80px opaque slab under themselves on tab pages.
    Widget withoutGlassPadding(Widget bar) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        padding: MediaQuery.of(context).padding.copyWith(bottom: MediaQuery.viewPaddingOf(context).bottom),
      ),
      child: bar,
    );
    final shownContent = switch (module) {
      AppModule.music => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: swapped),
          withoutGlassPadding(const MusicNowPlayingBar()),
        ],
      ),
      AppModule.biliMusic => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: swapped),
          withoutGlassPadding(const BiliMusicNowPlayingBar()),
        ],
      ),
      _ => swapped,
    };
    // The TV's 「扫码到手机」 sits above every page: what is hard with a
    // remote — typing a cookie, reading a long log — is done on a phone that
    // scans a code. Pages ask through PhoneBridge.maybeOf and hide their
    // phone entries where there is none, so the other form factors are
    // unwrapped.
    final bridged = tv
        ? PhoneBridge(input: showTvPhoneInput, view: showTvPhoneView, child: shownContent)
        : shownContent;

    final shell = AppShell(
      content: PlActivationFade(activation: _activation, child: bridged),
      fullscreenContent: module == AppModule.iptv && playerOwnsWindow,
      module: module,
      selected: selected,
      onSelected: handleSelected,
      onModuleSelected: selectModule,
      // The where-am-I path: the settings surface names its section and, where
      // the shell keeps the pane in place, its category too.
      breadcrumb: LocationBreadcrumb(
        module: module,
        selected: selected,
        settings: inSettings ? settingsSection : null,
        categoryKey: inSettings && !settingsStacked ? settingsCategory : null,
        sectionOpen: inSettings && sectionOpen && !settingsStacked,
      ),
      // A settings section page can step up even when the destination trail has
      // nothing behind it.
      canBack: _cursor > 0 || (inSettings && sectionOpen),
      onBack: goBack,
      canForward: _cursor < _trail.length - 1,
      onForward: goForward,
      onBackToApp: () => handleSelected(_lastAppItem ?? defaultNavigationItemFor(AppModule.live)),
      menuGroups: menuGroups,
      menuValue: menuValue,
      onMenu: handleMenu,
      badges: badges,
      settingsSection: inSettings ? settingsSection : null,
      // The toggle rules; a window crossing under the breakpoint folds the
      // sidebar once (didChangeDependencies), never outvoting this. The TV
      // rail reads only its own preference — OR-ing it with the desktop
      // sidebar let a wide TV (whose desktop state defaults to expanded)
      // pin the rail open and strand the setting switch dead.
      expanded: tv ? ref.watch(tvMenuExpandedProvider) : sidebar.expanded,
      sidebarWidth: sidebar.width,
      onToggleSidebar: () {
        if (tv) {
          // One state source per platform: a TV toggle that fell through to
          // the desktop sidebar expanded the rail while the switch kept
          // saying off, and no second press could reach it again.
          unawaited(ref.read(tvMenuExpandedProvider.notifier).set(value: !ref.read(tvMenuExpandedProvider)));
        } else {
          // A fold made in the music module is the viewer's word for that
          // visit: coming back to the module does not open it over the fold.
          if (module == AppModule.music) _musicSidebarFolded = ref.read(sidebarProvider).expanded;
          ref.read(sidebarProvider.notifier).toggle();
        }
      },
      onSidebarWidthChanged: ref.read(sidebarProvider.notifier).setWidth,
      homeMenuItems: homeMenu,
      tv: tv,
    );
    // The remote's back at the root: the shell route cannot pop, so the key
    // asks whether the viewer is done for the day instead of ending the app
    // without a word. Routes above the shell pop on their own and never
    // reach this — but the settings section and the destination trail are
    // shell state, not routes, so the back retreats them one level first
    // (the same ladder the title bar's arrow walks) and only a bare root
    // asks about leaving.
    //
    // A phone and a tablet walk the same ladder: their module pages are
    // shell state too, and a back that skipped it took the whole app to the
    // background from every page but the first. At a bare root the system's
    // own pop stands — the platform's way of leaving — and only the TV,
    // whose shell route never pops, asks instead.
    final handheld = formFactor == FormFactor.phone || formFactor == FormFactor.tablet;
    if (!tv && !handheld) return shell;
    final deep = (inSettings && sectionOpen) || _cursor > 0;
    return PopScope(
      canPop: !tv && !deep,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (deep) {
          goBack();
          return;
        }
        if (!tv) return;
        unawaited(showTvExitConfirm(context));
      },
      child: shell,
    );
  }

  /// One module menu block with its tools in the viewer's saved order.
  /// Only a block made entirely of tools is reordered; every other block
  /// keeps its registry order.
  static List<NavigationItem> _orderedMenuBlock(
    List<NavigationItem> block, {
    required Set<NavigationItem> toolSet,
    required List<NavigationItem> toolOrder,
    required List<NavigationItem>? homeMenuOrder,
  }) {
    // The home entries are one block: the navigation setting owns both
    // membership and order, so the tools' order must not treat the
    // recording centre's page as a tool.
    if (homeMenuOrder != null && block.every(kHomeMenuItems.contains)) {
      return [
        for (final item in homeMenuOrder)
          if (block.contains(item)) item,
      ];
    }
    // The tools block owns its order through the editor; a block that
    // mixes tools with pages keeps the rail's reading order, so only a
    // block made entirely of tools is reordered here.
    if (!block.every(toolSet.contains)) {
      return block;
    }
    final ordered = [
      for (final item in toolOrder)
        if (block.contains(item)) item,
    ];
    // A registry tool the editor has not stored yet keeps its place after
    // the ordered ones rather than disappearing.
    final orderedSet = ordered.toSet();
    return [
      ...ordered,
      for (final item in block)
        if (!orderedSet.contains(item)) item,
    ];
  }
}
