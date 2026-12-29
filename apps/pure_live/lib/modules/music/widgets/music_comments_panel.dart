import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/comments/music_comments.dart';
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicTrackKey;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show musicPlaybackSettingsProvider, musicSourceDisplayName;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/shared/shared.dart' show avatarInitials, cachedImage;
import 'package:pure_live/shared/widgets/app_panel.dart';

/// Raises one song's read-only comment sheet/drawer. Callers gate on
/// [musicCommentsSourceIn]; the body re-checks so a hand-off can never fire
/// a doomed request at an incapable source.
Future<void> showMusicCommentsPanel(
  BuildContext context, {
  required audio.MusicTrack track,
  double bottomClearance = 0,
  bool avoidCaption = true,
}) {
  final t = context.t;
  return showAppPanel<void>(
    context: context,
    builder: (_) => AppPanel(
      title: Text(t.music.comments),
      scrollable: false,
      minChildHeight: 0,
      bottomClearance: bottomClearance,
      avoidCaption: avoidCaption,
      style: DsPanelStyle(width: math.min(400, MediaQuery.sizeOf(context).width * 0.92)),
      child: MusicCommentsPanelBody(track: track),
    ),
  );
}

/// The comments' panel body. [track] pins the thread to one song (a row's
/// comment door); null follows the song on air (the player bar's door).
final class MusicCommentsPanelBody extends ConsumerWidget {
  const MusicCommentsPanelBody({this.track, super.key});

  final audio.MusicTrack? track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final target = track ?? ref.watch(musicPlayerProvider.select((state) => state.track));
    if (target == null) {
      return Center(
        child: DsEmptyState(icon: const DsIcon(DsIcons.messageCircle), title: Text(t.music.commentsEmpty)),
      );
    }
    final sources = ref.watch(musicSourceListProvider);
    if (target.isLocal || musicCommentsSourceIn(sources, target.sourceId) == null) {
      final settings = ref.watch(musicPlaybackSettingsProvider);
      final matched = sources.where((s) => s.id == target.sourceId).firstOrNull;
      final label = target.isLocal
          ? t.music.localSourceName
          : matched == null
          ? target.sourceId
          : musicSourceDisplayName(t, settings.sourceNameType, matched.id, matched.name);
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.messageCircle),
          title: Text(t.music.comments),
          description: Text(t.music.browseUnsupportedHint(source: label)),
        ),
      );
    }
    return _CommentsPanel(track: target);
  }
}

final class _CommentsPanel extends ConsumerStatefulWidget {
  const _CommentsPanel({required this.track});

  final audio.MusicTrack track;

  @override
  ConsumerState<_CommentsPanel> createState() => _CommentsPanelState();
}

