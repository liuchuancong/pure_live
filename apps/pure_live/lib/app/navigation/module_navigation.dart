import 'package:flutter/widgets.dart' show Widget;

import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/modules/bilimusic/bilimusic.dart';
import 'package:pure_live/modules/hongguo/hongguo.dart';
import 'package:pure_live/modules/huya/huya.dart';
import 'package:pure_live/modules/iptv/iptv.dart';
import 'package:pure_live/modules/live/areas/areas.dart';
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/history/history.dart';
import 'package:pure_live/modules/live/multiview/multiview.dart';
import 'package:pure_live/modules/live/popular/popular.dart';
import 'package:pure_live/modules/live/recorder/recorder.dart';
import 'package:pure_live/modules/live/search/search.dart';
import 'package:pure_live/modules/live/toolbox/toolbox.dart';
import 'package:pure_live/modules/music/music.dart';
import 'package:pure_live/modules/vod/vod.dart';
import 'package:pure_live/shared/shared.dart';

/// One module's whole navigation surface, in one place.
///
/// A module is one content type (live, IPTV, VOD, music) and everything the
/// shell shows while it is selected: its app menu ([menu] — one list per
/// block, a divider drawn between blocks) and the settings sections its
/// settings surface carries ([settingsGroups]). Adding a module or reshaping
/// one is one table edit here — the desktop sidebar, the phone drawer and the
/// settings page all read this registry, so they cannot drift apart.
///
/// The live module's blocks read the reference's rail block for block:
/// Search Live / Watch history, then Link Parser / Multi-view, then
/// Favorites / Popular / Areas, then Recording centre. Settings is not part of [menu]; the shell pins it to the foot.
///
/// The live module is also the one whose pages are router branches (they keep
/// their state and own deep links); every other module's pages are looked up
/// per menu entry in [kModulePages] and rendered in place.
final class ModuleNavigation {
  /// A module's navigation definition.
  const ModuleNavigation({
    required this.menu,
    required this.landing,
    required this.settingsGroups,
    this.detached = const <NavigationItem>[],
  });

  /// The app menu's blocks, top to bottom; the sidebar draws a divider
  /// between them. Every entry is a page the menu can open.
  final List<List<NavigationItem>> menu;

  /// The module's pages that sit in no menu block but are still its own — a
  /// destination another door opens (the music search, from every page's
  /// search field). A selection on one is the module's page on screen, not a
  /// stray selection from another menu: the shell keeps it, the sidebar
  /// highlights no row for it, and the head's own search stands down for the
  /// page's.
  final List<NavigationItem> detached;

  /// Where the module lands when chosen in the app switcher: live opens on
  /// its feed (Popular), the other modules on their own entry.
  final NavigationItem landing;

  /// The settings menu's groups, top to bottom.
  final List<SettingsGroup> settingsGroups;

  /// The module's settings pages, flat and in menu order: the sidebar's
  /// rows plus the subpages they carry, so a selection landing on a
  /// subpage survives a module switch when the module offers its parent.
  List<SettingsSection> get settingsSections => [
    for (final group in settingsGroups)
      for (final section in group.sections) ...[section, ...settingsDescendantsOf(section)],
  ];
}

/// The live module's tools in their default order: multi-view, the toolbox,
/// the search and the watch history. The settings tool-order editor
/// persists this order; the recording centre is a home-menu destination,
/// not a tool, so it is not listed here. The other modules keep their own
/// menus.
const List<NavigationItem> kToolItems = [
  NavigationItem.multiview,
  NavigationItem.toolbox,
  NavigationItem.logs,
  NavigationItem.search,
  NavigationItem.history,
];

/// The settings every module shares, grouped into first-level categories.
/// Each module registers its own category first (its business pages), then
/// the app-wide ones; live inserts its business category between
/// Personalization and Playback. A category is a page listing its sections,
/// and every section listed is a pane that carries settings rows.
const SettingsGroup _personalizationGroup = (
  labelKey: 'groupPersonalization',
  sections: [SettingsSection.theme, SettingsSection.background, SettingsSection.nav, SettingsSection.browsing],
);

