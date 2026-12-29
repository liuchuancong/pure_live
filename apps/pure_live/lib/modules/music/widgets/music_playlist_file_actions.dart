import 'dart:async' show unawaited;
import 'dart:io' show File;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker, FileType;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/providers/boot/storage/storage_providers.dart' show appPathsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart';
import 'package:pure_live/modules/music/browse/music_lx_browse_providers.dart' show musicSourceByIdIn;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/library/playlists/music_playlists.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart' show musicCapabilityOf;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart'
    show MusicPlaylistInfo, OnlinePlaylists;
import 'package:pure_live/modules/music/sources/registry/music_source.dart'
    show musicAllSourcesProvider, musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/network/failure_text.dart' show networkFailureText;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// Asks for a new name and writes it; returns whether the write succeeded.
Future<bool> renameOwnPlaylistDialog(BuildContext context, WidgetRef ref, MusicPlaylist playlist) async {
  final t = context.t;
  final field = TextEditingController(text: playlist.name);
  final name = await showAppDialog<String>(
    context: context,
    builder: (dialogContext) => AppDialog(
      title: Text(t.music.playlistRenameTitle),
      description: TvInputField(
        controller: field,
        autofocus: true,
        clearable: true,
        semanticLabel: t.music.playlistName,
        onSubmitted: (value) {
          if (value.trim().isNotEmpty) Navigator.of(dialogContext).pop(value.trim());
        },
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(t.common.cancel),
        ),
        ListenableBuilder(
          listenable: field,
          builder: (context, _) => DsButton(
            onPressed: field.text.trim().isEmpty ? null : () => Navigator.of(context).pop(field.text.trim()),
            child: Text(t.common.confirm),
          ),
        ),
      ],
    ),
  );
  field.dispose();
  if (name == null || name.trim().isEmpty || !context.mounted) return false;
  final renamed = await ref.read(musicPlaylistsProvider.notifier).rename(playlist.id, name.trim());
  if (!renamed && context.mounted) {
    showDsToast(context: context, title: t.music.playlistWriteFailed, status: DsStatus.danger);
  }
  return renamed;
}

/// Exports one own playlist as module JSON (never LXMC — API cannot export LXMC).
Future<void> exportOwnPlaylistJson(BuildContext context, WidgetRef ref, MusicPlaylist playlist) async {
  final t = context.t;
  try {
    final directory = ref.read(appPathsProvider).music.path;
    final path = await ref.read(musicPlaylistsProvider.notifier).exportToDirectory(playlist, directory);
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
        title: t.music.playlistExportFailed(error: networkFailureText(failure)),
        status: DsStatus.danger,
      );
    }
  }
}

/// Downloads the non-local tracks among [tracks]; local files are never sent
/// to the downloader's unsupported branch.
Future<void> downloadNonLocalTracks(
  BuildContext context,
  WidgetRef ref,
  List<audio.MusicTrack> tracks, {
  String? listName,
}) async {
  final remote = [
    for (final track in tracks)
      if (!track.isLocal) track,
  ];
  if (remote.isEmpty) {
    if (context.mounted) {
      showDsToast(context: context, title: context.t.music.downloadNoneQueued, status: DsStatus.warning);
    }
    return;
  }
  if (!context.mounted) return;
  await downloadTracksWithToast(context, ref, remote, listName: listName);
}

