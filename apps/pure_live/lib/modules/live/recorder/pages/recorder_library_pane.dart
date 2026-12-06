import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:path/path.dart' as p;
import 'package:pure_live/app/app.dart' show appLog, appPathsProvider, platformRuntimeProvider, sitesProvider;
import 'package:pure_live/features/media_preview/media_preview_item.dart';
import 'package:pure_live/features/media_preview/media_preview_page.dart';
import 'package:pure_live/features/settings/pages/wallpaper_download_manager.dart' show openDownloadedPath;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/live/recorder/data/recorder_library_filter.dart'
    show RecorderLibrarySort, recorderLibraryFilterProvider, scopeLibraryTakes;
import 'package:pure_live/modules/live/recorder/data/recorder_platform_filter.dart';
import 'package:pure_live/modules/live/recorder/data/recording_covers.dart' show recordingCoversProvider;
import 'package:pure_live/modules/live/recorder/data/recording_library.dart';
import 'package:pure_live/modules/live/recorder/data/recording_preview.dart'
    show formatRecordingBytes, formatRecordingDuration, formatRecordingMoment;
import 'package:pure_live/modules/live/recorder/data/recording_repository.dart' show recordingTasksProvider;
import 'package:pure_live/modules/live/recorder/data/recording_task.dart'
    show RecordingTaskState, kRecordingFileDeletedWarning;
import 'package:pure_live/modules/live/recorder/pages/recorder_card_parts.dart';
import 'package:pure_live/shared/shared.dart'
    show
        LiveWindow,
        SkeletonRows,
        avatarInitials,
        cachedImage,
        kAllPlatforms,
        localizedSiteIcon,
        showPlatformPickerPanel;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/choice_dialog.dart' show showChoiceDialog;

/// The library's inline search word, shared by the pane and the toolbar that
/// may sit in its host page's header. The family arg keys the word per
/// recorder scope: the live centre and the IPTV centre each host this pane,
/// and a word typed in one must not filter the other — the centre tab's own
/// family isolation, reused.
final NotifierProviderFamily<RecorderLibrarySearchController, String, String> recorderLibrarySearchProvider =
    NotifierProvider.family<RecorderLibrarySearchController, String, String>(RecorderLibrarySearchController.new);

final class RecorderLibrarySearchController extends Notifier<String> {
  // The family arg keys the provider's state per recorder scope; every scope
  // starts with an empty word, so the arg is accepted but not read — the
  // provider's own key does the isolation.
  RecorderLibrarySearchController(String _);

  @override
  String build() => '';

  /// Narrows the library to [word]; an empty word returns to every take.
  void search(String word) => state = word.trim();
}

/// Whether a take answers the search by facts already in the model: its title,
/// anchor, site, room and file/folder names. Every word must match, so a title
/// and site can be combined without another filter control.
bool recordingTakeMatchesQuery(RecordingTake take, String query, String Function(String platformId) platformName) {
  final words = query.trim().toLowerCase().split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
  if (words.isEmpty) return true;
  final fields = [
    take.roomTitle,
    take.task?.anchorName ?? '',
    take.platformId,
    platformName(take.platformId),
    take.roomId,
    take.name,
    take.platformFolder,
    take.roomFolder,
    take.folder,
    take.filePath ?? '',
  ].join('\n').toLowerCase();
  return words.every(fields.contains);
}

/// The recording library: the takes on disk, browsed the way the recorder
/// filed them — one day after another, the way a drive client reads a folder.
///
/// It walks the folder tree rather than the task store because the store keys a
/// row by `platform:roomId`: a room recorded twice keeps one row and hides its
/// other take, though the file sits on disk. So pressing a row plays the
/// recording it names, and the room it came from is one menu step away.
///
/// The library's conditions — the site, whether a row must play, the order —
/// are the page's view state rather than this widget's: [RecorderLibraryToolbar]
/// edits them wherever the host page places it, and this pane obeys them.
final class RecorderLibraryPane extends ConsumerStatefulWidget {
  const RecorderLibraryPane({
    required this.scopeKey,
    required this.onPlay,
    required this.onOpenRoom,
    required this.platformName,
    this.platforms = const {},
    this.excludedPlatforms = const {},
    this.filterByPlatform = true,
    this.emptyDescription,
    this.openRoomLabel,
    this.showHeading = true,
    this.showToolbar = true,
    super.key,
  });

  /// Which recorder scope this pane serves ('live' or the IPTV centre's own
  /// name): the search word is keyed per scope, so the two centres' filters
  /// never leak into each other.
  final String scopeKey;

  /// Plays the chosen take over the run the library currently shows, in the
  /// order it shows it, so the player's next and previous walk the same list the
  /// viewer was reading.
  final void Function(List<RecordingTake> around, RecordingTake take) onPlay;

  /// Opens the room a take was made in, for the row menu.
  final void Function(RecordingTake take) onOpenRoom;

  /// The viewer's name for a site id.
  final String Function(String platformId) platformName;

  /// Only these site ids; empty means every site the tree holds. A module's own
  /// recording page passes its platform id, so the IPTV list never shows live
  /// rooms and the live centre never shows channels — the recorder writes both
  /// into one tree, and this is the cut between them.
  final Set<String> platforms;

  /// Sites left out even when [platforms] is empty. The live centre uses this
  /// rather than a list of site ids, because the sites grow and IPTV does not.
  final Set<String> excludedPlatforms;

  /// Whether the centre's shared platform filter also cuts this pane.
  final bool filterByPlatform;

  /// The empty file list's own explanation when a module scopes the tree.
  final String? emptyDescription;

  /// The card's word for going to where the take was made. The live centre
  /// says 进入直播间; a module whose rooms are channels says its own, and the
  /// library has no opinion — null falls back to the recorder's wording.
  final String? openRoomLabel;

  /// Whether the pane draws its own heading. Embedded under a page that already
  /// has one — the recording centre, which keeps its title and its filter chips
  /// — the heading would say the same thing twice, and only the toolbar shows.
  final bool showHeading;

  /// Whether the pane carries the library's own toolbar. A page that puts the
  /// toolbar on its header line — the recording centre, beside the tasks/files
  /// switch — passes false and renders [RecorderLibraryToolbar] itself, so the
  /// conditions sit one row above the list instead of forming a second band
  /// under it.
  final bool showToolbar;

  @override
  ConsumerState<RecorderLibraryPane> createState() => _RecorderLibraryPaneState();
}

final class _RecorderLibraryPaneState extends ConsumerState<RecorderLibraryPane> {
  /// How many takes one file page holds.
  static const int _pageSize = 30;

  /// The file list's shown page; a new platform or order starts it again.
  int _page = 1;
  String _pageKey = '';

  /// The days the viewer folded away; a day key, not a title.
  final Set<String> _collapsed = {};

  final Set<String> _selected = {};

  /// Desktop defaults to the crisp File Manager list table; users can flip to
  /// thumbnail grid anytime from the status bar.
  bool _gridMode = false;

  /// A day as the viewer reads it: today and yesterday name themselves, so a
  /// week of takes reads as a calendar. Grouping uses the folder's real name;
  /// only this says it in words.
  String _dayTitle(String day) {
    final t = context.t;
    return recordingTakeOfDay(day).dayTitle(today: t.history.today, yesterday: t.history.yesterday);
  }

  /// The tree this pane owns: every take, cut down to the module's platforms
  /// and to the centre's platform filter.
  List<RecordingTake> get _all {
    final scoped = scopeLibraryTakes(
      ref.read(recordingLibraryProvider).value ?? const [],
      platforms: widget.platforms,
      excluded: widget.excludedPlatforms,
    );
    return _cutPlatforms(scoped, ref.read(recorderPlatformFilterProvider));
  }

