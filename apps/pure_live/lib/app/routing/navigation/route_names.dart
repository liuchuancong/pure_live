/// The route paths, in one place: the shell's branches and the pushed
/// screens name themselves here, and nothing builds a path inline.
abstract final class RouteNames {
  /// The popular branch (the live module's landing page; the reference's
  /// `kPopular`).
  static const String popular = '/popular';

  /// The zones branch.
  static const String zones = '/zones';

  /// The live branch.
  static const String live = '/live';

  /// The favorites branch.
  static const String favorites = '/favorites';

  /// The history branch.
  static const String history = '/history';

  /// The search branch.
  static const String search = '/search';

  /// The multi-view branch.
  static const String multiview = '/multiview';

  /// The recording branch.
  static const String recorder = '/recorder';

  /// The toolbox branch.
  static const String toolbox = '/toolbox';

  /// The log console branch.
  static const String logs = '/logs';

  /// The playlist branch.
  static const String playlist = '/playlist';

  /// The live room detail, pushed on the root navigator.
  static const String room = '/room/:platform/:roomId';

  /// One area's rooms, pushed on the root navigator (the reference's
  /// `kAreaRooms`); the area object rides in as `extra`.
  static const String areaRooms = '/zones/:platform/:areaId';

  /// One IPTV channel's player, pushed on the root navigator.
  static const String iptvPlay = '/iptv/play/:channelId';

  /// The IPTV import page — playlist or guide, link, text, file, preset,
  /// phone or Xtream account — pushed on the root navigator; the launch
  /// (kind, origin, preset, link) rides in as `extra`.
  static const String iptvImport = '/iptv/import';

  /// A platform's web-search page, pushed on the root navigator; the
  /// search request rides in as `extra`.
  static const String webSearch = '/web-search';

  /// The video station's search page, pushed on the root navigator; the
  /// query rides in as `?q=`.
  static const String vodSearch = '/vod/search';

  /// The huya station's search page, pushed on the root navigator; the
  /// query rides in as `?q=`.
  static const String huyaSearch = '/huya/search';

  /// The music station's search view, pushed on the root navigator; the
  /// query rides in as `?q=`.
  static const String musicSearch = '/music/search';

  /// The hongguo station's search view, pushed on the root navigator; the
  /// query rides in as `?q=`.
  static const String hongguoSearch = '/hongguo/search';

  /// One Bilibili archive's page, pushed on the root navigator above the
  /// shell: the video station's cards open it.
  static const String vodVideo = '/vod/:bvid';

  /// One cinema title's page (its blurb, episodes and player).
  static const String vodSeason = '/vod/season/:seasonId';

  /// One Bilibili uploader's space page (their published videos); a live
  /// room's anchor door opens it.
  static const String vodUploader = '/vod/u/:mid';

  /// One Huya video's own page, pushed on the root navigator above the
  /// shell: the site's cards open it.
  static const String huyaVideo = '/huya/:vid';

  /// One Huya uploader's page.
  static const String huyaUploader = '/huya/u/:uid';

  /// A creator's replay catalog, pushed on the root navigator above the
  /// shell; the invoking room's arguments object rides in as `extra`.
  static const String archive = '/archives';

  /// One recording's archive player, pushed on the root navigator above
  /// the shell; the recording and the invoking room's arguments ride in
  /// as `extra`.
  static const String archivePlayer = '/archive/player';

  /// The music module's player, pushed on the root navigator above the shell
  /// (the reference's PlayDetail).
  static const String musicPlayer = '/music/player';

  /// One online playlist opened as a pushed detail page (sourceId, id, optional title).
  static const String musicPlaylist = '/music/playlist/:sourceId/:id';

  static String musicPlaylistFor({
    required String sourceId,
    required String playlistId,
    String? title,
  }) {
    final query = Uri(queryParameters: {if (title != null && title.isNotEmpty) 'title': title}).query;
    return '/music/playlist/${Uri.encodeComponent(sourceId)}/${Uri.encodeComponent(playlistId)}'
        '${query.isEmpty ? '' : '?$query'}';
  }

  /// One BiliMusic work's detail page (cover, parts, UP, interactions, comments).
  static const String biliMusicVideo = '/bilimusic/video/:bvid';

  static String biliMusicVideoFor(String bvid, {int? page}) {
    final query = Uri(queryParameters: {if (page != null && page > 1) 'p': '$page'}).query;
    return '/bilimusic/video/${Uri.encodeComponent(bvid)}${query.isEmpty ? '' : '?$query'}';
  }

  /// The location of a Bilibili video, with its part index (`?p=`) when given.
  static String vodVideoFor(String bvid, {int? part}) {
    final query = Uri(queryParameters: {if (part != null && part > 1) 'p': '$part'}).query;
    return '/vod/${Uri.encodeComponent(bvid)}${query.isEmpty ? '' : '?$query'}';
  }

  /// The location of a PGC season's page, landing on [episodeId] when given.
  static String vodSeasonFor(int seasonId, {int? episodeId}) {
    final query = Uri(queryParameters: {if (episodeId != null && episodeId > 0) 'ep': '$episodeId'}).query;
    return '/vod/season/$seasonId${query.isEmpty ? '' : '?$query'}';
  }

  /// The BiliMusic module's player, pushed above the shell.
  static const String biliMusicPlayer = '/bilimusic/player';

  /// One BiliMusic playlist page, pushed above the shell.
  static const String biliMusicPlaylist = '/bilimusic/playlist/:id';

