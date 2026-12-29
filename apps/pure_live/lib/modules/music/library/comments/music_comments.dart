import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicTrackKey;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart' show musicCapabilityOf;
import 'package:pure_live/modules/music/sources/comment/music_comment_source.dart' show MusicCommentsSource;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/shared/network/failure_text.dart' show networkFailureText;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_comments.g.dart';

/// The read-only comment capability of [sourceId], or null when that platform
/// has no comment endpoint — gates every comment button and request on the
/// track's own platform rather than the global default source.
MusicCommentsSource? musicCommentsSourceIn(List<audio.MusicSource> sources, String sourceId) {
  for (final source in sources) {
    if (source.id == sourceId) return musicCapabilityOf<MusicCommentsSource>(source);
  }
  return null;
}

/// One comment under a song — the reference's 评论.
final class MusicComment {
  /// Creates a comment.
  const MusicComment({
    required this.id,
    required this.text,
    required this.userName,
    this.avatar,
    this.time,
    this.likedCount = 0,
    this.replies = const [],
  });

  /// Reads one entry; null when it carries no text.
  static MusicComment? fromJson(Object? json) {
    if (json is! Map) return null;
    final text = '${json['msg'] ?? ''}'.trim();
    if (text.isEmpty) return null;
    final seconds = int.tryParse('${json['time'] ?? ''}');
    final rawReplies = json['child_comments'];
    return MusicComment(
      id: '${json['id'] ?? ''}',
      text: text,
      userName: '${json['u_name'] ?? ''}',
      avatar: _stringOf(json['u_pic']),
      time: seconds == null ? null : DateTime.fromMillisecondsSinceEpoch(seconds * 1000),
      likedCount: int.tryParse('${json['like_num'] ?? ''}') ?? 0,
      replies: [for (final entry in rawReplies is List ? rawReplies : const []) ?MusicComment.fromJson(entry)],
    );
  }

  /// The comment's own id.
  final String id;

  /// Its text.
  final String text;

  /// The nickname that wrote it.
  final String userName;

  /// The writer's avatar address.
  final String? avatar;

  /// When it was written.
  final DateTime? time;

  /// How many people liked it.
  final int likedCount;

  /// Replies shown under it.
  final List<MusicComment> replies;

  static String? _stringOf(Object? value) {
    final text = '$value'.trim();
    return text.isEmpty ? null : text;
  }
}

/// What the comment sheet holds: the song, the tab, the next page and the
/// in-flight flag.
typedef MusicCommentsState = ({
  String trackKey,
  bool hot,
  List<MusicComment> comments,
  int page,
  bool hasMore,
  bool loading,
  String? error,
});

MusicCommentsState _initial() =>
    (trackKey: '', hot: true, comments: const <MusicComment>[], page: 0, hasMore: false, loading: false, error: null);

/// One song's comments, hot first, then the newest — the reference's two
/// comment tabs.
///
/// Requests are generation-guarded: a tab switch or a new song makes the
/// previous answer drain without writing, so a slow page cannot land in the
/// wrong tab.
@Riverpod(name: 'musicCommentsProvider')
final class MusicCommentsController extends _$MusicCommentsController {
  static const int _pageSize = 20;
  static const int _hotPageSize = 100;

  int _generation = 0;
  audio.MusicTrack? _track;

  @override
  MusicCommentsState build() => _initial();

  /// Loads the first page of [track]'s comments for the selected tab.
  Future<void> load(audio.MusicTrack track, {required bool hot}) async {
    final generation = ++_generation;
    _track = track;
    state = (
      trackKey: musicTrackKey(track),
      hot: hot,
      comments: const <MusicComment>[],
      page: 0,
      hasMore: false,
      loading: true,
      error: null,
    );
    await _fetch(generation, track, hot, 1);
  }

  /// Appends the next page of the tab on screen.
  Future<void> loadMore() async {
    final track = _track;
    if (track == null || state.loading || !state.hasMore) return;
    state = (
      trackKey: state.trackKey,
      hot: state.hot,
      comments: state.comments,
      page: state.page,
      hasMore: state.hasMore,
      loading: true,
      error: null,
    );
    await _fetch(_generation, track, state.hot, state.page + 1);
  }

  /// Retries the page that failed.
  Future<void> retry() async {
    final track = _track;
    if (track == null) return;
    final page = state.page == 0 ? 1 : state.page + 1;
    state = (
      trackKey: state.trackKey,
      hot: state.hot,
      comments: state.comments,
      page: state.page,
      hasMore: state.hasMore,
      loading: true,
      error: null,
    );
    await _fetch(_generation, track, state.hot, page);
  }

  Future<void> _fetch(int generation, audio.MusicTrack track, bool hot, int page) async {
    try {
      final result = await _request(track, hot: hot, page: page);
      if (!ref.mounted || generation != _generation) return;
      state = (
        trackKey: musicTrackKey(track),
        hot: hot,
        comments: page == 1 ? result.comments : [...state.comments, ...result.comments],
        page: page,
        hasMore: result.hasMore,
        loading: false,
        error: null,
      );
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      state = (
        trackKey: musicTrackKey(track),
        hot: hot,
        comments: state.comments,
        page: page == 1 ? 0 : state.page,
        hasMore: state.hasMore,
        loading: false,
        error: networkFailureText(failure),
      );
    }
  }

  Future<({List<MusicComment> comments, bool hasMore})> _request(
    audio.MusicTrack track, {
    required bool hot,
    required int page,
  }) async {
    // Comments belong to the song's own platform, never the default source:
    // a NetEase song played while Kuwo is default must not ask Kuwo's feed.
    final sources = ref.read(musicSourceListProvider);
    final comments = musicCommentsSourceIn(sources, track.sourceId);
    if (comments != null) {
      return await comments.comments(track, hot: hot, page: page, pageSize: hot ? _hotPageSize : _pageSize);
    }
    throw StateError('${track.sourceId} has no comment channel');
  }
}
