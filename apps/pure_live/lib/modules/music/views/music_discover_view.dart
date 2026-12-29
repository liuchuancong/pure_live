import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:custom_refresh_indicator/custom_refresh_indicator.dart' show CustomRefreshIndicator;
import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/browse/browse/music_browse.dart'
    show MusicAlbum, MusicRelatedArtist, musicNewAlbumsProvider;
import 'package:pure_live/modules/music/browse/radio/music_radio.dart'
    show musicDailyMixProvider, musicDiscoverArtistsProvider, musicRadioQueueProvider;
import 'package:pure_live/modules/music/browse/search/music_search.dart'
    show musicCatalogItemsProvider, musicCatalogsProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicRecentProvider;
import 'package:pure_live/modules/music/library/online_playlists/music_online_playlists.dart'
    show musicOnlineHotTagsProvider, musicOnlinePlaylistsProvider, musicPlaylistTagGroupsProvider;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart'
    show musicPlayerProvider, musicQueueStoreProvider;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart' show MusicPlaylistInfo;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceProvider;
import 'package:pure_live/modules/music/views/music_chart_card.dart' show MusicChartWall;
import 'package:pure_live/modules/music/views/music_discover_banner.dart'
    show MusicDiscoverBannerFeed, watchMusicHomePlaylists;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicPlaylistCard, musicPlaylistInfoHeight;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show MusicAlbumCard, MusicToolAction;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show MusicArtwork;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart' show AdaptiveLayoutScope;
import 'package:pure_live/shared/shared.dart'
    show MusicSectionHead, PlMotion, avatarInitials, cachedImage, kMusicCoverCardHoverScale;
import 'package:pure_live/shared/widgets/pull_to_refresh.dart' show buildDsRefreshIndicator;

/// How wide a cover is on the landing page's rails and walls — a record at
/// shelf size, never a thumbnail — and the most a row holds before the covers
/// grow past it.
const double kMusicShelfCoverWidth = 176;
const int kMusicShelfMaxColumns = 8;

/// How many covers a shelf row keeps by the width it has: never fewer than
/// two beside each other, never more than [kMusicShelfMaxColumns].
int _shelfColumns(double width) =>
    math.min(kMusicShelfMaxColumns, math.max(2, (width / kMusicShelfCoverWidth).floor()));

/// The gap between the covers of a rail or a wall.
const double _kShelfGap = DsSpace.s16;

/// The width at which the opening line and the resume pill stand beside each
/// other; under it the pill drops under the greeting.
const double _kOpeningRowWidth = 640;

/// The music landing page: the day's own opening — a carousel of the source's
/// newest records and recommended lists, and the doors into the day's mix,
/// the radio, the charts, the new records and the plaza — then the shelves
/// under it: the recommended playlists as a wall of covers, the day's mix,
/// the charts, the new records, the new songs, the artists and the recent
/// listens.
final class MusicDiscoverView extends ConsumerStatefulWidget {
  const MusicDiscoverView({
    required this.onNavigate,
    required this.onOpenPlaylist,
    required this.onOpenRecent,
    required this.onOpenChart,
    super.key,
  });

  final ValueChanged<MusicView> onNavigate;
  final ValueChanged<MusicPlaylistInfo> onOpenPlaylist;

  /// Opens the viewer's own recent-plays page — the recent shelf's door.
  final VoidCallback onOpenRecent;

  /// Opens a board's own page — the chart card's door.
  final ValueChanged<audio.MusicCatalog> onOpenChart;

  @override
  ConsumerState<MusicDiscoverView> createState() => _MusicDiscoverViewState();
}

final class _MusicDiscoverViewState extends ConsumerState<MusicDiscoverView> {
  /// Where the day's mix and the new records sit on the page: their quick
  /// entries above scroll the page to them.
  final GlobalKey _dailyKey = GlobalKey(debugLabel: 'music-discover-daily');
  final GlobalKey _newAlbumsKey = GlobalKey(debugLabel: 'music-discover-new-albums');

