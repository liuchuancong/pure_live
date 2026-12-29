import 'dart:async' show Future, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:pure_live/app/navigation/shell_navigation.dart' show pushFromOverlay;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bili_row_menu.dart';
import 'package:pure_live/modules/bilimusic/views/bili_song_menu_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_stage_panels.dart' show MusicQueuePanelBody;
import 'package:pure_live/shared/shared.dart' show cachedImage;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

/// Opens B站音乐的播放队列面板（按当前活跃引擎绑定 B站队列或本地音乐队列）。
///
/// - `DsScrim.clear` 轻遮罩：页面保持原对比度，点面板外即关闭，不压暗死页面；
/// - `bottomClearance` 把面板底边停在迷你播放条 / 播放页 Dock 上方；
/// - 列表区用 `Expanded` 弹性占满可用高度，不写死 `320..560` 高度。
Future<void> biliOpenQueuePanel(BuildContext context, {double bottomClearance = 0}) {
  final t = context.t;
  final backend = ProviderScope.containerOf(context, listen: false).read(biliMusicActiveBackendProvider);
  final lxTrack = ProviderScope.containerOf(context, listen: false).read(musicPlayerProvider.select((s) => s.track));
  final localMode = backend == BiliMusicBackend.lxLocal && lxTrack != null;

  return showAppPanel<void>(
    context: context,
    scrim: DsScrim.clear,
    builder: (panelContext) => AppPanel(
      title: Text(localMode ? t.music.queueTitle : t.bilimusic.queue),
      scrollable: false,
      style: const DsPanelStyle(width: 380),
      minChildHeight: 0,
      bottomClearance: bottomClearance,
      child: localMode
          ? const MusicQueuePanelBody()
          : const BiliMusicQueuePanel(inSheet: true),
    ),
  );
}