const SettingsGroup _liveGroup = (
  labelKey: 'groupLive',
  sections: [SettingsSection.sites, SettingsSection.refresh, SettingsSection.danmaku, SettingsSection.recording],
);

const SettingsGroup _playbackGroup = (
  labelKey: 'groupPlayback',
  sections: [SettingsSection.quality, SettingsSection.picture, SettingsSection.kernel],
);

const SettingsGroup _systemGroup = (
  labelKey: 'groupSystem',
  sections: [
    SettingsSection.startup,
    SettingsSection.window,
    SettingsSection.network,
    SettingsSection.dataCache,
    SettingsSection.logs,
    SettingsSection.backup,
  ],
);

const SettingsGroup _aboutGroup = (labelKey: 'groupAbout', sections: [SettingsSection.about]);

/// What a non-live module shares with the live one: the appearance, the
/// player's engine, the system pages and About — never the live page's own
/// rows (the navigation menu, the card layout, the picture options). Live's
/// own catalogue is left exactly as it was.
///
/// The four are written out per module rather than spliced as one list
/// because the registry is `const`: the rail a module shows is the list its
/// own row spells, in the live module's order — appearance, the module's
/// business, the engine, the system, About.
const SettingsGroup _sharedAppearanceGroup = (
  labelKey: 'groupPersonalization',
  sections: [SettingsSection.theme, SettingsSection.background],
);

const SettingsGroup _sharedPlaybackGroup = (labelKey: 'groupPlayback', sections: [SettingsSection.kernel]);

