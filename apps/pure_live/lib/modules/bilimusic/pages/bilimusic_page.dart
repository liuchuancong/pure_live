import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart' show BiliRecord, BiliSong;
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bili_song_menu_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_charts_view.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_discover_view.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_downloads_view.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_local_view.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_radio_view.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_songlists_view.dart';
import 'package:pure_live/shared/shared.dart' show PlMotion, cachedImage;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;

/// The module page's own views. Shell menu destinations map to these via
/// `BiliMusicPage(view: ...)`; in-page browse segments (`发现 / 榜单 / 电台`)
/// switch ONLY local `_view` state so `selectedNavItemProvider` never moves to
/// a non-bottom-bar item and the mobile bottom bar never disappears.
enum BiliMusicView { search, charts, radio, songlists, recent, downloads, local }

final class BiliMusicPage extends ConsumerStatefulWidget {
  const BiliMusicPage({this.view = BiliMusicView.search, this.initialSearch = '', super.key});

  final BiliMusicView view;
  final String initialSearch;

  @override
  ConsumerState<BiliMusicPage> createState() => _BiliMusicPageState();
}

final class _BiliMusicPageState extends ConsumerState<BiliMusicPage> {
  late BiliMusicView _view = widget.view;
  ProviderSubscription<String?>? _handoffSub;

  @override
  void initState() {
    super.initState();
    // Non-consuming listener: flips local view back to home/search so the
    // search view's own `take()` consumes the word exactly once.
    _handoffSub = ref.listenManual<String?>(biliMusicSearchHandoffProvider, (_, word) {
      if (word == null || word.isEmpty || !mounted) return;
      if (_view != BiliMusicView.search) setState(() => _view = BiliMusicView.search);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pending = ref.read(biliMusicSearchHandoffProvider);
      if (pending != null && pending.isNotEmpty && _view != BiliMusicView.search) {
        setState(() => _view = BiliMusicView.search);
      }
    });
    _handDeepLink(widget.initialSearch);
  }

