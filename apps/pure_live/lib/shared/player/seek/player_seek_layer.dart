import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show KeyDownEvent, KeyEvent, KeyRepeatEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:media_core/media_core.dart' show BufferRange;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart' show PlayerBarTier;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

/// The clock a seek layer speaks: minutes and seconds under an hour, hours
/// prefixed past it.
String playerClockText(Duration time) {
  final total = time.inSeconds.clamp(0, 1 << 31);
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  String two(int value) => value.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${m < 10 ? '0' : ''}$m:${two(s)}';
}

/// The control bar's first layer: the picture's whole width given to
/// progress. A replay draws the seek line — its track, the buffer ahead of
/// it and the clocks at its ends — and a live broadcast draws the red badge
/// instead, the one word television cannot scrub, with the way back beside
/// it when the viewer has wandered behind.
final class PlayerSeekLayer extends StatelessWidget {
  /// The layer a live channel shows: the badge, and — when the picture is
  /// a replay wearing live's clothes — the door back to the broadcast,
  /// named by the caller's own word.
  const PlayerSeekLayer.live({this.onBackToLive, this.backToLiveLabel, super.key})
    : position = Duration.zero,
      duration = Duration.zero,
      buffered = const [],
      onSeek = null,
      onScrub = null,
      seekBar = null;

  /// The layer a replay shows: the clocks and the seek line, or a caller's
  /// own richer line (a scrub preview, chapters) drawn in the slot instead.
  const PlayerSeekLayer.replay({
    required this.position,
    required this.duration,
    this.buffered = const [],
    this.onSeek,
    this.onScrub,
    this.seekBar,
    super.key,
  }) : onBackToLive = null,
       backToLiveLabel = null;

  /// Where the line stands.
  final Duration position;

  /// How long the line runs.
  final Duration duration;

  /// What stands downloaded ahead of the position.
  final List<BufferRange> buffered;

  /// Fired with the second the line should jump to.
  final ValueChanged<double>? onSeek;

  /// Fired while the thumb is dragged, null when it lets go.
  final ValueChanged<double?>? onScrub;

  /// A caller's own seek line drawn between the clocks; null draws the
  /// layer's own.
  final Widget? seekBar;

  /// The door back to the live broadcast.
  final VoidCallback? onBackToLive;

