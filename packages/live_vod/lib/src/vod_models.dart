// The video-on-demand models: what a source finds, what a page carries and
// what a player is handed. One file for every record so the client is only
// about talking to the platform.

/// One video a platform's search returned.
final class VodVideo {
  /// A video hit.
  const new({
    required this.id,
    required this.title,
    this.coverUrl,
    this.uploader,
    this.uploaderAvatar,
    this.duration,
    this.playCount,
    this.danmakuCount,
    this.bvid,
    this.aid,
    this.playProgress,
    this.favTime,
  });

  /// The source's own id (the bvid on Bilibili).
  final String id;

  /// The video's title, with the search's highlight markup stripped.
  final String title;

  /// The cover address; null when the source gave none.
  final String? coverUrl;

  /// The uploader's name.
  final String? uploader;

  /// The uploader's picture; null when the source gave none, as the search
  /// answer does.
  final String? uploaderAvatar;

  /// The length.
  final Duration? duration;

  /// How many times it was played.
  final int? playCount;

  /// How many danmaku it holds.
  final int? danmakuCount;

  /// The bvid, for a source that separates ids.
  final String? bvid;

  /// The numeric aid, for a source that separates ids.
  final int? aid;

  /// The seconds the viewer last stopped at, as the platform's own shelf
  /// reports it (a favourite folder's `progress`, a history row's own);
  /// null when the source gave none, -1 meaning watched to the end.
  final int? playProgress;

  /// When the viewer put it into their shelf (a folder's `fav_time`),
  /// as the station's server time; null when the source gave none.
  final DateTime? favTime;
}

/// One quality a play answer offers.
final class VodQuality {
  /// A quality choice.
  const new({required this.qn, required this.label, this.locked = false});

  /// The source's numeric quality id (Bilibili's `qn`).
  final int qn;

  /// The source's own name for it ("1080P 高清").
  final String label;

  /// A definition the answer names but hands no stream for — the station's
  /// members-only rung above what this session reaches. It is listed the way
  /// the station's own menu lists it, and it cannot be chosen.
  final bool locked;
}

/// One part of a multi-part archive ("P1", "P2").
final class VodPart {
  /// A part.
  const new({required this.cid, required this.page, required this.title, this.duration});

  /// The part's cid, which play addresses are requested for.
  final int cid;

  /// Its 1-based position.
  final int page;

  /// Its own title.
  final String title;

  /// Its length, when the source gave one.
  final Duration? duration;
}

/// One video essence of a DASH ladder: a picture-only stream whose sound
/// arrives as a separate [VodDashAudio] track.
final class VodDashVideo {
  /// One rendition.
  const new({
    required this.id,
    required this.url,
    required this.quality,
    this.codec = '',
    this.codecId = 0,
    this.width,
    this.height,
    this.frameRate,
    this.bandwidth,
    this.backupUrls = const [],
  });

  /// The DASH representation id (the source's own number for the stream).
  final int id;

  /// The address the essence is fetched from.
  final String url;

  /// The quality id this rendition belongs to (Bilibili's `qn`).
  final int quality;

  /// The RFC 6381 codec string (`avc1.640032`), when the answer names one.
  final String codec;

  /// The source's codec id: 7 AVC, 12 HEVC, 13 AV1.
  final int codecId;

  /// The picture's width in pixels, when stated.
  final int? width;

  /// The picture's height in pixels, when stated.
  final int? height;

  /// Frames per second, when stated.
  final double? frameRate;

  /// Bits per second, when stated.
  final int? bandwidth;

  /// Fallback addresses, in the source's order.
  final List<String> backupUrls;
}

/// One audio essence of a DASH ladder.
final class VodDashAudio {
  /// One audio track.
  const new({required this.id, required this.url, this.bandwidth, this.backupUrls = const []});

  /// The source's audio id: 30216 low, 30232 medium, 30280 high, 30250 Dolby,
  /// 30251 FLAC.
  final int id;

  /// The address the essence is fetched from.
  final String url;

  /// Bits per second, when stated.
  final int? bandwidth;

  /// Fallback addresses, in the source's order.
  final List<String> backupUrls;
}

/// A playable address and what it expects.
final class VodPlayInfo {
  /// A play address.
  const new({
    required this.url,
    this.headers = const {},
    this.expiresAt,
    this.format = 'mp4',
    this.quality,
    this.qualities = const [],
    this.servedQuality,
    this.silent = false,
    this.videos = const [],
    this.audios = const [],
    this.flac,
    this.dolby,
    this.length,
    this.isPreview,
  });

  /// The DASH ladder's video essences, when the answer carried one.
  final List<VodDashVideo> videos;

  /// The DASH ladder's standard audio essences.
  final List<VodDashAudio> audios;

  /// The lossless audio track, when the answer offered one.
  final VodDashAudio? flac;

  /// The Dolby audio track, when the answer offered one.
  final VodDashAudio? dolby;

  /// The media length the answer itself declared — the play URL's
  /// `timelength`. When it runs meaningfully shorter than the length the
  /// catalogue names for the same episode, the source is serving a preview
  /// cut: the page says so instead of letting the picture stop with no word.
  final Duration? length;

