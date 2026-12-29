import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/gestures.dart' show PointerDownEvent, VerticalDragGestureRecognizer;
import 'package:flutter/services.dart' show KeyDownEvent, KeyEvent, KeyRepeatEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/playback/eq/config/music_eq_config.dart';
import 'package:pure_live/modules/music/playback/eq/dsp/music_eq_dsp.dart';

/// The ten-band graphic equalizer on the module theme's accent:
/// - inner width `>= 480`: all 10 bands in one row;
/// - inner width `< 480`: a 5+5 split `DsSegmentedControl` (`低频段 / 高频段`)
///   with every column `>= 52 px` wide.
/// Handles move by relative vertical drag (plus keyboard/Semantics steps and
/// explicit double-tap reset); tapping blank board space NEVER writes gain.
final class MusicEqEditor extends ConsumerStatefulWidget {
  const MusicEqEditor({super.key});

  static String bandLabel(double frequency) =>
      frequency >= 1000 ? '${(frequency / 1000).toStringAsFixed(0)}k' : frequency.toStringAsFixed(0);

  @override
  ConsumerState<MusicEqEditor> createState() => _MusicEqEditorState();
}

final class _MusicEqEditorState extends ConsumerState<MusicEqEditor> {
  bool _highHalf = false;
  int? _dragBand;

  Widget _bandGroup(BuildContext context, {required int start, required int count, required bool split}) {
    final t = context.t;
    final eq = ref.watch(musicEqProvider);
    final controller = ref.read(musicEqProvider.notifier);
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    const boardHeight = 180.0;
    final end = math.min(kMusicEqFrequencies.length, start + count);
    final indices = [for (var b = start; b < end; b++) b];
    final freqs = [for (final i in indices) kMusicEqFrequencies[i]];
    final fMin = freqs.first;
    final fMax = split ? freqs.last * (freqs.last >= 1000 ? 1.26 : 1.32) : 16000.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s6,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            Widget boardRow() => Row(
              children: [
                for (final band in indices)
                  Expanded(
                    child: _EqBandHandle(
                      gain: eq.gains[band],
                      size: Size((w - 0) / indices.length, boardHeight),
                      colors: colors,
                      semanticLabel: kMusicEqFrequencies[band] >= 1000
                          ? '${(kMusicEqFrequencies[band] / 1000).toStringAsFixed(0)} kHz'
                          : '${kMusicEqFrequencies[band].round()} Hz',
                      enabled: eq.enabled,
                      dragging: _dragBand == band,
                      onDragState: (active) => setState(() => _dragBand = active ? band : null),
                      onChanged: (gain) => unawaited(controller.setGain(band, gain)),
                    ),
                  ),
              ],
            );

            Widget labelsRow() => Row(
              children: [
                for (final band in indices)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 2,
                        children: [
                          Text(
                            MusicEqEditor.bandLabel(kMusicEqFrequencies[band]),
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            style: theme.typography.caption.copyWith(color: colors.textMuted),
                          ),
                          Text(
                            '${eq.gains[band] > 0 ? '+' : ''}${eq.gains[band].toStringAsFixed(1)}',
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle)),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );

            if (split && w < 270) {
              // Ultra-narrow safety net: fixed 54px columns scroll sideways
              // rather than squeezing below 52px.
              const colW = 54.0;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s6,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: colW * indices.length,
                      height: boardHeight,
                      child: Row(
                        children: [
                          for (final band in indices)
                            SizedBox(
                              width: colW,
                              child: _EqBandHandle(
                                gain: eq.gains[band],
                                size: const Size(colW, boardHeight),
                                colors: colors,
                                semanticLabel: kMusicEqFrequencies[band] >= 1000
                                    ? '${(kMusicEqFrequencies[band] / 1000).toStringAsFixed(0)} kHz'
                                    : '${kMusicEqFrequencies[band].round()} Hz',
                                enabled: eq.enabled,
                                dragging: _dragBand == band,
                                onDragState: (active) => setState(() => _dragBand = active ? band : null),
                                onChanged: (gain) => unawaited(controller.setGain(band, gain)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(width: colW * indices.length, child: labelsRow()),
                  ),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s6,
              children: [
                SizedBox(
                  height: boardHeight,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _EqCurvePainter(
                            eq: eq,
                            colors: colors,
                            fMin: split ? fMin : 31,
                            fMax: split ? fMax : 16000,
                            bandCount: indices.length,
                          ),
                        ),
                      ),
                      boardRow(),
                    ],
                  ),
                ),
                labelsRow(),
              ],
            );
          },
        ),
        Text(t.music.eqHint, style: theme.typography.caption.copyWith(color: colors.textMuted)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return LayoutBuilder(
      builder: (context, constraints) {
        final innerW = constraints.maxWidth;
        if (innerW >= 480) {
          return _bandGroup(context, start: 0, count: 10, split: false);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s12,
          children: [
            DsSegmentedControl<bool>(
              value: _highHalf,
              semanticLabel: t.music.eqCenterBands,
              onChanged: (value) => setState(() => _highHalf = value),
              segments: [
                DsSegment(value: false, label: Text(t.music.eqBandGroupLow)),
                DsSegment(value: true, label: Text(t.music.eqBandGroupHigh)),
              ],
            ),
            _bandGroup(context, start: _highHalf ? 5 : 0, count: 5, split: true),
          ],
        );
      },
    );
  }
}

