/// The 影视 page's 时间表: the days around today as a strip of chips with
/// today chosen, and under them the episodes the station airs on the chosen
/// day — when each goes up, its cover, its name and its number — each a
/// door into its season. The schedule is read once per catalogue; a station
/// that would not answer leaves the strip empty, and the face says so with
/// the way to ask again.
library;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show VodTimelineDay, VodTimelineItem;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/vod/pgc/vod_pgc.dart' show vodTimelineProvider;
import 'package:pure_live/modules/vod/widgets/vod_watch_shell.dart' show VodRetryAlert;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:pure_live/shared/widgets/cover_fallback.dart' show CoverFallback;
import 'package:pure_live/shared/widgets/skeletons.dart' show SkeletonRows;

/// The catalogue's schedule; [onOpen] opens an episode's season.
final class VodTimelineView extends ConsumerStatefulWidget {
  /// Draws the schedule of the catalogue [type] over [scrollController].
  const VodTimelineView({required this.type, required this.scrollController, required this.onOpen, super.key});

  final int type;
  final ScrollController scrollController;
  final void Function(int seasonId, int? episodeId) onOpen;

  @override
  ConsumerState<VodTimelineView> createState() => _VodTimelineViewState();
}

final class _VodTimelineViewState extends ConsumerState<VodTimelineView> {
  /// The chosen day's index into the schedule; null lets today choose itself
  /// once the station's days land (index 0 is not today).
  int? _day;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final inset = PageLayoutScope.insetOf(context);
    final bottomPadding = DsSpace.s24 + MediaQuery.paddingOf(context).bottom;
    final schedule = ref.watch(vodTimelineProvider(widget.type));
    final days = schedule.value ?? const <VodTimelineDay>[];
    if (schedule.isLoading && days.isEmpty) {
      // The row lists' own waiting face: the episode rows the answer will
      // fill, shimmering in the page's gutter — never a lone spinner.
      return Padding(
        padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, 0),
        child: const SkeletonRows(rows: 6, leading: 96, squareLeading: true),
      );
    }
    if (days.isEmpty) {
      return Padding(
        padding: EdgeInsets.fromLTRB(inset, 0, inset, bottomPadding),
        child: VodRetryAlert(
          title: t.vod.timelineFailed,
          description: schedule.hasError ? vodFailureText(schedule.error) : t.vod.timelineEmpty,
          onRetry: () => ref.invalidate(vodTimelineProvider(widget.type)),
        ),
      );
    }
    final today = days.indexWhere((day) => day.isToday);
    final fallback = today < 0 ? 0 : today;
    final picked = _day;
    final chosen = picked != null && picked >= 0 && picked < days.length ? picked : fallback;
    final items = days[chosen].items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(inset, 0, inset, DsSpace.s8),
          child: DsChoiceChips<int>(
            semanticLabel: t.vod.timelineTitle,
            value: chosen,
            onChanged: (day) => setState(() => _day = day),
            options: [
              for (final (index, day) in days.indexed)
                DsChipOption(value: index, label: Text(_dayWord(t, day)), semanticLabel: _dayName(t, day)),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Padding(
                  padding: EdgeInsets.symmetric(horizontal: inset),
                  child: Center(
                    child: Text(t.vod.timelineEmptyDay, style: theme.typography.body.copyWith(color: colors.textMuted)),
                  ),
                )
              : ListView.separated(
                  controller: widget.scrollController,
                  padding: EdgeInsetsDirectional.fromSTEB(inset, 0, inset, bottomPadding),
                  itemCount: items.length,
                  separatorBuilder: (context, index) => const SizedBox(height: DsSpace.s8),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _EpisodeRow(item: item, onOpen: () => widget.onOpen(item.seasonId, item.episodeId));
                  },
                ),
        ),
      ],
    );
  }
}

/// The chip's word: `今天`, or the month and day.
String _dayWord(Translations t, VodTimelineDay day) {
  if (day.isToday) return t.vod.today;
  final date = day.date.toLocal();
  return t.vod.timelineDayChip(month: date.month, day: date.day);
}

/// The day's whole name for the reader: the chip's word and the weekday.
String _dayName(Translations t, VodTimelineDay day) => '${_dayWord(t, day)} ${_weekday(t, day.dayOfWeek)}';

/// One weekday's words, the station's numbering (1 Monday to 7 Sunday).
String _weekday(Translations t, int dayOfWeek) => switch (dayOfWeek) {
  1 => t.vod.weekday1,
  2 => t.vod.weekday2,
  3 => t.vod.weekday3,
  4 => t.vod.weekday4,
  5 => t.vod.weekday5,
  6 => t.vod.weekday6,
  _ => t.vod.weekday7,
};

/// One airing: when it goes up, its cover, its name and its number, and
/// whether it is up already.
final class _EpisodeRow extends StatelessWidget {
  const _EpisodeRow({required this.item, required this.onOpen});

  final VodTimelineItem item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final cover = item.coverUrl;
    final aired = item.published;
    final at = item.publishedAt;
    return DsCard(
      onPressed: onOpen,
      semanticLabel: [item.title, item.index, if (at != null) vodClockText(at)].join(', '),
      style: DsCardStyle(
        padding: const EdgeInsets.all(DsSpace.s8),
        hovered: DsCardStyle(background: colors.hover),
      ),
      child: Row(
        spacing: DsSpace.s12,
        children: [
          SizedBox(
            width: 96,
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(theme.radii.control(6)),
                child: cover == null || cover.isEmpty
                    ? CoverFallback(title: item.title, padding: const EdgeInsets.all(DsSpace.s4))
                    : Image(
                        image: cachedImage(cover, policy: ImageCachePolicies.videoCover, width: 320),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) => CoverFallback(title: item.title),
                      ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s3,
              children: [
                Text(
                  item.title.trim().isEmpty ? t.vod.timelineUntitled : item.title.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.text),
                ),
                Text(
                  [item.index.trim(), if (at != null) vodClockText(at)].where((part) => part.isNotEmpty).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
                Text(
                  item.delayed ? t.vod.timelineDelayed : (aired ? t.vod.timelineAired : t.vod.timelinePending),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(
                    color: aired && !item.delayed ? colors.accentText : colors.textSubtle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// `HH:mm` for an airing moment, in the device's own zone.
String vodClockText(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  final local = time.toLocal();
  return '${two(local.hour)}:${two(local.minute)}';
}
