import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;

import 'package:pure_live/app/app.dart' show RouteNames;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/shared/shared.dart' show MusicNowCard, PlMotion, cachedImage;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/app_panel.dart';

/// Opens the upgraded BiliMusic play queue panel.
Future<void> biliOpenQueuePanel(BuildContext context) {
  final t = context.t;
  return showAppPanel<void>(
    context: context,
    builder: (context) =>
        AppPanel(title: Text(t.bilimusic.queue), scrollable: false, child: const BiliMusicQueuePanel(inSheet: true)),
  );
}

/// Upgraded BiliMusic play queue panel: live search filter, locate playing
/// track, save queue as local playlist, batch clear played / clear all,
/// drag-to-reorder in linear unfiltered view, and per-row play-next,
/// download, favorite and remove verbs.
final class BiliMusicQueuePanel extends ConsumerStatefulWidget {
  const BiliMusicQueuePanel({this.inSheet = false, super.key});

  final bool inSheet;

  @override
  ConsumerState<BiliMusicQueuePanel> createState() => _BiliMusicQueuePanelState();
}

final class _BiliMusicQueuePanelState extends ConsumerState<BiliMusicQueuePanel> {
  final TextEditingController _filter = TextEditingController();
  final ScrollController _scroll = ScrollController();
  String _query = '';

  /// The song the auto-reveal last answered for: the panel scrolls to the
  /// track on air when it opens and when the air changes — once per song,
  /// so a viewer browsing the queue is never yanked back. A filter pauses
  /// it: the jump measures by the full order's row place, which no longer
  /// matches the filtered list's rendering — the locate press says so
  /// instead (the music queue panel's own rule).
  String _locatedFor = '';

