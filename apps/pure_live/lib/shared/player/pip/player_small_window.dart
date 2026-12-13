import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart' show PlayerBarButton, PlayerBarTier;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/player/overlay/player_overlay.dart' show PlayerGlassPill;
import 'package:pure_live/shared/player/pip/player_pip_chrome.dart' show PlayerPipChrome, PlayerPipVerb;

/// The desktop's small window (小窗播放) over a replay page's picture: the
/// drag band along its top edge and the shared chrome over the whole
/// picture, assembled once for every replay page — the pages used to repeat
/// both, and the four copies had drifted (a danmaku verb here and not
/// there, a mute that unmuted on a drag on one surface only).
///
/// The verbs ride one order on every window: the danmaku's switch where the
/// module carries one, the mute, and the level where the window is wide
/// enough to trim it (480 and over; the mute pill alone names the sound
/// under that). A drag out of a mute unmutes, the control bar's own slider
/// rule, and the level speaks in whole percents. The window's pin, its
/// close and the progress line above the bar stay the host's to describe —
/// the close ladder (pause, then the shell's leave, then the page) and the
/// line's rows are the content's business.
///
/// The picture underneath keeps every gesture it has on the page; the
/// chrome's strip, transport and sliders are the window's own.
final class PlayerSmallWindowSurface extends StatelessWidget {
  /// A small window [visible] with [title] for a name.
  const PlayerSmallWindowSurface({
    required this.visible,
    required this.playing,
    required this.title,
    required this.onRestore,
    required this.onClose,
    required this.onWake,
    required this.onDragStart,
    required this.muted,
    this.onTogglePlay,
    this.onToggleMute,
    this.volume,
    this.onVolume,
    this.onUnmute,
    this.danmakuOn,
    this.onToggleDanmaku,
    this.progress,
    this.pinned = false,
    this.onTogglePin,
    super.key,
  });

  /// Whether the chrome is showing — the host's own rule: hidden while the
  /// picture is locked, shown while the controls are up or the picture is
  /// paused, and where a failure outlives recovery, on that too.
  final bool visible;

  /// Whether the picture plays; the transport's glyph answers it.
  final bool playing;

  /// What plays: the bar names it, yielding inside the one surface.
  final String title;

  /// The way back: out of the small window and into the picture's page.
  final VoidCallback onRestore;

  /// "I am done watching": the picture stops and the window goes — the
  /// host's own ladder.
  final VoidCallback onClose;

  /// Restarts the host's idle timer after a press.
  final VoidCallback onWake;

  /// Starts the host window's own move — the band and the bar's drags hand
  /// it to the same window move the picture already starts.
  final VoidCallback onDragStart;

  /// Plays or pauses; null holds the transport disabled (an engine not yet
  /// up has nothing to answer with).
  final VoidCallback? onTogglePlay;

  /// Whether the sound heard is muted — a global mute silences the handle
  /// without flipping its own flag, so the host reads its effective state.
  final bool muted;

  /// Toggles the mute; null holds the pill disabled.
  final VoidCallback? onToggleMute;

  /// The level, 0..1; null leaves the sound to the mute pill alone.
  final double? volume;

  /// A new level, as the thumb moves; null draws no slider.
  final ValueChanged<double>? onVolume;

  /// What a drag out of a mute does: a level above silence unmutes.
  final VoidCallback? onUnmute;

  /// Whether the danmaku shows; null draws no danmaku verb — a module
  /// without the words on the picture carries no switch for them.
  final bool? danmakuOn;

  /// Toggles the danmaku; null holds the switch disabled.
  final VoidCallback? onToggleDanmaku;

  /// The line along the bottom edge above the bar — the content's own seek
  /// line and whatever rows ride over it.
  final Widget? progress;

  /// Whether the window is currently pinned above others.
  final bool pinned;

  /// Toggles the window's always-on-top z-order (desktop hosts).
  final VoidCallback? onTogglePin;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final t = context.t;
        final theme = DsTheme.of(context);
        final width = constraints.maxWidth;
        final control = PlayerBarTier.controlFootprint(context);
        // Play and pause: the bar's first control on a desktop's window, the
        // middle of the picture on a phone's.
        Widget transportButton({double? size, double? glyph}) => PlayerBarButton(
          icon: playing ? DsIcons.pause : DsIcons.play,
          label: playing ? t.player.pause : t.player.play,
          size: size,
          iconSize: glyph,
          onPressed: onTogglePlay,
        );
        final volume = this.volume;
        final onVolume = this.onVolume;
        final chrome = PlayerPipChrome(
          visible: visible,
          width: width,
          control: control,
          onRestore: onRestore,
          onClose: onClose,
          onWake: onWake,
          onDragStart: onDragStart,
          // The name's room: what the two corner pills and the window's
          // insets leave of the window.
          identity: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: (width - 2 * control - 56).clamp(0, double.infinity).toDouble()),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.labelStrong.copyWith(color: OnVideoColors.foreground),
            ),
          ),
          leading: transportButton(),
          playPause: PlayerGlassPill(
            child: Padding(
              padding: const EdgeInsets.all(DsSpace.s8),
              child: transportButton(size: theme.sizes.lg, glyph: DsSpace.s24),
            ),
          ),
          verbs: [
            if (danmakuOn case final danmakuOn?)
              PlayerPipVerb(
                child: PlayerBarButton(
                  iconAsset: danmakuOn ? 'assets/icons/danmaku-on.svg' : 'assets/icons/danmaku-off.svg',
                  label: danmakuOn ? t.common.danmakuOff : t.common.danmakuOn,
                  onPressed: onToggleDanmaku,
                ),
              ),
            PlayerPipVerb(
              child: PlayerBarButton(
                icon: muted ? DsIcons.volumeX : DsIcons.volume2,
                label: muted ? t.player.unmute : t.player.mute,
                onPressed: onToggleMute,
              ),
            ),
            // The level where the window is wide enough to trim it; the
            // mute pill alone names the sound where it is not. The live
            // bar's white: the track and the fill the room's slider wears,
            // so the sound reads as one app's control on every surface.
            if (onVolume != null && volume != null && width >= 480)
              PlayerPipVerb(
                extent: 88,
                child: SizedBox(
                  width: 88,
                  child: DsSlider(
                    value: muted ? 0 : volume.clamp(0.0, 1.0),
                    style: const DsSliderStyle(
                      height: 24,
                      trackHeight: 4,
                      trackColor: OnVideoColors.track,
                      fillColor: OnVideoColors.foreground,
                      thumbColor: OnVideoColors.foreground,
                      thumbSize: 12,
                    ),
                    onChanged: (value) {
                      onVolume(value);
                      // Same drag-out-of-a-mute unmute as the control bar's
                      // slider — the chrome speaks for the same engine,
                      // silence otherwise.
                      if (muted && value > 0) onUnmute?.call();
                    },
                    semanticFormatter: (value) => '${(value * 100).round()}%',
                    semanticLabel: t.player.volume,
                  ),
                ),
              ),
          ],
          progress: progress,
          onTogglePin: onTogglePin,
          pinned: pinned,
        );
        return Stack(
          children: [
            // The band that moves the window: the top 44 px, under the
            // chrome. A double press on it hands the page back.
            PositionedDirectional(
              start: 0,
              end: 0,
              top: 0,
              height: 44,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanStart: (_) => onDragStart(),
                onDoubleTap: () {
                  onWake();
                  onRestore();
                },
              ),
            ),
            Positioned.fill(child: chrome),
          ],
        );
      },
    );
  }
}
