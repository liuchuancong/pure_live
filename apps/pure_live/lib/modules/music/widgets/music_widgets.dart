import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/local/music_local.dart' show musicLocalCoverProvider;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show MusicQuality, musicPlaybackSettingsProvider, musicQualityByScriptName;
import 'package:pure_live/modules/music/widgets/music_track_menu.dart';
import 'package:pure_live/shared/shared.dart' show MusicRowPill, MusicRowPillTone, PlOnAirEqualizer, cachedImage;

/// The content tabs the module's pages wear: 44 tall, starting flush with
/// the strip that holds them, and no hairline under the row.
const DsTabsStyle kMusicFeedTabsStyle = DsTabsStyle(
  height: 44,
  padding: EdgeInsets.zero,
  dividerColor: Color(0x00000000),
);

/// The song's own tier marker beside a title: only lossless steps are marked.
String? musicQualityBadgeOf(Translations t, audio.MusicTrack track) {
  final offered = track.qualities;
  if (offered.isEmpty) return null;
  final ids = {for (final quality in offered) quality.id};
  if (ids.contains(MusicQuality.hiRes.scriptName)) return t.music.badgeHiRes;
  if (ids.contains(MusicQuality.lossless.scriptName)) return t.music.qualityLossless;
  return null;
}

/// The song's listed renditions in the module's own words, best last.
String musicQualitiesText(Translations t, audio.MusicTrack track) =>
    [for (final quality in track.qualities) ?musicQualityByScriptName(quality.id)?.label(t)].join(' · ');

/// Who sang it and which record it came off, joined by ` · `; drops an album
/// that merely repeats the title. Null when neither piece exists.
String? musicTrackCredits(audio.MusicTrack track) {
  final parts = [
    if (track.artist.isNotEmpty) track.artist,
    if (track.album.isNotEmpty && track.album != track.title) track.album,
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// A song's album art in a fixed square slot; with [reserveSpace] a song
/// without art keeps an empty slot of the exact same side so columns align.
final class MusicArtwork extends ConsumerWidget {
  const MusicArtwork({required this.track, this.size = DsSize.sm, this.side, this.reserveSpace = false, super.key});

  final audio.MusicTrack track;
  final DsSize size;
  final double? side;
  final bool reserveSpace;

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
    final empty = DecoratedBox(
      decoration: BoxDecoration(
        color: colorsSurfaceOrControl(context),
        borderRadius: BorderRadius.circular(theme.radii.control(extent)),
      ),
      child: image == null && reserveSpace
          ? Center(child: DsIcon(DsIcons.music, size: (extent * 0.45).clamp(12, 22), color: DsTheme.colorsOf(context).textSubtle))
          : const SizedBox.shrink(),
    );
    if (image == null) return reserveSpace ? SizedBox.square(dimension: extent, child: empty) : const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(theme.radii.control(extent)),
      child: DsImage(image: image, width: extent, height: extent, semanticLabel: track.title, fallback: empty),
    );
  }

  static Color colorsSurfaceOrControl(BuildContext context) => DsTheme.colorsOf(context).control;
}

/// The single source of truth for a song row's and its table header's column
/// slots, computed from the row's own laid-out width `rowW`.
final class SongRowLayoutSpec {
  const SongRowLayoutSpec({
    required this.hPad,
    required this.gap,
    required this.handleSlotW,
    required this.idxSlotW,
    required this.artSlotW,
    required this.albumSlotW,
    required this.durSlotW,
    required this.tailSlotW,
    required this.showHandle,
    required this.showAlbum,
    required this.showDuration,
    required this.showHeaderDurationText,
    required this.showInlineHeart,
    required this.buttonSlot,
  });

  final double hPad;
  final double gap;
  final double handleSlotW;
  final double idxSlotW;
  final double artSlotW;
  final double albumSlotW;
  final double durSlotW;
  final double tailSlotW;
  final bool showHandle;
  final bool showAlbum;
  final bool showDuration;
  final bool showHeaderDurationText;
  final bool showInlineHeart;
  final double buttonSlot;

  double get minFixedWidth {
    var sum = handleSlotW + idxSlotW + artSlotW + durSlotW + tailSlotW;
    if (showAlbum) sum += albumSlotW;
    var gaps = 2;
    if (showHandle) gaps++;
    if (showAlbum) gaps++;
    if (showDuration) gaps++;
    return sum + gaps * gap + hPad * 2;
  }
}

