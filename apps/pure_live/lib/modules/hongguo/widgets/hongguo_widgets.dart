import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show KeyDownEvent, LogicalKeyboardKey, PhysicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/app/app.dart' show browseSettingsProvider;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/features/settings/room/cards/room_card_settings.dart'
    show kRoomCardListDesignHeight;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/cards/hongguo_card_settings.dart';
import 'package:pure_live/modules/hongguo/covers/hongguo_covers.dart';
import 'package:pure_live/modules/hongguo/library/hongguo_library.dart';
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart';
import 'package:pure_live/modules/hongguo/official/hongguo_official.dart' show kHongguoSite;
import 'package:pure_live/modules/hongguo/widgets/hongguo_series_preview.dart';
import 'package:pure_live/shared/shared.dart';

/// "1:02:03" (or "12:03") for a clock duration.
String hongguoDurationText(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$minutes:$seconds' : '${duration.inMinutes}:$seconds';
}

/// The info block's base design height (at text scale 1.0) under a poster card:
/// two fixed title slots plus two fixed meta line slots and gaps when [meta]
/// is on; just the two title slots when [meta] is off. Passed unscaled to
/// `CardGrid.infoExtent`, which scales it once.
double hongguoSeriesCardInfoBase({required bool meta}) => meta ? 92.0 : 54.0;

/// The info block's laid-out height, scaled once with system text using the
/// exact formula `CardGrid` applies to `infoExtent` (`max(base, scale(base))`).
double hongguoSeriesCardInfoExtent(BuildContext context, {bool meta = true}) {
  final base = hongguoSeriesCardInfoBase(meta: meta);
  final scaled = AdaptiveLayoutScope.textScalerOf(context).scale(base);
  return math.max(base, scaled);
}

/// Base constant kept for callers that only need a design-time constant.
const double kHongguoSeriesCardInfoExtent = 92;

/// The exact tile height a poster card stands at in a bounded box of [width]:
/// 3:4 cover plus the info block's laid-out height.
double hongguoSeriesTileHeightOf(BuildContext context, double width, {required bool meta}) =>
    width * 4 / 3 + hongguoSeriesCardInfoExtent(context, meta: meta);

/// Legacy-compatible tile height helper for unscaled `infoExtent` callers.
double hongguoSeriesTileHeight(double width, {double? infoExtent, bool meta = true}) =>
    width * 4 / 3 + (infoExtent ?? hongguoSeriesCardInfoBase(meta: meta));

/// The width/height ratio to pass as `CardGrid.aspectRatio` together with
/// `infoExtent: hongguoSeriesCardInfoBase(meta:)` so `CardGrid`'s
/// `ratioCardTileHeight` lands on `w*4/3 + scaledInfo` to the pixel, leaving
/// the cover inside an exact 3:4 box (`w / (w*4/3 + I)`).
double hongguoPosterTileAspect(
  BuildContext context,
  double content, {
  required bool meta,
  double spacing = DsSpace.s12,
  int pinned = 0,
  int phoneColumns = 0,
}) {
  final columns = hongguoPosterColumns(content, spacing: spacing, pinned: pinned, phoneColumns: phoneColumns);
  final width = math.max<double>(1, (content - spacing * (columns - 1)) / columns);
  return width / (width * 4 / 3 + hongguoSeriesCardInfoBase(meta: meta));
}

/// Kept for source compatibility with older references; new grids compute
/// tile height through [hongguoPosterTileAspect] and [hongguoSeriesTileHeightOf].
const double kHongguoSeriesTileAspect = 0.62;

/// The list row's base design height (unscaled — hand this to
/// `PagedCardGrid.listMainAxisExtent` so `_listDelegate` scales it once).
const double kHongguoSeriesRowExtent = kRoomCardListDesignHeight;

/// A list row's laid-out height for manual `SizedBox` hosts (already scaled).
double hongguoSeriesRowExtentOf(BuildContext context) =>
    math.max(kHongguoSeriesRowExtent, AdaptiveLayoutScope.textScalerOf(context).scale(kHongguoSeriesRowExtent));

/// The base height of one board row's marks line (already accounted for in
/// [kHongguoRankRowBaseExtent]).
const double kHongguoRankRowMarksHeight = DsSpace.s20;

/// The board row's base design height, unscaled for `listMainAxisExtent`.
const double kHongguoRankRowBaseExtent = kHongguoSeriesRowExtent + kHongguoRankRowMarksHeight;

/// A board row's laid-out height for manual `SizedBox` hosts (already scaled).
double hongguoRankRowExtentOf(BuildContext context) =>
    math.max(kHongguoRankRowBaseExtent, AdaptiveLayoutScope.textScalerOf(context).scale(kHongguoRankRowBaseExtent));

/// Base row poster height kept as a constant for non-grid callers.
const double kHongguoSeriesRowPosterHeight = kHongguoSeriesRowExtent - 2 * DsSpace.s8;

/// Target poster card width for a poster wall's column count.
const double kHongguoPosterCardWidth = 168;

/// Poster floor width reference (documented; unpinned walls aim at
/// [kHongguoPosterCardWidth] with monotonic columns so transitions never drop
/// a card from 215px to 140px in a single pixel of window resize).
const double kHongguoPosterMinWidth = 136;

