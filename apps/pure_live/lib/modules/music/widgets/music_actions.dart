import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart';
import 'package:pure_live/modules/music/browse/swaps/music_source_swaps.dart' show musicSourceSwapsProvider;
import 'package:pure_live/modules/music/library/downloads/music_downloads.dart';
import 'package:pure_live/modules/music/library/playlists/music_playlists.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show musicPlaybackSettingsProvider, musicSourceDisplayName;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// Asks for a playlist name and makes one; null when cancelled or blank.
Future<MusicPlaylist?> showCreatePlaylistDialog(BuildContext context, WidgetRef ref) async {
  final t = context.t;
  // Captured before the dialog: the caller may be gone when it closes, and
  // a disposed WidgetRef cannot be asked again.
  final playlists = ref.read(musicPlaylistsProvider.notifier);
  final field = TextEditingController();
  final name = await showAppDialog<String>(
    context: context,
    builder: (context) => AppDialog(
      title: Text(t.music.playlistCreateTitle),
      // The TV shape off a remote: a live field would eat the remote's
      // arrows for caret moves; off TV it is the plain clearable field.
      description: TvInputField(
        controller: field,
        autofocus: true,
        clearable: true,
        placeholder: t.music.playlistNameHint,
        semanticLabel: t.music.playlistName,
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
        // Confirm waits for a name: a blank confirm closes the dialog
        // without creating anything, which reads as the app ignoring the
        // tap (the tag editor's empty-name rule).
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
  if (name == null || name.trim().isEmpty) return null;
  final playlist = await playlists.create(name);
  if (playlist == null && context.mounted) {
    // The controller's null is two reasons — the shelf is full, or the
    // write failed. The shelf count tells them apart: calling a failed
    // write “limit reached” points the reader at a wall that is not there.
    final atLimit = ref.read(musicPlaylistsProvider).length >= kMusicPlaylistLimit;
    showDsToast(
      context: context,
      title: atLimit ? context.t.music.playlistLimitReached : context.t.music.playlistWriteFailed,
      status: atLimit ? DsStatus.warning : DsStatus.danger,
    );
  }
  return playlist;
}

/// Asks which playlist should take [tracks], offering a new one when there is
/// none; [listName] names the list when the caller already picked it.
///
/// The batch form of [showAddToPlaylistDialog]: one dialog, one save, and a
/// count of what was actually new.
Future<void> showAddTracksToPlaylistDialog(
  BuildContext context,
  WidgetRef ref,
  List<audio.MusicTrack> tracks, {
  String? listName,
}) async {
  if (tracks.isEmpty) return;
  final t = context.t;
  final playlist = await _choosePlaylist(context, ref, listName: listName);
  if (playlist == null || !context.mounted) return;
  final added = await ref.read(musicPlaylistsProvider.notifier).addTracks(playlist.id, tracks);
  if (!context.mounted) return;
  showDsToast(
    context: context,
    title: added == 0
        ? t.music.playlistAlreadyIn(name: playlist.name)
        : t.music.playlistAddedCount(count: added, name: playlist.name),
    status: added == 0 ? DsStatus.warning : DsStatus.success,
  );
}

/// The reference's 移动到: the [tracks] join the chosen list — deduped,
/// positioned by the addToTop preference — and leave [fromPlaylistId].
Future<void> showMoveTracksToPlaylistDialog(
  BuildContext context,
  WidgetRef ref,
  String fromPlaylistId,
  List<audio.MusicTrack> tracks,
) async {
  if (tracks.isEmpty) return;
  final t = context.t;
  final playlist = await _choosePlaylist(context, ref, excludeId: fromPlaylistId, title: t.music.selectionMoveTo);
  if (playlist == null || !context.mounted) return;
  final moved = await ref.read(musicPlaylistsProvider.notifier).moveTracks(fromPlaylistId, playlist.id, tracks);
  if (!context.mounted) return;
  showDsToast(
    context: context,
    title: moved == 0
        ? t.music.playlistAlreadyIn(name: playlist.name)
        : t.music.moveDoneCount(count: moved, name: playlist.name),
    status: moved == 0 ? DsStatus.warning : DsStatus.success,
  );
}

/// Asks which playlist should take [track], offering a new one when there is
/// none; [listName] names the list when the caller already picked it.
Future<void> showAddToPlaylistDialog(
  BuildContext context,
  WidgetRef ref,
  audio.MusicTrack track, {
  String? listName,
}) async {
  if (!context.mounted) return;
  final t = context.t;
  final playlist = await _choosePlaylist(context, ref, listName: listName);
  if (playlist == null || !context.mounted) return;
  final added = await ref.read(musicPlaylistsProvider.notifier).addTrack(playlist.id, track);
  if (!context.mounted) return;
  showDsToast(
    context: context,
    title: added ? t.music.playlistAdded(name: playlist.name) : t.music.playlistAlreadyIn(name: playlist.name),
    status: added ? DsStatus.success : DsStatus.warning,
  );
}

/// The "create a new list" answer the picker pops — an identity, not a word:
/// a user playlist genuinely named after the create action must not read as
/// the create intent.
final Object _createPlaylistChoice = Object();

/// The picker both add-to-playlist paths share.
Future<MusicPlaylist?> _choosePlaylist(
  BuildContext context,
  WidgetRef ref, {
  String? listName,
  String? excludeId,
  String? title,
}) async {
  final t = context.t;
  final playlists = [
    for (final playlist in ref.read(musicPlaylistsProvider))
      if (playlist.id != excludeId) playlist,
  ];
  final choice =
      listName ??
      await showAppDialog<Object>(
        context: context,
        builder: (context) => AppDialog(
          title: Text(title ?? t.music.addToPlaylist),
          description: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              if (playlists.isEmpty)
                Text(t.music.playlistsEmptyTitle, style: DsTheme.of(context).typography.body)
              else
                DsListSection(
                  children: [
                    for (final playlist in playlists)
                      DsListRow(
                        leading: const DsIcon(DsIcons.listMusic),
                        title: Text(playlist.name),
                        description: Text(t.music.songsCount(count: playlist.tracks.length)),
                        showChevron: true,
                        onPressed: () => Navigator.of(context).pop(playlist.id),
                      ),
                  ],
                ),
            ],
          ),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.common.cancel),
            ),
            if (playlists.isNotEmpty)
              DsButton(
                onPressed: () => Navigator.of(context).pop(_createPlaylistChoice),
                child: Text(t.music.playlistCreate),
              ),
          ],
        ),
      );
  if (choice == null || !context.mounted) return null;
  if (identical(choice, _createPlaylistChoice)) {
    return await showCreatePlaylistDialog(context, ref);
  }

  // A pre-picked [listName] speaks in names — the dialog path above speaks in
  // ids — so the pre-picked answer is resolved against the shelf by name.
  if (listName != null) {
    for (final playlist in ref.read(musicPlaylistsProvider)) {
      if (playlist.name == listName) return playlist;
    }
    return null;
  }
  return ref.read(musicPlaylistsProvider.notifier).find(choice as String);
}

