import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData, HardwareKeyboard, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:open_file/open_file.dart' show OpenFile, ResultType;
import 'package:pure_live/app/navigation/shell_navigation.dart' show pushFromOverlay;
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/browse/browse/music_browse.dart'
    show musicAlbumSourceIn, musicArtistSourceIn, musicTrackRelationsIn;
import 'package:pure_live/modules/music/library/comments/music_comments.dart' show musicCommentsSourceIn;
import 'package:pure_live/modules/music/library/dislikes/music_dislikes.dart' show musicDislikesProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/library/playlists/music_playlists.dart'
    show MusicPlaylist, musicPlaylistsProvider;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show musicPlaybackSettingsProvider, musicSourceDisplayName;
import 'package:pure_live/modules/music/sources/registry/music_source.dart'
    show musicAllSourcesProvider, musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_browse_links.dart'
    show musicTrackArtistId, openMusicAlbum, openMusicArtist, openMusicSimilar;
import 'package:pure_live/modules/music/widgets/music_comments_panel.dart' show showMusicCommentsPanel;
import 'package:pure_live/modules/music/widgets/music_tag_edit.dart' show showEditTrackTagsPanel;
import 'package:pure_live/shared/layout/bottom_overlay_inset.dart' show BottomOverlayInset;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// Whether the keyboard's current focus is typing into an [EditableText]
/// (checking the focus node itself and every ancestor). Page-level shortcuts
/// for Space, arrows and Escape must stand down while it is true.
bool musicTextInputFocused() {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return false;
  if (context.widget is EditableText) return true;
  var editing = false;
  context.visitAncestorElements((element) {
    if (element.widget is EditableText) {
      editing = true;
      return false;
    }
    return true;
  });
  return editing;
}

/// A [ShortcutActivator] wrapper that never fires while an editable text
/// field holds focus — the in-module equivalent of the room's activator.
@immutable
final class MusicNotWhileEditingActivator implements ShortcutActivator {
  const MusicNotWhileEditingActivator(this.activator);

  final ShortcutActivator activator;

  @override
  bool accepts(KeyEvent event, HardwareKeyboard state) => !musicTextInputFocused() && activator.accepts(event, state);

  @override
  Iterable<LogicalKeyboardKey>? get triggers => activator.triggers;

  @override
  String debugDescribeKeys() => activator.debugDescribeKeys();

  @override
  bool operator ==(Object other) => other is MusicNotWhileEditingActivator && other.activator == activator;

  @override
  int get hashCode => activator.hashCode;
}

/// Bottom margin a floating panel keeps so a visible mini bar or player Dock
/// stays uncovered (height + 8). Computed once when opening the panel.
double musicPanelBottomClearance(BuildContext context, WidgetRef ref, {double? stageDockHeight}) {
  final overlayInset = BottomOverlayInset.of(context);
  if (stageDockHeight != null) return stageDockHeight + 8;
  final hasMiniBar = ref.read(musicPlayerProvider.select((state) => state.track != null));
  return (hasMiniBar ? 68 : 0) + overlayInset;
}

/// The viewer's wording for [sourceId]: local files read 本地音乐 rather than
/// the bare `'local'` key, and known platforms honour the alias choice.
String musicTrackSourceLabel(WidgetRef ref, Translations t, String sourceId) {
  if (sourceId.isEmpty || sourceId == audio.MusicTrack.localSourceId) return t.music.localSourceName;
  final sources = ref.watch(musicAllSourcesProvider);
  final matched = sources.where((entry) => entry.id == sourceId).firstOrNull;
  if (matched == null) return sourceId;
  final settings = ref.watch(musicPlaybackSettingsProvider);
  return musicSourceDisplayName(t, settings.sourceNameType, matched.id, matched.name);
}

/// Opens a local file or its folder with the OS handler, toasting on refusal
/// instead of leaking a plugin error into the zone.
Future<void> openMusicLocalPath(BuildContext context, String path) async {
  if (path.trim().isEmpty) return;
  var failed = false;
  try {
    final result = await OpenFile.open(path);
    failed = result.type != ResultType.done;
  } on Object {
    failed = true;
  }
  if (failed && context.mounted) {
    showDsToast(context: context, title: context.t.settings.downloadOpenFailed, status: DsStatus.danger);
  }
}