  void _handDeepLink(String word) {
    final clean = word.trim();
    if (clean.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(biliMusicSearchHandoffProvider.notifier).hand(clean);
    });
  }

  @override
  void didUpdateWidget(covariant BiliMusicPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.view != widget.view) {
      _view = widget.view;
    }
    final deepLink = widget.initialSearch.trim();
    if (deepLink.isNotEmpty && oldWidget.initialSearch.trim() != deepLink) {
      _handDeepLink(deepLink);
    }
  }

  @override
  void dispose() {
    _handoffSub?.close();
    super.dispose();
  }

  Future<void> _clearRecent() async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.bilimusic.recentClearTitle,
      description: t.bilimusic.recentClearDesc,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    ref.read(biliMusicLibraryProvider.notifier).clearRecords();
  }

  bool get _isBrowseView =>
      _view == BiliMusicView.search || _view == BiliMusicView.charts || _view == BiliMusicView.radio;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final contentW = PageLayoutScope.contentWidthOf(context);
    final inset = PageLayoutScope.insetOf(context);
    final narrowBrowse = _isBrowseView && (PageLayoutScope.isNarrow(context) || contentW < 720);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Only browse sub-segments on narrow widths: bottom bar already carries
        // songlists/recent/downloads/local, and the shell AppBar names the tab.
        // One compact segmented row replaces old ModulePageHead + 7-tab stack.
        if (narrowBrowse)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s6),
            child: DsSegmentedControl<BiliMusicView>(
              value: _view,
              onChanged: (next) => setState(() => _view = next),
              segments: [
                DsSegment(value: BiliMusicView.search, label: Text(t.bilimusic.navSearch, maxLines: 1)),
                DsSegment(value: BiliMusicView.charts, label: Text(t.bilimusic.navCharts, maxLines: 1)),
                DsSegment(value: BiliMusicView.radio, label: Text(t.bilimusic.navRadio, maxLines: 1)),
              ],
            ),
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: PlMotion.of(context).crossfade,
            switchInCurve: PlMotion.of(context).fadeCurve,
            switchOutCurve: PlMotion.of(context).fadeOutCurve,
            child: KeyedSubtree(
              key: PageStorageKey(_view),
              child: switch (_view) {
                BiliMusicView.search => const BiliMusicDiscoverView(),
                BiliMusicView.charts => const BiliMusicChartsView(),
                BiliMusicView.radio => const BiliMusicRadioView(),
                BiliMusicView.songlists => const BiliMusicSonglistsView(),
                BiliMusicView.recent => _recentPane(t, inset),
                BiliMusicView.downloads => const BiliMusicDownloadsView(),
                BiliMusicView.local => const BiliMusicLocalView(),
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _recentPane(Translations t, double inset) {
    final records = ref.watch(biliMusicLibraryProvider.select((lib) => lib.records));
    if (records.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.history),
          title: Text(t.bilimusic.recentEmpty),
          description: Text(t.bilimusic.recentEmptyDescription),
        ),
      );
    }
    final library = ref.watch(biliMusicLibraryProvider);
    final downloads = ref.watch(biliMusicDownloadsProvider);
    final playing = ref.watch(
      biliMusicPlaybackProvider.select((s) => (key: s.song?.key, bvid: s.song?.bvid, playing: s.playing)),
    );
    final queue = [for (final record in records) record.song];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  t.bilimusic.songCount(count: records.length),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
                ),
              ),
              DsButton(
                variant: DsButtonVariant.primary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.play, size: 13),
                onPressed: () => unawaited(ref.read(biliMusicPlaybackProvider.notifier).playAll(queue)),
                child: Text(t.bilimusic.playAll, maxLines: 1),
              ),
              const SizedBox(width: DsSpace.s8),
              DsButton(
                variant: DsButtonVariant.dangerSoft,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.trash2, size: 13),
                onPressed: () => unawaited(_clearRecent()),
                child: Text(t.bilimusic.recentClear, maxLines: 1),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            key: const PageStorageKey('bili-recent'),
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
            itemCount: records.length + 2,
            itemBuilder: (context, i) {
              if (i == 0) return _recentResumeCard(t, records.first, queue);
              if (i == 1) return const BiliSongTableHeader();
              final index = i - 2;
              final record = records[index];
              final song = record.song;
              final isFav = library.isFavorite(song);
              final isOffline = biliSongOfflineFromTasks(downloads, song);
              final isCurrent = playing.bvid == song.bvid &&
                  (playing.key == song.key || song.cid <= 0);

              final menu = buildBiliSongMenuActions(
                context,
                ref,
                song: song,
                favorite: isFav,
                offline: isOffline,
              );

              return BiliSongRow(
                key: ValueKey('bili-recent-${song.bvid}-${song.key}-$index'),
                song: song,
                playing: isCurrent && playing.playing,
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
                leadingIndex: index + 1,
                resumePositionMs: record.positionMs,
                menuActions: menu,
                onPlay: () {
                  final current = ref.read(biliMusicPlaybackProvider);
                  final currentMatches = current.song != null &&
                      current.song!.bvid == song.bvid &&
                      current.error == null &&
                      (current.song!.cid == song.cid || song.cid <= 0);
                  if (currentMatches && current.playing) return;
                  unawaited(
                    ref.read(biliMusicPlaybackProvider.notifier).playResumed(
                      song,
                      positionMs: record.positionMs,
                      queue: queue,
                      index: index,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _recentResumeCard(Translations t, BiliRecord record, List<BiliSong> queue) {
    final song = record.song;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final hasResume = record.positionMs > 3000;
    final progress = hasResume && song.durationMs > 0
        ? (record.positionMs / song.durationMs).clamp(0.0, 1.0)
        : null;

    void resume() {
      unawaited(
        ref.read(biliMusicPlaybackProvider.notifier).playResumed(
          song,
          positionMs: record.positionMs,
          queue: queue,
          index: 0,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpace.s12),
      child: DsPressable(
        onPressed: resume,
        semanticLabel: song.displayTitle,
        builder: (context, states, _) => Container(
          padding: const EdgeInsets.all(DsSpace.s12),
          decoration: DsBoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(states.contains(WidgetState.hovered) ? colors.accent : colors.border)],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 104,
                  height: 58.5,
                  child: song.cover.trim().isEmpty
                      ? ColoredBox(
                          color: colors.control,
                          child: Center(child: DsIcon(DsIcons.music, size: 20, color: colors.textMuted)),
                        )
                      : DsImage(
                          image: cachedImage(song.cover, policy: ImageCachePolicies.videoCover),
                          width: 104,
                          height: 58.5,
                          semanticLabel: song.title,
                          fallback: ColoredBox(color: colors.control),
                        ),
                ),
              ),
              const SizedBox(width: DsSpace.s12),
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
                      style: theme.typography.bodyStrong.copyWith(color: colors.text),
                    ),
                    Text(
                      hasResume
                          ? t.bilimusic.resumeFrom(time: biliFormatClock(record.positionMs))
                          : (song.up.isEmpty ? 'Bilibili' : song.up),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                    if (progress != null) DsProgressBar(value: progress, semanticLabel: t.player.progress),
                  ],
                ),
              ),
              DsButton.icon(
                variant: DsButtonVariant.primary,
                size: DsSize.sm,
                semanticLabel: t.player.play,
                icon: const DsIcon(DsIcons.play, size: 15),
                onPressed: resume,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
