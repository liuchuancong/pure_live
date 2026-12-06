import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter, TextInputType;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/hongguo/controller/hongguo_covers.dart' show hongguoCoverImage;
import 'package:pure_live/modules/hongguo/controller/hongguo_library.dart'
    show HongguoWatchProgress, hongguoLibraryProvider;
import 'package:pure_live/modules/hongguo/controller/hongguo_models.dart' show HongguoEpisode, HongguoSeriesDetail;
import 'package:pure_live/modules/hongguo/widgets/hongguo_widgets.dart' show hongguoDurationText;
import 'package:pure_live/shared/shared.dart';

/// The episodes one group of the shelf lists before the pager takes over —
/// the reference's twenty.
const int kHongguoEpisodeGroup = 20;

/// The rail list's own insets, its default: the rail owns the page's edge,
/// so the list carries the margins a section on the page would.
const EdgeInsetsDirectional _railListPadding = EdgeInsetsDirectional.fromSTEB(DsSpace.s12, 0, DsSpace.s16, DsSpace.s24);

/// How far the viewer has got, as every surface that lists the series'
/// episodes reads it: `watchedThrough` is the last one finished — it and
/// everything behind it take the tick — and `resumeAt` is the one stopped
/// part-way, the only one that gets the play glyph. The immersive catalogue
/// over the picture runs this one reading, and the shelf's own lit chip
/// names the same episode, so the two can never disagree about what has
/// been watched.
({int watchedThrough, int? resumeAt}) hongguoEpisodeMarks(HongguoWatchProgress? progress) => (
  watchedThrough: switch (progress) {
    null => 0,
    final row when row.completed => row.episodeIndex,
    final row => row.episodeIndex - 1,
  },
  resumeAt: progress == null || progress.completed ? null : progress.episodeIndex,
);

/// The tile group [episode] sits in, by its place in the loaded list rather
/// than its number — a series can open mid-list, and the pages are of the
/// list, not of the numbering.
int hongguoEpisodeGroupOf(List<HongguoEpisode> episodes, HongguoEpisode? episode) {
  if (episode == null) return 0;
  final position = episodes.indexWhere((row) => row.vid == episode.vid);
  return position < 0 ? 0 : position ~/ kHongguoEpisodeGroup;
}

/// One page of the series, named by the episode numbers it holds — `1–20`,
/// and the short last one `81–102`.
String hongguoEpisodeRangeLabel(List<HongguoEpisode> episodes, int group) {
  final first = group * kHongguoEpisodeGroup;
  return '${first + 1}–${first + (episodes.length - first).clamp(0, kHongguoEpisodeGroup)}';
}

/// The series' episodes as the stations' own selection reads: one row of
/// range tabs — `1–20`, `21–40` — and under it the group's numbers as
/// chips, the number the only thing on them. No frames: a short drama's
/// episodes share one cover, so a catalogue of the same picture a hundred
/// times says nothing the numbers do not. The chip being watched stands
/// filled in the accent, the finished ones carry the tick, the one stopped
/// part-way the play glyph, and every chip opens its episode.
/// [onOpen] runs when the viewer picks one.
final class HongguoEpisodeShelf extends ConsumerStatefulWidget {
  /// The shelf for the series' own episodes.
  const HongguoEpisodeShelf({required this.detail, required this.onOpen, this.current, super.key});

  /// The series whose episodes are listed.
  final HongguoSeriesDetail detail;

  /// The episode the viewer is on, when one is.
  final HongguoEpisode? current;

  /// Runs when the viewer picks an episode.
  final void Function(HongguoEpisode episode) onOpen;

  @override
  ConsumerState<HongguoEpisodeShelf> createState() => _HongguoEpisodeShelfState();
}

final class _HongguoEpisodeShelfState extends ConsumerState<HongguoEpisodeShelf> {
  int _group = 0;

  /// One key per range tab, so the row can bring the selected range into
  /// view when the episode moves under it: a series autoplaying through its
  /// pages must not leave the selected tab scrolled out of sight.
  final Map<int, GlobalKey> _tabKeys = <int, GlobalKey>{};

  /// Whether the selected tab still owes its reveal; set when the group
  /// moves under the shelf rather than under the viewer's own press.
  bool _revealTabs = false;