  /// The door's word (`回到直播`), the caller's slang.
  final String? backToLiveLabel;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final clock = theme.typography.numeric(theme.typography.caption.copyWith(color: OnVideoColors.inkMuted));
    return Padding(
      padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s4),
      child: onSeek == null && seekBar == null ? _liveRow(theme) : _replayRow(context, clock),
    );
  }

  Widget _replayRow(BuildContext context, TextStyle clock) {
    final lead = playerClockText(position);
    final trail = playerClockText(duration);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final clockWidth = math
            .max(46, math.max(_clockWidth(context, lead, clock), _clockWidth(context, trail, clock)))
            .toDouble();
        final stacked = !width.isFinite || clockWidth * 2 + DsSpace.s8 * 3 + 48 > width;
        final seek = seekBar == null
            ? _SeekLine(
                position: position,
                duration: duration,
                buffered: buffered,
                onSeek: (seconds) => onSeek?.call(seconds),
                onScrub: onScrub,
              )
            : _SeekKeyboard(
                position: position,
                duration: duration,
                onSeek: onSeek,
                skipTraversal: true,
                callerOwnsSemantics: true,
                child: seekBar!,
              );
        if (!stacked) {
          return Row(
            spacing: DsSpace.s8,
            children: [
              SizedBox(
                width: clockWidth,
                child: Text(lead, maxLines: 1, overflow: TextOverflow.ellipsis, style: clock),
              ),
              Expanded(child: seek),
              SizedBox(
                width: clockWidth,
                child: Text(
                  trail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: clock,
                ),
              ),
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(lead, maxLines: 1, overflow: TextOverflow.ellipsis, style: clock),
                ),
                Expanded(
                  child: Text(
                    trail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: clock,
                  ),
                ),
              ],
            ),
            const SizedBox(height: DsSpace.s4),
            seek,
          ],
        );
      },
    );
  }

  double _clockWidth(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  Widget _liveRow(DsThemeData theme) {
    return Row(
      spacing: DsSpace.s8,
      children: [
        const PlayerLiveBadge(),
        if (onBackToLive != null && backToLiveLabel != null)
          DsTooltip(
            excludeFromSemantics: true,
            message: backToLiveLabel!,
            child: DsPressable(
              semanticLabel: backToLiveLabel,
              onPressed: onBackToLive,
              builder: (context, states, _) {
                final focused = states.contains(WidgetState.focused);
                final lit = states.contains(WidgetState.hovered) || focused;
                final control = PlayerBarTier.controlFootprint(context);
                final corners = theme.radii.controlCorners(null, control);
                return Container(
                  constraints: BoxConstraints(minHeight: control, minWidth: control),
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
                  decoration: BoxDecoration(borderRadius: corners, color: lit ? OnVideoColors.inkHover : null),
                  foregroundDecoration: focused
                      ? BoxDecoration(
                          border: Border.all(color: OnVideoColors.foreground, width: 2),
                          borderRadius: corners,
                        )
                      : null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s4,
                    children: [
                      const DsIcon(DsIcons.radio, size: 12, color: OnVideoColors.foreground),
                      Text(
                        backToLiveLabel!,
                        style: theme.typography.caption.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: OnVideoColors.foreground,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

/// The red word a live channel wears in the bar's first layer. The badge
/// stands still — the recording indicator is the piece that breathes.
final class PlayerLiveBadge extends StatelessWidget {
  /// Draws the badge.
  const PlayerLiveBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 22),
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(theme.radii.control(22)),
        border: Border.all(color: OnVideoColors.signal.withValues(alpha: 0.8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s4,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(color: OnVideoColors.signal, shape: BoxShape.circle),
          ),
          Text(
            context.t.iptv.live,
            style: theme.typography.caption.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: OnVideoColors.foreground,
            ),
          ),
        ],
      ),
    );
  }
}

/// The seek line itself: a hair that thickens under the pointer, the buffer
/// standing faintly ahead of the fill, and a thumb that only shows when a
/// hand is on it — the picture keeps its clean edge the rest of the time.
final class _SeekLine extends StatefulWidget {
  const _SeekLine({
    required this.position,
    required this.duration,
    required this.buffered,
    required this.onSeek,
    this.onScrub,
  });

  final Duration position;
  final Duration duration;
  final List<BufferRange> buffered;
  final ValueChanged<double> onSeek;
  final ValueChanged<double?>? onScrub;

  @override
  State<_SeekLine> createState() => _SeekLineState();
}

/// The shared keyboard and semantics shell for both the built-in seek line and
/// a caller's richer pointer line. Both receive the same [onSeek] callback, so
/// a tap, drag and arrow key cannot drift into separate implementations.
final class _SeekKeyboard extends StatefulWidget {
  const _SeekKeyboard({
    required this.position,
    required this.duration,
    required this.onSeek,
    required this.child,
    this.skipTraversal = false,
    this.callerOwnsSemantics = false,
  });

  final Duration position;
  final Duration duration;
  final ValueChanged<double>? onSeek;
  final Widget child;
  final bool skipTraversal;

  /// Whether [child] is a caller's seek bar with its own richer semantics,
  /// which this shell must not erase when it cannot act itself.
  final bool callerOwnsSemantics;

  @override
  State<_SeekKeyboard> createState() => _SeekKeyboardState();
}

class _SeekKeyboardState extends State<_SeekKeyboard> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'player-seek-line');
  bool _focused = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _commit(double seconds) {
    final onSeek = widget.onSeek;
    final total = widget.duration.inMilliseconds;
    if (onSeek == null || total <= 0) return;
    onSeek(seconds.clamp(0, total / 1000).toDouble());
  }

  void _nudge(double seconds) => _commit(widget.position.inMilliseconds / 1000 + seconds);

  /// Where a nudge of [seconds] lands, held inside the track: the clock the
  /// reader is told the action will reach.
  Duration _nudged(double seconds) => Duration(
    milliseconds: (widget.position.inMilliseconds + seconds * 1000).round().clamp(0, widget.duration.inMilliseconds),
  );

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final total = widget.duration.inMilliseconds;
    if (total <= 0 || widget.onSeek == null) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        _nudge(-5);
      case LogicalKeyboardKey.arrowRight:
        _nudge(5);
      case LogicalKeyboardKey.home:
        _commit(0);
      case LogicalKeyboardKey.end:
        _commit(total / 1000);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final seekable = widget.duration > Duration.zero && widget.onSeek != null;
    final corners = BorderRadius.circular(DsRadii.pill);
    final line = Focus(
      focusNode: _focusNode,
      skipTraversal: widget.skipTraversal,
      canRequestFocus: seekable,
      onFocusChange: (focused) {
        if (_focused == focused) return;
        setState(() => _focused = focused);
      },
      onKeyEvent: _onKey,
      child: Container(
        foregroundDecoration: _focused
            ? BoxDecoration(
                border: Border.all(color: OnVideoColors.foreground, width: 2),
                borderRadius: corners,
              )
            : null,
        child: widget.child,
      ),
    );
    // A caller's bar carries its own richer words — value, increase/decrease
    // seek actions — and this shell cannot act when no [onSeek] reached it,
    // so erasing the child there would leave a bare clock a screen reader
    // cannot move. Only a shell that speaks for the line (the built-in hair,
    // or a caller bar it can drive) may exclude what is under it.
    if (widget.callerOwnsSemantics && !seekable) return line;
    return Semantics(
      excludeSemantics: true,
      label: context.t.player.progress,
      value: playerClockText(widget.position),
      onIncrease: seekable ? () => _nudge(5) : null,
      onDecrease: seekable ? () => _nudge(-5) : null,
      // What the two actions reach. An adjustable that names a value and an
      // adjust action names the action's result too — the framework refuses
      // the node otherwise, on every frame the value moved.
      increasedValue: seekable ? playerClockText(_nudged(5)) : null,
      decreasedValue: seekable ? playerClockText(_nudged(-5)) : null,
      child: line,
    );
  }
}

class _SeekLineState extends State<_SeekLine> {
  bool _handOn = false;
  bool _dragging = false;
  double? _dragSeconds;

  double get _fraction {
    if (_dragSeconds case final seconds?) return seconds;
    final total = widget.duration.inMilliseconds;
    if (total <= 0) return 0;
    return (widget.position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  double _secondsOf(double fraction) => fraction * widget.duration.inMilliseconds / 1000;

  @override
  Widget build(BuildContext context) {
    final on = _handOn || _dragging;
    final trackHeight = on ? 6.0 : 4.0;
    return _SeekKeyboard(
      position: widget.position,
      duration: widget.duration,
      onSeek: widget.onSeek,
      child: MouseRegion(
        onEnter: (_) => setState(() => _handOn = true),
        onExit: (_) => setState(() => _handOn = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: (details) => widget.onSeek(_secondsOf(_fractionAt(details.localPosition))),
          onHorizontalDragStart: (details) {
            setState(() {
              _dragging = true;
              _dragSeconds = _secondsOf(_fractionAt(details.localPosition));
            });
            widget.onScrub?.call(_dragSeconds);
          },
          onHorizontalDragUpdate: (details) {
            setState(() => _dragSeconds = _secondsOf(_fractionAt(details.localPosition)));
            widget.onScrub?.call(_dragSeconds);
          },
          onHorizontalDragEnd: (_) {
            final seconds = _dragSeconds;
            setState(() {
              _dragging = false;
              _dragSeconds = null;
            });
            widget.onScrub?.call(null);
            if (seconds != null) widget.onSeek(seconds);
          },
          onHorizontalDragCancel: () {
            setState(() {
              _dragging = false;
              _dragSeconds = null;
            });
            widget.onScrub?.call(null);
          },
          child: SizedBox(
            height: 24,
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final fraction = _fraction;
                  final total = widget.duration.inMilliseconds <= 0 ? 1 : widget.duration.inMilliseconds;
                  final theme = DsTheme.of(context);
                  final dragSeconds = _dragSeconds;
                  return Stack(
                    clipBehavior: Clip.none,
                    alignment: AlignmentDirectional.centerStart,
                    children: [
                      Container(
                        height: trackHeight,
                        width: width,
                        decoration: BoxDecoration(
                          color: OnVideoColors.track,
                          borderRadius: BorderRadius.circular(DsRadii.pill),
                        ),
                      ),
                      for (final range in widget.buffered)
                        PositionedDirectional(
                          start: range.start.inMilliseconds / total * width,
                          width: (range.end.inMilliseconds - range.start.inMilliseconds) / total * width,
                          child: Container(
                            height: trackHeight,
                            decoration: BoxDecoration(
                              color: OnVideoColors.foreground.withValues(alpha: 0.30),
                              borderRadius: BorderRadius.circular(DsRadii.pill),
                            ),
                          ),
                        ),
                      Container(
                        height: trackHeight,
                        width: fraction * width,
                        decoration: BoxDecoration(
                          // The watched stretch wears the video's own white:
                          // the chrome speaks white on the picture, the
                          // theme's accent stays on the panels.
                          color: OnVideoColors.foreground,
                          borderRadius: BorderRadius.circular(DsRadii.pill),
                        ),
                      ),
                      if (on)
                        PositionedDirectional(
                          start: (fraction * width - 6).clamp(0.0, math.max(0.0, width - 12)).toDouble(),
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(color: OnVideoColors.foreground, shape: BoxShape.circle),
                          ),
                        ),
                      if (_dragging && dragSeconds != null)
                        PositionedDirectional(
                          start: (fraction * width - 32).clamp(0.0, math.max(0.0, width - 64)).toDouble(),
                          bottom: 18,
                          child: IgnorePointer(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s3),
                              decoration: BoxDecoration(
                                color: OnVideoColors.menuPlate,
                                borderRadius: BorderRadius.circular(DsRadii.pill),
                                border: Border.all(color: OnVideoColors.foreground.withValues(alpha: 0.14)),
                              ),
                              child: Text(
                                playerClockText(Duration(milliseconds: (dragSeconds * 1000).round())),
                                style: theme.typography.numeric(
                                  theme.typography.caption.copyWith(color: OnVideoColors.foreground),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  double _fractionAt(Offset local) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || widget.duration.inMilliseconds <= 0) return 0;
    return (local.dx / box.size.width).clamp(0.0, 1.0);
  }
}
