import 'package:live_vod/live_vod.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show kVodFetchTimeout, vodClientProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart' show vodCommentsProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'vod_comment_replies.g.dart';

/// One floor's replies as the expanded 楼中楼 reads them: the pages read so
/// far, the count the station reports under the floor, and the walk's own
/// loading and failure.
typedef VodCommentRepliesState = ({
  List<VodComment> replies,
  int total,
  int nextPage,
  bool hasMore,
  bool loading,
  bool loaded,
  Object? error,
});

VodCommentRepliesState _repliesInitial() =>
    (replies: const [], total: 0, nextPage: 1, hasMore: true, loading: false, loaded: false, error: null);

/// The replies under one comment of [oid] — the 楼中楼 a floor expands —
/// paged by demand, twenty at a time (the station's own ceiling whatever is
/// asked for). The floor's own previews are what it shows folded; this is
/// the walk that follows. It lives as long as the expansion does.
@Riverpod(name: 'vodCommentRepliesProvider')
final class VodCommentRepliesController extends _$VodCommentRepliesController {
  int _generation = 0;

  /// The uploader's mid as the floor's page named it, for the rows' UP mark.
  int? _uploaderMid;

  @override
  VodCommentRepliesState build(int oid, int root) {
    ref.watch(vodClientProvider);
    _generation++;
    return _repliesInitial();
  }

  /// Reads the first page when none was read. [uploaderMid] is the floor
  /// page's own figure for the UP mark on the reply rows.
  Future<void> open({int? uploaderMid}) async {
    if (uploaderMid != null) _uploaderMid = uploaderMid;
    if (state.loaded || state.loading) return;
    await _load(1);
  }

  /// Reads the next page when one is left.
  Future<void> loadMore() async {
    if (state.loading || !state.loaded || !state.hasMore) return;
    await _load(state.nextPage);
  }

  /// Reads the page that failed again.
  Future<void> retry() => _load(state.nextPage);

  Future<void> _load(int page) async {
    if (state.loading) return;
    final generation = ++_generation;
    state = _with(state, loading: true, clearError: true);
    try {
      final answer = await ref
          .read(vodClientProvider)
          .commentReplies(oid: oid, root: root, page: page, uploaderMid: _uploaderMid)
          .timeout(kVodFetchTimeout);
      if (!ref.mounted || generation != _generation) return;
      final replies = page == 1 ? <VodComment>[] : [...state.replies];
      if (page > 1) {
        final seen = {for (final reply in replies) reply.id};
        replies.addAll(answer.comments.where((reply) => seen.add(reply.id)));
      } else {
        replies.addAll(answer.comments);
      }
      state = (
        replies: replies,
        total: answer.total,
        nextPage: page + 1,
        hasMore: answer.hasMore && (page == 1 || replies.length > state.replies.length),
        loading: false,
        loaded: true,
        error: null,
      );
    } on Object catch (failure) {
      if (!ref.mounted || generation != _generation) return;
      state = _with(state, loading: false, error: failure);
    }
  }

  /// Flips the viewer's like of [reply]: the flip lands at once, and the
  /// station's refusal puts it back and rethrows for the row's toast.
  Future<void> toggleLike(VodComment reply) async {
    final was = reply.liked ?? false;
    final count = reply.likeCount ?? 0;
    void put({required bool liked, required int likeCount}) {
      state = _with(
        state,
        replies: [
          for (final row in state.replies)
            if (row.id == reply.id) row.copyWith(liked: liked, likeCount: likeCount) else row,
        ],
      );
    }

    put(liked: !was, likeCount: count + (was ? -1 : 1));
    try {
      await ref.read(vodClientProvider).setCommentLike(oid: oid, rpid: reply.id, like: !was).timeout(kVodFetchTimeout);
    } on Object {
      if (ref.mounted) put(liked: was, likeCount: count);
      rethrow;
    }
  }

  /// Posts [message] as a reply under the floor, answering [parent] (the
  /// floor itself, or one of its replies named by [replyTo]). The new row
  /// joins the walk's end and the floor's own count moves with it.
  Future<void> post(String message, {required int parent, String? replyTo, String? bvid}) async {
    await ref
        .read(vodCommentsProvider.notifier)
        .post(oid, message, root: root, parent: parent, bvid: bvid, replyTo: replyTo);
    if (!ref.mounted || !state.loaded) return;
    // The floor's page carries the row already (the comments controller put
    // it among the floor's previews); the walk takes the same one.
    final floor = ref.read(vodCommentsProvider.notifier).of(oid).comments.where((row) => row.id == root).firstOrNull;
    final posted = floor?.previews.lastOrNull;
    if (posted == null) return;
    state = _with(state, replies: [...state.replies, posted], total: state.total + 1);
  }

  /// Deletes the viewer's own [reply]; the row leaves when the station took
  /// it, and the floor's own count moves with it.
  Future<void> delete(VodComment reply) async {
    await ref.read(vodCommentsProvider.notifier).delete(oid, reply.id, root: root);
    if (!ref.mounted) return;
    state = _with(
      state,
      replies: [
        for (final row in state.replies)
          if (row.id != reply.id) row,
      ],
      total: state.total > 0 ? state.total - 1 : 0,
    );
  }

  VodCommentRepliesState _with(
    VodCommentRepliesState from, {
    List<VodComment>? replies,
    int? total,
    int? nextPage,
    bool? hasMore,
    bool? loading,
    bool? loaded,
    Object? error,
    bool clearError = false,
  }) => (
    replies: replies ?? from.replies,
    total: total ?? from.total,
    nextPage: nextPage ?? from.nextPage,
    hasMore: hasMore ?? from.hasMore,
    loading: loading ?? from.loading,
    loaded: loaded ?? from.loaded,
    error: clearError ? null : (error ?? from.error),
  );
}
