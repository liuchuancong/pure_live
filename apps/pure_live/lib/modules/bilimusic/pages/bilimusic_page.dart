import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;

import 'package:pure_live/app/app.dart' show RouteNames, selectedNavItemProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart' show BiliRecord, BiliSong;
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_charts_view.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_discover_view.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_downloads_view.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_radio_view.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_songlists_view.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/views/music_local_view.dart';
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart';
import 'package:pure_live/shared/shared.dart' show MusicNowCard, NavigationItem, PlMotion, cachedImage;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/module_page_head.dart';

/// The module page's own views — the rail's entries look up this page with
/// a different starting tab, the music module's own pattern. [local] hosts
/// the music station's device-local view: the player is injected per window,
/// so the same page runs here with this window's own engine.
enum BiliMusicView { search, charts, radio, songlists, recent, downloads, local }

/// The BiliMusic hub: Discovery & filtered search, local + Bilibili playlists,
/// recent plays with resume, and the offline audio download center.
final class BiliMusicPage extends ConsumerStatefulWidget {
  const BiliMusicPage({this.view = BiliMusicView.search, this.initialSearch = '', super.key});

  final BiliMusicView view;
  final String initialSearch;

  @override
  ConsumerState<BiliMusicPage> createState() => _BiliMusicPageState();
}

final class _BiliMusicPageState extends ConsumerState<BiliMusicPage> {
  late BiliMusicView _view = widget.view;

