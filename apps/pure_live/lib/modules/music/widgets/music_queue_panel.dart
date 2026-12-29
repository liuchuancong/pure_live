import 'dart:async' show unawaited;
import 'dart:io' show File;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/music/library/library/music_library.dart';
import 'package:pure_live/modules/music/library/playlists/music_playlists.dart' show musicPlaylistsProvider;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart';
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_stage_panels.dart' show MusicOnAirStrip;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/shared.dart' show PlMotion;
import 'package:pure_live/shared/widgets/app_dialog.dart';

sealed class _QueueEntry {
  const _QueueEntry(this.key);
  final ValueKey<String> key;
}

final class _QueueHeaderEntry extends _QueueEntry {
  const _QueueHeaderEntry(super.key, this.caption, {this.expanded, this.onToggle});
  final String caption;
  final bool? expanded;
  final VoidCallback? onToggle;
}

final class _QueueItemEntry extends _QueueEntry {
  _QueueItemEntry(this.queueIndex, this.inUpNext) : super(ValueKey<String>('queue-slot-$queueIndex'));
  final int queueIndex;
  final bool inUpNext;
}

final class _QueueMoreEntry extends _QueueEntry {
  const _QueueMoreEntry(super.key, this.label, this.onPressed);
  final String label;
  final VoidCallback onPressed;
}

/// The play queue on one lazy `DsReorderableList` filling its host panel's
/// `Expanded` room (no fixed `clamp(320,...)` list height — short landscape
/// sheets keep their list). `defaultHandles: false` and each draggable row's
/// handle sits in the song row's measured handle slot counted in `rowW`.
final class MusicQueuePanel extends ConsumerStatefulWidget {
  const MusicQueuePanel({super.key});

  @override
  ConsumerState<MusicQueuePanel> createState() => MusicQueuePanelState();
}

final class MusicQueuePanelState extends ConsumerState<MusicQueuePanel> {
  static const int _kGroupPage = 100;

  final GlobalKey _playingKey = GlobalKey();
  String? _locatedFor;
  bool _playedExpanded = false;
  int _upNextShown = _kGroupPage;
  int _playedShown = _kGroupPage;

  final TextEditingController _filter = TextEditingController();
  String _query = '';
  Set<String> _missingFiles = const <String>{};
  String _measuredPaths = '';

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final tv = ref.watch(adaptiveDeviceProvider).isTv;
    final (track, queueLength, index, mode) = ref.watch(
      musicPlayerProvider.select((state) => (state.track, state.queueLength, state.index, state.mode)),
    );
    ref.watch(musicQueueRevisionProvider);
    final failed = ref.watch(musicFailedTracksProvider);
    final controller = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favouriteController = ref.read(musicFavouritesProvider.notifier);
    if (queueLength == 0 || track == null) {
      return Center(child: DsEmptyState(icon: const DsIcon(DsIcons.listMusic), title: Text(t.music.queueEmpty)));
    }
    final queue = controller.queue();
    _ensureFileCheck(queue);
    final order = controller.playOrder();
    final cursor = order.indexOf(index);
    final played = cursor > 0 ? order.sublist(0, cursor).reversed.toList(growable: false) : const <int>[];
    final upNext = cursor >= 0 ? order.sublist(cursor) : order;
    final filter = _query.trim().toLowerCase();
    bool matches(int queueIndex) {
      if (filter.isEmpty) return true;
      final song = queue[queueIndex];
      return song.title.toLowerCase().contains(filter) ||
          song.artist.toLowerCase().contains(filter) ||
          song.album.toLowerCase().contains(filter);
    }

    final shownPlayed = [
      for (final q in played)
        if (matches(q)) q,
    ];
    final shownUpNext = [
      for (final q in upNext)
        if (matches(q)) q,
    ];
    final filtered = filter.isNotEmpty;
    final canReorder = mode != audio.PlayMode.random && !filtered;

