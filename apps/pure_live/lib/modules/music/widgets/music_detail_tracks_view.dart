import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/music/library/downloads/music_downloads.dart' show musicDownloadsProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_playlist_file_actions.dart' show downloadNonLocalTracks;
import 'package:pure_live/modules/music/widgets/music_selection.dart';
import 'package:pure_live/modules/music/widgets/music_table_band.dart' show MusicStickyTableBand;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';

/// One compact icon button for a detail band's tool row.
Widget musicBandIconButton({
  required String label,
  required DsIconData icon,
  required VoidCallback? onPressed,
  bool active = false,
}) {
  return DsTooltip(
    excludeFromSemantics: true,
    message: label,
    child: DsButton.icon(
      variant: active ? DsButtonVariant.tinted : DsButtonVariant.ghost,
      size: DsSize.sm,
      semanticLabel: label,
      onPressed: onPressed,
      icon: DsIcon(icon, size: 16),
    ),
  );
}

/// The band's single `⋮` menu button.
Widget musicBandMenuButton({required String label, required List<Widget> items}) => DsMenuAnchor(
  semanticLabel: label,
  align: DsAlign.end,
  items: items,
  builder: (context, controller, _) => DsTooltip(
    excludeFromSemantics: true,
    message: label,
    child: DsButton.icon(
      variant: DsButtonVariant.ghost,
      size: DsSize.sm,
      semanticLabel: label,
      onPressed: controller.toggle,
      icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
    ),
  ),
);

/// A standard batch verb button inside a `MusicSelectionBar`.
Widget musicSelectionVerbButton(String label, DsIconData icon, VoidCallback? onPressed) => DsButton(
  variant: DsButtonVariant.secondary,
  size: DsSize.sm,
  leading: DsIcon(icon, size: 15),
  onPressed: onPressed,
  child: Text(label),
);

/// Single-list detail body on one `CustomScrollView` (via `MusicDetailScroll`):
/// hero + non-pinned search/selection bars + fixed-extent band + shared song
/// rows with the unified capability-gated menu. All verbs live in one place.
final class MusicDetailTracksView extends ConsumerStatefulWidget {
  const MusicDetailTracksView({
    required this.tracks,
    required this.hero,
    required this.listName,
    this.extraMenuItems = const <Widget>[],
    this.bandLeadingLabel,
    this.ranked = false,
    this.onRemoveAt,
    this.removeLabel,
    this.showFavouriteInline = true,
    this.hasAlbum = true,
    this.emptyState,
    this.pageStorageKey,
    this.subtitleBuilder,
    super.key,
  });

  final List<audio.MusicTrack> tracks;
  final Widget hero;
  final String listName;
  final List<Widget> extraMenuItems;
  final String? bandLeadingLabel;
  final bool ranked;
  final void Function(int originalIndex)? onRemoveAt;
  final String? removeLabel;
  final bool showFavouriteInline;
  final bool hasAlbum;
  final Widget? emptyState;
  final Key? pageStorageKey;
  final String? Function(audio.MusicTrack track)? subtitleBuilder;

  @override
  ConsumerState<MusicDetailTracksView> createState() => _MusicDetailTracksViewState();
}

final class _MusicDetailTracksViewState extends ConsumerState<MusicDetailTracksView> {
  final MusicRowSelection _selection = MusicRowSelection();
  final TextEditingController _filterField = TextEditingController();
  bool _searching = false;
  String _filterWords = '';

