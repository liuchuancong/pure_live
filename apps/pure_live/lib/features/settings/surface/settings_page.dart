import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/account/account.dart';
import 'package:pure_live/features/backup/backup.dart';
import 'package:pure_live/features/lan_sync/lan_sync.dart' show LanSyncPane;
import 'package:pure_live/features/settings/pages/background_guide_pane.dart' show BackgroundGuidePane;
import 'package:pure_live/features/settings/pages/font_manager_page.dart' show FontManagerPage;
import 'package:pure_live/features/settings/pages/player_guide_page.dart' show PlayerGuidePage;
import 'package:pure_live/features/settings/pages/wallpaper_download_manager.dart' show WallpaperDownloadsPane;
import 'package:pure_live/features/settings/panes/audience_settings_pane.dart' show AudienceSettingsPane;
import 'package:pure_live/features/settings/panes/background_panes.dart'
    show
        BackgroundColorsPane,
        BackgroundDevicePane,
        BackgroundLibraryPane,
        BackgroundOverviewPane,
        BackgroundRandomPane;
import 'package:pure_live/features/settings/panes/browse_sites_panes.dart';
import 'package:pure_live/features/settings/panes/danmaku_panes.dart' show DanmakuPane, DanmakuTab;
import 'package:pure_live/features/settings/panes/data_cache_panes.dart';
import 'package:pure_live/features/settings/panes/general_panes.dart';
import 'package:pure_live/features/settings/panes/network_pane.dart';
import 'package:pure_live/features/settings/panes/playback_panes.dart';
import 'package:pure_live/features/settings/panes/player_kernel_pane.dart'
    show PlayerKernelAdvancedPane, PlayerKernelPane;
import 'package:pure_live/features/settings/panes/sites_display_pane.dart';
import 'package:pure_live/features/settings/panes/theme_pane.dart';
import 'package:pure_live/features/settings/surface/settings_navigation.dart'
    show openSettingsCategory, openSettingsChild, openSettingsSection, settingsStacksRoutes;
import 'package:pure_live/features/settings/surface/settings_search.dart'
    show SettingsSearchHit, settingsQueryMatches, settingsSearchHits;
import 'package:pure_live/features/settings/surface/settings_sections.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/bilimusic/bilimusic.dart' show BiliMusicSettingsPane;
import 'package:pure_live/modules/hongguo/hongguo.dart';
import 'package:pure_live/modules/huya/huya.dart';
import 'package:pure_live/modules/iptv/iptv.dart';
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/toolbox/toolbox.dart';
import 'package:pure_live/modules/music/music.dart';
import 'package:pure_live/modules/vod/vod.dart';

// The entry row lives on its own so a pane can offer a subpage without
// importing this page (and, with it, every other pane).
export 'settings_child_entry.dart';

/// The widest a settings column grows on a wide window: rows keep a readable
/// measure instead of stretching edge to edge.
const double kSettingsContentMaxWidth = 960;

/// The settings surface. One category at a time, then the sections that
/// category carries: the category page is a list of pages (icon, name, one
/// line, chevron), never every setting in one column.
///
/// A desktop window puts the categories in the shell's own sidebar and this
/// page in the centre. A shell without that sidebar — a phone, or a desktop
/// window shrunk under the bottom bar — shows the categories here and pushes
/// each one's page as its own route, then the section's page above that.
final class SettingsPage extends ConsumerWidget {
  /// The settings page.
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runtime = ref.watch(platformRuntimeProvider).environment.runtime;
    final stacked = settingsStacksRoutes(
      context,
      formFactor: runtime.formFactor,
      desktopProfile: ref.watch(deviceProfileProvider).isDesktop,
    );
    if (stacked) return const _SettingsSearchScaffold(menu: true, body: _SettingsMenuList());
    final section = ref.watch(settingsSectionProvider);
    final open = ref.watch(settingsSectionOpenProvider);
    return _SettingsSearchScaffold(
      // The opened pane carries no title head of its own: the shell's
      // breadcrumb already names the page, and the pane's group headers
      // organize its rows.
      body: open ? SettingsSectionPane(key: ValueKey(section), section: section) : const _CategoryPage(),
    );
  }
}