/// Downloads [track] and words what happened.
Future<void> downloadTrackWithToast(
  BuildContext context,
  WidgetRef ref,
  audio.MusicTrack track, {
  String? listName,
}) async {
  final t = context.t;
  final result = await ref.read(musicDownloadsProvider.notifier).download(track, listName: listName);
  if (!context.mounted) return;
  switch (result.outcome) {
    case MusicDownloadStart.queued:
      showDsToast(
        context: context,
        title: t.settings.downloadQueued(title: track.title),
        status: DsStatus.success,
      );
    case MusicDownloadStart.duplicate:
      showDsToast(context: context, title: t.music.downloadDuplicate, status: DsStatus.warning);
    case MusicDownloadStart.unsupported:
      showDsToast(context: context, title: t.music.downloadUnsupported, status: DsStatus.warning);
    case MusicDownloadStart.failed:
      showDsToast(
        context: context,
        title: t.music.downloadFailed(error: result.error ?? ''),
        status: DsStatus.danger,
      );
  }
}

/// Downloads every song in [tracks] — an album's 全部下载 — and words what
/// landed: how many new tasks joined the queue, or that nothing did because
/// the answer was already on disk.
Future<void> downloadTracksWithToast(
  BuildContext context,
  WidgetRef ref,
  List<audio.MusicTrack> tracks, {
  String? listName,
}) async {
  final t = context.t;
  final queued = await ref.read(musicDownloadsProvider.notifier).downloadAll(tracks, listName: listName);
  if (!context.mounted) return;
  if (queued > 0) {
    showDsToast(
      context: context,
      title: t.music.downloadQueuedBatch(count: queued),
      status: DsStatus.success,
    );
  } else {
    showDsToast(context: context, title: t.music.downloadNoneQueued, status: DsStatus.warning);
  }
}

/// Asks which other platform should serve [track] instead — the reference's
/// 歌曲换源. The pick is remembered in the swap cache, and [onSwapped] lets a
/// containing list replace the song where it stands.
Future<void> showToggleSourceDialog(
  BuildContext context,
  WidgetRef ref,
  audio.MusicTrack track, {
  void Function(audio.MusicTrack swapped)? onSwapped,
}) async {
  final swapped = await showAppDialog<audio.MusicTrack>(
    context: context,
    builder: (context) => _ToggleSourceDialog(track: track),
  );
  if (swapped == null || !context.mounted) return;
  await ref.read(musicSourceSwapsProvider.notifier).set(track, swapped);
  onSwapped?.call(swapped);
  if (!context.mounted) return;
  showDsToast(context: context, title: context.t.music.toggleSourceDone, status: DsStatus.success);
}

/// The candidate picker: every platform is searched at once and each answer
/// gets a tab — the reference's MusicToggleModal.
final class _ToggleSourceDialog extends ConsumerStatefulWidget {
  const _ToggleSourceDialog({required this.track});

  final audio.MusicTrack track;

  @override
  ConsumerState<_ToggleSourceDialog> createState() => _ToggleSourceDialogState();
}

final class _ToggleSourceDialogState extends ConsumerState<_ToggleSourceDialog> {
  final Map<String, List<audio.MusicTrack>> _answers = {};

