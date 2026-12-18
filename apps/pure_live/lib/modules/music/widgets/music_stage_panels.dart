import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/app/app.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/comments/music_comments.dart' show MusicComment, musicCommentsProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart'
    show musicFavouritesProvider, musicRecentProvider, musicTrackKey;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart'
    show downloadTrackWithToast, showAddToPlaylistDialog;
import 'package:pure_live/modules/music/widgets/music_queue_panel.dart' show MusicQueuePanel;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/shared.dart' show PlOnAirEqualizer, avatarInitials, cachedImage;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// Which stage surface to raise: each is its own panel — the queue, the
/// current song's comments, the recent list — opened by its own trigger and
/// titled by its own name, never a stack of tabs under one roof.
enum MusicPanelTab {
  /// The play queue.
  queue,

  /// The current song's comments.
  comments,

  /// The songs played lately.
  recent;

  /// The tab's name where a person reads it — each panel's own title.
  String label(Translations t) => switch (this) {
    MusicPanelTab.queue => t.music.queueTitle,
    MusicPanelTab.comments => t.music.comments,
    MusicPanelTab.recent => t.music.mineRecent,
  };
}

/// The queue's panel body: the play list, its filter and its tools. The
/// hosting panel's own surface is the fill — this draws only the rows.
final class MusicQueuePanelBody extends ConsumerWidget {
  const MusicQueuePanelBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => const MusicQueuePanel();
}

/// The comments' panel body: nothing when nothing plays, and a plain word
/// for a local file — the bar hides its comment entries for local tracks
/// (no platform holds comments for a file on disk), so the panel says the
/// same instead of firing a doomed request at whatever source happens to be
/// active.
final class MusicCommentsPanelBody extends ConsumerWidget {
  const MusicCommentsPanelBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(musicPlayerProvider.select((state) => state.track));
    if (track == null) {
      return Center(
        child: DsEmptyState(icon: const DsIcon(DsIcons.messageCircle), title: Text(context.t.music.commentsEmpty)),
      );
    }
    if (track.isLocal) {
      return Center(
        child: DsEmptyState(icon: const DsIcon(DsIcons.messageCircle), title: Text(context.t.music.commentsLocalOnly)),
      );
    }
    return _CommentsPanel(track: track);
  }
}