  @override
  void dispose() {
    _filter.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _revealPlaying(int positionInList) {
    if (!_scroll.hasClients || positionInList < 0) return;
    // A filter hides the on-air row from the rendered list: the jump would
    // measure a place the viewer cannot see, so the press says so instead
    // of doing nothing (the music queue's locate keeps the same word).
    if (_query.trim().isNotEmpty) {
      showDsToast(context: context, title: context.t.bilimusic.queueLocateHidden, status: DsStatus.warning);
      return;
    }
    // The rows are the song row's own height; measuring by the row's
    // constant keeps the landing row on the air one as rows are tuned.
    final target = (positionInList * kBiliSongRowHeight - 90.0).clamp(0.0, _scroll.position.maxScrollExtent);
    final motion = PlMotion.of(context);
    _scroll.animateTo(target, duration: motion.move, curve: motion.moveCurve);
  }

  Future<void> _confirmClearAll(BuildContext context, BiliMusicPlaybackController controller) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.bilimusic.queueClearConfirmTitle,
      description: t.bilimusic.queueClearConfirmBody,
      confirmLabel: t.bilimusic.queueClearAll,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await controller.clearQueue();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final playback = ref.watch(biliMusicPlaybackProvider);
    final controller = ref.read(biliMusicPlaybackProvider.notifier);
    final library = ref.watch(biliMusicLibraryProvider);
    final downloads = ref.watch(biliMusicDownloadsProvider);
    // A TV build reads the filter as text until OK: a live field would eat
    // the remote's arrows for caret moves (the huya search's rule).
    final tv = ref.watch(adaptiveDeviceProvider).isTv;
    final doneKeys = {
      for (final task in downloads)
        if (task.phase == BiliDownloadPhase.done) task.song.key,
    };

    final queue = playback.queue;
    if (queue.isEmpty) {
      return SizedBox(
        height: widget.inSheet ? 280 : null,
        child: Center(
          child: DsEmptyState(icon: const DsIcon(DsIcons.listMusic), title: Text(t.bilimusic.queueEmpty)),
        ),
      );
    }

    final order = controller.playOrder();
    final currentOrderPos = order.indexOf(playback.index);
    final needle = _query.trim().toLowerCase();
    final filtering = needle.isNotEmpty;

    bool matches(BiliSong song) {
      if (!filtering) return true;
      return song.displayTitle.toLowerCase().contains(needle) ||
          song.up.toLowerCase().contains(needle) ||
          song.bvid.toLowerCase().contains(needle);
    }

    final visibleOrder = [
      for (final queueIndex in order)
        if (queueIndex >= 0 && queueIndex < queue.length && matches(queue[queueIndex])) queueIndex,
    ];
    final playedIndices = currentOrderPos > 0 ? order.sublist(0, currentOrderPos) : const <int>[];

    Widget rowFor(int queueIndex, {required int displayNumber, required bool showPlayNext, required bool compact}) {
      final song = queue[queueIndex];
      final isCurrent = queueIndex == playback.index;
      final isFav = library.isFavorite(song);
      final isOffline = doneKeys.contains(song.key);
      // Below the 340 mark the four verbs fold behind one overflow button:
      // the title's Expanded has nothing left to give and the row spills
      // (~20px of clipped glyphs on a split-view phone) — every other list
      // surface folds at its own narrow mark, and the compact menu keeps the
      // row's whole grammar (the video rows' overflow menu).
      final trailing = compact
          ? [
              DsMenuAnchor(
                semanticLabel: t.common.more,
                align: DsAlign.end,
                items: [
                  if (showPlayNext && !isCurrent)
                    DsMenuItem(
                      leading: const DsIcon(DsIcons.listStart),
                      label: Text(t.bilimusic.playNext),
                      onPressed: () async {
                        // Only claim success when the queue actually moved: a
                        // row already sitting next (or an index that went
                        // stale) moves nothing, and the toast must not say it
                        // did.
                        final moved = await controller.playNextFromQueue(queueIndex);
                        if (!moved || !context.mounted) return;
                        showDsToast(context: context, title: t.bilimusic.queuedNext);
                      },
                    ),
                  DsMenuItem(
                    leading: DsIcon(DsIcons.heart, color: isFav ? colors.danger.fill : null),
                    label: Text(t.bilimusic.collect),
                    onPressed: () {
                      final added = ref.read(biliMusicLibraryProvider.notifier).toggleFavorite(song);
                      showDsToast(context: context, title: added ? t.bilimusic.collected : t.bilimusic.favorited);
                    },
                  ),
                  DsMenuItem(
                    leading: DsIcon(DsIcons.download, color: isOffline ? colors.success.fill : null),
                    label: Text(t.bilimusic.download),
                    onPressed: () => biliDownloadSongsWithToast(context, ref, [song]),
                  ),
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.x),
                    label: Text(t.common.delete),
                    onPressed: () => unawaited(controller.removeAt(queueIndex)),
                  ),
                ],
                builder: (context, menu, _) => DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.common.more,
                  onPressed: menu.toggle,
                  icon: const DsIcon(DsIcons.ellipsisVertical, size: 15),
                ),
              ),
            ]
          : [
              if (showPlayNext && !isCurrent)
                DsTooltip(
                  message: t.bilimusic.playNext,
                  excludeFromSemantics: true,
                  child: DsButton.icon(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    semanticLabel: t.bilimusic.playNext,
                    icon: const DsIcon(DsIcons.listStart, size: 15),
                    onPressed: () async {
                      // Only claim success when the queue actually moved: a row
                      // already sitting next (or an index that went stale) moves
                      // nothing, and the toast must not say it did.
                      final moved = await controller.playNextFromQueue(queueIndex);
                      if (!moved || !context.mounted) return;
                      showDsToast(context: context, title: t.bilimusic.queuedNext);
                    },
                  ),
                ),
              DsTooltip(
                message: t.bilimusic.collect,
                excludeFromSemantics: true,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.bilimusic.collect,
                  icon: DsIcon(DsIcons.heart, size: 15, color: isFav ? colors.danger.fill : null),
                  onPressed: () {
                    final added = ref.read(biliMusicLibraryProvider.notifier).toggleFavorite(song);
                    showDsToast(context: context, title: added ? t.bilimusic.collected : t.bilimusic.favorited);
                  },
                ),
              ),
              DsTooltip(
                message: t.bilimusic.download,
                excludeFromSemantics: true,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.bilimusic.download,
                  icon: DsIcon(DsIcons.download, size: 15, color: isOffline ? colors.success.fill : null),
                  onPressed: () => biliDownloadSongsWithToast(context, ref, [song]),
                ),
              ),
              DsTooltip(
                message: t.common.delete,
                excludeFromSemantics: true,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.common.delete,
                  icon: const DsIcon(DsIcons.x, size: 15),
                  onPressed: () => unawaited(controller.removeAt(queueIndex)),
                ),
              ),
            ];
      return BiliSongRow(
        key: ValueKey('bili-queue-${song.key}-$queueIndex'),
        song: song,
        playing: isCurrent,
        offline: isOffline,
        leadingIndex: displayNumber,
        onPlay: () => unawaited(controller.playAt(queueIndex)),
        trailing: trailing,
      );
    }

    final toolbar = Row(
      spacing: DsSpace.s6,
      children: [
        // The mode's own word can outgrow a narrow sheet at scaled text;
        // the button bends and ellipsizes instead of pushing the bar out.
        Flexible(
          child: DsButton(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            onPressed: controller.cycleMode,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s6,
              children: [
                DsIcon(biliPlayModeIcon(playback.mode), size: 15),
                Flexible(
                  child: Text(biliPlayModeLabel(t, playback.mode), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        ),
        Flexible(
          child: Text(
            filtering
                ? t.bilimusic.queueFilteredOf(shown: visibleOrder.length, total: queue.length)
                : t.bilimusic.songCount(count: queue.length),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          ),
        ),
        const Spacer(),
        // Hover names the glyphs the way the music queue's toolbar does; the
        // words are the screen-reader labels'. The locate stays during a
        // filter: its press answers where the on-air row went (the music
        // queue's own rule) instead of vanishing mid-word.
        if (currentOrderPos >= 0)
          DsTooltip(
            message: t.bilimusic.queueLocate,
            excludeFromSemantics: true,
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.bilimusic.queueLocate,
              icon: const DsIcon(DsIcons.locateFixed, size: 16),
              onPressed: () => _revealPlaying(currentOrderPos),
            ),
          ),
        DsTooltip(
          message: t.bilimusic.saveQueueAsPlaylist,
          excludeFromSemantics: true,
          child: DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: t.bilimusic.saveQueueAsPlaylist,
            icon: const DsIcon(DsIcons.bookPlus, size: 16),
            onPressed: () => unawaited(biliSaveQueueAsPlaylistDialog(context, ref)),
          ),
        ),
        DsTooltip(
          message: t.common.more,
          excludeFromSemantics: true,
          child: DsMenuAnchor(
            semanticLabel: t.common.more,
            align: DsAlign.end,
            items: [
              if (playedIndices.isNotEmpty)
                DsMenuItem(
                  leading: const DsIcon(DsIcons.broom),
                  label: Text(t.bilimusic.queueClearPlayed),
                  onPressed: () => unawaited(controller.removeIndices(playedIndices)),
                ),
              DsMenuItem(
                leading: const DsIcon(DsIcons.trash2),
                label: Text(t.bilimusic.queueClearAll),
                destructive: true,
                onPressed: () => unawaited(_confirmClearAll(context, controller)),
              ),
            ],
            builder: (context, menu, _) => DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.common.more,
              icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
              onPressed: menu.toggle,
            ),
          ),
        ),
      ],
    );

    final canReorder = !filtering && playback.mode != BiliPlayMode.shuffle && queue.length <= 120;

    Widget listBody;
    if (visibleOrder.isEmpty) {
      listBody = Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.search),
          title: Text(t.bilimusic.queueFilteredEmpty),
          description: Text(t.bilimusic.queueFilteredEmptyDesc),
        ),
      );
    } else {
      // The list's own width says whether the rows fold their verbs: the
      // panel rides sheets and split views, so the pane-level guess has no
      // single answer (the discover and charts tables measure the same way).
      listBody = LayoutBuilder(
        builder: (context, list) {
          final compact = list.maxWidth < 340;
          if (canReorder) {
            return SingleChildScrollView(
              controller: _scroll,
              // Inside a sheet the reorderable list scrolls nothing of its own:
              // the wrap keeps it content-sized and the drag arena stays with the
              // outer scroll (music queue panel, settings order list — every
              // other DsReorderableList in the repo does this).
              child: DsReorderableList(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: visibleOrder.length,
                onReorder: (oldIndex, newIndex) {
                  // The list hands the index the row ends up at, counted after the
                  // move (every other DsReorderableList here passes it straight
                  // through) — the Material-style `-1` would turn a one-step drag
                  // down into a no-op and land longer drags one row short.
                  unawaited(controller.move(visibleOrder[oldIndex], visibleOrder[newIndex]));
                },
                itemBuilder: (context, i) {
                  final queueIndex = visibleOrder[i];
                  return KeyedSubtree(
                    key: ValueKey('bili-reorder-${queue[queueIndex].key}-$queueIndex'),
                    // Same rule as the plain list below: any row but the one on
                    // air (rowFor's own gate) may cut in next — a played row
                    // queueing again is as valid an ask as an upcoming one.
                    child: rowFor(queueIndex, displayNumber: i + 1, showPlayNext: true, compact: compact),
                  );
                },
              ),
            );
          }
          return ListView.builder(
            controller: _scroll,
            itemCount: visibleOrder.length,
            itemBuilder: (context, i) {
              final queueIndex = visibleOrder[i];
              return rowFor(queueIndex, displayNumber: i + 1, showPlayNext: true, compact: compact);
            },
          );
        },
      );
    }

    // The panel opens onto the track on air, not the queue's head — a
    // hundred-row queue lands the viewer at row zero otherwise (the music
    // queue panel opens located the same way).
    final visiblePos = visibleOrder.indexOf(playback.index);
    if (!filtering && visiblePos >= 0) {
      final songKey = playback.song?.key ?? '';
      if (_locatedFor != songKey) {
        _locatedFor = songKey;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _revealPlaying(visiblePos);
        });
      }
    }

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        toolbar,
        // The playing head: what is on air right now, with its own progress
        // line — the sheet's anchor above the search and the list.
        if (playback.song case final nowPlaying?) _playingHead(t, colors, nowPlaying, playback),
        if (tv)
          TvInputField(
            controller: _filter,
            placeholder: t.bilimusic.queueSearchHint,
            semanticLabel: t.bilimusic.queueSearchHint,
            onChanged: (value) => setState(() => _query = value),
          )
        else
          DsSearchField(
            controller: _filter,
            placeholder: t.bilimusic.queueSearchHint,
            semanticLabel: t.bilimusic.queueSearchHint,
            onChanged: (value) => setState(() => _query = value),
          ),
        Expanded(child: listBody),
      ],
    );

    if (widget.inSheet) {
      // The sheet rides the window, the way the music stage's panels do: a
      // fixed height runs past a short (phone landscape, split view) viewport.
      return SizedBox(height: (MediaQuery.sizeOf(context).height * 0.6).clamp(320.0, 560.0), child: content);
    }
    return content;
  }

  /// The on-air card: the playing song's art, name and progress, in the
  /// shared now-card voice the Recent page's resume strip wears.
  Widget _playingHead(Translations t, DsColors colors, BiliSong song, BiliMusicPlayback playback) {
    final cover = song.cover.trim().isEmpty
        ? null
        : DsImage(
            image: cachedImage(song.cover, policy: ImageCachePolicies.videoCover),
            width: 48,
            height: 48,
            semanticLabel: song.title,
            fallback: ColoredBox(color: colors.control),
          );
    final totalMs = playback.duration.inMilliseconds;
    final positionMs = playback.position.inMilliseconds;
    return MusicNowCard(
      title: song.displayTitle,
      subtitle: song.up.isEmpty ? 'Bilibili' : song.up,
      cover: cover,
      progress: totalMs > 0 ? (positionMs / totalMs).clamp(0.0, 1.0) : null,
      // The card is a door: tapping it opens the player the same way the
      // music queue's own head does (the music queue panel's rule).
      onTap: () => unawaited(context.push(RouteNames.biliMusicPlayer)),
    );
  }
}