final class _CommentsPanelState extends ConsumerState<_CommentsPanel> {
  bool _hot = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(musicCommentsProvider.notifier).load(widget.track, hot: _hot));
    });
  }

  @override
  void didUpdateWidget(_CommentsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track.id != widget.track.id || oldWidget.track.sourceId != widget.track.sourceId) {
      unawaited(ref.read(musicCommentsProvider.notifier).load(widget.track, hot: _hot));
    }
  }

  void _selectTab(bool hot) {
    if (_hot == hot) return;
    setState(() => _hot = hot);
    unawaited(ref.read(musicCommentsProvider.notifier).load(widget.track, hot: hot));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final state = ref.watch(musicCommentsProvider);
    // A thread switch keeps the old list in the controller for one beat;
    // never paint another song's words under this song's header.
    final sameThread = state.trackKey == musicTrackKey(widget.track);
    final comments = sameThread ? state.comments : const <MusicComment>[];
    final loading = !sameThread || state.loading;
    final error = sameThread ? state.error : null;
    final controller = ref.read(musicCommentsProvider.notifier);
    final hasTail = state.hasMore || error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        Row(
          children: [
            DsSegmentedControl<bool>(
              value: _hot,
              semanticLabel: t.music.comments,
              onChanged: _selectTab,
              segments: [
                DsSegment(value: true, label: Text(t.music.commentsHot)),
                DsSegment(value: false, label: Text(t.music.commentsNew)),
              ],
            ),
            const SizedBox(width: DsSpace.s12),
            Expanded(
              child: Text(
                t.music.commentsCount(count: comments.length),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: theme.typography.caption.copyWith(color: colors.textSubtle),
              ),
            ),
          ],
        ),
        Expanded(
          child: loading && comments.isEmpty
              ? const Center(child: DsSpinner())
              : error != null && comments.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s8,
                    children: [
                      Text(
                        t.music.commentsFailed(error: error),
                        textAlign: TextAlign.center,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.danger.text),
                      ),
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () => unawaited(controller.retry()),
                        child: Text(t.common.retry),
                      ),
                    ],
                  ),
                )
              : comments.isEmpty
              ? Center(child: DsEmptyState(title: Text(t.music.commentsEmpty)))
              : ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: comments.length + (hasTail ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index < comments.length) return _CommentTile(comment: comments[index]);
                    if (loading) {
                      return const Padding(
                        padding: EdgeInsets.all(DsSpace.s12),
                        child: Center(child: DsSpinner()),
                      );
                    }
                    if (error != null) {
                      return Padding(
                        padding: const EdgeInsets.all(DsSpace.s12),
                        child: Center(
                          child: DsButton(
                            variant: DsButtonVariant.secondary,
                            size: DsSize.sm,
                            onPressed: () => unawaited(controller.retry()),
                            child: Text(t.common.retry),
                          ),
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.all(DsSpace.s12),
                      child: Center(
                        child: DsButton(
                          variant: DsButtonVariant.secondary,
                          size: DsSize.sm,
                          onPressed: () => unawaited(controller.loadMore()),
                          child: Text(t.music.loadMore),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

String _commentTime(DateTime? time) {
  if (time == null) return '';
  final local = time.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}

/// A read-only comment: no composer, no like button (likes are plain text),
/// and replies expand only when the first page already carried them inline.
final class _CommentTile extends StatefulWidget {
  const _CommentTile({required this.comment});

  final MusicComment comment;

  @override
  State<_CommentTile> createState() => _CommentTileState();
}

final class _CommentTileState extends State<_CommentTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final comment = widget.comment;
    final avatar = comment.avatar;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DsSpace.s8, horizontal: DsSpace.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s8,
        children: [
          DsAvatar(
            initials: avatarInitials(comment.userName),
            image: avatar == null ? null : cachedImage(avatar),
            size: DsSize.md,
            semanticLabel: comment.userName,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s3,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        comment.userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.textSubtle),
                      ),
                    ),
                    if (comment.likedCount > 0)
                      Text(
                        t.music.likesCountText(count: comment.likedCount),
                        style: theme.typography.caption.copyWith(color: colors.textSubtle),
                      ),
                  ],
                ),
                Text(comment.text, style: theme.typography.body.copyWith(color: colors.text)),
                if (comment.time != null)
                  Text(_commentTime(comment.time), style: theme.typography.caption.copyWith(color: colors.textSubtle)),
                if (comment.replies.isNotEmpty) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DsButton(
                      variant: DsButtonVariant.ghost,
                      size: DsSize.xs,
                      onPressed: () => setState(() => _expanded = !_expanded),
                      trailing: DsIcon(_expanded ? DsIcons.chevronUp : DsIcons.chevronDown, size: 14),
                      child: Text(
                        _expanded ? t.music.collapseReplies : t.music.commentsReplies(count: comment.replies.length),
                      ),
                    ),
                  ),
                  if (_expanded)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: DsSpace.s12),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: BorderDirectional(start: BorderSide(color: colors.border)),
                        ),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(start: DsSpace.s8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [for (final reply in comment.replies) _InlineReplyBody(comment: reply)],
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineReplyBody extends StatelessWidget {
  const _InlineReplyBody({required this.comment});

  final MusicComment comment;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s3,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  comment.userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textSubtle),
                ),
              ),
              if (comment.likedCount > 0)
                Text(
                  t.music.likesCountText(count: comment.likedCount),
                  style: theme.typography.caption.copyWith(color: colors.textSubtle),
                ),
            ],
          ),
          Text(comment.text, style: theme.typography.small.copyWith(color: colors.text)),
          for (final nested in comment.replies)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: DsSpace.s12, top: DsSpace.s4),
              child: _InlineReplyBody(comment: nested),
            ),
        ],
      ),
    );
  }
}