final class _EqCurvePainter extends CustomPainter {
  const _EqCurvePainter({
    required this.eq,
    required this.colors,
    required this.fMin,
    required this.fMax,
    required this.bandCount,
  });

  final MusicEqConfig eq;
  final DsColors colors;
  final double fMin;
  final double fMax;
  final int bandCount;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = colors.border
      ..strokeWidth = 1;
    for (final db in const <double>[-12, -6, 0, 6, 12]) {
      final y = _yOf(db, size.height);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (!eq.enabled) return;

    final curve = musicEqResponseCurve(eq);
    final path = Path();
    var started = false;
    final fLow = fMin < 1 ? 1.0 : fMin;
    final fHigh = fMax > fLow ? fMax : fLow + 1;
    final span = math.log(fHigh / fLow);
    final colW = size.width / bandCount;
    for (final point in curve) {
      if (point.frequency < fLow || point.frequency > fHigh) continue;
      final ratio = (math.log(point.frequency / fLow) / span).clamp(0.0, 1.0);
      final x = colW * 0.5 + ratio * (size.width - colW);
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

  static double _yOf(double gainDb, double height) =>
      height * (1 - (gainDb - kMusicEqMinGain) / (kMusicEqMaxGain - kMusicEqMinGain));

  @override
  bool shouldRepaint(_EqCurvePainter oldDelegate) =>
      oldDelegate.eq != eq ||
      oldDelegate.colors != colors ||
      oldDelegate.fMin != fMin ||
      oldDelegate.fMax != fMax ||
      oldDelegate.bandCount != bandCount;
}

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
  final String semanticLabel;
  final bool enabled;
  final bool dragging;
  final ValueChanged<bool> onDragState;
  final ValueChanged<double> onChanged;

  @override
  State<_EqBandHandle> createState() => _EqBandHandleState();
}

final class _EqBandHandleState extends State<_EqBandHandle> {
  late final FocusNode _focus = FocusNode(debugLabel: 'eqBandHandle')..addListener(_onFocusChange);
  bool _focused = false;

  static const double _knobRadius = 6;
  static const double _knobGrabRadius = 28;
  static const double _step = 0.5;

