import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;

import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

/// How heavily a stage scene dims what is behind it — the room picture's
/// four levels, shared so a replay page's states read like the room's do.
enum PlayerStageDim {
  /// What is behind stays visible.
  none,

  /// A veil the text reads over.
  light,

  /// The picture gives way to the message.
  heavy,

  /// A cover art stands in for the picture (the poster an opening state
  /// shows while the stream is not there yet).
  cover,
}

/// One verb a scene offers the viewer: the word and what taking it does.
/// A scene knows nothing of providers or controllers — the page maps its
/// own recovery onto these pairs.
final class PlayerStageAction {
  /// The action named [label].
  const PlayerStageAction({required this.label, this.onPressed});

  /// The verb's word.
  final String label;

  /// Takes the verb; null draws the button out of reach.
  final VoidCallback? onPressed;
}

/// The stage's state card: the mark or the spinner, the state's name, its
/// reason and the verbs about it, over the dim the page asked for — the one
/// scene language the room's overlay already speaks, carried here so a
/// replay page's opening, buffering, failure and end read as the room's do.
///
/// A scene that offers no verb must not eat the pointer: the pause's own
/// word is not a control, and the picture's taps and drags have to reach
/// the gesture layer under it. A scene that carries buttons keeps its veil
/// and its hit.
final class PlayerStageScene extends StatelessWidget {
  /// The scene naming [title].
  const PlayerStageScene({
    required this.title,
    this.reason,
    this.actions = const <PlayerStageAction>[],
    this.busy = false,
    this.mark,
    this.dim = PlayerStageDim.none,
    this.coverArt = '',
    this.autofocusFirstAction = false,
    super.key,
  });

  /// The state's name, e.g. "缓冲中".
  final String title;

  /// The one line under the name — a slow connection, a failure's cause.
  final String? reason;

  /// The verbs, in reading order.
  final List<PlayerStageAction> actions;

  /// While true the card spins instead of drawing [mark].
  final bool busy;

  /// The state's glyph inside the 64px disk; shown when not [busy].
  final DsIconData? mark;

  /// How heavily to dim what is behind.
  final PlayerStageDim dim;

  /// The poster's address for a [PlayerStageDim.cover] scene; empty (or any
  /// other dim) leaves the stage its own black.
  final String coverArt;

  /// Takes the focus with the first verb (a TV page's first stop while the
  /// stream is not playable).
  final bool autofocusFirstAction;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return TweenAnimationBuilder<double>(
      // A state that arrives fades in; one that leaves is simply gone —
      // the picture under it resumes, and a leaving fade would hold the
      // veil over live frames.
      tween: Tween(begin: 0, end: 1),
      duration: theme.motion.toneDuration,
      curve: theme.motion.toneCurve,
      builder: (context, opacity, child) => Opacity(opacity: opacity, child: child),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (dim == PlayerStageDim.cover) PlayerStageBackdrop(art: coverArt),
          // A card that offers no verb must not eat the pointer; one that
          // does keeps its veil under the buttons.
          IgnorePointer(
            ignoring: actions.isEmpty,
            child: ColoredBox(color: _veilOf(dim, withCover: coverArt.isNotEmpty)),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s12,
              children: [
                if (busy)
                  const DsSpinner(style: DsSpinnerStyle(size: 20, color: OnVideoColors.inkSubtle))
                else if (mark case final mark?)
                  Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: DsBoxDecoration(
                      color: OnVideoColors.inkSubtle.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: DsIcon(mark, size: 28, color: OnVideoColors.inkMuted),
                  ),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.typography.title.copyWith(color: OnVideoColors.foreground),
                ),
                if (reason case final reason?)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Text(
                      reason,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted),
                    ),
                  ),
                if (actions.isNotEmpty)
                  Wrap(
                    spacing: DsSpace.s8,
                    runSpacing: DsSpace.s8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final (index, action) in actions.indexed)
                        DsButton(
                          onPressed: action.onPressed,
                          autofocus: autofocusFirstAction && index == 0,
                          child: Text(action.label),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The veil over a scene's backdrop: `cover` means the cover art is actually
/// drawn, so the veil is lighter there — the image would otherwise be there
/// only to be hidden. Without art a cover scene falls back to the heavy
/// stand-in dark, as the room's does.
Color _veilOf(PlayerStageDim dim, {required bool withCover}) => switch (dim) {
  PlayerStageDim.none => OnVideoColors.clear,
  PlayerStageDim.light => OnVideoColors.dimLight,
  PlayerStageDim.heavy => OnVideoColors.scrim,
  PlayerStageDim.cover => withCover ? OnVideoColors.paneGlass : OnVideoColors.coverDimHeavy,
};

/// The art behind a scene whose picture is not there: a poster decoded a
/// couple of dozen pixels wide and drawn across the stage, which blurs it
/// once, at decode time — a blur filter under the scene would re-run on
/// every frame the picture paints. It is blown up a little past the stage
/// so the soft image never shows an edge, under the veil the scene's dim
/// draws on top.
final class PlayerStageBackdrop extends StatelessWidget {
  /// The backdrop showing [art]; empty draws nothing.
  const PlayerStageBackdrop({required this.art, super.key});

  /// The image's address; empty leaves the stage its own black.
  final String art;

  /// The width the art is decoded at, in physical pixels: small enough that
  /// drawn large it reads as a blur.
  static const int _decodeWidth = 24;

  @override
  Widget build(BuildContext context) {
    if (art.isEmpty) return const SizedBox.shrink();
    // Clipped to the stage: the blown-up image would otherwise paint over
    // whatever the page keeps beside the picture.
    return RepaintBoundary(
      child: ClipRect(
        child: Transform.scale(
          scale: 1.14,
          child: Image(
            image: cachedImage(art, policy: ImageCachePolicies.albumCover, width: _decodeWidth),
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (context, error, stack) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
