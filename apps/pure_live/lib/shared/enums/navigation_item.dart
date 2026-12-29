import 'package:desen_ui/desen_ui.dart';

import 'package:pure_live/l10n/translations.dart' show Translations;

/// The shell's navigation destinations. A module's menu is several blocks
/// with a divider between them (the live module reads the reference's rail
/// block for block: Search Live / Watch history, Link Parser / Multi-view, Favorites / Popular / Areas,
/// Recording centre), and settings is pinned to the sidebar's foot.
enum NavigationItem {
  /// The live branch.
  live(DsIcons.tv),

  /// The channels branch.
  channels(DsIcons.tvMinimalPlay),

  /// The history branch.
  history(DsIcons.history),

  /// The multi-view branch.
  multiview(DsIcons.galleryThumbnails),

  /// The favorites branch.
  favorites(DsIcons.heart),

  /// The hot branch.
  hot(DsIcons.flame),

  /// The zones branch.
  zones(DsIcons.grid2x2),

  /// The search branch.
  search(DsIcons.search),

  /// The link-parser branch. The network probe and image-cache clear that
  /// used to share this entry are settings utilities now.
  toolbox(DsIcons.wrench),

  /// The log console branch: the running app's records, the level, the file
  /// and the export.
  logs(DsIcons.terminal),

  /// The recording branch.
  record(DsIcons.disc),

  /// The settings branch.
  settings(DsIcons.settings),

  /// The VOD module's own entry: the station's home (推荐/热门/动态).
  vod(DsIcons.home),

  /// The video station's cinema, the reference's 影视 rail entry.
  vodPgc(DsIcons.clapperboardPlay),

  /// The video station's region browse, the reference's 分区 rail entry.
  vodRegions(DsIcons.grid2x2),

  /// The video station's ranking boards — one fixed list per board, the
  /// music station's charts shape.
  vodRankings(DsIcons.trophy),

  /// The video station's search, the reference's 搜索 rail entry.
  vodSearch(DsIcons.search),

  /// The video station's personal page, the reference's 个人 rail entry:
  /// 稍后再看, 历史, 收藏 and 追番 behind its tabs.
  vodPersonal(DsIcons.circleUser),

  /// The video station's download queue, the reference's 下载管理: the
  /// tasks on their lanes and the files they land in.
  vodDownloads(DsIcons.download),

  /// The Huya station's home shelves.
  huyaHome(DsIcons.home),

  /// The Huya station's channel directory.
  huyaChannels(DsIcons.grid2x2),

  /// The Huya station's material library (its own web surface).
  huyaMaterial(DsIcons.folderVideo),

  /// The Huya station's ranking boards.
  huyaRank(DsIcons.trophy),

  /// The Huya station's download queue, as its own page.
  huyaDownloads(DsIcons.download),

  /// The Huya station's search.
  huyaSearch(DsIcons.search),

  /// The Huya station's personal page: the videos the viewer kept and the
  /// uploaders they follow, both on this device.
  huyaPersonal(DsIcons.circleUser),

  /// The IPTV module's subscription-source manager.
  iptvSources(DsIcons.rss),

  /// The IPTV module's watch history, the reference's 最近观看.
  iptvRecent(DsIcons.history),

  /// The music module's own entry, the reference's 搜索 rail entry.
  music(DsIcons.search),

  /// The music station's discovery shelves — the day's mix, the radio, the
  /// new songs and records, the charts and playlists the source offers.
  musicDiscover(DsIcons.compass),

  /// The music module's song lists, the reference's 歌单.
  musicSonglist(DsIcons.listMusic),

  /// The music module's charts, the reference's 排行榜.
  musicToplist(DsIcons.trophy),

  /// The music module's own lists, the reference's 我的列表 — both shelves
  /// on one page; the rail's rows below open each shelf on its own.
  musicLibrary(DsIcons.libraryBig),

  /// The songs the viewer has loved, the reference's 我喜欢.
  musicFavourite(DsIcons.heart),

  /// What the viewer played last, the reference's 最近播放.
  musicRecent(DsIcons.history),

  /// The device's own music files, the reference's 本地音乐.
  musicLocal(DsIcons.folderMusic),

  /// The music module's download queue, the reference's 下载管理.
  musicDownloads(DsIcons.download),

  /// The BiliMusic module's discovery & search view.
  biliMusicHome(DsIcons.compass),

  /// The BiliMusic module's charts board.
  biliMusicCharts(DsIcons.trophy),

  /// The BiliMusic module's related-radio page.
  biliMusicRadio(DsIcons.radio),

  /// The BiliMusic module's playlists & Bilibili collections view.
  biliMusicSonglists(DsIcons.listMusic),

  /// The BiliMusic module's recent plays view.
  biliMusicRecent(DsIcons.history),

  /// The BiliMusic module's offline download queue.
  biliMusicDownloads(DsIcons.download),

  /// The BiliMusic module's device-local music — the music station's local
  /// view hosted in this window (the player is per-window, so the same page
  /// works here).
  biliMusicLocal(DsIcons.folderOpen),