  /// Relative-drag anchor so a touch down near the knob never jumps gain.
  double _startY = 0;
  double _startGain = 0;

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted) setState(() => _focused = _focus.hasFocus);
  }

  double _yOf(double value, double height) =>
      height * (1 - (value - kMusicEqMinGain) / (kMusicEqMaxGain - kMusicEqMinGain));

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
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

  double _y = 0;

  @override
  Widget build(BuildContext context) {
    final y = _y = _yOf(widget.gain, widget.size.height);
    final label = '${widget.gain > 0 ? '+' : ''}${widget.gain.toStringAsFixed(1)}';
    return Semantics(
      label: '${widget.semanticLabel} $label dB',
      enabled: widget.enabled,
      onIncrease: widget.enabled ? () => widget.onChanged((widget.gain + _step).clamp(kMusicEqMinGain, kMusicEqMaxGain)) : null,
      onDecrease: widget.enabled ? () => widget.onChanged((widget.gain - _step).clamp(kMusicEqMinGain, kMusicEqMaxGain)) : null,
      child: Focus(
        focusNode: _focus,
        canRequestFocus: widget.enabled,
        onKeyEvent: _onKey,
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: <Type, GestureRecognizerFactory>{
            if (widget.enabled)
              _KnobZoneVerticalDrag: GestureRecognizerFactoryWithHandlers<_KnobZoneVerticalDrag>(
                () => _KnobZoneVerticalDrag(claims: (position) => (position.dy - _y).abs() <= _knobGrabRadius),
                (recognizer) {
                  recognizer
                    ..onStart = (details) {
                      _startY = details.localPosition.dy;
                      _startGain = widget.gain;
                      widget.onDragState(true);
                    }
                    ..onUpdate = (details) {
                      const range = kMusicEqMaxGain - kMusicEqMinGain;
                      final deltaGain = (_startY - details.localPosition.dy) / widget.size.height * range;
                      widget.onChanged((_startGain + deltaGain).clamp(kMusicEqMinGain, kMusicEqMaxGain));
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
                if (widget.dragging)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: math.max(0, y - 28),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s6, vertical: 2),
                          decoration: BoxDecoration(
                            color: widget.colors.accentTint,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: widget.colors.accentText,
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

final class _BandPainter extends CustomPainter {
  const _BandPainter({
    required this.knobY,
    required this.knobRadius,
    required this.colors,
    required this.enabled,
    required this.dragging,
    required this.focused,
  });

  final double knobY;
  final double knobRadius;
  final DsColors colors;
  final bool enabled;
  final bool dragging;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final track = Paint()
      ..color = colors.border
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final x = size.width / 2;
    canvas.drawLine(Offset(x, 10), Offset(x, size.height - 10), track);

    final knob = knobY.clamp(10.0, size.height - 10.0);
    final mid = size.height / 2;
    // Active span between zero line and knob in theme accent.
    if (enabled) {
      canvas.drawLine(
        Offset(x, mid),
        Offset(x, knob),
        Paint()
          ..color = colors.accent
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }

    final knobPaint = Paint()..color = enabled ? colors.accent : colors.border;
    if (dragging) {
      final center = Offset(x, knob);
      canvas
        ..drawCircle(center, 14, Paint()..color = colors.accentTint)
        ..drawCircle(
          center,
          14,
          Paint()
            ..color = colors.accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
    } else if (focused) {
      canvas.drawCircle(
        Offset(x, knob),
        14,
        Paint()
          ..color = colors.focus
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    canvas.drawCircle(Offset(x, knob), knobRadius, knobPaint);
  }

  @override
  bool shouldRepaint(_BandPainter oldDelegate) =>
      oldDelegate.knobY != knobY ||
      oldDelegate.knobRadius != knobRadius ||
      oldDelegate.enabled != enabled ||
      oldDelegate.dragging != dragging ||
      oldDelegate.focused != focused ||
      oldDelegate.colors != colors;
}

final class _KnobZoneVerticalDrag extends VerticalDragGestureRecognizer {
  _KnobZoneVerticalDrag({required this.claims});

  final bool Function(Offset localPosition) claims;

  @override
  void addPointer(PointerDownEvent event) {
    if (claims(event.localPosition)) super.addPointer(event);
  }
}