/// B站播放队列面板内容：
/// - 只订阅队列结构字段（queue/index/mode），播放进度 tick 不重建整列；
/// - 可拖拽模式直接用受高度约束的 `DsReorderableList`（`defaultHandles: false`），
///   拖拽把手放进行内尾槽并计入行宽预算，行构建为懒构建；
/// - 点当前播放行不动作（`inSheet` 时只关面板），点「当前播放头」先关弹层再经
///   `pushFromOverlay` 打开播放器，绝不压在 modal 下面。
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
  String _locatedFor = '';

  @override
  void dispose() {
    _filter.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _revealPlaying(int positionInList) {
    if (!_scroll.hasClients || positionInList < 0) return;
    final t = context.t;
    if (_query.trim().isNotEmpty) {
      showDsToast(context: context, title: t.bilimusic.queueLocateHidden, status: DsStatus.warning);
      return;
    }
    final target = (positionInList * (kBiliSongRowHeight + 8) - 64.0).clamp(0.0, _scroll.position.maxScrollExtent);
    final motion = DsTheme.motionOf(context);
    _scroll.animateTo(target, duration: motion.moveDuration, curve: motion.moveCurve);
  }

  Future<void> _confirmClearAll(BiliMusicPlaybackController controller) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.bilimusic.queueClearConfirmTitle,
      description: t.bilimusic.queueClearConfirmBody,
      confirmLabel: t.bilimusic.queueClearAll,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await controller.clearQueue();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final structure = ref.watch(
      biliMusicPlaybackProvider.select((s) => (queue: s.queue, index: s.index, mode: s.mode, hasSong: s.song != null)),
    );
    final controller = ref.read(biliMusicPlaybackProvider.notifier);
    final library = ref.watch(biliMusicLibraryProvider);
    final downloads = ref.watch(biliMusicDownloadsProvider);
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));

    final queue = structure.queue;
    if (queue.isEmpty) {
      return Center(
        child: DsEmptyState(icon: const DsIcon(DsIcons.listMusic), title: Text(t.bilimusic.queueEmpty)),
      );
    }

    final order = controller.playOrder();
    final currentOrderPos = order.indexOf(structure.index);
    final needle = _query.trim().toLowerCase();
    final filtering = needle.isNotEmpty;

    bool matches(BiliSong song) =>
        !filtering ||
        song.displayTitle.toLowerCase().contains(needle) ||
        song.up.toLowerCase().contains(needle) ||
        song.bvid.toLowerCase().contains(needle);

    final visibleOrder = [
      for (final queueIndex in order)
        if (queueIndex >= 0 && queueIndex < queue.length && matches(queue[queueIndex])) queueIndex,
    ];
    final playedIndices = currentOrderPos > 0 ? order.sublist(0, currentOrderPos) : const <int>[];

    final toolbar = Row(
      children: [
        Expanded(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              DsButton(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: biliPlayModeLabel(t, structure.mode),
                leading: DsIcon(biliPlayModeIcon(structure.mode), size: 15),
                onPressed: controller.cycleMode,
                child: Text(biliPlayModeLabel(t, structure.mode), maxLines: 1, overflow: TextOverflow.ellipsis),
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
            ],
          ),
        ),
        if (currentOrderPos >= 0)
          _ToolIcon(
            icon: DsIcons.locateFixed,
            label: t.bilimusic.queueLocate,
            onPressed: () => _revealPlaying(visibleOrder.indexOf(structure.index).clamp(0, visibleOrder.length)),
          ),
        _ToolIcon(
          icon: DsIcons.bookPlus,
          label: t.bilimusic.saveQueueAsPlaylist,
          onPressed: () => unawaited(biliSaveQueueAsPlaylistDialog(context, ref)),
        ),
        biliOverflowButton(
          context,
          actions: [
            if (playedIndices.isNotEmpty)
              BiliRowMenuAction(
                id: 'clearPlayed',
                icon: DsIcons.broom,
                label: t.bilimusic.queueClearPlayed,
                onPressed: () => unawaited(controller.removeIndices(playedIndices)),
              ),
            BiliRowMenuAction(
              id: 'clearAll',
              icon: DsIcons.trash2,
              label: t.bilimusic.queueClearAll,
              destructive: true,
              onPressed: () => unawaited(_confirmClearAll(controller)),
            ),
          ],
          semanticLabel: t.common.more,
        ),
      ],
    );

    Widget rowFor(int displayPos) {
      final queueIndex = visibleOrder[displayPos];
      final song = queue[queueIndex];
      final isCurrent = queueIndex == structure.index;
      final isFav = library.isFavorite(song);
      final isOffline = biliSongOfflineFromTasks(downloads, song);

      final extra = <BiliRowMenuAction>[
        if (!isCurrent)
          BiliRowMenuAction(
            id: 'queueNext',
            icon: DsIcons.listStart,
            label: t.bilimusic.playNext,
            onPressed: () => unawaited(() async {
              final moved = await controller.playNextFromQueue(queueIndex);
              if (!moved || !context.mounted) return;
              showDsToast(context: context, title: t.bilimusic.queuedNext);
            }()),
          ),
        BiliRowMenuAction(
          id: 'queueRemove',
          icon: DsIcons.x,
          label: t.common.delete,
          destructive: true,
          onPressed: () => unawaited(controller.removeAt(queueIndex)),
        ),
      ];
      final menu = buildBiliSongMenuActions(
        context,
        ref,
        song: song,
        favorite: isFav,
        offline: isOffline,
        includePlayNext: false,
        includeOpenStage: false,
        fromOverlay: true,
        extraActions: extra,
      );

      return BiliSongRow(
        key: ValueKey('bili-q-${song.bvid}-${song.key}-$queueIndex'),
        song: song,
        playing: isCurrent,
        offline: isOffline,
        favorite: isFav,
        onToggleFavorite: () {
          final added = ref.read(biliMusicLibraryProvider.notifier).toggleFavorite(song);
          showDsToast(
            context: context,
            title: added ? t.bilimusic.likeLocalAdded : t.bilimusic.likeLocalRemoved,
            status: added ? DsStatus.success : DsStatus.neutral,
          );
        },
        leadingIndex: displayPos + 1,
        reorderHandle: !filtering,
        menuActions: menu,
        onPlay: () {
          if (isCurrent) {
            // Tapping the row on air inside the sheet only folds the sheet.
            if (widget.inSheet && context.mounted) Navigator.of(context).maybePop();
            return;
          }
          unawaited(controller.playAt(queueIndex));
        },
      );
    }

    final canReorder = !filtering && visibleOrder.length > 1;
    final listBody = visibleOrder.isEmpty
        ? Center(
            child: DsEmptyState(
              icon: const DsIcon(DsIcons.search),
              title: Text(t.bilimusic.queueFilteredEmpty),
              description: Text(t.bilimusic.queueFilteredEmptyDesc),
            ),
          )
        : canReorder
        ? DsReorderableList(
            controller: _scroll,
            defaultHandles: false,
            itemCount: visibleOrder.length,
            onReorder: (from, to) {
              final fromQueue = visibleOrder[from];
              final toQueue = visibleOrder[to];
              unawaited(controller.move(fromQueue, toQueue));
            },
            itemBuilder: (context, i) => rowFor(i),
          )
        : ListView.builder(
            controller: _scroll,
            itemCount: visibleOrder.length,
            itemBuilder: (context, i) => rowFor(i),
          );

    // Locate once per on-air song when the sheet opens.
    final visiblePos = visibleOrder.indexOf(structure.index);
    if (!filtering && visiblePos >= 0) {
      final songKey = queue[structure.index.clamp(0, queue.length - 1)].key;
      if (_locatedFor != songKey) {
        _locatedFor = songKey;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _revealPlaying(visiblePos);
        });
      }
    }

    return LayoutBuilder(
      builder: (context, box) {
        // Short landscape sheets drop the anchor card so the list keeps room.
        final compactHeight = box.maxHeight < 310;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            toolbar,
            if (!compactHeight && structure.hasSong)
              _QueuePlayingHead(
                onOpenStage: () => pushFromOverlay(context, RouteNames.biliMusicPlayer),
              ),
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
      },
    );
  }
}

