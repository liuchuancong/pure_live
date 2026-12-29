import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter, TextInputType;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/hongguo/covers/hongguo_covers.dart' show hongguoCoverImage;
import 'package:pure_live/modules/hongguo/downloads/hongguo_downloads.dart'
    show HongguoDownloadEnqueue, hongguoDownloadQualityProvider, hongguoDownloadsProvider;
import 'package:pure_live/modules/hongguo/library/hongguo_library.dart'
    show HongguoWatchProgress, hongguoLibraryProvider;
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart' show HongguoEpisode, HongguoSeriesDetail;
import 'package:pure_live/modules/hongguo/settings/hongguo_session_prefs.dart' show hongguoAutoPlayNextProvider;
import 'package:pure_live/modules/hongguo/widgets/hongguo_widgets.dart'
    show HongguoProgressStripe, HongguoTvKeyScope, hongguoDurationText;
import 'package:pure_live/shared/shared.dart';

/// Episodes per selector group — the reference's twenty.
const int kHongguoEpisodeGroup = 20;

const EdgeInsetsDirectional _railListPadding = EdgeInsetsDirectional.fromSTEB(
  DsSpace.s12,
  0,
  DsSpace.s16,
  DsSpace.s24,
);

/// How far the viewer has got by latest-episode inference:
/// `completed` means the WHOLE series finished, so nothing is left as
/// `resumeAt`; otherwise everything before `episodeIndex` is inferred watched.
({int watchedThrough, int? resumeAt}) hongguoEpisodeMarks(HongguoWatchProgress? progress) => (
  watchedThrough: switch (progress) {
    null => 0,
    final row when row.completed => row.episodeIndex,
    final row => math.max(0, row.episodeIndex - 1),
  },
  resumeAt: progress == null || progress.completed ? null : progress.episodeIndex,
);

/// The tile group [episode] sits in by its place in [episodes].
int hongguoEpisodeGroupOf(List<HongguoEpisode> episodes, HongguoEpisode? episode) {
  if (episode == null) return 0;
  final position = episodes.indexWhere((row) => row.vid == episode.vid && row.index == episode.index);
  return position < 0 ? 0 : position ~/ kHongguoEpisodeGroup;
}

/// A group's range label computed from the slice's REAL `episode.index`
/// minimum and maximum (never list positions `first + 1`).
String hongguoEpisodeRangeLabel(List<HongguoEpisode> episodes, int group) {
  final start = group * kHongguoEpisodeGroup;
  final slice = episodes.skip(start).take(kHongguoEpisodeGroup).toList();
  if (slice.isEmpty) return '';
  var minIndex = slice.first.index;
  var maxIndex = slice.first.index;
  for (final episode in slice) {
    if (episode.index < minIndex) minIndex = episode.index;
    if (episode.index > maxIndex) maxIndex = episode.index;
  }
  return '$minIndex–$maxIndex';
}

/// The episode shelf: numbered tiles (number + bottom progress hairline, plus
/// 「看到此」/「播放中」 on the highlighted tile). The highlighted tile is NEVER
/// disabled — detail taps push its playback, player taps offer replay.
final class HongguoEpisodeShelf extends ConsumerStatefulWidget {
  const HongguoEpisodeShelf({
    required this.detail,
    required this.onOpen,
    this.current,
    this.currentIsPlaying = false,
    this.showDownload = false,
    this.showAutoPlaySwitch = false,
    this.autofocusCurrent = false,
    super.key,
  });

  /// The series whose episodes are listed.
  final HongguoSeriesDetail detail;

  /// The highlighted episode (breakpoint on detail, on-air in player).
  final HongguoEpisode? current;

  /// Whether [current] is actively playing (player) rather than the saved
  /// breakpoint (detail).
  final bool currentIsPlaying;

  /// Whether the header offers multi-select 选集下载 (detail page).
  final bool showDownload;

  /// Whether an auto-play-next switch row rides under the header (player).
  final bool showAutoPlaySwitch;

  /// Puts initial focus on the current (or first) cell — used when the shelf
  /// is opened inside a TV picker panel so OK acts on a real cell at once.
  final bool autofocusCurrent;

  /// Picked when the viewer taps an episode outside download selection mode.
  final void Function(HongguoEpisode episode) onOpen;