  /// Whether the source itself named the answer a preview (the PGC
  /// answer's business block's own verdict). Null where the answer says
  /// nothing — the length comparison is the page's fallback signal.
  final bool? isPreview;

  /// Whether the answer carries a DASH pair the player must join itself.
  bool get hasDash => videos.isNotEmpty && (audios.isNotEmpty || flac != null || dolby != null);

  /// The best standard audio track: highest bandwidth, or the only one.
  /// FLAC and Dolby are only stood in for when no standard track exists —
  /// every engine handles the AAC track, not every engine the exotic ones.
  VodDashAudio? get bestAudio {
    if (audios.isEmpty) return flac ?? dolby;
    final sorted = [...audios]..sort((a, b) => (b.bandwidth ?? 0).compareTo(a.bandwidth ?? 0));
    return sorted.first;
  }

  /// The address handed to the player.
  final String url;

  /// Headers a CDN requires (a referer, a user agent).
  final Map<String, String> headers;

  /// When the address stops working; null keeps it indefinitely.
  final DateTime? expiresAt;

  /// The container, as the player wants it named (`mp4`, `m4s`, `hls`).
  final String format;

  /// The source's own label for the quality, when it named one.
  final String? quality;

  /// The qualities the source will serve for this part, best first.
  final List<VodQuality> qualities;

  /// The qn the source actually served.
  final int? servedQuality;

  /// Whether the answer carries picture only — a DASH fallback without the
  /// audio track (the player says so instead of pretending it has sound).
  final bool silent;
}

/// A feed page: the videos it carried and whether another page follows.
final class VodVideoPage {
  /// A page of a browse feed.
  const new({required this.videos, this.hasMore = false});

  /// The videos, in the source's order.
  final List<VodVideo> videos;

  /// Whether the source says another page follows.
  final bool hasMore;
}

/// One archive's full detail: the `view` answer's metadata and its parts.
final class VodDetail {
  /// A detail record.
  const new({
    required this.bvid,
    required this.aid,
    required this.title,
    this.coverUrl,
    this.description = '',
    this.tags = const [],
    this.uploader,
    this.uploaderMid,
    this.uploaderAvatar,
    this.playCount,
    this.danmakuCount,
    this.likeCount,
    this.coinCount,
    this.favoriteCount,
    this.duration,
    this.parts = const [],
    this.publishedAt,
    this.shareCount,
    this.replyCount,
    this.category = '',
    this.staff = const [],
    this.collection,
    this.honors = const [],
    this.chargingExclusive = false,
  });

  /// The archive's bvid.
  final String bvid;

  /// The archive's numeric aid.
  final int aid;

  /// The title.
  final String title;

  /// The cover.
  final String? coverUrl;

  /// The uploader's description, plain text.
  final String description;

  /// The archive's tags, in the source's order; empty when the channel gave none.
  final List<String> tags;

  /// The uploader's name.
  final String? uploader;

  /// The uploader's numeric id.
  final int? uploaderMid;

  /// The uploader's avatar.
  final String? uploaderAvatar;

  /// How many times the archive was played.
  final int? playCount;

  /// How many danmaku it holds.
  final int? danmakuCount;

  /// How many likes it received.
  final int? likeCount;

  /// How many coins it received.
  final int? coinCount;

  /// How many favourites it received.
  final int? favoriteCount;

  /// The whole archive's length, when the source gave one.
  final Duration? duration;

  /// The parts, in order.
  final List<VodPart> parts;

  /// When it was published.
  final DateTime? publishedAt;

  /// How many times it was shared, when the source says.
  final int? shareCount;

  /// How many comments it gathered, when the source says.
  final int? replyCount;

  /// The zone the source files it under, in its own current words
  /// (`搞笑`); empty when unnamed.
  final String category;

  /// The joint upload's credited members, each with their role (`UP主`,
  /// `曲绘`); empty for a single-author archive.
  final List<VodStaff> staff;

  /// The collection (合集) the archive belongs to, when it belongs to one.
  final VodCollection? collection;

  /// The honours the source pins on it (`入站必刷`, `全站排行榜最高第5名`).
  final List<String> honors;

  /// Whether the archive is the uploader's charging-exclusive cut (the
  /// answer's `rights` saying `pay` or `is_charging_arc`): the station
  /// answers the play door with its own "nothing there" for viewers who
  /// have not charged, and the page reads this to say so instead of the
  /// raw refusal.
  final bool chargingExclusive;

  /// The same record carrying other figures — what a quiet re-read of the
  /// `view` answer brings back to a page that is already playing this
  /// archive. The parts, the maker and every other object the player holds
  /// stay the very ones they were; a figure left out keeps its value.
  VodDetail withFigures({
    int? playCount,
    int? danmakuCount,
    int? likeCount,
    int? coinCount,
    int? favoriteCount,
    int? shareCount,
    int? replyCount,
  }) => VodDetail(
    bvid: bvid,
    aid: aid,
    title: title,
    coverUrl: coverUrl,
    description: description,
    tags: tags,
    uploader: uploader,
    uploaderMid: uploaderMid,
    uploaderAvatar: uploaderAvatar,
    playCount: playCount ?? this.playCount,
    danmakuCount: danmakuCount ?? this.danmakuCount,
    likeCount: likeCount ?? this.likeCount,
    coinCount: coinCount ?? this.coinCount,
    favoriteCount: favoriteCount ?? this.favoriteCount,
    duration: duration,
    parts: parts,
    publishedAt: publishedAt,
    shareCount: shareCount ?? this.shareCount,
    replyCount: replyCount ?? this.replyCount,
    category: category,
    staff: staff,
    collection: collection,
    honors: honors,
  );
}