/// The parent folder of a file path (both separators), or empty when none.
String musicParentFolderOf(String path) {
  final at = path.lastIndexOf(RegExp(r'[\\/]'));
  if (at <= 0) return '';
  return path.substring(0, at);
}

/// One verb in a track's unified action sheet/menu.
final class MusicMenuAction {
  const MusicMenuAction({
    required this.id,
    required this.section,
    required this.icon,
    required this.label,
    this.onPressed,
    this.destructive = false,
    this.checked,
  });

  final String id;
  final int section;
  final DsIconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool destructive;
  final bool? checked;
}

/// The ONE track menu builder for every row's `⋮`, right-click, long-press,
/// TV `⋮` and the player page's track `⋮`. Entries appear only when the
/// track's own platform carries the capability; verbs already drawn inline
/// in [inlineIds] are omitted so the same screen never shows a verb twice.
List<MusicMenuAction> buildMusicTrackMenuActions(
  BuildContext context,
  WidgetRef ref, {
  required audio.MusicTrack track,
  bool? favourite,
  VoidCallback? onFavourite,
  VoidCallback? onPlayNext,
  bool hidePlayNext = false,
  VoidCallback? onAddToPlaylist,
  VoidCallback? onDownload,
  bool hideDownload = false,
  VoidCallback? onToggleSource,
  VoidCallback? onEditTags,
  VoidCallback? onRemove,
  String? removeLabel,
  VoidCallback? onMoveUp,
  VoidCallback? onMoveDown,
  Set<String> inlineIds = const {},
  bool allowExportJson = true,
  double bottomClearance = 0,
}) {
  final t = context.t;
  final sources = ref.watch(musicSourceListProvider);
  final player = ref.read(musicPlayerProvider.notifier);
  final favController = ref.read(musicFavouritesProvider.notifier);
  final isFav = favourite ?? ref.read(musicFavouritesProvider).contains(track);
  final disliked = ref.watch(musicDislikesProvider).contains(musicTrackKey(track));
  final isLocal = track.isLocal;
  final canArtist = !isLocal && track.artist.trim().isNotEmpty && musicArtistSourceIn(sources, track.sourceId) != null;
  final canAlbum =
      !isLocal && (track.albumId ?? '').trim().isNotEmpty && musicAlbumSourceIn(sources, track.sourceId) != null;
  final canSimilar = !isLocal && musicTrackRelationsIn(sources, track.sourceId) != null;
  final canComments = !isLocal && musicCommentsSourceIn(sources, track.sourceId) != null;
  final localPath = track.localPath;

  bool wants(String id) => !inlineIds.contains(id);

  final actions = <MusicMenuAction>[
    if (!hidePlayNext && wants('playNext'))
      MusicMenuAction(
        id: 'playNext',
        section: 0,
        icon: DsIcons.listPlus,
        label: t.music.playNext,
        onPressed: onPlayNext ?? () => unawaited(player.playNext(track)),
      ),
    if (wants('queueEnd'))
      MusicMenuAction(
        id: 'queueEnd',
        section: 0,
        icon: DsIcons.listMusic,
        label: t.music.addToQueueEnd,
        onPressed: () => unawaited(_enqueueEnd(context, ref, track)),
      ),
    if (wants('addToPlaylist'))
      MusicMenuAction(
        id: 'addToPlaylist',
        section: 0,
        icon: DsIcons.listMusic,
        label: t.music.addToPlaylist,
        onPressed: onAddToPlaylist ?? () => unawaited(showAddToPlaylistDialog(context, ref, track)),
      ),
    if (canAlbum && wants('viewAlbum'))
      MusicMenuAction(
        id: 'viewAlbum',
        section: 1,
        icon: DsIcons.discAlbum,
        label: t.music.viewAlbum,
        onPressed: () => openMusicAlbum(context, sourceId: track.sourceId, albumId: track.albumId!),
      ),
    if (canArtist && wants('viewArtist'))
      MusicMenuAction(
        id: 'viewArtist',
        section: 1,
        icon: DsIcons.userRound,
        label: t.music.viewArtist,
        onPressed: () => openMusicArtist(
          context,
          sourceId: track.sourceId,
          artist: track.artist,
          artistId: musicTrackArtistId(track),
        ),
      ),
    if (canSimilar && wants('similar'))
      MusicMenuAction(
        id: 'similar',
        section: 1,
        icon: DsIcons.sparkles,
        label: t.music.similarTracks,
        onPressed: () => openMusicSimilar(context, track: track),
      ),
    if (canComments && wants('comments'))
      MusicMenuAction(
        id: 'comments',
        section: 1,
        icon: DsIcons.messageCircle,
        label: t.music.comments,
        onPressed: () => unawaited(showMusicCommentsPanel(context, track: track, bottomClearance: bottomClearance)),
      ),
    if (wants('favourite'))
      MusicMenuAction(
        id: 'favourite',
        section: 2,
        icon: DsIcons.heart,
        label: isFav ? t.music.unfavourite : t.music.favourite,
        checked: isFav,
        onPressed: onFavourite ?? () => unawaited(favController.toggle(track)),
      ),
    if (onMoveUp != null && wants('moveUp'))
      MusicMenuAction(id: 'moveUp', section: 2, icon: DsIcons.arrowUp, label: t.music.moveUp, onPressed: onMoveUp),
    if (onMoveDown != null && wants('moveDown'))
      MusicMenuAction(
        id: 'moveDown',
        section: 2,
        icon: DsIcons.arrowDown,
        label: t.music.moveDown,
        onPressed: onMoveDown,
      ),
    if (onRemove != null && wants('remove'))
      MusicMenuAction(
        id: 'remove',
        section: 2,
        icon: DsIcons.x,
        label: removeLabel ?? t.music.removeSong,
        destructive: true,
        onPressed: onRemove,
      ),
    if (isLocal) ...[
      if (wants('editTags'))
        MusicMenuAction(
          id: 'editTags',
          section: 3,
          icon: DsIcons.edit,
          label: t.music.editTags,
          onPressed: onEditTags ?? () => unawaited(showEditTrackTagsPanel(context, ref, track)),
        ),
      if (localPath != null && localPath.trim().isNotEmpty && wants('localFolder'))
        MusicMenuAction(
          id: 'localFolder',
          section: 3,
          icon: DsIcons.folderOpen,
          label: t.music.openFileLocation,
          onPressed: () => unawaited(openMusicLocalPath(context, musicParentFolderOf(localPath))),
        ),
    ],
    if (!isLocal && !hideDownload && wants('download'))
      MusicMenuAction(
        id: 'download',
        section: 3,
        icon: DsIcons.download,
        label: t.music.download,
        onPressed: onDownload ?? () => unawaited(downloadTrackWithToast(context, ref, track)),
      ),
    if (!isLocal && wants('toggleSource'))
      MusicMenuAction(
        id: 'toggleSource',
        section: 3,
        icon: DsIcons.arrowRightLeft,
        label: t.music.toggleSource,
        onPressed: onToggleSource ?? () => unawaited(showToggleSourceDialog(context, ref, track)),
      ),
    if (isLocal && allowExportJson && wants('exportJson'))
      MusicMenuAction(
        id: 'exportJson',
        section: 3,
        icon: DsIcons.arrowUpFromLine,
        label: t.music.exportTrackJson,
        onPressed: () => unawaited(_exportSingleTrackJson(context, ref, track)),
      ),
    if (wants('dislike'))
      MusicMenuAction(
        id: 'dislike',
        section: 4,
        icon: DsIcons.ban,
        label: disliked ? t.music.undislike : t.music.dislike,
        onPressed: () => unawaited(_toggleTrackDislike(context, ref, track)),
      ),
    if (wants('details'))
      MusicMenuAction(
        id: 'details',
        section: 5,
        icon: DsIcons.info,
        label: t.music.songDetails,
        onPressed: () => unawaited(showMusicTrackDetailsDialog(context, ref, track)),
      ),
    if (wants('copy'))
      MusicMenuAction(
        id: 'copy',
        section: 5,
        icon: DsIcons.copy,
        label: t.music.copySongName,
        onPressed: () => unawaited(_copyTrackName(context, track)),
      ),
  ];

  return actions;
}