  @override
  void dispose() {
    _filterField.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      if (_searching) {
        _searching = false;
        _filterWords = '';
        _filterField.clear();
      } else {
        _searching = true;
      }
    });
  }

  List<int> _visibleIndices() {
    final query = _searching ? _filterWords.trim() : '';
    if (query.isEmpty) return [for (var i = 0; i < widget.tracks.length; i++) i];
    final out = <int>[
      for (var i = 0; i < widget.tracks.length; i++)
        if (widget.tracks[i].title.toLowerCase().contains(query.toLowerCase()) ||
            widget.tracks[i].artist.toLowerCase().contains(query.toLowerCase()) ||
            widget.tracks[i].album.toLowerCase().contains(query.toLowerCase()))
          i,
    ];
    return out;
  }

  Future<void> _downloadPicked(List<audio.MusicTrack> picked) async {
    final nonLocal = [
      for (final track in picked)
        if (!track.isLocal) track,
    ];
    if (nonLocal.isEmpty || !mounted) return;
    final queued = await ref.read(musicDownloadsProvider.notifier).downloadAll(nonLocal, listName: widget.listName);
    if (!mounted) return;
    showDsToast(
      context: context,
      title: context.t.music.downloadAllQueued(count: queued),
      status: queued > 0 ? DsStatus.success : DsStatus.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final inset = PageLayoutScope.insetOf(context);
    final tracks = widget.tracks;
    final player = ref.read(musicPlayerProvider.notifier);
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    final favourites = ref.watch(musicFavouritesProvider);
    final favController = ref.read(musicFavouritesProvider.notifier);

    if (tracks.isEmpty) {
      return CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: widget.hero),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16, vertical: DsSpace.s24),
              child: Center(
                child:
                    widget.emptyState ??
                    DsEmptyState(icon: const DsIcon(DsIcons.music), title: Text(t.music.playlistEmptyTitle)),
              ),
            ),
          ),
        ],
      );
    }

    final indices = _visibleIndices();
    final visibleTracks = [for (final i in indices) tracks[i]];
    final picked = _selection.pickedOf(visibleTracks);
    final nonLocalAll = tracks.any((track) => !track.isLocal);

    final menuItems = <Widget>[
      if (tracks.length > 1)
        DsMenuItem(
          leading: const DsIcon(DsIcons.shuffle),
          label: Text(t.music.shuffleOnce),
          onPressed: () => unawaited(player.playAll([...tracks]..shuffle(math.Random()))),
        ),
      if (nonLocalAll)
        DsMenuItem(
          leading: const DsIcon(DsIcons.download),
          label: Text(t.music.downloadAll),
          onPressed: () => unawaited(downloadNonLocalTracks(context, ref, tracks, listName: widget.listName)),
        ),
      ...widget.extraMenuItems,
    ];

    final tools = <Widget>[
      musicBandIconButton(
        label: t.music.listSearch,
        icon: DsIcons.search,
        onPressed: _toggleSearch,
        active: _searching,
      ),
      musicBandIconButton(
        label: _selection.selecting ? t.music.selectionCancel : t.music.selectionStart,
        icon: _selection.selecting ? DsIcons.x : DsIcons.listChecks,
        onPressed: () => setState(() => _selection.setSelecting(selecting: !_selection.selecting)),
        active: _selection.selecting,
      ),
      if (menuItems.isNotEmpty) musicBandMenuButton(label: t.music.moreActions, items: menuItems),
    ];

    final above = <Widget>[
      if (_searching)
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
          child: ref.watch(adaptiveDeviceProvider.select((d) => d.isTv))
              ? TvInputField(
                  controller: _filterField,
                  autofocus: true,
                  clearable: true,
                  placeholder: t.music.listSearch,
                  semanticLabel: t.music.listSearch,
                  onChanged: (value) => setState(() => _filterWords = value),
                )
              : DsSearchField(
                  controller: _filterField,
                  autofocus: true,
                  placeholder: t.music.listSearch,
                  semanticLabel: t.music.listSearch,
                  onChanged: (value) => setState(() => _filterWords = value),
                ),
        ),
      if (_selection.selecting)
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
          child: MusicSelectionBar(
            rangeMode: _selection.rangeMode,
            pickedCount: picked.length,
            totalCount: visibleTracks.length,
            onRangeModeChanged: (value) => setState(() => _selection.rangeMode = value),
            onToggleAll: () => setState(() => _selection.toggleAll(visibleTracks.length)),
            verbs: [
              musicSelectionVerbButton(
                t.music.playAll,
                DsIcons.play,
                picked.isEmpty
                    ? null
                    : () async {
                        await player.playAll(picked);
                        if (mounted) setState(_selection.reset);
                      },
              ),
              musicSelectionVerbButton(
                t.music.playNext,
                DsIcons.listPlus,
                picked.isEmpty ? null : () => unawaited(player.playNextMany(picked)),
              ),
              musicSelectionVerbButton(
                t.music.addToPlaylist,
                DsIcons.listMusic,
                picked.isEmpty ? null : () => unawaited(showAddTracksToPlaylistDialog(context, ref, picked)),
              ),
              if (picked.any((s) => !s.isLocal))
                musicSelectionVerbButton(
                  t.music.selectionDownload,
                  DsIcons.download,
                  picked.isEmpty ? null : () => unawaited(_downloadPicked(picked)),
                ),
            ],
          ),
        ),
    ];

    return CustomScrollView(
      key: widget.pageStorageKey,
      slivers: [
        SliverToBoxAdapter(child: widget.hero),
        MusicStickyTableBand(
          leading: Text(
            widget.bandLeadingLabel ??
                (visibleTracks.length == tracks.length
                    ? t.music.songsCount(count: tracks.length)
                    : '${t.music.songsCount(count: visibleTracks.length)} / ${tracks.length}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          ),
          tools: tools,
          above: above,
          hasAlbum: widget.hasAlbum,
          showFavouriteInline: widget.showFavouriteInline,
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24),
          sliver: SliverList.builder(
            itemCount: visibleTracks.length,
            itemBuilder: (context, position) {
              final originalIndex = indices[position];
              final song = tracks[originalIndex];
              return MusicSongRow(
                track: song,
                number: widget.ranked ? originalIndex + 1 : position + 1,
                ranked: widget.ranked,
                playing: playingKey == musicTrackKey(song),
                favourite: favourites.contains(song),
                subtitle: widget.subtitleBuilder?.call(song),
                selecting: _selection.selecting,
                selected: _selection.selecting && _selection.isPicked(position),
                onSelected: () => setState(() {
                  if (_selection.rangeMode) {
                    _selection.rangeAt(visibleTracks.length, position);
                  } else {
                    _selection.toggleAt(position);
                  }
                }),
                onPlay: () => unawaited(player.playAll(visibleTracks, index: position)),
                onFavourite: () => unawaited(favController.toggle(song)),
                showFavouriteInline: widget.showFavouriteInline,
                hasAlbum: widget.hasAlbum,
                onRemove: widget.onRemoveAt == null ? null : () => widget.onRemoveAt!.call(originalIndex),
                removeLabel: widget.removeLabel,
                onPlayNext: () => unawaited(player.playNext(song)),
                onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
                onDownload: song.isLocal
                    ? null
                    : () => unawaited(downloadTrackWithToast(context, ref, song, listName: widget.listName)),
                onToggleSource: song.isLocal ? null : () => unawaited(showToggleSourceDialog(context, ref, song)),
              );
            },
          ),
        ),
      ],
    );
  }
}