/// One credited member of a joint upload.
final class VodStaff {
  /// A staff credit.
  const new({required this.mid, required this.name, this.role = '', this.avatar});

  /// The member's numeric id.
  final int mid;

  /// The display name.
  final String name;

  /// The credit the uploader gave them (`UP主`, `配音`, `曲绘`).
  final String role;

  /// The avatar address.
  final String? avatar;
}

/// The collection (合集) an archive belongs to.
final class VodCollection {
  /// A collection summary.
  const new({required this.id, required this.title, this.coverUrl, this.count = 0, this.mid = 0});

  /// The collection's id.
  final int id;

  /// Its title.
  final String title;

  /// Its cover.
  final String? coverUrl;

  /// How many episodes it holds.
  final int count;

  /// The member who owns it; 0 when the answer said none.
  final int mid;
}

/// The failure a VOD source reports.
final class VodFailure implements Exception {
  /// A failure with the source's [message].
  const new(this.message, {this.statusCode, this.code});

  /// What the source said.
  final String message;

  /// The HTTP status, when the failure came with one.
  final int? statusCode;

  /// The source's own business code, when it answered one beside the
  /// message (`-104` for coins run short, `12016` for a refused comment).
  final int? code;

  @override
  String toString() => 'VodFailure($message)';
}

/// The result of a search: the hits and whether another page exists.
final class VodSearchPage {
  /// A page of hits.
  const new({required this.videos, this.hasMore = false, this.total});

  /// The hits, in the source's order.
  final List<VodVideo> videos;

  /// Whether the source says another page follows.
  final bool hasMore;

  /// The whole list's size, when the source names one — the figure a page's
  /// head reads; null keeps the count off.
  final int? total;
}

/// One user a search returned.
final class VodUser {
  /// A user hit.
  const new({
    required this.mid,
    required this.name,
    this.avatar,
    this.sign = '',
    this.banner,
    this.fans,
    this.videoCount,
    this.following,
    this.likes,
  });

  /// The user's numeric id.
  final int mid;

  /// The display name.
  final String name;

  /// The avatar address.
  final String? avatar;

  /// The one-line signature.
  final String sign;

  /// The space's own banner address; null when the answer carried none.
  final String? banner;

  /// How many followers they have.
  final int? fans;

  /// How many videos they posted.
  final int? videoCount;

  /// How many members they follow, when the card says.
  final int? following;

  /// How many likes their archives gathered, when the card says.
  final int? likes;
}

/// One page of user hits.
final class VodUserSearchPage {
  /// A page of users.
  const new({required this.users, required this.hasMore});

  /// The users.
  final List<VodUser> users;

  /// Whether another page follows.
  final bool hasMore;
}

/// One live room a search returned.
final class VodLiveRoom {
  /// A live room hit.
  const new({required this.roomId, required this.title, this.coverUrl, this.anchor, this.avatar, this.online});

  /// The room's numeric id.
  final int roomId;

  /// The room's title.
  final String title;

  /// The room's cover.
  final String? coverUrl;

  /// The anchor's display name.
  final String? anchor;

  /// The anchor's avatar.
  final String? avatar;

  /// How many viewers it holds.
  final int? online;
}

/// One page of live-room hits.
final class VodLiveRoomSearchPage {
  /// A page of rooms.
  const new({required this.rooms, required this.hasMore});

  /// The rooms.
  final List<VodLiveRoom> rooms;

  /// Whether another page follows.
  final bool hasMore;
}

/// One page of 番剧/影视 hits: the platform's own search names seasons, not
/// archives.
final class VodSeasonSearchPage {
  /// A page of seasons.
  const new({required this.seasons, required this.hasMore});

  /// The seasons.
  final List<VodSeason> seasons;

  /// Whether another page follows.
  final bool hasMore;
}

/// One audio rendition of an archive's first part, from the DASH ladder.
final class VodAudioStream {
  /// An audio stream.
  const new({required this.id, required this.url, this.bandwidth, this.codecs});

  /// The platform's numeric rendition id (Bilibili's `30216` 64k, `30232`
  /// 132k, `30280` 192k, `30250` Dolby, `30251` FLAC).
  final int id;

  /// The address handed to the player.
  final String url;

  /// The stream's bitrate in bits per second, when the answer says.
  final int? bandwidth;

  /// The codec string (`mp4a.40.2`, `fLaC`), when the answer says.
  final String? codecs;
}

/// The signed-in viewer as Bilibili's nav endpoint describes them, or a guest.
final class VodAccount {
  /// An account record.
  const new({required this.isLogin, this.mid, this.name, this.avatar});

  /// Whether a cookie authenticated the request.
  final bool isLogin;

  /// The numeric uid.
  final int? mid;

  /// The display name.
  final String? name;

