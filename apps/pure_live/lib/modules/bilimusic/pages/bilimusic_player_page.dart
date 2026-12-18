import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_lyric/flutter_lyric.dart' as fl;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_sites/live_sites.dart' show SiteIds;
import 'package:live_vod/live_vod.dart' show VodVideo;
import 'package:media_core/media_core.dart' show PresentationMode;
import 'package:pure_live/app/app.dart' show RouteNames;
import 'package:pure_live/app/background/glass/live_glass.dart' show kLiveGlassHeroFrostSigma;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/app/providers/window/presentation/presentation_providers.dart'
    show RoomPresentationController, roomPresentationProvider;
import 'package:pure_live/app/windows/chrome/window_chrome.dart'
    show WindowCaptionControls, WindowChromeState, WindowDragArea;
import 'package:pure_live/features/account/account.dart' show accountsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/eq/bilimusic_eq.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/settings/bilimusic_settings.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_queue_panel.dart' show biliOpenQueuePanel;
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart' show biliFormatClock;
import 'package:pure_live/modules/music/lyric/settings/music_lyric_settings.dart'
    show MusicLyricAlignment, musicLyricsSettingsProvider;
import 'package:pure_live/modules/music/playback/eq/config/music_eq_config.dart' show musicEqProvider;
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart' show kMusicRates;
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/lyric/pure_lyric_adapter.dart';
import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart' show PlayerBarButton;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/player/overlay/player_overlay.dart' show PlayerGlassPill;
import 'package:pure_live/shared/shared.dart' show LiveWindow, PlMotion, cachedImage, playerRateLabel;
import 'package:pure_live/shared/widgets/music_stage_artwork.dart';

enum _BiliStageTab { lyrics, related }

/// Immersive BiliMusic player stage: blurred ambient cover backdrop, breathing
/// vinyl/cover artwork, synced subtitle & LRCLIB lyrics with source badge,
/// inline related-tracks radio switcher, quality/EQ/sleep/download controls,
/// and a balanced glass transport console.
final class BiliMusicPlayerPage extends ConsumerStatefulWidget {
  const BiliMusicPlayerPage({super.key});

  @override
  ConsumerState<BiliMusicPlayerPage> createState() => _BiliMusicPlayerPageState();
}

final class _BiliMusicPlayerPageState extends ConsumerState<BiliMusicPlayerPage> {
  final fl.LyricController _lyricController = fl.LyricController();
  late final BiliMusicLibraryController _library;

  /// The window's presentation driver: the stage's fullscreen holds and
  /// releases through it, the music player page's same field.
  late final RoomPresentationController _presentation;
  List<BiliLyricLine>? _loadedLyrics;
  String? _lastSongKey;
  // The sleeve leads; the turntable is the artwork's second style, as on the
  // music module's player.
  bool _vinyl = false;
  _BiliStageTab _tab = _BiliStageTab.lyrics;

  String _relatedBvid = '';

  /// The newer song's ask that landed while a related read was still out —
  /// it re-fires itself when that read lands.
  String _relatedPending = '';
  List<VodVideo> _related = const [];
  bool _relatedLoading = false;

  /// Why the last related read failed, or null while it stands: an error
  /// swallowed here would pass for "nothing is related", and the tab would
  /// never offer a way back.
  String? _relatedError;

  /// Where a live drag on the stage's progress slider stands, as a share of
  /// the song; null when none is. The drag only moves the thumb and the
  /// clock — the seek commits once, on release, the way the music bar does
  /// (a seek per onChanged tick would restart the decoder under the finger).
  double? _drag;

  @override
  void initState() {
    super.initState();
    _library = ref.read(biliMusicLibraryProvider.notifier);
    // The window's presentation, taken while the page is alive: a leaving
    // page asks it to give the fullscreen back from `dispose`, the same
    // hold the music player page keeps.
    _presentation = ref.read(roomPresentationProvider.notifier);
  }

  @override
  void dispose() {
    // The cached presentation driver can leave fullscreen after this page's
    // provider scope has gone; reading ref here would touch a deactivated
    // element (the music player page's own note).
    unawaited(_presentation.exitBareFullscreen());
    _lyricController.dispose();
    super.dispose();
  }

  void _checkpoint(BiliMusicPlayback playback) {
    final song = playback.song;
    if (song != null && playback.position > Duration.zero) {
      _library.recordPlay(song, positionMs: playback.position.inMilliseconds);
    }
  }

  void _syncLyrics(List<BiliLyricLine> lines, Duration position) {
    if (!identical(lines, _loadedLyrics)) {
      _loadedLyrics = lines;
      if (lines.isEmpty) {
        _lyricController.clear();
      } else {
        _lyricController
          ..loadDocument(biliLyricsToFlutterDocument(lines))
          ..setPosition(position);
      }
      return;
    }
    if (lines.isNotEmpty) {
      _lyricController.setPosition(position);
    }
  }