/// Picks `.json` or `.lxmc` and imports through the store's real rules.
/// [onImportedPlaylist] receives the id of a single newly imported list.
Future<void> importPlaylistFilePicker(
  BuildContext context,
  WidgetRef ref, {
  void Function(String playlistId)? onImportedPlaylist,
}) async {
  final t = context.t;
  try {
    final file = await FilePicker.pickFile(
      dialogTitle: t.music.playlistImport,
      type: FileType.custom,
      allowedExtensions: const ['json', 'lxmc'],
    );
    final path = file?.path;
    if (!context.mounted || path == null) return;
    final controller = ref.read(musicPlaylistsProvider.notifier);
    if (!path.toLowerCase().endsWith('.lxmc')) {
      final playlist = await controller.importFromFile(path);
      if (!context.mounted) return;
      if (playlist != null) {
        showDsToast(
          context: context,
          title: t.music.playlistImportDone(name: playlist.name),
          status: DsStatus.success,
        );
        onImportedPlaylist?.call(playlist.id);
        return;
      }
    }
    // `.lxmc` (or an lx-music plain JSON backup) merges by the reference's rule.
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.playlistImport,
      description: t.music.playlistImportLxmcConfirm,
      confirmLabel: t.common.confirm,
      cancelLabel: t.common.cancel,
    );
    if (!confirmed || !context.mounted) return;
    final report = await controller.importLxmcFile(path);
    if (!context.mounted) return;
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
  } on Object catch (failure) {
    if (context.mounted) {
      showDsToast(
        context: context,
        title: t.music.playlistImportFailed(error: networkFailureText(failure)),
        status: DsStatus.danger,
      );
    }
  }
}

/// Picks audio files and adds them to [playlist] with local tag reading.
Future<void> addLocalFilesToPlaylist(BuildContext context, WidgetRef ref, MusicPlaylist playlist) async {
  final t = context.t;
  try {
    final picked = await FilePicker.pickFiles(
      dialogTitle: t.music.playlistAddLocalDesc,
      type: FileType.custom,
      allowedExtensions: audio.LocalMusicSource.defaultExtensions,
    );
    final paths = [for (final file in picked) ?file.path];
    if (paths.isEmpty || !context.mounted) return;
    final playlists = ref.read(musicPlaylistsProvider.notifier);
    final tracks = <audio.MusicTrack>[];
    for (final path in paths) {
      tracks.add(await _trackFromLocalFile(path));
    }
    if (!context.mounted) return;
    final added = await playlists.addTracks(playlist.id, tracks);
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: added > 0 ? t.music.playlistAddLocalDone(count: added) : t.music.playlistAddLocalNone,
      status: added > 0 ? DsStatus.success : DsStatus.warning,
    );
  } on Object catch (failure) {
    if (context.mounted) {
      showDsToast(
        context: context,
        title: t.music.playlistImportFailed(error: networkFailureText(failure)),
        status: DsStatus.danger,
      );
    }
  }
}

Future<audio.MusicTrack> _trackFromLocalFile(String path) async {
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

/// Refreshes a linked own playlist from its origin platform (board links go
/// to the board endpoint, playlist links to playlistDetail).
Future<void> updateLinkedPlaylistOnline(BuildContext context, WidgetRef ref, MusicPlaylist playlist) async {
  final t = context.t;
  final linked = playlist.source;
  final sourceListId = playlist.sourceListId;
  if (linked == null || sourceListId == null) return;
  final source = musicSourceByIdIn(ref.read(musicSourceListProvider), ref.read(musicAllSourcesProvider), linked);
  if (source == null) {
    if (context.mounted) showDsToast(context: context, title: t.music.onlineUpdateFailed, status: DsStatus.danger);
    return;
  }
  final playlists = ref.read(musicPlaylistsProvider.notifier);
  try {
    final detail = musicCapabilityOf<OnlinePlaylists>(source);
    final tracks = await switch ((sourceListId.startsWith('board__'), detail)) {
      (true, _) =>
        source
            .catalogItems(
              audio.MusicCatalog(id: '$linked:${sourceListId.substring('board__'.length)}', name: playlist.name),
            )
            .then((answer) => answer.items),
      (false, final plazaDetail?) => plazaDetail.playlistDetail(sourceListId).then((entry) => entry.$2),
      (false, null) => throw StateError('${source.id} has no online playlists'),
    };
    final count = await playlists.replaceTracks(playlist.id, tracks);
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: t.music.onlineUpdatedToast(name: playlist.name, count: count),
      status: DsStatus.success,
    );
  } on Object {
    if (context.mounted) showDsToast(context: context, title: t.music.onlineUpdateFailed, status: DsStatus.danger);
  }
}

final Set<String> _onlineImportInFlight = <String>{};

