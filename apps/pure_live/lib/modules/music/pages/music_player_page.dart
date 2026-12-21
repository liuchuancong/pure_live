import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker, FileType;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:media_core/media_core.dart' show PresentationMode;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:path/path.dart' as p;
import 'package:pure_live/app/background/glass/live_glass.dart' show kLiveGlassHeroFrostSigma;
import 'package:pure_live/app/configuration/env.dart' show Env;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/providers/window/presentation/presentation_providers.dart'
    show RoomPresentationController, fullscreenDriverProvider, roomPresentationProvider;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/app/windows/chrome/window_chrome.dart'
    show WindowCaptionControls, WindowChromeState, WindowDragArea;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart';
import 'package:pure_live/modules/music/browse/browse/music_browse.dart' show musicTrackRelationsIn;
import 'package:pure_live/modules/music/library/library/music_library.dart';
import 'package:pure_live/modules/music/lyric/overrides/music_lyric_overrides.dart' show musicLyricOverridesProvider;
import 'package:pure_live/modules/music/lyric/settings/music_lyric_settings.dart'
    show MusicLyricAlignment, musicLyricsSettingsProvider;
import 'package:pure_live/modules/music/playback/hotkeys/music_hotkeys.dart' show musicHotkeyBindings;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/settings/music_ui_settings.dart'
    show MusicPlayerMode, MusicUiElement, musicPlayerModeProvider, musicStageOverrideProvider, musicUiSettingsProvider;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_browse_links.dart'
    show musicTrackArtistId, openMusicAlbum, openMusicArtist, openMusicSimilar;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show musicBrowseSourceLabel;
import 'package:pure_live/modules/music/widgets/music_format_chip.dart' show MusicAudioFormatLine;
import 'package:pure_live/modules/music/widgets/music_lyric_panel.dart';
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart';
import 'package:pure_live/modules/music/widgets/music_spectrum.dart';
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/layout/layout.dart' show AdaptiveLayoutScope;
import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart' show PlayerBarButton;
import 'package:pure_live/shared/player/layout/playback_layout.dart' show PlaybackLayout;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/player/overlay/player_overlay.dart' show PlayerGlassPill;
import 'package:pure_live/shared/shared.dart' show LiveWindow, PlMotion, cachedImage;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/music_stage_artwork.dart';

/// The module's player page: the song at listening size — its cover and the
/// words — over the module's own bar, which is the one transport; the queue,
/// the comments and the sound's settings open from that bar.
final class MusicPlayerPage extends ConsumerStatefulWidget {
  /// The player page.
  const MusicPlayerPage({super.key});

  @override
  ConsumerState<MusicPlayerPage> createState() => _MusicPlayerPageState();
}

final class _MusicPlayerPageState extends ConsumerState<MusicPlayerPage> {
  /// The window's presentation, taken while the page is alive: a leaving
  /// page asks it to give the fullscreen back from `dispose`, the same hold
  /// the video pages keep.
  late final RoomPresentationController _presentation;

  @override
  void initState() {
    super.initState();
    _presentation = ref.read(roomPresentationProvider.notifier);
  }

  @override
  void dispose() {
    // The cached presentation driver can leave fullscreen after this page's
    // provider scope has gone; reading ref here would touch a deactivated element.
    unawaited(_presentation.exitBareFullscreen());
    super.dispose();
  }

  /// The stage's shape this run: the stored default until the switch on the
  /// page's own line chooses otherwise.
  MusicPlayerMode _stageMode() => ref.watch(musicStageOverrideProvider) ?? ref.watch(musicPlayerModeProvider);