    final trackKey = musicTrackKey(track);
    if (filter.isEmpty && trackKey != _locatedFor && index >= 0 && index < queue.length) {
      _locatedFor = trackKey;
      _upNextShown = _kGroupPage;
      _playedShown = _kGroupPage;
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealPlaying(announce: false));
    }

    final total = queue.fold<Duration>(Duration.zero, (sum, song) => sum + (song.duration ?? Duration.zero));
    final failureKeys = {for (final key in failed) key};
    final unavailableCount = [
      for (final q in upNext)
        if (_missingFiles.contains(musicTrackKey(queue[q])) || failureKeys.contains(musicTrackKey(queue[q]))) q,
    ].length;

    final entries = <_QueueEntry>[];
    if (played.isNotEmpty) {
      entries.add(
        _QueueHeaderEntry(
          const ValueKey<String>('queue-head-played'),
          filtered
              ? '${t.music.queuePlayed} · ${t.music.queueFilteredOf(total: played.length, shown: shownPlayed.length)}'
              : '${t.music.queuePlayed} · ${t.music.songsCount(count: shownPlayed.length)}',
          expanded: _playedExpanded,
          onToggle: () {
            final opening = !_playedExpanded;
            setState(() => _playedExpanded = opening);
            if (!opening) {
              WidgetsBinding.instance.addPostFrameCallback((_) => _revealPlaying(announce: false));
            }
          },
        ),
      );
      if (_playedExpanded) {
        final slice = shownPlayed.take(_playedShown).toList(growable: false);
        for (final q in slice) {
          entries.add(_QueueItemEntry(q, false));
        }
        if (shownPlayed.length > _playedShown) {
          entries.add(
            _QueueMoreEntry(
              const ValueKey<String>('queue-more-played'),
              t.music.queueShowMore(count: shownPlayed.length - _playedShown),
              () => setState(() => _playedShown += _kGroupPage),
            ),
          );
        }
      }
    }
    entries.add(
      _QueueHeaderEntry(
        const ValueKey<String>('queue-head-upnext'),
        filtered
            ? '${t.music.queueUpNext} · ${t.music.queueFilteredOf(total: upNext.length, shown: shownUpNext.length)}'
            : '${t.music.queueUpNext} · ${t.music.songsCount(count: shownUpNext.length)}',
      ),
    );
    for (final q in shownUpNext.take(_upNextShown)) {
      entries.add(_QueueItemEntry(q, true));
    }
    if (shownUpNext.length > _upNextShown) {
      entries.add(
        _QueueMoreEntry(
          const ValueKey<String>('queue-more-upnext'),
          t.music.queueShowMore(count: shownUpNext.length - _upNextShown),
          () => setState(() => _upNextShown += _kGroupPage),
        ),
      );
    }

    void handleReorder(int from, int to) {
      if (!canReorder || from < 0 || to < 0 || from >= entries.length || to >= entries.length || from == to) return;
      final moved = entries[from];
      if (moved is! _QueueItemEntry || !moved.inUpNext) return;
      final next = [...entries];
      final item = next.removeAt(from);
      next.insert(to, item);
      final upNextAfter = <int>[
        for (final e in next)
          if (e is _QueueItemEntry && e.inUpNext) e.queueIndex,
      ];
      final upNextBefore = <int>[
        for (final e in entries)
          if (e is _QueueItemEntry && e.inUpNext) e.queueIndex,
      ];
      if (upNextBefore.isEmpty || upNextAfter.length != upNextBefore.length) return;
      final newUpPos = upNextAfter.indexOf(moved.queueIndex);
      if (newUpPos < 0) return;
      // Non-shuffled order is identity, so upNext queue positions are contiguous.
      final base = upNextBefore.first;
      final targetQueueIndex = base + newUpPos;
      if (targetQueueIndex != moved.queueIndex) {
        unawaited(controller.moveInQueue(moved.queueIndex, targetQueueIndex));
      }
    }

    Widget itemWidget(_QueueItemEntry entry) {
      final queueIndex = entry.queueIndex;
      if (queueIndex < 0 || queueIndex >= queue.length) {
        return SizedBox.shrink(key: ValueKey<String>('queue-invalid-${entry.key}'));
      }
      final song = queue[queueIndex];
      final key = musicTrackKey(song);
      final unavailable = _missingFiles.contains(key)
          ? t.music.queueMissingFile
          : failed.contains(key)
          ? t.music.queueUnplayable
          : null;
      final playing = queueIndex == index;
      final reorderableRow = canReorder && entry.inUpNext;
      final row = MusicSongRow(
        key: entry.key,
        track: song,
        playing: playing,
        favourite: favourites.contains(song),
        unavailableReason: unavailable,
        trailingHandle: reorderableRow ? const DsReorderableHandle() : null,
        onPlay: () => unawaited(controller.playAt(queueIndex)),
        onFavourite: () => unawaited(favouriteController.toggle(song)),
        onPlayNext: entry.inUpNext && !playing ? () => unawaited(controller.playNextFromQueue(queueIndex)) : null,
        hidePlayNext: playing,
        onRemove: () => unawaited(controller.removeAt(queueIndex)),
        onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
        onDownload: song.isLocal ? null : () => unawaited(downloadTrackWithToast(context, ref, song)),
        allowDownload: !song.isLocal,
        onToggleSource: song.isLocal ? null : () => unawaited(showToggleSourceDialog(context, ref, song)),
      );
      return playing ? KeyedSubtree(key: _playingKey, child: row) : row;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s4,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s4, DsSpace.s4, 0),
          child: Row(
            spacing: DsSpace.s4,
            children: [
              Expanded(
                child: Text(
                  [t.music.songsCount(count: queueLength), if (total > Duration.zero) musicDurationText(total)].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.textSubtle),
                ),
              ),
              DsTooltip(
                excludeFromSemantics: true,
                message: musicPlayModeLabel(t, mode),
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: musicPlayModeLabel(t, mode),
                  onPressed: controller.cycleMode,
                  icon: DsIcon(musicPlayModeIcon(mode), size: 16),
                ),
              ),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.queueLocate,
                onPressed: _revealPlaying,
                icon: const DsIcon(DsIcons.locateFixed, size: 16),
              ),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.queueSaveAsPlaylist,
                onPressed: () => unawaited(_saveQueueAsPlaylist(context, queue)),
                icon: const DsIcon(DsIcons.bookPlus, size: 16),
              ),
              DsMenuAnchor(
                semanticLabel: t.music.queueCleanup,
                align: DsAlign.end,
                items: [
                  DsMenuItem(
                    label: Text(t.music.queueClearPlayed(count: played.length)),
                    onPressed: played.isEmpty ? null : () => unawaited(controller.removeIndices(played)),
                  ),
                  DsMenuItem(
                    label: Text(t.music.queueClearUnavailable(count: unavailableCount)),
                    onPressed: unavailableCount == 0
                        ? null
                        : () => unawaited(
                            controller.removeIndices([
                              for (final q in upNext)
                                if (_missingFiles.contains(musicTrackKey(queue[q])) ||
                                    failureKeys.contains(musicTrackKey(queue[q])))
                                  q,
                            ]),
                          ),
                  ),
                  const DsMenuDivider(),
                  DsMenuItem(
                    label: Text(t.music.clearQueue),
                    destructive: true,
                    onPressed: () => unawaited(_confirmClear(context, controller)),
                  ),
                ],
                builder: (context, menu, _) => DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.music.queueCleanup,
                  onPressed: menu.toggle,
                  icon: const DsIcon(DsIcons.broom, size: 16),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s4, DsSpace.s4, 0),
          child: MusicOnAirStrip(track: track),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, 0, DsSpace.s4, 0),
          child: tv
              ? TvInputField(
                  controller: _filter,
                  semanticLabel: t.music.queueFilter,
                  placeholder: t.music.queueFilterHint,
                  onChanged: (value) => setState(() {
                    _query = value;
                    _upNextShown = _kGroupPage;
                    _playedShown = _kGroupPage;
                  }),
                )
              : DsSearchField(
                  controller: _filter,
                  semanticLabel: t.music.queueFilter,
                  placeholder: t.music.queueFilterHint,
                  onChanged: (value) => setState(() {
                    _query = value;
                    _upNextShown = _kGroupPage;
                    _playedShown = _kGroupPage;
                  }),
                ),
        ),
        Expanded(
          child: filtered && shownPlayed.isEmpty && shownUpNext.isEmpty
              ? Center(
                  child: DsEmptyState(
                    icon: const DsIcon(DsIcons.search),
                    title: Text(t.music.queueFilterEmpty),
                    description: Text(t.music.queueFilterEmptyDesc),
                  ),
                )
              : DsReorderableList(
                  itemCount: entries.length,
                  defaultHandles: false,
                  padding: EdgeInsets.zero,
                  onReorder: canReorder ? handleReorder : null,
                  itemBuilder: (context, position) {
                    final entry = entries[position];
                    return switch (entry) {
                      _QueueHeaderEntry() => KeyedSubtree(
                        key: entry.key,
                        child: _headerTile(entry.caption, entry.expanded, entry.onToggle, colors, theme),
                      ),
                      _QueueMoreEntry(:final label, :final onPressed) => Padding(
                        key: entry.key,
                        padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
                        child: Center(
                          child: DsButton(
                            variant: DsButtonVariant.ghost,
                            size: DsSize.sm,
                            onPressed: onPressed,
                            child: Text(label),
                          ),
                        ),
                      ),
                      _QueueItemEntry() => itemWidget(entry),
                    };
                  },
                ),
        ),
      ],
    );
  }

  Widget _headerTile(String caption, bool? expanded, VoidCallback? onToggle, DsColors colors, DsThemeData theme) {
    final content = Row(
      children: [
        Expanded(
          child: Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(color: colors.textMuted, fontWeight: FontWeight.w600),
          ),
        ),
        if (expanded != null) DsIcon(expanded ? DsIcons.chevronUp : DsIcons.chevronDown, size: 14, color: colors.textSubtle),
      ],
    );
    if (onToggle == null) {
      return Padding(padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s6), child: content);
    }
    return DsPressable(
      onPressed: onToggle,
      semanticLabel: caption,
      expanded: expanded,
      builder: (context, states, _) => DecoratedBox(
        decoration: DsBoxDecoration(
          color: states.contains(WidgetState.hovered) ? colors.hover : null,
          borderRadius: BorderRadius.circular(theme.radii.card),
        ),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s6), child: content),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, MusicPlayerController controller) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.clearQueueConfirmTitle,
      description: t.music.clearQueueConfirmBody,
      confirmLabel: t.music.clearQueue,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    unawaited(controller.clearQueue());
  }

  Future<void> _saveQueueAsPlaylist(BuildContext context, List<audio.MusicTrack> queue) async {
    final t = context.t;
    if (queue.isEmpty) return;
    final field = TextEditingController();
    final name = await showAppDialog<String>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: Text(t.music.queueSaveAsPlaylist),
        description: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Text(t.music.queueSaveAsPlaylistDesc(count: queue.length), style: DsTheme.of(dialogContext).typography.caption),
            TvInputField(controller: field, autofocus: true, semanticLabel: t.music.playlistName),
          ],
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
    if (name == null || name.isEmpty || !context.mounted) return;
    final playlists = ref.read(musicPlaylistsProvider.notifier);
    final created = await playlists.create(name);
    if (!context.mounted) return;
    if (created == null) {
      showDsToast(context: context, title: t.music.playlistCreateFailed, status: DsStatus.warning);
      return;
    }
    final added = await playlists.addTracks(created.id, queue);
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: added > 0 ? t.music.queueSavedAsPlaylist(name: name, count: added) : t.music.queueSaveFailed,
      status: added > 0 ? DsStatus.success : DsStatus.danger,
    );
  }

  void _revealPlaying({bool announce = true}) {
    final keyContext = _playingKey.currentContext;
    if (keyContext != null) {
      if (!mounted) return;
      final motion = PlMotion.of(context);
      Scrollable.ensureVisible(keyContext, alignment: 0.3, duration: motion.move, curve: motion.moveCurve);
      return;
    }
    if (!mounted) return;
    if (ref.read(musicPlayerProvider).index < 0) return;
    if (announce && _playedExpanded) {
      setState(() => _playedExpanded = false);
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealPlaying());
      return;
    }
    if (!announce) return;
    final filtered = _query.trim().isNotEmpty;
    showDsToast(
      context: context,
      title: filtered ? context.t.music.queueLocateHidden : context.t.music.queueLocateOffscreen,
      status: DsStatus.warning,
    );
  }

  void _ensureFileCheck(List<audio.MusicTrack> queue) {
    final paths = [for (final song in queue) ?song.localPath];
    final signature = paths.join(String.fromCharCode(0));
    if (signature == _measuredPaths) return;
    _measuredPaths = signature;
    if (paths.isEmpty) {
      _missingFiles = const <String>{};
      return;
    }
    unawaited(_measureFiles(queue, signature));
  }

  Future<void> _measureFiles(List<audio.MusicTrack> queue, String signature) async {
    final missing = <String>{};
    for (final song in List<audio.MusicTrack>.of(queue)) {
      final path = song.localPath;
      if (path == null) continue;
      try {
        // Local existence check is best-effort and only annotates rows.
        // ignore: avoid_slow_async_io
        if (!await File(path).exists()) missing.add(musicTrackKey(song));
      } on Object {
        missing.add(musicTrackKey(song));
      }
    }
    if (!mounted || signature != _measuredPaths) return;
    setState(() => _missingFiles = missing);
  }
}
