import 'dart:async' show unawaited;
import 'dart:io' show File;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/app.dart' show RouteNames;
import 'package:pure_live/app/providers/boot/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/music/controller/library/music_library.dart';
import 'package:pure_live/modules/music/controller/library/music_playlists.dart' show musicPlaylistsProvider;
import 'package:pure_live/modules/music/controller/playback/music_playback.dart';
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/shared.dart' show MusicNowCard;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// The play queue: the panel beside the player and the sheet the bar's queue
/// button raises. It walks to the playing row once per song and empties from
/// its own header, so the list is managed where it is shown.
///
/// The list is split at the playhead: 已播放 above it — collapsed by default,
/// most recent first — and 接下来播放 from it on, the part the viewer still
/// rearranges. A song whose local file vanished, or one the engine already
/// refused, keeps its row but says so beside its title.
///
/// The header carries the queue's own tools: a filter box that cuts both
/// groups as one types, a jump back to the song on air, the batch cleanups
/// (已播放, 失效的) and 存为歌单 — because a queue the viewer shaped by
/// dragging is a playlist the moment they want to keep it.
final class MusicQueuePanel extends ConsumerStatefulWidget {
  /// The queue panel.
  const MusicQueuePanel({super.key});

  @override
  ConsumerState<MusicQueuePanel> createState() => MusicQueuePanelState();
}

final class MusicQueuePanelState extends ConsumerState<MusicQueuePanel> {
  /// How many rows a group draws before offering the rest; a queue of several
  /// hundred opens quickly and says how much it still holds.
  static const int _kGroupPage = 100;

  /// The playing row's mark: a queue some hundreds long arrives where the
  /// song is, not at its head.
  final GlobalKey _playingKey = GlobalKey();

  /// The song the panel last walked to; a new song moves the view again.
  String? _locatedFor;

  /// Whether the played group is open; it starts closed so the panel opens on
  /// the song on air.
  bool _playedExpanded = false;
  int _upNextShown = _kGroupPage;
  int _playedShown = _kGroupPage;

  /// What the filter box holds, matched against title, artist and album.
  final TextEditingController _filter = TextEditingController();
  String _query = '';

  /// Queue entries whose local file is gone, keyed like the dislikes.
  Set<String> _missingFiles = const <String>{};

  /// The local paths [_missingFiles] was measured for.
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
    // A reorder keeps the track, its index and the length, so the engine's
    // snapshot compares equal to the last one; the revision is the only sign
    // that the order changed.
    ref.watch(musicQueueRevisionProvider);
    // The now-card's progress in whole percent: the panel rebuilds only when
    // the hundredth step flips, never on every engine tick.
    final nowPercent = ref.watch(
      musicPlayerProvider.select(
        (state) =>
            state.duration > Duration.zero ? (state.position.inMilliseconds * 100 ~/ state.duration.inMilliseconds) : 0,
      ),
    );
    final failed = ref.watch(musicFailedTracksProvider);
    final controller = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favouriteController = ref.read(musicFavouritesProvider.notifier);
    if (queueLength == 0 || track == null) {
      return Center(
        child: DsEmptyState(icon: const DsIcon(DsIcons.listMusic), title: Text(t.music.queueEmpty)),
      );
    }
    final queue = controller.queue();
    _ensureFileCheck(queue);
    // The queue positions in play order: list order, or the shuffle the engine
    // materialized, so 已播放 means "already played" rather than "earlier in
    // the list" while shuffled.
    final order = controller.playOrder();
    final cursor = order.indexOf(index);
    final played = cursor > 0 ? order.sublist(0, cursor).reversed.toList(growable: false) : const <int>[];
    final upNext = cursor >= 0 ? order.sublist(cursor) : order;
    // The filter cuts both groups as one: a keyword keeps the rows whose
    // song, people or record match, and a count says what survived.
    final filter = _query.trim().toLowerCase();
    bool matches(int queueIndex) {
      if (filter.isEmpty) return true;
      final song = queue[queueIndex];
      return song.title.toLowerCase().contains(filter) ||
          song.artist.toLowerCase().contains(filter) ||
          song.album.toLowerCase().contains(filter);
    }

