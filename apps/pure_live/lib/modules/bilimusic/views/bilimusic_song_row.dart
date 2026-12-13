import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/shared.dart' show MusicRowPill, MusicRowPillTone, cachedImage;

const double _kBiliIndexWidth = 28;
const double _kBiliCoverWidth = 64;
const double _kBiliCoverHeight = 40;
const double _kBiliDurationWidth = 56;

/// The queue row's own height: the container's floor — the two-line name
/// column asks two pixels more than the cover plus its s6 gutters, and the
/// floor is what stands. The queue panel's locate jump measures the scroll
/// by it, and the row's own constraints read the same constant, so the two
/// never drift apart when one is tuned.
const double kBiliSongRowHeight = 56;

/// Formats milliseconds into `mm:ss` or `h:mm:ss`.
String biliFormatClock(int milliseconds) {
  if (milliseconds <= 0) return '--:--';
  final total = Duration(milliseconds: milliseconds);
  final hours = total.inHours;
  final minutes = total.inMinutes % 60;
  final seconds = total.inSeconds % 60;
  String two(int value) => value.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:${two(minutes)}:${two(seconds)}' : '${two(minutes)}:${two(seconds)}';
}

/// Table header aligned column-for-column with [BiliSongRow], matching the
/// desktop music table grammar while collapsing gracefully on narrow widths.
final class BiliSongTableHeader extends StatelessWidget {
  const BiliSongTableHeader({this.showIndex = true, this.trailingWidth = 72, super.key});

  final bool showIndex;
  final double trailingWidth;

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
          padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
          child: Row(
            spacing: DsSpace.s12,
            children: [
              if (showIndex)
                SizedBox(
                  width: _kBiliIndexWidth,
                  child: Text('#', textAlign: TextAlign.center, style: style),
                ),
              const SizedBox(width: _kBiliCoverWidth),
              Expanded(flex: 5, child: Text(t.bilimusic.columnTitle, style: style)),
              if (wide) Expanded(flex: 3, child: Text(t.bilimusic.columnUploader, style: style)),
              if (wide)
                SizedBox(
                  width: _kBiliDurationWidth,
                  child: Text(t.bilimusic.columnDuration, textAlign: TextAlign.end, style: style),
                ),
              SizedBox(width: trailingWidth),
            ],
          ),
        );
      },
    );
  }
}

/// Product-grade song row for BiliMusic: aligned index / playing equalizer,
/// 16:9 artwork with hover play overlay, title + part/resume pills, dedicated
/// uploader & duration columns on wide screens, and clean trailing actions.
final class BiliSongRow extends StatelessWidget {
  const BiliSongRow({
    required this.song,
    required this.playing,
    required this.onPlay,
    this.trailing = const <Widget>[],
    this.leadingIndex,
    this.resumePositionMs,
    this.offline = false,
    this.rankAccent = false,
    super.key,
  });

  final BiliSong song;
  final bool playing;
  final VoidCallback onPlay;
  final List<Widget> trailing;
  final int? leadingIndex;

  /// When the row lives in a ranked list, its leading index (1–3 only) gets a
  /// medal-style accent instead of the muted gray, echoing leaderboard grammar.
  final bool rankAccent;

  /// Optional saved resume point shown as a subtle pill on Recent Plays.
  final int? resumePositionMs;

  /// Whether a completed local download exists for this song.
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final cover = song.cover.trim().isEmpty ? null : cachedImage(song.cover, policy: ImageCachePolicies.videoCover);
    final uploader = song.up.isEmpty ? 'Bilibili' : song.up;
    final hasResume = resumePositionMs != null && resumePositionMs! > 3000;