  List<RecordingTake> _cutPlatforms(List<RecordingTake> scoped, String filter) {
    if (!widget.filterByPlatform || filter == kAllPlatforms) return scoped;
    return [
      for (final take in scoped)
        if (take.platformId == filter) take,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final library = ref.watch(recordingLibraryProvider);
    final scoped = scopeLibraryTakes(
      library.value ?? const <RecordingTake>[],
      platforms: widget.platforms,
      excluded: widget.excludedPlatforms,
    );
    // The centre's platform filter cuts both lists the same way.
    final platformFilter = ref.watch(recorderPlatformFilterProvider);
    final takes = _cutPlatforms(scoped, platformFilter);
    final query = ref.watch(recorderLibrarySearchProvider(widget.scopeKey));
    final filter = ref.watch(recorderLibraryFilterProvider);
    final filtered = filter.sort.sorted([
      for (final take in takes)
        if (recordingTakeMatchesQuery(take, query, widget.platformName)) take,
    ]);
    final inset = PageLayoutScope.insetOf(context);
    final root = ref.watch(appPathsProvider).recordings.path;
    final controller = ref.read(recordingLibraryProvider.notifier);
    final pageKey =
        '${widget.filterByPlatform ? platformFilter : kAllPlatforms}/${filter.sort.name}/${query.trim().toLowerCase()}';
    if (pageKey != _pageKey) {
      _pageKey = pageKey;
      _page = 1;
      // A selection made under another cut would delete files the viewer can
      // no longer see; a filter change starts both the page and the mark over.
      _selected.clear();
    }
    final pageCount = math.max(1, (filtered.length / _pageSize).ceil());
    // Written back like the task table's page: a shrunken list must not
    // leave a stale high page in the state, ready to jump back on growth.
    final page = _page.clamp(1, pageCount);
    if (page != _page) _page = page;
    final shown = filtered.skip((page - 1) * _pageSize).take(_pageSize).toList();
    final shownKeys = {for (final take in shown) take.filePath ?? take.folder};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Adding a task is the shell's own search above; this page narrows with
        // the filter, and the filter is one entry, not a band of controls.
        if (widget.showToolbar)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, 0),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: RecorderLibraryToolbar(
                scopeKey: widget.scopeKey,
                platforms: recorderPlatformsOf(scoped.map((take) => take.platformId), widget.platformName),
                nameOf: widget.platformName,
                showPlatformFilter: widget.filterByPlatform,
              ),
            ),
          ),
        Expanded(
          child: switch ((library.isLoading && takes.isEmpty, library.hasError)) {
            (true, _) => const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonRows(rows: 7)),
            (false, true) => Center(
              child: DsEmptyState(
                icon: const DsIcon(DsIcons.trash2),
                title: Text(t.recorder.libraryFailedTitle),
                description: Text(t.recorder.libraryFailedBody(error: '${library.error}')),
                actions: [
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    onPressed: () => unawaited(controller.refresh()),
                    child: Text(t.recorder.refresh),
                  ),
                ],
              ),
            ),
            (false, false) when filtered.isEmpty => Center(
              child: DsEmptyState(
                icon: const DsIcon(DsIcons.disc3),
                title: Text(takes.isEmpty ? t.recorder.emptyLibraryTitle : t.recorder.emptySearchTitle),
                description: Text(
                  takes.isEmpty
                      ? widget.emptyDescription ?? t.recorder.emptyLibraryDescription
                      : t.recorder.emptySearchDescription,
                ),
                actions: [
                  if (takes.isEmpty)
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      onPressed: () => unawaited(openDownloadedPath(context, root)),
                      child: Text(t.recorder.openFolder),
                    )
                  // A search word that matched nothing is one button away
                  // from answered: the toolbar's search chip re-opens the
                  // dialog with the old word prefilled, which is a way in,
                  // not a way out.
                  else if (query.isNotEmpty)
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      onPressed: () => ref.read(recorderLibrarySearchProvider(widget.scopeKey).notifier).search(''),
                      child: Text(t.recorder.emptySearchClear),
                    ),
                ],
              ),
            ),
            (false, false) => _libraryBody(shown, filtered, shownKeys, filter.sort, inset),
          },
        ),
        if (filtered.isNotEmpty)
          _statusBar(filtered: filtered, shownKeys: shownKeys, page: page, pageCount: pageCount, inset: inset),
      ],
    );
  }

  /// Bottom file-manager status bar: selection actions or total file count &
  /// disk footprint, inline pagination, and list/grid view switch.
  Widget _statusBar({
    required List<RecordingTake> filtered,
    required Set<String> shownKeys,
    required int page,
    required int pageCount,
    required double inset,
  }) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final totalBytes = filtered.fold<int>(0, (sum, take) => sum + take.bytes);
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s6, inset, DsSpace.s6 + MediaQuery.paddingOf(context).bottom),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 600;
          final leading = _selected.isNotEmpty
              ? Wrap(
                  spacing: DsSpace.s8,
                  runSpacing: DsSpace.s6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DsCheckbox(
                      value: shownKeys.isNotEmpty && shownKeys.every(_selected.contains),
                      semanticLabel: t.recorder.selectAll,
                      onChanged: (value) => setState(() {
                        if (value == true) {
                          _selected.addAll(shownKeys);
                        } else {
                          _selected.removeAll(shownKeys);
                        }
                      }),
                    ),
                    Text(
                      t.recorder.selectedCount(count: _selected.length),
                      style: theme.typography.small.copyWith(color: colors.text, fontWeight: FontWeight.w500),
                    ),
                    DsButton(
                      variant: DsButtonVariant.dangerSoft,
                      size: DsSize.xs,
                      leading: const DsIcon(DsIcons.trash2, size: 14),
                      onPressed: () => unawaited(_deleteSelectedTakes(filtered)),
                      child: Text(t.recorder.deleteSelected),
                    ),
                    DsButton(
                      variant: DsButtonVariant.ghost,
                      size: DsSize.xs,
                      onPressed: () => setState(_selected.clear),
                      child: Text(t.common.cancel),
                    ),
                  ],
                )
              : Text(
                  t.recorder.librarySummary(count: filtered.length, size: formatRecordingBytes(totalBytes)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
                );
          // Grid mode keeps its way out at any width: the body renders the
          // grid down to a 560px content budget, so hiding the toggles in
          // the ~600–680px band would strand a viewer who turned grid on at
          // a wider window with a mode they cannot leave.
          final viewSwitch = constraints.maxWidth >= 680 || _gridMode
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    DsTooltip(
                      // The button already speaks its own label; the tip is
                      // for the pointer, not a second thing to hear.
                      excludeFromSemantics: true,
                      message: t.recorder.listView,
                      child: DsButton.icon(
                        variant: !_gridMode ? DsButtonVariant.secondary : DsButtonVariant.ghost,
                        size: DsSize.xs,
                        semanticLabel: t.recorder.listView,
                        onPressed: () => setState(() => _gridMode = false),
                        icon: const DsIcon(DsIcons.list, size: 14),
                      ),
                    ),
                    DsTooltip(
                      // The button already speaks its own label; the tip is
                      // for the pointer, not a second thing to hear.
                      excludeFromSemantics: true,
                      message: t.recorder.gridView,
                      child: DsButton.icon(
                        variant: _gridMode ? DsButtonVariant.secondary : DsButtonVariant.ghost,
                        size: DsSize.xs,
                        semanticLabel: t.recorder.gridView,
                        onPressed: () => setState(() => _gridMode = true),
                        icon: const DsIcon(DsIcons.layoutGrid, size: 14),
                      ),
                    ),
                  ],
                )
              : null;
          if (!wide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s6,
              children: [
                leading,
                if (pageCount > 1)
                  Align(
                    child: DsPagination(
                      page: page,
                      pageCount: pageCount,
                      onChanged: (next) => setState(() => _page = next),
                    ),
                  ),
                // The grid's way out renders at any width (the comment above):
                // a narrow pane that still fits the 560px grid budget must
                // keep the toggle, or grid mode strands its viewer.
                if (viewSwitch != null) Align(alignment: AlignmentDirectional.centerEnd, child: viewSwitch),
              ],
            );
          }
          return Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(child: leading),
              if (pageCount > 1)
                DsPagination(page: page, pageCount: pageCount, onChanged: (next) => setState(() => _page = next)),
              ?viewSwitch,
            ],
          );
        },
      ),
    );
  }

  /// Renders the file library: desktop defaults to a crisp Finder/Explorer-like
  /// sortable table list, with optional thumbnail grid and responsive compact
  /// rows on narrow screens.
  Widget _libraryBody(
    List<RecordingTake> shown,
    List<RecordingTake> filtered,
    Set<String> shownKeys,
    RecorderLibrarySort sort,
    double inset,
  ) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = math.max(0, constraints.maxWidth - inset * 2);
        if (!_gridMode && contentWidth >= 680) {
          return _fileManagerTable(
            shown: shown,
            shownKeys: shownKeys,
            sort: sort,
            inset: inset,
            contentWidth: contentWidth.toDouble(),
          );
        }
        final grouped = <String, List<RecordingTake>>{};
        for (final take in shown) {
          grouped.putIfAbsent(take.day, () => <RecordingTake>[]).add(take);
        }
        final useGrid = _gridMode && contentWidth >= 560;
        final columns = contentWidth >= 1120
            ? 4
            : contentWidth >= 820
            ? 3
            : 2;
        return Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s12),
          child: CustomScrollView(
            // The grouped/grid body outlives its siblings only while this tab
            // is up: the key keeps the scroll across tab flips. The reading
            // composite rides along — a sort/filter/query change is a fresh
            // reading and the pane already starts its page and mark over, so
            // the viewport starts over with them instead of landing mid-list
            // (the search results' slot rule).
            key: PageStorageKey('recorder-files-grouped-${widget.scopeKey}-$_pageKey'),
            slivers: [
              for (final entry in grouped.entries) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: DsSpace.s8, bottom: DsSpace.s6),
                    child: _DayHeader(
                      title: _dayTitle(entry.key),
                      summary: t.recorder.groupSummary(
                        count: entry.value.length,
                        size: formatRecordingBytes(entry.value.fold<int>(0, (total, take) => total + take.bytes)),
                      ),
                      collapsed: _collapsed.contains(entry.key),
                      onToggle: () => setState(() {
                        if (!_collapsed.remove(entry.key)) _collapsed.add(entry.key);
                      }),
                    ),
                  ),
                ),
                if (!_collapsed.contains(entry.key))
                  if (useGrid)
                    SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: DsSpace.s12,
                        crossAxisSpacing: DsSpace.s12,
                        // The 86px footer carries two text lines: it scales
                        // with the font so large sizes don't clip the card.
                        mainAxisExtent:
                            ((contentWidth - (columns - 1) * DsSpace.s12) / columns) * 9 / 16 +
                            MediaQuery.textScalerOf(context).scale(86),
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final take = entry.value[index];
                        return KeyedSubtree(
                          key: ValueKey(take.filePath ?? take.folder),
                          child: _TakeGridCard(
                            take: take,
                            selected: _selected.contains(take.filePath ?? take.folder),
                            selectionMode: _selected.isNotEmpty,
                            onSelect: () => _toggle(take),
                            onPlay: () => _selected.isNotEmpty ? _toggle(take) : _play(take),
                            onOpenRoom: take.task == null ? null : () => widget.onOpenRoom(take),
                            onDelete: () => unawaited(_confirmDeleteTake(take)),
                            openRoomLabel: widget.openRoomLabel ?? t.recorder.openRoom,
                            platformName: widget.platformName,
                          ),
                        );
                      }, childCount: entry.value.length),
                    )
                  else
                    SliverToBoxAdapter(
                      child: DecoratedBox(
                        decoration: DsBoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(DsTheme.of(context).radii.card),
                          shadows: [DsShadow.innerRing(colors.border)],
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < entry.value.length; i++) ...[
                              if (i > 0)
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
                                  child: DsLine(color: colors.border),
                                ),
                              _TakeRow(
                                key: ValueKey(entry.value[i].filePath ?? entry.value[i].folder),
                                take: entry.value[i],
                                selected: _selected,
                                onSelect: _toggle,
                                onPlay: () => _selected.isNotEmpty ? _toggle(entry.value[i]) : _play(entry.value[i]),
                                onOpenRoom: entry.value[i].task == null
                                    ? null
                                    : () => widget.onOpenRoom(entry.value[i]),
                                onDelete: () => unawaited(_confirmDeleteTake(entry.value[i])),
                                openRoomLabel: widget.openRoomLabel ?? t.recorder.openRoom,
                                platformName: widget.platformName,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Desktop File Manager table view: sticky sortable header row + clean
  /// tabular rows with thumbnail, metadata columns, and hover action icons.
  Widget _fileManagerTable({
    required List<RecordingTake> shown,
    required Set<String> shownKeys,
    required RecorderLibrarySort sort,
    required double inset,
    required double contentWidth,
  }) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final sortController = ref.read(recorderLibraryFilterProvider.notifier);
    final showFormat = contentWidth >= 860;
    final showPlatform = contentWidth >= 740;
    final allSelected = shownKeys.isNotEmpty && shownKeys.every(_selected.contains);

    Widget headerCell(
      String label, {
      double? width,
      TextAlign align = TextAlign.start,
      bool active = false,
      bool ascending = false,
      VoidCallback? onTap,
    }) {
      Widget labelRow({required bool lit}) => Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: align == TextAlign.end ? MainAxisAlignment.end : MainAxisAlignment.start,
        spacing: 3,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(
                color: active || lit ? colors.text : colors.textMuted,
                fontWeight: active || lit ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
          if (active) DsIcon(ascending ? DsIcons.chevronUp : DsIcons.chevronDown, size: 12, color: colors.accent),
        ],
      );
      final inner = onTap == null
          ? Align(
              alignment: align == TextAlign.end ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
              child: labelRow(lit: false),
            )
          : DsPressable(
              semanticLabel: label,
              onPressed: onTap,
              builder: (context, states, _) {
                // The header's states went unread before: hover and keyboard
                // focus never lit a sortable cell (the active column's accent
                // icon was the only signal). Focus paints like the active look.
                final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                return Align(
                  alignment: align == TextAlign.end ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                  child: labelRow(lit: lit),
                );
              },
            );
      if (width != null) return SizedBox(width: width, child: inner);
      return Expanded(child: inner);
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s8),
      child: DecoratedBox(
        decoration: DsBoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(theme.radii.card),
          shadows: [DsShadow.innerRing(colors.border)],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(theme.radii.card),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Sticky column header
              Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
                decoration: BoxDecoration(
                  color: colors.control,
                  border: Border(bottom: BorderSide(color: colors.border)),
                ),
                child: Row(
                  spacing: DsSpace.s12,
                  children: [
                    SizedBox(
                      width: 22,
                      child: DsCheckbox(
                        value: allSelected,
                        semanticLabel: t.recorder.selectAll,
                        onChanged: (value) => setState(() {
                          if (value == true) {
                            _selected.addAll(shownKeys);
                          } else {
                            _selected.removeAll(shownKeys);
                          }
                        }),
                      ),
                    ),
                    headerCell(
                      t.recorder.sortName,
                      active: sort == RecorderLibrarySort.name,
                      ascending: true,
                      onTap: () => sortController.setSort(RecorderLibrarySort.name),
                    ),
                    if (showPlatform) headerCell(t.recorder.filterPlatformGroup, width: 92),
                    if (showFormat) headerCell(t.room.recordLabelQuality, width: 96),
                    headerCell(
                      t.recorder.sortDuration,
                      width: 74,
                      align: TextAlign.end,
                      active: sort == RecorderLibrarySort.duration,
                      onTap: () => sortController.setSort(RecorderLibrarySort.duration),
                    ),
                    headerCell(
                      t.recorder.sortSize,
                      width: 82,
                      align: TextAlign.end,
                      active: sort == RecorderLibrarySort.size,
                      onTap: () => sortController.setSort(RecorderLibrarySort.size),
                    ),
                    headerCell(
                      t.recorder.sortNewest,
                      width: 112,
                      align: TextAlign.end,
                      active: sort == RecorderLibrarySort.newest || sort == RecorderLibrarySort.oldest,
                      ascending: sort == RecorderLibrarySort.oldest,
                      onTap: () => sortController.setSort(
                        sort == RecorderLibrarySort.newest ? RecorderLibrarySort.oldest : RecorderLibrarySort.newest,
                      ),
                    ),
                    const SizedBox(width: 96),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  // The reading composite rides along (the grouped body's
                  // own rule): a fresh sort/filter/query starts the table's
                  // viewport over with its page and mark.
                  key: PageStorageKey('recorder-files-table-${widget.scopeKey}-$_pageKey'),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => DsLine(color: colors.border),
                  itemBuilder: (context, index) {
                    final take = shown[index];
                    final key = take.filePath ?? take.folder;
                    return _FileManagerRow(
                      key: ValueKey(key),
                      take: take,
                      selected: _selected.contains(key),
                      selectionMode: _selected.isNotEmpty,
                      showPlatform: showPlatform,
                      showFormat: showFormat,
                      onSelect: () => _toggle(take),
                      onPlay: () => _selected.isNotEmpty ? _toggle(take) : _play(take),
                      onOpenFolder: () => unawaited(openDownloadedPath(context, take.folder)),
                      onOpenRoom: take.task == null ? null : () => widget.onOpenRoom(take),
                      onDelete: () => unawaited(_confirmDeleteTake(take)),
                      openRoomLabel: widget.openRoomLabel ?? t.recorder.openRoom,
                      platformName: widget.platformName,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _toggle(RecordingTake take) => setState(() {
    final key = take.filePath ?? take.folder;
    if (!_selected.remove(key)) _selected.add(key);
  });

  void _play(RecordingTake take) {
    if (!take.playable) {
      showDsToast(context: context, title: context.t.recorder.previewUnavailable);
      return;
    }
    // The run is the whole filtered library — every page of it, not just the
    // rows on screen — ordered as the viewer sees it, so the player's next
    // and previous walk the library in its own order.
    final filter = ref.read(recorderLibraryFilterProvider);
    final query = ref.read(recorderLibrarySearchProvider(widget.scopeKey));
    widget.onPlay(
      filter.sort.sorted([
        for (final candidate in _all)
          if (recordingTakeMatchesQuery(candidate, query, widget.platformName)) candidate,
      ]),
      take,
    );
  }

  // -- actions --------------------------------------------------------------

  Future<void> _confirmDeleteTake(RecordingTake take) async {
    final t = context.t;
    final ok = await showAppConfirm(
      context: context,
      title: t.recorder.deleteTakeTitle(name: take.name),
      description: t.recorder.deleteTakeBody(count: 1),
      confirmLabel: t.recorder.delete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    final removed = await _deleteAll([take]);
    if (!mounted) return;
    setState(() => _selected.remove(take.filePath ?? take.folder));
    showDsToast(
      context: context,
      title: removed == 0 ? t.recorder.deleteBlocked : t.recorder.deletedToast(count: removed),
    );
    // The take's row stays and says its file is gone; re-reading the store is
    // what puts that on the task card.
    unawaited(ref.read(recordingTasksProvider.notifier).reload());
  }

  Future<void> _deleteSelectedTakes(List<RecordingTake> filtered) async {
    final picked = [
      for (final take in filtered)
        if (_selected.contains(take.filePath ?? take.folder)) take,
    ];
    if (picked.isEmpty) return;
    final t = context.t;
    final bytes = picked.fold<int>(0, (total, take) => total + take.bytes);
    final confirmed = await showAppConfirm(
      context: context,
      title: t.common.deleteSelected(count: picked.length),
      description: [
        t.recorder.deleteTakeBody(count: picked.length),
        t.recorder.librarySummary(count: picked.length, size: formatRecordingBytes(bytes)),
        // The cache confirmation already carries the irreversible warning; no
        // second, untranslated warning is introduced for this destructive verb.
        t.recorder.cacheClearConfirmDesc,
      ].join('\n'),
      confirmLabel: t.recorder.deleteSelected,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    // The confirmed snapshot, not the mutable selection, is what is deleted.
    final removed = await _deleteAll(picked);
    if (!mounted) return;
    setState(_selected.clear);
    showDsToast(
      context: context,
      title: removed == 0 ? t.recorder.deleteBlocked : t.recorder.deletedToast(count: removed),
    );
    if (removed > 0) unawaited(ref.read(recordingTasksProvider.notifier).reload());
  }

  /// Deletes each take folder, skipping any the engine is still writing or
  /// joining; the answer is how many actually went.
  ///
  /// A historical take shares its room's task row with the newest take. Only
  /// that current file may be marked 文件已删除: clearing an older file must not
  /// make the newest recording disappear from the task list as well.
  Future<int> _deleteAll(List<RecordingTake> takes) async {
    final controller = ref.read(recordingLibraryProvider.notifier);
    final store = ref.read(recordingTasksProvider.notifier);
    var removed = 0;
    for (final take in takes) {
      // Deleting a large folder can take seconds: the pane may be gone by
      // the next take, and a bare ref read after the await would throw
      // (the same async-gap the play path's onDeleted captures ahead).
      if (!mounted) return removed;
      if (!await controller.deleteTake(take, refreshTree: false)) continue;
      removed++;
      // The delete itself is the seconds-long wait; the state read below
      // has no bus off this loop, so the pane's absence is checked here
      // again rather than only at the loop's top.
      if (!mounted) return removed;
      final original = take.task;
      final file = take.filePath;
      if (original == null || file == null) continue;
      final current = ref.read(recordingTasksProvider).tasks.where((task) => task.id == original.id).firstOrNull;
      if (current == null || !current.startedAt.isAtSameMomentAs(original.startedAt)) continue;
      if (!taskOwnsFile(current, file)) continue;
      try {
        if (current.state == RecordingTaskState.stopped) {
          await store.setStopped(
            current.id,
            expectedStartedAt: current.startedAt,
            filePath: current.takeDirectory,
            bytes: 0,
            warning: kRecordingFileDeletedWarning,
          );
        } else {
          // A waiting or failed row keeps its own state — only the gone
          // file's record clears, or the card reads 文件已删除 over a
          // subscription that is about to start.
          await store.add(current.copyWith(filePath: current.takeDirectory, bytes: 0));
        }
      } on Object catch (error) {
        // One row's record failing to follow its deleted folder must not
        // strand the batch: the remaining takes still go, and the single
        // rescan below still runs. But the silence elsewhere owns a word —
        // a row still claiming a playable path over a gone folder is
        // undiagnosable after the fact.
        appLog
            .forCategory('recorder')
            .warning('deleted take record update failed', fields: {'task': current.id, 'error': '$error'});
      }
    }
    // Each take's tree scan is a full walk of the library root, so the batch
    // scans once when the last folder is gone, not once per take.
    if (removed > 0) await controller.refresh();
    return removed;
  }
}

/// Plays a library take in the app's own player, over the run the pane was
/// showing.
///
/// Both recording centres — the live one and the IPTV one — come through here,
/// so the caption a list row shows, the order the player walks and what a
/// delete inside the player does to the module's own records are one behaviour
/// rather than two copies that drift apart. A file the viewer deletes from the
/// player marks its task row file-deleted and re-reads the tree.
Future<void> playRecordingTake(
  BuildContext context,
  WidgetRef ref, {
  required List<RecordingTake> around,
  required RecordingTake take,
  required String Function(String platformId) platformName,
}) async {
  final t = context.t;
  final root = ref.read(appPathsProvider).recordings.path;
  final covers = ref.read(recordingCoversProvider);
  final items = <MediaPreviewItem>[];
  for (final candidate in around) {
    final file = candidate.filePath;
    if (!candidate.playable || file == null || file.isEmpty) continue;
    final extractedCover = covers[file] ?? '';
    final cover = extractedCover.isNotEmpty ? extractedCover : (candidate.task?.coverUrl ?? '').trim();
    items.add(
      MediaPreviewItem(
        id: file,
        title: candidate.roomTitle,
        path: file,
        cover: cover,
        groupPath: p.join(root, candidate.kind, candidate.day, candidate.platformFolder, candidate.roomFolder),
        groupLabel: [
          candidate.dayTitle(today: t.history.today, yesterday: t.history.yesterday),
          platformName(candidate.platformId),
          candidate.roomTitle,
        ].join(' · '),
        subtitle: [
          platformName(candidate.platformId),
          if (candidate.duration case final duration?) formatRecordingDuration(duration),
          if (candidate.bytes > 0) formatRecordingBytes(candidate.bytes),
          formatRecordingMoment(candidate.takenAt),
        ].where((part) => part.trim().isNotEmpty).join(' · '),
      ),
    );
  }
  final index = items.indexWhere((item) => item.path == take.filePath);
  if (index < 0) {
    showDsToast(context: context, title: t.recorder.previewUnavailable, status: DsStatus.warning);
    return;
  }
  await openMediaPreview(
    context,
    title: t.recorder.previewTitle,
    items: items,
    initialIndex: index,
    onDeleted: (item) async {
      // The deletion's writes wait on file work; the preview (or the whole
      // pane) can be gone by the time they land, so both notifiers are
      // captured while the ref is still alive — the same pre-capture the
      // task card's delete uses.
      final tasks = ref.read(recordingTasksProvider.notifier);
      final library = ref.read(recordingLibraryProvider.notifier);
      final row = ref.read(recordingTasksProvider).tasks.where((task) => taskOwnsFile(task, item.path)).firstOrNull;
      // The library can hold several takes for one room. An older file going
      // from the player must not clear the newest take's path or warning.
      if (row != null) {
        // Both writes sit behind the same net: a closed store throws now,
        // and the preview covering the pane leaves no toast surface — the
        // log line is the word (the task card's twin keeps the same one).
        try {
          if (row.state == RecordingTaskState.stopped) {
            await tasks.setStopped(
              row.id,
              expectedStartedAt: row.startedAt,
              filePath: row.takeDirectory,
              bytes: 0,
              warning: kRecordingFileDeletedWarning,
            );
          } else {
            // A waiting or failed row keeps its own state — only the gone
            // file's record clears, the same verdict the task card's
            // preview gives: a file-deleted stamp here would read over a
            // subscription that is about to start.
            await tasks.add(row.copyWith(filePath: row.takeDirectory, bytes: 0));
          }
        } on Object catch (error) {
          appLog
              .forCategory('recorder')
              .warning('preview delete record failed', fields: {'take': item.id, 'error': '$error'});
        }
      }
      await library.refresh();
    },
  );
}

/// The library's own controls: the order, the folder the takes sit in, and the
/// refresh that walks the tree again.
///
/// A wide window says what each verb does; a small one keeps them as glyphs,
/// the same fold every other page makes when its header line runs out of room.
final class RecorderLibraryToolbar extends ConsumerWidget {
  /// The toolbar over the module's takes; [platforms] feed the platform
  /// filter, named by [nameOf].
  const RecorderLibraryToolbar({
    required this.scopeKey,
    required this.platforms,
    required this.nameOf,
    this.showPlatformFilter = true,
    this.compact,
    super.key,
  });

  /// The host's own width decision, when it has one. The library pane's
  /// toolbar measures its own pane (this build's LayoutBuilder bounds are
  /// the pane), but the recorder centre's host aligns this toolbar into a
  /// gutter whose width is not the page's — measuring there made the verbs'
  /// dress flip twice (wide page wraps and shows the verb, a narrower page
  /// rows into a gutter that hides it, a wider one shows it again). The
  /// host that knows the page width passes it; null measures as before.
  final bool? compact;

  /// The recorder scope the search word is keyed by (see
  /// [RecorderLibraryPane.scopeKey]).
  final String scopeKey;

  /// The site ids the list holds.
  final List<String> platforms;

  /// A site id's display name.
  final String Function(String id) nameOf;

  /// Whether this toolbar offers a platform choice.
  final bool showPlatformFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final library = ref.watch(recordingLibraryProvider);
    final root = ref.watch(appPathsProvider).recordings.path;
    final query = ref.watch(recorderLibrarySearchProvider(scopeKey));
    return LayoutBuilder(
      builder: (context, constraints) {
        // The pane's own width decides the verbs' dress — the window's width
        // includes a sidebar the pane does not get. A host that knows better
        // (the centre's gutter is not the page) hands its word in.
        final compact = this.compact ?? LiveWindow.isCompact(constraints.maxWidth);
        return Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s8,
          children: [
            DsTooltip(
              // The button already speaks its own label; the tip is for the
              // pointer, not a second thing to hear.
              excludeFromSemantics: true,
              message: t.recorder.searchHint,
              child: DsButton.icon(
                variant: query.isEmpty ? DsButtonVariant.secondary : DsButtonVariant.primary,
                size: DsSize.sm,
                onPressed: () => unawaited(_editLibrarySearch(context, ref, scopeKey)),
                icon: const DsIcon(DsIcons.search, size: 16),
                semanticLabel: t.recorder.searchHint,
              ),
            ),
            if (showPlatformFilter)
              RecorderPlatformFilterButton(platforms: platforms, nameOf: nameOf, compact: compact),
            // The order reads straight from this menu: it was the filter's only
            // condition, so a panel in between only added a step.
            DsMenuAnchor(
              semanticLabel: t.recorder.filterLabel,
              align: DsAlign.end,
              items: _sortItems(context, ref),
              builder: (context, menu, _) => compact
                  ? DsTooltip(
                      // The button already speaks its own label; the tip is
                      // for the pointer, not a second thing to hear.
                      excludeFromSemantics: true,
                      message: t.recorder.filterLabel,
                      child: DsButton.icon(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: menu.toggle,
                        icon: const DsIcon(DsIcons.filter, size: 16),
                        semanticLabel: t.recorder.filterLabel,
                      ),
                    )
                  : DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      leading: const DsIcon(DsIcons.filter, size: 14),
                      onPressed: menu.toggle,
                      child: Text(t.recorder.filterLabel),
                    ),
            ),
            if (!compact)
              DsTooltip(
                // The button already speaks its own label; the tip is for
                // the pointer, not a second thing to hear.
                excludeFromSemantics: true,
                message: t.recorder.openFolder,
                child: DsButton.icon(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () => unawaited(openDownloadedPath(context, root)),
                  icon: const DsIcon(DsIcons.folderOpen, size: 16),
                  semanticLabel: t.recorder.openFolder,
                ),
              ),
            DsTooltip(
              // The button already speaks its own label; the tip is for the
              // pointer, not a second thing to hear.
              excludeFromSemantics: true,
              message: t.recorder.refresh,
              child: DsButton.icon(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: library.isLoading
                    ? null
                    : () {
                        // Walking the tree again is also the moment a take that could
                        // not be read last time gets asked again — a file that has
                        // since been joined or finished writing answers now.
                        ref.read(recordingCoversProvider.notifier).resetAttempts();
                        unawaited(ref.read(recordingLibraryProvider.notifier).refresh());
                      },
                icon: const DsIcon(DsIcons.refresh, size: 16),
                semanticLabel: t.recorder.refresh,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Opens the library's text search in the app's own dialog. Keeping the field
/// here leaves the header's verbs on one line; the list narrows in place.
Future<void> _editLibrarySearch(BuildContext context, WidgetRef ref, String scopeKey) async {
  final t = context.t;
  final search = ref.read(recorderLibrarySearchProvider(scopeKey).notifier);
  final field = TextEditingController(text: ref.read(recorderLibrarySearchProvider(scopeKey)));
  var query = field.text;
  await showAppDialog<void>(
    context: context,
    builder: (context) => AppDialog(
      title: Text(t.recorder.searchHint),
      // The TV branch is the settings dialogs' rule: a live TextField eats
      // the remote's arrow keys and may never raise a soft keyboard (the
      // TvInputField contract).
      description: Consumer(
        builder: (context, dialogRef, _) {
          final tv = dialogRef.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv;
          return tv
              ? TvInputField(
                  controller: field,
                  autofocus: true,
                  clearable: true,
                  placeholder: t.recorder.searchHint,
                  semanticLabel: t.recorder.searchHint,
                  onChanged: (next) => query = next,
                  onSubmitted: (next) {
                    query = next;
                    Navigator.of(context).pop();
                    search.search(query);
                  },
                )
              : DsTextField(
                  controller: field,
                  autofocus: true,
                  clearable: true,
                  placeholder: t.recorder.searchHint,
                  semanticLabel: t.recorder.searchHint,
                  onChanged: (next) => query = next,
                  onSubmitted: (next) {
                    query = next;
                    Navigator.of(context).pop();
                    search.search(query);
                  },
                );
        },
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
        DsButton(
          onPressed: () {
            Navigator.of(context).pop();
            search.search(query);
          },
          child: Text(t.common.confirm),
        ),
      ],
    ),
  );
  field.dispose();
}

/// The library's compact verbs, published separately so the shell can keep
/// two in the head and fold the rest into its own panel.
List<Widget> recorderLibraryToolbarActions(
  BuildContext context,
  WidgetRef ref, {
  required String scopeKey,
  required List<String> platforms,
  required String Function(String id) nameOf,
  bool showPlatformFilter = true,
}) {
  final t = context.t;
  final library = ref.watch(recordingLibraryProvider);
  final root = ref.watch(appPathsProvider).recordings.path;
  final filter = ref.watch(recorderLibraryFilterProvider);
  final query = ref.watch(recorderLibrarySearchProvider(scopeKey));
  final platform = ref.watch(recorderPlatformFilterProvider);
  final controller = ref.read(recorderLibraryFilterProvider.notifier);
  return [
    DsTooltip(
      // The label already speaks for both (it carries the current word when
      // there is one); the tip is for the pointer, not a second thing to
      // hear.
      excludeFromSemantics: true,
      message: t.recorder.searchHint,
      child: DsButton.icon(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: query.isEmpty ? t.recorder.searchHint : '${t.recorder.searchHint}, $query',
        icon: const DsIcon(DsIcons.search, size: 16),
        onPressed: () => unawaited(_editLibrarySearch(context, ref, scopeKey)),
      ),
    ),
    if (showPlatformFilter)
      DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.recorder.filterPlatformGroup,
        leading: const DsIcon(DsIcons.antenna, size: 16),
        child: Text(platform == kAllPlatforms ? t.recorder.filterAll : nameOf(platform)),
        onPressed: () => unawaited(
          showPlatformPickerPanel(
            context,
            platforms: [kAllPlatforms, ...platforms],
            current: platform,
            nameOf: (id) => id == kAllPlatforms ? t.recorder.filterAll : nameOf(id),
            iconOf: (id) =>
                id == kAllPlatforms ? null : localizedSiteIcon(ref.read(sitesProvider).getById(id), size: 32),
            onChanged: (id) => ref.read(recorderPlatformFilterProvider.notifier).selected = id,
          ),
        ),
      ),
    DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      semanticLabel: t.recorder.sortLabel,
      leading: const DsIcon(DsIcons.chevronsUpDown, size: 16),
      onPressed: () async {
        final picked = await showChoiceDialog<RecorderLibrarySort>(
          context: context,
          title: t.recorder.sortLabel,
          value: filter.sort,
          options: [
            for (final order in RecorderLibrarySort.values)
              DsSelectOption(value: order, label: recorderLibrarySortLabel(t, order)),
          ],
        );
        if (picked != null && context.mounted) controller.setSort(picked);
      },
      child: Text(recorderLibrarySortLabel(t, filter.sort)),
    ),
    DsTooltip(
      // The button already speaks its own label; the tip is for the
      // pointer, not a second thing to hear.
      excludeFromSemantics: true,
      message: t.recorder.openFolder,
      child: DsButton.icon(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.recorder.openFolder,
        icon: const DsIcon(DsIcons.folderOpen, size: 16),
        onPressed: () => unawaited(openDownloadedPath(context, root)),
      ),
    ),
    DsTooltip(
      // The button already speaks its own label; the tip is for the
      // pointer, not a second thing to hear.
      excludeFromSemantics: true,
      message: t.recorder.refresh,
      child: DsButton.icon(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.recorder.refresh,
        icon: const DsIcon(DsIcons.refreshCw, size: 16),
        onPressed: library.isLoading
            ? null
            : () {
                ref.read(recordingCoversProvider.notifier).resetAttempts();
                unawaited(ref.read(recordingLibraryProvider.notifier).refresh());
              },
      ),
    ),
  ];
}

/// The order's choices as menu items, the current one checked.
List<Widget> _sortItems(BuildContext context, WidgetRef ref) {
  final t = context.t;
  final filter = ref.watch(recorderLibraryFilterProvider);
  final controller = ref.read(recorderLibraryFilterProvider.notifier);
  return [
    for (final order in RecorderLibrarySort.values)
      DsMenuItem(
        label: Text(recorderLibrarySortLabel(t, order)),
        checked: filter.sort == order,
        onPressed: () => controller.setSort(order),
      ),
  ];
}

/// The order's own word, said the same way in the menu and in the list.
String recorderLibrarySortLabel(Translations t, RecorderLibrarySort order) => switch (order) {
  RecorderLibrarySort.newest => t.recorder.sortNewest,
  RecorderLibrarySort.oldest => t.recorder.sortOldest,
  RecorderLibrarySort.name => t.recorder.sortName,
  RecorderLibrarySort.size => t.recorder.sortSize,
  RecorderLibrarySort.duration => t.recorder.sortDuration,
};

/// Airy collapsible day divider: date label + subtle count/size pill + hairline.
final class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.title, required this.summary, required this.collapsed, required this.onToggle});

  final String title;
  final String summary;
  final bool collapsed;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    return DsPressable(
      onPressed: onToggle,
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              DsIcon(
                collapsed ? DsIcons.chevronRight : DsIcons.chevronDown,
                size: 15,
                color: hovered ? colors.text : colors.textMuted,
              ),
              // Both bounded: at a large text scale an unbounded title and
              // summary pill would push the trailing line out of the row
              // entirely (the pill's words compress first).
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.bodyStrong.copyWith(color: colors.text),
                ),
              ),
              Flexible(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.control,
                    borderRadius: BorderRadius.circular(DsRadii.pill),
                    border: Border.all(color: colors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: 2),
                    child: Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                  ),
                ),
              ),
              Expanded(child: DsLine(color: colors.border)),
            ],
          ),
        );
      },
    );
  }
}

