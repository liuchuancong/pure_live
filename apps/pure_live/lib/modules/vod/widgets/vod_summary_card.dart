/// The station's own summary of an archive — its AI 视频总结 — the card
/// over the comments: the sparkles and its name in the head, the paragraph
/// folded to three lines until asked for the rest, and the outline under
/// it, each point a door to the moment it names. The card stands only when
/// the station has a summary and the viewer has not stood it down; it is
/// the station's reading, drawn in the app's own voice.
library;

import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/playback/vod_playback_settings.dart' show vodPlaybackSettingsProvider;
import 'package:pure_live/modules/vod/social/vod_view_extras.dart' show vodSummaryProvider;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart' show vodDurationText;

/// The archive's summary card; [onSeek] moves the picture to an outline
/// point's moment.
final class VodSummaryCard extends ConsumerStatefulWidget {
  /// Draws the card for the archive [aid]'s part [cid].
  const VodSummaryCard({required this.aid, required this.cid, required this.upMid, required this.onSeek, super.key});

  final int aid;
  final int cid;
  final int upMid;
  final ValueChanged<Duration> onSeek;

  @override
  ConsumerState<VodSummaryCard> createState() => _VodSummaryCardState();
}

final class _VodSummaryCardState extends ConsumerState<VodSummaryCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(vodPlaybackSettingsProvider.select((settings) => settings.showAiSummary))) {
      return const SizedBox.shrink();
    }
    // Only a landed, non-empty answer draws: the wait and every refusal are
    // silence, so the floor never shows a card to take back.
    final summary = ref.watch(vodSummaryProvider(widget.aid, widget.cid, widget.upMid)).value;
    if (summary == null || (summary.summary.trim().isEmpty && summary.outline.isEmpty)) {
      return const SizedBox.shrink();
    }
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final expanded = _expanded;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: DsSpace.s8),
      child: DsCard(
        onPressed: () => setState(() => _expanded = !expanded),
        semanticLabel: t.vod.aiSummaryTitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsSpace.s6,
          children: [
            Row(
              spacing: DsSpace.s6,
              children: [
                DsIcon(DsIcons.sparkles, size: theme.sizes.iconSm, color: colors.accentText),
                Text(t.vod.aiSummaryTitle, style: theme.typography.labelStrong.copyWith(color: colors.text)),
                const Spacer(),
                DsIcon(
                  expanded ? DsIcons.chevronUp : DsIcons.chevronDown,
                  size: theme.sizes.iconSm,
                  color: colors.textMuted,
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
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
                  // The outline is the card's own doors: each point a row
                  // with its moment first, the way the station writes it.
                  if (expanded && summary.outline.isNotEmpty)
                    for (final point in summary.outline)
                      DsPressable(
                        semanticLabel: '${vodDurationText(point.at)} ${point.title}',
                        onPressed: () {
                          unawaited(HapticFeedback.selectionClick());
                          widget.onSeek(point.at);
                        },
                        builder: (context, states, _) {
                          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                          return Padding(
                            padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: DsSpace.s8,
                              children: [
                                SizedBox(
                                  width: 44,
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
                  // Folded, the outline is one line: how many stretches it names.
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