/// The centre page's category: the group's sections as one compact list - a
/// sub-navigation, not the settings themselves and not a wall of cards. A row
/// navigates into that section's page, which opens in place under its own
/// name; a search hit and a child entry reach the same kind of page. The
/// shell's sidebar already names the category, so this page carries no head
/// of its own.
final class _CategoryPage extends ConsumerWidget {
  const _CategoryPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final groups = navigationOf(ref.watch(selectedModuleProvider)).settingsGroups;
    final key = ref.watch(settingsCategoryProvider);
    final group = groups.where((group) => group.labelKey == key).firstOrNull ?? groups.first;
    // A group with one section has nothing to choose between: its page shows
    // directly, under the same head an opened pane wears. The sidebar routes
    // such a group here as a section already; this branch is the fallback.
    final sole = settingsSolePageOf(group);
    if (sole != null) {
      return SettingsSectionPane(key: ValueKey(sole), section: sole);
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      // The width cap sits inside the page's inset, the search field's order:
      // a cap outside the padding would shrink the card by the inset on each
      // side while the field above kept the full measure.
      child: Align(
        alignment: AlignmentDirectional.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kSettingsContentMaxWidth),
          // The list scrolls: a big group on a short viewport (a landscape
          // phone, grown type) keeps every row reachable instead of tearing.
          child: SingleChildScrollView(
            child: DsListSection(
              children: [
                for (final section in group.sections)
                  DsListRow(
                    leading: DsIcon(section.icon),
                    title: Text(section.label(t)),
                    description: Text(section.description(t)),
                    showChevron: true,
                    onPressed: () => openSettingsSection(ref, section),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The shared search surface for desktop panes and stacked mobile routes.
/// Both use the same query, section matching, row hits and empty state.
final class _SettingsSearchScaffold extends ConsumerStatefulWidget {
  const _SettingsSearchScaffold({required this.body, this.menu = false});

  final Widget body;
  final bool menu;

  @override
  ConsumerState<_SettingsSearchScaffold> createState() => _SettingsSearchScaffoldState();
}

final class _SettingsSearchScaffoldState extends ConsumerState<_SettingsSearchScaffold> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final tv = ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv;
    final section = ref.watch(settingsSectionProvider);
    final paneOwnsSearch =
        !widget.menu &&
        ref.watch(settingsSectionOpenProvider) &&
        (section == SettingsSection.fontApp || section == SettingsSection.fontDanmaku);
    final query = _query.text.trim().toLowerCase();
    final groups = navigationOf(ref.watch(selectedModuleProvider)).settingsGroups;
    final results = query.isEmpty ? const <SettingsSection>[] : _matchingSections(t, query, groups);
    final hits = query.isEmpty
        ? const <SettingsSearchHit>[]
        : settingsSearchHits(t, query, settingsSearchSections(groups));
    final inset = PageLayoutScope.insetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!tv && !paneOwnsSearch)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s4),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: kSettingsContentMaxWidth),
                child: DsSearchField(
                  controller: _query,
                  placeholder: t.settings.searchSettings,
                  semanticLabel: t.settings.searchSettings,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ),
          ),
        Expanded(
          child: query.isEmpty
              ? widget.body
              : _SectionSearchResults(
                  sections: results,
                  hits: hits,
                  onOpen: (picked) {
                    _query.clear();
                    openSettingsSection(ref, picked);
                    if (widget.menu) {
                      unawaited(context.push(SettingsSectionRoute(section: picked.name).location));
                    }
                    setState(() {});
                  },
                ),
        ),
      ],
    );
  }
}

/// A settings column centred at [kSettingsContentMaxWidth]: a wide window
/// gets margins, not rows that run the whole screen.
final class _SettingsColumn extends StatelessWidget {
  /// The column's [children], top to bottom.
  const _SettingsColumn({required this.children, this.spacing = 0});

  /// The rows and sections the page carries.
  final List<Widget> children;

  /// Space between [children].
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kSettingsContentMaxWidth),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: spacing, children: children),
      ),
    );
  }
}

/// One category's page: the sections it carries, each row naming the page
/// and what it manages, with the chevron into that page.
final class SettingsCategoryPane extends StatelessWidget {
  /// The page for [group].
  const SettingsCategoryPane({required this.group, required this.onOpen, super.key});

