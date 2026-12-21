import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/dislikes/music_dislikes.dart' show musicDislikesProvider;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicTrackKey;
import 'package:pure_live/modules/music/library/local/music_local.dart' show musicLocalCoverProvider;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show MusicQuality, musicPlaybackSettingsProvider, musicQualityByScriptName, musicSourceDisplayName;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_browse_links.dart'
    show musicTrackArtistId, openMusicAlbum, openMusicArtist;
import 'package:pure_live/shared/shared.dart'
    show MusicRowPill, MusicRowPillTone, PlMotion, PlOnAirEqualizer, cachedImage;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// The content tabs the module's pages wear: 44 tall, starting flush with
/// the strip that holds them, and no hairline under the row — the same
/// measure the video module set, and the one the component's own defaults
/// (46 tall, a border-coloured rule) would otherwise contradict.
const DsTabsStyle kMusicFeedTabsStyle = DsTabsStyle(
  height: 44,
  padding: EdgeInsets.zero,
  dividerColor: Color(0x00000000),
);

/// The song's own tier marker, the reference's 无损 / Hi-Res tag beside a title.
///
/// Only the lossless steps are marked: a 128K or 320K song carries nothing a
/// listener would read as news. A source that never listed the song's
/// renditions leaves [audio.MusicTrack.qualities] empty, and the row then says
/// nothing rather than guessing what the platform could serve.
String? musicQualityBadgeOf(Translations t, audio.MusicTrack track) {
  final offered = track.qualities;
  if (offered.isEmpty) return null;
  final ids = {for (final quality in offered) quality.id};
  if (ids.contains(MusicQuality.hiRes.scriptName)) return t.music.badgeHiRes;
  if (ids.contains(MusicQuality.lossless.scriptName)) return t.music.qualityLossless;
  return null;
}

/// The song's listed renditions in the module's own words, best last; an id
/// the four steps do not name is left out rather than shown as a guess.
String musicQualitiesText(Translations t, audio.MusicTrack track) =>
    [for (final quality in track.qualities) ?musicQualityByScriptName(quality.id)?.label(t)].join(' · ');

