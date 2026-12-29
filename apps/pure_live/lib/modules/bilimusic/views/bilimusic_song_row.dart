import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/views/bili_row_menu.dart';
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/shared.dart' show MusicRowPill, MusicRowPillTone, cachedImage;

const double _kBiliIndexWidth = 30;
const double _kBiliCoverWidth = 64;
const double _kBiliCoverHeight = 36;
const double _kBiliDurationWidth = 52;
const double _kBiliUploaderWidth = 168;
const double _kBiliSlotW = 40;
const double _kBiliHandleSlotW = 36;
const double _kBiliTailGap = 4;

/// The row's own base height: two text lines inside vertical padding; rows
/// may grow at larger text scales (`minHeight`, never a fixed clip height).
const double kBiliSongRowHeight = 56;

/// Column geometry shared by [BiliSongTableHeader] and [BiliSongRow] so both
/// always compute identical fixed widths and tail slot widths from the same
/// real `rowW`.
final class BiliSongRowSpec {
  const BiliSongRowSpec({
    required this.showIndex,
    required this.idxW,
    required this.artW,
    required this.showUploader,
    required this.uploaderW,
    required this.showDuration,
    required this.durW,
    required this.showInlineFavorite,
    required this.reorderHandle,
    required this.tailSlotWidths,
  });

  final bool showIndex;
  final double idxW;
  final double artW;
  final bool showUploader;
  final double uploaderW;
  final bool showDuration;
  final double durW;
  final bool showInlineFavorite;
  final bool reorderHandle;
  final List<double> tailSlotWidths;

  double get tailW {
    if (tailSlotWidths.isEmpty) return 0;
    return tailSlotWidths.fold<double>(0, (sum, w) => sum + w) + _kBiliTailGap * (tailSlotWidths.length - 1);
  }
}

/// The one pure width ruler for song tables: `<460` tail is `⋮` only, `460+`
/// adds a heart and the duration column, `680+` adds the UP/uploader column.
BiliSongRowSpec biliSongRowSpecForWidth(
  double rowW, {
  bool showIndex = true,
  bool hasFavorite = true,
  bool reorderHandle = false,
}) {
  final showInlineFavorite = !reorderHandle && hasFavorite && rowW >= 460;
  final tailWidths = <double>[
    if (reorderHandle) _kBiliHandleSlotW,
    if (showInlineFavorite) _kBiliSlotW,
    _kBiliSlotW, // the one overflow menu slot — always present
  ];
  return BiliSongRowSpec(
    showIndex: showIndex,
    idxW: showIndex ? _kBiliIndexWidth : 0,
    artW: _kBiliCoverWidth,
    showUploader: rowW >= 680,
    uploaderW: _kBiliUploaderWidth,
    showDuration: rowW >= 460,
    durW: _kBiliDurationWidth,
    showInlineFavorite: showInlineFavorite,
    reorderHandle: reorderHandle,
    tailSlotWidths: List<double>.unmodifiable(tailWidths),
  );
}

/// Formats milliseconds into `mm:ss` or `h:mm:ss`.
String biliFormatClock(int milliseconds) {
  if (milliseconds <= 0) return '--:--';
  final total = Duration(milliseconds: milliseconds);
  final hours = total.inHours;
  final minutes = total.inMinutes % 60;
  final seconds = total.inSeconds % 60;
  String two(int value) => value.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:${two(minutes)}:${two(seconds)}' : '${two(minutes)}:${two(seconds)}';
}

/// Table header aligned slot-for-slot with [BiliSongRow]. Pass the same
/// `showIndex`, `hasFavorite` and `reorderHandle` values as the rows below it.
final class BiliSongTableHeader extends StatelessWidget {
  const BiliSongTableHeader({
    this.showIndex = true,
    this.hasFavorite = true,
    this.reorderHandle = false,
    super.key,
  });