  @override
  void initState() {
    super.initState();
    // The toolbar's word runs to the search view: the page only moves there,
    // and the view itself takes the word (its arrival take catches one that
    // was handed before this page even existed). The listener catches a word
    // handed while the page is showing; the post-frame check catches one
    // handed as the page arrives.
    ref.listenManual<String?>(biliMusicSearchHandoffProvider, (_, _) => _arriveAtSearch());
    WidgetsBinding.instance.addPostFrameCallback((_) => _arriveAtSearch());
    _handDeepLink(widget.initialSearch);
    // The rail's selection is a provider write, and initState runs inside the
    // frame's build: the write waits for the frame, as the word's take above
    // does, or the first build throws the scope's "modified while building".
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncNavigation();
    });
  }

  /// The rail's own answer to the view being shown: the tabs' choice is the
  /// page's local state, and the shell's toolbar reads the rail — so a view
  /// with its own search field (the home's) hides the toolbar's on its item,
  /// the music module's sync rule. A stale rail would leave the toolbar's
  /// field standing over the view that carries the same box.
  NavigationItem get _navigationItem => switch (_view) {
    BiliMusicView.search => NavigationItem.biliMusicHome,
    BiliMusicView.charts => NavigationItem.biliMusicCharts,
    BiliMusicView.radio => NavigationItem.biliMusicRadio,
    BiliMusicView.songlists => NavigationItem.biliMusicSonglists,
    BiliMusicView.recent => NavigationItem.biliMusicRecent,
    BiliMusicView.downloads => NavigationItem.biliMusicDownloads,
    BiliMusicView.local => NavigationItem.biliMusicLocal,
  };

  void _syncNavigation() {
    ref.read(selectedNavItemProvider.notifier).select(_navigationItem);
  }

  void _arriveAtSearch() {
    if (!mounted) return;
    final word = ref.read(biliMusicSearchHandoffProvider);
    if (word == null || word.isEmpty) return;
    if (_view != BiliMusicView.search) {
      setState(() => _view = BiliMusicView.search);
      _syncNavigation();
    }
  }

  /// The launch deep link rides the same one-shot hand the toolbar's inline
  /// search uses: the search view consumes whichever word arrives, exactly
  /// once. A later return to the tab replays nothing, and a toolbar hand
  /// that lands first simply wins the slot — the old dedicated field kept
  /// replaying the launch word over every fresh hand.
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
      // A rebuild's didUpdateWidget is the frame's build too: the rail's
      // write waits for it, as initState's does.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncNavigation();
      });
    }
    final deepLink = widget.initialSearch.trim();
    if (deepLink.isNotEmpty && oldWidget.initialSearch.trim() != deepLink) {
      _handDeepLink(deepLink);
    }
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

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final narrow = PageLayoutScope.isNarrow(context);
    final library = ref.watch(biliMusicLibraryProvider);

    // The head's one verb — clearing the recent plays. A narrow page hands it
    // to the shell's head, where it wears as a square; the wide head keeps the
    // button with its words.
    final actions = <Widget>[
      if (_view == BiliMusicView.recent && library.records.isNotEmpty)
        if (narrow)
          HeadVerb(icon: DsIcons.trash2, label: t.bilimusic.recentClear, onPressed: () => unawaited(_clearRecent()))
        else
          DsButton(
            variant: DsButtonVariant.dangerSoft,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.trash2, size: 14),
            onPressed: () => unawaited(_clearRecent()),
            child: Text(t.bilimusic.recentClear),
          ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A narrow page keeps no head of its own: the shell's bar names the
        // view and the tabs row under it names it again, so a head line said
        // it a third time.
        if (_view != BiliMusicView.search && _view != BiliMusicView.downloads && _view != BiliMusicView.local)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s4),
            child: ModulePageHead(
              title: switch (_view) {
                BiliMusicView.search => t.bilimusic.title,
                BiliMusicView.charts => t.bilimusic.navCharts,
                BiliMusicView.radio => t.bilimusic.navRadio,
                BiliMusicView.songlists => t.bilimusic.navSonglists,
                BiliMusicView.recent => t.bilimusic.navRecent,
                BiliMusicView.downloads => t.bilimusic.downloadsTitle,
                BiliMusicView.local => t.bilimusic.navLocal,
              },
              description: t.bilimusic.description,
              actions: actions,
            ),
          ),
        if (narrow)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
            child: PageHeadActionsScope(
              owner: _navigationItem,
              actions: actions,
              child: DsTabs<BiliMusicView>(
                value: _view,
                onChanged: (view) {
                  setState(() => _view = view);
                  _syncNavigation();
                },
                semanticLabel: t.bilimusic.title,
                tabs: [
                  DsTab(value: BiliMusicView.search, label: Text(t.bilimusic.navSearch)),
                  DsTab(value: BiliMusicView.charts, label: Text(t.bilimusic.navCharts)),
                  DsTab(value: BiliMusicView.radio, label: Text(t.bilimusic.navRadio)),
                  DsTab(value: BiliMusicView.songlists, label: Text(t.bilimusic.navSonglists)),
                  DsTab(value: BiliMusicView.recent, label: Text(t.bilimusic.navRecent)),
                  DsTab(value: BiliMusicView.downloads, label: Text(t.bilimusic.navDownloads)),
                  DsTab(value: BiliMusicView.local, label: Text(t.bilimusic.navLocal)),
                ],
              ),
            ),
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: PlMotion.of(context).crossfade,
            switchInCurve: PlMotion.of(context).fadeCurve,
            switchOutCurve: PlMotion.of(context).fadeOutCurve,
            child: KeyedSubtree(
              // PageStorageKey is a ValueKey, so the switcher animates on
              // the same identities — and each view's kept scroll offset
              // finds its bucket again instead of every tab reopening at
              // the top (hongguo_page's switcher carries the same note).
              key: PageStorageKey(_view),
              child: switch (_view) {
                BiliMusicView.search => const BiliMusicDiscoverView(),
                BiliMusicView.charts => const BiliMusicChartsView(),
                BiliMusicView.radio => const BiliMusicRadioView(),
                BiliMusicView.songlists => const BiliMusicSonglistsView(),
                BiliMusicView.recent => _recentPane(t, inset),
                BiliMusicView.downloads => const BiliMusicDownloadsView(),
                // The music station's own local page over this window's
                // player. The shell already mounts the module's own bar under
                // every page, so the music bar joins only while a device
                // track is on air — two idle bars would just be seam lines.
                // And one transport a screen: while the B站 bar holds a song
                // of its own, the inner bar stands down, or the local tab
                // stacked two live bars — two seek lines, two play states.
                BiliMusicView.local => Consumer(
                  builder: (context, ref, _) {
                    final onAir = ref.watch(musicPlayerProvider.select((state) => state.track != null));
                    final biliIdle = ref.watch(biliMusicPlaybackProvider.select((state) => state.song == null));
                    return Column(
                      children: [
                        const Expanded(child: MusicLocalView()),
                        if (onAir && biliIdle) const MusicNowPlayingBar(),
                      ],
                    );
                  },
                ),
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _recentPane(Translations t, double inset) {
    final library = ref.watch(biliMusicLibraryProvider);
    // The song on air and the queue's shape are all this pane reads: a
    // transport tick rewrites neither, so the record selector keeps the
    // whole list still while a song plays (the playlist page's same rule).
    final (:playingKey, :playQueue) = ref.watch(
      biliMusicPlaybackProvider.select((state) => (playingKey: state.song?.key, playQueue: state.queue)),
    );
    final downloads = ref.watch(biliMusicDownloadsProvider);
    final doneKeys = {
      for (final task in downloads)
        if (task.phase == BiliDownloadPhase.done) task.song.key,
    };
    final colors = DsTheme.colorsOf(context);
    final records = library.records;
    if (records.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.history),
          title: Text(t.bilimusic.recentEmpty),
          description: Text(t.bilimusic.recentEmptyDescription),
        ),
      );
    }
    final queue = [for (final record in records) record.song];
    // The table reads as one grammar with the playlist page: below the same
    // 560 mark the four verbs fold behind one overflow button, so a phone's
    // title keeps its room.
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        return ListView.builder(
          // The view buckets hold the recent pane's place across view swaps
          // — the list body rides its own key inside them.
          key: const PageStorageKey('bili-recent'),
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
          itemCount: records.length + 2,
          itemBuilder: (context, i) {
            // The resume strip leads: the song the listener last played, how
            // far they got, and one tap to continue — the page's hero moment
            // above its table.
            if (i == 0) return _resumeCard(t, records.first, queue);
            if (i == 1) {
              return Padding(
                padding: const EdgeInsets.only(top: DsSpace.s4, bottom: DsSpace.s4),
                child: BiliSongTableHeader(trailingWidth: compact ? 36 : 140),
              );
            }
            final index = i - 2;
            final record = records[index];
            final song = record.song;
            final isFav = library.isFavorite(song);
            final isOffline = doneKeys.contains(song.key);
            void playRow() {
              unawaited(
                ref
                    .read(biliMusicPlaybackProvider.notifier)
                    .playResumed(song, positionMs: record.positionMs, queue: queue, index: index),
              );
              unawaited(context.push(RouteNames.biliMusicPlayer));
            }

            final trailing = compact
                ? [
                    DsMenuAnchor(
                      semanticLabel: t.common.more,
                      align: DsAlign.end,
                      items: [
                        DsMenuItem(
                          leading: const DsIcon(DsIcons.listStart),
                          label: Text(t.bilimusic.playNext),
                          onPressed: () {
                            // playNext no-ops on a song the queue already
                            // holds; a toast then would claim an insert that
                            // never happened (the queue row's playNextFrom
                            // Queue runs the same gate over its toast).
                            if (playQueue.any((entry) => entry.key == song.key)) return;
                            unawaited(ref.read(biliMusicPlaybackProvider.notifier).playNext([song]));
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
                          leading: const DsIcon(DsIcons.listPlus),
                          label: Text(t.bilimusic.addToPlaylist),
                          onPressed: () => unawaited(biliShowAddToPlaylistDialog(context, ref, [song])),
                        ),
                        DsMenuItem(
                          leading: const DsIcon(DsIcons.download),
                          label: Text(t.bilimusic.download),
                          onPressed: () => biliDownloadSongsWithToast(context, ref, [song]),
                        ),
                      ],
                      builder: (context, menu, _) => DsTooltip(
                        message: t.common.more,
                        excludeFromSemantics: true,
                        child: DsButton.icon(
                          variant: DsButtonVariant.ghost,
                          size: DsSize.sm,
                          semanticLabel: t.common.more,
                          onPressed: menu.toggle,
                          icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
                        ),
                      ),
                    ),
                  ]
                : [
                    DsTooltip(
                      message: t.bilimusic.playNext,
                      excludeFromSemantics: true,
                      child: DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        semanticLabel: t.bilimusic.playNext,
                        icon: const DsIcon(DsIcons.listStart, size: 15),
                        onPressed: () {
                          // Same gate as the menu's verb: a song the queue
                          // holds is a no-op, and the toast must not claim
                          // otherwise.
                          if (playQueue.any((entry) => entry.key == song.key)) return;
                          unawaited(ref.read(biliMusicPlaybackProvider.notifier).playNext([song]));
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
                      message: t.bilimusic.addToPlaylist,
                      excludeFromSemantics: true,
                      child: DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        semanticLabel: t.bilimusic.addToPlaylist,
                        icon: const DsIcon(DsIcons.listPlus, size: 15),
                        onPressed: () => unawaited(biliShowAddToPlaylistDialog(context, ref, [song])),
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
                  ];
            return BiliSongRow(
              song: song,
              playing: playingKey == song.key,
              offline: isOffline,
              leadingIndex: index + 1,
              resumePositionMs: record.positionMs,
              onPlay: playRow,
              trailing: trailing,
            );
          },
        );
      },
    );
  }

  /// The page's hero: the last song played, the position it stopped at, and
  /// the continue verb. The shared now-card keeps it in the same voice the
  /// queue panel's playing header uses.
  Widget _resumeCard(Translations t, BiliRecord record, List<BiliSong> queue) {
    final song = record.song;
    final colors = DsTheme.colorsOf(context);
    final hasResume = record.positionMs > 3000;
    final durationMs = song.durationMs;
    final cover = song.cover.trim().isEmpty
        ? null
        : DsImage(
            image: cachedImage(song.cover, policy: ImageCachePolicies.videoCover),
            width: 48,
            height: 48,
            semanticLabel: song.title,
            fallback: ColoredBox(color: colors.control),
          );
    void play() {
      unawaited(
        ref
            .read(biliMusicPlaybackProvider.notifier)
            .playResumed(song, positionMs: record.positionMs, queue: queue, index: 0),
      );
      unawaited(context.push(RouteNames.biliMusicPlayer));
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpace.s12),
      child: MusicNowCard(
        title: song.displayTitle,
        subtitle: hasResume
            ? t.bilimusic.resumeFrom(time: biliFormatClock(record.positionMs))
            : (song.up.isEmpty ? 'Bilibili' : song.up),
        cover: cover,
        // A re-read can hand back a shorter length than the record saved;
        // the stripe stays inside the card either way.
        progress: hasResume && durationMs > 0 ? (record.positionMs / durationMs).clamp(0.0, 1.0) : null,
        onTap: play,
        // The card speaks the song it continues, not the settings entry it
        // borrows its row from.
        semanticLabel: hasResume
            ? '${song.displayTitle} · ${t.bilimusic.resumeFrom(time: biliFormatClock(record.positionMs))}'
            : song.displayTitle,
      ),
    );
  }
}