  /// The avatar address.
  final String? avatar;
}

/// One page of the home recommendation feed.
final class VodRecommendPage {
  /// A page of recommendations.
  const new({required this.videos, required this.page});

  /// The videos, in the source's order.
  final List<VodVideo> videos;

  /// The page that was asked for.
  final int page;
}

/// What a dynamic post centres on — what its card leads with and where its
/// door opens.
enum VodDynamicKind {
  /// A shared archive: the card opens the video.
  video,

  /// A picture post.
  images,

  /// Words only.
  text,

  /// A season card: the card opens the season.
  season,

  /// An article: the card opens it off-site.
  article,

  /// A live recommendation.
  live,

  /// A post quoting another one.
  forward,
}

/// One dynamic post.
final class VodDynamic {
  /// A dynamic entry.
  const new({
    required this.id,
    required this.author,
    this.avatar,
    this.text = '',
    this.title = '',
    this.coverUrl,
    this.publishedAt,
    this.bvid,
    this.kind = VodDynamicKind.text,
    this.images = const [],
    this.seasonId,
    this.episodeId,
    this.forward,
    this.likeCount,
    this.commentCount,
    this.url,
    this.liveRoomId,
  });

  /// The post's own id.
  final String id;

  /// The author's display name.
  final String author;

  /// The author's avatar.
  final String? avatar;

  /// The post's words, plain text.
  final String text;

  /// The shared archive's title, when the post shares one. A video share
  /// usually carries no words of its own, and a feed row with neither reads
  /// as an empty card.
  final String title;

  /// The first picture of the post, when it has one.
  final String? coverUrl;

  /// When it was published.
  final DateTime? publishedAt;

  /// The video the post shares, when it shares one.
  final String? bvid;

  /// What the post centres on.
  final VodDynamicKind kind;

  /// The pictures a picture post carries, in order.
  final List<String> images;

  /// The season a season card names.
  final int? seasonId;

  /// The episode the card points at, when it names one.
  final int? episodeId;

  /// The post a forward quotes, when it quotes one.
  final VodDynamic? forward;

  /// How many likes it drew, when the feed says.
  final int? likeCount;

  /// How many comments it drew, when the feed says.
  final int? commentCount;

  /// Where the post leads off-site (an article's page).
  final String? url;

  /// The live room a live recommendation names, when the answer says one.
  final int? liveRoomId;
}

/// One page of the dynamic feed.
final class VodDynamicPage {
  /// A page of posts.
  const new({required this.items, required this.hasMore, this.offset});

  /// The posts.
  final List<VodDynamic> items;

  /// The cursor the next page asks with; null when the feed is exhausted.
  final String? offset;

  /// Whether another page follows.
  final bool hasMore;
}

/// One comment under a video.
final class VodComment {
  /// A comment.
  const new({
    required this.id,
    required this.author,
    required this.message,
    this.avatar,
    this.likeCount,
    this.replyCount,
    this.createdAt,
    this.mid,
    this.isUp = false,
    this.isTop = false,
    this.location = '',
    this.liked,
    this.upLiked = false,
    this.emotes = const {},
    this.pictures = const [],
    this.previews = const [],
    this.replyTo,
  });

  /// The comment's own id.
  final int id;

  /// The author's display name.
  final String author;

  /// The author's avatar.
  final String? avatar;

  /// The comment's text.
  final String message;

  /// How many likes it received.
  final int? likeCount;

  /// How many replies it has.
  final int? replyCount;

  /// When it was posted.
  final DateTime? createdAt;

  /// The author's numeric id.
  final int? mid;

  /// Whether the author is the archive's uploader.
  final bool isUp;

  /// Whether the uploader pinned it.
  final bool isTop;

  /// The IP region the source files it under, as it spells it
  /// (`IP属地：河北`); empty when it said none.
  final String location;

  /// Whether the signed-in viewer liked it; null when the answer does not
  /// say (a guest's).
  final bool? liked;

  /// Whether the uploader liked it (the source's `UP主觉得很赞` card).
  final bool upLiked;

  /// The emotes the text names, by the code as it stands in the text
  /// (`[doge]`) and the picture address to draw for it.
  final Map<String, String> emotes;

  /// The pictures the comment carries, in order.
  final List<String> pictures;

  /// The replies the answer previews under it (a few of the first).
  final List<VodComment> previews;

  /// The name of the member a reply answers, when it is one.
  final String? replyTo;

  /// The same comment with some of what it says replaced — the like and its
  /// count after the viewer's press, the replies' count and preview after
  /// one lands.
  VodComment copyWith({int? likeCount, int? replyCount, bool? liked, List<VodComment>? previews, String? replyTo}) =>
      VodComment(
        id: id,
        author: author,
        message: message,
        avatar: avatar,
        likeCount: likeCount ?? this.likeCount,
        replyCount: replyCount ?? this.replyCount,
        createdAt: createdAt,
        mid: mid,
        isUp: isUp,
        isTop: isTop,
        location: location,
        liked: liked ?? this.liked,
        upLiked: upLiked,
        emotes: emotes,
        pictures: pictures,
        previews: previews ?? this.previews,
        replyTo: replyTo ?? this.replyTo,
      );
}