/// Kept for callers that branch on card width for layout density.
const double kHongguoCoverChipFloor = 190;

/// Monotonic poster columns for [content] width:
/// - column count never decreases when width grows (`round` of a linear
///   function, never `ceil` + single-step trim);
/// - `pinned > 0` is honored at every width (a pin of 3 works below 444 too);
/// - `phoneColumns > 0` (a phone's `browse.phoneColumns` setting) speaks on
///   compact phone portrait widths so phones get 2 columns by default.
int hongguoPosterColumns(double content, {double spacing = DsSpace.s12, int pinned = 0, int phoneColumns = 0}) {
  if (content <= 0) return 1;
  if (phoneColumns > 0 && content < LiveWindow.compact) return phoneColumns.clamp(1, 3);
  if (pinned > 0) return pinned.clamp(1, 12);
  final columns = ((content + spacing) / (kHongguoPosterCardWidth + spacing)).round();
  return math.max(1, columns);
}

/// The `cardExtent` a poster wall hands `CardGrid` (`SliverGridDelegate` max
/// cross-axis extent): the exact even share plus a 0.01 hair so Flutter's
/// `ceil` picks exactly `hongguoPosterColumns` and never tips into `n + 1`.
double hongguoPosterExtentForWidth(double content, {double spacing = DsSpace.s12, int pinned = 0, int phoneColumns = 0}) =>
    content <= 0
    ? kHongguoPosterCardWidth
    : columnExtentForWidth(
        content,
        hongguoPosterColumns(content, spacing: spacing, pinned: pinned, phoneColumns: phoneColumns),
        spacing,
      );

/// Where an unfinished local checkpoint puts the viewer, in seconds.
double? hongguoResumeSeconds(HongguoWatchProgress? seen) =>
    seen != null && !seen.completed && seen.positionMs > 0 && seen.episodeVid.isNotEmpty
    ? seen.positionMs / 1000
    : null;

/// What the local shelf says about a title: 已看完 for a finished series,
/// 看到第 N 集 otherwise.
String hongguoWatchedLabel(Translations t, HongguoWatchProgress watched) =>
    watched.completed ? t.hongguo.watchedBadge : t.hongguo.favoriteWatchedTo(index: watched.episodeIndex);

/// The listing line used by list rows, board rows and menus.
String hongguoSeriesListingLine(
  Translations t,
  HongguoSeries series, {
  bool withEpisodeCount = true,
  HongguoWatchProgress? watched,
  bool withFigure = true,
  bool withCategory = true,
  String? note,
}) {
  final figure = series.hot.isNotEmpty
      ? series.hot
      : series.playCount > 0
      ? '${t.hongguo.plays} ${AudienceFormat.format(series.playCount)}'
      : '';
  final parts = <String>[
    if (watched case final seen?) hongguoWatchedLabel(t, seen),
    if (withEpisodeCount && series.episodeCount > 0) t.hongguo.episodesCount(count: series.episodeCount),
    if (withFigure && figure.isNotEmpty) figure,
    if (withCategory && series.category.isNotEmpty) series.category,
    if (note != null && note.isNotEmpty) note,
  ];
  return parts.join(' · ');
}

/// One favorite's own line on local favorites rows.
String hongguoFavoriteLine(Translations t, HongguoLibraryState library, HongguoSeries series) {
  final update = library.updates[series.seriesId];
  final total = update?.total ?? series.episodeCount;
  final progress = library.progressOf(series.seriesId);
  final parts = <String>[
    if (update != null && update.added > 0)
      t.hongguo.favoriteTotalAdded(total: update.total, added: update.added)
    else if (total > 0)
      t.hongguo.favoriteTotal(total: total)
    else
      t.hongguo.favoriteTotalPending,
    if (progress != null) t.hongguo.favoriteWatchedTo(index: progress.episodeIndex),
  ];
  return parts.join(' · ');
}

/// The one public share entry for a Hongguo series: detail, player, feed and
/// card surfaces all call this so the link and share mechanism never diverge.
Future<void> shareHongguoSeries(BuildContext context, {required String title, required String seriesId}) async {
  final link = '$kHongguoSite/detail?series_id=${Uri.encodeComponent(seriesId)}';
  await shareVideoLink(context, title.trim(), link);
}

/// Activates the currently focused control as a TV remote's OK would, by
/// forwarding an `Enter` key-down to the focus node's own key handler (the
/// exact callback Flutter's key dispatch invokes).
bool hongguoActivateFocusedNode() {
  final node = FocusManager.instance.primaryFocus;
  final handler = node?.onKeyEvent;
  if (node == null || handler == null || !node.hasPrimaryFocus) return false;
  final result = handler(
    node,
    const KeyDownEvent(
      logicalKey: LogicalKeyboardKey.enter,
      physicalKey: PhysicalKeyboardKey.enter,
      timeStamp: Duration.zero,
    ),
  );
  return result == KeyEventResult.handled;
}