/// One `MusicSongRow` column plan per measured width `rowW`:
/// `<460` → `⋮` only, no duration; `460–679` → heart + `⋮` + 52px duration;
/// `>=680` adds a fixed album column. Only the title slot is `Expanded`.
SongRowLayoutSpec musicSongRowLayout(
  BuildContext context,
  double rowW, {
  bool withHandle = false,
  bool hasAlbum = true,
  bool favouriteInline = true,
}) {
  final sizes = DsTheme.sizesOf(context);
  final btnSlot = sizes.minTapTarget > 32 ? sizes.minTapTarget : 32.0;
  final showDuration = rowW >= 460;
  final showAlbum = rowW >= 680 && hasAlbum;
  final showInlineHeart = rowW >= 460 && favouriteInline;
  final tailW = rowW < 460 ? btnSlot : (showInlineHeart ? btnSlot * 2 : btnSlot);
  final albumW = showAlbum ? (rowW * 0.2).clamp(120.0, 180.0) : 0.0;
  return SongRowLayoutSpec(
    hPad: rowW < 460 ? 8 : 12,
    gap: rowW < 460 ? 6 : 10,
    handleSlotW: withHandle ? btnSlot : 0,
    idxSlotW: 30,
    artSlotW: kMusicSongArtSide,
    albumSlotW: albumW,
    durSlotW: 52,
    tailSlotW: tailW,
    showHandle: withHandle,
    showAlbum: showAlbum,
    showDuration: showDuration,
    showHeaderDurationText: showDuration && rowW >= 520,
    showInlineHeart: showInlineHeart,
    buttonSlot: btnSlot,
  );
}

/// One song in a list, on the unified `rowW` three-tier layout. Right-click,
/// long-press, `⋮` and TV `⋮` all open the one capability-gated menu.
final class MusicSongRow extends ConsumerWidget {
  const MusicSongRow({
    required this.track,
    required this.playing,
    required this.favourite,
    required this.onPlay,
    required this.onFavourite,
    this.number,
    this.ranked = false,
    this.onRemove,
    this.removeLabel,
    this.onPlayNext,
    this.hidePlayNext = false,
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
    this.showFavouriteInline = true,
    this.allowDownload = true,
    this.hasAlbum = true,
    super.key,
  });

  final audio.MusicTrack track;
  final bool playing;
  final bool favourite;
  final VoidCallback onPlay;
  final VoidCallback onFavourite;
  final int? number;
  final bool ranked;
  final VoidCallback? onRemove;
  final String? removeLabel;
  final VoidCallback? onPlayNext;
  final bool hidePlayNext;
  final VoidCallback? onAddToPlaylist;
  final VoidCallback? onDownload;
  final VoidCallback? onToggleSource;
  final VoidCallback? onEditTags;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final String? subtitle;
  final String? unavailableReason;
  final bool selecting;
  final bool selected;
  final VoidCallback? onSelected;
  final Widget? trailingHandle;

  /// Whether the heart is drawn inline at `rowW >= 460`; the `⋮` menu drops
  /// its own favourite entry whenever the heart is inline. Lists that only
  /// remove via menu (我喜欢) pass false and omit [onRemove].
  final bool showFavouriteInline;
  final bool allowDownload;

  /// Whether this list's rows draw the fixed album column at `rowW >= 680`;
  /// pass the same value to `MusicSongTableHeader` / `MusicTableBand`.
  final bool hasAlbum;

  static const double _kMinRowHeight = 56;