  Future<void> _ensureRelated(String bvid, {bool force = false}) async {
    if (bvid.isEmpty || (!force && bvid == _relatedBvid) || (_relatedLoading && !force)) {
      // A read is already running for an older song: remember the newer ask
      // so it re-fires the moment that read lands, instead of the panel
      // waiting for the viewer to leave and reopen the tab.
      if (_relatedLoading && bvid.isNotEmpty && bvid != _relatedBvid) _relatedPending = bvid;
      return;
    }
    setState(() {
      _relatedBvid = bvid;
      _relatedLoading = true;
      _relatedError = null;
      _related = const [];
    });
    try {
      final list = await ref.read(vodClientProvider).related(bvid);
      if (!mounted) return;
      if (_relatedBvid != bvid) {
        // A song switch landed while this read ran: the answer is stale, so
        // the newer bvid asks again instead of waiting for the next tab
        // visit — the guard above kept the older answer off the new song.
        // The re-ask goes forced and drops the loading flag itself: this arm
        // returns before that flag's own reset below, and an unforced
        // re-entry would die on the flag it still sees and strand the tab
        // on its spinner forever.
        _relatedLoading = false;
        unawaited(_ensureRelated(_relatedBvid, force: true));
        return;
      }
      setState(() {
        _related = list;
        _relatedLoading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      if (_relatedBvid != bvid) {
        // The stale arm's same rule: drop the flag and re-ask forced, or the
        // re-entry dies on this arm's un-reset spinner.
        _relatedLoading = false;
        unawaited(_ensureRelated(_relatedBvid, force: true));
        return;
      }
      setState(() {
        _relatedError = '$error';
        _relatedLoading = false;
      });
    }
    // The ask that arrived while this read ran takes the wheel now.
    final pending = _relatedPending;
    _relatedPending = '';
    if (mounted && pending.isNotEmpty && pending != _relatedBvid) unawaited(_ensureRelated(pending));
  }

  Future<void> _playRelated(VodVideo video) async {
    final songs = await biliExpandVideoToSongs(ref.read(vodClientProvider), video);
    if (!mounted || songs.isEmpty) return;
    await ref.read(biliMusicPlaybackProvider.notifier).play(songs.first, queue: songs, index: 0, forceReload: true);
  }

  Future<void> _playNextRelated(VodVideo video) async {
    final songs = await biliExpandVideoToSongs(ref.read(vodClientProvider), video);
    if (!mounted || songs.isEmpty) return;
    // playNext no-ops when the queue already holds every expanded song; the
    // toast must not claim an insert that never happened (the playlist
    // page's playNext gate is the same rule).
    final playback = ref.read(biliMusicPlaybackProvider);
    final existingKeys = {for (final entry in playback.queue) entry.key};
    if (songs.every((song) => !existingKeys.add(song.key))) return;
    await ref.read(biliMusicPlaybackProvider.notifier).playNext(songs);
    if (mounted) showDsToast(context: context, title: context.t.bilimusic.queuedNext);
  }

  String _clock(Duration value) {
    final total = value.inSeconds;
    final hours = total ~/ 3600;
    final minutes = (total % 3600) ~/ 60;
    final seconds = total % 60;
    String two(int n) => n.toString().padLeft(2, '0');
    return hours > 0 ? '$hours:${two(minutes)}:${two(seconds)}' : '${two(minutes)}:${two(seconds)}';
  }

  /// The way out: the stage's fullscreen first, the page itself next. A
  /// cold deep link (or the tray's `show`) can make this page the router's
  /// only entry — popping then throws, so the way out walks into the app's
  /// home module instead (the music player page's own ladder).
  void _leave() {
    if (ref.read(roomPresentationProvider) != PresentationMode.normal) {
      unawaited(_presentation.exitBareFullscreen());
      return;
    }
    _checkpoint(ref.read(biliMusicPlaybackProvider));
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.popular);
    }
  }