/// One page of a video's comments.
final class VodCommentPage {
  /// A page of comments.
  const new({
    required this.comments,
    required this.total,
    required this.hasMore,
    this.inputDisabled = false,
    this.inputHint = '',
    this.uploaderMid,
  });

  /// The comments.
  final List<VodComment> comments;

  /// How many comments the video has in total.
  final int total;

  /// Whether another page follows.
  final bool hasMore;

  /// Whether the area takes no new comments (closed, or held back from this
  /// viewer).
  final bool inputDisabled;

  /// What the source says about writing there (`需要升级成为lv2会员后才可以评论`),
  /// for an area that is closed to this viewer; empty otherwise.
  final String inputHint;

  /// The uploader's numeric id, when the answer names them.
  final int? uploaderMid;
}

/// One PGC title (a season): what the cinema page's cards carry.
final class VodSeason {
  /// A season card.
  const new({
    required this.seasonId,
    required this.title,
    this.subtitle = '',
    this.coverUrl,
    this.rating,
    this.evaluate = '',
    this.playCount,
    this.followed = false,
    this.episodeId,
  });

  /// The season's id (the detail endpoint's key).
  final int seasonId;

  /// The title.
  final String title;

  /// The one-line subtitle (`更新至第 12 话`, `全 24 话`…).
  final String subtitle;

  /// The cover.
  final String? coverUrl;

  /// The score, as the source spells it.
  final String? rating;

  /// The editorial blurb.
  final String evaluate;

  /// How many times it was played, when the source says.
  final int? playCount;

  /// Whether the signed-in viewer follows it.
  final bool followed;

  /// The episode a card opens on, when the card names one.
  final int? episodeId;
}

/// One page of a PGC catalogue.
final class VodSeasonPage {
  /// A page of seasons.
  const new({required this.seasons, required this.hasMore, this.cursor = 0});

  /// The seasons.
  final List<VodSeason> seasons;

  /// The cursor the next page asks with.
  final int cursor;

  /// Whether another page follows.
  final bool hasMore;
}

/// One episode of a season.
final class VodEpisode {
  /// An episode.
  const new({
    required this.id,
    required this.title,
    required this.index,
    this.coverUrl,
    this.duration,
    this.cid,
    this.aid,
    this.badge = '',
    this.badgeType = 0,
    this.openingEnd,
    this.endingStart,
  });

  /// The episode id (`ep_id`), the player's key.
  final int id;

  /// The episode's title (usually the season's title and its number).
  final String title;

  /// Its number within the season ("1", "12", "SP1").
  final String index;

  /// Its cover.
  final String? coverUrl;

  /// Its length, when the source gives one.
  final Duration? duration;

  /// The episode's cid, which the play endpoint takes beside `ep_id`.
  final int? cid;

  /// The episode's archive id (`avid`), when the source gives one.
  final int? aid;

  /// The corner the source pins on it (`会员`, `限免`, `预告`); empty for none.
  final String badge;

  /// The corner's kind, as the source numbers it (0 text, 1 theme); 0 when
  /// it said none.
  final int badgeType;

  /// Where the opening ends, when the source marks one: playback starts
  /// here when the viewer skips openings.
  final Duration? openingEnd;

  /// Where the ending starts, when the source marks one.
  final Duration? endingStart;
}

/// A titled group of a season's non-main episodes (`PV&其他`, `OP&ED`).
final class VodEpisodeSection {
  /// A section.
  const new({required this.title, this.episodes = const []});

  /// The group's title.
  final String title;

  /// Its episodes.
  final List<VodEpisode> episodes;
}

/// One season's page: its own head (state, score, figures, genres), its
/// blurb and its episodes.
final class VodSeasonDetail {
  /// A season detail.
  const new({
    required this.seasonId,
    required this.title,
    this.coverUrl,
    this.subtitle = '',
    this.rating = '',
    this.viewCount,
    this.danmakuCount,
    this.area = '',
    this.styles = const [],
    this.evaluate = '',
    this.episodes = const [],
    this.publishedAt,
    this.followed = false,
    this.actors = const [],
    this.staff = '',
    this.extras = const [],
    this.areaLimited = false,
  });

  /// The season's id.
  final int seasonId;

  /// The title.
  final String title;

  /// The cover.
  final String? coverUrl;

  /// Where the season stands, in the source's own words (`更新至第1278话`,
  /// `2023年03月31日上映`); empty when the answer names no state.
  final String subtitle;

  /// The score as the source spells it (`9.1`); empty when it has none.
  final String rating;

  /// How many times the season was played, when the answer says.
  final int? viewCount;

  /// How many danmaku the season drew, when the answer says.
  final int? danmakuCount;

  /// The region the source files the season under (`美国`); empty when unnamed.
  final String area;

  /// The source's own subject tags (`冒险`, `动作`, `奇幻`).
  final List<String> styles;

  /// The editorial blurb.
  final String evaluate;

  /// The episodes, in the source's order (the newest first for an ongoing
  /// series).
  final List<VodEpisode> episodes;

  /// When the season started airing.
  final DateTime? publishedAt;

  /// Whether the signed-in viewer follows it.
  final bool followed;

  /// The credited cast, in the source's order; empty when it names none.
  final List<String> actors;

