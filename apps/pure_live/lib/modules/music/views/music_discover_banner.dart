import 'dart:async' show Timer, unawaited;
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:pure_live/app/background/glass/live_glass.dart' show kLiveGlassCoverFrostSigma;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/browse/browse/music_browse.dart' show MusicAlbum, musicNewAlbumsProvider;
import 'package:pure_live/modules/music/library/online_playlists/music_online_playlists.dart'
    show musicOnlineHotTagsProvider, musicOnlinePlaylistsProvider, musicPlaylistSortsProvider;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart'
    show MusicPlaylistInfo, MusicPlaylistPage;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceProvider;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/motion/pl_motion.dart';
import 'package:pure_live/shared/shared.dart' show LiveWindow;

/// One picture of the landing page's opening carousel: what it is called,
/// its cover, and where a press on it goes.
final class MusicBannerSlide {
  /// A slide named [title] whose cover lives at [imageUrl].
  const MusicBannerSlide({required this.title, required this.imageUrl, this.caption, this.onOpen});

  /// The slide's name — the playlist's, the record's.
  final String title;

  /// The cover's address; empty draws the tinted band alone.
  final String imageUrl;

  /// A quiet word above the name saying what it is — 歌单, 新碟.
  final String? caption;

  /// Where the slide goes.
  final VoidCallback? onOpen;
}

/// How many slides the carousel keeps: a handful of pictures, each holding
/// the stage long enough to be read.
const int kMusicBannerSlides = 5;

/// The desk banner's share of its width in height, and the band's floor and
/// ceiling: a band a quarter or so of its width tall, never a sliver and
/// never a poster.
const double _kBannerShare = 0.28;
const double _kBannerMinHeight = 180;
const double _kBannerMaxHeight = 300;

/// The width under which the band is a phone's card — 16:9, the shape a
/// thumb turns; from it up the band is a desk's, a share of its width.
const double _kBannerCardWidth = 480;

/// The band's height for the width it has.
double musicBannerHeightFor(double width) {
  if (width < _kBannerCardWidth) return width * 9 / 16;
  return math.min(_kBannerMaxHeight, math.max(_kBannerMinHeight, width * _kBannerShare));
}

/// The slide dots' own band under the picture (12 top gap + 20 hit row).
const double _kDotsHeight = DsSpace.s12 + 20;

/// Banner picture height including the viewer's text scale, so a 1.3x font
/// never overflows the fixed-height band. Used by both slide and skeleton.
double musicBannerLayoutHeight(BuildContext context, double width, bool wide) {
  return math.max(musicBannerHeightFor(width), MediaQuery.textScalerOf(context).scale(wide ? 204.0 : 184.0));
}

/// The landing page's opening lists: the source's own recommend feed, or —
/// for a source that answers that feed with an empty page (kuwo does) — the
/// first page of its first hot tag, the wall the plaza itself opens on. The
/// recommend feed's own failure stays a failure: only a page that came back
/// with nothing falls back.
///
/// Read it inside a build: it watches the feed it settles on.
AsyncValue<MusicPlaylistPage> watchMusicHomePlaylists(WidgetRef ref) {
  final recommended = ref.watch(musicOnlinePlaylistsProvider((tag: '', order: 'recommend', page: 1)));
  if (recommended.isLoading || recommended.hasError || (recommended.value?.items.isNotEmpty ?? false)) {
    return recommended;
  }
  // The platform's own pair: the chip shows the name, the page asks by id.
  final hot = ref.watch(musicOnlineHotTagsProvider).value;
  final tag = hot?.where((tag) => tag.name.trim().isNotEmpty && tag.id.isNotEmpty).firstOrNull?.id;
  if (tag == null) return recommended;
  final order = ref.watch(musicPlaylistSortsProvider).firstOrNull?.id ?? '';
  return ref.watch(musicOnlinePlaylistsProvider((tag: tag, order: order, page: 1)));
}

/// The landing page's opening picture: a carousel of the day's records — the
/// source's newest albums and its recommended playlists — each one a cover
/// blown up and frosted into a band with the record set in front of it and
/// its name beside. The band turns by itself while nobody is reading it: a
/// pointer resting on it or a focus standing in it holds the slide, a
/// hidden branch stops the turning, and reduce motion leaves it still.
final class MusicDiscoverBanner extends StatefulWidget {
  /// Turns through [slides].
  const MusicDiscoverBanner({required this.slides, super.key});

  /// The pictures, in turn order; the first [kMusicBannerSlides] are kept.
  final List<MusicBannerSlide> slides;