  /// Scrolls the page to the shelf [anchor] names — a quick entry's way down.
  void _reveal(GlobalKey anchor) {
    final target = anchor.currentContext;
    if (target == null) return;
    final motion = PlMotion.of(context);
    Scrollable.ensureVisible(
      target,
      alignment: 0.04,
      duration: motion.reduced ? Duration.zero : motion.move,
      curve: motion.moveCurve,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final recent = ref.watch(musicRecentProvider);
    // A pull lands the page again: every shelf re-asks its own platform,
    // each answering into the shape it already has — the shelves keep their
    // content while the fetch is in flight, so the page never blanks.
    return CustomRefreshIndicator(
      onRefresh: () async {
        ref
          ..invalidate(musicCatalogsProvider)
          ..invalidate(musicOnlinePlaylistsProvider)
          ..invalidate(musicPlaylistTagGroupsProvider)
          ..invalidate(musicDailyMixProvider)
          ..invalidate(musicDiscoverArtistsProvider)
          ..invalidate(musicRadioQueueProvider)
          ..invalidate(musicNewAlbumsProvider);
      },
      builder: buildDsRefreshIndicator,
      child: CustomScrollView(
        key: const PageStorageKey('music-discovery'),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s20, inset, DsSpace.s24),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const greeting = _DiscoverGreeting();
                      const resume = _DiscoverResume();
                      // The pill stands at the greeting's end where the line
                      // has the room, and drops under it on a phone.
                      return constraints.maxWidth >= _kOpeningRowWidth
                          ? const Row(
                              children: [
                                Expanded(child: greeting),
                                resume,
                              ],
                            )
                          : const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: DsSpace.s12,
                              children: [greeting, resume],
                            );
                    },
                  ),
                  const SizedBox(height: DsSpace.s16),
                  MusicDiscoverBannerFeed(onOpenPlaylist: widget.onOpenPlaylist),
                  const SizedBox(height: DsSpace.s20),
                  _DiscoverQuickEntries(
                    onDaily: () => _reveal(_dailyKey),
                    onNewAlbums: () => _reveal(_newAlbumsKey),
                    onToplists: () => widget.onNavigate(MusicView.toplists),
                    onPlaza: () => widget.onNavigate(MusicView.songlists),
                  ),
                  const SizedBox(height: DsSpace.s32),
                  MusicSectionHead(
                    title: t.music.discoverPlaylists,
                    hint: t.music.discoverPlaylistsSubtitle,
                    trailing: [
                      MusicToolAction(
                        label: t.common.more,
                        icon: DsIcons.chevronRight,
                        available: true,
                        onPressed: () => widget.onNavigate(MusicView.songlists),
                      ),
                    ],
                  ),
                  const SizedBox(height: DsSpace.s16),
                  _DiscoverPlaylists(onOpen: widget.onOpenPlaylist),
                  const SizedBox(height: DsSpace.s32),
                  _DiscoverDaily(shelfKey: _dailyKey),
                  const SizedBox(height: DsSpace.s32),
                  MusicSectionHead(
                    title: t.music.discoverCharts,
                    hint: t.music.discoverChartsSubtitle,
                    trailing: [
                      MusicToolAction(
                        label: t.common.more,
                        icon: DsIcons.chevronRight,
                        available: true,
                        onPressed: () => widget.onNavigate(MusicView.toplists),
                      ),
                    ],
                  ),
                  const SizedBox(height: DsSpace.s16),
                  _DiscoverCharts(onOpen: widget.onOpenChart),
                  _DiscoverNewAlbums(shelfKey: _newAlbumsKey),
                  const _DiscoverNew(),
                  if (recent.isNotEmpty) ...[
                    const _DiscoverArtists(),
                    const SizedBox(height: DsSpace.s32),
                    MusicSectionHead(
                      title: t.music.discoverContinue,
                      hint: t.music.discoverContinueSubtitle,
                      trailing: [
                        MusicToolAction(
                          label: t.common.more,
                          icon: DsIcons.chevronRight,
                          available: true,
                          onPressed: widget.onOpenRecent,
                        ),
                      ],
                    ),
                    const SizedBox(height: DsSpace.s16),
                    _DiscoverRecent(songs: recent.take(6).toList()),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The lane a page shelf leaves under its cards for the desktop's scrollbar
/// thumb: it rides the scroll view's bottom edge, and a shelf whose captions
/// end on that edge has the thumb drawn across the words whenever the rail
/// scrolls.
const EdgeInsets kDiscoverShelfThumbLane = EdgeInsets.only(bottom: DsSpace.s12);

/// Fixed-height cover skeleton that fills its box without overflowing it.
Widget _wallSkeleton(double height) {
  return SizedBox(
    height: height,
    child: Row(
      spacing: DsSpace.s16,
      children: [
        for (var i = 0; i < 4; i++)
          const Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: DsSpace.s16),
              child: DsSkeleton.block(width: double.infinity, height: double.infinity),
            ),
          ),
      ],
    ),
  );
}