  @override
  ConsumerState<HongguoEpisodeShelf> createState() => _HongguoEpisodeShelfState();
}

final class _HongguoEpisodeShelfState extends ConsumerState<HongguoEpisodeShelf> {
  int _group = 0;
  bool _reversed = false;
  bool _downloadMode = false;
  bool _batchRunning = false;
  final Set<String> _selectedVids = {};
  final Map<int, GlobalKey> _tabKeys = <int, GlobalKey>{};
  bool _revealTabs = false;

  @override
  void initState() {
    super.initState();
    _group = hongguoEpisodeGroupOf(widget.detail.episodes, widget.current);
    _revealTabs = true;
  }

  @override
  void didUpdateWidget(HongguoEpisodeShelf oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.detail, widget.detail)) {
      _tabKeys.clear();
      _selectedVids.clear();
      _downloadMode = false;
    }
    final ordered = _ordered(widget.detail.episodes);
    if (!identical(oldWidget.detail, widget.detail) ||
        oldWidget.current?.vid != widget.current?.vid ||
        oldWidget.current?.index != widget.current?.index ||
        oldWidget.currentIsPlaying != widget.currentIsPlaying) {
      final group = hongguoEpisodeGroupOf(ordered, widget.current);
      if (group != _group || !identical(oldWidget.detail, widget.detail)) _revealTabs = true;
      _group = group;
    }
  }

  List<HongguoEpisode> _ordered(List<HongguoEpisode> episodes) =>
      _reversed ? episodes.reversed.toList() : episodes;

  Future<void> _jumpToEpisode(List<HongguoEpisode> episodes) async {
    if (episodes.isEmpty) return;
    final position = await showAppDialog<int>(
      context: context,
      builder: (dialogContext) => _JumpEpisodeDialog(episodes: episodes),
    );
    if (position == null || !mounted || position < 0 || position >= episodes.length) return;
    final ordered = _ordered(episodes);
    final chosen = episodes[position];
    final group = hongguoEpisodeGroupOf(ordered, chosen);
    if (group != _group) {
      setState(() {
        _group = group;
        _revealTabs = true;
      });
    }
    widget.onOpen(chosen);
  }

  Future<void> _downloadSelected(List<HongguoEpisode> allEpisodes) async {
    if (_batchRunning || _selectedVids.isEmpty) return;
    final selected = [
      for (final episode in allEpisodes)
        if (_selectedVids.contains(episode.vid)) episode,
    ]..sort((a, b) => a.index.compareTo(b.index));
    if (selected.isEmpty) return;
    final t = context.t;
    final downloads = ref.read(hongguoDownloadsProvider.notifier);
    final maxHeight = ref.read(hongguoDownloadQualityProvider).maxHeight;
    final detail = widget.detail;
    setState(() => _batchRunning = true);
    var queued = 0;
    var duplicate = 0;
    var failed = 0;
    for (final episode in selected) {
      final result = await downloads.download(
        vid: episode.vid,
        seriesId: detail.meta.seriesId,
        title: detail.meta.title,
        part: episode.title.isEmpty ? t.hongguo.episodeLabel(index: episode.index) : episode.title,
        index: episode.index > 0 ? episode.index : 1,
        parts: allEpisodes.length,
        maxHeight: maxHeight,
        cover: detail.meta.cover,
      );
      switch (result.outcome) {
        case HongguoDownloadEnqueue.queued:
          queued++;
        case HongguoDownloadEnqueue.duplicate:
          duplicate++;
        case HongguoDownloadEnqueue.failed:
          failed++;
      }
      if (!mounted) return;
    }
    setState(() {
      _batchRunning = false;
      _downloadMode = false;
      _selectedVids.clear();
    });
    if (!mounted) return;
    showDsToast(
      context: context,
      title: t.hongguo.batchDownloadSummary(queued: queued, duplicate: duplicate, failed: failed),
      status: failed > 0 && queued == 0 ? DsStatus.danger : DsStatus.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    final autoPlayNext = ref.watch(hongguoAutoPlayNextProvider);
    final episodes = widget.detail.episodes;
    final ordered = _ordered(episodes);
    final groups = (episodes.length + kHongguoEpisodeGroup - 1) ~/ kHongguoEpisodeGroup;
    final group = _group.clamp(0, groups <= 0 ? 0 : groups - 1);
    final shown = ordered.skip(group * kHongguoEpisodeGroup).take(kHongguoEpisodeGroup).toList();
    final localProgress = ref.watch(
      hongguoLibraryProvider.select((library) => library.progressOf(widget.detail.meta.seriesId)),
    );

    if (_revealTabs) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final tabContext = _tabKeys[group]?.currentContext;
        if (tabContext != null) {
          final motion = PlMotion.of(context);
          Scrollable.ensureVisible(tabContext, duration: motion.move, curve: motion.moveCurve, alignment: 0.5);
        }
      });
      _revealTabs = false;
    }

    return HongguoTvKeyScope(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final verbs = Row(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s4,
                children: [
                  _HeaderIconButton(
                    icon: DsIcons.arrowUpDown,
                    label: t.hongguo.sortOrderToggle,
                    selected: _reversed,
                    onPressed: episodes.isEmpty
                        ? null
                        : () {
                            final nextOrdered = _reversed ? episodes : episodes.reversed.toList();
                            setState(() {
                              _reversed = !_reversed;
                              _group = hongguoEpisodeGroupOf(nextOrdered, widget.current);
                            });
                          },
                  ),
                  // Jump only appears for shelves longer than one 20-episode
                  // group: a 1-20 series never gets a jump button.
                  if (episodes.length > kHongguoEpisodeGroup)
                    _HeaderIconButton(
                      icon: DsIcons.listOrdered,
                      label: t.hongguo.episodesJump,
                      onPressed: () => unawaited(_jumpToEpisode(episodes)),
                    ),
                  if (widget.showDownload)
                    _HeaderIconButton(
                      icon: _downloadMode ? DsIcons.x : DsIcons.download,
                      label: t.hongguo.episodesDownloadVerb,
                      selected: _downloadMode,
                      onPressed: episodes.isEmpty
                          ? null
                          : () => setState(() {
                              _downloadMode = !_downloadMode;
                              _selectedVids.clear();
                            }),
                    ),
                ],
              );
              final title = Text(
                '${t.hongguo.episodes} · ${t.hongguo.allEpisodesCount(count: episodes.length)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.bodyStrong.copyWith(color: colors.text),
              );
              if (constraints.maxWidth < 360) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s4,
                  children: [title, Align(alignment: AlignmentDirectional.centerEnd, child: verbs)],
                );
              }
              return Row(
                spacing: DsSpace.s8,
                children: [Expanded(child: title), verbs],
              );
            },
          ),
          if (widget.showAutoPlaySwitch)
            Row(
              spacing: DsSpace.s8,
              children: [
                Expanded(
                  child: Text(
                    t.hongguo.autoPlayNextLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
                ),
                DsSwitch(
                  value: autoPlayNext,
                  semanticLabel: t.hongguo.autoPlayNextLabel,
                  onChanged: (value) => unawaited(ref.read(hongguoAutoPlayNextProvider.notifier).set(value: value)),
                ),
              ],
            ),
          if (groups > 1)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: DsSpace.s6,
                children: [
                  for (var index = 0; index < groups; index++)
                    KeyedSubtree(
                      key: _tabKeys.putIfAbsent(index, GlobalKey.new),
                      child: _RangeTab(
                        label: hongguoEpisodeRangeLabel(ordered, index),
                        selected: index == group,
                        onPressed: () => setState(() => _group = index),
                      ),
                    ),
                ],
              ),
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
              final columns = tv
                  ? 5
                  : width < 420
                  ? 5
                  : width < 640
                  ? 6
                  : width < 900
                  ? 8
                  : width < 1200
                  ? 10
                  : 12;
              final cellBase = tv ? 56.0 : 52.0;
              final scaled = AdaptiveLayoutScope.textScalerOf(context).scale(cellBase);
              final cellExtent = math.max(cellBase, scaled);
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: DsSpace.s8,
                  mainAxisSpacing: DsSpace.s8,
                  mainAxisExtent: cellExtent,
                ),
                itemCount: shown.length,
                itemBuilder: (context, index) {
                  final episode = shown[index];
                  final isCurrent = episode.vid == widget.current?.vid && episode.index == widget.current?.index;
                  final selectedForDownload = _selectedVids.contains(episode.vid);
                  return _EpisodeCell(
                    episode: episode,
                    highlighted: isCurrent,
                    currentIsPlaying: widget.currentIsPlaying,
                    downloadMode: _downloadMode,
                    selectedForDownload: selectedForDownload,
                    progressFraction:
                        isCurrent &&
                            !widget.currentIsPlaying &&
                            localProgress != null &&
                            !localProgress.completed &&
                            localProgress.episodeVid == episode.vid
                        ? localProgress.fraction
                        : 0,
                    autofocus: widget.autofocusCurrent &&
                        (isCurrent || (widget.current == null && index == 0 && group == 0)),
                    onOpen: _downloadMode
                        ? () => setState(() {
                            if (!_selectedVids.remove(episode.vid)) _selectedVids.add(episode.vid);
                          })
                        : () => widget.onOpen(episode),
                  );
                },
              );
            },
          ),
          if (_downloadMode)
            Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s8,
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  t.hongguo.selectedCountSimple(count: _selectedVids.length),
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
                DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  onPressed: _batchRunning
                      ? null
                      : () => setState(() {
                          _downloadMode = false;
                          _selectedVids.clear();
                        }),
                  child: Text(t.common.cancel),
                ),
                DsButton(
                  size: DsSize.sm,
                  variant: DsButtonVariant.primary,
                  loading: _batchRunning,
                  onPressed: _selectedVids.isEmpty || _batchRunning
                      ? null
                      : () => unawaited(_downloadSelected(episodes)),
                  child: Text(t.hongguo.downloadSelectedCount(count: _selectedVids.length)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

final class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  final DsIconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final button = DsButton.icon(
      variant: selected ? DsButtonVariant.tinted : DsButtonVariant.ghost,
      size: DsSize.sm,
      icon: DsIcon(icon, size: 16),
      semanticLabel: label,
      onPressed: onPressed,
    );
    return DsTooltip(message: label, excludeFromSemantics: true, child: button);
  }
}