/// The recent list's panel body — each row stepping back into its own play.
/// The rows are the module's song rows, not bare list rows: a history entry
/// carries the same verbs a queue row does — play next, favourite, the
/// playlist, the download — because a song worth hearing again is worth
/// those verbs wherever it is listed. 清空 asks first; the history cannot
/// be rebuilt.
final class MusicRecentPanelBody extends ConsumerWidget {
  const MusicRecentPanelBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final recent = ref.watch(musicRecentProvider);
    final recentController = ref.read(musicRecentProvider.notifier);
    final player = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favouriteController = ref.read(musicFavouritesProvider.notifier);
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    // The host panel is the fill — the panel draws its rows on it.
    return recent.isEmpty
        ? Center(
            child: DsEmptyState(icon: const DsIcon(DsIcons.clock), title: Text(t.music.recentEmpty)),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s4, DsSpace.s8, 0),
                child: Row(
                  spacing: DsSpace.s4,
                  children: [
                    Expanded(
                      child: Text(
                        '${t.music.mineRecent} · ${t.music.songsCount(count: recent.length)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.textSubtle),
                      ),
                    ),
                    // The queue toolbar's rule: a bare glyph reads as
                    // noise until a hover names it — and a destructive
                    // verb most of all.
                    DsTooltip(
                      excludeFromSemantics: true,
                      message: t.music.clearRecent,
                      child: DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        semanticLabel: t.music.clearRecent,
                        onPressed: () => unawaited(_confirmClear(context, recentController.clear)),
                        icon: const DsIcon(DsIcons.trash2, size: 16),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    DsListSection(
                      children: [
                        for (final (index, song) in recent.indexed)
                          MusicSongRow(
                            track: song,
                            playing: musicTrackKey(song) == playingKey,
                            favourite: favourites.contains(song),
                            onPlay: () => unawaited(player.playAll(recent, index: index)),
                            onFavourite: () => unawaited(favouriteController.toggle(song)),
                            onPlayNext: () => unawaited(player.playNext(song)),
                            onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
                            onDownload: () => unawaited(downloadTrackWithToast(context, ref, song)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
  }

  Future<void> _confirmClear(BuildContext context, Future<void> Function() clear) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.clearRecentConfirmTitle,
      description: t.music.clearRecentConfirmBody,
      confirmLabel: t.music.clearRecent,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await clear();
  }
}

/// One song's comments, inside the player's side panel: the hot tab first,
/// then the newest, with the paging the reference offers. The panel fills
/// whatever room it is given; the dialog wraps it at a fixed height.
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
    // Another song on air means another comment thread.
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
    final comments = state.comments;
    final controller = ref.read(musicCommentsProvider.notifier);
    final hasTail = state.hasMore || state.error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        Row(
          spacing: DsSpace.s8,
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: DsSegmentedControl<bool>(
                  value: _hot,
                  onChanged: _selectTab,
                  segments: [
                    DsSegment(value: true, label: Text(t.music.commentsHot)),
                    DsSegment(value: false, label: Text(t.music.commentsNew)),
                  ],
                ),
              ),
            ),
            if (comments.isNotEmpty)
              Flexible(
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
          child: state.loading && comments.isEmpty
              ? const Center(child: DsSpinner())
              : state.error != null && comments.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s8,
                    children: [
                      // Capped so a long engine error cannot push the retry
                      // out — the lyric panel's own rule for the same kind
                      // of raw failure line.
                      Text(
                        t.music.commentsFailed(error: state.error!),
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
                    if (state.loading) {
                      return const Padding(
                        padding: EdgeInsets.all(DsSpace.s12),
                        child: Center(child: DsSpinner()),
                      );
                    }
                    if (state.error != null) {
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

/// A comment's moment, in the local wall clock.
String _commentTime(DateTime? time) {
  if (time == null) return '';
  final local = time.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}

/// One comment row inside [_CommentsPanel].
final class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comment});

  final MusicComment comment;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final avatar = comment.avatar;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DsSpace.s8, horizontal: DsSpace.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s8,
        children: [
          DsAvatar(
            initials: avatarInitials(comment.userName),
            image: avatar == null ? null : cachedImage(avatar, policy: ImageCachePolicies.userAvatar),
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
                    if (comment.likedCount > 0) ...[
                      DsIcon(DsIcons.heart, size: 12, color: colors.textSubtle),
                      Text('${comment.likedCount}', style: theme.typography.caption.copyWith(color: colors.textSubtle)),
                    ],
                  ],
                ),
                Text(
                  comment.text,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.copyWith(color: colors.text),
                ),
                if (comment.replies.isNotEmpty)
                  // Metadata ink, not accent: nothing here expands the replies,
                  // and accent is the module's one “this reads as a link”
                  // word — a dead-entry look is worse than quiet metadata.
                  Text(
                    t.music.commentsReplies(count: comment.replies.length),
                    style: theme.typography.caption.copyWith(color: colors.textSubtle),
                  ),
                if (comment.time != null)
                  Text(_commentTime(comment.time), style: theme.typography.caption.copyWith(color: colors.textSubtle)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The on-air strip the queue panel opens with: a slim highlight of what is
/// playing — the same 56 px measure as the rows under it — not a card that
/// outweighs the list it heads. The progress rides a hairline along its
/// bottom edge, drawn in the surface's own accent.
final class MusicOnAirStrip extends ConsumerWidget {
  const MusicOnAirStrip({required this.track, super.key});

  final audio.MusicTrack track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final sounding = ref.watch(musicPlayerProvider.select((state) => state.playing));
    final percent = ref.watch(
      musicPlayerProvider.select(
        (state) =>
            state.duration > Duration.zero ? (state.position.inMilliseconds * 100 ~/ state.duration.inMilliseconds) : 0,
      ),
    );
    return DsPressable(
      // The strip is a door: tapping it opens the player the same way the
      // bar's own surface does.
      semanticLabel: t.music.openPlayer,
      onPressed: () => unawaited(context.push(RouteNames.musicPlayer)),
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Stack(
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s6),
              decoration: DsBoxDecoration(
                color: lit ? colors.hover : colors.accentTint,
                borderRadius: BorderRadius.circular(theme.radii.card),
              ),
              child: Row(
                spacing: DsSpace.s12,
                children: [
                  MusicArtwork(track: track, size: DsSize.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 2,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.accentText),
                        ),
                        Text(
                          musicTrackCredits(track) ?? t.music.nowPlaying,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  // The on-air tally, alive only while sound comes out.
                  PlOnAirEqualizer(paused: !sounding),
                ],
              ),
            ),
            // The progress hairline, along the strip's bottom edge.
            PositionedDirectional(
              start: DsSpace.s8,
              end: DsSpace.s8,
              bottom: 0,
              child: SizedBox(
                height: 2,
                child: FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: percent / 100,
                  child: ColoredBox(color: colors.accent),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