/// Who sang it and which record it came off, as one line: the module's only
/// spelling of a song's credits.
///
/// Empty pieces drop out and a song with neither yields null, so a row shows
/// its own fallback rather than a dangling separator. A song whose album is
/// its own title — the single that named its record — drops that piece too:
/// the album name is then the title the line already sits under, and reading
/// it twice reads as a glitch. The bar under every music page and the list
/// rows both read this, so the same song cannot be credited one way in the
/// bar and another way in the list above it.
///
/// The library's search results deliberately do not: that row spends its second
/// piece on the source the song came from, which is the one fact that differs
/// between two hits on the same title.
String? musicTrackCredits(audio.MusicTrack track) {
  final parts = [
    if (track.artist.isNotEmpty) track.artist,
    if (track.album.isNotEmpty && track.album != track.title) track.album,
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// A song's album art: a square with the control corner, the shape every
/// record sleeve has. A circle reads as a face, and a column of faces reads
/// as a contact book rather than a track list.
///
/// Drawn only when a picture exists — a song the platform gave no cover
/// draws nothing at all, since a stand-in tile reads as a fake cover. A list
/// that keeps its columns aligned asks for the art's slot to be held empty
/// instead ([reserveSpace]).
///
/// Streamed tracks carry a cover URI; a local file carries its picture inside
/// its own tags, read on demand and drawn from memory.
final class MusicArtwork extends ConsumerWidget {
  /// The art of [track].
  const MusicArtwork({required this.track, this.size = DsSize.sm, this.side, this.reserveSpace = false, super.key});

  final audio.MusicTrack track;
  final DsSize size;

  /// The art's side; null reads [size]'s own.
  final double? side;

  /// Whether a song without art keeps an empty slot of the art's own side.
  final bool reserveSpace;

  /// The art's side this theme gives [size], or [side] when it is named.
  static double extentOf(BuildContext context, {DsSize size = DsSize.sm, double? side}) {
    if (side != null) return side;
    final sizes = DsTheme.sizesOf(context);
    return switch (size) {
      DsSize.xs => sizes.xs,
      DsSize.sm => sizes.sm,
      DsSize.md => sizes.md,
      DsSize.lg => sizes.lg,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = DsTheme.of(context);
    final extent = extentOf(context, size: size, side: side);
    final local = track.isLocal ? ref.watch(musicLocalCoverProvider(track)).value : null;
    final image = local != null
        ? MemoryImage(local)
        : track.coverUri == null
        ? null
        : cachedImage(track.coverUri.toString(), policy: ImageCachePolicies.albumCover);
    // No picture, or one that fails on the way in: the same empty slot.
    final empty = SizedBox.square(dimension: extent);
    if (image == null) return reserveSpace ? empty : const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(theme.radii.control(extent)),
      child: DsImage(image: image, width: extent, height: extent, semanticLabel: track.title, fallback: empty),
    );
  }
}

/// One song in a list: its art, name and artist, the favourite heart, and the
/// remove verb on the lists that collect songs. The row's on-air tally is
/// the motion system's [PlOnAirEqualizer] — the mark the live module's
/// rows, the IPTV channel list and the music lists share.
///
/// A row is the play control: the reference plays a song by choosing its row,
/// so a separate play button would be a second way to say the same thing.
final class MusicSongRow extends ConsumerWidget {
  /// A song row for [track].
  const MusicSongRow({
    required this.track,
    required this.playing,
    required this.favourite,
    required this.onPlay,
    required this.onFavourite,
    this.number,
    this.ranked = false,
    this.onRemove,
    this.onPlayNext,
    this.onAddToPlaylist,
    this.onDownload,
    this.onToggleSource,
    this.onEditTags,
    this.onMoveUp,
    this.onMoveDown,
    this.subtitle,
    this.unavailableReason,
    this.selecting = false,
    this.selected = false,
    this.onSelected,
    this.trailingHandle,
    super.key,
  });

  final audio.MusicTrack track;

  /// Whether this is the song on air.
  final bool playing;

  /// Whether the song is in the viewer's collection.
  final bool favourite;

  final VoidCallback onPlay;
  final VoidCallback onFavourite;

  /// The song's place in the list, printed in the leading column; null
  /// leaves the column empty (the row then leads with its art alone).
  final int? number;

  /// Whether that place is a chart standing: the top three numerals then
  /// grade their ink by it — the accent is the first place's alone and the
  /// heaviest weight there, the second and third keep the primary and muted
  /// inks a step below it, and every place after is the subtle ink any
  /// number is read in. An unranked list keeps all its numerals in that
  /// last ink.
  final bool ranked;

  /// Removes the song from the list it is drawn in, when the list owns one.
  final VoidCallback? onRemove;

  /// Puts the song right after the one on air.
  final VoidCallback? onPlayNext;

  /// Adds the song to one of the viewer's playlists.
  final VoidCallback? onAddToPlaylist;

  /// Downloads the song.
  final VoidCallback? onDownload;

  /// Swaps the song to another platform's copy — the reference's 歌曲换源.
  final VoidCallback? onToggleSource;

  /// Edits the song's tags in its file — the reference's 编辑歌曲标签; local
  /// songs only.
  final VoidCallback? onEditTags;

  /// Moves the song one place up in its list.
  final VoidCallback? onMoveUp;

  /// Moves the song one place down in its list.
  final VoidCallback? onMoveDown;

  /// A line under the title; the artist by default.
  final String? subtitle;

  /// Why this song cannot play right now — its file is gone or the engine
  /// failed on it. The row dims its title and says so beside it; null for a
  /// row that has nothing to warn about.
  final String? unavailableReason;

  /// Whether the row shows a selection box instead of its actions.
  final bool selecting;

  /// Whether this row is picked, while [selecting].
  final bool selected;

  /// Picks or unpicks the row; tapping the row does the same while selecting.
  final VoidCallback? onSelected;

  /// The list's drag grip, drawn as the hover actions' first control. Only a
  /// row inside a reorderable list carries one; the resting row hides it
  /// with the rest of the actions, and Alt+arrow keeps reordering for the
  /// keyboard.
  final Widget? trailingHandle;

  /// Puts the song's display name on the clipboard.
  Future<void> _copyName(BuildContext context) async {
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

  /// Shows what the track knows about itself — the reference's 歌曲详情.
  void _showDetails(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final empty = t.music.songDetailEmpty;
    // The page the sheet was opened from: the sheet closes first, then the
    // album or artist page opens above it.
    final page = context;
    // The source names itself the way every list names it (the viewer's
    // alias choice included), not as the bare id the track carries.
    final settings = ref.read(musicPlaybackSettingsProvider);
    final source = ref.read(musicSourceListProvider).where((entry) => entry.id == track.sourceId).firstOrNull;
    final sourceLabel = source == null
        ? track.sourceId
        : musicSourceDisplayName(t, settings.sourceNameType, source.id, source.name);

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
                ? Text(value.isEmpty ? empty : value, style: theme.typography.body)
                : DsLink(
                    label: value.isEmpty ? empty : value,
                    style: const DsLinkStyle(underlineWidth: 0),
                    onPressed: onPressed,
                  ),
          ),
        ],
      ),
    );

    unawaited(
      showAppDialog<void>(
        context: context,
        builder: (context) => AppDialog(
          title: Text(t.music.songDetails),
          description: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              row(t.music.songDetailTitle, track.title),
              row(
                t.music.songDetailArtist,
                track.artist,
                onPressed: track.artist.isEmpty
                    ? null
                    : () {
                        // The sheet rides a row that keeps mutating under it
                        // (a rescan, the queue ticking); a dead row's context
                        // cannot be asked for a navigator any more.
                        if (!page.mounted) return;
                        Navigator.of(page).pop();
                        openMusicArtist(
                          page,
                          sourceId: track.sourceId,
                          artist: track.artist,
                          artistId: musicTrackArtistId(track),
                        );
                      },
              ),
              row(
                t.music.songDetailAlbum,
                track.album,
                onPressed: (track.albumId ?? '').isEmpty
                    ? null
                    : () {
                        if (!page.mounted) return;
                        Navigator.of(page).pop();
                        openMusicAlbum(page, sourceId: track.sourceId, albumId: track.albumId!);
                      },
              ),
              row(t.music.songDetailDuration, _durationText(track.duration)),
              // The renditions the platform listed for this song. Empty when
              // it never said, which the row shows as its dash.
              row(t.music.songDetailQualities, musicQualitiesText(t, track)),
              row(t.music.songDetailSource, sourceLabel),
              if (track.localPath != null) row(t.music.songDetailPath, track.localPath!),
            ],
          ),
          actions: [DsButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.common.close))],
        ),
      ),
    );
  }

  static String _durationText(Duration? duration) {
    if (duration == null || duration.inMilliseconds <= 0) return '';
    final totalSeconds = duration.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');

    return hours > 0 ? '$hours:${minutes.toString().padLeft(2, '0')}:$seconds' : '$minutes:$seconds';
  }

  /// Adds or removes the dislike rule and words the answer; a refused write
  /// speaks its failure instead of reading as the opposite side's success.
  Future<void> _toggleDislike(BuildContext context, WidgetRef ref) async {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final artist = subtitle ?? track.artist;
    // The state is the persisted key set; the controller's own contains()
    // is a method on the notifier, which a watch can never rebuild on.
    final disliked = ref.watch(musicDislikesProvider).contains(musicTrackKey(track));
    // A paused on-air row keeps its tally but holds it still: the bars
    // dance only while sound is actually coming out.
    final sounding = ref.watch(musicPlayerProvider.select((state) => state.playing));
    final duration = _durationText(track.duration);
    // The leading numeral's ink: a ranked list medals its top three — red,
    // orange, accent, all at the heaviest weight — the same grammar the
    // BiliMusic rows read, so a chart learned in either module reads the
    // same in the other. Every place after keeps the subtle ink any number
    // is read in. The song on air keeps its bars over any of it. The medals
    // take the text role of each status, not the fill: the fill is a
    // surface paint, and as ink on the row it misses the contrast floor
    // the text role carries.
    TextStyle indexStyle() => switch (ranked ? number : null) {
      1 => theme.typography.numeric(
        theme.typography.caption.copyWith(color: colors.danger.text, fontWeight: FontWeight.w800),
      ),
      2 => theme.typography.numeric(
        theme.typography.caption.copyWith(color: colors.warning.text, fontWeight: FontWeight.w800),
      ),
      3 => theme.typography.numeric(
        theme.typography.caption.copyWith(color: colors.accent, fontWeight: FontWeight.w800),
      ),
      _ => theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle)),
    };
    return DsPressable(
      onPressed: selecting ? onSelected : onPlay,
      builder: (context, states, _) {
        // The row lights for the keyboard/D-pad too: a focus that only
        // fades the trailing verbs in speaks to nobody scanning by row.
        final hovered = states.contains(WidgetState.hovered);
        final focused = states.contains(WidgetState.focused);
        return LayoutBuilder(
          builder: (context, constraints) {
            // The table's full set of columns needs the room for them; a
            // narrow list keeps the title, the length and the verbs.
            final wide = constraints.maxWidth >= 620;
            // The row's columns, closed over the builder's own locals.
            Widget rowColumns() => Row(
              spacing: DsSpace.s12,
              children: [
                SizedBox(
                  width: _kSongIndexWidth,
                  child: Center(
                    // The resting numeral yields to a play glyph under the
                    // pointer: the row is its own play control, and the glyph
                    // says so before the press does. The song on air keeps its
                    // tally over both.
                    child: playing
                        ? PlOnAirEqualizer(paused: !sounding)
                        : AnimatedSwitcher(
                            duration: PlMotion.of(context).quick,
                            switchInCurve: PlMotion.of(context).fadeCurve,
                            switchOutCurve: PlMotion.of(context).fadeOutCurve,
                            child: hovered && !selecting
                                ? DsIcon(
                                    DsIcons.play,
                                    key: const ValueKey('hover-play'),
                                    size: 16,
                                    color: colors.accentText,
                                  )
                                : Text(
                                    '${number ?? ''}',
                                    key: const ValueKey('number'),
                                    textAlign: TextAlign.center,
                                    style: indexStyle(),
                                  ),
                          ),
                  ),
                ),
                MusicArtwork(track: track, side: kMusicSongArtSide),
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 2,
                    children: [
                      // The title line carries the title alone: the pills the
                      // old row shared this line with stole the pixels the
                      // name needs in a narrow panel.
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.body.copyWith(
                          color: unavailableReason != null
                              ? colors.textSubtle
                              : playing
                              ? colors.accent
                              : colors.text,
                          fontWeight: playing ? FontWeight.w600 : null,
                        ),
                      ),
                      // The artist's line carries the marks: the platform's
                      // quality tier and the unplayable warning ride beside
                      // the name instead of beside the title.
                      Row(
                        spacing: DsSpace.s4,
                        children: [
                          if (artist.isNotEmpty)
                            Flexible(
                              child: Text(
                                artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.small.copyWith(color: colors.textMuted),
                              ),
                            ),
                          if (unavailableReason case final reason?)
                            MusicRowPill(reason, tone: MusicRowPillTone.warning),
                          // The song's own tier, the reference's mark beside a
                          // title: what the platform listed for this song,
                          // not what the player was asked to fetch. The tier
                          // wears the amber the reference players give their
                          // quality marks — one quiet gold a list, not a
                          // badge of accent on every row.
                          if (musicQualityBadgeOf(t, track) case final badge?)
                            MusicRowPill(badge, tone: MusicRowPillTone.warning),
                        ],
                      ),
                    ],
                  ),
                ),
                if (wide)
                  Expanded(
                    flex: 3,
                    child: Text(
                      track.album.isEmpty ? t.music.songAlbumUnknown : track.album,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(
                        color: track.album.isEmpty ? colors.textSubtle : colors.textMuted,
                      ),
                    ),
                  ),
                // The row's trailing slot is one constant measure, wide enough
                // for its verbs — nothing in the row is squeezed to make room,
                // and the header's words sit over their column at rest as well
                // as on hover. At rest the slot shows the song's length; on
                // hover or keyboard focus the verbs cross-fade over it, and
                // the drag grip, when the list owns one, leads the group.
                SizedBox(
                  width: _songActionsSlotWidth(context, withHandle: trailingHandle != null),
                  child: Builder(
                    builder: (context) {
                      // A touch platform never raises `hovered`, and its taps
                      // raise no keyboard-gated focus, so the verbs would stay
                      // behind the glass for good; there they keep the slot
                      // visible, and the length yields it to them.
                      final touch = DsTheme.sizesOf(context).minTapTarget > _kPointerTapTarget;
                      final reveal = selecting || hovered || states.contains(WidgetState.focused) || touch;
                      if (selecting) {
                        return Align(
                          alignment: AlignmentDirectional.centerEnd,
                          // The row is a bare pressable, not a list row that
                          // merges semantics — the checkbox names itself the
                          // song it picks.
                          child: DsCheckbox(
                            value: selected,
                            semanticLabel: track.displayName,
                            onChanged: (_) => onSelected?.call(),
                          ),
                        );
                      }
                      return Stack(
                        alignment: AlignmentDirectional.centerEnd,
                        children: [
                          AnimatedOpacity(
                            duration: PlMotion.of(context).quick,
                            curve: PlMotion.of(context).fadeOutCurve,
                            opacity: reveal ? 0 : 1,
                            // The slot is narrow and shared with the reveal
                            // buttons; a long duration under a scaled-up font
                            // folds instead of wrapping out of the row.
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerEnd,
                              child: Text(
                                duration,
                                maxLines: 1,
                                textAlign: TextAlign.end,
                                style: theme.typography.numeric(
                                  theme.typography.caption.copyWith(color: colors.textMuted),
                                ),
                              ),
                            ),
                          ),
                          IgnorePointer(
                            ignoring: !reveal,
                            child: AnimatedOpacity(
                              duration: PlMotion.of(context).quick,
                              curve: PlMotion.of(context).fadeCurve,
                              opacity: reveal ? 1 : 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                spacing: DsSpace.s4,
                                children: [
                                  ?trailingHandle,
                                  // Hover-reveal glyphs are noise until a
                                  // hover names them; the tooltips speak the
                                  // same words the screen-reader labels do,
                                  // the now-playing bar's heart included.
                                  DsTooltip(
                                    excludeFromSemantics: true,
                                    message: favourite ? t.music.unfavourite : t.music.favourite,
                                    child: DsButton.icon(
                                      variant: DsButtonVariant.ghost,
                                      size: DsSize.sm,
                                      semanticLabel: favourite ? t.music.unfavourite : t.music.favourite,
                                      onPressed: onFavourite,
                                      icon: DsIcon(
                                        DsIcons.heart,
                                        size: 16,
                                        color: favourite ? colors.accent : colors.textMuted,
                                      ),
                                    ),
                                  ),
                                  if (onRemove case final remove?)
                                    DsTooltip(
                                      excludeFromSemantics: true,
                                      message: t.music.removeSong,
                                      child: DsButton.icon(
                                        variant: DsButtonVariant.ghost,
                                        size: DsSize.sm,
                                        semanticLabel: t.music.removeSong,
                                        onPressed: remove,
                                        icon: const DsIcon(DsIcons.x, size: 16),
                                      ),
                                    ),
                                  _menu(context, ref, t, disliked),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            );
            // The song on air keeps the row's own colours: its mark is the
            // dancing tally and the accent title, not a wash over the whole
            // row the hover cannot speak through.
            return Container(
              constraints: const BoxConstraints(minHeight: _kSongRowHeight),
              padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12),
              decoration: DsBoxDecoration(
                color: hovered || focused ? colors.hover : null,
                borderRadius: BorderRadius.circular(theme.radii.card),
              ),
              child: rowColumns(),
            );
          },
        );
      },
    );
  }

  /// The row's own ⋮ menu: the list moves, the queue and playlist verbs, the
  /// dislike switch, the details and the copy.
  Widget _menu(BuildContext context, WidgetRef ref, Translations t, bool disliked) {
    return DsMenuAnchor(
      semanticLabel: t.music.moreActions,
      items: [
        if (onMoveUp case final moveUp?)
          DsMenuItem(leading: const DsIcon(DsIcons.arrowUp), label: Text(t.music.moveUp), onPressed: moveUp),
        if (onMoveDown case final moveDown?)
          DsMenuItem(leading: const DsIcon(DsIcons.arrowDown), label: Text(t.music.moveDown), onPressed: moveDown),
        if (onPlayNext case final playNext?)
          DsMenuItem(leading: const DsIcon(DsIcons.listPlus), label: Text(t.music.playNext), onPressed: playNext),
        if (onAddToPlaylist case final addToPlaylist?)
          DsMenuItem(
            leading: const DsIcon(DsIcons.listMusic),
            label: Text(t.music.addToPlaylist),
            onPressed: addToPlaylist,
          ),
        if (onDownload case final download?)
          DsMenuItem(leading: const DsIcon(DsIcons.download), label: Text(t.music.download), onPressed: download),
        if (onToggleSource case final toggleSource?)
          DsMenuItem(
            leading: const DsIcon(DsIcons.arrowRightLeft),
            label: Text(t.music.toggleSource),
            onPressed: toggleSource,
          ),
        if (onEditTags case final editTags?)
          DsMenuItem(leading: const DsIcon(DsIcons.edit), label: Text(t.music.editTags), onPressed: editTags),
        DsMenuItem(
          leading: const DsIcon(DsIcons.ban),
          label: Text(disliked ? t.music.undislike : t.music.dislike),
          onPressed: () => unawaited(_toggleDislike(context, ref)),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.info),
          label: Text(t.music.songDetails),
          onPressed: () => _showDetails(context, ref),
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.copy),
          label: Text(t.music.copySongName),
          onPressed: () => unawaited(_copyName(context)),
        ),
      ],
      builder: (context, controller, _) => DsTooltip(
        excludeFromSemantics: true,
        message: t.music.moreActions,
        child: DsButton.icon(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          semanticLabel: t.music.moreActions,
          onPressed: controller.toggle,
          icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
        ),
      ),
    );
  }
}

