import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

/// One line of a replay's danmaku list: its position in the recording, its
/// words, and the colour the station gave it. A record, so any source's
/// comments — a controller's history, a decoded file's entries — pour in
/// without a shared model between modules.
typedef PlayerDanmakuLine = ({Duration at, String text, int color});

/// A danmaku row's own clock: minutes and seconds, hours prefixed when the
/// recording runs past one — a list column reads narrower than the bar's.
String playerDanmakuClock(Duration at) {
  String two(int value) => value.toString().padLeft(2, '0');
  final hours = at.inHours;
  final minutes = at.inMinutes % 60;
  final seconds = at.inSeconds % 60;
  return hours > 0 ? '$hours:${two(minutes)}:${two(seconds)}' : '$minutes:${two(seconds)}';
}

/// A recording's danmaku list: the comments in the recording's own order,
/// each with its position — a row's tap seeks there.
///
/// Purely presentational: the host owns the data's rebuilds (a controller
/// revision, a provider watch) and hands the lines in. The card is the
/// players' one panel language (the plate, the card's corners, the quiet
/// border), its rows read like the room's danmaku feed — newest at the
/// bottom without a scroll command.
final class PlayerDanmakuListPanel extends StatelessWidget {
  /// The panel over [lines]; a row's tap hands the line's time to [onSeek].
  const PlayerDanmakuListPanel({
    required this.lines,
    required this.onSeek,
    required this.title,
    required this.empty,
    this.dark = true,
    this.showHeader = true,
    super.key,
  });

  /// The comments, in the recording's own order.
  final List<PlayerDanmakuLine> lines;

  /// Runs when a line is tapped, with the line's own position.
  final ValueChanged<Duration> onSeek;

  /// The card's name, next to the line count.
  final String title;

  /// The words shown when no comment has arrived yet.
  final String empty;

  /// Whether the panel wears the player's own dark plate — the drawer's seat
  /// over the picture. False reads the app theme's inks on the page's own
  /// ground, flat and without the plate: the windowed rail's seat, where a
  /// dark plate would stand as a black card on a light page. A line's own
  /// colour still flies where it reads; a near-white one falls back to the
  /// theme's ink there, so it never drowns on the light ground.
  final bool dark;

  /// Whether the dark plate names itself with [title] and the count. A
  /// host that draws its own head row over the list turns it off, so the
  /// name is never written twice.
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final caption = theme.typography.caption;
    final quiet = dark ? OnVideoColors.inkSubtle : colors.textMuted;
    // One row of the list: its clock, then the words in the colour the
    // station gave them — on the theme's ground a near-white one falls back
    // to the theme's ink, so it never drowns on the light page.
    Widget row(PlayerDanmakuLine line) {
      final time = playerDanmakuClock(line.at);
      return DsPressable(
        semanticLabel: '${t.player.danmakuSeekTo(time: time)} · ${line.text}',
        onPressed: () => onSeek(line.at),
        builder: (context, states, _) {
          final active = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return Container(
            color: active ? (dark ? OnVideoColors.inkHover : colors.hover) : null,
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s5),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                SizedBox(
                  width: 52,
                  child: Text(time, style: caption.copyWith(fontSize: 11, color: quiet)),
                ),
                Expanded(
                  child: Text(
                    line.text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: caption.copyWith(
                      color: dark || Color(line.color).computeLuminance() <= 0.6 ? Color(line.color) : colors.text,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: DsSpace.s6),
      // The themed seat wears no plate: it reads flat on the page's own
      // ground, where a dark card would stand as a black block on a light
      // page.
      decoration: dark
          ? BoxDecoration(
              color: OnVideoColors.menuPlate,
              borderRadius: BorderRadius.circular(theme.radii.card),
              border: Border.all(color: OnVideoColors.inkHover),
            )
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The drawer's plate names itself — no tab stands above it there.
          // The themed seat sits under a tab that already carries the name,
          // so its word stays out.
          if (dark && showHeader)
            Padding(
              padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s6),
              child: Text(
                '$title · ${lines.length}',
                style: caption.copyWith(color: quiet, fontWeight: FontWeight.w600),
              ),
            ),
          if (lines.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s12),
              child: Text(empty, style: caption.copyWith(color: quiet)),
            )
          else if (dark)
            // The room feed's own stack: newest at the bottom, so the
            // comment just delivered stays in view without a command.
            Flexible(
              child: ListView.builder(
                reverse: true,
                padding: EdgeInsets.zero,
                itemCount: lines.length,
                itemBuilder: (context, index) => row(lines[lines.length - 1 - index]),
              ),
            )
          else
            // The station's own sheet: the recording in its own order from
            // the top, the way the web's list reads.
            Flexible(
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: lines.length,
                itemBuilder: (context, index) => row(lines[index]),
              ),
            ),
        ],
      ),
    );
  }
}
