import 'dart:async' show unawaited;
import 'dart:io' show File;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:pure_live/app/app.dart' show browseLayoutProvider;
import 'package:pure_live/features/media_preview/media_preview_item.dart';
import 'package:pure_live/features/media_preview/media_preview_page.dart' show openMediaPreview;
import 'package:pure_live/features/settings/pages/wallpaper_download_manager.dart' show openDownloadedPath;
import 'package:pure_live/features/settings/room/cards/room_card_settings.dart' show kRoomCardCoverRatio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/modules/vod/library/vod_local.dart';
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show kVodCardInfoExtent, kVodCardListDesignHeight, vodDateText;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/shared.dart'
    show
        CardGrid,
        InlineFilterBar,
        LayoutToggle,
        MusicHeroBanner,
        MusicShelf,
        NavigationItem,
        RoomCoverChip,
        SkeletonRows,
        inlineFilterKeeps,
        inlineFilterProvider,
        layoutHeadVerb;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;

/// The order the library's rows stand in.
enum _VodLocalSort {
  /// Newest file first — the shelf's own default, a library that answers
  /// "what landed here lately".
  recent,

  /// By name, A→Z, folders beside each other.
  name,

  /// Heaviest first — the take that eats the disk.
  size,
}

/// 本地视频: the folders the viewer added, the video files they hold, and
/// the way to add or drop a folder, play or manage what the scan found.
///
/// The page is the video station's own local-media surface — the same shape
/// the music station's local view wears (banner, folder shelf, wall), over
/// the file facts a library can show without opening anything, played back
/// through the media preview page the recording centre and the download
/// managers hand their files to.
final class VodLocalPage extends ConsumerStatefulWidget {
  /// The video station's local library.
  const VodLocalPage({super.key});

  @override
  ConsumerState<VodLocalPage> createState() => _VodLocalPageState();
}

final class _VodLocalPageState extends ConsumerState<VodLocalPage> {
  /// The folder the wall reads alone; null reads every root the scan covers.
  String? _root;

  /// The order the wall's rows stand in.
  _VodLocalSort _sort = _VodLocalSort.recent;

  /// Whether a tap picks rows up instead of opening one.
  bool _selecting = false;
  final Set<VodLocalVideo> _selected = <VodLocalVideo>{};

  /// Whether a tap picks the span up to it instead of toggling one row.
  bool _rangeMode = false;

  /// The row a span is measured from.
  int? _anchor;

  void _setSelecting({required bool selecting}) {
    setState(() {
      _selecting = selecting;
      if (!selecting) {
        _rangeMode = false;
        _anchor = null;
        _selected.clear();
      }
    });
  }

  void _toggleSelected(VodLocalVideo video, int index) {
    setState(() {
      if (!_selected.remove(video)) _selected.add(video);
      _anchor = index;
    });
  }

  /// The span tap: it replaces the selection with the span from the anchor to
  /// the tapped row; the first tap picks one and a tap on the anchor clears —
  /// and only those two move the anchor. A rescan or a dropped folder can
  /// shrink the list under a held selection, so the span never reads past the
  /// rows still on screen.
  void _selectRange(List<VodLocalVideo> videos, int index) {
    setState(() {
      final anchor = _anchor;
      if (anchor == null || anchor >= videos.length || _selected.isEmpty) {
        _selected
          ..clear()
          ..add(videos[index]);
        _anchor = index;
      } else if (anchor == index) {
        _selected.clear();
      } else {
        final start = anchor < index ? anchor : index;
        final end = (anchor < index ? index : anchor).clamp(0, videos.length - 1);
        _selected
          ..clear()
          ..addAll(videos.sublist(start, end + 1));
      }
    });
  }

  /// The selected rows, in the list's own order — the set can hold videos a
  /// rescan or a dropped folder already took away, so every gate and count
  /// below reads this, never the set's raw length.
  List<VodLocalVideo> _picked(List<VodLocalVideo> videos) => [
    for (final video in videos)
      if (_selected.contains(video)) video,
  ];

