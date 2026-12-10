import 'dart:io' show File;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/app.dart' show sitesProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/recorder/covers/recording_covers.dart' show recordingCoversProvider;
import 'package:pure_live/modules/live/recorder/library/recording_library.dart' show RecordingTake;
import 'package:pure_live/modules/live/recorder/library/recording_preview.dart' show formatRecordingDuration;
import 'package:pure_live/modules/live/recorder/platform_filter/recorder_platform_filter.dart';
import 'package:pure_live/shared/player/overlay/on_video_colors.dart' show OnVideoColors;
import 'package:pure_live/shared/shared.dart' show kAllPlatforms, localizedSiteIcon, showPlatformPickerPanel;

/// The edge a recorder panel's list sections wear.
///
/// The theme draws a section's edge as an outer hairline: one device pixel at
/// 8% ink, which on a panel's white surface halves away between pixels and is
/// clipped at the scroll top. An inner ring in the border ink reads as a line
/// and stays inside the card's own bounds.
DsListSectionStyle recorderPanelSectionStyle(BuildContext context) =>
    DsListSectionStyle(shadows: [DsShadow.innerRing(DsTheme.colorsOf(context).border)]);

/// The recorder centre's platform filter: the current site's name (or 全部),
/// opening the platform wall. Both lists — the subscriptions and the recorded
/// files — read the same choice, and [platforms] offers the union of the two,
/// so a site either page holds is pickable from either page.
///
/// The glyph is the popular page's platform-wall chevron, the same affordance
/// for "every platform in a panel".
final class RecorderPlatformFilterButton extends ConsumerWidget {
  /// Creates the filter; [platforms] are the site ids the lists hold, named by
  /// [nameOf]. A compact button shows the glyph alone.
  const RecorderPlatformFilterButton({required this.platforms, required this.nameOf, this.compact = false, super.key});

  /// The site ids the lists hold.
  final List<String> platforms;

  /// A site id's display name.
  final String Function(String id) nameOf;

  /// Whether the button shows the glyph alone (a phone's row).
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final chosen = ref.watch(recorderPlatformFilterProvider);
    final current = platforms.contains(chosen) ? chosen : kAllPlatforms;
    final label = current == kAllPlatforms ? t.recorder.filterAll : nameOf(current);
    void open() => showPlatformPickerPanel(
      context,
      platforms: [kAllPlatforms, ...platforms],
      current: current,
      nameOf: (id) => id == kAllPlatforms ? t.recorder.filterAll : nameOf(id),
      iconOf: (id) => id == kAllPlatforms ? null : localizedSiteIcon(ref.read(sitesProvider).getById(id), size: 32),
      onChanged: (id) => ref.read(recorderPlatformFilterProvider.notifier).select(id),
    );

    if (compact) {
      // A glyph alone carries no word on screen; the tooltip is the hover
      // half the page's own icon buttons keep (recorder_page's DsTooltip
      // rule), the semantic label the reader half.
      return DsTooltip(
        message: '${t.recorder.filterPlatformGroup}: $label',
        // Tooltip words and the button's label are the same words at
        // runtime: keep the tooltip out of the semantics tree so the
        // reader hears the group once (DsTooltip's own doc rule).
        excludeFromSemantics: true,
        child: DsButton.icon(
          // A funnel, not a bare chevron: alone on the status row the
          // chevron read as a mystery dropdown, and a narrowed list wears
          // the tint so the cut is visible without the panel.
          variant: current == kAllPlatforms ? DsButtonVariant.secondary : DsButtonVariant.tinted,
          size: DsSize.sm,
          semanticLabel: '${t.recorder.filterPlatformGroup}, $label',
          onPressed: open,
          icon: const DsIcon(DsIcons.listFilter, size: 16),
        ),
      );
    }
    return DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      semanticLabel: '${t.recorder.filterPlatformGroup}, $label',
      leading: const DsIcon(DsIcons.chevronDown, size: 14),
      onPressed: open,
      child: Text(label),
    );
  }
}

/// The site ids a list holds, once each, in display-name order.
List<String> recorderPlatformsOf(Iterable<String> ids, String Function(String id) nameOf) {
  final unique = ids.toSet().toList()..sort((a, b) => nameOf(a).compareTo(nameOf(b)));
  return unique;
}

/// The take's own frame, cut from the file by the recording backend's FFmpeg.
///
/// Works both at fixed dimensions ([width] / [height]) and stretched inside an
/// [AspectRatio] when omitted, with a frosted duration pill and optional
/// top-right format/resolution badge and hover play affordance.
final class RecorderTakeCover extends ConsumerStatefulWidget {
  const RecorderTakeCover({
    required this.take,
    this.width,
    this.height,
    this.topRightBadge,
    this.showPlayOverlay = false,
    super.key,
  });

  final RecordingTake take;
  final double? width;
  final double? height;
  final String? topRightBadge;
  final bool showPlayOverlay;

  @override
  ConsumerState<RecorderTakeCover> createState() => RecorderTakeCoverState();
}

final class RecorderTakeCoverState extends ConsumerState<RecorderTakeCover> {
  @override
  void initState() {
    super.initState();
    _request();
  }

  @override
  void didUpdateWidget(RecorderTakeCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.take.filePath != widget.take.filePath) _request();
  }

  /// Asks for this take's frame after the frame is painted, so a page of rows
  /// queues its covers instead of starting FFmpeg inside a build.
  void _request() {
    final file = widget.take.filePath;
    if (file == null || file.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(recordingCoversProvider.notifier).request(file);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final cover = ref.watch(recordingCoversProvider)[widget.take.filePath ?? ''];
    final duration = widget.take.duration;
    final badge = (widget.topRightBadge ?? '').trim();
    final stage = Stack(
      fit: StackFit.expand,
      children: [
        DsImage(
          image: cover == null ? null : FileImage(File(cover)),
          width: widget.width,
          height: widget.height,
          semanticLabel: widget.take.roomTitle,
          fallback: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.control, colors.controlHover],
              ),
            ),
            child: Center(child: DsIcon(DsIcons.video, size: 22, color: colors.textSubtle)),
          ),
        ),
        if (widget.showPlayOverlay)
          ColoredBox(
            color: OnVideoColors.scrim,
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.accent,
                  shape: BoxShape.circle,
                  boxShadow: const [BoxShadow(color: OnVideoColors.scrimDeep, blurRadius: 12, offset: Offset(0, 4))],
                ),
                alignment: Alignment.center,
                child: DsIcon(DsIcons.play, size: 18, color: colors.onAccent),
              ),
            ),
          ),
        if (badge.isNotEmpty)
          PositionedDirectional(
            top: 6,
            end: 6,
            child: DecoratedBox(
              decoration: BoxDecoration(color: OnVideoColors.scrimDeep, borderRadius: BorderRadius.circular(5)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                child: Text(
                  badge,
                  style: theme.typography.overline.copyWith(
                    color: OnVideoColors.foreground,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ),
        if (duration != null)
          PositionedDirectional(
            end: 6,
            bottom: 6,
            child: DecoratedBox(
              decoration: BoxDecoration(color: OnVideoColors.scrimDeep, borderRadius: BorderRadius.circular(5)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  formatRecordingDuration(duration),
                  style: theme.typography.numeric(
                    theme.typography.caption.copyWith(
                      color: OnVideoColors.foreground,
                      fontWeight: FontWeight.w600,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    if (widget.width != null || widget.height != null) {
      return SizedBox(width: widget.width, height: widget.height, child: stage);
    }
    return stage;
  }
}
