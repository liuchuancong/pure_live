// Every import stays on one line with no `show` clause: the save-time
// import organizer used to tear wrapped imports apart, so nothing here
// may wrap. Do not add a wrapped import to this file.
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/layout/layout_policies.dart';

/// The resizer's hit strip; the visible line sits centered in it. Wide on
/// purpose: the line is 1px, the hand should not have to be. The width is
/// owned by the shell's layout policies (the head facts subtract the same
/// strip), so this alias cannot drift from the facts machine.
const double _kResizerStripWidth = kSidebarResizerStripWidth;

/// The strip between the sidebar and the content: a hairline that hovers
/// to the accent, drags the sidebar's width, snaps the sidebar shut when
/// dragged far enough toward it, and resets the width on a double-tap.
final class SidebarResizer extends StatefulWidget {
  /// The strip over [onWidthChanged], [onCollapse] and [onReset].
  const SidebarResizer({
    required this.width,
    required this.onWidthChanged,
    required this.onCollapse,
    required this.onReset,
    required this.onDragging,
    super.key,
  });

  /// The sidebar's current width, where a drag starts from.
  final double width;

  /// Fired on every drag update with the new width.
  final ValueChanged<double> onWidthChanged;

  /// Fired once when a drag travels far enough left to put the sidebar
  /// away.
  final VoidCallback onCollapse;

  /// Fired on a double-tap.
  final VoidCallback onReset;

  /// Tells the layout whether a drag is live.
  final ValueChanged<bool> onDragging;

  @override
  State<SidebarResizer> createState() => _SidebarResizerState();
}

final class _SidebarResizerState extends State<SidebarResizer> {
  bool _hovering = false;
  bool _dragging = false;

  /// The keyboard's own drag: the arrows walk the width the way a drag
  /// does, Shift coarsening the step — the chat seam's own rule.
  final FocusNode _focusNode = FocusNode(debugLabel: 'sidebar-resizer');

  /// Repaints the hairline when focus lands on or leaves the strip.
  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    // A Tab landing on (or leaving) the strip repaints the hairline: the
    // keyboard user gets the same accent the pointer user does.
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    super.dispose();
  }

  /// One arrow's worth of width, measured like a drag's.
  void _nudged(double delta) => widget.onWidthChanged(
    (widget.width + delta).clamp(
      kSidebarMinWidth,
      math.max(kSidebarMinWidth, math.min(kSidebarMaxWidth, MediaQuery.sizeOf(context).width - kSidebarContentFloor)),
    ),
  );

  KeyEventResult _keyed(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    // Alt+arrows are the shell's back/forward chords; the focused strip must
    // let them through instead of nudging its width.
    if (HardwareKeyboard.instance.isAltPressed) return KeyEventResult.ignored;
    final step = HardwareKeyboard.instance.isShiftPressed ? 32.0 : 8.0;
    // The sidebar sits left of the seam: right widens it, left narrows.
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _nudged(step);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _nudged(-step);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Set when the drag collapsed the sidebar: the rest of that gesture
  /// then reports nothing, so the rail is not dragged about.
  bool _sentCollapse = false;

  /// The width the live drag started from; null between gestures.
  double? _dragStartWidth;

  /// The pointer's screen x where the drag began. The travelled distance
  /// is measured from here, in screen coordinates: the strip itself moves
  /// with every width change, so a position local to it would drift.
  double? _dragStartX;

  void _dragged(DragUpdateDetails details) {
    final start = _dragStartWidth;
    final startX = _dragStartX;
    if (start == null || startX == null || _sentCollapse) return;
    final width = start + details.globalPosition.dx - startX;
    // Dragged under the collapse width, the gesture is "put it away":
    // the sidebar folds at once and the rest of the drag is ignored.
    if (width < kSidebarCollapseDragWidth) {
      _sentCollapse = true;
      widget.onCollapse();
      return;
    }
    // Between the collapse width and the minimum the sidebar pins at its
    // minimum, as VSCode's does; it never grows past its own cap or into
    // the content's floor, and the clamp's lower bound keeps a shrunken
    // window from turning the maximum under the minimum.
    final window = MediaQuery.sizeOf(context).width;
    final maxWidth = math.max(kSidebarMinWidth, math.min(kSidebarMaxWidth, window - kSidebarContentFloor));
    widget.onWidthChanged(width.clamp(kSidebarMinWidth, maxWidth));
  }

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final motion = DsTheme.of(context).motion;
    final active = _hovering || _dragging || _focusNode.hasFocus;
    final t = context.t;
    return Semantics(
      label: t.common.sidebarWidth,
      // The strip's width is a value a reader can act on: the keyboard walk
      // (arrows, Shift coarsening) is already here, so the adjust actions
      // hand the same verbs to assistive tech — a named strip with no
      // action reads as a label that does nothing.
      button: true,
      onIncrease: () => _nudged(HardwareKeyboard.instance.isShiftPressed ? 32.0 : 8.0),
      onDecrease: () => _nudged(HardwareKeyboard.instance.isShiftPressed ? -32.0 : -8.0),
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeLeftRight,
        // The sidebar can fold under the pointer; the tracker still walks
        // the lost region's callbacks, and a setState on a disposed state
        // inside its update phase poisons the whole frame's mouse pass.
        onEnter: (_) {
          if (mounted) setState(() => _hovering = true);
        },
        onExit: (_) {
          if (mounted) setState(() => _hovering = false);
        },
        child: Focus(
          focusNode: _focusNode,
          onKeyEvent: (_, event) => _keyed(event),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onHorizontalDragStart: (details) {
              _dragStartWidth = widget.width;
              _dragStartX = details.globalPosition.dx;
              _sentCollapse = false;
              widget.onDragging(true);
              setState(() => _dragging = true);
            },
            onHorizontalDragUpdate: _dragged,
            onHorizontalDragEnd: (_) => _ended(),
            onHorizontalDragCancel: _ended,
            onDoubleTap: widget.onReset,
            onTap: _focusNode.requestFocus,
            child: SizedBox(
              width: _kResizerStripWidth,
              height: double.infinity,
              child: Center(
                child: AnimatedContainer(
                  duration: active ? motion.toneDuration : Duration.zero,
                  curve: motion.toneCurve,
                  width: active ? 2.0 : 1.0,
                  height: double.infinity,
                  color: active ? colors.accent : colors.border,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _ended() {
    _dragStartWidth = null;
    _dragStartX = null;
    widget.onDragging(false);
    if (mounted) setState(() => _dragging = false);
  }
}