  @override
  void initState() {
    super.initState();
    _group = _groupOf(widget.current);
    _revealTabs = true;
  }

  @override
  void didUpdateWidget(HongguoEpisodeShelf oldWidget) {
    super.didUpdateWidget(oldWidget);
    final detailChanged = !identical(oldWidget.detail, widget.detail);
    // The old series' range tabs are gone with its detail; their keys must
    // not hold the map open to groups the new series never counts.
    if (detailChanged) _tabKeys.clear();
    // The same pair the row list compares: vid and index together, so an
    // in-place re-numbering moves the shelf the way it moves the list.
    if (detailChanged ||
        oldWidget.current?.vid != widget.current?.vid ||
        oldWidget.current?.index != widget.current?.index) {
      final group = _groupOf(widget.current);
      if (group != _group) _revealTabs = true;
      _group = group;
    }
  }

  /// The group [episode] sits in, by its place in the loaded list.
  int _groupOf(HongguoEpisode? episode) => hongguoEpisodeGroupOf(widget.detail.episodes, episode);

  /// Asks for an episode number and opens it; an empty or unknown answer
  /// leaves the shelf where it was.
  Future<void> _jumpToEpisode() async {
    final episodes = widget.detail.episodes;
    if (episodes.isEmpty) return;
    // The typed digits ride a plain capture, not a TextEditingController:
    // the dialog's subtree outlives this future by the whole exit
    // animation, so a controller disposed here would still be held by the
    // field when it unmounts — a use-after-dispose on every close (the
    // github mirror dialog's no-controller form).
    var typed = '';
    int? parse() {
      final number = int.tryParse(typed.trim());
      if (number == null) return null;
      final byIndex = episodes.where((episode) => episode.index == number);
      if (byIndex.isNotEmpty) return episodes.indexOf(byIndex.first);
      return number >= 1 && number <= episodes.length ? number - 1 : null;
    }

    final position = await showAppDialog<int>(
      context: context,
      builder: (dialogContext) {
        final t = dialogContext.t;
        // A number off the shelf keeps the dialog up — the viewer typed a
        // thing and gets to correct it; Cancel alone is the way out, and a
        // silent close on Confirm would read as broken.
        void accept() {
          final position = parse();
          if (position != null) Navigator.of(dialogContext).pop(position);
        }

        return AppDialog(
          title: Text(t.hongguo.episodesJump),
          // Off a TV build this is the field itself; elsewhere it is the
          // plain text field — the remote's arrows must not be eaten for
          // caret moves (the history limit dialog's rule).
          description: TvInputField(
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            placeholder: '1–${episodes.length}',
            semanticLabel: t.hongguo.episodesJump,
            onChanged: (value) => typed = value,
            onSubmitted: (_) => accept(),
          ),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(t.common.cancel),
            ),
            DsButton(onPressed: accept, child: Text(t.common.confirm)),
          ],
        );
      },
    );
    if (position == null || !mounted) return;
    widget.onOpen(episodes[position]);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final current = widget.current;
    final episodes = widget.detail.episodes;
    final groups = (episodes.length + kHongguoEpisodeGroup - 1) ~/ kHongguoEpisodeGroup;
    final group = _group.clamp(0, groups <= 0 ? 0 : groups - 1);
    final shown = episodes.skip(group * kHongguoEpisodeGroup).take(kHongguoEpisodeGroup).toList();
    // The watch marks come off the local library, the same reading the
    // player's own catalogue runs, so shelf and catalogue never disagree
    // about what has been seen.
    final marks = hongguoEpisodeMarks(ref.watch(hongguoLibraryProvider).progressOf(widget.detail.meta.seriesId));
    bool isCurrent(HongguoEpisode episode) => episode.vid == current?.vid && episode.index == current?.index;
    // The selected tab's reveal, once the tabs are on stage: the row walks
    // the range in — centred when it can be — and the debt is cleared, so a
    // plain rebuild never scrolls the row again.
    if (_revealTabs) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final tabContext = _tabKeys[group]?.currentContext;
        if (tabContext != null) {
          Scrollable.ensureVisible(
            tabContext,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: 0.5,
          );
        }
      });
      _revealTabs = false;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        SectionHeader(title: t.hongguo.episodes, count: episodes.length, trailing: [_jumpButton()]),
        // The ranges as the page's own tabs, one per group: the selected one
        // carries the accent, the rest stay quiet. A hundred-plus-episode
        // series walks them sideways.
        if (groups > 1)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: DsSpace.s6,
              children: [
                for (var index = 0; index < groups; index++)
                  _RangeTab(
                    key: _tabKeys.putIfAbsent(index, GlobalKey.new),
                    label: hongguoEpisodeRangeLabel(episodes, index),
                    selected: index == group,
                    onPressed: () => setState(() => _group = index),
                  ),
              ],
            ),
          ),
        Wrap(
          spacing: DsSpace.s6,
          runSpacing: DsSpace.s6,
          children: [
            for (final episode in shown)
              _EpisodeChip(
                episode: episode,
                playing: isCurrent(episode),
                marks: marks,
                onOpen: isCurrent(episode) ? null : () => widget.onOpen(episode),
              ),
          ],
        ),
      ],
    );
  }

  Widget _jumpButton() {
    final t = context.t;
    return DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      leading: const DsIcon(DsIcons.listOrdered, size: 16),
      onPressed: widget.detail.episodes.isEmpty ? null : () => unawaited(_jumpToEpisode()),
      child: Text(t.hongguo.episodesJump),
    );
  }
}