  void _toggleSelectAll(List<VodLocalVideo> videos) {
    setState(() {
      if (videos.isNotEmpty && _picked(videos).length == videos.length) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(videos);
      }
    });
  }

  /// Whether [folder] sits inside [root] (or is the root itself) — one root's
  /// slice of the library. Both sides canonicalized, so a trailing separator
  /// or a different spelling of the same path cannot split the shelf.
  static bool _within(String root, String folder) {
    if (root.isEmpty || folder.isEmpty) return false;
    final from = p.canonicalize(folder);
    final to = p.canonicalize(root);
    return from == to || p.isWithin(to, from);
  }

  Future<void> _addFolder() async {
    final t = context.t;
    try {
      final selected = (await FilePicker.pickDirectory(dialogTitle: t.vod.localAddFolder))?.toFilePath();
      if (selected == null || selected.trim().isEmpty || !mounted) return;
      await ref.read(vodLocalProvider.notifier).addRoot(selected);
    } on Object catch (failure) {
      if (mounted) {
        showDsToast(context: context, title: t.vod.localFailed, status: DsStatus.danger, description: '$failure');
      }
    }
  }

  /// Plays [videos] through the media preview page, opening on [index]. The
  /// list groups by the root the wall is reading — the run reads as the tree
  /// that filed the files, the way a recording's run names its room.
  Future<void> _play(BuildContext context, List<VodLocalVideo> videos, int index) async {
    if (videos.isEmpty) return;
    final t = context.t;
    final root = _root;
    await openMediaPreview(
      context,
      title: t.vod.local,
      initialIndex: index.clamp(0, videos.length - 1),
      items: [
        for (final video in videos)
          MediaPreviewItem(
            id: video.path,
            title: video.name,
            subtitle: '${video.extension} · ${vodLocalSizeText(video.sizeBytes)}',
            path: video.path,
            groupPath: root ?? video.folder,
            groupLabel: root == null ? p.basename(video.folder) : p.basename(root),
            // A local video never had a chat beside it: the preview offers no
            // danmaku door rather than scanning the folder for sidecars.
            danmakuEnabled: false,
          ),
      ],
    );
  }

  /// Deletes [videos]' files after the destructive ask; the rescan follows
  /// the last removal, so the wall drops exactly what the disk dropped.
  Future<void> _delete(BuildContext context, List<VodLocalVideo> videos) async {
    if (videos.isEmpty) return;
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.vod.localDeleteConfirmTitle(count: videos.length),
      description: t.vod.localDeleteConfirmDesc,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    var done = 0;
    for (final video in videos) {
      try {
        await File(video.path).delete();
        done++;
      } on Object {
        // One locked or vanished file does not stop the batch; the count
        // says what actually left.
      }
    }
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: done == videos.length ? t.vod.localDeleteDone(count: done) : t.vod.localDeleteFailed,
      status: done == videos.length ? DsStatus.success : DsStatus.danger,
    );
    if (done > 0) {
      setState(() => _selected.removeAll(videos));
      await ref.read(vodLocalProvider.notifier).rescan();
    }
  }

  Future<void> _dropRoot(String root) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.vod.localRemoveFolder,
      description: t.vod.localRemoveFolderDesc,
      confirmLabel: t.vod.localRemoveFolder,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    if (_root != null && _within(root, _root!)) setState(() => _root = null);
    await ref.read(vodLocalProvider.notifier).removeRoot(root);
  }

  void _copyPath(VodLocalVideo video) {
    final t = context.t;
    unawaited(Clipboard.setData(ClipboardData(text: video.path)));
    if (!mounted) return;
    showDsToast(context: context, title: t.common.copied, status: DsStatus.success);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final inset = PageLayoutScope.insetOf(context);
    final state = ref.watch(vodLocalProvider);
    final controller = ref.read(vodLocalProvider.notifier);
    final filter = ref.watch(inlineFilterProvider(NavigationItem.vodLocal));
    final layout = ref.watch(browseLayoutProvider);

    // The scan's roots as the shelf reads them: the download folder first,
    // then what the viewer added, each named once.
    final downloadKey = state.downloadRoot.trim().isEmpty ? null : p.canonicalize(state.downloadRoot);
    final added = [
      for (final root in state.roots)
        if (root.trim().isNotEmpty && p.canonicalize(root) != downloadKey) root,
    ];
    final shelfRoots = <String>[?downloadKey, ...added];

    // The root's own slice: a picked root reads only its files; the shelf's
    // counts answer the same test, so a card's number is what the tap shows.
    final scoped = [
      for (final video in state.videos)
        if (_root == null || _within(_root!, video.folder)) video,
    ];
    final shown = [
      for (final video in scoped)
        if (inlineFilterKeeps(filter, [video.name, video.folder, video.extension])) video,
    ];
    final sorted = switch (_sort) {
      _VodLocalSort.recent => [...shown]..sort((a, b) => b.modified.compareTo(a.modified)),
      _VodLocalSort.name => [...shown]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
      _VodLocalSort.size => [...shown]..sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes)),
    };
    // The cards' playback range starts at their wall position, and the grid's
    // builders hand items, not indexes — a per-row `indexOf` would scan the
    // whole library for every tile, so the positions are read off once,
    // first occurrence kept the way `indexOf` answers.
    final positions = <VodLocalVideo, int>{};
    for (var index = 0; index < sorted.length; index++) {
      positions.putIfAbsent(sorted[index], () => index);
    }
    final totalBytes = sorted.fold<int>(0, (sum, video) => sum + video.sizeBytes);
    final libraryBytes = state.videos.fold<int>(0, (sum, video) => sum + video.sizeBytes);
    final rootCounts = {
      for (final root in shelfRoots) root: state.videos.where((video) => _within(root, video.folder)).length,
    };

    // The page's verbs, one list with two renderings: in the banner on a
    // wide window, in the shell's head on a narrow one (the music station's
    // local view's own rule).
    final sortLabel = switch (_sort) {
      _VodLocalSort.recent => t.vod.localSortRecent,
      _VodLocalSort.name => t.vod.localSortName,
      _VodLocalSort.size => t.vod.localSortSize,
    };
    String sortWord(_VodLocalSort sort) => switch (sort) {
      _VodLocalSort.recent => t.vod.localSortRecent,
      _VodLocalSort.name => t.vod.localSortName,
      _VodLocalSort.size => t.vod.localSortSize,
    };
    final sortMenu = DsMenuAnchor(
      semanticLabel: t.vod.localSort,
      align: DsAlign.end,
      builder: (context, anchor, _) => DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.vod.localSort,
        leading: const DsIcon(DsIcons.arrowUpDown, size: 16),
        onPressed: anchor.toggle,
        child: Text(sortLabel),
      ),
      items: [
        for (final sort in _VodLocalSort.values)
          DsMenuItem(
            label: Text(sortWord(sort)),
            checked: _sort == sort,
            onPressed: () => setState(() => _sort = sort),
          ),
      ],
    );
    final selectAction = DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      leading: DsIcon(_selecting ? DsIcons.x : DsIcons.listChecks, size: 16),
      onPressed: sorted.isEmpty && !_selecting ? null : () => _setSelecting(selecting: !_selecting),
      child: Text(_selecting ? t.vod.localSelectCancel : t.vod.localSelect),
    );
    final rescanAction = DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      leading: const DsIcon(DsIcons.refreshCw, size: 16),
      onPressed: state.loading ? null : () => unawaited(controller.rescan()),
      child: Text(t.vod.localRescan),
    );
    final addAction = DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      leading: const DsIcon(DsIcons.folderPlus, size: 16),
      onPressed: () => unawaited(_addFolder()),
      child: Text(t.vod.localAddFolder),
    );
    final verbs = <Widget>[selectAction, sortMenu, rescanAction, addAction];
    final narrow = PageLayoutScope.isNarrow(context);
    final largeText = AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
    final headActions = narrow || largeText;

    // The picked rows' verbs, in the wall's order — the set keeps videos a
    // rescan already took away.
    final picked = _picked(sorted);

    // The empty answers split three ways: a scan that failed, a library with
    // nothing in it yet, and a word that filtered everything away. A picked
    // root that holds no files reads as the second — the folder is real, the
    // files are not there.
    Widget emptyPane(String title, String description, {List<Widget> actions = const []}) => Center(
      child: DsEmptyState(
        icon: const DsIcon(DsIcons.folderVideo),
        title: Text(title),
        description: Text(description),
        actions: actions,
      ),
    );
    final body = (state.loading && state.videos.isEmpty)
        ? const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonRows(rows: 6))
        : state.error != null && state.videos.isEmpty
        ? emptyPane(
            t.vod.localFailed,
            state.error!,
            actions: [
              DsButton(
                variant: DsButtonVariant.secondary,
                onPressed: () => unawaited(controller.rescan()),
                child: Text(t.common.retry),
              ),
            ],
          )
        : state.videos.isEmpty || scoped.isEmpty
        ? emptyPane(
            t.vod.localEmptyTitle,
            t.vod.localEmptyDescription,
            actions: [
              DsButton(
                variant: DsButtonVariant.primary,
                leading: const DsIcon(DsIcons.folderPlus, size: 16),
                onPressed: () => unawaited(_addFolder()),
                child: Text(t.vod.localAddFolder),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (filter != null)
                InlineFilterBar(
                  word: filter,
                  onClear: () => ref.read(inlineFilterProvider(NavigationItem.vodLocal).notifier).clear(),
                ),
              Expanded(
                child: sorted.isEmpty
                    ? Center(
                        child: DsEmptyState(
                          icon: const DsIcon(DsIcons.searchX),
                          title: Text(t.common.empty),
                          description: Text(t.vod.noResultsDescription),
                        ),
                      )
                    : CardGrid<VodLocalVideo>(
                        key: PageStorageKey('vod-local-$_root-${filter ?? ''}'),
                        items: sorted,
                        layout: layout,
                        aspectRatio: kRoomCardCoverRatio,
                        infoExtent: kVodCardInfoExtent,
                        listMainAxisExtent: kVodCardListDesignHeight,
                        itemBuilder: (context, video) {
                          final index = positions[video] ?? 0;
                          return _VodLocalCard(
                            video: video,
                            showFolder: _root == null,
                            selecting: _selecting,
                            selected: _selected.contains(video),
                            onOpen: () => unawaited(_play(context, sorted, index)),
                            onSelect: _rangeMode
                                ? () => _selectRange(sorted, index)
                                : () => _toggleSelected(video, index),
                          );
                        },
                        listItemBuilder: (context, video) {
                          final index = positions[video] ?? 0;
                          return _VodLocalRow(
                            video: video,
                            showFolder: _root == null,
                            selecting: _selecting,
                            selected: _selected.contains(video),
                            onOpen: () => unawaited(_play(context, sorted, index)),
                            onSelect: _rangeMode
                                ? () => _selectRange(sorted, index)
                                : () => _toggleSelected(video, index),
                            onPlay: () => unawaited(_play(context, sorted, index)),
                            onReveal: () => unawaited(openDownloadedPath(context, video.folder)),
                            onCopy: () => _copyPath(video),
                            onDelete: () => unawaited(_delete(context, [video])),
                          );
                        },
                      ),
              ),
            ],
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (headActions)
          PageHeadActionsScope(
            owner: NavigationItem.vodLocal,
            actions: [...verbs, if (state.videos.isNotEmpty) layoutHeadVerb(context, ref)],
            child: const SizedBox.shrink(),
          ),
        // The banner is the page's front door: its name, the library's facts,
        // and the folder verbs as the opening move. A narrow window hands the
        // verbs to the shell's head and keeps the banner's words alone.
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
          child: MusicHeroBanner(
            title: t.vod.local,
            description: state.videos.isEmpty
                ? t.vod.localHint
                : '${t.vod.localFiles(count: sorted.length, size: vodLocalSizeText(totalBytes))} · ${t.vod.localFolders(count: shelfRoots.length)}',
            child: headActions
                ? null
                : Wrap(spacing: DsSpace.s8, runSpacing: DsSpace.s8, children: [...verbs, const LayoutToggle()]),
          ),
        ),
        // The selection's verbs wrap, as the music station's do: the window's
        // floor is 300 px and the row's controls never fit it.
        if (_selecting)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DsSegmentedControl<bool>(
                  value: _rangeMode,
                  onChanged: (value) => setState(() => _rangeMode = value),
                  segments: [
                    DsSegment(value: false, label: Text(t.vod.localSelectSingle)),
                    DsSegment(value: true, label: Text(t.vod.localSelectRange)),
                  ],
                ),
                Text(
                  t.vod.localSelectCount(count: picked.length),
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () => _toggleSelectAll(sorted),
                  child: Text(
                    picked.length == sorted.length && sorted.isNotEmpty ? t.vod.localSelectClear : t.vod.localSelectAll,
                  ),
                ),
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.play, size: 16),
                  onPressed: picked.isEmpty ? null : () => unawaited(_play(context, picked, 0)),
                  child: Text(t.vod.localPlaySelected),
                ),
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.trash, size: 16),
                  onPressed: picked.isEmpty ? null : () => unawaited(_delete(context, picked)),
                  child: Text(t.common.deleteSelected(count: picked.length)),
                ),
              ],
            ),
          ),
        // The folder shelf: the download folder and the roots the viewer
        // added, each with its own count; a tap reads that root alone, a tap
        // on the shelf's head returns to every folder at once.
        if (shelfRoots.isNotEmpty && state.videos.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s12),
            child: MusicShelf(
              height: math.max(68, AdaptiveLayoutScope.textScalerOf(context).scale(68)),
              itemWidth: 176,
              itemCount: shelfRoots.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _VodRootCard(
                    all: true,
                    label: t.vod.localAllFolders,
                    detail: t.vod.localFiles(count: state.videos.length, size: vodLocalSizeText(libraryBytes)),
                    count: state.videos.length,
                    selected: _root == null,
                    onTap: () => setState(() => _root = null),
                  );
                }
                final root = shelfRoots[index - 1];
                final isDownloadRoot = downloadKey != null && p.canonicalize(root) == downloadKey;
                return _VodRootCard(
                  label: isDownloadRoot ? t.vod.localDownloadDirectory : p.basename(root),
                  detail: rootCounts[root] == 0 ? root : '${rootCounts[root]}',
                  count: rootCounts[root] ?? 0,
                  selected: _root != null && _within(root, _root!),
                  onTap: () => setState(() => _root = root),
                  removeLabel: isDownloadRoot ? null : t.vod.localRemoveFolder,
                  onRemove: isDownloadRoot ? null : () => unawaited(_dropRoot(root)),
                );
              },
            ),
          ),
        Expanded(child: body),
      ],
    );
  }
}