  /// The group whose sections are listed here.
  final SettingsGroup group;

  /// Opens one of the group's sections.
  final ValueChanged<SettingsSection> onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    // The subpage's own header already names the category and carries the
    // way back; the page below it is the bare list, the same one the shell's
    // category page shows — no second head, no cards.
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      // Same order as the category pane and the search field: the cap applies
      // to the content, the inset to the page.
      child: Align(
        alignment: AlignmentDirectional.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kSettingsContentMaxWidth),
          // Scrolls for the same reason the shell's category page does: a
          // short viewport keeps every row reachable instead of tearing.
          child: SingleChildScrollView(
            child: DsListSection(
              children: [
                for (final section in group.sections)
                  DsListRow(
                    leading: DsIcon(section.icon),
                    title: Text(section.label(t)),
                    description: Text(section.description(t)),
                    showChevron: true,
                    onPressed: () => onOpen(section),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The sections whose label or line matches [query] (lower case, trimmed),
/// in the module's menu order.
List<SettingsSection> _matchingSections(Translations t, String query, List<SettingsGroup> groups) {
  // Several words narrow a search (the reference's AND): each one must
  // appear somewhere in the group, the page's name or its line.
  bool hasAll(String text) => settingsQueryMatches(query, text);

  final found = <SettingsSection>[];
  for (final group in groups) {
    // The group's own name is a way in too: "通用" should find the browsing
    // and network pages it heads, not only a page that repeats the word.
    final byGroup = hasAll(settingsGroupLabel(t, group.labelKey));
    for (final section in group.sections) {
      if (byGroup || hasAll(section.label(t)) || hasAll(section.description(t))) {
        found.add(section);
      }
    }
  }
  // The pages nested under a category are not menu rows, but the search
  // still finds them by their own words.
  for (final section in settingsSearchSections(groups)) {
    if (!section.isNested) continue;
    if ((hasAll(section.label(t)) || hasAll(section.description(t))) && !found.contains(section)) {
      found.add(section);
    }
  }
  return found;
}

/// The search's answer on a desktop pane: matching sections first, then the
/// rows those sections carry whose own words (or keywords) match. Either row
/// takes the viewer to its section.

/// The rows the answer renders before a count line names the rest.
const int _kSearchRowCap = 50;

final class _SectionSearchResults extends StatelessWidget {
  const _SectionSearchResults({required this.sections, required this.hits, required this.onOpen});

  final List<SettingsSection> sections;
  final List<SettingsSearchHit> hits;
  final ValueChanged<SettingsSection> onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (sections.isEmpty && hits.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.searchX),
          title: Text(t.settings.searchNoResults),
          description: Text(t.settings.searchNoResultsDesc),
        ),
      );
    }
    final inset = PageLayoutScope.insetOf(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s16, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      child: _SettingsColumn(
        spacing: DsSpace.s16,
        children: [
          if (sections.isNotEmpty)
            DsListSection(
              header: Text(t.settings.searchSections),
              children: [
                for (final section in sections)
                  DsListRow(
                    leading: DsIcon(section.icon),
                    title: Text(section.label(t)),
                    description: Text(section.description(t)),
                    showChevron: true,
                    onPressed: () => onOpen(section),
                  ),
              ],
            ),
          if (hits.isNotEmpty)
            DsListSection(
              header: Text(t.settings.searchRows),
              children: [
                // The catalogue holds a few hundred rows and a common word
                // matches dozens; the list shows the first batch and names
                // the rest instead of rebuilding every match per keystroke
                // inside this scroll view.
                for (final hit in hits.take(_kSearchRowCap))
                  DsListRow(
                    leading: DsIcon(hit.section.icon),
                    title: Text(hit.title),
                    description: Text(hit.section.label(t)),
                    showChevron: true,
                    onPressed: () => onOpen(hit.section),
                  ),
                if (hits.length > _kSearchRowCap)
                  DsListRow(title: Text(t.settings.searchRowsMore(count: hits.length - _kSearchRowCap))),
              ],
            ),
        ],
      ),
    );
  }
}

/// The stacked settings menu: categories as one thumb-friendly list, with
/// search supplied by the shared scaffold above it.
final class _SettingsMenuList extends ConsumerWidget {
  const _SettingsMenuList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final groups = navigationOf(ref.watch(selectedModuleProvider)).settingsGroups;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        PageLayoutScope.insetOf(context),
        DsSpace.s12,
        PageLayoutScope.insetOf(context),
        DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: _SettingsColumn(
        children: [
          DsListSection(
            children: [
              for (final group in groups)
                DsListRow(
                  leading: DsIcon(settingsGroupIcon(group.labelKey)),
                  title: Text(settingsGroupLabel(t, group.labelKey)),
                  description: Text(settingsGroupDescription(t, group.labelKey)),
                  showChevron: true,
                  onPressed: () {
                    final sole = settingsSolePageOf(group);
                    if (sole != null) {
                      openSettingsChild(context, ref, sole);
                      return;
                    }
                    openSettingsCategory(ref, group.labelKey);
                    unawaited(context.push(RouteNames.settingsCategoryFor(group.labelKey)));
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A section's controls, bare: the pane's body without the scroll and
/// padding the pane surface adds. The opened pane and the category page's
/// inline stack render the same table through this one switch.
Widget settingsPaneBody(SettingsSection section) {
  return switch (section) {
    SettingsSection.theme || SettingsSection.personalization || SettingsSection.appearance => const ThemePane(),
    SettingsSection.typography => const ThemePane(),
    SettingsSection.fontApp => const FontManagerPage(),
    SettingsSection.background => const BackgroundOverviewPane(),
    SettingsSection.backgroundImages => const BackgroundLibraryPane(video: false),
    SettingsSection.backgroundRandom => const BackgroundRandomPane(),
    SettingsSection.backgroundVideos => const BackgroundLibraryPane(video: true),
    SettingsSection.backgroundColors => const BackgroundColorsPane(),
    SettingsSection.backgroundDevice => const BackgroundDevicePane(),
    SettingsSection.backgroundDownloads => const WallpaperDownloadsPane(),
    SettingsSection.nav => const NavPane(),
    SettingsSection.navHomeMenu => const NavHomeMenuPane(),
    SettingsSection.navToolOrder => const NavToolOrderPane(),
    SettingsSection.browsing || SettingsSection.general => const BrowsingPane(),
    // The card's page is the sample itself: the browsing entry opens it.
    SettingsSection.roomCard => const BrowsingPane(),
    SettingsSection.sites || SettingsSection.live || SettingsSection.sources => const SitesPane(),
    SettingsSection.sitesDisplay => const SitesDisplayPane(),
    SettingsSection.nodes => const PlatformNodesPane(),
    SettingsSection.accounts => const AccountPane(),
    SettingsSection.refresh => const RefreshPane(),
    SettingsSection.followTags => const FollowTagsPane(),
    SettingsSection.danmaku || SettingsSection.miniDanmaku => const DanmakuPane(),
    SettingsSection.fontDanmaku => const FontManagerPage(danmaku: true),
    // The merged page's categories keep their own deep links: a stored link
    // or a search hit opens the page on the matching segment. The style
    // rows live inside the flying-layer preview, so that section walks
    // straight into it.
    SettingsSection.danmakuDisplay => const DanmakuPane(openPreview: true),
    SettingsSection.shield => const DanmakuPane(initialTab: DanmakuTab.shield),
    SettingsSection.recording => const RecordingPane(),
    SettingsSection.quality ||
    SettingsSection.playback ||
    SettingsSection.video ||
    SettingsSection.audio => const QualityAudioPane(),
    SettingsSection.picture => const PicturePane(),
    SettingsSection.floatingWindow => const FloatingWindowPane(),
    SettingsSection.audience => const AudienceSettingsPane(),
    SettingsSection.kernel => const PlayerKernelPane(),
    SettingsSection.kernelAdvanced => const PlayerKernelAdvancedPane(),
    SettingsSection.playerGuide => const PlayerGuidePage(),
    SettingsSection.backgroundGuide => const BackgroundGuidePane(),
    SettingsSection.startup || SettingsSection.system => const StartupPane(),
    SettingsSection.window => const WindowPane(),
    SettingsSection.network => const NetworkPane(),
    SettingsSection.dataCache || SettingsSection.data || SettingsSection.cache => const DataCachePane(),
    SettingsSection.storageFolders => const StorageFoldersSection(),
    SettingsSection.logs => const LogSettingsSection(),
    SettingsSection.backup => const BackupPane(),
    SettingsSection.localBackup => const LocalBackupPane(),
    SettingsSection.lanSync => const LanSyncPane(),
    SettingsSection.webdavSync => const WebDavFileManager(),
    SettingsSection.webdavAutoBackup => const WebDavAutoBackupPane(),
    SettingsSection.webdavHelp => const WebDavHelpPage(),
    SettingsSection.cloudBackup => const CloudBackupPane(),
    SettingsSection.cloudAdmin => const CloudAdminPane(),
    SettingsSection.about => const AboutPane(),
    SettingsSection.iptv => const IptvSettingsPane(),
    SettingsSection.iptvBrowse => const IptvBrowsePane(),
    SettingsSection.iptvGroups => const IptvGroupsPane(),
    SettingsSection.vod => const VodSettingsPane(),
    SettingsSection.vodPlayback => const VodPlaybackPane(),
    SettingsSection.vodDownload => const VodDownloadsPane(),
    SettingsSection.vodInterface => const VodInterfacePane(),
    SettingsSection.music => const MusicSettingsPane(),
    SettingsSection.musicInterface => const MusicSettingsPane(initialSection: SettingsSection.musicInterface),
    SettingsSection.musicStorage => const MusicSettingsPane(initialSection: SettingsSection.musicStorage),
    SettingsSection.hongguo => const HongguoSettingsPane(),
    SettingsSection.hongguoInterface => const HongguoInterfacePane(),
    SettingsSection.hongguoDownload => const HongguoDownloadsPane(),
    SettingsSection.huyaDownload => const HuyaDownloadsPane(),
    SettingsSection.hongguoDanmaku => const HongguoDanmakuPane(),
    SettingsSection.hongguoDevice => const HongguoDevicePane(),
    SettingsSection.musicSources => const MusicSourcesPane(),
    SettingsSection.musicDownload => const MusicDownloadPane(),
    SettingsSection.musicLyric => const MusicLyricPane(),
    // The desktop window is a segment of that page now; a search hit or a
    // stored deep link still opens it on the right half.
    SettingsSection.musicDesktopLyric => const MusicLyricPane(initialSection: SettingsSection.musicDesktopLyric),
    SettingsSection.musicHotkeys => const MusicHotkeysPane(),
    SettingsSection.musicSync => const MusicSyncPane(),
    // The equaliser is a segment of the module's own page now; a search hit
    // or a stored deep link still opens that page on the right half.
    SettingsSection.musicEq => const MusicSettingsPane(initialSection: SettingsSection.musicEq),
    SettingsSection.biliMusic => const BiliMusicSettingsPane(),
  };
}

/// One section's content pane: the section's own controls. Desktop shows it
/// as the page below its category; the mobile route shows it alone under the
/// section's name.
final class SettingsSectionPane extends StatelessWidget {
  /// The pane for [section].
  const SettingsSectionPane({required this.section, super.key});

  /// The section rendered here.
  final SettingsSection section;

  @override
  Widget build(BuildContext context) {
    final body = settingsPaneBody(section);
    final inset = PageLayoutScope.insetOf(context);
    final padding = EdgeInsets.fromLTRB(inset, DsSpace.s20, inset, DsSpace.s24);
    // Some pages own their height instead of scrolling the whole pane with
    // it: a wallpaper page fills the window with as many whole rows as fit,
    // and the font manager pins its filters over a table that scrolls by
    // itself; the accounts table keeps its pages in view the same way. The
    // height exemption is theirs alone — the wide window's measure stays,
    // so their rows keep the readable line every sibling pane holds.
    if (section == SettingsSection.webdavSync ||
        section == SettingsSection.cloudAdmin ||
        section == SettingsSection.backgroundImages ||
        section == SettingsSection.backgroundVideos ||
        section == SettingsSection.backgroundDownloads ||
        section == SettingsSection.fontApp ||
        section == SettingsSection.fontDanmaku) {
      return Padding(
        padding: padding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kSettingsContentMaxWidth),
            child: body,
          ),
        ),
      );
    }
    return SingleChildScrollView(
      padding: padding,
      child: _SettingsColumn(children: [body]),
    );
  }
}
