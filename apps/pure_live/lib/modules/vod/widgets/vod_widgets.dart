import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/app/app.dart' show RouteNames, pushFromOverlay;
import 'package:pure_live/features/account/core/account_providers.dart' show accountsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/modules/vod/cards/vod_card_settings.dart';
import 'package:pure_live/modules/vod/downloads/vod_downloads.dart'
    show VodDownloadEnqueue, vodDownloadQualityProvider, vodDownloadsProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart' show vodWriteReadyProvider;
import 'package:pure_live/modules/vod/widgets/vod_action_row.dart' show vodArchiveLink;
import 'package:pure_live/modules/vod/widgets/vod_app_login_dialog.dart' show showVodSignInPrompt;
import 'package:pure_live/modules/vod/widgets/vod_archive_panels.dart' show showVodFavPicker;
import 'package:pure_live/modules/vod/widgets/vod_follow_button.dart' show VodFollowButton;
import 'package:pure_live/modules/vod/widgets/vod_preview.dart';
import 'package:pure_live/shared/shared.dart';

// The text formats and the folded blurb live under shared, where every
// station's cards read them; the module's own code reads them there, and
// the names below keep the module's callers written as they were.

/// "12:34" or "1:02:03" for a video's length.
String vodDurationText(Duration duration) => mediaDurationText(duration);

/// A history row's moment, at the end of its title line: the clock alone under
/// a head that already names the day, the date with it once the list runs
/// across more than one day.
String vodWatchStamp(DateTime time, {required bool namedDay}) => mediaWatchStamp(time, namedDay: namedDay);

/// A posting time as `MM-DD`, or `YYYY-MM-DD` once the year differs.
String vodDateText(DateTime time, {DateTime? now}) => mediaDateText(time, now: now);

/// The detail pages' blurb, folded to a few lines until the viewer asks for
/// the rest — the shared folded text.
typedef VodFoldedText = AppFoldedText;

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
      description: Text(length == null ? t.vod.previewPlain : t.vod.previewNotice(time: mediaDurationText(length!))),
    );
  }
}

/// The information area under a vod card's cover: the uploader's picture at
/// its start with the name and the uploader beside it, the same block the
/// live module's room card keeps — one measure for both stations' tiles.
const double kVodCardInfoExtent = 80;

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
        child: Center(
          child: DsIcon(DsIcons.circleUser, size: diameter * 5 / 12, color: colors.textSubtle),
        ),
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
    this.uploaderAvatar,
    this.preview = false,
    this.listRow = false,
    this.trailing,
    this.menuBuilder,
    this.useBiliCardSettings = true,
    this.enableDefaultMenu = true,
    super.key,
  });

  /// The archive shown.
  final VodVideo video;

  /// Opens the archive; null opens the archive's own detail page.
  final VoidCallback? onOpen;

  /// A 1-based ranking position, shown over the cover when this is a board.
  final int? rank;

  /// The uploader's face the host page already knows. A space's rows
  /// arrive without one — the station's own listing names the maker but
  /// carries no picture — so the page that holds the maker's card hands
  /// it down, and the rows wear the face the banner wears.
  final String? uploaderAvatar;

  /// Whether resting a pointer on the card plays the archive on its cover
  /// (B站 cards only; a non-B站 card with [useBiliCardSettings] false never
  /// opens the B站 cover preview).
  final bool preview;

  /// Whether this is the feed's list layout, not its grid.
  final bool listRow;

  /// The row's end control; a list-form-only slot (a grid tile has no row to
  /// end).
  final Widget? trailing;

  /// The grid tile's extra corner menu items, merged ahead of the uniform
  /// card menu (a shelf's remove verb rides here). Null uses the uniform menu
  /// alone.
  final WidgetBuilder? menuBuilder;

  /// Whether card element visibility reads `vodCardSettingsProvider` (the
  /// B站 card settings). Non-B站 walls pass false so their cards neither
  /// follow nor trigger a B站 visibility write.
  final bool useBiliCardSettings;

  /// Whether the card carries the standard B站 archive verbs (播放, UP主页,
  /// 稍后再看, 收藏到B站, 复制链接, 下载) in its corner ⋮ and right-click /
  /// long-press context menu.
  final bool enableDefaultMenu;

  @override
  ConsumerState<VodVideoCard> createState() => _VodVideoCardState();
}

