import 'package:desen_ui/desen_ui.dart';

import 'package:pure_live/l10n/translations.dart';

/// One first-level settings category: a label key (resolved through the
/// settings namespace) and the section pages it carries. The module registry
/// owns the groups; this shared type lets the settings surface and the
/// session helpers read them without importing a widget.
typedef SettingsGroup = ({String labelKey, List<SettingsSection> sections});

/// The settings surface's pages.
///
/// The surface is two levels: the menus list first-level categories
/// ([SettingsGroup]s), and a category's page lists the section pages it
/// carries — no value here is a pure index. A subpage (an entry in
/// [settingsChildrenOf]) is reached from its parent section's pane and
/// keeps the parent's category lit.
///
/// Fourteen values are deep-link aliases only: the old category and
/// overview pages they name no longer exist, [of] resolves them to the
/// page that now carries the content, and no sidebar row or search hit
/// offers them.
enum SettingsSection {
  // 个性化 group.
  theme(DsIcons.palette),
  fontApp(DsIcons.type),
  background(DsIcons.wallpaper),
  backgroundImages(DsIcons.image),
  backgroundRandom(DsIcons.shuffle),
  backgroundVideos(DsIcons.film),
  backgroundColors(DsIcons.palette),
  backgroundDevice(DsIcons.upload),
  backgroundDownloads(DsIcons.folderOpen),
  nav(DsIcons.panelLeft),
  navHomeMenu(DsIcons.listTodo),
  navToolOrder(DsIcons.listOrdered),
  browsing(DsIcons.layoutGrid),
  // 直播 group.
  sites(DsIcons.earth),
  sitesDisplay(DsIcons.listOrdered),
  nodes(DsIcons.activity),
  accounts(DsIcons.userRound),
  refresh(DsIcons.refreshCw),
  followTags(DsIcons.tag),
  danmaku(DsIcons.messageCircle),
  fontDanmaku(DsIcons.type),
  danmakuDisplay(DsIcons.list),
  shield(DsIcons.shield),
  recording(DsIcons.disc),
  // 播放 group.
  quality(DsIcons.hd),
  picture(DsIcons.rectangleHorizontal),
  floatingWindow(DsIcons.pictureInPicture2),
  audience(DsIcons.eye),
  kernel(DsIcons.cpu),
  kernelAdvanced(DsIcons.slidersHorizontal),
  playerGuide(DsIcons.bookOpenText),
  // 系统 group.
  startup(DsIcons.rocket),
  window(DsIcons.appWindow),
  network(DsIcons.globe),
  dataCache(DsIcons.database),
  storageFolders(DsIcons.hardDrive),
  logs(DsIcons.terminal),
  backup(DsIcons.databaseBackup),
  localBackup(DsIcons.folderArchive),
  webdavSync(DsIcons.cloudUpload),
  webdavAutoBackup(DsIcons.calendarClock),
  webdavHelp(DsIcons.circleQuestionMark),
  cloudBackup(DsIcons.cloud),
  cloudAdmin(DsIcons.users),
  lanSync(DsIcons.refreshCw),
  // 关于 / module groups.
  about(DsIcons.info),
  iptv(DsIcons.tvMinimalPlay),
  iptvBrowse(DsIcons.slidersHorizontal),
  iptvGroups(DsIcons.layers),
  vod(DsIcons.clapperboardPlay),
  vodPlayback(DsIcons.playCircle),
  vodDownload(DsIcons.download),
  vodInterface(DsIcons.layoutDashboard),
  music(DsIcons.discMusic),
  musicInterface(DsIcons.layoutList),
  musicStorage(DsIcons.hardDrive),
  musicSources(DsIcons.rss),
  musicDownload(DsIcons.download),
  musicLyric(DsIcons.captions),
  musicDesktopLyric(DsIcons.monitor),
  musicHotkeys(DsIcons.keyboard),
  musicSync(DsIcons.cloudSync),
  musicEq(DsIcons.audioWaveform),
  biliMusic(DsIcons.headphones),
  hongguo(DsIcons.clapperboardHeart),
  hongguoInterface(DsIcons.layoutGrid),
  hongguoDownload(DsIcons.download),
  hongguoDanmaku(DsIcons.captions),
  hongguoDevice(DsIcons.smartphone),
  huyaDownload(DsIcons.download),
  // Deep-link aliases: their content lives on another page now (see
  // [aliasTarget]); kept readable so stored links never 404.
  personalization(DsIcons.brushFlat),
  live(DsIcons.live),
  playback(DsIcons.monitorPlay),
  system(DsIcons.settings),
  appearance(DsIcons.palette),
  general(DsIcons.appWindow),
  sources(DsIcons.earth),
  typography(DsIcons.type),
  miniDanmaku(DsIcons.pictureInPicture),
  video(DsIcons.video),
  backgroundGuide(DsIcons.batteryCharging),
  lanRemote(DsIcons.remote),
  audio(DsIcons.volume),
  data(DsIcons.database),
  cache(DsIcons.archive),
  // The card's page is the sample itself, opened from [browsing].
  roomCard(DsIcons.idCard);