/// One folder card on the shelf: the root's name, its file count and — on an
/// added root — the drop verb. The head card reads every folder at once.
final class _VodRootCard extends StatelessWidget {
  const _VodRootCard({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.all = false,
    this.detail,
    this.removeLabel,
    this.onRemove,
  });

  /// Whether this is the shelf's head card (every folder at once).
  final bool all;

  /// The card's line: the root's own name, or the shelf's head word.
  final String label;

  /// The second line: an added root's path (or its count), so two folders
  /// with the same name stay tellable. Null keeps the count.
  final String? detail;

  /// The videos the root holds.
  final int count;

  /// Whether the wall below reads this root alone.
  final bool selected;

  /// Reads this root's slice of the library.
  final VoidCallback onTap;

  /// The drop verb's name, when this root can be dropped.
  final String? removeLabel;

  /// Drops an added root; null on the head card and the download folder,
  /// which are not choices.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    // A public final field does not promote; the local does, so the drop
    // verb's nullability reads once here.
    final dropLabel = removeLabel;
    return DsPressable(
      semanticLabel: '$label ($count)',
      onPressed: onTap,
      builder: (context, states, child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
        decoration: DsBoxDecoration(
          color: selected ? colors.accentTint : colors.surface,
          borderRadius: BorderRadius.circular(theme.radii.card),
          shadows: [
            DsShadow.innerRing(selected ? colors.accent : colors.border),
            if (states.contains(WidgetState.hovered) && !selected) DsShadow.innerRing(colors.accent),
          ],
        ),
        child: child,
      ),
      child: Row(
        spacing: DsSpace.s12,
        children: [
          Builder(
            builder: (context) {
              // The tile keeps its square at the design size and grows with
              // the viewer's text, the way the walls' covers and shelves do.
              final scaler = AdaptiveLayoutScope.textScalerOf(context);
              return Container(
                width: math.max(36, scaler.scale(36)),
                height: math.max(36, scaler.scale(36)),
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: BorderRadius.circular(theme.radii.control(8)),
                ),
                child: Center(
                  child: DsIcon(
                    all ? DsIcons.libraryBig : DsIcons.folderVideo,
                    size: math.max(17, scaler.scale(17)),
                    color: colors.accentText,
                  ),
                ),
              );
            },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 1,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.label.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                ),
                Text(
                  detail ?? '$count',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          if (onRemove != null && dropLabel != null)
            DsTooltip(
              excludeFromSemantics: true,
              message: dropLabel,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.xs,
                semanticLabel: dropLabel,
                onPressed: onRemove,
                icon: const DsIcon(DsIcons.x, size: 14),
              ),
            ),
        ],
      ),
    );
  }
}