final class _VodVideoCardState extends ConsumerState<VodVideoCard> with CoverPreviewDwell<VodVideoCard> {
  /// The card's own interaction states, observed through the pressable: the
  /// preview's dwell rides them, a press rebuilds nothing.
  final WidgetStatesController _states = WidgetStatesController();

  @override
  bool get coverPreviewEnabled => widget.preview && !widget.listRow && widget.useBiliCardSettings;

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

  String get _bvid => widget.video.bvid ?? widget.video.id;

  bool get _signedIn {
    final client = ref.read(vodClientProvider);
    return client.canWrite && client.cookie.contains('SESSDATA');
  }

  void _openDetail() {
    if (widget.onOpen case final open?) {
      open();
      return;
    }
    final bvid = _bvid;
    if (bvid.isEmpty) return;
    pushFromOverlay(context, RouteNames.vodVideoFor(bvid));
  }

  Future<void> _openUploader() async {
    final bvid = _bvid;
    if (bvid.isEmpty) return;
    try {
      final detail = await ref.read(vodClientProvider).detail(bvid);
      if (!mounted) return;
      final mid = detail.uploaderMid ?? 0;
      if (mid > 0) pushFromOverlay(context, '/vod/u/$mid');
    } on Object {
      if (mounted) showDsToast(context: context, title: context.t.common.loadFailed, status: DsStatus.danger);
    }
  }