bool hongguoFocusIsEditing() {
  var editing = false;
  FocusManager.instance.primaryFocus?.context?.visitAncestorElements((element) {
    if (element.widget is EditableText) {
      editing = true;
      return false;
    }
    return true;
  });
  return editing;
}

/// Wraps a subtree so a TV remote's `select` / `gameButtonA` OK key activates
/// whichever real control currently holds focus (desen_ui pressables handle
/// Enter/Space directly and ignore `select`, so `select` bubbles here).
final class HongguoTvKeyScope extends StatelessWidget {
  /// Creates the scope around [child].
  const HongguoTvKeyScope({required this.child, super.key});

  /// The subtree.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;
        if (key != LogicalKeyboardKey.select && key != LogicalKeyboardKey.gameButtonA) {
          return KeyEventResult.ignored;
        }
        if (hongguoFocusIsEditing()) return KeyEventResult.ignored;
        return hongguoActivateFocusedNode() ? KeyEventResult.handled : KeyEventResult.ignored;
      },
      child: child,
    );
  }
}

/// A corner capsule on a poster cover with a hard width cap and one-line
/// ellipsis so it can never collide with the opposite corner.
final class _CornerPill extends StatelessWidget {
  const _CornerPill({required this.text, required this.maxWidth, this.background, this.foreground, this.bold = false});

  final String text;
  final double maxWidth;
  final Color? background;
  final Color? foreground;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6, vertical: 2),
        decoration: BoxDecoration(
          color: background ?? OnVideoColors.coverMark,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.caption.copyWith(
            color: foreground ?? OnVideoColors.foreground,
            fontSize: 11,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            height: 1.3,
          ),
        ),
      ),
    );
  }
}

/// One series as a poster card: fixed 3:4 cover box (never derived from tile
/// height minus info height), three fixed-slot info lines gated by the card
/// switches, and non-colliding corner slots:
/// - top-left: rank (<=48px) and source tag (<=54px) side by side inside
///   `width - 52` so the right corner always has its own space;
/// - top-right: the kept local favorite's bare red heart (no disc, no border);
/// - bottom-left: 今日 only when the interface actually marks `today`;
/// - bottom edge: the watch progress hairline; no category/heat chips on cover.
final class HongguoSeriesCard extends ConsumerStatefulWidget {
  /// The card for [series]; [onOpen] opens its page.
  const HongguoSeriesCard({
    required this.series,
    this.onOpen,
    this.favoritable = false,
    this.watched,
    this.poster,
    this.posterWidget,
    this.favorited,
    this.preview = false,
    super.key,
  });

  /// The series shown.
  final HongguoSeries series;

  /// Opens the series; null leaves the card inert.
  final VoidCallback? onOpen;

  /// Whether the card offers the local shelf's heart toggle.
  final bool favoritable;

  /// Where this device left the series; null when never opened.
  final HongguoWatchProgress? watched;

  /// The picture over [HongguoSeries.cover], when a caller brings one.
  final ImageProvider<Object>? poster;

  /// Custom cover artwork widget (the card preview's vertical poster art);
  /// takes precedence over [poster] and [HongguoSeries.cover].
  final Widget? posterWidget;

  /// Whether the title reads as kept, decided by the caller (sample inert heart).
  final bool? favorited;

  /// Whether resting a pointer on the card plays the series on its poster
  /// (additionally gated by the card setting's `hoverPreview` switch).
  final bool preview;

  @override
  ConsumerState<HongguoSeriesCard> createState() => _HongguoSeriesCardState();
}

final class _HongguoSeriesCardState extends ConsumerState<HongguoSeriesCard> with CoverPreviewDwell<HongguoSeriesCard> {
  final WidgetStatesController _states = WidgetStatesController();
  bool _hoverPreviewAllowed = true;

  @override
  bool get coverPreviewEnabled => widget.preview && _hoverPreviewAllowed;

