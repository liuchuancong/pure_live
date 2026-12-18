import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/motion/pl_motion.dart';

/// The back-to-top / back-to-bottom pair every scrolling page carries.
///
/// The shell wraps its content area in this one widget, so the pair belongs
/// to what the viewer is looking at rather than to each page: the feed
/// grids, the history list, the channel browser, the settings pane and the
/// tools all get the same two buttons over the same corner, and a page adds
/// nothing to get them.
///
/// The pair stays in place while the shown page scrolls at all — it does not
/// wait for the viewer to disappear down the list — and the button whose end
/// the viewer already sits at is drawn disabled: at the head there is no top
/// to return to, at the end no bottom to reach. A page that fits its window
/// shows neither, because neither would do anything there.
///
/// The tracked scroll is the page's own vertical one: a horizontal strip
/// inside a card, or a list nested under the page's scroll, is skipped. The
/// shell keeps its other tabs alive off screen, so [pageIdentity] names what
/// is shown and the pair re-attaches when that changes.
///
/// The buttons are a keyed layer of a [Stack] built once around the content:
/// showing or hiding them never changes what occupies the content slot, so a
/// page's scroll position is never torn down and re-attached at the head.
final class ScrollEdgeControls extends StatefulWidget {
  /// Wraps [child], the scrolling page. [pageIdentity] names what the shell
  /// shows; a new one re-reads the page.
  const ScrollEdgeControls({required this.child, this.pageIdentity, this.showControls = true, super.key});

  /// The page being scrolled.
  final Widget child;

  /// What the shell is showing.
  final Object? pageIdentity;

  /// Whether the pair draws at all. A module whose corner is a playing
  /// picture — the IPTV browser's embedded player — turns it off: the two
  /// floating circles would stand between the viewer and the channel, and
  /// the lists that scroll beside it need no jump to their ends.
  final bool showControls;

  @override
  State<ScrollEdgeControls> createState() => _ScrollEdgeControlsState();
}

final class _ScrollEdgeControlsState extends State<ScrollEdgeControls> {
  /// How far from the content's bottom-trailing corner the pair sits.
  static const double _inset = DsSpace.s20;

  /// How far from either edge counts as being there: a page a pixel off its
  /// end reads as sitting at it.
  static const double _epsilon = 1;

  /// The scroll distance, as a share of one screen, under which the pair
  /// stays away: a page that overflows half a viewport is not a feed.
  static double _scrollableFloor(double viewport) => viewport * 0.75;

  /// The scroll the pair drives, kept with the element that owns it.
  ///
  /// A [ScrollPosition] cannot be asked whether it is still alive, and a
  /// dead one answers every touch — even a listener removal — with an
  /// assert. The owner element is the witness: defunct exactly when the
  /// scrollable — and the position with it — has been torn down, and an
  /// element answers `mounted` with a plain field read, where a defunct
  /// State refuses even to name its context.
  (Element, ScrollPosition)? _tracked;

  /// Where that scroll stands, so a rebuild can answer "at which end?"
  /// without touching a position that has since detached.
  double _pixels = 0;
  double _min = 0;
  double _max = 0;

  /// The three answers the pair shows, kept as flags: the notification stream
  /// fires every frame while the viewer scrolls, and only one of these
  /// actually moving is worth a rebuild.
  bool _scrollable = false;
  bool _atTop = true;
  bool _atEnd = false;

  @override
  void initState() {
    super.initState();
    _rescan();
  }

  @override
  void didUpdateWidget(ScrollEdgeControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A tab, a pushed page, a popped one: the shown scroll is another one
    // now, and nothing scrolls to say so — go and look for it. The switch
    // that hides the pair re-reads too, so it detaches on the way down.
    if (oldWidget.pageIdentity != widget.pageIdentity || oldWidget.showControls != widget.showControls) {
      _rescan();
    }
  }

  @override
  void dispose() {
    // The tracked scroll can be long gone — the shell swaps pages under
    // this wrapper and the page's tree dies first — and a notifier met
    // after its death answers even a removal with the same assert. The
    // owner element is the witness; gone with it, the listener is gone
    // for us already.
    final tracked = _tracked;
    if (tracked != null && tracked.$1.mounted) {
      tracked.$2.removeListener(_onScrollChanged);
    }
    super.dispose();
  }