/// The episode row's height for a plain `ListView` itemExtent (scaled once).
double hongguoEpisodeRowExtentOf(BuildContext context) {
  final scale = AdaptiveLayoutScope.textScalerOf(context).scale(14) / 14;
  return 68 * (scale < 1 ? 1 : scale);
}

/// One scrolling episode list (side rail or drawer). Current row stays
/// focusable and clickable (`onPressed` never null).
final class HongguoEpisodeList extends ConsumerStatefulWidget {
  const HongguoEpisodeList({
    required this.detail,
    required this.onOpen,
    this.current,
    this.currentIsPlaying = true,
    this.padding = _railListPadding,
    super.key,
  });

  /// The series' episodes.
  final HongguoSeriesDetail detail;

  /// Highlighted episode.
  final HongguoEpisode? current;

  /// Whether [current] is actively playing vs the breakpoint.
  final bool currentIsPlaying;

  /// List padding.
  final EdgeInsetsDirectional padding;

  /// Runs on any row press, including the highlighted one.
  final void Function(HongguoEpisode episode) onOpen;

  @override
  ConsumerState<HongguoEpisodeList> createState() => _HongguoEpisodeListState();
}

final class _HongguoEpisodeListState extends ConsumerState<HongguoEpisodeList> {
  final ScrollController _scroll = ScrollController();