  SettingsSection(this.icon);

  /// The entry's icon.
  final DsIconData icon;

  /// The entry's name.
  String label(Translations t) => switch (this) {
    SettingsSection.theme => t.settings.navTheme,
    SettingsSection.fontApp => t.settings.fontManagerTitle,
    SettingsSection.background => t.settings.navBackground,
    SettingsSection.backgroundImages => t.settings.backgroundImagesTitle,
    SettingsSection.backgroundRandom => t.settings.navRandomWallpaper,
    SettingsSection.backgroundVideos => t.settings.backgroundVideosTitle,
    SettingsSection.backgroundColors => t.settings.backgroundColorsTitle,
    SettingsSection.backgroundDevice => t.settings.backgroundDeviceTitle,
    SettingsSection.backgroundDownloads => t.settings.downloadManagerTitle,
    SettingsSection.nav => t.settings.navNavigation,
    SettingsSection.navHomeMenu => t.settings.navHomeMenuTitle,
    SettingsSection.navToolOrder => t.settings.toolsOrder,
    SettingsSection.browsing => t.settings.navBrowsing,
    SettingsSection.roomCard => t.settings.roomCardSettingsTitle,
    SettingsSection.sites => t.settings.navSites,
    SettingsSection.sitesDisplay => t.settings.sitesDisplay,
    SettingsSection.nodes => t.toolbox.toolNetworkTitle,
    SettingsSection.accounts => t.settings.navAccounts,
    SettingsSection.refresh => t.settings.navRefresh,
    SettingsSection.followTags => t.settings.tagManagement,
    SettingsSection.danmaku => t.settings.navDanmaku,
    SettingsSection.fontDanmaku => t.settings.danmakuFont,
    SettingsSection.danmakuDisplay => t.settings.danmakuList,
    SettingsSection.shield => t.settings.navShield,
    SettingsSection.recording => t.settings.navRecording,
    SettingsSection.quality => t.settings.qualityAudioTitle,
    SettingsSection.picture => t.settings.navPicture,
    SettingsSection.floatingWindow => t.settings.navFloatingWindow,
    SettingsSection.audience => t.settings.navAudience,
    SettingsSection.kernel => t.settings.navKernel,
    SettingsSection.kernelAdvanced => t.settings.kernelAdvancedTitle,
    SettingsSection.playerGuide => t.settings.playerGuide,
    SettingsSection.startup => t.settings.navStartup,
    SettingsSection.window => t.settings.navWindow,
    SettingsSection.network => t.settings.navProxy,
    SettingsSection.dataCache => t.settings.navDataCache,
    SettingsSection.storageFolders => t.settings.storageFolders,
    SettingsSection.logs => t.settings.navLogs,
    SettingsSection.backup => t.settings.navBackup,
    SettingsSection.localBackup => t.settings.localBackupTitle,
    SettingsSection.lanSync => t.settings.lanSync,
    SettingsSection.webdavSync => t.settings.webdavSyncTitle,
    SettingsSection.webdavAutoBackup => t.settings.webdavAutoBackupTitle,
    SettingsSection.webdavHelp => t.settings.webdavHelpTitle,
    SettingsSection.cloudBackup => t.settings.cloudBackupTitle,
    SettingsSection.cloudAdmin => t.settings.cloudAdminTitle,
    SettingsSection.about => t.settings.navAbout,
    SettingsSection.iptv => t.settings.navIptv,
    SettingsSection.iptvBrowse => t.settings.navIptvBrowse,
    SettingsSection.iptvGroups => t.settings.navIptvGroups,
    SettingsSection.vod => t.settings.navVod,
    SettingsSection.vodPlayback => t.settings.navVodPlayback,
    SettingsSection.vodDownload => t.settings.vodDownloadTitle,
    SettingsSection.vodInterface => t.settings.navVodInterface,
    SettingsSection.music => t.settings.navMusicPlay,
    SettingsSection.musicInterface => t.settings.navMusicInterface,
    SettingsSection.musicStorage => t.settings.navMusicStorage,
    SettingsSection.musicSources => t.settings.navMusicSources,
    SettingsSection.musicDownload => t.settings.navMusicDownload,
    SettingsSection.musicLyric => t.settings.navMusicLyric,
    SettingsSection.musicDesktopLyric => t.settings.navMusicDesktopLyric,
    SettingsSection.musicHotkeys => t.settings.navMusicHotkeys,
    SettingsSection.musicSync => t.settings.navMusicSync,
    SettingsSection.musicEq => t.settings.navMusicEq,
    SettingsSection.biliMusic => t.settings.navBiliMusic,
    SettingsSection.hongguo => t.settings.navHongguo,
    SettingsSection.hongguoInterface => t.settings.navHongguoInterface,
    SettingsSection.hongguoDownload => t.settings.hongguoDownloadTitle,
    SettingsSection.hongguoDanmaku => t.settings.navHongguoDanmaku,
    SettingsSection.hongguoDevice => t.settings.navHongguoDevice,
    SettingsSection.huyaDownload => t.settings.huyaDownloadTitle,
    // Aliases: their pre-merge words, kept for anything still naming them.
    SettingsSection.personalization => t.settings.navPersonalization,
    SettingsSection.live => t.settings.navLive,
    SettingsSection.playback => t.settings.navPlayback,
    SettingsSection.system => t.settings.navSystem,
    SettingsSection.appearance => t.settings.navAppearance,
    SettingsSection.typography => t.settings.navTypography,
    SettingsSection.general => t.settings.navGeneral,
    SettingsSection.sources => t.settings.navLiveSources,
    SettingsSection.miniDanmaku => t.settings.navMiniDanmaku,
    SettingsSection.video => t.settings.navPlaybackPreferences,
    SettingsSection.backgroundGuide => t.settings.navBackgroundGuide,
    SettingsSection.lanRemote => t.settings.navLanRemote,
    SettingsSection.audio => t.settings.navAudio,
    SettingsSection.data => t.settings.navData,
    SettingsSection.cache => t.settings.navCache,
  };

