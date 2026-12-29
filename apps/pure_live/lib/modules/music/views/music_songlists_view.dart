import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/browse/music_lx_browse_providers.dart' show musicPlazaSources, musicSourceHasPlaza;
import 'package:pure_live/modules/music/library/playlists/music_playlists.dart';
import 'package:pure_live/modules/music/library/smart/music_smart_playlists.dart'
    show MusicSmartPlaylist, musicSmartPlaylistsProvider, musicSmartTracksProvider;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart' show MusicPlaylistInfo;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider, musicSourceProvider;
import 'package:pure_live/modules/music/views/music_online_playlists_view.dart';
import 'package:pure_live/modules/music/views/music_playlist_card.dart'
    show MusicCardMenuButton, MusicPlaylistCard, MusicPlaylistGrid;
import 'package:pure_live/modules/music/widgets/music_actions.dart' show showCreatePlaylistDialog;
import 'package:pure_live/modules/music/widgets/music_playlist_file_actions.dart';
import 'package:pure_live/modules/music/widgets/music_smart_rules.dart' show openMusicSmartList, showSmartPlaylistPanel;
import 'package:pure_live/shared/network/failure_text.dart' show networkFailureText;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;

/// 歌单 page body: `我的歌单 / 在线歌单` tabs over one wall. Opening any own
/// list or online plaza list pushes `MusicPlaylistDetailPage` on the root
/// navigator, so system back / TV back / Esc pop naturally and the wall's
/// scroll and tab position survive beneath it.
final class MusicPlaylistsView extends ConsumerStatefulWidget {
  const MusicPlaylistsView({this.initialOnlineOpen, this.startOnline = false, this.onOpened, super.key});

  final MusicPlaylistInfo? initialOnlineOpen;
  final bool startOnline;
  final VoidCallback? onOpened;

  @override
  ConsumerState<MusicPlaylistsView> createState() => MusicPlaylistsViewState();
}

final class MusicPlaylistsViewState extends ConsumerState<MusicPlaylistsView> {
  bool _online = false;
  late final MusicOnlineBrowseHand _onlineHand = MusicOnlineBrowseHand();

