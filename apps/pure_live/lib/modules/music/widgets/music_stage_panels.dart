import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/controller/library/music_comments.dart'
    show MusicComment, musicCommentsProvider;
import 'package:pure_live/modules/music/controller/library/music_library.dart'
    show musicFavouritesProvider, musicRecentProvider, musicTrackKey;
import 'package:pure_live/modules/music/controller/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart'
    show downloadTrackWithToast, showAddToPlaylistDialog;
import 'package:pure_live/modules/music/widgets/music_queue_panel.dart' show MusicQueuePanel;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/shared.dart' show avatarInitials, cachedImage;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// A tab of the bar's sheet.
enum MusicPanelTab {
  /// The play queue.
  queue,

  /// The current song's comments.
  comments,

  /// The songs played lately.
  recent;

  /// The tab's name where a person reads it.
  String label(Translations t) => switch (this) {
    MusicPanelTab.queue => t.music.queueTitle,
    MusicPanelTab.comments => t.music.comments,
    MusicPanelTab.recent => t.music.mineRecent,
  };
}

/// The bar's sheet: the queue, the current song's comments and the recent
/// list behind one row of tabs. The tabs are the sheet's own heading — the
/// host's title names the whole panel, not whichever tab it opened on, so a
/// tab switch never leaves a header stuck on the tab the sheet raised.
///
/// The panels live on one card of the panel's own — the tabs are the card's
/// head, flush with its edges, and the tab bodies sit on the card's fill
/// instead of each carrying a card of their own, which nested a card in a
/// card and left the tab row floating above both.
final class MusicStagePanels extends ConsumerStatefulWidget {
  /// The panel card; the host decides where it lives.
  const MusicStagePanels({this.fill = true, this.initialTab = MusicPanelTab.queue, super.key});

  /// Whether the card draws its own fill. A standalone panel draws it; a
  /// sheet already hands the panel a surface, and a card of the panel's own
  /// there would nest fill in fill.
  final bool fill;

  /// The tab the panel opens on: the bar's comment button lands on the
  /// comments, its queue button on the queue.
  final MusicPanelTab initialTab;

  @override
  ConsumerState<MusicStagePanels> createState() => MusicStagePanelsState();
}

final class MusicStagePanelsState extends ConsumerState<MusicStagePanels> {
  late MusicPanelTab _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DsTabs<MusicPanelTab>(
          value: _tab,
          onChanged: (value) => setState(() => _tab = value),
          style: kMusicFeedTabsStyle,
          tabs: [
            DsTab<MusicPanelTab>(value: MusicPanelTab.queue, label: Text(t.music.queueTitle)),
            DsTab<MusicPanelTab>(value: MusicPanelTab.comments, label: Text(t.music.comments)),
            DsTab<MusicPanelTab>(value: MusicPanelTab.recent, label: Text(t.music.mineRecent)),
          ],
          semanticLabel: t.music.stagePanels,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s12),
            child: switch (_tab) {
              MusicPanelTab.queue => const MusicQueuePanel(),
              MusicPanelTab.comments => const _CommentsTab(),
              MusicPanelTab.recent => const _RecentPanel(),
            },
          ),
        ),
      ],
    );
    if (!widget.fill) return body;
    return DsSurface(
      decoration: DsBoxDecoration(color: colors.control, borderRadius: BorderRadius.circular(theme.radii.card)),
      padding: EdgeInsets.zero,
      child: body,
    );
  }
}

/// The current song's comments in the panel; nothing when nothing plays,
/// and a plain word for a local file — the bar hides its comment entries
/// for local tracks (no platform holds comments for a file on disk), so
/// the tab the sheet carries says the same instead of firing a doomed
/// request at whatever source happens to be active.
final class _CommentsTab extends ConsumerWidget {
  const _CommentsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(musicPlayerProvider.select((state) => state.track));
    // Nothing playing reads as its own empty state, not a blank sheet: the
    // queue's 清空 button lives in this same panel, and stopping the music
    // here must not leave a tab that says nothing at all.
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

/// The songs played lately, alone in the panel — the reference stage's
/// 最近播放 tab, each row stepping back into its own play. The rows are the
/// module's song rows, not bare list rows: a history entry carries the same
/// verbs a queue row does — play next, favourite, the playlist, the
/// download — because a song worth hearing again is worth those verbs
/// wherever it is listed. 清空 asks first; the history cannot be rebuilt.
final class _RecentPanel extends ConsumerWidget {
  const _RecentPanel();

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
    // The card fill is the host's — the panel draws its rows on it.
    return Padding(
      padding: const EdgeInsets.only(top: DsSpace.s8, right: DsSpace.s8),
      child: recent.isEmpty
          ? Center(
              child: DsEmptyState(icon: const DsIcon(DsIcons.clock), title: Text(t.music.recentEmpty)),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s8,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: DsSpace.s8),
                  child: Row(
                    spacing: DsSpace.s4,
                    children: [
                      Expanded(
                        child: Text(
                          '${t.music.mineRecent} · ${t.music.songsCount(count: recent.length)}',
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
            ),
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
