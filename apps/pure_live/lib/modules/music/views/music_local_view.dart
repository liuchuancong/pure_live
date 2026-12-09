import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:path/path.dart' as p;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/modules/music/controller/library/music_library.dart'
    show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/controller/library/music_local.dart' show musicLocalProvider;
import 'package:pure_live/modules/music/controller/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show MusicToolAction;
import 'package:pure_live/modules/music/widgets/music_tag_edit.dart';
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/shared.dart' show MusicHeroBanner, MusicShelf, NavigationItem, SkeletonRows;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;

/// 本地音乐: the folders the viewer added, the files they hold, and the way
/// to add or drop a folder.
final class MusicLocalView extends ConsumerStatefulWidget {
  const MusicLocalView({super.key});

  @override
  ConsumerState<MusicLocalView> createState() => MusicLocalViewState();
}

final class MusicLocalViewState extends ConsumerState<MusicLocalView> {
  bool _selecting = false;
  final Set<audio.MusicTrack> _selected = <audio.MusicTrack>{};

  /// Whether a tap picks the span up to it — the reference's 区间 — instead
  /// of toggling one row (单选).
  bool _rangeMode = false;

  /// The row a span is measured from — the reference's prevSelectIndex.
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

  void _toggleSelected(audio.MusicTrack track, int index) {
    setState(() {
      if (!_selected.remove(track)) _selected.add(track);
      _anchor = index;
    });
  }

  /// The reference's 区间 tap: it replaces the selection with the span from
  /// the anchor to the tapped row; the first tap just picks one and a tap on
  /// the anchor itself clears — and only those two move the anchor.
  void _selectRange(List<audio.MusicTrack> tracks, int index) {
    setState(() {
      // A rescan or a removed folder can shrink the list under a held
      // selection, leaving the anchor past the end — the span must never
      // read past the current rows.
      final anchor = _anchor;
      if (anchor == null || anchor >= tracks.length || _selected.isEmpty) {
        _selected
          ..clear()
          ..add(tracks[index]);
        _anchor = index;
      } else if (anchor == index) {
        _selected.clear();
      } else {
        final start = anchor < index ? anchor : index;
        final end = (anchor < index ? index : anchor).clamp(0, tracks.length - 1);
        _selected
          ..clear()
          ..addAll(tracks.sublist(start, end + 1));
      }
    });
  }