  @override
  void initState() {
    super.initState();
    _online = widget.startOnline || widget.initialOnlineOpen != null;
    _onlineHand.sourceId = _initialPlazaSourceId();
    final initialOpen = widget.initialOnlineOpen;
    if (initialOpen != null || widget.startOnline) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onOpened?.call();
        if (initialOpen != null) _openOnlineInfo(initialOpen);
      });
    }
  }

  @override
  void didUpdateWidget(MusicPlaylistsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialOnlineOpen != null && widget.initialOnlineOpen != oldWidget.initialOnlineOpen) {
      setState(() => _online = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.initialOnlineOpen == null) return;
        _openOnlineInfo(widget.initialOnlineOpen!);
      });
    } else if (widget.startOnline && !oldWidget.startOnline) {
      setState(() => _online = true);
    }
  }

  String _initialPlazaSourceId() {
    final sources = ref.read(musicSourceListProvider);
    final preferred = ref.read(musicSourceProvider).id;
    if (musicSourceHasPlaza(sources, preferred)) return preferred;
    return musicPlazaSources(sources).firstOrNull?.id ?? preferred;
  }

  void _openOwn(MusicPlaylist playlist) {
    unawaited(
      context.push(RouteNames.musicPlaylistFor(sourceId: 'own', playlistId: playlist.id, title: playlist.name)),
    );
  }

  void _openOnlineInfo(MusicPlaylistInfo info) {
    final sourceId = _onlineHand.sourceId ?? _initialPlazaSourceId();
    unawaited(
      context.push(
        RouteNames.musicPlaylistFor(
          sourceId: sourceId,
          playlistId: info.id,
          title: info.name.isEmpty ? null : info.name,
        ),
      ),
    );
  }

  Future<void> _createOwn() async {
    final playlist = await showCreatePlaylistDialog(context, ref);
    if (playlist != null && mounted) _openOwn(playlist);
  }

  Future<void> _createSmart() async {
    await showSmartPlaylistPanel(context);
  }

  Future<void> _deleteOwn(MusicPlaylist playlist) async {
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
      showDsToast(context: context, title: t.music.playlistWriteFailed, status: DsStatus.danger);
    }
  }

  Future<void> _exportAllTxt() async {
    final t = context.t;
    try {
      final directory = ref.read(appPathsProvider).music.path;
      final path = p.join(directory, 'lx_lists_all.txt');
      await ref.read(musicPlaylistsProvider.notifier).exportToTextFile(path);
      if (mounted) {
        showDsToast(context: context, title: t.music.playlistExportDone(path: path), status: DsStatus.success);
      }
    } on Object catch (failure) {
      if (mounted) {
        showDsToast(
          context: context,
          title: t.music.playlistExportFailed(error: networkFailureText(failure)),
          status: DsStatus.danger,
        );
      }
    }
  }

  Future<void> _exportAllCsv() async {
    final t = context.t;
    try {
      final directory = ref.read(appPathsProvider).music.path;
      final path = p.join(directory, 'lx_lists_all.csv');
      await ref.read(musicPlaylistsProvider.notifier).exportToCsvFile(path, header: t.music.exportCsvHeader);
      if (mounted) {
        showDsToast(context: context, title: t.music.playlistExportDone(path: path), status: DsStatus.success);
      }
    } on Object catch (failure) {
      if (mounted) {
        showDsToast(
          context: context,
          title: t.music.playlistExportFailed(error: networkFailureText(failure)),
          status: DsStatus.danger,
        );
      }
    }
  }

  Future<void> _exportEachTxt() async {
    final t = context.t;
    try {
      final directory = ref.read(appPathsProvider).music.path;
      await ref.read(musicPlaylistsProvider.notifier).exportToTextDirectory(directory);
      if (mounted) showDsToast(context: context, title: t.music.playlistExportEachDone, status: DsStatus.success);
    } on Object catch (failure) {
      if (mounted) {
        showDsToast(
          context: context,
          title: t.music.playlistExportFailed(error: networkFailureText(failure)),
          status: DsStatus.danger,
        );
      }
    }
  }

  Future<void> _exportEachCsv() async {
    final t = context.t;
    try {
      final directory = ref.read(appPathsProvider).music.path;
      await ref.read(musicPlaylistsProvider.notifier).exportToCsvDirectory(directory, header: t.music.exportCsvHeader);
      if (mounted) showDsToast(context: context, title: t.music.playlistExportEachDone, status: DsStatus.success);
    } on Object catch (failure) {
      if (mounted) {
        showDsToast(
          context: context,
          title: t.music.playlistExportFailed(error: networkFailureText(failure)),
          status: DsStatus.danger,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final playlists = ref.watch(musicPlaylistsProvider);
    final smartLists = ref.watch(musicSmartPlaylistsProvider);
    final player = ref.read(musicPlayerProvider.notifier);

    // ONE stable tabs toolbar for both shelves; verbs stay in the page and
    // never vanish into a shell head hand-off. Import supports .json/.lxmc;
    // export offers only real TXT/CSV/JSON (never LXMC export).
    final actions = <Widget>[
      DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: t.music.playlistImport,
        onPressed: () => unawaited(importPlaylistFilePicker(context, ref)),
        icon: const DsIcon(DsIcons.arrowDownToLine, size: 16),
      ),
      DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: t.music.smartCreate,
        onPressed: () => unawaited(_createSmart()),
        icon: const DsIcon(DsIcons.wand, size: 16),
      ),
      if (playlists.isNotEmpty)
        DsMenuAnchor(
          semanticLabel: t.music.playlistExport,
          align: DsAlign.end,
          items: [
            DsMenuItem(
              leading: const DsIcon(DsIcons.fileText),
              label: Text(t.music.exportTextAll),
              onPressed: () => unawaited(_exportAllTxt()),
            ),
            DsMenuItem(
              leading: const DsIcon(DsIcons.fileText),
              label: Text(t.music.exportCsvAll),
              onPressed: () => unawaited(_exportAllCsv()),
            ),
            DsMenuItem(
              leading: const DsIcon(DsIcons.folderOutput),
              label: Text(t.music.exportTextEach),
              onPressed: () => unawaited(_exportEachTxt()),
            ),
            DsMenuItem(
              leading: const DsIcon(DsIcons.folderOutput),
              label: Text(t.music.exportCsvEach),
              onPressed: () => unawaited(_exportEachCsv()),
            ),
          ],
          builder: (context, menu, _) => DsTooltip(
            excludeFromSemantics: true,
            message: t.music.playlistExport,
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.music.playlistExport,
              onPressed: menu.toggle,
              icon: const DsIcon(DsIcons.upload, size: 16),
            ),
          ),
        ),
    ];

    final toolbar = Padding(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s4),
      child: MusicSonglistTabs(
        online: _online,
        mineCount: playlists.length,
        onChanged: (online) => setState(() => _online = online),
        actions: actions,
      ),
    );

    if (_online) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toolbar,
          Expanded(
            child: MusicOnlinePlaylistBrowse(
              hand: _onlineHand,
              mineCount: playlists.length,
              onOpen: _openOnlineInfo,
              onBackToMine: () => setState(() => _online = false),
            ),
          ),
        ],
      );
    }

    if (playlists.isEmpty && smartLists.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toolbar,
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight > 32 ? constraints.maxHeight - 32 : 0.0,
                  ),
                  child: Center(
                    child: DsEmptyState(
                      icon: DsIcon(MusicView.songlists.icon),
                      title: Text(t.music.playlistsEmptyTitle),
                      description: Text(t.music.playlistsEmptyDescription),
                      actions: [
                        DsButton(
                          leading: const DsIcon(DsIcons.plus, size: 16),
                          onPressed: () => unawaited(_createOwn()),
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
                          onPressed: () => unawaited(importPlaylistFilePicker(context, ref)),
                          child: Text(t.music.playlistImport),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        toolbar,
        Expanded(
          child: MusicPlaylistGrid<MusicPlaylist>(
            key: const PageStorageKey('music-songlists'),
            headCount: 1 + smartLists.length,
            headItemBuilder: (context, index) => index == 0
                ? _NewPlaylistTile(onPressed: () => unawaited(_createOwn()))
                : _SmartListTile(
                    playlist: smartLists[index - 1],
                    onEdit: () => unawaited(showSmartPlaylistPanel(context, existing: smartLists[index - 1])),
                    onDelete: () => unawaited(_deleteSmart(smartLists[index - 1])),
                  ),
            items: playlists,
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24),
            itemBuilder: (context, playlist) => MusicPlaylistCard.own(
              playlist: playlist,
              onOpen: () => _openOwn(playlist),
              onPlay: playlist.tracks.isEmpty
                  ? null
                  : () => unawaited(player.playAll(playlist.tracks)),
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
                    onPressed: () => unawaited(renameOwnPlaylistDialog(context, ref, playlist)),
                  ),
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.arrowUpFromLine),
                    label: Text(t.music.playlistExport),
                    onPressed: () => unawaited(exportOwnPlaylistJson(context, ref, playlist)),
                  ),
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.copy),
                    label: Text(t.music.duplicateTracks),
                    onPressed: playlist.tracks.isEmpty
                        ? null
                        : () => unawaited(showPlaylistDuplicatesDialog(context, playlist.id)),
                  ),
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.folderPlus),
                    label: Text(t.music.playlistAddLocal),
                    onPressed: () => unawaited(addLocalFilesToPlaylist(context, ref, playlist)),
                  ),
                  if (playlist.source != null && playlist.sourceListId != null)
                    DsMenuItem(
                      leading: const DsIcon(DsIcons.refreshCw),
                      label: Text(t.music.playlistUpdateOnline),
                      onPressed: () => unawaited(updateLinkedPlaylistOnline(context, ref, playlist)),
                    ),
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.trash2),
                    label: Text(t.music.playlistDelete),
                    destructive: true,
                    onPressed: () => unawaited(_deleteOwn(playlist)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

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
    if (removed || !mounted) return;
    showDsToast(context: context, title: t.music.smartWriteFailed, status: DsStatus.danger);
  }
}