/// The song table's column widths: the leading number and the trailing slot
/// that holds the length at rest and the verbs on hover, shared by
/// [MusicSongRow] and [MusicSongTableHeader] so the header's words sit over
/// their columns at rest as well as on hover.
/// The song rows' art side: a sleeve at list size — large enough to read the
/// record by, small enough to leave the title its line.
const double kMusicSongArtSide = 44;

/// The table's leading index column: the rows and the discover shelves'
/// ranked previews read the same numeral width, one column in the module.
const double kMusicSongIndexWidth = 32;

const double _kSongIndexWidth = kMusicSongIndexWidth;
const double _kSongActionsWidth = 108;

/// The hover actions' width when the row also carries the list's drag grip:
/// four 32 px controls and their gaps.
const double _kSongHandleActionsWidth = 140;

/// The pointer density's own tap floor, the desktop theme's measure.
const double _kPointerTapTarget = 24;

/// The trailing slot's measure for the platform the window is on: the
/// constants carry the compact pointer sizes, where a ghost button is the
/// 32 px it draws. On a touch platform the 44 px tap band takes real space
/// around the same 32 px drawing, so the slot asks for the band's footprint
/// instead — the verbs fit the slot, and neither the row nor the header's
/// duration word gets squeezed or pushed off its column.
double _songActionsSlotWidth(BuildContext context, {required bool withHandle}) {
  final tap = DsTheme.sizesOf(context).minTapTarget;
  if (tap <= _kPointerTapTarget) return withHandle ? _kSongHandleActionsWidth : _kSongActionsWidth;
  final buttons = withHandle ? 4 : 3;
  return buttons * tap + (buttons - 1) * DsSpace.s4;
}