  Future<void> _addToView() async {
    final aid = widget.video.aid ?? 0;
    if (aid <= 0) return;
    if (!_signedIn) {
      // The verdict waits for the account store: unknown raises no door.
      if (ref.read(accountsProvider).ready) await showVodSignInPrompt(context);
      return;
    }
    final t = context.t;
    try {
      await ref.read(vodClientProvider).watchLaterAdd(aid: aid);
      if (!mounted) return;
      showDsToast(context: context, title: t.vod.toViewAddAdded, status: DsStatus.success);
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: t.vod.toViewAddFailed, status: DsStatus.danger);
    }
  }

  Future<void> _favouriteBili() async {
    final aid = widget.video.aid ?? 0;
    if (aid <= 0) return;
    if (!_signedIn) {
      // The verdict waits for the account store: unknown raises no door.
      if (ref.read(accountsProvider).ready) await showVodSignInPrompt(context);
      return;
    }
    if (!mounted) return;
    await showVodFavPicker(context, aid: aid);
  }

  Future<void> _copyLink() async {
    final bvid = _bvid;
    if (bvid.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: vodArchiveLink(bvid)));
    if (!mounted) return;
    showDsToast(context: context, title: context.t.vod.linkCopied, status: DsStatus.success);
  }

  Future<void> _downloadFirst() async {
    final bvid = _bvid;
    if (bvid.isEmpty) return;
    final t = context.t;
    try {
      final client = ref.read(vodClientProvider);
      final detail = await client.detail(bvid);
      final part = detail.parts.firstOrNull;
      if (part == null) throw StateError('no parts');
      final result = await ref
          .read(vodDownloadsProvider.notifier)
          .download(
            bvid: bvid,
            cid: part.cid,
            title: detail.title,
            part: part.title,
            index: part.page,
            parts: detail.parts.length,
            qn: ref.read(vodDownloadQualityProvider).qn,
            cover: detail.coverUrl ?? '',
          );
      if (!mounted) return;
      switch (result.outcome) {
        case VodDownloadEnqueue.queued:
          showDsToast(context: context, title: t.settings.downloadQueuedNotice, status: DsStatus.success);
        case VodDownloadEnqueue.duplicate:
          showDsToast(context: context, title: t.player.downloadDuplicate, status: DsStatus.info);
        case VodDownloadEnqueue.failed:
          showDsToast(
            context: context,
            title: t.settings.downloadStatusFailed,
            description: result.error,
            status: DsStatus.danger,
          );
      }
    } on Object {
      if (mounted) showDsToast(context: context, title: t.settings.downloadStatusFailed, status: DsStatus.danger);
    }
  }

  List<DsMenuItem> _defaultMenuItems(BuildContext context) {
    if (!widget.enableDefaultMenu || _bvid.isEmpty) return const [];
    final t = context.t;
    final aid = widget.video.aid ?? 0;
    return [
      DsMenuItem(leading: const DsIcon(DsIcons.play), label: Text(t.player.play), onPressed: _openDetail),
      DsMenuItem(
        leading: const DsIcon(DsIcons.user),
        label: Text(t.vod.upHome),
        onPressed: () => unawaited(_openUploader()),
      ),
      if (aid > 0)
        DsMenuItem(
          leading: const DsIcon(DsIcons.clock3),
          label: Text(t.vod.toViewAdd),
          onPressed: () => unawaited(_addToView()),
        ),
      if (aid > 0)
        DsMenuItem(
          leading: const DsIcon(DsIcons.star),
          label: Text(t.vod.biliFavFolder),
          onPressed: () => unawaited(_favouriteBili()),
        ),
      DsMenuItem(
        leading: const DsIcon(DsIcons.link2),
        label: Text(t.vod.copyLink),
        onPressed: () => unawaited(_copyLink()),
      ),
      DsMenuItem(
        leading: const DsIcon(DsIcons.download),
        label: Text(t.player.download),
        onPressed: () => unawaited(_downloadFirst()),
      ),
    ];
  }

  List<DsMenuItem> _allMenuItems(BuildContext context) {
    final extra = widget.menuBuilder?.call(context);
    final defaults = _defaultMenuItems(context);
    if (extra is MusicCoverCardMenu) return [...extra.items, ...defaults];
    return [...defaults];
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final onOpen = widget.onOpen ?? _openDetail;
    final rank = widget.rank;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final t = context.t;
    final visibility = widget.useBiliCardSettings ? ref.watch(vodCardSettingsProvider) : VodCardVisibility.standard;
    final menuItems = _allMenuItems(context);
    final count = video.playCount;
    final plays = !visibility.shows(VodCardElement.plays) || count == null || count <= 0
        ? ''
        : AudienceFormat.format(count);
    final uploaderName = (video.uploader ?? '').trim();
    final uploader = visibility.shows(VodCardElement.uploader) ? uploaderName : '';
    final avatarUrl = ((widget.uploaderAvatar ?? video.uploaderAvatar) ?? '').trim();
    final danmaku = switch (video.danmakuCount) {
      final value? when value > 0 && visibility.shows(VodCardElement.danmaku) => AudienceFormat.format(value),
      _ => '',
    };
    final showsDuration = visibility.shows(VodCardElement.duration) && video.duration != null;
    // The watched line's fraction: the shelf's seconds over the length, the
    // shelf's own -1 saying watched to the end.
    final watched = switch ((video.playProgress, video.duration?.inSeconds)) {
      (final seen?, final total?) when total > 0 && seen < 0 => 1.0,
      (final seen?, final total?) when total > 0 && seen > 0 => (seen / total).clamp(0.0, 1.0),
      _ => null,
    };
    final semanticLabel = [
      video.title,
      if (uploader.isNotEmpty) uploader,
      if (plays.isNotEmpty) '${t.vod.views} $plays',
      if (danmaku.isNotEmpty) '${widget.useBiliCardSettings ? t.vod.danmaku : t.huya.comments} $danmaku',
      if (showsDuration) '${t.vod.duration} ${mediaDurationText(video.duration!)}',
      if (rank != null) '#$rank',
    ].join(', ');
    if (widget.listRow) {
      return DsContextMenuRegion(
        items: menuItems,
        semanticLabel: video.title,
        child: _VodListRow(
          video: video,
          title: video.title,
          uploader: uploader,
          plays: plays,
          danmaku: danmaku,
          showsUploader: visibility.shows(VodCardElement.uploader),
          trailing:
              widget.trailing ??
              (menuItems.isEmpty
                  ? null
                  : DsMenuAnchor(
                      semanticLabel: t.common.more,
                      items: menuItems,
                      builder: (context, controller, _) => DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        semanticLabel: t.common.more,
                        icon: const DsIcon(DsIcons.ellipsisVertical, size: 18),
                        onPressed: controller.toggle,
                      ),
                    )),
          onOpen: onOpen,
          semanticLabel: semanticLabel,
        ),
      );
    }
    // The information area, in the live card's shape: the uploader's
    // picture at its start, then the name and the uploader aligned beside
    // it, both beginning at the same edge. A function of the card's own
    // width — the two-column tile and other small cards shrink the face and
    // the paddings, so the words keep their room; it is built inside the
    // card's own measure below, and the flex wraps it only where a height
    // actually came.
    Widget info({required bool compact, required bool mini}) => Padding(
      padding: mini || compact
          ? const EdgeInsets.fromLTRB(DsSpace.s8, DsSpace.s4, DsSpace.s8, DsSpace.s6)
          : const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s8),
      child: mini
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s3,
              children: [
                Text(
                  video.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.bodyStrong.copyWith(color: colors.text, height: 1.2),
                ),
                Row(
                  spacing: DsSpace.s4,
                  children: [
                    if (visibility.shows(VodCardElement.avatar))
                      if (avatarUrl.isEmpty)
                        VodUploaderMark(
                          size: DsSize.xs,
                          semanticLabel: uploaderName.isEmpty ? video.title : uploaderName,
                        )
                      else
                        DsAvatar(
                          initials: uploaderName.isEmpty ? null : avatarInitials(uploaderName),
                          image: cachedImage(avatarUrl, policy: ImageCachePolicies.avatar),
                          size: DsSize.xs,
                          semanticLabel: uploaderName.isEmpty ? video.title : uploaderName,
                        ),
                    if (uploader.isNotEmpty)
                      Expanded(
                        child: Text(
                          uploader,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: colors.textMuted, fontSize: 10.5),
                        ),
                      ),
                    if (plays.isNotEmpty) _VodMiniStat(icon: DsIcons.play, label: plays),
                    if (danmaku.isNotEmpty) _VodMiniStat(icon: DsIcons.captions, label: danmaku),
                  ],
                ),
              ],
            )
          : Row(
              spacing: compact ? DsSpace.s6 : DsSpace.s8,
              children: [
                if (visibility.shows(VodCardElement.avatar))
                  if (avatarUrl.isEmpty)
                    VodUploaderMark(
                      size: compact ? DsSize.sm : DsSize.md,
                      semanticLabel: uploaderName.isEmpty ? video.title : uploaderName,
                    )
                  else
                    DsAvatar(
                      // A face that fails to load falls back to the name's own
                      // initials — the source did carry a picture, so the name
                      // stands in for it, not the role.
                      initials: uploaderName.isEmpty ? null : avatarInitials(uploaderName),
                      image: cachedImage(avatarUrl, policy: ImageCachePolicies.avatar),
                      size: compact ? DsSize.sm : DsSize.md,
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
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.bodyStrong.copyWith(color: colors.text, height: 1.2),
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
    );
    final card = DsCard(
      onPressed: onOpen,
      semanticLabel: semanticLabel,
      statesController: _states,
      style: DsCardStyle(
        padding: EdgeInsets.zero,
        hovered: DsCardStyle(
          background: colors.hover,
          shadows: [DsShadow(color: colors.scrim, blur: DsSpace.s20, offset: const Offset(0, DsSpace.s6))],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(theme.radii.card),
        child: LayoutBuilder(
          builder: (context, card) {
            // The small cards shrink their chrome in two steps. Compact
            // (a narrow tile) takes a smaller face, tighter paddings, and
            // cover figures whose type and gaps keep play, danmaku and the
            // length on one line. Mini (the two-column phone-width tile)
            // cannot carry three capsules on its cover at any size, so the
            // figures leave the cover for the meta line, where nothing
            // wraps; the cover keeps its length alone.
            final mini = card.maxWidth < 200;
            final compact = !mini && card.maxWidth < 240;
            return Column(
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
                      // The watched line, the history's own answer to 看到
                      // 哪里: one hairline along the cover's foot, run as far
                      // as the shelf says the archive went.
                      if (watched != null)
                        PositionedDirectional(
                          start: 0,
                          end: 0,
                          bottom: 0,
                          child: IgnorePointer(
                            child: FractionallySizedBox(
                              alignment: AlignmentDirectional.centerStart,
                              widthFactor: watched,
                              child: Container(height: 3, color: colors.accent),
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
                      if (menuItems.isNotEmpty)
                        PositionedDirectional(
                          top: DsSpace.s8,
                          end: DsSpace.s8,
                          child: MusicCoverCardMenu(semanticLabel: t.common.more, items: menuItems),
                        ),
                      if (!mini && (plays.isNotEmpty || danmaku.isNotEmpty || showsDuration))
                        PositionedDirectional(
                          start: DsSpace.s8,
                          end: DsSpace.s8,
                          bottom: compact ? DsSpace.s6 : DsSpace.s8,
                          child: LayoutBuilder(
                            builder: (context, constraints) => Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: compact ? DsSpace.s4 : DsSpace.s6,
                                    runSpacing: DsSpace.s3,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      if (plays.isNotEmpty)
                                        _CoverChip(icon: DsIcons.play, label: plays, compact: compact),
                                      if (danmaku.isNotEmpty)
                                        _CoverChip(icon: DsIcons.captions, label: danmaku, compact: compact),
                                    ],
                                  ),
                                ),
                                if (showsDuration)
                                  ConstrainedBox(
                                    constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.45),
                                    child: _VodDurationBadge(duration: video.duration!, compact: compact),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (card.maxHeight.isFinite)
                  Expanded(
                    child: info(compact: compact, mini: mini),
                  )
                else
                  info(compact: compact, mini: mini),
              ],
            );
          },
        ),
      ),
    );
    if (menuItems.isEmpty) return card;
    return DsContextMenuRegion(items: menuItems, semanticLabel: video.title, child: card);
  }
}

/// The mini tile's one figure at the meta row's end: the glyph and the
/// count in the caption's own muted ink, bare — no capsule — so the two
/// figures and the name share the tile's one line.
final class _VodMiniStat extends StatelessWidget {
  const _VodMiniStat({required this.icon, required this.label});

  final DsIconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final ink = theme.colors.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s3,
      children: [
        DsIcon(icon, size: 10, color: ink),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.numeric(theme.typography.caption.copyWith(color: ink, fontSize: 10.5)),
        ),
      ],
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
    required this.video,
    required this.title,
    required this.uploader,
    required this.plays,
    required this.danmaku,
    required this.showsUploader,
    required this.semanticLabel,
    this.trailing,
    this.onOpen,
  });

  final VodVideo video;
  final String title;
  final String uploader;
  final String plays;
  final String danmaku;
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
    final coverUrl = video.coverUrl?.trim() ?? '';
    final duration = video.duration;
    return DsCard(
      onPressed: onOpen,
      semanticLabel: semanticLabel,
      style: const DsCardStyle(padding: EdgeInsets.zero),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
          child: Row(
            spacing: DsSpace.s12,
            children: [
              SizedBox(
                width: 112,
                height: 63,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(theme.radii.control(8)),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (coverUrl.isEmpty)
                        CoverFallback(title: title, padding: const EdgeInsets.all(DsSpace.s4))
                      else
                        DsImage(
                          image: cachedImage(coverUrl, policy: ImageCachePolicies.videoCover),
                          aspectRatio: 16 / 9,
                          semanticLabel: title,
                          fallback: CoverFallback(title: title),
                        ),
                      if (duration != null)
                        PositionedDirectional(
                          end: DsSpace.s3,
                          bottom: DsSpace.s3,
                          child: _VodDurationBadge(duration: duration),
                        ),
                    ],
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
  const _CoverChip({required this.icon, required this.label, this.compact = false});

  final DsIconData icon;
  final String label;

  /// The small tile's own reading: the figure's type and glyph shrink, so
  /// two figures and the length share one line on a narrow cover.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return RoomCoverChip(
      compact: true,
      icon: icon,
      text: label,
      maxWidth: compact ? 96 : 120,
      iconSize: compact ? 11 : null,
      style: theme.typography.numeric(
        theme.typography.caption.copyWith(
          color: OnVideoColors.foreground,
          fontWeight: FontWeight.w600,
          fontSize: compact ? 10.5 : null,
        ),
      ),
    );
  }
}

