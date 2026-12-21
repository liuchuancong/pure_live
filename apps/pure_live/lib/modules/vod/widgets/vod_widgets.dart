import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/cards/vod_card_settings.dart';
import 'package:pure_live/modules/vod/widgets/vod_preview.dart';
import 'package:pure_live/shared/shared.dart';

/// "12:34" or "1:02:03" for a video's length.
String vodDurationText(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$minutes:$seconds' : '${duration.inMinutes}:$seconds';
}

/// A history row's moment, at the end of its title line: the clock alone under
/// a head that already names the day, the date with it once the list runs
/// across more than one day.
String vodWatchStamp(DateTime time, {required bool namedDay}) {
  String two(int value) => value.toString().padLeft(2, '0');
  final clock = '${two(time.hour)}:${two(time.minute)}';
  return namedDay ? clock : '${vodDateText(time)} $clock';
}

/// A posting time as `MM-DD`, or `YYYY-MM-DD` once the year differs.
String vodDateText(DateTime time, {DateTime? now}) {
  String two(int value) => value.toString().padLeft(2, '0');
  final today = now ?? DateTime.now();
  final date = '${two(time.month)}-${two(time.day)}';
  return time.year == today.year ? date : '${time.year}-$date';
}

/// Why a vod picture stops early: the source served the members' preview cut
/// instead of the whole episode, and the page says so where the answer
/// landed — the length the source named when it named one, the plain fact
/// when it did not.
final class VodPreviewAlert extends StatelessWidget {
  /// The alert for [length] — the served preview's own reading, or null
  /// when only the verdict is known.
  const VodPreviewAlert({required this.length, super.key});

  /// The preview cut's length, from the play answer's own `timelength`.
  final Duration? length;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return DsAlert(
      status: DsStatus.warning,
      title: Text(t.vod.previewTitle),
      description: Text(length == null ? t.vod.previewPlain : t.vod.previewNotice(time: vodDurationText(length!))),
    );
  }
}

/// The information area under a vod card's cover: the uploader's picture at
/// its start with the name and the uploader beside it, the same block the
/// live module's room card keeps — one measure for both stations' tiles.
const double kVodCardInfoExtent = 56;

/// The information area under a season card's poster: room for a two-line
/// title and the state line under it, at least this tall so the posters of a
/// row share a baseline at normal text size. Large text may grow the block;
/// the poster takes the height left.
const double kVodSeasonCardInfoExtent = 76;

/// The season tile's baseline width over height — the measure every poster
/// wall of the station pages by. At the normal information height the figure
/// keeps the poster itself near the station's 3:4 once the name block is paid
/// for; larger text grows the information block and leaves less poster height.
const double kVodSeasonTileAspect = 0.56;

/// The widest a season poster gets. The browse feed's 340 ceiling is a
/// landscape card's ceiling: a poster tile at 0.56 asks 607 pixels of height
/// there — one poster the height of a phone screen, four to a row, and the
/// wall stops being a wall. The station's poster shelf reads in narrow
/// tiles; the wall measures itself in them.
const double kVodPosterCardWidth = 176;

/// The narrowest a poster tile may get: the share a row of
/// [kVodPosterCardWidth] tiles leaves when the window cannot pay another
/// whole one. Below it the row takes a column back rather than thinning
/// the posters into slivers.
const double kVodPosterMinWidth = 140;

/// The columns a poster wall of [content] pixels takes: as many tiles of
/// [kVodPosterCardWidth] as the row holds, less one when that would thin
/// them past [kVodPosterMinWidth]; the viewer's [pinned] count raises the
/// total when it asks for more columns. 0 — no pin — leaves the width to
/// say.
int vodPosterColumns(double content, {double spacing = DsSpace.s16, int pinned = 0}) {
  if (content <= 0) return 1;
  double width(int columns) => (content - spacing * (columns - 1)) / columns;
  var columns = math.max(1, ((content + spacing) / (kVodPosterCardWidth + spacing)).ceil());
  if (columns > 1 && width(columns) < kVodPosterMinWidth) columns--;
  if (pinned > columns) {
    final fits = math.max(1, ((content + spacing) / (kVodPosterMinWidth + spacing)).floor());
    columns = math.max(columns, math.min(pinned, fits));
  }
  return math.max(1, columns);
}

/// The card width a poster wall of [content] pixels gives itself: one even
/// share of the row at the columns [vodPosterColumns] counts — the number a
/// card grid hands its delegate as its own measure.
double vodPosterExtentForWidth(double content, {double spacing = DsSpace.s16, int pinned = 0}) => content <= 0
    ? kVodPosterCardWidth
    : columnExtentForWidth(content, vodPosterColumns(content, spacing: spacing, pinned: pinned), spacing);

/// The user row's baseline extent: the name, the two signature lines and
/// the wrapped figures keep it at least this tall; CardGrid scales it with
/// the viewer's text.
const double kVodUserRowExtent = 104;

/// Keeps the name, two signature lines and a wrapped pair of figures inside the grid row.
/// CardGrid applies the system text scale once to this typography budget.
double vodUserRowExtent(BuildContext context) {
  final typography = DsTheme.of(context).typography;
  double line(TextStyle style) => (style.fontSize ?? 12) * (style.height ?? 1.2);
  final name = line(typography.body);
  final caption = line(typography.caption);
  return math.max(kVodUserRowExtent, DsSpace.s12 * 2 + name + caption * 4 + DsSpace.s4 * 3);
}

/// A centered page state that remains reachable in short windows and at large text sizes.
final class VodStatePane extends StatelessWidget {
  const VodStatePane({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(DsSpace.s24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: math.max(0, constraints.maxHeight - DsSpace.s48)),
          child: Center(
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: child),
          ),
        ),
      ),
    );
  }
}

/// The mark an uploader's spot falls back to when the source carried no
/// face: a quiet person glyph on the field ink. It keeps the row's rhythm —
/// the same diameter [DsAvatar] draws at [size] — without a letter standing
/// in for a picture that never existed. [semanticLabel] names the uploader
/// the spot belongs to, the way the face's avatar would.
final class VodUploaderMark extends StatelessWidget {
  /// The faceless uploader's mark at [size].
  const VodUploaderMark({required this.size, this.semanticLabel, super.key});

  /// The mark's scale, the avatar's own.
  final DsSize size;

  /// Who the spot names, for the screen readers.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final diameter = switch (size) {
      DsSize.xs => 24.0,
      DsSize.sm => 32.0,
      DsSize.md => 40.0,
      DsSize.lg => 48.0,
    };
    return Semantics(
      label: semanticLabel,
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(color: colors.field, shape: BoxShape.circle),
        child: Center(child: DsIcon(DsIcons.circleUser, size: diameter * 5 / 12, color: colors.textSubtle)),
      ),
    );
  }
}