  TextStyle _indexStyle(DsColors colors, DsThemeData theme) {
    return switch (ranked ? number : null) {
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
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final showSource = ref.watch(musicPlaybackSettingsProvider.select((s) => s.showSource));
    final sourceLabel = showSource ? musicTrackSourceLabel(ref, t, track.sourceId) : '';
    final sounding = ref.watch(musicPlayerProvider.select((state) => state.playing));
    final scaler = MediaQuery.textScalerOf(context);
    final minRowH = scaler.scale(_kMinRowHeight);
    final duration = _rowDurationText(track.duration);

    return LayoutBuilder(
      builder: (context, constraints) {
        final rowW = constraints.maxWidth;
        final spec = musicSongRowLayout(
          context,
          rowW,
          withHandle: trailingHandle != null,
          hasAlbum: hasAlbum,
          favouriteInline: showFavouriteInline,
        );
        final inlineIds = <String>{if (spec.showInlineHeart && !selecting) 'favourite'};
        final menuWidgets = buildMusicTrackMenuWidgets(
          context,
          ref,
          track: track,
          favourite: favourite,
          onFavourite: onFavourite,
          onPlayNext: onPlayNext,
          hidePlayNext: hidePlayNext,
          onAddToPlaylist: onAddToPlaylist,
          onDownload: onDownload,
          hideDownload: !allowDownload || track.isLocal,
          onToggleSource: onToggleSource,
          onEditTags: onEditTags,
          onRemove: onRemove,
          removeLabel: removeLabel,
          onMoveUp: onMoveUp,
          onMoveDown: onMoveDown,
          inlineIds: inlineIds,
          bottomClearance: musicPanelBottomClearance(context, ref),
        );

        final subText = subtitle ??
            [
              if (track.artist.isNotEmpty) track.artist,
              if (sourceLabel.isNotEmpty) sourceLabel,
              if (track.artist.isEmpty && sourceLabel.isEmpty && track.album.isNotEmpty) track.album,
            ].join(' · ');
        // One small badge maximum on the subtitle line, by explicit priority.
        final reason = unavailableReason;
        final qualityBadge = musicQualityBadgeOf(t, track);
        final Widget? badge = reason != null
            ? MusicRowPill(reason, tone: MusicRowPillTone.warning)
            : (qualityBadge != null ? MusicRowPill(qualityBadge, tone: MusicRowPillTone.warning) : null);

        final heartButton = DsButton.icon(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          semanticLabel: favourite ? t.music.unfavourite : t.music.favourite,
          onPressed: onFavourite,
          icon: DsIcon(DsIcons.heart, size: 16, color: favourite ? colors.accent : colors.textMuted),
        );

        final moreAnchor = DsMenuAnchor(
          semanticLabel: t.music.moreActions,
          align: DsAlign.end,
          items: menuWidgets,
          builder: (context, controller, _) => DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: t.music.moreActions,
            onPressed: controller.toggle,
            icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
          ),
        );

        final tail = SizedBox(
          width: spec.tailSlotW,
          child: selecting
              ? Center(
                  child: DsCheckbox(value: selected, semanticLabel: track.displayName, onChanged: (_) => onSelected?.call()),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (spec.showInlineHeart) SizedBox(width: spec.buttonSlot, child: Center(child: heartButton)),
                    SizedBox(width: spec.buttonSlot, child: Center(child: moreAnchor)),
                  ],
                ),
        );

        final cells = <Widget>[
          if (spec.showHandle)
            SizedBox(
              width: spec.handleSlotW,
              child: Center(child: trailingHandle ?? const SizedBox.shrink()),
            ),
          SizedBox(
            width: spec.idxSlotW,
            child: Center(
              child: playing
                  ? PlOnAirEqualizer(paused: !sounding)
                  : Text(
                      number == null ? '' : '$number',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: _indexStyle(colors, theme),
                    ),
            ),
          ),
          SizedBox(
            width: spec.artSlotW,
            child: Center(child: MusicArtwork(track: track, side: kMusicSongArtSide, reserveSpace: true)),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.copyWith(
                    color: unavailableReason != null
                        ? colors.textSubtle
                        : playing
                        ? colors.accentText
                        : colors.text,
                    fontWeight: playing ? FontWeight.w600 : null,
                  ),
                ),
                if (subText.isNotEmpty || badge != null)
                  Row(
                    children: [
                      if (subText.isNotEmpty)
                        Flexible(
                          child: Text(
                            subText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.small.copyWith(color: colors.textMuted),
                          ),
                        ),
                      if (badge != null) ...[
                        if (subText.isNotEmpty) const SizedBox(width: DsSpace.s4),
                        badge,
                      ],
                    ],
                  ),
              ],
            ),
          ),
          if (spec.showAlbum)
            SizedBox(
              width: spec.albumSlotW,
              child: Text(
                track.album.isEmpty ? t.music.songAlbumUnknown : track.album,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(
                  color: track.album.isEmpty ? colors.textSubtle : colors.textMuted,
                ),
              ),
            ),
          if (spec.showDuration)
            SizedBox(
              width: spec.durSlotW,
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    duration,
                    maxLines: 1,
                    textAlign: TextAlign.end,
                    style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
                  ),
                ),
              ),
            ),
          tail,
        ];

        return DsContextMenuRegion(
          semanticLabel: t.music.moreActions,
          items: menuWidgets,
          child: DsPressable(
            onPressed: selecting ? onSelected : onPlay,
            builder: (context, states, _) {
              final hovered = states.contains(WidgetState.hovered);
              final focused = states.contains(WidgetState.focused);
              return Container(
                constraints: BoxConstraints(minHeight: minRowH),
                padding: EdgeInsets.symmetric(horizontal: spec.hPad, vertical: DsSpace.s6),
                decoration: BoxDecoration(
                  color: playing
                      ? colors.accentTint
                      : hovered || focused
                      ? colors.hover
                      : const Color(0x00000000),
                  borderRadius: BorderRadius.circular(theme.radii.card),
                ),
                foregroundDecoration: playing
                    ? BoxDecoration(
                        border: BorderDirectional(start: BorderSide(color: colors.accent, width: 3)),
                        borderRadius: BorderRadius.circular(theme.radii.card),
                      )
                    : null,
                child: Row(spacing: spec.gap, children: cells),
              );
            },
          ),
        );
      },
    );
  }

  static String _rowDurationText(Duration? duration) {
    if (duration == null || duration.inMilliseconds <= 0) return '';
    return musicDurationText(duration);
  }
}

