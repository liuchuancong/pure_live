import 'dart:async' show unawaited;
import 'dart:io' show File;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker, FileType;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart';
import 'package:pure_live/modules/music/library/downloads/music_downloads.dart' show musicDownloadsProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/library/playlists/music_playlists.dart';
import 'package:pure_live/modules/music/library/smart/music_smart_playlists.dart'
    show MusicSmartPlaylist, musicSmartPlaylistsProvider, musicSmartTracksProvider;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show musicPlaybackSettingsProvider, musicSourceDisplayName;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart' show musicCapabilityOf;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart'
    show MusicPlaylistInfo, OnlinePlaylists;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/views/music_online_playlists_view.dart';
import 'package:pure_live/modules/music/views/music_playlist_card.dart'
    show MusicCardMenuButton, MusicPlaylistCard, MusicPlaylistGrid;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show MusicToolAction;
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_smart_rules.dart' show openMusicSmartList, showSmartPlaylistPanel;
import 'package:pure_live/modules/music/widgets/music_table_band.dart' show MusicTableBand;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/shared.dart' show NavigationItem;
import 'package:pure_live/shared/widgets/action_panel.dart';
import 'package:pure_live/shared/widgets/app_dialog.dart';

final class MusicPlaylistsView extends ConsumerStatefulWidget {
  const MusicPlaylistsView({this.initialOnlineOpen, this.startOnline = false, this.onOpened, super.key});

  /// The online playlist a caller (the library's 歌单 search or the discovery
  /// page's wall) asked to open; consumed once the view mounts.
  final MusicPlaylistInfo? initialOnlineOpen;

  /// Whether the view lands on the 在线 tab — the plaza — even without an
  /// open's hand (the 推荐 page's「更多」asks for it).
  final bool startOnline;

  /// Called as the hand is taken, so a later visit does not re-run it.
  final VoidCallback? onOpened;

  @override
  ConsumerState<MusicPlaylistsView> createState() => MusicPlaylistsViewState();
}

final class MusicPlaylistsViewState extends ConsumerState<MusicPlaylistsView> {
  String? _openId;
  bool _selecting = false;

  /// The picked rows by position, not by song: a list holding the same song
  /// twice picks each copy on its own — the duplicate dialog's whole reason
  /// to exist — and value-keyed toggles made the copies light each other up.
  final Set<int> _selected = <int>{};

  /// Whether a tap picks the span up to it — the reference's 区间 — instead
  /// of toggling one row (单选).
  bool _rangeMode = false;

  /// The row a span is measured from — the reference's prevSelectIndex.
  int? _anchor;

  /// Whether the in-list search bar (the reference's 列表内搜索) is open.
  bool _searching = false;
  TextEditingController? _searchField;

  /// The in-list search's last answer, kept between rebuilds: the playing
  /// tick rebuilds this page every beat, and a large list must not walk for
  /// the same query each time. The track list's identity is the key — a
  /// playlist edit hands out a new list and re-asks honestly.
  (List<audio.MusicTrack>, String)? _searchMemoKey;
  List<int>? _searchMemoHits;

  /// Whether the view browses the source's online playlists (在线歌单)
  /// instead of the viewer's own lists; LX keeps both behind one rail.
  bool _online = false;

  /// The online playlist opened to its tracks; null shows the browse list.
  MusicPlaylistInfo? _onlineOpen;

  /// The plaza's chosen view (sort/category/tag/page depth), outliving the
  /// browse subtree's unmounts on tab flips and detail round-trips.
  final MusicOnlineBrowseHand _onlineHand = MusicOnlineBrowseHand();

  @override
  void initState() {
    super.initState();
    final open = widget.initialOnlineOpen;
    if (open != null) {
      _online = true;
      _onlineOpen = open;
    } else if (widget.startOnline) {
      _online = true;
    }
    if (open != null || widget.startOnline) widget.onOpened?.call();
  }