  @override
  State<MusicDiscoverBanner> createState() => _MusicDiscoverBannerState();
}

final class _MusicDiscoverBannerState extends State<MusicDiscoverBanner> {
  late final PageController _pages = PageController();
  Timer? _dwell;

  /// The slide on show.
  int _index = 0;

  /// Whether the pointer rests on the band, and whether a focus stands in it.
  bool _pointerResting = false;
  bool _focusInside = false;

  /// The theme's reduce-motion word and the branch's visibility, refreshed
  /// on dependency changes: the schedule below reads them.
  bool _reduced = false;
  bool _tickerOn = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = DsTheme.motionOf(context).reduced;
    _tickerOn = TickerMode.valuesOf(context).enabled;
    _schedule();
  }

  @override
  void didUpdateWidget(MusicDiscoverBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slides.length != widget.slides.length) {
      _index = 0;
      _schedule();
    }
  }

  @override
  void dispose() {
    _dwell?.cancel();
    _pages.dispose();
    super.dispose();
  }

  /// Arms the turn to the next slide — only while there is a next one, motion
  /// is allowed, the band is on a visible branch, and nobody is reading it.
  /// A dwell that outlived its slide is retired first, so a hand that holds
  /// the band never stacks turns behind it.
  void _schedule() {
    _dwell?.cancel();
    _dwell = null;
    if (widget.slides.length < 2 || _reduced || !_tickerOn || _pointerResting || _focusInside) return;
    _dwell = Timer(PlLoops.bannerDwell, _advance);
  }

  void _advance() {
    if (!mounted || !_pages.hasClients) return;
    final motion = PlMotion.of(context);
    final next = (_index + 1) % widget.slides.length;
    unawaited(
      _pages.animateToPage(next, duration: motion.move, curve: motion.moveCurve).whenComplete(() {
        if (mounted) _schedule();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final slides = widget.slides.take(kMusicBannerSlides).toList();
    if (slides.isEmpty) return const SizedBox.shrink();
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final motion = DsTheme.of(context).motion;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final wide = width >= LiveWindow.expanded;
        return MouseRegion(
          onEnter: (_) {
            _pointerResting = true;
            _schedule();
          },
          onExit: (_) {
            _pointerResting = false;
            _schedule();
          },
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onFocusChange: (focused) {
              _focusInside = focused;
              _schedule();
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: musicBannerLayoutHeight(context, width, wide),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(theme.radii.card),
                    child: PageView.builder(
                      controller: _pages,
                      padEnds: false,
                      itemCount: slides.length,
                      onPageChanged: (index) {
                        setState(() => _index = index);
                        _schedule();
                      },
                      itemBuilder: (context, index) => _Slide(slide: slides[index], wide: wide),
                    ),
                  ),
                ),
                if (slides.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: DsSpace.s12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: DsSpace.s6,
                      children: [
                        for (final (index, _) in slides.indexed)
                          DsPressable(
                            onPressed: () =>
                                _pages.animateToPage(index, duration: motion.moveDuration, curve: motion.moveCurve),
                            semanticLabel: context.t.music.discoverBannerSlide(count: index + 1),
                            minTapTarget: 20,
                            builder: (context, states, _) => DsFocusRing(
                              focused: states.contains(WidgetState.focused),
                              borderRadius: BorderRadius.circular(DsRadii.pill),
                              child: SizedBox(
                                width: index == _index ? DsSpace.s24 : DsSpace.s20,
                                height: 20,
                                child: Center(
                                  child: AnimatedContainer(
                                    duration: motion.toneDuration,
                                    curve: motion.toneCurve,
                                    width: index == _index ? DsSpace.s16 : DsSpace.s6,
                                    height: DsSpace.s6,
                                    decoration: BoxDecoration(
                                      color: index == _index ? colors.accent : colors.textSubtle.withValues(alpha: 0.45),
                                      borderRadius: BorderRadius.circular(DsRadii.pill),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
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

/// The band's place while its pictures are still coming: a shimmer of the
/// band's own height, so the landing page does not grow the banner under the
/// viewer's eye.
final class _BannerPlaceholder extends StatelessWidget {
  const _BannerPlaceholder();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final wide = width >= LiveWindow.expanded;
        return SizedBox(
          height: musicBannerLayoutHeight(context, width, wide) + _kDotsHeight,
          child: const DsSkeleton.block(height: double.infinity),
        );
      },
    );
  }
}

/// One slide: its cover blown up and frosted into the whole band, the page's
/// canvas washed across it so the words hold, the record itself set in front
/// of the frost on a desk, and the name beside it.
final class _Slide extends StatelessWidget {
  const _Slide({required this.slide, required this.wide});

  final MusicBannerSlide slide;

  /// Whether the band has the desk's width, where the record sits beside its
  /// name; a phone's band keeps the frost and the words alone.
  final bool wide;

  /// The record set in front of the frost.
  static const double _coverSide = 144;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final image = slide.imageUrl.trim().isEmpty
        ? null
        : cachedImage(slide.imageUrl, policy: ImageCachePolicies.albumCover);
    return DsPressable(
      onPressed: slide.onOpen,
      semanticLabel: slide.title,
      builder: (context, states, _) {
        // Focus lights the open word as well: the module's hovered||focused
        // rule, so a keyboard walk sees the same door a pointer does.
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(child: ColoredBox(color: colors.surface)),
            if (image != null)
              Positioned.fill(
                child: ClipRect(
                  child: RepaintBoundary(
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(
                        sigmaX: kLiveGlassCoverFrostSigma,
                        sigmaY: kLiveGlassCoverFrostSigma,
                      ),
                      child: Transform.scale(
                        scale: 1.3,
                        child: Image(
                          image: image,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            // The canvas wash: heavy where the words stand, light where the
            // record does.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [
                      colors.canvas.withValues(alpha: 0.9),
                      colors.canvas.withValues(alpha: 0.62),
                      colors.canvas.withValues(alpha: 0.18),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(DsSpace.s24, DsSpace.s20, DsSpace.s24, DsSpace.s20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: DsSpace.s6,
                      children: [
                        if (slide.caption case final caption?)
                          Text(caption, style: theme.typography.overline.copyWith(color: colors.accentText)),
                        Text(
                          slide.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.title.copyWith(color: colors.text),
                        ),
                        Text(
                          context.t.music.discoverBannerOpen,
                          style: theme.typography.label.copyWith(color: lit ? colors.accentText : colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  if (image != null && wide) ...[
                    const SizedBox(width: DsSpace.s24),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(theme.radii.card),
                        boxShadow: [
                          BoxShadow(
                            color: colors.overlay,
                            blurRadius: DsSpace.s24,
                            offset: const Offset(0, DsSpace.s8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(theme.radii.card),
                        child: DsImage(
                          image: image,
                          width: _coverSide,
                          height: _coverSide,
                          fallback: const SizedBox.square(dimension: _coverSide),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The landing page's slides, read off the active source: its newest records
/// and its recommended playlists, taken in turn so the band shows a record
/// and a list, a record and a list. While either hand is still coming the
/// band holds its place; a source with neither has no band, and the page
/// opens on its shelves.
final class MusicDiscoverBannerFeed extends ConsumerWidget {
  /// Reads the source's newest records and playlists.
  const MusicDiscoverBannerFeed({required this.onOpenPlaylist, super.key});

  /// Where a playlist's slide goes.
  final ValueChanged<MusicPlaylistInfo> onOpenPlaylist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final albumsAnswer = ref.watch(musicNewAlbumsProvider);
    final playlistsAnswer = watchMusicHomePlaylists(ref);
    final albums = albumsAnswer.value ?? const <MusicAlbum>[];
    final playlists = playlistsAnswer.value?.items ?? const <MusicPlaylistInfo>[];
    final sourceId = ref.watch(musicSourceProvider.select((source) => source.id));
    final slides = <MusicBannerSlide>[];
    for (var index = 0; index < kMusicBannerSlides * 2 && slides.length < kMusicBannerSlides; index++) {
      if (index.isEven && index ~/ 2 < albums.length) {
        final album = albums[index ~/ 2];
        slides.add(
          MusicBannerSlide(
            title: album.name,
            imageUrl: album.coverUri?.toString() ?? '',
            caption: t.music.discoverNewAlbums,
            onOpen: () => unawaited(context.push(RouteNames.musicAlbumFor(sourceId, album.id))),
          ),
        );
      } else if (index.isOdd && index ~/ 2 < playlists.length) {
        final info = playlists[index ~/ 2];
        slides.add(
          MusicBannerSlide(
            title: info.name,
            imageUrl: info.cover,
            caption: t.music.discoverPlaylists,
            onOpen: () => onOpenPlaylist(info),
          ),
        );
      }
    }
    if (slides.isEmpty) {
      final loading = albumsAnswer.isLoading || playlistsAnswer.isLoading;
      return loading ? const _BannerPlaceholder() : const SizedBox.shrink();
    }
    return MusicDiscoverBanner(slides: slides);
  }
}
