import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show VodVideo;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/shared.dart';

/// The information area under a Huya card's cover: the uploader's picture at
/// its start with the name and the uploader beside it — the block the feed's
/// tile measures its cover against.
const double kHuyaCardInfoExtent = 80;

/// The list row's tile height: the design the row draws within — a cover, two
/// title lines and the figures line, centred in the tile. The feed scales it
/// with the viewer's text.
const double kHuyaCardListDesignHeight = 88;

/// One Huya video as a card — the station's own, carrying nothing of another
/// station's menus, settings or previews. [listRow] draws the feed's list
/// layout (a cover-led row) instead of the grid's cover tile; [rank] is the
/// board's 1-based position, shown over the cover where a wall ranks;
/// [trailing] is the row's own end control; [menuBuilder] is the tile's
/// corner menu — its entries also answer a right click and a long press.
final class HuyaVideoCard extends StatefulWidget {
  const HuyaVideoCard({
    required this.video,
    required this.onOpen,
    this.rank,
    this.listRow = false,
    this.trailing,
    this.menuBuilder,
    super.key,
  });

  /// The video shown.
  final VodVideo video;

  /// Opens the video.
  final VoidCallback onOpen;

  /// A 1-based ranking position, shown over the cover when this is a board.
  final int? rank;

  /// Whether this is the feed's list layout, not its grid.
  final bool listRow;

  /// The row's end control; a list-form-only slot (a grid tile has no row to
  /// end).
  final Widget? trailing;

  /// The tile's corner menu; null leaves the card without one.
  final WidgetBuilder? menuBuilder;

  @override
  State<HuyaVideoCard> createState() => _HuyaVideoCardState();
}

final class _HuyaVideoCardState extends State<HuyaVideoCard> {
  /// The card's own interaction states, observed through the pressable: the
  /// cover's hover answer rides them, a press rebuilds nothing.
  final WidgetStatesController _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final t = context.t;
    final rank = widget.rank;
    final colors = DsTheme.colorsOf(context);
    final menu = widget.menuBuilder?.call(context);
    final menuItems = menu is MusicCoverCardMenu ? menu.items : const <DsMenuItem>[];
    final count = video.playCount;
    final plays = count == null || count <= 0 ? '' : AudienceFormat.format(count);
    final uploaderName = (video.uploader ?? '').trim();
    final avatarUrl = (video.uploaderAvatar ?? '').trim();
    // The station's second figure is its comment count, read where another
    // station prints its danmaku.
    final comments = switch (video.danmakuCount) {
      final value? when value > 0 => AudienceFormat.format(value),
      _ => '',
    };
    final duration = video.duration;
    final semanticLabel = [
      video.title,
      if (uploaderName.isNotEmpty) uploaderName,
      if (plays.isNotEmpty) '${t.huya.views} $plays',
      if (comments.isNotEmpty) '${t.huya.comments} $comments',
      if (duration != null) mediaDurationText(duration),
      if (rank != null) '#$rank',
    ].join(', ');
    if (widget.listRow) {
      return DsContextMenuRegion(
        items: menuItems,
        semanticLabel: video.title,
        child: _ListRow(
          video: video,
          uploader: uploaderName,
          plays: plays,
          comments: comments,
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
          onOpen: widget.onOpen,
          semanticLabel: semanticLabel,
        ),
      );
    }
    final theme = DsTheme.of(context);
    // The information area: the uploader's picture at its start, then the
    // name and the uploader beside it, both beginning at the same edge.
    final Widget info = Padding(
      padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s8),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          if (avatarUrl.isEmpty)
            _UploaderMark(size: DsSize.md, semanticLabel: uploaderName.isEmpty ? video.title : uploaderName)
          else
            DsAvatar(
              // A face that fails to load falls back to the name's own
              // initials — the source did carry a picture, so the name
              // stands in for it, not the role.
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.bodyStrong.copyWith(color: colors.text, height: 1.2),
                ),
                if (uploaderName.isNotEmpty)
                  Text(
                    uploaderName,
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
      onPressed: widget.onOpen,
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
          builder: (context, card) => Column(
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
                      child: _cover(video),
                    ),
                    const Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(decoration: BoxDecoration(gradient: kRoomCoverScrim)),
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
                    if (plays.isNotEmpty || comments.isNotEmpty || duration != null)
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
                                    if (plays.isNotEmpty) _CoverChip(icon: DsIcons.play, label: plays),
                                    if (comments.isNotEmpty) _CoverChip(icon: DsIcons.captions, label: comments),
                                  ],
                                ),
                              ),
                              if (duration != null)
                                ConstrainedBox(
                                  constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.45),
                                  child: _DurationBadge(duration: duration),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (card.maxHeight.isFinite) Expanded(child: info) else info,
            ],
          ),
        ),
      ),
    );
    if (menuItems.isEmpty) return card;
    return DsContextMenuRegion(items: menuItems, semanticLabel: video.title, child: card);
  }
}

/// One Huya video as the player page's related row: the cover on the left
/// with its length in a capsule, the title and one figures line on the right.
/// [compact] is the rail cut — a narrower cover and the title at the body's
/// weight — the shape a side column needs to keep its words readable.
final class HuyaVideoRow extends StatelessWidget {
  const HuyaVideoRow({required this.video, required this.onOpen, this.compact = false, super.key});