/// The archive's length in a dark capsule at a cover's foot's end — the
/// station's own duration mark, its digits tabular so the count holds its
/// width while it plays. The card and the row close their covers with the
/// same capsule.
final class _VodDurationBadge extends StatelessWidget {
  const _VodDurationBadge({required this.duration, this.compact = false});

  /// The length shown.
  final Duration duration;

  /// The small tile's own reading (see [_CoverChip.compact]).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return RoomCoverChip(
      compact: true,
      text: mediaDurationText(duration),
      style: theme.typography.numeric(
        theme.typography.caption.copyWith(
          color: OnVideoColors.foreground,
          fontWeight: FontWeight.w600,
          fontSize: compact ? 10.5 : null,
        ),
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
          shadows: [DsShadow(color: colors.scrim, blur: DsSpace.s20, offset: const Offset(0, DsSpace.s6))],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(theme.radii.card),
        child: LayoutBuilder(
          builder: (context, card) {
            final poster = Stack(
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
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (card.maxHeight.isFinite)
                  Expanded(child: poster)
                else
                  AspectRatio(aspectRatio: 3 / 4, child: poster),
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
            );
          },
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

/// One user search hit as a row: the avatar, the name, the signature and the
/// figures under it. A caller that opens the uploader's space sets [onOpen]
/// and the row turns into one press target with a chevron at its end; with
/// [follow] the chevron's place goes to the follow verb instead — the
/// station's own user search keeps it there — for a viewer whose credential
/// can write.
final class VodUserRow extends ConsumerWidget {
  /// The row for [user]; [onOpen] opens the user, when there is a place to
  /// open them at.
  const VodUserRow({required this.user, this.onOpen, this.follow = false, super.key});

  /// The user shown.
  final VodUser user;

  /// Opens the user; null leaves the row inert, a display line.
  final VoidCallback? onOpen;

  /// Whether the row offers the follow verb at its end.
  final bool follow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final t = context.t;
    final avatar = user.avatar;
    final fans = user.fans;
    final videos = user.videoCount;
    final followable = follow && onOpen != null && user.mid > 0 && ref.watch(vodWriteReadyProvider);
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
          // nowhere points nowhere. Where the follow stands, it is the
          // signpost.
          if (followable)
            VodFollowButton(mid: user.mid, name: user.name)
          else if (onOpen != null)
            DsIcon(DsIcons.chevronRight, size: theme.sizes.iconSm, color: colors.textSubtle),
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
            if (length != null) '${t.vod.duration} ${mediaDurationText(length)}',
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
/// the verb's own word where the pair acts (收藏, 分享, 下载). [onLongPress] is
/// the second verb a pair can carry (the like's 一键三连); [iconOnly] drops
/// the figure for a strip too narrow to carry five of them — the glyph and
/// the semantic label still name the pair.
final class VodStatPill extends StatelessWidget {
  /// Draws the pair; [value] is the count or the verb's word.
  const VodStatPill({
    required this.icon,
    required this.label,
    required this.value,
    this.active = false,
    this.onPressed,
    this.onLongPress,
    this.iconOnly = false,
    super.key,
  });

  final DsIconData icon;
  final String label;
  final String value;
  final bool active;
  final VoidCallback? onPressed;

  /// The verb a long press runs; null leaves the press alone.
  final VoidCallback? onLongPress;

  /// Whether only the glyph shows.
  final bool iconOnly;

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
        constraints: const BoxConstraints(minHeight: 32),
        padding: EdgeInsetsDirectional.only(start: DsSpace.s8, end: iconOnly ? DsSpace.s8 : DsSpace.s12),
        decoration: BoxDecoration(
          // A quiet pair at rest — one row of the page's own ink, not six
          // boxed controls shouting over each other; the pointer's wash and
          // the active tint are the only fills that ever stand behind it.
          color: active
              ? colors.accentTint
              : lit
              ? colors.hover
              : null,
          borderRadius: BorderRadius.circular(theme.radii.control(32)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s4,
          children: [
            DsIcon(icon, size: 16, color: tone),
            if (!iconOnly)
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.numeric(theme.typography.caption).copyWith(color: tone),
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
      onLongPress: onLongPress,
      builder: (context, states, _) => DsFocusRing(
        focused: states.contains(WidgetState.focused),
        borderRadius: BorderRadius.circular(theme.radii.control(36)),
        child: pair(states),
      ),
    );
  }
}