/// Ready-to-render `DsMenuItem`/`DsMenuDivider` widgets from [actions],
/// filtering out disabled verbs and collapsing empty/duplicate dividers.
List<Widget> musicMenuWidgetsFromActions(Iterable<MusicMenuAction> actions) {
  final sorted = actions.where((action) => action.onPressed != null).toList(growable: false)
    ..sort((a, b) => a.section.compareTo(b.section));
  final widgets = <Widget>[];
  var lastSection = -1;
  for (final action in sorted) {
    if (lastSection >= 0 && action.section != lastSection) {
      widgets.add(const DsMenuDivider());
    }
    lastSection = action.section;
    widgets.add(
      DsMenuItem(
        leading: DsIcon(action.icon),
        label: Text(action.label),
        onPressed: action.onPressed,
        destructive: action.destructive,
        checked: action.checked,
        checkRole: DsMenuCheckRole.checkbox,
      ),
    );
  }
  return widgets;
}

/// Convenience wrapper returning [DsMenuItem]s directly for [DsContextMenuRegion]
/// and [DsMenuAnchor] from one shared build.
List<Widget> buildMusicTrackMenuWidgets(
  BuildContext context,
  WidgetRef ref, {
  required audio.MusicTrack track,
  bool? favourite,
  VoidCallback? onFavourite,
  VoidCallback? onPlayNext,
  bool hidePlayNext = false,
  VoidCallback? onAddToPlaylist,
  VoidCallback? onDownload,
  bool hideDownload = false,
  VoidCallback? onToggleSource,
  VoidCallback? onEditTags,
  VoidCallback? onRemove,
  String? removeLabel,
  VoidCallback? onMoveUp,
  VoidCallback? onMoveDown,
  Set<String> inlineIds = const {},
  bool allowExportJson = true,
  double bottomClearance = 0,
}) {
  return musicMenuWidgetsFromActions(
    buildMusicTrackMenuActions(
      context,
      ref,
      track: track,
      favourite: favourite,
      onFavourite: onFavourite,
      onPlayNext: onPlayNext,
      hidePlayNext: hidePlayNext,
      onAddToPlaylist: onAddToPlaylist,
      onDownload: onDownload,
      hideDownload: hideDownload,
      onToggleSource: onToggleSource,
      onEditTags: onEditTags,
      onRemove: onRemove,
      removeLabel: removeLabel,
      onMoveUp: onMoveUp,
      onMoveDown: onMoveDown,
      inlineIds: inlineIds,
      allowExportJson: allowExportJson,
      bottomClearance: bottomClearance,
    ),
  );
}