  double get _rowExtent => hongguoEpisodeRowExtentOf(context);

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(HongguoEpisodeList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current?.vid != widget.current?.vid || oldWidget.current?.index != widget.current?.index) {
      _reveal();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final index = _indexOf(widget.current);
      if (index < 0) return;
      final position = _scroll.position;
      final extent = _rowExtent;
      final target = (index * extent - (position.viewportDimension - extent) / 2).clamp(0.0, position.maxScrollExtent);
      _scroll.jumpTo(target);
    });
  }

  int _indexOf(HongguoEpisode? episode) {
    if (episode == null) return -1;
    final episodes = widget.detail.episodes;
    for (var index = 0; index < episodes.length; index++) {
      final entry = episodes[index];
      if (entry.vid == episode.vid && entry.index == episode.index) return index;
    }
    return -1;
  }

  @override
  Widget build(BuildContext context) {
    final episodes = widget.detail.episodes;
    final currentIndex = _indexOf(widget.current);
    final marks = hongguoEpisodeMarks(ref.watch(hongguoLibraryProvider).progressOf(widget.detail.meta.seriesId));
    final frames = episodes.map((episode) => episode.cover).where((cover) => cover.isNotEmpty).toSet().length;
    final withFrames = frames > 1;
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    final watchedTip = context.t.hongguo.watchedEstimateHint;
    return ListView.builder(
      controller: _scroll,
      padding: widget.padding,
      itemExtent: _rowExtent,
      itemCount: episodes.length,
      itemBuilder: (context, index) {
        final episode = episodes[index];
        final current = index == currentIndex;
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: DsSpace.s4),
          child: _EpisodeRow(
            episode: episode,
            current: current,
            currentIsPlaying: current && widget.currentIsPlaying,
            marks: marks,
            withFrame: withFrames,
            watchedTip: tv ? null : watchedTip,
            onPressed: () => widget.onOpen(episode),
          ),
        );
      },
    );
  }
}