/// Modern video-gallery card for desktop & tablet recording libraries:
/// edge-to-edge 16:9 thumbnail with hover play overlay, top-left selection
/// checkbox, top-right format/resolution badge, bottom-right duration pill,
/// and a clean 2-line title + metadata footer below.
final class _TakeGridCard extends StatefulWidget {
  const _TakeGridCard({
    required this.take,
    required this.selected,
    required this.selectionMode,
    required this.onSelect,
    required this.onPlay,
    required this.onOpenRoom,
    required this.onDelete,
    required this.openRoomLabel,
    required this.platformName,
  });

  final RecordingTake take;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onSelect;
  final VoidCallback onPlay;
  final VoidCallback? onOpenRoom;
  final VoidCallback onDelete;
  final String openRoomLabel;
  final String Function(String platformId) platformName;

  @override
  State<_TakeGridCard> createState() => _TakeGridCardState();
}

final class _TakeGridCardState extends State<_TakeGridCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final take = widget.take;
    final task = take.task;
    final name = take.roomTitle;
    final anchor = (task?.anchorName ?? '').trim();
    final avatarUrl = (task?.anchorAvatarUrl ?? '').trim();
    final avatarLabel = anchor.isNotEmpty ? anchor : _initialsOfTitle(name);
    final ownsTask = task != null && (take.filePath == null || taskOwnsFile(task, take.filePath!));
    final formatBadge = [
      if (ownsTask && task.videoHeight > 0) '${task.videoHeight}P',
      if (take.filePath case final file?) p.extension(file).replaceFirst('.', '').toUpperCase(),
    ].where((part) => part.isNotEmpty).join(' · ');
    final meta = [
      if (anchor.isNotEmpty) anchor,
      widget.platformName(take.platformId),
      if (take.bytes > 0) formatRecordingBytes(take.bytes),
      formatRecordingMoment(take.takenAt),
    ].where((part) => part.isNotEmpty).join(' · ');

    return MouseRegion(
      onEnter: (_) {
        if (mounted) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (mounted) setState(() => _hovered = false);
      },
      child: DsCard(
        // Selection mode keeps every row tappable: a tap toggles
        // the pick (the onPlay closure reads the mode), playable or not —
        // a dead tap on an unplayable row would read as an ignored press.
        onPressed: take.playable || widget.selectionMode ? widget.onPlay : null,
        style: DsCardStyle(
          padding: EdgeInsets.zero,
          borderRadius: BorderRadius.circular(theme.radii.card),
          shadows: widget.selected
              ? [DsShadow.innerRing(colors.accent, width: 2)]
              : [DsShadow.innerRing(_hovered ? colors.borderControl : colors.border)],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(theme.radii.card),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RecorderTakeCover(
                      take: take,
                      topRightBadge: formatBadge,
                      showPlayOverlay: _hovered && take.playable && !widget.selectionMode,
                    ),
                    if (_hovered || widget.selected || widget.selectionMode)
                      PositionedDirectional(
                        top: DsSpace.s6,
                        start: DsSpace.s6,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors.surface.withValues(alpha: 0.90),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: DsCheckbox(
                              value: widget.selected,
                              semanticLabel: name,
                              onChanged: (_) => widget.onSelect(),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s6, DsSpace.s8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s6,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.labelStrong.copyWith(color: colors.text, height: 1.3),
                    ),
                    Row(
                      spacing: DsSpace.s6,
                      children: [
                        DsAvatar(
                          initials: avatarInitials(avatarLabel),
                          image: avatarUrl.isEmpty ? null : cachedImage(avatarUrl, policy: ImageCachePolicies.avatar),
                          size: DsSize.xs,
                          semanticLabel: avatarLabel,
                        ),
                        Expanded(
                          child: Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(color: colors.textMuted),
                          ),
                        ),
                        _TakeRowMenu(
                          take: take,
                          onPlay: take.playable || widget.selectionMode ? widget.onPlay : null,
                          onOpenRoom: widget.onOpenRoom,
                          onDelete: widget.onDelete,
                          openRoomLabel: widget.openRoomLabel,
                          // Touch devices have no hover: the menu is the only
                          // way onto this card to begin a multi-select.
                          onSelect: widget.onSelect,
                        ),
                      ],
                    ),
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

/// One desktop File Manager row: checkbox, 16:9 thumbnail, title + anchor,
/// platform, format/resolution, tabular duration/size/date, and hover actions.
final class _FileManagerRow extends ConsumerStatefulWidget {
  const _FileManagerRow({
    required this.take,
    required this.selected,
    required this.selectionMode,
    required this.showPlatform,
    required this.showFormat,
    required this.onSelect,
    required this.onPlay,
    required this.onOpenFolder,
    required this.onOpenRoom,
    required this.onDelete,
    required this.openRoomLabel,
    required this.platformName,
    super.key,
  });

  final RecordingTake take;
  final bool selected;
  final bool selectionMode;
  final bool showPlatform;
  final bool showFormat;
  final VoidCallback onSelect;
  final VoidCallback onPlay;
  final VoidCallback onOpenFolder;
  final VoidCallback? onOpenRoom;
  final VoidCallback onDelete;
  final String openRoomLabel;
  final String Function(String platformId) platformName;

  @override
  ConsumerState<_FileManagerRow> createState() => _FileManagerRowState();
}

final class _FileManagerRowState extends ConsumerState<_FileManagerRow> {
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final take = widget.take;
    final task = take.task;
    final name = take.roomTitle;
    final anchor = (task?.anchorName ?? '').trim();
    final ownsTask = task != null && (take.filePath == null || taskOwnsFile(task, take.filePath!));
    final ext = take.filePath == null ? '' : p.extension(take.filePath!).replaceFirst('.', '').toUpperCase();
    final formatParts = <String>[if (ownsTask && task.videoHeight > 0) '${task.videoHeight}P', if (ext.isNotEmpty) ext];
    final formatLabel = formatParts.isEmpty ? '—' : formatParts.join(' · ');
    final site = ref.watch(sitesProvider).getById(take.platformId);
    final siteIcon = localizedSiteIcon(site, size: 14);
    final subtitleParts = <String>[
      if (anchor.isNotEmpty && anchor != name) anchor,
      if (take.name.isNotEmpty && take.name != name) take.name,
    ];
    final subtitle = subtitleParts.join(' · ');

    return DsPressable(
      semanticLabel: name,
      // Selection mode keeps every row tappable (see the grid card's
      // word): the closure toggles the pick instead.
      onPressed: take.playable || widget.selected || widget.selectionMode ? widget.onPlay : null,
      builder: (context, states, _) {
        // The row answers to the keyboard as well as the mouse: a focused
        // row lights like a hovered one (every other row in the pane's
        // word), and the hover-revealed actions appear with it. The
        // pressable's own states carry the mouse too, so no MouseRegion of
        // our own is needed.
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          // minHeight, not a fixed height: the two text lines grow with the
          // user's font scale and the row must grow with them.
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
          color: widget.selected
              ? colors.accent.withValues(alpha: 0.10)
              : lit
              ? colors.hover
              : null,
          child: Row(
            spacing: DsSpace.s12,
            children: [
              SizedBox(
                width: 22,
                child: DsCheckbox(value: widget.selected, semanticLabel: name, onChanged: (_) => widget.onSelect()),
              ),
              Expanded(
                child: Row(
                  spacing: DsSpace.s12,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: RecorderTakeCover(
                        take: take,
                        width: 64,
                        height: 36,
                        showPlayOverlay: lit && take.playable,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.small.copyWith(color: colors.text, fontWeight: FontWeight.w500),
                          ),
                          if (subtitle.isNotEmpty)
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.textMuted),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.showPlatform)
                SizedBox(
                  width: 92,
                  child: Row(
                    spacing: DsSpace.s6,
                    children: [
                      ?siteIcon,
                      Expanded(
                        child: Text(
                          widget.platformName(take.platformId),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: colors.textMuted),
                        ),
                      ),
                    ],
                  ),
                ),
              if (widget.showFormat)
                SizedBox(
                  width: 96,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: colors.control, borderRadius: BorderRadius.circular(5)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Text(
                          formatLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
                        ),
                      ),
                    ),
                  ),
                ),
              SizedBox(
                width: 74,
                child: Text(
                  take.duration == null ? '—' : formatRecordingDuration(take.duration!),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
                ),
              ),
              SizedBox(
                width: 82,
                child: Text(
                  take.bytes > 0 ? formatRecordingBytes(take.bytes) : '—',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.text)),
                ),
              ),
              SizedBox(
                width: 112,
                child: Text(
                  formatRecordingMoment(take.takenAt),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  // Said instead of the default clip: a large text scale
                  // would silently cut the minute digits off an unmarked
                  // date, reading "12-05 14:" as a full stamp.
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
                ),
              ),
              SizedBox(
                width: 96,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 2,
                  children: [
                    if (lit && take.playable)
                      DsTooltip(
                        // The button already speaks its own label; the tip
                        // is for the pointer, not a second thing to hear.
                        excludeFromSemantics: true,
                        message: t.recorder.playRecording,
                        child: DsButton.icon(
                          variant: DsButtonVariant.ghost,
                          size: DsSize.xs,
                          semanticLabel: t.recorder.playRecording,
                          onPressed: widget.onPlay,
                          icon: const DsIcon(DsIcons.play, size: 14),
                        ),
                      ),
                    if (lit)
                      DsTooltip(
                        // The button already speaks its own label; the tip
                        // is for the pointer, not a second thing to hear.
                        excludeFromSemantics: true,
                        message: t.recorder.openFolder,
                        child: DsButton.icon(
                          variant: DsButtonVariant.ghost,
                          size: DsSize.xs,
                          semanticLabel: t.recorder.openFolder,
                          onPressed: widget.onOpenFolder,
                          icon: const DsIcon(DsIcons.folderOpen, size: 14),
                        ),
                      ),
                    _TakeRowMenu(
                      take: take,
                      onPlay: take.playable || widget.selected ? widget.onPlay : null,
                      onOpenRoom: widget.onOpenRoom,
                      onDelete: widget.onDelete,
                      openRoomLabel: widget.openRoomLabel,
                      onSelect: widget.onSelect,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Compact file-manager row for narrow/phone viewports inside a bordered surface.
final class _TakeRow extends StatelessWidget {
  const _TakeRow({
    required this.take,
    required this.selected,
    required this.onSelect,
    required this.onPlay,
    required this.onOpenRoom,
    required this.onDelete,
    required this.openRoomLabel,
    required this.platformName,
    super.key,
  });

  final RecordingTake take;
  final Set<String> selected;
  final ValueChanged<RecordingTake> onSelect;
  final VoidCallback onPlay;
  final VoidCallback? onOpenRoom;
  final VoidCallback onDelete;
  final String openRoomLabel;
  final String Function(String platformId) platformName;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final key = take.filePath ?? take.folder;
    final isSelected = selected.contains(key);
    final name = take.roomTitle;
    final task = take.task;
    final anchor = (task?.anchorName ?? '').trim();
    final meta = [
      platformName(take.platformId),
      if (anchor.isNotEmpty) anchor,
      if (take.bytes > 0) formatRecordingBytes(take.bytes),
      formatRecordingMoment(take.takenAt),
    ].where((part) => part.isNotEmpty).join(' · ');
    final ext = take.filePath == null ? '' : p.extension(take.filePath!).replaceFirst('.', '').toUpperCase();

    return DsPressable(
      semanticLabel: name,
      // Selection mode keeps every row tappable: the tap toggles the pick
      // (the onPlay closure reads the mode), playable or not — a dead tap
      // on an unplayable row would read as an ignored press.
      onPressed: take.playable || selected.isNotEmpty ? onPlay : null,
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
          color: isSelected
              ? colors.accent.withValues(alpha: 0.10)
              : hovered
              ? colors.hover
              : null,
          child: Row(
            spacing: DsSpace.s12,
            children: [
              if (selected.isNotEmpty)
                DsCheckbox(value: isSelected, semanticLabel: name, onChanged: (_) => onSelect(take)),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: RecorderTakeCover(take: take, width: 88, height: 50, topRightBadge: ext),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 3,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.small.copyWith(color: colors.text, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
                    ),
                  ],
                ),
              ),
              _TakeRowMenu(
                take: take,
                onPlay: take.playable || selected.isNotEmpty ? onPlay : null,
                onOpenRoom: onOpenRoom,
                onDelete: onDelete,
                openRoomLabel: openRoomLabel,
                onSelect: () => onSelect(take),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Shared overflow menu for both gallery cards and compact rows.
final class _TakeRowMenu extends StatelessWidget {
  const _TakeRowMenu({
    required this.take,
    required this.onPlay,
    required this.onOpenRoom,
    required this.onDelete,
    required this.openRoomLabel,
    this.onSelect,
  });

  final RecordingTake take;
  final VoidCallback? onPlay;
  final VoidCallback? onOpenRoom;
  final VoidCallback onDelete;
  final String openRoomLabel;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    return DsMenuAnchor(
      semanticLabel: t.common.more,
      align: DsAlign.end,
      builder: (context, controller, _) => DsTooltip(
        // The pressable already speaks its own label; the tip is for the
        // pointer, not a second thing to hear.
        excludeFromSemantics: true,
        message: t.common.more,
        child: DsPressable(
          semanticLabel: t.common.more,
          onPressed: controller.toggle,
          builder: (context, states, _) {
            final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
            return Padding(
              padding: const EdgeInsets.all(DsSpace.s4),
              child: DsIcon(
                DsIcons.ellipsisVertical,
                size: theme.sizes.iconSm,
                color: lit ? colors.text : colors.textSubtle,
              ),
            );
          },
        ),
      ),
      items: [
        if (onPlay != null)
          DsMenuItem(leading: const DsIcon(DsIcons.play), label: Text(t.recorder.playRecording), onPressed: onPlay),
        if (onSelect != null)
          DsMenuItem(leading: const DsIcon(DsIcons.check), label: Text(t.recorder.selectRow), onPressed: onSelect),
        if (onOpenRoom != null)
          DsMenuItem(leading: const DsIcon(DsIcons.externalLink), label: Text(openRoomLabel), onPressed: onOpenRoom),
        DsMenuItem(
          leading: const DsIcon(DsIcons.folderOpen),
          label: Text(t.recorder.openFolder),
          onPressed: () => unawaited(openDownloadedPath(context, take.folder)),
        ),
        const DsMenuDivider(),
        DsMenuItem(
          leading: const DsIcon(DsIcons.trash2),
          label: Text(t.recorder.delete),
          destructive: true,
          onPressed: onDelete,
        ),
      ],
    );
  }
}

/// The first letter a title can give an avatar.
///
/// A room title may open on a bracket or a mark (「【重播】…」), which
/// [avatarInitials] would draw as the disc's letter; the first letter or digit
/// is the one the avatar should show.
String _initialsOfTitle(String title) => title.replaceFirst(RegExp(r'^[^\p{L}\p{N}]+', unicode: true), '');