  /// The hongguo station's home feed (首页).
  hongguoHome(DsIcons.home),

  /// The hongguo station's theater (剧场): the shelves, with 筛选, the
  /// boards, the new arrivals and the reservations as its doors.
  hongguoFind(DsIcons.theater),

  /// The hongguo station's newest arrivals (新剧), the browse wall under
  /// the time sort.
  hongguoLatest(DsIcons.sparkles),

  /// The hongguo station's rank boards (排行榜).
  hongguoRank(DsIcons.trophy),

  /// The hongguo station's favorites (收藏).
  hongguoFavorites(DsIcons.heart),

  /// The hongguo station's watch history (观看历史).
  hongguoHistory(DsIcons.history),

  /// The hongguo station's account reservations (账户预约).
  hongguoReservations(DsIcons.calendarClock),

  /// The hongguo station's own page (我的): the account over its history,
  /// favorites and reservation tabs.
  hongguoAccount(DsIcons.circleUser),

  /// The hongguo station's download queue, the 下载管理: the episodes on
  /// their lanes and the files they land in.
  hongguoDownloads(DsIcons.download),

  /// The hongguo station's search.
  hongguoSearch(DsIcons.search);

  NavigationItem(this.icon);

  /// The destination's icon.
  final DsIconData icon;

  /// The localized label.
  String label(Translations t) => switch (this) {
    NavigationItem.live => t.navigation.live,
    NavigationItem.channels => t.iptv.live,
    NavigationItem.history => t.navigation.history,
    NavigationItem.multiview => t.navigation.multiview,
    NavigationItem.favorites => t.navigation.favorites,
    NavigationItem.hot => t.navigation.hot,
    NavigationItem.zones => t.navigation.zones,
    NavigationItem.search => t.navigation.search,
    NavigationItem.toolbox => t.navigation.toolbox,
    NavigationItem.logs => t.toolbox.toolLogsTitle,
    NavigationItem.record => t.navigation.record,
    NavigationItem.settings => t.navigation.settings,
    NavigationItem.vod => t.vod.home,
    NavigationItem.vodPgc => t.vod.pgcTitle,
    NavigationItem.vodRegions => t.vod.regions,
    NavigationItem.vodRankings => t.vod.rankings,
    NavigationItem.vodSearch => t.vod.search,
    NavigationItem.vodPersonal => t.vod.personal,
    NavigationItem.vodDownloads => t.navigation.vodDownloads,
    NavigationItem.huyaHome => t.huya.home,
    NavigationItem.huyaChannels => t.huya.channels,
    NavigationItem.huyaMaterial => t.huya.material,
    NavigationItem.huyaRank => t.huya.rank,
    NavigationItem.huyaSearch => t.huya.search,
    NavigationItem.huyaPersonal => t.huya.personal,
    NavigationItem.huyaDownloads => t.settings.downloadManagerTitle,
    NavigationItem.iptvSources => t.iptv.sourcesTitle,
    NavigationItem.iptvRecent => t.iptv.recentTitle,
    NavigationItem.music => t.music.search,
    NavigationItem.musicDiscover => t.navigation.musicDiscover,
    NavigationItem.musicSonglist => t.navigation.musicSonglist,
    NavigationItem.musicToplist => t.navigation.musicToplist,
    NavigationItem.musicLibrary => t.navigation.musicLibrary,
    NavigationItem.musicFavourite => t.navigation.musicFavourite,
    NavigationItem.musicRecent => t.navigation.musicRecent,
    NavigationItem.musicLocal => t.navigation.musicLocal,
    NavigationItem.musicDownloads => t.navigation.musicDownloads,
    NavigationItem.biliMusicHome => t.bilimusic.navSearch,
    NavigationItem.biliMusicCharts => t.bilimusic.navCharts,
    NavigationItem.biliMusicRadio => t.bilimusic.navRadio,
    NavigationItem.biliMusicSonglists => t.bilimusic.navSonglists,
    NavigationItem.biliMusicRecent => t.bilimusic.navRecent,
    NavigationItem.biliMusicDownloads => t.bilimusic.navDownloads,
    NavigationItem.biliMusicLocal => t.bilimusic.navLocal,
    NavigationItem.hongguoHome => t.hongguo.navHome,
    NavigationItem.hongguoFind => t.hongguo.navFind,
    NavigationItem.hongguoLatest => t.hongguo.navLatest,
    NavigationItem.hongguoRank => t.hongguo.navRank,
    NavigationItem.hongguoFavorites => t.hongguo.navFavorites,
    NavigationItem.hongguoHistory => t.hongguo.navHistory,
    NavigationItem.hongguoReservations => t.hongguo.navReservations,
    NavigationItem.hongguoAccount => t.hongguo.navAccount,
    NavigationItem.hongguoDownloads => t.navigation.hongguoDownloads,
    NavigationItem.hongguoSearch => t.hongguo.navSearch,
  };
}