  /// Finds the shown page's scroll after a frame: the walk needs it laid out,
  /// which it is not while this build is still running. A hidden pair tracks
  /// nothing — it detaches instead, and the buttons leave with it.
  void _rescan() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _attach(widget.showControls ? _visibleScroll(context) : null);
    });
  }

  /// Points the pair at [scrollable]'s position, following it from then on.
  void _attach(ScrollableState? scrollable) {
    if (scrollable == null) {
      _detach();
      _publish(scrollable: false);
      return;
    }
    // A scrollable in hand is alive — it comes from a live notification or
    // a walk over the mounted tree — so this is the moment to take its
    // element as the witness; a defunct State cannot be asked later.
    final owner = scrollable.context as Element;
    final position = scrollable.position;
    final current = _tracked;
    // The element alone is not proof: ScrollableState swaps its position in
    // place when device pixel ratio, gesture settings or scroll behavior
    // change, detaching the old one. Re-binding must compare the position
    // too, or the pair freezes on a dead position that never notifies.
    if (identical(current?.$1, owner) && identical(current?.$2, position)) {
      _read();
      return;
    }
    if (current != null && current.$1.mounted) {
      current.$2.removeListener(_onScrollChanged);
    }
    _tracked = (owner, position);
    position.addListener(_onScrollChanged);
    _read();
  }

  /// Drops the tracked scroll; a long-gone owner took its listener with it.
  void _detach() {
    final current = _tracked;
    if (current == null) return;
    if (current.$1.mounted) current.$2.removeListener(_onScrollChanged);
    _tracked = null;
  }

  void _onScrollChanged() => _read();

  /// Re-reads the tracked scroll and rebuilds only when an answer moved.
  void _read() {
    final tracked = _tracked;
    if (tracked == null) return;
    final position = tracked.$2;
    if (!position.hasPixels || !position.hasContentDimensions) return;
    _pixels = position.pixels;
    _min = position.minScrollExtent;
    _max = position.maxScrollExtent;
    // "Scrollable" means worth jumping: a page whose overflow is a fraction
    // of one screen is scrolled with a flick, and the pair would only stand
    // over the content.
    final scrollable = _max - _min > _scrollableFloor(position.viewportDimension);
    _publish(scrollable: scrollable, atTop: _pixels <= _min + _epsilon, atEnd: _pixels >= _max - _epsilon);
  }

  void _publish({required bool scrollable, bool? atTop, bool? atEnd}) {
    final nextTop = atTop ?? _atTop;
    final nextEnd = atEnd ?? _atEnd;
    if (scrollable == _scrollable && nextTop == _atTop && nextEnd == _atEnd) return;
    _scrollable = scrollable;
    _atTop = nextTop;
    _atEnd = nextEnd;
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      // A scroll whose extent changed is reported during layout, where
      // marking this element dirty is not allowed; the next frame shows it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
      return;
    }
    setState(() {});
  }

  /// Follows the page's own vertical scroll: a horizontal strip inside a card,
  /// or a list nested under the page's scroll, is not what these are for.
  bool _onNotification(ScrollNotification notification) {
    if (!widget.showControls) return false;
    if (notification.depth != 0) return false;
    if (notification.metrics.axis != Axis.vertical) return false;
    final scrollable = _scrollableOf(notification.context);
    if (scrollable == null) return false;
    _attach(scrollable);
    return false;
  }

  /// A page that grew or shrank, or a skeleton that was replaced by its
  /// loaded grid, says so with a metrics notification while it lays out.
  /// Attach after the frame, where adding a listener and rebuilding belongs.
  bool _onMetrics(ScrollMetricsNotification notification) {
    if (!widget.showControls) return false;
    if (notification.depth != 0) return false;
    if (notification.metrics.axis != Axis.vertical) return false;
    final scrollable = _scrollableOf(notification.context);
    if (scrollable == null) return false;
    // The element is taken while the scroll is alive: reading an element
    // after it goes defunct is a plain field read, while its State would
    // refuse even to name the context.
    final owner = scrollable.context as Element;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The metrics can outlive their scroll: opening a room tears the
      // page's grid down in the very frame its last metrics fires, and the
      // pair, still mounted around the slot, would otherwise reach into
      // the dead position. A defunct owner means the position is dead —
      // let it rest; whatever replaces the scroll announces itself with
      // its own metrics.
      if (!mounted || !owner.mounted) return;
      _attach(scrollable);
    });
    return false;
  }

  /// The scrollable a notification came from: the notification's context
  /// sits inside the scrollable's gesture detector, so the state is found
  /// through the nearest vertical [Scrollable], not by assuming the context
  /// itself is the scrollable.
  ScrollableState? _scrollableOf(BuildContext? context) {
    if (context == null) return null;
    return Scrollable.maybeOf(context, axis: Axis.vertical);
  }

  /// The shown page's outermost vertical scroll: the first one a walk down
  /// what is actually on screen reaches. The shell's branch stack and any
  /// off-stage page keep scrolls of their own; those are not the one shown.
  ScrollableState? _visibleScroll(BuildContext root) {
    if (root is! Element) return null;
    ScrollableState? found;
    void visit(Element element) {
      if (found != null) return;
      final widget = element.widget;
      if (widget is Offstage && widget.offstage) return;
      if (widget is IndexedStack) {
        var index = 0;
        final shown = widget.index;
        element.visitChildren((child) {
          if (index == shown) visit(child);
          index++;
        });
        return;
      }
      if (widget is Scrollable) {
        final state = element is StatefulElement ? element.state : null;
        if (state is ScrollableState && state.position.axis == Axis.vertical) found = state;
        return;
      }
      element.visitChildren(visit);
    }

    root.visitChildren(visit);
    return found;
  }

  void _jump({required bool toTop}) {
    // The owner element is the witness, as in _detach and dispose: a page
    // swapped out this frame still shows the buttons for a beat, and a dead
    // position answers even a read with an assert.
    final tracked = _tracked;
    if (tracked == null || !tracked.$1.mounted) return;
    final position = tracked.$2;
    if (!position.hasContentDimensions) return;
    // The scroll itself is movement: it rides the theme's move spring and
    // collapses to a plain jump under reduce motion (MOTION_STANDARD §3).
    final motion = PlMotion.of(context);
    unawaited(position.animateTo(toTop ? _min : _max, duration: motion.move, curve: motion.moveCurve));
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: _onMetrics,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onNotification,
        child: Stack(
          children: [
            Positioned.fill(key: const ValueKey('scrollEdgeContent'), child: widget.child),
            // The pair sits above the bottom (gesture/nav bar) safe-area
            // inset, so a page's own bottom bar never hides it — nor it the
            // bar.
            if (_scrollable && widget.showControls)
              Positioned(
                key: const ValueKey('scrollEdgeButtons'),
                right: _inset + MediaQuery.paddingOf(context).right,
                bottom: _inset + MediaQuery.paddingOf(context).bottom,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: DsSpace.s8,
                  children: [
                    _EdgeButton(
                      icon: DsIcons.arrowUp,
                      label: context.t.common.backToTop,
                      enabled: !_atTop,
                      onPressed: () => _jump(toTop: true),
                    ),
                    _EdgeButton(
                      icon: DsIcons.arrowDown,
                      label: context.t.common.backToBottom,
                      enabled: !_atEnd,
                      onPressed: () => _jump(toTop: false),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One button of the pair: the floating circle the feeds used to show, drawn
/// muted and inert when its end of the page is already where the viewer is.
final class _EdgeButton extends StatelessWidget {
  const _EdgeButton({required this.icon, required this.label, required this.enabled, required this.onPressed});

  final DsIconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return DsTooltip(
      excludeFromSemantics: true,
      message: label,
      child: SizedBox(
        width: _edgeButtonSide,
        height: _edgeButtonSide,
        child: DsPressable(
          semanticLabel: label,
          onPressed: enabled ? onPressed : null,
          builder: (context, states, _) {
            final hovered = enabled && states.contains(WidgetState.hovered);
            // The circle's idle and focused looks are identical otherwise, so
            // a keyboard or remote focus would land invisibly; the ring shows
            // only while the keyboard is in use.
            return DsFocusRing(
              focused: states.contains(WidgetState.focused),
              borderRadius: BorderRadius.circular(_edgeButtonSide / 2),
              child: Container(
                alignment: Alignment.center,
                decoration: DsBoxDecoration(
                  color: colors.overlay,
                  borderRadius: BorderRadius.circular(_edgeButtonSide / 2),
                  shadows: [...theme.shadows.overlay, if (hovered) ...theme.shadows.surfaceRaised],
                ),
                child: DsIcon(
                  icon,
                  size: 18,
                  color: !enabled ? colors.textSubtle : (hovered ? colors.accent : colors.text),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The buttons' diameter.
const double _edgeButtonSide = 44;