  /// One line on what the section manages.
  String description(Translations t) => switch (this) {
    SettingsSection.theme => t.settings.themePageDescription,
    SettingsSection.fontApp => t.settings.fontManagerDescription,
    SettingsSection.background => t.settings.backgroundDescription,
    SettingsSection.backgroundImages => t.settings.backgroundImagesDescription,
    SettingsSection.backgroundRandom => t.settings.randomWallpaperDescription,
    SettingsSection.backgroundVideos => t.settings.backgroundVideosDescription,
    SettingsSection.backgroundColors => t.settings.backgroundColorsDescription,
    SettingsSection.backgroundDevice => t.settings.backgroundDeviceDescription,
    SettingsSection.backgroundDownloads => t.settings.downloadManagerDesc,
    SettingsSection.nav => t.settings.navigationDescription,
    SettingsSection.navHomeMenu => t.settings.navHomeMenuDescription,
    SettingsSection.navToolOrder => t.settings.toolsOrderDesc,
    SettingsSection.browsing => t.settings.browsingPageDescription,
    SettingsSection.roomCard => t.settings.roomCardSettingsDescription,
    SettingsSection.sites => t.settings.sitesDescription,
    SettingsSection.sitesDisplay => t.settings.sitesDisplayDesc,
    SettingsSection.nodes => t.toolbox.toolNetworkDescription,
    SettingsSection.accounts => t.settings.accountsPageDescription,
    SettingsSection.refresh => t.settings.refreshDescription,
    SettingsSection.followTags => t.settings.tagManagementDesc,
    SettingsSection.danmaku => t.settings.danmakuDescription,
    SettingsSection.fontDanmaku => t.settings.danmakuFontManagerDescription,
    SettingsSection.shield => t.settings.shieldDescription,
    SettingsSection.recording => t.settings.recordingDescription,
    SettingsSection.quality => t.settings.qualityAudioDescription,
    SettingsSection.picture => t.settings.picturePageDescription,
    SettingsSection.floatingWindow => t.settings.floatingWindowPageDescription,
    SettingsSection.audience => t.settings.audiencePageDescription,
    SettingsSection.kernel => t.settings.kernelDescription,
    SettingsSection.kernelAdvanced => t.settings.kernelAdvancedDescription,
    SettingsSection.playerGuide => t.settings.playerGuideDesc,
    SettingsSection.startup => t.settings.startupPageDescription,
    SettingsSection.window => t.settings.windowPageDescription,
    SettingsSection.network => t.settings.proxyDescription,
    SettingsSection.dataCache => t.settings.dataCacheDescription,
    SettingsSection.storageFolders => t.settings.storageFoldersDescription,
    SettingsSection.logs => t.settings.logPageDescription,
    SettingsSection.backup => t.settings.backupDescription,
    SettingsSection.localBackup => t.settings.localBackupDescription,
    SettingsSection.lanSync => t.settings.lanSyncDescription,
    SettingsSection.webdavSync => t.settings.webdavSyncDescription,
    SettingsSection.webdavAutoBackup => t.settings.webdavAutoBackupDescription,
    SettingsSection.webdavHelp => t.settings.webdavHelpDescription,
    SettingsSection.cloudBackup => t.settings.cloudBackupDescription,
    SettingsSection.cloudAdmin => t.settings.cloudAdminDescription,
    SettingsSection.about => t.settings.aboutDescription,
    SettingsSection.iptv => t.settings.iptvDescription,
    SettingsSection.iptvBrowse => t.settings.iptvBrowseDescription,
    SettingsSection.iptvGroups => t.settings.iptvGroupsDescription,
    SettingsSection.vod => t.settings.vodDescription,
    SettingsSection.vodPlayback => t.settings.vodPlaybackDescription,
    SettingsSection.vodDownload => t.settings.vodDownloadDescription,
    SettingsSection.vodInterface => t.settings.vodInterfaceDescription,
    SettingsSection.music => t.settings.musicPlaybackDescription,
    SettingsSection.musicInterface => t.settings.musicInterfaceDescription,
    SettingsSection.musicStorage => t.settings.musicStorageDescription,
    SettingsSection.musicSources => t.settings.musicSourcesDescription,
    SettingsSection.musicDownload => t.settings.musicDownloadDescription,
    SettingsSection.musicLyric => t.settings.musicLyricDescription,
    SettingsSection.musicDesktopLyric => t.settings.musicDesktopLyricDescription,
    SettingsSection.musicHotkeys => t.settings.musicHotkeysDescription,
    SettingsSection.musicSync => t.settings.musicSyncDescription,
    SettingsSection.musicEq => t.settings.musicEqDescription,
    SettingsSection.biliMusic => t.settings.biliMusicSettingsDescription,
    SettingsSection.hongguo => t.settings.hongguoDescription,
    SettingsSection.hongguoInterface => t.settings.hongguoInterfaceDesc,
    SettingsSection.hongguoDownload => t.settings.hongguoDownloadDescription,
    SettingsSection.hongguoDanmaku => t.settings.hongguoDanmakuDesc,
    SettingsSection.hongguoDevice => t.settings.hongguoDeviceDesc,
    SettingsSection.huyaDownload => t.settings.huyaDownloadDescription,
    SettingsSection.personalization => t.settings.personalizationDescription,
    SettingsSection.live => t.settings.liveSettingsDescription,
    SettingsSection.playback => t.settings.playbackSettingsDescription,
    SettingsSection.system => t.settings.systemDescription,
    SettingsSection.appearance => t.settings.appearanceDescription,
    SettingsSection.typography => t.settings.typographyPageDescription,
    SettingsSection.general => t.settings.generalDescription,
    SettingsSection.sources => t.settings.liveSourcesDescription,
    SettingsSection.danmakuDisplay => t.settings.danmakuDisplayDescription,
    SettingsSection.miniDanmaku => t.settings.miniDanmakuDescription,
    SettingsSection.video => t.settings.videoDescription,
    SettingsSection.backgroundGuide => t.settings.backgroundGuideDescription,
    SettingsSection.lanRemote => t.settings.lanRemoteDescription,
    SettingsSection.audio => t.settings.audioPageDescription,
    SettingsSection.data => t.settings.dataDescription,
    SettingsSection.cache => t.settings.cacheDescription,
  };