Future<(MusicPlaylistInfo, List<audio.MusicTrack>)> _fetchOnlinePlaylistDetail(
  WidgetRef ref,
  String sourceId,
  String id,
) async {
  final source = musicSourceByIdIn(ref.read(musicSourceListProvider), ref.read(musicAllSourcesProvider), sourceId);
  final plaza = source == null ? null : musicCapabilityOf<OnlinePlaylists>(source);
  if (plaza == null) throw StateError('online playlists unsupported');
  return await plaza.playlistDetail(id);
}

/// Collects an online playlist into the viewer's own lists as a linked copy,
/// or offers to refresh the linked copy already present.
Future<void> importOnlinePlaylistToOwn(
  BuildContext context,
  WidgetRef ref, {
  required String sourceId,
  required MusicPlaylistInfo info,
  String? name,
  List<audio.MusicTrack>? initialTracks,
}) async {
  final t = context.t;
  final flightKey = '$sourceId:${info.id}';
  if (!_onlineImportInFlight.add(flightKey)) return;
  final controller = ref.read(musicPlaylistsProvider.notifier);
  try {
    final existing = controller.findLinked(sourceId, info.id);
    if (existing != null) {
      final confirmed = await showAppDialog<bool>(
        context: context,
        builder: (dialogContext) => AppDialog(
          title: Text(t.music.playlistUpdateOnline),
          description: Text(t.music.duplicateListTip(name: existing.name)),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(t.common.cancel),
            ),
            DsButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text(t.common.confirm)),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
      final source = musicSourceByIdIn(ref.read(musicSourceListProvider), ref.read(musicAllSourcesProvider), sourceId);
      final plaza = source == null ? null : musicCapabilityOf<OnlinePlaylists>(source);
      if (plaza == null) throw StateError('online playlists unsupported');
      final (_, fresh) = await plaza.playlistDetail(info.id);
      final count = await controller.replaceTracks(existing.id, fresh);
      if (!context.mounted) return;
      showDsToast(
        context: context,
        title: t.music.onlineUpdatedToast(name: existing.name, count: count),
        status: DsStatus.success,
      );
      return;
    }
    final given = initialTracks;
    final (freshInfo, tracks) = given != null && given.isNotEmpty
        ? (info, given)
        : await _fetchOnlinePlaylistDetail(ref, sourceId, info.id);
    if (!context.mounted) return;
    if (tracks.isEmpty) {
      showDsToast(context: context, title: t.music.onlineEmpty, status: DsStatus.warning);
      return;
    }
    final listName = (name ?? '').trim().isNotEmpty
        ? name!.trim()
        : freshInfo.name.trim().isNotEmpty
        ? freshInfo.name
        : info.name;
    final playlist = await controller.create(listName);
    if (playlist == null) {
      if (context.mounted) {
        showDsToast(context: context, title: t.music.playlistLimitReached, status: DsStatus.warning);
      }
      return;
    }
    await controller.linkSource(playlist.id, source: sourceId, sourceListId: info.id);
    final added = await controller.addTracks(playlist.id, tracks);
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: t.music.onlineImported(name: playlist.name, count: added),
      status: added > 0 ? DsStatus.success : DsStatus.warning,
    );
  } on Object catch (failure) {
    if (context.mounted) {
      showDsToast(
        context: context,
        title: t.music.playlistImportFailed(error: networkFailureText(failure)),
        status: DsStatus.danger,
      );
    }
  } finally {
    _onlineImportInFlight.remove(flightKey);
  }
}