/// The module registry: one row per content type.
const Map<AppModule, ModuleNavigation> kModuleNavigation = {
  // The live home's rail: the three home destinations as one block — the
  // navigation setting orders and hides these, its default being favorites,
  // hot feed and areas — then the tools block the tool-order setting sorts:
  // multi-view, the recording centre, the link parser, the log console,
  // search and history. Each module keeps its own download page; a centre
  // entry embedding all four only duplicated the four entries.
  AppModule.live: ModuleNavigation(
    menu: [
      [NavigationItem.favorites, NavigationItem.hot, NavigationItem.zones],
      [
        NavigationItem.multiview,
        NavigationItem.record,
        NavigationItem.toolbox,
        NavigationItem.logs,
        NavigationItem.search,
        NavigationItem.history,
      ],
    ],
    landing: NavigationItem.hot,
    settingsGroups: [_personalizationGroup, _liveGroup, _playbackGroup, _systemGroup, _aboutGroup],
  ),
  AppModule.iptv: ModuleNavigation(
    // Content first: channels, source management and recent viewing. Source
    // pickers stay on the channel page for quick switching; this entry owns
    // imports, update policy, failures and deletion.
    menu: [
      [NavigationItem.channels, NavigationItem.iptvSources, NavigationItem.iptvRecent],
      [NavigationItem.record, NavigationItem.logs],
    ],
    landing: NavigationItem.channels,
    // IPTV owns its guide and sources, and shares the recorder engine's file
    // settings. Live-room detection and danmaku settings do not belong here.
    settingsGroups: [
      _sharedAppearanceGroup,
      (labelKey: 'groupIptv', sections: [SettingsSection.iptv, SettingsSection.recording]),
      _sharedPlaybackGroup,
      _systemGroup,
      _aboutGroup,
    ],
  ),
  AppModule.vod: ModuleNavigation(
    // The station's rail in the house measure — content first, tools under:
    // 主页 / 分区 / 影视 / 本地视频, then 搜索 / 个人.
    // (The reference lists 搜索 first; every module here puts its surfaces
    // ahead of its tools. Live is not an entry: the station's rooms are the
    // live module's own surface.)
    menu: [
      [
        NavigationItem.vod,
        NavigationItem.vodRankings,
        NavigationItem.vodRegions,
        NavigationItem.vodPgc,
        NavigationItem.vodLocal,
      ],
      [NavigationItem.vodSearch, NavigationItem.vodPersonal, NavigationItem.vodDownloads, NavigationItem.logs],
    ],
    landing: NavigationItem.vod,
    // The video station's own page: its Bilibili account and the app's player
    // pages it obeys. What the player does with a video — the quality it
    // opens at, the rate, what a finished part leads to — sits in the
    // playback group beside the kernel, the way live's own rail groups them.
    settingsGroups: [
      _sharedAppearanceGroup,
      (labelKey: 'groupVod', sections: [SettingsSection.vod]),
      (labelKey: 'groupPlayback', sections: [SettingsSection.kernel, SettingsSection.vodPlayback]),
      _systemGroup,
      _aboutGroup,
    ],
  ),
  AppModule.huya: ModuleNavigation(
    // The station's own header, entry for entry: 首页 · 频道 · 素材库 · 直播 ·
    // 排行榜, then its search and the log console. The first four are the
    // site's top bar; 素材库 and 直播 open the station's own web pages in the
    // in-app view, because neither is an anonymously readable listing.
    menu: [
      [NavigationItem.huyaHome, NavigationItem.huyaChannels, NavigationItem.huyaMaterial, NavigationItem.huyaRank],
      [NavigationItem.huyaSearch, NavigationItem.huyaDownloads, NavigationItem.logs],
    ],
    landing: NavigationItem.huyaHome,
    // Huya shares the app-wide groups only. The Bilibili station's account and
    // playback pages are not this module's, and Huya has no settings page of
    // its own yet — its player opens at the station's rendition ladder and the
    // viewer switches quality in the player's own menu.
    settingsGroups: [
      _sharedAppearanceGroup,
      // The station's own download queue — its page had none before, and
      // the queue is the one thing a viewer manages between videos.
      (labelKey: 'groupHuya', sections: [SettingsSection.huyaDownload]),
      _sharedPlaybackGroup,
      _systemGroup,
      _aboutGroup,
    ],
  ),
  AppModule.music: ModuleNavigation(
    // The reference players' rail, block for block: what the platforms
    // offer — the day's shelves, the plaza, the charts — then the viewer's
    // own lists (the loved songs, the recent plays, the device's files),
    // then the tools. The search is not a row: the head's field is its
    // door and its results are a page, not a place to come back to. The
    // module lands on the day's shelves, where there is something to play
    // the moment it opens.
    menu: [
      [NavigationItem.musicDiscover],
      [NavigationItem.musicSonglist, NavigationItem.musicToplist],
      [NavigationItem.musicFavourite, NavigationItem.musicRecent, NavigationItem.musicLocal],
      [
        NavigationItem.musicDownloads,
        // The shared tree's console sits with the module's own tools. Settings
        // is not a menu row here — it is not one in any other module either, and
        // the shell's own settings entry already opens inside this module's
        // groups (see app_layout's ensureWithin).
        NavigationItem.logs,
      ],
    ],
    landing: NavigationItem.musicDiscover,
    // The search results: a page of this module that no row names — the
    // head's field on every other page is its door.
    detached: [NavigationItem.music],
    // The music module's settings rail: one own heading, as every other module
    // and the live rail have — the second heading this row used to carry
    // (音效与工具) split eight pages by taste, not by kind, and read as a mess.
    // No 播放内核 group: that page writes `player.backend` (mpv, ijk,
    // better_player), the hardware decoder and the kernel's advanced switches,
    // and every one of them is read when a **room-shaped** player opens — the
    // live room and its multi-view, the IPTV play page, the hongguo player, the
    // station video page. Music plays through `media_core_audio`'s own mpv
    // audio stack and reads none of it; nothing under `modules/music` names
    // `playerKernelBackendProvider`. Left in, it is a wall of knobs that turn
    // nothing, and the viewer who moves the decoder there and hears no
    // difference stops trusting the settings that do work.
    settingsGroups: [
      _sharedAppearanceGroup,
      (
        labelKey: 'groupMusic',
        sections: [
          SettingsSection.music,
          SettingsSection.musicEq,
          SettingsSection.musicLyric,
          SettingsSection.musicSources,
          SettingsSection.musicInterface,
          SettingsSection.musicDownload,
          SettingsSection.musicHotkeys,
          SettingsSection.musicSync,
          SettingsSection.musicStorage,
        ],
      ),
      _systemGroup,
      _aboutGroup,
    ],
  ),
  AppModule.biliMusic: ModuleNavigation(
    menu: [
      // The browse pages, one content form each: discovery, the charts
      // board and the radio — then the viewer's own shelves.
      [NavigationItem.biliMusicHome, NavigationItem.biliMusicCharts, NavigationItem.biliMusicRadio],
      [NavigationItem.biliMusicSonglists, NavigationItem.biliMusicRecent, NavigationItem.biliMusicDownloads],
      // The music station's local view rides at the shelves' end: it plays
      // through this window's own music player, the same one the bar binds.
      [NavigationItem.biliMusicLocal],
      [NavigationItem.logs],
    ],
    landing: NavigationItem.biliMusicHome,
    settingsGroups: [
      _sharedAppearanceGroup,
      (labelKey: 'groupBiliMusic', sections: [SettingsSection.biliMusic]),
      _systemGroup,
      _aboutGroup,
    ],
  ),
  AppModule.hongguo: ModuleNavigation(
    // The reference's top row, entry for entry: the home feed, find-drama
    // and the boards; then the viewer's shelves — favorites, history and
    // the account reservations; then the account itself and the search.
    menu: [
      [
        NavigationItem.hongguoHome,
        NavigationItem.hongguoFind,
        NavigationItem.hongguoLatest,
        NavigationItem.hongguoRank,
      ],
      [NavigationItem.hongguoFavorites, NavigationItem.hongguoHistory, NavigationItem.hongguoReservations],
      [
        NavigationItem.hongguoAccount,
        NavigationItem.hongguoSearch,
        NavigationItem.hongguoDownloads,
        NavigationItem.logs,
      ],
    ],
    landing: NavigationItem.hongguoHome,
    // The station's own page: the companion service it asks and the
    // rendition an episode opens with. Nothing from the live room or the
    // Bilibili station belongs here.
    settingsGroups: [
      _sharedAppearanceGroup,
      (labelKey: 'groupHongguo', sections: [SettingsSection.hongguo]),
      _sharedPlaybackGroup,
      _systemGroup,
      _aboutGroup,
    ],
  ),
};

