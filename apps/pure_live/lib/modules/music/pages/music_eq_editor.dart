import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/gestures.dart' show PointerDownEvent, VerticalDragGestureRecognizer;
import 'package:flutter/services.dart' show KeyDownEvent, KeyEvent, KeyRepeatEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/controller/playback/eq/music_eq_config.dart';
import 'package:pure_live/modules/music/controller/playback/eq/music_eq_dsp.dart';

/// The ten-band graphic equalizer: the predicted response curve drawn over
/// the bands, each band a vertical drag handle.
///
/// The curve is the theory layer's prediction, recomputed from the same
/// configuration the handles show — the two cannot drift apart because
/// neither holds state. Dragging asks the controller for the new gain and
/// the curve follows on the rebuild; the band being dragged reads its gain
/// in a chip above the knob, and a double tap brings a band back to zero.
final class MusicEqEditor extends ConsumerWidget {
  /// The editor shown inside the sound-effect page.
  const MusicEqEditor({super.key});

  /// The horizontal axis label: kHz above a thousand, Hz below.
  static String bandLabel(double frequency) =>
      frequency >= 1000 ? '${(frequency / 1000).toStringAsFixed(0)}k' : frequency.toStringAsFixed(0);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final eq = ref.watch(musicEqProvider);
    final controller = ref.read(musicEqProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        SizedBox(
          height: 180,
          child: _EqBoard(eq: eq, onBandChanged: (band, gain) => unawaited(controller.setGain(band, gain))),
        ),
        Row(
          children: [
            for (final frequency in kMusicEqFrequencies)
              Expanded(
                child: Center(
                  // ScaleDown, not a wrap or a clip: the hertz figures have no
                  // break point, and a magnified phone font must not let one
                  // band's numerals wander into its neighbour's cell.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      bandLabel(frequency),
                      style: theme.typography.caption.copyWith(color: colors.textMuted),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Text(t.music.eqHint, style: theme.typography.caption.copyWith(color: colors.textMuted)),
      ],
    );
  }
}

/// The curve and the band handles share one board: the graph is painted from
/// the configuration, and a gesture column per band turns vertical drags
/// into gain changes. The board owns the one fact the painters cannot hold —
/// which band a finger is on — and hands it to that band's column, so its
/// knob reads its gain and wears the focus ring.
final class _EqBoard extends ConsumerStatefulWidget {
  const _EqBoard({required this.eq, required this.onBandChanged});

  final MusicEqConfig eq;
  final void Function(int band, double gain) onBandChanged;

  @override
  ConsumerState<_EqBoard> createState() => _EqBoardState();
}

final class _EqBoardState extends ConsumerState<_EqBoard> {
  /// The band a finger is on now; null between gestures.
  int? _dragBand;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _EqCurvePainter(eq: widget.eq, colors: colors),
              ),
            ),
            Positioned.fill(
              child: Row(
                children: [
                  for (var band = 0; band < kMusicEqFrequencies.length; band++)
                    Expanded(
                      child: _EqBandHandle(
                        gain: widget.eq.gains[band],
                        size: size,
                        colors: colors,
                        // The band's own name for a reader: the axis label
                        // the editor draws, in the node editor's kHz/Hz form
                        // — "16k Hz" mixes the two spellings for an ear.
                        semanticLabel: kMusicEqFrequencies[band] >= 1000
                            ? '${(kMusicEqFrequencies[band] / 1000).toStringAsFixed(0)} kHz'
                            : '${kMusicEqFrequencies[band].round()} Hz',
                        enabled: widget.eq.enabled,
                        dragging: _dragBand == band,
                        onDragState: (active) => setState(() => _dragBand = active ? band : null),
                        onChanged: (gain) => widget.onBandChanged(band, gain),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The predicted response, drawn in the log-frequency domain the octave-spaced
/// bands themselves live in: 31 Hz and 16 kHz pin the edges, so every band
/// centre lands evenly spaced and the handles sit on their own curve points.
final class _EqCurvePainter extends CustomPainter {
  const _EqCurvePainter({required this.eq, required this.colors});

  final MusicEqConfig eq;
  final DsColors colors;

  static const double _minFreq = 31;
  static const double _maxFreq = 16000;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = colors.border
      ..strokeWidth = 1;

    // Horizontal grid at ±6/±12 dB, the zero line heavier.
    for (final db in <double>[-12, -6, 0, 6, 12]) {
      final y = _yOf(db, size.height);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    if (!eq.enabled) return;

    final curve = musicEqResponseCurve(eq);
    final path = Path();
    var started = false;
    for (final point in curve) {
      final clamped = point.frequency.clamp(_minFreq, _maxFreq);
      final x = _xOf(clamped, size.width);
      final y = _yOf(point.gainDb, size.height);
      if (!started) {
        path.moveTo(x, y);
        started = true;
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = colors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  static double _xOf(double frequency, double width) {
    final span = math.log(_maxFreq / _minFreq);
    return (math.log(frequency / _minFreq) / span) * width;
  }

  static double _yOf(double gainDb, double height) =>
      height * (1 - (gainDb - kMusicEqMinGain) / (kMusicEqMaxGain - kMusicEqMinGain));

  @override
  // Colors ride identity (DsColors has no ==): a theme switch hands the
  // painter a new set while the config stays identical, and the curve must
  // follow the theme instead of waiting for the next gain drag.
  bool shouldRepaint(_EqCurvePainter oldDelegate) => oldDelegate.eq != eq || oldDelegate.colors != colors;
}

/// One band's drag column: a faint track and the knob, mapped top-to-bottom
/// over the gain range. A drag reports continuously so the curve and the
/// chain follow the finger; while it lasts the band reads its gain in a chip
/// above the knob and the knob carries the focus ring. A double tap brings
/// the band back to zero — the reset every band editor offers.
final class _EqBandHandle extends StatefulWidget {
  const _EqBandHandle({
    required this.gain,
    required this.size,
    required this.semanticLabel,
    required this.colors,
    required this.enabled,
    required this.dragging,
    required this.onDragState,
    required this.onChanged,
  });

  final double gain;
  final Size size;
  final DsColors colors;

  /// The band's axis label, read before the gain.
  final String semanticLabel;

  final bool enabled;

  /// Whether this column is the finger's band — the chip and the ring ride
  /// on it.
  final bool dragging;

  /// Raises and lowers this band's finger state on the board.
  final ValueChanged<bool> onDragState;

  final ValueChanged<double> onChanged;

  @override
  State<_EqBandHandle> createState() => _EqBandHandleState();
}

final class _EqBandHandleState extends State<_EqBandHandle> {
  late final FocusNode _focus = FocusNode(debugLabel: 'eqBandHandle')..addListener(_onFocusChange);
  bool _focused = false;

  void _onFocusChange() {
    if (!mounted) return;
    setState(() => _focused = _focus.hasFocus);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    super.dispose();
  }

  static const double _knobRadius = 6;

  /// How far from the knob a touch may still start a gain drag: generous
  /// around the 6 px knob so a finger lands inside, yet small enough that
  /// most of the column stays the page's scroll.
  static const double _knobGrabRadius = 28;

  double _yOf(double value, double height) =>
      height * (1 - (value - kMusicEqMinGain) / (kMusicEqMaxGain - kMusicEqMinGain));

  double _gainOf(double y, double height) => (kMusicEqMinGain + (1 - y / height) * (kMusicEqMaxGain - kMusicEqMinGain))
      .clamp(kMusicEqMinGain, kMusicEqMaxGain);

  /// The gain as the chip says it: a sign and one decimal, the axis's own
  /// unit implied.
  String get _label => '${widget.gain > 0 ? '+' : ''}${widget.gain.toStringAsFixed(1)}';

  /// The knob's current y — refreshed by every build. The drag recognizer
  /// is constructed once and reused across rebuilds, so a claim zone
  /// captured at first build would stay centred on a position the band has
  /// since left (a preset, a drag, a tap); reading the live field keeps the
  /// claim on the knob.
  double _y = 0;

  /// A single step of the increase/decrease ladder.
  static const double _step = 0.5;

  /// The D-pad's arrows walk the same ladder a reader's increase and
  /// decrease do — up raises the band, down lowers it — and a held arrow
  /// sweeps by the key repeats.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    // KeyRepeatEvent is its own kind, not a KeyDownEvent subclass: letting
    // it through is what makes the held-arrow sweep the doc above promises.
    if (!widget.enabled || (event is! KeyDownEvent && event is! KeyRepeatEvent)) return KeyEventResult.ignored;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => _step,
      LogicalKeyboardKey.arrowDown => -_step,
      _ => null,
    };
    if (step == null) return KeyEventResult.ignored;
    widget.onChanged((widget.gain + step).clamp(kMusicEqMinGain, kMusicEqMaxGain));
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final y = _y = _yOf(widget.gain, widget.size.height);
    // A drag-only knob is a wall to a reader: the band reads as an
    // adjustable whose steps walk the same ladder a drag does.
    return Semantics(
      label: '${widget.semanticLabel} $_label dB',
      enabled: widget.enabled,
      onIncrease: widget.enabled
          ? () => widget.onChanged((widget.gain + _step).clamp(kMusicEqMinGain, kMusicEqMaxGain))
          : null,
      onDecrease: widget.enabled
          ? () => widget.onChanged((widget.gain - _step).clamp(kMusicEqMinGain, kMusicEqMaxGain))
          : null,
      child: Focus(
        focusNode: _focus,
        canRequestFocus: widget.enabled,
        onKeyEvent: _onKey,
        // The drag claims only pointers near the knob: the board is ten
        // adjacent columns covering the whole curve, and a whole-column drag
        // claim walls the host page's scroll off behind it (the sound-effect
        // page scrolls). A touch away from the knob never joins the arena and
        // the scroll wins; on the knob the band wins as before. Taps still
        // set the gain anywhere and a double tap zeroes, so nothing about the
        // band's vocabulary is lost.
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: <Type, GestureRecognizerFactory>{
            if (widget.enabled)
              _KnobZoneVerticalDrag: GestureRecognizerFactoryWithHandlers<_KnobZoneVerticalDrag>(
                // The closure reads the live `_y`, not the first build's: the
                // framework reuses this recognizer across rebuilds.
                () => _KnobZoneVerticalDrag(claims: (position) => (position.dy - _y).abs() <= _knobGrabRadius),
                (recognizer) {
                  recognizer
                    ..onStart = (details) {
                      widget.onDragState(true);
                      widget.onChanged(_gainOf(details.localPosition.dy, widget.size.height));
                    }
                    ..onUpdate = (details) {
                      widget.onChanged(_gainOf(details.localPosition.dy, widget.size.height));
                    }
                    ..onEnd = (_) {
                      widget.onDragState(false);
                    }
                    ..onCancel = () {
                      widget.onDragState(false);
                    };
                },
              ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            // The set fires on tap-up, not tap-down: a down fires before the
            // arena rules — a scroll that starts on the board would already
            // have written the touch's height into the persisted gain (and
            // cleared the preset) while the scroll went on to win. Only a tap
            // that actually wins the arena means “set here”.
            onTapUp: widget.enabled
                ? (details) => widget.onChanged(_gainOf(details.localPosition.dy, widget.size.height))
                : null,
            onDoubleTap: widget.enabled ? () => widget.onChanged(0) : null,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CustomPaint(
                  size: Size.infinite,
                  painter: _BandPainter(
                    knobY: y,
                    knobRadius: _knobRadius,
                    colors: widget.colors,
                    enabled: widget.enabled,
                    dragging: widget.dragging,
                    focused: _focused,
                  ),
                ),
                // The dragged band's own reading: one chip above the knob, kept on
                // the board even when the knob nears its top edge.
                if (widget.dragging)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: math.max(0, y - 30),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6, vertical: 2),
                        decoration: DsBoxDecoration(
                          color: widget.colors.accentTint,
                          borderRadius: BorderRadius.circular(theme.radii.control(20)),
                        ),
                        // ScaleDown like the axis labels below: the gain
                        // figures have no break point, and a band column is
                        // narrower than the chip's own padding on a phone.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _label,
                            style: theme.typography.numeric(
                              theme.typography.caption.copyWith(
                                color: widget.colors.accentText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The knob and its vertical track, painted in the band's own column; the
/// finger's band draws a ring around its knob, and so does the D-pad's.
final class _BandPainter extends CustomPainter {
  const _BandPainter({
    required this.knobY,
    required this.knobRadius,
    required this.colors,
    required this.enabled,
    required this.dragging,
    this.focused = false,
  });

  final double knobY;
  final double knobRadius;
  final DsColors colors;
  final bool enabled;
  final bool dragging;

  /// Whether the band's own focus node holds the pane's focus: the same ring
  /// the finger wears, in the focus colour instead of the accent.
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final track = Paint()
      ..color = colors.border
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final x = size.width / 2;
    canvas.drawLine(Offset(x, 8), Offset(x, size.height - 8), track);

    final knobY = this.knobY.clamp(8.0, size.height - 8.0);
    final knobPaint = Paint()..color = enabled ? colors.accent : colors.border;
    if (dragging) {
      // The finger's band: a tinted halo under the knob and the ring around
      // it — one column visibly held, the other nine quiet.
      final halo = Offset(x, knobY);
      canvas
        ..drawCircle(halo, _dragRadius, Paint()..color = colors.accentTint)
        ..drawCircle(
          halo,
          _dragRadius,
          Paint()
            ..color = colors.accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
    } else if (focused) {
      // The remote's band: the ring alone, in the focus colour, so the
      // focused column reads at a glance without pretending to be held.
      canvas.drawCircle(
        Offset(x, knobY),
        _dragRadius,
        Paint()
          ..color = colors.focus
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    canvas.drawCircle(Offset(x, knobY), knobRadius, knobPaint);
  }

  /// The focus ring's radius: a knob that grows a little under the finger.
  static const double _dragRadius = 10;

  @override
  bool shouldRepaint(_BandPainter oldDelegate) =>
      oldDelegate.knobY != knobY ||
      oldDelegate.enabled != enabled ||
      oldDelegate.dragging != dragging ||
      oldDelegate.focused != focused ||
      oldDelegate.colors != colors;
}

/// The band's vertical drag, limited to the pointers the knob can claim: ten
/// adjacent columns cover the whole board, and a whole-column claim walls the
/// host page's scroll off behind it. A pointer down away from the knob never
/// joins the arena, so the scroll keeps the gesture; on the knob the band
/// wins as before.
final class _KnobZoneVerticalDrag extends VerticalDragGestureRecognizer {
  _KnobZoneVerticalDrag({required this.claims});

  /// Whether a pointer down at this band-local position may start a drag.
  final bool Function(Offset localPosition) claims;

  @override
  void addPointer(PointerDownEvent event) {
    if (claims(event.localPosition)) super.addPointer(event);
  }
}