  final bool showIndex;
  final bool hasFavorite;
  final bool reorderHandle;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final style = theme.typography.caption.copyWith(color: colors.textSubtle);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite ? constraints.maxWidth : 680.0;
        final spec = biliSongRowSpecForWidth(
          width,
          showIndex: showIndex,
          hasFavorite: hasFavorite,
          reorderHandle: reorderHandle,
        );
        return Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
          child: Row(
            spacing: DsSpace.s12,
            children: [
              if (spec.showIndex)
                SizedBox(
                  width: spec.idxW,
                  child: Text('#', textAlign: TextAlign.center, style: style, maxLines: 1),
                ),
              SizedBox(width: spec.artW),
              Expanded(
                child: Text(t.bilimusic.columnTitle, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              if (spec.showUploader)
                SizedBox(
                  width: spec.uploaderW,
                  child: Text(t.bilimusic.columnUploader, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              if (spec.showDuration)
                SizedBox(
                  width: spec.durW,
                  child: Text(
                    t.bilimusic.columnDuration,
                    textAlign: TextAlign.end,
                    style: style,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              SizedBox(width: spec.tailW),
            ],
          ),
        );
      },
    );
  }
}

/// Product-grade BiliMusic song row:
/// - measured `rowW` three tiers via [biliSongRowSpecForWidth];
/// - natural fixed tail slots (never `Flexible(flex: 1)` squeezed to 1/9 width);
/// - one inline heart at most (replaced by the drag handle in organize mode)
///   plus the unique `⋮`, automatically removed from `menuActions`;
/// - 16:9 fixed cover slot (64×36, also reserved when the cover is missing);
/// - right-click / long-press / screen-reader menu from the exact same list.
final class BiliSongRow extends StatelessWidget {
  const BiliSongRow({
    required this.song,
    required this.playing,
    required this.onPlay,
    this.leadingIndex,
    this.indexLabel,
    this.menuActions = const [],
    this.favorite = false,
    this.onToggleFavorite,
    this.reorderHandle = false,
    this.resumePositionMs,
    this.offline = false,
    this.rankAccent = false,
    super.key,
  });

  final BiliSong song;
  final bool playing;
  final VoidCallback onPlay;
  final int? leadingIndex;
  final String? indexLabel;
  final List<BiliRowMenuAction> menuActions;
  final bool favorite;
  final VoidCallback? onToggleFavorite;
  final bool reorderHandle;
  final bool rankAccent;
  final int? resumePositionMs;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final uploader = song.up.isEmpty ? 'Bilibili' : song.up;
    final hasResume = resumePositionMs != null && resumePositionMs! > 3000;
    final hasFav = onToggleFavorite != null;
    final effectiveMenu = dedupeBiliMenuActions(menuActions);

    return LayoutBuilder(
      builder: (context, constraints) {
        final rowW = constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
        final spec = biliSongRowSpecForWidth(
          rowW,
          showIndex: leadingIndex != null,
          hasFavorite: hasFav,
          reorderHandle: reorderHandle,
        );
        final inlineIds = <String>{if (spec.showInlineFavorite) 'favorite'};
        final overflowActions = dedupeBiliMenuActions(effectiveMenu, inlineIds: inlineIds);

        final label = indexLabel ??
            (song.partCount > 1 ? 'P${song.partIndex}' : '${leadingIndex ?? ''}');
        final Widget? pill = offline
            ? MusicRowPill(t.bilimusic.downloadedBadge, tone: MusicRowPillTone.success)
            : hasResume
            ? MusicRowPill(biliFormatClock(resumePositionMs!))
            : song.partCount > 1
            ? MusicRowPill(t.bilimusic.parts(count: song.partCount), tone: MusicRowPillTone.accent)
            : null;

        final tailChildren = <Widget>[
          if (spec.reorderHandle) ...[
            const SizedBox(width: _kBiliHandleSlotW, child: Center(child: DsReorderableHandle())),
            if (spec.tailSlotWidths.length > 1) const SizedBox(width: _kBiliTailGap),
          ],
          if (spec.showInlineFavorite) ...[
            SizedBox(
              width: _kBiliSlotW,
              height: _kBiliSlotW,
              child: Center(
                child: DsTooltip(
                  message: favorite ? t.bilimusic.unlikeLocal : t.bilimusic.likeLocal,
                  excludeFromSemantics: true,
                  child: DsButton.icon(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    semanticLabel: favorite ? t.bilimusic.unlikeLocal : t.bilimusic.likeLocal,
                    onPressed: onToggleFavorite,
                    icon: DsIcon(
                      DsIcons.heart,
                      size: 15,
                      color: favorite ? colors.danger.fill : null,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: _kBiliTailGap),
          ],
          biliOverflowButton(
            context,
            actions: overflowActions,
            semanticLabel: t.common.more,
          ),
        ];

        final row = DsPressable(
          onPressed: onPlay,
          builder: (context, states, _) {
            final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
            return Container(
              constraints: const BoxConstraints(minHeight: kBiliSongRowHeight),
              padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
              decoration: DsBoxDecoration(
                color: playing ? colors.accentTint : hovered ? colors.hover : null,
                borderRadius: BorderRadius.circular(theme.radii.control(theme.sizes.md)),
              ),
              child: Stack(
                children: [
                  if (playing)
                    PositionedDirectional(
                      start: 0,
                      top: 8,
                      bottom: 8,
                      width: 3,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.accent,
                          borderRadius: BorderRadius.circular(1.5),
                        ),
                      ),
                    ),
                  Row(
                    spacing: DsSpace.s12,
                    children: [
                      if (spec.showIndex)
                        SizedBox(
                          width: spec.idxW,
                          child: playing
                              ? Center(child: DsIcon(DsIcons.audioLines, size: 16, color: colors.accent))
                              : Text(
                                  label,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.numeric(
                                    theme.typography.caption.copyWith(
                                      color: rankAccent && leadingIndex != null && leadingIndex! >= 1 && leadingIndex! <= 3
                                          ? [colors.danger.fill, colors.warning.fill, colors.accent][leadingIndex! - 1]
                                          : colors.textSubtle,
                                      fontWeight: rankAccent && leadingIndex != null && leadingIndex! <= 3
                                          ? FontWeight.w800
                                          : null,
                                    ),
                                  ),
                                ),
                        ),
                      _BiliRowCover(song: song, playing: playing),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          spacing: 3,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    song.displayTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.typography.body.copyWith(
                                      color: playing ? colors.accentText : colors.text,
                                      fontWeight: playing ? FontWeight.w600 : FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (pill != null) Padding(padding: const EdgeInsetsDirectional.only(start: 6), child: pill),
                              ],
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    !spec.showUploader &&
                                            song.archiveTitle.trim().isNotEmpty &&
                                            song.archiveTitle.trim() != song.title.trim()
                                        ? '$uploader · ${song.archiveTitle}'
                                        : uploader,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (spec.showUploader)
                        SizedBox(
                          width: spec.uploaderW,
                          child: Text(
                            uploader,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(color: colors.textMuted),
                          ),
                        ),
                      if (spec.showDuration)
                        SizedBox(
                          width: spec.durW,
                          child: Text(
                            song.durationMs > 0 ? biliFormatClock(song.durationMs) : '',
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.numeric(
                              theme.typography.caption.copyWith(color: colors.textSubtle),
                            ),
                          ),
                        ),
                      SizedBox(
                        width: spec.tailW,
                        child: Row(mainAxisSize: MainAxisSize.min, children: tailChildren),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );

        if (overflowActions.isEmpty) return row;
        return DsContextMenuRegion(
          semanticLabel: song.displayTitle,
          items: biliDsMenuItems(overflowActions),
          child: row,
        );
      },
    );
  }
}

final class _BiliRowCover extends ConsumerWidget {
  const _BiliRowCover({required this.song, required this.playing});

  final BiliSong song;
  final bool playing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final busy = ref.watch(biliSongActionBusyProvider.select((set) => set.contains(song.bvid)));
    final cover = song.cover.trim().isEmpty ? null : cachedImage(song.cover, policy: ImageCachePolicies.videoCover);
    return ClipRRect(
      borderRadius: BorderRadius.circular(theme.radii.control(_kBiliCoverHeight)),
      child: SizedBox(
        width: _kBiliCoverWidth,
        height: _kBiliCoverHeight,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (cover == null)
              ColoredBox(
                color: colors.control,
                child: Center(child: DsIcon(DsIcons.music, size: 16, color: colors.textMuted)),
              )
            else
              DsImage(
                image: cover,
                width: _kBiliCoverWidth,
                height: _kBiliCoverHeight,
                semanticLabel: song.title,
                fallback: ColoredBox(
                  color: colors.control,
                  child: Center(child: DsIcon(DsIcons.music, size: 16, color: colors.textMuted)),
                ),
              ),
            if (busy)
              const ColoredBox(
                color: OnVideoColors.dimLight,
                child: Center(child: DsSpinner()),
              )
            else if (playing)
              const ColoredBox(
                color: OnVideoColors.dimLight,
                child: Center(child: DsIcon(DsIcons.audioLines, size: 16, color: OnVideoColors.foreground)),
              ),
          ],
        ),
      ),
    );
  }
}