  /// The way out: the lyrics' fullscreen first, the page itself next. A
  /// cold deep link (or the tray's `show`) can make this page the router's
  /// only entry — popping then throws, so the way out walks into the app's
  /// home module instead.
  void _leave() {
    if (ref.read(fullscreenDriverProvider).isAnyFullscreen) {
      unawaited(_presentation.exitBareFullscreen());
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.popular);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final controller = ref.read(musicPlayerProvider.notifier);
    // The track alone: the bar reads the tick, so the page rebuilds per song,
    // not per second.
    final track = ref.watch(musicPlayerProvider.select((state) => state.track));
    final ui = ref.watch(musicUiSettingsProvider);
    final fullscreen = ref.watch(
      roomPresentationProvider.select(
        (mode) => mode == PresentationMode.fullscreen || mode == PresentationMode.windowFullscreen,
      ),
    );
    // The bar's own ear hears the failures too; the shared key keeps the two
    // from double-speaking.
    listenPlaybackErrors(context, ref);
    // The stage is a picture, not a page: whatever the window's theme says,
    // the stage reads dark — the bilimusic stage's own rule, now the one
    // stage both players share. The dark scope answers every token the
    // stage's widgets ask for (the pills, the switch, the song head, the
    // words' own preset reads its brightness), and the floor and the scrim
    // speak the players' OnVideoColors directly.
    final stageTheme = DsTheme.of(context).copyWith(brightness: Brightness.dark);
    final page = CallbackShortcuts(
      bindings: <SingleActivator, VoidCallback>{
        // The configured in-app combos ride along: the player is its own
        // top route, so the shell's table (music_page's CallbackShortcuts)
        // is not an ancestor here. The page's own bare keys come last —
        // on a face built around them they outrank a coincidental combo.
        ...musicHotkeyBindings(ref),
        const SingleActivator(LogicalKeyboardKey.space): () => unawaited(controller.toggle()),
        // The replay pages' own chords, so both stages answer alike: the
        // lyrics' fullscreen pair, and the mute.
        const SingleActivator(LogicalKeyboardKey.keyF): () => unawaited(_presentation.toggleBareFullscreen()),
        const SingleActivator(LogicalKeyboardKey.f11): () => unawaited(_presentation.toggleBareFullscreen()),
        const SingleActivator(LogicalKeyboardKey.keyM): () =>
            unawaited(ref.read(musicPlayerProvider.notifier).setMuted(muted: !ref.read(musicPlayerProvider).muted)),
        // The bare arrows seek on a keyboard. A remote's arrows are the way
        // focus walks the bar and the top line, and a page-wide binding
        // here takes them before any traversal can — so on a TV the seek
        // answers from the strip that holds the focus, not from the page.
        if (!Env.isTv)
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
            final current = ref.read(musicPlayerProvider).position;
            final target = current - const Duration(seconds: 5);
            unawaited(controller.seek(target.isNegative ? Duration.zero : target));
          },
        if (!Env.isTv)
          const SingleActivator(LogicalKeyboardKey.arrowRight): () {
            final state = ref.read(musicPlayerProvider);
            final target = state.position + const Duration(seconds: 5);
            final clamped = state.duration > Duration.zero && target > state.duration ? state.duration : target;
            unawaited(controller.seek(clamped));
          },
        const SingleActivator(LogicalKeyboardKey.escape): _leave,
      },
      child: Focus(
        autofocus: true,
        child: DsTheme(
          data: stageTheme,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: OnVideoColors.ground),
              if (ui.shows(MusicUiElement.blurredBackdrop))
                Positioned.fill(
                  child: AnimatedSwitcher(
                    // A scene-level fade: one stage handing its backdrop to
                    // the next, the expressive token's whole job.
                    duration: PlMotion.of(context).expressive,
                    switchInCurve: PlMotion.of(context).fadeCurve,
                    switchOutCurve: PlMotion.of(context).fadeOutCurve,
                    child: track?.coverUri == null
                        ? const SizedBox.expand(key: ValueKey('backdrop-none'))
                        : ClipRect(
                            key: ValueKey(track!.coverUri.toString()),
                            child: RepaintBoundary(
                              child: ImageFiltered(
                                imageFilter: ImageFilter.blur(
                                  sigmaX: kLiveGlassHeroFrostSigma * 1.25,
                                  sigmaY: kLiveGlassHeroFrostSigma * 1.25,
                                ),
                                child: Transform.scale(
                                  scale: 1.5,
                                  // The backdrop's failure is a clean exit: the
                                  // ground under it already holds the stage.
                                  // Sized to the stage, never to the cover's own
                                  // pixels: under the switcher's loose box an
                                  // unsized image paints a centred square as
                                  // wide as its file, and the blur keeps that
                                  // square's hard edges.
                                  child: SizedBox.expand(
                                    child: Image(
                                      image: cachedImage(
                                        track.coverUri.toString(),
                                        policy: ImageCachePolicies.albumCover,
                                      ),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const SizedBox.expand(),
                                    ),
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
                    _topLine(context, fullscreen: fullscreen),
                    Expanded(
                      child: track == null
                          ? Center(
                              child: DsEmptyState(
                                icon: const DsIcon(DsIcons.music),
                                // The stage has no field to type into, so the
                                // search page's “press enter” line would point
                                // at an input that is not here.
                                title: Text(t.music.playerIdleTitle),
                                description: Text(t.music.playerIdleDescription),
                              ),
                            )
                          : Padding(
                              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16),
                              child: _Stage(showSpectrum: ui.shows(MusicUiElement.spectrum)),
                            ),
                    ),
                    if (track != null) const MusicNowPlayingBar(publishTray: false, onStage: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return page;
  }

  /// The page's own line: the way back, the stage's two shapes, the song's
  /// other verbs, and the fullscreen the lyrics can take — the pill
  /// language every player's strip speaks, over the stage's own dark.
  Widget _topLine(BuildContext context, {required bool fullscreen}) {
    final t = context.t;
    final mode = _stageMode();
    final drawsCaptionControls = WindowChromeState.drawsCaptionControls;
    return Padding(
      padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final facts = AdaptiveLayoutScope.of(context);
          final layout = PlaybackLayout.fromFacts(
            facts: facts,
            device: ref.watch(adaptiveDeviceProvider),
            containerSize: constraints.biggest,
            barWidth: constraints.maxWidth,
          );
          final compact = layout.containerSize.width < LiveWindow.pair || facts.window.textScaler.scale(14) > 21;
          Widget modeSwitch() => DsSegmentedControl<MusicPlayerMode>(
            value: mode,
            semanticLabel: t.music.playerModeSwitch,
            onChanged: (value) => ref.read(musicStageOverrideProvider.notifier).choose(value),
            segments: [
              DsSegment(
                value: MusicPlayerMode.standard,
                icon: const DsIcon(DsIcons.image, size: 16),
                label: Text(t.music.playerModeCover),
              ),
              DsSegment(
                value: MusicPlayerMode.lyrics,
                icon: const DsIcon(DsIcons.captions, size: 16),
                label: Text(t.music.playerModeLyrics),
              ),
            ],
          );
          Widget primary({required bool withMode}) => Row(
            spacing: DsSpace.s8,
            children: [
              // The way back, the bar family's own: an arrow named back, the
              // stage's leave behind it — the lyrics' fullscreen folds first,
              // the page itself next.
              PlayerGlassPill(
                child: PlayerBarButton(icon: DsIcons.arrowLeft, label: t.common.back, onPressed: _leave),
              ),
              if (drawsCaptionControls)
                const Expanded(child: WindowDragArea(child: SizedBox(height: 40)))
              else
                const Spacer(),
              // The mode switch rides the line's middle — a drag flank each
              // side, the same centered seat the compact branch gives it —
              // so the corner keeps only the song's verbs and the window's
              // own strip. A magnified font pushes the fixed pills past a
              // narrow window's width; the switch shrinks before it
              // overflows, the same ScaleDown rule the readouts follow.
              if (withMode)
                Flexible(
                  child: FittedBox(fit: BoxFit.scaleDown, child: modeSwitch()),
                ),
              if (drawsCaptionControls)
                const Expanded(child: WindowDragArea(child: SizedBox(height: 40)))
              else
                const Spacer(),
              PlayerGlassPill(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s4,
                  children: [
                    const _LyricQuickSettings(),
                    const _PlayerMenu(),
                    PlayerBarButton(
                      // The lyrics' own fullscreen, drawn as the corners-out
                      // arrows — never the square the window's caption uses,
                      // so the two buttons at this corner read as different
                      // verbs, not one maximize twice.
                      icon: fullscreen ? DsIcons.shrink : DsIcons.expand,
                      label: fullscreen ? t.player.fullscreenOff : t.player.fullscreen,
                      onPressed: () => unawaited(_presentation.toggleBareFullscreen()),
                    ),
                  ],
                ),
              ),
              // A seam wider than the row's spacing, then the window's own
              // strip flush to the corner: the caption controls keep their
              // own group — minimize, maximize, close — and the page's pills
              // stop looking like a second caption bar.
              if (drawsCaptionControls) ...[
                const SizedBox(width: DsSpace.s4),
                const WindowCaptionControls(height: 40, ink: OnVideoColors.foreground),
              ],
            ],
          );
          if (!compact) return primary(withMode: true);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s4,
            children: [
              primary(withMode: false),
              Align(child: modeSwitch()),
            ],
          );
        },
      ),
    );
  }
}

/// The record's share of the stage's height: the turntable is the stage's
/// one picture, and it takes most of the room the bar under the page leaves
/// — about half the window's height on a desktop window.
const double kMusicStageDiscHeightShare = 0.60;

/// The record's ceiling on tall windows: past it the stage reads as a disc
/// in search of a room, the words' column a strip beside it.
const double kMusicStageDiscMaxExtent = 520;

/// What the words keep beside the record before it gives way: their
/// comfortable column. A window that cannot afford both stacks them.
const double _kStageWordsComfortable = 360;

/// The words' least column side by side; under it the stage stacks.
const double _kStageWordsLeast = 320;

/// The record's least box side by side; under it the stage stacks.
const double _kStageArtworkLeast = 240;

/// The stage's least height that carries the song's name over the words
/// alone; a shorter one gives the words the whole room.
const double _kStageHeadLeastHeight = 260;

/// The record and the words: the turntable — or the sleeve, at a press — on
/// one side, the song's name over its words on the other, where the window
/// affords the pair, above them where it does not; or the words alone take
/// the whole stage with the spectrum under them. The transport is not the
/// stage's — the module's bar sits under the page.
final class _Stage extends ConsumerStatefulWidget {
  const _Stage({required this.showSpectrum});

  /// Whether the settings let the stage draw its live visualiser.
  final bool showSpectrum;

  @override
  ConsumerState<_Stage> createState() => _StageState();
}

final class _StageState extends ConsumerState<_Stage> {
  /// Toggles between spinning vinyl turntable and floating rounded cover art.
  ///
  /// The turntable leads, the way the reference players' stage does: the
  /// record turning is the page's own picture, and the sleeve is the second
  /// style the artwork switches to at a press — a cover still deserves to be
  /// seen whole. The choice lives for the visit; nothing is written.
  bool _vinyl = true;

  /// The stage's shape this run, read the way the page's line reads it.
  MusicPlayerMode _stageMode() => ref.watch(musicStageOverrideProvider) ?? ref.watch(musicPlayerModeProvider);

  @override
  Widget build(BuildContext context) {
    final track = ref.watch(musicPlayerProvider.select((state) => state.track));
    final playing = ref.watch(musicPlayerProvider.select((state) => state.playing));
    if (track == null) return const SizedBox.shrink();
    final mode = _stageMode();
    return LayoutBuilder(
      builder: (context, constraints) {
        // The record's measure: its share of the stage's height under its
        // ceiling, in the artwork's own box, and never so wide as to squeeze
        // the words' column — a window too narrow for both stacks them.
        final tall =
            math.min(kMusicStageDiscMaxExtent, constraints.maxHeight * kMusicStageDiscHeightShare) /
            MusicStageArtwork.discShare;
        final room = constraints.maxWidth - DsSpace.s40 - _kStageWordsComfortable;
        final size = room > 0 && tall > room ? room : tall;
        final coverImage = track.coverUri == null
            ? null
            : cachedImage(track.coverUri.toString(), policy: ImageCachePolicies.albumCover);

        Widget buildContent() {
          if (mode == MusicPlayerMode.lyrics) {
            return Padding(
              key: const ValueKey('stage-lyrics'),
              padding: const EdgeInsets.only(top: DsSpace.s8),
              child: Column(
                children: [
                  // The words alone still open on whose they are: the song's
                  // name and credit over them, the way the desk shape does —
                  // a stage too short for both gives the words the room.
                  if (constraints.maxHeight >= _kStageHeadLeastHeight) ...[
                    const SizedBox(height: DsSpace.s8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s24),
                      child: _SongHead(track: track, centered: true),
                    ),
                    const SizedBox(height: DsSpace.s8),
                  ],
                  const Expanded(child: MusicLyricsPanel(transparent: true)),
                  if (widget.showSpectrum)
                    const Padding(
                      padding: EdgeInsets.only(top: DsSpace.s12, bottom: DsSpace.s16),
                      child: MusicSpectrum(),
                    ),
                ],
              ),
            );
          }
          final wordsWidth = math.min<double>(620, constraints.maxWidth - size - DsSpace.s40);
          final sideBySide =
              constraints.maxHeight >= 400 && size >= _kStageArtworkLeast && wordsWidth >= _kStageWordsLeast;
          final cover = sideBySide
              ? size
              : math.min(constraints.maxWidth * 0.62, math.min(size, constraints.maxHeight * 0.40));
          final artwork = MusicStageArtwork(
            size: cover,
            playing: playing,
            semanticLabel: track.title,
            image: coverImage,
            vinyl: _vinyl,
            onToggleStyle: () => setState(() => _vinyl = !_vinyl),
          );
          if (sideBySide) {
            // The reference's desk shape: the record on the left with the
            // visualiser under it, and the right column opening on the song —
            // its name, then who sang it and off which record — over the
            // words. The name lives here, not over the words' middle and not
            // under the record: one place says the song, and the bar under
            // the stage keeps the verbs.
            return Center(
              key: const ValueKey('stage-cover-wide'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s40,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      artwork,
                      if (widget.showSpectrum) ...[
                        const SizedBox(height: DsSpace.s20),
                        SizedBox(width: size * 0.85, child: const MusicSpectrum()),
                      ],
                    ],
                  ),
                  SizedBox(
                    width: wordsWidth,
                    height: math.min(constraints.maxHeight - DsSpace.s16, 640),
                    child: Column(
                      children: [
                        _SongHead(track: track, centered: false),
                        const SizedBox(height: DsSpace.s16),
                        Expanded(child: MusicLyricsPanel(transparent: true, key: ValueKey(musicTrackKey(track)))),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
          return Padding(
            key: const ValueKey('stage-cover-compact'),
            padding: const EdgeInsets.only(top: DsSpace.s12),
            child: Column(
              children: [
                Flexible(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.58),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          artwork,
                          const SizedBox(height: DsSpace.s12),
                          _SongHead(track: track, centered: true),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: DsSpace.s4),
                Expanded(child: MusicLyricsPanel(transparent: true, key: ValueKey(musicTrackKey(track)))),
              ],
            ),
          );
        }

        return AnimatedSwitcher(
          duration: PlMotion.of(context).crossfade,
          switchInCurve: PlMotion.of(context).fadeCurve,
          switchOutCurve: PlMotion.of(context).fadeOutCurve,
          child: buildContent(),
        );
      },
    );
  }
}

/// The song's name and, under it, who sang it and off which record — the
/// credit is the way into the artist's and the album's pages — with the
/// platform's own name at the line's end.
final class _SongHead extends ConsumerWidget {
  const _SongHead({required this.track, required this.centered});

  final audio.MusicTrack track;

  /// Whether the lines sit centred or at their start.
  final bool centered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final source = musicBrowseSourceLabel(ref, t, track.sourceId);
    final album = track.album;
    // The record's name: beside an artist the dot between them says what it
    // is; a song with no artist keeps the word.
    final albumLabel = album.isEmpty
        ? null
        : track.artist.isNotEmpty
        ? album
        : '${t.music.songDetailAlbum} · $album';
    final named = track.artist.isNotEmpty;
    final align = centered ? WrapAlignment.center : WrapAlignment.start;
    return Column(
      crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      spacing: DsSpace.s8,
      children: [
        // The song reads at the stage's own scale — the title scale a page
        // wears, not a row's headline.
        Text(
          track.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: theme.typography.title.copyWith(color: colors.text),
        ),
        // The credit: who sang it, and off which record — each the way into
        // its page — at the body's size, a step under the name.
        Wrap(
          alignment: align,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: DsSpace.s8,
          runSpacing: DsSpace.s4,
          children: [
            if (named)
              DsLink(
                label: track.artist,
                inline: true,
                semanticLabel: t.music.viewArtist,
                style: DsLinkStyle(foreground: colors.textMuted, textStyle: theme.typography.body, underlineWidth: 0),
                onPressed: () => openMusicArtist(
                  context,
                  sourceId: track.sourceId,
                  artist: track.artist,
                  artistId: musicTrackArtistId(track),
                ),
              ),
            if (albumLabel != null) ...[
              if (named) Text('·', style: theme.typography.body.copyWith(color: colors.textSubtle)),
              if ((track.albumId ?? '').isEmpty)
                Text(
                  albumLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.copyWith(color: colors.textMuted),
                )
              else
                DsLink(
                  label: albumLabel,
                  inline: true,
                  semanticLabel: t.music.viewAlbum,
                  style: DsLinkStyle(foreground: colors.textMuted, textStyle: theme.typography.body, underlineWidth: 0),
                  onPressed: () => openMusicAlbum(context, sourceId: track.sourceId, albumId: track.albumId!),
                ),
            ],
          ],
        ),
        // The fine print under the credit: the platform's own name, and the
        // format line as the engine hears the file — it joins the facts once
        // the decoder has read them.
        Wrap(
          alignment: align,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: DsSpace.s8,
          runSpacing: DsSpace.s4,
          children: [
            Text(source, style: theme.typography.caption.copyWith(color: colors.textSubtle)),
            const MusicAudioFormatLine(),
          ],
        ),
      ],
    );
  }
}

/// The page's more menu: the song's own verbs — the download, the playlist,
/// another recording — then the words' sources and their clock, the sleep
/// timer, the output picker and the queue's clear. What a listener reaches
/// for while listening (the speed, the lyric reading, the comments) is the
/// bar's own, one press away.
final class _PlayerMenu extends ConsumerStatefulWidget {
  const _PlayerMenu();

  @override
  ConsumerState<_PlayerMenu> createState() => _PlayerMenuState();
}

final class _PlayerMenuState extends ConsumerState<_PlayerMenu> {
  static const List<int> _offsets = [-2000, -1500, -1000, -500, 0, 500, 1000, 1500, 2000];

  // The settings slider and this menu's presets both speak ±2 s — nudging
  // past that would pin the slider's thumb while its label keeps counting.
  static const int _offsetLimitMs = 2000;

  /// Moves the lyric delay by [delta] milliseconds, the reference's ±10/±100.
  Future<void> _nudgeOffset(int delta) {
    final next = (ref.read(musicLyricsSettingsProvider).lyricOffsetMs + delta).clamp(-_offsetLimitMs, _offsetLimitMs);
    return ref.read(musicPlayerProvider.notifier).setLyricOffset(Duration(milliseconds: next));
  }

  Future<void> _exportLyric(audio.MusicTrack track) async {
    final t = context.t;
    try {
      final document = await ref.read(musicPlayerProvider.notifier).loadLyric(force: true);
      // The load can outlive the page: reading ref past a disposed element
      // throws, so take the exit before touching the providers again.
      if (!mounted) return;
      if (document.isEmpty) {
        showDsToast(context: context, title: t.music.lyricsEmpty, status: DsStatus.warning);
        return;
      }
      final settings = ref.read(musicLyricsSettingsProvider);
      final text = const audio.LyricExporter().build(
        document,
        options: audio.LyricExportOptions(
          includeTranslation: settings.showTranslation,
          includeRomanization: settings.showRomanization,
        ),
      );
      final name = audio.MusicDownloadRequest.sanitizeFileName(
        [track.artist, track.title].where((part) => part.isNotEmpty).join(' - '),
      );
      final directory = ref.read(appPathsProvider).lyrics.path;
      final path = await const audio.LyricFileWriter().write(
        p.join(directory, '${name.isEmpty ? track.id : name}.lrc'),
        text,
      );
      if (mounted) {
        showDsToast(
          context: context,
          title: t.music.exportLyricDone(path: path),
          status: DsStatus.success,
        );
      }
    } on Object catch (failure) {
      if (mounted) {
        showDsToast(
          context: context,
          title: t.music.exportLyricFailed(error: '$failure'),
          status: DsStatus.danger,
        );
      }
    }
  }

  /// Points the current song at a lyric file the viewer picked.
  Future<void> _associateLyric(audio.MusicTrack track) async {
    final t = context.t;
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: t.music.associateLyric,
        type: FileType.custom,
        allowedExtensions: const ['lrc', 'txt'],
      );
      final path = file?.path;
      if (!mounted || path == null) return;
      final ok = await ref.read(musicPlayerProvider.notifier).associateLyricFile(track, path);
      if (!mounted) return;
      showDsToast(
        context: context,
        title: ok ? t.music.associateLyricDone : t.music.associateLyricFailed,
        status: ok ? DsStatus.success : DsStatus.danger,
      );
    } on Object {
      if (mounted) {
        showDsToast(context: context, title: t.music.associateLyricFailed, status: DsStatus.danger);
      }
    }
  }

  /// Searches the source for another recording and takes its lyric.
  Future<void> _searchLyric(audio.MusicTrack track) async {
    final t = context.t;
    final candidate = await showAppDialog<audio.MusicTrack>(
      context: context,
      builder: (context) => _LyricSearchDialog(track: track),
    );
    if (candidate == null || !mounted) return;
    final ok = await ref.read(musicPlayerProvider.notifier).useLyricFrom(track, candidate);
    if (!mounted) return;
    showDsToast(
      context: context,
      title: ok ? t.music.lyricSearchApplied(title: candidate.title) : t.music.lyricSearchNoLyric,
      status: ok ? DsStatus.success : DsStatus.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final track = ref.watch(musicPlayerProvider.select((state) => state.track));
    final lyrics = ref.watch(musicLyricsSettingsProvider);
    final controller = ref.read(musicPlayerProvider.notifier);
    final hasLyricOverride = track != null && ref.watch(musicLyricOverridesProvider).containsKey(musicTrackKey(track));
    return DsMenuAnchor(
      semanticLabel: t.music.moreActions,
      items: [
        // The song's own verbs lead: they name the one track the stage is
        // showing, so they stand at the menu's top instead of behind a
        // group's door.
        if (track != null) ...[
          DsMenuItem(
            leading: const DsIcon(DsIcons.download),
            label: Text(t.music.download),
            onPressed: () => unawaited(downloadTrackWithToast(context, ref, track)),
          ),
          DsMenuItem(
            leading: const DsIcon(DsIcons.listMusic),
            label: Text(t.music.addToPlaylist),
            onPressed: () => unawaited(showAddToPlaylistDialog(context, ref, track)),
          ),
          if (!track.isLocal)
            DsMenuItem(
              leading: const DsIcon(DsIcons.arrowLeftRight),
              label: Text(t.music.toggleSource),
              onPressed: () => unawaited(showToggleSourceDialog(context, ref, track)),
            ),
          // The songs the platform holds close to this one — only when the
          // platform actually answers a relations read, so no source without
          // the endpoint gets a door that opens onto an apology.
          if (!track.isLocal && musicTrackRelationsIn(ref.watch(musicSourceListProvider), track.sourceId) != null)
            DsMenuItem(
              leading: const DsIcon(DsIcons.sparkles),
              label: Text(t.music.similarTracks),
              onPressed: () => openMusicSimilar(context, track: track),
            ),
          const DsMenuDivider(),
        ],
        // The words' own door: their sources and their clock. How they read
        // — the secondary lines, the size, the alignment, the desktop window
        // — is the bar's lyric settings.
        if (track != null)
          DsMenuItem.submenu(
            leading: const DsIcon(DsIcons.captions),
            label: Text(t.music.lyrics),
            submenu: [
              DsMenuItem(
                leading: const DsIcon(DsIcons.fileText),
                label: Text(t.music.exportLyric),
                onPressed: () => unawaited(_exportLyric(track)),
              ),
              DsMenuItem(
                leading: const DsIcon(DsIcons.fileMusic),
                label: Text(t.music.associateLyric),
                onPressed: () => unawaited(_associateLyric(track)),
              ),
              DsMenuItem(
                leading: const DsIcon(DsIcons.search),
                label: Text(t.music.lyricSearch),
                onPressed: () => unawaited(_searchLyric(track)),
              ),
              if (hasLyricOverride)
                DsMenuItem(
                  leading: const DsIcon(DsIcons.x),
                  label: Text(t.music.lyricOverrideRemove),
                  onPressed: () => unawaited(controller.clearLyricOverride(track)),
                ),
              const DsMenuDivider(),
              DsMenuItem.submenu(
                label: Text('${t.music.lyricOffset} · ${musicLyricOffsetLabel(t, lyrics.lyricOffsetMs)}'),
                submenu: [
                  for (final offset in _offsets)
                    DsMenuItem(
                      label: Text(musicLyricOffsetLabel(t, offset)),
                      checked: offset == lyrics.lyricOffsetMs,
                      onPressed: () => unawaited(controller.setLyricOffset(Duration(milliseconds: offset))),
                    ),
                  const DsMenuDivider(),
                  // Coarse to fine, one direction then the other — the same
                  // monotonic walk the preset steps above keep, so a quick
                  // two-tap nudge does not hop across the menu.
                  DsMenuItem(label: const Text('- 100ms'), onPressed: () => unawaited(_nudgeOffset(-100))),
                  DsMenuItem(label: const Text('- 10ms'), onPressed: () => unawaited(_nudgeOffset(-10))),
                  DsMenuItem(label: const Text('+ 10ms'), onPressed: () => unawaited(_nudgeOffset(10))),
                  DsMenuItem(label: const Text('+ 100ms'), onPressed: () => unawaited(_nudgeOffset(100))),
                ],
              ),
              DsMenuItem(
                leading: const DsIcon(DsIcons.arrowUpDown),
                label: Text(t.music.lyricSwapSecondary),
                checked: lyrics.swapLyricSecondary,
                checkRole: DsMenuCheckRole.checkbox,
                onPressed: () => unawaited(
                  ref
                      .read(musicLyricsSettingsProvider.notifier)
                      .setSwapLyricSecondary(value: !lyrics.swapLyricSecondary),
                ),
              ),
            ],
          ),
      ],
      builder: (context, controller, _) =>
          // The bar family's own glyph and ink: the more door the strips
          // carry, the menu hanging under it as before.
          PlayerBarButton(icon: DsIcons.ellipsis, label: t.music.moreActions, onPressed: controller.toggle),
    );
  }
}

/// The words' own quick settings, one popover the stage's corner carries:
/// the words' size, their translation and romanization, their alignment and
/// their clock — read and changed here, not on a trip to the settings page
/// the reference players also skip.
final class _LyricQuickSettings extends ConsumerWidget {
  const _LyricQuickSettings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final settings = ref.watch(musicLyricsSettingsProvider);
    final controller = ref.read(musicLyricsSettingsProvider.notifier);
    final caption = theme.typography.caption.copyWith(color: colors.textMuted);
    return DsPopover(
      semanticLabel: t.music.lyricDisplay,
      align: DsAlign.end,
      style: const DsPopoverStyle(width: 300),
      contentBuilder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s12,
        children: [
          // The words' size, a step either way and a reset — the same
          // arithmetic the settings row runs, kept beside the words it sizes.
          Row(
            spacing: DsSpace.s6,
            children: [
              Text(t.music.lyricFontScale, style: caption),
              const Spacer(),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.lyricFontSmaller,
                onPressed: settings.lyricFontScale <= 100
                    ? null
                    : () => unawaited(controller.setLyricFontScale(settings.lyricFontScale - 10)),
                icon: const DsIcon(DsIcons.minus),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 38),
                child: Text(
                  '${(settings.lyricFontScale / 100).toStringAsFixed(1)}×',
                  textAlign: TextAlign.center,
                  style: theme.typography.numeric(caption),
                ),
              ),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.lyricFontLarger,
                onPressed: settings.lyricFontScale >= 200
                    ? null
                    : () => unawaited(controller.setLyricFontScale(settings.lyricFontScale + 10)),
                icon: const DsIcon(DsIcons.plus),
              ),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.lyricFontReset,
                onPressed: settings.lyricFontScale == 100 ? null : () => unawaited(controller.setLyricFontScale(100)),
                icon: const DsIcon(DsIcons.rotateCcw),
              ),
            ],
          ),
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(child: Text(t.music.lyricTranslation, style: theme.typography.body)),
              DsSwitch(
                semanticLabel: t.music.lyricTranslation,
                value: settings.showTranslation,
                onChanged: (value) => unawaited(controller.setShowTranslation(value: value)),
              ),
            ],
          ),
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(child: Text(t.music.lyricRomanization, style: theme.typography.body)),
              DsSwitch(
                semanticLabel: t.music.lyricRomanization,
                value: settings.showRomanization,
                onChanged: (value) => unawaited(controller.setShowRomanization(value: value)),
              ),
            ],
          ),
          Text(t.music.lyricAlignment, style: caption),
          DsSegmentedControl<MusicLyricAlignment>(
            value: settings.lyricAlignment,
            semanticLabel: t.music.lyricAlignment,
            onChanged: (value) => unawaited(controller.setLyricAlignment(value)),
            segments: [
              for (final alignment in MusicLyricAlignment.values)
                DsSegment(value: alignment, label: Text(alignment.label(t))),
            ],
          ),
          // The clock, coarse here the way the words' own menu runs it: a
          // nudge either way and the reset, the settings row keeping the
          // fine steps.
          Row(
            spacing: DsSpace.s6,
            children: [
              Expanded(
                child: Text(
                  '${t.music.lyricOffset} · ${musicLyricOffsetLabel(t, settings.lyricOffsetMs)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: caption,
                ),
              ),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.lyricOffset,
                onPressed: () => unawaited(controller.setLyricOffsetMs(settings.lyricOffsetMs - 100)),
                icon: const DsIcon(DsIcons.minus),
              ),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.lyricOffsetReset,
                onPressed: settings.lyricOffsetMs == 0 ? null : () => unawaited(controller.setLyricOffsetMs(0)),
                icon: const DsIcon(DsIcons.rotateCcw),
              ),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.lyricOffset,
                onPressed: () => unawaited(controller.setLyricOffsetMs(settings.lyricOffsetMs + 100)),
                icon: const DsIcon(DsIcons.plus),
              ),
            ],
          ),
        ],
      ),
      builder: (context, popover, _) =>
          PlayerBarButton(icon: DsIcons.captions, label: t.music.lyricDisplay, onPressed: popover.toggle),
    );
  }
}