/// A song rail's loading face: the shelf's name over a band of skeleton rows
/// as tall as the tiles will be, so the page does not jump when they land.
Widget _railPlaceholder(BuildContext context, {required String title, required String hint, required double tile}) {
  final infoH = musicPlaylistInfoHeight(context);
  return Column(
    key: const ValueKey('rail-loading'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MusicSectionHead(title: title, hint: hint),
      const SizedBox(height: DsSpace.s12),
      LayoutBuilder(
        builder: (context, constraints) {
          final columns = _shelfColumns(constraints.maxWidth);
          return SizedBox(
            height: tile + infoH,
            child: Row(
              spacing: _kShelfGap,
              children: [
                for (var i = 0; i < columns; i++)
                  const Expanded(child: DsSkeleton.block(width: double.infinity, height: double.infinity)),
              ],
            ),
          );
        },
      ),
    ],
  );
}

/// The day's own opening line — the greeting the reference home answers
/// with, the shelves following under it. No search field: the head's is the
/// module's, and this page is the day's recommendations.
final class _DiscoverGreeting extends StatelessWidget {
  const _DiscoverGreeting();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final hour = DateTime.now().hour;
    final greeting = hour < 5 || hour >= 23
        ? t.music.greetingNight
        : hour < 12
        ? t.music.greetingMorning
        : hour < 18
        ? t.music.greetingAfternoon
        : t.music.greetingEvening;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s4,
      children: [
        Text(
          greeting,
          style: theme.typography.title.copyWith(color: colors.text, fontWeight: FontWeight.w700),
        ),
        Text(t.music.discoverToday, style: theme.typography.body.copyWith(color: colors.textMuted)),
      ],
    );
  }
}

/// The stored queue's way back: when the engine has no song on air but a
/// queue still sits in its store, the opening line carries the continuation
/// as one accent pill — the reference home's 继续播放. A running player takes
/// the pill away: the dock below the page already answers that case.
final class _DiscoverResume extends ConsumerWidget {
  const _DiscoverResume();