final class _ToolIcon extends StatelessWidget {
  const _ToolIcon({required this.icon, required this.label, required this.onPressed});

  final DsIconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      child: Center(
        child: DsButton.icon(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          semanticLabel: label,
          onPressed: onPressed,
          icon: DsIcon(icon, size: 16),
        ),
      ),
    );
  }
}

/// On-air anchor card in its own Consumer so position ticks never rebuild
/// the queue rows below it.
final class _QueuePlayingHead extends ConsumerWidget {
  const _QueuePlayingHead({required this.onOpenStage});

  final VoidCallback onOpenStage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final playback = ref.watch(
      biliMusicPlaybackProvider.select((s) => (song: s.song, pos: s.position, dur: s.duration)),
    );
    final song = playback.song;
    if (song == null) return const SizedBox.shrink();
    final progress = playback.dur > Duration.zero
        ? (playback.pos.inMilliseconds / playback.dur.inMilliseconds).clamp(0.0, 1.0)
        : null;
    final coverUrl = song.cover.trim();

    return DsPressable(
      onPressed: onOpenStage,
      semanticLabel: song.displayTitle,
      builder: (context, states, _) => Container(
        padding: const EdgeInsets.all(DsSpace.s8),
        decoration: DsBoxDecoration(
          color: states.contains(WidgetState.hovered) ? colors.hover : colors.surface,
          borderRadius: BorderRadius.circular(theme.radii.control(12)),
          shadows: [DsShadow.innerRing(colors.border)],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                width: 64,
                height: 36,
                child: coverUrl.isEmpty
                    ? ColoredBox(
                        color: colors.control,
                        child: Center(child: DsIcon(DsIcons.music, size: 16, color: colors.textMuted)),
                      )
                    : DsImage(
                        image: cachedImage(coverUrl, policy: ImageCachePolicies.videoCover),
                        width: 64,
                        height: 36,
                        semanticLabel: song.title,
                        fallback: ColoredBox(color: colors.control),
                      ),
              ),
            ),
            const SizedBox(width: DsSpace.s8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s4,
                children: [
                  Text(
                    song.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.labelStrong.copyWith(color: colors.text),
                  ),
                  Text(
                    song.up.isEmpty ? 'Bilibili' : song.up,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
                  if (progress != null) DsProgressBar(value: progress, semanticLabel: context.t.player.progress),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