final class _EpisodeRow extends StatelessWidget {
  const _EpisodeRow({
    required this.episode,
    required this.current,
    required this.currentIsPlaying,
    required this.marks,
    required this.withFrame,
    required this.onPressed,
    this.watchedTip,
    this.expandChevron = false,
  });

  final HongguoEpisode episode;
  final bool current;
  final bool currentIsPlaying;
  final ({int watchedThrough, int? resumeAt}) marks;
  final bool withFrame;
  final VoidCallback? onPressed;
  final String? watchedTip;
  final bool expandChevron;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final label = t.hongguo.episodeLabel(index: episode.index);
    final resume = !current && episode.index == marks.resumeAt;
    final watched = !current && !resume && episode.index <= marks.watchedThrough;
    final status = currentIsPlaying && current
        ? t.hongguo.playingNowMark
        : current
        ? t.hongguo.resumeHereMark
        : [
            if (episode.durationSeconds > 0) hongguoDurationText(Duration(seconds: episode.durationSeconds)),
            if (episode.commentCount > 0) '${AudienceFormat.format(episode.commentCount)} ${t.hongguo.comments}',
          ].join(' · ');
    final radius = theme.radii.controlCorners(null, theme.sizes.lg);
    return DsPressable(
      semanticLabel: episode.title.isEmpty ? label : '$label ${episode.title}',
      onPressed: onPressed,
      selected: current,
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: current
                ? (currentIsPlaying ? colors.accent.withValues(alpha: 0.18) : colors.accent.withValues(alpha: 0.1))
                : lit
                ? colors.hover
                : null,
            borderRadius: radius,
            border: current && !currentIsPlaying ? Border.all(color: colors.accent, width: 1) : null,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s4),
            child: Row(
              spacing: DsSpace.s12,
              children: [
                if (withFrame)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(theme.radii.control(theme.sizes.sm)),
                    child: DsImage(
                      image: hongguoCoverImage(episode.cover, width: 96, height: 54),
                      width: 96,
                      height: 54,
                    ),
                  )
                else
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${episode.index}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.typography.numeric(
                        theme.typography.bodyStrong.copyWith(
                          color: current ? colors.accentText : colors.textMuted,
                          fontWeight: current ? FontWeight.w600 : null,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        episode.title.isNotEmpty ? episode.title : label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.bodyStrong.copyWith(color: current ? colors.accentText : colors.text),
                      ),
                      if (status.isNotEmpty)
                        Text(
                          status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: colors.textMuted),
                        ),
                    ],
                  ),
                ),
                if (expandChevron)
                  DsIcon(DsIcons.chevronDown, size: 16, color: colors.textMuted)
                else if (resume)
                  DsIcon(DsIcons.play, size: 14, color: colors.textMuted)
                else if (watched)
                  _WatchedTick(tip: watchedTip),
              ],
            ),
          ),
        );
      },
    );
  }
}

final class _WatchedTick extends StatelessWidget {
  const _WatchedTick({this.tip});

  final String? tip;

  @override
  Widget build(BuildContext context) {
    final icon = DsIcon(DsIcons.check, size: 14, color: DsTheme.colorsOf(context).textSubtle);
    final tip = this.tip;
    if (tip == null) return icon;
    return DsTooltip(message: tip, child: icon);
  }
}