  @override
  void dispose() {
    _searchField?.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      if (_searching) {
        _closeSearch();
      } else {
        _searching = true;
        _searchField = TextEditingController()..addListener(_onSearchChanged);
      }
    });
  }

  /// Collapses the in-list search, if it is up. The search belongs to the
  /// list being viewed: leaving it — opening another playlist, backing out,
  /// creating, importing or deleting one — closes it with the view, the
  /// same way the selection does at every one of those doors.
  void _closeSearch() {
    if (!_searching) return;
    _searching = false;
    final dead = _searchField;
    _searchField = null;
    if (dead != null) {
      // The field leaves the tree with this rebuild; dispose it after.
      WidgetsBinding.instance.addPostFrameCallback((_) => dead.dispose());
    }
  }

  void _onSearchChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _create() async {
    final playlist = await showCreatePlaylistDialog(context, ref);
    if (playlist != null && mounted) {
      setState(() {
        _openId = playlist.id;
        _selecting = false;
        _selected.clear();
        _closeSearch();
      });
    }
  }

  /// The reference's 更新: the linked plaza is asked afresh and the list's
  /// tracks are overwritten with the answer.
  Future<void> _updateOnline(MusicPlaylist playlist) async {
    final t = context.t;
    final linked = playlist.source;
    final sourceListId = playlist.sourceListId;
    if (linked == null || sourceListId == null) return;
    final plaza = [
      for (final source in ref.read(musicSourceListProvider))
        if (source.id == linked) source,
    ].firstOrNull;
    if (!mounted) return;
    if (plaza == null) {
      // A failed verb is danger, not warning — warning here reads as “nothing
      // happened”, while the linked list the user asked to refresh is broken.
      showDsToast(context: context, title: t.music.onlineUpdateFailed, status: DsStatus.danger);
      return;
    }
    // Captured before the fetch: the await below may outlive this page, and a
    // disposed WidgetRef cannot be asked again.
    final playlists = ref.read(musicPlaylistsProvider.notifier);
    try {
      // The reference's syncSourceList: a board link re-routes to the
      // leaderboard fetcher, everything else to the plaza's detail — which
      // the platform carries under its lyric wrappers, so it is the walk's
      // answer that is asked, not the decorated source itself.
      final detail = musicCapabilityOf<OnlinePlaylists>(plaza);
      final tracks = await switch ((sourceListId.startsWith('board__'), detail)) {
        (true, _) =>
          plaza
              .catalogItems(
                audio.MusicCatalog(id: '$linked:${sourceListId.substring('board__'.length)}', name: playlist.name),
              )
              .then((answer) => answer.items),
        (false, final plazaDetail?) => plazaDetail.playlistDetail(sourceListId).then((entry) => entry.$2),
        (false, null) => throw StateError('${plaza.id} has no online playlists'),
      };
      final count = await playlists.replaceTracks(playlist.id, tracks);
      if (!mounted) return;
      showDsToast(
        context: context,
        title: t.music.onlineUpdatedToast(name: playlist.name, count: count),
        status: DsStatus.success,
      );
    } on Object {
      if (!mounted) return;
      // Same polarity as the sibling fetch-and-write verbs (charts collect,
      // plaza import): a failed update is danger, not a “nothing happened”.
      showDsToast(context: context, title: t.music.onlineUpdateFailed, status: DsStatus.danger);
    }
  }

  Future<void> _rename(MusicPlaylist playlist) async {
    final t = context.t;
    final field = TextEditingController(text: playlist.name);
    final name = await showAppDialog<String>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(t.music.playlistRenameTitle),
        description: TvInputField(
          controller: field,
          autofocus: true,
          clearable: true,
          semanticLabel: t.music.playlistName,
        ),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.common.cancel),
          ),
          // Confirm waits for a name: a blank confirm closes the dialog
          // without renaming (the tag editor's empty-name rule).
          ListenableBuilder(
            listenable: field,
            builder: (context, _) => DsButton(
              onPressed: field.text.trim().isEmpty ? null : () => Navigator.of(context).pop(field.text),
              child: Text(t.common.confirm),
            ),
          ),
        ],
      ),
    );
    field.dispose();
    if (name == null || name.trim().isEmpty || !mounted) return;
    final renamed = await ref.read(musicPlaylistsProvider.notifier).rename(playlist.id, name);
    if (renamed || !mounted) return;
    // A rename that cannot be written must not read as done — the row keeps
    // its old name and the viewer gets the reason.
    showDsToast(context: context, title: t.music.playlistWriteFailed, status: DsStatus.danger);
  }

  Future<void> _downloadAll(MusicPlaylist playlist) async {
    final t = context.t;
    final queued = await ref
        .read(musicDownloadsProvider.notifier)
        .downloadAll(playlist.tracks, listName: playlist.name);
    if (!mounted) return;
    showDsToast(
      context: context,
      title: t.music.downloadAllQueued(count: queued),
      status: queued > 0 ? DsStatus.success : DsStatus.warning,
    );
  }

  /// Asks before the songs go: a full clear cannot be undone, and it sits in
  /// the same menu as the delete that does ask.
  Future<void> _clear(MusicPlaylist playlist) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.playlistClearTitle(name: playlist.name),
      description: t.music.playlistClearDesc,
      confirmLabel: t.music.playlistClear,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final cleared = await ref.read(musicPlaylistsProvider.notifier).clear(playlist.id);
    if (!mounted) return;
    if (!cleared) {
      showDsToast(context: context, title: t.music.libraryClearFailed, status: DsStatus.danger);
      return;
    }
    showDsToast(
      context: context,
      title: t.music.playlistClearDone(name: playlist.name),
      status: DsStatus.success,
    );
  }

  Future<void> _delete(MusicPlaylist playlist) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.playlistDeleteTitle(name: playlist.name),
      description: t.music.playlistDeleteDesc,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final deleted = await ref.read(musicPlaylistsProvider.notifier).delete(playlist.id);
    if (!mounted) return;
    if (!deleted) {
      // The write failed, so the shelf keeps the list — leaving the detail
      // view would strand the viewer on a page that is still there.
      showDsToast(context: context, title: t.music.playlistWriteFailed, status: DsStatus.danger);
      return;
    }
    setState(() {
      _openId = null;
      _selecting = false;
      _selected.clear();
      _closeSearch();
    });
  }

  /// Reads a playlist file the viewer picked; a `.lxmc` list backup lands
  /// through the reference's merge rules, a module json as a new playlist.
  Future<void> _import() async {
    final t = context.t;
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: t.music.playlistImport,
        type: FileType.custom,
        allowedExtensions: const ['json', 'lxmc'],
      );
      final path = file?.path;
      if (!mounted || path == null) return;
      if (path.toLowerCase().endsWith('.lxmc')) {
        await _importLxmc(path);
        return;
      }
      final playlist = await ref.read(musicPlaylistsProvider.notifier).importFromFile(path);
      if (playlist == null) {
        // A json copy of an lx-music backup is plain JSON — route it too.
        await _importLxmc(path);
        return;
      }
      if (!mounted) return;
      showDsToast(
        context: context,
        title: t.music.playlistImportDone(name: playlist.name),
        status: DsStatus.success,
      );
      setState(() {
        _openId = playlist.id;
        _selecting = false;
        _selected.clear();
        _closeSearch();
      });
    } on Object catch (failure) {
      if (mounted) {
        showDsToast(
          context: context,
          title: t.music.playlistImportFailed(error: '$failure'),
          status: DsStatus.danger,
        );
      }
    }
  }

  /// The reference's list-backup import: confirm the overwrite rule, then
  /// merge the backup's lists in.
  Future<void> _importLxmc(String path) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.playlistImport,
      description: t.music.playlistImportLxmcConfirm,
      confirmLabel: t.common.confirm,
      cancelLabel: t.common.cancel,
    );
    if (!confirmed || !mounted) return;
    final report = await ref.read(musicPlaylistsProvider.notifier).importLxmcFile(path);
    if (!mounted) return;
    if (report == null) {
      showDsToast(
        context: context,
        title: t.music.playlistImportFailed(error: t.music.playlistImportLxmcUnsupported),
        status: DsStatus.danger,
      );
      return;
    }
    showDsToast(
      context: context,
      title: t.music.playlistImportLxmcDone(lists: report.added + report.overwritten, songs: report.songs),
      status: DsStatus.success,
    );
  }

  /// Writes a playlist into the download folder the module already uses.
  Future<void> _export(MusicPlaylist playlist) async {
    final t = context.t;
    try {
      final directory = ref.read(appPathsProvider).music.path;
      final path = await ref.read(musicPlaylistsProvider.notifier).exportToDirectory(playlist, directory);
      if (mounted) {
        showDsToast(
          context: context,
          title: t.music.playlistExportDone(path: path),
          status: DsStatus.success,
        );
      }
    } on Object catch (failure) {
      if (mounted) {
        showDsToast(
          context: context,
          title: t.music.playlistExportFailed(error: '$failure'),
          status: DsStatus.danger,
        );
      }
    }
  }

  /// The whole library's exports, the reference's 导出歌单为文本 / 导出歌单为
  /// CSV: every list into one file, or one file per list — the same four
  /// writes the controller has carried, now with a door. Failures toast; a
  /// success names where it landed.
  Future<void> _exportAll(Future<String> Function(String path) write) async {
    final t = context.t;
    try {
      final path = await write(ref.read(appPathsProvider).music.path);
      if (mounted) {
        showDsToast(
          context: context,
          title: t.music.playlistExportDone(path: path),
          status: DsStatus.success,
        );
      }
    } on Object catch (failure) {
      if (mounted) {
        showDsToast(
          context: context,
          title: t.music.playlistExportFailed(error: '$failure'),
          status: DsStatus.danger,
        );
      }
    }
  }

  Future<void> _exportEach(Future<void> Function(String directory) write) async {
    final t = context.t;
    try {
      await write(ref.read(appPathsProvider).music.path);
      if (mounted) {
        showDsToast(context: context, title: t.music.playlistExportEachDone, status: DsStatus.success);
      }
    } on Object catch (failure) {
      if (mounted) {
        showDsToast(
          context: context,
          title: t.music.playlistExportFailed(error: '$failure'),
          status: DsStatus.danger,
        );
      }
    }
  }

  /// The exports' menu: the two whole-library files and the two per-list
  /// directories. Only the viewer's own lists export — the plaza has no
  /// lists of ours to write, and an empty shelf has nothing to write at all.
  Widget _exportAllMenu({required bool hasLists}) => DsMenuAnchor(
    semanticLabel: t.music.playlistExport,
    items: [
      DsMenuItem(
        leading: const DsIcon(DsIcons.fileText),
        label: Text(t.music.exportTextAll),
        onPressed: !hasLists
            ? null
            : () => unawaited(_exportAll((path) => ref.read(musicPlaylistsProvider.notifier).exportToTextFile(path))),
      ),
      DsMenuItem(
        leading: const DsIcon(DsIcons.fileText),
        label: Text(t.music.exportCsvAll),
        onPressed: !hasLists
            ? null
            : () => unawaited(
                _exportAll(
                  (path) =>
                      ref.read(musicPlaylistsProvider.notifier).exportToCsvFile(path, header: t.music.exportCsvHeader),
                ),
              ),
      ),
      DsMenuItem(
        leading: const DsIcon(DsIcons.folderOutput),
        label: Text(t.music.exportTextEach),
        onPressed: !hasLists
            ? null
            : () => unawaited(
                _exportEach((directory) => ref.read(musicPlaylistsProvider.notifier).exportToTextDirectory(directory)),
              ),
      ),
      DsMenuItem(
        leading: const DsIcon(DsIcons.folderOutput),
        label: Text(t.music.exportCsvEach),
        onPressed: !hasLists
            ? null
            : () => unawaited(
                _exportEach(
                  (directory) => ref
                      .read(musicPlaylistsProvider.notifier)
                      .exportToCsvDirectory(directory, header: t.music.exportCsvHeader),
                ),
              ),
      ),
    ],
    builder: (context, controller, _) => DsTooltip(
      excludeFromSemantics: true,
      message: t.music.playlistExport,
      child: DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: t.music.playlistExport,
        onPressed: !hasLists ? null : controller.toggle,
        icon: const DsIcon(DsIcons.upload),
      ),
    ),
  );

  /// The exports' four choices where the head hands the verb: rows in the
  /// app's action panel, the recorder's take verbs' surface. Each row
  /// closes the panel from the panel's own context before it writes — the
  /// panel rides the root navigator, and this page's context sits in a
  /// shell branch whose stack has nothing to pop.
  Future<void> _showExportPanel(BuildContext context) {
    final t = context.t;
    Widget row({required DsIconData icon, required String label, required VoidCallback onPressed}) => Builder(
      builder: (panelContext) => DsListRow(
        leading: DsIcon(icon, size: 16),
        title: Text(label),
        onPressed: () {
          Navigator.of(panelContext).pop();
          onPressed();
        },
      ),
    );
    return showActionsPanel(
      context,
      title: t.music.playlistExport,
      children: [
        DsListSection(
          children: [
            row(
              icon: DsIcons.fileText,
              label: t.music.exportTextAll,
              onPressed: () =>
                  unawaited(_exportAll((path) => ref.read(musicPlaylistsProvider.notifier).exportToTextFile(path))),
            ),
            row(
              icon: DsIcons.fileText,
              label: t.music.exportCsvAll,
              onPressed: () => unawaited(
                _exportAll(
                  (path) =>
                      ref.read(musicPlaylistsProvider.notifier).exportToCsvFile(path, header: t.music.exportCsvHeader),
                ),
              ),
            ),
            row(
              icon: DsIcons.folderOutput,
              label: t.music.exportTextEach,
              onPressed: () => unawaited(
                _exportEach((directory) => ref.read(musicPlaylistsProvider.notifier).exportToTextDirectory(directory)),
              ),
            ),
            row(
              icon: DsIcons.folderOutput,
              label: t.music.exportCsvEach,
              onPressed: () => unawaited(
                _exportEach(
                  (directory) => ref
                      .read(musicPlaylistsProvider.notifier)
                      .exportToCsvDirectory(directory, header: t.music.exportCsvHeader),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// The reference's 重复歌曲 dialog: duplicate titles in one list, picked
  /// ones removable in place.
  Future<void> _showDuplicates(MusicPlaylist playlist) async {
    await showAppDialog<bool>(
      context: context,
      builder: (context) => _DuplicateTracksDialog(playlistId: playlist.id),
    );
  }

  /// The reference's 添加本地歌曲: the audio files picked in the dialog join
  /// the list, with the local library's own scan semantics.
  Future<void> _addLocalSongs(MusicPlaylist playlist) async {
    final t = context.t;
    // The picker itself can refuse (a platform plug-in missing, a shell
    // denying the dialog); the local library's add-folder says so instead of
    // vanishing, and so does this verb.
    try {
      final picked = await FilePicker.pickFiles(
        dialogTitle: t.music.playlistAddLocalDesc,
        type: FileType.custom,
        allowedExtensions: audio.LocalMusicSource.defaultExtensions,
      );
      final paths = [for (final file in picked) ?file.path];
      if (paths.isEmpty || !mounted) return;
      // Captured before the tag reads: each file's decode awaits below may
      // outlive this page, and a disposed WidgetRef cannot be asked again.
      final playlists = ref.read(musicPlaylistsProvider.notifier);
      final tracks = [for (final path in paths) await _localTrackFromFile(path)];
      final added = await playlists.addTracks(playlist.id, tracks);
      if (!mounted) return;
      if (added > 0) {
        showDsToast(
          context: context,
          title: t.music.playlistAddLocalDone(count: added),
          status: DsStatus.success,
        );
      } else {
        showDsToast(context: context, title: t.music.playlistAddLocalNone, status: DsStatus.warning);
      }
    } on Object catch (failure) {
      if (mounted) {
        showDsToast(
          context: context,
          title: t.music.playlistImportFailed(error: '$failure'),
          status: DsStatus.danger,
        );
      }
    }
  }

  /// Builds a track from a local file the way the local library's scanner
  /// does: tags name it, the file name answers when the tags are missing or
  /// unreadable — a picked file is never dropped.
  Future<audio.MusicTrack> _localTrackFromFile(String path) async {
    final separator = path.lastIndexOf(RegExp(r'[\\/]'));
    final fileName = separator >= 0 ? path.substring(separator + 1) : path;
    final dot = fileName.lastIndexOf('.');
    final title = dot > 0 ? fileName.substring(0, dot) : fileName;

    audio.AudioTag tag;
    try {
      tag = await const audio.AudioTagReader().read(File(path));
    } on Object {
      tag = audio.AudioTag.empty;
    }
    String? clean(String? value) {
      final trimmed = value?.trim();
      return trimmed == null || trimmed.isEmpty ? null : trimmed;
    }

    return audio.MusicTrack(
      id: path,
      sourceId: audio.MusicTrack.localSourceId,
      localPath: path,
      title: clean(tag.title) ?? title,
      artist: clean(tag.artist) ?? '',
      album: clean(tag.album) ?? '',
      duration: tag.duration,
      metadata: <String, Object?>{
        if (tag.trackNumber != null) 'trackNumber': tag.trackNumber,
        if (tag.year != null) 'year': tag.year,
      },
    );
  }

  /// Enters or leaves the reference's multi-selection.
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
      if (!_selected.remove(index)) _selected.add(index);
      _anchor = index;
    });
  }

  /// The reference's 区间 tap: it replaces the selection with the span from
  /// the anchor to the tapped row; the first tap just picks one and a tap on
  /// the anchor itself clears — and only those two move the anchor.
  void _selectRange(List<audio.MusicTrack> tracks, int index, List<int>? hits) {
    setState(() {
      // Removing a row (or a rescan) can shrink the list under a held
      // selection, leaving the anchor past the end — the span must never
      // read past the current rows.
      final anchor = _anchor;
      if (anchor == null || anchor >= tracks.length || _selected.isEmpty) {
        _selected
          ..clear()
          ..add(index);
        _anchor = index;
      } else if (anchor == index) {
        _selected.clear();
      } else {
        final start = anchor < index ? anchor : index;
        final end = (anchor < index ? index : anchor).clamp(0, tracks.length - 1);
        // A list search in force scopes the span to the hits as well — the
        // rows the viewer can see are the rows the verbs may touch, the
        // same gate 全选 already bows to.
        final span = hits == null
            ? [for (var i = start; i <= end; i++) i]
            : [
                for (final i in hits)
                  if (i >= start && i <= end) i,
              ];
        _selected
          ..clear()
          ..addAll(span);
      }
    });
  }

  /// The reference's 全选 toggle: with everything picked, the tap clears.
  /// A list search in force scopes both ways to the hits — the rows the
  /// viewer can see are the rows the verbs may touch, the same gate the
  /// move verbs already bow to.
  void _toggleSelectAll(MusicPlaylist playlist, List<int>? hits) {
    setState(() {
      if (hits != null) {
        if (hits.isNotEmpty && hits.every(_selected.contains)) {
          _selected.removeAll(hits);
        } else {
          _selected.addAll(hits);
        }
        return;
      }
      if (_selected.length == playlist.tracks.length) {
        _selected.clear();
      } else {
        _selected.addAll([for (var i = 0; i < playlist.tracks.length; i++) i]);
      }
    });
  }

  /// The selection's songs, in pick order — positions validated against the
  /// list as it stands now, so a stale selection never reads past it.
  List<audio.MusicTrack> _selectedTracks(MusicPlaylist playlist) {
    final tracks = playlist.tracks;
    return [
      for (final index in _selected)
        if (index >= 0 && index < tracks.length) tracks[index],
    ];
  }

  /// One write verb's refused answer, spoken the way the batch verbs speak
  /// theirs: a tap that changed nothing must not read as done.
  Future<void> _writeOr(Future<bool> write) async {
    if (await write) return;
    if (!mounted) return;
    showDsToast(context: context, title: context.t.music.playlistWriteFailed, status: DsStatus.danger);
  }

  /// The reference's 调整位置: a position number moves the selection there.
  Future<void> _moveSelected(MusicPlaylist playlist) async {
    final tracks = _selectedTracks(playlist);
    if (tracks.isEmpty) return;
    final t = context.t;
    final field = TextEditingController();
    final answer = await showAppDialog<String>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(t.music.repositionTitle(count: tracks.length)),
        description: TvInputField(
          controller: field,
          autofocus: true,
          clearable: true,
          placeholder: t.music.repositionHint,
          semanticLabel: t.music.selectionReposition,
        ),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.common.cancel),
          ),
          // An empty answer reads as a dismissed dialog (below), so the
          // confirm reflects it: an empty field shows a dead button instead
          // of a silent no-op — the rename dialog's gate in this same file.
          ListenableBuilder(
            listenable: field,
            builder: (context, _) => DsButton(
              onPressed: field.text.trim().isEmpty ? null : () => Navigator.of(context).pop(field.text),
              child: Text(t.common.confirm),
            ),
          ),
        ],
      ),
    );
    field.dispose();
    final word = answer?.trim() ?? '';
    final position = int.tryParse(word);
    if (position == null) {
      // A non-empty non-number gets a hint instead of a silent no-op; an empty
      // answer reads as a dismissed dialog. Out-of-range numbers are the
      // controller's clamp, not this dialog's problem.
      if (word.isNotEmpty && mounted) {
        showDsToast(context: context, title: t.music.repositionHint, status: DsStatus.warning);
      }
      return;
    }
    if (!mounted) return;
    final moved = await ref.read(musicPlaylistsProvider.notifier).moveTracksTo(playlist.id, tracks, position);
    if (!mounted) return;
    if (!moved) {
      showDsToast(context: context, title: t.music.playlistWriteFailed, status: DsStatus.danger);
      return;
    }
    _setSelecting(selecting: false);
  }

  Future<void> _removeSelected(MusicPlaylist playlist) async {
    final count = _selected.length;
    if (count == 0) return;
    // Asks before the batch goes: one tap moving tens of rows out sits beside
    // the clear and delete that both ask, and the act is as hard to undo.
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.selectionRemoveConfirmTitle(count: count),
      description: t.music.selectionRemoveConfirmDesc,
      confirmLabel: t.music.selectionRemove,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    // Occurrence-addressed: picking one of two equal copies removes that
    // copy, the way the rows present themselves.
    final removed = await ref.read(musicPlaylistsProvider.notifier).removeTracksAt(playlist.id, _selected);
    if (!mounted) return;
    if (!removed) {
      // The write failed, so the rows are still there — the selection stays
      // so the verb can simply be asked again.
      showDsToast(context: context, title: t.music.playlistWriteFailed, status: DsStatus.danger);
      return;
    }
    showDsToast(
      context: context,
      title: t.music.selectionRemoveDone(count: count),
      status: DsStatus.success,
    );
    _setSelecting(selecting: false);
  }

  Future<void> _downloadSelected(MusicPlaylist playlist) async {
    final tracks = _selectedTracks(playlist);
    if (tracks.isEmpty) return;
    final t = context.t;
    final queued = await ref.read(musicDownloadsProvider.notifier).downloadAll(tracks, listName: playlist.name);
    if (!mounted) return;
    showDsToast(
      context: context,
      title: t.music.downloadAllQueued(count: queued),
      status: queued > 0 ? DsStatus.success : DsStatus.warning,
    );
  }

  /// The smart list the panel writes — its page opens right away, since a
  /// list with rules but no count would only ask to be opened.
  Future<void> _createSmart() async {
    await showSmartPlaylistPanel(context);
  }

  /// The rail's delete verb, behind its own confirm — a list is only rules,
  /// but its page, its place on the rail and its name still leave together.
  Future<void> _deleteSmart(MusicSmartPlaylist playlist) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.smartDelete,
      description: t.music.smartDeleteDescription(name: playlist.name),
      confirmLabel: t.music.smartDelete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final removed = await ref.read(musicSmartPlaylistsProvider.notifier).remove(playlist.id);
    if (!mounted) return;
    showDsToast(
      context: context,
      title: removed ? t.music.smartDeleteDone : t.music.smartWriteFailed,
      status: removed ? DsStatus.success : DsStatus.danger,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final playlists = ref.watch(musicPlaylistsProvider);
    final smartLists = ref.watch(musicSmartPlaylistsProvider);
    final open = _openId == null ? null : playlists.where((playlist) => playlist.id == _openId).firstOrNull;
    if (open != null) return _playlistDetail(open);
    if (_onlineOpen != null) {
      return MusicOnlinePlaylistDetail(info: _onlineOpen!, onBack: () => setState(() => _onlineOpen = null));
    }
    if (_online) {
      return MusicOnlinePlaylistBrowse(
        // The plaza's chosen view rides this page's state: the browser dies
        // on every tab flip and detail round-trip, the hand does not.
        hand: _onlineHand,
        mineCount: playlists.length,
        onOpen: (info) => setState(() => _onlineOpen = info),
        onBackToMine: () => setState(() => _online = false),
      );
    }

    final tabs = MusicSonglistTabs(
      online: _online,
      mineCount: playlists.length,
      onChanged: (online) {
        setState(() {
          _online = online;
          _onlineOpen = null;
        });
      },
    );

    // One toolbar row, the areas page's measure: the tabs take the leftover
    // width, the count and the verbs close the row. The verbs are the tool
    // glyphs the live module's pages run — named by their hover word, not by
    // a button-wide label — the playlist detail's own back row already wears
    // the same. 新建歌单 is not among them: the wall's first tile is that
    // door, under the viewer's eye at every width. A narrow page keeps the
    // tabs and the count alone and hands the verbs to the shell's head, the
    // live module's phone rule.
    final narrow = PageLayoutScope.isNarrow(context);
    final largeText = AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
    final headActions = narrow || largeText;
    final inset = PageLayoutScope.insetOf(context);
    Widget headTool({required String message, required DsIconData icon, required VoidCallback? onPressed}) => DsTooltip(
      excludeFromSemantics: true,
      message: message,
      child: DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: message,
        onPressed: onPressed,
        icon: DsIcon(icon),
      ),
    );
    final importButton = headTool(
      message: t.music.playlistImport,
      icon: DsIcons.arrowDownToLine,
      onPressed: () => unawaited(_import()),
    );
    final smartButton = headTool(
      message: t.music.smartCreate,
      icon: DsIcons.wand,
      onPressed: () => unawaited(_createSmart()),
    );
    final hasLists = playlists.isNotEmpty && !_online;
    final exportButton = _exportAllMenu(hasLists: hasLists);
    final Widget toolbar = PageHeadActionsScope(
      owner: NavigationItem.musicSonglist,
      actions: headActions
          ? [
              MusicToolAction(
                label: t.music.playlistImport,
                icon: DsIcons.arrowDownToLine,
                available: true,
                onPressed: () => unawaited(_import()),
              ),
              MusicToolAction(
                label: t.music.smartCreate,
                icon: DsIcons.wand,
                available: true,
                onPressed: () => unawaited(_createSmart()),
              ),
              // The export is the third verb, not the one a narrow page
              // drops: it rode the toolbar's own drop-down alone, so a phone
              // and a large-text window lost the whole library's export. On
              // the head it is a row like the others; its four choices open
              // as a panel — the drop-down has no anchor to hang from there.
              if (hasLists)
                HeadVerb(
                  icon: DsIcons.upload,
                  label: t.music.playlistExport,
                  onPressed: () => unawaited(_showExportPanel(context)),
                ),
            ]
          : const <Widget>[],
      active: headActions,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s4),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              // The tabs alone share out the row's leftover width. The count
              // and the verbs measure themselves in one tight group that
              // closes the row: a flexible count would claim half the
              // leftover and land the whole group mid-page.
              Expanded(child: tabs),
              if (!_online || !headActions)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s8,
                  children: [
                    if (!_online)
                      Text(
                        t.music.playlistsCount(count: playlists.length),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                      ),
                    if (!headActions) ...[importButton, smartButton, exportButton],
                  ],
                ),
            ],
          ),
        ),
      ),
    );

    if (playlists.isEmpty && smartLists.isEmpty && !_online) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toolbar,
          Expanded(
            child: Center(
              child: DsEmptyState(
                icon: DsIcon(MusicView.songlists.icon),
                title: Text(t.music.playlistsEmptyTitle),
                description: Text(t.music.playlistsEmptyDescription),
                actions: [
                  DsButton(
                    leading: const DsIcon(DsIcons.plus, size: 16),
                    onPressed: () => unawaited(_create()),
                    child: Text(t.music.playlistCreate),
                  ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    leading: const DsIcon(DsIcons.wand, size: 16),
                    onPressed: () => unawaited(_createSmart()),
                    child: Text(t.music.smartCreate),
                  ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    leading: const DsIcon(DsIcons.arrowDownToLine, size: 16),
                    onPressed: () => unawaited(_import()),
                    child: Text(t.music.playlistImport),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    // One wall of covers: the 新建歌单 tile first, then the smart lists —
    // questions rather than collections, wearing the wand — then the lists
    // that hold songs, each showing the records inside it. The reference's
    // lists page is one grid, not a rail over a grid.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        toolbar,
        Expanded(
          child: MusicPlaylistGrid<MusicPlaylist>(
            key: const PageStorageKey('music-songlists'),
            headCount: 1 + smartLists.length,
            headItemBuilder: (context, index) => index == 0
                ? _NewPlaylistTile(onPressed: () => unawaited(_create()))
                : _SmartListTile(
                    playlist: smartLists[index - 1],
                    onEdit: () => unawaited(showSmartPlaylistPanel(context, existing: smartLists[index - 1])),
                    onDelete: () => unawaited(_deleteSmart(smartLists[index - 1])),
                  ),
            items: playlists,
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
            itemBuilder: (context, playlist) => MusicPlaylistCard.own(
              playlist: playlist,
              onOpen: () => setState(() {
                _openId = playlist.id;
                _selecting = false;
                _selected.clear();
                _closeSearch();
              }),
              menuBuilder: (context) => MusicCardMenuButton(
                semanticLabel: t.music.moreActions,
                items: [
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.play),
                    label: Text(t.player.play),
                    onPressed: playlist.tracks.isEmpty
                        ? null
                        : () => unawaited(ref.read(musicPlayerProvider.notifier).playAll(playlist.tracks)),
                  ),
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.pencil),
                    label: Text(t.music.playlistRename),
                    onPressed: () => unawaited(_rename(playlist)),
                  ),
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.arrowUpFromLine),
                    label: Text(t.music.playlistExport),
                    onPressed: playlist.tracks.isEmpty ? null : () => unawaited(_export(playlist)),
                  ),
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.copy),
                    label: Text(t.music.duplicateTracks),
                    onPressed: playlist.tracks.isEmpty ? null : () => unawaited(_showDuplicates(playlist)),
                  ),
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.folderPlus),
                    label: Text(t.music.playlistAddLocal),
                    onPressed: () => unawaited(_addLocalSongs(playlist)),
                  ),
                  if (playlist.source != null && playlist.sourceListId != null)
                    DsMenuItem(
                      leading: const DsIcon(DsIcons.refreshCw),
                      label: Text(t.music.playlistUpdateOnline),
                      onPressed: () => unawaited(_updateOnline(playlist)),
                    ),
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.trash2),
                    label: Text(t.music.playlistDelete),
                    destructive: true,
                    onPressed: () => unawaited(_delete(playlist)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _playlistDetail(MusicPlaylist playlist) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    // The page's gutter, the same measure the live module's pages keep.
    final inset = PageLayoutScope.insetOf(context);
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    final player = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favouritesController = ref.read(musicFavouritesProvider.notifier);
    final controller = ref.read(musicPlaylistsProvider.notifier);
    final first = playlist.tracks.firstOrNull;
    final total = playlist.tracks.fold<Duration>(Duration.zero, (sum, song) => sum + (song.duration ?? Duration.zero));
    // The list search's hits, computed once for the detail body: the
    // selection's toolbar scopes 全选 to them, the table renders them. The
    // memo keeps a large list from walking for the same query every playing
    // tick, as it always has.
    final query = _searching ? (_searchField?.text.trim() ?? '') : '';
    final List<int>? hits;
    if (query.isEmpty) {
      hits = null;
    } else if (identical(_searchMemoKey?.$1, playlist.tracks) && _searchMemoKey!.$2 == query) {
      hits = _searchMemoHits;
    } else {
      hits = searchPlaylistTrackIndexes(playlist.tracks, query);
      _searchMemoKey = (playlist.tracks, query);
      _searchMemoHits = hits;
    }
    // The band's verbs: the in-list search, the selection, and the list's
    // own menu.
    final tools = <Widget>[
      MusicToolAction(
        label: t.music.listSearch,
        icon: DsIcons.search,
        available: playlist.tracks.isNotEmpty,
        onPressed: _toggleSearch,
      ),
      MusicToolAction(
        label: _selecting ? t.music.selectionCancel : t.music.selectionStart,
        icon: _selecting ? DsIcons.x : DsIcons.listChecks,
        available: playlist.tracks.isNotEmpty,
        onPressed: () => _setSelecting(selecting: !_selecting),
      ),
      // Hover names the menu trigger like its bar-side siblings do;
      // the screen-reader label is already on the anchor.
      DsTooltip(
        excludeFromSemantics: true,
        message: t.music.moreActions,
        child: DsMenuAnchor(
          semanticLabel: t.music.moreActions,
          items: [
            DsMenuItem(
              leading: const DsIcon(DsIcons.download),
              label: Text(t.music.downloadAll),
              onPressed: playlist.tracks.isEmpty ? null : () => unawaited(_downloadAll(playlist)),
            ),
            DsMenuItem(
              leading: const DsIcon(DsIcons.upload),
              label: Text(t.music.playlistExport),
              onPressed: playlist.tracks.isEmpty ? null : () => unawaited(_export(playlist)),
            ),
            DsMenuItem.submenu(
              leading: const DsIcon(DsIcons.arrowUpDown),
              label: Text(t.music.playlistSort),
              submenu: [
                // One row has nothing to order: the verbs stand down
                // the way 清空 does on an empty list, so a refusal
                // below can only be a failed write.
                DsMenuItem(
                  label: Text(t.music.sortByTitle),
                  onPressed: playlist.tracks.length < 2
                      ? null
                      : () => unawaited(_writeOr(controller.sortTracks(playlist.id, MusicPlaylistSort.title))),
                ),
                DsMenuItem(
                  label: Text(t.music.sortByArtist),
                  onPressed: playlist.tracks.length < 2
                      ? null
                      : () => unawaited(_writeOr(controller.sortTracks(playlist.id, MusicPlaylistSort.artist))),
                ),
                DsMenuItem(
                  label: Text(t.music.sortByAlbum),
                  onPressed: playlist.tracks.length < 2
                      ? null
                      : () => unawaited(_writeOr(controller.sortTracks(playlist.id, MusicPlaylistSort.album))),
                ),
                DsMenuItem(
                  label: Text(t.music.sortByDuration),
                  onPressed: playlist.tracks.length < 2
                      ? null
                      : () => unawaited(_writeOr(controller.sortTracks(playlist.id, MusicPlaylistSort.duration))),
                ),
                DsMenuItem(
                  label: Text(t.music.sortByShuffle),
                  onPressed: playlist.tracks.length < 2
                      ? null
                      : () => unawaited(_writeOr(controller.sortTracks(playlist.id, MusicPlaylistSort.shuffle))),
                ),
              ],
            ),
            DsMenuItem(
              leading: const DsIcon(DsIcons.pencil),
              label: Text(t.music.playlistRename),
              onPressed: () => unawaited(_rename(playlist)),
            ),
            DsMenuItem(
              leading: const DsIcon(DsIcons.x),
              label: Text(t.music.playlistClear),
              // An empty list has nothing to clear; running the verb
              // would only produce the controller's refusal.
              onPressed: playlist.tracks.isEmpty ? null : () => unawaited(_clear(playlist)),
            ),
            DsMenuItem(
              leading: const DsIcon(DsIcons.trash2),
              label: Text(t.music.playlistDelete),
              destructive: true,
              onPressed: () => unawaited(_delete(playlist)),
            ),
          ],
          builder: (context, controller, _) => DsButton.icon(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            semanticLabel: t.music.moreActions,
            onPressed: controller.toggle,
            icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
          ),
        ),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The back row the playlist details share: back to the wall of
          // the viewer's lists, the page's own name start-aligned.
          MusicDetailBackRow(
            title: t.music.songlistTabMine,
            onBack: () => setState(() {
              _openId = null;
              _selecting = false;
              _selected.clear();
              _closeSearch();
            }),
          ),
          // The head folds under a short viewport — capped at less than half
          // the column, scrollable inside — so the song list under it keeps
          // its room.
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.45),
              child: SingleChildScrollView(
                // The one detail head: the cover blurred into the block's own
                // backdrop, the name and its facts on it, the play pill
                // anchoring the verbs.
                child: MusicDetailHero(
                  kind: t.music.kindPlaylist,
                  fallbackIcon: DsIcons.listMusic,
                  coverUri: first?.coverUri,
                  fallbackTitle: playlist.name,
                  title: playlist.name,
                  facts: [
                    t.music.songsCount(count: playlist.tracks.length),
                    if (total > Duration.zero) musicDurationText(total),
                  ],
                  onPlayAll: playlist.tracks.isEmpty ? null : () => unawaited(player.playAll(playlist.tracks)),
                  playSemanticLabel: t.music.playAll,
                  playLabel: t.music.playAll,
                  actions: [
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      leading: const DsIcon(DsIcons.shuffle, size: 16),
                      onPressed: playlist.tracks.isEmpty
                          ? null
                          : () => unawaited(player.playAll([...playlist.tracks]..shuffle(math.Random()))),
                      child: Text(t.music.modeRandom),
                    ),
                    // The reference's header row: the whole list can be
                    // taken offline from here, not only from the menu.
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      leading: const DsIcon(DsIcons.download, size: 16),
                      onPressed: playlist.tracks.isEmpty ? null : () => unawaited(_downloadAll(playlist)),
                      child: Text(t.music.downloadAll),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // The band above the rows stays while they move: the count and the
          // list's verbs over the column titles, with the search field and
          // the selection's verbs standing between them while they are open.
          MusicTableBand(
            above: [
              if (_searching)
                Padding(
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
                  child: TvInputField(
                    controller: _searchField,
                    autofocus: true,
                    clearable: true,
                    placeholder: t.music.listSearch,
                    semanticLabel: t.music.listSearch,
                  ),
                ),
              if (_selecting)
                Padding(
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
                  // The selection's verbs wrap: the mode switch and six labelled
                  // buttons never share one row down to the window's 300 px floor.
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
                        t.music.selectionCount(count: _selected.length),
                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                      ),
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () => _toggleSelectAll(playlist, hits),
                        child: Text(
                          hits == null
                              ? (_selected.length == playlist.tracks.length
                                    ? t.music.selectionClear
                                    : t.music.selectionAll)
                              : (hits.isNotEmpty && hits.every(_selected.contains)
                                    ? t.music.selectionClear
                                    : t.music.selectionAll),
                        ),
                      ),
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        leading: const DsIcon(DsIcons.listMusic, size: 16),
                        onPressed: _selected.isEmpty
                            ? null
                            : () => unawaited(showAddTracksToPlaylistDialog(context, ref, _selectedTracks(playlist))),
                        child: Text(t.music.addToPlaylist),
                      ),
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        leading: const DsIcon(DsIcons.download, size: 16),
                        onPressed: _selected.isEmpty ? null : () => unawaited(_downloadSelected(playlist)),
                        child: Text(t.music.selectionDownload),
                      ),
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        leading: const DsIcon(DsIcons.arrowRightLeft, size: 16),
                        onPressed: _selected.isEmpty
                            ? null
                            : () => unawaited(
                                showMoveTracksToPlaylistDialog(context, ref, playlist.id, _selectedTracks(playlist)),
                              ),
                        child: Text(t.music.selectionMoveTo),
                      ),
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: _selected.isEmpty ? null : () => unawaited(_moveSelected(playlist)),
                        child: Text(t.music.selectionReposition),
                      ),
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: _selected.isEmpty ? null : () => unawaited(_removeSelected(playlist)),
                        child: Text(t.music.selectionRemove),
                      ),
                    ],
                  ),
                ),
            ],
            leading: Text(
              t.music.songsCount(count: playlist.tracks.length),
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            ),
            tools: tools,
          ),
          Expanded(
            child: Builder(
              builder: (context) {
                if (playlist.tracks.isEmpty) {
                  return Center(
                    child: DsEmptyState(
                      icon: DsIcon(MusicView.songlists.icon),
                      title: Text(t.music.playlistEmptyTitle),
                      description: Text(t.music.playlistEmptyDescription),
                    ),
                  );
                }
                if (hits != null && hits.isEmpty) {
                  return Center(
                    child: DsEmptyState(
                      icon: const DsIcon(DsIcons.searchX),
                      title: Text(t.music.listSearchEmpty),
                      description: Text(t.music.listSearchEmptyDesc),
                    ),
                  );
                }
                return ListView.builder(
                  // The detail's table shares the page gutter its head rides,
                  // and keeps a bottom the gesture bar can clear.
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
                  itemCount: hits?.length ?? playlist.tracks.length,
                  itemBuilder: (context, position) {
                    final index = hits?[position] ?? position;
                    final song = playlist.tracks[index];
                    final searching = hits != null;
                    return MusicSongRow(
                      track: song,
                      number: position + 1,
                      playing: playingKey == musicTrackKey(song),
                      favourite: favourites.contains(song),
                      selecting: _selecting,
                      selected: _selected.contains(index),
                      onSelected: _rangeMode
                          ? () => _selectRange(playlist.tracks, index, hits)
                          : () => _toggleSelected(song, index),
                      onPlay: () => unawaited(player.playAll(playlist.tracks, index: index)),
                      onFavourite: () => unawaited(favouritesController.toggle(song)),
                      // The row owns its position: removing one of two equal
                      // copies sheds that copy, and a refused write speaks
                      // instead of doing nothing.
                      onRemove: () => unawaited(_writeOr(controller.removeTracksAt(playlist.id, [index]))),
                      onPlayNext: () => unawaited(player.playNext(song)),
                      onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
                      onDownload: () => unawaited(downloadTrackWithToast(context, ref, song, listName: playlist.name)),
                      onToggleSource: () => unawaited(
                        showToggleSourceDialog(
                          context,
                          ref,
                          song,
                          onSwapped: (swapped) => unawaited(controller.replaceTrack(playlist.id, song, swapped)),
                        ),
                      ),
                      onMoveUp: searching || index == 0
                          ? null
                          : () => unawaited(_writeOr(controller.moveTrack(playlist.id, index, index - 1))),
                      onMoveDown: searching || index == playlist.tracks.length - 1
                          ? null
                          : () => unawaited(_writeOr(controller.moveTrack(playlist.id, index, index + 1))),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The reference's 重复歌曲 dialog: duplicate titles in one playlist, each
/// removable in place, with a sweep that keeps the first of every group.
final class _DuplicateTracksDialog extends ConsumerStatefulWidget {
  const _DuplicateTracksDialog({required this.playlistId});

  final String playlistId;

  @override
  ConsumerState<_DuplicateTracksDialog> createState() => _DuplicateTracksDialogState();
}

final class _DuplicateTracksDialogState extends ConsumerState<_DuplicateTracksDialog> {
  /// Removes the picked occurrences: each row is one copy, and a list can
  /// hold the same song twice — the value-equal remove of old took every
  /// copy down at once and toasted one.
  Future<void> _remove(List<(audio.MusicTrack, int)> occurrences) async {
    final count = occurrences.length;
    if (count == 0) return;
    // 「移除全部重复」一步删掉几十行，与选区批量移除同一个量级——同一句确认。
    if (count > 1) {
      final t = context.t;
      final confirmed = await showAppConfirm(
        context: context,
        title: t.music.selectionRemoveConfirmTitle(count: count),
        description: t.music.selectionRemoveConfirmDesc,
        confirmLabel: t.music.selectionRemove,
        cancelLabel: t.common.cancel,
        destructive: true,
      );
      if (!confirmed || !mounted) return;
    }
    final removed = await ref.read(musicPlaylistsProvider.notifier).removeTracksAt(widget.playlistId, [
      for (final (_, index) in occurrences) index,
    ]);
    if (!mounted) return;
    // The write can refuse — report it like the selection batch does instead
    // of telling the user rows are gone while they are still on screen.
    if (!removed) {
      showDsToast(context: context, title: context.t.music.playlistWriteFailed, status: DsStatus.danger);
      return;
    }
    showDsToast(
      context: context,
      title: context.t.music.selectionRemoveDone(count: count),
      status: DsStatus.success,
    );
  }

  void _play(audio.MusicTrack track, List<audio.MusicTrack> tracks) {
    final index = tracks.indexOf(track);
    if (index >= 0) unawaited(ref.read(musicPlayerProvider.notifier).playAll(tracks, index: index));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    MusicPlaylist? playlist;
    for (final candidate in ref.watch(musicPlaylistsProvider)) {
      if (candidate.id == widget.playlistId) playlist = candidate;
    }
    final tracks = playlist?.tracks ?? const <audio.MusicTrack>[];
    final groups = duplicateTrackGroups(tracks);
    // Each row is one occurrence with its position in the list, not one song
    // value — the sweep keeps the first copy of every group because the
    // others are the ones it names, not because their values differ.
    final duplicates = <(audio.MusicTrack, int)>[];
    final extras = <(audio.MusicTrack, int)>[];
    for (final group in groups) {
      var from = 0;
      for (var i = 0; i < group.length; i++) {
        final at = tracks.indexOf(group[i], from);
        if (at < 0) continue;
        duplicates.add((group[i], at));
        if (i > 0) extras.add((group[i], at));
        from = at + 1;
      }
    }
    final settings = ref.watch(musicPlaybackSettingsProvider);
    final sourceNames = {
      for (final source in ref.watch(musicSourceListProvider))
        source.id: musicSourceDisplayName(t, settings.sourceNameType, source.id, source.name),
    };
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    final favourites = ref.watch(musicFavouritesProvider);
    return AppDialog(
      title: Text(playlist?.name ?? t.music.duplicateTracks),
      description: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          Text(
            t.music.duplicatesFound(count: duplicates.length),
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          ),
          SizedBox(
            height: 360,
            child: duplicates.isEmpty
                ? Center(
                    child: Text(t.music.duplicatesNone, style: theme.typography.body.copyWith(color: colors.textMuted)),
                  )
                : ListView.builder(
                    itemCount: duplicates.length,
                    itemBuilder: (context, index) {
                      final (track, at) = duplicates[index];
                      final source = sourceNames[track.sourceId] ?? '';
                      final subtitle = [
                        track.artist,
                        if (source.isNotEmpty) source,
                      ].where((part) => part.isNotEmpty).join(' · ');
                      return MusicSongRow(
                        track: track,
                        number: index + 1,
                        playing: playingKey == musicTrackKey(track),
                        favourite: favourites.contains(track),
                        subtitle: subtitle.isEmpty ? null : subtitle,
                        onPlay: () => _play(track, tracks),
                        onFavourite: () => unawaited(ref.read(musicFavouritesProvider.notifier).toggle(track)),
                        onRemove: () => unawaited(_remove([(track, at)])),
                      );
                    },
                  ),
          ),
        ],
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: extras.isEmpty ? null : () => unawaited(_remove(extras)),
          child: Text(t.music.duplicatesRemoveAll),
        ),
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.close),
        ),
      ],
    );
  }
}

/// The wall's first tile: 新建歌单, the reference's dashed square at the head
/// of its lists — a plus and the words inside a dashed outline that fills
/// with the accent tint under the pointer. The square takes the cover's
/// place and leaves the information block under it empty, so it stands on
/// the wall's own line with the cards.
final class _NewPlaylistTile extends StatelessWidget {
  const _NewPlaylistTile({required this.onPressed});

  final VoidCallback onPressed;

  /// The dashed outline's stroke, and its dashes and gaps.
  static const double _stroke = 1.5;
  static const double _dash = 6;
  static const double _gap = 5;

  /// The plus glyph.
  static const double _glyph = 32;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final radius = BorderRadius.circular(theme.radii.card);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: DsPressable(
            onPressed: onPressed,
            semanticLabel: t.music.playlistCreate,
            builder: (context, states, _) {
              // Focus fills the tile as well: the module's hovered||focused
              // rule, so a keyboard walk sees the same door a pointer does.
              final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
              final motion = DsTheme.of(context).motion;
              return AnimatedContainer(
                duration: motion.toneDuration,
                curve: motion.toneCurve,
                decoration: BoxDecoration(
                  color: lit ? colors.accentTint : const Color(0x00000000),
                  borderRadius: radius,
                ),
                child: DsDashedBorder(
                  color: lit ? colors.accent : colors.borderControl,
                  width: _stroke,
                  dashLength: _dash,
                  dashGap: _gap,
                  borderRadius: radius,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: DsSpace.s8,
                      children: [
                        DsIcon(DsIcons.plus, size: _glyph, color: lit ? colors.accentText : colors.textMuted),
                        Text(
                          t.music.playlistCreate,
                          style: theme.typography.caption.copyWith(color: lit ? colors.accentText : colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// One smart list as a card of the wall: the mosaic of the songs it answers
/// with today under the wand capsule, and the ⋮ offering to play it, to open
/// its rules again, and to remove it.
final class _SmartListTile extends ConsumerWidget {
  const _SmartListTile({required this.playlist, required this.onEdit, required this.onDelete});

  final MusicSmartPlaylist playlist;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    // The live songs, so the card's cover and count answer like the page
    // would today.
    final tracks = ref.watch(musicSmartTracksProvider(playlist.id));
    return MusicPlaylistCard.smart(
      name: playlist.name,
      tracks: tracks,
      onOpen: () => openMusicSmartList(context, id: playlist.id),
      menuBuilder: (context) => MusicCardMenuButton(
        semanticLabel: t.music.moreActions,
        items: [
          DsMenuItem(
            leading: const DsIcon(DsIcons.play),
            label: Text(t.player.play),
            onPressed: tracks.isEmpty ? null : () => unawaited(ref.read(musicPlayerProvider.notifier).playAll(tracks)),
          ),
          DsMenuItem(leading: const DsIcon(DsIcons.pencil), label: Text(t.music.smartEdit), onPressed: onEdit),
          DsMenuItem(
            leading: const DsIcon(DsIcons.trash2),
            label: Text(t.music.smartDelete),
            destructive: true,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
