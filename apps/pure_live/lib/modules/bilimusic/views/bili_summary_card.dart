import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/social/vod_view_extras.dart' show vodSummaryProvider;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show vodDurationText;

/// B站 AI 视频总结卡：只在 `summary` 成功返回且非空时显示；加载中、失败、
/// 无权限或未生成一律静默 `SizedBox.shrink()`，绝不画报错红条。
final class BiliSummaryCard extends StatefulWidget {
  const BiliSummaryCard({required this.aid, required this.cid, required this.upMid, required this.onSeek, super.key});

  final int aid;
  final int cid;
  final int upMid;
  final ValueChanged<Duration> onSeek;

  @override
  State<BiliSummaryCard> createState() => _BiliSummaryCardState();
}

final class _BiliSummaryCardState extends State<BiliSummaryCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    if (widget.aid <= 0 || widget.cid <= 0) return const SizedBox.shrink();
    return _BiliSummaryCardReader(
      key: ValueKey('bili-summary-${widget.aid}-${widget.cid}-${widget.upMid}'),
      aid: widget.aid,
      cid: widget.cid,
      upMid: widget.upMid,
      expanded: _expanded,
      onToggleExpanded: () => setState(() => _expanded = !_expanded),
      onSeek: widget.onSeek,
    );
  }
}

final class _BiliSummaryCardReader extends ConsumerWidget {
  const _BiliSummaryCardReader({
    required this.aid,
    required this.cid,
    required this.upMid,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onSeek,
    super.key,
  });

  final int aid;
  final int cid;
  final int upMid;
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(vodSummaryProvider(aid, cid, upMid)).value;
    if (summary == null || (summary.summary.trim().isEmpty && summary.outline.isEmpty)) {
      return const SizedBox.shrink();
    }
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final motion = DsTheme.motionOf(context);

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: DsSpace.s8),
      child: DsCard(
        onPressed: onToggleExpanded,
        semanticLabel: t.vod.aiSummaryTitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsSpace.s6,
          children: [
            Row(
              spacing: DsSpace.s6,
              children: [
                DsIcon(DsIcons.sparkles, size: theme.sizes.iconSm, color: colors.accentText),
                Expanded(
                  child: Text(
                    t.vod.aiSummaryTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.labelStrong.copyWith(color: colors.text),
                  ),
                ),
                DsIcon(
                  expanded ? DsIcons.chevronUp : DsIcons.chevronDown,
                  size: theme.sizes.iconSm,
                  color: colors.textMuted,
                ),
              ],
            ),
            AnimatedSize(
              duration: motion.toneDuration,
              curve: motion.toneCurve,
              alignment: AlignmentDirectional.topStart,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s6,
                children: [
                  if (summary.summary.trim().isNotEmpty)
                    Text(
                      summary.summary.trim(),
                      maxLines: expanded ? null : 3,
                      overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
                      style: theme.typography.body.copyWith(color: colors.text, height: 1.5),
                    ),
                  if (expanded && summary.outline.isNotEmpty)
                    for (final point in summary.outline)
                      DsPressable(
                        semanticLabel: '${vodDurationText(point.at)} ${point.title}',
                        onPressed: () => onSeek(point.at),
                        builder: (context, states, _) {
                          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                          return Padding(
                            padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: DsSpace.s8,
                              children: [
                                SizedBox(
                                  width: 46,
                                  child: Text(
                                    vodDurationText(point.at),
                                    style: theme.typography.numeric(
                                      theme.typography.caption.copyWith(
                                        color: lit ? colors.accentText : colors.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    point.title,
                                    style: theme.typography.body.copyWith(color: lit ? colors.accentText : colors.text),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  if (!expanded && summary.outline.isNotEmpty)
                    Text(
                      t.vod.aiSummaryOutlineCount(count: summary.outline.length),
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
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