  /// The subpage's parent row, or null for a row the sidebar lists
  /// directly (every alias answers null; it resolves through [aliasTarget]
  /// before the tree is consulted).
  SettingsSection? get parentSection => switch (this) {
    SettingsSection.fontApp => SettingsSection.theme,
    SettingsSection.fontDanmaku => SettingsSection.danmaku,
    SettingsSection.backgroundImages ||
    SettingsSection.backgroundRandom ||
    SettingsSection.backgroundVideos ||
    SettingsSection.backgroundColors ||
    SettingsSection.backgroundDevice ||
    SettingsSection.backgroundDownloads => SettingsSection.background,
    // The sound effects page is a rail row of its own now; only the desktop
    // lyric still lives as a tab of the lyric page.
    SettingsSection.musicDesktopLyric => SettingsSection.musicLyric,
    SettingsSection.accounts => SettingsSection.sites,
    SettingsSection.sitesDisplay => SettingsSection.sites,
    // The probe reads the same platforms the display row lists, so its entry
    // sits under that row on the sites page rather than under the proxy page.
    SettingsSection.nodes => SettingsSection.sites,
    SettingsSection.navHomeMenu || SettingsSection.navToolOrder => SettingsSection.nav,
    SettingsSection.followTags => SettingsSection.sites,
    SettingsSection.shield || SettingsSection.danmakuDisplay => SettingsSection.danmaku,
    SettingsSection.floatingWindow => SettingsSection.picture,
    SettingsSection.audience => SettingsSection.browsing,
    SettingsSection.backgroundGuide => SettingsSection.picture,
    SettingsSection.lanRemote => SettingsSection.network,
    SettingsSection.kernelAdvanced => SettingsSection.kernel,
    // The guide is a page beside the advanced one, not under it: the menu
    // lists the kernel, so both children hang from that row (two pages
    // deep, never three).
    SettingsSection.playerGuide => SettingsSection.kernel,
    SettingsSection.iptvBrowse || SettingsSection.iptvGroups => SettingsSection.iptv,
    SettingsSection.vodDownload || SettingsSection.vodInterface => SettingsSection.vod,
    // The help and the schedule are pages beside the WebDAV one, not under
    // it: the menu lists the backup, so all four children hang from that row.
    SettingsSection.localBackup ||
    SettingsSection.webdavSync ||
    SettingsSection.lanSync ||
    SettingsSection.webdavHelp ||
    SettingsSection.webdavAutoBackup ||
    SettingsSection.cloudBackup ||
    SettingsSection.cloudAdmin => SettingsSection.backup,
    SettingsSection.hongguoInterface || SettingsSection.hongguoDownload => SettingsSection.hongguo,
    SettingsSection.hongguoDanmaku => SettingsSection.hongguo,
    SettingsSection.hongguoDevice => SettingsSection.hongguo,
    SettingsSection.storageFolders => SettingsSection.dataCache,
    _ => null,
  };