/// The episode row's height — the extent the list's itemExtent runs on,
/// scaled with the system text. The foldaway's opened height reads the same
/// source, so the opened box never overshoots the rows it holds.
double hongguoEpisodeRowExtentOf(BuildContext context) {
  final scale = AdaptiveLayoutScope.textScalerOf(context).scale(14) / 14;
  return 68 * (scale < 1 ? 1 : scale);
}

/// The series' episodes as one scrolling list — the rail's shape on a wide
/// window: a row per episode, with its frame where the source gives each
/// episode one of its own, its number, how long it runs and how many
/// commented. A series whose episodes share one frame shows no frames: the
/// same picture a hundred times says nothing the numbers do not. The episode
/// on air is filled, the finished ones ticked, the one stopped part-way
/// marked, and the list opens on the episode on air rather than past the
/// fold. [onOpen] runs when the viewer picks one.
final class HongguoEpisodeList extends ConsumerStatefulWidget {
  /// The list for the series' own episodes.
  const HongguoEpisodeList({
    required this.detail,
    required this.onOpen,
    this.current,
    this.padding = _railListPadding,
    super.key,
  });

  /// The series whose episodes are listed.
  final HongguoSeriesDetail detail;

  /// The episode the viewer is on, when one is.
  final HongguoEpisode? current;

  /// Runs when the viewer picks an episode.
  final void Function(HongguoEpisode episode) onOpen;

  /// The list's own insets — the rail's by default, tighter where the
  /// section around the list owns the page's margins already.
  final EdgeInsetsDirectional padding;

  @override
  ConsumerState<HongguoEpisodeList> createState() => _HongguoEpisodeListState();
}

final class _HongguoEpisodeListState extends ConsumerState<HongguoEpisodeList> {
  final ScrollController _scroll = ScrollController();

  /// The row's rhythm follows system text scaling as well as the app's own
  /// type, so the index-based reveal and the list never disagree.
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

  /// Brings the episode on air to the list's middle once the rows have their
  /// places — a series autoplaying through its episodes must not leave the
  /// current row scrolled out of sight.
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

  /// Where [episode] sits in the loaded list, by its id and number together.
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
    final current = widget.current;
    final currentIndex = _indexOf(current);
    // The watch marks come off the local library, the same reading the
    // player's own catalogue runs, so list and catalogue never disagree
    // about what has been seen.
    final marks = hongguoEpisodeMarks(ref.watch(hongguoLibraryProvider).progressOf(widget.detail.meta.seriesId));
    // Frames only where they tell episodes apart.
    final frames = episodes.map((episode) => episode.cover).where((cover) => cover.isNotEmpty).toSet().length;
    final withFrames = frames > 1;
    return ListView.builder(
      controller: _scroll,
      padding: widget.padding,
      itemExtent: _rowExtent,
      itemCount: episodes.length,
      itemBuilder: (context, index) {
        final episode = episodes[index];
        final playing = index == currentIndex;
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: DsSpace.s4),
          child: _EpisodeRow(
            episode: episode,
            playing: playing,
            marks: marks,
            withFrame: withFrames,
            onPressed: playing ? null : () => widget.onOpen(episode),
          ),
        );
      },
    );
  }
}