  /// The stage's fullscreen: the window covers the screen and gives it back,
  /// the music player page's own bare fullscreen (an audio stage has no
  /// media handle to pin a presentation to).
  Future<void> _toggleFullscreen() => _presentation.toggleBareFullscreen();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final playback = ref.watch(biliMusicPlaybackProvider);
    final library = ref.watch(biliMusicLibraryProvider);
    final followMusic = ref.watch(biliMusicSettingsProvider.select((s) => s.followMusicEq));
    final eqEnabled = ref.watch((followMusic ? musicEqProvider : biliMusicEqProvider).select((e) => e.enabled));
    final song = playback.song;
    if (song?.key != _lastSongKey) {
      _lastSongKey = song?.key;
      _loadedLyrics = null;
      _lyricController.clear();
      if (_tab == _BiliStageTab.related && song != null && song.bvid != _relatedBvid) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_ensureRelated(song.bvid));
        });
      }
    }
    final colors = DsTheme.colorsOf(context);
    final cover = song != null && song.cover.trim().isNotEmpty
        ? cachedImage(song.cover, policy: ImageCachePolicies.videoCover)
        : null;

    // A system back (Android's gesture or button) pops this top-level route
    // without passing through `_leave`, so the mid-song progress it alone
    // records would be lost and the resume line would fall back to the
    // start position. The checkpoint here is the same write `_leave` makes.
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _checkpoint(ref.read(biliMusicPlaybackProvider));
      },
      child: CallbackShortcuts(
        bindings: <SingleActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.space): () =>
              unawaited(ref.read(biliMusicPlaybackProvider.notifier).toggle()),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () => unawaited(
            ref.read(biliMusicPlaybackProvider.notifier).seek(playback.position - const Duration(seconds: 5)),
          ),
          const SingleActivator(LogicalKeyboardKey.arrowRight): () => unawaited(
            ref.read(biliMusicPlaybackProvider.notifier).seek(playback.position + const Duration(seconds: 5)),
          ),
          // The stage's own verbs, the players' table: F and F11 both take
          // the window fullscreen (an audio stage has one bare fullscreen to
          // give), M speaks for the sound.
          const SingleActivator(LogicalKeyboardKey.keyF): () => unawaited(_toggleFullscreen()),
          const SingleActivator(LogicalKeyboardKey.f11): () => unawaited(_toggleFullscreen()),
          const SingleActivator(LogicalKeyboardKey.keyM): () =>
              unawaited(ref.read(biliMusicPlaybackProvider.notifier).setMuted(muted: !playback.muted)),
          const SingleActivator(LogicalKeyboardKey.escape): _leave,
        },
        child: Focus(
          autofocus: true,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: OnVideoColors.ground),
              Positioned.fill(
                child: AnimatedSwitcher(
                  // A scene-level fade: one stage handing its backdrop to
                  // the next, the expressive token's whole job.
                  duration: PlMotion.of(context).expressive,
                  switchInCurve: PlMotion.of(context).fadeCurve,
                  switchOutCurve: PlMotion.of(context).fadeOutCurve,
                  child: cover == null
                      ? const SizedBox.expand(key: ValueKey('bili-backdrop-none'))
                      : ClipRect(
                          key: ValueKey(song?.cover ?? ''),
                          child: RepaintBoundary(
                            child: ImageFiltered(
                              imageFilter: ImageFilter.blur(
                                sigmaX: kLiveGlassHeroFrostSigma * 1.25,
                                sigmaY: kLiveGlassHeroFrostSigma * 1.25,
                              ),
                              child: Transform.scale(
                                scale: 1.5,
                                // The cover is a signed CDN address (the
                                // downloads view's warning): a lapsed
                                // signature must sink into the stage's own
                                // ground colour, not Flutter's broken-image
                                // box magnified 1.5× across the backdrop.
                                child: Image(
                                  image: cover,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const ColoredBox(color: OnVideoColors.ground),
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: AlignmentDirectional.topCenter,
                      end: AlignmentDirectional.bottomCenter,
                      colors: [
                        OnVideoColors.ground.withValues(alpha: 0.68),
                        OnVideoColors.ground.withValues(alpha: 0.54),
                        OnVideoColors.ground.withValues(alpha: 0.88),
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _topBar(t, playback, library, song, eqEnabled: eqEnabled),
                    Expanded(
                      child: song == null
                          ? Center(
                              child: Text(
                                playback.error ?? t.bilimusic.nothingPlaying,
                                style: DsTheme.of(context).typography.body.copyWith(color: OnVideoColors.inkMuted),
                              ),
                            )
                          : LayoutBuilder(
                              builder: (context, constraints) {
                                final wide = constraints.maxWidth >= 760 && constraints.maxHeight >= 400;
                                final stagePanel = Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  spacing: DsSpace.s12,
                                  children: [
                                    _stageTabBar(t, song),
                                    Expanded(
                                      child: _tab == _BiliStageTab.lyrics
                                          ? _lyricSheet(t, playback, wide)
                                          : _relatedSheet(t),
                                    ),
                                  ],
                                );
                                final transport = _transport(t, playback, wide: wide);
                                final facts = _facts(t, playback, colors);
                                return Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 1120),
                                    child: Padding(
                                      padding: EdgeInsets.fromLTRB(
                                        wide ? DsSpace.s32 : DsSpace.s16,
                                        wide ? DsSpace.s12 : DsSpace.s8,
                                        wide ? DsSpace.s32 : DsSpace.s16,
                                        wide ? DsSpace.s24 : DsSpace.s12,
                                      ),
                                      child: wide
                                          ? Column(
                                              crossAxisAlignment: CrossAxisAlignment.stretch,
                                              spacing: DsSpace.s16,
                                              children: [
                                                Expanded(
                                                  child: LayoutBuilder(
                                                    builder: (context, row) {
                                                      // The artwork is sized off the
                                                      // stage row's own height: the
                                                      // pane-level budget above had to
                                                      // guess what facts and the
                                                      // transport take, and a three-line
                                                      // error banner squeezed the row
                                                      // past the guess and clipped the
                                                      // titles. 96 covers the title
                                                      // block plus its spacing.
                                                      final size = math.min<double>(
                                                        310,
                                                        math.max<double>(120, row.maxHeight - 96),
                                                      );
                                                      return Row(
                                                        spacing: DsSpace.s32,
                                                        children: [
                                                          Column(
                                                            mainAxisAlignment: MainAxisAlignment.center,
                                                            spacing: DsSpace.s16,
                                                            children: [
                                                              _cover(
                                                                song,
                                                                cover,
                                                                size: size,
                                                                playing: playback.playing,
                                                              ),
                                                              SizedBox(width: size, child: _titles(song, wide: false)),
                                                            ],
                                                          ),
                                                          Expanded(child: stagePanel),
                                                        ],
                                                      );
                                                    },
                                                  ),
                                                ),
                                                facts,
                                                transport,
                                              ],
                                            )
                                          : Column(
                                              crossAxisAlignment: CrossAxisAlignment.stretch,
                                              spacing: DsSpace.s8,
                                              children: [
                                                Expanded(
                                                  child: LayoutBuilder(
                                                    builder: (context, body) {
                                                      // The head and the sheet share one
                                                      // measured body: the facts and the
                                                      // transport sit outside it, so the
                                                      // body's own height is the true
                                                      // budget — a pane-level guess had to
                                                      // bet what they take and lost to the
                                                      // three-line error banner, which
                                                      // overflowed a short landscape stage
                                                      // (the wide branch's measured-row
                                                      // rule). 72 covers the two title
                                                      // lines, 140 keeps the tab bar and a
                                                      // readable sheet, 16 the spacings;
                                                      // the artwork shrinks with what is
                                                      // left and steps aside once nothing
                                                      // fit — the words and the sheet
                                                      // outlast it.
                                                      final room = body.maxHeight - 228;
                                                      final size = room <= 0
                                                          ? 0.0
                                                          : math.min<double>(
                                                              200,
                                                              math.min<double>(constraints.maxWidth * 0.54, room),
                                                            );
                                                      return Column(
                                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                                        spacing: DsSpace.s8,
                                                        children: [
                                                          if (size > 0)
                                                            Center(
                                                              child: _cover(
                                                                song,
                                                                cover,
                                                                size: size,
                                                                playing: playback.playing,
                                                              ),
                                                            ),
                                                          _titles(song, wide: false),
                                                          Expanded(child: stagePanel),
                                                        ],
                                                      );
                                                    },
                                                  ),
                                                ),
                                                facts,
                                                transport,
                                              ],
                                            ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stageTabBar(Translations t, BiliSong song) {
    final theme = DsTheme.of(context);
    Widget tabPill(_BiliStageTab tab, String label) {
      final active = _tab == tab;
      return DsPressable(
        onPressed: () {
          setState(() => _tab = tab);
          if (tab == _BiliStageTab.related) unawaited(_ensureRelated(song.bvid));
        },
        builder: (context, states, _) => Container(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: 5),
          decoration: BoxDecoration(
            // A remote has no hover: the keyboard's focus lights the tab the
            // same way (the media bar's lit rule).
            color: active
                ? OnVideoColors.foreground.withValues(alpha: 0.16)
                : states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                ? OnVideoColors.foreground.withValues(alpha: 0.08)
                : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            style: theme.typography.caption.copyWith(
              color: active ? OnVideoColors.foreground : OnVideoColors.inkMuted,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      );
    }

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: PlayerGlassPill(
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              tabPill(_BiliStageTab.lyrics, t.bilimusic.stageLyrics),
              tabPill(_BiliStageTab.related, t.bilimusic.stageRelated),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar(
    Translations t,
    BiliMusicPlayback playback,
    BiliMusicLibrary library,
    BiliSong? song, {
    required bool eqEnabled,
  }) {
    final theme = DsTheme.of(context);
    final controller = ref.read(biliMusicPlaybackProvider.notifier);
    final isFavorite = song != null && library.isFavorite(song);
    final drawsCaption = WindowChromeState.drawsCaptionControls;
    final sleepActive = playback.sleepRemaining != null || playback.pauseAfterCurrent;
    final fullscreen = ref.watch(
      roomPresentationProvider.select(
        (mode) => mode == PresentationMode.fullscreen || mode == PresentationMode.windowFullscreen,
      ),
    );
    final lyricSourceLabel = switch (playback.lyricSource) {
      BiliLyricSource.bilibili => t.bilimusic.lyricSourceBili,
      BiliLyricSource.lrclib => t.bilimusic.lyricSourceLrclib,
      BiliLyricSource.none => '',
    };
    final qualityBadge = playback.offline
        ? t.bilimusic.downloadedBadge
        : biliQualityShortLabel(t, playback.servedQuality ?? playback.quality);

    Widget qualityPill() => DsMenuAnchor(
      semanticLabel: t.bilimusic.qualityLabel,
      items: [
        for (final tier in BiliAudioQuality.values)
          DsMenuItem(
            checked: tier == playback.quality,
            label: Text(biliQualityLabel(t, tier)),
            onPressed: () => unawaited(controller.setQuality(tier)),
          ),
      ],
      builder: (context, menu, _) => PlayerGlassPill(
        child: DsPressable(
          onPressed: menu.toggle,
          semanticLabel: t.bilimusic.qualityLabel,
          // The pill answers the pointer and the keyboard the same way its
          // neighbour pills do — a remote has no hover.
          builder: (context, states, _) => Container(
            decoration: BoxDecoration(
              color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                  ? OnVideoColors.foreground.withValues(alpha: 0.08)
                  : null,
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
            child: Text(
              qualityBadge,
              style: theme.typography.caption.copyWith(color: OnVideoColors.foreground, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );

    Widget lyricPill() => PlayerGlassPill(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s4,
          children: [
            const DsIcon(DsIcons.captions, size: 13, color: OnVideoColors.inkMuted),
            // A lyric's name can be any length: the pill yields, the words
            // cutting off rather than pushing the bar past its width.
            Flexible(
              child: Text(
                playback.lyricName.isEmpty ? lyricSourceLabel : '$lyricSourceLabel · ${playback.lyricName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted),
              ),
            ),
          ],
        ),
      ),
    );

    // The overflow menu the narrow bars keep: every verb the wide pill
    // spreads out, gathered behind one button — the quality choice as a
    // submenu, the favorite carrying its state as a checked item when it
    // has no seat on the bar.
    List<DsMenuItem> overflowItems({required bool withQuality, required bool withQueue, required bool withFavorite}) {
      final current = song;
      if (current == null) return const [];
      return [
        if (withQuality)
          DsMenuItem.submenu(
            leading: const DsIcon(DsIcons.audioLines),
            label: Text('${t.bilimusic.qualityLabel} · $qualityBadge'),
            submenu: [
              for (final tier in BiliAudioQuality.values)
                DsMenuItem(
                  checked: tier == playback.quality,
                  label: Text(biliQualityLabel(t, tier)),
                  onPressed: () => unawaited(controller.setQuality(tier)),
                ),
            ],
          ),
        if (withFavorite)
          DsMenuItem(
            checked: isFavorite,
            label: Text(t.bilimusic.collect),
            onPressed: () => ref.read(biliMusicLibraryProvider.notifier).toggleFavorite(current),
          ),
        if (withQueue)
          DsMenuItem(
            leading: const DsIcon(DsIcons.listMusic),
            label: Text(t.bilimusic.queue),
            onPressed: playback.queue.isEmpty ? null : () => unawaited(biliOpenQueuePanel(context)),
          ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.waves),
          label: Text(t.bilimusic.effectsTitle),
          onPressed: () => unawaited(biliOpenEqQuickSheet(context)),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.timer),
          label: Text(t.bilimusic.sleepTimer),
          onPressed: () => unawaited(biliOpenSleepMenu(context, ref)),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.download),
          label: Text(t.bilimusic.download),
          onPressed: () => biliDownloadSongsWithToast(context, ref, [current]),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.listPlus),
          label: Text(t.bilimusic.addToPlaylist),
          onPressed: () => unawaited(biliShowAddToPlaylistDialog(context, ref, [current])),
        ),
      ];
    }

    Widget overflowPill({required bool withQuality, required bool withQueue, required bool withFavorite}) =>
        DsMenuAnchor(
          semanticLabel: t.common.more,
          items: overflowItems(withQuality: withQuality, withQueue: withQueue, withFavorite: withFavorite),
          builder: (context, menu, _) => PlayerGlassPill(
            child: PlayerBarButton(icon: DsIcons.ellipsis, label: t.common.more, onPressed: menu.toggle),
          ),
        );

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, 0),
      // The bar's own width is the ruler: while it carries the six verbs on
      // one pill they ride together; below that the favorite and the queue
      // keep their seats and the rest gather under the overflow — at every
      // width a phone-sized stage reaches, that composition fits with room
      // for the song's name (the buttons are fixed squares). A window that
      // draws caption buttons goes further at the narrowest widths: the
      // caption's own ~140px sits on this same line, so the menu takes all
      // the verbs there.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          // A window that draws its caption buttons parks ~140px of fixed
          // chrome on this same line: the six-verb pill needs that much
          // more room before "all six on the line" fits, or the line
          // overflows instead of folding into the overflow menu. The slim
          // flag is a caption-window tier only — without the caption the
          // mid composition still fits below 420.
          final full = width >= (drawsCaption ? 720 : 560);
          final slim = width < LiveWindow.pair;
          return Row(
            spacing: DsSpace.s8,
            children: [
              PlayerGlassPill(
                child: PlayerBarButton(icon: DsIcons.arrowLeft, label: t.common.back, onPressed: _leave),
              ),
              if (song != null && full) qualityPill(),
              // The pill carries the song's name: three quarters of the
              // stretch is its ceiling, the drag area's filler takes the
              // rest — an even split clipped the name to half the slack a
              // half-slack window leaves while an equal blank sat beside it.
              if (lyricSourceLabel.isNotEmpty) Flexible(flex: 3, child: lyricPill()),
              if (drawsCaption) const Expanded(child: WindowDragArea(child: SizedBox(height: 36))) else const Spacer(),
              if (song != null)
                if (full)
                  PlayerGlassPill(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PlayerBarButton(
                          icon: DsIcons.waves,
                          label: t.bilimusic.effectsTitle,
                          selected: eqEnabled,
                          onPressed: () => unawaited(biliOpenEqQuickSheet(context)),
                        ),
                        PlayerBarButton(
                          icon: DsIcons.timer,
                          label: t.bilimusic.sleepTimer,
                          selected: sleepActive,
                          onPressed: () => unawaited(biliOpenSleepMenu(context, ref)),
                        ),
                        PlayerBarButton(
                          icon: DsIcons.download,
                          label: t.bilimusic.download,
                          onPressed: () => biliDownloadSongsWithToast(context, ref, [song]),
                        ),
                        PlayerBarButton(
                          icon: DsIcons.listPlus,
                          label: t.bilimusic.addToPlaylist,
                          onPressed: () => unawaited(biliShowAddToPlaylistDialog(context, ref, [song])),
                        ),
                        PlayerBarButton(
                          icon: DsIcons.listMusic,
                          label: t.bilimusic.queue,
                          onPressed: playback.queue.isEmpty ? null : () => unawaited(biliOpenQueuePanel(context)),
                        ),
                        PlayerBarButton(
                          icon: DsIcons.heart,
                          label: t.bilimusic.collect,
                          selected: isFavorite,
                          onPressed: () => ref.read(biliMusicLibraryProvider.notifier).toggleFavorite(song),
                        ),
                      ],
                    ),
                  )
                else if (slim && drawsCaption)
                  overflowPill(withQuality: true, withQueue: true, withFavorite: true)
                else
                  PlayerGlassPill(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PlayerBarButton(
                          icon: DsIcons.heart,
                          label: t.bilimusic.collect,
                          selected: isFavorite,
                          onPressed: () => ref.read(biliMusicLibraryProvider.notifier).toggleFavorite(song),
                        ),
                        PlayerBarButton(
                          icon: DsIcons.listMusic,
                          label: t.bilimusic.queue,
                          onPressed: playback.queue.isEmpty ? null : () => unawaited(biliOpenQueuePanel(context)),
                        ),
                        DsMenuAnchor(
                          semanticLabel: t.common.more,
                          items: overflowItems(withQuality: true, withQueue: false, withFavorite: false),
                          builder: (context, menu, _) =>
                              PlayerBarButton(icon: DsIcons.ellipsis, label: t.common.more, onPressed: menu.toggle),
                        ),
                      ],
                    ),
                  ),
              // The stage's own fullscreen stands outside the verbs' folding:
              // every width reaches it, the music bar's reachability rule —
              // the pair's icon says which way the window goes.
              PlayerGlassPill(
                child: PlayerBarButton(
                  icon: fullscreen ? DsIcons.minimize : DsIcons.maximize,
                  label: fullscreen ? t.player.fullscreenOff : t.player.fullscreen,
                  selected: fullscreen,
                  onPressed: () => unawaited(_toggleFullscreen()),
                ),
              ),
              if (drawsCaption) const WindowCaptionControls(height: 40, ink: OnVideoColors.foreground),
            ],
          );
        },
      ),
    );
  }

  Widget _cover(BiliSong song, ImageProvider? cover, {required double size, required bool playing}) {
    return MusicStageArtwork(
      size: size,
      playing: playing,
      semanticLabel: song.title,
      image: cover,
      vinyl: _vinyl,
      onToggleStyle: () => setState(() => _vinyl = !_vinyl),
    );
  }

  Widget _titles(BiliSong song, {required bool wide}) {
    final theme = DsTheme.of(context);
    return Column(
      crossAxisAlignment: wide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      spacing: DsSpace.s4,
      children: [
        Text(
          song.displayTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: wide ? TextAlign.start : TextAlign.center,
          style: theme.typography.heading.copyWith(color: OnVideoColors.foreground),
        ),
        Text(
          song.up.isEmpty ? 'Bilibili' : song.up,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted),
        ),
      ],
    );
  }

  /// The no-lyrics line, honest about which link actually failed: a signed-in
  /// session gains nothing from being told to sign in, and the LRCLIB
  /// suggestion only makes sense while the matcher is off.
  String _lyricEmptyMessage(Translations t, bool trackChosen) {
    if (trackChosen) return t.bilimusic.lyricsEmpty;
    final loggedIn = ref.watch(accountsProvider.select((a) => a.credentials[SiteIds.bilibili] != null));
    if (!loggedIn) return t.bilimusic.lyricsNone;
    final fallback = ref.watch(biliMusicSettingsProvider.select((s) => s.lyricFallback));
    return fallback ? t.bilimusic.lyricsNoMatch : t.bilimusic.lyricsNoSubtitle;
  }

  Widget _lyricSheet(Translations t, BiliMusicPlayback playback, bool wide) {
    final lines = playback.lyrics;
    _syncLyrics(lines, playback.position);
    if (lines.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s24),
          child: Text(
            _lyricEmptyMessage(t, playback.lyricName.isNotEmpty),
            textAlign: TextAlign.center,
            style: DsTheme.of(context).typography.body.copyWith(color: OnVideoColors.inkSubtle),
          ),
        ),
      );
    }
    final isTv = ref.watch(adaptiveDeviceProvider.select((device) => device.isTv));
    final lyricSettings = ref
        .watch(musicLyricsSettingsProvider)
        .copyWith(lyricAlignment: wide ? MusicLyricAlignment.left : MusicLyricAlignment.center);
    final preset = buildPureLyricPreset(
      context: context,
      settings: lyricSettings,
      onDarkStage: true,
      disableBlur: isTv,
      selectionForegroundBuilder: (context, details) =>
          buildPureLyricSelectionOverlay(context, details, playLabel: t.music.lyricScrubPlay, onDarkStage: true),
    );
    return RepaintBoundary(
      child: fl.LyricView(
        controller: _lyricController,
        preset: preset,
        onLineTap: (details) {
          final target = details.seekPosition.isNegative ? Duration.zero : details.seekPosition;
          unawaited(ref.read(biliMusicPlaybackProvider.notifier).seek(target));
          _lyricController.setPosition(target);
          unawaited(_lyricController.resumeFollow());
        },
      ),
    );
  }

  Widget _relatedSheet(Translations t) {
    final theme = DsTheme.of(context);
    if (_relatedLoading) {
      return const Center(child: DsSpinner());
    }
    final error = _relatedError;
    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s12,
          children: [
            Text(t.bilimusic.relatedFailed, style: theme.typography.body.copyWith(color: OnVideoColors.inkSubtle)),
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: () => unawaited(_ensureRelated(_relatedBvid, force: true)),
              child: Text(t.common.retry),
            ),
          ],
        ),
      );
    }
    if (_related.isEmpty) {
      return Center(
        child: Text(t.bilimusic.noRelated, style: theme.typography.body.copyWith(color: OnVideoColors.inkSubtle)),
      );
    }
    return ListView.separated(
      // Per song: the related shelf swaps bodies with the lyrics tab, and a
      // new song's shelf starts at its own head instead of inheriting the
      // last song's depth.
      key: PageStorageKey('bili-related-$_relatedBvid'),
      itemCount: _related.length,
      separatorBuilder: (_, _) => const SizedBox(height: DsSpace.s6),
      itemBuilder: (context, index) {
        final video = _related[index];
        final cover = (video.coverUrl ?? '').trim().isEmpty
            ? null
            : cachedImage(video.coverUrl!, policy: ImageCachePolicies.videoCover);
        return DsPressable(
          onPressed: () => unawaited(_playRelated(video)),
          builder: (context, states, _) => Container(
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
            decoration: BoxDecoration(
              // The keyboard's focus lights the row the hover does — a TV
              // remote has no hover (the media bar's lit rule).
              color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                  ? OnVideoColors.foreground.withValues(alpha: 0.12)
                  : OnVideoColors.foreground.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              spacing: DsSpace.s12,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    width: 64,
                    height: 40,
                    child: cover == null
                        ? const ColoredBox(color: OnVideoColors.track)
                        : DsImage(
                            image: cover,
                            aspectRatio: 16 / 9,
                            semanticLabel: video.title,
                            fallback: const ColoredBox(color: OnVideoColors.track),
                          ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        video.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.body.copyWith(color: OnVideoColors.foreground),
                      ),
                      Text(
                        [
                          if ((video.uploader ?? '').isNotEmpty) video.uploader!,
                          if (video.duration != null && video.duration! > Duration.zero)
                            biliFormatClock(video.duration!.inMilliseconds),
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted),
                      ),
                    ],
                  ),
                ),
                PlayerBarButton(
                  icon: DsIcons.listStart,
                  label: t.bilimusic.playNext,
                  onPressed: () => unawaited(_playNextRelated(video)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _facts(Translations t, BiliMusicPlayback playback, DsColors colors) {
    final theme = DsTheme.of(context);
    final total = playback.duration;
    final position = total == Duration.zero
        ? playback.position
        : playback.position < Duration.zero
        ? Duration.zero
        : playback.position > total
        ? total
        : playback.position;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s6,
      children: [
        if (playback.error != null)
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: Text(
                  '${t.bilimusic.errorTitle} · ${playback.error}',
                  // A network failure's words run long: three lines before
                  // the cut, so the reason stays readable beside the retry.
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.danger.fill),
                ),
              ),
              if (playback.song case final current?)
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () => unawaited(
                    ref
                        .read(biliMusicPlaybackProvider.notifier)
                        .play(current, queue: playback.queue, index: playback.index, forceReload: true),
                  ),
                  child: Text(t.common.retry),
                ),
            ],
          ),
        if (playback.loading)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: DsSpace.s8,
            children: [
              const DsSpinner(),
              Text(t.bilimusic.opening, style: theme.typography.caption.copyWith(color: OnVideoColors.inkSubtle)),
            ],
          ),
        Row(
          spacing: DsSpace.s12,
          children: [
            Text(
              // While a drag is out the clock follows the finger, not the
              // decoder whose position has not caught up yet. Idle (the null
              // drag) it keeps the decoder's own position — `total * 0.0`
              // would pin the clock at the zero time.
              _clock(_drag == null ? position : total * _drag!),
              style: theme.typography.numeric(theme.typography.caption.copyWith(color: OnVideoColors.inkMuted)),
            ),
            Expanded(
              child: DsSlider(
                value:
                    _drag ??
                    (total == Duration.zero ? 0 : (position.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0)),
                semanticLabel: t.player.progress,
                // Spoken as the clock the row shows, not the raw 0..1 the
                // default announces — the music bar's progress reads this way
                // (musicDurationText's bili twin is _clock).
                semanticFormatter: (value) => _clock(total * value),
                style: const DsSliderStyle(
                  height: 24,
                  trackHeight: 4,
                  trackColor: OnVideoColors.track,
                  fillColor: OnVideoColors.foreground,
                  thumbColor: OnVideoColors.foreground,
                  thumbSize: 12,
                ),
                onChanged: total == Duration.zero ? null : (value) => setState(() => _drag = value),
                onChangeEnd: total == Duration.zero
                    ? null
                    : (value) {
                        setState(() => _drag = null);
                        unawaited(ref.read(biliMusicPlaybackProvider.notifier).seek(total * value));
                      },
              ),
            ),
            Text(
              _clock(total),
              style: theme.typography.numeric(theme.typography.caption.copyWith(color: OnVideoColors.inkMuted)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _transport(Translations t, BiliMusicPlayback playback, {required bool wide}) {
    final theme = DsTheme.of(context);
    final controller = ref.read(biliMusicPlaybackProvider.notifier);
    final effectiveVolume = playback.muted ? 0.0 : playback.volume;
    final playDisc = DsPressable(
      onPressed: playback.loading ? null : () => unawaited(controller.toggle()),
      semanticLabel: playback.playing ? t.player.pause : t.player.play,
      builder: (context, states, _) => AnimatedScale(
        // The focus grows with the hover: a remote walking onto the disc
        // reads the same affordance a pointer gets (the media bar's rule).
        scale: states.contains(WidgetState.pressed)
            ? 0.94
            : states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
            ? 1.06
            : 1.0,
        duration: PlMotion.of(context).move,
        curve: PlMotion.of(context).moveCurve,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: OnVideoColors.foreground,
            boxShadow: [BoxShadow(color: OnVideoColors.ground.withValues(alpha: 0.40), blurRadius: 16)],
          ),
          child: Center(
            child: playback.loading
                ? const DsSpinner()
                : DsIcon(playback.playing ? DsIcons.pause : DsIcons.play, size: 20, color: OnVideoColors.ground),
          ),
        ),
      ),
    );

    final mainControls = PlayerGlassPill(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s6,
          children: [
            PlayerBarButton(
              icon: biliPlayModeIcon(playback.mode),
              label: biliPlayModeLabel(t, playback.mode),
              onPressed: controller.cycleMode,
            ),
            PlayerBarButton(
              icon: DsIcons.skipBack,
              label: t.bilimusic.previous,
              onPressed: playback.canStepPrevious ? () => unawaited(controller.previous()) : null,
            ),
            playDisc,
            PlayerBarButton(
              icon: DsIcons.skipForward,
              label: t.bilimusic.next,
              onPressed: playback.canStepNext ? () => unawaited(controller.next()) : null,
            ),
            DsMenuAnchor(
              semanticLabel: t.bilimusic.rateLabel,
              items: [
                for (final rate in kMusicRates)
                  DsMenuItem(
                    checked: (playback.rate - rate).abs() < 0.01,
                    label: Text(playerRateLabel(rate)),
                    onPressed: () => unawaited(controller.setRate(rate)),
                  ),
              ],
              builder: (context, menu, _) => DsPressable(
                onPressed: menu.toggle,
                semanticLabel: t.bilimusic.rateLabel,
                builder: (context, states, _) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6, vertical: DsSpace.s4),
                  // The pill answers the pointer and the keyboard the same
                  // way its neighbour pills do — a remote has no hover.
                  decoration: BoxDecoration(
                    color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                        ? OnVideoColors.foreground.withValues(alpha: 0.08)
                        : null,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    playerRateLabel(playback.rate),
                    style: theme.typography.numeric(
                      theme.typography.caption.copyWith(color: OnVideoColors.foreground, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ),
            // The family's own pair — the glyph every player's mute
            // speaks, the live bar's own.
            PlayerBarButton(
              icon: playback.muted ? DsIcons.volumeX : DsIcons.volume2,
              label: playback.muted ? t.player.unmute : t.player.mute,
              onPressed: () => unawaited(controller.setMuted(muted: !playback.muted)),
            ),
            if (wide)
              SizedBox(
                width: 96,
                child: DsSlider(
                  value: effectiveVolume,
                  semanticLabel: t.player.volume,
                  // Spoken as the percentage, not the raw 0..1 the default
                  // announces — the music bar's same slider reads this way.
                  semanticFormatter: (value) => '${(value * 100).round()}%',
                  // The family's on-video white, one reading everywhere:
                  // the progress line beside it, the small windows' level.
                  style: const DsSliderStyle(
                    height: 24,
                    trackHeight: 4,
                    trackColor: OnVideoColors.track,
                    fillColor: OnVideoColors.foreground,
                    thumbColor: OnVideoColors.foreground,
                    thumbSize: 12,
                  ),
                  onChanged: (value) async {
                    await controller.setVolume(value);
                    // Dragging out of a mute says "I want to hear it": the
                    // engine mutes by sending zero, so without the unmute the
                    // whole drag is audibly dead.
                    if (playback.muted && value > 0) await controller.setMuted(muted: false);
                  },
                ),
              ),
          ],
        ),
      ),
    );

    // A phone-narrow stage cannot hold the pill's natural width; scale it
    // down to fit instead of pushing its right edge out of the picture.
    return Center(
      child: FittedBox(fit: BoxFit.scaleDown, child: mainControls),
    );
  }
}