/// The door a folded rail leaves at the stage's end edge: a narrow upright
/// tab, the room's immersive drawer door read on the detail pages. The
/// chevron points the way the rail will come back from; [label] names it —
/// the archive's related list, the season's episode ladder.
final class VodRailDoor extends StatelessWidget {
  const VodRailDoor({required this.label, required this.onOpen, this.focusNode, super.key});

  /// The door's word, tooltip and upright caption.
  final String label;

  /// Opens the rail.
  final VoidCallback onOpen;

  /// The focus slot restored to after the open rail folds away.
  final FocusNode? focusNode;

  /// The upright caption's width: the caption's own line height, and never
  /// narrower than a chevron.
  static double _captionWidthOf(BuildContext context) {
    final caption = DsTheme.of(context).typography.caption;
    final captionLine = AdaptiveLayoutScope.textScalerOf(context)
        .scale((caption.fontSize ?? 12) * (caption.height ?? 1.2));
    return math.max<double>(28, captionLine);
  }

  /// The door's width — for a layout that seats a folded rail's door in its
  /// own column instead of over the content's end edge.
  static double widthOf(BuildContext context) => math.max<double>(44, _captionWidthOf(context) + DsSpace.s16);

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final captionWidth = _captionWidthOf(context);
    return PositionedDirectional(
      top: 0,
      bottom: 0,
      end: 0,
      child: DsTooltip(
        message: label,
        excludeFromSemantics: true,
        child: DsPressable(
          onPressed: onOpen,
          focusNode: focusNode,
          semanticLabel: label,
          expanded: false,
          minTapTarget: 44,
          builder: (context, states, child) {
            final hovered = states.contains(WidgetState.hovered);
            return DsFocusRing(
              focused: states.contains(WidgetState.focused),
                    child: SizedBox(
                      width: widthOf(context),
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                  child: AnimatedContainer(
                    duration: PlMotion.of(context).tone,
                    curve: PlMotion.of(context).toneCurve,
                    decoration: BoxDecoration(
                      color: (hovered ? colors.hover : colors.surface).withValues(alpha: 0.94),
                      borderRadius: const BorderRadiusDirectional.horizontal(start: Radius.circular(10)),
                      border: BorderDirectional(
                        start: BorderSide(color: hovered ? colors.accent.withValues(alpha: 0.45) : colors.border),
                        top: BorderSide(color: colors.border),
                        bottom: BorderSide(color: colors.border),
                      ),
                    ),
                    child: SizedBox(
                      width: captionWidth,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: DsSpace.s8,
                        children: [
                          DsIcon(
                            DsIcons.chevronLeft,
                            size: theme.sizes.iconSm,
                            color: hovered ? colors.accent : colors.textMuted,
                          ),
                          // The rotated label's length is this Column's main
                          // axis: a child left unbounded would overflow the
                          // door at huge text scales instead of ellipsizing
                          // here (the rotated Text's own cap only governs
                          // its width — the length rides the parent).
                          Flexible(
                            child: RotatedBox(
                              quarterTurns: 1,
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                softWrap: false,
                                style: theme.typography.caption.copyWith(
                                  color: hovered ? colors.text : colors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The detail pages' blurb, folded to [maxLines] until the viewer asks for
/// the rest: the 展开 verb only appears when the words actually run past the
/// fold, measured the same way on both pages so neither invents its own.
final class VodFoldedText extends StatefulWidget {
  const VodFoldedText({required this.text, this.maxLines = 6, super.key});

  /// The blurb's words.
  final String text;

  /// The lines the fold holds; the archive keeps six, the season two.
  final int maxLines;

  @override
  State<VodFoldedText> createState() => _VodFoldedTextState();
}

final class _VodFoldedTextState extends State<VodFoldedText> {
  bool _expanded = false;

  @override
  void didUpdateWidget(covariant VodFoldedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.maxLines != widget.maxLines) {
      _expanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final style = DsTheme.of(context).typography.body.copyWith(color: colors.textMuted);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: widget.maxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();
        if (!overflows) return Text(widget.text, style: style);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsSpace.s4,
          children: [
            AnimatedSize(
              // An expand/collapse is a size change, but desen_ui's own
              // accordion draws it on the tone spring — a bouncing text
              // block reads as wobble, so the no-bounce spring wins.
              duration: PlMotion.of(context).tone,
              curve: PlMotion.of(context).toneCurve,
              alignment: AlignmentDirectional.topStart,
              child: Text(
                widget.text,
                maxLines: _expanded ? null : widget.maxLines,
                overflow: _expanded ? null : TextOverflow.ellipsis,
                style: style,
              ),
            ),
            DsButton(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticExpanded: _expanded,
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(_expanded ? t.common.collapse : t.common.expand),
            ),
          ],
        );
      },
    );
  }
}

/// The list form's tile height: the design the row draws within — avatar,
/// two title lines and the figures line, centred in the tile the way the
/// room card's list row rides its own. CardGrid scales it with the
/// viewer's text.
const double kVodCardListDesignHeight = 88;

/// The season list row's own tile height: a step over the video row's, so
/// the poster thumb keeps its portrait shape at a readable width and the
/// synopsis line fits under the figures — the design's full stack (a
/// two-line name at ~21 a line, the figures line and the synopsis line at
/// ~17 each, two s4 gaps) needs ~84, so the tile leaves an s4 headroom.
/// Season walls are tabs of their own, so the two rows' heights never
/// share a viewport.
const double kVodSeasonListDesignHeight = 104;

/// One Bilibili archive as a card in a browse or search grid, drawn in the
/// live module's card language so the two stations read as one design: the
/// counts sit on the cover's foot as dark capsules, the length closes the
/// foot in the same shape, and beneath the cover the uploader's picture leads
/// a one-line title with the uploader under it. The whole card is one press
/// target. Which of those pieces appears is the card visibility setting's to
/// say; the title is not one of them.
/// [listRow] draws the list layout's row instead of the grid's cover card —
/// the room card's two fixed designs, one card.
final class VodVideoCard extends ConsumerStatefulWidget {
  /// The card for [video]; [onOpen] opens its page. [preview] true plays the
  /// archive on its cover while a pointer rests on the card. [rank] is the
  /// board's 1-based position, shown over the cover where a wall ranks.
  /// [listRow] draws the list layout's row instead of the grid's cover card
  /// — the room card's two fixed designs, one card — and [trailing] is the
  /// row's own end control (the collection's tick), a list-form slot.
  /// [menuBuilder] is the grid tile's corner menu (the cover card's ⋮), the
  /// list form keeping its verbs on [trailing] instead.
  const VodVideoCard({
    required this.video,
    this.onOpen,
    this.rank,
    this.preview = false,
    this.listRow = false,
    this.trailing,
    this.menuBuilder,
    super.key,
  });

  /// The archive shown.
  final VodVideo video;

  /// Opens the archive; null leaves the card inert.
  final VoidCallback? onOpen;

  /// A 1-based ranking position, shown over the cover when this is a board.
  final int? rank;

  /// Whether resting a pointer on the card plays the archive on its cover.
  final bool preview;

  /// Whether this is the feed's list layout, not its grid.
  final bool listRow;

  /// The row's end control; a list-form-only slot (a grid tile has no row to
  /// end).
  final Widget? trailing;

  /// The grid tile's corner menu, built at the cover's top-end corner — the
  /// cover card's ⋮ slot ([MusicCoverCardMenu] is the usual builder). Null
  /// draws nothing; the menu rides the tile, so it opens above the cover
  /// without waking the pressable under it.
  final WidgetBuilder? menuBuilder;

  @override
  ConsumerState<VodVideoCard> createState() => _VodVideoCardState();
}

final class _VodVideoCardState extends ConsumerState<VodVideoCard> with CoverPreviewDwell<VodVideoCard> {
  /// The card's own interaction states, observed through the pressable: the
  /// preview's dwell rides them, a press rebuilds nothing.
  final WidgetStatesController _states = WidgetStatesController();

  @override
  bool get coverPreviewEnabled => widget.preview && !widget.listRow;

  @override
  Widget buildCoverPreview() => VodVideoPreview(video: widget.video);

  @override
  void initState() {
    super.initState();
    _states.addListener(_onStates);
  }

  void _onStates() => syncCoverPreview(_states.value);

  @override
  void dispose() {
    _states.removeListener(_onStates);
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final onOpen = widget.onOpen;
    final rank = widget.rank;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final t = context.t;
    final visibility = ref.watch(vodCardSettingsProvider);
    final count = video.playCount;
    final plays = !visibility.shows(VodCardElement.plays) || count == null || count <= 0
        ? ''
        : AudienceFormat.format(count);
    final uploaderName = (video.uploader ?? '').trim();
    final uploader = visibility.shows(VodCardElement.uploader) ? uploaderName : '';
    final avatarUrl = (video.uploaderAvatar ?? '').trim();
    final danmaku = switch (video.danmakuCount) {
      final value? when value > 0 && visibility.shows(VodCardElement.danmaku) => AudienceFormat.format(value),
      _ => '',
    };
    final showsDuration = visibility.shows(VodCardElement.duration) && video.duration != null;
    final semanticLabel = [
      video.title,
      if (uploader.isNotEmpty) uploader,
      if (plays.isNotEmpty) '${t.vod.views} $plays',
      if (danmaku.isNotEmpty) '${t.vod.danmaku} $danmaku',
      if (showsDuration) '${t.vod.duration} ${vodDurationText(video.duration!)}',
      if (rank != null) '#$rank',
    ].join(', ');
    if (widget.listRow) {
      return _VodListRow(
        title: video.title,
        uploader: uploader,
        avatarUrl: avatarUrl,
        plays: plays,
        danmaku: danmaku,
        showsAvatar: visibility.shows(VodCardElement.avatar),
        showsUploader: visibility.shows(VodCardElement.uploader),
        trailing: widget.trailing,
        onOpen: onOpen,
        semanticLabel: semanticLabel,
      );
    }
    return DsCard(
      onPressed: onOpen,
      semanticLabel: semanticLabel,
      statesController: _states,
      style: DsCardStyle(
        padding: EdgeInsets.zero,
        hovered: DsCardStyle(
          background: colors.hover,
          // The lift reads its ink from the theme's own overlay token, the
          // way the bilimusic playlist's cards do — a constant black is a
          // light-theme answer hanging under a dark card.
          shadows: [DsShadow(color: colors.overlay, blur: DsSpace.s20, offset: const Offset(0, DsSpace.s6))],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(theme.radii.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ListenableBuilder(
                    listenable: _states,
                    builder: (context, child) => AnimatedScale(
                      scale: _states.value.contains(WidgetState.hovered) ? 1.03 : 1.0,
                      duration: PlMotion.of(context).move,
                      curve: PlMotion.of(context).moveCurve,
                      child: child,
                    ),
                    child: vodCover(video, context),
                  ),
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(decoration: BoxDecoration(gradient: kRoomCoverScrim)),
                    ),
                  ),
                  Positioned.fill(
                    child: AnimatedSwitcher(
                      duration: PlMotion.of(context).crossfade,
                      switchInCurve: PlMotion.of(context).fadeCurve,
                      switchOutCurve: PlMotion.of(context).fadeOutCurve,
                      child: coverPreviewing ? buildCoverPreview() : const SizedBox.shrink(),
                    ),
                  ),
                  if (rank != null)
                    PositionedDirectional(
                      top: DsSpace.s8,
                      start: DsSpace.s8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s3),
                        decoration: DsBoxDecoration(
                          color: colors.accent,
                          borderRadius: BorderRadius.circular(theme.radii.control(22)),
                        ),
                        child: Text(
                          '$rank',
                          style: theme.typography.numeric(
                            theme.typography.caption.copyWith(color: colors.onAccent, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                  // The tile's own corner verb, the cover card's ⋮: a dark
                  // glass circle legible on bright and dark covers alike,
                  // standing where the rank badge never reaches.
                  if (widget.menuBuilder != null)
                    PositionedDirectional(
                      top: DsSpace.s8,
                      end: DsSpace.s8,
                      child: Builder(builder: widget.menuBuilder!),
                    ),
                  // The cover's corner ink, worn the way the live module's
                  // card wears it: the counts in dark capsules at the foot's
                  // start, the length closing the foot in its own capsule.
                  // Hidden pieces leave their slot, and with all three hidden
                  // the row is not drawn at all.
                  if (plays.isNotEmpty || danmaku.isNotEmpty || showsDuration)
                    PositionedDirectional(
                      start: DsSpace.s8,
                      end: DsSpace.s8,
                      bottom: DsSpace.s8,
                      child: LayoutBuilder(
                        builder: (context, constraints) => Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: DsSpace.s6,
                                runSpacing: DsSpace.s3,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (plays.isNotEmpty)
                                    _CoverChip(icon: DsIcons.play, label: plays)
                                  else if (danmaku.isNotEmpty)
                                    _CoverChip(icon: DsIcons.captions, label: danmaku),
                                ],
                              ),
                            ),
                            if (showsDuration)
                              ConstrainedBox(
                                constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.45),
                                child: _VodDurationBadge(duration: video.duration!),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // The information area, in the live card's shape: the uploader's
            // picture at its start, then the name and the uploader aligned
            // beside it, both beginning at the same edge.
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s8),
                child: Row(
                  spacing: DsSpace.s8,
                  children: [
                    if (visibility.shows(VodCardElement.avatar))
                      if (avatarUrl.isEmpty)
                        VodUploaderMark(
                          size: DsSize.md,
                          semanticLabel: uploaderName.isEmpty ? video.title : uploaderName,
                        )
                      else
                        DsAvatar(
                          // A face that fails to load falls back to the
                          // name's own initials — the source did carry a
                          // picture, so the name stands in for it, not
                          // the role.
                          initials: uploaderName.isEmpty ? null : avatarInitials(uploaderName),
                          image: cachedImage(avatarUrl, policy: ImageCachePolicies.avatar),
                          size: DsSize.md,
                          semanticLabel: uploaderName.isEmpty ? video.title : uploaderName,
                        ),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: DsSpace.s3,
                        children: [
                          Text(
                            video.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.bodyStrong.copyWith(color: colors.text),
                          ),
                          if (uploader.isNotEmpty)
                            Text(
                              uploader,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.textMuted),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The cover, or the theme's stand-in.
Widget vodCover(VodVideo video, BuildContext context) {
  final fallback = CoverFallback(title: video.title, padding: const EdgeInsets.all(DsSpace.s8));
  final url = video.coverUrl;
  if (url == null || url.isEmpty) return fallback;
  return DsImage(
    image: cachedImage(url, policy: ImageCachePolicies.videoCover),
    aspectRatio: 16 / 9,
    semanticLabel: video.title,
    fallback: fallback,
  );
}

/// The word a subtitle track reads as: the station's display name, else its
/// language code, else the generic word. The bar's pill and the panel's
/// option line keep the same rule, so one choice reads the same on both
/// surfaces (auto captions often carry a code with no name).
String vodSubtitleTrackLabel(VodSubtitleTrack? track, String generic) => track == null
    ? generic
    : track.languageName.isNotEmpty
    ? track.languageName
    : track.language.isNotEmpty
    ? track.language
    : generic;

/// The archive card's list form, the room card's list row redrawn for the
/// station: the uploader's avatar leads, the words and the figures follow,
/// and no cover takes the tile — at the card wall's own width a cover-left
/// row cannot both fill its height and keep its words readable, and the
/// live module's walls already answered the same question with this shape.
/// The tile's height comes from the feed ([kVodCardListDesignHeight]); the
/// row centres in it.
final class _VodListRow extends StatelessWidget {
  const _VodListRow({
    required this.title,
    required this.uploader,
    required this.avatarUrl,
    required this.plays,
    required this.danmaku,
    required this.showsAvatar,
    required this.showsUploader,
    required this.semanticLabel,
    this.trailing,
    this.onOpen,
  });

  final String title;
  final String uploader;
  final String avatarUrl;
  final String plays;
  final String danmaku;
  final bool showsAvatar;
  final bool showsUploader;
  final String semanticLabel;
  final Widget? trailing;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final canShowUploader = showsUploader && uploader.isNotEmpty;
    final hasMeta = canShowUploader || plays.isNotEmpty || danmaku.isNotEmpty;
    // The avatar's label names what its initials stand for, but only when
    // the same words are not already a line beside it (the room row's rule).
    final avatarLabel = showsUploader ? null : (title.isEmpty ? uploader : title);
    return DsCard(
      onPressed: onOpen,
      semanticLabel: semanticLabel,
      style: const DsCardStyle(padding: EdgeInsets.zero),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16, vertical: DsSpace.s8),
          child: Row(
            spacing: DsSpace.s12,
            children: [
              if (showsAvatar)
                if (avatarUrl.isEmpty)
                  VodUploaderMark(size: DsSize.lg, semanticLabel: avatarLabel)
                else
                  DsAvatar(
                    initials: uploader.isEmpty ? null : avatarInitials(uploader),
                    image: cachedImage(avatarUrl, policy: ImageCachePolicies.avatar),
                    size: DsSize.lg,
                    toneIndex: uploader.isEmpty ? null : DsAvatar.toneFor(uploader),
                    semanticLabel: avatarLabel,
                  ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s4,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.bodyStrong.copyWith(color: colors.text),
                    ),
                    if (hasMeta) _VodRowMeta(note: canShowUploader ? uploader : '', plays: plays, danmaku: danmaku),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// The season card's list form: the poster rides as the row's thumb — a 3:4
/// portrait crop at the tile's height, wide enough to read — and beside it
/// the name, the figures line (score, state, plays) and one line of the
/// synopsis the answer carries. The tile's height comes from the feed
/// ([kVodSeasonListDesignHeight]); the row centres in it.
final class _VodSeasonListRow extends StatelessWidget {
  const _VodSeasonListRow({
    required this.title,
    required this.score,
    required this.state,
    required this.plays,
    required this.evaluate,
    required this.coverUrl,
    required this.semanticLabel,
    this.onOpen,
  });

  final String title;
  final String score;
  final String state;

  /// The formatted play count; empty leaves it out.
  final String plays;

  /// The synopsis' first line; empty leaves it out.
  final String evaluate;
  final String? coverUrl;
  final String semanticLabel;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final fallback = CoverFallback(title: title, padding: const EdgeInsets.all(DsSpace.s8));
    final cover = coverUrl;
    // The thumb stands in the row the avatar stands in the room row: the
    // tile's height less its own padding, cropped to a 3:4 portrait so the
    // poster reads wider than its native sliver.
    const thumbHeight = kVodSeasonListDesignHeight - DsSpace.s8 * 2;
    final showsScore = score.isNotEmpty;
    final showsState = state.isNotEmpty;
    final showsPlays = plays.isNotEmpty;
    final showsFigures = showsScore || showsState || showsPlays;
    final caption = theme.typography.caption.copyWith(color: colors.textMuted);
    return DsCard(
      onPressed: onOpen,
      semanticLabel: semanticLabel,
      style: const DsCardStyle(padding: EdgeInsets.zero),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16, vertical: DsSpace.s8),
          child: Row(
            spacing: DsSpace.s12,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(theme.radii.nested(theme.radii.card, DsSpace.s8)),
                child: SizedBox(
                  height: thumbHeight,
                  width: thumbHeight * 3 / 4,
                  child: DsImage(
                    image: cover == null || cover.isEmpty
                        ? null
                        : cachedImage(cover, policy: ImageCachePolicies.videoCover),
                    // The thumb's own box reservation: the portrait shape the
                    // SizedBox above pins, declared at the component.
                    aspectRatio: 3 / 4,
                    fallback: fallback,
                    semanticLabel: title,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s4,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.bodyStrong.copyWith(color: colors.text),
                    ),
                    if (showsFigures)
                      Row(
                        spacing: DsSpace.s6,
                        children: [
                          // The score reads in the accent's ink, the same
                          // voice the poster corner gives it.
                          if (showsScore)
                            Text(
                              score,
                              style: theme.typography.numeric(
                                theme.typography.caption.copyWith(color: colors.accent, fontWeight: FontWeight.w600),
                              ),
                            ),
                          if (showsScore && showsState)
                            Text('·', style: theme.typography.caption.copyWith(color: colors.textSubtle)),
                          if (showsState)
                            Flexible(
                              child: Text(state, maxLines: 1, overflow: TextOverflow.ellipsis, style: caption),
                            ),
                          if ((showsScore || showsState) && showsPlays)
                            Text('·', style: theme.typography.caption.copyWith(color: colors.textSubtle)),
                          if (showsPlays)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: DsSpace.s3,
                              children: [
                                DsIcon(DsIcons.play, size: theme.sizes.iconXs, color: colors.textSubtle),
                                Text(plays, style: theme.typography.numeric(caption)),
                              ],
                            ),
                        ],
                      ),
                    if (evaluate.isNotEmpty)
                      Text(evaluate, maxLines: 1, overflow: TextOverflow.ellipsis, style: caption),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One figure printed on a cover: a small glyph and its count in a dark
/// capsule, the shape the live module's cards use for the same corner.
final class _CoverChip extends StatelessWidget {
  const _CoverChip({required this.icon, required this.label});

  final DsIconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return RoomCoverChip(
      compact: true,
      icon: icon,
      text: label,
      maxWidth: 120,
      style: theme.typography.numeric(
        theme.typography.caption.copyWith(color: OnVideoColors.foreground, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// The archive's length in a dark capsule at a cover's foot's end — the
/// station's own duration mark, its digits tabular so the count holds its
/// width while it plays. The card and the row close their covers with the
/// same capsule.
final class _VodDurationBadge extends StatelessWidget {
  const _VodDurationBadge({required this.duration});

  /// The length shown.
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return RoomCoverChip(
      compact: true,
      text: vodDurationText(duration),
      style: theme.typography.numeric(
        theme.typography.caption.copyWith(color: OnVideoColors.foreground, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// The row's one meta line: the uploader — or the page's own line in its
/// place — opens it, then the play and danmaku figures with their glyphs, as
/// the station's own search row reads. One line with an ellipsis rather than
/// a fold: a narrow window shortens the line instead of letting it stripe.
final class _VodRowMeta extends StatelessWidget {
  const _VodRowMeta({required this.note, required this.plays, required this.danmaku});

  /// The line's opening words; empty leaves them out.
  final String note;

  /// The formatted play count; empty leaves it out.
  final String plays;

  /// The formatted danmaku count; empty leaves it out.
  final String danmaku;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final style = theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted));
    const gap = WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: SizedBox(width: DsSpace.s12),
    );
    WidgetSpan figure(DsIconData icon, String label) => WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s3,
        children: [
          DsIcon(icon, size: theme.sizes.iconXs, color: colors.textSubtle),
          Text(label, style: style),
        ],
      ),
    );
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          if (note.isNotEmpty) TextSpan(text: note),
          if (plays.isNotEmpty) ...[if (note.isNotEmpty) gap, figure(DsIcons.play, plays)],
          if (danmaku.isNotEmpty) ...[if (note.isNotEmpty || plays.isNotEmpty) gap, figure(DsIcons.captions, danmaku)],
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}

/// One cinema title as a card, drawn the way the station's own poster wall
/// lays them out: the 3:4 poster carries one corner mark at its top-start —
/// the score in the accent's ink when there is one, otherwise the state in a
/// dark capsule — and beneath the poster the name on a fixed block with the
/// state line under it. A score on the poster pushes the state down to that
/// line, so the two never crowd one corner. Which of the pieces appear is the
/// card visibility setting's to say, the same table the archive card reads —
/// a title's name is not one of the pieces it can take away.
final class VodSeasonCard extends ConsumerStatefulWidget {
  /// The card for [season]; [onOpen] opens its page. [preview] true plays the
  /// season's episode on its poster while a pointer rests on the card.
  /// [listRow] draws the list layout's row instead of the grid's poster card
  /// — the room card's two fixed designs, one card.
  const VodSeasonCard({required this.season, this.onOpen, this.preview = false, this.listRow = false, super.key});

  /// The season shown.
  final VodSeason season;

  /// Opens the season; null leaves the card inert.
  final VoidCallback? onOpen;

  /// Whether resting a pointer on the card plays the season on its poster.
  final bool preview;

  /// Whether this is the feed's list layout, not its grid.
  final bool listRow;

  @override
  ConsumerState<VodSeasonCard> createState() => _VodSeasonCardState();
}

final class _VodSeasonCardState extends ConsumerState<VodSeasonCard> with CoverPreviewDwell<VodSeasonCard> {
  /// The card's own interaction states, observed through the pressable: the
  /// preview's dwell rides them, a press rebuilds nothing.
  final WidgetStatesController _states = WidgetStatesController();

  @override
  bool get coverPreviewEnabled => widget.preview && !widget.listRow;

  @override
  Widget buildCoverPreview() => VodSeasonPreview(season: widget.season);

  @override
  void initState() {
    super.initState();
    _states.addListener(_onStates);
  }

  void _onStates() => syncCoverPreview(_states.value);

  @override
  void dispose() {
    _states.removeListener(_onStates);
    _states.dispose();
    super.dispose();
  }

  /// Opens the season, staging the poster's flight first: the snapshot has
  /// to be taken in the same tap as the push, while the poster is still on
  /// screen. Without flights in this app (or under reduce motion / on TV)
  /// the capture is a no-op and this is the plain open.
  void _openWithFlight() {
    capturePlFlight(context, tag: 'vod-season:${widget.season.seasonId}');
    widget.onOpen!();
  }

  @override
  Widget build(BuildContext context) {
    final season = widget.season;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final t = context.t;
    final visibility = ref.watch(vodCardSettingsProvider);
    final rating = visibility.shows(VodCardElement.seasonScore) ? (season.rating ?? '').trim() : '';
    final stateMark = visibility.shows(VodCardElement.seasonState) ? season.subtitle.trim() : '';
    final plays = visibility.shows(VodCardElement.plays)
        ? (season.playCount != null && season.playCount! > 0 ? AudienceFormat.format(season.playCount) : '')
        : '';
    // The score takes the corner whenever it exists; the state then reads off
    // the poster, from the line under the name. Without a score the state
    // keeps the corner it came from, and the line stays empty rather than
    // say the name twice.
    final showsScore = rating.isNotEmpty;
    final showsState = stateMark.isNotEmpty;
    final stateOnLine = showsScore && showsState;
    final fallback = CoverFallback(title: season.title, padding: const EdgeInsets.all(DsSpace.s8));
    final cover = season.coverUrl;
    final semanticLabel = [
      season.title,
      if (rating.isNotEmpty) '${t.vod.score} $rating',
      if (stateMark.isNotEmpty) stateMark,
      if (plays.isNotEmpty) '${t.vod.views} $plays',
    ].join(', ');
    if (widget.listRow) {
      return _VodSeasonListRow(
        title: season.title,
        score: rating,
        state: stateMark,
        plays: plays,
        evaluate: season.evaluate.trim(),
        coverUrl: cover,
        onOpen: widget.onOpen,
        semanticLabel: semanticLabel,
      );
    }
    return DsCard(
      onPressed: widget.onOpen == null ? null : _openWithFlight,
      semanticLabel: semanticLabel,
      statesController: _states,
      style: DsCardStyle(
        padding: EdgeInsets.zero,
        hovered: DsCardStyle(
          background: colors.hover,
          // The lift reads its ink from the theme's own overlay token, the
          // way the bilimusic playlist's cards do — a constant black is a
          // light-theme answer hanging under a dark card.
          shadows: [DsShadow(color: colors.overlay, blur: DsSpace.s20, offset: const Offset(0, DsSpace.s6))],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(theme.radii.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The tile's height is a ratio of its width. The name block keeps
            // a shared minimum but may grow with large text; the poster takes
            // the height left instead of letting the words overflow it.
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ListenableBuilder(
                    listenable: _states,
                    builder: (context, child) => AnimatedScale(
                      scale: _states.value.contains(WidgetState.hovered) ? 1.03 : 1.0,
                      duration: PlMotion.of(context).move,
                      curve: PlMotion.of(context).moveCurve,
                      child: child,
                    ),
                    child: cover == null || cover.isEmpty
                        ? fallback
                        : PlSharedElementSource(
                            // The flight's source: on open the poster detaches
                            // and lands in the season head, and popping returns
                            // it. The tag is the season's own id, the key the
                            // head's landing slot answers to.
                            tag: 'vod-season:${season.seasonId}',
                            image: cachedImage(cover, policy: ImageCachePolicies.videoCover),
                            child: DsImage(
                              image: cachedImage(cover, policy: ImageCachePolicies.videoCover),
                              aspectRatio: 3 / 4,
                              semanticLabel: season.title,
                              fallback: fallback,
                            ),
                          ),
                  ),
                  Positioned.fill(
                    child: AnimatedSwitcher(
                      duration: PlMotion.of(context).crossfade,
                      switchInCurve: PlMotion.of(context).fadeCurve,
                      switchOutCurve: PlMotion.of(context).fadeOutCurve,
                      child: coverPreviewing ? buildCoverPreview() : const SizedBox.shrink(),
                    ),
                  ),
                  // The poster's one corner mark, at its top start: the score
                  // in the accent's ink, or the state in the capsule the
                  // archive's ink uses.
                  if (showsScore || showsState)
                    PositionedDirectional(
                      top: DsSpace.s6,
                      start: DsSpace.s6,
                      end: DsSpace.s6,
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: showsScore
                            ? DsBadge(
                                // The station's own figure is short today;
                                // the poster's edge stays the wall whatever
                                // a source hands back (the state chip's own
                                // ellipsis).
                                label: Text(rating, maxLines: 1, overflow: TextOverflow.ellipsis),
                                dot: false,
                                style: DsBadgeStyle(
                                  height: 18,
                                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6, vertical: DsSpace.s3),
                                  background: colors.accent,
                                  foreground: colors.onAccent,
                                  borderRadius: BorderRadius.circular(theme.radii.control(18)),
                                  textStyle: theme.typography.numeric(
                                    theme.typography.caption.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              )
                            : RoomCoverChip(compact: true, text: stateMark),
                      ),
                    ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: kVodSeasonCardInfoExtent),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s6, DsSpace.s12, DsSpace.s8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s3,
                  children: [
                    Text(
                      season.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.text),
                    ),
                    if (stateOnLine)
                      Text(
                        stateMark,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The video an archive post shares: the dynamics wall draws it through the
/// same vertical card the feed walls use, so the post rides in as the video
/// its card opens — the author is the uploader line, the words drop away
/// (the row card keeps them for the posts without an archive).
extension VodDynamicVideoX on VodDynamic {
  /// The post's archive in the feeds' video shape.
  VodVideo get asVideo =>
      VodVideo(id: bvid ?? id, title: title, coverUrl: coverUrl, uploader: author, uploaderAvatar: avatar, bvid: bvid);
}

/// One dynamic post as a full-width row: who posted it, when, the words, and
/// the archive it shares.
final class VodDynamicRow extends StatelessWidget {
  /// The row for [post]; [onOpen] opens the shared archive, when there is one.
  const VodDynamicRow({required this.post, this.onOpen, super.key});

  /// The post shown.
  final VodDynamic post;

  /// Opens the post's archive.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final avatar = post.avatar;
    final cover = post.coverUrl;
    final posted = post.publishedAt;
    return DsCard(
      onPressed: onOpen,
      semanticLabel: [
        post.author,
        if (posted != null) vodDateText(posted),
        if (post.title.isNotEmpty) post.title,
        if (post.text.isNotEmpty) post.text,
      ].join(', '),
      style: DsCardStyle(
        padding: const EdgeInsets.all(DsSpace.s12),
        hovered: onOpen == null ? null : DsCardStyle(background: colors.hover),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final roomy =
              constraints.maxWidth >= LiveWindow.pair && AdaptiveLayoutScope.textScalerOf(context).scale(14) <= 21;
          final stackCover = constraints.maxWidth < 320;
          final author = Text(
            post.author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.text),
          );
          final timestamp = posted == null
              ? null
              : Text(
                  vodDateText(posted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: roomy ? TextAlign.end : TextAlign.start,
                  style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle)),
                );
          final details = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s12,
            children: [
              DsAvatar(
                initials: avatarInitials(post.author),
                image: avatar == null || avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
                size: DsSize.sm,
                toneIndex: DsAvatar.toneFor(post.author),
                semanticLabel: post.author,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s4,
                  children: [
                    if (roomy)
                      Row(
                        spacing: DsSpace.s8,
                        children: [
                          Flexible(child: author),
                          if (timestamp != null) Flexible(child: timestamp),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: DsSpace.s3,
                        children: [author, ?timestamp],
                      ),
                    // A video share usually carries no words of its own: the
                    // row then names the archive it shares instead of leaving
                    // half the card blank beside a bare cover.
                    if (post.title.isNotEmpty)
                      Text(
                        post.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.text),
                      ),
                    if (post.text.isNotEmpty)
                      Text(
                        post.text,
                        maxLines: post.title.isEmpty ? 3 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.body.copyWith(color: colors.textMuted),
                      ),
                  ],
                ),
              ),
            ],
          );
          final hasCover = cover != null && cover.isNotEmpty;
          final coverWidget = hasCover
              ? SizedBox(
                  width: stackCover
                      ? 160.0
                      : constraints.maxWidth < 360
                      ? 88.0
                      : 112.0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(theme.radii.nested(theme.radii.card, DsSpace.s12)),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: DsImage(
                        image: cachedImage(cover, policy: ImageCachePolicies.videoCover),
                        aspectRatio: 16 / 9,
                        semanticLabel: post.author,
                        // The dynamic's cover speaks its author, not the kit's
                        // generic broken-image mark (vodCover and the season
                        // card keep the same stand-in).
                        fallback: CoverFallback(title: post.author, padding: const EdgeInsets.all(DsSpace.s8)),
                      ),
                    ),
                  ),
                )
              : null;
          if (stackCover && coverWidget != null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s12,
              children: [details, coverWidget],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s12,
            children: [
              Expanded(child: details),
              ?coverWidget,
            ],
          );
        },
      ),
    );
  }
}

/// One user search hit as a row: the avatar, the name, the signature and the
/// figures under it. A caller that opens the uploader's space sets [onOpen]
/// and the row turns into one press target with a chevron at its end.
final class VodUserRow extends StatelessWidget {
  /// The row for [user]; [onOpen] opens the user, when there is a place to
  /// open them at.
  const VodUserRow({required this.user, this.onOpen, super.key});

  /// The user shown.
  final VodUser user;

  /// Opens the user; null leaves the row inert, a display line.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final t = context.t;
    final avatar = user.avatar;
    final fans = user.fans;
    final videos = user.videoCount;
    return DsCard(
      onPressed: onOpen,
      semanticLabel: [
        user.name,
        if (user.sign.isNotEmpty) user.sign,
        if (fans != null) '${t.vod.fans} ${AudienceFormat.format(fans)}',
        if (videos != null) '${t.vod.videoCount} ${AudienceFormat.format(videos)}',
      ].join(', '),
      style: DsCardStyle(
        padding: const EdgeInsets.all(DsSpace.s12),
        hovered: onOpen == null ? null : DsCardStyle(background: colors.hover),
      ),
      child: Row(
        spacing: DsSpace.s12,
        children: [
          DsAvatar(
            initials: avatarInitials(user.name),
            image: avatar == null || avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.userAvatar),
            size: DsSize.sm,
            toneIndex: DsAvatar.toneFor('${user.mid}'),
            semanticLabel: user.name,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s4,
              children: [
                Text(
                  user.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.text),
                ),
                if (user.sign.isNotEmpty)
                  Text(
                    user.sign,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
                Wrap(
                  spacing: DsSpace.s16,
                  runSpacing: DsSpace.s4,
                  children: [
                    if (fans != null)
                      Text(
                        '${t.vod.fans} ${AudienceFormat.format(fans)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle)),
                      ),
                    if (videos != null)
                      Text(
                        '${t.vod.videoCount} ${AudienceFormat.format(videos)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          // The chevron is the press's own signpost: a row that opens
          // nowhere points nowhere.
          if (onOpen != null) DsIcon(DsIcons.chevronRight, size: theme.sizes.iconSm, color: colors.textSubtle),
        ],
      ),
    );
  }
}

/// One archive as a full-width row, drawn the way the station's own search
/// lays its hits out: the fixed-width cover on the left with the length
/// closing its foot in a dark capsule — or the watched stripe when the row is
/// a way back to a half-finished archive — and on the right the title with
/// one meta line under it: the uploader, or the page's own line in its place
/// ([subtitle]), then the play and danmaku figures with their glyphs.
/// [stamp] sits at the end of the title line and says when the row's record
/// happened, for the lists that are read by time rather than by what they
/// hold. Which of the meta pieces appear is the card visibility setting's to
/// say, the same table the grid card reads.
final class VodVideoRow extends ConsumerWidget {
  /// The row for [video]; [onOpen] opens its page and [trailing] is the row's
  /// own action.
  const VodVideoRow({
    required this.video,
    this.onOpen,
    this.subtitle,
    this.progress,
    this.stamp,
    this.trailing,
    this.compact = false,
    this.flat = false,
    super.key,
  });

  /// The archive shown.
  final VodVideo video;

  /// Opens the archive; null leaves the row inert.
  final VoidCallback? onOpen;

  /// The line under the title, in the uploader's place: what this row is being
  /// read for.
  final String? subtitle;

  /// The watched fraction (0..1) along the cover's foot. A row with one leaves
  /// the length chip out — the same figure already stands in [subtitle].
  final double? progress;

  /// The row's moment at the end of its title line; empty or null leaves the
  /// title the whole width.
  final String? stamp;

  /// The row's action at its end: the way to drop the archive from the list
  /// it is being read out of.
  final Widget? trailing;

  /// The rail cut of the row: a narrower cover and one line of title, the
  /// shape a 280–380px side column needs to keep its words readable. The
  /// page-width row keeps [trailing] intact; the rail cut drops it.
  final bool compact;

  /// Draws without its own card — a transparent row that lights the hover
  /// ground in place, the shape a continuous surface sheet needs: rows of a
  /// bordered card per line would stutter the sheet into a stack of plaques.
  /// The row keeps its padding and its hover answer; only the card's border
  /// and shadow stand down.
  final bool flat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final t = context.t;
    final visibility = ref.watch(vodCardSettingsProvider);
    final count = video.playCount;
    final plays = !visibility.shows(VodCardElement.plays) || count == null || count <= 0
        ? ''
        : AudienceFormat.format(count);
    final danmaku = switch (video.danmakuCount) {
      final value? when value > 0 && visibility.shows(VodCardElement.danmaku) => AudienceFormat.format(value),
      _ => '',
    };
    // A page's own line under the title is what that list is read for, so it
    // stays; only the uploader this row falls back to answers to the switch.
    final note = (subtitle ?? (visibility.shows(VodCardElement.uploader) ? video.uploader ?? '' : '')).trim();
    // The rail cut drops the row action as its doc promises: a 280–380px
    // side column spends its width on the words, and the card-level
    // semanticLabel below is synthesized for the actionless row.
    final rowTrailing = compact ? null : trailing;
    final length = visibility.shows(VodCardElement.duration) ? video.duration : null;
    final stampLabel = switch (stamp) {
      final value? when value.isNotEmpty => Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        softWrap: false,
        style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle)),
      ),
      _ => null,
    };
    final rowLabel = rowTrailing == null
        ? [
            video.title,
            if (note.isNotEmpty) note,
            if (plays.isNotEmpty) '${t.vod.views} $plays',
            if (danmaku.isNotEmpty) '${t.vod.danmaku} $danmaku',
            if (length != null) '${t.vod.duration} ${vodDurationText(length)}',
            if (stamp?.isNotEmpty ?? false) stamp,
          ].join(', ')
        : null;
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final coverWidth = compact
            // The rail cut: the cover takes the rail's share — a sliver
            // cover starves the row's words of a partner, and the rail is
            // where a viewer picks the next thing by its thumbnail. The
            // official rail's own ratio: the cover near half the row.
            ? (constraints.maxWidth < 360 ? 116.0 : 132.0)
            : constraints.maxWidth < 360
            ? 120.0
            : constraints.maxWidth < 520
            ? 112.0
            : 148.0;
        final stackStamp = !compact && constraints.maxWidth < 520;
        return Row(
          // The tile's height is the row's budget, not its content's: a
          // short title must not leave the words pinned at the top with
          // the card's tail empty — the row rides the middle (the flex
          // default this way; the old rows pinned themselves to start).
          spacing: compact ? DsSpace.s8 : DsSpace.s12,
          children: [
            SizedBox(
              width: coverWidth,
              child: ClipRRect(
                // The row's own card is the container: the cover's corners
                // stay concentric with it and follow the theme's corner
                // style, instead of taking a height-proportional radius that
                // turns into a capsule on a rounded theme.
                borderRadius: BorderRadius.circular(theme.radii.nested(theme.radii.card, DsSpace.s8)),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      vodCover(video, context),
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(decoration: BoxDecoration(gradient: kRoomCoverScrim)),
                        ),
                      ),
                      // An archive the player stopped on carries its position at
                      // the cover's foot; the length then stays out of the ink,
                      // since the line under the title already gives it.
                      if (progress case final value?)
                        PositionedDirectional(
                          bottom: 0,
                          start: 0,
                          end: 0,
                          child: DsProgressBar(
                            value: value,
                            animate: false,
                            style: const DsProgressBarStyle(height: 3),
                          ),
                        )
                      else if (length case final value?)
                        PositionedDirectional(
                          bottom: DsSpace.s4,
                          end: DsSpace.s4,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: coverWidth - DsSpace.s8),
                            child: _VodDurationBadge(duration: value),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s4,
                children: [
                  // The rail cut keeps the words to two lines — one line
                  // turned every rail row into a truncated whisper, the
                  // title's tail the part the viewer needed most. The
                  // official rail's titles stand at the body's own weight —
                  // the card rows keep theirs bold.
                  if (compact)
                    Text(
                      video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.copyWith(color: colors.text),
                    )
                  else if (stackStamp)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: DsSpace.s4,
                      children: [
                        Text(
                          video.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.text),
                        ),
                        ?stampLabel,
                      ],
                    )
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: DsSpace.s8,
                      children: [
                        Expanded(
                          child: Text(
                            video.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.text),
                          ),
                        ),
                        if (stampLabel case final label?) Flexible(child: label),
                      ],
                    ),
                  if (note.isNotEmpty || plays.isNotEmpty || danmaku.isNotEmpty)
                    _VodRowMeta(note: note, plays: plays, danmaku: danmaku),
                ],
              ),
            ),
            ?rowTrailing,
          ],
        );
      },
    );
    if (flat) {
      return DsPressable(
        onPressed: onOpen,
        semanticLabel: rowLabel,
        builder: (context, states, child) => Container(
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
          decoration: BoxDecoration(
            color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused) ? colors.hover : null,
            // The hover ground keeps the row's own corners — concentric with
            // the cover's nested radius, not a capsule that cut the sheet's
            // rows into plaques.
            borderRadius: BorderRadius.circular(theme.radii.nested(theme.radii.card, DsSpace.s8)),
          ),
          child: child,
        ),
        child: content,
      );
    }
    return DsCard(
      onPressed: onOpen,
      semanticLabel: rowLabel,
      style: DsCardStyle(
        padding: const EdgeInsets.all(DsSpace.s8),
        hovered: DsCardStyle(background: colors.hover),
      ),
      child: content,
    );
  }
}

/// One large pair of the action row under a video: the glyph and its figure
/// in flat ink — the station's own watch page's row, no capsule behind them
/// until the pointer asks. A rest pair is transparent; a hover lights the
/// hover ground; an active choice (a saved video) wears the accent's tint
/// with the accent's word. A pair without [onPressed] is a fact, not a
/// button: it keeps the muted ink, never lights and never grows a focus
/// ring. The figure is already formatted — a count in the numeric voice, or
/// the verb's own word where the pair acts (收藏, 分享, 下载).
final class VodStatPill extends StatelessWidget {
  /// Draws the pair; [value] is the count or the verb's word.
  const VodStatPill({
    required this.icon,
    required this.label,
    required this.value,
    this.active = false,
    this.onPressed,
    super.key,
  });

  final DsIconData icon;
  final String label;
  final String value;
  final bool active;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final tone = active
        ? colors.accentText
        : onPressed == null
        ? colors.textMuted
        : colors.text;
    Widget pair(Set<WidgetState> states) {
      final lit = onPressed != null && (states.contains(WidgetState.hovered) || states.contains(WidgetState.focused));
      return Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
        decoration: BoxDecoration(
          // A pill that exists at rest: white on the faintly gray canvas,
          // edged with the raised control's hairline — the secondary
          // button's own language, which the bare run the old pill drew
          // never had (a transparent container reads as a text footnote).
          // The active turn wears the accent's tint and no edge.
          color: active
              ? colors.accentTint
              : lit
              ? colors.hover
              : colors.surface,
          borderRadius: BorderRadius.circular(theme.radii.control(36)),
          border: active ? null : Border.all(color: colors.borderControl),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s6,
          children: [
            DsIcon(icon, size: 20, color: tone),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.numeric(theme.typography.body).copyWith(color: tone),
              ),
            ),
          ],
        ),
      );
    }

    final semanticLabel = label == value ? label : '$label $value';
    if (onPressed == null) {
      return Semantics(label: semanticLabel, excludeSemantics: true, child: pair(const <WidgetState>{}));
    }
    return DsPressable(
      semanticLabel: semanticLabel,
      selected: active ? true : null,
      onPressed: onPressed,
      builder: (context, states, _) => DsFocusRing(
        focused: states.contains(WidgetState.focused),
        borderRadius: BorderRadius.circular(theme.radii.control(36)),
        child: pair(states),
      ),
    );
  }
}