final class _RangeTab extends ConsumerWidget {
  const _RangeTab({required this.label, required this.selected, required this.onPressed});

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    return DsPressable(
      semanticLabel: label,
      selected: selected,
      onPressed: onPressed,
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          constraints: BoxConstraints(minHeight: tv ? 40 : 32),
          padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s4),
          decoration: BoxDecoration(
            color: selected
                ? colors.accent.withValues(alpha: 0.14)
                : hovered
                ? colors.hover
                : colors.control,
            borderRadius: theme.radii.controlCorners(null, tv ? 40 : 32),
            border: focusedBorder(states, selected, colors.accent),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.numeric(
              theme.typography.caption.copyWith(
                fontSize: tv ? 14 : null,
                color: selected ? colors.accentText : colors.textMuted,
                fontWeight: selected ? FontWeight.w600 : null,
              ),
            ),
          ),
        );
      },
    );
  }
}

Border? focusedBorder(Set<WidgetState> states, bool selected, Color accent) {
  if (states.contains(WidgetState.focused)) return Border.all(color: accent, width: 2);
  if (selected) return Border.all(color: accent.withValues(alpha: 0.4));
  return null;
}

/// One numbered tile of the shelf: fixed cell box, episode number scaled down
/// to fit whole, optional 「看到此」/「播放中」 tag and bottom progress hairline.
final class _EpisodeCell extends ConsumerWidget {
  const _EpisodeCell({
    required this.episode,
    required this.highlighted,
    required this.currentIsPlaying,
    required this.downloadMode,
    required this.selectedForDownload,
    required this.progressFraction,
    required this.onOpen,
    this.autofocus = false,
  });

  final HongguoEpisode episode;
  final bool highlighted;
  final bool currentIsPlaying;
  final bool downloadMode;
  final bool selectedForDownload;
  final double progressFraction;
  final VoidCallback onOpen;
  final bool autofocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    final t = context.t;
    final label = t.hongguo.episodeLabel(index: episode.index);
    final tag = highlighted ? (currentIsPlaying ? t.hongguo.playingNowMark : t.hongguo.resumeHereMark) : '';
    final fillAccent = highlighted && currentIsPlaying;
    return DsPressable(
      semanticLabel: tag.isEmpty ? label : '$label · $tag',
      selected: highlighted || selectedForDownload,
      onPressed: onOpen,
      autofocus: autofocus,
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        final border = states.contains(WidgetState.focused)
            ? Border.all(color: colors.accent, width: 2)
            : selectedForDownload
            ? Border.all(color: colors.accent, width: 2)
            : highlighted
            ? Border.all(color: colors.accent, width: 1.5)
            : null;
        final background = fillAccent
            ? colors.accent
            : highlighted
            ? colors.accent.withValues(alpha: 0.12)
            : selectedForDownload
            ? colors.accent.withValues(alpha: 0.16)
            : lit
            ? colors.hover
            : colors.control;
        final ink = fillAccent ? colors.onAccent : highlighted ? colors.accentText : colors.text;
        return Container(
          decoration: BoxDecoration(
            color: background,
            borderRadius: theme.radii.controlCorners(null, 40),
            border: border,
          ),
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s4, DsSpace.s4, 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${episode.index}',
                      maxLines: 1,
                      style: theme.typography.numeric(
                        theme.typography.bodyStrong.copyWith(color: ink, fontWeight: highlighted ? FontWeight.w700 : null),
                      ),
                    ),
                  ),
                ),
              ),
              if (downloadMode)
                SizedBox(
                  height: 15,
                  child: Center(
                    child: DsIcon(
                      selectedForDownload ? DsIcons.check : DsIcons.plus,
                      size: 11,
                      color: selectedForDownload ? (fillAccent ? colors.onAccent : colors.accentText) : ink,
                    ),
                  ),
                )
              else if (tag.isNotEmpty)
                SizedBox(
                  height: tv ? 20 : 15,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        tag,
                        maxLines: 1,
                        style: theme.typography.caption.copyWith(
                          fontSize: tv ? 12 : 10,
                          color: fillAccent ? colors.onAccent : colors.accentText,
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 2),
              SizedBox(
                height: 3,
                child: progressFraction > 0
                    ? HongguoProgressStripe(fraction: progressFraction)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Compact window's episode fold: folded, the current row itself is a button
/// that expands the list (not only a corner label).
final class HongguoEpisodeFoldaway extends ConsumerStatefulWidget {
  const HongguoEpisodeFoldaway({
    required this.detail,
    required this.onOpen,
    this.current,
    this.currentIsPlaying = true,
    super.key,
  });

  /// The series whose episodes are listed.
  final HongguoSeriesDetail detail;

  /// Current episode.
  final HongguoEpisode? current;

  /// Whether current is playing.
  final bool currentIsPlaying;

  /// Runs when an episode inside the opened list is chosen.
  final void Function(HongguoEpisode episode) onOpen;

  @override
  ConsumerState<HongguoEpisodeFoldaway> createState() => _HongguoEpisodeFoldawayState();
}

final class _HongguoEpisodeFoldawayState extends ConsumerState<HongguoEpisodeFoldaway> {
  bool _open = false;
  static const double _openedHeight = 420;

  double get _rowRun => hongguoEpisodeRowExtentOf(context);

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final episodes = widget.detail.episodes;
    final current = widget.current;
    final marks = hongguoEpisodeMarks(ref.watch(hongguoLibraryProvider).progressOf(widget.detail.meta.seriesId));
    final frames = episodes.map((episode) => episode.cover).where((cover) => cover.isNotEmpty).toSet().length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        Row(
          spacing: DsSpace.s8,
          children: [
            Expanded(
              child: Text(
                '${t.hongguo.episodes} · ${t.hongguo.allEpisodesCount(count: episodes.length)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsTheme.of(context).typography.bodyStrong.copyWith(color: DsTheme.colorsOf(context).text),
              ),
            ),
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              leading: DsIcon(_open ? DsIcons.chevronUp : DsIcons.chevronDown, size: 16),
              onPressed: episodes.isEmpty ? null : () => setState(() => _open = !_open),
              child: Text(_open ? t.hongguo.collapse : t.hongguo.expand),
            ),
          ],
        ),
        if (!_open)
          if (current != null)
            _EpisodeRow(
              episode: current,
              current: true,
              currentIsPlaying: widget.currentIsPlaying,
              marks: marks,
              withFrame: frames > 1,
              onPressed: episodes.isEmpty ? null : () => setState(() => _open = true),
              expandChevron: true,
            )
          else
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: episodes.isEmpty ? null : () => setState(() => _open = true),
              child: Text(t.hongguo.episodes),
            )
        else
          SizedBox(
            height: math.min(_openedHeight, math.max(1, episodes.length) * _rowRun + DsSpace.s4),
            child: HongguoEpisodeList(
              detail: widget.detail,
              current: current,
              currentIsPlaying: widget.currentIsPlaying,
              onOpen: widget.onOpen,
              padding: const EdgeInsetsDirectional.only(bottom: DsSpace.s4),
            ),
          ),
      ],
    );
  }
}