/// A song row's height: its art plus a breath above and below.
const double _kSongRowHeight = kMusicSongArtSide + DsSpace.s16;

/// The words over one song table: # · 标题 · (专辑 ·) 时长, the same column
/// widths the rows use — the duration's word rides the same trailing slot the
/// rows keep for their verbs — so a long list reads as the reference's table.
final class MusicSongTableHeader extends StatelessWidget {
  /// The header row.
  const MusicSongTableHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final style = theme.typography.caption.copyWith(color: colors.textSubtle);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 620;
        return Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 32),
            child: Row(
              spacing: DsSpace.s12,
              children: [
                SizedBox(
                  width: _kSongIndexWidth,
                  child: Text('#', textAlign: TextAlign.center, style: style),
                ),
                const SizedBox(width: kMusicSongArtSide),
                Expanded(flex: 5, child: Text(t.music.songTableTitle, style: style)),
                if (wide) Expanded(flex: 3, child: Text(t.music.songTableAlbum, style: style)),
                SizedBox(
                  width: _songActionsSlotWidth(context, withHandle: false),
                  child: Text(t.music.songTableDuration, textAlign: TextAlign.end, style: style),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The mode button's words and glyph — the reference's four modes.
String musicPlayModeLabel(Translations t, audio.PlayMode mode) => switch (mode) {
  audio.PlayMode.list => t.music.modeList,
  audio.PlayMode.listLoop => t.music.modeListLoop,
  audio.PlayMode.singleLoop => t.music.modeSingleLoop,
  audio.PlayMode.random => t.music.modeRandom,
};

DsIconData musicPlayModeIcon(audio.PlayMode mode) => switch (mode) {
  audio.PlayMode.list => DsIcons.arrowRightToLine,
  audio.PlayMode.listLoop => DsIcons.repeat,
  audio.PlayMode.singleLoop => DsIcons.repeat1,
  audio.PlayMode.random => DsIcons.shuffle,
};

/// A path's last segment, for a device file or a download's output.
String musicFileNameOf(String path) {
  // The class matches both separators: on Windows the local paths and the
  // download outputs carry `\`, and a `/`-only class leaves the whole path
  // standing in for the file's name.
  final separator = path.lastIndexOf(RegExp(r'[\\/]'));
  return separator < 0 ? path : path.substring(separator + 1);
}

/// A clock in `mm:ss`, or `h:mm:ss` past an hour — the player's two labels.
String musicDurationText(Duration duration) {
  final total = duration.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  String two(int value) => value.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:${two(minutes)}:${two(seconds)}' : '${two(minutes)}:${two(seconds)}';
}

/// The lyric delay as the player speaks it: tenths of a second for the
/// slider's 100 ms lattice, raw milliseconds below — the menu's ±10 ms nudge
/// writes values a tenth-second label would read as `+0.0s`, i.e. zero.
String musicLyricOffsetLabel(Translations t, int ms) {
  if (ms == 0) return t.music.lyricOffsetReset;
  if (ms.abs() < 100) return '${ms > 0 ? '+' : ''}${ms}ms';
  final seconds = (ms / 1000).toStringAsFixed(1);
  return ms > 0 ? '+${seconds}s' : '${seconds}s';
}