  /// The reference's 全选 toggle: with everything picked, the tap clears.
  /// The comparison reads the rows still on screen — a rescan or a removed
  /// folder shrinks the list under a held selection, and stale set entries
  /// must not keep the verb from reading 取消全选 when every visible row is
  /// already picked.
  void _toggleSelectAll(List<audio.MusicTrack> tracks) {
    setState(() {
      if (_picked(tracks).length == tracks.length) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(tracks);
      }
    });
  }

  /// The selected rows, in the list's own order.
  List<audio.MusicTrack> _picked(List<audio.MusicTrack> tracks) => [
    for (final track in tracks)
      if (_selected.contains(track)) track,
  ];

  Future<void> _playSelected(List<audio.MusicTrack> tracks) async {
    final picked = _picked(tracks);
    if (picked.isEmpty) return;
    await ref.read(musicPlayerProvider.notifier).playAll(picked);
    if (mounted) _setSelecting(selecting: false);
  }

  Future<void> _addFolder(BuildContext context) async {
    final t = context.t;
    try {
      final selected = (await FilePicker.pickDirectory(dialogTitle: t.music.localAddFolder))?.toFilePath();
      if (selected == null || selected.trim().isEmpty || !mounted) return;
      await ref.read(musicLocalProvider.notifier).addRoot(selected);
    } on Object catch (failure) {
      if (context.mounted) {
        showDsToast(
          context: context,
          title: t.music.localFolderFailed(error: '$failure'),
          status: DsStatus.danger,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    // The page's gutter, the same measure the live module's pages keep.
    final inset = PageLayoutScope.insetOf(context);
    final state = ref.watch(musicLocalProvider);
    final controller = ref.read(musicLocalProvider.notifier);
    // A root that names the download folder is not listed again: that folder is
    // read either way, and one line per place is enough to steer by.
    final downloadKey = state.downloadRoot.trim().isEmpty ? null : p.canonicalize(state.downloadRoot);
    final added = [
      for (final root in state.roots)
        if (root.trim().isNotEmpty && p.canonicalize(root) != downloadKey) root,
    ];
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    final player = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favouritesController = ref.read(musicFavouritesProvider.notifier);
    // The picked rows, in list order — the selection set can hold tracks a
    // rescan or a removed folder already took away, so every gate and count
    // below reads this, never the set's raw length.
    final picked = _picked(state.tracks);
    final actions = <Widget>[
      // The escape verb survives an empty library: a selection opened while
      // tracks existed must still be leaveable after the last folder goes.
      if (state.tracks.isNotEmpty || _selecting)
        MusicToolAction(
          label: _selecting ? t.music.selectionCancel : t.music.selectionStart,
          icon: _selecting ? DsIcons.x : DsIcons.listChecks,
          available: true,
          onPressed: () => _setSelecting(selecting: !_selecting),
        ),
      MusicToolAction(
        label: t.music.localRescan,
        icon: DsIcons.refreshCw,
        // The download folder is always scanned, so there is always a folder
        // to read again.
        available: true,
        onPressed: state.loading ? null : () => unawaited(controller.rescan()),
      ),
      MusicToolAction(
        label: t.music.localAddFolder,
        icon: DsIcons.folderPlus,
        available: true,
        onPressed: () => unawaited(_addFolder(context)),
      ),
    ];
    // A narrow page hands the folder verbs to the shell's head, the live
    // module's phone rule; the hint line keeps the row.
    final narrow = PageLayoutScope.isNarrow(context);
    final largeText = AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
    final headActions = narrow || largeText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (headActions)
          PageHeadActionsScope(owner: NavigationItem.musicLocal, actions: actions, child: const SizedBox.shrink()),
        // The banner is the page's front door: its name, the library's own
        // facts, and the folder verbs as the opening move — the same welcome
        // the discover page wears. A narrow window hands the verbs to the
        // shell's head and keeps the banner's words alone.
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
          child: MusicHeroBanner(
            title: t.music.discoverLocal,
            description: state.tracks.isEmpty ? t.music.localHint : t.music.localFiles(count: state.tracks.length),
            child: headActions ? null : Wrap(spacing: DsSpace.s8, runSpacing: DsSpace.s8, children: actions),
          ),
        ),
        if (_selecting)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            // The selection's verbs wrap, as the playlist detail's do: the
            // window's floor is 300 px and the row's controls never fit it.
            // The count and the verb gates read `picked` — the rows still on
            // screen — because the set keeps tracks that a rescan or a
            // removed folder already took away, and counting them promises
            // plays that cannot happen.
            child: Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DsSegmentedControl<bool>(
                  value: _rangeMode,
                  onChanged: (value) => setState(() => _rangeMode = value),
                  segments: [
                    DsSegment(value: false, label: Text(t.music.selectionSingle)),
                    DsSegment(value: true, label: Text(t.music.selectionRange)),
                  ],
                ),
                Text(
                  t.music.selectionCount(count: picked.length),
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  onPressed: () => _toggleSelectAll(state.tracks),
                  child: Text(picked.length == state.tracks.length ? t.music.selectionClear : t.music.selectionAll),
                ),
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.play, size: 16),
                  onPressed: picked.isEmpty ? null : () => unawaited(_playSelected(state.tracks)),
                  child: Text(t.music.playAll),
                ),
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.listMusic, size: 16),
                  onPressed: picked.isEmpty
                      ? null
                      : () => unawaited(showAddTracksToPlaylistDialog(context, ref, picked)),
                  child: Text(t.music.addToPlaylist),
                ),
              ],
            ),
          ),
        // The folder shelf: one horizontal rail of folder cards — name,
        // path, and the remove verb — riding the shared shelf so it scrolls
        // with fading edges like every other music rail.
        if (added.isNotEmpty || state.downloadRoot.trim().isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s12),
            child: MusicShelf(
              // Two text lines under s8 padding: the card grows with the
              // viewer's text size like the discover shelf's tiles do.
              height: math.max(68, AdaptiveLayoutScope.textScalerOf(context).scale(68)),
              itemWidth: 176,
              itemCount: (state.downloadRoot.trim().isNotEmpty ? 1 : 0) + added.length,
              itemBuilder: (context, index) {
                final downloadFirst = state.downloadRoot.trim().isNotEmpty;
                final isDownloadRoot = downloadFirst && index == 0;
                final root = isDownloadRoot ? state.downloadRoot : added[index - (downloadFirst ? 1 : 0)];
                final name = p.basename(root);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
                  decoration: DsBoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(theme.radii.card),
                    shadows: [DsShadow.innerRing(colors.border)],
                  ),
                  child: Row(
                    spacing: DsSpace.s12,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: colors.accentTint,
                          borderRadius: BorderRadius.circular(theme.radii.control(8)),
                        ),
                        child: Center(child: DsIcon(DsIcons.folder, size: 17, color: colors.accentText)),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 1,
                          children: [
                            Text(
                              isDownloadRoot ? t.music.downloadDirectory : (name.isEmpty ? root : name),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.label.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              root,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      if (!isDownloadRoot)
                        DsTooltip(
                          excludeFromSemantics: true,
                          message: t.music.localRemoveFolder,
                          child: DsButton.icon(
                            variant: DsButtonVariant.ghost,
                            size: DsSize.xs,
                            semanticLabel: t.music.localRemoveFolder,
                            // A mis-touch on this 14 px glyph would pull the
                            // whole folder's tracks out of the library, so
                            // the verb asks first — the ask names what it
                            // does NOT do: the files stay on disk.
                            onPressed: () async {
                              final confirmed = await showAppConfirm(
                                context: context,
                                title: t.music.localRemoveFolder,
                                description: t.music.localRemoveFolderDesc,
                                confirmLabel: t.music.localRemoveFolder,
                                cancelLabel: t.common.cancel,
                                destructive: true,
                              );
                              if (!confirmed || !context.mounted) return;
                              unawaited(controller.removeRoot(root));
                            },
                            icon: const DsIcon(DsIcons.x, size: 14),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        Expanded(
          child: state.loading
              ? const Padding(padding: EdgeInsets.all(DsSpace.s16), child: SkeletonRows(rows: 6))
              : state.error != null
              ? Center(
                  child: DsEmptyState(
                    icon: DsIcon(MusicView.local.icon),
                    title: Text(t.music.localFailed),
                    description: Text(state.error!),
                    actions: [DsButton(onPressed: () => unawaited(controller.rescan()), child: Text(t.common.retry))],
                  ),
                )
              : state.tracks.isEmpty
              ? Center(
                  child: DsEmptyState(
                    icon: DsIcon(MusicView.local.icon),
                    title: Text(t.music.localEmptyTitle),
                    description: Text(t.music.localEmptyDescription),
                    actions: [
                      DsButton(
                        leading: const DsIcon(DsIcons.folderPlus, size: 16),
                        onPressed: () => unawaited(_addFolder(context)),
                        child: Text(t.music.localAddFolder),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  key: const PageStorageKey('music-local'),
                  // The table shares the page gutter its Play All verb rides,
                  // and keeps a bottom the gesture bar can clear.
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
                  itemCount: state.tracks.length + 2,
                  // The Play All verb, then the table's header, then the rows
                  // — built on demand like the songlists' table, so a library
                  // of thousands of files lays out a screen at a time.
                  itemBuilder: (context, offset) {
                    if (offset == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: DsSpace.s8),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: DsButton(
                            variant: DsButtonVariant.primary,
                            size: DsSize.sm,
                            leading: const DsIcon(DsIcons.play, size: 16),
                            onPressed: () => unawaited(player.playAll(state.tracks)),
                            child: Text(t.music.playAll),
                          ),
                        ),
                      );
                    }
                    if (offset == 1) return const MusicSongTableHeader();
                    final index = offset - 2;
                    final song = state.tracks[index];
                    return MusicSongRow(
                      track: song,
                      number: index + 1,
                      playing: playingKey == musicTrackKey(song),
                      favourite: favourites.contains(song),
                      selecting: _selecting,
                      selected: _selected.contains(song),
                      onSelected: _rangeMode
                          ? () => _selectRange(state.tracks, index)
                          : () => _toggleSelected(song, index),
                      // Tags name the song; the file name is the fallback
                      // for the files that carry none.
                      // Credits the module says one way; a file the tags
                      // never named falls back to its own file name.
                      subtitle:
                          musicTrackCredits(song) ?? (song.localPath == null ? null : musicFileNameOf(song.localPath!)),
                      onPlay: () => unawaited(player.playAll(state.tracks, index: index)),
                      onFavourite: () => unawaited(favouritesController.toggle(song)),
                      onPlayNext: () => unawaited(player.playNext(song)),
                      onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
                      onEditTags: song.isLocal ? () => unawaited(showEditTrackTagsDialog(context, ref, song)) : null,
                    );
                  },
                ),
        ),
      ],
    );
  }
}