/// The lyric search dialog: a keyword, the source's matches, and the one the
/// viewer picks — lx-music's way of fixing a song whose lyric came from the
/// wrong recording.
final class _LyricSearchDialog extends ConsumerStatefulWidget {
  const _LyricSearchDialog({required this.track});

  final audio.MusicTrack track;

  @override
  ConsumerState<_LyricSearchDialog> createState() => _LyricSearchDialogState();
}

final class _LyricSearchDialogState extends ConsumerState<_LyricSearchDialog> {
  late final TextEditingController _field = TextEditingController(
    text: [widget.track.artist, widget.track.title].where((part) => part.isNotEmpty).join(' '),
  );
  List<audio.MusicTrack>? _results;
  String? _failure;
  bool _searching = false;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _field.text.trim();
    if (query.isEmpty || _searching) return;
    setState(() {
      _searching = true;
      _failure = null;
    });
    try {
      final results = await ref.read(musicPlayerProvider.notifier).searchLyricCandidates(query);
      if (!mounted) return;
      setState(() {
        _results = results;
        _searching = false;
      });
    } on Object catch (failure) {
      if (!mounted) return;
      setState(() {
        _failure = '$failure';
        _searching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final results = _results;
    return AppDialog(
      title: Text(t.music.lyricSearch),
      description: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s12,
        children: [
          Text(t.music.lyricSearchFor(title: widget.track.title)),
          Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: TvInputField(
                  controller: _field,
                  autofocus: true,
                  clearable: true,
                  placeholder: t.music.lyricSearchHint,
                  semanticLabel: t.music.lyricSearch,
                  onSubmitted: (_) => unawaited(_search()),
                ),
              ),
              DsButton(
                onPressed: _searching ? null : () => unawaited(_search()),
                child: Text(t.music.lyricSearchAction),
              ),
            ],
          ),
          SizedBox(
            height: 280,
            child: _searching
                ? const Center(child: DsSpinner())
                : _failure != null
                ? Center(
                    child: Text(
                      t.music.lyricSearchFailed(error: _failure!),
                      textAlign: TextAlign.center,
                      style: theme.typography.caption.copyWith(color: colors.danger.text),
                    ),
                  )
                : results == null
                ? Center(
                    child: Text(
                      t.music.lyricSearchHint,
                      textAlign: TextAlign.center,
                      style: theme.typography.caption.copyWith(color: colors.textSubtle),
                    ),
                  )
                : results.isEmpty
                ? Center(
                    child: Text(
                      t.music.lyricSearchEmpty,
                      textAlign: TextAlign.center,
                      style: theme.typography.caption.copyWith(color: colors.textSubtle),
                    ),
                  )
                : ListView(
                    children: [
                      DsListSection(
                        children: [
                          for (final song in results)
                            DsListRow(
                              leading: const DsIcon(DsIcons.fileMusic),
                              title: Text(song.title),
                              description: Text(
                                // The platform rides with the credits: a
                                // cross-source search answers with several
                                // sites' takes, and the pick names where the
                                // words will come from.
                                [
                                  song.artist,
                                  song.album,
                                  musicBrowseSourceLabel(ref, t, song.sourceId),
                                ].where((part) => part.isNotEmpty).join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              showChevron: true,
                              onPressed: () => Navigator.of(context).pop(song),
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
      ],
    );
  }
}