/// One local video's grid card: the container tile over the file's facts.
final class _VodLocalCard extends StatelessWidget {
  const _VodLocalCard({
    required this.video,
    required this.showFolder,
    required this.selecting,
    required this.selected,
    required this.onOpen,
    required this.onSelect,
  });

  final VodLocalVideo video;

  /// Whether the meta line names the folder (the all-folders wall).
  final bool showFolder;

  final bool selecting;
  final bool selected;
  final VoidCallback onOpen;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final meta = [
      video.extension,
      vodLocalSizeText(video.sizeBytes),
      vodDateText(video.modified),
      if (showFolder) p.basename(video.folder),
    ].join(' · ');
    return DsPressable(
      semanticLabel: '${video.name} ($meta)',
      onPressed: selecting ? onSelect : onOpen,
      builder: (context, states, child) => Container(
        padding: const EdgeInsets.all(DsSpace.s8),
        decoration: DsBoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(theme.radii.card),
          shadows: [
            DsShadow.innerRing(selected ? colors.accent : colors.border),
            if (states.contains(WidgetState.hovered) && !selected) DsShadow.innerRing(colors.accent),
          ],
        ),
        child: child,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.accentTint,
                      borderRadius: BorderRadius.circular(theme.radii.control(8)),
                    ),
                    child: Center(child: DsIcon(DsIcons.film, size: 28, color: colors.accentText)),
                  ),
                ),
                PositionedDirectional(
                  bottom: DsSpace.s4,
                  end: DsSpace.s4,
                  child: RoomCoverChip(compact: true, text: video.extension, maxWidth: 120),
                ),
                if (selecting)
                  PositionedDirectional(
                    top: DsSpace.s4,
                    start: DsSpace.s4,
                    child: DsCheckbox(value: selected, onChanged: (_) => onSelect()),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: DsSpace.s8, left: DsSpace.s4, right: DsSpace.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  video.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.label.copyWith(color: colors.text),
                ),
                Text(
                  meta,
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
  }
}