    // No row-level label: the pressable's label channel excludes the whole
    // subtree's semantics (desen_ui pressable), and this row's trailing
    // verbs — play-next, collect, download, remove, the menu — would all go
    // mute behind it. The title Text inside names the row on its own, the
    // way the music module's row does.
    return DsPressable(
      onPressed: onPlay,
      builder: (context, states, _) {
        // A remote has no hover: the keyboard's focus lights the row the
        // same way (the music row's two states, one colour).
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 620;
            return Container(
              constraints: const BoxConstraints(minHeight: kBiliSongRowHeight),
              padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
              decoration: DsBoxDecoration(
                color: playing
                    ? colors.accentTint
                    : hovered
                    ? colors.hover
                    : null,
                borderRadius: BorderRadius.circular(theme.radii.control(theme.sizes.md)),
              ),
              // The song on air wears the accent edge — three points of the
              // accent at the row's start, the same mark the Music rows read.
              // It overlays the padding; the columns never move for it.
              child: Stack(
                children: [
                  PositionedDirectional(
                    start: 0,
                    top: 8,
                    bottom: 8,
                    width: 3,
                    child: playing
                        ? DecoratedBox(
                            decoration: BoxDecoration(color: colors.accent, borderRadius: BorderRadius.circular(1.5)),
                          )
                        : const SizedBox.shrink(),
                  ),
                  Row(
                    spacing: DsSpace.s12,
                    children: [
                      if (leadingIndex != null)
                        SizedBox(
                          width: _kBiliIndexWidth,
                          child: playing
                              ? Center(child: DsIcon(DsIcons.audioLines, size: 16, color: colors.accent))
                              : Text(
                                  '$leadingIndex',
                                  textAlign: TextAlign.center,
                                  style: theme.typography.numeric(
                                    theme.typography.caption.copyWith(
                                      // Ranked lists medal their top three so the
                                      // chart reads at a glance.
                                      color: rankAccent && leadingIndex! >= 1 && leadingIndex! <= 3
                                          ? [colors.danger.fill, colors.warning.fill, colors.accent][leadingIndex! - 1]
                                          : colors.textSubtle,
                                      fontWeight: rankAccent && leadingIndex! >= 1 && leadingIndex! <= 3
                                          ? FontWeight.w800
                                          : null,
                                    ),
                                  ),
                                ),
                        ),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(theme.radii.control(_kBiliCoverHeight)),
                        child: SizedBox(
                          width: _kBiliCoverWidth,
                          height: _kBiliCoverHeight,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (cover == null)
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: AlignmentDirectional.topStart,
                                      end: AlignmentDirectional.bottomEnd,
                                      colors: [colors.accentTint, colors.control],
                                    ),
                                  ),
                                  child: Center(child: DsIcon(DsIcons.music, size: 16, color: colors.accentText)),
                                )
                              else
                                DsImage(
                                  image: cover,
                                  aspectRatio: 16 / 9,
                                  semanticLabel: song.title,
                                  fallback: ColoredBox(color: colors.control),
                                ),
                              if (hovered || playing)
                                ColoredBox(
                                  color: OnVideoColors.dimLight,
                                  child: Center(
                                    child: DsIcon(
                                      playing ? DsIcons.audioLines : DsIcons.play,
                                      size: 16,
                                      color: OnVideoColors.foreground,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 3,
                          children: [
                            Row(
                              spacing: DsSpace.s6,
                              children: [
                                Flexible(
                                  child: Text(
                                    song.displayTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.typography.body.copyWith(
                                      color: playing ? colors.accentText : colors.text,
                                      fontWeight: playing ? FontWeight.w600 : FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (song.partCount > 1)
                                  MusicRowPill(t.bilimusic.parts(count: song.partCount), tone: MusicRowPillTone.accent),
                                if (offline) MusicRowPill(t.bilimusic.downloadedBadge, tone: MusicRowPillTone.success),
                                if (hasResume) MusicRowPill(biliFormatClock(resumePositionMs!)),
                              ],
                            ),
                            if (!wide)
                              Row(
                                spacing: DsSpace.s6,
                                children: [
                                  Flexible(
                                    child: Text(
                                      uploader,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                                    ),
                                  ),
                                  if (song.durationMs > 0)
                                    Text(
                                      biliFormatClock(song.durationMs),
                                      style: theme.typography.numeric(
                                        theme.typography.caption.copyWith(color: colors.textSubtle),
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      if (wide)
                        Expanded(
                          flex: 3,
                          child: Text(
                            uploader,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(color: colors.textMuted),
                          ),
                        ),
                      if (wide)
                        SizedBox(
                          width: _kBiliDurationWidth,
                          child: Text(
                            song.durationMs > 0 ? biliFormatClock(song.durationMs) : '',
                            textAlign: TextAlign.end,
                            style: theme.typography.numeric(
                              theme.typography.caption.copyWith(color: colors.textSubtle),
                            ),
                          ),
                        ),
                      if (trailing.isNotEmpty)
                        // The row's one unprotected tail: a Flexible only
                        // gives the tail a yield order behind the title's
                        // Expanded — the verbs themselves never fold here.
                        // The folding lives at the callers, whose narrow
                        // marks cut the list to the one overflow button.
                        Flexible(
                          child: Row(mainAxisSize: MainAxisSize.min, spacing: DsSpace.s4, children: trailing),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