  /// The production credits as one text (`监制：…; 制作：…`); empty when
  /// the answer said none.
  final String staff;

  /// The titled groups beside the main episodes (trailers, extras, opening
  /// and ending cuts), in the source's order.
  final List<VodEpisodeSection> extras;

  /// Whether the station walls the season off this region (the answer's
  /// `rights` saying `ban_area_show` or a non-zero `area_limit`): the play
  /// door answers both with its own "nothing there", and the page reads
  /// this to say why instead of the raw refusal.
  final bool areaLimited;
}

/// One marked moment the station files beside an archive's picture — the
/// player's own segment list (`view_points`). A live match names its kills,
/// an edited archive names its chapters; the frame at `coverUrl` is the
/// station's own picture of that moment.
final class VodChapter {
  /// A marked moment.
  const new({required this.title, required this.at, this.coverUrl, this.kind = 0});

  /// What the station calls the moment.
  final String title;

  /// Where it happens.
  final Duration at;

  /// The station's own thumbnail for the moment; null when it sent none.
  final String? coverUrl;

  /// The source's own segment kind, kept as a number rather than a name
  /// because the answer labels it only by type and the label shifts between
  /// events.
  final int kind;
}

/// One subtitle track the station offers for a part. Bilibili sends the list
/// only to a signed-in viewer — the answer's own `need_login_subtitle` says
/// as much — and an auto-generated track is marked [auto].
final class VodSubtitleTrack {
  /// A subtitle track.
  const new({
    required this.id,
    required this.language,
    required this.languageName,
    required this.url,
    this.auto = false,
  });

  /// The source's track id.
  final String id;

  /// The track's language code (`ai-zh`, `en-US`).
  final String language;

  /// The language in the viewer's words, as the source names it.
  final String languageName;

  /// Where the track's lines live; the player asks for it when the viewer
  /// picks the track, not when the list arrives.
  final String url;

  /// Whether the source generated the track rather than a person wrote it.
  final bool auto;
}

/// One line of a subtitle track, timed to the picture.
final class VodSubtitleLine {
  /// A subtitle line.
  const new({required this.start, required this.end, required this.text});

  /// When the line appears.
  final Duration start;

  /// When it leaves.
  final Duration end;

  /// The words.
  final String text;
}

/// The filmstrip a player draws under the pointer while it scrubs: one sheet
/// of equal frames at a fixed step, addressed by the source's own template.
///
/// Only a template the reader fully recognises becomes one of these; a shape
/// it cannot account for stays absent, so the picture falls back to the
/// chapter's own thumbnail rather than drawing a wrong grid.
final class VodSeekPreview {
  /// A recognised sheet template.
  const new({
    required this.template,
    required this.frameWidth,
    required this.frameHeight,
    required this.step,
    required this.frames,
  });

  /// The source's address, whose `%ST` slot takes a timestamp.
  final String template;

  /// One frame's width in pixels.
  final int frameWidth;

  /// One frame's height in pixels.
  final int frameHeight;

  /// How far apart the frames stand.
  final Duration step;

  /// How many frames one sheet holds.
  final int frames;

  /// The sheet frame for [at], or null when the template cannot say.
  String? urlAt(Duration at) {
    if (!template.contains('%ST')) return null;
    final seconds = at.inMilliseconds ~/ step.inMilliseconds;
    return template.replaceAll('%ST', (seconds * step.inMilliseconds / 1000).toStringAsFixed(2));
  }
}

/// One broadcast recording of a creator's replay collection: a video the
/// station's own catalog lists as 直播回放, never one inferred from a title.
///
/// Unlike a search's [VodVideo] it carries its publish moment — the catalog
/// reads and sorts by it — and never the uploader fields, because a
/// collection belongs to one creator.
final class VodArchive {
  /// A recording.
  const new({
    required this.bvid,
    required this.title,
    this.aid,
    this.coverUrl,
    this.duration,
    this.publishedAt,
    this.playCount,
  });

  /// The recording's bvid, the id every read and open goes through.
  final String bvid;

  /// The numeric aid, when the row carried one.
  final int? aid;

  /// The recording's own title.
  final String title;

  /// The cover address; null when the row gave none.
  final String? coverUrl;

  /// The recording's length; null until a row carries it.
  final Duration? duration;

  /// When the broadcast was recorded; null when the row gave no readable
  /// timestamp.
  final DateTime? publishedAt;

  /// How many times it was played.
  final int? playCount;

  /// The recording as the shared video model, for the row and card widgets
  /// a video list already renders with.
  VodVideo asVideo() => VodVideo(
    id: bvid,
    bvid: bvid,
    aid: aid,
    title: title,
    coverUrl: coverUrl,
    duration: duration,
    playCount: playCount,
  );
}

/// One creator-owned replay collection: a season or series the station
/// labels as broadcast recordings. Unrelated uploads never qualify — the
/// label is the collection's proof.
final class ReplayCollection {
  /// A collection.
  const new({required this.id, required this.name, required this.season, this.updated = 0, this.cover = ''});

  /// The numeric season or series id, unique in its own namespace.
  final int id;

  /// The label the creator gave the collection.
  final String name;

  /// Whether the id names a season (different endpoint) rather than a
  /// series.
  final bool season;