/// Collects one board as a linked `board__<id>` playlist on [sourceId], or
/// offers to refresh its existing copy.
Future<void> collectChartBoardToOwn(
  BuildContext context,
  WidgetRef ref, {
  required String sourceId,
  required audio.MusicCatalog catalog,
  required Future<List<audio.MusicTrack>> Function() loadTracks,
}) async {
  final t = context.t;
  final controller = ref.read(musicPlaylistsProvider.notifier);
  final firstColon = catalog.id.indexOf(':');
  final rawBoardId = firstColon >= 0 ? catalog.id.substring(firstColon + 1) : catalog.id;
  final sourceListId = 'board__$rawBoardId';
  try {
    final existing = controller.findLinked(sourceId, sourceListId);
    if (existing != null) {
      final confirmed = await showAppDialog<bool>(
        context: context,
        builder: (dialogContext) => AppDialog(
          title: Text(t.music.playlistUpdateOnline),
          description: Text(t.music.duplicateListTip(name: existing.name)),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(t.common.cancel),
            ),
            DsButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text(t.common.confirm)),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
      final tracks = await loadTracks();
      final count = await controller.replaceTracks(existing.id, tracks);
      if (!context.mounted) return;
      showDsToast(
        context: context,
        title: t.music.onlineUpdatedToast(name: existing.name, count: count),
        status: DsStatus.success,
      );
      return;
    }
    final tracks = await loadTracks();
    if (tracks.isEmpty) {
      if (context.mounted) showDsToast(context: context, title: t.music.onlineEmpty, status: DsStatus.warning);
      return;
    }
    final playlist = await controller.create(catalog.name);
    if (playlist == null) {
      if (context.mounted) {
        showDsToast(context: context, title: t.music.playlistLimitReached, status: DsStatus.warning);
      }
      return;
    }
    await controller.linkSource(playlist.id, source: sourceId, sourceListId: sourceListId);
    final added = await controller.addTracks(playlist.id, tracks);
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: t.music.onlineImported(name: playlist.name, count: added),
      status: added > 0 ? DsStatus.success : DsStatus.warning,
    );
  } on Object catch (failure) {
    if (context.mounted) {
      showDsToast(
        context: context,
        title: t.music.playlistImportFailed(error: networkFailureText(failure)),
        status: DsStatus.danger,
      );
    }
  }
}

/// Opens the single-playlist duplicate review dialog.
Future<void> showPlaylistDuplicatesDialog(BuildContext context, String playlistId) => showAppDialog<void>(
  context: context,
  builder: (context) => _DuplicateTracksDialog(playlistId: playlistId),
);

final class _DuplicateTracksDialog extends ConsumerStatefulWidget {
  const _DuplicateTracksDialog({required this.playlistId});

  final String playlistId;

  @override
  ConsumerState<_DuplicateTracksDialog> createState() => _DuplicateTracksDialogState();
}

final class _DuplicateTracksDialogState extends ConsumerState<_DuplicateTracksDialog> {
  Future<void> _remove(List<(audio.MusicTrack, int)> occurrences) async {
    final count = occurrences.length;
    if (count == 0) return;
    final t = context.t;
    if (count > 1) {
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
    showDsToast(
      context: context,
      title: removed ? t.music.selectionRemoveDone(count: count) : t.music.playlistWriteFailed,
      status: removed ? DsStatus.success : DsStatus.danger,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    MusicPlaylist? playlist;
    for (final candidate in ref.watch(musicPlaylistsProvider)) {
      if (candidate.id == widget.playlistId) playlist = candidate;
    }
    final tracks = playlist?.tracks ?? const <audio.MusicTrack>[];
    final groups = duplicateTrackGroups(tracks);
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
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    final favourites = ref.watch(musicFavouritesProvider);
    final maxListH = MediaQuery.sizeOf(context).height * 0.42;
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
          if (duplicates.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpace.s16),
              child: Text(t.music.duplicatesNone, style: theme.typography.body.copyWith(color: colors.textMuted)),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxListH),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: duplicates.length,
                itemBuilder: (context, index) {
                  final (track, at) = duplicates[index];
                  return MusicSongRow(
                    track: track,
                    number: index + 1,
                    playing: playingKey == musicTrackKey(track),
                    favourite: favourites.contains(track),
                    onPlay: () {
                      final atIndex = tracks.indexOf(track);
                      if (atIndex >= 0) {
                        unawaited(ref.read(musicPlayerProvider.notifier).playAll(tracks, index: atIndex));
                      }
                    },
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
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.close),
        ),
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: extras.isEmpty ? null : () => unawaited(_remove(extras)),
          child: Text(t.music.duplicatesRemoveAll),
        ),
      ],
    );
  }
}