  /// The page a deep-link alias now lives on; null for a real page. The
  /// alias never renders its own pane — [of] resolves it before anything
  /// else reads it, and the settings dispatch maps it defensively too.
  SettingsSection? get aliasTarget => switch (this) {
    SettingsSection.personalization || SettingsSection.appearance => SettingsSection.theme,
    SettingsSection.typography => SettingsSection.theme,
    SettingsSection.live || SettingsSection.sources => SettingsSection.sites,
    SettingsSection.playback || SettingsSection.video || SettingsSection.audio => SettingsSection.quality,
    SettingsSection.system => SettingsSection.startup,
    SettingsSection.general => SettingsSection.browsing,
    SettingsSection.miniDanmaku => SettingsSection.danmaku,
    SettingsSection.roomCard => SettingsSection.browsing,
    SettingsSection.data || SettingsSection.cache => SettingsSection.dataCache,
    _ => null,
  };

  /// The page itself, or the page an alias names: everything downstream
  /// (dispatch, highlight, search) works on canonical pages only.
  SettingsSection get canonical => aliasTarget ?? this;

  /// The sidebar row this page highlights: its parent row when it is a
  /// subpage, else itself.
  SettingsSection get menuSection {
    var current = canonical;
    for (var parent = current.parentSection; parent != null; parent = parent.parentSection) {
      current = parent;
    }
    return current;
  }

