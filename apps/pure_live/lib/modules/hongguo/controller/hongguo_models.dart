import 'package:flutter/foundation.dart' show immutable;

import 'package:pure_live/l10n/translations.dart';

/// The station's shelves (体裁): the three genres the source's own browse
/// pages split everything into.
enum HongguoGenre {
  /// 短剧: live-action short drama, the shelf with the 今日上新 tag.
  shortPlay('short_play'),

  /// 漫剧: animated comic drama, the shelf with the status filter.
  comicSeries('comic_series'),

  /// AI短剧: the AI-generated shelf.
  aiSeries('ai_series');

  HongguoGenre(this.wire);

  /// The source's genre id, as the endpoints name it.
  final String wire;

  /// The shelf's own name.
  String label(Translations t) => switch (this) {
    HongguoGenre.shortPlay => t.hongguo.genreShortPlay,
    HongguoGenre.comicSeries => t.hongguo.genreComicSeries,
    HongguoGenre.aiSeries => t.hongguo.genreAiSeries,
  };
}

/// One series as the station's lists name it: the same shape the browse,
/// rank, latest and search endpoints all answer, give or take a field.
@immutable
final class HongguoSeries {
  /// Creates the series card.
  const HongguoSeries({
    required this.seriesId,
    required this.title,
    this.episodeCount = 0,
    this.score = '',
    this.playCount = 0,
    this.cover = '',
    this.horizontalCover = '',
    this.intro = '',
    this.category = '',
    this.copyright = '',
    this.hot = '',
    this.favoriteText = '',
    this.likeText = '',
    this.durationSeconds = 0,
    this.vid = '',
    this.coverTags = const [],
    this.rank,
    this.today = false,
    this.premiere = '',
  });

  /// The series the page opens (`/hongguo/series/<id>`).
  final String seriesId;

  /// The series' name.
  final String title;

  /// How many episodes the listing promises.
  final int episodeCount;

  /// The listing's score, as text ("8.6" or empty).
  final String score;

  /// The series' play count.
  final int playCount;

  /// The poster cover; HEIC is common, the image cache handles it.
  final String cover;

  /// The landscape cover, when the listing carries one.
  final String horizontalCover;

  /// One line on the story, already truncated by the source.
  final String intro;

  /// The shelf categories as one line ("玄幻 / 逆袭").
  final String category;

  /// The studio or rights holder.
  final String copyright;

  /// The listing's own heat line ("1.2万人在看") when it has one.
  final String hot;

  /// The listing's own favorite figure ("418.1万收藏") when it has one.
  final String favoriteText;

  /// The listing's own like figure ("1371.7万点赞") when it has one.
  final String likeText;

  /// The first episode's vid, when the listing carries it.
  final String vid;

  /// The first episode's length in seconds.
  final int durationSeconds;

  /// The cover's corner tags (爆剧 / 新剧 / 独播).
  final List<String> coverTags;

  /// The 1-based board position, on a rank listing.
  final int? rank;

  /// Whether the shelf marks the series 今日上新.
  final bool today;

  /// The premiere tag line (首播/独家), when the listing carries one.
  final String premiere;

  /// A copy with selected fields replaced.
  HongguoSeries copyWith({
    String? seriesId,
    String? title,
    int? episodeCount,
    String? score,
    int? playCount,
    String? cover,
    String? horizontalCover,
    String? intro,
    String? category,
    String? copyright,
    String? hot,
    String? favoriteText,
    String? likeText,
    int? durationSeconds,
    String? vid,
    List<String>? coverTags,
    int? rank,
    bool? today,
    String? premiere,
  }) => HongguoSeries(
    seriesId: seriesId ?? this.seriesId,
    title: title ?? this.title,
    episodeCount: episodeCount ?? this.episodeCount,
    score: score ?? this.score,
    playCount: playCount ?? this.playCount,
    cover: cover ?? this.cover,
    horizontalCover: horizontalCover ?? this.horizontalCover,
    intro: intro ?? this.intro,
    category: category ?? this.category,
    copyright: copyright ?? this.copyright,
    hot: hot ?? this.hot,
    favoriteText: favoriteText ?? this.favoriteText,
    likeText: likeText ?? this.likeText,
    durationSeconds: durationSeconds ?? this.durationSeconds,
    vid: vid ?? this.vid,
    coverTags: coverTags ?? this.coverTags,
    rank: rank ?? this.rank,
    today: today ?? this.today,
    premiere: premiere ?? this.premiere,
  );
}