  @override
  Widget buildCoverPreview() => HongguoSeriesPreview(series: widget.series);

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
    final series = widget.series;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final t = context.t;
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    final visibility = ref.watch(hongguoCardSettingsProvider);
    final hoverSetting = visibility.hoverPreview;
    final previewAllowed = hoverSetting && !tv;
    if (previewAllowed != _hoverPreviewAllowed) {
      _hoverPreviewAllowed = previewAllowed;
    }
    if (coverPreviewing && !coverPreviewEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) endCoverPreview();
      });
    }

    final metaOn = visibility.shows(HongguoCardElement.meta);
    final infoH = hongguoSeriesCardInfoExtent(context, meta: metaOn);
    final fallback = CoverFallback(title: series.title, padding: const EdgeInsets.all(DsSpace.s8));
    final rank = series.rank;
    final showsRank = visibility.shows(HongguoCardElement.rank) && rank != null;
    final firstTag = series.coverTags.isEmpty ? '' : series.coverTags.first;
    final showsTag = visibility.shows(HongguoCardElement.coverTags) && firstTag.isNotEmpty;
    final showsToday = visibility.shows(HongguoCardElement.today) && series.today;
    final showsScore = visibility.shows(HongguoCardElement.score) && series.score.isNotEmpty;
    final showsEpisodes = visibility.shows(HongguoCardElement.episodes) && series.episodeCount > 0;
    final showsHot = visibility.shows(HongguoCardElement.hot) && series.hot.isNotEmpty;
    final showsCategory = visibility.shows(HongguoCardElement.category) && series.category.isNotEmpty;
    final seen = widget.watched;
    final favored =
        visibility.shows(HongguoCardElement.favorite) &&
        (widget.favorited ??
            (widget.favoritable &&
                ref.watch(hongguoLibraryProvider.select((library) => library.isFavorite(series.seriesId)))));
    final onUnfavorite = widget.favorited == null
        ? () {
            final added = ref.read(hongguoLibraryProvider.notifier).toggleFavorite(series);
            showDsToast(context: context, title: added ? t.hongguo.favoriteToggleOn : t.hongguo.favoriteToggleOff);
          }
        : null;

    final titleStyle = theme.typography.bodyStrong.copyWith(color: colors.text, height: 1.3);
    final captionStyle = theme.typography.caption.copyWith(color: colors.textMuted, height: 1.3);
    final heatLine = showsHot ? series.hot : '';
    final categoryLine = showsCategory ? series.category : '';


    final card = DsCard(
      onPressed: widget.onOpen,
      semanticLabel: series.title,
      statesController: _states,
      style: DsCardStyle(
        padding: EdgeInsets.zero,
        background: const Color(0x00000000),
        shadows: theme.shadows.surface,
        hovered: DsCardStyle(background: const Color(0x00000000), shadows: theme.shadows.surfaceRaised),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(theme.radii.card),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth.isFinite && constraints.maxWidth > 0 ? constraints.maxWidth : 160.0;
            final coverH = constraints.hasBoundedHeight ? math.max<double>(0, constraints.maxHeight - infoH) : width * 4 / 3;
            final unit = infoH / hongguoSeriesCardInfoBase(meta: metaOn);
            final padTop = 6.0 * unit;
            final titleSlotH = 40.0 * unit;
            final gapH = 2.0 * unit;
            final metaSlotH = 17.0 * unit;
            final usedH = metaOn
                ? padTop + titleSlotH + gapH + metaSlotH + gapH + metaSlotH
                : padTop + titleSlotH;
            final padBottom = math.max<double>(0, infoH - usedH);
            final leftMaxWidth = math.max<double>(0, width - 52);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: coverH,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(theme.radii.card),
                        child: ListenableBuilder(
                          listenable: _states,
                          builder: (context, child) => AnimatedScale(
                            scale: _states.value.contains(WidgetState.hovered) ? 1.03 : 1.0,
                            duration: PlMotion.of(context).move,
                            curve: PlMotion.of(context).moveCurve,
                            child: child,
                          ),
                          child: widget.posterWidget != null
                              ? widget.posterWidget!
                              : (widget.poster == null && series.cover.isEmpty)
                              ? fallback
                              : DsImage(
                                  image: widget.poster ?? hongguoCoverImage(series.cover),
                                  width: width,
                                  height: coverH,
                                  semanticLabel: series.title,
                                  fallback: fallback,
                                ),
                        ),
                      ),
                      // Cheap top shade so corner pills and the bare heart stay
                      // legible on bright posters; no blur, no bottom chips.
                      const PositionedDirectional(
                        top: 0,
                        start: 0,
                        end: 0,
                        height: 44,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [OnVideoColors.veil, OnVideoColors.clear],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (coverPreviewing && previewAllowed)
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(theme.radii.card),
                            child: buildCoverPreview(),
                          ),
                        ),
                      if (seen != null && (seen.completed || seen.fraction > 0))
                        PositionedDirectional(
                          bottom: 0,
                          start: 0,
                          end: 0,
                          child: IgnorePointer(
                            child: HongguoProgressStripe(fraction: seen.completed ? 1.0 : seen.fraction),
                          ),
                        ),
                      if ((showsRank || showsTag) && leftMaxWidth > 8)
                        PositionedDirectional(
                          top: DsSpace.s6,
                          start: DsSpace.s6,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: leftMaxWidth),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: DsSpace.s4,
                              children: [
                                if (showsRank)
                                  Flexible(
                                    child: _CornerPill(
                                      text: '$rank',
                                      maxWidth: 48,
                                      background: rank <= 3 ? colors.accent : OnVideoColors.coverMark,
                                      foreground: rank <= 3 ? colors.onAccent : OnVideoColors.foreground,
                                      bold: true,
                                    ),
                                  ),
                                if (showsTag)
                                  Flexible(child: _CornerPill(text: firstTag, maxWidth: 54)),
                              ],
                            ),
                          ),
                        ),
                      if (favored && !tv)
                        PositionedDirectional(
                          top: DsSpace.s4,
                          end: DsSpace.s4,
                          child: DsTooltip(
                            message: t.hongguo.unfavorite,
                            excludeFromSemantics: true,
                            child: DsPressable(
                              semanticLabel: t.hongguo.unfavorite,
                              onPressed: onUnfavorite,
                              builder: (context, states, _) => SizedBox(
                                width: 32,
                                height: 32,
                                child: Center(
                                  child: DsIcon(DsIcons.heart, size: 20, fill: true, color: colors.danger.fill),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (showsToday)
                        PositionedDirectional(
                          bottom: DsSpace.s6,
                          start: DsSpace.s6,
                          child: _CornerPill(text: t.hongguo.todayTag, maxWidth: math.max<double>(32, width * 0.5)),
                        ),
                    ],
                  ),
                ),
                SizedBox(
                  height: infoH,
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(2, padTop, 2, padBottom),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: titleSlotH,
                          child: Text(
                            series.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: titleStyle,
                            strutStyle: StrutStyle.fromTextStyle(
                              titleStyle,
                              height: 1.3,
                              forceStrutHeight: true,
                            ),
                          ),
                        ),
                        if (metaOn) ...[
                          SizedBox(height: gapH),
                          SizedBox(
                            height: metaSlotH,
                            child: Row(
                              spacing: DsSpace.s4,
                              children: [
                                Expanded(
                                  child: Text(
                                    categoryLine,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: captionStyle,
                                  ),
                                ),
                                if (showsEpisodes)
                                  Text(
                                    t.hongguo.episodesCount(count: series.episodeCount),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: captionStyle,
                                  ),
                              ],
                            ),
                          ),
                          SizedBox(height: gapH),
                          SizedBox(
                            height: metaSlotH,
                            child: Row(
                              spacing: DsSpace.s4,
                              children: [
                                Expanded(
                                  child: Text(
                                    heatLine,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: captionStyle,
                                  ),
                                ),
                                if (showsScore)
                                  Text(
                                    series.score,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.typography.numeric(
                                      theme.typography.caption.copyWith(
                                        color: colors.accentText,
                                        fontWeight: FontWeight.w700,
                                        height: 1.3,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
    return HongguoTvKeyScope(child: card);
  }
}

/// The poster a list row leads with, at the row's real height (never a fixed
/// 72px thumbnail floating inside a scaled-up row box).
final class _RowPoster extends StatelessWidget {
  const _RowPoster({required this.series, required this.height, this.poster, this.posterWidget});

  final HongguoSeries series;
  final double height;
  final ImageProvider<Object>? poster;
  final Widget? posterWidget;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final fallback = CoverFallback(title: series.title, padding: const EdgeInsets.all(DsSpace.s4));
    final posterHeight = math.max<double>(24, height);
    final posterWidth = posterHeight * 3 / 4;
    return SizedBox(
      width: posterWidth,
      height: posterHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(theme.radii.control(posterWidth)),
        child: posterWidget != null
            ? posterWidget!
            : (poster == null && series.cover.isEmpty)
            ? fallback
            : DsImage(
                image: poster ?? hongguoCoverImage(series.cover),
                width: posterWidth,
                height: posterHeight,
                semanticLabel: series.title,
                fallback: fallback,
              ),
      ),
    );
  }
}

/// One series as a list row: fixed 3:4 poster, title line, meta line and one
/// detail line inside the grid's scaled-once row extent.
final class HongguoSeriesRow extends ConsumerWidget {
  const HongguoSeriesRow({
    required this.series,
    this.onOpen,
    this.withEpisodeCount = true,
    this.watched,
    this.note,
    this.progress,
    this.poster,
    this.posterWidget,
    this.trailing,
    this.onMenu,
    super.key,
  });

  /// The series shown.
  final HongguoSeries series;

  /// Opens the series; null leaves the row inert.
  final VoidCallback? onOpen;

  /// Whether the row's line names the episode total.
  final bool withEpisodeCount;

  /// Where this device left the series.
  final HongguoWatchProgress? watched;

  /// The page's own note (clock, premiere text) at the line's end.
  final String? note;

  /// Watch fraction drawn as a hairline at the row's bottom edge.
  final double? progress;

  /// Replaces the poster picture.
  final ImageProvider<Object>? poster;

  /// Custom poster widget (preview samples).
  final Widget? posterWidget;

  /// Trailing widget(s) at the row's end (checkbox, button).
  final Widget? trailing;

  /// Opens the card's menu from a visible `⋮` button at the row's end.
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final t = context.t;
    final line = ref.watch(hongguoCardSettingsProvider.select((v) => v.shows(HongguoCardElement.meta)))
        ? hongguoSeriesListingLine(t, series, withEpisodeCount: withEpisodeCount, watched: watched, note: note)
        : '';
    final second = series.intro.isNotEmpty ? series.intro : series.category;
    return DsCard(
      onPressed: onOpen,
      semanticLabel: series.title,
      style: const DsCardStyle(padding: EdgeInsets.zero),
      child: Stack(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final h = constraints.maxHeight.isFinite && constraints.maxHeight > 0 ? constraints.maxHeight : kHongguoSeriesRowExtent;
              final innerH = math.max<double>(24, h - 16);
              final unit = innerH / (kHongguoSeriesRowExtent - 16);
              final titleH = 24.0 * unit;
              final metaH = 20.0 * unit;
              final gapH = 4.0 * unit;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
                child: Row(
                  spacing: DsSpace.s12,
                  children: [
                    _RowPoster(series: series, height: innerH, poster: poster, posterWidget: posterWidget),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: titleH,
                            child: Text(
                              series.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.bodyStrong.copyWith(color: colors.text),
                            ),
                          ),
                          SizedBox(height: gapH),
                          SizedBox(
                            height: metaH,
                            child: line.isEmpty
                                ? const SizedBox.shrink()
                                : Text(
                                    line,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                                  ),
                          ),
                          SizedBox(height: gapH),
                          SizedBox(
                            height: metaH,
                            child: second.isEmpty
                                ? const SizedBox.shrink()
                                : Text(
                                    second,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.typography.caption.copyWith(color: colors.textSubtle),
                                  ),
                          ),
                        ],
                      ),
                    ),
                    ?trailing,
                    if (onMenu != null)
                      DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        icon: const DsIcon(DsIcons.ellipsisVertical, size: 18),
                        semanticLabel: t.common.more,
                        onPressed: onMenu,
                      ),
                  ],
                ),
              );
            },
          ),
          if (progress != null)
            PositionedDirectional(
              bottom: 0,
              start: DsSpace.s12,
              end: DsSpace.s12,
              child: IgnorePointer(child: HongguoProgressStripe(fraction: progress!)),
            ),
        ],
      ),
    );
  }
}