/// One episode's row in the list: its frame or its number, its label and its
/// figures, and the mark for how far the viewer got — filled while it plays.
final class _EpisodeRow extends StatelessWidget {
  const _EpisodeRow({
    required this.episode,
    required this.playing,
    required this.marks,
    required this.withFrame,
    required this.onPressed,
  });

  final HongguoEpisode episode;

  /// Whether this is the episode on air: filled, and inert.
  final bool playing;

  /// How far the viewer has got through the series.
  final ({int watchedThrough, int? resumeAt}) marks;

  /// Whether the series' episodes have frames of their own to show.
  final bool withFrame;

  /// Opens the episode; null leaves the row inert.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final label = t.hongguo.episodeLabel(index: episode.index);
    final resume = !playing && episode.index == marks.resumeAt;
    final watched = !playing && !resume && episode.index <= marks.watchedThrough;
    final figures = [
      if (episode.durationSeconds > 0) hongguoDurationText(Duration(seconds: episode.durationSeconds)),
      if (episode.commentCount > 0) '${AudienceFormat.format(episode.commentCount)} ${t.hongguo.comments}',
    ];
    final radius = theme.radii.controlCorners(null, theme.sizes.lg);
    return DsPressable(
      semanticLabel: episode.title.isEmpty ? label : '$label ${episode.title}',
      onPressed: onPressed,
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return DecoratedBox(
          decoration: DsBoxDecoration(
            color: playing
                ? colors.accent.withValues(alpha: 0.14)
                : lit
                ? colors.hover
                : null,
            borderRadius: radius,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(DsSpace.s4),
            child: Row(
              spacing: DsSpace.s12,
              children: [
                if (withFrame)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(theme.radii.control(theme.sizes.sm)),
                    child: DsImage(
                      // The module's one-face-one-provider rule: the platform's stills are
                      // often HEIC and the engine's decoder cannot read them — the frame
                      // reads through hongguoCoverImage like every other face of it.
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
                          color: playing ? colors.accentText : colors.textMuted,
                          fontWeight: playing ? FontWeight.w600 : null,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s3,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.bodyStrong.copyWith(color: playing ? colors.accentText : colors.text),
                      ),
                      if (figures.isNotEmpty)
                        Text(
                          figures.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: colors.textMuted),
                        ),
                    ],
                  ),
                ),
                if (resume)
                  DsIcon(DsIcons.play, size: 14, color: colors.textMuted)
                else if (watched)
                  DsIcon(DsIcons.check, size: 14, color: colors.textSubtle),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One range of the selection: `1–20` on a quiet pill, the group on stage
/// filled and accented.
final class _RangeTab extends StatelessWidget {
  const _RangeTab({required this.label, required this.selected, required this.onPressed, super.key});

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsPressable(
      semanticLabel: label,
      onPressed: onPressed,
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          constraints: BoxConstraints(minHeight: theme.sizes.xs),
          padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s6),
          decoration: DsBoxDecoration(
            color: selected
                ? colors.accent.withValues(alpha: 0.14)
                : hovered
                ? colors.hover
                : null,
            borderRadius: theme.radii.controlCorners(null, theme.sizes.xs),
          ),
          child: Text(
            label,
            style: theme.typography.numeric(
              theme.typography.caption.copyWith(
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

/// One number of the selection: the episode's index on a small tile — filled
/// in the accent while it plays, ticked once finished, the play glyph where
/// the viewer stopped part-way. The episode's own name, where the source
/// gives one, rides in the semantics rather than on the tile: the number is
/// what the grid reads.
final class _EpisodeChip extends StatelessWidget {
  const _EpisodeChip({required this.episode, required this.playing, required this.marks, required this.onOpen});

  final HongguoEpisode episode;

  /// Whether this is the episode on air: filled, and inert.
  final bool playing;

  /// How far the viewer has got through the series.
  final ({int watchedThrough, int? resumeAt}) marks;

  /// Opens the episode; null leaves the chip inert.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final label = t.hongguo.episodeLabel(index: episode.index);
    final height = theme.sizes.xs < 28.0 ? 28.0 : theme.sizes.xs;
    return DsPressable(
      semanticLabel: episode.title.isEmpty ? label : '$label ${episode.title}',
      onPressed: onOpen,
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        final resume = !playing && episode.index == marks.resumeAt;
        final watched = !playing && !resume && episode.index <= marks.watchedThrough;
        final ink = playing
            ? colors.onAccent
            : watched
            ? colors.textSubtle
            : colors.textMuted;
        return Container(
          constraints: BoxConstraints(minHeight: height, minWidth: height + 20),
          padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s4, vertical: DsSpace.s4),
          decoration: DsBoxDecoration(
            color: playing
                ? colors.accent
                : lit
                ? colors.hover
                : colors.control,
            borderRadius: theme.radii.controlCorners(null, height),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              if (resume)
                DsIcon(DsIcons.play, size: 10, color: ink)
              else if (watched)
                DsIcon(DsIcons.check, size: 10, color: ink),
              Text(
                '${episode.index}',
                style: theme.typography.numeric(
                  theme.typography.caption.copyWith(
                    color: playing ? ink : (watched ? colors.textSubtle : colors.text),
                    fontWeight: playing ? FontWeight.w600 : null,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The compact window's episode section — the list the rail runs, folded by
/// default to the one row that is on air and opened into a bounded list on
/// demand. A phone reading a short drama wants the episode it is on and the
/// way out of it; a hundred rows of numbers under the picture only push the
/// comments out of reach. [onOpen] runs when the viewer picks one.
final class HongguoEpisodeFoldaway extends ConsumerStatefulWidget {
  /// The section for the series' own episodes.
  const HongguoEpisodeFoldaway({required this.detail, required this.onOpen, this.current, super.key});

  /// The series whose episodes are listed.
  final HongguoSeriesDetail detail;

  /// The episode the viewer is on, when one is.
  final HongguoEpisode? current;

  /// Runs when the viewer picks an episode.
  final void Function(HongguoEpisode episode) onOpen;

  @override
  ConsumerState<HongguoEpisodeFoldaway> createState() => _HongguoEpisodeFoldawayState();
}

final class _HongguoEpisodeFoldawayState extends ConsumerState<HongguoEpisodeFoldaway> {
  /// Folded until the viewer asks for the series; the fold keeps itself
  /// open while episodes move under it.
  bool _open = false;

  /// The height the opened list grows to; beyond it the list scrolls inside.
  static const double _openedHeight = 420;

  double get _rowRun => hongguoEpisodeRowExtentOf(context);

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final episodes = widget.detail.episodes;
    final current = widget.current;
    // The watch marks come off the local library, the same reading the
    // player's own catalogue runs, so foldaway and catalogue never disagree
    // about what has been seen.
    final marks = hongguoEpisodeMarks(ref.watch(hongguoLibraryProvider).progressOf(widget.detail.meta.seriesId));
    // Frames only where they tell episodes apart.
    final frames = episodes.map((episode) => episode.cover).where((cover) => cover.isNotEmpty).toSet().length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        SectionHeader(
          title: t.hongguo.episodes,
          count: episodes.length,
          trailing: [
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              leading: DsIcon(_open ? DsIcons.chevronUp : DsIcons.chevronDown, size: 16),
              onPressed: episodes.isEmpty ? null : () => setState(() => _open = !_open),
              child: Text(_open ? t.hongguo.collapse : t.hongguo.expand),
            ),
          ],
        ),
        if (!_open) ...[
          if (current != null)
            _EpisodeRow(episode: current, playing: true, marks: marks, withFrame: frames > 1, onPressed: null),
        ] else
          SizedBox(
            height: math.min(_openedHeight, episodes.length * _rowRun + DsSpace.s4),
            child: HongguoEpisodeList(
              detail: widget.detail,
              current: current,
              onOpen: widget.onOpen,
              padding: const EdgeInsetsDirectional.only(bottom: DsSpace.s4),
            ),
          ),
      ],
    );
  }
}