  /// The collection's last update, as an epoch second; 0 when the station
  /// gave none.
  final int updated;

  /// The collection's cover picture; '' when the answer carried none.
  final String cover;

  /// The stable key a selector holds; season and series ids may collide.
  String get key => season ? 'season:$id' : 'series:$id';
}

/// One favourite folder of a member — their own or one they collected.
/// Enough to name the shelf and size it; the contents ride the client's
/// `favFolderResources`.
final class VodFavFolder {
  /// A folder.
  const new({
    required this.id,
    required this.title,
    this.mediaCount = 0,
    this.ownerMid = 0,
    this.cover = '',
    this.containsArchive = false,
    this.isDefault = false,
  });

  /// The folder's media-list id, the one the resource endpoint takes.
  final int id;

  /// The name the folder carries.
  final String title;

  /// How many items the folder holds, as the shelf prints it.
  final int mediaCount;

  /// The member the folder belongs to; 0 when the answer said none.
  final int ownerMid;

  /// The folder's cover picture; '' when the answer carried none.
  final String cover;

  /// Whether the archive the list was asked about already sits in it.
  final bool containsArchive;

  /// Whether it is the account's default folder (the one a quick save lands in).
  final bool isDefault;
}

/// One row of the station's watch history — the platform's own record of
/// what was watched, where it stopped and when. Covers playback this app
/// reported and the viewer's sessions elsewhere alike; the newest row is
/// the newest watched moment, whatever played it.
final class VodHistoryItem {
  /// A history row.
  const new({
    required this.title,
    this.longTitle = '',
    this.cover = '',
    this.uploaderName = '',
    this.uploaderFace = '',
    this.uploaderMid = 0,
    this.viewedAt,
    this.progress = -1,
    this.duration = 0,
    this.badge = '',
    this.showTitle = '',
    this.bvid = '',
    this.aid = 0,
    this.epid = 0,
    this.cid = 0,
    this.page = 0,
    this.part = '',
    this.business = '',
    this.isFavourite = false,
    this.tagName = '',
    this.liveStatus = 0,
    this.newDesc = '',
    this.isFinished = false,
  });

  /// The row's title (an archive's own, a season's for episodes).
  final String title;

  /// The longer title line the archive carries; '' when plain.
  final String longTitle;

  /// The row's cover picture; '' when the answer carried none.
  final String cover;

  /// The uploader's name ('' for seasons and lives).
  final String uploaderName;

  /// The uploader's picture; '' when the answer gave none.
  final String uploaderFace;

  /// The uploader's mid; 0 when the answer gave none.
  final int uploaderMid;

  /// When the row was last watched (the cursor's epoch second); null when
  /// the answer gave none.
  final DateTime? viewedAt;

  /// The seconds the viewer stopped at; -1 means watched to the end.
  final int progress;

  /// The item's length in seconds; 0 when the answer gave none.
  final int duration;

  /// The station's own badge line ('' when none).
  final String badge;

  /// The part line the station prints beside the title ("P1 …", "第1话 …").
  final String showTitle;

  /// The archive's bvid, for an archive row.
  final String bvid;

  /// The archive's aid; 0 when the row is not an archive.
  final int aid;

  /// The episode id, for a season row.
  final int epid;

  /// The part's cid (or the episode's), which a player asks with.
  final int cid;

  /// The 1-based part position; 0 when the answer gave none.
  final int page;

  /// The part's own title; '' when the answer gave none.
  final String part;

  /// The row's business kind — `archive`, `pgc`, `live`, `article-list`.
  final String business;

  /// Whether the row's item sits in one of the viewer's favourite folders.
  final bool isFavourite;

  /// The row's tag line (the station's own classification; '' when none).
  final String tagName;

  /// The live room's status, for a live row; 0 elsewhere.
  final int liveStatus;

  /// The season's newest line ("更新至第X话"); '' when the answer gave none.
  final String newDesc;

  /// Whether the season row names a finished series.
  final bool isFinished;

  /// Whether the row opens on an archive's bvid (the ordinary history row);
  /// seasons and lives ride their own doors.
  bool get isArchive => business == 'archive';

  /// Whether the row was watched to its end: the station's -1, or a stop
  /// that reached the length.
  bool get completed => progress < 0 || (duration > 0 && progress >= duration);
}

/// What the player's own answer adds to an archive's record: the marked
/// moments, the subtitle tracks and the scrub filmstrip. Every field is empty
/// when the station keeps it from this viewer, which is the ordinary answer
/// for a guest.
final class VodPlayerExtra {
  /// The player's extras.
  const new({
    this.chapters = const [],
    this.subtitles = const [],
    this.preview,
    this.needsLoginForSubtitles = false,
    this.lastPlayTime,
    this.lastPlayCid,
  });

  /// The archive's marked moments, in the source's order.
  final List<VodChapter> chapters;

  /// The subtitle tracks on offer, in the source's order.
  final List<VodSubtitleTrack> subtitles;

  /// The scrub filmstrip, when the source sent a recognisable one.
  final VodSeekPreview? preview;

  /// Whether the answer said the subtitle list is held back for a guest.
  final bool needsLoginForSubtitles;