final class _NewPlaylistTile extends StatelessWidget {
  const _NewPlaylistTile({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final radius = BorderRadius.circular(theme.radii.card);
    return Align(
      alignment: Alignment.topCenter,
      child: AspectRatio(
        aspectRatio: 1,
        child: DsPressable(
          onPressed: onPressed,
          semanticLabel: t.music.playlistCreate,
          builder: (context, states, _) {
            final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
            final motion = theme.motion;
            return AnimatedContainer(
              duration: motion.toneDuration,
              curve: motion.toneCurve,
              decoration: BoxDecoration(
                color: lit ? colors.accentTint : const Color(0x00000000),
                borderRadius: radius,
              ),
              child: DsDashedBorder(
                color: lit ? colors.accent : colors.borderControl,
                width: 1.5,
                dashLength: 6,
                dashGap: 5,
                borderRadius: radius,
                child: Padding(
                  padding: const EdgeInsets.all(DsSpace.s8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: DsSpace.s8,
                    children: [
                      DsIcon(DsIcons.plus, size: 30, color: lit ? colors.accentText : colors.textMuted),
                      Text(
                        t.music.playlistCreate,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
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
    );
  }
}

final class _SmartListTile extends ConsumerWidget {
  const _SmartListTile({required this.playlist, required this.onEdit, required this.onDelete});

  final MusicSmartPlaylist playlist;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final tracks = ref.watch(musicSmartTracksProvider(playlist.id));
    return MusicPlaylistCard.smart(
      name: playlist.name,
      tracks: tracks,
      onOpen: () => openMusicSmartList(context, id: playlist.id),
      onPlay: tracks.isEmpty ? null : () => unawaited(ref.read(musicPlayerProvider.notifier).playAll(tracks)),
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