  /// Whether this page is reached through its parent row rather than the
  /// sidebar.
  bool get isNested => parentSection != null;

  /// Parses the route's segment; an alias resolves to the page that now
  /// carries the content, null when the name is not a section at all.
  static SettingsSection? of(String name) {
    for (final section in SettingsSection.values) {
      if (section.name == name) return section.canonical;
    }
    return null;
  }
}

/// The pages under [category], one level deep. Empty for a leaf.
List<SettingsSection> settingsChildrenOf(SettingsSection category) => switch (category) {
  SettingsSection.background => const [
    // The built-in palette leads: it is the source that needs no network and
    // the one the reference's own background page puts first.
    SettingsSection.backgroundColors,
    SettingsSection.backgroundImages,
    SettingsSection.backgroundRandom,
    SettingsSection.backgroundVideos,
    SettingsSection.backgroundDevice,
    SettingsSection.backgroundDownloads,
  ],
  SettingsSection.sites => const [
    SettingsSection.sitesDisplay,
    SettingsSection.nodes,
    SettingsSection.accounts,
    SettingsSection.followTags,
  ],
  SettingsSection.browsing => const [SettingsSection.audience],
  SettingsSection.picture => const [SettingsSection.backgroundGuide, SettingsSection.floatingWindow],
  SettingsSection.network => const [SettingsSection.lanRemote],
  // The equaliser is the music page's second segment and the desktop window
  // the lyric page's: the panes build their segments out of this table, so
  // the tab a deep link opens and the section it names are one and the same.
  SettingsSection.musicLyric => const [SettingsSection.musicDesktopLyric],
  SettingsSection.nav => const [SettingsSection.navHomeMenu, SettingsSection.navToolOrder],
  SettingsSection.danmaku => const [SettingsSection.shield],
  SettingsSection.kernel => const [SettingsSection.kernelAdvanced, SettingsSection.playerGuide],
  SettingsSection.iptv => const [
    SettingsSection.iptvBrowse,
    SettingsSection.iptvGroups,
    // The app's own picture and sound pages, which this module's player
    // reads; the entries are in the module's pane, so the table names them.
    SettingsSection.picture,
    SettingsSection.quality,
  ],
  SettingsSection.vod => const [
    SettingsSection.picture,
    SettingsSection.quality,
    SettingsSection.vodDownload,
    SettingsSection.vodInterface,
  ],
  SettingsSection.backup => const [
    SettingsSection.localBackup,
    SettingsSection.cloudBackup,
    SettingsSection.cloudAdmin,
    SettingsSection.webdavSync,
    SettingsSection.webdavAutoBackup,
    SettingsSection.webdavHelp,
    SettingsSection.lanSync,
  ],
  SettingsSection.dataCache => const [SettingsSection.storageFolders],
  SettingsSection.hongguo => const [
    SettingsSection.picture,
    SettingsSection.quality,
    SettingsSection.hongguoInterface,
    SettingsSection.hongguoDownload,
    SettingsSection.hongguoDanmaku,
    SettingsSection.hongguoDevice,
  ],
  _ => const [],
};

/// Every page under [section], at any depth: its own children first, then
/// theirs, in reading order.
List<SettingsSection> settingsDescendantsOf(SettingsSection section) {
  final children = <SettingsSection>{
    ...settingsChildrenOf(section),
    // Some nested pages (the two font managers, for example) are reached from
    // their parent's row rather than represented by a pane segment. Keep them
    // searchable without adding or reordering the parent's visible segments.
    for (final candidate in SettingsSection.values)
      if (candidate.canonical.parentSection?.canonical == section.canonical) candidate.canonical,
  };
  return [
    for (final child in children) ...[child, ...settingsDescendantsOf(child)],
  ];
}