  /// Where the station's own record says the signed-in viewer stopped, on
  /// any device; null when there is no such record (a guest's, a first watch).
  final Duration? lastPlayTime;

  /// The part that record names.
  final int? lastPlayCid;
}

/// The station's own summary of an archive — what its reader shows above the
/// comments once the picture has been summarised.
final class VodSummary {
  /// A summary.
  const new({required this.summary, this.outline = const []});

  /// The summary's paragraph(s).
  final String summary;

  /// Its outline, in time order.
  final List<VodSummaryPoint> outline;
}

/// One heading of a summary's outline and where it starts.
final class VodSummaryPoint {
  /// An outline point.
  const new({required this.title, required this.at});

  /// The heading's words.
  final String title;

  /// Where the stretch it names starts.
  final Duration at;
}

/// One of the station's trending searches.
final class VodHotWord {
  /// A trending word.
  const new({required this.keyword, this.showName = '', this.position = 0, this.icon});

  /// The word to search for.
  final String keyword;

  /// The word as the billboard writes it (with its ornament); empty keeps
  /// the keyword itself.
  final String showName;

  /// Its rank on the board, from 1; 0 when unranked.
  final int position;

  /// The icon the billboard pins beside it, when it has one.
  final String? icon;
}

/// One day of a season timeline.
final class VodTimelineDay {
  /// A day.
  const new({required this.date, required this.dayOfWeek, required this.isToday, this.items = const []});

  /// The day (midnight, in the station's own clock).
  final DateTime date;

  /// Its weekday, 1 to 7.
  final int dayOfWeek;

  /// Whether it is the day the timeline was read.
  final bool isToday;

  /// The episodes that air that day.
  final List<VodTimelineItem> items;
}

/// One episode a timeline day airs.
final class VodTimelineItem {
  /// An airing.
  const new({
    required this.seasonId,
    required this.title,
    this.episodeId,
    this.index = '',
    this.coverUrl,
    this.publishedAt,
    this.published = false,
    this.delayed = false,
  });

  /// The season the episode belongs to.
  final int seasonId;

  /// The season's title.
  final String title;

  /// The episode's id (`ep_id`), when the answer names it.
  final int? episodeId;

  /// The episode's number as the timeline writes it (`第12话`).
  final String index;

  /// The episode's cover.
  final String? coverUrl;

  /// When it airs.
  final DateTime? publishedAt;

  /// Whether it has already aired.
  final bool published;

  /// Whether the station says its airing was delayed.
  final bool delayed;
}

/// The conditions a season index is asked with. Every field keeps the
/// station's own "all" value, so a filter built by default reads as unset.
final class VodPgcFilter {
  /// A filter.
  const new({
    this.version = -1,
    this.spokenLanguage = -1,
    this.area = '-1',
    this.isFinish = -1,
    this.status = '-1',
    this.order = 0,
    this.ascending = false,
  });

  /// -1 all, 1 正片, 2 电影, 3 其他.
  final int version;

  /// -1 all, 1 原声, 2 中文配音.
  final int spokenLanguage;

  /// The area codes, comma-separated, as the station spells them (`2` for
  /// 日本, `1,6,7` for 中国); `-1` for all.
  final String area;

  /// -1 all, 1 完结, 0 连载.
  final int isFinish;

  /// -1 all, 1 免费, `2,6` 付费, `4,6` 大会员.
  final String status;

  /// The sort key: 0 更新时间, 1 弹幕数量, 2 播放数量, 3 追剧人数,
  /// 4 最高评分, 5 开播时间, 6 上映时间.
  final int order;

  /// Whether the sort runs ascending; the station's default is descending.
  final bool ascending;

  /// Whether anything but the sort is narrowed.
  bool get narrowed => version != -1 || spokenLanguage != -1 || area != '-1' || isFinish != -1 || status != '-1';

  /// Whether the filter is the station's own first page.
  bool get isDefault => !narrowed && order == 0 && !ascending;

  /// The filter as one word — what a page's storage slot is keyed by. Two
  /// filters with one word are the same reading; a page keeps the instance
  /// it has when the word does not move, so its provider's family slot holds.
  String get key => '$version/$spokenLanguage/$area/$isFinish/$status/$order/$ascending';

  /// A copy with some of its conditions replaced; a condition left out
  /// keeps its value.
  VodPgcFilter copyWith({
    int? version,
    int? spokenLanguage,
    String? area,
    int? isFinish,
    String? status,
    int? order,
    bool? ascending,
  }) => VodPgcFilter(
    version: version ?? this.version,
    spokenLanguage: spokenLanguage ?? this.spokenLanguage,
    area: area ?? this.area,
    isFinish: isFinish ?? this.isFinish,
    status: status ?? this.status,
    order: order ?? this.order,
    ascending: ascending ?? this.ascending,
  );
}

/// What a 一键三连 managed: each of its three as the station answered it.
final class VodTripleResult {
  /// A triple's verdict.
  const new({required this.like, required this.coin, required this.fav, this.coins = 0});

  /// Whether the like landed.
  final bool like;

  /// Whether the coins landed.
  final bool coin;

  /// Whether the save to the default folder landed.
  final bool fav;

  /// How many coins went in.
  final int coins;
}