  /// The video shown.
  final VodVideo video;

  /// Opens the video.
  final VoidCallback onOpen;

  /// The rail cut of the row.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final video = this.video;
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final count = video.playCount;
    final plays = count == null || count <= 0 ? '' : AudienceFormat.format(count);
    final comments = switch (video.danmakuCount) {
      final value? when value > 0 => AudienceFormat.format(value),
      _ => '',
    };
    final note = (video.uploader ?? '').trim();
    final duration = video.duration;
    final rowLabel = [
      video.title,
      if (note.isNotEmpty) note,
      if (plays.isNotEmpty) '${t.huya.views} $plays',
      if (comments.isNotEmpty) '${t.huya.comments} $comments',
      if (duration != null) mediaDurationText(duration),
    ].join(', ');
    return DsCard(
      onPressed: onOpen,
      semanticLabel: rowLabel,
      style: DsCardStyle(
        padding: const EdgeInsets.all(DsSpace.s8),
        hovered: DsCardStyle(background: colors.hover),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The rail cut: the cover takes the rail's share — a sliver cover
          // starves the row's words of a partner, and the rail is where a
          // viewer picks the next thing by its thumbnail.
          final coverWidth = compact
              ? (constraints.maxWidth < 360 ? 116.0 : 132.0)
              : constraints.maxWidth < 360
              ? 120.0
              : constraints.maxWidth < 520
              ? 112.0
              : 148.0;
          return Row(
            // The tile's height is the row's budget, not its content's: the
            // row rides the middle.
            spacing: compact ? DsSpace.s8 : DsSpace.s12,
            children: [
              SizedBox(
                width: coverWidth,
                child: ClipRRect(
                  // The row's own card is the container: the cover's corners
                  // stay concentric with it and follow the theme's corner
                  // style.
                  borderRadius: BorderRadius.circular(theme.radii.nested(theme.radii.card, DsSpace.s8)),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _cover(video),
                        const Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(decoration: BoxDecoration(gradient: kRoomCoverScrim)),
                          ),
                        ),
                        if (duration != null)
                          PositionedDirectional(
                            bottom: DsSpace.s4,
                            end: DsSpace.s4,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: coverWidth - DsSpace.s8),
                              child: _DurationBadge(duration: duration),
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
                    // The rail cut keeps the words to two lines at the body's
                    // own weight; the page-width row keeps its bold.
                    Text(
                      video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.copyWith(
                        fontWeight: compact ? null : FontWeight.w600,
                        color: colors.text,
                      ),
                    ),
                    if (note.isNotEmpty || plays.isNotEmpty || comments.isNotEmpty)
                      _RowMeta(note: note, plays: plays, comments: comments),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The cover, or the theme's stand-in.
Widget _cover(VodVideo video) {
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

/// The card's list form: the cover leads, the words and the figures follow.
/// The tile's height comes from the feed ([kHuyaCardListDesignHeight]); the
/// row centres in it.
final class _ListRow extends StatelessWidget {
  const _ListRow({
    required this.video,
    required this.uploader,
    required this.plays,
    required this.comments,
    required this.semanticLabel,
    this.trailing,
    this.onOpen,
  });

  final VodVideo video;
  final String uploader;
  final String plays;
  final String comments;
  final String semanticLabel;
  final Widget? trailing;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final title = video.title;
    final hasMeta = uploader.isNotEmpty || plays.isNotEmpty || comments.isNotEmpty;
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
                          child: _DurationBadge(duration: duration),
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
                    if (hasMeta) _RowMeta(note: uploader, plays: plays, comments: comments),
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

/// The row's one figures line: the uploader, then the play and comment
/// figures with their glyphs. One line with an ellipsis rather than a fold.
final class _RowMeta extends StatelessWidget {
  const _RowMeta({required this.note, required this.plays, required this.comments});

  /// The line's opening words; empty leaves them out.
  final String note;

  /// The formatted play count; empty leaves it out.
  final String plays;

  /// The formatted comment count; empty leaves it out.
  final String comments;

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
          if (comments.isNotEmpty) ...[
            if (note.isNotEmpty || plays.isNotEmpty) gap,
            figure(DsIcons.captions, comments),
          ],
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}

/// One figure printed on a cover: a small glyph and its count in a dark
/// capsule, the shape the cards use for the same corner.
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

/// The video's length in a dark capsule at a cover's foot's end, its digits
/// tabular so the count holds its width.
final class _DurationBadge extends StatelessWidget {
  const _DurationBadge({required this.duration});

  /// The length shown.
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return RoomCoverChip(
      compact: true,
      text: mediaDurationText(duration),
      style: theme.typography.numeric(
        theme.typography.caption.copyWith(color: OnVideoColors.foreground, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// The mark an uploader's spot falls back to when the source carried no
/// face: a quiet person glyph on the field ink, the same diameter [DsAvatar]
/// draws at [size].
final class _UploaderMark extends StatelessWidget {
  const _UploaderMark({required this.size, this.semanticLabel});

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
