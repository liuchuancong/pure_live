import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/shared/shared.dart';

// The gesture chip and the seek line live in the shared player kit under the
// players' own names; the module's callers still reach them by the names
// they were written against.

/// What a gesture on the picture is doing, named by the chip it answers with.
typedef VodGestureKind = PlayerGestureKind;

/// The picture's answer to a gesture, in words.
typedef VodGestureTip = PlayerGestureTip;

/// The archive's seek line: played, buffered, marked, and where the pointer would go.
typedef VodSeekBar = PlayerSeekBar;

/// The archive's subtitle line, under the flying danmaku and above the bar.
///
/// One line rather than a scrolling block: the words the station sends are
/// timed to the picture, and a second line would cover what the viewer is
/// watching for. The shadow is the danmaku's own trick — the picture behind
/// the ink is nobody's choice.
final class VodSubtitleLayer extends StatelessWidget {
  /// Shows [text]; null or empty draws nothing.
  const VodSubtitleLayer({required this.text, this.bottomInset = 0, super.key});

  /// The words.
  final String? text;

  /// How far the line stands off the picture's bottom edge — the bar's height,
  /// so the two never sit on each other.
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final words = text;
    if (words == null || words.isEmpty) return const SizedBox.shrink();
    final theme = DsTheme.of(context);
    return IgnorePointer(
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(DsSpace.s24, 0, DsSpace.s24, DsSpace.s12 + bottomInset),
        child: Align(
          alignment: AlignmentDirectional.bottomCenter,
          child: Text(
            words,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.body.copyWith(
              color: OnVideoColors.foreground,
              fontWeight: FontWeight.w600,
              shadows: const [Shadow(color: OnVideoColors.scrim, blurRadius: 6, offset: Offset(0, 1))],
            ),
          ),
        ),
      ),
    );
  }
}

/// One line the picture offers an action on: the shared
/// [PlayerPictureNotice] under its vod-module name — the notice every
/// replay page hangs over the picture reads as one thing.
typedef VodPictureNotice = PlayerPictureNotice;

/// A replay picture's box: a fixed 16:9 card inline, the container's own
/// shape where the picture fills its box (the fullscreen shapes, the stage
/// that takes its column's whole height).
///
/// [foot] is the dock's room under the picture where the dock sits in the
/// flow — the room's own windowed reading: the picture keeps its 16:9 and
/// the dock adds its row under it, never over it. Zero where the dock floats
/// over the picture.
///
/// The compact window is already shaped to the video, and a phone turned
/// landscape has no room for bars around a card; a fixed 16:9 box there would
/// letterbox the picture a second time inside it.
final class VodStageBox extends StatelessWidget {
  const VodStageBox({required this.immersive, required this.foot, required this.child, super.key});

  /// Whether the surface takes the container's shape (the immersive modes).
  final bool immersive;

  /// The dock's room under the picture where the dock sits in the flow.
  final double foot;

  /// The picture and its controls.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (immersive) return child;
    if (foot <= 0) return AspectRatio(aspectRatio: 16 / 9, child: child);
    // The 16:9 card plus the dock's row — a ratio and a fixed measure, which
    // no single AspectRatio says; a stage shorter than the sum gives what it
    // has, the picture letterboxing inside as any too-short stage does.
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final ideal = (width.isFinite ? width * 9 / 16 : 0.0) + foot;
        final height = constraints.hasBoundedHeight ? math.min(ideal, constraints.maxHeight) : ideal;
        // Tight both ways, where the width is known: a stage that hands the
        // card a loose width still gets the card at its full width.
        final box = width.isFinite
            ? BoxConstraints.tightFor(width: width, height: height)
            : BoxConstraints.tightFor(height: height);
        return ConstrainedBox(constraints: box, child: child);
      },
    );
  }
}