/// A history row (local or cloud): poster, title, 「第 N 集 · mm:ss」 clock,
/// progress bar, a direct resume primary button and a `⋮` menu door. Tapping
/// the title or cover opens detail; 「续播」 goes straight to that second.
final class HongguoHistoryRow extends StatelessWidget {
  const HongguoHistoryRow({
    required this.series,
    required this.episodeIndex,
    required this.positionMs,
    this.fraction,
    this.completed = false,
    this.onOpen,
    this.onResume,
    this.trailing,
    this.onMenu,
    this.posterWidget,
    super.key,
  });

  /// The series snapshot.
  final HongguoSeries series;

  /// The 1-based episode number shown on the row.
  final int episodeIndex;

  /// Position in milliseconds.
  final int positionMs;

  /// Watched fraction 0..1 (null when unknown).
  final double? fraction;

  /// Whether the whole series is finished.
  final bool completed;

  /// Opens the series detail.
  final VoidCallback? onOpen;

  /// Resumes directly at this episode and second in the player.
  final VoidCallback? onResume;

  /// Trailing widget (e.g. manage checkbox) replacing the resume button.
  final Widget? trailing;

  /// Opens the row's menu.
  final VoidCallback? onMenu;

  /// Custom poster art (samples).
  final Widget? posterWidget;