/// The song table's column titles, built from the exact same
/// [musicSongRowLayout] slot plan as [MusicSongRow]. The 时长 label is drawn
/// only when duration columns are actually shown — never over buttons.
final class MusicSongTableHeader extends StatelessWidget {
  const MusicSongTableHeader({this.withHandle = false, this.hasAlbum = true, this.showFavouriteInline = true, super.key});

  final bool withHandle;
  final bool hasAlbum;
  final bool showFavouriteInline;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final style = theme.typography.caption.copyWith(color: colors.textSubtle);
    return LayoutBuilder(
      builder: (context, constraints) {
        final spec = musicSongRowLayout(
          context,
          constraints.maxWidth,
          withHandle: withHandle,
          hasAlbum: hasAlbum,
          favouriteInline: showFavouriteInline,
        );
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: spec.hPad),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 30),
            child: Row(
              spacing: spec.gap,
              children: [
                if (spec.showHandle) SizedBox(width: spec.handleSlotW),
                SizedBox(width: spec.idxSlotW, child: Text('#', textAlign: TextAlign.center, maxLines: 1, style: style)),
                SizedBox(width: spec.artSlotW),
                Expanded(child: Text(t.music.songTableTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)),
                if (spec.showAlbum)
                  SizedBox(
                    width: spec.albumSlotW,
                    child: Text(t.music.songTableAlbum, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
                  ),
                if (spec.showDuration)
                  SizedBox(
                    width: spec.durSlotW,
                    child: spec.showHeaderDurationText
                        ? Text(t.music.songTableDuration, textAlign: TextAlign.end, maxLines: 1, style: style)
                        : null,
                  ),
                SizedBox(width: spec.tailSlotW),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The song rows' art side: a 40 px sleeve, reserved even when a row has no art.
const double kMusicSongArtSide = 40;

/// The table's leading index column width.
const double kMusicSongIndexWidth = 30;

/// The mode button's words and glyph.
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
  final separator = path.lastIndexOf(RegExp(r'[\\/]'));
  return separator < 0 ? path : path.substring(separator + 1);
}

/// A clock in `mm:ss`, or `h:mm:ss` past an hour.
String musicDurationText(Duration duration) {
  final total = duration.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  String two(int value) => value.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:${two(minutes)}:${two(seconds)}' : '${two(minutes)}:${two(seconds)}';
}

/// The lyric delay as the player speaks it.
String musicLyricOffsetLabel(Translations t, int ms) {
  if (ms == 0) return t.music.lyricOffsetReset;
  if (ms.abs() < 100) return '${ms > 0 ? '+' : ''}${ms}ms';
  final seconds = (ms / 1000).toStringAsFixed(1);
  return ms > 0 ? '+${seconds}s' : '${seconds}s';
}