  /// The location of one BiliMusic playlist's page.
  static String biliMusicPlaylistFor(String id) => '/bilimusic/playlist/${Uri.encodeComponent(id)}';

  /// The sound-effect centre, pushed above the shell: the mini bar opens it
  /// without leaving the page the viewer was browsing.
  static const String musicEffects = '/music/effects';

  /// One album's page, pushed above the shell: a song's album line and an
  /// artist's album cards open it.
  static const String musicAlbum = '/music/album/:sourceId/:albumId';

  /// The location of [albumId]'s page on [sourceId].
  static String musicAlbumFor(String sourceId, String albumId) =>
      '/music/album/${Uri.encodeComponent(sourceId)}/${Uri.encodeComponent(albumId)}';

  /// One artist's page, pushed above the shell: a song's artist line and an
  /// album's artist open it.
  static const String musicArtist = '/music/artist/:sourceId/:artist';

  /// The location of [artist]'s page on [sourceId], carrying the platform's
  /// artist id when the caller already knows it.
  static String musicArtistFor(String sourceId, String artist, {String? artistId}) {
    final query = Uri(queryParameters: {if (artistId != null && artistId.isNotEmpty) 'id': artistId}).query;
    return '/music/artist/${Uri.encodeComponent(sourceId)}/${Uri.encodeComponent(artist)}'
        '${query.isEmpty ? '' : '?$query'}';
  }

  /// One artist's 全部专辑 page, pushed above the shell: the artist page's
  /// album rail opens it.
  static const String musicArtistAlbums = '/music/artist/:sourceId/:artist/albums';

  /// The location of [artist]'s discography on [sourceId], carrying the
  /// platform's artist id when the caller already knows it.
  static String musicArtistAlbumsFor(String sourceId, String artist, {String? artistId}) {
    final query = Uri(queryParameters: {if (artistId != null && artistId.isNotEmpty) 'id': artistId}).query;
    return '/music/artist/${Uri.encodeComponent(sourceId)}/${Uri.encodeComponent(artist)}/albums'
        '${query.isEmpty ? '' : '?$query'}';
  }

  /// The similar-songs page, pushed above the shell: the player's more menu
  /// and a row's own verbs open it for one track.
  static const String musicSimilar = '/music/similar/:sourceId/:trackId';

  /// The location of the songs the platform holds close to a track the route
  /// names by its id, with the title, artist and platform artist id riding
  /// the query — the relation endpoints read the pair, the page reads the rest.
  static String musicSimilarFor(
    String sourceId, {
    required String trackId,
    required String title,
    required String artist,
    String? artistId,
  }) {
    final query = Uri(
      queryParameters: {
        'title': title,
        'artist': artist,
        if (artistId != null && artistId.isNotEmpty) 'artistId': artistId,
      },
    ).query;
    return '/music/similar/${Uri.encodeComponent(sourceId)}/${Uri.encodeComponent(trackId)}'
        '${query.isEmpty ? '' : '?$query'}';
  }

  /// One shelf of the music library's own catalog — an album, artist, genre
  /// or folder of the viewer's files, or a smart list — pushed above the
  /// shell: the library's grids and the smart rail open it.
  static const String musicCollection = '/music/collection';

  /// The location of one shelf: [kind] names the shelf (`album`/`artist`/
  /// `genre`/`folder`/`smart`), [key] the shelf's own identity.
  static String musicCollectionFor({required String kind, required String key}) {
    final query = Uri(queryParameters: {'kind': kind, 'key': key}).query;
    return '$musicCollection?$query';
  }

  /// One hongguo series' page (its metadata, episodes and the way into the
  /// player), pushed on the root navigator above the shell: the station's
  /// cards open it.
  static const String hongguoSeries = '/hongguo/series/:seriesId';

  /// One hongguo episode's player, pushed above the series page: the play
  /// card and the episode shelf open it.
  static const String hongguoPlayer = '/hongguo/series/:seriesId/play';

  /// The location of the hongguo player for [seriesId], at [vid] and
  /// [resumeSeconds] when the caller chose them.
  static String hongguoPlayerFor(String seriesId, {String? vid, double? resumeSeconds, int? index}) {
    final query = Uri(
      queryParameters: {
        if (vid != null && vid.isNotEmpty) 'vid': vid,
        if (resumeSeconds != null && resumeSeconds > 5) 'resume': '${resumeSeconds.round()}',
        if (index != null && index > 0) 'index': '$index',
      },
    ).query;
    return '/hongguo/series/${Uri.encodeComponent(seriesId)}/play${query.isEmpty ? '' : '?$query'}';
  }

  /// The location of one hongguo series' detail page.
  static String hongguoSeriesFor(String seriesId) =>
      '/hongguo/series/${Uri.encodeComponent(seriesId)}';

  /// The settings branch.
  static const String settings = '/settings';

  /// One settings category, pushed as its own route on the phone: the
  /// settings list opens a category, the category opens its sections.
  static const String settingsCategory = '/settings/category/:category';

  /// The location of [category]'s page.
  static String settingsCategoryFor(String category) => '/settings/category/${Uri.encodeComponent(category)}';

  /// One settings section, pushed as its own route on the phone: the
  /// mobile settings menu navigates into submenus, the desktop pane does
  /// not leave the page.
  static const String settingsSection = '/settings/:section';

  /// A pushed player screen, above the shell.
  static const String player = '/player';
}