  /// The pill's own measure: tall enough for its line, and never so wide it
  /// crowds the greeting off the opening line.
  static const double _pillHeight = 36;
  static const double _pillMaxWidth = 280;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final motion = DsTheme.of(context).motion;
    // Only the song's identity is read, not every position tick: the page
    // must not rebuild each second to keep the pill standing.
    final onAir = ref.watch(musicPlayerProvider.select((state) => state.track));
    if (onAir != null) return const SizedBox.shrink();
    final snapshot = ref.watch(musicQueueStoreProvider).read();
    if (snapshot == null || snapshot.tracks.isEmpty) return const SizedBox.shrink();
    final current = snapshot.tracks[snapshot.index];
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _pillMaxWidth),
        child: DsTooltip(
          excludeFromSemantics: true,
          message: t.music.discoverResumeHint,
          child: DsPressable(
            onPressed: () =>
                unawaited(ref.read(musicPlayerProvider.notifier).playAll(snapshot.tracks, index: snapshot.index)),
            semanticLabel: t.music.discoverResume,
            builder: (context, states, _) {
              // Focus lights the pill as well: the module's hovered||focused
              // rule, so a keyboard walk sees the same door a pointer does.
              final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
              return AnimatedContainer(
                duration: motion.toneDuration,
                curve: motion.toneCurve,
                height: _pillHeight,
                padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
                decoration: BoxDecoration(
                  color: lit ? colors.accent : colors.accentTint,
                  borderRadius: BorderRadius.circular(DsRadii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s8,
                  children: [
                    DsIcon(DsIcons.play, size: 16, color: lit ? colors.onAccent : colors.accentText),
                    Flexible(
                      child: Text(
                        '${t.music.discoverResume} · ${current.title}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.labelStrong.copyWith(color: lit ? colors.onAccent : colors.accentText),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The landing page's doors: the day's mix, the radio, the charts, the new
/// records and the plaza, each a tinted disc with its name under it — the
/// reference home's row of round entries. A door opens only on what the
/// source has: a platform without new records, or with a library too small
/// to deal the radio from, keeps that door off the row.
final class _DiscoverQuickEntries extends ConsumerWidget {
  const _DiscoverQuickEntries({
    required this.onDaily,
    required this.onNewAlbums,
    required this.onToplists,
    required this.onPlaza,
  });

  final VoidCallback onDaily;
  final VoidCallback onNewAlbums;
  final VoidCallback onToplists;
  final VoidCallback onPlaza;

  /// The disc's side, and the glyph inside it.
  static const double _discSide = 46;
  static const double _discGlyph = 22;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final motion = DsTheme.of(context).motion;
    final hasAlbums = ref.watch(musicNewAlbumsProvider.select((answer) => answer.value?.isNotEmpty ?? false));
    final radioReady = ref.watch(musicRadioQueueProvider.select((answer) => answer.value?.isNotEmpty ?? false));
    final entries = [
      (icon: DsIcons.sparkles, label: t.music.quickDaily, onPressed: onDaily),
      if (radioReady)
        (
          icon: DsIcons.radio,
          label: t.music.quickRadio,
          onPressed: () =>
              unawaited(ref.read(musicPlayerProvider.notifier).playAll(ref.read(musicRadioQueueProvider).requireValue)),
        ),
      (icon: DsIcons.trophy, label: t.music.quickToplists, onPressed: onToplists),
      if (hasAlbums) (icon: DsIcons.discAlbum, label: t.music.quickNewAlbums, onPressed: onNewAlbums),
      (icon: DsIcons.listMusic, label: t.music.quickPlaza, onPressed: onPlaza),
    ];
    return Row(
      children: [
        for (final entry in entries)
          Expanded(
            child: DsPressable(
              onPressed: entry.onPressed,
              semanticLabel: entry.label,
              builder: (context, states, _) {
                // Focus lights the disc as well: the module's hovered||focused
                // rule, so a keyboard walk sees the same door a pointer does.
                final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: DsSpace.s8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s8,
                    children: [
                      AnimatedContainer(
                        duration: motion.toneDuration,
                        curve: motion.toneCurve,
                        width: _discSide,
                        height: _discSide,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: lit ? colors.accent : colors.accentTint,
                        ),
                        child: Center(
                          child: DsIcon(entry.icon, size: _discGlyph, color: lit ? colors.onAccent : colors.accentText),
                        ),
                      ),
                      Text(
                        entry.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: theme.typography.caption.copyWith(color: lit ? colors.text : colors.textMuted),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

final class _ShelfFailure extends StatelessWidget {
  const _ShelfFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return DsCard(
      style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
      child: Row(
        spacing: DsSpace.s12,
        children: [
          const DsIcon(DsIcons.cloudOff, size: 18),
          Expanded(child: Text(t.common.refreshFailed)),
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            onPressed: onRetry,
            child: Text(t.common.retry),
          ),
        ],
      ),
    );
  }
}

/// A muted one-line note where a shelf would have stood — the house empty
/// face: a glyph, the sentence, no button row pretending to be an error.
final class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.icon, required this.message});

  final DsIconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsCard(
      style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
      child: Row(
        spacing: DsSpace.s12,
        children: [
          DsIcon(icon, size: 18, color: colors.textMuted),
          Expanded(
            child: Text(message, style: theme.typography.body.copyWith(color: colors.textMuted)),
          ),
        ],
      ),
    );
  }
}

/// The recommended playlists as a wall: as many covers as the width holds,
/// in two rows, each opening its list. A horizontal rail showed a few of
/// them at thumbnail size; the wall shows the records.
final class _DiscoverPlaylists extends ConsumerWidget {
  const _DiscoverPlaylists({required this.onOpen});

  final ValueChanged<MusicPlaylistInfo> onOpen;

  /// How many rows of covers the wall keeps.
  static const int _rows = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final answer = watchMusicHomePlaylists(ref);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = _shelfColumns(width);
        final cardWidth = (width - _kShelfGap * (columns - 1)) / columns;
        // The placeholder keeps the wall's own measure — a cover plus its
        // info block per row, the info block grown with the system text — so
        // the page does not jump when the covers land.
        final placeholderHeight = _rows * (cardWidth + musicPlaylistInfoHeight(context)) + DsSpace.s20;
        return answer.when(
          loading: () => _wallSkeleton(placeholderHeight),
          // Both feeds are asked again: the wall shows whichever of the two
          // the source answers, and a retry that re-asks one leaves the
          // other's stale page standing.
          error: (error, _) => _ShelfFailure(
            onRetry: () => ref
              ..invalidate(musicOnlinePlaylistsProvider((tag: '', order: 'recommend', page: 1)))
              ..invalidate(musicOnlineHotTagsProvider),
          ),
          data: (page) {
            if (page.items.isEmpty) {
              // A section with nothing in it still says what it would hold.
              return _EmptyNote(icon: DsIcons.listMusic, message: context.t.music.discoverPlaylistsEmpty);
            }
            return Wrap(
              spacing: _kShelfGap,
              runSpacing: DsSpace.s20,
              children: [
                for (final info in page.items.take(columns * _rows))
                  SizedBox(
                    width: cardWidth,
                    child: MusicPlaylistCard.online(info: info, onOpen: () => onOpen(info)),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

/// One song tile: the square artwork with the title and artist under it — a
/// flat tile, not a card, the way the reference's shelves read. The wash and
/// the play disc answer to hover and to focus alike.
final class _SongTile extends StatelessWidget {
  const _SongTile({required this.track, required this.icon, required this.onPlay});

  final audio.MusicTrack track;

  /// The glyph standing in when the song has no artwork.
  final DsIconData icon;
  final VoidCallback onPlay;

  /// The play disc the hover sets over the artwork.
  static const double _playDisc = 44;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final motion = DsTheme.of(context).motion;
    return DsPressable(
      onPressed: onPlay,
      semanticLabel: track.title,
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsSpace.s8,
          children: [
            // The record zooms under the pointer inside the clipped square,
            // and the wash and the disc lie over it; DsImage keeps the square
            // by its own ratio.
            ClipRRect(
              borderRadius: BorderRadius.circular(theme.radii.card),
              child: Stack(
                children: [
                  AnimatedScale(
                    scale: lit ? kMusicCoverCardHoverScale : 1,
                    duration: motion.moveDuration,
                    curve: motion.moveCurve,
                    child: DsImage(
                      image: track.coverUri == null
                          ? null
                          : cachedImage(track.coverUri.toString(), policy: ImageCachePolicies.albumCover),
                      aspectRatio: 1,
                      semanticLabel: track.title,
                      fallback: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: AlignmentDirectional.topStart,
                            end: AlignmentDirectional.bottomEnd,
                            colors: [colors.accentTint, colors.control],
                          ),
                        ),
                        child: Center(child: DsIcon(icon, size: 28, color: colors.accentText)),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: AnimatedOpacity(
                      duration: motion.toneDuration,
                      curve: motion.toneCurve,
                      opacity: lit ? 1 : 0,
                      child: ColoredBox(color: colors.overlay.withValues(alpha: 0.28)),
                    ),
                  ),
                  Positioned.fill(
                    child: Center(
                      child: AnimatedOpacity(
                        duration: motion.toneDuration,
                        curve: motion.toneCurve,
                        opacity: lit ? 1 : 0,
                        child: AnimatedScale(
                          scale: lit ? 1 : 0.6,
                          duration: motion.moveDuration,
                          curve: motion.moveCurve,
                          child: Container(
                            width: _playDisc,
                            height: _playDisc,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colors.accent,
                              boxShadow: [
                                BoxShadow(
                                  color: colors.accent.withValues(alpha: 0.35),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Center(child: DsIcon(DsIcons.play, size: 20, color: colors.onAccent)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.body.copyWith(color: colors.text, fontWeight: FontWeight.w500),
            ),
            Text(
              track.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            ),
          ],
        );
      },
    );
  }
}

/// The 每日推荐 mix: one rail of the day's hand, as many sleeves as the width
/// holds, the artwork leading as the reference's tiles do. A listener
/// without a library yet gets the honest note instead of an empty rail.
final class _DiscoverDaily extends ConsumerWidget {
  const _DiscoverDaily({required this.shelfKey});

  /// Where the shelf sits on the page — the quick entry's anchor.
  final GlobalKey shelfKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final mix = ref.watch(musicDailyMixProvider);
    return KeyedSubtree(
      key: shelfKey,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = _shelfColumns(constraints.maxWidth);
          final tile = (constraints.maxWidth - _kShelfGap * (columns - 1)) / columns;
          return mix.when(
            loading: () => _railPlaceholder(
              context,
              title: t.music.discoverDaily,
              hint: t.music.discoverDailySubtitle,
              tile: tile,
            ),
            error: (error, _) => _ShelfFailure(onRetry: () => ref.invalidate(musicDailyMixProvider)),
            data: (tracks) {
              if (tracks.isEmpty) return _EmptyNote(icon: DsIcons.sparkles, message: t.music.discoverDailyEmpty);
              final player = ref.read(musicPlayerProvider.notifier);
              return Column(
                key: const ValueKey('daily'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MusicSectionHead(
                    title: t.music.discoverDaily,
                    hint: t.music.discoverDailySubtitle,
                    trailing: [
                      MusicToolAction(
                        label: t.music.playAll,
                        icon: DsIcons.play,
                        available: true,
                        onPressed: () => unawaited(player.playAll(tracks)),
                      ),
                    ],
                  ),
                  const SizedBox(height: DsSpace.s12),
                  DsEdgeFadeScrollView(
                    padding: kDiscoverShelfThumbLane,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: _kShelfGap,
                      children: [
                        for (final (index, track) in tracks.indexed)
                          SizedBox(
                            width: tile,
                            child: _SongTile(
                              track: track,
                              icon: DsIcons.sparkles,
                              onPlay: () => unawaited(player.playAll(tracks, index: index)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// The charts as a wall of board cards — the reference home's chart cards,
/// the same card the charts page opens on — each opening its board's page.
final class _DiscoverCharts extends ConsumerWidget {
  const _DiscoverCharts({required this.onOpen});

  /// Opens a board's own page.
  final ValueChanged<audio.MusicCatalog> onOpen;

  /// How many of the source's boards the landing page previews.
  static const int _previews = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogs = ref.watch(musicCatalogsProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // The placeholder keeps the wall's own measure — one row of covers
        // with their names — so the page does not jump when the boards land.
        final placeholderHeight = MusicChartWall.rowHeightFor(context, width);
        return catalogs.when(
          loading: () => _wallSkeleton(placeholderHeight),
          error: (error, _) => _ShelfFailure(onRetry: () => ref.invalidate(musicCatalogsProvider)),
          data: (boards) {
            if (boards.isEmpty) {
              return _EmptyNote(icon: DsIcons.trophy, message: context.t.music.discoverChartsEmpty);
            }
            return MusicChartWall(boards: boards.take(_previews).toList(), onOpen: onOpen);
          },
        );
      },
    );
  }
}

/// The 新碟速递 shelf: the active source's newest albums, where the
/// platform has a new-releases endpoint — a rail of the shared album cards,
/// each opening its album page. A source without the endpoint keeps the
/// section off the page, the same honesty the 新歌 shelf answers with.
final class _DiscoverNewAlbums extends ConsumerWidget {
  const _DiscoverNewAlbums({required this.shelfKey});

  /// Where the shelf sits on the page — the quick entry's anchor.
  final GlobalKey shelfKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final albums = ref.watch(musicNewAlbumsProvider).value ?? const <MusicAlbum>[];
    if (albums.isEmpty) return const SizedBox.shrink();
    final sourceId = ref.watch(musicSourceProvider.select((source) => source.id));
    return KeyedSubtree(
      key: shelfKey,
      child: Padding(
        padding: const EdgeInsets.only(top: DsSpace.s32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MusicSectionHead(title: t.music.discoverNewAlbums, hint: t.music.discoverNewAlbumsSubtitle),
            const SizedBox(height: DsSpace.s12),
            DsEdgeFadeScrollView(
              padding: kDiscoverShelfThumbLane,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s16,
                children: [
                  for (final album in albums)
                    MusicAlbumCard(
                      album: album,
                      onPressed: () => unawaited(context.push(RouteNames.musicAlbumFor(sourceId, album.id))),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The 新歌速递 shelf: the active source's own newest-song board, shown the
/// way the reference shows its new songs — a rail of sleeves, each playing
/// the board from its own place. A source without a new-song board keeps the
/// section off the page — an empty board would read as the platform's fault,
/// and a scoped one (ACG新歌榜, 综艺新歌榜) would dress a niche list up as
/// the whole platform's new songs, so the plain names rank first and a
/// platform that only carries scoped boards hides with the platforms that
/// carry none.
final class _DiscoverNew extends ConsumerWidget {
  const _DiscoverNew();

  /// The board names the module reads as 新歌: the Chinese board names the
  /// adapters carry, and the English ones beside them.
  static final RegExp _newBoard = RegExp('新歌|新曲|new', caseSensitive: false);

  /// The genre-scoped names: they carry 新歌 but answer for a corner of the
  /// platform, not for it.
  static final RegExp _scopedNewBoard = RegExp('^(?:ACG|综艺|古风|网红|影视|欧美|华语|日韩|电音|抖音|说唱|民谣)[「· -]?');

  /// How well [board] speaks for the whole platform's new songs: the plain
  /// 新歌榜 first, any unscoped match next, a scoped one last.
  static int _rank(audio.MusicCatalog board) {
    if (board.name == '新歌榜' || board.name.toLowerCase() == 'new') return 0;
    return _scopedNewBoard.hasMatch(board.name) ? 2 : 1;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogs = ref.watch(musicCatalogsProvider);
    return catalogs.when(
      loading: () => const SizedBox.shrink(),
      error: (error, _) => const SizedBox.shrink(),
      data: (boards) {
        final candidates = boards.where((board) => _newBoard.hasMatch(board.name)).toList()
          ..sort((a, b) => _rank(a).compareTo(_rank(b)));
        final board = candidates.firstOrNull;
        if (board == null) return const SizedBox.shrink();
        return _NewSongsBoard(board: board);
      },
    );
  }
}

/// The new-song board's own shelf: the section's name while the board
/// loads, then its songs as a rail of sleeves. A board that comes back empty
/// takes the whole section with it — a name over nothing reads as a fault.
final class _NewSongsBoard extends ConsumerWidget {
  const _NewSongsBoard({required this.board});

  final audio.MusicCatalog board;

  /// How many of the board's songs the rail keeps.
  static const int _songs = 12;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final answer = ref.watch(musicCatalogItemsProvider(board));
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = _shelfColumns(constraints.maxWidth);
        final tile = (constraints.maxWidth - _kShelfGap * (columns - 1)) / columns;
        return answer.when(
          loading: () => Padding(
            padding: const EdgeInsets.only(top: DsSpace.s32),
            child: _railPlaceholder(context, title: t.music.discoverNew, hint: t.music.discoverNewSubtitle, tile: tile),
          ),
          error: (error, _) => const SizedBox.shrink(),
          data: (page) {
            final songs = page.items;
            if (songs.isEmpty) return const SizedBox.shrink();
            final player = ref.read(musicPlayerProvider.notifier);
            return Padding(
              padding: const EdgeInsets.only(top: DsSpace.s32),
              child: Column(
                key: const ValueKey('new-songs'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MusicSectionHead(title: t.music.discoverNew, hint: t.music.discoverNewSubtitle),
                  const SizedBox(height: DsSpace.s12),
                  DsEdgeFadeScrollView(
                    padding: kDiscoverShelfThumbLane,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: _kShelfGap,
                      children: [
                        for (final (index, track) in songs.take(_songs).indexed)
                          SizedBox(
                            width: tile,
                            child: _SongTile(
                              track: track,
                              icon: DsIcons.music,
                              onPlay: () => unawaited(player.playAll(songs, index: index)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// The 为你推荐艺人 rail: the voices close to the artists the listener has
/// been playing, one avatar tile each, leading to the artist's own page.
final class _DiscoverArtists extends ConsumerWidget {
  const _DiscoverArtists();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final artists = ref.watch(musicDiscoverArtistsProvider);
    return artists.when(
      loading: () => const SizedBox.shrink(),
      error: (error, _) => const SizedBox.shrink(),
      data: (found) {
        if (found.isEmpty) return const SizedBox.shrink();
        final sourceId = ref.watch(musicSourceProvider.select((source) => source.id));
        return Padding(
          padding: const EdgeInsets.only(top: DsSpace.s32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MusicSectionHead(title: t.music.discoverArtists, hint: t.music.discoverArtistsSubtitle),
              const SizedBox(height: DsSpace.s12),
              DsEdgeFadeScrollView(
                padding: kDiscoverShelfThumbLane,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s20,
                  children: [for (final artist in found) _ArtistTile(artist: artist, sourceId: sourceId)],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// One artist tile: the platform's photo in a round, the name under it — a
/// tap opens the artist's page on the same platform.
final class _ArtistTile extends StatelessWidget {
  const _ArtistTile({required this.artist, required this.sourceId});

  final MusicRelatedArtist artist;
  final String sourceId;

  /// The tile's own measure: a rail avatar larger than the rows', with the
  /// name its width beneath.
  static const double _avatarSide = 88;
  static const double _tileWidth = 108;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return SizedBox(
      width: _tileWidth,
      child: DsPressable(
        onPressed: () =>
            unawaited(context.push(RouteNames.musicArtistFor(sourceId, artist.name, artistId: artist.artistId))),
        semanticLabel: artist.name,
        builder: (context, states, _) {
          // Focus rings the avatar as well: the module's hovered||focused
          // rule, so a keyboard walk sees the same door a pointer does.
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return Column(
            spacing: DsSpace.s8,
            children: [
              DsAvatar(
                initials: avatarInitials(artist.name),
                image: artist.avatarUri == null
                    ? null
                    : cachedImage(artist.avatarUri.toString(), policy: ImageCachePolicies.albumCover),
                size: DsSize.lg,
                toneIndex: DsAvatar.toneFor(artist.name),
                style: DsAvatarStyle(diameter: _avatarSide, ringColor: lit ? colors.accent : null),
              ),
              Text(
                artist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.typography.caption.copyWith(color: lit ? colors.text : colors.textMuted),
              ),
            ],
          );
        },
      ),
    );
  }
}

final class _DiscoverRecent extends ConsumerWidget {
  const _DiscoverRecent({required this.songs});

  final List<audio.MusicTrack> songs;

  /// The width a recent listen needs for its sleeve, name and credit, and
  /// the most that stand beside each other.
  static const double _columnWidth = 320;
  static const int _maxColumns = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final int columns = math.min(_maxColumns, math.max(1, (constraints.maxWidth / _columnWidth).floor()));
        // The card's own padding comes off the width before the columns
        // share it.
        final inner = constraints.maxWidth - DsSpace.s24;
        final tile = (inner - DsSpace.s8 * (columns - 1)) / columns;
        return DecoratedBox(
          decoration: DsBoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(colors.border)],
          ),
          child: Padding(
            padding: const EdgeInsets.all(DsSpace.s12),
            child: Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s4,
              children: [
                for (final (index, track) in songs.indexed)
                  SizedBox(
                    width: tile,
                    child: _RecentRow(
                      track: track,
                      onPlay: () => unawaited(ref.read(musicPlayerProvider.notifier).playAll(songs, index: index)),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One recent listen: the sleeve, the name and its credit, playing the recent
/// list from its own place.
final class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.track, required this.onPlay});

  final audio.MusicTrack track;
  final VoidCallback onPlay;

  /// The row's designed height, and its sleeve.
  static const double _height = 60;
  static const double _artSide = 40;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsPressable(
      onPressed: onPlay,
      semanticLabel: track.title,
      builder: (context, states, _) {
        // Focus counts as hover here too: the tile is the recent list's only
        // door, and the module's rule keeps a keyboard walk visibly placed.
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          height: math.max(_height, AdaptiveLayoutScope.textScalerOf(context).scale(_height)),
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
          decoration: DsBoxDecoration(
            color: hovered ? colors.hover : null,
            borderRadius: BorderRadius.circular(theme.radii.control(8)),
          ),
          child: Row(
            spacing: DsSpace.s12,
            children: [
              MusicArtwork(track: track, side: _artSide),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: track.title,
                        style: theme.typography.body.copyWith(color: colors.text, fontWeight: FontWeight.w500),
                      ),
                      TextSpan(
                        text: '  ${track.artist}',
                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AnimatedOpacity(
                duration: PlMotion.of(context).quick,
                curve: PlMotion.of(context).fadeCurve,
                opacity: hovered ? 1 : 0,
                child: DsIcon(DsIcons.play, size: 14, color: colors.accentText),
              ),
            ],
          ),
        );
      },
    );
  }
}