/// Every page the settings search may open: the menu's rows plus the
/// subpages behind them, which are not rows of the menu themselves.
List<SettingsSection> settingsSearchSections(Iterable<SettingsGroup> groups) {
  final sections = [for (final group in groups) ...group.sections];
  for (var index = 0; index < sections.length; index++) {
    for (final child in settingsDescendantsOf(sections[index])) {
      if (!sections.contains(child)) sections.add(child);
    }
  }
  return sections;
}

/// The page a category opens straight away when it carries exactly one: a
/// chooser with a single row is a step with nothing to choose. About and the
/// module-owned categories are all single-page groups.
SettingsSection? settingsSolePageOf(SettingsGroup group) => group.sections.length == 1 ? group.sections.single : null;

/// A group label's words. The five app-wide groups reuse the category
/// names the old overview pages carried.
String settingsGroupLabel(Translations t, String key) => switch (key) {
  'groupPersonalization' => t.settings.navPersonalization,
  'groupLive' => t.settings.navLive,
  'groupPlayback' => t.settings.navPlayback,
  'groupSystem' => t.settings.navSystem,
  'groupApp' => t.settings.groupApp,
  'groupIptv' => t.settings.navIptv,
  'groupVod' => t.settings.navVod,
  'groupMusic' => t.settings.navMusic,
  'groupBiliMusic' => t.settings.navBiliMusic,
  'groupHongguo' => t.settings.navHongguo,
  'groupHuya' => t.settings.huyaDownloadTitle,
  'groupData' => t.settings.groupData,
  'groupAbout' => t.settings.groupAbout,
  _ => key,
};

/// One line on what a group carries: the category rows' description.
String settingsGroupDescription(Translations t, String key) => switch (key) {
  'groupPersonalization' => t.settings.personalizationDescription,
  'groupLive' => t.settings.liveSettingsDescription,
  'groupPlayback' => t.settings.playbackSettingsDescription,
  'groupSystem' => t.settings.systemDescription,
  'groupApp' => t.settings.generalDescription,
  'groupIptv' => t.settings.iptvDescription,
  'groupVod' => t.settings.vodDescription,
  'groupMusic' => t.settings.musicSettingsDescription,
  'groupBiliMusic' => t.settings.biliMusicSettingsDescription,
  'groupHongguo' => t.settings.hongguoDescription,
  'groupHuya' => t.settings.huyaDownloadDescription,
  'groupData' => t.settings.dataCacheDescription,
  'groupAbout' => t.settings.aboutDescription,
  _ => '',
};

/// The glyph a group's row carries in the category menus.
DsIconData settingsGroupIcon(String key) => switch (key) {
  'groupPersonalization' => DsIcons.palette,
  'groupLive' => DsIcons.live,
  'groupPlayback' => DsIcons.monitorPlay,
  'groupSystem' => DsIcons.settings,
  'groupApp' => DsIcons.appWindow,
  'groupIptv' => DsIcons.tvMinimalPlay,
  'groupVod' => DsIcons.clapperboardPlay,
  'groupMusic' => DsIcons.discMusic,
  'groupBiliMusic' => DsIcons.headphones,
  'groupHongguo' => DsIcons.clapperboardHeart,
  'groupHuya' => DsIcons.videoSparkle,
  'groupData' => DsIcons.database,
  'groupAbout' => DsIcons.info,
  _ => DsIcons.settings,
};

/// The group [section] belongs to: the group that lists its top-level page.
/// A nested page follows its menu section up to the row the group carries.
SettingsGroup? settingsGroupOf(Iterable<SettingsGroup> groups, SettingsSection section) {
  final menu = section.canonical.menuSection;
  for (final group in groups) {
    if (group.sections.contains(menu)) return group;
  }
  return null;
}

/// The group the settings surface opens on when nothing else is chosen: the
/// app-wide first group every module carries.
const String kSettingsDefaultGroupKey = 'groupPersonalization';