/// Jump-to-episode dialog owning its own text controller lifecycle.
final class _JumpEpisodeDialog extends ConsumerStatefulWidget {
  const _JumpEpisodeDialog({required this.episodes});

  final List<HongguoEpisode> episodes;

  @override
  ConsumerState<_JumpEpisodeDialog> createState() => _JumpEpisodeDialogState();
}

final class _JumpEpisodeDialogState extends ConsumerState<_JumpEpisodeDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int? _resolve() {
    final typed = _controller.text.trim();
    final number = int.tryParse(typed);
    if (number == null || number <= 0) return null;
    final episodes = widget.episodes;
    for (var i = 0; i < episodes.length; i++) {
      if (episodes[i].index == number) return i;
    }
    if (number <= episodes.length) return number - 1;
    return null;
  }

  void _accept() {
    final position = _resolve();
    if (position == null) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop(position);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final tv = ref.watch(adaptiveDeviceProvider.select((d) => d.isTv));
    final minIndex = widget.episodes.isEmpty ? 1 : widget.episodes.first.index;
    final maxIndex = widget.episodes.isEmpty ? 1 : widget.episodes.last.index;
    return AppDialog(
      title: Text(t.hongguo.episodesJump),
      description: tv
          ? TvInputField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              placeholder: '$minIndex–$maxIndex',
              semanticLabel: t.hongguo.episodesJump,
              onSubmitted: (_) => _accept(),
            )
          : DsTextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              placeholder: '$minIndex–$maxIndex',
              semanticLabel: t.hongguo.episodesJump,
              error: _invalid,
              onSubmitted: (_) => _accept(),
            ),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
        DsButton(onPressed: _accept, child: Text(t.common.confirm)),
      ],
    );
  }
}