/// Shows what the track knows about itself. Artist/album links render only
/// when the track's platform carries that page capability, and opening them
/// closes this dialog before pushing via [pushFromOverlay].
Future<void> showMusicTrackDetailsDialog(BuildContext context, WidgetRef ref, audio.MusicTrack track) {
  final t = context.t;
  final colors = DsTheme.colorsOf(context);
  final theme = DsTheme.of(context);
  final sources = ref.read(musicSourceListProvider);
  final canArtist = !track.isLocal && track.artist.isNotEmpty && musicArtistSourceIn(sources, track.sourceId) != null;
  final canAlbum =
      !track.isLocal && (track.albumId ?? '').isNotEmpty && musicAlbumSourceIn(sources, track.sourceId) != null;
  final sourceLabel = musicTrackSourceLabel(ref, t, track.sourceId);
  final qualities = [for (final q in track.qualities) q.id].join(' · ');
  final pageContext = context;

  Widget row(String label, String value, {VoidCallback? onPressed}) => Padding(
    padding: const EdgeInsets.only(bottom: DsSpace.s8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s12,
      children: [
        SizedBox(
          width: 64,
          child: Text(label, style: theme.typography.caption.copyWith(color: colors.textSubtle)),
        ),
        Expanded(
          child: onPressed == null
              ? Text(value.isEmpty ? t.music.songDetailEmpty : value, style: theme.typography.body)
              : DsLink(
                  label: value.isEmpty ? t.music.songDetailEmpty : value,
                  style: const DsLinkStyle(underlineWidth: 0),
                  onPressed: onPressed,
                ),
        ),
      ],
    ),
  );

  return showAppDialog<void>(
    context: context,
    builder: (dialogContext) => AppDialog(
      title: Text(t.music.songDetails),
      description: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row(t.music.songDetailTitle, track.title),
          row(
            t.music.songDetailArtist,
            track.artist,
            onPressed: canArtist
                ? () => openMusicArtist(
                    pageContext,
                    sourceId: track.sourceId,
                    artist: track.artist,
                    artistId: musicTrackArtistId(track),
                  )
                : null,
          ),
          row(
            t.music.songDetailAlbum,
            track.album,
            onPressed: canAlbum
                ? () => openMusicAlbum(pageContext, sourceId: track.sourceId, albumId: track.albumId!)
                : null,
          ),
          row(t.music.songDetailDuration, _durationTextOf(track.duration)),
          row(t.music.songDetailQualities, qualities),
          row(t.music.songDetailSource, sourceLabel),
          if (track.localPath != null) row(t.music.songDetailPath, track.localPath!),
          if (track.isLocal && track.localPath != null)
            Padding(
              padding: const EdgeInsets.only(top: DsSpace.s4),
              child: Wrap(
                spacing: DsSpace.s8,
                runSpacing: DsSpace.s8,
                children: [
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.folderOpen, size: 16),
                    onPressed: () => unawaited(openMusicLocalPath(pageContext, musicParentFolderOf(track.localPath!))),
                    child: Text(t.music.openFileLocation),
                  ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.edit, size: 16),
                    onPressed: () => unawaited(showEditTrackTagsPanel(dialogContext, ref, track)),
                    child: Text(t.music.editTags),
                  ),
                ],
              ),
            ),
        ],
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(t.common.close),
        ),
      ],
    ),
  );
}