  /// The sources whose search threw: their tabs must say "the search
  /// failed", not "no results" — a fold to empty would swear a song is
  /// absent from a platform the network never answered for.
  final Set<String> _failedSources = {};
  String _source = '';
  audio.MusicTrack? _picked;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  Future<void> _load() async {
    final sources = ref.read(musicSourceListProvider);
    final query = '${widget.track.title} ${widget.track.artist}';
    final answers = await Future.wait([
      for (final source in sources)
        source
            .search(query, pageSize: 10)
            .then<MapEntry<String, List<audio.MusicTrack>?>>(
              (page) => MapEntry(source.id, page.items),
              onError: (_) => MapEntry(source.id, null),
            ),
    ]);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failedSources
        ..clear()
        ..addAll([
          for (final answer in answers)
            if (answer.value == null) answer.key,
        ]);
      _answers
        ..clear()
        ..addAll({for (final answer in answers) answer.key: answer.value ?? const <audio.MusicTrack>[]});
      _source = _answers.keys.firstWhere((id) => _answers[id]!.isNotEmpty, orElse: () => '');
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final settings = ref.watch(musicPlaybackSettingsProvider);
    final sourceNames = {
      for (final source in ref.watch(musicSourceListProvider))
        source.id: musicSourceDisplayName(t, settings.sourceNameType, source.id, source.name),
    };
    final candidates = _answers[_source] ?? const <audio.MusicTrack>[];
    // The empty tab names its reason. `_source` is the '' sentinel when no
    // platform answered with a track — every search failed or came back
    // empty — and that default view must read as a failed search too, not
    // as "no results": the dialog's own rule about what a fold to empty
    // swears, kept for the tab the viewer lands on first.
    final failedTab = _failedSources.contains(_source) || (_source.isEmpty && _failedSources.isNotEmpty);
    return AppDialog(
      title: Text(t.music.toggleSource),
      description: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          Text(
            '${widget.track.title} · ${widget.track.artist}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(color: colors.textSubtle),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: DsChoiceChips<String>(
              value: _source,
              onChanged: (id) => setState(() {
                _source = id;
                _picked = null;
              }),
              options: [
                for (final entry in _answers.entries)
                  DsChipOption(value: entry.key, label: Text(sourceNames[entry.key] ?? entry.key)),
              ],
            ),
          ),
          SizedBox(
            height: 320,
            child: _loading
                ? const Center(child: DsSpinner())
                : candidates.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: DsSpace.s8,
                      children: [
                        Text(
                          failedTab ? t.music.toggleSourceFailed : t.music.toggleSourceEmpty,
                          style: theme.typography.body.copyWith(color: colors.textMuted),
                        ),
                        // A failed source can be asked again; a genuinely
                        // empty one cannot — the verb only shows on failure.
                        if (failedTab)
                          DsButton(
                            variant: DsButtonVariant.secondary,
                            size: DsSize.sm,
                            onPressed: () => setState(() {
                              _loading = true;
                              unawaited(_load());
                            }),
                            child: Text(t.common.retry),
                          ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: candidates.length,
                    itemBuilder: (context, index) {
                      final candidate = candidates[index];
                      return DsListRow(
                        title: Text(candidate.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        description: Text(
                          [
                            candidate.artist,
                            if (candidate.album.isNotEmpty) candidate.album,
                          ].where((part) => part.isNotEmpty).join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        selected: _picked?.id == candidate.id && _picked?.sourceId == candidate.sourceId,
                        onPressed: () => setState(() => _picked = candidate),
                        trailing: DsTooltip(
                          excludeFromSemantics: true,
                          message: t.player.play,
                          child: DsButton.icon(
                            variant: DsButtonVariant.secondary,
                            size: DsSize.sm,
                            semanticLabel: t.player.play,
                            onPressed: () => unawaited(ref.read(musicPlayerProvider.notifier).play(candidate)),
                            icon: const DsIcon(DsIcons.play, size: 16),
                          ),
                        ),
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
          child: Text(t.common.cancel),
        ),
        DsButton(
          onPressed: _picked == null ? null : () => Navigator.of(context).pop(_picked),
          child: Text(t.common.confirm),
        ),
      ],
    );
  }
}

/// The playback failure the session last toasted, keyed by song and reason:
/// the bar and the full player both listen, and only one toast may land.
String? _toastedPlaybackError;

/// Watches the player for a playback failure and raises the reason once:
/// the skip-on-error rule advances the queue silently otherwise, and the
/// viewer would see the songs move with no word why. The bar and the full
/// player both call this in their builds — whichever is on screen speaks.
void listenPlaybackErrors(BuildContext context, WidgetRef ref) {
  ref.listen(musicPlayerProvider, (previous, next) {
    final error = next.error;
    if (error == null || error.isEmpty) {
      _toastedPlaybackError = null;
      return;
    }
    final key = '${next.track?.id ?? ''}·$error';
    if (key == _toastedPlaybackError) return;
    _toastedPlaybackError = key;
    showDsToast(
      context: context,
      title: context.t.music.playbackFailedTitle,
      description: error,
      status: DsStatus.danger,
    );
  });
}