/// One episode of a series, as the episode listing names it.
@immutable
final class HongguoEpisode {
  /// Creates the episode row.
  const HongguoEpisode({
    required this.index,
    required this.vid,
    this.title = '',
    this.durationSeconds = 0,
    this.cover = '',
    this.commentCount = 0,
    this.diggedCount = 0,
  });

  /// The 1-based episode number.
  final int index;

  /// The episode's vid — the key every playback call asks for.
  final String vid;

  /// The episode's own title, when it has one.
  final String title;

  /// The episode's length in seconds.
  final int durationSeconds;

  /// The episode's cover.
  final String cover;

  /// How many comments the episode carries.
  final int commentCount;

  /// How many likes the episode carries.
  final int diggedCount;
}

/// A series' own metadata, as the detail endpoint answers it.
@immutable
final class HongguoSeriesMeta {
  /// Creates the series metadata.
  const HongguoSeriesMeta({
    required this.seriesId,
    required this.title,
    this.intro = '',
    this.episodeCount = 0,
    this.finished = false,
    this.statusText = '',
    this.playCount = 0,
    this.followedCount = 0,
    this.likeCount = 0,
    this.rating = 0,
    this.hot = '',
    this.rankLabel = '',
    this.cover = '',
    this.categories = const [],
  });

  /// The series this metadata belongs to.
  final String seriesId;

  /// The series' name.
  final String title;

  /// The story blurb.
  final String intro;

  /// How many episodes the series has.
  final int episodeCount;

  /// Whether the source says the series is complete.
  final bool finished;

  /// The status line the source answered ("完结" / "连载中"), kept as sent.
  final String statusText;

  /// The series' play count.
  final int playCount;

  /// The series' follower count.
  final int followedCount;

  /// How many likes the series carries.
  final int likeCount;

  /// The public average score, 0 when the platform publishes none.
  final double rating;

  /// The heat line the platform prints ("9359万热度"), empty when none.
  final String hot;

  /// The board position line the platform stamps ("热播短剧榜第1名"), empty
  /// when the series sits on no board.
  final String rankLabel;

  /// The poster cover.
  final String cover;

  /// The shelf categories as separate names.
  final List<String> categories;
}

/// A series' whole detail page: its metadata and its episode list.
@immutable
final class HongguoSeriesDetail {
  /// Creates the detail.
  const HongguoSeriesDetail({required this.meta, required this.episodes});

  /// The series' metadata.
  final HongguoSeriesMeta meta;

  /// The episodes, in episode order.
  final List<HongguoEpisode> episodes;
}

/// One option of a filter dimension.
@immutable
final class HongguoFilterOption {
  /// Creates the option.
  const HongguoFilterOption({required this.id, required this.name});

  /// The option's id, as the browse call passes it back.
  final String id;

  /// The option's name, as the source shows it.
  final String name;
}

/// One filter dimension of a shelf's selector panel: the theme, the setting,
/// the era, the sort, the audience, the window and — on the comic shelf —
/// the serialisation status.
@immutable
final class HongguoFilterRow {
  /// Creates the row.
  const HongguoFilterRow({required this.type, required this.rowName, required this.items, this.multiple = false});

  /// The dimension's key — the `select_items` name the source's own browse
  /// call carries (`category_dim_theme`, `sort`, …).
  final String type;

  /// The dimension's label.
  final String rowName;

  /// The dimension's options.
  final List<HongguoFilterOption> items;

  /// Whether the source allows several options of this dimension at once.
  final bool multiple;
}