String _durationTextOf(Duration? duration) {
  if (duration == null || duration.inMilliseconds <= 0) return '';
  final totalSeconds = duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  return hours > 0 ? '$hours:${minutes.toString().padLeft(2, '0')}:$seconds' : '$minutes:$seconds';
}

Future<void> _copyTrackName(BuildContext context, audio.MusicTrack track) async {
  try {
    await Clipboard.setData(ClipboardData(text: track.displayName));
  } on Object {
    if (context.mounted) {
      showDsToast(context: context, title: context.t.common.copyFailed, status: DsStatus.danger);
    }
    return;
  }
  if (context.mounted) {
    showDsToast(context: context, title: context.t.music.copiedSongName, status: DsStatus.success);
  }
}

Future<void> _toggleTrackDislike(BuildContext context, WidgetRef ref, audio.MusicTrack track) async {
  final disliked = await ref.read(musicPlayerProvider.notifier).toggleDislike(track);
  if (!context.mounted) return;
  showDsToast(
    context: context,
    title: disliked == null
        ? context.t.music.libraryToggleFailed
        : disliked
        ? context.t.music.disliked
        : context.t.music.undisliked,
    status: disliked == null ? DsStatus.danger : DsStatus.success,
  );
}

Future<void> _enqueueEnd(BuildContext context, WidgetRef ref, audio.MusicTrack track) async {
  await ref.read(musicPlayerProvider.notifier).addToQueueEnd(track);
  if (!context.mounted) return;
  showDsToast(context: context, title: context.t.music.addedToQueueEnd, status: DsStatus.success);
}

Future<void> _exportSingleTrackJson(BuildContext context, WidgetRef ref, audio.MusicTrack track) async {
  final t = context.t;
  try {
    final directory = ref.read(appPathsProvider).music.path;
    final name = track.artist.isEmpty ? track.title : '${track.title} - ${track.artist}';
    final path = await ref
        .read(musicPlaylistsProvider.notifier)
        .exportToDirectory(
          MusicPlaylist(id: track.id, name: name, tracks: [track], createdAt: DateTime.now()),
          directory,
        );
    if (context.mounted) {
      showDsToast(
        context: context,
        title: t.music.playlistExportDone(path: path),
        status: DsStatus.success,
      );
    }
  } on Object catch (failure) {
    if (context.mounted) {
      showDsToast(
        context: context,
        title: t.music.playlistExportFailed(error: '$failure'),
        status: DsStatus.danger,
      );
    }
  }
}