  /// Base row extent passed unscaled to `listMainAxisExtent`.
  static const double baseExtent = 108;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final t = context.t;
    final clock = hongguoDurationText(Duration(milliseconds: positionMs));
    final statusLine = completed
        ? '${t.hongguo.watchedBadge} · ${t.hongguo.episodeLabel(index: episodeIndex)}'
        : t.hongguo.historyEpisodeClock(index: episodeIndex, time: clock);
    final ratio = fraction?.clamp(0.0, 1.0);

    return DsCard(
      onPressed: onOpen,
      semanticLabel: series.title,
      style: const DsCardStyle(padding: EdgeInsets.zero),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final h = constraints.maxHeight.isFinite && constraints.maxHeight > 0 ? constraints.maxHeight : baseExtent;
          final w = constraints.maxWidth.isFinite && constraints.maxWidth > 0 ? constraints.maxWidth : 320.0;
          final innerH = math.max<double>(40, h - 16);
          final unit = innerH / (baseExtent - 16);
          final titleH = 26.0 * unit;
          final metaH = 26.0 * unit;
          final gapH = 6.0 * unit;
          final progressSlotH = 28.0 * unit;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
            child: Row(
              spacing: DsSpace.s12,
              children: [
                _RowPoster(series: series, height: innerH, posterWidget: posterWidget),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: titleH,
                        child: Text(
                          series.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.bodyStrong.copyWith(color: colors.text),
                        ),
                      ),
                      SizedBox(height: gapH),
                      SizedBox(
                        height: metaH,
                        child: Text(
                          statusLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: colors.textMuted),
                        ),
                      ),
                      SizedBox(height: gapH),
                      SizedBox(
                        height: progressSlotH,
                        child: ratio == null
                            ? (series.category.isEmpty
                                  ? const SizedBox.shrink()
                                  : Text(
                                      series.category,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.typography.caption.copyWith(color: colors.textSubtle),
                                    ))
                            : Center(
                                child: DsProgressBar(
                                  value: ratio,
                                  semanticLabel: statusLine,
                                  style: const DsProgressBarStyle(height: 4),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                ?trailing,
                if (trailing == null && onResume != null && w >= 380)
                  DsButton(
                    variant: DsButtonVariant.primary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.play, size: 14),
                    onPressed: onResume,
                    child: Text(t.hongguo.resumePlayVerb),
                  )
                else if (trailing == null && onResume != null)
                  DsButton.icon(
                    variant: DsButtonVariant.primary,
                    size: DsSize.sm,
                    icon: const DsIcon(DsIcons.play, size: 16),
                    semanticLabel: t.hongguo.resumePlayVerb,
                    onPressed: onResume,
                  ),
                if (onMenu != null)
                  DsButton.icon(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    icon: const DsIcon(DsIcons.ellipsisVertical, size: 18),
                    semanticLabel: t.common.more,
                    onPressed: onMenu,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// One board title as a rank row: place, 3:4 poster, title (+heat), listing
/// line and at most three non-empty marks on one fixed-height line — never a
/// wrapping badge pile that overflows the row extent.
final class HongguoRankRow extends ConsumerWidget {
  const HongguoRankRow({
    required this.series,
    this.position = 1,
    this.watched,
    this.onOpen,
    this.onMenu,
    this.posterWidget,
    super.key,
  });

  /// The series shown.
  final HongguoSeries series;

  /// Fallback place.
  final int position;

  /// Local progress.
  final HongguoWatchProgress? watched;

  /// Opens the series.
  final VoidCallback? onOpen;

  /// Opens the card's menu.
  final VoidCallback? onMenu;

  /// Custom poster art (samples).
  final Widget? posterWidget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final t = context.t;
    final rank = series.rank ?? position;
    final tone = switch (rank) {
      1 => colors.accentText,
      2 => colors.text,
      3 => colors.textMuted,
      _ => colors.textSubtle,
    };
    final listing = ref.watch(hongguoCardSettingsProvider.select((v) => v.shows(HongguoCardElement.meta)))
        ? hongguoSeriesListingLine(t, series, watched: watched, withFigure: false)
        : '';
    // At most three real non-empty marks, one line, fixed-height pills.
    final marks = <String>[
      if (series.score.isNotEmpty) t.hongguo.rating(score: series.score),
      if (series.favoriteText.isNotEmpty) series.favoriteText,
      if (series.likeText.isNotEmpty) series.likeText,
      if (series.coverTags.isNotEmpty) series.coverTags.first,
      if (series.today) t.hongguo.todayTag,
    ].take(3).toList();

    return DsCard(
      onPressed: onOpen,
      semanticLabel: series.title,
      style: const DsCardStyle(padding: EdgeInsets.zero),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final h = constraints.maxHeight.isFinite && constraints.maxHeight > 0
              ? constraints.maxHeight
              : kHongguoRankRowBaseExtent;
          final innerH = math.max<double>(40, h - 16);
          final unit = innerH / (kHongguoRankRowBaseExtent - 16);
          final titleH = 28.0 * unit;
          final metaH = 26.0 * unit;
          final marksBoxH = 26.0 * unit;
          final gapH = 6.0 * unit;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                SizedBox(
                  width: 32,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$rank',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: theme.typography.numeric(
                          theme.typography.title.copyWith(color: tone, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ),
                _RowPoster(series: series, height: innerH, posterWidget: posterWidget),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: titleH,
                        child: Row(
                          spacing: DsSpace.s8,
                          children: [
                            Expanded(
                              child: Text(
                                series.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.bodyStrong.copyWith(color: colors.text),
                              ),
                            ),
                            if (series.hot.isNotEmpty)
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 140),
                                child: Text(
                                  series.hot,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.caption.copyWith(color: colors.accentText),
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: gapH),
                      SizedBox(
                        height: metaH,
                        child: listing.isEmpty
                            ? const SizedBox.shrink()
                            : Text(
                                listing,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.caption.copyWith(color: colors.textMuted),
                              ),
                      ),
                      SizedBox(height: gapH),
                      SizedBox(
                        height: marksBoxH,
                        child: marks.isEmpty
                            ? const SizedBox.shrink()
                            : Row(
                                spacing: DsSpace.s6,
                                children: [
                                  for (final mark in marks)
                                    Flexible(
                                      child: Container(
                                        height: math.max<double>(16, marksBoxH - 4.0 * unit),
                                        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6),
                                        decoration: BoxDecoration(
                                          color: colors.control,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          mark,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.typography.caption.copyWith(
                                            color: colors.textMuted,
                                            fontSize: 11,
                                            height: 1.2,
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
                if (onMenu != null)
                  DsButton.icon(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    icon: const DsIcon(DsIcons.ellipsisVertical, size: 18),
                    semanticLabel: t.common.more,
                    onPressed: onMenu,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// One dimension of a shelf's selector panel.
final class HongguoFilterRowView extends StatelessWidget {
  const HongguoFilterRowView({required this.row, required this.selection, required this.onSelect, super.key});

  /// The panel's row.
  final HongguoFilterRow row;

  /// The selection this row's dimension holds.
  final Map<String, String> selection;

  /// Chooses an option of this row's dimension.
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final chosen = selection[row.type];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DsSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s6,
        children: [
          Text(
            row.rowName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.text),
          ),
          Wrap(
            spacing: DsSpace.s8,
            runSpacing: DsSpace.s8,
            children: [
              DsChip(label: Text(t.hongguo.filterAll), selected: chosen == null, onChanged: (_) => onSelect(null)),
              for (final option in row.items)
                DsChip(
                  label: Text(option.name),
                  selected: chosen == option.id,
                  onChanged: (value) => onSelect(value ? option.id : null),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A thin watched-fraction bar.
final class HongguoProgressStripe extends StatelessWidget {
  const HongguoProgressStripe({required this.fraction, super.key});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: Container(
        height: 3,
        color: colors.border,
        child: FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: fraction.clamp(0.0, 1.0),
          child: ColoredBox(color: colors.accent),
        ),
      ),
    );
  }
}

/// One shelf of poster cards: never truncates to `take(columns)`. Wide shelves
/// scroll horizontally through every item; phone shelves show a 2.2-card
/// horizontal peek with a 「查看全部 (N)」 button that expands the full grid.
final class HongguoShelf extends ConsumerStatefulWidget {
  const HongguoShelf({
    required this.title,
    required this.items,
    required this.cardBuilder,
    this.actions = const <Widget>[],
    this.toolbar = const <Widget>[],
    this.loading = false,
    this.error,
    this.onRetry,
    this.expandable = true,
    super.key,
  });

  /// The shelf's name.
  final String title;

  /// All of the shelf's items.
  final List<HongguoSeries> items;

  /// Draws one poster card (each already carrying its `onOpen` and menu).
  final Widget Function(BuildContext context, HongguoSeries series) cardBuilder;

  /// Controls beside the title.
  final List<Widget> actions;

  /// Controls below the title.
  final List<Widget> toolbar;

  /// Whether the list is loading its first answer.
  final bool loading;

  /// The failure text when nothing is held.
  final String? error;

  /// Reads the shelf again.
  final VoidCallback? onRetry;

  /// Whether the 「查看全部 (N)」 full-grid expansion is offered.
  final bool expandable;

  @override
  ConsumerState<HongguoShelf> createState() => _HongguoShelfState();
}

final class _HongguoShelfState extends ConsumerState<HongguoShelf> {
  bool _allOpen = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final browse = ref.watch(browseSettingsProvider);
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        Semantics(
          header: true,
          child: Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.heading.copyWith(color: colors.text),
                ),
              ),
              ...widget.actions,
            ],
          ),
        ),
        if (widget.toolbar.isNotEmpty) Wrap(spacing: DsSpace.s8, runSpacing: DsSpace.s8, children: widget.toolbar),
        LayoutBuilder(
          builder: (context, constraints) {
            final content = constraints.hasBoundedWidth ? constraints.maxWidth : 0.0;
            if (content <= 0) return const SizedBox.shrink();
            final spacing = browse.crossSpacing;
            final phoneCols = ref.watch(adaptiveDeviceProvider.select((d) => d.isPhone)) ? browse.phoneColumns : 0;
            final columns = hongguoPosterColumns(content, spacing: spacing, pinned: browse.gridColumns, phoneColumns: phoneCols);
            final cardWidth = (content - spacing * (columns - 1)) / columns;
            final metaOn = ref.watch(hongguoCardSettingsProvider.select((v) => v.shows(HongguoCardElement.meta)));
            final cardHeight = hongguoSeriesTileHeightOf(context, cardWidth, meta: metaOn);
            if (widget.error != null && widget.items.isEmpty) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s8,
                children: [
                  Text(
                    widget.error!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
                  if (widget.onRetry != null)
                    DsButton(
                      size: DsSize.sm,
                      variant: DsButtonVariant.secondary,
                      onPressed: widget.onRetry,
                      child: Text(t.common.retry),
                    ),
                ],
              );
            }
            if (widget.items.isEmpty) {
              if (!widget.loading) return const SizedBox.shrink();
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (var row = 0; row < math.min(columns, 6); row++)
                    DsSkeleton.block(width: cardWidth, height: cardHeight),
                ],
              );
            }
            final items = widget.items;
            if (!tv && widget.expandable && content < 600 && items.length > columns) {
              final showAll = _allOpen;
              final peekWidth = (content - spacing * 1.2) / 2.2;
              final peekHeight = hongguoSeriesTileHeightOf(context, peekWidth, meta: metaOn);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s12,
                children: [
                  if (!showAll)
                    SizedBox(
                      height: peekHeight,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: items.length,
                        separatorBuilder: (_, _) => SizedBox(width: spacing),
                        itemBuilder: (context, index) => SizedBox(
                          width: peekWidth,
                          height: peekHeight,
                          child: widget.cardBuilder(context, items[index]),
                        ),
                      ),
                    )
                  else
                    Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        for (final series in items)
                          SizedBox(
                            width: cardWidth,
                            height: cardHeight,
                            child: widget.cardBuilder(context, series),
                          ),
                      ],
                    ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: DsButton(
                      size: DsSize.sm,
                      variant: DsButtonVariant.ghost,
                      onPressed: () => setState(() => _allOpen = !_allOpen),
                      child: Text(
                        showAll ? t.hongguo.collapse : t.hongguo.viewAllCount(count: items.length),
                      ),
                    ),
                  ),
                ],
              );
            }
            // Wide shelves and TV: every item is reachable by horizontal
            // scroll, never truncated to one screen's columns.
            return SizedBox(
              height: cardHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => SizedBox(width: spacing),
                itemBuilder: (context, index) => SizedBox(
                  width: cardWidth,
                  height: cardHeight,
                  child: widget.cardBuilder(context, items[index]),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