/// One local video's list row: the tile, the facts, and the row's own menu —
/// play, the folder it lives in, its path, its removal. A selecting wall
/// keeps the row calm: the checkbox answers, the menu stands down.
final class _VodLocalRow extends StatelessWidget {
  const _VodLocalRow({
    required this.video,
    required this.showFolder,
    required this.selecting,
    required this.selected,
    required this.onOpen,
    required this.onSelect,
    required this.onPlay,
    required this.onReveal,
    required this.onCopy,
    required this.onDelete,
  });

  final VodLocalVideo video;

  /// Whether the meta line names the folder (the all-folders wall).
  final bool showFolder;

  final bool selecting;
  final bool selected;
  final VoidCallback onOpen;
  final VoidCallback onSelect;
  final VoidCallback onPlay;
  final VoidCallback onReveal;
  final VoidCallback onCopy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final meta = [
      video.extension,
      vodLocalSizeText(video.sizeBytes),
      vodDateText(video.modified),
      if (showFolder) video.folder,
    ].join(' · ');
    return DsPressable(
      semanticLabel: video.name,
      onPressed: selecting ? onSelect : onOpen,
      builder: (context, states, child) => Container(
        padding: const EdgeInsets.all(DsSpace.s8),
        decoration: DsBoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(theme.radii.card),
          shadows: [
            DsShadow.innerRing(selected ? colors.accent : colors.border),
            if (states.contains(WidgetState.hovered) && !selected) DsShadow.innerRing(colors.accent),
          ],
        ),
        child: child,
      ),
      child: Row(
        spacing: DsSpace.s12,
        children: [
          if (selecting) DsCheckbox(value: selected, onChanged: (_) => onSelect()),
          SizedBox.square(
            dimension: 56,
            child: Container(
              decoration: BoxDecoration(
                color: colors.accentTint,
                borderRadius: BorderRadius.circular(theme.radii.control(8)),
              ),
              child: Center(child: DsIcon(DsIcons.film, size: 22, color: colors.accentText)),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  video.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.label.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                ),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          if (!selecting) ...[
            DsTooltip(
              excludeFromSemantics: true,
              message: t.vod.localPlay,
              child: DsButton.icon(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                semanticLabel: t.vod.localPlay,
                onPressed: onPlay,
                icon: const DsIcon(DsIcons.play, size: 16),
              ),
            ),
            DsMenuAnchor(
              semanticLabel: '${video.name} · ${t.common.more}',
              align: DsAlign.end,
              items: [
                DsMenuItem(leading: const DsIcon(DsIcons.play), label: Text(t.vod.localPlay), onPressed: onPlay),
                DsMenuItem(leading: const DsIcon(DsIcons.folder), label: Text(t.vod.localReveal), onPressed: onReveal),
                DsMenuItem(leading: const DsIcon(DsIcons.link), label: Text(t.vod.localCopyPath), onPressed: onCopy),
                const DsMenuDivider(),
                DsMenuItem(
                  leading: const DsIcon(DsIcons.trash),
                  label: Text(t.common.delete),
                  onPressed: onDelete,
                  destructive: true,
                ),
              ],
              builder: (context, anchor, _) => DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: '${video.name} · ${t.common.more}',
                onPressed: anchor.toggle,
                icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