/// The navigation of [module].
ModuleNavigation navigationOf(AppModule module) => kModuleNavigation[module]!;

/// Where a module lands when chosen in the app switcher.
NavigationItem defaultNavigationItemFor(AppModule module) => navigationOf(module).landing;

/// The page a menu entry shows outside the live module. Live's entries are
/// router branches; the other modules render these pages in place, so every
/// item their menus list is a page that actually opens. Entries that share a
/// page differ only in where that page opens — the station's own tabs, the
/// IPTV module's surfaces, the music module's lists.
final Map<NavigationItem, Widget Function()> kModulePages = {
  NavigationItem.channels: IptvPage.new,
  NavigationItem.iptvSources: IptvSourcesPage.new,
  NavigationItem.iptvRecent: IptvRecentPage.new,
  NavigationItem.vod: VodPage.new,
  NavigationItem.vodPgc: VodPgcPage.new,
  NavigationItem.vodRankings: VodRankingsPage.new,
  NavigationItem.vodRegions: VodRegionsPage.new,
  NavigationItem.vodSearch: VodSearchPage.new,
  NavigationItem.vodPersonal: VodPersonalPage.new,
  NavigationItem.vodDownloads: VodDownloadsPage.new,
  NavigationItem.vodLocal: VodLocalPage.new,
  NavigationItem.huyaHome: HuyaVideoPage.new,
  NavigationItem.huyaChannels: () => const HuyaVideoPage(view: HuyaView.channels),
  NavigationItem.huyaRank: () => const HuyaVideoPage(view: HuyaView.rank),
  NavigationItem.huyaMaterial: HuyaMaterialPage.new,
  NavigationItem.huyaSearch: HuyaSearchPage.new,
  NavigationItem.huyaDownloads: HuyaDownloadsPage.new,
  NavigationItem.music: () => const MusicPage(view: MusicView.library),
  NavigationItem.musicDiscover: MusicPage.new,
  NavigationItem.musicSonglist: () => const MusicPage(view: MusicView.songlists),
  NavigationItem.musicToplist: () => const MusicPage(view: MusicView.toplists),
  NavigationItem.musicFavourite: () => const MusicPage(view: MusicView.mine),
  NavigationItem.musicRecent: () => const MusicPage(view: MusicView.mine, shelf: MusicMineShelf.recent),
  // The two shelves were one page until they each took a rail row; an entry
  // still holding the old item lands on the loved songs.
  NavigationItem.musicLibrary: () => const MusicPage(view: MusicView.mine),
  NavigationItem.musicLocal: () => const MusicPage(view: MusicView.local),
  NavigationItem.musicDownloads: () => const MusicPage(view: MusicView.downloads),
  NavigationItem.biliMusicHome: BiliMusicPage.new,
  NavigationItem.biliMusicCharts: () => const BiliMusicPage(view: BiliMusicView.charts),
  NavigationItem.biliMusicRadio: () => const BiliMusicPage(view: BiliMusicView.radio),
  NavigationItem.biliMusicSonglists: () => const BiliMusicPage(view: BiliMusicView.songlists),
  NavigationItem.biliMusicRecent: () => const BiliMusicPage(view: BiliMusicView.recent),
  NavigationItem.biliMusicDownloads: () => const BiliMusicPage(view: BiliMusicView.downloads),
  NavigationItem.biliMusicLocal: () => const BiliMusicPage(view: BiliMusicView.local),
  NavigationItem.hongguoHome: HongguoPage.new,
  NavigationItem.hongguoDownloads: HongguoDownloadsPage.new,
  NavigationItem.hongguoFind: () => const HongguoPage(view: HongguoView.find),
  NavigationItem.hongguoLatest: () => const HongguoPage(view: HongguoView.latest),
  NavigationItem.hongguoRank: () => const HongguoPage(view: HongguoView.rank),
  NavigationItem.hongguoFavorites: () => const HongguoPage(view: HongguoView.favorites),
  NavigationItem.hongguoHistory: () => const HongguoPage(view: HongguoView.history),
  NavigationItem.hongguoReservations: () => const HongguoPage(view: HongguoView.reservations),
  NavigationItem.hongguoAccount: () => const HongguoPage(view: HongguoView.account),
  NavigationItem.hongguoSearch: () => const HongguoPage(view: HongguoView.search),
  NavigationItem.favorites: FavoritesPage.new,
  NavigationItem.history: HistoryPage.new,
  NavigationItem.zones: AreasPage.new,
  NavigationItem.hot: PopularPage.new,
  NavigationItem.search: SearchPage.new,
  NavigationItem.multiview: MultiviewPage.new,
  // Live reaches this entry through its router branch; IPTV opens the same
  // engine with its own task and file scope.
  NavigationItem.record: () => const RecorderPage(scope: RecordingPageScope.iptv),
  NavigationItem.toolbox: ToolboxPage.new,
  // The log console is every module's tool, not the live rail's alone: the
  // record it reads is the one shared tree.
  NavigationItem.logs: LogsPage.new,
};