    final shownPlayed = [
      for (final queueIndex in played)
        if (matches(queueIndex)) queueIndex,
    ];
    final shownUpNext = [
      for (final queueIndex in upNext)
        if (matches(queueIndex)) queueIndex,
    ];
    // 打开即定位, and follow the song the queue steps onto: the panel walks
    // to the playing row once per song, not on every rebuild. A new song also
    // puts the two groups back to their first page. While a filter is up the
    // walk stands down — the viewer asked for a view, not a chase.
    final trackKey = musicTrackKey(track);
    if (filter.isEmpty && trackKey != _locatedFor && index >= 0 && index < queue.length) {
      _locatedFor = trackKey;
      _upNextShown = _kGroupPage;
      _playedShown = _kGroupPage;
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealPlaying());
    }
    // The queue's own measure: how long the list still runs, the reference's
    // line under the panel's title.
    final total = queue.fold(Duration.zero, (sum, song) => sum + (song.duration ?? Duration.zero));
    final filtered = filter.isNotEmpty;

    Widget row(int queueIndex, {required bool inUpNext}) {
      final song = queue[queueIndex];
      final key = musicTrackKey(song);
      final unavailable = _missingFiles.contains(key)
          ? t.music.queueMissingFile
          : failed.contains(key)
          ? t.music.queueUnplayable
          : null;
      final playing = queueIndex == index;
      // The drag grip rides inside the row's hover actions, so the resting
      // queue reads as a list of songs, not a rack of handles. Only the
      // reorderable group carries one — and only when reordering is on at
      // all (a shuffled or filtered queue does not reorder).
      final reorderable = mode != audio.PlayMode.random && !filtered;
      // The slot key rides on the subtree the list copies onto its item
      // wrapper, so it must stay a ValueKey — a GlobalKey here would be
      // mounted twice (wrapper and content) and throw every frame. The
      // locator for the song on air therefore sits one level down, where
      // only one widget ever carries it.
      Widget buildRow() => MusicSongRow(
        track: song,
        playing: playing,
        favourite: favourites.contains(song),
        unavailableReason: unavailable,
        trailingHandle: inUpNext && reorderable ? const DsReorderableHandle() : null,
        onPlay: () => unawaited(controller.playAt(queueIndex)),
        onFavourite: () => unawaited(favouriteController.toggle(song)),
        onPlayNext: inUpNext && !playing ? () => unawaited(controller.playNextFromQueue(queueIndex)) : null,
        onRemove: () => unawaited(controller.removeAt(queueIndex)),
        onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
        onDownload: () => unawaited(downloadTrackWithToast(context, ref, song)),
      );
      return KeyedSubtree(
        key: ValueKey<String>('queue-slot-$queueIndex'),
        child: playing ? KeyedSubtree(key: _playingKey, child: buildRow()) : buildRow(),
      );
    }

    Widget groupHeader(String label, int count, {bool expanded = true, VoidCallback? onToggle, bool showCount = true}) {
      // Under a filter the label already carries “筛出 x/y” — a shown-count
      // on top of it reads the same figure twice.
      final caption = showCount ? '$label · ${t.music.songsCount(count: count)}' : label;
      final content = Row(
        spacing: DsSpace.s4,
        children: [
          Flexible(
            child: Text(
              caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.label.copyWith(color: colors.textMuted),
            ),
          ),
          if (onToggle != null)
            DsIcon(expanded ? DsIcons.chevronUp : DsIcons.chevronDown, size: 14, color: colors.textSubtle),
        ],
      );
      if (onToggle == null) {
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s4, DsSpace.s8, 0),
          child: content,
        );
      }
      return DsPressable(
        onPressed: onToggle,
        semanticLabel: caption,
        expanded: expanded,
        builder: (context, states, child) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return DsFocusRing(
            focused: states.contains(WidgetState.focused),
            borderRadius: BorderRadius.circular(theme.radii.card),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s4),
              decoration: DsBoxDecoration(
                color: lit ? colors.hover : null,
                borderRadius: BorderRadius.circular(theme.radii.card),
              ),
              child: child,
            ),
          );
        },
        child: content,
      );
    }

    Widget showMore(int remaining, VoidCallback onPressed) => Padding(
      padding: const EdgeInsets.only(top: DsSpace.s4, right: DsSpace.s8),
      child: Center(
        child: DsButton(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          onPressed: onPressed,
          child: Text(t.music.queueShowMore(count: remaining)),
        ),
      ),
    );

    // The header's tool row: the queue's measure, then the verbs that shape
    // it — the filter, the jump, the cleanups, the save-as-playlist.
    Widget tools() {
      final failureKeys = {for (final key in failed) key};
      final playedCount = played.length;
      final unavailableCount = [
        for (final queueIndex in upNext)
          if (_missingFiles.contains(musicTrackKey(queue[queueIndex])) ||
              failureKeys.contains(musicTrackKey(queue[queueIndex])))
            queueIndex,
      ].length;
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s4, DsSpace.s8, 0),
        child: Row(
          spacing: DsSpace.s4,
          children: [
            Expanded(
              child: Text(
                [
                  t.music.queueTitle,
                  t.music.songsCount(count: queueLength),
                  if (total > Duration.zero) musicDurationText(total),
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: colors.textSubtle),
              ),
            ),
            // Three bare glyphs read as noise until a hover names them; the
            // tooltips speak the same words the screen-reader labels carry.
            DsTooltip(
              excludeFromSemantics: true,
              message: t.music.queueLocate,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.queueLocate,
                onPressed: _revealPlaying,
                icon: const DsIcon(DsIcons.locateFixed, size: 16),
              ),
            ),
            DsTooltip(
              excludeFromSemantics: true,
              message: t.music.queueSaveAsPlaylist,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.queueSaveAsPlaylist,
                onPressed: () => unawaited(_saveQueueAsPlaylist(context, queue)),
                icon: const DsIcon(DsIcons.bookPlus, size: 16),
              ),
            ),
            DsTooltip(
              excludeFromSemantics: true,
              message: t.music.queueCleanup,
              child: DsMenuAnchor(
                semanticLabel: t.music.queueCleanup,
                align: DsAlign.end,
                items: [
                  DsMenuItem(
                    label: Text(t.music.queueClearPlayed(count: playedCount)),
                    onPressed: playedCount == 0 ? null : () => unawaited(controller.removeIndices(played)),
                  ),
                  DsMenuItem(
                    label: Text(t.music.queueClearUnavailable(count: unavailableCount)),
                    onPressed: unavailableCount == 0
                        ? null
                        : () => unawaited(
                            controller.removeIndices([
                              for (final queueIndex in upNext)
                                if (_missingFiles.contains(musicTrackKey(queue[queueIndex])) ||
                                    failureKeys.contains(musicTrackKey(queue[queueIndex])))
                                  queueIndex,
                            ]),
                          ),
                  ),
                  const DsMenuDivider(),
                  // The queue cannot be brought back, so the ask comes first —
                  // the same confirm the old trash button made.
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
            ),
          ],
        ),
      );
    }

    // The card fill is the host's — the queue draws its rows on it.
    return Padding(
      padding: const EdgeInsets.only(top: DsSpace.s8, right: DsSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s4,
        children: [
          tools(),
          // The on-air card: what the queue is playing, its art and its
          // progress — the same voice the Recent page's resume strip and the
          // BiliMusic queue wear.
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s4, DsSpace.s8, 0),
            child: MusicNowCard(
              // The card names the song and its credits, not the same words
              // twice — [musicTrackCredits] drops an album that is the title,
              // so the two lines cannot read as one line printed again.
              title: track.title,
              subtitle: musicTrackCredits(track) ?? t.music.nowPlaying,
              cover: MusicArtwork(track: track, size: DsSize.lg),
              progress: nowPercent / 100,
              // The card is a door: tapping it opens the player the same way
              // the bar's own surface does.
              onTap: () => unawaited(context.push(RouteNames.musicPlayer)),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, 0, DsSpace.s8, 0),
            // The TV shape off a remote: a live search field would eat the
            // remote's arrows for caret moves (the bilimusic queue's rule).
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
                : ListView(
                    children: [
                      if (played.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(right: DsSpace.s8),
                          child: groupHeader(
                            filtered
                                ? '${t.music.queuePlayed} · ${t.music.queueFilteredOf(total: played.length, shown: shownPlayed.length)}'
                                : t.music.queuePlayed,
                            shownPlayed.length,
                            showCount: !filtered,
                            expanded: _playedExpanded,
                            onToggle: () {
                              setState(() => _playedExpanded = !_playedExpanded);
                              // The rows above the playhead change the list's height;
                              // the song on air stays where the viewer left it.
                              WidgetsBinding.instance.addPostFrameCallback((_) => _revealPlaying());
                            },
                          ),
                        ),
                        if (_playedExpanded)
                          DsListSection(
                            children: [
                              for (final queueIndex in shownPlayed.take(_playedShown)) row(queueIndex, inUpNext: false),
                              if (shownPlayed.length > _playedShown)
                                showMore(
                                  shownPlayed.length - _playedShown,
                                  () => setState(() => _playedShown += _kGroupPage),
                                ),
                            ],
                          ),
                      ],
                      Padding(
                        padding: const EdgeInsets.only(right: DsSpace.s8),
                        child: groupHeader(
                          filtered
                              ? '${t.music.queueUpNext} · ${t.music.queueFilteredOf(total: upNext.length, shown: shownUpNext.length)}'
                              : t.music.queueUpNext,
                          shownUpNext.length,
                          showCount: !filtered,
                        ),
                      ),
                      DsListSection(
                        children: [
                          // The up-next rows reorder by dragging — a handle at each
                          // row's end on a pointer, a long press on touch. The engine
                          // keeps the song on air playing wherever it lands. A
                          // shuffled queue plays a permutation, not the list order,
                          // so its rows are not draggable — but 下一首播放 still
                          // promotes, the move rebuilding the shuffle with the song
                          // on air at its head.
                          DsReorderableList(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: EdgeInsets.zero,
                            // The grip is drawn inside each row's hover actions
                            // ([MusicSongRow.trailingHandle]), so the list
                            // adds none of its own permanent ones.
                            defaultHandles: false,
                            itemCount: math.min(_upNextShown, shownUpNext.length),
                            onReorder: mode == audio.PlayMode.random || filtered
                                ? null
                                : (from, to) => unawaited(controller.moveInQueue(shownUpNext[from], shownUpNext[to])),
                            itemBuilder: (context, position) => row(shownUpNext[position], inUpNext: true),
                          ),
                        ],
                      ),
                      if (shownUpNext.length > _upNextShown)
                        showMore(shownUpNext.length - _upNextShown, () => setState(() => _upNextShown += _kGroupPage)),
                    ],
                  ),
          ),
        ],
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

  /// Shelves the queue as a named playlist — the save-as dialog asks for the
  /// name, the playlists controller does the write, and a toast says what
  /// landed. Every queue entry joins, duplicates skipped, in play order.
  Future<void> _saveQueueAsPlaylist(BuildContext context, List<audio.MusicTrack> queue) async {
    final t = context.t;
    if (queue.isEmpty) return;
    final field = TextEditingController();
    final name = await showAppDialog<String>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(t.music.queueSaveAsPlaylist),
        description: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Text(t.music.queueSaveAsPlaylistDesc(count: queue.length), style: DsTheme.of(context).typography.caption),
            TvInputField(controller: field, autofocus: true, semanticLabel: t.music.playlistName),
          ],
        ),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.common.cancel),
          ),
          // Confirm waits for a name: a blank confirm closes the dialog
          // without saving anything (the tag editor's empty-name rule).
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
    // The playlist was created empty a line ago, so zero writes cannot mean
    // “already there” — only the store refusing. Saying “name exists” would
    // both misreport the failure and hide it.
    if (added > 0) {
      showDsToast(
        context: context,
        title: t.music.queueSavedAsPlaylist(name: name, count: added),
        status: DsStatus.success,
      );
    } else {
      showDsToast(context: context, title: t.music.queueSaveFailed, status: DsStatus.danger);
    }
  }

  /// Walks the list to the song on air, once the frame laid it out. A
  /// filter that hides the playing row leaves nothing to walk to — the
  /// press says so instead of doing nothing.
  void _revealPlaying() {
    final keyContext = _playingKey.currentContext;
    if (keyContext != null) {
      if (!mounted) return;
      Scrollable.ensureVisible(keyContext, alignment: 0.3, duration: const Duration(milliseconds: 120));
      return;
    }
    // Nothing mounted to walk to: a filter hiding the playing row, or a row
    // scrolled out of the built list (ensureVisible only reaches mounted
    // rows — a long queue scrolled deep lands here). Both say so rather than
    // take a silent press; nothing on air stays quiet, there is no row.
    if (!mounted) return;
    if (ref.read(musicPlayerProvider).index < 0) return;
    final filtered = _query.trim().isNotEmpty;
    showDsToast(
      context: context,
      title: filtered ? context.t.music.queueLocateHidden : context.t.music.queueLocateOffscreen,
      status: DsStatus.warning,
    );
  }

  /// Measures which of the queue's local files still exist, once per set of
  /// paths: a queue of streamed songs costs nothing, and a file deleted while
  /// the panel is open shows on the next measurement.
  void _ensureFileCheck(List<audio.MusicTrack> queue) {
    final paths = [for (final song in queue) ?song.localPath];
    final signature = paths.join('\u0000');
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
    // A snapshot, not the engine's live queue view: the walk suspends per
    // file, and a row removed (or a sweep) mid-walk would throw the
    // iterator's ConcurrentModificationError out of an unawaited future.
    for (final song in List<audio.MusicTrack>.of(queue)) {
      final path = song.localPath;
      if (path == null) continue;
      try {
        // A local library runs to hundreds of files; the check stays off the
        // frame rather than probing each one synchronously.
        // ignore: avoid_slow_async_io
        if (!await File(path).exists()) missing.add(musicTrackKey(song));
      } on Object {
        // A path the platform cannot even ask about counts as gone.
        missing.add(musicTrackKey(song));
      }
    }
    if (!mounted || signature != _measuredPaths) return;
    setState(() => _missingFiles = missing);
  }
}
